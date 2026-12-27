import Charts
import SwiftUI
import VitaBuddyCore

/// Visits per hour or day. The yes answers stand out; the rest are grey.
struct HistoryChart: View {
    let bars: [History.Bar]
    let interval: DateInterval
    let period: HistoryPeriod
    /// 0 shows no goal line.
    let goal: Int
    @State private var hovered: Date?

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 12) {
                key("Yes", Theme.chartYes)
                key("Other answers", Theme.chartOther)
                if showsGoal { Text("- - Goal: \(goal) a day").foregroundStyle(.secondary) }
                Spacer()
                if let text = hoverText { Text(text).monospacedDigit() }
            }
            .font(.caption)
            chart
        }
    }

    /// The goal is for a day, so it means nothing for single hours.
    private var showsGoal: Bool { goal > 0 && period != .day }

    private func key(_ title: String, _ color: Color) -> some View {
        HStack(spacing: 4) {
            RoundedRectangle(cornerRadius: 2).fill(color).frame(width: 9, height: 9)
            Text(title).foregroundStyle(.secondary)
        }
    }

    private var chart: some View {
        Chart {
            ForEach(bars, id: \.date) { bar in
                mark(bar, bar.yes, Theme.chartYes, "Yes")
                mark(bar, bar.other, Theme.chartOther, "Other answers")
            }
            if showsGoal {
                RuleMark(y: .value("Goal", goal))
                    .foregroundStyle(Theme.chartGoal)
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 3]))
            }
        }
        .chartXScale(domain: interval.start...interval.end)
        .chartYScale(domain: 0...top)
        .chartXAxis {
            AxisMarks(values: ticks) { _ in
                AxisValueLabel(format: labelFormat, anchor: period == .day ? .topLeading : .top)
            }
        }
        .chartYAxis { AxisMarks(values: .automatic(desiredCount: 4)) }
        .chartOverlay { proxy in
            GeometryReader { geometry in
                Color.clear.contentShape(.rect).onContinuousHover { phase in
                    guard case .active(let point) = phase, let plot = proxy.plotFrame else {
                        hovered = nil
                        return
                    }
                    hovered = proxy.value(atX: point.x - geometry[plot].minX)
                }
            }
        }
    }

    private func mark(_ bar: History.Bar, _ count: Int, _ color: Color, _ answer: String) -> some ChartContent
    {
        BarMark(
            x: .value("Time", bar.date, unit: period.bar),
            y: .value("Visits", count),
            width: .ratio(0.6)
        )
        .foregroundStyle(color)
        .cornerRadius(3)
        .accessibilityLabel(title(of: bar.date))
        .accessibilityValue("\(answer): \(count)")
    }

    /// Room for the goal, and never so low that the axis needs fractions.
    private var top: Int {
        max(bars.map { $0.yes + $0.other }.max() ?? 0, showsGoal ? goal + 1 : 0, 4)
    }

    /// Every fourth hour, every day of a week, or every fifth day of a month.
    private var ticks: [Date] {
        let calendar = Calendar.autoupdatingCurrent
        let step = period == .day ? 4 : period == .week ? 1 : 5
        return stride(from: 0, to: 31, by: step)
            .compactMap { calendar.date(byAdding: period.bar, value: $0, to: interval.start) }
            .filter { $0 < interval.end }
            // A day's label goes below the middle of its bar.
            .compactMap { period == .day ? $0 : calendar.date(byAdding: .hour, value: 12, to: $0) }
    }

    private var labelFormat: Date.FormatStyle {
        switch period {
        case .day: .dateTime.hour()
        case .week: .dateTime.weekday().day()
        case .month: .dateTime.day()
        }
    }

    private func title(of date: Date) -> String {
        date.formatted(period == .day ? .dateTime.hour().minute() : .dateTime.weekday().day().month())
    }

    private var hoverText: String? {
        guard let hovered,
            let start = Calendar.autoupdatingCurrent.dateInterval(of: period.bar, for: hovered)?.start,
            interval.start <= start, start < interval.end
        else { return nil }
        let bar = bars.first { $0.date == start }
        return "\(title(of: start)): \(bar?.yes ?? 0) yes, \(bar?.other ?? 0) other"
    }
}
