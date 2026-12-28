import Foundation

// The readiness rule on its own (phase 2.7, simulator fidelity): pure, Foundation-only, compiled into the app, the
// harness and the simulator, so the sim derives readiness exactly as the app does. `DailyLoop.readiness` forwards here.

/// Today's readiness in words — never a precise score.
public enum TodayReadiness: Int, Comparable, Sendable {
    case normal = 0, reduced = 1, recovery = 2

    public static func < (lhs: Self, rhs: Self) -> Bool { lhs.rawValue < rhs.rawValue }

    public var title: String {
        switch self {
        case .normal: "Normal"
        case .reduced: "Reduced"
        case .recovery: "Recovery Focus"
        }
    }

    /// The training adjustment it maps to (ReadinessApplier).
    public var band: ReadinessBand {
        switch self {
        case .normal: .green
        case .reduced: .amber
        case .recovery: .red
        }
    }

    init(_ band: ReadinessBand) {
        switch band {
        case .green: self = .normal
        case .amber: self = .reduced
        case .red: self = .recovery
        }
    }
}

/// What made today lighter, so the plan's words never name a check-in that wasn't made.
public enum ReadinessCause: String, Codable, Sendable, CaseIterable {
    case checkIn, pain, hardYesterday, hardWorkout, shortNight, maybeIll
}

/// The morning answers in plain terms (the check-in stores 1–5 scales).
public struct MorningAnswers: Sendable, Equatable {
    /// 1 poor … 5 great.
    public var sleepQuality: Int
    public var sleepHours: Double?
    /// 1 drained … 5 great.
    public var energy: Int
    /// 1 none … 5 high.
    public var soreness: Int
    /// 1 calm … 5 stressed.
    public var stress: Int

    public init(sleepQuality: Int, sleepHours: Double?, energy: Int, soreness: Int, stress: Int) {
        self.sleepQuality = sleepQuality
        self.sleepHours = sleepHours
        self.energy = energy
        self.soreness = soreness
        self.stress = stress
    }
}

/// Sleep a watch (or Health) measured: last night and the last three nights.
public struct MeasuredSleep: Sendable, Equatable {
    public var lastNight: Double?
    /// Average of the last three measured nights (nil: fewer than two).
    public var average: Double?

    public init(lastNight: Double?, average: Double?) {
        self.lastNight = lastNight
        self.average = average
    }
}

public enum ReadinessRule {
    /// Today's readiness and the one reason that decided it. The most careful
    /// of: the check-in against the athlete's own normal (after a week), the
    /// answers themselves (from day one), reported pain, and how hard
    /// yesterday was.
    public static func readiness(
        answers: MorningAnswers?, personalBand: ReadinessBand?, pain: PainReport?, yesterday: EveningSignal?,
        painFollowUp: PainReport? = nil, wearable: String? = nil, measuredSleep: MeasuredSleep? = nil
    ) -> (level: TodayReadiness, reason: String)? {
        decided(answers: answers, personalBand: personalBand, pain: pain, yesterday: yesterday, painFollowUp: painFollowUp,
                wearable: wearable, measuredSleep: measuredSleep).map { ($0.level, $0.reason) }
    }

    /// The same, with everything that asked for this level (not only the first).
    public static func decided(
        answers: MorningAnswers?, personalBand: ReadinessBand?, pain: PainReport?, yesterday: EveningSignal?,
        painFollowUp: PainReport? = nil, wearable: String? = nil, measuredSleep: MeasuredSleep? = nil
    ) -> (level: TodayReadiness, reason: String, causes: Set<ReadinessCause>)? {
        var candidates: [(level: TodayReadiness, reason: String, cause: ReadinessCause)] = []
        if let pain {
            let level: TodayReadiness = pain.involvesHead || pain.level != .little ? .recovery : .reduced
            candidates.append((level, "Because you reported pain, your training is reduced today.", .pain))
        }
        if let painFollowUp {
            candidates.append((.reduced, painFollowUpReason(painFollowUp), .pain))
        }
        if let wearable {
            candidates.append((.reduced, wearable, .hardWorkout))
        }
        // Sleep a watch measured counts for more than a guess (owner, 2026-11-19):
        // a really short night lightens the day on its own, and several short
        // nights in a row count as one more signal.
        if let measuredSleep, let hours = measuredSleep.lastNight, hours < 5 {
            candidates.append((.reduced, tr("Your watch measured \(SleepMath.label(hours)) of sleep, so today is a bit lighter."), .shortNight))
        }
        if let answers {
            var named: [String] = []
            let hours = measuredSleep?.lastNight ?? answers.sleepHours
            // A long but restless night is poor sleep, not short sleep.
            if (hours ?? 8) < 6 { named.append("short sleep") } else if answers.sleepQuality <= 1 { named.append("poor sleep") }
            let shortNights = (measuredSleep?.average ?? 9) < 6.5
            if answers.energy <= 1 { named.append("low energy") }
            if answers.soreness >= 5 { named.append("heavy soreness") }
            if answers.stress >= 5 { named.append("a lot of stress") }
            let flags = named.count
            if flags >= 2 {
                // Named by what actually showed up today.
                let list = PlanExplanation.list(named)
                candidates.append((.recovery, tr("\(list.prefix(1).uppercased() + list.dropFirst()) together: a recovery day helps you bounce back."), .checkIn))
            } else if flags == 1 || answers.soreness >= 4 || answers.energy <= 2 || shortNights {
                let reason = answers.soreness >= 4 ? "You're quite sore, so today is a bit lighter."
                    : (answers.energy <= 2 ? "Your energy is low, so today is a bit lighter."
                       : ((hours ?? 8) < 6 ? "Short sleep, so today is a bit lighter."
                          : shortNights ? "Your watch shows several short nights, so today is a bit lighter."
                          : "You're feeling the load, so today is a bit lighter."))
                candidates.append((.reduced, reason, .checkIn))
            } else {
                // Said back only what was answered: moderate soreness or stress changes nothing here, but it isn't "good".
                let good = answers.energy >= 4 && answers.sleepQuality >= 3 && answers.soreness <= 2 && answers.stress <= 3
                candidates.append((.normal, good ? "You're feeling good — train as planned."
                                                 : "Nothing in your check-in changes today's plan.", .checkIn))
            }
        }
        if let personalBand {
            let level = TodayReadiness(personalBand)
            if level > .normal {
                candidates.append((level, "Below your usual for this time of the season, so today is lighter.", .checkIn))
            }
        }
        if let yesterday, (yesterday.hardness ?? 0) >= 4 || (yesterday.body ?? 0) >= 3 {
            candidates.append((.reduced, "Yesterday was very hard, so today is a bit lighter.", .hardYesterday))
        }
        guard !candidates.isEmpty else { return nil }
        // The most careful wins; among equals, the first reason (pain first).
        let top = candidates.map(\.level).max() ?? .normal
        let deciding = candidates.filter { $0.level == top }
        return deciding.first.map { ($0.level, $0.reason, Set(deciding.map(\.cause))) }
    }

    public static func painFollowUpReason(_ report: PainReport) -> String {
        tr("You reported pain recently (\(report.areas.map { AppLanguage.t($0.title.lowercased()) }.joined(separator: ", "))), so today stays lighter until you tell us in the check-in that it's gone. If it comes back, stop and tell an adult.")
    }
}
