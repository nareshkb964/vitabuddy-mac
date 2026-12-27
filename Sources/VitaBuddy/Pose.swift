import Foundation
import VitaBuddyCore

/// Which picture is shown at one moment, and how it is moved. Angles are in degrees.
struct Pose {
    var mood: Mood = .neutral
    /// -1 goes left, 1 goes right.
    var facing: Double = 0
    /// How far the walk is, in radians: two steps are a full circle. Nil stands.
    var step: Double?
    /// Height above the ground.
    var lift: Double = 0
    var lean: Double = 0
    /// Vertical stretch of the body; below 1 looks deflated.
    var stretch: Double = 1
    /// Carries the character straight up or down, with no ground to cast a shadow on.
    var hasBalloon = false

    init(scene: BuddyScene, time: TimeInterval) {
        // Steps keep up with the walk, so the feet do not slide.
        let travelTime = time * scene.speed.rate
        switch scene.phase {
        case .hidden:
            break
        case .walkingIn:
            if scene.travels(scene.entry) {
                travel(travelTime, facing: scene.entry == .left ? 1 : -1, edge: scene.entry, stop: scene.stop)
            }
        case .asking:
            breathe(time)
            lean = sin(time * 1.6) * 2.5
            hop(time)
        case .reacting(.happy):
            mood = .happy
            let height = abs(sin(time * 6))
            lift = height * 20
            // Squashed on the ground, long in the air.
            stretch = 0.93 + height * 0.1
            lean = sin(time * 6) * 5
        case .reacting(.sad):
            mood = .sad
            droop(time)
        case .reacting(.neutral):
            breathe(time)
        case .walkingOut(let mood):
            self.mood = mood
            if scene.travels(scene.exit) {
                travel(travelTime, facing: scene.exit == .left ? -1 : 1, edge: scene.exit, stop: scene.stop)
            }
            if mood == .sad, !hasBalloon { droop(time) }
        }
    }

    private mutating func travel(_ time: TimeInterval, facing: Double, edge: ScreenEdge, stop: StopPosition) {
        guard edge == .left || edge == .right else {
            // Up from the bottom edge it just appears from below.
            if stop.isInAir || edge == .top { float(time) }
            return
        }
        if mood == .sad {
            shuffle(time, facing: facing)
        } else {
            walk(time, facing: facing)
        }
    }

    private mutating func float(_ time: TimeInterval) {
        hasBalloon = true
        lean = sin(time * 2) * 4
    }

    private mutating func walk(_ time: TimeInterval, facing: Double) {
        self.facing = facing
        let phase = time * 9.5
        step = phase
        // Highest while the feet pass each other.
        lift = abs(sin(phase)) * 5
        lean = facing * 2 + sin(phase) * 1.5
    }

    /// The sad picture looks ahead, so it rocks from foot to foot instead.
    private mutating func shuffle(_ time: TimeInterval, facing: Double) {
        self.facing = facing
        let phase = time * 7
        lift = abs(sin(phase)) * 3
        lean = facing * 2 + sin(phase) * 5
    }

    /// Two small hops every few seconds, to be noticed.
    private mutating func hop(_ time: TimeInterval) {
        let moment = time.truncatingRemainder(dividingBy: 3.5)
        if moment < 0.7 { lift = abs(sin(moment / 0.35 * .pi)) * 8 }
    }

    private mutating func breathe(_ time: TimeInterval) {
        stretch = 1 + sin(time * 2.5) * 0.015
    }

    private mutating func droop(_ time: TimeInterval) {
        stretch = 0.96 + sin(time * 2) * 0.015
    }
}
