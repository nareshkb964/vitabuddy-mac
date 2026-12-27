import Foundation

/// One of the lists in Apple's Reminders app.
public struct TaskList: Codable, Equatable, Identifiable, Sendable {
    public var id: String
    public var title: String
    /// Such as "iCloud".
    public var account: String

    public init(id: String, title: String, account: String) {
        self.id = id
        self.title = title
        self.account = account
    }
}

/// An open reminder from Apple's Reminders app that has a date. It is called a
/// task here, because `Reminder` is one of VitaBuddy's own.
public struct AppleTask: Equatable, Identifiable, Sendable {
    public var id: String
    public var listID: String
    public var listTitle: String
    public var title: String
    /// Midnight if it has no time.
    public var due: Date
    public var hasTime: Bool
    /// False for a shared list the user may only read.
    public var canComplete: Bool

    public init(
        id: String,
        listID: String,
        listTitle: String,
        title: String,
        due: Date,
        hasTime: Bool,
        canComplete: Bool = true
    ) {
        self.id = id
        self.listID = listID
        self.listTitle = listTitle
        self.title = title
        self.due = due
        self.hasTime = hasTime
        self.canComplete = canComplete
    }
}

/// What the user wants from Apple Reminders.
public struct TaskSettings: Codable, Equatable, Sendable {
    public var isOn = false
    /// Lists to leave out, so that a new list counts.
    public var hiddenLists: Set<String> = []
    /// When to tell about overdue tasks and those without a time, in minutes after midnight.
    public var dayTime = 9 * 60
    /// Whether overdue tasks come once each morning.
    public var tellsOverdue = true
    public var allowsInQuietHours = false
    /// Nil follows the sound chosen for the whole app.
    public var sound: SoundStyle?
    public var tone: Tone?

    public init() {}

    public init(from decoder: any Decoder) throws {
        self.init()
        let values = try decoder.container(keyedBy: CodingKeys.self)
        isOn = values.lenient(.isOn) ?? isOn
        hiddenLists = values.lenient(.hiddenLists) ?? hiddenLists
        dayTime = values.lenient(.dayTime) ?? dayTime
        tellsOverdue = values.lenient(.tellsOverdue) ?? tellsOverdue
        allowsInQuietHours = values.lenient(.allowsInQuietHours) ?? allowsInQuietHours
        sound = values.lenient(.sound)
        tone = values.lenient(.tone)
    }
}

/// Hands out tasks when they are due: once at their time, and then once each morning.
public struct TaskAgenda: Sendable {
    /// With more than this waiting, one visit tells about all of them.
    public static let mostSingleVisits = 3

    private struct Entry {
        /// Holds the due date too, so a task that moves or repeats comes again.
        var id: String
        var task: AppleTask
        var date: Date
        var expires: Date
    }

    private let calendar: Calendar
    private var tasks: [AppleTask] = []
    private var entries: [Entry] = []
    /// "Ask me in 10 minutes", and visits cut short by a call.
    private var postponed: [Entry] = []
    /// Entries already shown, and until when to remember them. Holds no titles.
    public private(set) var seen: [String: Date]

    public init(calendar: Calendar = .autoupdatingCurrent, seen: [String: Date] = [:]) {
        self.calendar = calendar
        self.seen = seen
    }

    public mutating func update(tasks: [AppleTask], settings: TaskSettings, now: Date) {
        self.tasks = tasks.filter { !settings.hiddenLists.contains($0.listID) }
        entries = self.tasks.flatMap { entries(for: $0, settings: settings, now: now) }
        postponed = postponed.filter { contains($0.task) }
        seen = seen.filter { $0.value > now }
    }

    /// Whether it is still open and due at the same time.
    public func contains(_ task: AppleTask) -> Bool {
        tasks.contains { $0.id == task.id && $0.due == task.due }
    }

    private var pending: [Entry] {
        (postponed + entries.filter { seen[$0.id] == nil }).sorted { $0.date < $1.date }
    }

    /// When to call `due(now:)` again.
    public func wakeDate(now: Date) -> Date? {
        pending.first { $0.expires > now }?.date
    }

    /// The tasks for one visit: a single one, or all of them if there are many.
    public func due(now: Date) -> [AppleTask] {
        var known: Set<String> = []
        let due = pending.filter { $0.date <= now && now < $0.expires }.map(\.task)
            .filter { known.insert($0.id).inserted }
        return due.count > Self.mostSingleVisits ? due : Array(due.prefix(1))
    }

