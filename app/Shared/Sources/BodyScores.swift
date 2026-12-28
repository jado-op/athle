import Foundation

/// The three scores on the twin's body (owner's notebook, 2026-12-08: "Recovery score like WHOOP, Fitbit Air",
/// "Daily strain: how much did you train today", "muscles have a score 1–4 based on how recovered they are and their
/// training load" — the old "never a score" rule was dropped by the owner the same day).
///
/// Every score is read against the athlete's **own** usual, never a population norm, and only from data that exists:
/// no watch and no check-in = no recovery score. The scores describe; the plan still comes from the one brain
/// (`TodayEngine.todaysPick`), so a number never decides a workout on its own. Foundation only (harness).
public enum BodyScores {
    /// Full check-ins before today's that the check-in's own reading needs (`ReadinessEngine`).
    public static let checkInsNeeded = 7

    // MARK: Recovery 1–100 %

    public struct RecoveryInput: Sendable, Equatable {
        /// Heart rate variability: the recent value and the athlete's usual (ms, one device).
        public var hrvRecent: Double?
        public var hrvUsual: Double?
        /// Resting heart rate: this morning's (or the latest) and the usual (bpm, one device).
        public var restingLatest: Double?
        public var restingUsual: Double?
        /// Last night's sleep and the athlete's usual (hours).
        public var sleepLast: Double?
        public var sleepUsual: Double?
        /// The morning check-in against the athlete's own answers (`ReadinessEngine` z; nil: not checked in or still learning).
        public var checkInZ: Double?
        public var breathingRaised = false
        public var temperatureRaised = false

        public init() {}
    }

    public struct Recovery: Sendable, Equatable {
        /// 1–99 (never 0 or 100: a body is never empty or perfect).
        public var percent: Int
        public var band: Band
        /// What it was read from, biggest pull first: "HRV 52 ms · usual 61".
        public var parts: [Part]

        public enum Band: String, Sendable, Equatable {
            case high, medium, low
            /// WHOOP's well-known split: 67+ ready, 34–66 moderate, 33 and under low.
            static func of(_ percent: Int) -> Band { percent >= 67 ? .high : percent >= 34 ? .medium : .low }
            /// The one set of words for recovery, everywhere: Good, OK, Low (canon conflict 2).
            public var word: String {
                switch self {
                case .high: DayFacts.RecoveryWord.good.title
                case .medium: DayFacts.RecoveryWord.ok.title
                case .low: DayFacts.RecoveryWord.low.title
                }
            }
        }
    }

    public struct Part: Sendable, Equatable, Hashable {
        public var name: String
        public var value: String
        /// −1 … +1: how far this part pulled the score down or up.
        public var pull: Double
        /// What it reads, for the sentence and the page behind its row.
        public var sign: Sign? = nil

        /// Off its usual, in the direction that costs recovery: the line the page has always used. Breathing and
        /// temperature are only ever in the list when they are raised, so they count as off whenever they are there; the check-in by the line
        /// that also caps the word (z −0.3), so the word and the sentence never disagree.
        public var isOff: Bool { sign == .breathing || sign == .temperature || pull <= (sign == .checkIn ? -0.12 : -0.15) }
    }

    public enum Sign: String, Sendable, Equatable, Hashable, CaseIterable {
        case hrv, resting, sleep, checkIn, breathing, temperature
    }

    /// Each part as a standard step against the athlete's own usual, using the same lines the twin already reads:
    /// HRV 10 % under the usual = one step (the "HRV low" sign), resting heart max(3 bpm, 5 %) over = one step (the
    /// "raised" sign), one hour of sleep under the usual = one step (the twin's "short for you"), the check-in's own z.
    /// Weighted HRV 0.35 · resting heart 0.2 · sleep 0.2 · check-in 0.25 over the parts that exist, then a logistic
    /// curve: a usual day reads about 66 %, two signs at their line about 40 %, a clearly better day 80 %+.
    public static func recovery(_ input: RecoveryInput) -> Recovery? {
        var terms: [(weight: Double, z: Double, part: Part)] = []
        if let recent = input.hrvRecent, let usual = input.hrvUsual, recent > 0, usual > 0 {
            let z = clamp(log(recent / usual) / 0.10)
            terms.append((0.35, z, Part(name: "Heart rate variability", value: tr("\(Int(recent.rounded())) ms · usual \(Int(usual.rounded()))"), pull: z / 2.5, sign: .hrv)))
        }
        if let latest = input.restingLatest, let usual = input.restingUsual, usual > 0 {
            let z = clamp(-(latest - usual) / max(3, usual * 0.05))
            terms.append((0.2, z, Part(name: "Resting heart", value: tr("\(Int(latest.rounded())) bpm · usual \(Int(usual.rounded()))"), pull: z / 2.5, sign: .resting)))
        }
        if let last = input.sleepLast, let usual = input.sleepUsual {
            let z = clamp(last - usual)
            terms.append((0.2, z, Part(name: "Sleep", value: tr("\(hours(last)) · usual \(hours(usual))"), pull: z / 2.5, sign: .sleep)))
        }
        if let checkIn = input.checkInZ {
            let z = clamp(checkIn)
            terms.append((0.25, z, Part(name: "Your check-in", value: checkIn >= 0.3 ? "better than usual" : checkIn <= -0.3 ? "worse than usual" : "like usual",
                                        pull: z / 2.5, sign: .checkIn)))
        }
        // Sleep alone isn't a recovery read: it needs the body (watch) or the athlete's own answer.
        guard terms.contains(where: { $0.part.sign != .sleep }) else { return nil }
        let weight = terms.reduce(0) { $0 + $1.weight }
        var z = terms.reduce(0) { $0 + $1.weight * $1.z } / weight
        // Breathing and temperature only ever take away, and only a little each.
        if input.breathingRaised { z -= 0.3 }
        if input.temperatureRaised { z -= 0.3 }
        let percent = min(99, max(1, Int((100 / (1 + exp(-(1.6 * z + 0.66)))).rounded())))
        var parts = terms.map(\.part)
        if input.breathingRaised { parts.append(Part(name: "Breathing in your sleep", value: "above your usual", pull: -0.12, sign: .breathing)) }
        if input.temperatureRaised { parts.append(Part(name: "Wrist temperature", value: "above your usual", pull: -0.12, sign: .temperature)) }
        parts.sort { abs($0.pull) > abs($1.pull) }
        // Never Good when the athlete feels clearly worse than usual: their own answer counts more than the watch.
        let word = DayFacts.RecoveryWord.of(percent: percent, checkInZ: input.checkInZ)
        return Recovery(percent: percent, band: word == .good ? .high : word == .ok ? .medium : .low, parts: parts)
    }

