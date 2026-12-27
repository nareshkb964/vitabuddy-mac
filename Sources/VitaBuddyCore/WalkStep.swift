import Foundation

/// One moment of a walk, made from two pictures: one with each leg in front.
/// The legs close, the pictures swap while the feet pass, and the legs open again.
public struct WalkStep: Equatable, Sendable {
    /// Legs never close further than this, or the feet would look flat.
    public static let narrowest = 0.45

    /// How wide the legs stand, compared with the picture.
    public let width: Double
    /// One of the two always covers fully, so the body never shines through.
    public let firstOpacity: Double
    public let secondOpacity: Double

    /// - Parameter phase: In radians. At 0 the first picture is fully open, at pi the second.
    public init(phase: Double) {
        let opening = cos(phase)
        width = Self.narrowest + (1 - Self.narrowest) * abs(opening)
        let side = min(max(opening / 0.2, -1), 1)
        firstOpacity = min(1, 1 + side)
        secondOpacity = min(1, 1 - side)
    }
}
