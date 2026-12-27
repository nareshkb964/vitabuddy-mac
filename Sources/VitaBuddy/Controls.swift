import SwiftUI
import VitaBuddyCore

/// A row of choices where one click is enough.
struct ChipRow<Value: Hashable>: View {
    let choices: [(value: Value, title: String)]
    let id: String
    @Binding var selection: Value

    var body: some View {
        HStack(spacing: 6) {
            ForEach(choices, id: \.value) { value, title in
                Chip(title: title, isOn: selection == value) { selection = value }
                    .accessibilityIdentifier("\(id)-\(value)")
            }
        }
    }
}

struct Chip: View {
    let title: String
    let isOn: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .padding(.horizontal, 10)
                .frame(minWidth: 30, minHeight: 26)
                .foregroundStyle(isOn ? Theme.primaryButtonText : Theme.secondaryButtonText)
                .background(isOn ? Theme.primaryButton : Theme.secondaryButton, in: .capsule)
                .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .fixedSize()
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

/// A text box that takes the full width, with its label above.
struct BoxField<Focus: Hashable>: View {
    let title: String
    /// Grey text that shows what happens when the box is empty.
    let blank: String
    let limit: Int
    let id: String
    @Binding var text: String
    var focus: FocusState<Focus?>.Binding
    let equals: Focus

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title).font(.subheadline).foregroundStyle(.secondary)
                Spacer()
                if focus.wrappedValue == equals {
                    Text("\(text.count) of \(limit)").font(.caption).foregroundStyle(.tertiary)
                }
            }
            .accessibilityHidden(true)
            TextField(title, text: $text, prompt: Text(blank))
                .labelsHidden()
                .textFieldStyle(.roundedBorder)
                .controlSize(.large)
                .focused(focus, equals: equals)
                .accessibilityIdentifier(id)
                .onChange(of: text) { _, new in
                    if new.count > limit { text = String(new.prefix(limit)) }
                }
        }
    }
}

/// A box for a whole number. It applies while typing, with no need for Return.
struct NumberBox: View {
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
            .controlSize(.large)
            .multilineTextAlignment(.center)
            .frame(width: 60)
            .focused($isFocused)
            .accessibilityIdentifier(id)
            .onAppear { text = String(value) }
            .onChange(of: text) { _, new in
                if let number = Int(new), range.contains(number) { value = number }
            }
            // A chip was clicked, or something unusable was left in the box.
            .onChange(of: value) { _, new in if Int(text) != new { text = String(new) } }
            .onChange(of: isFocused) { _, focused in if !focused { text = String(value) } }
    }
}

/// A time of day, as minutes after midnight.
struct TimeBox: View {
    let title: String
    let id: String
    @Binding var minutes: Int

    var body: some View {
        DatePicker(title, selection: date, displayedComponents: .hourAndMinute)
            .labelsHidden()
            .datePickerStyle(.stepperField)
            .controlSize(.large)
            .fixedSize()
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

struct DayPicker: View {
    @Binding var days: Set<Int>

    var body: some View {
        let calendar = Calendar.autoupdatingCurrent
        HStack(spacing: 6) {
            // Starts the week on the user's own first day.
            ForEach((0..<7).map { (calendar.firstWeekday - 1 + $0) % 7 + 1 }, id: \.self) { day in
                Chip(title: calendar.shortWeekdaySymbols[day - 1], isOn: days.contains(day)) {
                    days.formSymmetricDifference([day])
                }
                .accessibilityLabel(calendar.weekdaySymbols[day - 1])
                .accessibilityIdentifier("day-\(day)")
            }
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
