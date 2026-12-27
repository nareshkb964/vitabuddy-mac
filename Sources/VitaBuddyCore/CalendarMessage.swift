import Foundation

extension CalendarAlert {
    /// An example for the settings window.
    public static func sample(minutes: Int, now: Date) -> CalendarAlert {
        let start = now.addingTimeInterval(TimeInterval(minutes * 60))
        let event = CalendarEvent(
            id: "sample",
            calendarID: "",
            title: "Design review",
            start: start,
            end: start.addingTimeInterval(1800),
            place: "Room 4"
        )
        return CalendarAlert(id: "sample", kind: .meeting, event: event, date: now, expires: start)
    }

    /// The alert as something the character can say. It is worked out when it
    /// is shown, because it counts the minutes that are really left.
    ///
    /// - Parameter hidesTitle: for calls, where others may see the screen.
    public func reminder(
        now: Date,
        hidesTitle: Bool = false,
        calendar: Calendar = .autoupdatingCurrent,
        locale: Locale = .autoupdatingCurrent
    ) -> Reminder {
        let texts =
            kind == .meeting
            ? meetingTexts(now: now, hidesTitle: hidesTitle, calendar: calendar, locale: locale)
            : dayTexts(now: now, calendar: calendar)
        let canJoin = kind == .meeting && event.joinURL != nil
        return Reminder(
            name: "Calendar",
            question: texts.question,
            detail: texts.detail,
            responseMode: canJoin ? .yesNo : .single,
            yesLabel: canJoin ? "Join" : "OK",
            noLabel: "OK",
            yesReply: canJoin ? "On your way!" : "Got it!",
            noReply: "Got it!",
            offersLater: laterDate(now: now, delay: 0) != nil
        )
    }

    public var laterLabel: String {
        kind == .meeting ? "Remind me at the start" : Reminder.laterLabel
    }

    /// When "later" is for this alert, or nil if there is no later.
    ///
    /// - Parameter delay: the usual one, in seconds.
    public func laterDate(now: Date, delay: TimeInterval) -> Date? {
        if kind == .meeting {
            // With less than a minute to go, now is the start.
            return event.start.timeIntervalSince(now) > 60 ? event.start : nil
        }
        let date = now.addingTimeInterval(delay)
        return date < expires ? date : nil
    }

    private func meetingTexts(
        now: Date,
        hidesTitle: Bool,
        calendar: Calendar,
        locale: Locale
    ) -> (question: String, detail: String) {
        let name = hidesTitle ? "Your next meeting" : event.shortTitle
        let minutes = Int((event.start.timeIntervalSince(now) / 60).rounded(.up))
        let when =
            switch minutes {
            case 2...: "in \(minutes) minutes"
            case 1: "in 1 minute"
            case 0: "is starting now"
            default: "has started"
            }
        let style = Date.FormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone)
        let time = event.start.formatted(style.hour().minute())
        // A link is what the Join button is for.
        let hasPlace = !hidesTitle && !event.place.isBlank && !event.place.contains("://")
        let place = hasPlace ? event.place.split(whereSeparator: \.isNewline).first.map(String.init) : nil
        return ("\(name) \(when)", [time, place].compactMap(\.self).joined(separator: " · "))
    }

    private func dayTexts(now: Date, calendar: Calendar) -> (question: String, detail: String) {
        let name = event.shortTitle
        let first = calendar.startOfDay(for: event.start)
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: now), to: first).day ?? 0
        let question =
            switch days {
            case ...0: kind == .allDay ? "Today: \(name)" : "Today is \(name)"
            case 1: "Tomorrow is \(name)"
            default: "\(name) is in \(days) days"
            }
        let detail = kind == .birthday && days <= 0 ? "Time to say happy birthday!" : ""
        return (question, detail)
    }
}

extension CalendarEvent {
    /// Fits the bubble and the menu together with a time.
    public var shortTitle: String {
        let title = title.isBlank ? "Untitled event" : title
        return title.count <= 40 ? title : title.prefix(39).trimmingCharacters(in: .whitespaces) + "…"
    }
}
