import SwiftUI
import VitaBuddyCore

/// Choices about the character for the whole app, with a live preview.
struct CharacterSettings: View {
    @Bindable var model: AppModel
    let onTry: (Reminder) -> Void
    /// The only moment the preview shows. Nil plays a whole visit, over and over.
    @State private var chosen: Phase?
    @State private var playing = Phase.walkingIn
    @State private var displays = Screens.displays

    private static let visit: [(phase: Phase, seconds: Double)] = [
        (.walkingIn, 2.5), (.asking, 3), (.reacting(.happy), 2), (.walkingOut(.happy), 2),
        (.walkingIn, 2.5), (.asking, 3), (.reacting(.sad), 2), (.walkingOut(.sad), 2),
    ]

    var body: some View {
        HStack(spacing: 0) {
            Form {
                Section("Character") {
                    LazyVGrid(
                        columns: Array(repeating: GridItem(.fixed(110), spacing: 20), count: 3),
                        spacing: 12
                    ) {
                        ForEach(CharacterKind.allCases) { thumbnail($0) }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                    Picker("Size", selection: $model.settings.size) {
                        ForEach(CharacterSize.allCases, id: \.self) { Text($0.rawValue.capitalized).tag($0) }
                    }
                    .accessibilityIdentifier("size-menu")
                    Toggle(isOn: $model.settings.isAnimated) {
                        Text("Animated")
                        Text("When off, the character fades in and stands still.")
                    }
                    .accessibilityIdentifier("animated")
                }
                Section("Screen") { screenPicker }
                Section {
                    Picker("Speed", selection: $model.settings.speed) {
                        ForEach(CharacterSpeed.allCases, id: \.self) { Text($0.rawValue.capitalized).tag($0) }
                    }
                    .accessibilityIdentifier("speed-menu")
                    .disabled(!model.settings.isAnimated)
                    // The preview walks, so the new speed can be seen at once.
                    .onChange(of: model.settings.speed) { chosen = .walkingIn }
                    edges("Enters from", "enter-menu", $model.settings.enterFrom)
                    Picker("Stops at", selection: $model.settings.stopAt) {
                        ForEach(StopPosition.allCases, id: \.self) { Text($0.rawValue.capitalized).tag($0) }
                    }
                    .accessibilityIdentifier("stop-menu")
                    edges("Leaves toward", "leave-menu", $model.settings.leaveToward)
                } header: {
                    Text("Movement")
                } footer: {
                    Text("If it stops at the side it comes from, it appears there without walking.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .formStyle(.grouped)
            preview.frame(width: 320)
        }
        // Keeps the preview beside the form in a wide window.
        .frame(maxWidth: 1040)
        .frame(maxWidth: .infinity)
        .onReceive(
            NotificationCenter.default.publisher(for: NSApplication.didChangeScreenParametersNotification)
        ) { _ in displays = Screens.displays }
    }

    private var screenPicker: some View {
        let missing = model.settings.screen.missing(from: displays)
        return Picker(selection: screen) {
            Text("Screen in Use").tag(ScreenChoice.active)
            Text("Main Screen").tag(ScreenChoice.main)
            Text("All Screens").tag(ScreenChoice.all)
            Divider()
            ForEach(displays) { Text($0.name).tag(ScreenChoice.display($0)) }
            if let missing {
                Text("\(missing.name) (Not Connected)").tag(ScreenChoice.display(missing))
            }
        } label: {
            Text("Appears on")
            Text(screenNote(missing: missing))
        }
        .accessibilityIdentifier("screen-menu")
    }

    /// A display that was renamed still has to match its item in the menu.
    private var screen: Binding<ScreenChoice> {
        Binding {
            guard case .display(let chosen) = model.settings.screen,
                let match = displays.first(where: { $0.id == chosen.id })
            else { return model.settings.screen }
            return .display(match)
        } set: {
            model.settings.screen = $0
        }
    }

    private func screenNote(missing: Display?) -> String {
        if missing != nil { return "Uses the screen in use until it is connected again." }
        return switch model.settings.screen {
        case .active: "The one you are working on."
        case .main: "The main display in System Settings."
        case .all: "Every screen at once. One answer is enough."
        case .display: "Always this one, or the screen in use while it is not connected."
        }
    }

    /// Works like the appearance choices in System Settings: a picture with a
    /// ring in the accent colour around the chosen one.
    private func thumbnail(_ kind: CharacterKind) -> some View {
        let isOn = model.settings.character == kind
        return Button {
            model.settings.character = kind
        } label: {
            VStack(spacing: 6) {
                CharacterView(
                    kind: kind,
                    pose: Pose(scene: BuddyScene(phase: .asking, isAnimated: false), time: 0)
                )
                .scaleEffect(0.5, anchor: .bottom)
                .frame(width: 104, height: 84, alignment: .bottom)
                .background(Theme.stage, in: .rect(cornerRadius: 8))
                .padding(3)
                .overlay {
                    RoundedRectangle(cornerRadius: 11)
                        .strokeBorder(isOn ? Theme.selection : .clear, lineWidth: 3)
                }
                Text(kind.name).fontWeight(isOn ? .semibold : .regular)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .help(kind.summary)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(kind.name), \(kind.summary)")
        .accessibilityAddTraits(isOn ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier("character-\(kind.rawValue)")
        .accessibilityAction { model.settings.character = kind }
    }

    private func edges(_ title: String, _ id: String, _ selection: Binding<EdgeChoice>) -> some View {
        Picker(title, selection: selection) {
            ForEach(EdgeChoice.allCases, id: \.self) { Text($0.rawValue.capitalized).tag($0) }
        }
        .accessibilityIdentifier(id)
    }

    private var preview: some View {
        VStack(spacing: 12) {
            PreviewStage(
                scene: BuddyScene(
                    phase: chosen ?? playing,
                    reminder: sample,
                    character: model.settings.character,
                    scale: model.settings.size.scale,
                    isAnimated: model.settings.isAnimated,
                    speed: model.settings.speed,
                    entry: edge(model.settings.enterFrom),
                    exit: edge(model.settings.leaveToward),
                    stop: model.settings.stopAt
                )
            )
            .task(id: chosen) { await play() }
            Picker("Preview", selection: $chosen) {
                Text("All").tag(Phase?.none)
                Text("Arrive").tag(Phase?.some(.walkingIn))
                Text("Ask").tag(Phase?.some(.asking))
                Text("Happy").tag(Phase?.some(.reacting(.happy)))
                Text("Sad").tag(Phase?.some(.reacting(.sad)))
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            Button("Try on Screen") { onTry(sample) }
                .accessibilityIdentifier("try-character")
            Spacer()
        }
        .padding(.top, 20)
        .padding(.horizontal, 12)
    }

    private func play() async {
        guard chosen == nil else { return }
        while true {
            for moment in Self.visit {
                playing = moment.phase
                do { try await Task.sleep(for: .seconds(moment.seconds)) } catch { return }
            }
        }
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
