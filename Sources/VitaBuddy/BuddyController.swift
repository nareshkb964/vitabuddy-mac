import AppKit
import QuartzCore
import VitaBuddyCore

/// Runs a visit: ticks the director and moves the window to match.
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
    private(set) lazy var panel = BuddyPanel(
        rootView: LiveBuddyView(model: model) { [weak self] in self?.answer($0) }
    )

    private let timing: BuddyDirector.Timing
    /// Replaces the time worked out from the distance. Tests use it.
    private let walkOverride: TimeInterval?
    private var director: BuddyDirector
    private var route: Route?
    private var frameTimer: Timer?
    private var lastTick: CFTimeInterval = 0

    init(timing: BuddyDirector.Timing, walkOverride: TimeInterval?) {
        self.timing = timing
        self.walkOverride = walkOverride
        director = BuddyDirector(timing: timing)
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
        guard !isVisiting, let screen = NSScreen.main ?? NSScreen.screens.first else { return }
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
        let route = Route(
            screen: screen.frame,
            usable: screen.visibleFrame,
            size: BuddyView.size(scale: scene.scale),
            stopAt: settings.stopAt
        )
        var timing = timing
        // Without a way to go, the walk is a short fade.
        timing.walkIn =
            walkOverride
            ?? (scene.travels(scene.entry) ? route.duration(edge: scene.entry, speed: scene.speed) : 0.4)
        timing.walkOut =
            walkOverride
            ?? (scene.travels(scene.exit) ? route.duration(edge: scene.exit, speed: scene.speed) : 0.4)

        self.purpose = purpose
        self.spoken = spoken ?? reminder.displayQuestion
        self.route = route
        model.scene = scene
        director.summon(timing: timing)
        publishPhase()
        placePanel()
        panel.orderFrontRegardless()
        startTicking()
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
        placePanel()
        if director.phase != model.scene.phase { publishPhase() }
    }

    private func placePanel() {
        guard let route else { return }
        let scene = model.scene
        let isLeaving = if case .walkingOut = director.phase { true } else { false }
        let edge = isLeaving ? scene.exit : scene.entry
        let travels = scene.travels(edge)
        let placement = route.placement(edge: edge, progress: travels ? director.walkProgress : 1)
        panel.alphaValue = travels ? 1 : director.walkProgress
        if !placement.isEmpty {
            panel.place(placement, contentSize: BuddyView.size(scale: scene.scale))
        }
    }

    private func publishPhase() {
        let phase = director.phase
        model.scene.phase = phase
        // Only the question needs the mouse; otherwise clicks reach what is behind.
        panel.ignoresMouseEvents = phase != .asking
        if phase == .asking { announce(model.scene.reminder) }
        if phase == .hidden {
            frameTimer?.invalidate()
            frameTimer = nil
            panel.orderOut(nil)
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
