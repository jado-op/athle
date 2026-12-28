import Foundation

// Project Zero stage 1C (N5, N6): one gate for every way into a workout ATHLE guides. The rules themselves are the ones
// ATHLE already had (`PlanningRules`, `PainFilter`, `PainReturn`, the person-level limits in `ExerciseEligibility`); this
// file only makes sure each of them is asked again at the moment a workout is offered, started or carried on, wherever it
// came from. Nothing here is a diagnosis, a clearance or a new limit.

/// Why ATHLE doesn't guide training right now, in the words of the rule that decided.
public struct TrainingHold: Codable, Sendable, Equatable {
    public enum Reason: String, Codable, Sendable, CaseIterable {
        case headInjury, sick, strongPain, illness, backFromIllness
    }

    public var reason: Reason
    public var explanation: String
    /// Easy mobility stays open (the Workout tab's rule since V6): never after a head knock, on a sick day or with a lot of pain.
    public var allowsGentle: Bool

    public init(reason: Reason, explanation: String, allowsGentle: Bool) {
        self.reason = reason
        self.explanation = explanation
        self.allowsGentle = allowsGentle
    }
}

/// Who put the workout together, which decides what still has to be asked at the start.
public enum WorkoutSource: String, Sendable {
    /// ATHLE's engine: age, coaching and equipment were checked when it was built.
    case engine
    /// The athlete's own, a shared one or a single library exercise: nothing was checked for this athlete today.
    case own
    /// Set by the athlete's coach, who answers for its level. What hurts still comes first.
    case coach
}

/// A workout as it may be done now: what's left out and why, or that it can't be done at all.
public struct StartCheck: Sendable, Equatable {
    public var items: [GeneratedPlannedItem]
    /// Positions left out, with the rule behind each.
    public var leftOut: [Int: IneligibleReason] = [:]
    /// Training is held: this workout can't be started or carried on.
    public var hold: TrainingHold?
    /// Nothing that's still open may be done today (without a hold: every exercise loads what hurts, needs a coach…).
    public var nothingLeft: IneligibleReason?

    public var isBlocked: Bool { hold != nil || nothingLeft != nil }
    /// One calm sentence for the athlete.
    public var sentence: String? { hold?.explanation ?? nothingLeft?.sentence }
}

public enum TrainingGate {
    /// Owner decision 7: while sick nothing starts, stretching included. OFF until a doctor has read it (NP02); full workouts
    /// are closed either way.
    public static let sickClosesStretching = false

    /// The rules about the person's health, strictest first. Schedule rules (a game today, six days in a row) advise what
    /// ATHLE plans; whether they should also stop the athlete's own choice is a product question, not decided here.
    static let personRules: [(id: String, reason: TrainingHold.Reason, gentle: Bool)] = [
        (id: "SAFE-CONCUSSION-01", reason: .headInjury, gentle: false),
        (id: "SAFE-CHEST-03", reason: .strongPain, gentle: false),
        (id: "SAFE-PAIN-03", reason: .strongPain, gentle: false),
        (id: "SAFE-ILLNESS-02", reason: .illness, gentle: !sickClosesStretching),
        (id: "RETURN-ILLNESS-08", reason: .backFromIllness, gentle: true),
    ]

    /// Whether training is held, from the day's own evaluation and the "Sick / rest" status.
    public static func hold(_ evaluation: PlanningEvaluation, sickToday: Bool) -> TrainingHold? {
        let triggered = Set(evaluation.triggered.compactMap { $0.split(separator: "@").first.map(String.init) })
        var holds = personRules.filter { triggered.contains($0.id) }.map { rule in
            TrainingHold(reason: rule.reason, explanation: PlanningRules.all.first { $0.id == rule.id }?.explanation ?? "No added training today.",
                         allowsGentle: rule.gentle)
        }
        if sickToday { holds.append(TrainingHold(reason: .sick, explanation: "You're resting today, so there's no training.", allowsGentle: false)) }
        // The strictest wins; between equals the order above.
        return holds.first { !$0.allowsGentle } ?? holds.first
    }

    /// "Train as planned instead" / the full version of an easier day: offered only when choosing it would change something
    /// and nothing about health speaks against it. "Not sure if you're ill" keeps the day light whatever is tapped (S10).
    public static func offersFullVersion(illness: IllnessAnswer?, hurting: Set<PainArea>, easing: [PainArea: Int], backFromIllness: Bool,
                                         hold: TrainingHold?) -> Bool {
        (illness == nil || illness == .no) && hurting.isEmpty && easing.isEmpty && !backFromIllness && hold == nil
    }

