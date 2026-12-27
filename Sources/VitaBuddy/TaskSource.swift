import EventKit
import Foundation
import VitaBuddyCore

/// Where tasks come from: Apple's Reminders app, or a sample in tests.
@MainActor
protocol TaskSource: AnyObject {
    var access: CalendarAccess { get }
    /// Called when something changes in the Reminders app.
    var onChange: (() -> Void)? { get set }
    /// Shows the macOS question, if it was not answered before.
    func requestAccess() async
    func lists() -> [TaskList]
    /// Open tasks with a date before this one.
    func tasks(before end: Date) async -> [AppleTask]
    /// Ticks a task off. Returns false if that was not possible.
    func complete(_ task: AppleTask) -> Bool
}

/// Reads the reminders of this Mac. The only thing it ever changes is to tick
/// one off when the user clicks Done.
@MainActor
final class MacTasks: TaskSource {
    var onChange: (() -> Void)?
    private var store = EKEventStore()
    private var observer: NSObjectProtocol?

    init() {
        observer = NotificationCenter.default.addObserver(
            forName: .EKEventStoreChanged,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.onChange?() }
        }
    }

    var access: CalendarAccess {
        switch EKEventStore.authorizationStatus(for: .reminder) {
        case .fullAccess: .granted
        case .notDetermined: .notAsked
        default: .denied
        }
    }

    func requestAccess() async {
        // An error means the same as a no, which `access` reports.
        _ = try? await store.requestFullAccessToReminders()
        // A store made before the answer keeps seeing nothing.
        store = EKEventStore()
    }

    func lists() -> [TaskList] {
        store.calendars(for: .reminder).map {
            TaskList(id: $0.calendarIdentifier, title: $0.title, account: $0.source?.title ?? "")
        }
    }

    func tasks(before end: Date) async -> [AppleTask] {
        await Self.fetch(before: end, from: SharedStore(store: store))
    }

    /// EventKit lets any thread read from a store, but does not say so to Swift.
    private struct SharedStore: @unchecked Sendable {
        let store: EKEventStore
    }

    /// Not on the main actor, because EventKit answers on a queue of its own.
    nonisolated private static func fetch(before end: Date, from shared: SharedStore) async -> [AppleTask] {
        let store = shared.store
        let search = store.predicateForIncompleteReminders(
            withDueDateStarting: nil,
            ending: end,
            calendars: nil
        )
        return await withCheckedContinuation { continuation in
            store.fetchReminders(matching: search) { reminders in
                continuation.resume(returning: (reminders ?? []).compactMap(task))
            }
        }
    }

    nonisolated private static func task(_ reminder: EKReminder) -> AppleTask? {
        guard let parts = reminder.dueDateComponents, let list = reminder.calendar,
            let due = dueDate(parts)
        else { return nil }
        return AppleTask(
            id: reminder.calendarItemIdentifier,
            listID: list.calendarIdentifier,
            listTitle: list.title,
            title: reminder.title ?? "",
            due: due,
            hasTime: parts.hour != nil,
            canComplete: list.allowsContentModifications
        )
    }

    nonisolated private static func dueDate(_ parts: DateComponents) -> Date? {
        var calendar = Calendar(identifier: .gregorian)
        // A date without a time is the same day everywhere.
        if parts.hour != nil, let zone = parts.timeZone { calendar.timeZone = zone }
        var parts = parts
        parts.calendar = nil
        parts.timeZone = nil
        return calendar.date(from: parts)
    }

    func complete(_ task: AppleTask) -> Bool {
        guard let reminder = store.calendarItem(withIdentifier: task.id) as? EKReminder else { return false }
        // Ticked off elsewhere meanwhile. A repeating one has then moved on to
        // its next date, which must stay open.
        guard !reminder.isCompleted, reminder.dueDateComponents.flatMap(Self.dueDate) == task.due else {
            return true
        }
        reminder.isCompleted = true
        do {
            try store.save(reminder, commit: true)
            return true
        } catch {
            store.reset()
            return false
        }
    }
}

#if DEBUG
    /// Tasks from a JSON file, with times counted from the launch. Tests use it
    /// instead of the reminders of this Mac.
    @MainActor
    final class SampleTasks: TaskSource {
        private struct File: Decodable {
            struct Item: Decodable {
                var list: String
                var title: String
                /// Seconds from now.
                var dueIn: TimeInterval?
                /// Days from today, for tasks without a time.
                var day: Int?
                /// False makes ticking off fail.
                var saves: Bool?
            }
            var access: CalendarAccess
            var refuses: Bool?
            var lists: [TaskList]
            var tasks: [Item]
        }

        static var onComplete: ((String) -> Void)?

        var onChange: (() -> Void)?
        private(set) var access: CalendarAccess
        private let file: File
        private let launch = Date.now
        private var completed: Set<String> = []

        /// - Parameter path: nil gives an empty list that was not asked for yet.
        init(path: String?) {
            do {
                file =
                    try path.map {
                        try JSONDecoder().decode(File.self, from: Data(contentsOf: URL(filePath: $0)))
                    } ?? File(access: .notAsked, lists: [], tasks: [])
            } catch {
                fatalError("Cannot load the sample tasks: \(error)")
            }
            access = file.access
        }

        func requestAccess() async { access = file.refuses == true ? .denied : .granted }

        func lists() -> [TaskList] { file.lists }

        func tasks(before end: Date) async -> [AppleTask] {
            let calendar = Calendar.autoupdatingCurrent
            let today = calendar.startOfDay(for: launch)
            return file.tasks.map { item in
                let day = item.day.flatMap { calendar.date(byAdding: .day, value: $0, to: today) }
                return AppleTask(
                    id: item.title,
                    listID: item.list,
                    listTitle: file.lists.first { $0.id == item.list }?.title ?? "",
                    title: item.title,
                    due: day ?? launch + (item.dueIn ?? 0),
                    hasTime: day == nil
                )
            }
            .filter { !completed.contains($0.id) && $0.due < end }
        }

        func complete(_ task: AppleTask) -> Bool {
            guard file.tasks.first(where: { $0.title == task.id })?.saves != false else { return false }
            completed.insert(task.id)
            Self.onComplete?(task.title)
            onChange?()
            return true
        }
    }
#endif
