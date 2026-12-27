import SwiftUI

/// The only place colours are defined. All are Apple system colours, which
/// switch between day and night by themselves. See docs/brand.md.
enum Theme {
    static let bodyTop = Color(nsColor: .systemCyan)
    static let bodyBottom = Color(nsColor: .systemBlue)
    static let limb = Color(nsColor: .systemBlue)
    static let cheek = Color(nsColor: .systemPink)
    /// The face sits on the blue body in both modes, so it does not switch.
    static let face = Color.black.opacity(0.8)
    static let shine = Color.white
    static let tear = Color.white.opacity(0.9)

    static let bubble = Color(nsColor: .controlBackgroundColor)
    static let bubbleBorder = Color(nsColor: .separatorColor)
    static let title = Color(nsColor: .labelColor)
    static let detail = Color(nsColor: .secondaryLabelColor)

    static let primaryButton = Color(nsColor: .systemBlue)
    static let primaryButtonText = Color.white
    static let secondaryButton = Color(nsColor: .labelColor).opacity(0.1)
    static let secondaryButtonText = Color(nsColor: .labelColor)
}
