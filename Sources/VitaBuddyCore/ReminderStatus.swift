import Foundation

/// The status line at the top of the menu.
public enum ReminderStatus: Equatable, Sendable {
    case paused
    case visiting
    case nothingOn
    case next(name: String, date: Date)

    /// Counts minutes when the next reminder is close, and gives a time when it is not.
    public func text(
        now: Date,
        calendar: Calendar = .autoupdatingCurrent,
        locale: Locale = .autoupdatingCurrent
    ) -> String {
        switch self {
        case .paused: return "Reminders paused"
        case .visiting: return "Your buddy is here"
        case .nothingOn: return "No reminders are on"
        case .next(let name, let date):
            let minutes = max(Int((date.timeIntervalSince(now) / 60).rounded(.up)), 1)
            if minutes <= 120 { return "\(name) in \(minutes) \(minutes == 1 ? "minute" : "minutes")" }

            let style = Date.FormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone)
            let time = date.formatted(style.hour().minute())
            if calendar.isDate(date, inSameDayAs: now) { return "\(name) at \(time)" }
            let tomorrow = calendar.date(byAdding: .day, value: 1, to: now) ?? now
            if calendar.isDate(date, inSameDayAs: tomorrow) { return "\(name) tomorrow at \(time)" }
            return "\(name) on \(date.formatted(style.weekday(.wide))) at \(time)"
        }
    }
}
