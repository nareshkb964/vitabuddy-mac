import AppKit

/// Never visible, because the app has no Dock icon. Without it, shortcuts such
/// as copy, paste and close would not work in the settings window.
@MainActor
enum MainMenu {
    static func make(target: AnyObject, openSettings: Selector) -> NSMenu {
        let settings = NSMenuItem(title: "Settings…", action: openSettings, keyEquivalent: ",")
        settings.target = target
        let redo = NSMenuItem(title: "Redo", action: Selector(("redo:")), keyEquivalent: "z")
        redo.keyEquivalentModifierMask = [.command, .shift]

        let menu = NSMenu()
        menu.addItem(
            submenu(
                "VitaBuddy",
                [
                    settings,
                    NSMenuItem(title: "Quit", action: #selector(NSApplication.terminate), keyEquivalent: "q"),
                ]
            )
        )
        menu.addItem(
            submenu(
                "Edit",
                [
                    NSMenuItem(title: "Undo", action: Selector(("undo:")), keyEquivalent: "z"),
                    redo,
                    NSMenuItem(title: "Cut", action: #selector(NSText.cut), keyEquivalent: "x"),
                    NSMenuItem(title: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c"),
                    NSMenuItem(title: "Paste", action: #selector(NSText.paste), keyEquivalent: "v"),
                    NSMenuItem(title: "Select All", action: #selector(NSText.selectAll), keyEquivalent: "a"),
                ]
            )
        )
        menu.addItem(
            submenu(
                "Window",
                [NSMenuItem(title: "Close", action: #selector(NSWindow.performClose), keyEquivalent: "w")]
            )
        )
        return menu
    }

    private static func submenu(_ title: String, _ items: [NSMenuItem]) -> NSMenuItem {
        let menu = NSMenu(title: title)
        menu.items = items
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        item.submenu = menu
        return item
    }
}