    /// Call when tasks are shown.
    public mutating func markSeen(_ shown: [AppleTask], now: Date) {
        let ids = Set(shown.map(\.id))
        postponed.removeAll { ids.contains($0.task.id) }
        for entry in entries where ids.contains(entry.task.id) && entry.date <= now {
            // A day longer, in case the clock changes.
            seen[entry.id] = entry.expires.addingTimeInterval(86_400)
        }
    }

    public mutating func postpone(_ shown: [AppleTask], until date: Date) {
        for task in shown where contains(task) {
            postponed.removeAll { $0.task.id == task.id }
            postponed.append(
                Entry(id: task.id, task: task, date: date, expires: date.addingTimeInterval(86_400))
            )
        }
    }

    /// Open tasks due today, whether their time has passed or not.
    public func countToday(now: Date) -> Int {
        tasks.count { calendar.isDate($0.due, inSameDayAs: now) }
    }

    // MARK: - Planning

    private func entries(for task: AppleTask, settings: TaskSettings, now: Date) -> [Entry] {
        let dueDay = calendar.startOfDay(for: task.due)
        let name = "\(task.id)|\(Int(task.due.timeIntervalSince1970))"
        var entries: [Entry] = []
        if let date = task.hasTime ? task.due : time(settings.dayTime, on: dueDay),
            let next = day(after: dueDay)
        {
            // One that is due just before midnight still gets its hour.
            let expires = max(next, date.addingTimeInterval(3600))
            entries.append(Entry(id: "\(name)|due", task: task, date: date, expires: expires))
        }
        guard settings.tellsOverdue else { return entries }
        let today = calendar.startOfDay(for: now)
        for day in [today, day(after: today)].compactMap(\.self) where dueDay < day {
            guard let date = time(settings.dayTime, on: day), let next = self.day(after: day) else {
                continue
            }
            let id = "\(name)|\(Int(day.timeIntervalSince1970))"
            entries.append(Entry(id: id, task: task, date: date, expires: next))
        }
        return entries
    }

    private func day(after day: Date) -> Date? { calendar.date(byAdding: .day, value: 1, to: day) }

    private func time(_ minutes: Int, on day: Date) -> Date? {
        calendar.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: day)
    }
}

/// What the character says about tasks.
public enum TaskMessage {
    public static func reminder(
        for tasks: [AppleTask],
        now: Date,
        calendar: Calendar = .autoupdatingCurrent,
        locale: Locale = .autoupdatingCurrent
    ) -> Reminder {
        guard tasks.count == 1, let task = tasks.first else {
            return Reminder(
                name: "Apple Reminders",
                question: "\(tasks.count) reminders are waiting",
                detail: shortened(tasks.map(title).joined(separator: ", "), to: Reminder.Limit.detail),
                yesLabel: "Show",
                noLabel: "OK",
                yesReply: "Here they are!",
                noReply: "Got it!"
            )
        }
        return Reminder(
            name: "Apple Reminders",
            question: shortened(title(task), to: Reminder.Limit.question),
            detail: shortened(
                [dueText(task, now: now, calendar: calendar, locale: locale), task.listTitle]
                    .filter { !$0.isBlank }.joined(separator: " · "),
                to: Reminder.Limit.detail
            ),
            responseMode: task.canComplete ? .yesNo : .single,
            yesLabel: task.canComplete ? "Done" : "OK",
            noLabel: "Not Yet",
            yesReply: task.canComplete ? "Well done! I ticked it off." : "Got it!",
            noReply: "Oh… it stays on your list."
        )
    }

    /// What to say aloud. Without titles, nobody nearby learns anything.
    public static func spoken(for tasks: [AppleTask], saysTitles: Bool) -> String {
        guard tasks.count == 1, let task = tasks.first else { return "\(tasks.count) reminders are waiting" }
        return saysTitles ? "Reminder: \(title(task))" : "You have a reminder"
    }

    private static func title(_ task: AppleTask) -> String {
        task.title.isBlank ? "Untitled reminder" : task.title
    }

    private static func dueText(_ task: AppleTask, now: Date, calendar: Calendar, locale: Locale) -> String {
        let style = Date.FormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone)
        if calendar.isDate(task.due, inSameDayAs: now) {
            return task.hasTime ? "Due at \(task.due.formatted(style.hour().minute()))" : "Due today"
        }
        return "Overdue since \(task.due.formatted(style.day().month(.wide)))"
    }

    private static func shortened(_ text: String, to limit: Int) -> String {
        text.count <= limit ? text : text.prefix(limit - 1).trimmingCharacters(in: .whitespaces) + "…"
    }
}
