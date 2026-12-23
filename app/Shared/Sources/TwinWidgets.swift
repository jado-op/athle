import Charts
import SwiftUI

// The twin as widgets (owner, 2026-11-19): three questions — how am I
// performing, how am I changing, how is my mind evolving — each answered by
// a few clean V8 cards built from the athlete's own data. Never a score:
// strength in kilos, training in minutes, sleep in hours, readiness and
// mood in words or an unlabelled line.

// MARK: - Data

/// One week's training: minutes logged and how hard (minutes × effort).
struct WeekLoad: Identifiable, Sendable {
    let start: Date
    let minutes: Int
    let load: Int
    var id: Date { start }
}

/// The twin's charts, worked out from the same data the analysis reads.
enum TwinTrends {
    /// The last `weeks` weeks, oldest first, this week last.
    static func weeklyLoad(_ loads: [TwinInput.Load], now: Date, weeks: Int = 8, calendar: Calendar = .current) -> [WeekLoad] {
        let thisWeek = calendar.dateInterval(of: .weekOfYear, for: now)?.start ?? calendar.startOfDay(for: now)
        return (0..<weeks).reversed().map { back in
            let start = calendar.date(byAdding: .weekOfYear, value: -back, to: thisWeek) ?? thisWeek
            let end = calendar.date(byAdding: .weekOfYear, value: 1, to: start) ?? start
            let inWeek = loads.filter { $0.date >= start && $0.date < end && $0.date <= now }
            let minutes = inWeek.reduce(0) { $0 + max(0, $1.minutes) }
            let load = inWeek.reduce(0) { $0 + max(0, $1.minutes) * ($1.rpe ?? 5) }
            return WeekLoad(start: start, minutes: minutes, load: load)
        }
    }

    /// Sleep each night of the last `days` days (only nights the athlete knew).
    static func sleep(_ mornings: [TwinInput.Morning], now: Date, days: Int = 14, calendar: Calendar = .current) -> [TwinPoint] {
        let start = calendar.date(byAdding: .day, value: -(days - 1), to: calendar.startOfDay(for: now)) ?? now
        var byDay: [Date: Double] = [:]
        for morning in mornings where morning.date >= start && morning.date <= now {
            if let hours = morning.sleepHours, hours > 0 { byDay[calendar.startOfDay(for: morning.date)] = hours }
        }
        // Marked = short for this athlete (an hour under their own usual of these nights), never a fixed hour count.
        let values = byDay.values.sorted()
        let usual: Double? = values.count >= 14 ? (values.count % 2 == 0 ? (values[values.count / 2 - 1] + values[values.count / 2]) / 2 : values[values.count / 2]) : nil
        return byDay.sorted { $0.key < $1.key }.map { night in TwinPoint(date: night.key, value: night.value, marked: usual.map { night.value <= $0 - 1 } ?? false) }
    }

    /// Weekly averages (oldest first) of a 1…5 value; weeks without data left out.
    static func weekly(_ values: [(Date, Double)], now: Date, weeks: Int = 6, calendar: Calendar = .current) -> [TwinPoint] {
        let thisWeek = calendar.dateInterval(of: .weekOfYear, for: now)?.start ?? calendar.startOfDay(for: now)
        return (0..<weeks).reversed().compactMap { back -> TwinPoint? in
            guard let start = calendar.date(byAdding: .weekOfYear, value: -back, to: thisWeek),
                  let end = calendar.date(byAdding: .weekOfYear, value: 1, to: start) else { return nil }
            let inWeek = values.filter { $0.0 >= start && $0.0 < end && $0.0 <= now }.map(\.1)
            guard !inWeek.isEmpty else { return nil }
            return TwinPoint(date: start, value: inWeek.reduce(0, +) / Double(inWeek.count))
        }
    }

