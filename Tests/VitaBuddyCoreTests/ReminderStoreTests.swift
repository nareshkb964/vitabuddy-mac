import XCTest

@testable import VitaBuddyCore

final class ReminderStoreTests: XCTestCase {
    private let suite = "VitaBuddyTests.\(UUID().uuidString)"
    private lazy var defaults = UserDefaults(suiteName: suite)!
    private lazy var store = ReminderStore(defaults: defaults)

    override func tearDown() {
        defaults.removePersistentDomain(forName: suite)
    }

    func testStartsWithWaterEveryHour() {
        XCTAssertEqual(store.load().map(\.name), ["Water"])
        XCTAssertEqual(store.load().map(\.intervalMinutes), [60])
    }

    func testRemembersRemindersInOrder() throws {
        let reminders = [
            Reminder(name: "Stretch", isEnabled: false, question: "Stretch?", intervalMinutes: 25),
            Reminder(name: "Eyes", question: "Rest", responseMode: .single, yesLabel: "Done"),
        ]
        try store.save(reminders)
        XCTAssertEqual(ReminderStore(defaults: defaults).load(), reminders)
    }

    func testEmptyListStaysEmpty() throws {
        try store.save([])
        XCTAssertEqual(store.load(), [])
    }

    func testKeepsTheIntervalChosenInVersion01() {
        defaults.set(30, forKey: ReminderStore.oldIntervalKey)
        XCTAssertEqual(store.load().map(\.intervalMinutes), [30])
    }

    func testUnreadableDataIsKeptAside() {
        let broken = Data("not json".utf8)
        defaults.set(broken, forKey: ReminderStore.key)
        XCTAssertEqual(store.load().map(\.name), ["Water"])
        XCTAssertEqual(defaults.data(forKey: ReminderStore.unreadableKey), broken)
    }
}
