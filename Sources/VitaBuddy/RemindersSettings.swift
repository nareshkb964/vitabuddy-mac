import SwiftUI
import VitaBuddyCore

/// List of reminders on the left, editor on the right. Changes apply at once.
struct RemindersSettings: View {
    @Bindable var model: RemindersModel
    let onRemindNow: (UUID) -> Void
    @State private var selection: UUID?
    @State private var isConfirmingDelete = false

    var body: some View {
        HStack(spacing: 0) {
            VStack(spacing: 0) {
                list
                Divider()
                listButtons
            }
            .frame(width: 220)
            Divider()
            detail.frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .onAppear { selection = selection ?? model.reminders.first?.id }
        .alert("Delete “\(selected?.displayName ?? "")”?", isPresented: $isConfirmingDelete) {
            Button("Delete", role: .destructive) {
                if let selection { self.selection = model.reminders.delete(selection) }
            }
            .accessibilityIdentifier("confirm-delete")
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("You can’t undo this.")
        }
    }

    private var selected: Reminder? { selection.flatMap { model[$0] } }

    private var list: some View {
        List(selection: $selection) {
            ForEach(model.reminders) { reminder in
                HStack {
                    VStack(alignment: .leading) {
                        Text(reminder.displayName).lineLimit(1)
                        Text("Every \(reminder.intervalMinutes) min")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Toggle("Turn on \(reminder.displayName)", isOn: binding(for: reminder).isEnabled)
                        .labelsHidden()
                        .toggleStyle(.switch)
                        .controlSize(.mini)
                }
                .padding(.vertical, 2)
            }
            .onMove { model.reminders.move(fromOffsets: $0, toOffset: $1) }
        }
    }

    private var listButtons: some View {
        HStack(spacing: 4) {
            iconButton("Add Reminder", symbol: "plus", id: "add-reminder") {
                selection = model.reminders.addNew()
            }
            iconButton("Delete Reminder", symbol: "minus", id: "delete-reminder") {
                isConfirmingDelete = true
            }
            .disabled(selected == nil)
            iconButton("Duplicate Reminder", symbol: "plus.square.on.square", id: "duplicate-reminder") {
                if let selection { self.selection = model.reminders.duplicate(selection) }
            }
            .disabled(selected == nil)
            Spacer()
        }
        .buttonStyle(.borderless)
        .padding(6)
    }

    private func iconButton(
        _ title: String,
        symbol: String,
        id: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .labelStyle(.iconOnly)
                .frame(width: 24, height: 20)
                .contentShape(.rect)
        }
        .help(title)
        .accessibilityIdentifier(id)
    }

    @ViewBuilder private var detail: some View {
        if let selected {
            ReminderEditor(reminder: binding(for: selected)) { onRemindNow(selected.id) }
                // A fresh editor per reminder, so half-typed text never moves to another one.
                .id(selected.id)
        } else {
            ContentUnavailableView(
                model.reminders.isEmpty ? "No Reminders" : "No Reminder Selected",
                systemImage: "drop",
                description: Text(
                    model.reminders.isEmpty ? "Click + to add your first one." : "Choose one from the list."
                )
            )
        }
    }

    /// Looks the reminder up by id each time, so it stays safe after a delete or a move.
    private func binding(for reminder: Reminder) -> Binding<Reminder> {
        Binding {
            model[reminder.id] ?? reminder
        } set: {
            model[reminder.id] = $0
        }
    }
}
