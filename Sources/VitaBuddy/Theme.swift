import SwiftUI

/// The only place colours are defined. All are Apple system colours, which
/// switch between day and night by themselves. See docs/brand.md.
enum Theme {
    static let balloon = Color(nsColor: .systemRed)
    static let shine = Color.white
    /// Over a sad character.

    /// The app icon: a bell on blue.
    static let bellTop = Color(nsColor: .systemYellow)
    static let bellBottom = Color(nsColor: .systemOrange)
    static let cheek = Color(nsColor: .systemPink).opacity(0.45)
    static let face = Color.black.opacity(0.8)
    static let iconTop = Color(nsColor: .systemCyan)
    static let iconBottom = Color(nsColor: .systemBlue)

    static let bubble = Color(nsColor: .controlBackgroundColor)
    static let bubbleBorder = Color(nsColor: .separatorColor)
    static let title = Color(nsColor: .labelColor)
    static let detail = Color(nsColor: .secondaryLabelColor)
    static let link = Color(nsColor: .linkColor)

    static let stage = Color(nsColor: .quaternarySystemFill)

    /// Follows the accent colour the user chose in System Settings.
    static let selection = Color(nsColor: .controlAccentColor)
    static let field = Color(nsColor: .textBackgroundColor)
    static let fieldBorder = Color(nsColor: .separatorColor)
    static let list = Color(nsColor: .controlBackgroundColor)
    static let listBorder = Color(nsColor: .separatorColor)

    /// The history chart: what counts in colour, the rest in grey.
    static let chartYes = Color(nsColor: .systemBlue)
    static let chartOther = Color(nsColor: .systemGray).opacity(0.5)
    static let chartGoal = Color(nsColor: .secondaryLabelColor)

    static let primaryButton = Color(nsColor: .systemBlue)
    static let primaryButtonText = Color.white
    static let secondaryButton = Color(nsColor: .labelColor).opacity(0.1)
    static let secondaryButtonText = Color(nsColor: .labelColor)
}
