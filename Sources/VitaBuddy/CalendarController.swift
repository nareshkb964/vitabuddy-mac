import AppKit
import VitaBuddyCore

/// Keeps the agenda up to date and brings the character when an alert is due.
/// It has its own timer; `AppDelegate` looks after the other reminders.
@MainActor
final class CalendarController {
    /// What the rest of the app has to say about a visit now.
    struct Conditions {
        var pause: Pause?
        /// Nil outside quiet hours, or if they never end.
        var quietUntil: Date?
        var isQuiet: Bool
        /// Something the user wants to wait for.
        var isHeld: Bool
    }

    /// Called when holidays or meetings may have changed.
    var onUpdate: (() -> Void)?
    var conditions: (() -> Conditions)?

    private let source: CalendarSource
    private let store: Store
    private let model: AppModel
    private let buddy: BuddyController
    private let options: LaunchOptions
    private var agenda: Agenda
    private var events: [CalendarEvent] = []
    private var settings: CalendarSettings
    private var timer: Timer?
    private var reloadTimer: Timer?
    private var current: CalendarAlert?
    private var isLater = false
    private var isInterrupted = false
    private var earliestVisit = Date.distantPast

    init(
        source: CalendarSource,
        store: Store,
        model: AppModel,
        buddy: BuddyController,
        options: LaunchOptions
    ) {
        self.source = source
        self.store = store
        self.model = model
        self.buddy = buddy
        self.options = options
        settings = model.settings.calendar
        agenda = Agenda(seen: store.loadSeenAlerts())
        source.onChange = { [weak self] in self?.reload() }
        model.onConnectCalendar = { [weak self] in self?.connect() }
    }

    private var isOn: Bool { settings.isOn && source.access == .granted }

    // MARK: - For the rest of the app

    var isInMeeting: Bool { isOn && agenda.isInMeeting(now: .now) }
    var isHoliday: Bool { isOn && agenda.isHoliday(now: .now) }
    var nextMeeting: CalendarEvent? { isOn ? agenda.nextMeeting(now: .now) : nil }

    /// Reads the calendar again. Call at launch, after sleep and when the clock changed.
    func reload() {
        reloadTimer?.invalidate()
        model.calendarAccess = source.access
        events = []
        model.calendars = []
        if isOn {
            let now = Date.now
            model.calendars = source.calendars().sorted { ($0.account, $0.title) < ($1.account, $1.title) }
            // Early enough for a long meeting, late enough for the earliest birthday notice.
            events = source.events(from: now - 86_400, to: now + 16 * 86_400)
            // The calendar reports its own changes. This one is for the days moving on.
            let timer = Timer(timeInterval: 3600, repeats: false) { [weak self] _ in
                MainActor.assumeIsolated { self?.reload() }
            }
            timer.tolerance = 60
            RunLoop.main.add(timer, forMode: .common)
            reloadTimer = timer
        }
        update()
    }

    func settingsChanged() {
        guard model.settings.calendar != settings else { return }
        let wasOn = settings.isOn
        settings = model.settings.calendar
        if wasOn == settings.isOn { update() } else { reload() }
    }

    private func update() {
        let roles = model.calendars.map { ($0.id, settings.role(of: $0)) }
        agenda.update(
            events: events,
            roles: Dictionary(roles) { first, _ in first },
            settings: settings,
            now: .now
        )
        onUpdate?()
        refresh()
    }

    private func connect() {
        Task {
            if source.access == .notAsked { await source.requestAccess() }
            // Turning it on reloads. After a no, this shows how to allow it.
            if source.access == .granted, !settings.isOn {
                model.settings.calendar.isOn = true
            } else {
                reload()
            }
        }
    }

    // MARK: - Alerts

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
        // A meeting does not wait for the end of a call, but nobody sees a locked screen.
        let isLocked = Surroundings.isActive(.locked)
        let alert = due.first { $0.kind == .meeting ? !isLocked : !conditions.isHeld }
        guard let alert else { return startTimer(at: .now + options.holdCheck) }
        current = alert
        isLater = false
        isInterrupted = false
        agenda.markSeen(alert, now: .now)
        saveSeen()
        buddy.summon(
            for: message(alert),
            settings: model.settings,
            purpose: .calendar,
            laterLabel: alert.laterLabel,
            spoken: alert.spoken(now: .now, saysTitles: model.settings.sound.saysTitles)
        )
    }

    private func message(_ alert: CalendarAlert) -> Reminder {
        var reminder = alert.reminder(now: .now, hidesTitle: Surroundings.isInCall)
        reminder.sound = settings.sound
        reminder.tone = settings.tone
        return reminder
    }

    // MARK: - During a visit

    /// Call every second while the character is here for the calendar.
    func watchVisit() {
        guard let current else { return }
        if Surroundings.isActive(.locked) {
            isInterrupted = buddy.leaveEarly()
        } else if current.kind == .meeting, Surroundings.isInCall, buddy.model.scene.phase == .asking {
            // The call started while the title was showing.
            buddy.model.scene.reminder = message(current)
        }
    }

    func answered(_ answer: Answer) {
        switch answer {
        case .yes: if let url = current?.event.joinURL { Links.open(url) }
        case .no: break
        case .later: isLater = true
        }
    }

    func visitEnded() {
        if let current {
            if isInterrupted {
                agenda.postpone(current, until: .now)
            } else if isLater, let date = current.laterDate(now: .now, delay: options.later) {
                agenda.postpone(current, until: date)
            }
        }
        current = nil
        restAfterVisit()
    }

    /// Leaves some time between any two visits.
    func restAfterVisit() {
        earliestVisit = .now + options.gap
        refresh()
    }

    private func saveSeen() {
        // Losing this only means that an alert may come twice.
        try? store.save(seenAlerts: agenda.seen)
    }
}

/// Opens web links and apps.
@MainActor
enum Links {
    #if DEBUG
        /// Tests set this, so no browser opens.
        static var simulated: ((URL) -> Void)?
    #endif

    static func openReminders() {
        let id = "com.apple.reminders"
        if let app = NSWorkspace.shared.urlForApplication(withBundleIdentifier: id) { open(app) }
    }

    static func open(_ url: URL) {
        #if DEBUG
            if let simulated { return simulated(url) }
        #endif
        NSWorkspace.shared.open(url)
    }
}
