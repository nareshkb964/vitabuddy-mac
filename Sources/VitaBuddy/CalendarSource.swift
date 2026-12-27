import EventKit
import Foundation
import VitaBuddyCore

/// Where events come from: the Calendar app, or a sample in tests.
@MainActor
protocol CalendarSource: AnyObject {
    var access: CalendarAccess { get }
    /// Called when the user changes something in the Calendar app.
    var onChange: (() -> Void)? { get set }
    /// Shows the macOS question, if it was not answered before.
    func requestAccess() async
    func calendars() -> [CalendarInfo]
    func events(from start: Date, to end: Date) -> [CalendarEvent]
}

/// Reads the calendars of this Mac. It never changes them.
@MainActor
final class MacCalendar: CalendarSource {
    var onChange: (() -> Void)?
    private var store = EKEventStore()
    private var observer: NSObjectProtocol?

    init() {
        observer = NotificationCenter.default.addObserver(
            forName: .EKEventStoreChanged,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.onChange?() }
        }
    }

    var access: CalendarAccess {
        switch EKEventStore.authorizationStatus(for: .event) {
        case .fullAccess: .granted
        // An app that may only add events can still ask to read them.
        case .notDetermined, .writeOnly: .notAsked
        default: .denied
        }
    }

    func requestAccess() async {
        // An error means the same as a no, which `access` reports.
        _ = try? await store.requestFullAccessToEvents()
        // A store made before the answer keeps seeing nothing.
        store = EKEventStore()
    }

    func calendars() -> [CalendarInfo] {
        store.calendars(for: .event).map { calendar in
            CalendarInfo(
                id: calendar.calendarIdentifier,
                title: calendar.title,
                account: calendar.source?.title ?? "",
                suggestedRole: role(of: calendar)
            )
        }
    }

    /// Holiday calendars have no type of their own, but usually this name.
    private func role(of calendar: EKCalendar) -> CalendarRole {
        if calendar.type == .birthday { return .birthdays }
        let isHolidays = calendar.title.localizedCaseInsensitiveContains("holiday")
        return isHolidays && !calendar.allowsContentModifications ? .holidays : .events
    }

    func events(from start: Date, to end: Date) -> [CalendarEvent] {
        let search = store.predicateForEvents(withStart: start, end: end, calendars: nil)
        return store.events(matching: search).compactMap { event in
            guard let start = event.startDate, let end = event.endDate, let calendar = event.calendar else {
                return nil
            }
            let declined =
                event.attendees?.contains { $0.isCurrentUser && $0.participantStatus == .declined } ?? false
            return CalendarEvent(
                // Every day of a repeating event has the same identifier.
                id: "\(event.eventIdentifier ?? "")|\(start.timeIntervalSince1970)",
                calendarID: calendar.calendarIdentifier,
                title: event.title ?? "",
                start: start,
                end: end,
                isAllDay: event.isAllDay,
                place: event.location ?? "",
                joinURL: MeetingLink.find(in: [event.url?.absoluteString, event.location, event.notes]),
                isOff: declined || event.status == .canceled,
                isBusy: event.availability != .free
            )
        }
    }
}

#if DEBUG
    /// Events from a JSON file, with times counted from the launch. Tests use it
    /// instead of the calendars of this Mac.
    @MainActor
    final class SampleCalendar: CalendarSource {
        private struct File: Decodable {
            struct Event: Decodable {
                var calendar: String
                var title: String
                /// Seconds from now, for meetings.
                var startsIn: TimeInterval?
                var lasts: TimeInterval?
                /// Days from today, for all-day events.
                var day: Int?
                var place: String?
                var link: String?
                var declined: Bool?
            }
            var access: CalendarAccess
            var refuses: Bool?
            var calendars: [CalendarInfo]
            var events: [Event]
        }

        var onChange: (() -> Void)?
        private(set) var access: CalendarAccess
        private let file: File
        private let launch = Date.now

        /// - Parameter path: nil gives an empty calendar that was not asked for yet.
        init(path: String?) {
            do {
                file =
                    try path.map {
                        try JSONDecoder().decode(File.self, from: Data(contentsOf: URL(filePath: $0)))
                    } ?? File(access: .notAsked, calendars: [], events: [])
            } catch {
                fatalError("Cannot load the sample calendar: \(error)")
            }
            access = file.access
        }

        func requestAccess() async { access = file.refuses == true ? .denied : .granted }

        func calendars() -> [CalendarInfo] { file.calendars }

        func events(from start: Date, to end: Date) -> [CalendarEvent] {
            let calendar = Calendar.autoupdatingCurrent
            return file.events.enumerated().map { index, event in
                let day = calendar.date(
                    byAdding: .day,
                    value: event.day ?? 0,
                    to: calendar.startOfDay(for: launch)
                )
                let start = event.day == nil ? launch + (event.startsIn ?? 0) : day ?? launch
                return CalendarEvent(
                    id: "\(index)|\(event.title)",
                    calendarID: event.calendar,
                    title: event.title,
                    start: start,
                    end: start + (event.day == nil ? event.lasts ?? 1800 : 86_399),
                    isAllDay: event.day != nil,
                    place: event.place ?? "",
                    joinURL: MeetingLink.find(in: [event.link]),
                    isOff: event.declined ?? false
                )
            }
        }
    }
#endif
