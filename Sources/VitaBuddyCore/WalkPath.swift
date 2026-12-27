import CoreGraphics

/// Where the character's window sits while it walks along the bottom of a screen.
public struct WalkPath: Sendable {
    /// How far in from the right edge the character stops, as a share of screen width.
    static let stopInset = 0.2

    private let screen: CGRect
    private let groundY: CGFloat
    private let size: CGSize

    /// - Parameters:
    ///   - screen: the full screen frame.
    ///   - groundY: the bottom of the usable area, so the character stands on the Dock.
    ///   - size: the character's full size, speech bubble included.
    public init(screen: CGRect, groundY: CGFloat, size: CGSize) {
        self.screen = screen
        self.groundY = groundY
        self.size = size
    }

    /// The window frame for a walk progress from 0 (off screen) to 1 (asking spot).
    ///
    /// The frame is cut at the right edge of the screen. Without that, the
    /// character would show up on a second display placed to the right.
    public func frame(at progress: Double) -> CGRect {
        let stopX = max(screen.minX, screen.maxX - size.width - screen.width * Self.stopInset)
        let x = screen.maxX - (screen.maxX - stopX) * min(max(progress, 0), 1)
        return CGRect(x: x, y: groundY, width: min(size.width, screen.maxX - x), height: size.height)
    }
}
