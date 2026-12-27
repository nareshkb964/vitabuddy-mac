import Foundation

/// User choices that survive a restart.
public struct SettingsStore {
    public static let intervalChoices = [15, 30, 45, 60, 90, 120]
    public static let defaultInterval = 60
    static let intervalKey = "reminderIntervalMinutes"

    private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    /// Falls back to the default when the stored value is missing or not on the menu.
    public var intervalMinutes: Int {
        get {
            let stored = defaults.integer(forKey: Self.intervalKey)
            return Self.intervalChoices.contains(stored) ? stored : Self.defaultInterval
        }
        nonmutating set { defaults.set(newValue, forKey: Self.intervalKey) }
    }
}
