import Foundation

public enum CharacterKind: String, Codable, CaseIterable, Identifiable, Sendable {
    case drip
    case bolt
    case bunny
    case uncle
    case momo
    case maya

    public var id: String { rawValue }

    public var name: String { rawValue.capitalized }

    public var summary: String {
        switch self {
        case .drip: "Water drop"
        case .bolt: "Robot"
        case .bunny: "Kid in a bunny hoodie"
        case .uncle: "Uncle with a glass of water"
        case .momo: "Red panda"
        case .maya: "Girl with headphones"
        }
    }
}

public enum CharacterSize: String, Codable, CaseIterable, Sendable {
    case small
    case medium
    case large

    public var scale: Double {
        switch self {
        case .small: 0.7
        case .medium: 1
        case .large: 1.35
        }
    }
}

/// How fast the character comes and goes.
public enum CharacterSpeed: String, Codable, CaseIterable, Sendable {
    case quick
    case natural
    case relaxed

    /// Compared with the natural speed.
    public var rate: Double {
        switch self {
        case .quick: 1.6
        case .natural: 1
        case .relaxed: 0.65
        }
    }
}

/// A side of the screen.
public enum ScreenEdge: String, Codable, CaseIterable, Sendable {
    case left
    case right
    case top
    case bottom
}

/// A side the user picked, or a new surprise each visit.
public enum EdgeChoice: String, Codable, CaseIterable, Sendable {
    case left
    case right
    case top
    case bottom
    case random

    public func resolved(using generator: inout some RandomNumberGenerator) -> ScreenEdge {
        switch self {
        case .left: .left
        case .right: .right
        case .top: .top
        case .bottom: .bottom
        case .random: ScreenEdge.allCases.randomElement(using: &generator) ?? .right
        }
    }
}

/// Where the character stands while it asks: at an edge, or in the middle of the screen.
public enum StopPosition: String, Codable, CaseIterable, Sendable {
    case left
    case right
    case top
    case bottom
    case centre

    /// Nothing to stand on there, so the character floats.
    public var isInAir: Bool { self == .centre || self == .top }

    /// Whether the character is already there when it comes from this side, or
    /// leaves toward it. Then it appears and vanishes on the spot.
    public func isAt(_ edge: ScreenEdge) -> Bool { rawValue == edge.rawValue }
}

/// Choices that apply to the whole app.
public struct AppSettings: Codable, Equatable, Sendable {
    public var character = CharacterKind.drip
    public var size = CharacterSize.medium
    public var isAnimated = true
    public var speed = CharacterSpeed.natural
    public var screen = ScreenChoice.active
    public var enterFrom = EdgeChoice.right
    public var leaveToward = EdgeChoice.right
    /// Not the side it comes from, or new users would never see it walk.
    public var stopAt = StopPosition.bottom
    public var quietHours = QuietHours()
    public var waitsForCamera = true
    public var waitsForMicrophone = true
    /// Also covers a locked screen.
    public var waitsWhenAway = true
    public var calendar = CalendarSettings()
    public var tasks = TaskSettings()
    public var sound = SoundSettings()

    public init() {}

    public init(from decoder: any Decoder) throws {
        self.init()
        let values = try decoder.container(keyedBy: CodingKeys.self)
        character = values.lenient(.character) ?? character
        size = values.lenient(.size) ?? size
        isAnimated = values.lenient(.isAnimated) ?? isAnimated
        speed = values.lenient(.speed) ?? speed
        screen = values.lenient(.screen) ?? screen
        enterFrom = values.lenient(.enterFrom) ?? enterFrom
        leaveToward = values.lenient(.leaveToward) ?? leaveToward
        stopAt = values.lenient(.stopAt) ?? stopAt
        quietHours = values.lenient(.quietHours) ?? quietHours
        waitsForCamera = values.lenient(.waitsForCamera) ?? waitsForCamera
        waitsForMicrophone = values.lenient(.waitsForMicrophone) ?? waitsForMicrophone
        waitsWhenAway = values.lenient(.waitsWhenAway) ?? waitsWhenAway
        calendar = values.lenient(.calendar) ?? calendar
        tasks = values.lenient(.tasks) ?? tasks
        sound = values.lenient(.sound) ?? sound
    }
}
