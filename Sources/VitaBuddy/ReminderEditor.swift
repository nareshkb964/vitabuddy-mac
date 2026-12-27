import SwiftUI
import VitaBuddyCore

struct ReminderEditor: View {
    @Binding var reminder: Reminder
    let settings: AppSettings
    let onTry: () -> Void

    private enum Field {
        case name, question, detail, yesLabel, noLabel, yesReply, noReply
    }
    @FocusState private var focus: Field?

    var body: some View {
        HStack(spacing: 0) {
            Form {
                texts
                when
                goal
                answers
                extras
            }
            .formStyle(.grouped)
            preview.frame(width: 300)
        }
    }

    // MARK: - Preview

    private var preview: some View {
        VStack(spacing: 12) {
            PreviewStage(scene: scene)
            Button("Try on Screen", action: onTry)
                .controlSize(.large)
                .accessibilityIdentifier("try")
            Text("Trying it does not count toward your goal.")
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer()
        }
        .padding(.top, 20)
        .padding(.horizontal, 12)
    }

    /// Shows the reaction whose reply is being edited.
    private var scene: BuddyScene {
        let phase: Phase =
            switch focus {
            case .yesReply: .reacting(.happy)
            case .noReply: .reacting(.sad)
            default: .asking
            }
        return BuddyScene(
            phase: phase,
            reminder: reminder,
            character: reminder.character ?? settings.character,
            scale: 0.85
        )
    }

    // MARK: - Sections

    private var texts: some View {
        Section("What it says") {
            field("Name", $reminder.name, .name, Reminder.Limit.name, "name", blank: "Reminder")
            field(
                "Question",
                $reminder.question,
                .question,
                Reminder.Limit.question,
                "question",
                blank: reminder.displayName
            )
            field("Sub line", $reminder.detail, .detail, Reminder.Limit.detail, "detail", blank: "Nothing")
        }
    }

    private var when: some View {
        Section("When") {
            Picker("Remind me", selection: $reminder.schedule.mode) {
                Text("Every so often").tag(Schedule.Mode.interval)
                Text("At set times").tag(Schedule.Mode.times)
            }
            .pickerStyle(.segmented)
            .labelsHidden()

            switch reminder.schedule.mode {
            case .interval:
                VStack(alignment: .leading, spacing: 10) {
                    ChipRow(
                        choices: Reminder.intervalChoices.map { ($0, Self.shortText(minutes: $0)) },
                        id: "interval",
                        selection: $reminder.schedule.intervalMinutes
                    )
                    HStack {
                        Text("Or every")
                        NumberBox(
                            title: "Minutes",
                            range: Reminder.intervalRange,
                            id: "interval",
                            value: $reminder.schedule.intervalMinutes
                        )
                        Text("minutes")
                    }
                }
                Toggle("Only at certain hours", isOn: $reminder.schedule.hasActiveHours)
                    .accessibilityIdentifier("active-hours")
                if reminder.schedule.hasActiveHours {
                    HStack {
                        Text("From")
                        TimeBox(title: "From", id: "active-start", minutes: $reminder.schedule.activeStart)
                        Text("to")
                        TimeBox(title: "To", id: "active-end", minutes: $reminder.schedule.activeEnd)
                    }
                }
            case .times:
                ForEach(reminder.schedule.times.indices, id: \.self) { index in
                    HStack {
                        TimeBox(title: "Time \(index + 1)", id: "time-\(index)", minutes: time(at: index))
                        Spacer()
                        Button("Remove Time", systemImage: "minus.circle.fill") {
                            reminder.schedule.times.remove(at: index)
                        }
                        .labelStyle(.iconOnly)
                        .buttonStyle(.borderless)
                    }
                }
                Button("Add Time", systemImage: "plus") {
                    // Two hours after the last one is a handy start.
                    let last = reminder.schedule.times.last ?? 7 * 60
                    reminder.schedule.times.append((last + 120) % 1440)
                }
                .accessibilityIdentifier("add-time")
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("On these days").font(.subheadline).foregroundStyle(.secondary)
                DayPicker(days: $reminder.schedule.days)
                HStack(spacing: 12) {
                    Button("Every day") { reminder.schedule.days = Schedule.everyDay }
                    Button("Weekdays") { reminder.schedule.days = Schedule.weekdays }
                    Button("Weekend") { reminder.schedule.days = Schedule.weekend }
                }
                .buttonStyle(.link)
                .font(.caption)
            }
        }
    }

