import XCTest

@testable import VitaBuddyCore

final class SoundTests: XCTestCase {
    private var settings = SoundSettings()
    private var reminder = Reminder(name: "Tea", question: "Tea?")

    func testReminderFollowsTheAppUntilItHasItsOwnSound() {
        settings.tone = .ping
        XCTAssertEqual(settings.arrivalTone(for: reminder), .ping)
        reminder.tone = .purr
        XCTAssertEqual(settings.arrivalTone(for: reminder), .purr)
        reminder.sound = .silent
        XCTAssertNil(settings.arrivalTone(for: reminder))
    }

    func testMuteSilencesEverything() {
        settings.hasAnswerTones = true
        settings.isMuted = true
        reminder.sound = .tone
        XCTAssertNil(settings.arrivalTone(for: reminder))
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

    func testUnknownValuesFallBack() throws {
        let sound = try JSONDecoder().decode(
            SoundSettings.self,
            from: Data(#"{"tone": "gong", "volume": 80}"#.utf8)
        )
        XCTAssertEqual(sound.tone, .glass)
        XCTAssertEqual(sound.volume, 80)
    }

    func testReminderKeepsItsSound() throws {
        reminder.sound = .silent
        reminder.tone = .pop
        let loaded = try JSONDecoder().decode(Reminder.self, from: JSONEncoder().encode(reminder))
        XCTAssertEqual(loaded, reminder)
    }
}