    /// Easy movement: mobility, breathing and warm-up work with no landing and next to no effort. Unknown is never gentle.
    public static func isGentle(_ item: CatalogueItem?) -> Bool {
        guard let profile = item?.profile else { return false }
        return ["prep", "mobility", "recovery"].contains(profile.role) && profile.impact == 0 && profile.fatigue <= 1
    }

    /// The workout as it may be done now. `done` are positions already finished (history: never taken away).
    public static func check(_ items: [GeneratedPlannedItem], type: SessionType? = nil, source: WorkoutSource, hold: TrainingHold?,
                             hurting: Set<PainArea>, easing: [PainArea: Int], age: Int, trainsUnderCoach: Bool,
                             done: Set<Int> = [], catalogue: Catalogue) -> StartCheck {
        var result = StartCheck(items: items)
        // The engine's own recovery session is the "light movement" of the first two days back.
        let recovery = source == .engine && (type == .recovery || type == .mobility)
        if let hold {
            let gentle = !items.isEmpty && (recovery || items.allSatisfy { isGentle(catalogue.item($0.itemSlug)) })
            guard hold.allowsGentle, gentle else { result.hold = hold; return result }
        }
        for (position, planned) in items.enumerated() where !done.contains(position) {
            guard let item = catalogue.item(planned.itemSlug) else {
                // With pain or a hold, an exercise ATHLE doesn't know never counts as safe.
                if hold != nil || !hurting.isEmpty || !easing.isEmpty { result.leftOut[position] = .unknownProfile }
                continue
            }
            if let reason = refusal(item, source: source, hold: hold, recovery: recovery, hurting: hurting, easing: easing, age: age,
                                    trainsUnderCoach: trainsUnderCoach) {
                result.leftOut[position] = reason
            } else if source != .engine {
                result.items[position] = eased(planned, item: item, ramp: easing)
            }
        }
        let open = items.indices.filter { !done.contains($0) }
        if !open.isEmpty, open.allSatisfy({ result.leftOut[$0] != nil }) {
            // Pain names itself before anything else.
            let reasons = open.compactMap { result.leftOut[$0] }
            result.nothingLeft = [.pain, .painReturn].first { reasons.contains($0) } ?? reasons.first
        }
        return result
    }

    static func refusal(_ item: CatalogueItem, source: WorkoutSource, hold: TrainingHold?, recovery: Bool, hurting: Set<PainArea>,
                        easing: [PainArea: Int], age: Int, trainsUnderCoach: Bool) -> IneligibleReason? {
        if hold != nil, !isGentle(item), !(recovery && hold?.reason == .backFromIllness) { return .resting }
        if PainFilter.loads(item, areas: hurting) { return .pain }
        if let stage = PainReturn.stage(for: item, ramp: easing), PainReturn.tooHard(item, stage: stage.stage) { return .painReturn }
        guard source == .own else { return nil }
        if !trainsUnderCoach, item.isCoached { return .needsCoach }
        if item.minAge > age { return .tooYoung }
        if age < 13, item.planProfile.impact >= 3 { return .highImpactUnderThirteen }
        return nil
    }

    /// Whether a held day keeps `item` out of a workout that may go on (easy mobility while ill): only easy movement goes in (S2).
    public static func pickRefusal(_ item: CatalogueItem, hold: TrainingHold?) -> IneligibleReason? {
        guard let hold else { return nil }
        return hold.allowsGentle && isGentle(item) ? nil : .resting
    }

    /// The dose for an area easing back in, for work the engine didn't build (a swap, an addition, the athlete's own
    /// workout). The effort line marks it as eased, so carrying a workout on never takes a second set away.
    public static func eased(_ planned: GeneratedPlannedItem, item: CatalogueItem, ramp: [PainArea: Int]) -> GeneratedPlannedItem {
        guard ["primary", "secondary", "accessory", "power", "speed", "skill"].contains(item.planProfile.role),
              let stage = PainReturn.stage(for: item, ramp: ramp) else { return planned }
        let effort = PainReturn.effort(area: stage.area, stage: stage.stage)
        guard planned.effort != effort else { return planned }
        var next = planned
        next.dose.sets = PainReturn.dose(sets: planned.dose.sets, stage: stage.stage)
        next.effort = effort
        return next
    }
}

/// What pain does to the next weight (N6). The areas come from the athlete's own answers; whether a lift loads one is
/// `PainFilter`'s broad rule (muscles, joints, what the hands hold), so squats, one-sided lifts and lifts that only hold
/// the area count too. The app doesn't know left from right: both sides hold.
public struct PainProgression: Sendable, Equatable {
    /// Pain said today or not yet said gone: nothing steps up, whatever it loads.
    public var open: Bool
    /// The area this lift loads that is still easing back in.
    public var easing: PainArea?
    public var stage: PainReturn.Stage?
    /// The last day pain was reported in an area this lift loads: what was earned up to then isn't a reason to step up.
    public var lastPainDay: Date?
    /// The last time this lift was done is from before that day: it doesn't earn a step up (set by the caller).
    public var earnedBefore = false

