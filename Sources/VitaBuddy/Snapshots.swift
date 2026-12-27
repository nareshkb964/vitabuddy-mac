#if DEBUG
    import AppKit
    import SwiftUI
    import VitaBuddyCore

    /// Draws pictures without opening a window, for checking the look by eye.
    ///
    /// - `--snapshots <folder>`: every character in every phase, day and night,
    ///   and the menu-bar icons.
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
            save(MenuBarIcons(), scale: 2, to: "\(folder)/menu-bar.png")
            save(Walks(), scale: 2, to: "\(folder)/walk.png")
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
                save(sheet, scale: 2, to: "\(folder)/\(mode).png")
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
        private let bell = LinearGradient(
            colors: [Theme.bellTop, Theme.bellBottom],
            startPoint: .top,
            endPoint: .bottom
        )

        var body: some View {
            ZStack {
                ClapperShape().fill(Theme.bellBottom)
                BellShape().fill(bell)
                    .overlay(alignment: .topLeading) {
                        Ellipse()
                            .fill(Theme.shine.opacity(0.45))
                            .frame(width: 44, height: 110)
                            .rotationEffect(.degrees(32))
                            .offset(x: 128, y: 92)
                    }
                face.scaleEffect(4.6).offset(y: 14)
            }
            .frame(width: 540, height: 540)
            .scaleEffect(1.08)
            .rotationEffect(.degrees(-8))
            .compositingGroup()
            .shadow(color: .black.opacity(0.2), radius: 16, y: 12)
            .offset(y: 12)
            .frame(width: 824, height: 824)
            .background {
                LinearGradient(
                    colors: [Theme.iconTop, Theme.iconBottom],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            .clipShape(.rect(cornerRadius: 185, style: .continuous))
            .shadow(color: .black.opacity(0.25), radius: 14, y: 10)
            .frame(width: 1024, height: 1024)
            .environment(\.colorScheme, .light)
        }

        private var face: some View {
            ZStack {
                HStack(spacing: 22) {
                    eye
                    eye
                }
                HStack(spacing: 42) {
                    cheek
                    cheek
                }
                .offset(y: 13)
                UnevenRoundedRectangle(bottomLeadingRadius: 11, bottomTrailingRadius: 11)
                    .fill(Theme.face)
                    .frame(width: 22, height: 13)
                    .offset(y: 17)
            }
        }

        private var eye: some View {
            Path { path in
                path.move(to: CGPoint(x: 0, y: 11))
                path.addQuadCurve(to: CGPoint(x: 13, y: 11), control: CGPoint(x: 6.5, y: -7))
            }
            .stroke(Theme.face, style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
            .frame(width: 13, height: 13)
        }

        private var cheek: some View {
            Ellipse().fill(Theme.cheek).frame(width: 11, height: 7)
        }
    }

    /// Two full steps of every character, moment by moment.
    private struct Walks: View {
        var body: some View {
            VStack(spacing: 0) {
                ForEach(CharacterKind.allCases) { kind in
                    HStack(spacing: 0) {
                        ForEach(0..<16) { index in
                            let scene = BuddyScene(phase: .walkingIn, character: kind, entry: .left)
                            let time = Double(index) / 8 * .pi / 9.5
                            CharacterView(kind: kind, pose: Pose(scene: scene, time: time))
                        }
                    }
                }
            }
            .background(Color(white: 0.9))
        }
    }

    /// Both menu-bar icons, large, on a light and a dark bar.
    private struct MenuBarIcons: View {
        var body: some View {
            HStack(spacing: 0) {
                ForEach([Color.black, .white], id: \.self) { ink in
                    HStack(spacing: 20) {
                        ForEach([false, true], id: \.self) { isPaused in
                            Image(nsImage: MenuBarIcon.image(isPaused: isPaused))
                            Image(nsImage: MenuBarIcon.image(isPaused: isPaused))
                                .resizable()
                                .frame(width: 144, height: 144)
                        }
                    }
                    .padding(20)
                    .foregroundStyle(ink)
                    .background(ink == .black ? Color(white: 0.92) : Color(white: 0.15))
                }
            }
        }
    }
#endif
