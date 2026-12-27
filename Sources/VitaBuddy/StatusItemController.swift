import AppKit
import VitaBuddyCore

struct MenuState {
    var status: String
    var isPaused: Bool
    var isVisiting: Bool
    var intervalMinutes: Int
}

@MainActor
protocol StatusItemActions: AnyObject {
    var menuState: MenuState { get }
    func remindNow()
    func togglePause()
    func setInterval(minutes: Int)
}

/// The menu-bar icon and its menu, rebuilt each time it opens.
@MainActor
final class StatusItemController: NSObject, NSMenuDelegate {
    let menu = NSMenu()
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private weak var actions: StatusItemActions?

    init(actions: StatusItemActions) {
        self.actions = actions
        super.init()
        menu.autoenablesItems = false
        menu.delegate = self
        item.menu = menu
        showPaused(false)
    }

    func showPaused(_ isPaused: Bool) {
        let label = isPaused ? "VitaBuddy, reminders paused" : "VitaBuddy"
        // Template images follow the menu bar's own light or dark look.
        item.button?.image = NSImage(
            systemSymbolName: isPaused ? "drop" : "drop.fill",
            accessibilityDescription: label
        )
        item.button?.toolTip = label
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        guard let state = actions?.menuState else { return }
        menu.removeAllItems()

        let status = NSMenuItem(title: state.status, action: nil, keyEquivalent: "")
        status.isEnabled = false
        menu.addItem(status)
        menu.addItem(.separator())

        add("Remind Me Now", #selector(remindNow), to: menu).isEnabled = !state.isVisiting
        add(state.isPaused ? "Resume Reminders" : "Pause Reminders", #selector(togglePause), to: menu)

        let intervals = NSMenu()
        for minutes in SettingsStore.intervalChoices {
            let choice = add("\(minutes) Minutes", #selector(chooseInterval), to: intervals)
            choice.tag = minutes
            choice.state = minutes == state.intervalMinutes ? .on : .off
        }
        let every = NSMenuItem(title: "Remind Me Every", action: nil, keyEquivalent: "")
        every.submenu = intervals
        menu.addItem(every)

        menu.addItem(.separator())
        let quit = NSMenuItem(
            title: "Quit VitaBuddy",
            action: #selector(NSApplication.terminate),
            keyEquivalent: "q"
        )
        quit.target = NSApp
        menu.addItem(quit)
    }

    @discardableResult
    private func add(_ title: String, _ action: Selector, to menu: NSMenu) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
        item.target = self
        menu.addItem(item)
        return item
    }

    @objc private func remindNow() { actions?.remindNow() }
    @objc private func togglePause() { actions?.togglePause() }
    @objc private func chooseInterval(_ sender: NSMenuItem) { actions?.setInterval(minutes: sender.tag) }
}
