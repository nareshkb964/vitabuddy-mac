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
    /// - `--e2e-steps <steps>`: works the settings window. Steps are split by `;`:
    ///   `menu:<title>`, `tab:<title>`, `press:<id or label>`, `type:<id>=<text>`,
    ///   `choose:<id>=<item>` for a pop-up menu, `slide:<id>=<0 to 1>`, `capture:<file>`, `wait:<seconds>`,
    ///   `click:<id or label>` with the mouse, `row:<number>` in the pane's list,
    ///   `find:<id or label>`, `screens:<number>` to simulate displays, `around:<camera, microphone, locked, away or none>`.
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
            Links.simulated = { [weak self] in self?.write("opened \($0)") }
            SampleTasks.onComplete = { [weak self] in self?.write("ticked \($0)") }
            SoundPlayer.simulated = { [weak self] in self?.write($0) }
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
                    await type(pair[1], into: pair[0])
                case "choose":
                    let pair = parts[1].split(separator: "=", maxSplits: 1).map(String.init)
                    choose(pair[1], from: pair[0])
                case "slide":
                    let pair = parts[1].split(separator: "=", maxSplits: 1).map(String.init)
                    slide(pair[0], to: Double(pair[1]) ?? 0)
                case "click": clickMiddle(of: parts[1])
                case "row": selectRow(Int(parts[1]) ?? 0)
                case "find": if element(parts[1]) != nil { write("found \(parts[1])") }
                case "around": Surroundings.simulated = Set([Hold(rawValue: parts[1])].compactMap(\.self))
                case "screens":
                    Screens.simulated = Int(parts[1])
                    if buddy.isVisiting { describeScreens() }
                case "tab": openTab(parts[1])
                case "size":
                    let size = parts[1].split(separator: "x").compactMap { Double($0) }
                    settingsWindow?.setContentSize(CGSize(width: size[0], height: size[1]))
                case "close": settingsWindow?.performClose(nil)
                case "fullscreen": settingsWindow?.toggleFullScreen(nil)
                case "reopen":
                    _ = NSApp.delegate?.applicationShouldHandleReopen?(NSApp, hasVisibleWindows: false)
                case "window": describeWindow()
                case "wait": try? await Task.sleep(for: .seconds(Double(parts[1]) ?? 1))
                case "capture": capture(to: parts[1])
                case "frames":
                    (DrawnFrames.standing, DrawnFrames.walking) = (0, 0)
                    try? await Task.sleep(for: .seconds(Double(parts[1]) ?? 1))
                    // Well below 60 a second, for a busy computer.
                    write("moves standing=\(DrawnFrames.standing > 10) walking=\(DrawnFrames.walking > 10)")
                default: write("missing step \(step)")
                }
            }
            try? await Task.sleep(for: .milliseconds(400))
            write("steps done")
        }

        private var settingsWindow: NSWindow? {
            NSApp.windows.first { $0.isVisible && $0.styleMask.contains(.titled) }
        }

        private func describeWindow() {
            let state =
                settingsWindow.map { window in
                    let size = window.contentLayoutRect.size
                    let least = window.contentMinSize
                    let isFull = window.styleMask.contains(.fullScreen)
                    return "\(Int(size.width))x\(Int(size.height)) "
                        + "least=\(Int(least.width))x\(Int(least.height)) fullScreen=\(isFull)"
                } ?? "closed"
            write("state \(state) dock=\(NSApp.activationPolicy() == .regular)")
        }

        /// Finds a control by accessibility identifier or label. SwiftUI's own
        /// nodes do not adopt `NSAccessibilityProtocol`, hence the selectors.
        private func element(_ name: String, supporting action: Selector? = nil) -> NSObject? {
            var pending: [NSObject] = settingsWindow.map { [$0] } ?? []
            while !pending.isEmpty {
                let object = pending.removeFirst()
                for key in ["accessibilityIdentifier", "accessibilityLabel"]
                where object.responds(to: Selector((key))) && object.value(forKey: key) as? String == name
                    && action.map(object.responds) != false
                {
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
            guard let element = element(name, supporting: press) else { return }
            element.perform(press)
            write("pressed \(name)")
        }

        /// Opens the pop-up menu for real, because SwiftUI fills it only then,
        /// closes it again and picks the item.
        private func choose(_ title: String, from name: String) {
            guard let object = element(name) else { return }
            guard let popUp = (object as? NSCell)?.controlView as? NSPopUpButton ?? object as? NSPopUpButton
            else { return write("missing pop-up menu \(name), found \(object.className)") }
            // An open menu runs its own event loop, which this timer still fires in.
            let close = Timer(timeInterval: 0.2, repeats: false) { _ in
                MainActor.assumeIsolated { popUp.menu?.cancelTrackingWithoutAnimation() }
            }
            RunLoop.main.add(close, forMode: .common)
            popUp.performClick(nil)
            guard let menu = popUp.menu, let index = menu.items.firstIndex(where: { $0.title == title })
            else { return write("missing item \(title) in \(popUp.itemTitles)") }
            menu.performActionForItem(at: index)
            write("chose \(title)")
        }

        /// Moves a slider's knob, where 0 is the left end and 1 the right end.
        private func slide(_ name: String, to position: Double) {
            guard let object = element(name) else { return }
            guard let slider = (object as? NSCell)?.controlView as? NSSlider ?? object as? NSSlider
            else { return write("missing slider \(name), found \(object.className)") }
            slider.doubleValue = slider.minValue + position * (slider.maxValue - slider.minValue)
            slider.sendAction(slider.action, to: slider.target)
            write("slid \(name)")
        }

        private func openTab(_ title: String) {
            guard let item = settingsWindow?.toolbar?.items.first(where: { $0.label == title }),
                let action = item.action
            else { return write("missing tab \(title)") }
            NSApp.sendAction(action, to: item.target, from: item)
            write("opened \(title)")
            // Later, because a window that resizes takes a moment.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                if let frame = self.settingsWindow?.frame { self.write("window \(frame)") }
            }
        }

        /// Clicks the box once with the mouse, types through the field editor as
        /// the keyboard would, and moves on without pressing Return.
        private func type(_ text: String, into name: String) async {
            guard let field = (element(name) as? NSCell)?.controlView as? NSTextField,
                let window = field.window
            else { return write("missing text field \(name)") }
            field.scrollToVisible(field.bounds)
            let middle = CGPoint(x: field.bounds.midX, y: field.bounds.midY)
            click(field.convert(middle, to: nil), in: window)
            try? await Task.sleep(for: .milliseconds(200))
            guard let editor = field.currentEditor() as? NSTextView else {
                return write("missing focus after one click on \(name)")
            }
            editor.selectAll(nil)
            editor.insertText(text, replacementRange: editor.selectedRange())
            write("typed \(name)")
        }

        /// For rows and segments, which cannot be pressed.
        private func clickMiddle(of name: String) {
            guard let window = settingsWindow, let object = element(name),
                let frame = (object.value(forKey: "accessibilityFrame") as? NSValue)?.rectValue
            else { return }
            click(window.convertPoint(fromScreen: CGPoint(x: frame.midX, y: frame.midY)), in: window)
            write("clicked \(name)")
        }

        /// Selects a row of the pane's first list, counting headers, from 0. A
        /// list ignores clicks while its app is in the background, as it is in tests.
        private func selectRow(_ row: Int) {
            func list(in view: NSView) -> NSTableView? {
                view as? NSTableView ?? view.subviews.lazy.compactMap(list).first
            }
            guard let window = settingsWindow, let list = window.contentView.flatMap(list),
                row < list.numberOfRows
            else { return write("missing row \(row)") }
            list.selectRowIndexes([row], byExtendingSelection: false)
            write("selected row \(row)")
        }

        private func capture(to path: String) {
            // The view around the content also holds the title and the toolbar.
            guard let view = settingsWindow?.contentView?.superview,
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
            if phase == .walkingIn {
                let scene = buddy.model.scene
                write("reminder \(scene.reminder.displayName)")
                if buddy.purpose == .calendar || buddy.purpose == .task {
                    write("asks \(scene.reminder.question)")
                }
                write("speed \(scene.speed)")
                write("stop \(scene.stop)")
                write("scene \(scene.character) \(scene.entry)-\(scene.exit) animated=\(scene.isAnimated)")
            }
            write("phase \(phase)")
            guard phase == .asking else { return }
            // Give SwiftUI a moment to lay the buttons out.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { self.questionShown() }
        }

        private func questionShown() {
            describeScreens()
            for panel in buddy.panels {
                let onScreen = panel.isVisible && (panel.screen?.frame.contains(panel.frame) ?? false)
                write("panel at \(place(of: panel))")
                write("panel onScreen=\(onScreen) appActive=\(NSApp.isActive)")
            }
            if let answer = LaunchOptions.value(for: "--e2e-answer").flatMap(Answer.init) { click(answer) }
        }

        /// The displays that show the visit, and whether each window is on its own.
        private func describeScreens() {
            let shown = zip(buddy.panels, buddy.displays).map { panel, display in
                let frame = Screens.connected.first { $0.display == display }?.frame ?? .zero
                return "\(display.name)=\(panel.isVisible && frame.contains(panel.frame))"
            }
            write("shown on \(shown.joined(separator: ", "))")
        }

        /// Where the panel is in the usable part of the screen, in thirds.
        private func place(of panel: NSPanel) -> String {
            guard let screen = panel.screen?.visibleFrame else { return "nowhere" }
            let x = (panel.frame.midX - screen.minX) / screen.width
            let y = (panel.frame.midY - screen.minY) / screen.height
            return "\(["left", "middle", "right"][min(max(Int(x * 3), 0), 2)])-"
                + "\(["low", "middle", "high"][min(max(Int(y * 3), 0), 2)])"
        }

        /// Sends real mouse events, so hit testing and the button are both covered.
        private func click(_ answer: Answer) {
            // The last one, so a visit on all screens is not answered on the main one.
            guard let panel = buddy.panels.last, let frame = buddy.model.buttonFrames[answer] else {
                return write("missing button \(answer)")
            }
            click(CGPoint(x: frame.midX, y: panel.frame.height - frame.midY), in: panel)
            write("clicked \(answer)")
        }

        private func click(_ point: CGPoint, in window: NSWindow) {
            for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
                let event = NSEvent.mouseEvent(
                    with: type,
                    location: point,
                    modifierFlags: [],
                    timestamp: ProcessInfo.processInfo.systemUptime,
                    windowNumber: window.windowNumber,
                    context: nil,
                    eventNumber: 0,
                    clickCount: 1,
                    pressure: 1
                )
                if let event { NSApp.postEvent(event, atStart: false) }
            }
        }

        private func pickMenuItem(_ path: String) {
            var menu = statusItem.menu
            statusItem.menuNeedsUpdate(menu)
            write("menu \(Self.describe(menu))")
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

        /// Titles joined by `|`, with the goal's progress in brackets.
        private static func describe(_ menu: NSMenu) -> String {
            menu.items.filter { !$0.isSeparatorItem }
                .map { item in item.title + (item.badge?.stringValue.map { " (\($0))" } ?? "") }
                .joined(separator: "|")
        }

        private func write(_ line: String) {
            log.write(Data((line + "\n").utf8))
        }
    }
#endif
