#if DEBUG
    import AppKit
    import SwiftUI
    import VitaBuddyCore

    /// Lets the e2e tests watch and operate the real app from inside, which
    /// avoids needing Accessibility permission. Never compiled into release builds.
    ///
    /// - `--e2e-log <file>`: writes one line per event.
    /// - `--e2e-answer yes|no`: clicks that button once the question shows.
    /// - `--e2e-menu <title>`: picks that menu item right after launch. Use `>` for
    ///   submenus, as in `Water>Remind Me Now`.
    /// - `--snapshots <folder>`: renders every phase as PNG, then quits.
    /// - `--e2e-steps <steps>`: works the settings window. Steps are split by `;`:
    ///   `menu:<title>`, `press:<id or label>`, `type:<id>=<text>`, `capture:<file>`.
    @MainActor
    final class TestDriver {
        private let buddy: BuddyController
        private let statusItem: StatusItemController
        private let log: FileHandle

        init?(buddy: BuddyController, statusItem: StatusItemController) {
            guard let path = LaunchOptions.value(for: "--e2e-log"),
                FileManager.default.createFile(atPath: path, contents: nil),
                let log = FileHandle(forWritingAtPath: path)
            else { return nil }
            self.buddy = buddy
            self.statusItem = statusItem
            self.log = log

            let next = buddy.onPhaseChange
            buddy.onPhaseChange = { [weak self] phase in
                next?(phase)
                self?.phaseChanged(to: phase)
            }
            write("launched")
            if let title = LaunchOptions.value(for: "--e2e-menu") {
                DispatchQueue.main.async { self.pickMenuItem(title) }
            }
            if let steps = LaunchOptions.value(for: "--e2e-steps") {
                Task { await self.run(steps.split(separator: ";").map(String.init)) }
            }
        }

        // MARK: - Settings window

        private func run(_ steps: [String]) async {
            // SwiftUI builds its accessibility tree only when something asks for it.
            let enhanced = NSAccessibility.Attribute(rawValue: "AXEnhancedUserInterface")
            NSApp.accessibilitySetValue(true, forAttribute: enhanced)
            for step in steps {
                // Time for SwiftUI to show the result of the step before.
                try? await Task.sleep(for: .milliseconds(400))
                let parts = step.split(separator: ":", maxSplits: 1).map(String.init)
                switch parts[0] {
                case "menu": pickMenuItem(parts[1])
                case "press": press(parts[1])
                case "type":
                    let pair = parts[1].split(separator: "=", maxSplits: 1).map(String.init)
                    type(pair[1], into: pair[0])
                case "capture": capture(to: parts[1])
                default: write("missing step \(step)")
                }
            }
            try? await Task.sleep(for: .milliseconds(400))
            write("steps done")
        }

        private var settingsWindow: NSWindow? {
            NSApp.windows.first { $0.isVisible && $0.styleMask.contains(.titled) }
        }

        /// Finds a control by accessibility identifier or label. SwiftUI's own
        /// nodes do not adopt `NSAccessibilityProtocol`, hence the selectors.
        private func element(_ name: String) -> NSObject? {
            var pending: [NSObject] = settingsWindow.map { [$0] } ?? []
            while !pending.isEmpty {
                let object = pending.removeFirst()
                for key in ["accessibilityIdentifier", "accessibilityLabel"]
                where object.responds(to: Selector((key))) && object.value(forKey: key) as? String == name {
                    return object
                }
                if object.responds(to: Selector(("accessibilityChildren"))) {
                    pending += object.value(forKey: "accessibilityChildren") as? [NSObject] ?? []
                }
            }
            write("missing element \(name)")
            return nil
        }

        private func press(_ name: String) {
            let press = Selector(("accessibilityPerformPress"))
            guard let element = element(name) else { return }
            guard element.responds(to: press) else { return write("missing press for \(name)") }
            element.perform(press)
            write("pressed \(name)")
        }

        /// Types through the field editor, as the keyboard would, then presses Return.
        private func type(_ text: String, into name: String) {
            guard let field = (element(name) as? NSCell)?.controlView as? NSTextField,
                field.window?.makeFirstResponder(field) == true,
                let editor = field.currentEditor() as? NSTextView
            else { return write("missing text field \(name)") }
            editor.selectAll(nil)
            editor.insertText(text, replacementRange: editor.selectedRange())
            editor.insertNewline(nil)
            write("typed \(name)")
        }

        private func capture(to path: String) {
            guard let view = settingsWindow?.contentView,
                let image = view.bitmapImageRepForCachingDisplay(in: view.bounds)
            else { return write("missing window") }
            // The window paints its own background, which the view alone leaves clear.
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: image)
            view.effectiveAppearance.performAsCurrentDrawingAppearance {
                NSColor.windowBackgroundColor.setFill()
                view.bounds.fill()
            }
            NSGraphicsContext.restoreGraphicsState()
            view.cacheDisplay(in: view.bounds, to: image)
            try? image.representation(using: .png, properties: [:])?.write(to: URL(filePath: path))
        }

        // MARK: - Visits

        private func phaseChanged(to phase: Phase) {
            if phase == .walkingIn { write("reminder \(buddy.model.reminder.displayName)") }
            write("phase \(phase)")
            guard phase == .asking else { return }
            // Give SwiftUI a moment to lay the buttons out.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { self.questionShown() }
        }

        private func questionShown() {
            let panel = buddy.panel
            let onScreen = panel.isVisible && (panel.screen?.frame.contains(panel.frame) ?? false)
            write("panel onScreen=\(onScreen) appActive=\(NSApp.isActive)")
            if let answer = LaunchOptions.value(for: "--e2e-answer").flatMap(Answer.init) { click(answer) }
        }

        /// Sends real mouse events, so hit testing and the button are both covered.
        private func click(_ answer: Answer) {
            guard let frame = buddy.model.buttonFrames[answer] else {
                return write("missing button \(answer)")
            }
            let point = CGPoint(x: frame.midX, y: BuddyView.size.height - frame.midY)
            for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
                let event = NSEvent.mouseEvent(
                    with: type,
                    location: point,
                    modifierFlags: [],
                    timestamp: ProcessInfo.processInfo.systemUptime,
                    windowNumber: buddy.panel.windowNumber,
                    context: nil,
                    eventNumber: 0,
                    clickCount: 1,
                    pressure: 1
                )
                if let event { NSApp.postEvent(event, atStart: false) }
            }
            write("clicked \(answer)")
        }

        private func pickMenuItem(_ path: String) {
            var menu = statusItem.menu
            statusItem.menuNeedsUpdate(menu)
            write("menu \(menu.items.map(\.title).filter { !$0.isEmpty }.joined(separator: "|"))")
            for title in path.split(separator: ">") {
                guard let index = menu.items.firstIndex(where: { $0.title == title }) else {
                    return write("missing menu item \(title)")
                }
                if let submenu = menu.items[index].submenu {
                    menu = submenu
                } else {
                    menu.performActionForItem(at: index)
                }
            }
        }

        private func write(_ line: String) {
            log.write(Data((line + "\n").utf8))
        }

        static func renderSnapshotsIfRequested() -> Bool {
            guard let folder = LaunchOptions.value(for: "--snapshots") else { return false }
            let phases: [(String, Phase, TimeInterval)] = [
                ("1-walking-in", .walkingIn, 0.17), ("2-asking", .asking, 0.1),
                ("3-happy", .reacting(.happy), 0.2), ("4-sad", .reacting(.sad), 0.4),
                ("5-happy-out", .walkingOut(.happy), 0.17), ("6-sad-out", .walkingOut(.sad), 0.2),
            ]
            for (mode, name) in [("day", NSAppearance.Name.aqua), ("night", .darkAqua)] {
                NSApp.appearance = NSAppearance(named: name)
                let long = Reminder(
                    name: "Stretch",
                    question: "You have been sitting for a while, time to stretch!",
                    detail: "Stand up, reach for the ceiling and hold it for ten seconds.",
                    yesLabel: "I did it",
                    noLabel: "Not now"
                )
                let single = Reminder(
                    name: "Eyes",
                    question: "Rest your eyes",
                    responseMode: .single,
                    yesLabel: "Done"
                )
                let row = HStack(spacing: 0) {
                    ForEach(phases, id: \.0) { _, phase, time in
                        BuddyView(model: BuddyModel(phase: phase), fixedTime: time) { _ in }
                    }
                    ForEach([long, single]) { reminder in
                        let model = BuddyModel(phase: .asking, reminder: reminder)
                        BuddyView(model: model, fixedTime: 0.1) { _ in }
                    }
                }
                .background(mode == "day" ? Color(white: 0.9) : Color(white: 0.2))
                .environment(\.colorScheme, mode == "day" ? .light : .dark)
                let renderer = ImageRenderer(content: row)
                renderer.scale = 2
                guard let image = renderer.cgImage else { continue }
                let png = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])
                try? png?.write(to: URL(filePath: folder).appending(path: "\(mode).png"))
            }
            return true
        }
    }
#endif
