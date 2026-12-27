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

final class AgendaTests: XCTestCase {
    private var calendar = Calendar(identifier: .gregorian)
    private var settings = CalendarSettings()
    private lazy var agenda = Agenda(calendar: calendar)
    private let roles: [String: CalendarRole] = [
        "work": .events, "home": .events, "days": .holidays, "people": .birthdays, "spam": .off,
    ]

    override func setUpWithError() throws {
        calendar.timeZone = try XCTUnwrap(TimeZone(identifier: "UTC"))
    }

    /// Day 4 is Monday 4 January 2027.
    private func at(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2027, month: 1, day: day, hour: hour, minute: minute))!
    }

    private func meeting(
        _ title: String = "Review",
        _ start: Date? = nil,
        in calendarID: String = "work"
    ) -> CalendarEvent {
        let start = start ?? at(4, 15)
        return CalendarEvent(
            id: "\(title)\(calendarID)\(start)",
            calendarID: calendarID,
            title: title,
            start: start,
            end: start.addingTimeInterval(1800)
        )
    }

    private func day(_ title: String, _ day: Int, in calendarID: String) -> CalendarEvent {
        CalendarEvent(
            id: title,
            calendarID: calendarID,
            title: title,
            start: at(day, 0),
            end: at(day + 1, 0).addingTimeInterval(-1),
            isAllDay: true
        )
    }

    private func update(_ events: [CalendarEvent], now: Date) {
        agenda.update(events: events, roles: roles, settings: settings, now: now)
    }

    private func texts(_ now: Date) -> [String] {
        agenda.due(now: now).map {
            $0.reminder(now: now, calendar: calendar, locale: Locale(identifier: "en_GB")).question
        }
    }

    // MARK: - Meetings

    func testMeetingComesOnceFiveMinutesBefore() throws {
        update([meeting()], now: at(4, 9))
        XCTAssertEqual(agenda.wakeDate(now: at(4, 9)), at(4, 14, 55))
        XCTAssertEqual(texts(at(4, 14, 54)), [])
        XCTAssertEqual(texts(at(4, 14, 55)), ["Review in 5 minutes"])
        agenda.markSeen(try XCTUnwrap(agenda.due(now: at(4, 14, 55)).first), now: at(4, 14, 55))
        XCTAssertNil(agenda.wakeDate(now: at(4, 14, 55)))
        // Also after quitting and opening the app again.
        agenda = Agenda(calendar: calendar, seen: agenda.seen)
        update([meeting()], now: at(4, 14, 56))
        XCTAssertEqual(texts(at(4, 14, 56)), [])
        // A moved meeting is a new one.
        update([meeting("Review", at(4, 16))], now: at(4, 14, 56))
        XCTAssertEqual(agenda.wakeDate(now: at(4, 14, 56)), at(4, 15, 55))
    }

    func testTwoRemindersAndOneForBothWhenLate() throws {
        settings.firstLead = 15
        settings.hasSecondLead = true
        update([meeting()], now: at(4, 9))
        XCTAssertEqual(agenda.wakeDate(now: at(4, 9)), at(4, 14, 45))
        agenda.markSeen(try XCTUnwrap(agenda.due(now: at(4, 14, 45)).first), now: at(4, 14, 45))
        XCTAssertEqual(agenda.wakeDate(now: at(4, 14, 46)), at(4, 14, 59))

        // The Mac wakes just before the start.
        agenda = Agenda(calendar: calendar)
        update([meeting()], now: at(4, 14, 59))
        agenda.markSeen(try XCTUnwrap(agenda.due(now: at(4, 14, 59)).first), now: at(4, 14, 59))
        XCTAssertNil(agenda.wakeDate(now: at(4, 14, 59)))
    }

    func testTooLateIsNotShown() {
        update([meeting()], now: at(4, 9))
        XCTAssertEqual(texts(at(4, 15, 4)), ["Review has started"])
        XCTAssertEqual(texts(at(4, 15, 5)), [])
        XCTAssertNil(agenda.wakeDate(now: at(4, 15, 5)))
    }

    func testRemindAtTheStart() throws {
        update([meeting()], now: at(4, 9))
        let alert = try XCTUnwrap(agenda.due(now: at(4, 14, 55)).first)
        agenda.markSeen(alert, now: at(4, 14, 55))
        agenda.postpone(alert, until: try XCTUnwrap(alert.laterDate(now: at(4, 14, 55), delay: 600)))
        XCTAssertEqual(agenda.wakeDate(now: at(4, 14, 56)), at(4, 15))
        XCTAssertEqual(texts(at(4, 15)), ["Review is starting now"])
        XCTAssertNil(alert.laterDate(now: at(4, 14, 59), delay: 600))
        // Cancelled in the meantime.
        update([], now: at(4, 14, 57))
        XCTAssertNil(agenda.wakeDate(now: at(4, 14, 57)))
    }

    func testLeavesOutDeclinedDoubleAndUnwantedOnes() {
        var declined = meeting("Declined")
        declined.isOff = true
        var linked = meeting("Review", in: "home")
        linked.joinURL = URL(string: "https://zoom.us/j/1")
        update(
            [declined, meeting(), linked, meeting("Sale", in: "spam"), meeting("New", in: "x")],
            now: at(4, 9)
        )
        XCTAssertEqual(texts(at(4, 14, 55)), ["Review in 5 minutes"])
        XCTAssertNotNil(agenda.due(now: at(4, 14, 55)).first?.event.joinURL)
        settings.remindsOfMeetings = false
        update([meeting()], now: at(4, 9))
        XCTAssertNil(agenda.wakeDate(now: at(4, 9)))
        // The menu and the waiting still work.
        XCTAssertEqual(agenda.nextMeeting(now: at(4, 9))?.title, "Review")
        XCTAssertNil(agenda.nextMeeting(now: at(3, 9)))
    }

    func testInMeetingOnlyWhileBusy() {
        var free = meeting("Focus", at(4, 10))
        free.isBusy = false
        update([meeting(), free], now: at(4, 9))
        XCTAssertFalse(agenda.isInMeeting(now: at(4, 10, 5)))
        XCTAssertTrue(agenda.isInMeeting(now: at(4, 15)))
        XCTAssertFalse(agenda.isInMeeting(now: at(4, 15, 30)))
    }

    // MARK: - Days

    func testHolidayWithTheDayBefore() {
        update([day("New Year", 5, in: "days")], now: at(3, 12))
        XCTAssertEqual(agenda.wakeDate(now: at(3, 12)), at(4, 9))
        XCTAssertEqual(texts(at(4, 9)), ["Tomorrow is New Year"])
        XCTAssertEqual(texts(at(5, 9)), ["Today is New Year"])
        XCTAssertEqual(texts(at(6, 0)), [])
        XCTAssertFalse(agenda.isHoliday(now: at(4, 23, 59)))
        XCTAssertTrue(agenda.isHoliday(now: at(5, 0)))
        XCTAssertFalse(agenda.isHoliday(now: at(6, 0)))
    }

    func testBirthdayDaysBeforeAndAllDayEvents() {
        settings.birthdayDaysBefore = 3
        settings.dayTime = 8 * 60 + 30
        update([day("Anna’s Birthday", 8, in: "people"), day("Offsite", 5, in: "work")], now: at(4, 12))
        XCTAssertEqual(texts(at(5, 8, 30)), ["Anna’s Birthday is in 3 days", "Today: Offsite"])
        XCTAssertEqual(texts(at(8, 8, 30)), ["Today is Anna’s Birthday"])
        settings.tellsBirthdays = false
        settings.tellsAllDayEvents = false
        update([day("Anna’s Birthday", 8, in: "people"), day("Offsite", 5, in: "work")], now: at(4, 12))
        XCTAssertNil(agenda.wakeDate(now: at(4, 12)))
    }

    // MARK: - Texts

    func testMessageOfAMeeting() {
        var event = meeting("A very long title that would never fit into the bubble")
        event.place = "Room 4\nSecond floor"
        event.joinURL = URL(string: "https://zoom.us/j/1")
        update([event], now: at(4, 9))
        func message(hidden: Bool) -> Reminder? {
            agenda.due(now: at(4, 14, 55)).first?.reminder(
                now: at(4, 14, 55),
                hidesTitle: hidden,
                calendar: calendar,
                locale: Locale(identifier: "en_GB")
            )
        }
        XCTAssertEqual(
            message(hidden: false)?.question,
            "A very long title that would never fit… in 5 minutes"
        )
        XCTAssertEqual(message(hidden: false)?.detail, "15:00 · Room 4")
        XCTAssertEqual(message(hidden: false)?.label(for: .yes), "Join")
        XCTAssertEqual(message(hidden: true)?.question, "Your next meeting in 5 minutes")
        XCTAssertEqual(message(hidden: true)?.detail, "15:00")
    }

    func testSettingsSavedBeforeAFieldExistedKeepTheirValues() throws {
        let data = Data(#"{"isOn": true, "firstLead": 10, "roles": {"a": "off", "b": "events"}}"#.utf8)
        let settings = try JSONDecoder().decode(CalendarSettings.self, from: data)
        XCTAssertTrue(settings.isOn)
        XCTAssertEqual(settings.firstLead, 10)
        XCTAssertTrue(settings.tellsHolidays)
        let info = CalendarInfo(id: "a", title: "A", account: "", suggestedRole: .events)
        XCTAssertEqual(settings.role(of: info), .off)
    }
}
