import Foundation

/// Which buttons the question shows.
public enum ResponseMode: String, Codable, CaseIterable, Sendable {
    case yesNo
    /// One button, such as "Done". It counts as a yes.
    case single

    /// The button text when the user leaves it blank.
    public func defaultLabel(for answer: Answer) -> String {
        switch (self, answer) {
        case (.single, .yes): "Done"
        case (.yesNo, .yes): "Yes"
        case (_, .no): "No"
        case (_, .later): "Later"
        }
    }
}

/// One thing the character can remind the user about.
public struct Reminder: Codable, Identifiable, Equatable, Sendable {
    /// Offered in the menu. Settings accept any value in `intervalRange`.
    public static let intervalChoices = [15, 30, 45, 60, 90, 120]
    public static let intervalRange = 1...1440

    public static let laterLabel = "Ask me in 10 minutes"

    /// Longest texts that fit the menu and the speech bubble.
    public enum Limit {
        public static let name = 30
        public static let question = 60
        public static let detail = 70
        public static let label = 12
        public static let reply = 60
    }

    public var id: UUID
    /// Short name for the menu.
    public var name: String
    public var isEnabled: Bool
    public var question: String
    /// Second line of the bubble. Empty means no line.
    public var detail: String
    public var responseMode: ResponseMode
    public var yesLabel: String
    public var noLabel: String
    /// What the character says after each answer. Empty means no bubble.
    public var yesReply: String
    public var noReply: String
    public var schedule: Schedule
    /// How many yes answers to aim for each day. 0 means no goal.
    public var dailyGoal: Int
    /// Whether to stay away until tomorrow once the goal is reached.
    public var stopsAtGoal: Bool
    /// Whether the bubble offers "Later".
    public var offersLater: Bool
    /// Whether to come even during quiet hours, for example for medicine.
    public var ignoresQuietHours: Bool
    /// Nil follows the character chosen for the whole app.
    public var character: CharacterKind?
    /// Nil follows the sound chosen for the whole app.
    public var sound: SoundStyle?
    public var tone: Tone?

    public init(
        id: UUID = UUID(),
        name: String,
        isEnabled: Bool = true,
        question: String,
        detail: String = "",
        responseMode: ResponseMode = .yesNo,
        yesLabel: String = "Yes",
        noLabel: String = "No",
        yesReply: String = "Yay! Cheers to you!",
        noReply: String = "Oh… maybe next time.",
        schedule: Schedule = Schedule(),
        dailyGoal: Int = 0,
        stopsAtGoal: Bool = true,
        offersLater: Bool = true,
        ignoresQuietHours: Bool = false,
        character: CharacterKind? = nil,
        sound: SoundStyle? = nil,
        tone: Tone? = nil
    ) {
        self.id = id
        self.name = name
        self.isEnabled = isEnabled
        self.question = question
        self.detail = detail
        self.responseMode = responseMode
        self.yesLabel = yesLabel
        self.noLabel = noLabel
        self.yesReply = yesReply
        self.noReply = noReply
        self.schedule = schedule
        self.dailyGoal = max(dailyGoal, 0)
        self.stopsAtGoal = stopsAtGoal
        self.offersLater = offersLater
        self.ignoresQuietHours = ignoresQuietHours
        self.character = character
        self.sound = sound
        self.tone = tone
    }

    /// Only the name and question are required, so data saved by an older
    /// version still loads after a new field is added.
    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            name: try values.decode(String.self, forKey: .name),
            question: try values.decode(String.self, forKey: .question)
        )
        id = values.lenient(.id) ?? id
        isEnabled = values.lenient(.isEnabled) ?? isEnabled
        detail = values.lenient(.detail) ?? detail
        responseMode = values.lenient(.responseMode) ?? responseMode
        yesLabel = values.lenient(.yesLabel) ?? yesLabel
        noLabel = values.lenient(.noLabel) ?? noLabel
        yesReply = values.lenient(.yesReply) ?? yesReply
        noReply = values.lenient(.noReply) ?? noReply
        dailyGoal = max(values.lenient(.dailyGoal) ?? dailyGoal, 0)
        stopsAtGoal = values.lenient(.stopsAtGoal) ?? stopsAtGoal
        offersLater = values.lenient(.offersLater) ?? offersLater
        ignoresQuietHours = values.lenient(.ignoresQuietHours) ?? ignoresQuietHours
        character = values.lenient(.character)
        sound = values.lenient(.sound)
        tone = values.lenient(.tone)
        schedule = values.lenient(.schedule) ?? schedule

        // Before schedules, the interval was stored on the reminder itself.
        let old = try decoder.container(keyedBy: OldKeys.self)
        if !values.contains(.schedule), let minutes: Int = old.lenient(.intervalMinutes) {
            schedule = Schedule(intervalMinutes: minutes)
        }
    }

    private enum OldKeys: String, CodingKey { case intervalMinutes }

    /// The reminder every new user starts with.
    public static func water(intervalMinutes: Int = 60) -> Reminder {
        Reminder(
            name: "Water",
            question: "Time to drink water!",
            detail: "Will you have a glass now?",
            schedule: Schedule(intervalMinutes: intervalMinutes),
            dailyGoal: 8
        )
    }

    public var answers: [Answer] {
        responseMode == .yesNo ? [.no, .yes] : [.yes]
    }

    public static func clampedInterval(_ minutes: Int) -> Int {
        min(max(minutes, intervalRange.lowerBound), intervalRange.upperBound)
    }

    // MARK: - Texts to show. Blank ones get a stand-in, so nothing appears empty.

    public var displayName: String {
        name.isBlank ? "Reminder" : name
    }

    public var displayQuestion: String {
        question.isBlank ? displayName : question
    }

    public func label(for answer: Answer) -> String {
        let label =
            switch answer {
            case .yes: yesLabel
            case .no: noLabel
            case .later: ""
            }
        return label.isBlank ? responseMode.defaultLabel(for: answer) : label
    }

    /// Changes the mode and, unless the user wrote their own, the button text.
    public mutating func setResponseMode(_ mode: ResponseMode) {
        if yesLabel == responseMode.defaultLabel(for: .yes) { yesLabel = mode.defaultLabel(for: .yes) }
        responseMode = mode
    }

    /// Neutral is the answer to "Later".
    public func reply(for mood: Mood) -> String {
        switch mood {
        case .happy: yesReply
        case .sad: noReply
        case .neutral: "OK, I’ll come back soon."
        }
    }
}

extension String {
    var isBlank: Bool { allSatisfy(\.isWhitespace) }
}
