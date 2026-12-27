import AppKit
import SwiftUI
import VitaBuddyCore

/// A clear, floating window that never takes focus from the app in use.
final class BuddyPanel: NSPanel {
    private let hosting: ClickThroughHostingView

    init(rootView: LiveBuddyView) {
        hosting = ClickThroughHostingView(rootView: rootView)
        super.init(
            contentRect: .zero,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        level = .statusBar
        hidesOnDeactivate = false
        becomesKeyOnlyIfNeeded = true
        isReleasedWhenClosed = false
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]

        hosting.sizingOptions = []
        hosting.autoresizingMask = []
        let container = NSView()
        container.autoresizesSubviews = false
        container.addSubview(hosting)
        contentView = container
    }

    /// The content keeps its full size while the window is cut at the screen
    /// edge, so the character slides out of view instead of squashing.
    func place(_ placement: Route.Placement, contentSize: CGSize) {
        hosting.frame = CGRect(origin: placement.contentOrigin, size: contentSize)
        if frame != placement.window { setFrame(placement.window, display: true) }
    }

    override var canBecomeKey: Bool { true }

    /// AppKit would otherwise push the window back on screen during the walk.
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect {
        frameRect
    }
}

/// Lets the first click press a button even though the window is not active.
private final class ClickThroughHostingView: NSHostingView<LiveBuddyView> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}
