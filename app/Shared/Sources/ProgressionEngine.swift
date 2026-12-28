import Foundation

/// One set as it was logged, for working out the next target.
public struct LoggedSet: Sendable, Equatable {
    public var reps: Int?
    public var weightKg: Double?
    public var seconds: Int?

    public init(reps: Int? = nil, weightKg: Double? = nil, seconds: Int? = nil) {
        self.reps = reps
        self.weightKg = weightKg
        self.seconds = seconds
    }
}

/// Where an exercise is (Backend Knowledge System §14): progress follows
/// steady sessions, not the passing of time; pain pauses it.
public enum ProgressionState: String, Sendable, Equatable {
    case introduce, consolidate, progress, hold, pauseForReview, deload
}

/// What to aim for this time, and one short line saying why.
public struct ProgressionTarget: Sendable, Equatable {
    public var reps: Int?
    public var weightKg: Double?
    public var seconds: Int?
    public var note: String
    public var state: ProgressionState = .hold
}

/// Progressive overload, the conservative way: one variable steps up only
/// after two steady sessions in a row — every set reached the target and
/// neither session was maximal (RPE 9–10). One steady session consolidates;
/// missed reps hold; reported pain pauses progression. Bodyweight moves add
/// a rep, holds add five seconds. A deload week takes a little off.
/// A heavier weight is earned at one weight (T13): both sessions at the same working weight, on two days.
public enum ProgressionEngine {
    /// Weights this close are the same weight: a kg/lb switch and its rounding move one by up to about 0.2 kg, the
    /// smallest real step is 0.5 kg.
    static let sameWeightKg = 0.25

    /// The working weight of a workout: its heaviest set. Lighter sets around it are warm-ups or back-offs.
    static func workingWeight(_ sets: [LoggedSet]) -> Double { sets.compactMap(\.weightKg).max() ?? 0 }

    static func isSameWeight(_ a: Double, _ b: Double) -> Bool { abs(a - b) <= sameWeightKg }

    /// Whether the work was done at the working weight: all but one of the planned sets at least (as `steady` asks of the
    /// whole workout), so one heavy set after warm-ups doesn't count. No weight at all is bodyweight work.
    static func isDoneAtWorkingWeight(_ sets: [LoggedSet], planned: Int) -> Bool {
        let weight = workingWeight(sets)
        return weight <= 0 || sets.filter { isSameWeight($0.weightKg ?? 0, weight) }.count >= max(1, planned - 1)
    }

    /// Watch-measured short sleep holds the weight (Part 2, A27): the last three nights under 7 h on average, or last
    /// night under 6 h. Read by the live workout and the simulator alike.
    public static func shortSleep(lastNight: Double?, average: Double?) -> Bool {
        (average ?? 24) < 7 || (lastNight ?? 24) < 6
    }

