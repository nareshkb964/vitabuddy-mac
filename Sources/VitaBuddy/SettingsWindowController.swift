import AppKit
import SwiftUI
import VitaBuddyCore

/// A standard Mac settings window: the panes are icons in the toolbar, the
/// title is the name of the open pane. The user can resize it or make it full
/// screen, and it keeps its size when switching panes.
///
/// While it is open, VitaBuddy is in the Dock and has a menu bar like any other
/// app. Otherwise it is only an icon in the menu bar.
@MainActor
final class SettingsWindowController: NSObject, NSWindowDelegate {
    private let window: NSWindow
    private let panes = PanesController()

    /// - Parameter onTry: shows a reminder on screen without counting it.
    init(model: AppModel, sounds: SoundPlayer, onTry: @escaping (Reminder) -> Void) {
        window = NSWindow(contentViewController: panes)
        super.init()
        panes.tabStyle = .toolbar
        panes.add(
            "Reminders",
            symbol: "bell",
            RemindersSettings(model: model, onTry: onTry)
        )
        panes.add(
            "Character",
            symbol: "face.smiling",
            CharacterSettings(model: model, onTry: onTry)
        )
        panes.add(
            "Sound",
            symbol: "speaker.wave.2",
            SoundSettingsView(model: model, sounds: sounds)
        )
        panes.add(
            "Calendar",
            symbol: "calendar",
            CalendarSettingsView(model: model, onTry: onTry)
        )
        panes.add(
            "Apple Reminders",
            symbol: "checklist",
            TaskSettingsView(model: model)
        )
        panes.add(
            "Quiet Time",
            symbol: "moon",
            QuietSettings(model: model)
        )
        panes.add(
            "History",
            symbol: "chart.bar",
            HistorySettings(model: model)
        )
        panes.add(
            "General",
            symbol: "gearshape",
            GeneralSettings()
        )

        window.delegate = self
        window.styleMask = [.titled, .closable, .miniaturizable, .resizable]
        window.collectionBehavior = .fullScreenPrimary
        window.contentMinSize = PanesController.size
        window.toolbarStyle = .preference
        window.isReleasedWhenClosed = false
        window.setContentSize(PanesController.size)
        window.center()
    }

    /// - Parameter pane: nil keeps the one that was open last.
    func show(_ pane: String? = nil) {
        if let index = panes.tabViewItems.firstIndex(where: { $0.label == pane }) {
            panes.selectedTabViewItemIndex = index
        }
        NSApp.setActivationPolicy(.regular)
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
    }

    func windowWillClose(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
    }
}

private final class PanesController: NSTabViewController {
    /// What the largest pane, Reminders, needs. The window starts at this size
    /// and never gets smaller.
    static let size = CGSize(width: 1000, height: 640)

    func add(_ title: String, symbol: String, _ view: some View) {
        let controller = NSHostingController(rootView: view)
        controller.sizingOptions = []
        controller.title = title
        let item = NSTabViewItem(viewController: controller)
        item.label = title
        item.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)
        addTabViewItem(item)
    }
}
