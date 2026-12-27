import XCTest

@testable import VitaBuddyCore

final class AppleTaskTests: XCTestCase {
    private var calendar = Calendar(identifier: .gregorian)
    private var settings = TaskSettings()
    private lazy var agenda = TaskAgenda(calendar: calendar)

    override func setUpWithError() throws {
        calendar.timeZone = try XCTUnwrap(TimeZone(identifier: "UTC"))
    }

    private func at(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2027, month: 1, day: day, hour: hour, minute: minute))!
    }

    private func task(_ title: String, _ due: Date, hasTime: Bool = true, list: String = "home") -> AppleTask
    {
        AppleTask(id: title, listID: list, listTitle: "Home", title: title, due: due, hasTime: hasTime)
    }

    private func update(_ tasks: [AppleTask], now: Date) {
        agenda.update(tasks: tasks, settings: settings, now: now)
    }

    private func titles(_ now: Date) -> [String] { agenda.due(now: now).map(\.title) }

    func testComesOnceAtItsTime() {
        let call = task("Call", at(4, 15))
        update([call], now: at(4, 10))
        XCTAssertEqual(agenda.wakeDate(now: at(4, 10)), at(4, 15))
        XCTAssertEqual(titles(at(4, 14, 59)), [])
        XCTAssertEqual(titles(at(4, 15)), ["Call"])
        agenda.markSeen([call], now: at(4, 15))
        XCTAssertEqual(titles(at(4, 15, 1)), [])
        // Also after a restart.
        agenda = TaskAgenda(calendar: calendar, seen: agenda.seen)
        update([call], now: at(4, 16))
        XCTAssertEqual(titles(at(4, 16)), [])
    }

    func testWithoutATimeComesAtTheChosenOne() {
        settings.dayTime = 8 * 60
        update([task("Bins", at(5, 0), hasTime: false)], now: at(4, 12))
        XCTAssertEqual(agenda.wakeDate(now: at(4, 12)), at(5, 8))
        XCTAssertEqual(titles(at(5, 8)), ["Bins"])
    }

    func testOverdueComesOnceEachMorning() {
        let call = task("Call", at(4, 15))
        update([call], now: at(4, 15))
        agenda.markSeen([call], now: at(4, 15))
        // Planned a day ahead, in case nothing reloads overnight.
        XCTAssertEqual(agenda.wakeDate(now: at(4, 16)), at(5, 9))
        update([call], now: at(5, 10))
        XCTAssertEqual(titles(at(5, 10)), ["Call"])
        agenda.markSeen([call], now: at(5, 10))
        update([call], now: at(5, 11))
        XCTAssertEqual(titles(at(5, 11)), [])
        XCTAssertEqual(agenda.wakeDate(now: at(5, 11)), at(6, 9))

        settings.tellsOverdue = false
        update([call], now: at(6, 10))
        XCTAssertNil(agenda.wakeDate(now: at(6, 10)))
    }

    func testRepeatingTaskComesAgainWithItsNewDate() {
        let first = task("Vitamins", at(4, 9))
        update([first], now: at(4, 9))
        agenda.markSeen([first], now: at(4, 9))
        update([task("Vitamins", at(5, 9))], now: at(4, 10))
        XCTAssertEqual(agenda.wakeDate(now: at(4, 10)), at(5, 9))
        XCTAssertFalse(agenda.contains(first))
    }

    func testUpToThreeComeOneByOneAndMoreTogether() {
        let tasks = (1...4).map { task("\($0)", at(4, 9, $0)) }
        update(Array(tasks.prefix(3)), now: at(4, 12))
        XCTAssertEqual(titles(at(4, 12)), ["1"])
        update(tasks, now: at(4, 12))
        XCTAssertEqual(titles(at(4, 12)), ["1", "2", "3", "4"])
        agenda.markSeen(tasks, now: at(4, 12))
        XCTAssertEqual(titles(at(4, 12)), [])
    }

    func testLaterComesAgainUnlessDone() {
        let call = task("Call", at(4, 15))
        update([call], now: at(4, 15))
        agenda.markSeen([call], now: at(4, 15))
        agenda.postpone([call], until: at(4, 15, 10))
        update([call], now: at(4, 15, 1))
        XCTAssertEqual(agenda.wakeDate(now: at(4, 15, 1)), at(4, 15, 10))
        XCTAssertEqual(titles(at(4, 15, 10)), ["Call"])
        update([], now: at(4, 15, 5))
        XCTAssertEqual(titles(at(4, 15, 10)), [])
    }

    func testDueJustBeforeMidnightStillComes() {
        update([task("Late", at(4, 23, 59))], now: at(4, 20))
        XCTAssertEqual(titles(at(5, 0, 10)), ["Late"])
    }

    func testHiddenListsAndCountForToday() {
        settings.hiddenLists = ["shop"]
        update(
            [
                task("Call", at(4, 8)), task("Bins", at(4, 0), hasTime: false),
                task("Milk", at(4, 18), list: "shop"), task("Old", at(3, 8)), task("Next", at(5, 8)),
            ],
            now: at(4, 12)
        )
        XCTAssertEqual(agenda.countToday(now: at(4, 12)), 2)
        XCTAssertFalse(titles(at(4, 19)).contains("Milk"))
    }

    // MARK: - Texts

    private func reminder(_ tasks: [AppleTask]) -> Reminder {
        TaskMessage.reminder(
            for: tasks,
            now: at(4, 16),
            calendar: calendar,
            locale: Locale(identifier: "en_GB")
        )
    }

    func testMessageOfOneTask() {
        let call = reminder([task("Call", at(4, 15))])
        XCTAssertEqual(call.question, "Call")
        XCTAssertEqual(call.detail, "Due at 15:00 · Home")
        XCTAssertEqual(call.label(for: .yes), "Done")
        XCTAssertEqual(call.label(for: .no), "Not Yet")
        XCTAssertEqual(reminder([task("Bins", at(4, 0), hasTime: false)]).detail, "Due today · Home")
        XCTAssertEqual(reminder([task("Old", at(2, 8))]).detail, "Overdue since 2 January · Home")
        XCTAssertEqual(reminder([task(" ", at(4, 15))]).question, "Untitled reminder")
        XCTAssertEqual(reminder([task(String(repeating: "a", count: 90), at(4, 15))]).question.count, 60)
    }

    func testReadOnlyTaskHasNoDoneButton() {
        var call = task("Call", at(4, 15))
        call.canComplete = false
        XCTAssertEqual(reminder([call]).answers, [.yes])
        XCTAssertEqual(reminder([call]).label(for: .yes), "OK")
    }

    func testMessageOfManyTasks() {
        let many = reminder((1...5).map { task("Task \($0)", at(4, 15)) })
        XCTAssertEqual(many.question, "5 reminders are waiting")
        XCTAssertEqual(many.detail, "Task 1, Task 2, Task 3, Task 4, Task 5")
        XCTAssertEqual(many.label(for: .yes), "Show")
    }

    func testSpokenTitleIsPrivate() {
        let call = [task("Call", at(4, 15))]
        XCTAssertEqual(TaskMessage.spoken(for: call, saysTitles: false), "You have a reminder")
        XCTAssertEqual(TaskMessage.spoken(for: call, saysTitles: true), "Reminder: Call")
    }
}
