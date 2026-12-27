import SwiftUI
import VitaBuddyCore

/// Tones for the whole app.
struct SoundSettingsView: View {
    @Bindable var model: AppModel
    let sounds: SoundPlayer

    private var settings: Binding<SoundSettings> { $model.settings.sound }

    var body: some View {
        Form {
            arrival
        }
        .formStyle(.grouped)
        .centredRows()
    }

    private var arrival: some View {
        Section {
            Toggle(isOn: settings.isMuted) {
                Text("Mute all sounds")
                Text("Also in the menu.")
            }
            .accessibilityIdentifier("mute")
            Picker("When a reminder comes", selection: settings.style) {
                ForEach(SoundStyle.allCases, id: \.self) { Text($0.title).tag($0) }
            }
            .accessibilityIdentifier("style-menu")
            LabeledContent("Tone") {
                HStack {
                    Picker("Tone", selection: settings.tone) {
                        ForEach(Tone.allCases, id: \.self) { Text($0.title).tag($0) }
                    }
                    .labelsHidden()
                    .fixedSize()
                    .accessibilityIdentifier("default-tone-menu")
                    // A new choice is heard at once.
                    .onChange(of: model.settings.sound.tone) { playTone() }
                    Button("Play", action: playTone).accessibilityIdentifier("play-tone")
                }
            }
            PercentRow(title: "Volume", id: "volume", range: 5...100, value: settings.volume)
            Toggle("Play a tone after Yes and No", isOn: settings.hasAnswerTones)
                .accessibilityIdentifier("answer-tones")
        } header: {
            Text("Sound")
        } footer: {
            note(
                "Each reminder can have its own sound. There is no sound while the camera or microphone is in use."
            )
        }
    }

    private func playTone() {
        sounds.play(model.settings.sound.tone, volume: model.settings.sound.volume)
    }

    private func note(_ text: String) -> some View {
        Text(text).font(.caption).foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}
