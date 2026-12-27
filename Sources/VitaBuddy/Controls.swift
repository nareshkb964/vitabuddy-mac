import SwiftUI
import VitaBuddyCore

/// The look of every field: a white box with soft corners and a thin border.
private struct FieldBox: ViewModifier {
    let isFocused: Bool

    func body(content: Content) -> some View {
        content
            .textFieldStyle(.plain)
            .padding(.horizontal, 7)
            .frame(height: 26)
            .background(Theme.field, in: .rect(cornerRadius: 6))
            .overlay {
                RoundedRectangle(cornerRadius: 6)
                    .strokeBorder(
                        isFocused ? Theme.selection : Theme.fieldBorder,
                        lineWidth: isFocused ? 2 : 1
                    )
            }
    }
}

/// A label with a text field next to it that fills the rest of the row.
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
        HStack(spacing: 8) {
            Text(title).accessibilityHidden(true)
            TextField(title, text: $text, prompt: Text(blank))
                .labelsHidden()
                .multilineTextAlignment(.leading)
                .focused(focus, equals: equals)
                .accessibilityIdentifier(id)
                .modifier(FieldBox(isFocused: focus.wrappedValue == equals))
                .onChange(of: text) { _, new in
                    if new.count > limit { text = String(new.prefix(limit)) }
                }
        }
        // The label and the edge of the box work too, not only the text.
        .contentShape(.rect)
        .onTapGesture { focus.wrappedValue = equals }
    }
}

/// A slider for whole numbers that moves in steps. It has no tick marks,
/// because there would be too many of them.
private struct StepSlider: View {
    let title: String
    let range: ClosedRange<Int>
    let step: Int
    let id: String
    @Binding var value: Int

    var body: some View {
        Slider(value: position, in: Double(range.lowerBound)...Double(range.upperBound)) { Text(title) }
            .labelsHidden()
            .accessibilityIdentifier("\(id)-slider")
    }

    private var position: Binding<Double> {
        Binding {
            // The field next to it accepts more than the slider can show.
            Double(min(max(value, range.lowerBound), range.upperBound))
        } set: {
            value = Int(($0 / Double(step)).rounded()) * step
        }
    }
}

/// A label, then a slider that fills the row. Labels share a width, so sliders
/// in rows below each other line up.
private struct SliderRow<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        HStack(spacing: 10) {
            Text(title).frame(width: 52, alignment: .leading).accessibilityHidden(true)
            content
        }
    }
}

/// A number of minutes: a slider for common values, and a field for any.
struct MinutesRow: View {
    let title: String
    let unit: String
    let id: String
    let sliderRange: ClosedRange<Int>
    let step: Int
    let range: ClosedRange<Int>
    @Binding var minutes: Int

    var body: some View {
        SliderRow(title: title) {
            StepSlider(title: title, range: sliderRange, step: step, id: id, value: $minutes)
            NumberField(title: "\(title), minutes", range: range, id: id, value: $minutes)
            Text(unit).foregroundStyle(.secondary)
        }
    }
}

/// A slider for a percentage, with its value.
struct PercentRow: View {
    let title: String
    let id: String
    let range: ClosedRange<Int>
    @Binding var value: Int

    var body: some View {
        SliderRow(title: title) {
            StepSlider(title: title, range: range, step: 5, id: id, value: $value)
            Text("\(value)%")
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .frame(width: 44, alignment: .trailing)
        }
    }
}

/// The sound of one kind of reminder. Default follows the Sound tab.
struct SoundRows: View {
    let standard: SoundSettings
    @Binding var sound: SoundStyle?
    @Binding var tone: Tone?

    var body: some View {
        Picker("Sound", selection: $sound) {
            Text("Default (\(standard.style.title))").tag(SoundStyle?.none)
            Divider()
            ForEach(SoundStyle.allCases, id: \.self) { Text($0.title).tag(SoundStyle?.some($0)) }
        }
        .accessibilityIdentifier("sound-menu")
        if (sound ?? standard.style).hasTone {
            Picker("Tone", selection: $tone) {
                Text("Default (\(standard.tone.title))").tag(Tone?.none)
                Divider()
                ForEach(Tone.allCases, id: \.self) { Text($0.title).tag(Tone?.some($0)) }
            }
            .accessibilityIdentifier("tone-menu")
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
            .multilineTextAlignment(.trailing)
            .monospacedDigit()
            .focused($isFocused)
            .accessibilityIdentifier(id)
            .modifier(FieldBox(isFocused: isFocused))
            .frame(width: 56)
            .onAppear { text = String(value) }
            .onChange(of: text) { _, new in
                if let number = Int(new), range.contains(number) { value = number }
            }
            // The stepper was used, or something unusable was left in the field.
            .onChange(of: value) { _, new in if Int(text) != new { text = String(new) } }
            .onChange(of: isFocused) { _, focused in if !focused { text = String(value) } }
    }
}

/// A time of day, as minutes after midnight: a slider that moves by a quarter
/// of an hour, and a field for the exact minute.
struct TimePicker: View {
    let title: String
    let id: String
    @Binding var minutes: Int

    var body: some View {
        SliderRow(title: title) {
            StepSlider(title: title, range: 0...(1440 - 15), step: 15, id: id, value: $minutes)
            DatePicker(title, selection: date, displayedComponents: .hourAndMinute)
                .labelsHidden()
                .datePickerStyle(.stepperField)
                .fixedSize()
                .accessibilityIdentifier(id)
        }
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

extension View {
    /// For a form without a preview: keeps its rows in the middle. Rows as wide as the
    /// window would put labels far from their switches. The scroll bar stays at
    /// the edge.
    func centredRows() -> some View {
        modifier(CentredRows())
    }
}

private struct CentredRows: ViewModifier {
    private let width: CGFloat = 620
    @State private var available: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .contentMargins(
                .horizontal,
                available > width ? (available - width) / 2 : nil,
                for: .scrollContent
            )
            .onGeometryChange(for: CGFloat.self) {
                $0.size.width
            } action: {
                available = $0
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
