import AppKit
import VitaBuddyCore

/// Connects the scheduler, the menu and the character.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let options = LaunchOptions.current()
    private lazy var settings = SettingsStore(defaults: options.defaults)
    private lazy var scheduler = ReminderScheduler(interval: interval, now: .now)
    private lazy var buddy = BuddyController(timing: options.timing)
    private lazy var statusItem = StatusItemController(actions: self)
    private var timer: Timer?
    #if DEBUG
        private var testDriver: TestDriver?
    #endif

    private var interval: TimeInterval {
        options.intervalOverride ?? TimeInterval(settings.intervalMinutes * 60)
    }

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
        refresh()
    }

    @objc private func didWake() {
        refresh()
    }

    private func phaseChanged(to phase: Phase) {
        switch phase {
        case .walkingIn: scheduler.visitStarted()
        case .hidden: scheduler.visitEnded(now: .now)
        default: return
        }
        refresh()
    }

    /// Call after anything that changes the schedule.
    private func refresh() {
        statusItem.showPaused(scheduler.isPaused)
        timer?.invalidate()
        timer = nil
        guard let nextFire = scheduler.nextFire else { return }
        let timer = Timer(fire: nextFire, interval: 0, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?.timerFired() }
        }
        timer.tolerance = min(scheduler.interval * 0.05, 5)
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private func timerFired() {
        if scheduler.isDue(now: .now) {
            buddy.summon()
        } else {
            refresh()
        }
    }
}

extension AppDelegate: StatusItemActions {
    var menuState: MenuState {
        MenuState(
            status: ReminderStatus.text(
                nextFire: scheduler.nextFire,
                isPaused: scheduler.isPaused,
                now: .now
            ),
            isPaused: scheduler.isPaused,
            isVisiting: buddy.isVisiting,
            intervalMinutes: settings.intervalMinutes
        )
    }

    func remindNow() {
        buddy.summon()
    }

    func togglePause() {
        if scheduler.isPaused { scheduler.resume(now: .now) } else { scheduler.pause() }
        refresh()
    }

    func setInterval(minutes: Int) {
        settings.intervalMinutes = minutes
        scheduler.setInterval(interval, now: .now)
        refresh()
    }
}
