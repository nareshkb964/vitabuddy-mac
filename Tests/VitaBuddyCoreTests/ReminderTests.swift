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
        XCTAssertEqual(Schedule(intervalMinutes: 0).intervalMinutes, 1)
        XCTAssertEqual(Schedule(intervalMinutes: 9999).intervalMinutes, 1440)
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

    func testReadsTheIntervalSavedBeforeSchedules() throws {
        let json = Data(#"{"name": "A", "question": "B", "intervalMinutes": 25}"#.utf8)
        XCTAssertEqual(try JSONDecoder().decode(Reminder.self, from: json).schedule.intervalMinutes, 25)
    }

    func testOddValuesFallBackInsteadOfLosingTheReminder() throws {
        let json = Data(
            #"{"name": "A", "question": "B", "character": "dragon", "responseMode": 7, "dailyGoal": -2}"#.utf8
        )
        let reminder = try JSONDecoder().decode(Reminder.self, from: json)
        XCTAssertNil(reminder.character)
        XCTAssertEqual(reminder.responseMode, .yesNo)
        XCTAssertEqual(reminder.dailyGoal, 0)
    }

    func testTemplatesFitTheLimitsAndGetNewIDs() {
        for template in ReminderTemplate.allCases {
            let reminder = template.reminder
            XCTAssertNotEqual(reminder.id, template.reminder.id)
            XCTAssertLessThanOrEqual(reminder.name.count, Reminder.Limit.name)
            XCTAssertLessThanOrEqual(reminder.question.count, Reminder.Limit.question)
            XCTAssertLessThanOrEqual(reminder.detail.count, Reminder.Limit.detail)
            XCTAssertLessThanOrEqual(
                max(reminder.yesLabel.count, reminder.noLabel.count),
                Reminder.Limit.label
            )
            XCTAssertLessThanOrEqual(
                max(reminder.yesReply.count, reminder.noReply.count),
                Reminder.Limit.reply
            )
        }
    }
}
