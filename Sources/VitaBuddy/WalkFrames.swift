import AppKit
import VitaBuddyCore

/// A walking picture with its legs at several widths, from closed to wide open.
struct WalkFrames {
    private static let count = 8
    private let frames: [CGImage]

    /// - Parameter hip: Where the legs start and what they close around, from 0 to 1.
    init(_ picture: CGImage, hip: CGPoint) {
        let narrowest = WalkStep.narrowest
        frames = (0..<Self.count).map { index in
            let share = Double(index) / Double(Self.count - 1)
            return Self.close(picture, to: narrowest + (1 - narrowest) * share, hip: hip)
        }
    }

    func frame(width: Double) -> CGImage {
        let share = (width - WalkStep.narrowest) / (1 - WalkStep.narrowest)
        return frames[min(max(Int((share * Double(Self.count - 1)).rounded()), 0), Self.count - 1)]
    }

    /// Narrows each row of the legs, not at all at the hip and fully at the feet,
    /// so there is no edge between legs and body.
    private static func close(_ picture: CGImage, to width: Double, hip: CGPoint) -> CGImage {
        let size = CGSize(width: picture.width, height: picture.height)
        let top = Int(hip.y * size.height)
        guard width < 1,
            let context = CGContext(
                data: nil,
                width: picture.width,
                height: picture.height,
                bitsPerComponent: 8,
                bytesPerRow: 0,
                space: CGColorSpace(name: CGColorSpace.sRGB)!,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            )
        else { return picture }
        func draw(rows: Range<Int>, width: Double) {
            let rect = CGRect(x: 0, y: rows.lowerBound, width: picture.width, height: rows.count)
            guard let part = picture.cropping(to: rect) else { return }
            context.draw(
                part,
                in: CGRect(
                    x: hip.x * size.width * (1 - width),
                    y: size.height - rect.maxY,
                    width: size.width * width,
                    height: rect.height
                )
            )
        }
        draw(rows: 0..<top, width: 1)
        for row in top..<picture.height {
            let share = Double(row - top) / Double(picture.height - top)
            // Starts and ends gently.
            let amount = share * share * (3 - 2 * share)
            draw(rows: row..<(row + 1), width: 1 + (width - 1) * amount)
        }
        return context.makeImage() ?? picture
    }
}
