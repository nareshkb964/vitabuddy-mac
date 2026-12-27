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
                Section("Sound") {
                    SoundRows(standard: settings.sound, sound: $reminder.sound, tone: $reminder.tone)
                }
                extras
            }
            .formStyle(.grouped)
            preview.frame(width: 300)
        }
        // Keeps the preview beside the form in a wide window.
        .frame(maxWidth: 1020)
    }

    // MARK: - Preview

    private var preview: some View {
        VStack(spacing: 12) {
            PreviewStage(scene: scene)
            Button("Try on Screen", action: onTry)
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
        Section("Message") {
            // One row for all, so no lines are drawn between them.
            VStack(spacing: 12) {
                field("Name", $reminder.name, .name, Reminder.Limit.name, "name", blank: "Reminder")
                field(
                    "Question",
                    $reminder.question,
                    .question,
                    Reminder.Limit.question,
                    "question",
                    blank: reminder.displayName
                )
                field("Sub-line", $reminder.detail, .detail, Reminder.Limit.detail, "detail", blank: "None")
            }
        }
    }

    private var when: some View {
        Section("Schedule") {
            Picker("Remind me", selection: $reminder.schedule.mode) {
                Text("At Regular Intervals").tag(Schedule.Mode.interval)
                Text("At Set Times").tag(Schedule.Mode.times)
            }
            .accessibilityIdentifier("schedule-menu")

            switch reminder.schedule.mode {
            case .interval:
                MinutesRow(
                    title: "Every",
                    unit: "minutes",
                    id: "interval",
                    sliderRange: 5...240,
                    step: 5,
                    range: Reminder.intervalRange,
                    minutes: $reminder.schedule.intervalMinutes
                )
            case .times:
                ForEach(reminder.schedule.times.indices, id: \.self) { index in
                    HStack {
                        TimePicker(title: "Time \(index + 1)", id: "time-\(index)", minutes: time(at: index))
                        Button("Remove Time", systemImage: "minus.circle") {
                            reminder.schedule.times.remove(at: index)
                        }
                        .labelStyle(.iconOnly)
                        .buttonStyle(.borderless)
                        .help("Remove Time")
                    }
                }
                Button("Add Time") {
                    // Two hours after the last one is a handy start.
                    let last = reminder.schedule.times.last ?? 7 * 60
                    reminder.schedule.times.append((last + 120) % 1440)
                }
                .accessibilityIdentifier("add-time")
            }

            DayRows(days: $reminder.schedule.days)

            if reminder.schedule.mode == .interval {
                Toggle("Only during certain hours", isOn: $reminder.schedule.hasActiveHours)
                    .accessibilityIdentifier("active-hours")
                if reminder.schedule.hasActiveHours {
                    TimePicker(title: "From", id: "active-start", minutes: $reminder.schedule.activeStart)
                    TimePicker(title: "To", id: "active-end", minutes: $reminder.schedule.activeEnd)
                }
            }
            Toggle(isOn: $reminder.ignoresQuietHours) {
                Text("Allow during quiet hours")
                Text("For important reminders, such as medicine.")
            }
            .accessibilityIdentifier("ignores-quiet-hours")
        }
    }

    private var goal: some View {
        Section("Daily Goal") {
            NumberRows(
                title: "Goal",
                choices: [(0, "None")] + [2, 4, 6, 8, 10].map { ($0, "\($0) times a day") },
                range: 0...99,
                step: 1,
                unit: "times a day",
                id: "goal",
                value: $reminder.dailyGoal
            )
            if reminder.dailyGoal > 0 {
                Toggle("Stop for the day when reached", isOn: $reminder.stopsAtGoal)
            }
        }
    }

    private var answers: some View {
        Section("Answers") {
            Picker("Buttons", selection: responseMode) {
                Text("Yes and No").tag(ResponseMode.yesNo)
                Text("Single Button").tag(ResponseMode.single)
            }
            .accessibilityIdentifier("buttons-menu")
            VStack(spacing: 12) {
                answer(.yes, label: $reminder.yesLabel, reply: $reminder.yesReply)
                if reminder.responseMode == .yesNo {
                    answer(.no, label: $reminder.noLabel, reply: $reminder.noReply)
                }
            }
            Toggle("Offer “\(Reminder.laterLabel)”", isOn: $reminder.offersLater)
        }
    }

    private var extras: some View {
        Section("Character") {
            Picker("Character", selection: $reminder.character) {
                Text("Default").tag(CharacterKind?.none)
                Divider()
                ForEach(CharacterKind.allCases) { Text($0.name).tag(CharacterKind?.some($0)) }
            }
            .accessibilityIdentifier("character-menu")
        }
    }

    // MARK: - Helpers

    @ViewBuilder
    private func answer(_ answer: Answer, label: Binding<String>, reply: Binding<String>) -> some View {
        let id = answer.rawValue
        let isYes = answer == .yes
        let isSingle = reminder.responseMode == .single
        let name = isYes ? "Yes" : "No"
        field(
            isSingle ? "Button" : "\(name) button",
            label,
            isYes ? .yesLabel : .noLabel,
            Reminder.Limit.label,
            "\(id)-label",
            blank: reminder.responseMode.defaultLabel(for: answer)
        )
        field(
            isSingle ? "Reply" : "\(name) reply",
            reply,
            isYes ? .yesReply : .noReply,
            Reminder.Limit.reply,
            "\(id)-reply",
            blank: "None"
        )
    }

    private func field(
        _ title: String,
        _ text: Binding<String>,
        _ field: Field,
        _ limit: Int,
        _ id: String,
        blank: String
    ) -> some View {
        TextRow(title: title, blank: blank, limit: limit, id: id, text: text, focus: $focus, equals: field)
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
}
