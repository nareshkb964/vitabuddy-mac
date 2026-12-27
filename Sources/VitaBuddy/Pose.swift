import Foundation
import VitaBuddyCore

/// Joint angles and face for one moment. Angles are in degrees.
struct Pose {
    var mood: Mood = .neutral
    /// -1 looks left, 1 looks right, 0 looks at the user.
    var facing: Double = 0
    var legSwing: Double = 0
    var leftArm: Double = 20
    var rightArm: Double = -20
    /// Height above the ground.
    var lift: Double = 0
    var lean: Double = 0
    /// Vertical stretch of the body; below 1 looks deflated.
    var stretch: Double = 1
    /// 0 to 1 while a tear falls.
    var tear: Double?
    /// Carries the character wherever there is no ground.
    var hasBalloon = false
    /// Nothing below to cast a shadow on.
    var isInAir = false

    init(scene: BuddyScene, time: TimeInterval) {
        // Legs keep up with the walk, so the feet do not slide.
        let travelTime = time * scene.speed.rate
        isInAir = scene.stop.isInAir
        switch scene.phase {
        case .hidden:
            break
        case .walkingIn:
            if scene.travels(scene.entry) {
                travel(travelTime, facing: scene.entry == .left ? 1 : -1, edge: scene.entry, stop: scene.stop)
            }
        case .asking:
            stretch = 1 + sin(time * 2.5) * 0.015
            rightArm = -140 + sin(time * 7) * 18
            if isInAir { lift = 5 + sin(time * 2) * 5 }
        case .reacting(.happy):
            mood = .happy
            lift = abs(sin(time * 6)) * 20
            leftArm = 145 + sin(time * 12) * 12
            rightArm = -145 - sin(time * 12) * 12
        case .reacting(.sad):
            mood = .sad
            droop(time)
        case .reacting(.neutral):
            stretch = 1 + sin(time * 2.5) * 0.015
        case .walkingOut(let mood):
            self.mood = mood
            if scene.travels(scene.exit) {
                travel(travelTime, facing: scene.exit == .left ? -1 : 1, edge: scene.exit, stop: scene.stop)
            }
            if mood == .sad, !hasBalloon { droop(time) }
        }
    }

    private mutating func travel(_ time: TimeInterval, facing: Double, edge: ScreenEdge, stop: StopPosition) {
        // There is no ground to walk on up there.
        if stop.isInAir || edge == .top {
            float(time)
            if edge == .left || edge == .right {
                self.facing = facing
                lean += facing * 6
            }
            return
        }
        switch edge {
        case .left, .right:
            let isSad = mood == .sad
            walk(time, facing: facing, pace: isSad ? 7 : 9.5, swing: isSad ? 16 : 29)
        case .top, .bottom:
            leftArm = 40
            rightArm = -40
        }
    }

    private mutating func float(_ time: TimeInterval) {
        hasBalloon = true
        rightArm = -172
        legSwing = sin(time * 3) * 8
        lean = sin(time * 2) * 4
    }

    private mutating func walk(_ time: TimeInterval, facing: Double, pace: Double, swing: Double) {
        let stride = sin(time * pace)
        self.facing = facing
        legSwing = stride * swing
        leftArm = 20 + stride * swing
        rightArm = -20 + stride * swing
        lift = abs(cos(time * pace)) * swing / 6
        lean = facing * (mood == .sad ? 7 : 4)
    }

    private mutating func droop(_ time: TimeInterval) {
        leftArm = 6
        rightArm = -6
        stretch = 0.94
        tear = 0.3 + 0.7 * time.truncatingRemainder(dividingBy: 1.2) / 1.2
    }
}
