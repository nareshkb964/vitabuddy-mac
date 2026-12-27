import SwiftUI
import VitaBuddyCore

/// List of reminders on the left, editor in the middle, preview on the right.
/// Changes apply at once.
struct RemindersSettings: View {
    @Bindable var model: AppModel
    let onTry: (Reminder) -> Void
    @State private var selection: UUID?
    @State private var isConfirmingDelete = false

    var body: some View {
        HStack(spacing: 0) {
            VStack(spacing: 0) {
                list
                Divider()
                listButtons
            }
            .background(Theme.list)
            .clipShape(.rect(cornerRadius: 8))
            .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(Theme.listBorder) }
            .frame(width: 210)
            .padding([.leading, .vertical], 20)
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

    private var selected: Reminder? { selection.flatMap { model.reminders[$0] } }

    private var list: some View {
        List(selection: $selection) {
            ForEach(model.reminders) { reminder in
                HStack {
                    VStack(alignment: .leading) {
                        Text(reminder.displayName).lineLimit(1)
                        Text(reminder.schedule.summary)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Toggle("Turn on \(reminder.displayName)", isOn: binding(for: reminder).isEnabled)
                        .labelsHidden()
                        .toggleStyle(.switch)
                        .controlSize(.mini)
                }
                .padding(.vertical, 3)
            }
            .onMove { model.reminders.move(fromOffsets: $0, toOffset: $1) }
        }
        .listStyle(.inset)
        .scrollContentBackground(.hidden)
        .contextMenu(forSelectionType: UUID.self) { ids in
            if let id = ids.first {
                Button("Duplicate") { selection = model.reminders.duplicate(id) }
                Button("Delete…") {
                    selection = id
                    isConfirmingDelete = true
                }
            }
        }
        .onDeleteCommand { isConfirmingDelete = selected != nil }
    }

    private var listButtons: some View {
        HStack(spacing: 0) {
            addMenu {
                Image(systemName: "plus").frame(width: 26, height: 22).contentShape(.rect)
            }
            .menuStyle(.button)
            .menuIndicator(.hidden)
            .fixedSize()
            .help("Add Reminder")
            .accessibilityLabel("Add Reminder")
            .accessibilityIdentifier("add-reminder")
            iconButton("Delete Reminder", symbol: "minus", id: "delete-reminder") {
                isConfirmingDelete = true
            }
            Spacer()
            iconButton("Duplicate Reminder", symbol: "plus.square.on.square", id: "duplicate-reminder") {
                if let selection { self.selection = model.reminders.duplicate(selection) }
            }
        }
        .buttonStyle(.borderless)
        .padding(4)
    }

    private func addMenu(@ViewBuilder label: () -> some View) -> some View {
        Menu {
            ForEach(ReminderTemplate.allCases.filter { $0 != .blank }) { template in
                Button(template.reminder.name, systemImage: template.symbol) { add(template) }
            }
            Divider()
            Button("New Reminder", systemImage: ReminderTemplate.blank.symbol) { add(.blank) }
        } label: {
            label()
        }
    }

    private func add(_ template: ReminderTemplate) {
        selection = model.reminders.add(template)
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
                .frame(width: 26, height: 22)
                .contentShape(.rect)
                .foregroundStyle(selected == nil ? .tertiary : .primary)
        }
        .help(title)
        .accessibilityIdentifier(id)
        .disabled(selected == nil)
    }

    @ViewBuilder private var detail: some View {
        if let selected {
            ReminderEditor(reminder: binding(for: selected), settings: model.settings) { onTry(selected) }
                // A fresh editor per reminder, so half-typed text never moves to another one.
                .id(selected.id)
        } else {
            ContentUnavailableView {
                Label("No Reminder Selected", systemImage: "bell")
            } description: {
                Text("Select a reminder in the list, or add a new one.")
            } actions: {
                addMenu { Text("Add Reminder") }.fixedSize()
            }
        }
    }

    /// Looks the reminder up by id each time, so it stays safe after a delete or a move.
    private func binding(for reminder: Reminder) -> Binding<Reminder> {
        Binding {
            model.reminders[reminder.id] ?? reminder
        } set: {
            model.reminders[reminder.id] = $0
        }
    }
}

extension ReminderTemplate {
    fileprivate var symbol: String {
        switch self {
        case .water: "drop.fill"
        case .stretch: "figure.flexibility"
        case .eyes: "eye"
        case .walk: "figure.walk"
        case .posture: "figure.seated.side"
        case .blank: "square.and.pencil"
        }
    }
}
