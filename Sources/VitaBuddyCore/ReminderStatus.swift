import Foundation

/// The status line at the top of the menu.
public enum ReminderStatus: Equatable, Sendable {
    /// Nil means until the user resumes.
    case paused(until: Date?)
    case waiting(Hold)
    /// Quiet hours. Nil means they never end.
    case quiet(until: Date?)
    case visiting
    case nothingOn
    case next(name: String, date: Date)

    /// Counts minutes when the next reminder is close, and gives a time when it is not.
    public func text(
        now: Date,
        calendar: Calendar = .autoupdatingCurrent,
        locale: Locale = .autoupdatingCurrent
    ) -> String {
        let style = Date.FormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone)
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: now) ?? now
        /// "15:30", "tomorrow at 07:00" or "Monday at 07:00".
        func moment(_ date: Date) -> String {
            let time = date.formatted(style.hour().minute())
            if calendar.isDate(date, inSameDayAs: now) { return time }
            if calendar.isDate(date, inSameDayAs: tomorrow) {
                return date == calendar.startOfDay(for: date) ? "tomorrow" : "tomorrow at \(time)"
            }
            return "\(date.formatted(style.weekday(.wide))) at \(time)"
        }

        switch self {
        case .paused(nil): return "Reminders paused"
        case .paused(let until?): return "Paused until \(moment(until))"
        case .waiting(let hold): return hold.status
        case .quiet(nil): return "Quiet hours"
        case .quiet(let until?): return "Quiet until \(moment(until))"
        case .visiting: return "Your buddy is here"
        case .nothingOn: return "No reminders are on"
        case .next(let name, let date):
            let minutes = max(Int((date.timeIntervalSince(now) / 60).rounded(.up)), 1)
            if minutes <= 120 { return "\(name) in \(minutes) \(minutes == 1 ? "minute" : "minutes")" }

            let time = date.formatted(style.hour().minute())
            if calendar.isDate(date, inSameDayAs: now) { return "\(name) at \(time)" }
            if calendar.isDate(date, inSameDayAs: tomorrow) { return "\(name) tomorrow at \(time)" }
            return "\(name) on \(date.formatted(style.weekday(.wide))) at \(time)"
        }
    }
}
