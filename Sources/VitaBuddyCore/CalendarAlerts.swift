import Foundation

/// What the user wants from the calendar.
public struct CalendarSettings: Codable, Equatable, Sendable {
    public static let leadRange = 1...60
    public static let birthdayNotice = [0, 1, 3, 7, 14]

    public var isOn = false
    /// Only the calendars whose role the user changed, by their id.
    public var roles: [String: CalendarRole] = [:]
    public var remindsOfMeetings = true
    /// Minutes before a meeting.
    public var firstLead = 5
    public var hasSecondLead = false
    public var secondLead = 1
    public var allowsInQuietHours = false
    /// Whether the other reminders wait during a meeting.
    public var waitsDuringMeetings = true
    /// When to tell about holidays, birthdays and all-day events, in minutes after midnight.
    public var dayTime = 9 * 60
    public var tellsHolidays = true
    public var tellsHolidayEve = true
    /// Whether the other reminders take holidays off.
    public var restsOnHolidays = false
    public var tellsBirthdays = true
    /// An extra notice this many days early. 0 means none.
    public var birthdayDaysBefore = 0
    public var tellsAllDayEvents = true
    /// Nil follows the sound chosen for the whole app.
    public var sound: SoundStyle?
    public var tone: Tone?

    public init() {}

    public init(from decoder: any Decoder) throws {
        self.init()
        let values = try decoder.container(keyedBy: CodingKeys.self)
        isOn = values.lenient(.isOn) ?? isOn
        roles = values.lenient(.roles) ?? roles
        remindsOfMeetings = values.lenient(.remindsOfMeetings) ?? remindsOfMeetings
        firstLead = values.lenient(.firstLead) ?? firstLead
        hasSecondLead = values.lenient(.hasSecondLead) ?? hasSecondLead
        secondLead = values.lenient(.secondLead) ?? secondLead
        allowsInQuietHours = values.lenient(.allowsInQuietHours) ?? allowsInQuietHours
        waitsDuringMeetings = values.lenient(.waitsDuringMeetings) ?? waitsDuringMeetings
        dayTime = values.lenient(.dayTime) ?? dayTime
        tellsHolidays = values.lenient(.tellsHolidays) ?? tellsHolidays
        tellsHolidayEve = values.lenient(.tellsHolidayEve) ?? tellsHolidayEve
        restsOnHolidays = values.lenient(.restsOnHolidays) ?? restsOnHolidays
        tellsBirthdays = values.lenient(.tellsBirthdays) ?? tellsBirthdays
        birthdayDaysBefore = values.lenient(.birthdayDaysBefore) ?? birthdayDaysBefore
        tellsAllDayEvents = values.lenient(.tellsAllDayEvents) ?? tellsAllDayEvents
        sound = values.lenient(.sound)
        tone = values.lenient(.tone)
    }

    public func role(of calendar: CalendarInfo) -> CalendarRole {
        roles[calendar.id] ?? calendar.suggestedRole
    }
}

/// One time the character comes because of the calendar.
public struct CalendarAlert: Equatable, Identifiable, Sendable {
    public enum Kind: String, Sendable {
        case meeting
        case holiday
        case birthday
        case allDay
    }

    public var id: String
    public var kind: Kind
    public var event: CalendarEvent
    public var date: Date
    /// From then on it is too late to be useful.
    public var expires: Date
}

/// Hands out calendar alerts when they are due, each one once.
public struct Agenda: Sendable {
    private let calendar: Calendar
    private var settings = CalendarSettings()
    private var meetings: [CalendarEvent] = []
    private var holidays: [CalendarEvent] = []
    private var alerts: [CalendarAlert] = []
    /// "Remind me at the start" and the like.
    private var postponed: [CalendarAlert] = []
    /// Alerts already shown, and until when to remember them. Holds no titles.
    public private(set) var seen: [String: Date]

    public init(calendar: Calendar = .autoupdatingCurrent, seen: [String: Date] = [:]) {
        self.calendar = calendar
        self.seen = seen
    }

