import AppKit
import VitaBuddyCore

/// The displays of this Mac.
@MainActor
enum Screens {
    struct Connected {
        var display: Display
        var frame: CGRect
        /// Without the menu bar and the Dock.
        var usable: CGRect
    }

    #if DEBUG
        /// Tests cut the main screen into this many columns, side by side. The
        /// last one is in use. Nil means the real displays.
        static var simulated: Int? {
            didSet {
                NotificationCenter.default.post(
                    name: NSApplication.didChangeScreenParametersNotification,
                    object: NSApp
                )
            }
        }
    #endif

    /// The main one comes first.
    static var connected: [Connected] {
        #if DEBUG
            if let simulated, let screen = NSScreen.screens.first {
                return (0..<simulated).map { column(of: screen, $0, of: simulated) }
            }
        #endif
        return NSScreen.screens.map(connected)
    }

    static var displays: [Display] { connected.map(\.display) }

    static var active: Display? {
        #if DEBUG
            if simulated != nil { return displays.last }
        #endif
        return NSScreen.main.map { connected($0).display }
    }

    private static func connected(_ screen: NSScreen) -> Connected {
        let key = NSDeviceDescriptionKey("NSScreenNumber")
        let number = (screen.deviceDescription[key] as? NSNumber)?.uint32Value ?? 0
        // The number can change when displays are plugged in; the UUID does not.
        let uuid = CGDisplayCreateUUIDFromDisplayID(number)?.takeRetainedValue()
        let id = uuid.flatMap { CFUUIDCreateString(nil, $0) as String? } ?? String(number)
        return Connected(
            display: Display(id: id, name: screen.localizedName),
            frame: screen.frame,
            usable: screen.visibleFrame
        )
    }

    #if DEBUG
        private static func column(of screen: NSScreen, _ index: Int, of count: Int) -> Connected {
            let width = screen.frame.width / Double(count)
            let frame = CGRect(
                x: screen.frame.minX + width * Double(index),
                y: screen.frame.minY,
                width: width,
                height: screen.frame.height
            )
            return Connected(
                display: Display(id: "sample-\(index + 1)", name: "Sample \(index + 1)"),
                frame: frame,
                usable: frame.intersection(screen.visibleFrame)
            )
        }
    #endif
}
