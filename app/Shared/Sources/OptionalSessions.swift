import Foundation

/// Optional sessions (phase 2.4): the extra conditioning the engine offers on a free day that isn't a planned gym day.
/// A planned gym day is the week's plan; an optional session is an offer. When offers keep going undone, ATHLE stops
/// making them for a while instead of offering the same thing again and again — never catch-up volume, never a changed
/// goal, never guilt. An occasional question asks why; its answer is the athlete's own and decides the pause.
public enum OptionalSessions {
    /// One optional session offered on a day (start of day).
    public struct Offer: Codable, Equatable, Sendable {
        public var day: Date
        public var type: SessionType
        public init(day: Date, type: SessionType) {
            self.day = day
            self.type = type
        }
    }

    /// What happened to an offer, as far as ATHLE can tell. Kept apart so the developer portal can show them; every
    /// outcome but `done` and `partial` counts as "not done" for the pause — none of them is a judgement.
    public enum Outcome: String, Codable, Sendable, CaseIterable {
        /// A workout was finished that day.
        case done
        /// A workout was started that day but not finished.
        case partial
        /// A watch or told workout that day: trained outside ATHLE.
        case trainedElsewhere
        /// The athlete said they had too little time that day.
        case noTime
        /// The athlete chose rest for the day.
        case declined
        /// Nothing said, nothing logged.
        case unknown

        public var isNotDone: Bool { self != .done && self != .partial }
    }

    /// The occasional question's answers ("Skip" is no answer).
    public enum Reason: String, Codable, Sendable, CaseIterable {
        case notEnoughTime, trainingOutside, preferOther, tooTired, notAPriority, somethingElse

        public var title: String {
            switch self {
            case .notEnoughTime: tr("Not enough time")
            case .trainingOutside: tr("Already training outside ATHLE")
            case .preferOther: tr("Prefer another activity")
            case .tooTired: tr("Too tired")
            case .notAPriority: tr("Not a priority right now")
            case .somethingElse: tr("Something else")
            }
        }

        /// How long extra sessions stay paused after this answer.
        public var pauseDays: Int {
            switch self {
            case .notEnoughTime, .trainingOutside, .preferOther: 28
            case .notAPriority: 42
            case .tooTired, .somethingElse: 14
            }
        }
    }

    /// An answer to the question (reason nil = skipped).
    public struct Answer: Codable, Equatable, Sendable {
        public var day: Date
        public var reason: Reason?
        public init(day: Date, reason: Reason?) {
            self.day = day
            self.reason = reason
        }
    }

    /// What ATHLE knows about a past day with an offer.
    public struct DayFacts: Equatable, Sendable {
        public var finished = false
        public var started = false
        public var outside = false
        public var toldNoTime = false
        public var saidRest = false
        public init(finished: Bool = false, started: Bool = false, outside: Bool = false, toldNoTime: Bool = false, saidRest: Bool = false) {
            self.finished = finished
            self.started = started
            self.outside = outside
            self.toldNoTime = toldNoTime
            self.saidRest = saidRest
        }
    }

    public static func outcome(_ f: DayFacts) -> Outcome {
        if f.finished { return .done }
        if f.started { return .partial }
        if f.outside { return .trainedElsewhere }
        if f.toldNoTime { return .noTime }
        if f.saidRest { return .declined }
        return .unknown
    }

    /// Offers looked at: the last 14 days before today.
    public static let window = 14
    /// Not done in a row before extra sessions pause on their own.
    public static let inARow = 3
    /// The automatic pause, without an answer.
    public static let autoPauseDays = 14
    /// The question is asked at most once in this many days.
    public static let askEvery = 42

    /// The last day extra sessions stay paused (inclusive), or nil when they're offered. An answer within its pause
    /// decides; otherwise three offers in a row not done within the last 14 days pause them for 14 days from the last one.
    public static func pausedThrough(_ outcomes: [(offer: Offer, outcome: Outcome)], answers: [Answer], today: Date,
                                     calendar: Calendar = .current) -> Date? {
        let today = calendar.startOfDay(for: today)
        func plus(_ d: Date, _ n: Int) -> Date { calendar.date(byAdding: .day, value: n, to: calendar.startOfDay(for: d)) ?? d }
        if let answered = answers.filter({ $0.reason != nil && calendar.startOfDay(for: $0.day) <= today })
            .max(by: { $0.day < $1.day }), let reason = answered.reason {
            let through = plus(answered.day, reason.pauseDays - 1)
            if through >= today { return through }
        }
        guard let last = autoPauseStart(outcomes, today: today, calendar: calendar) else { return nil }
        let through = plus(last, autoPauseDays)
        return through >= today ? through : nil
    }

    /// The day of the last of three offers in a row not done (within the window), when there is such a run.
    static func autoPauseStart(_ outcomes: [(offer: Offer, outcome: Outcome)], today: Date, calendar: Calendar) -> Date? {
        let from = calendar.date(byAdding: .day, value: -window, to: today) ?? today
        let recent = outcomes.filter { $0.offer.day >= from && $0.offer.day < today }.sorted { $0.offer.day < $1.offer.day }
        let tail = recent.suffix(inARow)
        guard tail.count == inARow, tail.allSatisfy({ $0.outcome.isNotDone }) else { return nil }
        return tail.last?.offer.day
    }

    /// Ask "is time the main issue…?" once a pause has started on its own, at most once every six weeks.
    public static func shouldAsk(_ outcomes: [(offer: Offer, outcome: Outcome)], answers: [Answer], today: Date,
                                 calendar: Calendar = .current) -> Bool {
        let today = calendar.startOfDay(for: today)
        guard autoPauseStart(outcomes, today: today, calendar: calendar) != nil else { return false }
        let since = calendar.date(byAdding: .day, value: -askEvery, to: today) ?? today
        return !answers.contains { $0.day >= since }
    }
}
