import XCTest

@testable import VitaBuddyCore

final class ScheduleTests: XCTestCase {
    private var calendar = Calendar(identifier: .gregorian)
    private var schedule = Schedule(intervalMinutes: 60)

    override func setUpWithError() throws {
        calendar.timeZone = try XCTUnwrap(TimeZone(identifier: "UTC"))
    }

    /// Day 4 is Monday 4 January 2027.
    private func at(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2027, month: 1, day: day, hour: hour, minute: minute))!
    }

    private func next(_ start: Date) -> Date? { schedule.next(from: start, calendar: calendar) }

    func testPlainIntervalCountsFromNow() {
        XCTAssertEqual(next(at(4, 10)), at(4, 11))
    }

    func testActiveHoursHoldRemindersUntilTheyStart() {
        schedule.hasActiveHours = true
        XCTAssertEqual(next(at(4, 10)), at(4, 11))
        XCTAssertEqual(next(at(4, 19, 59)), at(4, 20, 59))
        XCTAssertEqual(next(at(4, 20)), at(5, 9))
        XCTAssertEqual(next(at(4, 3)), at(4, 9))
    }

    func testActiveHoursPastMidnight() {
        schedule.hasActiveHours = true
        schedule.activeStart = 22 * 60
        schedule.activeEnd = 6 * 60
        schedule.days = [2]
        XCTAssertEqual(next(at(4, 23, 30)), at(5, 0, 30))
        // Tuesday evening is off; the next Monday evening is not.
        XCTAssertEqual(next(at(5, 5, 30)), at(11, 22))
    }

    func testDaysOff() {
        schedule.days = Schedule.weekdays
        XCTAssertEqual(next(at(8, 23, 30)), at(11, 0))
        schedule.days = []
        XCTAssertNil(next(at(4, 10)))
    }

    func testSetTimes() {
        schedule.mode = .times
        schedule.times = [15 * 60, 9 * 60 + 30]
        XCTAssertEqual(next(at(4, 8)), at(4, 9, 30))
        XCTAssertEqual(next(at(4, 10)), at(4, 15))
        XCTAssertEqual(next(at(4, 16)), at(5, 9, 30))
        schedule.days = [2]
        XCTAssertEqual(next(at(4, 16)), at(11, 9, 30))
        schedule.times = []
        XCTAssertNil(next(at(4, 8)))
    }

    func testLateRemindersOnlyComeWhenTheyStillFit() {
        schedule.hasActiveHours = true
        XCTAssertFalse(schedule.allows(at(5, 3), dueAt: at(4, 20), calendar: calendar))
        XCTAssertTrue(schedule.allows(at(5, 10), dueAt: at(4, 20), calendar: calendar))
        schedule.mode = .times
        XCTAssertTrue(schedule.allows(at(4, 14), dueAt: at(4, 9), calendar: calendar))
        XCTAssertFalse(schedule.allows(at(5, 1), dueAt: at(4, 9), calendar: calendar))
    }

    func testIntervalStaysBetweenOneMinuteAndOneDay() {
        schedule.intervalMinutes = 0
        XCTAssertEqual(schedule.intervalMinutes, 1)
        schedule.intervalMinutes = 9999
        XCTAssertEqual(schedule.intervalMinutes, 1440)
    }

    func testSummary() {
        let texts = [1, 25, 60, 90, 120, 100].map { Schedule.text(minutes: $0) }
        XCTAssertEqual(texts, ["1 minute", "25 minutes", "1 hour", "1½ hours", "2 hours", "100 minutes"])
        XCTAssertEqual(schedule.summary, "Every hour")
        XCTAssertEqual(Schedule(intervalMinutes: 25).summary, "Every 25 minutes")
        schedule.mode = .times
        XCTAssertEqual(schedule.summary, "Once a day")
        schedule.times = [540, 900]
        XCTAssertEqual(schedule.summary, "2 times a day")
        schedule.days = []
        XCTAssertEqual(schedule.summary, "No days chosen")
    }
}
