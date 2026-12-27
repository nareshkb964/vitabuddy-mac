import AppKit
import SwiftUI
import VitaBuddyCore

@MainActor
final class SettingsWindowController {
    private let window: NSWindow

    /// - Parameter onTry: shows a reminder on screen without counting it.
    init(model: AppModel, onTry: @escaping (Reminder) -> Void) {
        window = NSWindow(
            contentRect: CGRect(x: 0, y: 0, width: 1010, height: 700),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "VitaBuddy Settings"
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: SettingsView(model: model, onTry: onTry))
        window.contentMinSize = CGSize(width: 990, height: 520)
        window.center()
    }

    func show() {
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
    }
}

private struct SettingsView: View {
    let model: AppModel
    let onTry: (Reminder) -> Void

    private enum Tab: String, CaseIterable {
        case reminders, character, general
    }
    @State private var tab = Tab.reminders

    var body: some View {
        VStack(spacing: 0) {
            Picker("Section", selection: $tab) {
                ForEach(Tab.allCases, id: \.self) { Text($0.rawValue.capitalized).tag($0) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .controlSize(.large)
            .frame(width: 340)
            .padding(10)
            Divider()
            switch tab {
            case .reminders: RemindersSettings(model: model, onTry: onTry)
            case .character: CharacterSettings(model: model, onTry: onTry)
            case .general: GeneralSettings()
            }
        }
        .frame(maxHeight: .infinity, alignment: .top)
    }
}