    /// Nothing about pain changes this lift.
    public static let none = PainProgression(open: false, easing: nil, stage: nil, lastPainDay: nil)

    public static func of(_ item: CatalogueItem?, hurting: Set<PainArea>, easing ramp: [PainArea: Int], reports: [PainReturn.Report],
                          calendar: Calendar = .current) -> PainProgression {
        let loads: (PainArea) -> Bool = { area in
            guard PainReturn.ramps(area) else { return false }
            // An exercise ATHLE doesn't know counts as loading it.
            return item.map { PainFilter.loads($0, areas: [area]) } ?? true
        }
        let eased = ramp.filter { loads($0.key) && PainReturn.stage($0.value) != nil }
            .min { ($0.value, $0.key.rawValue) < ($1.value, $1.key.rawValue) }
        let day = reports.filter { $0.areas.contains(where: loads) }.map(\.day).max()
        return PainProgression(open: !hurting.isEmpty, easing: eased?.key, stage: eased.flatMap { PainReturn.stage($0.value) },
                               lastPainDay: day.flatMap { PainReturn.date($0, calendar) })
    }

    /// Whether ATHLE may put anything on top of the last time by itself.
    public var holdsLoad: Bool { open || easing != nil || earnedBefore }

    /// A planned amount never grows past the plan because of what was done before the pain.
    public func capped<T: Comparable>(_ previous: T?, plan: T?) -> T? {
        guard holdsLoad, let previous, let plan else { return previous }
        return min(previous, plan)
    }
}

/// Performance tests are all-out work ATHLE runs the clock for, so they ask the same gate (S5). Typing in a result that
/// already happened is never blocked.
public enum TestGate {
    /// The areas a test loads. One that isn't listed (most sports' own tests) counts as loading everything: with pain,
    /// unknown never means safe. "Somewhere else" can't be placed, so it holds every test, as it does every exercise.
    public static func areas(_ testID: String) -> Set<PainArea> {
        let legs: Set<PainArea> = [.back, .hip, .leg, .knee, .ankle, .other]
        switch testID {
        case "jump", "sprint10", "sprint30": return legs
        case "pushups", "plank": return [.neck, .shoulder, .chest, .arm, .back, .core, .other]
        default: return Set(PainArea.allCases).subtracting([.head])
        }
    }

    /// Nil: the test may be done. Otherwise why not, in the rule's own words. An area easing back in holds it for all ten
    /// days ("no max sprints, no new bests").
    public static func refusal(_ testID: String, hold: TrainingHold?, hurting: Set<PainArea>, easing: [PainArea: Int]) -> StartCheck? {
        if let hold { return StartCheck(items: [], hold: hold) }
        let loads = areas(testID)
        if !loads.isDisjoint(with: hurting) { return StartCheck(items: [], nothingLeft: .pain) }
        if easing.contains(where: { loads.contains($0.key) && PainReturn.stage($0.value) != nil }) { return StartCheck(items: [], nothingLeft: .painReturn) }
        return nil
    }
}

/// Being sick when a head injury pauses all training. The pause never ends the illness: it is noted and in force again once a
/// doctor has cleared the athlete, until its own last day (nil: until the athlete says they are well).
public struct IllnessDuringPause: Codable, Equatable, Sendable {
    public var from: Date
    /// Last day, inclusive.
    public var until: Date?

    public init(from: Date, until: Date?) {
        self.from = from
        self.until = until
    }

    /// Said twice (before the pause and during it): the longer one counts, an open end is the longest.
    public static func joined(_ one: IllnessDuringPause?, _ other: IllnessDuringPause?) -> IllnessDuringPause? {
        guard let one, let other else { return one ?? other }
        let until: Date? = if let a = one.until, let b = other.until { max(a, b) } else { nil }
        return IllnessDuringPause(from: min(one.from, other.from), until: until)
    }
}

/// The Watch on its own: pain said on the wrist counts there at once, before the phone has answered.
public enum WatchGate {
    public struct Start: Equatable, Sendable {
        /// Positions that load what hurts.
        public var leftOut: Set<Int>
        /// Set when nothing may be started here.
        public var blocked: String?
    }

    /// Pain said on this Watch: where, when, and whose Watch it was then (nil: no plan had arrived yet).
    public struct Report: Equatable, Sendable {
        public var areas: Set<PainArea>
        public var at: Double
        public var athlete: String?

