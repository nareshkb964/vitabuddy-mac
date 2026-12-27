import AppKit
import SwiftUI
import VitaBuddyCore

@MainActor
final class SettingsWindowController {
    private let window: NSWindow

    init(model: RemindersModel, onRemindNow: @escaping (UUID) -> Void) {
        window = NSWindow(
            contentRect: CGRect(x: 0, y: 0, width: 700, height: 560),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "VitaBuddy Settings"
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(
            rootView: RemindersSettings(model: model, onRemindNow: onRemindNow)
        )
        window.contentMinSize = CGSize(width: 620, height: 420)
        window.center()
    }

    func show() {
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
    }
}
