import Foundation

/// Ready-made reminders, so adding one takes a single click.
public enum ReminderTemplate: String, CaseIterable, Identifiable, Sendable {
    case water
    case stretch
    case eyes
    case walk
    case posture
    case blank

    public var id: String { rawValue }

    /// A new reminder with its own id.
    public var reminder: Reminder {
        switch self {
        case .water:
            .water()
        case .stretch:
            Reminder(
                name: "Stretch",
                question: "Time to stretch!",
                detail: "Stand up and reach for the ceiling.",
                yesLabel: "I did it",
                noLabel: "Not now",
                yesReply: "Feels good, right?"
            )
        case .eyes:
            Reminder(
                name: "Rest Eyes",
                question: "Give your eyes a rest",
                detail: "Look at something far away for a moment.",
                responseMode: .single,
                yesLabel: "Done",
                yesReply: "Nice and fresh!",
                schedule: Schedule(intervalMinutes: 30)
            )
        case .walk:
            Reminder(
                name: "Walk",
                question: "How about a short walk?",
                detail: "Five minutes is plenty.",
                yesLabel: "Let’s go",
                noLabel: "Not now",
                yesReply: "Enjoy the fresh air!",
                schedule: Schedule(intervalMinutes: 120),
                dailyGoal: 2
            )
        case .posture:
            Reminder(
                name: "Posture",
                question: "Sit up straight!",
                responseMode: .single,
                yesLabel: "Done",
                yesReply: "Looking good!",
                schedule: Schedule(intervalMinutes: 45)
            )
        case .blank:
            Reminder(
                name: "New Reminder",
                question: "Time for a break!",
                detail: "Ready to take one now?",
                yesReply: "Great, enjoy it!"
            )
        }
    }
}