        public init(areas: Set<PainArea>, at: Double, athlete: String?) {
            self.areas = areas
            self.at = at
            self.athlete = athlete
        }
    }

    public enum Standing: Sendable { case open, filed, someoneElse }

    /// What a kept report still means under the plan that's here now (S3). `athletes`: every id the plan's athlete has had on
    /// this phone (signing in gives a guest a new one); nil: no plan. Only `open` counts, the other two are deleted.
    public static func standing(_ report: Report, athletes: [String]?, acknowledged: Double?) -> Standing {
        if let athlete = report.athlete, let athletes, !athletes.contains(athlete) { return .someoneElse }
        return (acknowledged ?? 0) >= report.at ? .filed : .open
    }

    /// What stays of a kept report when the phone logged out and this Watch forgets everything else: pain the phone doesn't have
    /// yet, with the name of the athlete who said it, so that only they get it back (`standing`). `athlete`: whose plan was here.
    public static func afterLogOut(_ report: Report, athlete: String?) -> Report? {
        guard let owner = report.athlete ?? athlete else { return nil }
        return Report(areas: report.areas, at: report.at, athlete: owner)
    }

    /// Whether the plan that just arrived belongs to somebody else than the last one here: their "I'm sick" isn't this athlete's.
    public static func isNewAthlete(last: String?, athletes: [String]) -> Bool {
        last.map { !athletes.contains($0) } ?? false
    }

    /// Whether an open report is sent to the phone again. One without a name only for two days: later nobody can say whose it was.
    public static func resends(_ report: Report, now: Double) -> Bool {
        report.athlete != nil || now - report.at < 2 * 86_400
    }

    /// On the phone: whether a message from the Watch belongs to the athlete who is here now. `athletes` nil: this phone hasn't
    /// sent a plan since the update; empty: logged out, nobody is here.
    public static func accepts(from athlete: String?, athletes: [String]?) -> Bool {
        guard let athletes else { return true }
        guard !athletes.isEmpty else { return false }
        return athlete.map { athletes.contains($0) } ?? true
    }

    /// `loads`: per exercise the areas it loads, worked out on the phone (nil from an older phone build: unknown).
    /// `reported` / `reportedAt`: pain said on this Watch; `acknowledged`: the newest such report the phone's plan includes.
    public static func start(loads: [[String]?], hold: TrainingHold?, reported: Set<PainArea>, reportedAt: Double?, acknowledged: Double?) -> Start {
        if let hold, !hold.allowsGentle || loads.isEmpty { return Start(leftOut: [], blocked: hold.explanation) }
        guard let reportedAt, !reported.isEmpty, (acknowledged ?? 0) < reportedAt else { return Start(leftOut: [], blocked: nil) }
        if let reason = stopReason(reported) { return Start(leftOut: [], blocked: reason) }
        let out = leftOut(loads: loads, areas: reported)
        return Start(leftOut: out, blocked: out.count == loads.count ? "Everything in this workout loads the area that hurts. Leave it for today." : nil)
    }

    /// Said during a workout on the Watch, the head or the chest ends it at once, as on the phone (`LiveGuide`).
    public static func endsWorkout(_ area: PainArea) -> Bool { stopReason([area]) != nil }

    /// Whether a workout running on the Watch stops for a plan that just arrived (S7): held without easy movement, or held and
    /// not (any more) the workout the phone has for today — the same question as before a start.
    public static func stopsRunning(hold: TrainingHold?, plan: [String], running: [String]) -> Bool {
        guard let hold else { return false }
        return !hold.allowsGentle || plan.isEmpty || !Set(running).isSubset(of: plan)
    }

    /// Why nothing more is trained here after pain said on this Watch, before the phone has answered: at the next start and in
    /// the workout that is running (nil: only what loads it is left out).
    public static func stopReason(_ reported: Set<PainArea>) -> String? {
        if reported.contains(.head) { return "Training is paused until a doctor clears you." }
        // Chest pain holds at any level here too (SAFE-CHEST-03).
        if reported.contains(.chest) { return "Chest pain needs checking. Tell an adult now. No training today." }
        return nil
    }

    public static func leftOut(loads: [[String]?], areas: Set<PainArea>) -> Set<Int> {
        Set(loads.indices.filter { position in
            guard let known = loads[position] else { return true }
            return areas.contains { known.contains($0.rawValue) }
        })
    }

    /// The areas an exercise loads, for the Watch's copy of the plan.
    public static func areas(_ item: CatalogueItem?) -> [String] {
        PainArea.allCases.filter { area in item.map { PainFilter.loads($0, areas: [area]) } ?? true }.map(\.rawValue)
    }
}
