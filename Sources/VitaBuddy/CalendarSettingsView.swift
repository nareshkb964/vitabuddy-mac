import SwiftUI
import VitaBuddyCore

/// Connecting the calendar, and what to do with its events.
struct CalendarSettingsView: View {
    @Bindable var model: AppModel
    let onTry: (Reminder) -> Void

    private var settings: Binding<CalendarSettings> { $model.settings.calendar }

    var body: some View {
        if model.calendarAccess == .denied {
            ContentUnavailableView {
                Label("No Access to Your Calendar", systemImage: "calendar.badge.exclamationmark")
            } description: {
                Text("Allow full access for VitaBuddy under Privacy & Security, Calendars.")
            } actions: {
                Button("Open System Settings…") {
                    let pane = "x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars"
                    if let url = URL(string: pane) { Links.open(url) }
                }
                Button("Check Again") { model.onConnectCalendar?() }
                    .accessibilityIdentifier("check-calendar")
            }
        } else if model.calendarAccess == .notAsked || !model.settings.calendar.isOn {
            ContentUnavailableView {
                Label("Connect Your Calendar", systemImage: "calendar")
            } description: {
                Text(
                    "Your buddy can tell you about meetings, holidays and birthdays. VitaBuddy only reads your calendars, and nothing leaves this Mac."
                )
            } actions: {
                Button("Connect Calendar") { model.onConnectCalendar?() }
                    .accessibilityIdentifier("connect-calendar")
            }
        } else {
            form
        }
    }

    private var form: some View {
        Form {
            meetings
            days
            others
            Section("Sound") {
                SoundRows(standard: model.settings.sound, sound: settings.sound, tone: settings.tone)
            }
            calendars
        }
        .formStyle(.grouped)
        .centredRows()
    }

    private var meetings: some View {
        Section {
            Toggle("Remind me of meetings", isOn: settings.remindsOfMeetings)
                .accessibilityIdentifier("meetings")
            if model.settings.calendar.remindsOfMeetings {
                MinutesRow.lead("First", id: "first-lead", minutes: settings.firstLead)
                Toggle("Remind me a second time", isOn: settings.hasSecondLead)
                    .accessibilityIdentifier("second-reminder")
                if model.settings.calendar.hasSecondLead {
                    MinutesRow.lead("Second", id: "second-lead", minutes: settings.secondLead)
                }
                LabeledContent {
                    Button("Try on Screen") { onTry(sample) }.accessibilityIdentifier("try-meeting")
                } label: {
                    Text("Example")
                    Text("During a call, the title of the meeting is hidden.")
                }
            }
        } header: {
            Text("Meetings")
        }
    }

    private var days: some View {
        Section("Holidays, Birthdays and All-Day Events") {
            TimePicker(title: "At", id: "day-time", minutes: settings.dayTime)
            Toggle("Holidays", isOn: settings.tellsHolidays)
                .accessibilityIdentifier("holidays")
            if model.settings.calendar.tellsHolidays {
                Toggle("Also the day before a holiday", isOn: settings.tellsHolidayEve)
                    .accessibilityIdentifier("holiday-eve")
            }
            Toggle("Birthdays", isOn: settings.tellsBirthdays)
                .accessibilityIdentifier("birthdays")
            if model.settings.calendar.tellsBirthdays {
                Picker("Extra birthday notice", selection: settings.birthdayDaysBefore) {
                    ForEach(CalendarSettings.birthdayNotice, id: \.self) { days in
                        Text(days == 0 ? "None" : days == 1 ? "1 Day Before" : "\(days) Days Before").tag(
                            days
                        )
                    }
                }
                .accessibilityIdentifier("birthday-menu")
            }
            Toggle("All-day events", isOn: settings.tellsAllDayEvents)
                .accessibilityIdentifier("all-day")
        }
    }

    private var others: some View {
        Section("Other Reminders") {
            Toggle(isOn: settings.waitsDuringMeetings) {
                Text("Wait during meetings")
                Text("Even when the camera and microphone are off.")
            }
            .accessibilityIdentifier("wait-meeting")
            Toggle(isOn: settings.restsOnHolidays) {
                Text("Take holidays off")
                Text("Reminders that are allowed during quiet hours still come.")
            }
            .accessibilityIdentifier("rest-holidays")
            Toggle("Allow calendar reminders during quiet hours", isOn: settings.allowsInQuietHours)
                .accessibilityIdentifier("calendar-quiet")
        }
    }

    private var calendars: some View {
        Section {
            ForEach(model.calendars) { calendar in
                Picker(selection: role(of: calendar)) {
                    Text("Meetings and Events").tag(CalendarRole.events)
                    Text("Holidays").tag(CalendarRole.holidays)
                    Text("Birthdays").tag(CalendarRole.birthdays)
                    Divider()
                    Text("Do Not Use").tag(CalendarRole.off)
                } label: {
                    Text(calendar.title)
                    if !calendar.account.isEmpty { Text(calendar.account) }
                }
                .accessibilityIdentifier("role-\(calendar.id)")
            }
            if model.calendars.isEmpty { Text("No calendars found").foregroundStyle(.secondary) }
        } header: {
            Text("Calendars")
        } footer: {
            HStack {
                Text("To add Google or Outlook, open System Settings, Internet Accounts.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Button("Disconnect") { model.settings.calendar.isOn = false }
                    .accessibilityIdentifier("disconnect-calendar")
            }
        }
    }

    private func role(of calendar: CalendarInfo) -> Binding<CalendarRole> {
        Binding {
            model.settings.calendar.role(of: calendar)
        } set: {
            model.settings.calendar.roles[calendar.id] = $0
        }
    }

    private var sample: Reminder {
        let alert = CalendarAlert.sample(minutes: model.settings.calendar.firstLead, now: .now)
        var reminder = alert.reminder(now: .now)
        reminder.sound = model.settings.calendar.sound
        reminder.tone = model.settings.calendar.tone
        // The link would talk about ten minutes here.
        reminder.offersLater = false
        return reminder
    }
}

extension MinutesRow {
    fileprivate static func lead(_ title: String, id: String, minutes: Binding<Int>) -> MinutesRow {
        MinutesRow(
            title: title,
            unit: "minutes before",
            id: id,
            sliderRange: 1...60,
            step: 1,
            range: CalendarSettings.leadRange,
            minutes: minutes
        )
    }
}
