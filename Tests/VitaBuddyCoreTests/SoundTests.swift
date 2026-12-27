import XCTest

@testable import VitaBuddyCore

final class SoundTests: XCTestCase {
    private var settings = SoundSettings()
    private var reminder = Reminder(name: "Tea", question: "Tea?")

    func testReminderFollowsTheAppUntilItHasItsOwnSound() {
        settings.style = .toneAndVoice
        settings.tone = .ping
        XCTAssertEqual(settings.arrivalTone(for: reminder), .ping)
        XCTAssertTrue(settings.speaks(reminder))
        reminder.sound = .tone
        reminder.tone = .purr
        XCTAssertEqual(settings.arrivalTone(for: reminder), .purr)
        XCTAssertFalse(settings.speaks(reminder))
        reminder.sound = .voice
        XCTAssertNil(settings.arrivalTone(for: reminder))
        XCTAssertTrue(settings.speaks(reminder))
    }

    func testMuteSilencesEverything() {
        settings.style = .toneAndVoice
        settings.hasAnswerTones = true
        settings.isMuted = true
        reminder.sound = .toneAndVoice
        XCTAssertNil(settings.arrivalTone(for: reminder))
        XCTAssertFalse(settings.speaks(reminder))
        XCTAssertNil(settings.answerTone(for: .happy, reminder))
    }

    func testAnswerTones() {
        XCTAssertNil(settings.answerTone(for: .happy, reminder))
        settings.hasAnswerTones = true
        XCTAssertNotNil(settings.answerTone(for: .happy, reminder))
        XCTAssertNotNil(settings.answerTone(for: .sad, reminder))
        XCTAssertNil(settings.answerTone(for: .neutral, reminder))
        reminder.sound = .silent
        XCTAssertNil(settings.answerTone(for: .happy, reminder))
    }

    func testEachCharacterKeepsItsVoice() throws {
        XCTAssertNotEqual(settings[.drip], settings[.sprout])
        settings[.drip].voice = "some.voice"
        settings[.drip].speed = 80
        var app = AppSettings()
        app.sound = settings
        let loaded = try JSONDecoder().decode(AppSettings.self, from: JSONEncoder().encode(app))
        XCTAssertEqual(loaded.sound[.drip].voice, "some.voice")
        XCTAssertEqual(loaded.sound[.drip].speed, 80)
        XCTAssertEqual(loaded.sound[.mochi], .standard(for: .mochi))
    }

    func testUnknownValuesFallBack() throws {
        let sound = try JSONDecoder().decode(
            SoundSettings.self,
            from: Data(#"{"tone": "gong", "volume": 80}"#.utf8)
        )
        XCTAssertEqual(sound.tone, .glass)
        XCTAssertEqual(sound.volume, 80)
    }

    func testReminderKeepsItsSound() throws {
        reminder.sound = .voice
        reminder.tone = .pop
        let loaded = try JSONDecoder().decode(Reminder.self, from: JSONEncoder().encode(reminder))
        XCTAssertEqual(loaded, reminder)
    }

    func testTitlesAreSpokenOnlyWhenAllowed() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let alert = CalendarAlert.sample(minutes: 5, now: now)
        XCTAssertEqual(alert.spoken(now: now, saysTitles: false), "Your next meeting is in 5 minutes")
        XCTAssertEqual(alert.spoken(now: now, saysTitles: true), "Design review is in 5 minutes")
        XCTAssertEqual(alert.reminder(now: now).question, "Design review in 5 minutes")
    }
}
