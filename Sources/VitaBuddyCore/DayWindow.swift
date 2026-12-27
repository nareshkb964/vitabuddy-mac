import Foundation

/// A part of the day on certain days, such as 22:00 to 07:00 on weekdays.
/// Times are minutes after midnight.
public struct DayWindow: Codable, Equatable, Sendable {
    /// Weekday numbers as in `Calendar`: 1 is Sunday, 7 is Saturday.
    public var days: Set<Int>
    public var start: Int
    /// Not part of the window. May be past midnight. Equal to `start` means the whole day.
    public var end: Int

    public init(days: Set<Int>, start: Int, end: Int) {
        self.days = days
        self.start = start
        self.end = end
    }

    public func contains(_ date: Date, calendar: Calendar) -> Bool {
        let parts = calendar.dateComponents([.weekday, .hour, .minute], from: date)
        guard let weekday = parts.weekday, let hour = parts.hour, let minute = parts.minute else {
            return false
        }
        guard start != end else { return days.contains(weekday) }
        let time = hour * 60 + minute
        if start < end { return days.contains(weekday) && (start..<end).contains(time) }
        // Past midnight, the hours still belong to the day they started on.
        if time >= start { return days.contains(weekday) }
        return time < end && days.contains(weekday == 1 ? 7 : weekday - 1)
    }

    /// When the window that `date` is in is over: `date` itself if it is in
    /// none, or nil if the window never ends.
    public func end(after date: Date, calendar: Calendar) -> Date? {
        var date = date
        // One window can lead straight into the next, but after a week it repeats.
        for _ in 0...8 {
            guard contains(date, calendar: calendar) else { return date }
            let minutes = start == end ? 0 : end
            let time = DateComponents(hour: minutes / 60, minute: minutes % 60, second: 0)
            guard let next = calendar.nextDate(after: date, matching: time, matchingPolicy: .nextTime)
            else { return nil }
            date = next
        }
        return nil
    }
}
