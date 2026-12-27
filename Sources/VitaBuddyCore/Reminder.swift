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
        }
    }
}

/// One thing the character can remind the user about.
public struct Reminder: Codable, Identifiable, Equatable, Sendable {
    /// Offered in the menu. Settings accept any value in `intervalRange`.
    public static let intervalChoices = [15, 30, 45, 60, 90, 120]
    public static let intervalRange = 1...1440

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
    public var intervalMinutes: Int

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
        intervalMinutes: Int = 60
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
        self.intervalMinutes = Self.clampedInterval(intervalMinutes)
    }

    /// Only the name and question are required, so data saved by an older
    /// version still loads after a new field is added.
    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        let name = try values.decode(String.self, forKey: .name)
        let base = Reminder(name: name, question: try values.decode(String.self, forKey: .question))
        self.init(
            id: try values.decodeIfPresent(UUID.self, forKey: .id) ?? base.id,
            name: base.name,
            isEnabled: try values.decodeIfPresent(Bool.self, forKey: .isEnabled) ?? base.isEnabled,
            question: base.question,
            detail: try values.decodeIfPresent(String.self, forKey: .detail) ?? base.detail,
            responseMode: try values.decodeIfPresent(ResponseMode.self, forKey: .responseMode)
                ?? base.responseMode,
            yesLabel: try values.decodeIfPresent(String.self, forKey: .yesLabel) ?? base.yesLabel,
            noLabel: try values.decodeIfPresent(String.self, forKey: .noLabel) ?? base.noLabel,
            yesReply: try values.decodeIfPresent(String.self, forKey: .yesReply) ?? base.yesReply,
            noReply: try values.decodeIfPresent(String.self, forKey: .noReply) ?? base.noReply,
            intervalMinutes: try values.decodeIfPresent(Int.self, forKey: .intervalMinutes)
                ?? base.intervalMinutes
        )
    }

    /// The reminder every new user starts with.
    public static func water(intervalMinutes: Int = 60) -> Reminder {
        Reminder(
            name: "Water",
            question: "Time to drink water!",
            detail: "Will you have a glass now?",
            intervalMinutes: intervalMinutes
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
        let label = answer == .yes ? yesLabel : noLabel
        return label.isBlank ? responseMode.defaultLabel(for: answer) : label
    }

    /// Changes the mode and, unless the user wrote their own, the button text.
    public mutating func setResponseMode(_ mode: ResponseMode) {
        if yesLabel == responseMode.defaultLabel(for: .yes) { yesLabel = mode.defaultLabel(for: .yes) }
        responseMode = mode
    }

    public func reply(for mood: Mood) -> String {
        switch mood {
        case .happy: yesReply
        case .sad: noReply
        case .neutral: ""
        }
    }
}

extension String {
    var isBlank: Bool { allSatisfy(\.isWhitespace) }
}
