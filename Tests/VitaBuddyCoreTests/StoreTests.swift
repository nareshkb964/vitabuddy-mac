import XCTest

@testable import VitaBuddyCore

final class StoreTests: XCTestCase {
    private let suite = "VitaBuddyTests.\(UUID().uuidString)"
    private lazy var defaults = UserDefaults(suiteName: suite)!
    private lazy var store = Store(defaults: defaults)

    override func tearDown() {
        defaults.removePersistentDomain(forName: suite)
    }

    func testStartsWithWaterEveryHour() {
        XCTAssertEqual(store.loadReminders().map(\.name), ["Water"])
        XCTAssertEqual(store.loadReminders().map(\.schedule.intervalMinutes), [60])
    }

    func testRemembersRemindersInOrder() throws {
        let reminders = [
            Reminder(
                name: "Stretch",
                isEnabled: false,
                question: "Stretch?",
                schedule: Schedule(intervalMinutes: 25)
            ),
            Reminder(name: "Eyes", question: "Rest", responseMode: .single, yesLabel: "Done"),
        ]
        try store.save(reminders)
        XCTAssertEqual(Store(defaults: defaults).loadReminders(), reminders)
    }

    func testEmptyListStaysEmpty() throws {
        try store.save([])
        XCTAssertEqual(store.loadReminders(), [])
    }

    func testKeepsTheIntervalChosenInVersion01() {
        defaults.set(30, forKey: Store.oldIntervalKey)
        XCTAssertEqual(store.loadReminders().map(\.schedule.intervalMinutes), [30])
    }

    func testUnreadableDataIsKeptAside() {
        let broken = Data("not json".utf8)
        defaults.set(broken, forKey: Store.remindersKey)
        XCTAssertEqual(store.loadReminders().map(\.name), ["Water"])
        XCTAssertEqual(defaults.data(forKey: Store.unreadableKey(Store.remindersKey)), broken)
    }

    func testSettingsSavedBeforeSpeedExistedKeepTheirValues() throws {
        let old = try JSONDecoder().decode(AppSettings.self, from: Data(#"{"character": "uncle"}"#.utf8))
        XCTAssertEqual(old.character, .uncle)
        XCTAssertEqual(old.speed, .natural)
        XCTAssertEqual(old.screen, .active)
    }

    /// Mochi and Sprout left in version 0.7.
    func testCharacterThatIsGoneBecomesTheDefault() throws {
        let settings = Data(#"{"character": "mochi", "speed": "quick"}"#.utf8)
        let old = try JSONDecoder().decode(AppSettings.self, from: settings)
        XCTAssertEqual(old.character, .drip)
        XCTAssertEqual(old.speed, .quick)

        let reminder = Data(#"{"name": "Tea", "question": "Tea?", "character": "sprout"}"#.utf8)
        let tea = try JSONDecoder().decode(Reminder.self, from: reminder)
        XCTAssertNil(tea.character)
        XCTAssertEqual(tea.name, "Tea")
    }

    func testRemembersSettingsAndLog() throws {
        XCTAssertEqual(store.loadSettings(), AppSettings())
        var settings = AppSettings()
        settings.character = .momo
        settings.enterFrom = .random
        settings.isAnimated = false
        settings.speed = .relaxed
        settings.screen = .display(Display(id: "A", name: "Desk"))
        try store.save(settings)
        XCTAssertEqual(store.loadSettings(), settings)

        var log = DailyLog()
        let id = UUID()
        log.add(id, now: .now, calendar: .current)
        try store.save(log)
        XCTAssertEqual(store.loadLog().count(for: id, now: .now, calendar: .current), 1)
    }

    func testRemembersThePause() throws {
        XCTAssertNil(store.loadPause())
        try store.save(Pause())
        XCTAssertEqual(store.loadPause(), Pause())
        try store.save(Pause(until: Date(timeIntervalSince1970: 5)))
        XCTAssertEqual(store.loadPause(), Pause(until: Date(timeIntervalSince1970: 5)))
        try store.save(Pause?.none)
        XCTAssertNil(store.loadPause())
    }

    func testRemembersQuietHours() throws {
        var settings = AppSettings()
        settings.quietHours.isOn = true
        settings.quietHours.window.start = 60
        settings.waitsForCamera = false
        try store.save(settings)
        XCTAssertEqual(store.loadSettings(), settings)
        var reminder = Reminder.water()
        reminder.ignoresQuietHours = true
        try store.save([reminder])
        XCTAssertEqual(store.loadReminders(), [reminder])
    }
}
