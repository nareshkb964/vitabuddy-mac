import AppKit
import OSLog
import VitaBuddyCore

/// Connects the saved data, the scheduler, the menu and the character.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let options = LaunchOptions.current()
    private let logger = Logger(subsystem: "com.vitabuddy.app", category: "app")
    private let calendar = Calendar.autoupdatingCurrent
    private lazy var store = Store(defaults: options.defaults)
    private lazy var historyFile = HistoryFile(url: options.historyURL)
    private lazy var model = AppModel(
        reminders: store.loadReminders(),
        settings: store.loadSettings(),
        history: loadHistory()
    )
    private lazy var log = store.loadLog()
    private lazy var scheduler = ReminderScheduler(gap: options.gap, calendar: calendar)
    private lazy var gate = HoldGate(grace: options.holdGrace)
    private lazy var buddy = BuddyController(timing: options.timing, walkOverride: options.walk)
    private lazy var agenda = CalendarController(
        source: calendarSource,
        store: store,
        model: model,
        buddy: buddy,
        options: options
    )
    private lazy var tasks = TaskController(
        source: taskSource,
        store: store,
        model: model,
        buddy: buddy,
        options: options
    )
    private let sounds = SoundPlayer()
    private lazy var statusItem = StatusItemController(actions: self)
    private lazy var settingsWindow = SettingsWindowController(model: model, sounds: sounds) { [weak self] in
        self?.summon(for: $0, purpose: .trial)
    }
    private var timer: Timer?
    /// Looks for the start of a call during a visit.
    private var callTimer: Timer?
    /// What the user answered during this visit.
    private var outcome: Visit.Outcome?
    /// The same for a task, which is not kept in the history.
    private var hasAnswer = false
    /// This visit was cut short by a call.
    private var isInterrupted = false
    #if DEBUG
        private var testDriver: TestDriver?
    #endif

    func applicationDidFinishLaunching(_ notification: Notification) {
        buddy.onPhaseChange = { [weak self] in self?.phaseChanged(to: $0) }
        buddy.onAnswer = { [weak self] in self?.answered($0) }
        model.onRemindersChange = { [weak self] in
            guard let self else { return }
            save { try store.save(model.reminders) }
            reschedule()
        }
        model.onSettingsChange = { [weak self] in
            guard let self else { return }
            save { try store.save(model.settings) }
            agenda.settingsChanged()
            tasks.settingsChanged()
            if model.settings.sound.isMuted { sounds.stop() }
            // Quiet hours may have changed.
            reschedule()
            agenda.refresh()
            tasks.refresh()
        }
        model.onDeleteHistory = { [weak self] in self?.deleteHistory($0) }
        #if DEBUG
            if CommandLine.arguments.contains("--night") {
                NSApp.appearance = NSAppearance(named: .darkAqua)
            }
            if Snapshots.renderIfRequested() { return NSApp.terminate(nil) }
            if options.defaults != .standard { Surroundings.simulated = [] }
            testDriver = TestDriver(buddy: buddy, statusItem: statusItem)
        #endif
        NSApp.mainMenu = MainMenu.make(target: self, openSettings: #selector(openSettings))
        // The first Water reminder gets its identity here. Without this it would
        // be a new one at each launch, and lose its count and history.
        save { try store.save(model.reminders) }
        observeClock()
        if let pause = store.loadPause() { scheduler.pause(pause) }
        let conditions: () -> CalendarController.Conditions = { [weak self] in
            guard let self else { return .init(isQuiet: false, isHeld: false) }
            return .init(
                pause: scheduler.pause,
                quietUntil: quietNow?.end(after: .now, calendar: calendar),
                isQuiet: quietNow != nil,
                isHeld: hold != nil
            )
        }
        agenda.conditions = conditions
        tasks.conditions = conditions
        // A holiday may have begun, or been moved.
        agenda.onUpdate = { [weak self] in self?.reschedule() }
        agenda.reload()
        tasks.reload()
    }

    /// Clicking the Dock icon, or opening the app again while it runs.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        openSettings()
        return false
    }

    private var taskSource: TaskSource {
        #if DEBUG
            if let sample = options.sampleTasks { return SampleTasks(path: sample.path) }
        #endif
        return MacTasks()
    }

    private var calendarSource: CalendarSource {
        #if DEBUG
            if let sample = options.sampleCalendar { return SampleCalendar(path: sample.path) }
        #endif
        return MacCalendar()
    }

    private func observeClock() {
        // Timers stand still during sleep, so check again on wake.
        NSWorkspace.shared.notificationCenter.addObserver(
            self,
            selector: #selector(didWake),
            name: NSWorkspace.didWakeNotification,
            object: nil
        )
        // Set times and active hours follow the clock on the wall.
        for name in [Notification.Name.NSSystemClockDidChange, .NSSystemTimeZoneDidChange] {
            NotificationCenter.default.addObserver(
                self,
                selector: #selector(clockChanged),
                name: name,
                object: nil
            )
        }
    }

    @objc private func didWake() {
        agenda.reload()
        tasks.reload()
        refresh()
    }

    @objc private func clockChanged() {
        scheduler.replan(now: .now)
        agenda.reload()
        tasks.reload()
        refresh()
    }

    // MARK: - Visits

    private func summon(for reminder: Reminder, purpose: BuddyController.Purpose) {
        buddy.summon(for: reminder, settings: model.settings, purpose: purpose)
    }

    private func phaseChanged(to phase: Phase) {
        sounds.phaseChanged(
            to: phase,
            scene: buddy.model.scene,
            spoken: buddy.spoken,
            settings: model.settings.sound
        )
        switch phase {
        case .walkingIn:
            outcome = nil
            hasAnswer = false
            isInterrupted = false
            switch buddy.purpose {
            case .reminder:
                scheduler.visitStarted(buddy.model.scene.reminder.id)
                watchForCalls()
            case .task:
                watchForCalls()
            case .calendar:
                startCallTimer { [weak self] in self?.agenda.watchVisit() }
            case .trial:
                break
            }
        case .walkingOut:
            callTimer?.invalidate()
            if buddy.purpose == .reminder, outcome == nil, !isInterrupted { record(.noAnswer) }
            return
        case .hidden:
            switch buddy.purpose {
            case .reminder:
                if isInterrupted {
                    scheduler.visitInterrupted(now: .now)
                } else {
                    scheduler.visitEnded(now: .now, snooze: outcome == .later ? options.later : nil)
                }
                agenda.restAfterVisit()
                tasks.restAfterVisit()
            case .calendar:
                scheduler.otherVisitEnded(now: .now)
                agenda.visitEnded()
                tasks.restAfterVisit()
            case .task:
                scheduler.otherVisitEnded(now: .now)
                agenda.restAfterVisit()
                tasks.visitEnded(isInterrupted: isInterrupted)
            case .trial:
                agenda.refresh()
                tasks.refresh()
            }
        default:
            return
        }
        // Also after a trial, because a reminder may have come due meanwhile.
        refresh()
    }

    private func answered(_ answer: Answer) {
        if buddy.purpose == .calendar { return agenda.answered(answer) }
        if buddy.purpose == .task {
            hasAnswer = true
            return tasks.answered(answer)
        }
        guard buddy.purpose == .reminder else { return }
        switch answer {
        case .yes:
            log.add(buddy.model.scene.reminder.id, now: .now, calendar: calendar)
            save { try store.save(log) }
            // The goal may have been reached.
            reschedule()
            record(.yes)
        case .no:
            record(.no)
        case .later:
            record(.later)
        }
    }

    // MARK: - Calls and being away

    /// The first thing that is going on and that the user wants to wait for.
    private var hold: Hold? {
        Hold.allCases.first {
            model.settings.waits(for: $0) && ($0 == .meeting ? agenda.isInMeeting : Surroundings.isActive($0))
        }
    }

    /// Sends the character away when a call starts. One that was asked for
    /// during a call stays.
    private func watchForCalls() {
        func calls() -> Set<Hold> {
            Set(
                Hold.allCases.filter {
                    $0.endsVisit && model.settings.waits(for: $0) && Surroundings.isActive($0)
                }
            )
        }
        let before = calls()
        startCallTimer { [weak self] in
            guard let self, !calls().isSubset(of: before) else { return }
            // Set first, because leaving reports the new phase at once.
            isInterrupted = outcome == nil && !hasAnswer
            if !buddy.leaveEarly() { isInterrupted = false }
        }
    }

    private func startCallTimer(_ check: @escaping @MainActor () -> Void) {
        callTimer?.invalidate()
        let timer = Timer(timeInterval: min(1, options.holdCheck), repeats: true) { _ in
            MainActor.assumeIsolated { check() }
        }
        RunLoop.main.add(timer, forMode: .common)
        callTimer = timer
    }

    // MARK: - History

    private func loadHistory() -> History {
        do {
            return try historyFile.load()
        } catch {
            logger.error("Could not read the history: \(error)")
            return History()
        }
    }

    private func record(_ outcome: Visit.Outcome) {
        self.outcome = outcome
        let reminder = buddy.model.scene.reminder
        let visit = Visit(
            reminder: reminder.id,
            name: reminder.displayName,
            date: .now,
            outcome: outcome,
            goal: reminder.dailyGoal
        )
        model.history.visits.append(visit)
        save { try historyFile.add(visit) }
    }

    private func deleteHistory(_ id: UUID?) {
        save {
            try historyFile.delete(id)
            model.history.visits.removeAll { id == nil || $0.reminder == id }
        }
    }

    // MARK: - Schedule

    /// Gives the scheduler the reminders that are on. Unchanged ones keep their countdown.
    private func reschedule() {
        updateSchedule()
        refresh()
    }

    private func updateSchedule() {
        let now = Date.now
        let isDayOff = model.settings.calendar.restsOnHolidays && agenda.isHoliday
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now))
        let items = model.reminders.filter(\.isEnabled).map { reminder in
            ReminderScheduler.Item(
                id: reminder.id,
                schedule: reminder.schedule,
                interval: options.intervalOverride,
                restsUntil: isDayOff && !reminder.ignoresQuietHours
                    ? tomorrow
                    : reminder.restsUntil(count: count(reminder), now: now, calendar: calendar),
                quiet: reminder.ignoresQuietHours ? nil : model.settings.quietHours.active
            )
        }
        scheduler.update(items, now: now)
    }

    /// Call after anything that changes the schedule.
    private func refresh() {
        statusItem.showPaused(scheduler.isPaused)
        timer?.invalidate()
        timer = nil
        guard !buddy.isVisiting, let date = scheduler.wakeDate else { return }
        startTimer(at: date)
    }

    private func startTimer(at date: Date) {
        let timer = Timer(fire: date, interval: 0, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?.timerFired() }
        }
        timer.tolerance = min(max(date.timeIntervalSinceNow, 0) * 0.05, 5)
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private func timerFired() {
        // A holiday may have begun since the last time.
        updateSchedule()
        let wasPaused = scheduler.isPaused
        let id = scheduler.due(now: .now)
        // The pause may just have run out.
        if wasPaused != scheduler.isPaused { savePause() }
        guard let id else { return refresh() }
        if gate.opens(isHeld: hold != nil, now: .now) {
            remindNow(id)
        } else {
            startTimer(at: .now + options.holdCheck)
        }
    }

    private func count(_ reminder: Reminder) -> Int {
        log.count(for: reminder.id, now: .now, calendar: calendar)
    }

    private func save(_ write: () throws -> Void) {
        do {
            try write()
        } catch {
            logger.error("Could not save: \(error)")
        }
    }

    /// Quiet hours, if it is that time.
    private var quietNow: DayWindow? {
        model.settings.quietHours.active.flatMap { $0.contains(.now, calendar: calendar) ? $0 : nil }
    }

    private var status: ReminderStatus {
        if let pause = scheduler.pause { return .paused(until: pause.until) }
        if buddy.isVisiting { return .visiting }
        if model.reminders.allSatisfy({ !$0.isEnabled }) { return .nothingOn }
        if let quiet = quietNow {
            return .quiet(until: quiet.end(after: .now, calendar: calendar))
        }
        if let hold { return .waiting(hold) }
        guard let next = scheduler.next, let reminder = model.reminders[next.id] else { return .nothingOn }
        return .next(name: reminder.displayName, date: next.date)
    }
}

