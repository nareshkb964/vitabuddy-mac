import Foundation
import VitaBuddyCore

/// Test overrides read from the command line. Release builds ignore all of them.
struct LaunchOptions {
    var timing = BuddyDirector.Timing()
    /// Replaces the walking time worked out from the distance.
    var walk: TimeInterval?
    /// How soon "Later" comes back.
    var later: TimeInterval = 600
    /// Quiet time between visits.
    var gap: TimeInterval = 5
    /// Replaces every reminder's interval, in seconds.
    var intervalOverride: TimeInterval?
    /// How long to wait after a call, and how often to check for its end.
    var holdGrace: TimeInterval = 30
    var holdCheck: TimeInterval = 5
    var defaults = UserDefaults.standard
    var historyURL = URL.applicationSupportDirectory.appending(path: "VitaBuddy/history.jsonl")

    static func current() -> LaunchOptions {
        var options = LaunchOptions()
        #if DEBUG
            options.intervalOverride = seconds("--interval")
            options.walk = seconds("--walk")
            options.later = seconds("--later") ?? options.later
            options.timing.reaction = seconds("--reaction") ?? options.timing.reaction
            options.timing.answerTimeout = seconds("--answer-timeout") ?? options.timing.answerTimeout
            options.gap = seconds("--gap") ?? options.gap
            options.holdGrace = seconds("--hold-grace") ?? options.holdGrace
            options.holdCheck = min(options.holdCheck, options.holdGrace)

            let file = value(for: "--reminders")
            // A reminders file never goes into the user's own settings.
            let suite = value(for: "--defaults-suite") ?? file.map { _ in "VitaBuddySample" }
            if let suite {
                guard let defaults = UserDefaults(suiteName: suite) else {
                    fatalError("Cannot open settings store \(suite)")
                }
                options.defaults = defaults
                options.historyURL = .temporaryDirectory.appending(path: "\(suite).history.jsonl")
            }
            if let history = value(for: "--history") { options.historyURL = URL(filePath: history) }
            if let file {
                do {
                    let data = try Data(contentsOf: URL(filePath: file))
                    let reminders = try JSONDecoder().decode([Reminder].self, from: data)
                    try Store(defaults: options.defaults).save(reminders)
                } catch {
                    fatalError("Cannot load \(file): \(error)")
                }
            }
        #endif
        return options
    }

    #if DEBUG
        static func value(for flag: String) -> String? {
            let arguments = CommandLine.arguments
            guard let index = arguments.firstIndex(of: flag), index + 1 < arguments.count else { return nil }
            return arguments[index + 1]
        }

        private static func seconds(_ flag: String) -> TimeInterval? {
            value(for: flag).flatMap(Double.init)
        }
    #endif
}
