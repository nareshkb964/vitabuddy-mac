import Foundation

/// Counts today's yes answers. A new day starts from zero.
public struct DailyLog: Codable, Equatable, Sendable {
    private var day = Date.distantPast
    private var counts: [String: Int] = [:]

    public init() {}

    public func count(for id: UUID, now: Date, calendar: Calendar) -> Int {
        calendar.isDate(day, inSameDayAs: now) ? counts[id.uuidString] ?? 0 : 0
    }

    public mutating func add(_ id: UUID, now: Date, calendar: Calendar) {
        if !calendar.isDate(day, inSameDayAs: now) { counts = [:] }
        day = now
        counts[id.uuidString, default: 0] += 1
    }
}

extension Reminder {
    /// "3 of 8", or nil without a goal.
    public func progress(count: Int) -> String? {
        dailyGoal > 0 ? "\(count) of \(dailyGoal)" : nil
    }

    /// When the reminder may come again after reaching its goal, or nil if it has not.
    public func restsUntil(count: Int, now: Date, calendar: Calendar) -> Date? {
        guard dailyGoal > 0, stopsAtGoal, count >= dailyGoal else { return nil }
        return calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now))
    }
}
