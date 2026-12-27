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

    init(phase: Phase, time: TimeInterval) {
        switch phase {
        case .hidden:
            break
        case .walkingIn:
            walk(time, facing: -1, pace: 9, swing: 28)
        case .asking:
            stretch = 1 + sin(time * 2.5) * 0.015
            rightArm = -140 + sin(time * 7) * 18
        case .reacting(.happy):
            mood = .happy
            lift = abs(sin(time * 6)) * 20
            leftArm = 145 + sin(time * 12) * 12
            rightArm = -145 - sin(time * 12) * 12
        case .reacting(let mood):
            self.mood = mood
            droop(time)
        case .walkingOut(let mood):
            self.mood = mood
            if mood == .sad {
                walk(time, facing: 1, pace: 7, swing: 16)
                droop(time)
                lean = 7
            } else {
                walk(time, facing: 1, pace: 10, swing: 30)
            }
        }
    }

    private mutating func walk(_ time: TimeInterval, facing: Double, pace: Double, swing: Double) {
        let stride = sin(time * pace)
        self.facing = facing
        legSwing = stride * swing
        leftArm = 20 + stride * swing
        rightArm = -20 + stride * swing
        lift = abs(cos(time * pace)) * swing / 6
        lean = facing * 4
    }

    private mutating func droop(_ time: TimeInterval) {
        leftArm = 6
        rightArm = -6
        stretch = 0.94
        tear = time.truncatingRemainder(dividingBy: 1.2) / 1.2
    }
}
