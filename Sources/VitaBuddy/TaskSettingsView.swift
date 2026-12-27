import SwiftUI
import VitaBuddyCore

/// Connecting Apple Reminders, and what to do with its tasks.
struct TaskSettingsView: View {
    @Bindable var model: AppModel

    private var settings: Binding<TaskSettings> { $model.settings.tasks }

    var body: some View {
        if model.taskAccess == .denied {
            ContentUnavailableView {
                Label("No Access to Apple Reminders", systemImage: "exclamationmark.triangle")
            } description: {
                Text("Allow VitaBuddy under Privacy & Security, Reminders.")
            } actions: {
                Button("Open System Settings…") {
                    let pane = "x-apple.systempreferences:com.apple.preference.security?Privacy_Reminders"
                    if let url = URL(string: pane) { Links.open(url) }
                }
                Button("Check Again") { model.onConnectTasks?() }
                    .accessibilityIdentifier("check-tasks")
            }
        } else if model.taskAccess == .notAsked || !model.settings.tasks.isOn {
            ContentUnavailableView {
                Label("Connect Apple Reminders", systemImage: "checklist")
            } description: {
                Text(
                    "Your buddy can come when something in the Reminders app is due. VitaBuddy changes nothing there, except to tick off what you mark as done."
                )
            } actions: {
                Button("Connect Reminders") { model.onConnectTasks?() }
                    .accessibilityIdentifier("connect-tasks")
            }
        } else {
            form
        }
    }

    private var form: some View {
        Form {
            Section {
                TimePicker(title: "At", id: "task-time", minutes: settings.dayTime)
                Toggle(isOn: settings.tellsOverdue) {
                    Text("Overdue reminders")
                    Text("Once each day, until they are done.")
                }
                .accessibilityIdentifier("overdue")
            } header: {
                Text("Reminders Without a Time")
            } footer: {
                note("Reminders with a time come at that time.")
            }
            Section("Quiet Hours") {
                Toggle("Allow during quiet hours", isOn: settings.allowsInQuietHours)
                    .accessibilityIdentifier("task-quiet")
            }
            Section("Sound") {
                SoundRows(standard: model.settings.sound, sound: settings.sound, tone: settings.tone)
            }
            Section {
                ForEach(model.taskLists) { list in
                    Toggle(isOn: isShown(list)) {
                        Text(list.title)
                        if !list.account.isEmpty { Text(list.account) }
                    }
                    .accessibilityIdentifier("list-\(list.id)")
                }
                if model.taskLists.isEmpty { Text("No lists found").foregroundStyle(.secondary) }
            } header: {
                Text("Lists")
            } footer: {
                HStack {
                    note(
                        "Apple’s own notifications can be turned off in System Settings, Notifications, Reminders."
                    )
                    Spacer()
                    Button("Disconnect") { model.settings.tasks.isOn = false }
                        .accessibilityIdentifier("disconnect-tasks")
                }
            }
        }
        .formStyle(.grouped)
        .centredRows()
    }

    private func isShown(_ list: TaskList) -> Binding<Bool> {
        Binding {
            !model.settings.tasks.hiddenLists.contains(list.id)
        } set: { isShown in
            if isShown {
                model.settings.tasks.hiddenLists.remove(list.id)
            } else {
                model.settings.tasks.hiddenLists.insert(list.id)
            }
        }
    }

    private func note(_ text: String) -> some View {
        Text(text).font(.caption).foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}
