import SwiftUI
import VitaBuddyCore

/// When the character should stay away.
struct QuietSettings: View {
    @Bindable var model: AppModel

    var body: some View {
        Form {
            Section("Quiet Hours") {
                Toggle(isOn: $model.settings.quietHours.isOn) {
                    Text("Quiet hours")
                    Text("Reminders are skipped, and start afresh when quiet hours end.")
                }
                .accessibilityIdentifier("quiet-hours")
                if model.settings.quietHours.isOn {
                    TimePicker(
                        title: "From",
                        id: "quiet-start",
                        minutes: $model.settings.quietHours.window.start
                    )
                    TimePicker(title: "To", id: "quiet-end", minutes: $model.settings.quietHours.window.end)
                    DayRows(days: $model.settings.quietHours.window.days)
                }
            }
            Section {
                Toggle("The camera is in use", isOn: $model.settings.waitsForCamera)
                    .accessibilityIdentifier("wait-camera")
                Toggle("The microphone is in use", isOn: $model.settings.waitsForMicrophone)
                    .accessibilityIdentifier("wait-microphone")
                Toggle("I’m away or the screen is locked", isOn: $model.settings.waitsWhenAway)
                    .accessibilityIdentifier("wait-away")
            } header: {
                Text("Wait While")
            } footer: {
                Text(
                    "VitaBuddy only checks whether the camera or microphone is on. It never sees or hears anything."
                )
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .formStyle(.grouped)
        // Rows as wide as the window would put labels far from their switches.
        .frame(maxWidth: 620)
        .frame(maxWidth: .infinity)
    }
}
