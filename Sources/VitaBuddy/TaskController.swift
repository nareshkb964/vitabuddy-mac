import AppKit
import VitaBuddyCore

/// Brings the character for tasks from Apple Reminders. It has its own timer,
/// like `CalendarController`.
@MainActor
final class TaskController {
    var conditions: (() -> CalendarController.Conditions)?

    private let source: TaskSource
    private let store: Store
    private let model: AppModel
    private let buddy: BuddyController
    private let options: LaunchOptions
    private var agenda: TaskAgenda
    private var gate: HoldGate
    private var tasks: [AppleTask] = []
    private var settings: TaskSettings
    private var timer: Timer?
    private var reloadTimer: Timer?
    private var loading: Task<Void, Never>?
    private var current: [AppleTask] = []
    private var isLater = false
    private var earliestVisit = Date.distantPast

    init(source: TaskSource, store: Store, model: AppModel, buddy: BuddyController, options: LaunchOptions) {
        self.source = source
        self.store = store
        self.model = model
        self.buddy = buddy
        self.options = options
        settings = model.settings.tasks
        agenda = TaskAgenda(seen: store.loadSeenTasks())
        gate = HoldGate(grace: options.holdGrace)
        source.onChange = { [weak self] in self?.reload() }
        model.onConnectTasks = { [weak self] in self?.connect() }
    }

    private var isOn: Bool { settings.isOn && source.access == .granted }

    /// Nil when there is nothing to tell.
    var countToday: Int? {
        let count = isOn ? agenda.countToday(now: .now) : 0
        return count > 0 ? count : nil
    }

    /// Reads the tasks again. Call at launch, after sleep and when the clock changed.
    func reload() {
        loading?.cancel()
        reloadTimer?.invalidate()
        model.taskAccess = source.access
        guard isOn else {
            tasks = []
            model.taskLists = []
            return update()
        }
        model.taskLists = source.lists().sorted { ($0.account, $0.title) < ($1.account, $1.title) }
        // The app reports its own changes. This one is for the days moving on.
        let timer = Timer(timeInterval: 3600, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?.reload() }
        }
        timer.tolerance = 60
        RunLoop.main.add(timer, forMode: .common)
        reloadTimer = timer
        loading = Task { [weak self, source] in
            let tasks = await source.tasks(before: .now + 2 * 86_400)
            // A newer reload has taken over.
            guard let self, !Task.isCancelled else { return }
            self.tasks = tasks
            update()
        }
    }

    func settingsChanged() {
        guard model.settings.tasks != settings else { return }
        let wasOn = settings.isOn
        settings = model.settings.tasks
        if wasOn == settings.isOn { update() } else { reload() }
    }

    private func update() {
        agenda.update(tasks: tasks, settings: settings, now: .now)
        // Ticked off on another device while the character was asking.
        if let task = current.first, current.count == 1, !agenda.contains(task) { _ = buddy.leaveEarly() }
        refresh()
    }

    private func connect() {
        Task {
            if source.access == .notAsked { await source.requestAccess() }
            // Turning it on reloads. After a no, this shows how to allow it.
            if source.access == .granted, !settings.isOn {
                model.settings.tasks.isOn = true
            } else {
                reload()
            }
        }
    }

    // MARK: - Visits

    /// Call after a visit and when a pause or quiet hours change.
    func refresh() {
        timer?.invalidate()
        timer = nil
        guard isOn, !buddy.isVisiting, let date = agenda.wakeDate(now: .now) else { return }
        startTimer(at: max(date, earliestVisit))
    }

    private func startTimer(at date: Date) {
        timer?.invalidate()
        let timer = Timer(fire: date, interval: 0, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?.timerFired() }
        }
        timer.tolerance = min(max(date.timeIntervalSinceNow, 0) * 0.01, 1)
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private func timerFired() {
        guard !buddy.isVisiting, let conditions = conditions?() else { return }
        // A pause calls `refresh` when it ends.
        if conditions.pause != nil { return }
        if conditions.isQuiet, !settings.allowsInQuietHours {
            if let end = conditions.quietUntil { startTimer(at: end) }
            return
        }
        let due = agenda.due(now: .now)
        guard !due.isEmpty else { return refresh() }
        guard gate.opens(isHeld: conditions.isHeld, now: .now) else {
            return startTimer(at: .now + options.holdCheck)
        }
        current = due
        isLater = false
        agenda.markSeen(due, now: .now)
        saveSeen()
        var reminder = TaskMessage.reminder(for: due, now: .now)
        reminder.sound = settings.sound
        reminder.tone = settings.tone
        buddy.summon(
            for: reminder,
            settings: model.settings,
            purpose: .task,
            spoken: TaskMessage.spoken(for: due, saysTitles: model.settings.sound.saysTitles)
        )
    }

    func answered(_ answer: Answer) {
        switch answer {
        case .no: break
        case .later: isLater = true
        case .yes:
            guard current.count == 1, let task = current.first else { return Links.openReminders() }
            if task.canComplete, !source.complete(task) {
                buddy.model.scene.reminder.yesReply = "I couldn’t tick it off. Please do it in Reminders."
            }
        }
    }

    /// - Parameter isInterrupted: a call cut the visit short.
    func visitEnded(isInterrupted: Bool) {
        if isInterrupted {
            agenda.postpone(current, until: .now)
        } else if isLater {
            agenda.postpone(current, until: .now + options.later)
        }
        current = []
        restAfterVisit()
    }

    /// Leaves some time between any two visits.
    func restAfterVisit() {
        earliestVisit = .now + options.gap
        refresh()
    }

    private func saveSeen() {
        // Losing this only means that a task may come twice.
        try? store.save(seenTasks: agenda.seen)
    }
}
