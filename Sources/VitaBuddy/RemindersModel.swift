import Foundation
import Observation
import VitaBuddyCore

/// The one copy of the reminders. The menu and the settings window both edit it.
@MainActor
@Observable
final class RemindersModel {
    var reminders: [Reminder] {
        didSet { if reminders != oldValue { onChange() } }
    }
    @ObservationIgnored private let onChange: () -> Void

    init(_ reminders: [Reminder], onChange: @escaping () -> Void) {
        self.reminders = reminders
        self.onChange = onChange
    }

    subscript(id: UUID) -> Reminder? {
        get { reminders[id] }
        set { reminders[id] = newValue }
    }
}
