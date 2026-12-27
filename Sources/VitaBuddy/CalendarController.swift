import AppKit
import VitaBuddyCore

/// Connects the calendar and keeps its events up to date.
@MainActor
final class CalendarController {
    private let source: CalendarSource
    private let model: AppModel
    private var events: [CalendarEvent] = []
    private var settings: CalendarSettings

    init(source: CalendarSource, model: AppModel) {
        self.source = source
        self.model = model
        settings = model.settings.calendar
        source.onChange = { [weak self] in self?.reload() }
        model.onConnectCalendar = { [weak self] in self?.connect() }
    }

    private var isOn: Bool { settings.isOn && source.access == .granted }

    /// Reads the calendar again. Call at launch, after sleep and when the clock changed.
    func reload() {
        model.calendarAccess = source.access
        events = []
        model.calendars = []
        if isOn {
            let now = Date.now
            model.calendars = source.calendars().sorted { ($0.account, $0.title) < ($1.account, $1.title) }
            events = source.events(from: now - 86_400, to: now + 16 * 86_400)
        }
    }

    func settingsChanged() {
        guard model.settings.calendar != settings else { return }
        let wasOn = settings.isOn
        settings = model.settings.calendar
        if wasOn != settings.isOn { reload() }
    }

    private func connect() {
        Task {
            if source.access == .notAsked { await source.requestAccess() }
            // Turning it on reloads. After a no, this shows how to allow it.
            if source.access == .granted, !settings.isOn {
                model.settings.calendar.isOn = true
            } else {
                reload()
            }
        }
    }
}

/// Opens web links.
@MainActor
enum Links {
    #if DEBUG
        /// Tests set this, so no browser opens.
        static var simulated: ((URL) -> Void)?
    #endif

    static func open(_ url: URL) {
        #if DEBUG
            if let simulated { return simulated(url) }
        #endif
        NSWorkspace.shared.open(url)
    }
}