    private var goal: some View {
        Section("Daily goal") {
            VStack(alignment: .leading, spacing: 10) {
                ChipRow(
                    choices: [(0, "No goal")] + [2, 4, 6, 8, 10].map { ($0, "\($0)") },
                    id: "goal",
                    selection: $reminder.dailyGoal
                )
                HStack {
                    Text("Or")
                    NumberBox(title: "Goal", range: 0...99, id: "goal", value: $reminder.dailyGoal)
                    Text("times a day")
                }
            }
            if reminder.dailyGoal > 0 {
                Toggle("Stop for the day once I reach it", isOn: $reminder.stopsAtGoal)
            }
        }
    }

    private var answers: some View {
        Section("Answers") {
            Picker("Buttons", selection: responseMode) {
                Text("Yes / No").tag(ResponseMode.yesNo)
                Text("Single button").tag(ResponseMode.single)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            answer(
                reminder.responseMode == .single ? "Button" : "Yes button",
                .yes,
                label: $reminder.yesLabel,
                reply: $reminder.yesReply
            )
            if reminder.responseMode == .yesNo {
                answer("No button", .no, label: $reminder.noLabel, reply: $reminder.noReply)
            }
            Toggle("Offer “Ask me in 10 minutes”", isOn: $reminder.offersLater)
        }
    }

    private var extras: some View {
        Section("Who comes") {
            Picker("Character", selection: $reminder.character) {
                Text("Same as in the Character tab").tag(CharacterKind?.none)
                Divider()
                ForEach(CharacterKind.allCases) { Text($0.name).tag(CharacterKind?.some($0)) }
            }
        }
    }

    // MARK: - Helpers

    private func answer(
        _ title: String,
        _ answer: Answer,
        label: Binding<String>,
        reply: Binding<String>
    ) -> some View {
        let id = answer.rawValue
        return HStack(alignment: .top, spacing: 12) {
            field(
                title,
                label,
                answer == .yes ? .yesLabel : .noLabel,
                Reminder.Limit.label,
                "\(id)-label",
                blank: reminder.responseMode.defaultLabel(for: answer)
            )
            .frame(width: 130)
            field(
                "Reply",
                reply,
                answer == .yes ? .yesReply : .noReply,
                Reminder.Limit.reply,
                "\(id)-reply",
                blank: "Says nothing"
            )
        }
    }

    private func field(
        _ title: String,
        _ text: Binding<String>,
        _ field: Field,
        _ limit: Int,
        _ id: String,
        blank: String
    ) -> some View {
        BoxField(title: title, blank: blank, limit: limit, id: id, text: text, focus: $focus, equals: field)
    }

    private var responseMode: Binding<ResponseMode> {
        Binding {
            reminder.responseMode
        } set: {
            reminder.setResponseMode($0)
        }
    }

    /// The row may still be on screen for a moment after its time is removed.
    private func time(at index: Int) -> Binding<Int> {
        Binding {
            reminder.schedule.times.indices.contains(index) ? reminder.schedule.times[index] : 0
        } set: {
            if reminder.schedule.times.indices.contains(index) { reminder.schedule.times[index] = $0 }
        }
    }

    private static func shortText(minutes: Int) -> String {
        minutes < 60 ? "\(minutes) min" : Schedule.text(minutes: minutes)
    }
}
