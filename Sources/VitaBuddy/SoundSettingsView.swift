import SwiftUI
import VitaBuddyCore

/// Tones and voices for the whole app.
struct SoundSettingsView: View {
    @Bindable var model: AppModel
    let sounds: SoundPlayer
    /// Whose voice is being set.
    @State private var character = CharacterKind.drip
    @State private var voices: [InstalledVoice] = []

    private var settings: Binding<SoundSettings> { $model.settings.sound }

    var body: some View {
        Form {
            arrival
            voice
            privacy
        }
        .formStyle(.grouped)
        .centredRows()
        .onAppear {
            character = model.settings.character
            voices = InstalledVoice.all()
        }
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

    private var voice: some View {
        Section {
            Picker("Character", selection: $character) {
                ForEach(CharacterKind.allCases) { Text($0.name).tag($0) }
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("voice-character")
            Picker("Voice", selection: settings[character].voice) {
                Text("Automatic").tag(String?.none)
                Divider()
                ForEach(voices) { Text($0.name).tag(String?.some($0.id)) }
                if let missing { Text("Not Installed").tag(String?.some(missing)) }
            }
            .accessibilityIdentifier("voice-menu")
            PercentRow(
                title: "Speed",
                id: "voice-speed",
                range: VoiceSettings.speedRange,
                value: settings[character].speed
            )
            PercentRow(
                title: "Pitch",
                id: "voice-pitch",
                range: VoiceSettings.pitchRange,
                value: settings[character].pitch
            )
            LabeledContent("“\(sample)”") {
                Button("Play") {
                    sounds.speak(
                        sample,
                        as: model.settings.sound[character],
                        volume: model.settings.sound.volume
                    )
                }
                .accessibilityIdentifier("play-voice")
            }
        } header: {
            Text("Voice")
        } footer: {
            note("To add voices, open System Settings, Accessibility, and look for the system voice.")
        }
    }

    private var privacy: some View {
        Section {
            Toggle(isOn: settings.saysTitles) {
                Text("Say titles aloud")
                Text("For meetings, all-day events and Apple reminders. People nearby may hear them.")
            }
            .accessibilityIdentifier("says-titles")
        } header: {
            Text("Privacy")
        }
    }

    /// The chosen voice, if it was removed from this Mac.
    private var missing: String? {
        model.settings.sound[character].voice.flatMap { id in voices.contains { $0.id == id } ? nil : id }
    }

    private var sample: String { (model.reminders.first ?? .water()).displayQuestion }

    private func playTone() {
        sounds.play(model.settings.sound.tone, volume: model.settings.sound.volume)
    }

    private func note(_ text: String) -> some View {
        Text(text).font(.caption).foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}