    // MARK: Strain 0–10

    public struct Effort: Sendable, Equatable {
        public var minutes: Int
        /// 0–10 (session RPE); nil: not rated.
        public var rpe: Int?
        public var name: String
        /// The workout behind it, so its row can ask how hard it was (nil: practice or a game).
        public var sessionID: String?

        public init(minutes: Int, rpe: Int?, name: String, sessionID: String? = nil) {
            self.minutes = minutes
            self.rpe = rpe
            self.name = name
            self.sessionID = sessionID
        }
    }

    public struct Strain: Sendable, Equatable {
        /// 0.0–10.0, one decimal.
        public var value: Double
        /// minutes × effort, summed.
        public var load: Int
        public var minutes: Int
        public var parts: [Effort]
        /// Minutes counted as moderate because nobody rated them.
        public var unratedMinutes: Int

        public var word: String {
            // No entry isn't a rest day: the athlete may just not have logged it.
            if parts.isEmpty { return "Nothing logged" }
            return switch value {
            case ..<3: "A little"
            case ..<6: "Medium"
            case ..<8: "A lot"
            default: "Very much"
            }
        }

        /// Half or more of the minutes were never rated: only the minutes are known, so no word and no number stands for
        /// them (canon conflict 23: no made-up effort).
        public var mostlyUnrated: Bool { minutes > 0 && unratedMinutes * 2 >= minutes }

        /// What a page says: the word, or the minutes while nobody said how hard they were. nil: nothing logged.
        public var shown: String? { parts.isEmpty ? nil : mostlyUnrated ? tr("\(minutes) min") : word }

        public var text: String { String(format: "%.1f", value) }
    }

    /// The effort assumed for minutes nobody rated: moderate (Foster's session RPE 4–5). Said in the detail.
    public static let unratedEffort = 4
    /// Load where the curve reaches about 63 % of the scale: a 90-minute practice at 5 of 10.
    static let strainScale = 450.0

    /// Today's training as one 0–10 number: session RPE × minutes (Foster), summed over workouts, practice and games,
    /// on a saturating curve (so every extra hour counts less, like a body): 30 min easy ≈ 2, a 90-min practice at 7
    /// ≈ 7.5, two hard sessions ≈ 9+. Never a target: a rest day is a good 0.
    public static func strain(_ efforts: [Effort]) -> Strain {
        let counted = efforts.filter { $0.minutes > 0 }
        let load = counted.reduce(0) { $0 + $1.minutes * ($1.rpe ?? unratedEffort) }
        let value = 10 * (1 - exp(-Double(load) / strainScale))
        return Strain(value: (value * 10).rounded() / 10, load: load, minutes: counted.reduce(0) { $0 + $1.minutes },
                      parts: counted, unratedMinutes: counted.filter { $0.rpe == nil }.reduce(0) { $0 + $1.minutes })
    }

