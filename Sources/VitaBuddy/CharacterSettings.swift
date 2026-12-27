import SwiftUI
import VitaBuddyCore

/// Choices about the character for the whole app, with a live preview.
struct CharacterSettings: View {
    @Bindable var model: AppModel
    let onTry: (Reminder) -> Void
    @State private var phase = Phase.asking

    var body: some View {
        HStack(spacing: 0) {
            Form {
                Section("Who comes") {
                    HStack(spacing: 12) {
                        ForEach(CharacterKind.allCases) { card($0) }
                    }
                }
                Section("Look") {
                    row("Size") {
                        ChipRow(
                            choices: CharacterSize.allCases.map { ($0, $0.rawValue.capitalized) },
                            id: "size",
                            selection: $model.settings.size
                        )
                    }
                    Toggle(isOn: $model.settings.isAnimated) {
                        Text("Animated")
                        Text("When off, the character fades in and stands still.")
                    }
                    .accessibilityIdentifier("animated")
                }
                Section("Movement") {
                    row("Enters from") { edges("enter", $model.settings.enterFrom) }
                    row("Leaves toward") { edges("leave", $model.settings.leaveToward) }
                    row("Stops at") {
                        ChipRow(
                            choices: [(StopPosition.left, "Left"), (.centre, "Centre"), (.right, "Right")],
                            id: "stop",
                            selection: $model.settings.stopAt
                        )
                    }
                }
            }
            .formStyle(.grouped)
            preview.frame(width: 320)
        }
    }

    private func card(_ kind: CharacterKind) -> some View {
        let isOn = model.settings.character == kind
        return Button {
            model.settings.character = kind
        } label: {
            VStack(spacing: 4) {
                CharacterView(
                    kind: kind,
                    pose: Pose(scene: BuddyScene(phase: .asking, isAnimated: false), time: 0)
                )
                .scaleEffect(0.6, anchor: .bottom)
                .frame(width: 100, height: 100, alignment: .bottom)
                Text(kind.name).font(.headline)
                Text(kind.summary).font(.caption).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(Theme.stage, in: .rect(cornerRadius: 12))
            .overlay {
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(isOn ? Theme.primaryButton : .clear, lineWidth: 3)
            }
            .contentShape(.rect(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(kind.name), \(kind.summary)")
        .accessibilityAddTraits(isOn ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier("character-\(kind.rawValue)")
        .accessibilityAction { model.settings.character = kind }
    }

    private func row(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.subheadline).foregroundStyle(.secondary)
            content()
        }
    }

    private func edges(_ id: String, _ selection: Binding<EdgeChoice>) -> some View {
        ChipRow(
            choices: EdgeChoice.allCases.map { ($0, $0.rawValue.capitalized) },
            id: id,
            selection: selection
        )
    }

    private var preview: some View {
        VStack(spacing: 12) {
            PreviewStage(
                scene: BuddyScene(
                    phase: phase,
                    reminder: sample,
                    character: model.settings.character,
                    scale: model.settings.size.scale,
                    isAnimated: model.settings.isAnimated,
                    entry: edge(model.settings.enterFrom),
                    exit: edge(model.settings.leaveToward)
                )
            )
            Picker("Preview", selection: $phase) {
                Text("Arrive").tag(Phase.walkingIn)
                Text("Ask").tag(Phase.asking)
                Text("Happy").tag(Phase.reacting(.happy))
                Text("Sad").tag(Phase.reacting(.sad))
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            Button("Try on Screen") { onTry(sample) }
                .controlSize(.large)
                .accessibilityIdentifier("try-character")
            Spacer()
        }
        .padding(.top, 20)
        .padding(.horizontal, 12)
    }

    private var sample: Reminder {
        var reminder = model.reminders.first ?? .water()
        reminder.character = nil
        return reminder
    }

    private func edge(_ choice: EdgeChoice) -> ScreenEdge {
        ScreenEdge(rawValue: choice.rawValue) ?? .right
    }
}
