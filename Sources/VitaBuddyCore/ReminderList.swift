import Foundation

/// Editing the list of reminders. The order matters: it is the menu order, and
/// it decides who goes first when two are due at the same moment.
extension [Reminder] {
    /// Reads or replaces one reminder. Writing to an unknown id, or writing nil, does nothing.
    public subscript(id: UUID) -> Reminder? {
        get { first { $0.id == id } }
        set {
            guard let newValue, let index = firstIndex(where: { $0.id == id }) else { return }
            self[index] = newValue
        }
    }

    /// Adds a reminder with starter texts at the end. Returns its id.
    public mutating func addNew() -> UUID {
        let reminder = Reminder(
            name: "New Reminder",
            question: "Time for a break!",
            detail: "Ready to take one now?",
            yesReply: "Great, enjoy it!"
        )
        append(reminder)
        return reminder.id
    }

    /// Adds a copy right after the original. Returns the copy's id.
    public mutating func duplicate(_ id: UUID) -> UUID? {
        guard let index = firstIndex(where: { $0.id == id }) else { return nil }
        var copy = self[index]
        copy.id = UUID()
        let suffix = " Copy"
        copy.name = copy.displayName.prefix(Reminder.Limit.name - suffix.count) + suffix
        insert(copy, at: index + 1)
        return copy.id
    }

    /// Returns the neighbour to select next, or nil when the list is now empty.
    public mutating func delete(_ id: UUID) -> UUID? {
        guard let index = firstIndex(where: { $0.id == id }) else { return nil }
        remove(at: index)
        return isEmpty ? nil : self[Swift.min(index, count - 1)].id
    }
}
