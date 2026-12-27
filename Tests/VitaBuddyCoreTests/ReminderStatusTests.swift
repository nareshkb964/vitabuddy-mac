import XCTest

@testable import VitaBuddyCore

final class ReminderStatusTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_000_000)

    private func text(in seconds: TimeInterval) -> String {
        ReminderStatus.next(name: "Water", date: now.addingTimeInterval(seconds)).text(now: now)
    }

    func testCountsRemainingMinutesRoundedUp() {
        XCTAssertEqual(text(in: 7200), "Water in 120 minutes")
        XCTAssertEqual(text(in: 61), "Water in 2 minutes")
        XCTAssertEqual(text(in: 60), "Water in 1 minute")
        XCTAssertEqual(text(in: -5), "Water in 1 minute")
    }

    func testOtherStates() {
        XCTAssertEqual(ReminderStatus.paused(until: nil).text(now: now), "Reminders paused")
        XCTAssertEqual(ReminderStatus.visiting.text(now: now), "Your buddy is here")
        XCTAssertEqual(ReminderStatus.nothingOn.text(now: now), "No reminders are on")
    }

    func testFarAwayRemindersShowATime() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(identifier: "UTC"))
        let morning = calendar.startOfDay(for: now).addingTimeInterval(8 * 3600)  // A Monday.
        func text(hours: Double) -> String {
            ReminderStatus.next(name: "Water", date: morning.addingTimeInterval(hours * 3600))
                .text(now: morning, calendar: calendar, locale: Locale(identifier: "en_GB"))
        }
        XCTAssertEqual(text(hours: 6.5), "Water at 14:30")
        XCTAssertEqual(text(hours: 25), "Water tomorrow at 09:00")
        XCTAssertEqual(text(hours: 49), "Water on Wednesday at 09:00")

        func paused(hours: Double) -> String {
            ReminderStatus.paused(until: morning.addingTimeInterval(hours * 3600))
                .text(now: morning, calendar: calendar, locale: Locale(identifier: "en_GB"))
        }
        XCTAssertEqual(paused(hours: 1), "Paused until 09:00")
        XCTAssertEqual(paused(hours: 16), "Paused until tomorrow")
        XCTAssertEqual(
            ReminderStatus.quiet(until: morning.addingTimeInterval(23 * 3600))
                .text(now: morning, calendar: calendar, locale: Locale(identifier: "en_GB")),
            "Quiet until tomorrow at 07:00"
        )
        XCTAssertEqual(ReminderStatus.waiting(.camera).text(now: now), "Waiting: camera in use")
    }
}