    public static func next(
        last sets: [LoggedSet], dose: Dose, sessionRPE: Int?, isYouth: Bool, stepKg: Double, deload: Bool = false,
        previous: [LoggedSet]? = nil, previousRPE: Int? = nil, painInArea: Bool = false, shortSleep: Bool = false,
        maintain: Bool = false, learning: Bool = false, firstAfterDeload: Bool = false, reduced: Bool = false,
        comeback: Bool = false, pain: PainProgression = .none
    ) -> ProgressionTarget? {
        guard !sets.isEmpty else { return nil }
        func steady(_ sets: [LoggedSet], _ rpe: Int?) -> Bool {
            // A session stopped early (fewer than all but one of the planned sets) says nothing about the weight.
            guard (rpe ?? 7) <= 8, !sets.isEmpty, sets.count >= max(1, dose.sets - 1) else { return false }
            switch dose.kind {
            case "reps":
                let target = dose.reps ?? sets.compactMap(\.reps).max() ?? 8
                return sets.allSatisfy { ($0.reps ?? 0) >= target }
            case "time":
                let target = dose.seconds ?? 30
                return sets.allSatisfy { ($0.seconds ?? 0) >= target }
            default:
                return false
            }
        }
        let steadyNow = steady(sets, sessionRPE)
        // A new lifter (phase 2.4): the app can't see technique, so reps alone never add load — two steady
        // sessions still need the athlete's own effort answer for both, and the APRE jump below is off.
        let rated = !learning || (sessionRPE != nil && previousRPE != nil)
        // Both at the same working weight (T13): the first good session at a new weight was counted together with the last one
        // at the old weight, so every good session added a step. An unknown weight is never the same weight.
        let sameWeight = dose.kind != "reps" || previous.map {
            isSameWeight(workingWeight(sets), workingWeight($0)) && isDoneAtWorkingWeight(sets, planned: dose.sets)
                && isDoneAtWorkingWeight($0, planned: dose.sets)
        } == true
        let twoSteady = steadyNow && rated && sameWeight && previous.map { steady($0, previousRPE) } == true
        // APRE (Mann 2010, college athletes): two or more reps past the target on
        // the last set means the weight is clearly light — step up now. Only for
        // sets of 12 or fewer reps, where effort is judged well (Halperin 2022).
        let target0 = dose.reps ?? 8
        let clearlyLight = !learning && dose.kind == "reps" && steadyNow && target0 <= 12
            && (sets.last?.reps ?? 0) >= target0 + 2 && (sets.last?.weightKg ?? 0) > 0
            && isSameWeight(sets.last?.weightKg ?? 0, workingWeight(sets))
        // Short sleep this week: hold, don't add (Part 2, A27).
        // An area easing back in after pain (`PainReturn`: ten days, "weights you know, no new bests"): the lifts that load
        // it hold too, however many good sessions there were before the pain (stage 1C, N6).
        let painInArea = painInArea || pain.open
        let mayStep = !painInArea && !shortSleep && pain.easing == nil && !pain.earnedBefore
        // Keeping strength (in season, an experienced athlete; Phase 2.3): the weight holds and the
        // reps stay clean — no routine step up, no extra reps or seconds. A weight that is clearly
        // light still steps up: maintenance keeps the intensity (Rønnestad 2011, Bosquet 2007).
        // The first session after a lighter week goes back to the last normal week's weight: no step up yet.
        // A reduced session (phase 2.5: taper, the twin easing, a lighter ask) never steps up either.
        // Neither does the first time back after a break or an easing-in session (`TrainingDay.isComeback`, pain, illness):
        // the sessions that earned the step were before it.
        let mayBuild = mayStep && !maintain && !firstAfterDeload && !reduced && !comeback
        let keeping = "Keeping strength this phase: same weight, clean reps."
        // Why it doesn't step up: pain first, then not enough steady sessions.
        func holding(_ reps: Int?, _ kg: Double?, _ secs: Int?, _ same: String) -> ProgressionTarget {
            if pain.earnedBefore, !painInArea {
                return ProgressionTarget(reps: reps, weightKg: kg, seconds: secs,
                                         note: "Last time was before the pain: no step up yet. Go lighter if it feels heavy.", state: .hold)
            }
            if painInArea {
                return ProgressionTarget(reps: reps, weightKg: kg, seconds: secs,
                                         note: "Pain reported: no step up today. Stop if it hurts.", state: .pauseForReview)
            }
            if shortSleep, steadyNow {
                return ProgressionTarget(reps: reps, weightKg: kg, seconds: secs,
                                         note: "Short sleep lately: same as last time, clean reps. The step up waits.", state: .hold)
            }
            // Mostly warm-ups around one heavy set: not a session at that weight, so no promise of a step (T13).
            if steadyNow, dose.kind != "reps" || isDoneAtWorkingWeight(sets, planned: dose.sets) {
                return ProgressionTarget(reps: reps, weightKg: kg, seconds: secs,
                                         note: "Steady last time. One more steady session, then a step up.",
                                         state: previous == nil ? .introduce : .consolidate)
            }
            return ProgressionTarget(reps: reps, weightKg: kg, seconds: secs, note: same, state: .hold)
        }
        switch dose.kind {
        case "reps":
            let target = dose.reps ?? sets.compactMap(\.reps).max() ?? 8
            let weight = sets.compactMap(\.weightKg).max() ?? 0
            if let area = pain.easing, !painInArea, !deload {
                // The plan's reps, never more than before; the weight is a ceiling, not a target.
                let most = min(sets.compactMap(\.reps).min() ?? target, target)
                return ProgressionTarget(reps: weight > 0 ? target : most, weightKg: weight > 0 ? weight : nil, seconds: nil,
                                         note: easingNote(area, weight: weight > 0), state: .pauseForReview)
            }
            if weight > 0 {
                if deload {
                    return ProgressionTarget(reps: target, weightKg: rounded(weight * 0.9, step: stepKg), seconds: nil,
                                             note: "Deload week: a bit lighter on purpose.", state: .deload)
                }
                if twoSteady && mayBuild {
                    return ProgressionTarget(reps: target, weightKg: weight + stepKg, seconds: nil,
                                             note: "Two steady sessions in a row: one step heavier.", state: .progress)
                }
                if comeback, mayStep {
                    return ProgressionTarget(reps: target, weightKg: weight, seconds: nil,
                                             note: "Back after a break: last time's weight at most — go lighter if it feels heavy.", state: .hold)
                }
                if reduced, mayStep {
                    return ProgressionTarget(reps: target, weightKg: weight, seconds: nil,
                                             note: "Lighter day: last time's weight at most — go lighter if it feels heavy.", state: .hold)
                }
                if firstAfterDeload, mayStep {
                    return ProgressionTarget(reps: target, weightKg: weight, seconds: nil,
                                             note: "Back from the lighter week: your last normal weight.", state: .hold)
                }
                if clearlyLight && mayStep {
                    return ProgressionTarget(reps: target, weightKg: weight + stepKg, seconds: nil,
                                             note: "Two reps past the target last time: one step heavier.", state: .progress)
                }
                if maintain, mayStep, steadyNow {
                    return ProgressionTarget(reps: target, weightKg: weight, seconds: nil, note: keeping, state: .hold)
                }
                return holding(target, weight, nil, tr("Same weight: aim for \(target) on every set."))
            }
            let best = sets.compactMap(\.reps).min() ?? target
            if deload { return ProgressionTarget(reps: max(1, best - 2), weightKg: nil, seconds: nil, note: "Deload week: a few reps fewer.", state: .deload) }
            let cap = isYouth ? 15 : 20
            if twoSteady && mayBuild && best < cap {
                return ProgressionTarget(reps: best + 1, weightKg: nil, seconds: nil, note: "Two steady sessions: one more rep.", state: .progress)
            }
            return holding(max(best, target), nil, nil, "Match last time with clean reps.")
        case "time":
            let target = dose.seconds ?? 30
            let shortest = sets.compactMap(\.seconds).min() ?? target
            if let area = pain.easing, !painInArea, !deload {
                return ProgressionTarget(reps: nil, weightKg: nil, seconds: min(shortest, target), note: easingNote(area, weight: false), state: .pauseForReview)
            }
            if deload { return ProgressionTarget(reps: nil, weightKg: nil, seconds: max(10, shortest - 10), note: "Deload week: a bit shorter.", state: .deload) }
            if twoSteady && mayBuild && shortest < 90 {
                return ProgressionTarget(reps: nil, weightKg: nil, seconds: shortest + 5, note: "Two steady sessions: five seconds longer.", state: .progress)
            }
            return holding(nil, nil, max(shortest, 10), "Hold as long as last time.")
        default:
            return nil
        }
    }

