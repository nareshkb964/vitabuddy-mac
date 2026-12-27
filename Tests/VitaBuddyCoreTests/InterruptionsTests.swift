import XCTest

@testable import VitaBuddyCore

final class InterruptionsTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_000_000)

    func testPauseChoices() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(identifier: "UTC"))
        func until(_ choice: PauseChoice) -> Date? { choice.pause(now: now, calendar: calendar).until }
        XCTAssertEqual(until(.halfHour), now + 1800)
        XCTAssertEqual(until(.hour), now + 3600)
        XCTAssertEqual(until(.twoHours), now + 7200)
        XCTAssertEqual(until(.tomorrow), calendar.startOfDay(for: now + 86_400))
        XCTAssertNil(until(.untilResumed))
    }
}
