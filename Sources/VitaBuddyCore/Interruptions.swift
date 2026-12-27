import Foundation

/// Time in which reminders are skipped, not saved up.
public struct QuietHours: Codable, Equatable, Sendable {
    public var isOn = false
    public var window = DayWindow(days: Schedule.everyDay, start: 22 * 60, end: 7 * 60)

    public init() {}

    /// Nil while switched off.
    public var active: DayWindow? { isOn ? window : nil }
}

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

/// Why now is a bad moment. Reminders wait until it is over.
public enum Hold: String, CaseIterable, Sendable {
    case camera
    case microphone
    /// The screen is locked.
    case locked
    /// Nobody has touched the keyboard or mouse for a while.
    case away
    /// The calendar shows a meeting. The camera and microphone may be off.
    case meeting

    /// Whether it also sends away a character that is already here. Not
    /// touching the Mac while the question shows is just a slow answer.
    public var endsVisit: Bool { self != .away && self != .meeting }

    public var status: String {
        switch self {
        case .camera: "Waiting: camera in use"
        case .microphone: "Waiting: microphone in use"
        case .locked, .away: "Waiting until you’re back"
        case .meeting: "Waiting: in a meeting"
        }
    }
}

extension AppSettings {
    /// Whether the user wants reminders to wait for this.
    public func waits(for hold: Hold) -> Bool {
        switch hold {
        case .camera: waitsForCamera
        case .microphone: waitsForMicrophone
        case .locked, .away: waitsWhenAway
        case .meeting: calendar.isOn && calendar.waitsDuringMeetings
        }
    }
}

/// Decides whether a due reminder may come. After a call it waits a little
/// longer, so the character does not appear the second the call ends.
public struct HoldGate: Sendable {
    private let grace: TimeInterval
    private var wasHeld = false
    private var opensAt: Date?

    public init(grace: TimeInterval = 30) {
        self.grace = grace
    }

    /// Call when a reminder is due, and again every few seconds until it returns true.
    public mutating func opens(isHeld: Bool, now: Date) -> Bool {
        if isHeld {
            wasHeld = true
            opensAt = nil
            return false
        }
        guard wasHeld else { return true }
        let date = opensAt ?? now.addingTimeInterval(grace)
        opensAt = date
        guard now >= date else { return false }
        wasHeld = false
        opensAt = nil
        return true
    }
}
