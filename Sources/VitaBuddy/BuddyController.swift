import AppKit
import Observation
import QuartzCore
import VitaBuddyCore

/// What the views draw.
@MainActor
@Observable
final class BuddyModel {
    var phase: Phase
    /// What this visit is about. A copy, so edits do not change the bubble mid-visit.
    var reminder: Reminder
    /// Button frames in the panel, top-left origin. Used by the test driver.
    @ObservationIgnored var buttonFrames: [Answer: CGRect] = [:]

    init(phase: Phase = .hidden, reminder: Reminder = .water()) {
        self.phase = phase
        self.reminder = reminder
    }
}

/// Runs a visit: ticks the director and moves the window to match.
@MainActor
final class BuddyController {
    var onPhaseChange: ((Phase) -> Void)?
    let model = BuddyModel()
    private(set) lazy var panel = BuddyPanel(
        rootView: BuddyView(model: model) { [weak self] in self?.answer($0) }
    )

    private var director: BuddyDirector
    private var path: WalkPath?
    private var frameTimer: Timer?
    private var lastTick: CFTimeInterval = 0

    init(timing: BuddyDirector.Timing) {
        director = BuddyDirector(timing: timing)
    }

    var isVisiting: Bool { director.phase != .hidden }

    func summon(for reminder: Reminder) {
        guard let screen = NSScreen.main ?? NSScreen.screens.first, director.summon() else { return }
        path = WalkPath(screen: screen.frame, groundY: screen.visibleFrame.minY, size: BuddyView.size)
        model.reminder = reminder
        publishPhase()
        placePanel()
        panel.orderFrontRegardless()
        startTicking()
    }

    private func answer(_ answer: Answer) {
        if director.answer(answer) { publishPhase() }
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
        if director.phase != model.phase { publishPhase() }
    }

    private func placePanel() {
        guard let frame = path?.frame(at: director.walkProgress), frame.width >= 1 else { return }
        if panel.frame != frame { panel.setFrame(frame, display: true) }
    }

    private func publishPhase() {
        let phase = director.phase
        model.phase = phase
        // Only the question needs the mouse; otherwise clicks reach what is behind.
        panel.ignoresMouseEvents = phase != .asking
        if phase == .hidden {
            frameTimer?.invalidate()
            frameTimer = nil
            panel.orderOut(nil)
        }
        onPhaseChange?(phase)
    }
}
