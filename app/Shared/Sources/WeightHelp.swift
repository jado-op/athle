import Foundation

/// Help with the first weight, and "too light / just right / too heavy" between sets (#40, CH17, decision 14).
/// Foundation only (harness: `WeightHelpTests`).
///
/// ATHLE never names a first number and never compares with others: it doesn't know how strong this athlete is.
public enum WeightHelp {
    /// THE COACH CONSTANT. A strength coach reads the first-weight rule before it ships (NP06, NP13). Until then this
    /// stays false: a new exercise with weight shows today's steppers with the effort line, and nothing asks how the
    /// weight was. Set it to true after the coach's OK; nothing else has to change.
    public static let isApprovedByCoach = false

    /// What the number on the stepper means.
    public enum Kind: String, Sendable, CaseIterable {
        case one, pair, bar, pin, plates, ball

        /// The small line under the number.
        public var meaning: String {
            switch self {
            case .one: "one dumbbell"
            case .pair: "each hand"
            case .bar: "bar and plates together"
            case .pin: "the number at the pin"
            case .plates: "all plates together"
            case .ball: "the ball"
            }
        }

        /// Said once, while the athlete gets the weight.
        public var find: String {
            switch self {
            case .one: "Take the lightest one. It should feel easy."
            case .pair: "Take the lightest pair. It should feel easy."
            case .bar: "Just the bar first. Ask what it weighs. Too heavy? Swap it."
            case .pin: "Put the pin at the top. It should feel easy."
            case .plates: "Start without plates. It should feel easy."
            case .ball: "Take the lightest one. It should feel easy."
            }
        }
    }

    /// One or two dumbbells is written by hand (`ExerciseSteps.pairs`); everything else follows from the equipment.
    public static func kind(slug: String, equipment: [String]) -> Kind? {
        let kit = Set(equipment)
        if kit.contains("barbell") || kit.contains("trap-bar") || kit.contains("landmine") || kit.contains("bumper-plates") { return .bar }
        if kit.contains("cable-machine") || kit.contains("lat-pulldown") || kit.contains("leg-curl-machine") { return .pin }
        if kit.contains("sled") || kit.contains("reverse-hyper") || kit.contains("weight-plate") { return .plates }
        if kit.contains("med-ball") { return .ball }
        if kit.contains("dumbbell") { return ExerciseSteps.pairs.contains(slug) ? .pair : .one }
        return nil
    }

    /// The equipment word in "one dumbbell" only fits a dumbbell.
    public static func meaning(_ kind: Kind, equipment: [String]) -> String {
        kind == .one && !equipment.contains("dumbbell") ? "one weight" : kind.meaning
    }

    // MARK: The answer between two sets

    public enum Answer: String, Sendable, CaseIterable {
        case tooLight, justRight, tooHeavy

        public var title: String {
            switch self {
            case .tooLight: "Too light"
            case .justRight: "Just right"
            case .tooHeavy: "Too heavy"
            }
        }
    }

    public struct Reply: Sendable, Equatable {
        /// The next set's weight; nil: leave the field open.
        public var weightKg: Double?
        public var steppedUp = false
        /// Never asked again for this exercise until the weight goes up.
        public var settled = false
        public var line: Line

        public enum Line: Sendable, Equatable {
            case same, about, stay, lighterOrFewer
        }
    }

    /// Whether ATHLE may go one step up inside this workout: the rule that sets the next workout's weight, asked with two
    /// perfect workouts behind it. Whatever stops a step there (open pain, an area easing back in, short sleep, a lighter
    /// week, an easier day, the first workouts after a break) stops it here too, so there is one rule, not two.
    public static func stepAllowed(dose: Dose, weightKg: Double, stepKg: Double, deload: Bool, shortSleep: Bool, firstAfterDeload: Bool,
                                   reduced: Bool, comeback: Bool, pain: PainProgression) -> Bool {
        guard dose.kind == "reps", weightKg > 0, !pain.holdsLoad else { return false }
        let target = dose.reps ?? 8
        let perfect = Array(repeating: LoggedSet(reps: target + 2, weightKg: weightKg), count: max(1, dose.sets))
        let next = ProgressionEngine.next(last: perfect, dose: dose, sessionRPE: 5, isYouth: true, stepKg: stepKg, deload: deload,
                                          previous: perfect, previousRPE: 5, shortSleep: shortSleep, firstAfterDeload: firstAfterDeload,
                                          reduced: reduced, comeback: comeback, pain: pain)
        return next?.state == .progress
    }

    /// Steps up one exercise may take inside one workout.
    public static func stepsPerWorkout(startingLevel: Bool) -> Int { startingLevel ? 1 : 2 }

    /// What an answer does to the next set. `lightest`: the lightest weight ATHLE has seen here is this one already.
    public static func reply(_ answer: Answer, weightKg: Double, stepKg: Double, allowed: Bool, stepsTaken: Int, startingLevel: Bool) -> Reply {
        switch answer {
        case .justRight:
            return Reply(weightKg: weightKg, settled: true, line: .same)
        case .tooLight:
            guard allowed, stepsTaken < stepsPerWorkout(startingLevel: startingLevel) else { return Reply(weightKg: weightKg, line: .stay) }
            return Reply(weightKg: weightKg + stepKg, steppedUp: true, line: .about)
        case .tooHeavy:
            // Two steps down, never below one step.
            let lower = max(stepKg, weightKg - 2 * stepKg)
            guard lower < weightKg - 0.01 else { return Reply(weightKg: nil, settled: true, line: .lighterOrFewer) }
            return Reply(weightKg: lower, settled: true, line: .about)
        }
    }

    /// The line that takes the question's place.
    public static func text(_ reply: Reply, reps: Int, weight: String?) -> String {
        switch reply.line {
        case .same: weight.map { tr("Next: \(reps) times · \($0)") } ?? tr("Next: \(reps) times")
        case .about: weight.map { tr("Next: about \($0). Take the closest one.") } ?? tr("Next: \(reps) times")
        case .stay: tr("Stay with this one today.")
        case .lighterOrFewer: tr("Take a lighter one, or do fewer.")
        }
    }

    /// Whether the question stands in this rest: a weight, another set of the same exercise to come, and not settled at
    /// this weight or a heavier one. Never while ATHLE may not add weight because of pain.
    public static func asks(weightKg: Double, setsLeft: Int, settledKg: Double?, pain: PainProgression) -> Bool {
        guard isApprovedByCoach, weightKg > 0, setsLeft > 0, !pain.holdsLoad else { return false }
        return settledKg.map { weightKg > $0 + 0.01 } ?? true
    }
}

/// "Just right" and "Too heavy" per exercise, so the question goes away. This phone only; a new key, nothing else reads it.
public enum WeightSettled {
    static let key = "live.weightSettled.v1"

    public static func kg(_ slug: String, _ defaults: UserDefaults = .standard) -> Double? {
        (defaults.dictionary(forKey: key) as? [String: Double])?[slug]
    }

    public static func set(_ kg: Double, for slug: String, _ defaults: UserDefaults = .standard) {
        var all = (defaults.dictionary(forKey: key) as? [String: Double]) ?? [:]
        all[slug] = kg
        defaults.set(all, forKey: key)
    }
}