    /// How stress moved: the last two weeks against the two before (1…5 scale).
    static func stressShift(_ mornings: [TwinInput.Morning], now: Date) -> Double? {
        let day = 86_400.0
        let recent = mornings.filter { $0.stress > 0 && $0.date > now.addingTimeInterval(-14 * day) && $0.date <= now }.map { Double($0.stress) }
        let before = mornings.filter { $0.stress > 0 && $0.date > now.addingTimeInterval(-28 * day) && $0.date <= now.addingTimeInterval(-14 * day) }
            .map { Double($0.stress) }
        guard recent.count >= 3, before.count >= 3 else { return nil }
        return recent.reduce(0, +) / Double(recent.count) - before.reduce(0, +) / Double(before.count)
    }

    static func readinessWord(_ band: ReadinessBand) -> String {
        switch band {
        case .green: "Ready"
        case .amber: "Go easier"
        case .red: "Recover"
        }
    }

    static func readinessColor(_ band: ReadinessBand) -> Color {
        switch band {
        case .green: AuraTone.body.mark
        case .amber: AppTheme.yellow
        case .red: AuraTone.training.mark
        }
    }
}

// MARK: - Pieces

/// A twin widget: a calm dark plate lit faintly in its colour, a small
/// title, then one sentence and the athlete's own chart.
struct TwinWidget<Content: View>: View {
    let title: String
    let tint: Color
    let content: Content

    init(_ title: String, tint: Color, @ViewBuilder content: () -> Content) {
        self.title = title
        self.tint = tint
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            // The same label as the Health cards beside it on the page (`HealthLabel`): one look for every card here.
            Text(title)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(tint)
                .accessibilityAddTraits(.isHeader)
            content
        }
        .padding(Layout.card)
        .frame(maxWidth: .infinity, alignment: .leading)
        // V9: a calm frosted plate on the mist; the colour stays in the title and the chart, never a wash.
        .glassSurface()
    }
}

// MARK: - Mind

/// Stress and how training felt, week by week — lines, never numbers.
struct MindWidget: View {
    let calm: [TwinPoint]
    let felt: [TwinPoint]
    let shift: Double?

    var body: some View {
        TwinWidget("Mindset", tint: AuraTone.mind.mark) {
            Text(sentence)
                .scaledFont(size: 20, weight: .medium, relativeTo: .title3)
                .foregroundStyle(AppTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
            if calm.count >= 2 || felt.count >= 2 {
                Chart {
                    ForEach(Array(calm.enumerated()), id: \.offset) { _, point in
                        LineMark(x: .value("Week", point.date), y: .value("Calm", point.value), series: .value("Line", "calm"))
                            .foregroundStyle(AuraTone.mind.mark)
                            .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                        PointMark(x: .value("Week", point.date), y: .value("Calm", point.value))
                            .foregroundStyle(AuraTone.mind.mark)
                            .symbolSize(18)
                    }
                    ForEach(Array(felt.enumerated()), id: \.offset) { _, point in
                        LineMark(x: .value("Week", point.date), y: .value("Felt", point.value), series: .value("Line", "felt"))
                            .foregroundStyle(AppTheme.ink.opacity(0.7))
                            .lineStyle(StrokeStyle(lineWidth: 1.5, lineCap: .round, dash: [4, 4]))
                    }
                }
                .chartXAxis(.hidden)
                .chartYAxis(.hidden)
                .chartYScale(domain: 0.5...5.5)
                .frame(height: 90)
                .accessibilityHidden(true)
                HStack(spacing: Space.m) {
                    legend(AuraTone.mind.mark, "How calm you felt")
                    if felt.count >= 2 { legend(AppTheme.ink.opacity(0.7), "How training felt") }
                }
            }
        }
    }

    private func legend(_ color: Color, _ text: String) -> some View {
        HStack(spacing: Space.xs) {
            Capsule().fill(color).frame(width: 14, height: 4)
            Text(text).font(.footnote).foregroundStyle(AppTheme.secondaryText)
        }
    }

    private var sentence: String {
        guard let shift else {
            return calm.isEmpty ? "A few more check-ins and your twin sees how your head is doing." : "Your head over the last weeks."
        }
        if shift <= -0.4 { return "You've been calmer the last two weeks." }
        if shift >= 0.4 { return "More on your mind lately than before." }
        return "Steady — about as calm as the weeks before."
    }
}
