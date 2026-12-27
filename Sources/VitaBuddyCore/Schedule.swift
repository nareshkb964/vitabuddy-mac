import Foundation

/// When a reminder may come. Times of day are minutes after midnight.
public struct Schedule: Codable, Equatable, Sendable {
    public enum Mode: String, Codable, CaseIterable, Sendable {
        case interval
        case times
    }

    public static let everyDay = Set(1...7)
    public static let weekdays = Set(2...6)
    public static let weekend: Set<Int> = [1, 7]

    public var mode = Mode.interval
    public var intervalMinutes = 60 {
        didSet { intervalMinutes = Reminder.clampedInterval(intervalMinutes) }
    }
    /// Used in `times` mode.
    public var times = [9 * 60]
    /// Weekday numbers as in `Calendar`: 1 is Sunday, 7 is Saturday.
    public var days = Schedule.everyDay
    /// Limits `interval` mode to part of the day. The end may be past midnight.
    public var hasActiveHours = false
    public var activeStart = 9 * 60
    public var activeEnd = 21 * 60

    public init(mode: Mode = .interval, intervalMinutes: Int = 60) {
        self.mode = mode
        self.intervalMinutes = Reminder.clampedInterval(intervalMinutes)
    }

    public init(from decoder: any Decoder) throws {
        self.init()
        let values = try decoder.container(keyedBy: CodingKeys.self)
        mode = values.lenient(.mode) ?? mode
        intervalMinutes = Reminder.clampedInterval(values.lenient(.intervalMinutes) ?? intervalMinutes)
        times = values.lenient(.times) ?? times
        days = values.lenient(.days) ?? days
        hasActiveHours = values.lenient(.hasActiveHours) ?? hasActiveHours
        activeStart = values.lenient(.activeStart) ?? activeStart
        activeEnd = values.lenient(.activeEnd) ?? activeEnd
    }

    /// The first moment the reminder may come, counting from `start`.
    /// Nil when no day or no time is chosen.
    ///
    /// - Parameter interval: replaces `intervalMinutes`, in seconds. Tests use it.
    public func next(from start: Date, interval: TimeInterval? = nil, calendar: Calendar) -> Date? {
        switch mode {
        case .times:
            return upcoming(times, from: start, calendar: calendar)
        case .interval:
            let date = start.addingTimeInterval(interval ?? TimeInterval(intervalMinutes * 60))
            if allows(date, calendar: calendar) { return date }
            // Not allowed then, so come as soon as it is.
            return upcoming([hasActiveHours ? activeStart : 0], from: date, calendar: calendar)
        }
    }

    /// Whether a reminder that was due earlier should still come now. After a
    /// night asleep, yesterday's reminders should not.
    public func allows(_ now: Date, dueAt due: Date, calendar: Calendar) -> Bool {
        switch mode {
        case .times: calendar.isDate(now, inSameDayAs: due)
        case .interval: allows(now, calendar: calendar)
        }
    }

    private func allows(_ date: Date, calendar: Calendar) -> Bool {
        let parts = calendar.dateComponents([.weekday, .hour, .minute], from: date)
        guard let weekday = parts.weekday, let hour = parts.hour, let minute = parts.minute else {
            return false
        }
        guard hasActiveHours, activeStart != activeEnd else { return days.contains(weekday) }
        let time = hour * 60 + minute
        if activeStart < activeEnd {
            return days.contains(weekday) && (activeStart..<activeEnd).contains(time)
        }
        // Past midnight, the hours still belong to the day they started on.
        if time >= activeStart { return days.contains(weekday) }
        return time < activeEnd && days.contains(weekday == 1 ? 7 : weekday - 1)
    }

    private func upcoming(_ times: [Int], from start: Date, calendar: Calendar) -> Date? {
        let today = calendar.startOfDay(for: start)
        for offset in 0...7 {
            guard let day = calendar.date(byAdding: .day, value: offset, to: today),
                days.contains(calendar.component(.weekday, from: day))
            else { continue }
            let match = times.sorted().lazy
                .compactMap { calendar.date(bySettingHour: $0 / 60, minute: $0 % 60, second: 0, of: day) }
                .first { $0 >= start }
            if let match { return match }
        }
        return nil
    }
}

extension KeyedDecodingContainer {
    /// Nil when the value is missing or not understood, for example because a
    /// newer version wrote it. One odd value should not lose the whole list.
    func lenient<Value: Decodable>(_ key: Key) -> Value? {
        (try? decodeIfPresent(Value.self, forKey: key)) ?? nil
    }
}

extension Schedule {
    /// "15 minutes", "1 hour" or "1½ hours".
    public static func text(minutes: Int) -> String {
        switch (minutes / 60, minutes % 60) {
        case (0, 1): "1 minute"
        case (1, 0): "1 hour"
        case (let hours, 0): "\(hours) hours"
        case (let hours, 30) where hours > 0: "\(hours)½ hours"
        default: "\(minutes) minutes"
        }
    }

    /// Short description for the list of reminders.
    public var summary: String {
        if days.isEmpty { return "No days chosen" }
        switch mode {
        case .interval:
            return intervalMinutes == 60 ? "Every hour" : "Every \(Self.text(minutes: intervalMinutes))"
        case .times:
            switch times.count {
            case 0: return "No times chosen"
            case 1: return "Once a day"
            default: return "\(times.count) times a day"
            }
        }
    }
}
