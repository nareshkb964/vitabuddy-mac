import AppKit
import OSLog
import VitaBuddyCore

/// Owns the reminders and connects the scheduler, the menu and the character.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let options = LaunchOptions.current()
    private let logger = Logger(subsystem: "com.vitabuddy.app", category: "reminders")
    private lazy var store = ReminderStore(defaults: options.defaults)
    private lazy var reminders = store.load()
    private lazy var scheduler = ReminderScheduler(gap: options.gap)
    private lazy var buddy = BuddyController(timing: options.timing)
    private lazy var statusItem = StatusItemController(actions: self)
    private var timer: Timer?
    #if DEBUG
        private var testDriver: TestDriver?
    #endif

    func applicationDidFinishLaunching(_ notification: Notification) {
        buddy.onPhaseChange = { [weak self] phase in self?.phaseChanged(to: phase) }
        #if DEBUG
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

    private func change(_ id: UUID, _ edit: (inout Reminder) -> Void) {
        guard let index = reminders.firstIndex(where: { $0.id == id }) else { return }
        edit(&reminders[index])
        do {
            try store.save(reminders)
        } catch {
            logger.error("Could not save reminders: \(error)")
        }
        reschedule()
    }

    /// Call after the reminders change.
    private func reschedule() {
        let items = reminders.filter(\.isEnabled).map { reminder in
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
        guard let next = scheduler.next, let reminder = reminders.first(where: { $0.id == next.id })
        else { return .nothingOn }
        return .next(name: reminder.name, date: next.date)
    }
}

extension AppDelegate: StatusItemActions {
    var menuState: MenuState {
        MenuState(
            status: status.text(now: .now),
            isPaused: scheduler.isPaused,
            isVisiting: buddy.isVisiting,
            reminders: reminders,
            nextID: scheduler.next?.id
        )
    }

    func remindNow(_ id: UUID) {
        guard let reminder = reminders.first(where: { $0.id == id }) else { return }
        buddy.summon(for: reminder)
    }

    func togglePause() {
        if scheduler.isPaused { scheduler.resume(now: .now) } else { scheduler.pause() }
        refresh()
    }

    func setInterval(_ id: UUID, minutes: Int) {
        change(id) { $0.intervalMinutes = minutes }
    }

    func setEnabled(_ id: UUID, _ isEnabled: Bool) {
        change(id) { $0.isEnabled = isEnabled }
    }
}
