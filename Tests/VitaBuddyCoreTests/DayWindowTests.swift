import XCTest

@testable import VitaBuddyCore

final class DayWindowTests: XCTestCase {
    private var calendar = Calendar(identifier: .gregorian)
    private var night = DayWindow(days: Schedule.everyDay, start: 22 * 60, end: 7 * 60)

    override func setUpWithError() throws {
        calendar.timeZone = try XCTUnwrap(TimeZone(identifier: "UTC"))
    }

    /// Day 4 is Monday 4 January 2027.
    private func at(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2027, month: 1, day: day, hour: hour, minute: minute))!
    }

    func testEndsTheNextMorning() {
        XCTAssertFalse(night.contains(at(4, 21, 59), calendar: calendar))
        XCTAssertTrue(night.contains(at(4, 22), calendar: calendar))
        XCTAssertFalse(night.contains(at(5, 7), calendar: calendar))
        XCTAssertEqual(night.end(after: at(4, 23), calendar: calendar), at(5, 7))
        XCTAssertEqual(night.end(after: at(5, 3), calendar: calendar), at(5, 7))
        XCTAssertEqual(night.end(after: at(4, 12), calendar: calendar), at(4, 12))
    }

    func testWholeDaysRunIntoEachOther() {
        night = DayWindow(days: Schedule.weekend, start: 0, end: 0)
        XCTAssertEqual(night.end(after: at(9, 15), calendar: calendar), at(11, 0))
        night.days = Schedule.everyDay
        XCTAssertNil(night.end(after: at(9, 15), calendar: calendar))
    }
}