    /// - Parameter roles: by calendar id. Events of other calendars are left out.
    public mutating func update(
        events: [CalendarEvent],
        roles: [String: CalendarRole],
        settings: CalendarSettings,
        now: Date
    ) {
        self.settings = settings
        // The same event is often in two calendars. Prefer the one with a link.
        var known: Set<String> = []
        func chosen(_ role: CalendarRole, allDay: Bool) -> [CalendarEvent] {
            events
                .filter { roles[$0.calendarID] == role && $0.isAllDay == allDay && !$0.isOff }
                .sorted { ($0.start, $0.joinURL == nil ? 1 : 0) < ($1.start, $1.joinURL == nil ? 1 : 0) }
                .filter {
                    known.insert("\(role)|\($0.title.lowercased())|\($0.start.timeIntervalSince1970)")
                        .inserted
                }
        }
        meetings = chosen(.events, allDay: false)
        holidays = chosen(.holidays, allDay: true)

        alerts = []
        if settings.remindsOfMeetings {
            alerts += meetings.flatMap(meetingAlerts)
        }
        if settings.tellsHolidays {
            alerts += holidays.flatMap { dayAlerts(.holiday, $0, early: settings.tellsHolidayEve ? 1 : 0) }
        }
        if settings.tellsBirthdays {
            alerts += chosen(.birthdays, allDay: true)
                .flatMap { dayAlerts(.birthday, $0, early: settings.birthdayDaysBefore) }
        }
        if settings.tellsAllDayEvents {
            alerts += chosen(.events, allDay: true).flatMap { dayAlerts(.allDay, $0, early: 0) }
        }
        alerts.sort { $0.date < $1.date }
        postponed.removeAll { alert in !alerts.contains { $0.event.id == alert.event.id } }
        seen = seen.filter { $0.value > now }
    }

    // MARK: - Alerts

    private var pending: [CalendarAlert] {
        (postponed + alerts.filter { seen[$0.id] == nil }).sorted { $0.date < $1.date }
    }

    /// When to call `due(now:)` again.
    public func wakeDate(now: Date) -> Date? {
        pending.first { $0.expires > now }?.date
    }

    /// Everything to show now, longest waiting first.
    public func due(now: Date) -> [CalendarAlert] {
        pending.filter { $0.date <= now && now < $0.expires }
    }

    /// Call when an alert is shown. Earlier ones for the same event are done
    /// too, for example when the Mac was asleep for both.
    public mutating func markSeen(_ alert: CalendarAlert, now: Date) {
        postponed.removeAll { $0.id == alert.id }
        for other in alerts where other.event.id == alert.event.id && other.date <= max(now, alert.date) {
            // A day longer, in case the clock changes.
            seen[other.id] = other.expires.addingTimeInterval(86_400)
        }
    }

    /// Shows an alert again later, unless it is too late by then.
    public mutating func postpone(_ alert: CalendarAlert, until date: Date) {
        var alert = alert
        alert.date = date
        postponed.removeAll { $0.id == alert.id }
        postponed.append(alert)
    }

    // MARK: - Now

    public func isInMeeting(now: Date) -> Bool {
        meetings.contains { $0.isBusy && $0.start <= now && now < $0.end }
    }

    public func isHoliday(now: Date) -> Bool {
        holidays.contains { $0.start <= now && now < $0.end }
    }

    /// The next meeting today.
    public func nextMeeting(now: Date) -> CalendarEvent? {
        meetings.first { $0.start > now && calendar.isDate($0.start, inSameDayAs: now) }
    }

    // MARK: - Planning

    private func meetingAlerts(_ event: CalendarEvent) -> [CalendarAlert] {
        let leads = [settings.firstLead] + (settings.hasSecondLead ? [settings.secondLead] : [])
        // Five minutes in, everybody knows. A very short event ends before that.
        let expires = min(
            event.start.addingTimeInterval(300),
            max(event.end, event.start.addingTimeInterval(60))
        )
        return leads.enumerated().map { index, minutes in
            CalendarAlert(
                id: "\(event.id)|\(index)",
                kind: .meeting,
                event: event,
                date: event.start.addingTimeInterval(TimeInterval(-minutes * 60)),
                expires: expires
            )
        }
    }

    /// One on the first day, and one some days early.
    private func dayAlerts(_ kind: CalendarAlert.Kind, _ event: CalendarEvent, early: Int) -> [CalendarAlert]
    {
        Set([0, early]).sorted().compactMap { days in
            let first = calendar.startOfDay(for: event.start)
            guard let day = calendar.date(byAdding: .day, value: -days, to: first),
                let next = calendar.date(byAdding: .day, value: 1, to: day),
                let date = calendar.date(
                    bySettingHour: settings.dayTime / 60,
                    minute: settings.dayTime % 60,
                    second: 0,
                    of: day
                )
            else { return nil }
            return CalendarAlert(
                id: "\(event.id)|\(days == 0 ? "day" : "early")",
                kind: kind,
                event: event,
                date: date,
                expires: next
            )
        }
    }
}
