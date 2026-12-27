import SwiftUI
import VitaBuddyCore

struct SpeechBubble: View {
    let phase: Phase
    let reminder: Reminder
    let laterLabel: String
    let onAnswer: (Answer) -> Void
    let onButtonFrames: ([Answer: CGRect]) -> Void

    var body: some View {
        switch phase {
        case .asking:
            bubble {
                VStack(spacing: 8) {
                    VStack(spacing: 2) {
                        text(reminder.displayQuestion, font: .headline, color: Theme.title)
                        if !reminder.detail.isEmpty {
                            text(reminder.detail, font: .subheadline, color: Theme.detail)
                        }
                    }
                    HStack(spacing: 8) {
                        ForEach(reminder.answers, id: \.self) { answer in
                            button(reminder.label(for: answer), answer)
                                .buttonStyle(AnswerButtonStyle(isPrimary: answer == .yes))
                        }
                    }
                    if reminder.offersLater {
                        button(laterLabel, .later).buttonStyle(LaterButtonStyle())
                    }
                }
                .onPreferenceChange(ButtonFrames.self) { frames in
                    MainActor.assumeIsolated { onButtonFrames(frames) }
                }
            }
        case .reacting(let mood) where !reminder.reply(for: mood).isEmpty:
            bubble { text(reminder.reply(for: mood), font: .headline, color: Theme.title) }
        default:
            EmptyView()
        }
    }

    /// The user writes these, so long ones wrap to two lines and are then cut.
    private func text(_ string: String, font: Font, color: Color) -> some View {
        Text(string)
            .font(font)
            .foregroundStyle(color)
            .multilineTextAlignment(.center)
            .lineLimit(2)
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
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 12)
    }

    private func button(_ title: String, _ answer: Answer) -> some View {
        Button(title) { onAnswer(answer) }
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
            .lineLimit(1)
            .padding(.horizontal, 10)
            .frame(minWidth: 84, minHeight: 30, maxHeight: 30)
            .background(isPrimary ? Theme.primaryButton : Theme.secondaryButton, in: .capsule)
            .contentShape(.capsule)
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

private struct LaterButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.caption)
            .foregroundStyle(Theme.link)
            .padding(.horizontal, 8)
            .padding(.vertical, 2)
            .contentShape(.rect)
            .opacity(configuration.isPressed ? 0.6 : 1)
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
