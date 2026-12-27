import Foundation

/// Works out when the next reminder is due. Callers pass the current date in,
/// so there is no hidden clock.
public struct ReminderScheduler: Sendable {
    public private(set) var interval: TimeInterval
    public private(set) var isPaused = false
    /// Nil while paused or while the character is visiting.
    public private(set) var nextFire: Date?
    private var isVisiting = false

    public init(interval: TimeInterval, now: Date) {
        self.interval = interval
        restart(now: now)
    }

    public func isDue(now: Date) -> Bool {
        nextFire.map { now >= $0 } ?? false
    }

    /// Stops the countdown while the character is on screen.
    public mutating func visitStarted() {
        isVisiting = true
        nextFire = nil
    }

    /// Starts a full new interval, counted from when the character left.
    public mutating func visitEnded(now: Date) {
        isVisiting = false
        restart(now: now)
    }

    public mutating func pause() {
        isPaused = true
        nextFire = nil
    }

    public mutating func resume(now: Date) {
        guard isPaused else { return }
        isPaused = false
        restart(now: now)
    }

    public mutating func setInterval(_ interval: TimeInterval, now: Date) {
        self.interval = interval
        restart(now: now)
    }

    private mutating func restart(now: Date) {
        nextFire = isPaused || isVisiting ? nil : now.addingTimeInterval(interval)
    }
}
