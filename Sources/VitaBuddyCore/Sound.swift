import Foundation

/// What is heard when the character comes.
public enum SoundStyle: String, Codable, CaseIterable, Sendable {
    case silent
    case tone
    case voice
    case toneAndVoice

    public var title: String {
        switch self {
        case .silent: "Silent"
        case .tone: "Tone"
        case .voice: "Voice"
        case .toneAndVoice: "Tone and Voice"
        }
    }

    public var hasTone: Bool { self == .tone || self == .toneAndVoice }
    public var hasVoice: Bool { self == .voice || self == .toneAndVoice }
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

/// How one character speaks.
public struct VoiceSettings: Codable, Equatable, Sendable {
    public static let speedRange = 50...150
    public static let pitchRange = 50...200

    /// The id macOS gives the voice. Nil is the Mac's own choice.
    public var voice: String?
    /// Both in percent of the normal one.
    public var speed = 100
    public var pitch = 100

    public init() {}

    public init(from decoder: any Decoder) throws {
        self.init()
        let values = try decoder.container(keyedBy: CodingKeys.self)
        voice = values.lenient(.voice)
        speed = values.lenient(.speed) ?? speed
        pitch = values.lenient(.pitch) ?? pitch
    }

    /// Characters sound different from the start.
    public static func standard(for character: CharacterKind) -> VoiceSettings {
        var settings = VoiceSettings()
        settings.pitch =
            switch character {
            case .drip: 125
            case .bolt: 75
            case .bunny: 150
            case .uncle: 85
            case .momo: 105
            case .maya: 115
            }
        return settings
    }
}

public struct SoundSettings: Codable, Equatable, Sendable {
    public var isMuted = false
    public var style = SoundStyle.tone
    public var tone = Tone.glass
    /// In percent, on top of the Mac's own volume.
    public var volume = 50
    public var hasAnswerTones = false
    /// Titles of meetings, all-day events and Apple reminders. Others may hear them.
    public var saysTitles = false
    /// Only the characters whose voice the user changed.
    public var voices: [String: VoiceSettings] = [:]

    public init() {}

    public init(from decoder: any Decoder) throws {
        self.init()
        let values = try decoder.container(keyedBy: CodingKeys.self)
        isMuted = values.lenient(.isMuted) ?? isMuted
        style = values.lenient(.style) ?? style
        tone = values.lenient(.tone) ?? tone
        volume = values.lenient(.volume) ?? volume
        hasAnswerTones = values.lenient(.hasAnswerTones) ?? hasAnswerTones
        saysTitles = values.lenient(.saysTitles) ?? saysTitles
        voices = values.lenient(.voices) ?? voices
    }

    public subscript(character: CharacterKind) -> VoiceSettings {
        get { voices[character.rawValue] ?? .standard(for: character) }
        set { voices[character.rawValue] = newValue }
    }

    /// The tone to play when the character sets off, if any.
    public func arrivalTone(for reminder: Reminder) -> Tone? {
        guard !isMuted, (reminder.sound ?? style).hasTone else { return nil }
        return reminder.tone ?? tone
    }

    /// Whether the character says the question.
    public func speaks(_ reminder: Reminder) -> Bool {
        !isMuted && (reminder.sound ?? style).hasVoice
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
