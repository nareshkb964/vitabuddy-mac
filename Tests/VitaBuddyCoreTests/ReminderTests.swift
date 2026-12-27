import XCTest

@testable import VitaBuddyCore

final class ReminderTests: XCTestCase {
    func testYesNoShowsBothAnswersWithTheirLabelsAndReplies() {
        let reminder = Reminder(
            name: "Stretch",
            question: "Stretch?",
            yesLabel: "Did it",
            noLabel: "Later",
            yesReply: "Good!",
            noReply: "Aww"
        )
        XCTAssertEqual(reminder.answers, [.no, .yes])
        XCTAssertEqual(reminder.answers.map(reminder.label), ["Later", "Did it"])
        XCTAssertEqual(reminder.reply(for: .happy), "Good!")
        XCTAssertEqual(reminder.reply(for: .sad), "Aww")
        XCTAssertEqual(reminder.reply(for: .neutral), "")
    }

    func testSingleModeOnlyOffersYes() {
        let reminder = Reminder(name: "Eyes", question: "Rest", responseMode: .single)
        XCTAssertEqual(reminder.answers, [.yes])
    }

    func testMissingFieldsGetDefaults() throws {
        let json = Data(#"{"name": "Walk", "question": "Go for a walk?"}"#.utf8)
        let reminder = try JSONDecoder().decode(Reminder.self, from: json)
        XCTAssertEqual(reminder, Reminder(id: reminder.id, name: "Walk", question: "Go for a walk?"))
    }

    func testIntervalIsNeverBelowOneMinute() {
        XCTAssertEqual(Reminder(name: "A", question: "B", intervalMinutes: 0).intervalMinutes, 1)
    }
}
