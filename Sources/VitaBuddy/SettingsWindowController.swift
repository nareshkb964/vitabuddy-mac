import AppKit
import SwiftUI
import VitaBuddyCore

/// A standard Mac settings window: the panes are icons in the toolbar, the
/// title is the name of the open pane, and the window takes that pane's size.
@MainActor
final class SettingsWindowController {
    private let window: NSWindow
    private let panes = PanesController()

    /// - Parameter onTry: shows a reminder on screen without counting it.
    init(model: AppModel, onTry: @escaping (Reminder) -> Void) {
        panes.tabStyle = .toolbar
        panes.add(
            "Reminders",
            symbol: "bell",
            size: CGSize(width: 1000, height: 640),
            RemindersSettings(model: model, onTry: onTry)
        )
        panes.add(
            "Character",
            symbol: "face.smiling",
            size: CGSize(width: 860, height: 530),
            CharacterSettings(model: model, onTry: onTry)
        )
        panes.add(
            "Quiet Time",
            symbol: "moon",
            size: CGSize(width: 560, height: 520),
            QuietSettings(model: model)
        )
        panes.add(
            "History",
            symbol: "chart.bar",
            size: CGSize(width: 860, height: 640),
            HistorySettings(model: model)
        )
        panes.add(
            "General",
            symbol: "gearshape",
            size: CGSize(width: 500, height: 190),
            GeneralSettings()
        )

        window = NSWindow(contentViewController: panes)
        window.styleMask = [.titled, .closable]
        window.toolbarStyle = .preference
        window.isReleasedWhenClosed = false
        panes.fitWindow(animated: false)
        window.center()
    }

    /// - Parameter pane: nil keeps the one that was open last.
    func show(_ pane: String? = nil) {
        if let index = panes.tabViewItems.firstIndex(where: { $0.label == pane }) {
            panes.selectedTabViewItemIndex = index
        }
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
    }
}

private final class PanesController: NSTabViewController {
    func add(_ title: String, symbol: String, size: CGSize, _ view: some View) {
        let controller = NSHostingController(rootView: view)
        controller.sizingOptions = []
        controller.preferredContentSize = size
        controller.title = title
        let item = NSTabViewItem(viewController: controller)
        item.label = title
        item.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)
        addTabViewItem(item)
    }

    override func tabView(_ tabView: NSTabView, didSelect tabViewItem: NSTabViewItem?) {
        super.tabView(tabView, didSelect: tabViewItem)
        fitWindow(animated: true)
    }

    /// The top edge stays where it is, so the toolbar does not jump.
    func fitWindow(animated: Bool) {
        guard let window = viewIfLoaded?.window, tabViewItems.indices.contains(selectedTabViewItemIndex),
            let size = tabViewItems[selectedTabViewItemIndex].viewController?.preferredContentSize
        else { return }
        // The toolbar is part of the frame but not of the pane.
        let bars = window.frame.height - window.contentLayoutRect.height
        var frame = window.frame
        frame.origin.x += (frame.width - size.width) / 2
        frame.origin.y += frame.height - (size.height + bars)
        frame.size = CGSize(width: size.width, height: size.height + bars)
        let reduceMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        window.setFrame(frame, display: true, animate: animated && window.isVisible && !reduceMotion)
    }
}
