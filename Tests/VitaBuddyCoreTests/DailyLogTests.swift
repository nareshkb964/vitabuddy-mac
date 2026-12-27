import XCTest

@testable import VitaBuddyCore

final class DailyLogTests: XCTestCase {
    private let calendar = Calendar(identifier: .gregorian)
    private let water = Reminder.water()
    private lazy var morning = calendar.startOfDay(for: Date(timeIntervalSince1970: 1_000_000))
        .addingTimeInterval(9 * 3600)
    private var log = DailyLog()

    private func count(_ now: Date) -> Int { log.count(for: water.id, now: now, calendar: calendar) }

    func testCountsPerReminderAndStartsAgainEachDay() {
        log.add(water.id, now: morning, calendar: calendar)
        log.add(water.id, now: morning.addingTimeInterval(3600), calendar: calendar)
        log.add(UUID(), now: morning, calendar: calendar)
        XCTAssertEqual(count(morning), 2)

        let tomorrow = morning.addingTimeInterval(86_400)
        XCTAssertEqual(count(tomorrow), 0)
        log.add(water.id, now: tomorrow, calendar: calendar)
        XCTAssertEqual(count(tomorrow), 1)
    }

    func testRestsUntilMidnightOnceTheGoalIsReached() {
        var reminder = water
        let midnight = calendar.startOfDay(for: morning.addingTimeInterval(86_400))
        XCTAssertNil(reminder.restsUntil(count: 7, now: morning, calendar: calendar))
        XCTAssertEqual(reminder.restsUntil(count: 8, now: morning, calendar: calendar), midnight)
        reminder.stopsAtGoal = false
        XCTAssertNil(reminder.restsUntil(count: 8, now: morning, calendar: calendar))
        reminder.stopsAtGoal = true
        reminder.dailyGoal = 0
        XCTAssertNil(reminder.restsUntil(count: 8, now: morning, calendar: calendar))
        XCTAssertNil(reminder.progress(count: 8))
        XCTAssertEqual(water.progress(count: 3), "3 of 8")
    }
}
