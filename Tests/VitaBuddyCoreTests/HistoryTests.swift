import XCTest

@testable import VitaBuddyCore

final class HistoryTests: XCTestCase {
    private var calendar = Calendar(identifier: .gregorian)
    private let water = UUID()
    private let walk = UUID()

    override func setUpWithError() throws {
        calendar.timeZone = try XCTUnwrap(TimeZone(identifier: "UTC"))
        calendar.firstWeekday = 2
    }

    /// Day 4 is Monday 4 January 2027.
    private func at(_ day: Int, _ hour: Int = 12) -> Date {
        calendar.date(from: DateComponents(year: 2027, month: 1, day: day, hour: hour))!
    }

    private func visit(
        _ day: Int,
        _ outcome: Visit.Outcome,
        goal: Int = 0,
        of reminder: UUID? = nil
    ) -> Visit {
        Visit(reminder: reminder ?? water, name: "Water", date: at(day), outcome: outcome, goal: goal)
    }

    private func streaks(_ visits: [Visit], today: Int) -> History.Streaks {
        History(visits).streaks(now: at(today), calendar: calendar)
    }

    func testCountsAndYesRate() {
        let history = History([visit(4, .yes), visit(4, .no), visit(4, .yes, of: walk), visit(5, .noAnswer)])
        XCTAssertEqual(history.count(.yes), 2)
        XCTAssertEqual(history.yesRate, 0.5)
        XCTAssertEqual(history.filtered(by: walk).yesRate, 1)
        XCTAssertNil(History().yesRate)
    }

    func testStreakSkipsDaysWithoutVisits() {
        // Friday, then Monday.
        XCTAssertEqual(streaks([visit(8, .yes), visit(11, .yes)], today: 11), .init(current: 2, best: 2))
    }

    func testMissedDayEndsTheStreakButTodayDoesNotYet() {
        let visits = [visit(4, .yes), visit(5, .yes), visit(6, .no), visit(7, .yes), visit(8, .no)]
        XCTAssertEqual(streaks(visits, today: 8), .init(current: 1, best: 2))
        XCTAssertEqual(streaks(visits, today: 9), .init(current: 0, best: 2))
    }

    func testStreakNeedsTheGoalOfThatDay() {
        let visits = [visit(4, .yes, goal: 2), visit(4, .yes, goal: 2), visit(5, .yes, goal: 2)]
        XCTAssertEqual(streaks(visits, today: 6), .init(current: 0, best: 1))
    }

    func testStreakOfAllRemindersNeedsEachOne() {
        let visits = [visit(4, .yes), visit(4, .no, of: walk), visit(5, .yes), visit(5, .yes, of: walk)]
        XCTAssertEqual(streaks(visits, today: 5), .init(current: 1, best: 1))
    }

    func testPeriods() {
        let week = HistoryPeriod.week.interval(offset: 0, now: at(6), calendar: calendar)
        XCTAssertEqual(week, DateInterval(start: at(4, 0), end: at(11, 0)))
        let history = History([
            visit(10, .yes), Visit(reminder: water, name: "", date: at(11, 0), outcome: .no),
        ])
        XCTAssertEqual(history.filtered(to: week).visits.map(\.outcome), [.yes])
        let december = HistoryPeriod.month.interval(offset: -1, now: at(6), calendar: calendar)
        XCTAssertEqual(december.end, at(1, 0))
        XCTAssertEqual(HistoryPeriod.day.interval(offset: 1, now: at(6), calendar: calendar).start, at(7, 0))
    }

    func testDeletedRemindersKeepTheirLastName() {
        var renamed = visit(5, .yes, of: walk)
        renamed.name = "Stroll"
        let history = History([visit(4, .yes), visit(4, .yes, of: walk), renamed])
        let reminder = Reminder(id: water, name: "Water", question: "")
        XCTAssertEqual(history.deleted(notIn: [reminder]).map(\.name), ["Stroll"])
    }

    func testBars() {
        let history = History([visit(4, .yes), visit(4, .yes), visit(4, .later), visit(6, .noAnswer)])
        XCTAssertEqual(
            history.bars(per: .day, calendar: calendar),
            [.init(date: at(4, 0), yes: 2, other: 1), .init(date: at(6, 0), yes: 0, other: 1)]
        )
        XCTAssertEqual(history.bars(per: .hour, calendar: calendar).map(\.date), [at(4), at(6)])
    }

    func testCSV() {
        var quoted = visit(4, .noAnswer)
        quoted.name = "Tea, \"green\""
        XCTAssertEqual(
            History([visit(4, .yes), quoted]).csv(calendar: calendar),
            """
            Date,Time,Reminder,Answer
            2027-01-04,12:00,"Water",Yes
            2027-01-04,12:00,"Tea, ""green\""",No answer

            """
        )
    }
}

final class HistoryFileTests: XCTestCase {
    private let folder = FileManager.default.temporaryDirectory.appending(path: "vb-\(UUID().uuidString)")
    private lazy var file = HistoryFile(url: folder.appending(path: "history.jsonl"))
    private let water = UUID()
    private let walk = UUID()

    override func tearDown() {
        try? FileManager.default.removeItem(at: folder)
    }

    private func visit(_ seconds: TimeInterval, _ reminder: UUID) -> Visit {
        Visit(reminder: reminder, name: "Tea\n☕️", date: Date(timeIntervalSince1970: seconds), outcome: .yes)
    }

    func testStartsEmptyAndRemembersVisits() throws {
        XCTAssertEqual(try file.load(), History())
        try file.add(visit(1, water))
        try file.add(visit(2, walk))
        XCTAssertEqual(try HistoryFile(url: file.url).load(), History([visit(1, water), visit(2, walk)]))
    }

    func testALineCutShortLosesOnlyItself() throws {
        try file.add(visit(1, water))
        let handle = try FileHandle(forUpdating: file.url)
        try handle.seekToEnd()
        try handle.write(contentsOf: Data(#"{"reminder":"#.utf8))
        try handle.close()
        try file.add(visit(2, water))
        XCTAssertEqual(try file.load(), History([visit(1, water), visit(2, water)]))
        // It stays in the file even when something else is deleted.
        try file.delete(water)
        XCTAssertEqual(try String(contentsOf: file.url, encoding: .utf8), "{\"reminder\":\n")
    }

    func testDeletesOneReminderOrAll() throws {
        try file.delete(nil)
        try file.add(visit(1, water))
        try file.add(visit(2, walk))
        try file.delete(water)
        XCTAssertEqual(try file.load(), History([visit(2, walk)]))
        try file.delete(nil)
        XCTAssertEqual(try file.load(), History())
    }
}
