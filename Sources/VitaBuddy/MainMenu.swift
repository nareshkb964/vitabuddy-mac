import AppKit

/// Shows while the settings window is open. Shortcuts such as copy, paste, close
/// and full screen come from here.
@MainActor
enum MainMenu {
    static func make(target: AnyObject, openSettings: Selector) -> NSMenu {
        let settings = NSMenuItem(title: "Settings…", action: openSettings, keyEquivalent: ",")
        settings.target = target
        let redo = NSMenuItem(title: "Redo", action: Selector(("redo:")), keyEquivalent: "z")
        redo.keyEquivalentModifierMask = [.command, .shift]

        let fullScreen = NSMenuItem(
            title: "Enter Full Screen",
            action: #selector(NSWindow.toggleFullScreen),
            keyEquivalent: "f"
        )
        fullScreen.keyEquivalentModifierMask = [.command, .control]

        let menu = NSMenu()
        menu.addItem(
            submenu(
                "VitaBuddy",
                [
                    NSMenuItem(
                        title: "About VitaBuddy",
                        action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)),
                        keyEquivalent: ""
                    ),
                    .separator(),
                    settings,
                    .separator(),
                    NSMenuItem(
                        title: "Hide VitaBuddy",
                        action: #selector(NSApplication.hide),
                        keyEquivalent: "h"
                    ),
                    NSMenuItem(
                        title: "Quit VitaBuddy",
                        action: #selector(NSApplication.terminate),
                        keyEquivalent: "q"
                    ),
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
        menu.addItem(submenu("View", [fullScreen]))
        menu.addItem(
            submenu(
                "Window",
                [
                    NSMenuItem(title: "Close", action: #selector(NSWindow.performClose), keyEquivalent: "w"),
                    NSMenuItem(
                        title: "Minimize",
                        action: #selector(NSWindow.performMiniaturize),
                        keyEquivalent: "m"
                    ),
                    NSMenuItem(title: "Zoom", action: #selector(NSWindow.performZoom), keyEquivalent: ""),
                ]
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
