import Foundation

/// All reminders are stopped.
public struct Pause: Codable, Equatable, Sendable {
    /// Nil means until the user resumes.
    public var until: Date?

    public init(until: Date? = nil) {
        self.until = until
    }
}

public enum PauseChoice: CaseIterable, Sendable {
    case halfHour
    case hour
    case twoHours
    case tomorrow
    case untilResumed

    public var title: String {
        switch self {
        case .halfHour: "For 30 Minutes"
        case .hour: "For 1 Hour"
        case .twoHours: "For 2 Hours"
        case .tomorrow: "Until Tomorrow"
        case .untilResumed: "Until I Resume"
        }
    }

    public func pause(now: Date, calendar: Calendar) -> Pause {
        switch self {
        case .halfHour: Pause(until: now.addingTimeInterval(30 * 60))
        case .hour: Pause(until: now.addingTimeInterval(60 * 60))
        case .twoHours: Pause(until: now.addingTimeInterval(120 * 60))
        case .tomorrow:
            Pause(until: calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now)))
        case .untilResumed: Pause()
        }
    }
}
