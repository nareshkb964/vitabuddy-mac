#if DEBUG
    import AppKit
    import SwiftUI
    import VitaBuddyCore

    /// Draws pictures without opening a window, for checking the look by eye.
    ///
    /// - `--snapshots <folder>`: every character in every phase, day and night.
    /// - `--icon <folder>`: the app icon in all sizes, for scripts/icon.sh.
    @MainActor
    enum Snapshots {
        static func renderIfRequested() -> Bool {
            if let folder = LaunchOptions.value(for: "--icon") {
                for size in [16, 32, 128, 256, 512] {
                    let icon = AppIcon().scaleEffect(CGFloat(size) / 1024)
                        .frame(width: CGFloat(size), height: CGFloat(size))
                    save(icon, scale: 1, to: "\(folder)/icon_\(size)x\(size).png")
                    save(icon, scale: 2, to: "\(folder)/icon_\(size)x\(size)@2x.png")
                }
                return true
            }
            guard let folder = LaunchOptions.value(for: "--snapshots") else { return false }
            for (mode, name) in [("day", NSAppearance.Name.aqua), ("night", .darkAqua)] {
                NSApp.appearance = NSAppearance(named: name)
                let sheet = VStack(spacing: 0) {
                    ForEach(CharacterKind.allCases) { kind in
                        HStack(spacing: 0) {
                            ForEach(Array(scenes(kind).enumerated()), id: \.offset) { _, scene in
                                BuddyView(scene: scene, fixedTime: 0.18)
                            }
                        }
                    }
                }
                .background(mode == "day" ? Color(white: 0.9) : Color(white: 0.2))
                .environment(\.colorScheme, mode == "day" ? .light : .dark)
                save(sheet, scale: 1, to: "\(folder)/\(mode).png")
            }
            return true
        }

        private static func scenes(_ kind: CharacterKind) -> [BuddyScene] {
            let long = Reminder(
                name: "Stretch",
                question: "You have been sitting for a while, so time to stretch!",
                detail: "Stand up, reach for the ceiling and hold it for ten whole seconds.",
                yesLabel: "I really did",
                noLabel: "Not just now"
            )
            var alert = CalendarAlert.sample(minutes: 5, now: .now)
            alert.event.title = "Quarterly planning with the whole design team"
            alert.event.joinURL = URL(string: "https://zoom.us/j/1")
            let meeting = BuddyScene(
                phase: .asking,
                reminder: alert.reminder(now: .now),
                laterLabel: alert.laterLabel,
                character: kind
            )
            let task = AppleTask(
                id: "",
                listID: "",
                listTitle: "Home",
                title: "Call the dentist",
                due: .now,
                hasTime: true
            )
            return [
                BuddyScene(
                    phase: .asking,
                    reminder: TaskMessage.reminder(for: [task], now: .now),
                    character: kind
                ),
                BuddyScene(phase: .walkingIn, character: kind),
                BuddyScene(phase: .asking, character: kind, stop: .centre),
                BuddyScene(phase: .walkingOut(.happy), character: kind, exit: .right, stop: .centre),
                BuddyScene(phase: .walkingIn, character: kind, entry: .top),
                BuddyScene(phase: .asking, character: kind),
                BuddyScene(phase: .asking, reminder: long, character: kind),
                meeting,
                BuddyScene(phase: .reacting(.happy), character: kind),
                BuddyScene(phase: .reacting(.sad), character: kind),
                BuddyScene(phase: .reacting(.neutral), character: kind),
                BuddyScene(phase: .walkingOut(.sad), character: kind),
            ]
        }

        private static func save(_ view: some View, scale: CGFloat, to path: String) {
            let renderer = ImageRenderer(content: view)
            renderer.scale = scale
            guard let image = renderer.cgImage,
                let png = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])
            else { fatalError("Cannot draw \(path)") }
            do {
                try png.write(to: URL(filePath: path))
            } catch {
                fatalError("Cannot write \(path): \(error)")
            }
        }
    }

    /// Drawn at 1024 points, with the margin macOS icons have.
    private struct AppIcon: View {
        var body: some View {
            CharacterView(
                kind: .drip,
                pose: Pose(scene: BuddyScene(phase: .reacting(.happy), isAnimated: false), time: 0)
            )
            .scaleEffect(4.3)
            .offset(y: 10)
            .frame(width: 824, height: 824)
            .background {
                LinearGradient(
                    colors: [.white, Color(red: 0.8, green: 0.93, blue: 1)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            .clipShape(.rect(cornerRadius: 185, style: .continuous))
            .shadow(color: .black.opacity(0.25), radius: 14, y: 10)
            .frame(width: 1024, height: 1024)
            .environment(\.colorScheme, .light)
        }
    }
#endif
