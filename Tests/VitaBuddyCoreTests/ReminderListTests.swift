import XCTest

@testable import VitaBuddyCore

final class ReminderListTests: XCTestCase {
    private let water = Reminder.water()
    private let stretch = Reminder(name: "Stretch", question: "Stretch?")
    private lazy var list = [water, stretch]

    func testAddedReminderGoesLastAndIsOn() {
        let id = list.add(.blank)
        XCTAssertEqual(list.last?.id, id)
        XCTAssertEqual(list.last?.isEnabled, true)
        XCTAssertEqual(list.count, 3)
    }

    func testDuplicateSitsAfterTheOriginalWithItsOwnID() throws {
        let id = try XCTUnwrap(list.duplicate(water.id))
        XCTAssertEqual(list.map(\.name), ["Water", "Water Copy", "Stretch"])
        XCTAssertNotEqual(id, water.id)
        XCTAssertEqual(list[id]?.question, water.question)
    }

    func testDuplicateKeepsLongNamesWithinTheLimit() throws {
        list[water.id]?.name = String(repeating: "a", count: Reminder.Limit.name)
        let id = try XCTUnwrap(list.duplicate(water.id))
        XCTAssertEqual(list[id]?.name.count, Reminder.Limit.name)
        XCTAssertEqual(list[id]?.name.hasSuffix(" Copy"), true)
    }

    func testDeleteReturnsTheNeighbourToSelect() {
        let id = list.add(.blank)
        XCTAssertEqual(list.delete(water.id), stretch.id)
        XCTAssertEqual(list.delete(id), stretch.id)
        XCTAssertNil(list.delete(stretch.id))
        XCTAssertTrue(list.isEmpty)
    }

    func testEditingAnUnknownReminderDoesNothing() {
        let before = list
        list[UUID()] = stretch
        list[UUID()]?.name = "Ghost"
        XCTAssertNil(list.duplicate(UUID()))
        XCTAssertNil(list.delete(UUID()))
        XCTAssertEqual(list, before)
    }
}