    /// Today's game, by the rule the twin's weekly load uses (`TwinInputBuilder`): the evening's minutes and effort first
    /// ("didn't play" is nothing, "part of it" never more than what the athlete said), else what the watch measured.
    /// nil: the game isn't rated and nothing measured it.
    public static func game(evening: (played: GameEvening.Played?, minutes: Int, rpe: Int?)?, watch: (minutes: Int, effort: Int)?) -> Effort? {
        let watch = watch.flatMap { $0.minutes > 0 ? $0 : nil }
        let measured = watch.flatMap { $0.effort > 0 ? $0.effort : nil }
        if let evening, evening.rpe != nil || evening.played == .benched {
            let minutes: Int
            switch evening.played {
            case .benched?: return nil
            case .part?: minutes = min(watch?.minutes ?? evening.minutes, evening.minutes)
            default: minutes = watch?.minutes ?? evening.minutes
            }
            return minutes > 0 ? Effort(minutes: minutes, rpe: evening.rpe ?? measured, name: "Game") : nil
        }
        return watch.map { Effort(minutes: $0.minutes, rpe: measured, name: "Game") }
    }

    // MARK: Muscle readiness 1–4

    public struct Muscle: Sendable, Equatable, Identifiable {
        public var region: GymRegion
        /// 1 = ready for hard work … 4 = just trained hard (owner, 2026-12-08: "1 = ready, 4 = most tired").
        public var score: Int
        public var reason: String
        /// False: nothing logged for it lately and nothing said, so it is unknown and never called ready (F072).
        public var known = true
        /// Days until it is ready again, when the engine names one.
        public var readyIn: Int?
        /// Its week is full (`WeekBalance.fullRegions`): the plan holds it back though it feels fresh (B232).
        public var weekFull = false
        /// The athlete said it is tired.
        public var told = false
        public var id: String { region.rawValue }

        public var label: String { Self.label(region) }

        public static func label(_ region: GymRegion) -> String {
            switch region {
            case .lower: "Legs"
            case .core: "Core"
            case .upper: "Upper body"
            }
        }

        public var word: String {
            switch score {
            case 1: "Ready"
            case 2: "Almost ready"
            case 3: "Tired"
            default: "Very tired"
            }
        }
    }

    /// Each region from how much of its rest has passed since its last hard session (the gym planner's own days:
    /// legs 72 h, upper 48 h, a rated Health workout's own days, a hard run or game on the legs), then its load:
    /// a region full for the week (`WeekBalance.fullRegions`) or still reported tired is at least 2 / 3.
    /// Core recovers within the day: trained today = 2, else 1. The owner's scale: 1 = ready … 4 = most tired.
    /// A region without a logged session in two weeks and without a word from the athlete is unknown (`known`).
    public static func muscles(_ history: GymHistory, full: Set<GymRegion> = [], tired: Set<GymRegion> = []) -> [Muscle] {
        [GymRegion.lower, .core, .upper].map { region in
            var score = 1
            var reason = "Rested"
            var known = history.daysSince[region].map { $0 < 14 } ?? false
            var readyIn: Int?
            let rest = history.recoveryDays(region)
            if let since = history.daysSince[region] {
                if rest <= 0 {
                    if since == 0 { score = 2; reason = "Trained today" }
                } else if since < rest {
                    score = tiredness(done: Double(since) / Double(rest))
                    let left = rest - since
                    readyIn = left
                    reason = left == 1 ? "Ready tomorrow" : tr("Ready in \(left) days")
                } else {
                    reason = since == 0 ? "Trained today" : since == 1 ? "Trained yesterday" : tr("Trained \(since) days ago")
                }
            }
            if region == .lower, let cardio = history.legCardio, cardio.holdsLegs {
                known = true
                let cardioScore = tiredness(done: Double(cardio.daysAgo) / Double(max(cardio.recoveryDays, 1)))
                readyIn = max(readyIn ?? 0, cardio.daysLeft)
                if cardioScore > score {
                    score = cardioScore
                    let left = cardio.recoveryDays - cardio.daysAgo
                    reason = left == 1 ? tr("\(cardio.activity) · ready tomorrow") : tr("\(cardio.activity) · ready in \(left) days")
                }
            }
            if full.contains(region), score < 2 { score = 2; reason = "A full week of sets" }
            if tired.contains(region), score < 3 { score = 3; reason = "You said they're tired" }
            if full.contains(region) || tired.contains(region) { known = true }
            if !known { reason = "Nothing logged lately" }
            return Muscle(region: region, score: score, reason: reason, known: known, readyIn: readyIn,
                          weekFull: full.contains(region), told: tired.contains(region))
        }
    }

    /// Share of the region's rest gone → 4 (just trained), 3, 2.
    static func tiredness(done: Double) -> Int { done < 0.34 ? 4 : done < 0.67 ? 3 : 2 }

    // MARK: Helpers

    static func clamp(_ z: Double) -> Double { min(max(z, -2.5), 2.5) }

    /// "7 h 40 min", "45 min".
    public static func hours(_ value: Double) -> String {
        let minutes = Int((value * 60).rounded())
        return minutes >= 60 ? "\(minutes / 60) h" + (minutes % 60 == 0 ? "" : tr(" \(minutes % 60) min")) : tr("\(minutes) min")
    }

    /// Lit dots of `count` for a 0…1 share (the owner's dotted bar: each dot one step).
    public static func dots(_ share: Double, of count: Int = 10) -> Int {
        min(count, max(0, Int((share * Double(count)).rounded())))
    }
}
