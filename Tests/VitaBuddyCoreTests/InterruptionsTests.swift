import XCTest

@testable import VitaBuddyCore

final class InterruptionsTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_000_000)

    func testGateStaysOpenWithoutAHold() {
        var gate = HoldGate(grace: 30)
        XCTAssertTrue(gate.opens(isHeld: false, now: now))
    }

    func testGateOpensAWhileAfterTheCall() {
        var gate = HoldGate(grace: 30)
        XCTAssertFalse(gate.opens(isHeld: true, now: now))
        XCTAssertFalse(gate.opens(isHeld: false, now: now + 5))
        // The next call starts before the wait is over.
        XCTAssertFalse(gate.opens(isHeld: true, now: now + 20))
        XCTAssertFalse(gate.opens(isHeld: false, now: now + 40))
        XCTAssertFalse(gate.opens(isHeld: false, now: now + 69))
        XCTAssertTrue(gate.opens(isHeld: false, now: now + 70))
        XCTAssertTrue(gate.opens(isHeld: false, now: now + 71))
    }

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

    func testEachSwitchControlsItsOwnHold() {
        var settings = AppSettings()
        XCTAssertEqual(Hold.allCases.filter(settings.waits), [.camera, .microphone, .locked, .away])
        settings.waitsForMicrophone = false
        XCTAssertEqual(Hold.allCases.filter(settings.waits), [.camera, .locked, .away])
        settings.calendar.isOn = true
        XCTAssertTrue(settings.waits(for: .meeting))
        settings.calendar.waitsDuringMeetings = false
        settings.waitsWhenAway = false
        XCTAssertEqual(Hold.allCases.filter(settings.waits), [.camera])
    }
}
