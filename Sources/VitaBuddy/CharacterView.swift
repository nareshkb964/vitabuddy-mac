import SwiftUI
import VitaBuddyCore

/// Draws any of the characters. They share limbs, face and poses; only the body
/// differs. Drawn in code, so it stays sharp at any size.
struct CharacterView: View {
    static let size = CGSize(width: 160, height: 170)

    let kind: CharacterKind
    let pose: Pose

    var body: some View {
        ZStack(alignment: .bottom) {
            Ellipse()
                .fill(.black.opacity(0.18 - pose.lift * 0.004))
                .frame(width: 70 - pose.lift, height: 8)
                .blur(radius: 2)
                .opacity(pose.isInAir ? 0 : 1)
            figure
                .rotationEffect(.degrees(pose.lean), anchor: .bottom)
                .offset(y: -pose.lift - 3)
        }
        .frame(width: Self.size.width, height: Self.size.height, alignment: .bottom)
        .accessibilityHidden(true)
    }

    private var palette: Theme.Palette { Theme.palette(for: kind) }

    private var figure: some View {
        ZStack(alignment: .bottom) {
            leg(x: -17, angle: pose.legSwing)
            leg(x: 17, angle: -pose.legSwing)
            ZStack {
                if pose.hasBalloon { balloon }
                arm(x: -shoulder, angle: pose.leftArm)
                arm(x: shoulder, angle: pose.rightArm)
                body(of: kind)
                face.offset(x: pose.facing * 9, y: 20)
            }
            .frame(width: 100, height: 122)
            .scaleEffect(x: 2 - pose.stretch, y: pose.stretch, anchor: .bottom)
            .offset(y: -20)
        }
    }

    /// The pot is narrower than the other bodies at arm height.
    private var shoulder: CGFloat { kind == .sprout ? 41 : 46 }

    // MARK: - Bodies

    private var fill: LinearGradient {
        LinearGradient(colors: [palette.top, palette.bottom], startPoint: .top, endPoint: .bottom)
    }

    private func shine(x: CGFloat, y: CGFloat) -> some View {
        Ellipse()
            .fill(Theme.shine.opacity(0.35))
            .frame(width: 11, height: 26)
            .rotationEffect(.degrees(28))
            .offset(x: x, y: y)
    }

    @ViewBuilder private func body(of kind: CharacterKind) -> some View {
        switch kind {
        case .drip:
            DropShape().fill(fill).overlay(alignment: .topLeading) { shine(x: 22, y: 42) }
        case .mochi:
            cat
        case .sprout:
            plant
        }
    }

