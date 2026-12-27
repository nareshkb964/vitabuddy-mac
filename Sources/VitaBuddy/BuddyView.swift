import SwiftUI
import VitaBuddyCore

/// The whole panel: speech bubble above, character below.
struct BuddyView: View {
    static let size = CGSize(width: 280, height: 350)

    let model: BuddyModel
    /// Set only for snapshots; live drawing follows the clock.
    var fixedTime: TimeInterval?
    let onAnswer: (Answer) -> Void

    var body: some View {
        VStack(spacing: 6) {
            Spacer(minLength: 0)
            SpeechBubble(phase: model.phase, reminder: model.reminder, onAnswer: onAnswer) {
                model.buttonFrames = $0
            }
            character
        }
        .frame(width: Self.size.width, height: Self.size.height)
    }

    @ViewBuilder private var character: some View {
        if let fixedTime {
            CharacterView(pose: Pose(phase: model.phase, time: fixedTime))
        } else {
            TimelineView(.animation(paused: model.phase == .hidden)) { context in
                let time = context.date.timeIntervalSinceReferenceDate
                CharacterView(pose: Pose(phase: model.phase, time: time))
            }
        }
    }
}