    static func easingNote(_ area: PainArea, weight: Bool) -> String {
        // The place after a colon: pasted into the sentence it stayed English in six languages (B120).
        weight ? tr("Easing back in: \(area.title). Last time's weight at most. Not sure? Take less.")
               : tr("Easing back in: \(area.title). Nothing more than last time. Stop if it hurts.")
    }

    static func rounded(_ kg: Double, step: Double) -> Double {
        guard step > 0 else { return kg }
        return max(step, (kg / step).rounded() * step)
    }
}

/// One earlier session of an exercise, for choosing what progression reads.
public struct ProgressionSession: Sendable, Equatable {
    public var start: Date
    public var sets: [LoggedSet]
    public var rpe: Int?
    /// Done in a deload week (deliberately lighter).
    public var deload: Bool
    public init(start: Date, sets: [LoggedSet], rpe: Int?, deload: Bool) {
        self.start = start; self.sets = sets; self.rpe = rpe; self.deload = deload
    }
}

/// What progression reads (phase 2.5): the last two normal sessions. A deload week's sets were lighter on
/// purpose — never a sign the weight was too heavy, never the base for the next deload (0.9 × 0.9) or for the
/// week after.
public struct ProgressionReference: Sendable, Equatable {
    public var last: [LoggedSet]
    public var lastRPE: Int?
    public var previous: [LoggedSet]?
    public var previousRPE: Int?
    /// The most recent session was in a deload week: the next normal one goes back to `last`, no step up.
    public var firstAfterDeload: Bool
    /// When `last` was done.
    public var lastStart: Date = .distantPast
    /// When `previous` was done.
    public var previousStart: Date?

