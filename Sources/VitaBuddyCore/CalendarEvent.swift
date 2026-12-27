import Foundation

/// Whether macOS lets the app read the calendar, or Apple Reminders.
public enum CalendarAccess: String, Codable, Sendable {
    case notAsked
    case granted
    case denied
}

/// What the events of one calendar are for.
public enum CalendarRole: String, Codable, CaseIterable, Sendable {
    case events
    case holidays
    case birthdays
    case off
}

/// One of the calendars in the Calendar app.
public struct CalendarInfo: Codable, Equatable, Identifiable, Sendable {
    public var id: String
    public var title: String
    /// Such as "iCloud" or "Google".
    public var account: String
    /// A guess, until the user picks another one.
    public var suggestedRole: CalendarRole

    public init(id: String, title: String, account: String, suggestedRole: CalendarRole) {
        self.id = id
        self.title = title
        self.account = account
        self.suggestedRole = suggestedRole
    }
}

/// The parts of a calendar event the app needs.
public struct CalendarEvent: Equatable, Identifiable, Sendable {
    /// Each day of a repeating event needs its own.
    public var id: String
    public var calendarID: String
    public var title: String
    public var start: Date
    public var end: Date
    public var isAllDay: Bool
    public var place: String
    public var joinURL: URL?
    /// Cancelled, or declined by the user.
    public var isOff: Bool
    /// Shown as busy, not as free.
    public var isBusy: Bool

    public init(
        id: String,
        calendarID: String,
        title: String,
        start: Date,
        end: Date,
        isAllDay: Bool = false,
        place: String = "",
        joinURL: URL? = nil,
        isOff: Bool = false,
        isBusy: Bool = true
    ) {
        self.id = id
        self.calendarID = calendarID
        self.title = title
        self.start = start
        self.end = end
        self.isAllDay = isAllDay
        self.place = place
        self.joinURL = joinURL
        self.isOff = isOff
        self.isBusy = isBusy
    }
}

/// Finds the link that opens a video meeting.
public enum MeetingLink {
    /// Each service's sites, and how the path of a meeting starts. The path
    /// keeps help pages and the like out.
    private static let services: [(host: String, paths: [String])] = [
        ("zoom.us", ["/j/", "/my/", "/w/", "/s/"]),
        ("meet.google.com", ["/"]),
        ("teams.microsoft.com", ["/l/meetup-join/", "/meet/"]),
        ("teams.live.com", ["/meet/"]),
        ("webex.com", ["/meet/", "/join/", "/wbxmjs/", "/webappng/"]),
    ]

    /// - Parameter texts: where to look, best place first, such as the event's link, place and notes.
    public static func find(in texts: [String?]) -> URL? {
        texts.lazy.compactMap(\.self).flatMap(links).first(where: isMeeting)
    }

    private static func links(in text: String) -> [URL] {
        guard let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue)
        else { return [] }
        return detector.matches(in: text, range: NSRange(text.startIndex..., in: text)).compactMap(\.url)
    }

    private static func isMeeting(_ url: URL) -> Bool {
        // Anyone can send an invitation, so only secure links to known sites count.
        guard url.scheme?.lowercased() == "https", let host = url.host()?.lowercased() else { return false }
        return services.contains { service in
            (host == service.host || host.hasSuffix(".\(service.host)"))
                && service.paths.contains { url.path().hasPrefix($0) && url.path().count > $0.count }
        }
    }
}
