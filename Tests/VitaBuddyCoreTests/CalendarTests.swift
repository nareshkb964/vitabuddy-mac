import XCTest

@testable import VitaBuddyCore

final class MeetingLinkTests: XCTestCase {
    private func link(_ texts: String?...) -> String? { MeetingLink.find(in: texts)?.absoluteString }

    func testFindsEachService() {
        for url in [
            "https://zoom.us/j/123456?pwd=abc", "https://acme.zoom.us/j/99",
            "https://meet.google.com/abc-defg-hij",
            "https://teams.microsoft.com/l/meetup-join/19%3ameeting/0", "https://teams.live.com/meet/9",
            "https://acme.webex.com/meet/sam",
        ] {
            XCTAssertEqual(link(nil, "Room 4", "Hello,\nJoin here: <\(url)>\nBye"), url)
        }
    }

    func testPrefersTheFirstPlaceAndSkipsOtherPages() {
        XCTAssertEqual(link("https://zoom.us/j/1", "https://zoom.us/j/2"), "https://zoom.us/j/1")
        XCTAssertEqual(link("https://support.zoom.us/hc/help https://zoom.us/j/2"), "https://zoom.us/j/2")
        XCTAssertNil(link("https://meet.google.com/", "https://example.com/j/1", "Lunch", nil))
    }

    func testIgnoresLookalikesAndInsecureLinks() {
        XCTAssertNil(link("https://zoom.us.evil.com/j/1", "https://notzoom.us/j/1", "http://zoom.us/j/1"))
        XCTAssertNil(link("https://zoom.us@evil.com/j/1"))
    }
}

final class CalendarSettingsTests: XCTestCase {
    func testSettingsSavedBeforeAFieldExistedKeepTheirValues() throws {
        let data = Data(#"{"isOn": true, "roles": {"a": "off", "b": "events"}}"#.utf8)
        let settings = try JSONDecoder().decode(CalendarSettings.self, from: data)
        XCTAssertTrue(settings.isOn)
        let info = CalendarInfo(id: "a", title: "A", account: "", suggestedRole: .events)
        XCTAssertEqual(settings.role(of: info), .off)
    }
}
