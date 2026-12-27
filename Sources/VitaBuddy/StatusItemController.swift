import AppKit
import VitaBuddyCore

struct MenuState {
    var status: String
    /// "Design review at 15:00", if there is one today.
    var meeting: String?
    /// "3 Apple reminders due today", if there are any.
    var tasks: String?
    var isPaused: Bool
    var isMuted: Bool
    var isVisiting: Bool
    var reminders: [Reminder]
    /// "3 of 8" for each reminder with a goal.
    var progress: [UUID: String]
    var nextID: UUID?
}

@MainActor
protocol StatusItemActions: AnyObject {
    var menuState: MenuState { get }
    func remindNow(_ id: UUID)
    func pause(_ choice: PauseChoice)
    func resume()
    func setMuted(_ isMuted: Bool)
    func setInterval(_ id: UUID, minutes: Int)
    func setEnabled(_ id: UUID, _ isEnabled: Bool)
    func openHistory()
    func openSettings()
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
        let image = MenuBarIcon.image(isPaused: isPaused)
        image.accessibilityDescription = label
        item.button?.image = image
        item.button?.toolTip = label
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        guard let actions else { return }
        let state = actions.menuState
        menu.removeAllItems()

        let status = NSMenuItem(title: state.status, action: nil, keyEquivalent: "")
        status.isEnabled = false
        menu.addItem(status)
        for title in [state.meeting, state.tasks].compactMap(\.self) {
            let line = NSMenuItem(title: title, action: nil, keyEquivalent: "")
            line.isEnabled = false
            menu.addItem(line)
        }
        menu.addItem(.separator())

        // While paused nothing is next, so fall back to the first one.
        let nowID = state.nextID ?? (state.reminders.first(where: \.isEnabled) ?? state.reminders.first)?.id
        let remindNow = ActionItem("Remind Me Now", symbol: "bell.badge") {
            if let nowID { actions.remindNow(nowID) }
        }
        remindNow.isEnabled = nowID != nil && !state.isVisiting
        menu.addItem(remindNow)
        if state.isPaused {
            menu.addItem(ActionItem("Resume Reminders", symbol: "play") { actions.resume() })
        } else {
            let choices = NSMenu()
            for choice in PauseChoice.allCases {
                if choice == .untilResumed { choices.addItem(.separator()) }
                choices.addItem(ActionItem(choice.title) { actions.pause(choice) })
            }
            let pause = NSMenuItem(title: "Pause Reminders", action: nil, keyEquivalent: "")
            pause.image = NSImage(systemSymbolName: "pause", accessibilityDescription: nil)
            pause.submenu = choices
            menu.addItem(pause)
        }
        let mute = ActionItem("Mute Sounds", symbol: "speaker.slash") { actions.setMuted(!state.isMuted) }
        mute.state = state.isMuted ? .on : .off
        menu.addItem(mute)
        menu.addItem(.separator())

        for reminder in state.reminders {
            let item = NSMenuItem(title: reminder.displayName, action: nil, keyEquivalent: "")
            item.state = reminder.isEnabled ? .on : .off
            if let progress = state.progress[reminder.id] { item.badge = NSMenuItemBadge(string: progress) }
            item.submenu = submenu(for: reminder, isVisiting: state.isVisiting, actions: actions)
            menu.addItem(item)
        }
        if !state.reminders.isEmpty { menu.addItem(.separator()) }

        menu.addItem(ActionItem("History…", symbol: "chart.bar") { actions.openHistory() })
        let settings = ActionItem("Settings…", symbol: "gearshape") { actions.openSettings() }
        settings.keyEquivalent = ","
        menu.addItem(settings)
        let quit = NSMenuItem(
            title: "Quit VitaBuddy",
            action: #selector(NSApplication.terminate),
            keyEquivalent: "q"
        )
        quit.target = NSApp
        quit.image = NSImage(systemSymbolName: "power", accessibilityDescription: nil)
        menu.addItem(quit)
    }

    private func submenu(
        for reminder: Reminder,
        isVisiting: Bool,
        actions: StatusItemActions
    ) -> NSMenu {
        let id = reminder.id
        let menu = NSMenu()
        menu.autoenablesItems = false

        let toggle = ActionItem("Turned On") { actions.setEnabled(id, !reminder.isEnabled) }
        toggle.state = reminder.isEnabled ? .on : .off
        menu.addItem(toggle)

        let now = ActionItem("Remind Me Now") { actions.remindNow(id) }
        now.isEnabled = !isVisiting
        menu.addItem(now)

        // Set times are chosen in the settings window.
        if reminder.schedule.mode == .interval {
            let current = reminder.schedule.intervalMinutes
            let intervals = NSMenu()
            for minutes in Set(Reminder.intervalChoices + [current]).sorted() {
                let choice = ActionItem(Schedule.text(minutes: minutes)) {
                    actions.setInterval(id, minutes: minutes)
                }
                choice.state = minutes == current ? .on : .off
                intervals.addItem(choice)
            }
            let every = NSMenuItem(title: "Remind Me Every", action: nil, keyEquivalent: "")
            every.submenu = intervals
            menu.addItem(every)
        }
        return menu
    }
}

/// A menu item that runs a closure.
private final class ActionItem: NSMenuItem {
    private let handler: @MainActor () -> Void

    init(_ title: String, symbol: String? = nil, handler: @escaping @MainActor () -> Void) {
        self.handler = handler
        super.init(title: title, action: #selector(run), keyEquivalent: "")
        target = self
        if let symbol { image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil) }
    }

    @available(*, unavailable)
    required init(coder: NSCoder) {
        fatalError("Not used")
    }

    @MainActor @objc private func run() { handler() }
}
