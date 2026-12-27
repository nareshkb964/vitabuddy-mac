import AppKit
import QuartzCore
import VitaBuddyCore

/// Runs a visit: ticks the director and moves the windows to match. Each screen
/// that shows the visit has a window, and all of them show the same scene.
@MainActor
final class BuddyController {
    var onPhaseChange: ((Phase) -> Void)?
    var onAnswer: ((Answer) -> Void)?
    let model = BuddyModel()
    /// Why the character is here.
    enum Purpose {
        case reminder
        /// From the settings window. It does not count.
        case trial
        case calendar
        /// From Apple Reminders.
        case task
    }
    private(set) var purpose = Purpose.reminder
    /// What the character says aloud, if it speaks.
    private(set) var spoken = ""
    /// One for each of `displays`.
    private(set) var panels: [BuddyPanel] = []
    /// Where the visit is shown.
    private(set) var displays: [Display] = []

    private let timing: BuddyDirector.Timing
    /// Replaces the time worked out from the distance. Tests use it.
    private let walkOverride: TimeInterval?
    private var director: BuddyDirector
    /// One for each of `displays`.
    private var routes: [Route] = []
    private var choice = ScreenChoice.active
    private var frameTimer: Timer?
    private var lastTick: CFTimeInterval = 0

    init(timing: BuddyDirector.Timing, walkOverride: TimeInterval?) {
        self.timing = timing
        self.walkOverride = walkOverride
        director = BuddyDirector(timing: timing)
        NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.screensChanged() }
        }
    }

    var isVisiting: Bool { director.phase != .hidden }

    /// Does nothing when a visit is already under way.
    func summon(
        for reminder: Reminder,
        settings: AppSettings,
        purpose: Purpose,
        laterLabel: String = Reminder.laterLabel,
        spoken: String? = nil
    ) {
        guard !isVisiting, !Screens.connected.isEmpty else { return }
        var generator = SystemRandomNumberGenerator()
        let scene = BuddyScene(
            reminder: reminder,
            laterLabel: laterLabel,
            character: reminder.character ?? settings.character,
            scale: settings.size.scale,
            isAnimated: settings.isAnimated && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion,
            speed: settings.speed,
            entry: settings.enterFrom.resolved(using: &generator),
            exit: settings.leaveToward.resolved(using: &generator),
            stop: settings.stopAt
        )
        model.scene = scene
        choice = settings.screen
        show(on: choice.displays(from: Screens.displays, active: Screens.active))
        // The longest walk sets the time for all screens.
        func duration(_ edge: ScreenEdge) -> TimeInterval {
            routes.map { $0.duration(edge: edge, speed: scene.speed) }.max() ?? 0
        }
        var timing = timing
        // Without a way to go, the walk is a short fade.
        timing.walkIn =
            walkOverride
            ?? (scene.travels(scene.entry) ? duration(scene.entry) : 0.4)
        timing.walkOut =
            walkOverride
            ?? (scene.travels(scene.exit) ? duration(scene.exit) : 0.4)

        self.purpose = purpose
        self.spoken = spoken ?? reminder.displayQuestion
        director.summon(timing: timing)
        publishPhase()
        placePanels()
        for panel in panels { panel.orderFrontRegardless() }
        startTicking()
    }

    /// Works out the ways to go, and makes a window for each.
    private func show(on displays: [Display]) {
        let screens = Screens.connected.filter { screen in displays.contains { $0.id == screen.display.id } }
        self.displays = screens.map(\.display)
        routes = screens.map { screen in
            Route(
                screen: screen.frame,
                usable: screen.usable,
                size: BuddyView.size(scale: model.scene.scale),
                stopAt: model.scene.stop
            )
        }
        while panels.count > routes.count { panels.removeLast().orderOut(nil) }
        while panels.count < routes.count {
            panels.append(
                BuddyPanel(rootView: LiveBuddyView(model: model) { [weak self] in self?.answer($0) })
            )
        }
    }

    /// A display was plugged in or out, or the Dock moved. The visit stays where
    /// it is if it can, and moves to another screen when its own is gone.
    private func screensChanged() {
        guard isVisiting else { return }
        let connected = Screens.displays
        let remaining = displays.filter { shown in connected.contains { $0.id == shown.id } }
        show(on: remaining.isEmpty ? choice.displays(from: connected, active: Screens.active) : remaining)
        for panel in panels { panel.ignoresMouseEvents = director.phase != .asking }
        placePanels()
        for panel in panels { panel.orderFrontRegardless() }
    }

    /// Sends the character away without an answer. Returns false when it is
    /// already leaving or has been answered.
    func leaveEarly() -> Bool {
        let wasWalkingIn = director.phase == .walkingIn
        guard director.leave() else { return false }
        // Back the way it came, or it would jump to the other edge.
        if wasWalkingIn { model.scene.exit = model.scene.entry }
        publishPhase()
        return true
    }

    private func answer(_ answer: Answer) {
        guard director.answer(answer, isCheerful: purpose == .calendar) else { return }
        onAnswer?(answer)
        publishPhase()
    }

    private func startTicking() {
        lastTick = CACurrentMediaTime()
        let timer = Timer(timeInterval: 1 / 60, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        // Common modes keep the walk going while a menu is open.
        RunLoop.main.add(timer, forMode: .common)
        frameTimer = timer
    }

    private func tick() {
        let now = CACurrentMediaTime()
        director.advance(by: now - lastTick)
        lastTick = now
        placePanels()
        if director.phase != model.scene.phase { publishPhase() }
    }

    private func placePanels() {
        let scene = model.scene
        let isLeaving = if case .walkingOut = director.phase { true } else { false }
        let edge = isLeaving ? scene.exit : scene.entry
        let travels = scene.travels(edge)
        for (panel, route) in zip(panels, routes) {
            let progress =
                travels ? route.progress(edge: edge, overall: director.walkProgress, among: routes) : 1
            let placement = route.placement(edge: edge, progress: progress)
            if placement.isEmpty {
                // Not there yet, or already gone. The window still has its last place.
                panel.alphaValue = 0
            } else {
                panel.place(placement, contentSize: BuddyView.size(scale: scene.scale))
                panel.alphaValue = travels ? 1 : director.walkProgress
            }
        }
    }

    private func publishPhase() {
        let phase = director.phase
        model.scene.phase = phase
        // Only the question needs the mouse; otherwise clicks reach what is behind.
        for panel in panels { panel.ignoresMouseEvents = phase != .asking }
        if phase == .asking { announce(model.scene.reminder) }
        if phase == .hidden {
            frameTimer?.invalidate()
            frameTimer = nil
            for panel in panels { panel.orderOut(nil) }
        }
        onPhaseChange?(phase)
    }

    /// VoiceOver would not notice a window that never takes focus.
    private func announce(_ reminder: Reminder) {
        NSAccessibility.post(
            element: NSApp as Any,
            notification: .announcementRequested,
            userInfo: [
                .announcement: "\(reminder.displayQuestion) \(reminder.detail)",
                .priority: NSAccessibilityPriorityLevel.high.rawValue,
            ]
        )
    }
}
