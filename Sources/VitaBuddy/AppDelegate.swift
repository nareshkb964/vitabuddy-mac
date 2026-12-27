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
    private lazy var model = AppModel(reminders: store.loadReminders(), settings: store.loadSettings())
    private lazy var log = store.loadLog()
    private lazy var scheduler = ReminderScheduler(gap: options.gap, calendar: calendar)
    private lazy var buddy = BuddyController(timing: options.timing, walkOverride: options.walk)
    private lazy var statusItem = StatusItemController(actions: self)
    private lazy var settingsWindow = SettingsWindowController(model: model) { [weak self] in
        self?.summon(for: $0, isTrial: true)
    }
    private var timer: Timer?
    /// The user chose "Later" during this visit.
    private var isSnoozing = false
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
        }
        #if DEBUG
            if CommandLine.arguments.contains("--night") {
                NSApp.appearance = NSAppearance(named: .darkAqua)
            }
            if Snapshots.renderIfRequested() { return NSApp.terminate(nil) }
            testDriver = TestDriver(buddy: buddy, statusItem: statusItem)
        #endif
        NSApp.mainMenu = MainMenu.make(target: self, openSettings: #selector(openSettings))
        observeClock()
        reschedule()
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
        refresh()
    }

    @objc private func clockChanged() {
        scheduler.replan(now: .now)
        refresh()
    }

    // MARK: - Visits

    private func summon(for reminder: Reminder, isTrial: Bool) {
        buddy.summon(for: reminder, settings: model.settings, isTrial: isTrial)
    }

    private func phaseChanged(to phase: Phase) {
        switch phase {
        case .walkingIn:
            isSnoozing = false
            if !buddy.isTrial { scheduler.visitStarted(buddy.model.scene.reminder.id) }
        case .hidden:
            if !buddy.isTrial {
                scheduler.visitEnded(now: .now, snooze: isSnoozing ? options.later : nil)
            }
        default:
            return
        }
        // Also after a trial, because a reminder may have come due meanwhile.
        refresh()
    }

    private func answered(_ answer: Answer) {
        guard !buddy.isTrial else { return }
        switch answer {
        case .yes:
            log.add(buddy.model.scene.reminder.id, now: .now, calendar: calendar)
            save { try store.save(log) }
            // The goal may have been reached.
            reschedule()
        case .later:
            isSnoozing = true
        case .no:
            break
        }
    }

    // MARK: - Schedule

    /// Gives the scheduler the reminders that are on. Unchanged ones keep their countdown.
    private func reschedule() {
        let now = Date.now
        let items = model.reminders.filter(\.isEnabled).map { reminder in
            ReminderScheduler.Item(
                id: reminder.id,
                schedule: reminder.schedule,
                interval: options.intervalOverride,
                restsUntil: reminder.restsUntil(count: count(reminder), now: now, calendar: calendar)
            )
        }
        scheduler.update(items, now: now)
        refresh()
    }

    /// Call after anything that changes the schedule.
    private func refresh() {
        statusItem.showPaused(scheduler.isPaused)
        timer?.invalidate()
        timer = nil
        guard !buddy.isVisiting, let date = scheduler.wakeDate else { return }
        let timer = Timer(fire: date, interval: 0, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?.timerFired() }
        }
        timer.tolerance = min(max(date.timeIntervalSinceNow, 0) * 0.05, 5)
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private func timerFired() {
        if let id = scheduler.due(now: .now) {
            remindNow(id)
        } else {
            refresh()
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

    private var status: ReminderStatus {
        if scheduler.isPaused { return .paused }
        if buddy.isVisiting { return .visiting }
        guard let next = scheduler.next, let reminder = model.reminders[next.id] else { return .nothingOn }
        return .next(name: reminder.displayName, date: next.date)
    }
}

extension AppDelegate: StatusItemActions {
    var menuState: MenuState {
        MenuState(
            status: status.text(now: .now),
            isPaused: scheduler.isPaused,
            isVisiting: buddy.isVisiting,
            reminders: model.reminders,
            progress: model.reminders.reduce(into: [:]) { $0[$1.id] = $1.progress(count: count($1)) },
            nextID: scheduler.next?.id
        )
    }

    func remindNow(_ id: UUID) {
        if let reminder = model.reminders[id] { summon(for: reminder, isTrial: false) }
    }

    func togglePause() {
        if scheduler.isPaused { scheduler.resume(now: .now) } else { scheduler.pause() }
        refresh()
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
