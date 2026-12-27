// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "VitaBuddy",
    platforms: [.macOS(.v14)],
    targets: [
        // Pure logic. Foundation only: no AppKit, no SwiftUI, no real clock.
        .target(name: "VitaBuddyCore"),
        // The menu-bar app: AppKit shell and SwiftUI drawing.
        .executableTarget(name: "VitaBuddy", dependencies: ["VitaBuddyCore"]),
        .testTarget(name: "VitaBuddyCoreTests", dependencies: ["VitaBuddyCore"]),
        // Launches the built .app. Run it through scripts/test.sh e2e.
        .testTarget(name: "VitaBuddyE2ETests"),
    ]
)