    /// What still counts after pain in an area the lift loads (stage 1C): steady sessions up to the day it was reported were
    /// earned before the pain, like the ones before a break (`isAfterBreak`). `heldBack`: the last time itself is one of them.
    public func since(pain day: Date?, calendar: Calendar = .current) -> (reference: ProgressionReference, heldBack: Bool) {
        guard let day, let after = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: day)) else { return (self, false) }
        var next = self
        if let start = previousStart, start < after { next.previous = nil; next.previousRPE = nil; next.previousStart = nil }
        return (next, lastStart < after)
    }

    /// Whether a break lies between the last time and today: 14 days or more without a strength day, the gap
    /// `TrainingDay.isComeback` uses. The easing-in sessions may have trained other lifts, so each lift asks for itself.
    public func isAfterBreak(strengthDays: [Date], today: Date, calendar: Calendar = .current) -> Bool {
        let first = calendar.startOfDay(for: lastStart), end = calendar.startOfDay(for: today)
        guard first < end else { return false }
        let days = Set(strengthDays.map { calendar.startOfDay(for: $0) }.filter { $0 > first && $0 < end }).union([first, end]).sorted()
        return zip(days, days.dropFirst()).contains { (calendar.dateComponents([.day], from: $0, to: $1).day ?? 0) >= 14 }
    }

    /// One day is one workout (T13): a copy of it, or one closed and started again, never earns a step by itself, and one
    /// carried on later counts as a whole. An exercise only named in a Health workout (no reps, no time) adds nothing to
    /// the day's real sets; alone it stays: done, but unknown.
    static func byDay(_ sessions: [ProgressionSession], calendar: Calendar) -> [ProgressionSession] {
        Dictionary(grouping: sessions.filter { !$0.sets.isEmpty }) { calendar.startOfDay(for: $0.start) }.values.compactMap { day in
            let inOrder = day.sorted { $0.start < $1.start }
            guard var whole = inOrder.last else { return nil }
            let sets = inOrder.flatMap(\.sets), measured = sets.filter { $0.reps != nil || $0.seconds != nil }
            whole.sets = measured.isEmpty ? sets : measured
            whole.rpe = inOrder.compactMap(\.rpe).max()
            return whole
        }
    }

    public static func from(_ sessions: [ProgressionSession], calendar: Calendar = .current) -> ProgressionReference? {
        let newestFirst = byDay(sessions, calendar: calendar).sorted { $0.start > $1.start }
        let normal = newestFirst.filter { !$0.deload }
        guard let last = normal.first ?? newestFirst.first else { return nil }
        let previous = normal.count > 1 ? normal[1] : nil
        return ProgressionReference(last: last.sets, lastRPE: last.rpe, previous: previous?.sets, previousRPE: previous?.rpe,
                                    firstAfterDeload: newestFirst.first?.deload == true && !normal.isEmpty, lastStart: last.start,
                                    previousStart: previous?.start)
    }
}

/// Deload weeks: in the building phases (off- and pre-season) every fifth
/// week is lighter, so the body catches up with the work. In season the
/// plan is already maintenance-sized.
public enum Deload {
    public static let cycleWeeks = 5

    /// Whether the week starting `weekStart` is a deload week, counting from
    /// the week the athlete started (`anchor`).
    public static func isDeloadWeek(weekStart: Date, anchor: Date, phase: SeasonPhase, calendar: Calendar = .current) -> Bool {
        guard phase == .offSeason || phase == .preSeason else { return false }
        let start = calendar.dateInterval(of: .weekOfYear, for: anchor)?.start ?? anchor
        let weeks = (calendar.dateComponents([.day], from: start, to: weekStart).day ?? 0) / 7
        return weeks > 0 && (weeks + 1) % cycleWeeks == 0
    }

    /// The deload dose: one set fewer (at least one), 40 % fewer jumps. The one formula, used by the engine's
    /// builder and by `apply` for workouts the engine didn't build.
    public static func lighter(_ dose: Dose) -> Dose {
        var dose = dose
        dose.sets = max(1, dose.sets - 1)
        if dose.kind == plyometricDoseKind, let contacts = dose.contacts { dose.contacts = max(1, contacts * 3 / 5) }
        return dose
    }

    /// A deload week for the sessions the engine didn't build (the athlete's own versions of a gym day, older
    /// packs): `lighter` on the work, the warm-up, mobility and cool-down whole. A session the engine decided is
    /// left as it is — the engine already applied the lighter week, or chose not to (a taper, a return after
    /// pain or illness already reduce it), so nothing is reduced twice (phase 2.5).
    public static func apply(to week: GeneratedWeek) -> GeneratedWeek {
        let sessions = week.sessions.map { session -> GeneratedSession in
            guard session.decision == nil else { return session }
            let items = session.items.map { item -> GeneratedPlannedItem in
                let whole: [SessionBlock] = [.prep, .mobility, .cooldown]
                if let block = item.block, whole.contains(block) { return item }
                var lighterItem = GeneratedPlannedItem(itemSlug: item.itemSlug, order: item.order, dose: Deload.lighter(item.dose), restSec: item.restSec,
                                                       rationale: item.rationale, quality: item.quality)
                lighterItem.block = item.block
                lighterItem.effort = item.effort
                lighterItem.origin = item.origin
                return lighterItem
            }
            let minutes = items.reduce(0) { $0 + PlanGenerator.estimatedMinutes(dose: $1.dose, restSec: $1.restSec) }
            var reduced = GeneratedSession(date: session.date, title: session.title, focusQualities: session.focusQualities,
                                           estimatedMinutes: minutes, items: items)
            reduced.slot = session.slot
            reduced.decision = session.decision
            reduced.explanation = session.explanation
            return reduced
        }
        return GeneratedWeek(phase: week.phase, weekStart: week.weekStart, sessions: sessions)
    }
}
