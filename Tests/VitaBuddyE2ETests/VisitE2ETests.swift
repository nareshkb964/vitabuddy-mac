import XCTest

/// Runs the built app and follows its event log. Timings are shortened and
/// settings go to a separate store, so your own VitaBuddy is not affected.
final class VisitE2ETests: XCTestCase {
    private var process: Process?
    private var logURL: URL!
    private lazy var historyURL = FileManager.default.temporaryDirectory
        .appending(path: "\(suite).history.jsonl")
    private lazy var calendarURL = FileManager.default.temporaryDirectory
        .appending(path: "\(suite).calendar.json")
    private lazy var tasksURL = FileManager.default.temporaryDirectory
        .appending(path: "\(suite).tasks.json")
    /// One store per test, because the tests run in parallel.
    private let suite = "VitaBuddyE2E.\(UUID().uuidString)"

    override func setUpWithError() throws {
        logURL = FileManager.default.temporaryDirectory.appending(path: "vitabuddy-\(UUID().uuidString).log")
    }

    override func tearDown() {
        quit()
        try? FileManager.default.removeItem(at: logURL)
        try? FileManager.default.removeItem(at: historyURL)
        try? FileManager.default.removeItem(at: calendarURL)
        try? FileManager.default.removeItem(at: tasksURL)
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
                $0.hasSuffix(
                    "|Remind Me Now|Pause Reminders|Mute Sounds|Water (0 of 8)|History…|Settings…|Quit VitaBuddy"
                )
            },
            "\(lines)"
        )
    }

    func testPauseFromTheMenuStopsReminders() throws {
        try launch(["--interval", "1", "--e2e-menu", "Pause Reminders>Until I Resume"])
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

    func testLaterBringsTheBuddyBackSoon() throws {
        try launch(["--e2e-menu", "Remind Me Now", "--e2e-answer", "later", "--later", "0.5"])
        waitFor(
            "clicked later",
            "phase reacting(VitaBuddyCore.Mood.neutral)",
            "phase hidden",
            "phase walkingIn"
        )
    }

    func testStopsForTheDayAtTheGoalAndRemembersIt() throws {
        let file = FileManager.default.temporaryDirectory.appending(path: "\(suite).json")
        defer { try? FileManager.default.removeItem(at: file) }
        try Data(#"[{"name": "Tea", "question": "Tea?", "dailyGoal": 2}]"#.utf8).write(to: file)
        try launch(["--interval", "0.5", "--e2e-answer", "yes", "--reminders", file.path])
        waitFor("clicked yes", "phase hidden", "clicked yes", "phase hidden")
        Thread.sleep(forTimeInterval: 2)
        XCTAssertEqual(lines.filter { $0 == "phase walkingIn" }.count, 2, "\(lines)")

        quit()
        try launch(["--e2e-menu", "Tea>Turned On"])
        waitFor("launched")
        Thread.sleep(forTimeInterval: 0.5)
        XCTAssertTrue(lines.contains { $0.contains("|Tea (2 of 2)|") }, "\(lines)")
    }

    func testPauseIsRememberedAndEndsWithResume() throws {
        try launch(["--e2e-menu", "Pause Reminders>Until Tomorrow"])
        waitFor("launched")
        Thread.sleep(forTimeInterval: 0.5)

        quit()
        try launch(["--interval", "0.5", "--e2e-steps", "wait:2;menu:Resume Reminders"])
        waitFor(
            "menu Paused until tomorrow|Remind Me Now|Resume Reminders|Mute Sounds|Water (0 of 8)|History…|Settings…|Quit VitaBuddy"
        )
        XCTAssertFalse(lines.contains { $0.hasPrefix("phase") }, "\(lines)")
        waitFor("phase walkingIn")
    }

    // MARK: - Bad moments

    func testReminderWaitsForTheEndOfACall() throws {
        try launch([
            "--interval", "1",
            "--e2e-steps", "around:camera;wait:2.5;menu:History…;around:none",
        ])
        waitFor("steps done")
        XCTAssertTrue(lines.contains { $0.hasPrefix("menu Waiting: camera in use|") }, "\(lines)")
        let before = lines.prefix { !$0.hasPrefix("menu") }
        XCTAssertFalse(before.contains { $0.hasPrefix("phase") }, "\(lines)")
        waitFor("phase walkingIn", "phase asking")
    }

    func testCallSendsTheBuddyAwayUntilItIsOver() throws {
        try launch(["--e2e-steps", "menu:Remind Me Now;wait:1.5;around:microphone;wait:3;around:none"])
        waitFor("phase asking", "phase walkingOut(VitaBuddyCore.Mood.neutral)", "phase hidden", "steps done")
        XCTAssertEqual(lines.filter { $0 == "phase walkingIn" }.count, 1, "\(lines)")
        waitFor("phase hidden", "phase walkingIn", "phase asking")
        XCTAssertEqual(outcomes, [])
    }

    func testRemindMeNowWorksDuringACall() throws {
        try launch([
            "--e2e-answer", "yes",
            "--e2e-steps", "around:microphone;menu:Remind Me Now;wait:3",
        ])
        waitFor("phase walkingIn", "clicked yes", "phase reacting(VitaBuddyCore.Mood.happy)", "phase hidden")
    }

    func testQuietHoursStopAllButImportantReminders() throws {
        // The same start and end means the whole day.
        try launch([
            "--interval", "7", "--reminders", sample,
            "--e2e-steps",
            "menu:Settings…;press:ignores-quiet-hours;tab:Quiet Time;press:quiet-hours;"
                + "slide:quiet-start-slider=0;slide:quiet-end-slider=0;wait:0.5;menu:Settings…",
        ])
        waitFor("pressed quiet-hours", "steps done", "reminder Water", "phase asking")
        XCTAssertTrue(lines.contains { $0.hasPrefix("menu Quiet hours|") }, "\(lines)")
        assertNothingMissing()
        XCTAssertFalse(lines.contains("reminder Stretch"), "\(lines)")
    }

    // MARK: - History

    func testEveryAnswerIsKeptShownAndDeleted() throws {
        try launch(["--e2e-menu", "Remind Me Now", "--e2e-answer", "yes"])
        waitFor("clicked yes", "phase hidden")
        quit()
        try launch(["--e2e-menu", "Remind Me Now", "--answer-timeout", "0.5"])
        waitFor("phase asking", "phase hidden")
        XCTAssertEqual(outcomes, ["yes", "noAnswer"])

        quit()
        try launch([
            "--e2e-steps",
            "menu:History…;row:2;find:Yes: 1 of 2;find:Yes Rate: 50%;press:history-earlier;find:Yes: 0 of 0;"
                + "press:history-later;click:Month;find:Yes: 1 of 2;press:delete-history;press:confirm-delete-history;wait:0.5;find:Yes: 0 of 0;"
                + "menu:History…",
        ])
        waitFor("found Yes: 1 of 2", "found Yes: 0 of 0", "pressed confirm-delete-history", "steps done")
        assertNothingMissing()
        XCTAssertEqual(outcomes, [])
        // Today's goal keeps its count.
        XCTAssertTrue(lines.last { $0.hasPrefix("menu") }?.contains("Water (1 of 8)") == true, "\(lines)")
    }

    // MARK: - Calendar

    /// A calendar the app may already read, with these events.
    private func calendarFile(_ events: String, access: String = "granted", refuses: Bool = false) throws
        -> String
    {
        let calendars = [("work", "events"), ("days", "holidays"), ("people", "birthdays")]
            .map { #"{"id": "\#($0)", "title": "\#($0)", "account": "", "suggestedRole": "\#($1)"}"# }
            .joined(separator: ",")
        let json = """
            {"access": "\(access)", "refuses": \(refuses), "calendars": [\(calendars)], "events": [\(events)]}
            """
        try Data(json.utf8).write(to: calendarURL)
        return calendarURL.path
    }

    func testMeetingIsAnnouncedAndJoined() throws {
        let calendar = try calendarFile(
            #"{"calendar": "work", "title": "Review", "startsIn": 307, "link": "https://zoom.us/j/1"}"#,
            access: "notAsked"
        )
        try launch([
            "--calendar", calendar, "--e2e-answer", "yes",
            "--e2e-steps",
            "menu:Settings…;tab:Calendar;press:connect-calendar;wait:0.5;find:first-lead;menu:Settings…",
        ])
        waitFor(
            "found first-lead",
            "reminder Calendar",
            "asks Review in 5 minutes",
            "clicked yes",
            "opened https://zoom.us/j/1",
            "phase hidden"
        )
        assertNothingMissing()
        XCTAssertTrue(lines.contains { $0.contains("|Review at ") }, "\(lines)")
        XCTAssertEqual(outcomes, [], "Meetings stay out of the history")

        // The same meeting does not come twice.
        quit()
        try launch(["--calendar", calendar, "--e2e-steps", "wait:8"])
        waitFor("steps done")
        XCTAssertFalse(lines.contains { $0.hasPrefix("phase") }, "\(lines)")
    }

    func testOKToAMeetingIsNotSad() throws {
        let calendar = try calendarFile(
            #"{"calendar": "work", "title": "Review", "startsIn": 65, "link": "https://zoom.us/j/1"}"#
        )
        try launch(["--calendar", calendar, "--connected", "1", "--e2e-answer", "no"])
        waitFor(
            "asks Review in 2 minutes",
            "clicked no",
            "phase reacting(VitaBuddyCore.Mood.happy)",
            "phase hidden"
        )
        XCTAssertFalse(lines.contains { $0.hasPrefix("opened") }, "\(lines)")
    }

    func testMeetingComesDuringACallWithoutItsTitle() throws {
        let calendar = try calendarFile(#"{"calendar": "work", "title": "Secret", "startsIn": 303}"#)
        try launch(["--calendar", calendar, "--connected", "1", "--e2e-steps", "around:camera;wait:5"])
        waitFor("asks Your next meeting in 5 minutes", "phase asking", "steps done")
        XCTAssertFalse(lines.contains { $0.hasPrefix("asks Secret") }, "\(lines)")
        XCTAssertFalse(lines.contains("phase hidden"), "\(lines)")
    }

    func testOtherRemindersWaitDuringAMeeting() throws {
        let calendar = try calendarFile(
            #"{"calendar": "work", "title": "Review", "startsIn": -600, "lasts": 604}"#
        )
        try launch([
            "--calendar", calendar, "--connected", "1", "--interval", "0.5", "--e2e-steps",
            "wait:2;menu:Settings…",
        ])
        waitFor("steps done")
        XCTAssertTrue(lines.contains { $0.hasPrefix("menu Waiting: in a meeting|") }, "\(lines)")
        XCTAssertFalse(lines.contains { $0.hasPrefix("phase") }, "\(lines)")
        waitFor("reminder Water", "phase asking")
    }

    func testHolidayIsToldAndOtherRemindersRest() throws {
        let calendar = try calendarFile(#"{"calendar": "days", "title": "New Year", "day": 0}"#)
        try launch([
            "--calendar", calendar, "--connected", "1", "--interval", "5", "--e2e-answer", "yes",
            "--e2e-steps",
            "menu:Settings…;tab:Calendar;slide:day-time-slider=0;press:rest-holidays;wait:6;menu:Settings…",
        ])
        waitFor("asks Today is New Year", "phase hidden", "steps done")
        XCTAssertFalse(lines.contains("reminder Water"), "\(lines)")
        // Late in the evening the menu counts the minutes to midnight instead.
        let midnight = Calendar.current.startOfDay(for: .now.addingTimeInterval(86400))
        let minutes = Int(midnight.timeIntervalSinceNow / 60)
        let expected = ["Water tomorrow"] + (minutes - 1...minutes + 2).map { "Water in \($0) minutes" }
        let menu = lines.last { $0.hasPrefix("menu") } ?? ""
        XCTAssertTrue(expected.contains { menu.contains($0) }, "\(lines)")
        assertNothingMissing()
    }

    func testRefusedAccessIsExplained() throws {
        let calendar = try calendarFile("", access: "notAsked", refuses: true)
        try launch([
            "--calendar", calendar,
            "--e2e-steps", "menu:Settings…;tab:Calendar;press:connect-calendar;wait:0.5;press:check-calendar",
        ])
        waitFor("pressed connect-calendar", "pressed check-calendar", "steps done")
        assertNothingMissing()
    }

    // MARK: - Sound

    private var heard: [String] { lines.filter { $0.hasPrefix("tone ") || $0.hasPrefix("says ") } }

    func testToneAndVoiceAreHeardDuringAVisit() throws {
        try launch([
            "--e2e-answer", "yes",
            "--e2e-steps",
            "menu:Settings…;tab:Sound;choose:style-menu=Tone and Voice;choose:default-tone-menu=Ping;press:answer-tones;press:play-voice;menu:Remind Me Now",
        ])
        waitFor(
            "says Time to drink water!",
            "phase walkingIn",
            "says Time to drink water!",
            "phase asking",
            "clicked yes",
            "tone hero",
            "phase hidden"
        )
        assertNothingMissing()
        // The new tone plays when it is chosen, and again for the visit.
        XCTAssertEqual(heard.filter { $0 == "tone ping" }.count, 2, "\(lines)")
    }

    func testMuteFromTheMenuIsRemembered() throws {
        try launch(["--e2e-steps", "menu:Mute Sounds;menu:Remind Me Now;wait:2"])
        waitFor("phase asking", "steps done")
        XCTAssertEqual(heard, [])

        quit()
        try launch(["--e2e-steps", "menu:Remind Me Now;wait:2"])
        waitFor("phase asking", "steps done")
        XCTAssertEqual(heard, [])
    }

    func testNoSoundDuringACall() throws {
        try launch(["--e2e-steps", "around:microphone;menu:Remind Me Now;wait:2"])
        waitFor("phase asking", "steps done")
        XCTAssertEqual(heard, [])
    }

    func testAReminderHasItsOwnSound() throws {
        try launch([
            "--e2e-steps", "menu:Settings…;choose:sound-menu=Voice;menu:Remind Me Now;wait:2",
        ])
        waitFor("says Time to drink water!", "phase asking", "steps done")
        assertNothingMissing()
        XCTAssertEqual(heard, ["says Time to drink water!"])
    }

    // MARK: - Apple Reminders

    private func tasksFile(_ tasks: String, access: String = "granted", refuses: Bool = false) throws
        -> String
    {
        let json = """
            {"access": "\(access)", "refuses": \(refuses), "tasks": [\(tasks)],
             "lists": [{"id": "home", "title": "Home", "account": "iCloud"}, {"id": "shop", "title": "Shopping", "account": "iCloud"}]}
            """
        try Data(json.utf8).write(to: tasksURL)
        return tasksURL.path
    }

    func testTaskIsTickedOff() throws {
        let tasks = try tasksFile(
            #"{"list": "home", "title": "Call Sam", "dueIn": 4}, {"list": "shop", "title": "Milk", "dueIn": 4}"#,
            access: "notAsked"
        )
        try launch([
            "--tasks", tasks, "--e2e-answer", "yes",
            "--e2e-steps",
            "menu:Settings…;tab:Apple Reminders;press:connect-tasks;wait:0.5;press:list-shop;menu:Settings…;wait:6;menu:Settings…",
        ])
        waitFor(
            "reminder Apple Reminders",
            "asks Call Sam",
            "clicked yes",
            "ticked Call Sam",
            "phase hidden",
            "steps done"
        )
        assertNothingMissing()
        XCTAssertTrue(lines.contains { $0.contains("|1 Apple reminder due today|") }, "\(lines)")
        XCTAssertFalse(lines.contains("asks Milk"), "\(lines)")
        XCTAssertFalse(lines.last { $0.hasPrefix("menu") }?.contains("due today") == true, "\(lines)")
        XCTAssertEqual(outcomes, [], "Tasks stay out of the history")
    }

    func testTaskSnoozedAndNotYet() throws {
        let tasks = try tasksFile(#"{"list": "home", "title": "Call Sam", "dueIn": 1}"#)
        try launch(["--tasks", tasks, "--connected", "1", "--e2e-answer", "later", "--later", "0.5"])
        waitFor("asks Call Sam", "clicked later", "phase hidden", "asks Call Sam")
        XCTAssertFalse(lines.contains { $0.hasPrefix("ticked") }, "\(lines)")

        // It was shown already, so it does not come again after a restart.
        quit()
        try launch(["--tasks", try tasksFile(""), "--e2e-steps", "wait:1"])
        waitFor("steps done")
        XCTAssertFalse(lines.contains { $0.hasPrefix("phase") }, "\(lines)")
    }

    func testManyTasksComeTogether() throws {
        let many = (1...4).map { #"{"list": "home", "title": "Task \#($0)", "dueIn": 0}"# }.joined(
            separator: ","
        )
        try launch([
            "--tasks", try tasksFile(many), "--connected", "1", "--e2e-answer", "yes", "--e2e-steps",
            "wait:6",
        ])
        waitFor("asks 4 reminders are waiting", "clicked yes", "phase hidden", "steps done")
        XCTAssertTrue(
            lines.contains { $0.hasPrefix("opened file:") && $0.contains("Reminders.app") },
            "\(lines)"
        )
        XCTAssertFalse(lines.contains { $0.hasPrefix("ticked") }, "\(lines)")
        XCTAssertEqual(lines.filter { $0 == "phase walkingIn" }.count, 1, "\(lines)")
    }

    func testTaskWaitsForTheEndOfACallAndKeepsItsTitlePrivate() throws {
        let tasks = try tasksFile(#"{"list": "home", "title": "Secret", "dueIn": 1}"#)
        try launch([
            "--tasks", tasks, "--connected", "1",
            "--e2e-steps",
            "around:camera;menu:Settings…;tab:Sound;choose:style-menu=Voice;wait:1.5;find:style-menu;around:none;wait:3",
        ])
        waitFor("found style-menu", "asks Secret", "says You have a reminder", "phase asking")
        assertNothingMissing()
    }

    func testRefusedReminderAccessIsExplained() throws {
        try launch([
            "--tasks", try tasksFile("", access: "notAsked", refuses: true),
            "--e2e-steps",
            "menu:Settings…;tab:Apple Reminders;press:connect-tasks;wait:0.5;press:check-tasks",
        ])
        waitFor("pressed connect-tasks", "pressed check-tasks", "steps done")
        assertNothingMissing()
    }

    // MARK: - Movement

    private func move(enter: String, stop: String, leave: String) throws {
        try launch([
            "--e2e-answer", "yes",
            "--e2e-steps",
            "menu:Settings…;tab:Character;choose:enter-menu=\(enter);choose:stop-menu=\(stop);choose:leave-menu=\(leave);menu:Remind Me Now",
        ])
    }

    func testStopsInTheMiddleOfTheScreen() throws {
        try move(enter: "Top", stop: "Centre", leave: "Right")
        waitFor("stop centre", "scene drip top-right animated=true", "panel at middle-middle", "phase hidden")
        assertNothingMissing()
    }

    func testStaysAtTheRightWithoutWalking() throws {
        try move(enter: "Right", stop: "Right", leave: "Right")
        waitFor(
            "stop right",
            "panel at right-low",
            "panel onScreen=true appActive=false",
            "clicked yes",
            "phase hidden"
        )
        assertNothingMissing()
    }

    func testStaysAtTheTopWithoutWalking() throws {
        try move(enter: "Top", stop: "Top", leave: "Top")
        waitFor("stop top", "panel at middle-high", "clicked yes", "phase hidden")
        assertNothingMissing()
    }

    // MARK: - Several screens

    /// Sample 1 is the main one, and the last one is in use.
    private func visit(on choice: String?, screens: Int = 3, then steps: String = "") throws {
        let choose = choice.map { "choose:screen-menu=\($0);" } ?? ""
        try launch([
            "--e2e-steps",
            "screens:\(screens);menu:Settings…;tab:Character;\(choose)press:try-character;wait:1.5" + steps,
        ])
        waitFor("steps done")
        assertNothingMissing()
    }

    private var shown: [String] { lines.filter { $0.hasPrefix("shown on") } }

    func testComesToTheScreenInUse() throws {
        try visit(on: nil)
        XCTAssertEqual(shown, ["shown on Sample 3=true"], "\(lines)")
    }

    func testComesToTheMainScreen() throws {
        try visit(on: "Main Screen")
        XCTAssertEqual(shown, ["shown on Sample 1=true"], "\(lines)")
    }

    func testOneAnswerIsEnoughOnAllScreens() throws {
        try launch([
            "--e2e-answer", "yes",
            "--e2e-steps",
            "screens:3;menu:Settings…;tab:Character;choose:screen-menu=All Screens;menu:Remind Me Now;wait:3;menu:Settings…",
        ])
        waitFor(
            "shown on Sample 1=true, Sample 2=true, Sample 3=true",
            "clicked yes",
            "phase hidden",
            "steps done"
        )
        XCTAssertEqual(lines.filter { $0 == "phase asking" }.count, 1, "\(lines)")
        XCTAssertTrue(lines.last { $0.hasPrefix("menu") }?.contains("Water (1 of 8)") == true, "\(lines)")
        XCTAssertEqual(outcomes, ["yes"])
        assertNothingMissing()
    }

    func testChosenScreenIsRememberedAndReplacedWhileUnplugged() throws {
        try visit(on: "Sample 2")
        XCTAssertEqual(shown, ["shown on Sample 2=true"], "\(lines)")

        quit()
        try visit(on: nil)
        XCTAssertEqual(shown, ["shown on Sample 2=true"], "\(lines)")

        quit()
        try visit(on: nil, screens: 1)
        XCTAssertEqual(shown, ["shown on Sample 1=true"], "\(lines)")
    }

    func testMovesWhenItsScreenIsUnpluggedDuringAVisit() throws {
        try visit(on: "Sample 2", then: ";screens:1;wait:0.5")
        XCTAssertEqual(shown, ["shown on Sample 2=true", "shown on Sample 1=true"], "\(lines)")
        XCTAssertEqual(lines.filter { $0 == "phase asking" }.count, 1, "\(lines)")
    }

    // MARK: - Settings window

    func testWindowStaysTheSameOnEveryTab() throws {
        try launch([
            "--e2e-steps",
            "menu:Settings…;tab:Character;tab:Sound;tab:Calendar;tab:Apple Reminders;tab:Quiet Time;tab:History;tab:General;tab:Reminders;wait:0.5",
        ])
        waitFor("opened General", "opened Reminders", "steps done")
        let frames = lines.filter { $0.hasPrefix("window ") }
        XCTAssertEqual(frames.count, 8, "\(lines)")
        XCTAssertEqual(Set(frames).count, 1, "\(frames)")
    }

    func testResizedWindowKeepsItsSizeOnEveryTab() throws {
        try launch([
            "--e2e-steps",
            "menu:Settings…;size:1200x700;tab:Character;tab:History;tab:General;tab:Reminders;wait:0.5;window:",
        ])
        waitFor("state 1200x700 least=1000x640 fullScreen=false dock=true", "steps done")
        let frames = lines.filter { $0.hasPrefix("window ") }
        XCTAssertEqual(frames.count, 4, "\(lines)")
        XCTAssertEqual(Set(frames).count, 1, "\(frames)")
    }

    func testIsInTheDockOnlyWhileTheWindowIsOpen() throws {
        try launch(["--e2e-steps", "window:;menu:Settings…;window:;close:;window:;reopen:;window:"])
        waitFor(
            "state closed dock=false",
            "state 1000x640 least=1000x640 fullScreen=false dock=true",
            "state closed dock=false",
            "state 1000x640 least=1000x640 fullScreen=false dock=true",
            "steps done"
        )
    }

    func testAddedReminderIsEditedAndRemembered() throws {
        try launch([
            "--e2e-steps",
            "menu:Settings…;choose:add-reminder=New Reminder;type:name=Yoga;"
                + "type:interval=25;choose:goal-menu=4 times a day",
        ])
        waitFor("typed name", "typed interval", "chose 4 times a day", "steps done")
        assertNothingMissing()

        quit()
        try launch(["--e2e-menu", "Yoga>Remind Me Every>25 minutes"])
        waitFor(
            "menu Yoga in 25 minutes|Remind Me Now|Pause Reminders|Mute Sounds|Water (0 of 8)|Yoga (0 of 4)|History…|Settings…"
                + "|Quit VitaBuddy"
        )
        assertNothingMissing()
    }

    func testSliderChangesTheInterval() throws {
        try launch(["--e2e-steps", "menu:Settings…;slide:interval-slider=0.49;menu:Settings…"])
        waitFor("steps done")
        XCTAssertTrue(lines.contains { $0.hasPrefix("menu Water in 120 minutes|") }, "\(lines)")
        assertNothingMissing()
    }

    func testCharacterChoicesShowUpInATrialThatDoesNotCount() throws {
        try launch([
            "--e2e-answer", "yes",
            "--e2e-steps",
            "menu:Settings…;tab:Character;press:character-momo;choose:enter-menu=Left;choose:leave-menu=Top;"
                + "choose:stop-menu=Left;choose:size-menu=Large;choose:speed-menu=Quick;press:try-character;wait:3;menu:Settings…",
        ])
        waitFor(
            "speed quick",
            "scene momo left-top animated=true",
            "clicked yes",
            "phase hidden",
            "steps done"
        )
        XCTAssertTrue(lines.contains { $0.hasPrefix("panel onScreen=true") }, "\(lines)")
        XCTAssertTrue(lines.last { $0.hasPrefix("menu") }?.contains("Water (0 of 8)") == true, "\(lines)")
        assertNothingMissing()

        quit()
        try launch(["--e2e-menu", "Remind Me Now"])
        waitFor("speed quick", "scene momo left-top animated=true", "phase asking")
    }

    func testSetTimesAndSingleDays() throws {
        try launch([
            "--e2e-steps",
            "menu:Settings…;choose:schedule-menu=At Set Times;press:add-time;slide:time-1-slider=0.63;"
                + "choose:days-menu=Weekdays;"
                + "choose:days-menu=Custom;press:day-2;press:day-3;press:day-4;press:day-5;press:day-6;"
                + "wait:0.5;menu:Settings…",
        ])
        waitFor("slid time-1-slider", "chose Custom", "pressed day-6", "steps done")
        // No day is left, so nothing can come.
        XCTAssertTrue(lines.last { $0.hasPrefix("menu") }?.contains("Water in") == false, "\(lines)")
        assertNothingMissing()
    }

    /// The app stops if a picture is missing.
    func testEveryCharacterHasAPicture() throws {
        let presses = ["bolt", "bunny", "uncle", "momo", "maya", "drip"].map { "press:character-\($0)" }
        try launch([
            "--e2e-steps", "menu:Settings…;tab:Character;" + presses.joined(separator: ";"),
        ])
        waitFor("pressed character-maya", "pressed character-drip", "steps done")
        assertNothingMissing()
    }

    func testEveryPictureIsInTheApp() throws {
        guard let app = ProcessInfo.processInfo.environment["VITABUDDY_APP"] else {
            throw XCTSkip("Run scripts/test.sh e2e, which builds the app and sets VITABUDDY_APP")
        }
        for kind in ["drip", "bolt", "bunny", "uncle", "momo", "maya"] {
            for name in ["neutral", "happy", "sad", "walk-1", "walk-2"] {
                let path = "\(app)/Contents/Resources/Characters/\(kind)/\(name).png"
                XCTAssertTrue(FileManager.default.fileExists(atPath: path), path)
            }
        }
    }

    /// Also when it stops in the middle of the screen, where it once hung still.
    func testPreviewWalksByItself() throws {
        try launch([
            "--e2e-steps",
            "menu:Settings…;tab:Character;choose:enter-menu=Left;choose:stop-menu=Centre;frames:7",
        ])
        waitFor("steps done")
        XCTAssertTrue(lines.contains("moves standing=true walking=true"), "\(lines)")
        assertNothingMissing()
    }

    func testStillModeFadesInstead() throws {
        try launch([
            "--e2e-answer", "no",
            "--e2e-steps", "menu:Settings…;tab:Character;press:animated;press:try-character",
        ])
        waitFor("scene drip right-right animated=false", "clicked no", "phase hidden")
        XCTAssertTrue(lines.contains { $0.hasPrefix("panel onScreen=true") }, "\(lines)")
        assertNothingMissing()
    }

    func testDeletingTheLastReminderLeavesNothingToRemind() throws {
        try launch([
            "--interval", "3",
            "--e2e-steps", "menu:Settings…;press:delete-reminder;press:confirm-delete;wait:1;menu:Settings…",
        ])
        waitFor("steps done")
        XCTAssertTrue(
            lines.contains(
                "menu No reminders are on|Remind Me Now|Pause Reminders|Mute Sounds|History…|Settings…|Quit VitaBuddy"
            ),
            "\(lines)"
        )
        Thread.sleep(forTimeInterval: 2)
        XCTAssertFalse(lines.contains { $0.hasPrefix("phase") || $0.hasPrefix("missing") }, "\(lines)")
    }

    func testDuplicateAddsACopyAfterTheOriginal() throws {
        try launch([
            "--reminders", sample,
            "--e2e-steps", "menu:Settings…;press:duplicate-reminder;menu:Settings…",
        ])
        waitFor("steps done")
        XCTAssertTrue(lines.contains { $0.contains("|Water|Water Copy|Stretch|") }, "\(lines)")
    }

    // MARK: - Helpers

    private func assertNothingMissing(line: UInt = #line) {
        XCTAssertFalse(lines.contains { $0.hasPrefix("missing") }, "\(lines)", line: line)
    }

    /// The answers in the history file, oldest first.
    private var outcomes: [String] {
        ((try? String(contentsOf: historyURL, encoding: .utf8)) ?? "").split(separator: "\n").map { line in
            let visit = try? JSONSerialization.jsonObject(with: Data(line.utf8)) as? [String: Any]
            return visit?["outcome"] as? String ?? "unreadable"
        }
    }

    private func quit() {
        process?.terminate()
        process?.waitUntilExit()
        process = nil
        // The next launch must not be judged by this one's log.
        try? FileManager.default.removeItem(at: logURL)
    }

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
                "--history", historyURL.path, "--hold-grace", "0.5",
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
