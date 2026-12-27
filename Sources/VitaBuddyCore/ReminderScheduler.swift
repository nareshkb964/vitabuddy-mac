import Foundation

/// Works out which reminder is due and when. Callers pass the current date in,
/// so there is no hidden clock.
///
/// There is one character, so reminders take turns. One that comes due during
/// a visit keeps its past due date and waits; the longest-waiting goes first.
public struct ReminderScheduler: Sendable {
    public struct Item: Equatable, Sendable {
        public var id: UUID
        public var interval: TimeInterval

        public init(id: UUID, interval: TimeInterval) {
            self.id = id
            self.interval = interval
        }
    }

    public struct Upcoming: Equatable, Sendable {
        public var id: UUID
        public var date: Date
    }

    public private(set) var isPaused = false
    /// Quiet time between one visit and the next.
    private let gap: TimeInterval
    private var items: [Item] = []
    private var dueDates: [UUID: Date] = [:]
    private var visiting: UUID?
    private var earliestVisit = Date.distantPast

    public init(gap: TimeInterval = 5) {
        self.gap = gap
    }

    /// The reminder that goes next, with its own due date. Ties follow list order.
    public var next: Upcoming? {
        items
            .compactMap { item in dueDates[item.id].map { Upcoming(id: item.id, date: $0) } }
            .min { $0.date < $1.date }
    }

    /// When to call `due(now:)` again. Nil while paused, during a visit, or with nothing to do.
    public var wakeDate: Date? {
        guard visiting == nil, let next else { return nil }
        return max(next.date, earliestVisit)
    }

    public func due(now: Date) -> UUID? {
        guard let wakeDate, now >= wakeDate else { return nil }
        return next?.id
    }

    /// Takes the reminders that are switched on. Those that are new or have a
    /// new interval start a full countdown; the others keep theirs.
    public mutating func update(_ newItems: [Item], now: Date) {
        let old = items
        items = newItems
        dueDates = dueDates.filter { id, _ in newItems.contains { $0.id == id } }
        for item in newItems where !old.contains(item) {
            restart(item, now: now)
        }
    }

    public mutating func visitStarted(_ id: UUID) {
        visiting = id
        dueDates[id] = nil
    }

    /// Starts a full new interval for the visited reminder, counted from now.
    public mutating func visitEnded(now: Date) {
        guard let id = visiting else { return }
        visiting = nil
        earliestVisit = now.addingTimeInterval(gap)
        if let item = items.first(where: { $0.id == id }) { restart(item, now: now) }
    }

    public mutating func pause() {
        isPaused = true
        dueDates = [:]
    }

    /// Starts a full new interval for every reminder.
    public mutating func resume(now: Date) {
        guard isPaused else { return }
        isPaused = false
        for item in items { restart(item, now: now) }
    }

    private mutating func restart(_ item: Item, now: Date) {
        guard !isPaused, visiting != item.id else { return }
        dueDates[item.id] = now.addingTimeInterval(item.interval)
    }
}
