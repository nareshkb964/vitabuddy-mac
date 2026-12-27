import XCTest

@testable import VitaBuddyCore

final class SettingsStoreTests: XCTestCase {
    private let suite = "VitaBuddyTests.SettingsStore"
    private lazy var defaults = UserDefaults(suiteName: suite)!

    override func tearDown() {
        defaults.removePersistentDomain(forName: suite)
    }

    func testDefaultsToOneHour() {
        XCTAssertEqual(SettingsStore(defaults: defaults).intervalMinutes, 60)
    }

    func testRemembersChoice() {
        SettingsStore(defaults: defaults).intervalMinutes = 30
        XCTAssertEqual(SettingsStore(defaults: defaults).intervalMinutes, 30)
    }

    func testIgnoresValueThatIsNotOnTheMenu() {
        defaults.set(-5, forKey: SettingsStore.intervalKey)
        XCTAssertEqual(SettingsStore(defaults: defaults).intervalMinutes, 60)
    }
}
