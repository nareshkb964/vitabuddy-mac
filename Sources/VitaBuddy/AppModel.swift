import Foundation
import Observation
import VitaBuddyCore

/// The one copy of everything the user sets up. The menu and the settings
/// window both edit it.
@MainActor
@Observable
final class AppModel {
    var reminders: [Reminder] {
        didSet { if reminders != oldValue { onRemindersChange?() } }
    }
    var settings: AppSettings {
        didSet { if settings != oldValue { onSettingsChange?() } }
    }
    /// Only `AppDelegate` changes this, together with the file.
    var history: History
    /// `CalendarController` keeps these two up to date.
    var calendarAccess = CalendarAccess.notAsked
    var calendars: [CalendarInfo] = []
    /// Asks for access if needed, and turns the calendar on.
    @ObservationIgnored var onConnectCalendar: (() -> Void)?
    /// The same for Apple Reminders, from `TaskController`.
    var taskAccess = CalendarAccess.notAsked
    var taskLists: [TaskList] = []
    @ObservationIgnored var onConnectTasks: (() -> Void)?
    @ObservationIgnored var onRemindersChange: (() -> Void)?
    @ObservationIgnored var onSettingsChange: (() -> Void)?
    /// Deletes one reminder's history, or all of it.
    @ObservationIgnored var onDeleteHistory: ((UUID?) -> Void)?

    init(reminders: [Reminder], settings: AppSettings, history: History) {
        self.reminders = reminders
        self.settings = settings
        self.history = history
    }
}
