import SwiftUI
import VitaBuddyCore

/// List of reminders on the left, editor in the middle, preview on the right.
/// Changes apply at once.
struct RemindersSettings: View {
    @Bindable var model: AppModel
    let onTry: (Reminder) -> Void
    @State private var selection: UUID?
    @State private var isChoosing = false
    @State private var isConfirmingDelete = false

    var body: some View {
        HStack(spacing: 0) {
            VStack(spacing: 0) {
                list
                Divider()
                listButtons
            }
            .frame(width: 210)
            Divider()
            detail.frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .onAppear { selection = selection ?? model.reminders.first?.id }
        .onChange(of: selection) { _, new in if new != nil { isChoosing = false } }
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
    }

    private var listButtons: some View {
        HStack(spacing: 2) {
            Button {
                selection = nil
                isChoosing = true
            } label: {
                Label("Add", systemImage: "plus").padding(4).contentShape(.rect)
            }
            .accessibilityIdentifier("add-reminder")
            Spacer()
            iconButton("Duplicate Reminder", symbol: "plus.square.on.square", id: "duplicate-reminder") {
                if let selection { self.selection = model.reminders.duplicate(selection) }
            }
            iconButton("Delete Reminder", symbol: "trash", id: "delete-reminder") {
                isConfirmingDelete = true
            }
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
                .frame(width: 26, height: 22)
                .contentShape(.rect)
        }
        .help(title)
        .accessibilityIdentifier(id)
        .disabled(selected == nil)
    }

    @ViewBuilder private var detail: some View {
        if let selected, !isChoosing {
            ReminderEditor(reminder: binding(for: selected), settings: model.settings) { onTry(selected) }
                // A fresh editor per reminder, so half-typed text never moves to another one.
                .id(selected.id)
        } else {
            TemplateChooser { selection = model.reminders.add($0) }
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

private struct TemplateChooser: View {
    let onChoose: (ReminderTemplate) -> Void

    var body: some View {
        VStack(spacing: 6) {
            Text("What should your buddy remind you about?").font(.title2.bold())
            Text("Pick one to start with. You can change everything afterwards.").foregroundStyle(.secondary)
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(180), spacing: 12), count: 3), spacing: 12) {
                ForEach(ReminderTemplate.allCases) { template in
                    let reminder = template.reminder
                    Button {
                        onChoose(template)
                    } label: {
                        VStack(spacing: 8) {
                            Image(systemName: template.symbol).font(.title).foregroundStyle(
                                Theme.primaryButton
                            )
                            Text(template == .blank ? "Something Else" : reminder.name).font(.headline)
                            Text(template == .blank ? "Start from scratch" : reminder.schedule.summary)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .frame(width: 180, height: 110)
                        .background(Theme.stage, in: .rect(cornerRadius: 12))
                        .contentShape(.rect(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("template-\(template.rawValue)")
                }
            }
            .padding(.top, 16)
        }
        .padding()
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
