import SwiftUI
import VitaBuddyCore

/// The only place colours are defined. All are Apple system colours, which
/// switch between day and night by themselves. See docs/brand.md.
enum Theme {
    /// The colours of one character.
    struct Palette {
        let top: Color
        let bottom: Color
        let limb: Color
        /// Ears and leaves.
        let detail: Color
    }

    static func palette(for character: CharacterKind) -> Palette {
        switch character {
        case .drip:
            Palette(
                top: Color(nsColor: .systemCyan),
                bottom: Color(nsColor: .systemBlue),
                limb: Color(nsColor: .systemBlue),
                detail: Color(nsColor: .systemBlue)
            )
        case .mochi:
            Palette(
                top: Color(nsColor: .systemYellow),
                bottom: Color(nsColor: .systemOrange),
                limb: Color(nsColor: .systemOrange),
                detail: Color(nsColor: .systemPink)
            )
        case .sprout:
            Palette(
                top: Color(nsColor: .systemOrange),
                bottom: Color(nsColor: .systemBrown),
                limb: Color(nsColor: .systemBrown),
                detail: Color(nsColor: .systemGreen)
            )
        }
    }

    static let cheek = Color(nsColor: .systemPink)
    static let balloon = Color(nsColor: .systemRed)
    /// The face sits on a bright body in both modes, so it does not switch.
    static let face = Color.black.opacity(0.8)
    static let shine = Color.white
    static let tear = Color.white.opacity(0.9)

    /// The app icon: a bell on blue.
    static let bellTop = Color(nsColor: .systemYellow)
    static let bellBottom = Color(nsColor: .systemOrange)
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
