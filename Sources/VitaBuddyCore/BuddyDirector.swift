import Foundation

/// What the user tapped in the speech bubble.
public enum Answer: String, CaseIterable, Sendable {
    case yes
    case no
    /// Ask again in a while.
    case later
}

public enum Mood: String, Sendable {
    /// Nobody answered in time, or the answer was "Later".
    case neutral
    case happy
    case sad
}

/// One visit runs through these in order and ends back at `hidden`.
public enum Phase: Hashable, Sendable {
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
        public var walkIn: TimeInterval
        public var walkOut: TimeInterval
        public var reaction: TimeInterval
        /// How long to wait for an answer before leaving.
        public var answerTimeout: TimeInterval

        public init(walk: TimeInterval = 3.5, reaction: TimeInterval = 2, answerTimeout: TimeInterval = 120) {
            walkIn = walk
            walkOut = walk
            self.reaction = reaction
            self.answerTimeout = answerTimeout
        }
    }

    public private(set) var timing: Timing
    public private(set) var phase: Phase = .hidden
    private var elapsed: TimeInterval = 0

    public init(timing: Timing = Timing()) {
        self.timing = timing
    }

    /// 0 is fully off screen, 1 is standing at the asking spot.
    public var walkProgress: Double {
        switch phase {
        case .hidden: 0
        case .walkingIn: fraction(of: timing.walkIn)
        case .asking, .reacting: 1
        case .walkingOut: 1 - fraction(of: timing.walkOut)
        }
    }

    /// Starts a visit. Returns false when one is already under way.
    ///
    /// - Parameter timing: how long this visit's parts take. Nil keeps the last one.
    @discardableResult
    public mutating func summon(timing: Timing? = nil) -> Bool {
        guard phase == .hidden else { return false }
        self.timing = timing ?? self.timing
        enter(.walkingIn)
        return true
    }

    /// Records the answer. Returns false when no question is being asked.
    ///
    /// - Parameter isCheerful: no answer is a sad one, as for "OK" to a meeting.
    @discardableResult
    public mutating func answer(_ answer: Answer, isCheerful: Bool = false) -> Bool {
        guard phase == .asking else { return false }
        switch answer {
        case .yes: enter(.reacting(.happy))
        case .no: enter(.reacting(isCheerful ? .happy : .sad))
        case .later: enter(.reacting(.neutral))
        }
        return true
    }

    /// Sends the character away before it got an answer. Returns false when it
    /// is already leaving or has been answered.
    @discardableResult
    public mutating func leave() -> Bool {
        guard phase == .walkingIn || phase == .asking else { return false }
        // Turn around on the spot instead of jumping to the asking spot first.
        let missing = 1 - walkProgress
        enter(.walkingOut(.neutral))
        elapsed = missing * timing.walkOut
        return true
    }

    /// Moves time forward by at most one phase, so a long gap (such as system
    /// sleep) never skips the question.
    public mutating func advance(by delta: TimeInterval) {
        guard phase != .hidden, delta > 0 else { return }
        elapsed += delta
        switch phase {
        case .hidden: break
        case .walkingIn where elapsed >= timing.walkIn: enter(.asking)
        case .asking where elapsed >= timing.answerTimeout: enter(.walkingOut(.neutral))
        case .reacting(let mood) where elapsed >= timing.reaction: enter(.walkingOut(mood))
        case .walkingOut where elapsed >= timing.walkOut: enter(.hidden)
        default: break
        }
    }

    private func fraction(of duration: TimeInterval) -> Double {
        duration > 0 ? min(elapsed / duration, 1) : 1
    }

    private mutating func enter(_ next: Phase) {
        phase = next
        elapsed = 0
    }
}
