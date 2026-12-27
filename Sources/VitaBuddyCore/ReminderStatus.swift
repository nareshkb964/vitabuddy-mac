import Foundation

/// The status line at the top of the menu.
public enum ReminderStatus {
    public static func text(nextFire: Date?, isPaused: Bool, now: Date) -> String {
        if isPaused { return "Reminders paused" }
        guard let nextFire else { return "Your buddy is here" }
        let minutes = Int((nextFire.timeIntervalSince(now) / 60).rounded(.up))
        return minutes <= 1 ? "Next reminder in 1 minute" : "Next reminder in \(minutes) minutes"
    }
}
