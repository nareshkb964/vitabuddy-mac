import XCTest

@testable import VitaBuddyCore

final class ReminderSchedulerTests: XCTestCase {
    private let start = Date(timeIntervalSince1970: 1_000_000)
    private let water = ReminderScheduler.Item(id: UUID(), schedule: Schedule(), interval: 60)
    private let stretch = ReminderScheduler.Item(id: UUID(), schedule: Schedule(), interval: 100)
    private var scheduler = ReminderScheduler(gap: 5)

    override func setUp() {
        scheduler.update([water, stretch], now: start)
    }

    private func item(_ id: UUID, _ interval: TimeInterval) -> ReminderScheduler.Item {
        .init(id: id, schedule: Schedule(), interval: interval)
    }

    private func after(_ seconds: TimeInterval) -> Date { start.addingTimeInterval(seconds) }

    // MARK: - One reminder

    func testDueOnlyOnceIntervalHasPassed() {
        XCTAssertNil(scheduler.due(now: after(59)))
        XCTAssertEqual(scheduler.due(now: after(60)), water.id)
        XCTAssertEqual(scheduler.wakeDate, after(60))
    }

    func testVisitedReminderRestartsWhenTheVisitEnds() {
        scheduler.update([water], now: start)
        scheduler.visitStarted(water.id)
        XCTAssertNil(scheduler.wakeDate)
        XCTAssertNil(scheduler.due(now: after(5000)))
        scheduler.visitEnded(now: after(70))
        XCTAssertEqual(scheduler.wakeDate, after(130))
    }

    // MARK: - Taking turns

    func testReminderDueDuringAVisitWaitsForTheEndAndTheGap() {
        scheduler.visitStarted(water.id)
        XCTAssertNil(scheduler.due(now: after(110)))
        scheduler.visitEnded(now: after(120))
        XCTAssertNil(scheduler.due(now: after(124)))
        XCTAssertEqual(scheduler.wakeDate, after(125))
        XCTAssertEqual(scheduler.due(now: after(125)), stretch.id)
    }

    func testLongestWaitingGoesFirst() {
        // Both came due while the Mac slept.
        XCTAssertEqual(scheduler.due(now: after(5000)), water.id)
        scheduler.visitStarted(water.id)
        scheduler.visitEnded(now: after(5010))
        XCTAssertEqual(scheduler.due(now: after(5015)), stretch.id)
        scheduler.visitStarted(stretch.id)
        scheduler.visitEnded(now: after(5025))
        XCTAssertNil(scheduler.due(now: after(5030)))
    }

    func testTiesFollowListOrder() {
        let twin = item(UUID(), 60)
        scheduler = ReminderScheduler()
        scheduler.update([twin, water], now: start)
        XCTAssertEqual(scheduler.due(now: after(60)), twin.id)
    }

    // MARK: - Pausing

    func testPauseStopsAllAndResumeStartsFullIntervals() {
        scheduler.pause()
        XCTAssertNil(scheduler.due(now: after(5000)))
        scheduler.resume(now: after(5000))
        XCTAssertEqual(scheduler.next, .init(id: water.id, date: after(5060)))
    }

    func testResumeWhenNotPausedKeepsCountdown() {
        scheduler.resume(now: after(30))
        XCTAssertEqual(scheduler.wakeDate, after(60))
    }

    func testStaysPausedAfterManualVisitAndEdits() {
        scheduler.pause()
        scheduler.visitStarted(water.id)
        scheduler.visitEnded(now: after(10))
        scheduler.update([water, item(stretch.id, 20)], now: after(11))
        XCTAssertNil(scheduler.wakeDate)
    }

    func testPauseAndResumeDuringVisitDoesNotRestartTheVisitedOne() {
        scheduler.visitStarted(water.id)
        scheduler.pause()
        scheduler.resume(now: after(10))
        XCTAssertEqual(scheduler.next, .init(id: stretch.id, date: after(110)))
        scheduler.visitEnded(now: after(20))
        XCTAssertEqual(scheduler.next, .init(id: water.id, date: after(80)))
    }

    // MARK: - Editing

    func testNewIntervalRestartsOnlyThatReminder() {
        scheduler.update([item(water.id, 300), stretch], now: after(30))
        XCTAssertEqual(scheduler.next, .init(id: stretch.id, date: after(100)))
        scheduler.update([item(water.id, 300)], now: after(40))
        XCTAssertEqual(scheduler.next, .init(id: water.id, date: after(330)))
    }

    func testRemovedReminderNeverComesAndReturnsWithAFullInterval() {
        scheduler.update([stretch], now: after(10))
        XCTAssertEqual(scheduler.due(now: after(5000)), stretch.id)
        scheduler.update([stretch, water], now: after(20))
        XCTAssertEqual(scheduler.next, .init(id: water.id, date: after(80)))
    }

    func testReminderRemovedDuringItsVisitDoesNotComeBack() {
        scheduler.visitStarted(water.id)
        scheduler.update([], now: after(5))
        scheduler.visitEnded(now: after(10))
        XCTAssertNil(scheduler.next)
    }