    private var cat: some View {
        ZStack(alignment: .bottom) {
            // On the left, away from the waving arm.
            TailShape()
                .stroke(palette.limb, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                .frame(width: 30, height: 50)
                .rotationEffect(
                    .degrees(pose.legSwing / 3 + (pose.mood == .sad ? 40 : 0)),
                    anchor: .bottomLeading
                )
                .scaleEffect(x: -1)
                .offset(x: -56, y: -14)
            HStack(spacing: 26) {
                ear.rotationEffect(.degrees(pose.mood == .sad ? -38 : -14), anchor: .bottom)
                ear.rotationEffect(.degrees(pose.mood == .sad ? 38 : 14), anchor: .bottom)
            }
            .offset(y: -80)
            RoundedRectangle(cornerRadius: 46, style: .continuous)
                .fill(fill)
                .frame(width: 102, height: 98)
                .overlay(alignment: .topLeading) { shine(x: 14, y: 14) }
            HStack(spacing: 58) {
                whiskers(isLeft: true)
                whiskers(isLeft: false)
            }
            .offset(x: pose.facing * 9, y: -26)
        }
        .frame(width: 100, height: 122, alignment: .bottom)
    }

    private var ear: some View {
        Triangle()
            .fill(palette.top)
            .stroke(palette.top, style: StrokeStyle(lineWidth: 6, lineJoin: .round))
            .overlay { Triangle().fill(palette.detail.opacity(0.6)).padding(7) }
            .frame(width: 30, height: 30)
    }

    private func whiskers(isLeft: Bool) -> some View {
        VStack(spacing: 6) {
            Capsule().rotation(.degrees(isLeft ? 8 : -8)).frame(width: 17, height: 1.5)
            Capsule().rotation(.degrees(isLeft ? -8 : 8)).frame(width: 17, height: 1.5)
        }
        .foregroundStyle(Theme.face.opacity(0.5))
    }

    private var plant: some View {
        ZStack(alignment: .bottom) {
            // The leaves show the mood too.
            let droop = pose.mood == .sad ? 34.0 : pose.mood == .happy ? -12 : 0
            ZStack(alignment: .bottom) {
                leaf(width: 24, height: 46).rotationEffect(.degrees(-42 - droop), anchor: .bottom)
                leaf(width: 24, height: 46).rotationEffect(.degrees(42 + droop), anchor: .bottom)
                leaf(width: 25, height: 52).rotationEffect(.degrees(droop / 2), anchor: .bottom)
            }
            .offset(y: -76)
            PotShape().fill(fill).frame(width: 96, height: 76)
                .overlay(alignment: .topLeading) { shine(x: 14, y: 18) }
            Capsule().fill(palette.bottom).frame(width: 106, height: 15).offset(y: -68)
        }
        .frame(width: 100, height: 122, alignment: .bottom)
    }

    private func leaf(width: CGFloat, height: CGFloat) -> some View {
        DropShape()
            .fill(palette.detail)
            .overlay { Capsule().fill(Theme.shine.opacity(0.3)).frame(width: 2, height: height * 0.6) }
            .frame(width: width, height: height)
    }

    /// Its string ends at the raised right hand.
    private var balloon: some View {
        VStack(spacing: 0) {
            Ellipse()
                .fill(Theme.balloon)
                .overlay(alignment: .topLeading) {
                    Ellipse().fill(Theme.shine.opacity(0.45)).frame(width: 10, height: 16).offset(
                        x: 11,
                        y: 10
                    )
                }
                .frame(width: 52, height: 62)
            Rectangle().fill(Theme.detail).frame(width: 1.5, height: 46)
        }
        .offset(x: 51, y: -78)
    }

    // MARK: - Limbs

    private func leg(x: CGFloat, angle: Double) -> some View {
        VStack(spacing: -5) {
            Capsule().fill(palette.limb).frame(width: 9, height: 28)
            Capsule().fill(palette.limb).frame(width: 21, height: 10).offset(x: pose.facing * 4)
        }
        .rotationEffect(.degrees(angle), anchor: .top)
        .offset(x: x)
    }

    private func arm(x: CGFloat, angle: Double) -> some View {
        Capsule()
            .fill(palette.limb)
            .frame(width: 9, height: 36)
            .rotationEffect(.degrees(angle), anchor: .top)
            .offset(x: x, y: 34)
    }

    // MARK: - Face

    /// The app icon wears it too.
    var face: some View {
        ZStack {
            HStack(spacing: 22) {
                eye(isLeft: true)
                eye(isLeft: false)
            }
            HStack(spacing: 42) {
                cheek
                cheek
            }
            .offset(y: 13)
            mouth.offset(y: 17)
            if let tear = pose.tear {
                DropShape()
                    .fill(Theme.tear)
                    .frame(width: 7, height: 10)
                    .offset(x: 17, y: 10 + tear * 26)
                    .opacity(1 - tear * 0.8)
            }
        }
    }

    @ViewBuilder private func eye(isLeft: Bool) -> some View {
        switch pose.mood {
        case .happy:
            Curve(bend: -9)
                .stroke(Theme.face, style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
                .frame(width: 13, height: 13)
        case .neutral, .sad:
            Ellipse()
                .fill(Theme.face)
                .overlay(alignment: .topTrailing) {
                    Circle().fill(Theme.shine).frame(width: 4, height: 4).offset(x: -2, y: 2.5)
                }
                .frame(width: 11, height: 14)
                .frame(width: 13, height: 13)
                .overlay(alignment: .top) {
                    if pose.mood == .sad {
                        Capsule()
                            .fill(Theme.face)
                            .frame(width: 13, height: 3)
                            .rotationEffect(.degrees(isLeft ? -22 : 22))
                            .offset(y: -8)
                    }
                }
        }
    }

    private var cheek: some View {
        Ellipse().fill(Theme.cheek.opacity(0.45)).frame(width: 11, height: 7)
    }

    @ViewBuilder private var mouth: some View {
        switch pose.mood {
        case .happy:
            UnevenRoundedRectangle(bottomLeadingRadius: 11, bottomTrailingRadius: 11)
                .fill(Theme.face)
                .frame(width: 22, height: 13)
        case .neutral:
            mouthLine(bend: 7)
        case .sad:
            mouthLine(bend: -8)
        }
    }

    private func mouthLine(bend: CGFloat) -> some View {
        Curve(bend: bend)
            .stroke(Theme.face, style: StrokeStyle(lineWidth: 3, lineCap: .round))
            .frame(width: 17, height: 8)
    }
}

/// A line across the middle that sags by `bend` points (up when negative).
private struct Curve: Shape {
    let bend: CGFloat

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.midY - bend / 2))
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX, y: rect.midY - bend / 2),
            control: CGPoint(x: rect.midX, y: rect.midY + bend * 1.5)
        )
        return path
    }
}

/// A water drop: pointed top, round bottom.
private struct DropShape: Shape {
    func path(in rect: CGRect) -> Path {
        let radius = rect.width / 2
        let centre = CGPoint(x: rect.midX, y: rect.maxY - radius)
        let tip = CGPoint(x: rect.midX, y: rect.minY)
        let shoulder = (centre.y - rect.minY) * 0.55
        var path = Path()
        path.move(to: tip)
        path.addCurve(
            to: CGPoint(x: rect.maxX, y: centre.y),
            control1: CGPoint(x: rect.midX + radius * 0.25, y: rect.minY + shoulder * 0.7),
            control2: CGPoint(x: rect.maxX, y: centre.y - shoulder)
        )
        path.addArc(
            center: centre,
            radius: radius,
            startAngle: .zero,
            endAngle: .degrees(180),
            clockwise: false
        )
        path.addCurve(
            to: tip,
            control1: CGPoint(x: rect.minX, y: centre.y - shoulder),
            control2: CGPoint(x: rect.midX - radius * 0.25, y: rect.minY + shoulder * 0.7)
        )
        path.closeSubpath()
        return path
    }
}

private struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

/// An S curve rising from the bottom left.
private struct TailShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addCurve(
            to: CGPoint(x: rect.maxX, y: rect.minY),
            control1: CGPoint(x: rect.maxX + 10, y: rect.maxY),
            control2: CGPoint(x: rect.midX - 8, y: rect.midY)
        )
        return path
    }
}

/// A flower pot: narrower at the bottom, with round corners.
private struct PotShape: Shape {
    func path(in rect: CGRect) -> Path {
        let inset = rect.width * 0.13
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addArc(
            tangent1End: CGPoint(x: rect.minX + inset, y: rect.maxY),
            tangent2End: CGPoint(x: rect.midX, y: rect.maxY),
            radius: 16
        )
        path.addArc(
            tangent1End: CGPoint(x: rect.maxX - inset, y: rect.maxY),
            tangent2End: CGPoint(x: rect.maxX, y: rect.minY),
            radius: 16
        )
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.closeSubpath()
        return path
    }
}
