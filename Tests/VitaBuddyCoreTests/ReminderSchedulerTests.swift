import XCTest

@testable import VitaBuddyCore

final class ReminderSchedulerTests: XCTestCase {
    private let start = Date(timeIntervalSince1970: 1_000_000)
    private lazy var scheduler = ReminderScheduler(interval: 60, now: start)

    private func after(_ seconds: TimeInterval) -> Date { start.addingTimeInterval(seconds) }

    func testDueOnlyOnceIntervalHasPassed() {
        XCTAssertFalse(scheduler.isDue(now: after(59)))
        XCTAssertTrue(scheduler.isDue(now: after(60)))
        XCTAssertTrue(scheduler.isDue(now: after(5000)))
    }

    func testCountdownStopsDuringVisitAndRestartsAfterIt() {
        scheduler.visitStarted()
        XCTAssertNil(scheduler.nextFire)
        XCTAssertFalse(scheduler.isDue(now: after(5000)))
        scheduler.visitEnded(now: after(100))
        XCTAssertEqual(scheduler.nextFire, after(160))
    }

    func testPauseStopsAndResumeStartsFullInterval() {
        scheduler.pause()
        XCTAssertFalse(scheduler.isDue(now: after(5000)))
        scheduler.resume(now: after(5000))
        XCTAssertEqual(scheduler.nextFire, after(5060))
    }

    func testResumeWhenNotPausedKeepsCountdown() {
        scheduler.resume(now: after(30))
        XCTAssertEqual(scheduler.nextFire, after(60))
    }

    func testStaysPausedAfterManualVisit() {
        scheduler.pause()
        scheduler.visitStarted()
        scheduler.visitEnded(now: after(10))
        XCTAssertNil(scheduler.nextFire)
    }

    func testChangesDuringVisitDoNotStartCountdown() {
        scheduler.visitStarted()
        scheduler.setInterval(120, now: after(5))
        scheduler.pause()
        scheduler.resume(now: after(6))
        XCTAssertNil(scheduler.nextFire)
        scheduler.visitEnded(now: after(10))
        XCTAssertEqual(scheduler.nextFire, after(130))
    }

    func testNewIntervalRestartsCountdown() {
        scheduler.setInterval(120, now: after(30))
        XCTAssertEqual(scheduler.nextFire, after(150))
    }
}