    func testNewIntervalDuringItsVisitCountsFromTheEnd() {
        scheduler.visitStarted(water.id)
        scheduler.update([item(water.id, 30)], now: after(5))
        XCTAssertNil(scheduler.next)
        scheduler.visitEnded(now: after(10))
        XCTAssertEqual(scheduler.wakeDate, after(40))
    }

    // MARK: - Later

    func testLaterComesBackSoonerThanTheInterval() {
        scheduler.update([item(water.id, 3600)], now: start)
        scheduler.visitStarted(water.id)
        scheduler.visitEnded(now: after(10), snooze: 600)
        XCTAssertEqual(scheduler.wakeDate, after(610))
        XCTAssertEqual(scheduler.due(now: after(610)), water.id)
        scheduler.visitStarted(water.id)
        scheduler.visitEnded(now: after(620))
        XCTAssertEqual(scheduler.wakeDate, after(4220))
    }

    func testLaterIsForgottenWhilePausedOrTurnedOff() {
        scheduler.pause()
        scheduler.visitStarted(water.id)
        scheduler.visitEnded(now: after(10), snooze: 600)
        XCTAssertNil(scheduler.next)
        scheduler.resume(now: after(20))
        scheduler.update([], now: after(20))
        scheduler.visitStarted(water.id)
        scheduler.visitEnded(now: after(30), snooze: 600)
        XCTAssertNil(scheduler.next)
    }

    // MARK: - Rest after the goal

    func testRestingReminderComesBackAfterTheRest() {
        var resting = water
        resting.restsUntil = after(1000)
        scheduler.visitStarted(water.id)
        scheduler.update([resting], now: after(5))
        scheduler.visitEnded(now: after(10))
        XCTAssertEqual(scheduler.next, .init(id: water.id, date: after(1060)))
        // Once the rest is over, dropping it does not restart the countdown.
        scheduler.update([water], now: after(1030))
        XCTAssertEqual(scheduler.next, .init(id: water.id, date: after(1060)))
    }

    // MARK: - Waking up late

    func testStaleReminderMovesToItsNextTime() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(identifier: "UTC"))
        let midnight = calendar.startOfDay(for: start)
        var schedule = Schedule(mode: .times)
        schedule.times = [600]
        scheduler = ReminderScheduler(calendar: calendar)
        scheduler.update([.init(id: water.id, schedule: schedule)], now: midnight)
        let nextDay = midnight.addingTimeInterval(86_400 + 3600)
        XCTAssertNil(scheduler.due(now: nextDay))
        XCTAssertEqual(scheduler.wakeDate, midnight.addingTimeInterval(86_400 + 36_000))
        // Late on the same day still counts.
        XCTAssertEqual(scheduler.due(now: midnight.addingTimeInterval(86_400 + 50_000)), water.id)
    }

    // MARK: - Timed pause

    func testTimedPauseEndsByItselfWithFullIntervals() {
        scheduler.pause(Pause(until: after(600)))
        XCTAssertEqual(scheduler.wakeDate, after(600))
        XCTAssertNil(scheduler.due(now: after(599)))
        XCTAssertTrue(scheduler.isPaused)
        XCTAssertNil(scheduler.due(now: after(600)))
        XCTAssertFalse(scheduler.isPaused)
        XCTAssertEqual(scheduler.next, .init(id: water.id, date: after(660)))
    }

    // MARK: - Cut short by a call

    func testInterruptedReminderIsStillDue() {
        scheduler.visitStarted(water.id)
        scheduler.visitInterrupted(now: after(70))
        XCTAssertEqual(scheduler.next, .init(id: water.id, date: after(70)))
        XCTAssertEqual(scheduler.due(now: after(75)), water.id)
    }

    // MARK: - Quiet hours

    func testQuietHoursSkipRemindersAndThenStartAfresh() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(identifier: "UTC"))
        let midnight = calendar.startOfDay(for: start)
        func at(_ hour: Double) -> Date { midnight.addingTimeInterval(hour * 3600) }
        let night = DayWindow(days: Schedule.everyDay, start: 22 * 60, end: 7 * 60)
        var times = Schedule(mode: .times)
        times.times = [6 * 60, 23 * 60]
        let hourly = ReminderScheduler.Item(id: water.id, schedule: Schedule(), quiet: night)
        let medicine = ReminderScheduler.Item(id: stretch.id, schedule: times)

        scheduler = ReminderScheduler(calendar: calendar)
        scheduler.update([hourly, medicine], now: at(21.5))
        // Only the one without quiet hours comes at night.
        XCTAssertEqual(scheduler.next, .init(id: medicine.id, date: at(23)))
        scheduler.update([hourly], now: at(21.5))
        XCTAssertEqual(scheduler.wakeDate, at(32))

        // Set times that always fall in quiet hours never come.
        scheduler.update([.init(id: stretch.id, schedule: times, quiet: night)], now: at(12))
        XCTAssertNil(scheduler.next)

        // One held up by a call until quiet hours is skipped too, and so is "later".
        scheduler.update([hourly], now: at(20))
        XCTAssertNil(scheduler.due(now: at(22.5)))
        XCTAssertEqual(scheduler.wakeDate, at(32))
        scheduler.visitStarted(water.id)
        scheduler.visitEnded(now: at(21.9), snooze: 600)
        XCTAssertEqual(scheduler.wakeDate, at(32))
    }
}
