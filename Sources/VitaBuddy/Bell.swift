import AppKit
import SwiftUI

/// The bell of the app icon and the menu bar, without its clapper.
struct BellShape: Shape {
    func path(in rect: CGRect) -> Path {
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + x * rect.width / 100, y: rect.minY + y * rect.height / 100)
        }
        var path = Path()
        path.move(to: point(41, 9))
        // The knob on top.
        path.addCurve(to: point(59, 9), control1: point(41, -3), control2: point(59, -3))
        path.addCurve(to: point(88, 46), control1: point(77, 13), control2: point(88, 27))
        path.addCurve(to: point(98, 75), control1: point(88, 60), control2: point(92, 66))
        path.addCurve(to: point(93, 84), control1: point(101, 80), control2: point(98, 84))
        path.addLine(to: point(7, 84))
        path.addCurve(to: point(2, 75), control1: point(2, 84), control2: point(-1, 80))
        path.addCurve(to: point(12, 46), control1: point(8, 66), control2: point(12, 60))
        path.addCurve(to: point(41, 9), control1: point(12, 27), control2: point(23, 13))
        path.closeSubpath()
        return path
    }
}

/// The part that hangs out below the bell.
struct ClapperShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.addArc(
            center: CGPoint(x: rect.midX, y: rect.minY + rect.height * 0.89),
            radius: rect.width * 0.13,
            startAngle: .zero,
            endAngle: .degrees(180),
            clockwise: false
        )
        path.closeSubpath()
        return path
    }
}

/// The bell with a face, in one colour for the menu bar: awake and filled, or
/// an outline with closed eyes while paused.
enum MenuBarIcon {
    static func image(isPaused: Bool) -> NSImage {
        let image = NSImage(size: CGSize(width: 18, height: 18), flipped: true) { _ in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            let bell = CGRect(x: 1, y: 1, width: 16, height: 16)
            context.setLineCap(.round)
            context.setLineJoin(.round)
            context.addPath(ClapperShape().path(in: bell).cgPath)
            context.fillPath()
            if isPaused {
                context.setLineWidth(1.3)
                context.addPath(BellShape().path(in: bell.insetBy(dx: 0.65, dy: 0.65)).cgPath)
                context.strokePath()
            } else {
                context.addPath(BellShape().path(in: bell).cgPath)
                context.fillPath()
                // Cuts the face out, so the menu bar shows through.
                context.setBlendMode(.clear)
            }
            for x in [6.4, 11.6] {
                if isPaused {
                    context.move(to: CGPoint(x: x - 1.1, y: 8.4))
                    context.addQuadCurve(
                        to: CGPoint(x: x + 1.1, y: 8.4),
                        control: CGPoint(x: x, y: 9.8)
                    )
                } else {
                    context.addEllipse(in: CGRect(x: x - 0.9, y: 6.8, width: 1.8, height: 2.4))
                    context.fillPath()
                }
            }
            context.setLineWidth(isPaused ? 1 : 1.2)
            if !isPaused {
                context.move(to: CGPoint(x: 6.9, y: 10.9))
                context.addQuadCurve(to: CGPoint(x: 11.1, y: 10.9), control: CGPoint(x: 9, y: 13.2))
            }
            context.strokePath()
            return true
        }
        // Follows the menu bar's own light or dark look.
        image.isTemplate = true
        return image
    }
}
