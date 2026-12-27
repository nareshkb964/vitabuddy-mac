import SwiftUI
import VitaBuddyCore

struct SpeechBubble: View {
    let phase: Phase
    let onAnswer: (Answer) -> Void
    let onButtonFrames: ([Answer: CGRect]) -> Void

    var body: some View {
        switch phase {
        case .asking:
            bubble {
                VStack(spacing: 10) {
                    VStack(spacing: 2) {
                        Text("Time to drink water!").font(.headline).foregroundStyle(Theme.title)
                        Text("Will you have a glass now?").font(.subheadline).foregroundStyle(Theme.detail)
                    }
                    HStack(spacing: 8) {
                        button("No", .no)
                        button("Yes", .yes)
                    }
                }
                .onPreferenceChange(ButtonFrames.self) { frames in
                    MainActor.assumeIsolated { onButtonFrames(frames) }
                }
            }
        case .reacting(.happy):
            bubble { Text("Yay! Cheers to you!").font(.headline).foregroundStyle(Theme.title) }
        case .reacting(.sad):
            bubble { Text("Oh… maybe next time.").font(.headline).foregroundStyle(Theme.title) }
        default:
            EmptyView()
        }
    }

    private func bubble(@ViewBuilder content: () -> some View) -> some View {
        content()
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 12 + BubbleShape.tail)
            .background {
                BubbleShape()
                    .fill(Theme.bubble)
                    .stroke(Theme.bubbleBorder, lineWidth: 1)
                    .shadow(color: .black.opacity(0.2), radius: 8, y: 3)
            }
            .fixedSize()
    }

    private func button(_ title: String, _ answer: Answer) -> some View {
        Button(title) { onAnswer(answer) }
            .buttonStyle(AnswerButtonStyle(isPrimary: answer == .yes))
            .background {
                GeometryReader { geometry in
                    Color.clear.preference(
                        key: ButtonFrames.self,
                        value: [answer: geometry.frame(in: .global)]
                    )
                }
            }
    }
}

/// Own style because system buttons turn grey in a window that is not active.
private struct AnswerButtonStyle: ButtonStyle {
    let isPrimary: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .foregroundStyle(isPrimary ? Theme.primaryButtonText : Theme.secondaryButtonText)
            .frame(width: 84, height: 30)
            .background(isPrimary ? Theme.primaryButton : Theme.secondaryButton, in: .capsule)
            .contentShape(.capsule)
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

private struct ButtonFrames: PreferenceKey {
    static let defaultValue: [Answer: CGRect] = [:]
    static func reduce(value: inout [Answer: CGRect], nextValue: () -> [Answer: CGRect]) {
        value.merge(nextValue()) { $1 }
    }
}

/// A rounded box with a small tail pointing down at the character.
private struct BubbleShape: Shape {
    static let tail: CGFloat = 9

    func path(in rect: CGRect) -> Path {
        let box = CGRect(x: rect.minX, y: rect.minY, width: rect.width, height: rect.height - Self.tail)
        var tail = Path()
        tail.move(to: CGPoint(x: box.midX - 10, y: box.maxY - 1))
        tail.addLine(to: CGPoint(x: box.midX, y: rect.maxY))
        tail.addLine(to: CGPoint(x: box.midX + 10, y: box.maxY - 1))
        tail.closeSubpath()
        return Path(roundedRect: box, cornerRadius: 16, style: .continuous).union(tail)
    }
}
