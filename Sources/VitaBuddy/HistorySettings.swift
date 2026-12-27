import SwiftUI
import UniformTypeIdentifiers
import VitaBuddyCore

/// Reminders on the left; numbers, chart and every answer of one of them on the right.
struct HistorySettings: View {
    let model: AppModel

    private enum Subject: Hashable {
        case all
        case reminder(UUID)
    }
    @State private var subject = Subject.all
    @State private var period = HistoryPeriod.week
    /// 0 is the current period, -1 the one before.
    @State private var offset = 0
    @State private var isConfirmingDelete = false
    @State private var problem: String?
    private let calendar = Calendar.autoupdatingCurrent

    var body: some View {
        HStack(spacing: 0) {
            list
            VStack(alignment: .leading, spacing: 16) {
                controls
                tiles
                chart
                answers
                buttons
            }
            .padding(20)
        }
        .alert(deleteTitle, isPresented: $isConfirmingDelete) {
            Button("Delete", role: .destructive) {
                model.onDeleteHistory?(id)
                // A deleted reminder is no longer listed once its history is gone.
                if !names.contains(where: { $0.id == id }) { subject = .all }
            }
            .accessibilityIdentifier("confirm-delete-history")
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("You can’t undo this. Your reminders and today’s goals stay as they are.")
        }
        .alert("The History Could Not Be Exported", isPresented: hasProblem) {
        } message: {
            Text(problem ?? "")
        }
    }

    // MARK: - Data

    private var id: UUID? {
        if case .reminder(let id) = subject { id } else { nil }
    }

    /// Current reminders, then deleted ones that still have a history.
    private var names: [(id: UUID, name: String, isDeleted: Bool)] {
        model.reminders.map { ($0.id, $0.displayName, false) }
            + model.history.deleted(notIn: model.reminders).map { ($0.id, $0.name, true) }
    }

    private var name: String {
        names.first { $0.id == id }?.name ?? "All Reminders"
    }

    private var history: History { model.history.filtered(by: id) }

    private var interval: DateInterval { period.interval(offset: offset, now: .now, calendar: calendar) }

    // MARK: - List

    private var list: some View {
        List(selection: $subject) {
            Text("All Reminders").tag(Subject.all)
            Section("Reminders") {
                ForEach(names, id: \.id) { item in
                    VStack(alignment: .leading) {
                        Text(item.name).lineLimit(1)
                        if item.isDeleted {
                            Text("Deleted").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    .tag(Subject.reminder(item.id))
                }
            }
        }
        .listStyle(.inset)
        .scrollContentBackground(.hidden)
        .background(Theme.list)
        .clipShape(.rect(cornerRadius: 8))
        .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(Theme.listBorder) }
        .frame(width: 190)
        .padding([.leading, .vertical], 20)
    }

    // MARK: - Period

    private var controls: some View {
        HStack {
            Picker("Period", selection: $period) {
                Text("Day").tag(HistoryPeriod.day)
                Text("Week").tag(HistoryPeriod.week)
                Text("Month").tag(HistoryPeriod.month)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .fixedSize()
            .accessibilityIdentifier("history-period")
            .onChange(of: period) { offset = 0 }
            Spacer()
            Text(periodTitle).font(.headline)
            Button("Earlier", systemImage: "chevron.left") { offset -= 1 }
                .labelStyle(.iconOnly)
                .accessibilityIdentifier("history-earlier")
            Button("Later", systemImage: "chevron.right") { offset += 1 }
                .labelStyle(.iconOnly)
                .disabled(offset >= 0)
                .accessibilityIdentifier("history-later")
        }
    }

    private var periodTitle: String {
        let start = interval.start
        switch period {
        case .day:
            return start.formatted(.dateTime.weekday(.wide).day().month(.wide))
        case .week:
            // The interval ends at midnight after its last day.
            let last = calendar.date(byAdding: .day, value: -1, to: interval.end) ?? start
            return (start..<last).formatted(.interval.day().month().year())
        case .month:
            return start.formatted(.dateTime.month(.wide).year())
        }
    }

    // MARK: - Numbers

    private var tiles: some View {
        let shown = history.filtered(to: interval)
        let streaks = history.streaks(now: .now, calendar: calendar)
        return HStack(spacing: 12) {
            tile("Yes", "\(shown.count(.yes)) of \(shown.visits.count)")
            tile("Yes Rate", shown.yesRate?.formatted(.percent.precision(.fractionLength(0))) ?? "–")
            tile("Current Streak", days(streaks.current))
            tile("Best Streak", days(streaks.best))
        }
    }

    private func days(_ count: Int) -> String { count == 1 ? "1 day" : "\(count) days" }

    private func tile(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.title2.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(Theme.stage, in: .rect(cornerRadius: 8))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title): \(value)")
    }

    // MARK: - Chart

    private var chart: some View {
        HistoryChart(
            bars: history.filtered(to: interval).bars(per: period.bar, calendar: calendar),
            interval: interval,
            period: period,
            goal: id.flatMap { model.reminders[$0]?.dailyGoal } ?? 0
        )
        .frame(height: 200)
    }

    // MARK: - Answers

    private struct Row: Identifiable {
        let id: Int
        let visit: Visit
    }

    private var answers: some View {
        let shown = history.filtered(to: interval).visits.reversed()
        return Table(shown.enumerated().map { Row(id: $0.offset, visit: $0.element) }) {
            TableColumn("When") {
                Text($0.visit.date.formatted(.dateTime.weekday().day().month().hour().minute()))
            }
            .width(190)
            TableColumn("Reminder") { Text($0.visit.name) }.width(min: 80, ideal: 180)
            TableColumn("Answer") { Text($0.visit.outcome.title) }.width(100)
        }
        .tableStyle(.bordered)
        .overlay {
            if shown.isEmpty { Text("No visits yet").foregroundStyle(.secondary) }
        }
    }

    // MARK: - Export and delete

    private var buttons: some View {
        HStack {
            Button("Export…", action: export)
                .help("Save as a table for Numbers or Excel")
                .accessibilityIdentifier("export-history")
            Spacer()
            Button("Delete History…") { isConfirmingDelete = true }
                .accessibilityIdentifier("delete-history")
        }
        .disabled(history.visits.isEmpty)
    }

    private var deleteTitle: String {
        id == nil ? "Delete the history of all reminders?" : "Delete the history of “\(name)”?"
    }

    private var hasProblem: Binding<Bool> {
        Binding {
            problem != nil
        } set: {
            if !$0 { problem = nil }
        }
    }

    /// Exports everything for the chosen reminder, not only the period shown.
    private func export() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.commaSeparatedText]
        panel.nameFieldStringValue = "VitaBuddy \(name)"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try Data(history.csv(calendar: calendar).utf8).write(to: url, options: .atomic)
        } catch {
            problem = error.localizedDescription
        }
    }
}
