import CoreGraphics
import Foundation

/// Where the character's window sits between a screen edge and its stop.
public struct Route: Sendable {
    /// Points per second, and the shortest and longest walk, at natural speed.
    static let pointsPerSecond = 180.0
    static let durations = 2.0...7.0

    /// A window that never leaves the screen, and where the full-size content
    /// goes inside it. Without the cut, the character would show up on a
    /// neighbouring display.
    public struct Placement: Equatable, Sendable {
        public var window: CGRect
        public var contentOrigin: CGPoint

        public var isEmpty: Bool { window.width < 1 || window.height < 1 }
    }

    private let screen: CGRect
    private let size: CGSize
    private let stopAt: StopPosition
    private let stop: CGPoint

    /// - Parameters:
    ///   - screen: the full screen frame.
    ///   - usable: the screen without the menu bar and the Dock.
    ///   - size: the character's full size, speech bubble included.
    public init(screen: CGRect, usable: CGRect, size: CGSize, stopAt: StopPosition) {
        self.screen = screen
        self.size = size
        self.stopAt = stopAt
        let x =
            switch stopAt {
            case .left: usable.minX
            case .right: usable.maxX - size.width
            case .top, .bottom, .centre: usable.midX - size.width / 2
            }
        let y =
            switch stopAt {
            case .left, .right, .bottom: usable.minY
            case .top: usable.maxY - size.height
            case .centre: usable.midY - size.height / 2
            }
        stop = CGPoint(x: max(x, usable.minX), y: max(y, usable.minY))
    }

    /// - Parameter progress: 0 is just past the edge, 1 is at the stop.
    ///   At a stop on the same edge there is no way to go, so it stays at the stop.
    public func placement(edge: ScreenEdge, progress: Double) -> Placement {
        let progress = stopAt.isAt(edge) ? 1 : min(max(progress, 0), 1)
        let outside = outside(edge)
        let full = CGRect(
            x: outside.x + (stop.x - outside.x) * progress,
            y: outside.y + (stop.y - outside.y) * progress,
            width: size.width,
            height: size.height
        )
        let visible = full.intersection(screen)
        guard !visible.isNull else { return Placement(window: .zero, contentOrigin: .zero) }
        return Placement(
            window: visible,
            contentOrigin: CGPoint(x: full.minX - visible.minX, y: full.minY - visible.minY)
        )
    }

    /// Keeps the pace steady, within reason, however far the walk is.
    public func duration(edge: ScreenEdge, speed: CharacterSpeed) -> TimeInterval {
        let outside = outside(edge)
        let distance = hypot(stop.x - outside.x, stop.y - outside.y)
        let natural = min(
            max(distance / Self.pointsPerSecond, Self.durations.lowerBound),
            Self.durations.upperBound
        )
        return natural / speed.rate
    }

    /// How far this walk is when several screens show the visit together. A short
    /// one sets out later and is gone sooner, so all keep their own pace and stop
    /// at the same moment.
    ///
    /// - Parameters:
    ///   - overall: how far the longest of the walks is, from 0 to 1.
    ///   - routes: all routes of the visit, this one included.
    public func progress(edge: ScreenEdge, overall: Double, among routes: [Route]) -> Double {
        let own = duration(edge: edge, speed: .natural)
        let longest = routes.map { $0.duration(edge: edge, speed: .natural) }.max() ?? own
        return max(1 - (1 - overall) * longest / own, 0)
    }

    private func outside(_ edge: ScreenEdge) -> CGPoint {
        switch edge {
        case .left: CGPoint(x: screen.minX - size.width, y: stop.y)
        case .right: CGPoint(x: screen.maxX, y: stop.y)
        case .top: CGPoint(x: stop.x, y: screen.maxY)
        case .bottom: CGPoint(x: stop.x, y: screen.minY - size.height)
        }
    }
}
