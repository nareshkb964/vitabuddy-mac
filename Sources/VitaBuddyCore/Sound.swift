import Foundation

/// What is heard when the character comes.
public enum SoundStyle: String, Codable, CaseIterable, Sendable {
    case silent
    case tone

    public var title: String {
        switch self {
        case .silent: "Silent"
        case .tone: "Tone"
        }
    }

    public var hasTone: Bool { self == .tone }
}

/// Short sounds that every Mac has.
public enum Tone: String, Codable, CaseIterable, Sendable {
    case glass
    case ping
    case pop
    case tink
    case purr
    case bottle
    case blow
    case hero
    case submarine

    public var title: String { rawValue.capitalized }
}

public struct SoundSettings: Codable, Equatable, Sendable {
    public var isMuted = false
    public var style = SoundStyle.tone
    public var tone = Tone.glass
    /// In percent, on top of the Mac's own volume.
    public var volume = 50
    public var hasAnswerTones = false

    public init() {}

    public init(from decoder: any Decoder) throws {
        self.init()
        let values = try decoder.container(keyedBy: CodingKeys.self)
        isMuted = values.lenient(.isMuted) ?? isMuted
        style = values.lenient(.style) ?? style
        tone = values.lenient(.tone) ?? tone
        volume = values.lenient(.volume) ?? volume
        hasAnswerTones = values.lenient(.hasAnswerTones) ?? hasAnswerTones
    }

    /// The tone to play when the character sets off, if any.
    public func arrivalTone(for reminder: Reminder) -> Tone? {
        guard !isMuted, (reminder.sound ?? style).hasTone else { return nil }
        return reminder.tone ?? tone
    }

    /// A silent reminder stays silent to the end.
    public func answerTone(for mood: Mood, _ reminder: Reminder) -> Tone? {
        guard !isMuted, hasAnswerTones, (reminder.sound ?? style) != .silent else { return nil }
        return switch mood {
        case .happy: .hero
        case .sad: .bottle
        case .neutral: nil
        }
    }
}
