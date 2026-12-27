import SwiftUI
import VitaBuddyCore

/// Draws any of the characters from its pictures: standing, happy, sad and two
/// for walking. The view also makes them breathe, step, jump and droop.
struct CharacterView: View {
    static let size = CGSize(width: 160, height: 170)
    /// All pictures are square, with the feet on this line.
    private static let side = 160.0
    private static let ground = UnitPoint(x: 0.5, y: 0.966)

    let kind: CharacterKind
    let pose: Pose

    var body: some View {
        ZStack(alignment: .bottom) {
            Ellipse()
                .fill(.black.opacity(0.2 - pose.lift * 0.004))
                .frame(width: 84 - pose.lift, height: 8)
                .blur(radius: 2)
                .opacity(pose.hasBalloon ? 0 : 1)
            figure
                .rotationEffect(.degrees(pose.lean), anchor: Self.ground)
                .offset(y: (1 - Self.ground.y) * Self.side - pose.lift - 3)
        }
        .frame(width: Self.size.width, height: Self.size.height, alignment: .bottom)
        .accessibilityHidden(true)
    }

    private var art: CharacterArt { CharacterArt.of(kind) }

    private var figure: some View {
        ZStack(alignment: .top) {
            if pose.hasBalloon { balloon }
            if let phase = pose.step {
                let step = WalkStep(phase: phase)
                ZStack {
                    picture(art.walk[0].frame(width: step.width)).opacity(step.firstOpacity)
                    picture(art.walk[1].frame(width: step.width)).opacity(step.secondOpacity)
                }
                // The pictures walk to the right.
                .scaleEffect(x: pose.facing < 0 ? -1 : 1)
            } else {
                picture(art.standing(pose.mood))
            }
        }
        .frame(width: Self.side, height: Self.side)
        .scaleEffect(x: 2 - pose.stretch, y: pose.stretch, anchor: Self.ground)
    }

    private func picture(_ image: CGImage) -> some View {
        Image(decorative: image, scale: 1)
            .resizable()
            .interpolation(.high)
            .frame(width: Self.side, height: Self.side)
    }

    /// Above the head, with the end of its string in the character's hand.
    private var balloon: some View {
        let hand = art.hand(pose.mood)
        return VStack(spacing: 0) {
            Ellipse()
                .fill(Theme.balloon)
                .overlay(alignment: .topLeading) {
                    Ellipse().fill(Theme.shine.opacity(0.45)).frame(width: 10, height: 16)
                        .offset(x: 11, y: 10)
                }
                .frame(width: 52, height: 62)
            Rectangle().fill(Theme.detail).frame(width: 1.5, height: hand.y * Self.side + 14)
        }
        .frame(height: 0, alignment: .bottom)
        .offset(x: (hand.x - 0.5) * Self.side, y: hand.y * Self.side)
    }
}

/// The pictures of one character, and the points in them that the animation needs.
@MainActor
private final class CharacterArt {
    private static var loaded: [CharacterKind: CharacterArt] = [:]

    static func of(_ kind: CharacterKind) -> CharacterArt {
        if let art = loaded[kind] { return art }
        let art = CharacterArt(kind)
        loaded[kind] = art
        return art
    }

    private let kind: CharacterKind
    private let neutral: CGImage
    private let happy: CGImage
    private let sad: CGImage
    /// Made for the first walk only, because most characters never walk.
    private(set) lazy var walk = ["walk-1", "walk-2"].map {
        WalkFrames(Self.load(kind, $0), hip: hip)
    }

    private init(_ kind: CharacterKind) {
        self.kind = kind
        neutral = Self.load(kind, "neutral")
        happy = Self.load(kind, "happy")
        sad = Self.load(kind, "sad")
    }

    func standing(_ mood: Mood) -> CGImage {
        switch mood {
        case .neutral: neutral
        case .happy: happy
        case .sad: sad
        }
    }

    /// Where the legs start in the walking pictures, in the middle between them.
    private var hip: CGPoint {
        switch kind {
        case .drip: CGPoint(x: 0.47, y: 0.73)
        case .bolt: CGPoint(x: 0.5, y: 0.72)
        case .bunny: CGPoint(x: 0.5, y: 0.68)
        case .uncle: CGPoint(x: 0.5, y: 0.63)
        case .momo: CGPoint(x: 0.51, y: 0.72)
        case .maya: CGPoint(x: 0.48, y: 0.62)
        }
    }

    /// The hand that holds the balloon.
    func hand(_ mood: Mood) -> CGPoint {
        let (neutral, happy, sad) =
            switch kind {
            case .drip: ((0.865, 0.483), (0.857, 0.42), (0.673, 0.765))
            case .bolt: ((0.206, 0.365), (0.258, 0.288), (0.66, 0.76))
            case .bunny: ((0.516, 0.483), (0.513, 0.424), (0.64, 0.525))
            case .uncle: ((0.23, 0.389), (0.245, 0.33), (0.53, 0.628))
            case .momo: ((0.41, 0.132), (0.712, 0.17), (0.546, 0.69))
            case .maya: ((0.729, 0.375), (0.68, 0.36), (0.61, 0.6))
            }
        let hand =
            switch mood {
            case .neutral: neutral
            case .happy: happy
            case .sad: sad
            }
        return CGPoint(x: hand.0, y: hand.1)
    }

    /// Part of the app, see scripts/build.sh. Without it nothing can be shown.
    private static func load(_ kind: CharacterKind, _ name: String) -> CGImage {
        guard
            let url = Bundle.main.url(
                forResource: name,
                withExtension: "png",
                subdirectory: "Characters/\(kind.rawValue)"
            ),
            let source = CGImageSourceCreateWithURL(url as CFURL, nil),
            let image = CGImageSourceCreateImageAtIndex(source, 0, nil)
        else { fatalError("Missing picture \(name) of \(kind.name)") }
        return image
    }
}
