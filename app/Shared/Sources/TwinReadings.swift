import Foundation

/// The athlete's readings behind the body page (#40, canon 3.4): sleep, recovery, the week and the legs, each as its own
/// values against the athlete's own usual. The words come from `BodyPage` and `BodyScores`, so one morning never has two
/// names (B222: "Low" on the body, "Recovered" one tap deeper). Only sleep and recovery can light up, and only by the
/// engine's own rule. Foundation only (harness); the app gathers the input.
public struct TwinReading: Identifiable, Equatable, Sendable {
    public enum Kind: String, CaseIterable, Sendable, Hashable {
        case sleep, recovery, week, legs

        public var label: String {
            switch self {
            case .sleep: "Sleep"
            case .recovery: "Recovery"
            case .week: "This week"
            case .legs: "Legs"
            }
        }
    }

    public var kind: Kind
    public var id: String { kind.rawValue }
    /// Past the engine's own line (the only coloured state). Only ever about today.
    public var lit: Bool
    /// Oldest first: nights, mornings or weeks. An older night stands here with its date, never as last night.
    public var series: [TwinPoint]
    public var band: TwinBand?
    /// Today's own value; nil when it isn't there yet (B110: never the night before instead).
    public var latest: Double?
    /// The knowledge lines about this part.
    public var lineIDs: [String]
    /// Not enough data yet ("9 of 14 nights"); nil once a usual is known.
    public var learning: String?
}

public struct ReadingsInput: Sendable {
    public var now: Date
    /// Hours asleep by morning (measured first, else the check-in).
    public var sleep: [Date: Double] = [:]
    /// Resting heart rate, one device, by morning.
    public var restingHeart: [TwinPoint] = []
    public var morning: HeartMorning?
    /// HRV days in the window its usual reads (`HeartSignals.variabilityKnowledge`): a watch that only gives HRV learns too.
    public var variabilityDays = 0
    /// Not read any more (the words are `BodyPage`'s); the page still fills it.
    public var checkInWord: String?
    /// Minutes trained per week, oldest first, this week last (partial).
    public var weeklyMinutes: [TwinPoint] = []
    /// Not read any more (`BodyScores.Muscle.readyIn`).
    public var legsReadyIn: Int = 0
    /// Not read any more (`BodyScores.Muscle.readyIn`).
    public var legRecoveryDays: Int?
    /// Days per hard leg day until the legs felt normal (the `body.legs` evidence).
    public var legEpisodes: [TwinPoint] = []

    public init(now: Date) { self.now = now }
}

public enum TwinReadings {
    public static func build(_ input: ReadingsInput, calendar: Calendar = .current) -> [TwinReading] {
        [sleep(input, calendar), recovery(input, calendar), week(input), legs(input)]
    }

    static func sleep(_ input: ReadingsInput, _ calendar: Calendar) -> TwinReading {
        let today = calendar.startOfDay(for: input.now)
        let since = calendar.date(byAdding: .day, value: -91, to: today) ?? today
        let series = input.sleep.filter { $0.key >= since && $0.key <= input.now }.sorted { $0.key < $1.key }
            .map { TwinPoint(date: calendar.startOfDay(for: $0.key), value: $0.value) }
        let band = TwinBand.sleep(series.map(\.value))
        let last = series.last { $0.date == today }?.value
        return TwinReading(kind: .sleep, lit: last.map { band?.isLit($0) ?? false } ?? false, series: series, band: band, latest: last,
                           lineIDs: ["habits.sleep", "habits.bedtime", "habits.activeSleep", "training.sleep", "games.best.sleep"],
                           learning: band == nil ? tr("\(min(series.suffix(28).count, 14)) of 14 nights") : nil)
    }

    static func recovery(_ input: ReadingsInput, _ calendar: Calendar) -> TwinReading {
        let today = calendar.startOfDay(for: input.now)
        let since = calendar.date(byAdding: .day, value: -91, to: today) ?? today
        var series = input.restingHeart.filter { $0.date >= since && $0.date <= input.now }.sorted { $0.date < $1.date }
        let word = input.morning.flatMap(WearableRead.recovery)
        let measured = word != nil && word != .learning
        // The usual of the 28 days before the last two mornings, without the "raised" line: the rule needs two
        // mornings in a row against the usual of that time, so the chart marks only the two that made it fire.
        var band = TwinBand.restingHeart(series.dropLast(2).map(\.value))
        band?.limit = nil
        band?.side = nil
        band?.limitLabel = nil
        if input.morning?.raised == true, series.count >= 2 {
            series[series.count - 1].marked = true
            series[series.count - 2].marked = true
        }
        // Nights the rule really reads (B126): the 28 days before today, of the sign that is further along. A month in a
        // drawer starts again, and never says "14 of 14" while it still learns.
        let from = calendar.date(byAdding: .day, value: -HeartSignals.baselineNights, to: today) ?? today
        let nights = max(series.filter { $0.date >= from && $0.date < today }.count, input.variabilityDays)
        return TwinReading(kind: .recovery, lit: measured && (input.morning?.signs ?? 0) >= 2, series: series, band: band,
                           latest: series.last { calendar.isDate($0.date, inSameDayAs: today) }?.value,
                           lineIDs: ["body.flat", "body.heart", "body.hrv", "body.easyRuns"],
                           learning: word == .learning ? tr("\(min(nights, HeartSignals.minimumNights)) of 14 nights") : nil)
    }

    static func week(_ input: ReadingsInput) -> TwinReading {
        let weeks = input.weeklyMinutes
        // The usual week: earlier weeks with any training, 3 needed. Never lit: a big or a light week isn't a warning.
        return TwinReading(kind: .week, lit: false, series: weeks, band: TwinBand.of(weeks.dropLast().map(\.value).filter { $0 > 0 }, need: 3),
                           latest: weeks.last?.value ?? 0, lineIDs: ["training.rhythm", "training.practice", "training.distance"], learning: nil)
    }

    static func legs(_ input: ReadingsInput) -> TwinReading {
        TwinReading(kind: .legs, lit: false, series: input.legEpisodes, band: TwinBand.of(input.legEpisodes.map(\.value), need: 4),
                    latest: input.legEpisodes.last?.value, lineIDs: ["body.legs"], learning: nil)
    }

    /// "5 h 40 min", "45 min".
    public static func minutes(_ value: Double) -> String {
        value >= 60 ? TwinKnowledgeEngine.hours(value / 60) : tr("\(Int(value.rounded())) min")
    }
}
