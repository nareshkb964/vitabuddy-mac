import Foundation

/// Saves everything the user sets up, on this Mac only.
public struct Store {
    static let remindersKey = "reminders"
    static let settingsKey = "settings"
    static let logKey = "dailyLog"
    static let pauseKey = "pause"
    static let seenAlertsKey = "seenCalendarAlerts"
    static let seenTasksKey = "seenTasks"
    /// Where version 0.1 kept the water interval.
    static let oldIntervalKey = "reminderIntervalMinutes"

    private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    /// An empty list is a valid choice and is returned as is.
    public func loadReminders() -> [Reminder] {
        if let reminders: [Reminder] = load(Self.remindersKey) { return reminders }
        let old = defaults.integer(forKey: Self.oldIntervalKey)
        return [Reminder.intervalChoices.contains(old) ? .water(intervalMinutes: old) : .water()]
    }

    public func save(_ reminders: [Reminder]) throws { try save(reminders, Self.remindersKey) }

    public func loadSettings() -> AppSettings { load(Self.settingsKey) ?? AppSettings() }

    public func save(_ settings: AppSettings) throws { try save(settings, Self.settingsKey) }

    public func loadLog() -> DailyLog { load(Self.logKey) ?? DailyLog() }

    public func save(_ log: DailyLog) throws { try save(log, Self.logKey) }

    /// Nil when reminders are running.
    public func loadPause() -> Pause? { load(Self.pauseKey) }

    public func save(_ pause: Pause?) throws {
        if let pause { try save(pause, Self.pauseKey) } else { defaults.removeObject(forKey: Self.pauseKey) }
    }

    /// Ids of calendar alerts already shown, and until when to remember them.
    public func loadSeenAlerts() -> [String: Date] { load(Self.seenAlertsKey) ?? [:] }

    public func save(seenAlerts: [String: Date]) throws { try save(seenAlerts, Self.seenAlertsKey) }

    /// The same for tasks from Apple Reminders.
    public func loadSeenTasks() -> [String: Date] { load(Self.seenTasksKey) ?? [:] }

    public func save(seenTasks: [String: Date]) throws { try save(seenTasks, Self.seenTasksKey) }

    /// Data that cannot be read is kept under another key instead of being overwritten.
    static func unreadableKey(_ key: String) -> String { "\(key).unreadable" }

    private func load<Value: Decodable>(_ key: String) -> Value? {
        guard let data = defaults.data(forKey: key) else { return nil }
        do {
            return try JSONDecoder().decode(Value.self, from: data)
        } catch {
            defaults.set(data, forKey: Self.unreadableKey(key))
            return nil
        }
    }

    private func save(_ value: some Encodable, _ key: String) throws {
        defaults.set(try JSONEncoder().encode(value), forKey: key)
    }
}
