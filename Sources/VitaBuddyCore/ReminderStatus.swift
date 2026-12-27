import Foundation

/// The status line at the top of the menu.
public enum ReminderStatus: Equatable, Sendable {
    case paused
    case visiting
    case nothingOn
    case next(name: String, date: Date)

    public func text(now: Date) -> String {
        switch self {
        case .paused: return "Reminders paused"
        case .visiting: return "Your buddy is here"
        case .nothingOn: return "No reminders are on"
        case .next(let name, let date):
            let minutes = max(Int((date.timeIntervalSince(now) / 60).rounded(.up)), 1)
            return "\(name) in \(minutes) \(minutes == 1 ? "minute" : "minutes")"
        }
    }
}
