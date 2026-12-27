import SwiftUI
import VitaBuddyCore

/// Drip, the water-drop character. Drawn in code, so it stays sharp at any scale.
struct CharacterView: View {
    let pose: Pose

    var body: some View {
        ZStack(alignment: .bottom) {
            Ellipse()
                .fill(.black.opacity(0.18 - pose.lift * 0.004))
                .frame(width: 70 - pose.lift, height: 8)
                .blur(radius: 2)
            figure
                .rotationEffect(.degrees(pose.lean), anchor: .bottom)
                .offset(y: -pose.lift - 3)
        }
        .frame(width: 160, height: 170, alignment: .bottom)
        .accessibilityHidden(true)
    }

    private var figure: some View {
        ZStack(alignment: .bottom) {
            leg(x: -17, angle: pose.legSwing)
            leg(x: 17, angle: -pose.legSwing)
            ZStack {
                arm(x: -46, angle: pose.leftArm)
                arm(x: 46, angle: pose.rightArm)
                DropShape()
                    .fill(
                        LinearGradient(
                            colors: [Theme.bodyTop, Theme.bodyBottom],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .overlay(alignment: .topLeading) {
                        Ellipse()
                            .fill(Theme.shine.opacity(0.35))
                            .frame(width: 11, height: 26)
                            .rotationEffect(.degrees(28))
                            .offset(x: 22, y: 42)
                    }
                face.offset(x: pose.facing * 9, y: 20)
            }
            .frame(width: 100, height: 122)
            .scaleEffect(x: 2 - pose.stretch, y: pose.stretch, anchor: .bottom)
            .offset(y: -20)
        }
    }

    private func leg(x: CGFloat, angle: Double) -> some View {
        VStack(spacing: -5) {
            Capsule().fill(Theme.limb).frame(width: 9, height: 28)
            Capsule().fill(Theme.limb).frame(width: 21, height: 10).offset(x: pose.facing * 4)
        }
        .rotationEffect(.degrees(angle), anchor: .top)
        .offset(x: x)
    }

    private func arm(x: CGFloat, angle: Double) -> some View {
        Capsule()
            .fill(Theme.limb)
            .frame(width: 9, height: 36)
            .rotationEffect(.degrees(angle), anchor: .top)
            .offset(x: x, y: 34)
    }

    private var face: some View {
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
