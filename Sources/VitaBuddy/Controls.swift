import SwiftUI
import VitaBuddyCore

/// Fields in a settings form line up at this width, on the trailing side.
private let fieldWidth: CGFloat = 270

/// A standard text field with its label on the left.
struct TextRow<Focus: Hashable>: View {
    let title: String
    /// Grey text that shows what happens when the field is empty.
    let blank: String
    let limit: Int
    let id: String
    @Binding var text: String
    var focus: FocusState<Focus?>.Binding
    let equals: Focus

    var body: some View {
        LabeledContent(title) {
            TextField(title, text: $text, prompt: Text(blank))
                .labelsHidden()
                .textFieldStyle(.roundedBorder)
                .multilineTextAlignment(.leading)
                .frame(width: fieldWidth)
                .focused(focus, equals: equals)
                .accessibilityIdentifier(id)
                .onChange(of: text) { _, new in
                    if new.count > limit { text = String(new.prefix(limit)) }
                }
        }
    }
}

/// A pop-up menu of common numbers. Its last item, Custom, shows a row below
/// with a field for any other number.
struct NumberRows: View {
    let title: String
    let choices: [(value: Int, title: String)]
    let range: ClosedRange<Int>
    let step: Int
    let unit: String
    let id: String
    @Binding var value: Int
    @State private var wantsCustom = false

    private var isCustom: Bool { wantsCustom || !choices.contains { $0.value == value } }

    var body: some View {
        Picker(title, selection: choice) {
            ForEach(choices, id: \.value) { Text($0.title).tag(Int?.some($0.value)) }
            Divider()
            Text("Custom").tag(Int?.none)
        }
        .accessibilityIdentifier("\(id)-menu")
        if isCustom {
            LabeledContent("Custom") {
                HStack(spacing: 4) {
                    NumberField(title: title, range: range, id: id, value: $value)
                    Stepper(title, value: $value, in: range, step: step).labelsHidden()
                    Text(unit).padding(.leading, 4)
                }
            }
        }
    }

    private var choice: Binding<Int?> {
        Binding {
            isCustom ? nil : value
        } set: { new in
            wantsCustom = new == nil
            if let new { value = new }
        }
    }
}

/// A field for a whole number. It applies while typing, with no need for Return.
private struct NumberField: View {
    let title: String
    let range: ClosedRange<Int>
    let id: String
    @Binding var value: Int
    @State private var text = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        TextField(title, text: $text)
            .labelsHidden()
            .textFieldStyle(.roundedBorder)
            .multilineTextAlignment(.trailing)
            .monospacedDigit()
            .frame(width: 56)
            .focused($isFocused)
            .accessibilityIdentifier(id)
            .onAppear { text = String(value) }
            .onChange(of: text) { _, new in
                if let number = Int(new), range.contains(number) { value = number }
            }
            // The stepper was used, or something unusable was left in the field.
            .onChange(of: value) { _, new in if Int(text) != new { text = String(new) } }
            .onChange(of: isFocused) { _, focused in if !focused { text = String(value) } }
    }
}

/// A time of day, as minutes after midnight.
struct TimePicker: View {
    let title: String
    let id: String
    @Binding var minutes: Int

    var body: some View {
        DatePicker(title, selection: date, displayedComponents: .hourAndMinute)
            .datePickerStyle(.stepperField)
            .accessibilityIdentifier(id)
    }

    private var date: Binding<Date> {
        let calendar = Calendar.autoupdatingCurrent
        return Binding {
            calendar.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: .now) ?? .now
        } set: {
            let parts = calendar.dateComponents([.hour, .minute], from: $0)
            minutes = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
        }
    }
}

/// A pop-up menu of common sets of days. Its last item, Custom, shows a row
/// below for choosing single days.
struct DayRows: View {
    @Binding var days: Set<Int>
    @State private var wantsCustom = false

    private static let choices = [Schedule.everyDay, Schedule.weekdays, Schedule.weekend]
    private var isCustom: Bool { wantsCustom || !Self.choices.contains(days) }

    var body: some View {
        Picker("Repeat", selection: choice) {
            Text("Every Day").tag(Set<Int>?.some(Schedule.everyDay))
            Text("Weekdays").tag(Set<Int>?.some(Schedule.weekdays))
            Text("Weekends").tag(Set<Int>?.some(Schedule.weekend))
            Divider()
            Text("Custom").tag(Set<Int>?.none)
        }
        .accessibilityIdentifier("days-menu")
        if isCustom {
            LabeledContent("Days") {
                HStack(spacing: 4) {
                    let calendar = Calendar.autoupdatingCurrent
                    // Starts the week on the user's own first day.
                    ForEach((0..<7).map { (calendar.firstWeekday - 1 + $0) % 7 + 1 }, id: \.self) { day in
                        Toggle(calendar.shortWeekdaySymbols[day - 1], isOn: isOn(day))
                            .toggleStyle(.button)
                            .accessibilityLabel(calendar.weekdaySymbols[day - 1])
                            .accessibilityIdentifier("day-\(day)")
                    }
                }
                .fixedSize()
            }
        }
    }

    private var choice: Binding<Set<Int>?> {
        Binding {
            isCustom ? nil : days
        } set: { new in
            wantsCustom = new == nil
            if let new { days = new }
        }
    }

    private func isOn(_ day: Int) -> Binding<Bool> {
        Binding {
            days.contains(day)
        } set: { isOn in
            if isOn { days.insert(day) } else { days.remove(day) }
        }
    }
}

/// The character with its bubble, just as it will look on screen.
struct PreviewStage: View {
    let scene: BuddyScene

    var body: some View {
        BuddyView(scene: scene)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(Theme.stage, in: .rect(cornerRadius: 12))
    }
}
