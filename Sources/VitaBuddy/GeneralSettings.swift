import ServiceManagement
import SwiftUI

struct GeneralSettings: View {
    /// macOS keeps this setting, so it is read rather than saved by the app.
    @State private var status = SMAppService.mainApp.status
    @State private var problem: String?

    var body: some View {
        Form {
            Section {
                Toggle(isOn: startsAtLogin) {
                    Text("Start VitaBuddy at login")
                    if status == .requiresApproval {
                        Text("Allow VitaBuddy under Login Items in System Settings to finish.")
                    }
                    if let problem { Text(problem) }
                }
                .accessibilityIdentifier("start-at-login")
                if status == .requiresApproval {
                    Button("Open Login Items…") { SMAppService.openSystemSettingsLoginItems() }
                }
            }
            Section {
                LabeledContent("Version", value: version)
            } footer: {
                Text("Your reminders and history stay on this Mac. VitaBuddy never goes online.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .formStyle(.grouped)
        // Rows as wide as the window would put labels far from their switches.
        .frame(maxWidth: 620)
        .frame(maxWidth: .infinity)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) {
            _ in
            status = SMAppService.mainApp.status
        }
    }

    private var startsAtLogin: Binding<Bool> {
        Binding {
            status == .enabled || status == .requiresApproval
        } set: { isOn in
            do {
                if isOn { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
                problem = nil
            } catch {
                problem = "That did not work: \(error.localizedDescription)"
            }
            status = SMAppService.mainApp.status
        }
    }

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "Unknown"
    }
}
