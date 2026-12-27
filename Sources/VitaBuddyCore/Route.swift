import CoreGraphics
import Foundation

/// Where the character's window sits between a screen edge and its stop.
public struct Route: Sendable {
    /// How far in from the side the character stops, as a share of screen width.
    static let stopInset = 0.2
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
    private let stop: CGPoint

    /// - Parameters:
    ///   - screen: the full screen frame.
    ///   - groundY: the bottom of the usable area, so the character stands on the Dock.
    ///   - size: the character's full size, speech bubble included.
    public init(screen: CGRect, groundY: CGFloat, size: CGSize, stopAt: StopPosition) {
        self.screen = screen
        self.size = size
        let inset = screen.width * Self.stopInset
        let x =
            switch stopAt {
            case .left: screen.minX + inset
            case .centre: screen.midX - size.width / 2
            case .right: screen.maxX - size.width - inset
            }
        let largestX = max(screen.minX, screen.maxX - size.width)
        stop = CGPoint(x: min(max(x, screen.minX), largestX), y: groundY)
    }

    /// - Parameter progress: 0 is just past the edge, 1 is at the stop.
    public func placement(edge: ScreenEdge, progress: Double) -> Placement {
        let progress = min(max(progress, 0), 1)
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

    private func outside(_ edge: ScreenEdge) -> CGPoint {
        switch edge {
        case .left: CGPoint(x: screen.minX - size.width, y: stop.y)
        case .right: CGPoint(x: screen.maxX, y: stop.y)
        case .top: CGPoint(x: stop.x, y: screen.maxY)
        case .bottom: CGPoint(x: stop.x, y: screen.minY - size.height)
        }
    }
}
