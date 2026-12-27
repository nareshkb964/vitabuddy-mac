import AppKit
import OSLog
import VitaBuddyCore

/// Owns the reminders and connects the scheduler, the menu and the character.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let options = LaunchOptions.current()
    private let logger = Logger(subsystem: "com.vitabuddy.app", category: "reminders")
    private lazy var store = ReminderStore(defaults: options.defaults)
    private lazy var model = RemindersModel(store.load()) { [weak self] in self?.remindersChanged() }
    private lazy var scheduler = ReminderScheduler(gap: options.gap)
    private lazy var buddy = BuddyController(timing: options.timing)
    private lazy var statusItem = StatusItemController(actions: self)
    private lazy var settingsWindow = SettingsWindowController(model: model) { [weak self] id in
        self?.remindNow(id)
    }
    private var timer: Timer?
    #if DEBUG
        private var testDriver: TestDriver?
    #endif

    func applicationDidFinishLaunching(_ notification: Notification) {
        buddy.onPhaseChange = { [weak self] phase in self?.phaseChanged(to: phase) }
        #if DEBUG
            if CommandLine.arguments.contains("--night") {
                NSApp.appearance = NSAppearance(named: .darkAqua)
            }
            if TestDriver.renderSnapshotsIfRequested() { return NSApp.terminate(nil) }
            testDriver = TestDriver(buddy: buddy, statusItem: statusItem)
        #endif
        // Timers stand still during sleep, so check again on wake.
        NSWorkspace.shared.notificationCenter.addObserver(
            self,
            selector: #selector(didWake),
            name: NSWorkspace.didWakeNotification,
            object: nil
        )
        NSApp.mainMenu = MainMenu.make(target: self, openSettings: #selector(openSettings))
        reschedule()
    }

    @objc private func didWake() {
        refresh()
    }

    private func phaseChanged(to phase: Phase) {
        switch phase {
        case .walkingIn: scheduler.visitStarted(buddy.model.reminder.id)
        case .hidden: scheduler.visitEnded(now: .now)
        default: return
        }
        refresh()
    }

    private func remindersChanged() {
        do {
            try store.save(model.reminders)
        } catch {
            logger.error("Could not save reminders: \(error)")
        }
        reschedule()
    }

    /// Gives the scheduler the reminders that are on. Unchanged ones keep their countdown.
    private func reschedule() {
        let items = model.reminders.filter(\.isEnabled).map { reminder in
            ReminderScheduler.Item(
                id: reminder.id,
                interval: options.intervalOverride ?? TimeInterval(reminder.intervalMinutes * 60)
            )
        }
        scheduler.update(items, now: .now)
        refresh()
    }

    /// Call after anything that changes the schedule.
    private func refresh() {
        statusItem.showPaused(scheduler.isPaused)
        timer?.invalidate()
        timer = nil
        guard let date = scheduler.wakeDate else { return }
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

    private var status: ReminderStatus {
        if scheduler.isPaused { return .paused }
        if buddy.isVisiting { return .visiting }
        guard let next = scheduler.next, let reminder = model[next.id]
        else { return .nothingOn }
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
            nextID: scheduler.next?.id
        )
    }

    func remindNow(_ id: UUID) {
        if let reminder = model[id] { buddy.summon(for: reminder) }
    }

    func togglePause() {
        if scheduler.isPaused { scheduler.resume(now: .now) } else { scheduler.pause() }
        refresh()
    }

    func setInterval(_ id: UUID, minutes: Int) {
        model[id]?.intervalMinutes = minutes
    }

    func setEnabled(_ id: UUID, _ isEnabled: Bool) {
        model[id]?.isEnabled = isEnabled
    }

    @objc func openSettings() {
        settingsWindow.show()
    }
}
