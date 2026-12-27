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

    func testIntervalStaysBetweenOneMinuteAndOneDay() {
        XCTAssertEqual(Reminder(name: "A", question: "B", intervalMinutes: 0).intervalMinutes, 1)
        XCTAssertEqual(Reminder(name: "A", question: "B", intervalMinutes: 9999).intervalMinutes, 1440)
    }

    func testBlankTextsGetStandIns() {
        var reminder = Reminder(name: "Walk", question: " ", yesLabel: "", noLabel: "  ", yesReply: "")
        XCTAssertEqual(reminder.displayQuestion, "Walk")
        XCTAssertEqual(reminder.answers.map(reminder.label), ["No", "Yes"])
        XCTAssertEqual(reminder.reply(for: .happy), "")
        reminder.name = ""
        XCTAssertEqual(reminder.displayName, "Reminder")
        reminder.responseMode = .single
        XCTAssertEqual(reminder.label(for: .yes), "Done")
    }

    func testChangingModeSwapsOnlyTheStandardLabel() {
        var reminder = Reminder(name: "A", question: "B")
        reminder.setResponseMode(.single)
        XCTAssertEqual(reminder.yesLabel, "Done")
        reminder.setResponseMode(.yesNo)
        XCTAssertEqual(reminder.yesLabel, "Yes")
        reminder.yesLabel = "Sure"
        reminder.setResponseMode(.single)
        XCTAssertEqual(reminder.yesLabel, "Sure")
    }
}
