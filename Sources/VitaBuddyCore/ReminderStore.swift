import Foundation

/// Saves the user's reminders on this Mac.
public struct ReminderStore {
    static let key = "reminders"
    /// Unreadable data is moved here instead of being overwritten.
    static let unreadableKey = "reminders.unreadable"
    /// Where version 0.1 kept the water interval.
    static let oldIntervalKey = "reminderIntervalMinutes"

    private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    /// An empty list is a valid choice and is returned as is.
    public func load() -> [Reminder] {
        guard let data = defaults.data(forKey: Self.key) else { return [firstReminder] }
        do {
            return try JSONDecoder().decode([Reminder].self, from: data)
        } catch {
            defaults.set(data, forKey: Self.unreadableKey)
            return [firstReminder]
        }
    }

    public func save(_ reminders: [Reminder]) throws {
        defaults.set(try JSONEncoder().encode(reminders), forKey: Self.key)
    }

    private var firstReminder: Reminder {
        let old = defaults.integer(forKey: Self.oldIntervalKey)
        return Reminder.intervalChoices.contains(old) ? .water(intervalMinutes: old) : .water()
    }
}
