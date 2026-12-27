import Foundation

/// A display, known by an identity that survives unplugging and restarts.
public struct Display: Codable, Hashable, Identifiable, Sendable {
    public var id: String
    public var name: String

    public init(id: String, name: String) {
        self.id = id
        self.name = name
    }
}

/// On which of several screens the character appears.
public enum ScreenChoice: Codable, Hashable, Sendable {
    /// The one with the window the user is working in.
    case active
    /// The one macOS calls the main display.
    case main
    case all
    /// Always the same one.
    case display(Display)

    /// The chosen display while it is not connected. The screen in use stands in for it.
    public func missing(from connected: [Display]) -> Display? {
        guard case .display(let display) = self, !connected.contains(where: { $0.id == display.id })
        else { return nil }
        return display
    }

    /// - Parameters:
    ///   - connected: all displays, the main one first.
    ///   - active: the one in use.
    /// - Returns: never empty while a display is connected.
    public func displays(from connected: [Display], active: Display?) -> [Display] {
        let main = Array(connected.prefix(1))
        let inUse = connected.filter { $0.id == active?.id }
        switch self {
        case .all: return connected
        case .main: return main
        case .display(let display):
            // By identity only, because the user can rename a display.
            if let match = connected.first(where: { $0.id == display.id }) { return [match] }
        case .active: break
        }
        return inUse.isEmpty ? main : inUse
    }
}
