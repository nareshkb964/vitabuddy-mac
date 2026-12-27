import XCTest

@testable import VitaBuddyCore

final class ReminderStatusTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_000_000)

    private func text(in seconds: TimeInterval?, paused: Bool = false) -> String {
        ReminderStatus.text(nextFire: seconds.map(now.addingTimeInterval), isPaused: paused, now: now)
    }

    func testCountsRemainingMinutesRoundedUp() {
        XCTAssertEqual(text(in: 3600), "Next reminder in 60 minutes")
        XCTAssertEqual(text(in: 61), "Next reminder in 2 minutes")
        XCTAssertEqual(text(in: 60), "Next reminder in 1 minute")
        XCTAssertEqual(text(in: -5), "Next reminder in 1 minute")
    }

    func testPausedAndVisiting() {
        XCTAssertEqual(text(in: nil, paused: true), "Reminders paused")
        XCTAssertEqual(text(in: nil), "Your buddy is here")
    }
}
