import Foundation
import VitaBuddyCore

/// Test overrides read from the command line. Release builds ignore all of them.
struct LaunchOptions {
    var timing = BuddyDirector.Timing()
    /// Replaces the saved interval, in seconds.
    var intervalOverride: TimeInterval?
    var defaults = UserDefaults.standard

    static func current() -> LaunchOptions {
        var options = LaunchOptions()
        #if DEBUG
            options.intervalOverride = value(for: "--interval").flatMap(Double.init)
            if let walk = value(for: "--walk").flatMap(Double.init) { options.timing.walk = walk }
            if let reaction = value(for: "--reaction").flatMap(Double.init) {
                options.timing.reaction = reaction
            }
            if let timeout = value(for: "--answer-timeout").flatMap(Double.init) {
                options.timing.answerTimeout = timeout
            }
            if let suite = value(for: "--defaults-suite"), let defaults = UserDefaults(suiteName: suite) {
                options.defaults = defaults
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
    #endif
}
