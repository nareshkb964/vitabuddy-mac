import Observation
import SwiftUI
import VitaBuddyCore

/// Everything needed to draw one moment of a visit. The settings previews build
/// their own, so they always match what appears on screen.
struct BuddyScene: Equatable {
    var phase = Phase.hidden
    var reminder = Reminder.water()
    var laterLabel = Reminder.laterLabel
    var character = CharacterKind.drip
    var scale = 1.0
    var isAnimated = true
    var speed = CharacterSpeed.natural
    var entry = ScreenEdge.right
    var exit = ScreenEdge.right
    var stop = StopPosition.bottom

    /// Whether the character moves between this edge and its stop, or just fades.
    func travels(_ edge: ScreenEdge) -> Bool { isAnimated && !stop.isAt(edge) }
}

@MainActor
@Observable
final class BuddyModel {
    var scene = BuddyScene()
    /// Button frames in the panel, top-left origin. Used by the test driver.
    @ObservationIgnored var buttonFrames: [Answer: CGRect] = [:]
}

/// The panel's content.
struct LiveBuddyView: View {
    let model: BuddyModel
    let onAnswer: (Answer) -> Void

    var body: some View {
        BuddyView(scene: model.scene, onAnswer: onAnswer) { model.buttonFrames = $0 }
    }
}

/// Speech bubble above, character below.
struct BuddyView: View {
    let scene: BuddyScene
    /// Set only for snapshots; live drawing follows the clock.
    var fixedTime: TimeInterval?
    var onAnswer: (Answer) -> Void = { _ in }
    var onButtonFrames: ([Answer: CGRect]) -> Void = { _ in }

    static func size(scale: Double) -> CGSize {
        CGSize(width: 280, height: 180 + CharacterView.size.height * scale)
    }

    var body: some View {
        VStack(spacing: 4) {
            Spacer(minLength: 0)
            SpeechBubble(
                phase: scene.phase,
                reminder: scene.reminder,
                laterLabel: scene.laterLabel,
                onAnswer: onAnswer,
                onButtonFrames: onButtonFrames
            )
            AnimatedCharacter(scene: scene, fixedTime: fixedTime)
                .scaleEffect(scene.scale, anchor: .bottom)
                .frame(
                    width: CharacterView.size.width * scene.scale,
                    height: CharacterView.size.height * scene.scale,
                    alignment: .bottom
                )
        }
        .frame(width: Self.size(scale: scene.scale).width, height: Self.size(scale: scene.scale).height)
    }
}

private struct AnimatedCharacter: View {
    let scene: BuddyScene
    let fixedTime: TimeInterval?

    var body: some View {
        if let time = scene.isAnimated ? fixedTime : 0 {
            CharacterView(kind: scene.character, pose: Pose(scene: scene, time: time))
        } else {
            TimelineView(.animation(paused: scene.phase == .hidden)) { context in
                let pose = Pose(scene: scene, time: context.date.timeIntervalSinceReferenceDate)
                #if DEBUG
                    let _ = DrawnFrames.record(pose)
                #endif
                CharacterView(kind: scene.character, pose: pose)
            }
        }
    }
}

#if DEBUG
    /// What was really drawn, for the e2e tests.
    @MainActor
    enum DrawnFrames {
        static var standing = 0
        static var walking = 0

        static func record(_ pose: Pose) {
            if pose.step == nil { standing += 1 } else { walking += 1 }
        }
    }
#endif
