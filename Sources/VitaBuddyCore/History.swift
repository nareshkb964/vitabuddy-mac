import Foundation

/// One finished visit. Trials and visits cut short by a call are not kept.
public struct Visit: Codable, Equatable, Sendable {
    public enum Outcome: String, Codable, CaseIterable, Sendable {
        case yes
        case no
        case later
        case noAnswer

        public var title: String {
            switch self {
            case .yes: "Yes"
            case .no: "No"
            case .later: "Later"
            case .noAnswer: "No answer"
            }
        }
    }

    public var reminder: UUID
    /// The name at the time, so a deleted reminder can still be shown.
    public var name: String
    public var date: Date
    public var outcome: Outcome
    /// The daily goal at the time, so a new goal does not change old streaks.
    public var goal: Int

    public init(reminder: UUID, name: String, date: Date, outcome: Outcome, goal: Int = 0) {
        self.reminder = reminder
        self.name = name
        self.date = date
        self.outcome = outcome
        self.goal = goal
    }
}

/// Every visit so far, oldest first, and what can be read from them.
public struct History: Equatable, Sendable {
    public var visits: [Visit]

    public init(_ visits: [Visit] = []) {
        self.visits = visits
    }

    /// Nil means all reminders.
    public func filtered(by reminder: UUID?) -> History {
        guard let reminder else { return self }
        return History(visits.filter { $0.reminder == reminder })
    }

    public func filtered(to interval: DateInterval) -> History {
        // `DateInterval.contains` includes the end, which is the next period's start.
        History(visits.filter { $0.date >= interval.start && $0.date < interval.end })
    }

    public func count(_ outcome: Visit.Outcome) -> Int {
        visits.count { $0.outcome == outcome }
    }

    /// Share of visits answered with yes, from 0 to 1. Nil without visits.
    public var yesRate: Double? {
        visits.isEmpty ? nil : Double(count(.yes)) / Double(visits.count)
    }

    /// Reminders that are in the history but no longer in the list, with their last name.
    public func deleted(notIn reminders: [Reminder]) -> [(id: UUID, name: String)] {
        let known = Set(reminders.map(\.id))
        var names: [UUID: String] = [:]
        for visit in visits where !known.contains(visit.reminder) { names[visit.reminder] = visit.name }
        return names.map { (id: $0.key, name: $0.value) }
            .sorted { ($0.name, $0.id.uuidString) < ($1.name, $1.id.uuidString) }
    }

    // MARK: - Streaks

    public struct Streaks: Equatable, Sendable {
        public var current = 0
        public var best = 0

        public init(current: Int = 0, best: Int = 0) {
            self.current = current
            self.best = best
        }
    }

    /// Days in a row on which every reminder that came reached its goal, or got
    /// one yes if it has none. Days without a visit, such as weekends off,
    /// neither add to a streak nor end it. Today cannot end it yet.
    public func streaks(now: Date, calendar: Calendar) -> Streaks {
        var streaks = Streaks()
        let days = Dictionary(grouping: visits) { calendar.startOfDay(for: $0.date) }
        for day in days.keys.sorted() {
            let isMet = Dictionary(grouping: days[day] ?? [], by: \.reminder).values.allSatisfy { visits in
                visits.count { $0.outcome == .yes } >= max(visits.last?.goal ?? 0, 1)
            }
            if isMet {
                streaks.current += 1
                streaks.best = max(streaks.best, streaks.current)
            } else if !calendar.isDate(day, inSameDayAs: now) {
                streaks.current = 0
            }
        }
        return streaks
    }

    // MARK: - Chart

    /// One bar: an hour or a day with at least one visit.
    public struct Bar: Equatable, Sendable {
        public var date: Date
        public var yes: Int
        /// No, later and no answer together.
        public var other: Int
    }

    public func bars(per unit: Calendar.Component, calendar: Calendar) -> [Bar] {
        Dictionary(grouping: visits) { calendar.dateInterval(of: unit, for: $0.date)?.start ?? $0.date }
            .map { date, visits in
                let yes = visits.count { $0.outcome == .yes }
                return Bar(date: date, yes: yes, other: visits.count - yes)
            }
            .sorted { $0.date < $1.date }
    }

    // MARK: - Export

    /// A table that opens in Numbers and Excel.
    public func csv(calendar: Calendar) -> String {
        let format = Date.VerbatimFormatStyle(
            format: """
                \(year: .defaultDigits)-\(month: .twoDigits)-\(day: .twoDigits),\
                \(hour: .twoDigits(clock: .twentyFourHour, hourCycle: .zeroBased)):\(minute: .twoDigits)
                """,
            timeZone: calendar.timeZone,
            calendar: Calendar(identifier: .gregorian)
        )
        let rows = visits.map { visit in
            let name = visit.name.replacingOccurrences(of: "\"", with: "\"\"")
            return "\(visit.date.formatted(format)),\"\(name)\",\(visit.outcome.title)"
        }
        return (["Date,Time,Reminder,Answer"] + rows).joined(separator: "\n") + "\n"
    }
}

/// How much time the history shows at once.
public enum HistoryPeriod: String, CaseIterable, Sendable {
    case day
    case week
    case month

    /// One bar of the chart.
    public var bar: Calendar.Component { self == .day ? .hour : .day }

    private var component: Calendar.Component {
        switch self {
        case .day: .day
        case .week: .weekOfYear
        case .month: .month
        }
    }

    /// - Parameter offset: 0 is the current one, -1 the one before.
    public func interval(offset: Int, now: Date, calendar: Calendar) -> DateInterval {
        let date = calendar.date(byAdding: component, value: offset, to: now) ?? now
        return calendar.dateInterval(of: component, for: date) ?? DateInterval(start: date, duration: 86_400)
    }
}
