import Foundation

/// What the user wants from the calendar.
public struct CalendarSettings: Codable, Equatable, Sendable {
    public var isOn = false
    /// Only the calendars whose role the user changed, by their id.
    public var roles: [String: CalendarRole] = [:]

    public init() {}

    public init(from decoder: any Decoder) throws {
        self.init()
        let values = try decoder.container(keyedBy: CodingKeys.self)
        isOn = values.lenient(.isOn) ?? isOn
        roles = values.lenient(.roles) ?? roles
    }

    public func role(of calendar: CalendarInfo) -> CalendarRole {
        roles[calendar.id] ?? calendar.suggestedRole
    }
}
