import XCTest

/// Runs the built app and follows its event log. Timings are shortened and
/// settings go to a separate store, so your own VitaBuddy is not affected.
final class VisitE2ETests: XCTestCase {
    private var process: Process?
    private var logURL: URL!
    /// One store per test, because the tests run in parallel.
    private let suite = "VitaBuddyE2E.\(UUID().uuidString)"

    override func setUpWithError() throws {
        logURL = FileManager.default.temporaryDirectory.appending(path: "vitabuddy-\(UUID().uuidString).log")
    }

    override func tearDown() {
        process?.terminate()
        process?.waitUntilExit()
        try? FileManager.default.removeItem(at: logURL)
        UserDefaults.standard.removePersistentDomain(forName: suite)
    }

    func testScheduledReminderAnsweredYes() throws {
        try launch(["--interval", "0.5", "--e2e-answer", "yes"])
        waitFor("clicked yes", "phase reacting(VitaBuddyCore.Mood.happy)")
        waitFor("phase walkingOut(VitaBuddyCore.Mood.happy)", "phase hidden")
        XCTAssertTrue(lines.contains("panel onScreen=true appActive=false"), "\(lines)")
    }

    func testScheduledReminderAnsweredNo() throws {
        try launch(["--interval", "0.5", "--e2e-answer", "no"])
        waitFor("clicked no", "phase reacting(VitaBuddyCore.Mood.sad)")
        waitFor("phase walkingOut(VitaBuddyCore.Mood.sad)", "phase hidden")
    }

    func testBuddyLeavesWhenIgnored() throws {
        try launch(["--interval", "0.5", "--answer-timeout", "1"])
        waitFor("phase asking", "phase walkingOut(VitaBuddyCore.Mood.neutral)", "phase hidden")
        XCTAssertFalse(lines.contains { $0.contains("reacting") }, "\(lines)")
    }

    func testBuddyComesBackAfterTheNextInterval() throws {
        try launch(["--interval", "0.5", "--e2e-answer", "yes"])
        waitFor("phase walkingIn", "phase hidden", "phase walkingIn", "phase asking")
    }

    func testRemindMeNowFromTheMenu() throws {
        try launch(["--e2e-menu", "Remind Me Now", "--e2e-answer", "yes"])
        waitFor("phase walkingIn", "phase reacting(VitaBuddyCore.Mood.happy)", "phase hidden")
        XCTAssertTrue(
            lines.contains {
                $0.hasSuffix("|Remind Me Now|Pause Reminders|Water|Quit VitaBuddy")
            },
            "\(lines)"
        )
    }

    func testPauseFromTheMenuStopsReminders() throws {
        try launch(["--interval", "1", "--e2e-menu", "Pause Reminders"])
        waitFor("launched")
        Thread.sleep(forTimeInterval: 3)
        XCTAssertFalse(lines.contains { $0.hasPrefix("phase") }, "\(lines)")
        XCTAssertFalse(lines.contains { $0.hasPrefix("missing") }, "\(lines)")
        XCTAssertEqual(process?.isRunning, true)
    }

    func testRemindersDueTogetherTakeTurns() throws {
        try launch(["--interval", "0.5", "--e2e-answer", "yes", "--reminders", sample])
        // Rest Eyes has a single button, so this also covers that mode.
        waitFor(
            "reminder Water",
            "clicked yes",
            "phase hidden",
            "reminder Stretch",
            "clicked yes",
            "phase hidden",
            "reminder Rest Eyes",
            "clicked yes",
            "phase hidden",
            "reminder Water"
        )
    }

    func testRemindNowForOneReminder() throws {
        try launch(["--reminders", sample, "--e2e-menu", "Stretch>Remind Me Now", "--e2e-answer", "no"])
        waitFor("reminder Stretch", "phase reacting(VitaBuddyCore.Mood.sad)", "phase hidden")
    }

    func testTurnedOffReminderDoesNotCome() throws {
        try launch(["--interval", "1", "--e2e-menu", "Water>Turned On"])
        waitFor("launched")
        Thread.sleep(forTimeInterval: 3)
        XCTAssertFalse(lines.contains { $0.hasPrefix("phase") || $0.hasPrefix("missing") }, "\(lines)")
        XCTAssertEqual(process?.isRunning, true)
    }

    // MARK: - Helpers

    private let sample = URL(filePath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent()
        .appending(path: "Samples/several-reminders.json").path

    private var lines: [String] {
        ((try? String(contentsOf: logURL, encoding: .utf8)) ?? "").split(separator: "\n").map(String.init)
    }

    private func launch(_ arguments: [String]) throws {
        guard let app = ProcessInfo.processInfo.environment["VITABUDDY_APP"] else {
            throw XCTSkip("Run scripts/test.sh e2e, which builds the app and sets VITABUDDY_APP")
        }
        let process = Process()
        process.executableURL = URL(filePath: app).appending(path: "Contents/MacOS/VitaBuddy")
        process.arguments =
            [
                "--e2e-log", logURL.path, "--defaults-suite", suite,
                "--walk", "0.6", "--reaction", "0.4", "--gap", "0.2",
            ] + arguments
        try process.run()
        self.process = process
    }

    /// Waits until the log holds all the given lines in this order.
    private func waitFor(_ expected: String..., file: StaticString = #filePath, line: UInt = #line) {
        let deadline = Date.now.addingTimeInterval(15)
        while Date.now < deadline {
            var remaining = expected[...]
            for entry in lines where entry == remaining.first { remaining.removeFirst() }
            if remaining.isEmpty { return }
            Thread.sleep(forTimeInterval: 0.05)
        }
        XCTFail("Expected \(expected) in order, got \(lines)", file: file, line: line)
    }
}
