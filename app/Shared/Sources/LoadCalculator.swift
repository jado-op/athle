import Foundation

/// §11: "Track acute load (7-day rolling sRPE) against chronic load (28-day),
/// and show the ratio as a trend with a flag when the week jumps sharply...
/// It must never be presented as injury risk." Pure, like every other engine
/// here — the caller passes plain values, not SwiftData rows.
public struct LoadSample: Sendable, Equatable {
    public let date: Date
    public let minutes: Int
    public let rpe: Int?

    public init(date: Date, minutes: Int, rpe: Int?) {
        self.date = date
        self.minutes = minutes
        self.rpe = rpe
    }

    /// Session-RPE load: RPE × minutes (§11's "single most useful number").
    /// A session finished without an RPE counts at a neutral 5 rather than 0,
    /// so skipping the question never makes a hard week look empty.
    public var load: Int { minutes * (rpe ?? 5) }
}

public struct LoadSummary: Sendable, Equatable {
    /// One entry per day, oldest first, for the chart.
    public let daily: [(date: Date, load: Int)]
    /// Sum of the last 7 days.
    public let acute: Int
    /// The last 28 days expressed as an average week (sum / 4).
    public let chronicWeekly: Double
    /// Acute vs. chronic weekly, e.g. 0.4 = "up 40%". nil until there are
    /// 21+ days of history — too little to have a meaningful "normal".
    public let change: Double?
    /// Minutes trained in the last 7 days and in an average week of the last 28 (XD02: the words say minutes, never a ratio).
    public let weekMinutes: Int
    public let usualWeekMinutes: Double

    public init(daily: [(date: Date, load: Int)], acute: Int, chronicWeekly: Double, change: Double?,
                weekMinutes: Int = 0, usualWeekMinutes: Double = 0) {
        self.daily = daily
        self.acute = acute
        self.chronicWeekly = chronicWeekly
        self.change = change
        self.weekMinutes = weekMinutes
        self.usualWeekMinutes = usualWeekMinutes
    }

    public static func == (lhs: LoadSummary, rhs: LoadSummary) -> Bool {
        lhs.acute == rhs.acute && lhs.chronicWeekly == rhs.chronicWeekly && lhs.change == rhs.change
            && lhs.daily.map(\.load) == rhs.daily.map(\.load)
    }

    /// §11: flag "when the week jumps sharply."
    public var isSharpJump: Bool { (change ?? 0) >= LoadCalculator.sharpJumpThreshold }

    /// "This week 4 h 10 min. A usual week for you is about 3 h." Only once a usual week is known (21+ days of history).
    /// Never a percent of a four-week average and never a jump warning (rule A28, decision 4, XD02).
    public var message: String? {
        guard change != nil else { return nil }
        return tr("This week \(TwinReadings.minutes(Double(weekMinutes))). A usual week for you is about \(TwinReadings.minutes(usualWeekMinutes)).")
    }
}

public enum LoadCalculator {
    /// §23-style named constant: a 30%+ jump on the four-week norm is flagged.
    public static let sharpJumpThreshold = 0.3

    public static func summarize(_ samples: [LoadSample], now: Date = .now, days: Int = 28, calendar: Calendar = .current) -> LoadSummary {
        let today = calendar.startOfDay(for: now)
        var byDay: [Date: Int] = [:]
        for sample in samples {
            byDay[calendar.startOfDay(for: sample.date), default: 0] += sample.load
        }
        let daily: [(date: Date, load: Int)] = (0..<days).reversed().compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: -offset, to: today) else { return nil }
            return (day, byDay[day] ?? 0)
        }
        let acute = daily.suffix(7).reduce(0) { $0 + $1.load }
        let chronicWeekly = Double(daily.reduce(0) { $0 + $1.load }) / 4

        var minutesByDay: [Date: Int] = [:]
        for sample in samples { minutesByDay[calendar.startOfDay(for: sample.date), default: 0] += sample.minutes }
        let dayMinutes: [Int] = daily.map { minutesByDay[$0.date] ?? 0 }
        let weekMinutes = dayMinutes.suffix(7).reduce(0, +)
        let usualWeekMinutes = Double(dayMinutes.reduce(0, +)) / 4

        let earliest = samples.map { calendar.startOfDay(for: $0.date) }.min()
        let historyDays = earliest.map { calendar.dateComponents([.day], from: $0, to: today).day ?? 0 } ?? 0
        let change: Double? = (historyDays >= 21 && chronicWeekly > 0) ? Double(acute) / chronicWeekly - 1 : nil

        return LoadSummary(daily: daily, acute: acute, chronicWeekly: chronicWeekly, change: change,
                           weekMinutes: weekMinutes, usualWeekMinutes: usualWeekMinutes)
    }
}
