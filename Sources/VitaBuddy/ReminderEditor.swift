import SwiftUI
import VitaBuddyCore

struct ReminderEditor: View {
    @Binding var reminder: Reminder
    let onRemindNow: () -> Void

    var body: some View {
        Form {
            Section {
                field("Name", $reminder.name, limit: Reminder.Limit.name, id: "name", blank: "Reminder")
                LabeledContent("Remind me every") {
                    HStack(spacing: 4) {
                        TextField("Minutes", value: interval, format: .number)
                            .labelsHidden()
                            .multilineTextAlignment(.trailing)
                            .frame(width: 56)
                            .accessibilityIdentifier("interval")
                        Stepper("Minutes", value: interval, in: Reminder.intervalRange, step: 5)
                            .labelsHidden()
                        Text("minutes")
                    }
                }
            }
            Section("Question") {
                field(
                    "Question",
                    $reminder.question,
                    limit: Reminder.Limit.question,
                    id: "question",
                    blank: reminder.displayName
                )
                field(
                    "Sub line",
                    $reminder.detail,
                    limit: Reminder.Limit.detail,
                    id: "detail",
                    blank: "None"
                )
            }
            Section("Answers") {
                Picker("Response", selection: responseMode) {
                    Text("Yes / No").tag(ResponseMode.yesNo)
                    Text("Single button").tag(ResponseMode.single)
                }
                .pickerStyle(.segmented)
                field(
                    reminder.responseMode == .single ? "Button" : "Yes button",
                    $reminder.yesLabel,
                    limit: Reminder.Limit.label,
                    id: "yes-label",
                    blank: reminder.responseMode.defaultLabel(for: .yes)
                )
                field(
                    reminder.responseMode == .single ? "Reply" : "Reply to yes",
                    $reminder.yesReply,
                    limit: Reminder.Limit.reply,
                    id: "yes-reply",
                    blank: "Says nothing"
                )
                if reminder.responseMode == .yesNo {
                    field(
                        "No button",
                        $reminder.noLabel,
                        limit: Reminder.Limit.label,
                        id: "no-label",
                        blank: reminder.responseMode.defaultLabel(for: .no)
                    )
                    field(
                        "Reply to no",
                        $reminder.noReply,
                        limit: Reminder.Limit.reply,
                        id: "no-reply",
                        blank: "Says nothing"
                    )
                }
            }
            Section {
                Button("Remind Me Now", action: onRemindNow)
                    .accessibilityIdentifier("remind-now")
            }
        }
        .formStyle(.grouped)
    }

    private var interval: Binding<Int> {
        Binding {
            reminder.intervalMinutes
        } set: {
            reminder.intervalMinutes = Reminder.clampedInterval($0)
        }
    }

    private var responseMode: Binding<ResponseMode> {
        Binding {
            reminder.responseMode
        } set: {
            reminder.setResponseMode($0)
        }
    }

    /// - Parameter blank: grey text that shows what happens when the field is empty.
    private func field(
        _ title: String,
        _ text: Binding<String>,
        limit: Int,
        id: String,
        blank: String
    ) -> some View {
        TextField(title, text: text, prompt: Text(blank))
            .accessibilityIdentifier(id)
            .onChange(of: text.wrappedValue) { _, new in
                if new.count > limit { text.wrappedValue = String(new.prefix(limit)) }
            }
    }
}
