import Foundation

/// What the user tapped in the speech bubble.
public enum Answer: String, CaseIterable, Sendable {
    case yes
    case no
}

public enum Mood: String, Sendable {
    /// Nobody answered in time.
    case neutral
    case happy
    case sad
}

/// One visit runs through these in order and ends back at `hidden`.
public enum Phase: Equatable, Sendable {
    case hidden
    case walkingIn
    case asking
    case reacting(Mood)
    case walkingOut(Mood)
}

/// Decides what the character is doing. It has no clock of its own: the caller
/// passes elapsed time to `advance(by:)`, so tests can run a visit instantly.
public struct BuddyDirector: Sendable {
    public struct Timing: Sendable, Equatable {
        public var walk: TimeInterval
        public var reaction: TimeInterval
        /// How long to wait for an answer before leaving.
        public var answerTimeout: TimeInterval

        public init(walk: TimeInterval = 3.5, reaction: TimeInterval = 2, answerTimeout: TimeInterval = 120) {
            self.walk = walk
            self.reaction = reaction
            self.answerTimeout = answerTimeout
        }
    }

    public let timing: Timing
    public private(set) var phase: Phase = .hidden
    private var elapsed: TimeInterval = 0

    public init(timing: Timing = Timing()) {
        self.timing = timing
    }

    /// 0 is fully off screen, 1 is standing at the asking spot.
    public var walkProgress: Double {
        switch phase {
        case .hidden: 0
        case .walkingIn: walkFraction
        case .asking, .reacting: 1
        case .walkingOut: 1 - walkFraction
        }
    }

    /// Starts a visit. Returns false when one is already under way.
    @discardableResult
    public mutating func summon() -> Bool {
        guard phase == .hidden else { return false }
        enter(.walkingIn)
        return true
    }

    /// Records the answer. Returns false when no question is being asked.
    @discardableResult
    public mutating func answer(_ answer: Answer) -> Bool {
        guard phase == .asking else { return false }
        enter(.reacting(answer == .yes ? .happy : .sad))
        return true
    }

    /// Moves time forward by at most one phase, so a long gap (such as system
    /// sleep) never skips the question.
    public mutating func advance(by delta: TimeInterval) {
        guard phase != .hidden, delta > 0 else { return }
        elapsed += delta
        switch phase {
        case .hidden: break
        case .walkingIn where elapsed >= timing.walk: enter(.asking)
        case .asking where elapsed >= timing.answerTimeout: enter(.walkingOut(.neutral))
        case .reacting(let mood) where elapsed >= timing.reaction: enter(.walkingOut(mood))
        case .walkingOut where elapsed >= timing.walk: enter(.hidden)
        default: break
        }
    }

    private var walkFraction: Double {
        timing.walk > 0 ? min(elapsed / timing.walk, 1) : 1
    }

    private mutating func enter(_ next: Phase) {
        phase = next
        elapsed = 0
    }
}