extension AppDelegate: StatusItemActions {
    var menuState: MenuState {
        MenuState(
            status: status.text(now: .now),
            meeting: agenda.nextMeeting.map {
                "\($0.shortTitle) at \($0.start.formatted(date: .omitted, time: .shortened))"
            },
            tasks: tasks.countToday.map {
                $0 == 1 ? "1 Apple reminder due today" : "\($0) Apple reminders due today"
            },
            isPaused: scheduler.isPaused,
            isMuted: model.settings.sound.isMuted,
            isVisiting: buddy.isVisiting,
            reminders: model.reminders,
            progress: model.reminders.reduce(into: [:]) { $0[$1.id] = $1.progress(count: count($1)) },
            nextID: scheduler.next?.id
        )
    }

    func remindNow(_ id: UUID) {
        if let reminder = model.reminders[id] { summon(for: reminder, purpose: .reminder) }
    }

    func pause(_ choice: PauseChoice) {
        scheduler.pause(choice.pause(now: .now, calendar: calendar))
        savePause()
        refresh()
    }

    func resume() {
        scheduler.resume(now: .now)
        savePause()
        refresh()
    }

    func setMuted(_ isMuted: Bool) {
        model.settings.sound.isMuted = isMuted
    }

    private func savePause() {
        save { try store.save(scheduler.pause) }
        agenda.refresh()
        tasks.refresh()
    }

    func openHistory() {
        settingsWindow.show("History")
    }

    func setInterval(_ id: UUID, minutes: Int) {
        model.reminders[id]?.schedule.intervalMinutes = minutes
    }

    func setEnabled(_ id: UUID, _ isEnabled: Bool) {
        model.reminders[id]?.isEnabled = isEnabled
    }

    @objc func openSettings() {
        settingsWindow.show()
    }
}
