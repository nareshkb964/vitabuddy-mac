import XCTest

@testable import VitaBuddyCore

final class ReminderStatusTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_000_000)

    private func text(in seconds: TimeInterval) -> String {
        ReminderStatus.next(name: "Water", date: now.addingTimeInterval(seconds)).text(now: now)
    }

    func testCountsRemainingMinutesRoundedUp() {
        XCTAssertEqual(text(in: 3600), "Water in 60 minutes")
        XCTAssertEqual(text(in: 61), "Water in 2 minutes")
        XCTAssertEqual(text(in: 60), "Water in 1 minute")
        XCTAssertEqual(text(in: -5), "Water in 1 minute")
    }

    func testOtherStates() {
        XCTAssertEqual(ReminderStatus.paused.text(now: now), "Reminders paused")
        XCTAssertEqual(ReminderStatus.visiting.text(now: now), "Your buddy is here")
        XCTAssertEqual(ReminderStatus.nothingOn.text(now: now), "No reminders are on")
    }
}
