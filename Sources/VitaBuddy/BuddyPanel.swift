import AppKit
import SwiftUI

/// A clear, floating window that never takes focus from the app in use.
final class BuddyPanel: NSPanel {
    init(rootView: BuddyView) {
        super.init(
            contentRect: CGRect(origin: .zero, size: BuddyView.size),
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

        // The hosting view keeps its full size while the window is cut at the
        // screen edge, so the character slides out of view instead of squashing.
        let hosting = ClickThroughHostingView(rootView: rootView)
        hosting.sizingOptions = []
        hosting.frame = CGRect(origin: .zero, size: BuddyView.size)
        hosting.autoresizingMask = []
        let container = NSView(frame: hosting.frame)
        container.autoresizesSubviews = false
        container.addSubview(hosting)
        contentView = container
    }

    override var canBecomeKey: Bool { true }

    /// AppKit would otherwise push the window back on screen during the walk.
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect {
        frameRect
    }
}

/// Lets the first click press a button even though the window is not active.
private final class ClickThroughHostingView: NSHostingView<BuddyView> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}
