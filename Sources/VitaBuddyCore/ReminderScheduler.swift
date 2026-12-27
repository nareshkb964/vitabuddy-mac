import Foundation

/// Works out which reminder is due and when. Callers pass the current date in,
/// so there is no hidden clock.
///
/// There is one character, so reminders take turns. One that comes due during
/// a visit keeps its past due date and waits; the longest-waiting goes first.
public struct ReminderScheduler: Sendable {
    public struct Item: Equatable, Sendable {
        public var id: UUID
        public var schedule: Schedule
        /// Replaces the schedule's interval, in seconds. Tests use it.
        public var interval: TimeInterval?
        /// Set once the daily goal is reached.
        public var restsUntil: Date?
        /// Quiet hours this reminder keeps to.
        public var quiet: DayWindow?

        public init(
            id: UUID,
            schedule: Schedule,
            interval: TimeInterval? = nil,
            restsUntil: Date? = nil,
            quiet: DayWindow? = nil
        ) {
            self.id = id
            self.schedule = schedule
            self.interval = interval
            self.restsUntil = restsUntil
            self.quiet = quiet
        }
    }

    public struct Upcoming: Equatable, Sendable {
        public var id: UUID
        public var date: Date
    }

    public private(set) var pause: Pause?
    public var isPaused: Bool { pause != nil }
    /// Quiet time between one visit and the next.
    private let gap: TimeInterval
    private let calendar: Calendar
    private var items: [Item] = []
    private var dueDates: [UUID: Date] = [:]
    /// Reminders the user asked to see again soon, whatever their schedule says.
    private var snoozed: Set<UUID> = []
    private var visiting: UUID?
    private var earliestVisit = Date.distantPast

    public init(gap: TimeInterval = 5, calendar: Calendar = .autoupdatingCurrent) {
        self.gap = gap
        self.calendar = calendar
    }

    /// The reminder that goes next, with its own due date. Ties follow list order.
    public var next: Upcoming? {
        items
            .compactMap { item in dueDates[item.id].map { Upcoming(id: item.id, date: $0) } }
            .min { $0.date < $1.date }
    }

    /// When to call `due(now:)` again. Nil during a visit or with nothing to do.
    /// While paused, this is the end of the pause.
    public var wakeDate: Date? {
        guard visiting == nil else { return nil }
        if let pause { return pause.until }
        guard let next else { return nil }
        return max(next.date, earliestVisit)
    }

    /// The reminder to show now, if any. Those that came due while the Mac
    /// slept and no longer fit their schedule move on to their next time.
    public mutating func due(now: Date) -> UUID? {
        if let until = pause?.until, now >= until { resume(now: now) }
        while let wakeDate, now >= wakeDate, let next, let item = items.first(where: { $0.id == next.id }) {
            let isQuiet = item.quiet?.contains(now, calendar: calendar) ?? false
            let fits =
                snoozed.contains(item.id) || item.schedule.allows(now, dueAt: next.date, calendar: calendar)
            if fits, !isQuiet {
                return item.id
            }
            restart(item, now: now)
        }
        return nil
    }

    /// Takes the reminders that are switched on. Those that are new or have a
    /// new schedule start afresh; the others keep their countdown.
    public mutating func update(_ newItems: [Item], now: Date) {
        // A rest that is over makes no difference any more.
        let old = items.map { item in
            var item = item
            if let rest = item.restsUntil, rest <= now { item.restsUntil = nil }
            return item
        }
        items = newItems
        dueDates = dueDates.filter { id, _ in newItems.contains { $0.id == id } }
        snoozed = snoozed.filter { id in newItems.contains { $0.id == id } }
        for item in newItems where !old.contains(item) {
            restart(item, now: now)
        }
    }

    public mutating func visitStarted(_ id: UUID) {
        visiting = id
        dueDates[id] = nil
        snoozed.remove(id)
    }

    /// Plans the visited reminder's next time, counted from now.
    ///
    /// - Parameter snooze: come back after this many seconds instead.
    public mutating func visitEnded(now: Date, snooze: TimeInterval? = nil) {
        guard let id = visiting else { return }
        visiting = nil
        earliestVisit = now.addingTimeInterval(gap)
        guard let item = items.first(where: { $0.id == id }) else { return }
        restart(item, now: now)
        guard let snooze, !isPaused else { return }
        let date = now.addingTimeInterval(snooze)
        if item.quiet?.contains(date, calendar: calendar) != true {
            dueDates[id] = date
            snoozed.insert(id)
        }
    }

    /// The character was here for something else, such as a meeting.
    public mutating func otherVisitEnded(now: Date) {
        earliestVisit = now.addingTimeInterval(gap)
    }

    /// The visit was cut short, so the reminder is still due.
    public mutating func visitInterrupted(now: Date) {
        guard let id = visiting else { return }
        visitEnded(now: now)
        if !isPaused, items.contains(where: { $0.id == id }) { dueDates[id] = now }
    }

    public mutating func pause(_ pause: Pause = Pause()) {
        self.pause = pause
        dueDates = [:]
        snoozed = []
    }

    /// Starts every reminder afresh.
    public mutating func resume(now: Date) {
        guard isPaused else { return }
        pause = nil
        replan(now: now)
    }

    /// Works out every date again, for example after the time zone changed.
    public mutating func replan(now: Date) {
        for item in items { restart(item, now: now) }
    }

    private mutating func restart(_ item: Item, now: Date) {
        guard !isPaused, visiting != item.id else { return }
        snoozed.remove(item.id)
        dueDates[item.id] = nextDate(for: item, from: max(now, item.restsUntil ?? now))
    }

    /// The schedule's next date outside quiet hours. A date inside them is
    /// skipped, and the reminder starts afresh when they end.
    private func nextDate(for item: Item, from start: Date) -> Date? {
        var start = start
        // Quiet hours and the schedule both repeat every week, so a reminder
        // that found no gap by now never will.
        for _ in 0..<16 {
            guard let date = item.schedule.next(from: start, interval: item.interval, calendar: calendar)
            else { return nil }
            guard let quiet = item.quiet, quiet.contains(date, calendar: calendar) else { return date }
            guard let end = quiet.end(after: date, calendar: calendar) else { return nil }
            start = end
        }
        return nil
    }
}
