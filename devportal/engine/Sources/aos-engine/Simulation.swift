import Foundation

// MARK: - Long-term athlete simulation (Workout Intelligence & Simulation Lab)
//
// Advances an isolated clock day by day and asks the app's real engine what
// this athlete does today: `PlanningRules` (the safety gate), `PlanGenerator`
// + `Deload` + `TaperApplier` + `WeekPlacement` (the week's gym days),
// `TwinAgent` (only ever eases), `PainReturn`, `GymAdvisor`, `SessionPlanner`
// and `SessionBuilder` — the same Foundation files the app compiles. Each day
// inherits what happened before it: logged sets, practices, games, pain
// reports, outside workouts.
//
// What is NOT the app's code: the few lines that read the app's stores
// (SwiftData sessions, check-ins, the schedule) and turn them into those
// engine inputs. They live in `SimDay.trainingDay` / `simHistory` / `simKit`
// below, each mirroring a named app function line for line, so the
// simulator's inputs match what `TodayEngine` would hand the engine. A change
// to `TodayEngine.trainingDay`, `TodayEngine.kit`, `TodayEngine.load(of:)` or
// `GymHistoryBuilder.history` must be mirrored here (docs/ENGINE-AUDIT.md).
//
// Everything here is synthetic: fictional athletes, invented schedules, and
// performance responses (reps reached, effort) that only exercise the
// progression logic. Nothing is a prediction of real adaptation.

// MARK: Request

struct SimAthlete: Codable {
    var id: String
    var name: String?
    var sport: String
    var position: String?
    var format: String?
    var age: Int
    var experience: String           // beginner | intermediate | experienced | unsure (asked, "Not sure")
    var equipment: String            // fullGym | home | bodyweight
    /// Room the athlete confirmed (owner Q21): run | jump | throw. nil: a full gym's athlete confirmed all three,
    /// a home or bodyweight athlete none (unknown is never read as available).
    var spaces: [String]?
    var goals: [String]?
    var trainsUnderCoach: Bool?
    var sessionsPerWeek: Int?        // the athlete's own say (nil: the engine's)
    var availableMinutes: Int?       // minutes per session the athlete has (nil: not set)
    var gymLength: Int?              // the athlete's usual gym length 30 | 60 | 90 (nil: the advisor's)
    var usualSleep: Double?          // hours, default 8
    /// Somebody who starts with ATHLE on `joinDay` (default 0): the first-days rules apply (`StarterRules`). nil: an athlete ATHLE
    /// has known for a while, for whom none of them does.
    var newcomer: Bool?
    var joinDay: Int?
    /// The day the athlete says when their season is; nil: known from the start.
    var seasonKnownDay: Int?
    var notes: String?
}

struct SimSchedule: Codable {
    var practiceDays: [Int]                     // weekdays 1 = Monday … 7 = Sunday
    var practiceIntensity: [String: String]?    // weekday → light | normal | hard
    var gameDays: [Int]?                        // weekly game weekdays
    var noGamesWeeks: [Int]?                    // weeks (0-based) without the weekly game
    var seasonStartDay: Int                     // relative to day 0
    var seasonEndDay: Int
    /// Long runs (stage 3B). The season the app has stored from `from` on: the app keeps one, so a new season counts only from
    /// the day the athlete enters it. nil: the one above, for good.
    var seasons: [SimSeason]?
    /// Long runs: another practice week from `from` on (a new school year, club or coach).
    var changes: [SimScheduleChange]?
}

struct SimSeason: Codable { var from: Int; var start: Int; var end: Int }
struct SimScheduleChange: Codable { var from: Int; var practiceDays: [Int]; var practiceIntensity: [String: String]? }

/// How the invented athlete answers a session (stage 3B). Assumptions about a person, never a claim about training effects:
/// a hidden strength per lift that rises with training done and slowly falls without it, repetitions possible at a weight by
/// Epley's formula, a good or bad day by chance. Off (nil): every set reaches its target, as in every shorter scenario.
struct SimResponse: Codable {
    var seed: Int
    /// First weight as a share of the most the athlete could lift for the target repetitions.
    var firstWeight: Double
    /// Strength gained in the long run at full training (0.4 = +40 %), reached slowly.
    var gain: Double
    /// Day-to-day spread of strength (0.03 = 3 %).
    var spread: Double
    /// Chance that a planned session happens, that the athlete rates it, and that a set's weight is written down.
    var attends: Double
    var rates: Double
    var logsWeight: Double
    /// Drops the weight by 10 % on their own after this many sessions in a row with missed reps (nil: never, follows the app).
    var lowersAfter: Int?
    /// The heaviest weight the athlete owns (nil: no limit).
    var heaviestKg: Double?
}

/// One lift in a long run: what the app asked for and what the invented athlete did.
struct SimLift: Codable {
    var slug: String
    var name: String
    var asked: Double?       // kg the app prescribed; nil = bodyweight
    var used: Double?        // kg the athlete used
    var target: Int
    var reps: [Int]
    var rpe: Int?
    var state: String?       // the progression rule's own word
    var limit: Double        // hidden: the most this athlete could do for the target today (kg, or reps without weight)
}

struct SimEvent: Codable {
    var day: Int
    var until: Int?          // inclusive; nil = that day only
    var kind: String
    var area: String?
    var level: String?
    var intensity: String?
    var minutes: Int?
    var to: Int?
    var effort: Int?
    var value: String?
    var announced: Int?      // the day the athlete learns of it (games); nil = known from the start
    var resolved: Int?       // pain: the day the athlete says it's gone (nil: never said)
}

struct SimRequest: Codable {
    var athlete: SimAthlete
    var schedule: SimSchedule
    var days: Int
    var seed: String?
    var events: [SimEvent]?
    var title: String?
    var focus: String?       // what this scenario is meant to test
    /// Checker self-test only (devportal/sim/selftest): a deliberate fault put into the engine's output before the
    /// checks run, and the rules that must catch it. A check that misses its own fixture fails the suite.
    var inject: [SimInjection]?
    var expect: [String]?
    /// Long runs (stage 3B): the invented athlete's behaviour.
    var response: SimResponse?
}

// MARK: Output

struct SimInjection: Codable {
    var day: Int
    var kind: String         // item (add an exercise) | session (mark the day trained) | ramp (an easing area) | minutes | sets | load
                             // | setsUp (main lifts not reduced) | complete (a partial day logged as all done) | unprofiled
    var slug: String?
    var area: String?
    var rampDay: Int?
}

struct SimItem: Codable {
    var slug: String
    var name: String
    var block: String
    var dose: String
    var sets: Int
    var restSec: Int
    var effort: String?
    var rationale: String
    var quality: String
    var pattern: String
    var role: String
    var group: String
    var lower: Bool
    var upper: Bool
    var fatigue: Int
    var impact: Int
    var technique: Int
    var load: Double?        // synthetic working load (kg) the progression engine set, nil = bodyweight/time
    /// Prescribed (`sets`) vs performed (part D.20): sets the synthetic athlete really did (0 when skipped, declined or
    /// stopped early) and how many of them fell short of the target reps. A set is an exposure, never an adaptation.
    var performedSets: Int = 0
    var setsShortOfTarget: Int = 0
    /// The item has an authored `ExerciseProfile` (false: the engine guessed one from its qualities).
    var profiled: Bool = true
    /// Ground contacts in one prescribed set (Phase 2.7 landing accounting): a contacts dose's contacts, or the reps of a
    /// jump- or landing-group exercise dosed in reps; doubled when the dose is per side. 0 for everything else.
    var contactsPerSet: Int = 0
    /// Repetitions in one prescribed set (reps doses only, doubled when per side); nil for time, distance and contacts.
    var repsPerSet: Int? = nil
    /// The item has a fast-work type (`PowerType.of`): false for an item in a power or speed block that no type covers.
    var fastType: Bool = false
}

struct SimDayOut: Codable {
    var day: Int
    var date: String
    var weekday: String
    var week: Int
    var phase: String
    var practice: String?
    var game: Bool
    var keyEvent: Bool
    var events: [String]
    var plannedGymDay: Bool
    var gate: String
    var gateRules: [String]
    var sessionType: String?
    var mobilityPurpose: String?
    var title: String?
    var minutesEngine: Int?
    var minutesRealistic: Int?
    /// The engine's own time breakdown (`SessionDuration`, phase 2.5); `minutesRealistic` stays the independent check.
    var duration: SessionDuration? = nil
    var durationTarget: Int?
    var reasons: [String]
    var avoid: [String]
    var legBudget: Int?
    var gymFocus: String?
    var gymLength: Int?
    var advisor: String?
    var conditioning: String?
    var conditioningMinutes: Int
    var items: [SimItem]
    var performed: Bool
    var painAreas: [String]
    var painReturn: [String: Int]
    var twin: [String]
    var readiness: String
    var deloadWeek: Bool
    var progression: [String]
    /// A planned gym session the week placement took out, and why (e.g. NO_DAY_OFF_LEFT).
    var removedSession: String? = nil
    /// Why the session exists (`TrainingIntent`) and its one objective (`SessionPurpose`), Phase 2.3.
    var intent: String? = nil
    var purpose: String? = nil
    /// A synthetic behaviour variant that changed what was done: skipped, declined, partial, missed reps.
    var behaviour: String? = nil
    /// Long runs only: the loaded and bodyweight main lifts, asked and done.
    var lifts: [SimLift]? = nil
}

struct SimFinding: Codable {
    var dimension: String    // safety | scheduleFit | exerciseSuitability | progression | balance | fatigue | conditioning | mobility | feasibility | explainability | adaptability | continuity
    var severity: String     // fail | warn | info
    var rule: String
    var day: Int?
    var message: String
}

struct SimWeek: Codable {
    var week: Int
    var practices: Int
    var games: Int
    var sessions: [String: Int]
    var minutes: Int
    var heavyLowerSessions: Int
    var lowerStrengthSets: Int
    var upperPushSets: Int
    var upperPullSets: Int
    var trunkSets: Int
    var powerSets: Int
    var sprintItems: Int
    /// Ground contacts performed (Phase 2.7 definition): `contactsPerSet × performedSets` over every item.
    var landings: Int
    /// The Phase 2.6 formula, kept only so old tables can be reproduced: jump-group items × performed sets × 5.
    var landingsV26: Int = 0
    /// Sprint efforts performed: a sprint-group item's reps × performed sets, or one effort per set for time/distance doses.
    var sprintEfforts: Int = 0
    /// Throws performed: a throw-group item's reps × performed sets (one per set when not dosed in reps).
    var throwReps: Int = 0
    /// Performed sets in the power block whose exercise has no fast-work type: kept visible, never dropped.
    var fastUnclassifiedSets: Int = 0
    /// Performed sets of exercises with no authored profile (the engine guessed one).
    var unprofiledSets: Int = 0
    var supplementalConditioningMinutes: Int
    var practiceConditioningScore: Int
    var mobilityItems: Int
    var qualities: [String: Int]
    /// Internal development accounting (`WeekDevelopment`): quality → status. Never athlete-facing.
    var development: [String: String] = [:]
    /// Qualities marked "development required" that got no exposure this week (a review question, not an instruction).
    var requiredWithoutExposure: [String] = []
    /// The same accounting as it looked on the week's first morning (part D.19): the schedule, the games and events
    /// announced by then, the deload plan and that morning's restrictions — nothing that happened later.
    var developmentPlanned: [String: String] = [:]
    /// Qualities whose status the week changed, "quality: planned → happened" (pain, illness, a cancelled practice, a late taper).
    var developmentChanged: [String] = []
    /// Planned gym sessions the week placement removed, with their reasons.
    var removedSessions: [String] = []
    /// Phase 2.3 accounting. Supplemental conditioning by what it trains: aerobic base / tempo → aerobic,
    /// repeated sprints / anaerobic → repeated effort, aerobic power → both, recovery → neither.
    var aerobicMinutes: Int = 0
    var repeatedEffortMinutes: Int = 0
    /// Sessions by intent (develop / maintain / reduced / returning), sets by role.
    var intents: [String: Int] = [:]
    var primarySets: Int = 0
    var accessorySets: Int = 0
    /// Minutes of the available window left unused (durationTarget − built minutes), summed: a limit, not a goal.
    var unusedMinutes: Int = 0
    /// Prescribed vs performed (D.20). The set counts above are performed sets; these keep the plan beside them.
    var prescribedSets: Int = 0
    var performedSets: Int = 0
    var setsShortOfTarget: Int = 0
    /// Performed sets of fast work by type (D.21, `PowerType`): acceleration, vertical, rotational…
    var powerTypes: [String: Int] = [:]
    /// Phase 2.6 (part B): the same sets split by how they were met — `direct` trains the quality, `preparation`
    /// (warm-up drills: A-skips, wall drills, prep-role hops) only prepares it. `powerTypes` stays the sum, so
    /// older reports compare; development exposure reads only direct sets.
    var powerTypesDirect: [String: Int] = [:]
    var powerTypesPreparation: [String: Int] = [:]
    /// Direct fast-work sets by family (speed / power / movement / conditioning).
    var fastFamilies: [String: Int] = [:]
}

struct SimResult: Codable {
    var id: String
    var title: String?
    var focus: String?
    var athlete: SimAthlete
    var engine: String
    var synthetic: String
    var days: [SimDayOut]
    var weeks: [SimWeek]
    var findings: [SimFinding]
    var dimensions: [String: String]   // dimension → pass | warn | fail (never one combined score)
    var exerciseCounts: [String: Int]
    var anchors: [String: [String]]    // 4-week block → anchor lifts used
    var loads: [String: [Double]]      // lift → prescribed synthetic loads over time
}

// MARK: Simulated athlete state (isolated: nothing touches real data)

private struct LoggedSetSim {
    var slug: String
    var setIndex: Int
    var reps: Int?
    var weightKg: Double?
    var seconds: Int?
    var contacts: Int?
}

private struct LoggedSessionSim {
    var day: Int
    var sets: [LoggedSetSim]
    var rpe: Int?
    var minutes: Int
    var health: String?      // a Health workout without sets ("Run", "Ride"): conditioning, leg load
    var told: String?        // an outside gym session the athlete told ATHLE about: legs | upper | full
}

private struct LiftState {
    var weight: Double?
    var reps: Int?
    /// Every logged session of this lift (mirrors `LiveSessionView.prefill`, which reads them from SwiftData).
    var history: [ProgressionSession] = []
}

private let simCalendar: Calendar = {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: "UTC")!
    c.firstWeekday = 2
    return c
}()

/// Day 0 of every simulation: a Monday, far from today, so nothing real is near.
private let simStart: Date = simCalendar.date(from: DateComponents(year: 2031, month: 1, day: 6))!

private func dayDate(_ d: Int) -> Date { simCalendar.date(byAdding: .day, value: d, to: simStart)! }
private func dayKey(_ d: Int) -> String {
    let c = simCalendar.dateComponents([.year, .month, .day], from: dayDate(d))
    return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
}
private func weekday(_ d: Int) -> Int { ((d % 7) + 7) % 7 + 1 }  // day 0 = Monday = 1

private let weekdayNames = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]

final class Simulator {
    let req: SimRequest
    let athlete: SimAthlete
    let sport: SportInfo?
    /// The experience setting on the simulated day (`experienceChange`: the athlete changes it in Me).
    private var experience: TrainingExperience
    let events: [SimEvent]
    let birthDate: Date
    /// The season the app has stored on the simulated day.
    private var seasonStart: Date
    private var seasonEnd: Date

    private var sessions: [LoggedSessionSim] = []
    private var painReports: [PainReturn.Report] = []
    private var lifts: [String: LiftState] = [:]
    private var loadsOut: [String: [Double]] = [:]
    private var anchorsOut: [String: Set<String>] = [:]
    private var goals: [Capacity]
    private var findings: [SimFinding] = []
    private var out: [SimDayOut] = []

    init(_ req: SimRequest) {
        self.req = req
        athlete = req.athlete
        sport = catalogue.sportsBySlug[req.athlete.sport] ?? allSportsBySlug[req.athlete.sport]
        events = req.events ?? []
        birthDate = simCalendar.date(byAdding: .day, value: -(req.athlete.age * 365 + 120), to: simStart)!
        // The one level function the app uses (`TodayEngine.experience(of:)`).
        experience = TrainingExperience.level(answer: TrainingExperience(rawValue: req.athlete.experience), unsure: req.athlete.experience == "unsure",
                                              birthDate: birthDate, today: simStart, hasTrained: req.athlete.newcomer != true, calendar: simCalendar)
        seasonStart = dayDate(req.schedule.seasonStartDay)
        seasonEnd = dayDate(req.schedule.seasonEndDay)
        goals = (req.athlete.goals ?? []).compactMap(Capacity.fromGoal)
    }

    // MARK: Long runs (stage 3B)

    private func experience(on d: Int) -> TrainingExperience {
        events.filter { $0.kind == "experienceChange" && $0.day <= d }.last.flatMap { TrainingExperience(rawValue: $0.value ?? "") }
            ?? TrainingExperience(rawValue: athlete.experience) ?? .intermediate
    }
    private func age(on d: Int) -> Int { PlanGenerator.ageInYears(birthDate: birthDate, now: dayDate(d), calendar: simCalendar) }
    private func setting(_ kind: String, on d: Int) -> SimEvent? { events.filter { $0.kind == kind && $0.day <= d }.last }
    private func minutes(_ d: Int) -> Int? { setting("minutesChange", on: d)?.minutes ?? athlete.availableMinutes }
    private func gymDays(_ d: Int) -> Int? { setting("gymDaysChange", on: d).flatMap { Int($0.value ?? "") } ?? athlete.sessionsPerWeek }
    private func practiceWeek(_ d: Int) -> (days: [Int], intensity: [String: String]?) {
        guard let change = req.schedule.changes?.last(where: { $0.from <= d }) else { return (req.schedule.practiceDays, req.schedule.practiceIntensity) }
        return (change.practiceDays, change.practiceIntensity)
    }
    private func season(on d: Int) -> (start: Date, end: Date) {
        guard let s = req.schedule.seasons?.last(where: { $0.from <= d }) else { return (dayDate(req.schedule.seasonStartDay), dayDate(req.schedule.seasonEndDay)) }
        return (dayDate(s.start), dayDate(s.end))
    }

    /// Repeatable chance: the same seed, day and question always give the same number, whatever the engine did before.
    private func chance(_ d: Int, _ what: String) -> Double {
        var h: UInt64 = 14_695_981_039_346_656_037
        for byte in "\(req.response?.seed ?? 0)|\(d)|\(what)".utf8 { h = (h ^ UInt64(byte)) &* 1_099_511_628_211 }
        h ^= h >> 33; h = h &* 0xff51_afd7_ed55_8ccd; h ^= h >> 33; h = h &* 0xc4ce_b9fe_1a85_ec53; h ^= h >> 33
        return Double(h >> 11) / Double(1 << 53)
    }
    private func normal(_ d: Int, _ what: String) -> Double { (0..<12).reduce(-6.0) { $0 + chance(d, "\(what)#\($1)") } }

    /// 0 … 1: how much of the assumed long-run gain is there. Rises with strength days done, fades slowly after two weeks without.
    private var trained = 0.0
    private var lastStrengthDay = 0
    /// Per lift: sessions in a row with missed reps.
    private var missing: [String: Int] = [:]

    /// The most this athlete could do for one repetition (kg), or repetitions without weight. Invented.
    private func strength(_ slug: String, _ p: ExerciseProfile, loaded: Bool) -> Double {
        let r = req.response!
        let own = 0.85 + 0.3 * chance(0, "own|\(slug)")
        let grown = 1 + r.gain * trained
        if !loaded { return (experience(on: 0) == .beginner ? 9 : experience(on: 0) == .experienced ? 18 : 13) * own * (1 + 2 * r.gain * trained) }
        let eight = startingLoad(p, age: athlete.age) * 1.6
        return eight * (1 + 8 / 30.0) * own * grown
    }

    /// The repetitions of each set, with the weight used: what the invented athlete manages today.
    private func perform(_ d: Int, _ slug: String, _ p: ExerciseProfile, sets: Int, target: Int, kg: Double?) -> (reps: [Int], left: Double, limit: Double) {
        let r = req.response!, most = strength(slug, p, loaded: kg != nil)
        let today = most * (1 + r.spread * normal(d, "day") + r.spread / 2 * normal(d, slug))
        var reps: [Int] = [], left = 99.0
        for set in 0..<sets {
            let tired = 1 - 0.015 * Double(set)
            let can = kg.map { today * tired / $0 * 30 - 30 } ?? today * (1 - 0.06 * Double(set))
            left = min(left, can - Double(target))
            // Now and then someone does two more on a last set that is clearly easy.
            let extra = set == sets - 1 && can >= Double(target) + 5 && chance(d, "extra|\(slug)") < 0.15 ? 2 : 0
            reps.append(max(1, min(target + extra, Int(can))))
        }
        return (reps, left, kg == nil ? most : most / (1 + Double(target) / 30))
    }

    // MARK: Events

    private func active(_ kind: String, on d: Int) -> [SimEvent] {
        events.filter { $0.kind == kind && d >= $0.day && d <= ($0.until ?? $0.day) }
    }
    private func has(_ kind: String, on d: Int) -> Bool { !active(kind, on: d).isEmpty }

    /// `TodayEngine.strengthDays`: days with loaded lifting before day `d`.
    private func strengthDays(before d: Int) -> [Date] {
        sessions.filter { s in
            s.day < d && (s.told != nil || s.sets.contains { set in
                guard let p = catalogue.item(set.slug)?.planProfile else { return false }
                return p.role == "primary" || p.role == "secondary"
            })
        }.map { dayDate($0.day) }
    }

    /// Days off everything: a break, sick, travel without training.
    private func onBreak(_ d: Int) -> Bool { has("break", on: d) }
    private func sick(_ d: Int) -> Bool { has("illness", on: d) }

    /// Day 1… back after an illness (`IllnessReturn`: five days), nil otherwise.
    private func illnessReturnDay(_ d: Int) -> Int? {
        for e in events where e.kind == "illness" {
            let end = e.until ?? e.day
            if d > end, d - end <= 5 { return d - end }
        }
        return nil
    }

    /// Games as the athlete knows them on day `known` (moves and added games are
    /// learned on their `announced` day; the plan is rebuilt with what's known).
    private func games(knownOn known: Int) -> Set<Int> {
        var set: Set<Int> = []
        let weekly = Set(req.schedule.gameDays ?? [])
        let skip = Set(req.schedule.noGamesWeeks ?? [])
        for d in 0..<(req.days + 14) where weekly.contains(weekday(d)) && !skip.contains(d / 7) {
            if dayDate(d) >= seasonStart && dayDate(d) <= seasonEnd { set.insert(d) }
        }
        for e in events where (e.announced ?? -999) <= known {
            switch e.kind {
            case "gameAdded", "keyEvent": for d in e.day...(e.until ?? e.day) { set.insert(d) }
            case "gameCancelled": set.remove(e.day)
            case "gameMoved": set.remove(e.day); if let to = e.to { set.insert(to) }
            default: break
            }
        }
        return set
    }

    /// Tournaments and meets (not the weekly game): the taper's key events.
    private func keyEvents(knownOn known: Int) -> [Int] {
        events.filter { $0.kind == "keyEvent" && ($0.announced ?? -999) <= known }.map(\.day).sorted()
    }

    /// What practice really was: the schedule's word, unless the athlete later reported it differently
    /// (`practiceReported`, a synthetic behaviour variant). Everything that looks back reads this.
    private func practice(_ d: Int) -> PracticeIntensity? {
        guard let scheduled = scheduledPractice(d) else { return nil }
        if let e = active("practiceReported", on: d).first { return practiceIntensity(e.intensity) ?? scheduled }
        return scheduled
    }

    /// What the morning plan can know: the schedule (and anything said ahead of time), never the later report.
    private func scheduledPractice(_ d: Int) -> PracticeIntensity? {
        guard !onBreak(d), !sick(d), !has("practiceCancelled", on: d) else { return nil }
        if let e = active("extraPractice", on: d).first { return practiceIntensity(e.intensity) ?? .normal }
        guard practiceWeek(d).days.contains(weekday(d)) else { return nil }
        if has("hardPractice", on: d) { return .hard }
        if has("lightPractice", on: d) { return .light }
        return practiceIntensity(practiceWeek(d).intensity?["\(weekday(d))"]) ?? .normal
    }

    private func phase(_ d: Int) -> SeasonPhase {
        PhaseCalculator.phase(today: dayDate(d), seasonStart: seasonStart, seasonEnd: seasonEnd)
    }

    private func sportSlug(_ d: Int) -> String {
        events.filter { $0.kind == "sportChange" && $0.day <= d }.last?.value ?? athlete.sport
    }

    private func sportInfo(_ d: Int) -> SportInfo? {
        let slug = sportSlug(d)
        return catalogue.sportsBySlug[slug] ?? allSportsBySlug[slug]
    }

    private func position(_ d: Int) -> String? {
        events.filter { $0.kind == "positionChange" && $0.day <= d }.last?.value ?? (sportSlug(d) == athlete.sport ? athlete.position : nil)
    }

    private func equipmentPreset(_ d: Int) -> Set<String> {
        (equipmentPresets[setting("equipmentChange", on: d)?.value ?? athlete.equipment] ?? equipmentPresets["fullGym"]!).subtracting(TrainingSpace.tags).union(spaceTags(d))
    }

    /// The athlete's confirmed room as the app stores it: tags beside the equipment (`TrainingSpace`).
    private func spaceTags(_ d: Int) -> Set<String> {
        let named = athlete.spaces ?? ((setting("equipmentChange", on: d)?.value ?? athlete.equipment) == "fullGym" ? ["run", "jump", "throw"] : [])
        return Set(named.compactMap { name in TrainingSpace.allCases.first { $0.tag == "space-\(name)" }?.tag })
    }

    // MARK: The first days (mirrors `TodayEngine.trainingDay`, `.finishedWorkouts`, `.rightHere`, `.workoutDone`)

    private var isNewcomer: Bool { athlete.newcomer == true }
    private var joinDay: Int { athlete.joinDay ?? 0 }
    private func seasonUnknown(_ d: Int) -> Bool { athlete.seasonKnownDay.map { d < $0 } ?? false }

    /// ATHLE workouts finished before day `d`: a set logged, not stretching, not from a watch, not told.
    private func finishedWorkouts(before d: Int) -> Int {
        out.filter { $0.day < d && $0.performed && ![SessionType.mobility.rawValue, SessionType.recovery.rawValue].contains($0.sessionType ?? "") }.count
    }

    /// Cardio from the watch before ATHLE's workout (`morningRun` events). Whether it ends the day is the app's own rule
    /// (`DayDone`); `AOS_SIM_RUN_ENDS_DAY=1` runs the rule from before owner decision 11, for the comparison.
    private func dayDone(_ d: Int, strengthPlanned: Bool) -> Bool {
        let runs = active("morningRun", on: d)
        guard !runs.isEmpty else { return false }
        if ProcessInfo.processInfo.environment["AOS_SIM_RUN_ENDS_DAY"] == "1" { return true }
        return DayDone.isDone(runs.map { DayDone.Finished(kind: .cardio, minutes: $0.minutes ?? 40, effort: $0.effort) },
                              lightWasThePlan: false, strengthPlanned: strengthPlanned)
    }

    private func nightHours(_ d: Int) -> Double {
        if let e = active("shortSleep", on: d).first { return Double(e.value ?? "") ?? 6.0 }
        return athlete.usualSleep ?? 8
    }

    // MARK: The day as `TodayEngine.trainingDay` builds it

    /// Mirrors `TodayEngine.load(of:daysAgo:catalogue:)` (logged sets; Health and told workouts).
    private func load(of s: LoggedSessionSim, daysAgo: Int) -> DayLoad {
        var capacities: [Capacity] = []
        var lower: String?
        var upper: String?
        var heavyLower = false
        var conditioningSeconds = 0
        // In the order they were done (first appearance), never a Set's order: the first main push or pull decides the
        // day's upper pattern, and a Set's order changes with each launch's hash seed (phase 2.2 determinism audit).
        var seen = Set<String>()
        let slugs = s.sets.map(\.slug).filter { seen.insert($0).inserted }
        for slug in slugs {
            guard let item = catalogue.item(slug) else { continue }
            let p = item.planProfile
            if let top = item.qualities.max(by: { $0.value < $1.value }), top.value >= 0.7, let c = Capacity.fromQuality[top.key], !capacities.contains(c) {
                capacities.append(c)
            }
            if p.role == "primary" || p.role == "secondary" {
                if p.isLower, lower == nil { lower = ["hinge"].contains(p.pattern) ? "hinge" : "squat" }
                if p.isUpper, !p.isLower, upper == nil, ["push", "pull"].contains(p.pattern) { upper = p.pattern }
            }
            let loadedSets = s.sets.filter { $0.slug == slug && ($0.weightKg ?? 0) > 0 }.count
            if RecentLoad.heavyLower(isLower: p.isLower, fatigue: p.fatigue, role: p.role, loadedSets: loadedSets) { heavyLower = true }
            if p.role == "conditioning" {
                conditioningSeconds += s.sets.filter { $0.slug == slug }.reduce(0) { $0 + ($1.seconds ?? 30) }
            }
        }
        if slugs.isEmpty {
            if let told = s.told {
                // A told strength workout (`AthleteContext.pastLoads`): its regions, heavy legs when it said legs.
                return DayLoad(daysAgo: daysAgo, capacities: told == "upper" ? [.upperStrength] : [.strength],
                               lowerPattern: told == "upper" ? nil : "squat", upperPattern: told == "legs" ? nil : "push",
                               heavyLower: told != "upper", conditioningMinutes: 0, sessionType: .gymDevelopment)
            }
            conditioningSeconds = s.minutes * 60
            capacities = [.aerobic]
        }
        return DayLoad(daysAgo: daysAgo, capacities: capacities, lowerPattern: lower, upperPattern: upper, heavyLower: heavyLower,
                       conditioningMinutes: conditioningSeconds / 60,
                       sessionType: slugs.count >= 6 ? .gymDevelopment : slugs.isEmpty ? .conditioning : .afterPractice)
    }

    /// Mirrors `TodayEngine.recentLoad`.
    private func recentLoad(before d: Int) -> RecentLoad {
        let gamesKnown = games(knownOn: d)
        var days: [DayLoad] = []
        for back in 1...7 {
            let day = d - back
            var load = DayLoad(daysAgo: back, practice: day >= 0 ? practice(day) : nil, game: gamesKnown.contains(day),
                               practiceReported: day >= 0 && practice(day) != nil && !active("practiceReported", on: day).isEmpty ? true : nil)
            for s in sessions where s.day == day {
                let logged = self.load(of: s, daysAgo: back)
                load.capacities = Array(Set(load.capacities + logged.capacities)).sorted { $0.rawValue < $1.rawValue }
                load.lowerPattern = load.lowerPattern ?? logged.lowerPattern
                load.upperPattern = load.upperPattern ?? logged.upperPattern
                load.heavyLower = load.heavyLower || logged.heavyLower
                load.conditioningMinutes += logged.conditioningMinutes
                load.sessionType = load.sessionType ?? logged.sessionType
            }
            days.append(load)
        }
        return RecentLoad(days: days)
    }

    /// Mirrors the logged-set part of `GymHistoryBuilder.history` (no push-up
    /// counter, no twin leg-rest line: the simulated athlete has neither).
    private func gymHistory(_ d: Int, stage: TrainingStage, phase: SeasonPhase) -> GymHistory {
        var daysSince: [GymRegion: Int] = [:]
        var weekCount: [GymRegion: Int] = [:]
        var bests: [String: [Double]] = [:]
        var regionOf: [String: GymRegion] = [:]
        var legCardio: LegCardio?
        let recent = sessions.filter { $0.day >= d - 42 && $0.day < d }.sorted { $0.day < $1.day }
        for s in recent {
            let days = d - s.day
            var regions: Set<GymRegion> = []
            var perLift: [String: Double] = [:]
            for set in s.sets {
                guard let item = catalogue.item(set.slug) else { continue }
                let p = item.planProfile
                let strength = p.role == "primary" || p.role == "secondary"
                if strength, p.isLower { regions.insert(.lower) }
                if strength, p.isUpper, !p.isLower { regions.insert(.upper) }
                if p.role == "trunk" { regions.insert(.core) }
                guard strength, set.setIndex >= 0 else { continue }
                let reps = Double(set.reps ?? 0)
                let value = (set.weightKg ?? 0) > 0 ? (set.weightKg ?? 0) * (1 + reps / 30) : reps
                guard value > 0 else { continue }
                perLift[set.slug] = max(perLift[set.slug] ?? 0, value)
                regionOf[set.slug] = p.isLower ? .lower : .upper
            }
            for (slug, value) in perLift { bests[slug, default: []].append(value) }
            if let told = s.told {
                if told != "upper" { regions.insert(.lower) }
                if told != "legs" { regions.insert(.upper) }
            }
            // A hard run or ride from Health (`WeekBalance.legBand` → `LegCardio`): leg load, not leg strength.
            if let activity = s.health, let band = WeekBalance.legBand(activity: activity, minutes: s.minutes, effort: s.rpe ?? 5) {
                let recovery = WorkoutTagging.recoveryDays(.lower, after: band)
                let measured = LegCardio(activity: activity, daysAgo: days, recoveryDays: recovery)
                if measured.daysLeft >= (legCardio?.daysLeft ?? 0) { legCardio = measured }
            }
            guard s.day >= d - 14 else { continue }
            for region in regions {
                daysSince[region] = min(daysSince[region] ?? 99, days)
                if days <= 7 { weekCount[region, default: 0] += 1 }
            }
        }
        var stalled: Set<String> = []
        for (slug, values) in bests.sorted(by: { $0.key < $1.key }) where values.count >= 4 {
            let before = values.dropLast(3).max() ?? 0
            let recentBest = values.suffix(3).max() ?? 0
            if recentBest <= before { stalled.insert(slug) }
        }
        let lastTwo = sessions.filter { $0.day < d }.sorted { $0.day > $1.day }.prefix(2)
        let recentSlugs = Set(lastTwo.flatMap { $0.sets.map(\.slug) })
        var lastAccessories: [GymFocus: Set<String>] = [:]
        for focus in GymFocus.choices { lastAccessories[focus] = recentSlugs }
        let lastNight = nightHours(d)
        let average = (nightHours(d) + nightHours(d - 1) + nightHours(d - 2)) / 3
        var history = GymHistory(daysSince: daysSince, weekCount: weekCount, stalledAnchors: stalled,
                                 stalledRegions: Set(stalled.compactMap { regionOf[$0] }), lastAccessories: lastAccessories,
                                 measuredSleepHours: has("noWearable", on: d) ? nil : lastNight,
                                 measuredSleepAverage: has("noWearable", on: d) ? nil : average,
                                 recoveryOverride: [:])
        history.legCardio = legCardio
        var sides = WeekBalance.Sides()
        var weekSets: [(daysAgo: Int, muscles: [String: Double])] = []
        for s in recent where d - s.day <= 6 {
            for set in s.sets where set.setIndex >= 0 {
                guard let item = catalogue.item(set.slug) else { continue }
                let profile = item.planProfile
                guard WeekBalance.countsAsWorkSet(profile) else { continue }
                weekSets.append((daysAgo: d - s.day, muscles: item.muscles))
                switch WeekBalance.side(profile) {
                case .push: sides.push += 1
                case .pull: sides.pull += 1
                case nil: break
                }
            }
        }
        history.sides = sides
        history.groupSets = WeekBalance.groupSets(weekSets)
        _ = stage; _ = phase
        return history
    }

    /// Mirrors `TodayEngine.trainingDay` with the simulated stores.
    private func trainingDay(_ d: Int, plannedGymDay: Bool, history: inout GymHistory) -> TrainingDay {
        let date = dayDate(d)
        let gamesKnown = games(knownOn: d)
        let next = gamesKnown.filter { $0 > d }.min().map { $0 - d }
        let last = gamesKnown.filter { $0 < d }.max().map { d - $0 }
        var readiness: ReadinessLevel = .normal
        if has("lowReadiness", on: d) { readiness = .low }
        else if has("shortSleep", on: d) || has("belowNormal", on: d) { readiness = .belowNormal }
        // The app's own readiness rule over what the sim knows (phase 2.7 fidelity): pain today (recovery unless
        // "a little"), an open pain follow-up, a watch night under 5 h. Check-in answers stay the events above
        // (the sim invents none); the more careful of the two wins.
        let measured = history.measuredSleepHours.map { MeasuredSleep(lastNight: $0, average: history.measuredSleepAverage) }
        let decided = ReadinessRule.decided(answers: nil, personalBand: nil, pain: painToday(d), yesterday: nil,
                                            painFollowUp: painFollowUp(d), measuredSleep: measured)
        let daily = ReadinessLevel(decided?.level)
        var causes: Set<ReadinessCause> = readiness <= daily ? [.checkIn] : []
        if daily <= readiness { causes.formUnion(decided?.causes ?? []) }
        readiness = min(readiness, daily)
        var context = ContextSignals()
        if let e = active("legFatigue", on: d).first { context.fatigue[.lower] = Int(e.level ?? "") ?? 2 }
        if let e = active("upperFatigue", on: d).first { context.fatigue[.upper] = Int(e.level ?? "") ?? 2 }
        if has("sprintPractice", on: d - 1) { context.recentSprinting = true }
        if let e = active("travelEquipment", on: d).first { context.equipment = equipmentPresets[e.value ?? "bodyweight"] ?? ["none"] }
        if let e = active("limitedTime", on: d).first { context.minutes = e.minutes }
        let soreLegs = has("soreLegs", on: d) || context.lowerFatigue >= 2
        let inARow = demandingDaysInARow(before: d, gamesKnown: gamesKnown)
        let gameToday = gamesKnown.contains(d)
        let sportNow = sportInfo(d)
        var day = TrainingDay(
            date: date,
            phase: phase(d),
            age: PlanGenerator.ageInYears(birthDate: birthDate, now: date, calendar: simCalendar),
            experience: experience,
            demands: SportDemandsTable.demands(sport: sportNow, position: position(d)),
            goals: currentGoals(d),
            practice: scheduledPractice(d),
            gameToday: gameToday,
            daysToNextGame: next,
            daysSinceLastGame: last,
            readiness: readiness,
            soreLegs: soreLegs,
            // `TodaysPain.areas`: today's pain *and* the open report not yet said gone (a new shoulder never hides
            // a knee still open from Monday — phase 2.7; was `??`, which dropped the older area).
            painAreas: openPainAreas(d),
            illnessReturnDay: illnessReturnDay(d),
            examOrLongDay: has("examWeek", on: d) || has("longSchoolDay", on: d),
            daysTrainedInARow: inARow,
            availableMinutes: minutes(d),
            recent: recentLoad(before: d),
            reflection: nil,
            plannedGymDay: plannedGymDay,
            travelling: has("travelNoGym", on: d),
            beforeSession: false,
            evening: false,
            twin: twinSteers(d),
            said: said(d))
        day.strengthAfterPractice = plannedGymDay && day.practice != nil
        day.daysToKeyEvent = keyEvents(knownOn: d).filter { $0 > d }.min().map { $0 - d }
        day.context = context
        day.readinessCauses = causes
        // Mirrors `TodayEngine.trainingDay`: optional extra sessions paused after a few in a row weren't done.
        if !plannedGymDay, let through = OptionalSessions.pausedThrough(optionalOffers.filter { $0.offer.day < date },
                                                                         answers: optionalAnswers, today: date, calendar: simCalendar) {
            day.optionalPaused = date <= through
        }
        day.painReturn = PainReturn.days(reports: painReports, resolvedDays: resolvedDays(upTo: d), today: date, calendar: simCalendar,
                                         resolvedAreas: resolvedAreas(upTo: d))
        day.gymComeback = TrainingDay.isComeback(strengthDays: strengthDays(before: d + 1), before: date, calendar: simCalendar)
        if isNewcomer {
            day.hasTrainedBefore = !strengthDays(before: d + 1).isEmpty
            day.finishedWorkouts = finishedWorkouts(before: d)
            day.joinedToday = d == joinDay
            day.rightHere = StarterRules.startsRightHere(finishedWorkouts: day.finishedWorkouts, experience: experience,
                                                         daysSinceJoining: d - joinDay, daysToNextGame: next)
            history.everTrained = day.hasTrainedBefore
        }
        day.seasonUnknown = seasonUnknown(d)
        day.gymLengthChosen = athlete.gymLength != nil
        let words = SportLanguage.of(sportSlug(d), format: athlete.format)
        day.event = words.event
        day.events = words.events
        day.eventPast = words.past
        day.practiceWord = words.practice
        day.legCardio = history.legCardio
        day.pullBehind = history.sides.pullBehind
        day.setsFull = WeekBalance.fullRegions(history.groupSets, stage: day.stage, phase: day.phase)
        // Mirrors `TodayEngine.trainingDay`: the deload week reaches the planner (applied once, by the builder).
        day.deloadWeek = isDeloadWeek(d)
        // Mirrors `GymHistoryBuilder.request`: the advisor's focus, the athlete's usual length.
        let advice = GymAdvisor.advise(day: day, history: history)
        var gym = GymRequest(focus: advice.focus, length: athlete.gymLength.flatMap(GymLength.init(rawValue:)) ?? advice.length,
                             anchorSeed: "\(athlete.id)|\(GymRequest.block(for: date))",
                             stalledAnchors: history.stalledAnchors,
                             lastAccessories: history.lastAccessories[advice.focus] ?? [], note: advice.reason)
        gym.details = advice.details
        gym.noMeaningfulFocus = advice.noMeaningfulFocus  // mirrors `GymHistoryBuilder.request` (no athlete pick in the sim)
        if let told = context.minutes, gym.length.minutes > told {
            gym.length = GymLength.allCases.filter { $0.minutes <= told }.max { $0.minutes < $1.minutes } ?? .quick
        }
        day.gym = gym
        lastAdvice = advice
        return day
    }
    private var lastAdvice: GymAdvice?
    /// Sessions offered while a `skipEvery` variant runs (the athlete skips every Nth one).
    private var offeredInSkipRange = 0
    /// Optional sessions offered on free days and what became of them (`OptionalSessionStore` in the app).
    private var optionalOffers: [(offer: OptionalSessions.Offer, outcome: OptionalSessions.Outcome)] = []
    /// The athlete's answers to Home's occasional question (`optionalAnswer` events; `OptionalSessionStore.answer`).
    private var optionalAnswers: [OptionalSessions.Answer] = []

    private func currentGoals(_ d: Int) -> [Capacity] {
        if let e = events.filter({ $0.kind == "goalChange" && $0.day <= d }).last {
            return (e.value ?? "").split(separator: ",").compactMap { Capacity(rawValue: String($0)) }
        }
        return goals
    }

    private func said(_ d: Int) -> Set<DayChoice> {
        var set: Set<DayChoice> = []
        for e in events where e.kind == "said" && d >= e.day && d <= (e.until ?? e.day) {
            if let c = DayChoice(rawValue: e.value ?? "") { set.insert(c) }
        }
        return set
    }

    private func painToday(_ d: Int) -> PainReport? {
        let reports = active("pain", on: d)
        guard !reports.isEmpty else { return nil }
        let areas = Set(reports.compactMap { PainArea(rawValue: $0.area ?? "") })
        let levels = reports.compactMap { PainLevel(rawValue: $0.level ?? "some") }
        let level = PainLevel.allCases.last { levels.contains($0) } ?? .some
        return PainReport(day: dayKey(d), areas: PainArea.allCases.filter(areas.contains), level: level)
    }

    /// Days the athlete said "no pain" in the check-in. Only these start the ramp — never time alone.
    /// Mirrors `PainFollowUp.markResolved`: "no pain" with nothing else open covers every area; with another
    /// area still open the check-in asks area by area, so only that area is said gone (`resolvedAreas`).
    private func resolvedDays(upTo d: Int) -> [String] {
        let pains = events.filter { $0.kind == "pain" }
        return pains.compactMap { e -> Int? in
            guard let r = e.resolved, r <= d else { return nil }
            let otherOpen = pains.contains { o in o.area != e.area && o.day <= r && (o.resolved.map { $0 > r } ?? true) }
            return otherOpen ? nil : r
        }.map(dayKey)
    }

    /// Areas said gone one by one (another area still open that day): `PainFollowUp.markResolved(areas:)`.
    private func resolvedAreas(upTo d: Int) -> [PainReturn.Report] {
        let pains = events.filter { $0.kind == "pain" }
        var byDay: [String: Set<PainArea>] = [:]
        for e in pains {
            guard let r = e.resolved, r <= d else { continue }
            let otherOpen = pains.contains { o in o.area != e.area && o.day <= r && (o.resolved.map { $0 > r } ?? true) }
            if otherOpen { byDay[dayKey(r), default: []].insert(PainArea(rawValue: e.area ?? "other") ?? .other) }
        }
        return byDay.map { PainReturn.Report(day: $0.key, areas: $0.value) }.sorted { $0.day < $1.day }
    }

    /// Open pain not yet said gone, through the app's own rule (`PainReturn.stillOpen`, read by `PainFollowUp.pending`) (no expiry: time is never clearance).
    /// Mirrors `TodaysPain.areas`: the union of today's report and the open follow-up.
    private func openPainAreas(_ d: Int) -> Set<PainArea> {
        Set(painToday(d)?.areas ?? []).union(painFollowUp(d)?.areas ?? [])
    }

    private func painFollowUp(_ d: Int) -> PainReport? {
        var reports: [PainReport] = []
        for e in events where e.kind == "pain" {
            for day in e.day...(e.until ?? e.day) where day < d {
                reports.append(PainReport(day: dayKey(day), areas: [PainArea(rawValue: e.area ?? "other") ?? .other], level: PainLevel(rawValue: e.level ?? "some") ?? .some))
            }
        }
        var joined: [String: PainReport] = [:]
        for r in reports { joined[r.day] = PainReport.joining(joined[r.day], day: r.day, areas: Set(r.areas), level: r.level) }
        return PainReturn.stillOpen(reports: Array(joined.values), resolvedDays: resolvedDays(upTo: d), today: dayDate(d), calendar: simCalendar,
                                    resolvedAreas: resolvedAreas(upTo: d))
    }

    /// The real twin agent with the simulated nights (no insights: the twin hasn't learned this athlete's patterns).
    private func twinSteers(_ d: Int) -> Set<TwinSteer> {
        guard d >= 14 else { return [] }
        let nights: [(date: Date, hours: Double)] = has("noWearable", on: d) ? [] : (max(0, d - 40)...d).map { (date: dayDate($0), hours: nightHours($0)) }
        let decisions = TwinAgent.decide(TwinAgent.Input(insights: [], nights: nights, bodyFlat: has("flatDays", on: d), now: dayDate(d)), calendar: simCalendar)
        return TwinAgent.steers(decisions)
    }

    /// Mirrors `TodayEngine.kit`.
    private func kit(_ d: Int, day: TrainingDay) -> AthleteKit {
        var landed = 0, landedYesterday = 0
        var recentSlugs: Set<String> = []
        for s in sessions where s.day >= d - 7 && s.day < d {
            for set in s.sets {
                if s.day == d - 1 { recentSlugs.insert(set.slug) }
                guard let group = catalogue.item(set.slug)?.planProfile.group, group.hasPrefix("jump") else { continue }
                landed += set.contacts ?? set.reps ?? 0
                if s.day == d - 1 { landedYesterday += set.contacts ?? set.reps ?? 0 }
            }
        }
        let cap = experience.contactCap(PlanGenerator.weeklyContactCap(age: day.age))
        let travelling = has("travelNoGym", on: d)
        let equipment = day.context.equipment ?? (travelling ? ["none"] : equipmentPreset(d))
        var kit = AthleteKit(catalogue: catalogue, sport: sportInfo(d), positionSlug: position(d), formatSlug: athlete.format,
                             equipment: equipment, trainsUnderCoach: athlete.trainsUnderCoach ?? false,
                             avoidSlugs: recentSlugs, contactsLeft: max(0, cap - landed),
                             seed: "\(athlete.id)-\(dayKey(d))|\(req.seed ?? "1")")
        kit.jumpedYesterday = landedYesterday >= 20
        return kit
    }

    // MARK: The week (mirrors `WeeklyPlan.generate`)

    /// The day's week is a deload week (the same test `plannedGymDays` and the app use).
    private func isDeloadWeek(_ d: Int) -> Bool {
        let weekStart = dayDate(d - (weekday(d) - 1))
        return Deload.isDeloadWeek(weekStart: weekStart, anchor: simStart, phase: phase(d), calendar: simCalendar)
    }

    private func plannedGymDays(weekOf d: Int) -> (days: Set<Int>, deload: Bool, removed: [Int: String]) {
        let weekStartDay = d - (weekday(d) - 1)
        let weekStart = dayDate(weekStartDay)
        guard let info = sportInfo(d) else { return ([], false, [:]) }
        let positionProfile = position(d).flatMap { slug in info.positions.first { $0.slug == slug }?.qualityProfile }
        let input = PlanGeneratorInput(
            sportProfile: info.qualityProfile, positionProfile: positionProfile,
            seasonStart: seasonStart, seasonEnd: seasonEnd, weekStart: weekStart, birthDate: birthDate,
            trainsUnderCoach: athlete.trainsUnderCoach ?? false, equipmentAvailable: equipmentPreset(d),
            catalogue: catalogue, seed: "\(athlete.id)-\(Int(weekStart.timeIntervalSince1970))",
            timeBudgetMinutesPerSession: minutes(d) ?? 60, now: dayDate(d),
            sportSlug: sportSlug(d), positionSlug: position(d), formatSlug: athlete.format,
            sessionsPerWeek: gymDays(d) ?? (seasonUnknown(d) ? StarterRules.unknownSeasonGymDays : nil), experience: experience)
        let generated = PlanGenerator.generate(input)
        let deload = Deload.isDeloadWeek(weekStart: weekStart, anchor: simStart, phase: generated.phase, calendar: simCalendar)
        let base = deload ? Deload.apply(to: generated) : generated
        let gameDays = games(knownOn: d).map(dayDate)
        let tapered = TaperApplier.apply(to: base, competitions: gameDays.filter { $0 >= dayDate(d) }, contactLevel: info.contactLevel, calendar: simCalendar)
        let cancelled = (weekStartDay..<(weekStartDay + 7)).filter { $0 >= d && has("practiceCancelled", on: $0) && practiceWeek($0).days.contains(weekday($0)) }.map(dayDate)
        let index = { (date: Date) in simCalendar.dateComponents([.day], from: simStart, to: simCalendar.startOfDay(for: date)).day ?? 0 }
        // Mirrors the app: a freed day that went by without real training didn't hold the gym session.
        let gamesKnown = games(knownOn: d)
        let unused = Set((weekStartDay..<(weekStartDay + 7)).filter { p in
            p < d && p >= 0 && has("practiceCancelled", on: p) && practiceWeek(p).days.contains(weekday(p))
                && !gamesKnown.contains(p) && !sessions.contains { $0.day == p && countsAsTraining($0) }
        })
        let placement = WeekPlacement.placed(tapered, isPracticeDay: { self.scheduledPractice(index($0)) != nil || unused.contains(index($0)) },
                                             preferredDays: cancelled, gameDays: gameDays,
                                             isHardPracticeDay: { self.scheduledPractice(index($0)) == .hard }, calendar: simCalendar)
        var week = placement.week ?? tapered
        // The week they join in starts on that day (F311, mirrors `WeeklyPlan.generate`).
        if isNewcomer, (weekStartDay..<(weekStartDay + 7)).contains(joinDay) {
            week = WeekPlacement.joinWeek(week, joined: simCalendar.date(byAdding: .hour, value: 17, to: dayDate(joinDay)) ?? dayDate(joinDay),
                                          isNew: experience == .beginner, isPracticeDay: { self.scheduledPractice(index($0)) != nil },
                                          gameDays: gameDays, calendar: simCalendar)
        }
        let removed = Dictionary(placement.removed.map { (index($0.date), $0.reason) }, uniquingKeysWith: { a, _ in a })
        if (weekStartDay..<(weekStartDay + 7)).contains(where: { has("examWeek", on: $0) }) { week = ExamWeek.fewer(week) }
        let days = Set(week.sessions.map { simCalendar.dateComponents([.day], from: simStart, to: simCalendar.startOfDay(for: $0.date)).day ?? -1 })
        return (days, deload, removed)
    }

    // MARK: Run

    func run() -> SimResult {
        for d in 0..<req.days { simulate(d) }
        injectFaults()
        evaluate()
        return SimResult(
            id: athlete.id, title: req.title, focus: req.focus, athlete: athlete, engine: engineVersion(),
            synthetic: "Fictional athlete and schedule. Reps reached and effort after each set are synthetic test inputs that exercise the progression logic; they are not predictions of real adaptation.",
            days: out, weeks: weeks(), findings: findings, dimensions: dimensions(),
            exerciseCounts: exerciseCounts(), anchors: anchorsOut.mapValues { Array($0).sorted() }, loads: loadsOut)
    }

    private func simulate(_ d: Int) {
        let date = dayDate(d)
        experience = experience(on: d)
        (seasonStart, seasonEnd) = season(on: d)
        let gamesKnown = games(knownOn: d)
        let gameToday = gamesKnown.contains(d)
        let keyToday = keyEvents(knownOn: d).contains(d)
        let practiceToday = scheduledPractice(d)
        let (planned, deload, removedSessions) = plannedGymDays(weekOf: d)
        let plannedToday = planned.contains(d)
        var notes: [String] = events.filter { d >= $0.day && d <= ($0.until ?? $0.day) }.map { e in
            [e.kind, e.area, e.level, e.value, e.minutes.map { "\($0) min" }].compactMap { $0 }.joined(separator: " ")
        }
        if onBreak(d) { notes.append("break") }

        var dayOut = SimDayOut(day: d, date: dayKey(d), weekday: weekdayNames[weekday(d) - 1], week: d / 7,
                               phase: phase(d).rawValue, practice: practiceToday.map { "\($0)" }, game: gameToday, keyEvent: keyToday,
                               events: notes, plannedGymDay: plannedToday, gate: "planAsReviewed", gateRules: [],
                               sessionType: nil, mobilityPurpose: nil, title: nil, minutesEngine: nil, minutesRealistic: nil,
                               durationTarget: nil, reasons: [], avoid: [], legBudget: nil, gymFocus: nil, gymLength: nil, advisor: nil,
                               conditioning: nil, conditioningMinutes: 0, items: [], performed: false,
                               painAreas: PainArea.allCases.filter(openPainAreas(d).contains).map(\.rawValue), painReturn: [:], twin: [],
                               readiness: "normal", deloadWeek: deload, progression: [],
                               removedSession: removedSessions[d])

        // Health workouts and told outside sessions happen whatever ATHLE plans.
        for e in active("healthRun", on: d) {
            sessions.append(LoggedSessionSim(day: d, sets: [], rpe: e.effort ?? 6, minutes: e.minutes ?? 40, health: e.value ?? "Run", told: nil))
        }
        for e in active("morningRun", on: d) {
            sessions.append(LoggedSessionSim(day: d, sets: [], rpe: e.effort ?? 5, minutes: e.minutes ?? 40, health: e.value ?? "Run", told: nil))
        }
        for e in active("outsideWorkout", on: d) {
            sessions.append(LoggedSessionSim(day: d, sets: [], rpe: e.effort ?? 7, minutes: e.minutes ?? 60, health: nil, told: e.value ?? "full"))
        }
        if let pain = painToday(d) { painReports.append(PainReturn.Report(day: pain.day, areas: Set(pain.areas))) }

        // `TodayEngine.todaysPick`: no added training when sick, on a game day, a rest the athlete chose, a break.
        if sick(d) || gameToday || onBreak(d) || said(d).contains(.rest) && practiceToday == nil {
            dayOut.gate = sick(d) ? "sick" : gameToday ? "gameDay" : onBreak(d) ? "break" : "choseRest"
            out.append(dayOut)
            return
        }
        if dayDone(d, strengthPlanned: plannedToday) {
            dayOut.gate = "dayDone"
            out.append(dayOut)
            return
        }
        // The safety rules first (`PlanningRules`, the app's `KnowledgeLink.today`).
        var context = PlanningContext()
        let pain = painToday(d)
        context.headPainToday = pain?.involvesHead ?? false
        context.trainingPausedAfterHeadInjury = events.contains { $0.kind == "pain" && $0.area == "head" && $0.day <= d && ($0.resolved == nil || $0.resolved! > d) && has("clearanceNeeded", on: d) }
        context.painToday = pain
        context.painFollowUp = painFollowUp(d)
        context.experience = experience
        context.supervised = athlete.trainsUnderCoach ?? false
        context.checkedInToday = !has("noCheckIn", on: d)
        context.practiceToday = practiceToday != nil
        context.competitionToday = gameToday
        context.competitionTomorrow = gamesKnown.contains(d + 1)
        let inARow = demandingDaysInARow(before: d, gamesKnown: gamesKnown)
        context.daysTrainedInARow = inARow
        context.returningFromIllnessDay = illnessReturnDay(d)
        context.examToday = has("examWeek", on: d)
        let gate = PlanningRules.evaluate(context)
        dayOut.gate = gate.decision.rawValue
        dayOut.gateRules = gate.triggered
        guard gate.decision.allowsAddedTraining else { out.append(dayOut); return }

        let stage = TrainingStage.of(age: PlanGenerator.ageInYears(birthDate: birthDate, now: date, calendar: simCalendar), experience: experience)
        // Home's occasional question about optional sessions, answered the way the scenario says.
        if let e = active("optionalAnswer", on: d).first,
           OptionalSessions.shouldAsk(optionalOffers.filter { $0.offer.day < date }, answers: optionalAnswers, today: date, calendar: simCalendar) {
            optionalAnswers.append(OptionalSessions.Answer(day: date, reason: OptionalSessions.Reason(rawValue: e.value ?? "")))
            dayOut.events.append("optional question answered: \(e.value ?? "skip")")
        }
        var history = gymHistory(d, stage: stage, phase: phase(d))
        let day = trainingDay(d, plannedGymDay: plannedToday, history: &history)
        dayOut.readiness = "\(day.readiness)"
        dayOut.twin = day.twin.map(\.rawValue).sorted()
        dayOut.painReturn = Dictionary(uniqueKeysWithValues: day.painReturn.map { ($0.key.rawValue, $0.value) })

        // `todaysPick`'s routing: "something light" → mobility, travel, practice → after practice, else the engine.
        var requested: SessionType?
        let saidNow = said(d)
        if saidNow.contains(.light), !saidNow.contains(.gym) { requested = .mobility }
        else if day.travelling { requested = .travel }
        // Mirrors `TodayEngine.todaysPick`: the routine after-practice request only on a planned gym day or when asked.
        else if practiceToday != nil, plannedToday || saidNow.contains(.gym) { requested = .afterPractice }
        let decision = SessionPlanner.decide(day, requested: requested)
        dayOut.sessionType = decision.sessionType.rawValue
        dayOut.mobilityPurpose = decision.mobilityPurpose.map { "\($0)" }
        dayOut.durationTarget = decision.durationTarget
        dayOut.intent = decision.intent?.rawValue
        dayOut.purpose = decision.purpose?.rawValue
        dayOut.legBudget = decision.legBudget
        dayOut.avoid = decision.avoidToday.map(\.rawValue)
        dayOut.gymFocus = decision.gymFocus?.rawValue
        dayOut.gymLength = decision.sessionType == .gymDevelopment ? day.gym?.length.minutes : nil
        dayOut.advisor = decision.sessionType == .gymDevelopment ? lastAdvice?.reason : nil
        dayOut.conditioning = decision.conditioning.map(\.rawValue)
        dayOut.conditioningMinutes = decision.conditioningMinutes
        guard decision.sessionType != .rest else {
            dayOut.reasons = decision.reasons.map(\.rawValue)
            out.append(dayOut)
            return
        }
        let session = SessionBuilder.build(decision, day: day, kit: kit(d, day: day))
        dayOut.reasons = (session.decision ?? decision).reasons.map(\.rawValue)
        // The builder can turn a conditioning day with nothing safe into easy movement (`NO_SAFE_CONDITIONING`).
        if let built = session.decision, built.sessionType != decision.sessionType {
            dayOut.sessionType = built.sessionType.rawValue
            dayOut.conditioningMinutes = built.conditioningMinutes
        }
        dayOut.title = session.title
        dayOut.minutesEngine = session.estimatedMinutes
        dayOut.minutesRealistic = realisticMinutes(session.items, conditioningMinutes: (session.decision ?? decision).conditioningMinutes)
        dayOut.duration = session.duration

        // The athlete does it — or misses it.
        // Synthetic behaviour variants (Phase 2.3): never real athlete data, only ways a plan meets real life.
        var missed = has("missedSession", on: d)
        var behaviour: String?
        if missed { behaviour = "missed" }
        if let r = req.response, !missed, chance(d, "attends") >= r.attends { missed = true; behaviour = "missed" }
        if let e = active("skipEvery", on: d).first, let n = Int(e.value ?? ""), n > 0, !missed {
            offeredInSkipRange += 1
            if offeredInSkipRange % n == 0 { missed = true; behaviour = "skipped (one in \(n))" }
        }
        if has("declineOptional", on: d), !missed, !plannedToday {
            missed = true; behaviour = "declined (not a planned gym day)"
        }
        let sortedItems = session.items.sorted(by: { $0.order < $1.order })
        // Mirrors `TodayEngine.todaysPick`: a free day's conditioning is an offer; remember what became of it.
        if !plannedToday, requested == nil, (session.decision ?? decision).sessionType == .conditioning {
            let partialDay = active("partial", on: d).first.flatMap { Double($0.value ?? "") }.map { $0 < 1 } ?? false
            let outcome: OptionalSessions.Outcome = has("declineOptional", on: d) ? .declined
                : missed ? .unknown : partialDay ? .partial : .done
            optionalOffers.append((OptionalSessions.Offer(day: date, type: .conditioning), outcome))
            dayOut.events.append("optional offer: \(outcome.rawValue)")
        }
        var keep = sortedItems.count
        if let e = active("partial", on: d).first, let f = Double(e.value ?? ""), !missed, f < 1 {
            keep = max(1, Int((Double(sortedItems.count) * f).rounded(.up)))
            behaviour = "partial (\(keep) of \(sortedItems.count) exercises)"
        }
        if behaviour == nil, has("struggle", on: d) { behaviour = "missed reps" }
        dayOut.behaviour = behaviour
        var doneItems = 0
        var logged: [LoggedSetSim] = []
        var progressionNotes: [String] = []
        var liftsOut: [SimLift] = []
        var hardest = 99.0
        for item in sortedItems {
            guard let info = catalogue.item(item.itemSlug) else { continue }
            doneItems += 1
            let stopped = doneItems > keep
            let p = info.planProfile
            let strength = (p.role == "primary" || p.role == "secondary") && item.dose.kind == "reps"
            let loaded = strength && isLoaded(info)
            var weight: Double?
            // Anchors: the main lifts of a gym session, per four-week block and focus.
            if decision.sessionType == .gymDevelopment, item.block == .primaryStrength {
                anchorsOut["block \(d / 28 + 1) · \(decision.gymFocus?.rawValue ?? "auto")", default: []].insert(item.itemSlug)
            }
            if loaded {
                var state = lifts[item.itemSlug] ?? LiftState(weight: firstLoad(item, p, age: day.age), reps: item.dose.reps)
                // Pain, as in the app (`LiveSessionView.prefill`): an open area or one easing back in holds the lifts that load it.
                var pain = PainProgression.of(info, hurting: openPainAreas(d), easing: day.painReturn, reports: painReports, calendar: simCalendar)
                let read = ProgressionReference.from(state.history, calendar: simCalendar)?.since(pain: pain.lastPainDay, calendar: simCalendar)
                pain.earnedBefore = read?.heldBack ?? false
                if let reference = read?.reference, let target = ProgressionEngine.next(
                    last: reference.last, dose: item.dose, sessionRPE: reference.lastRPE, isYouth: day.age < 18,
                    stepKg: 2.5, deload: deload, previous: reference.previous, previousRPE: reference.previousRPE,
                    painInArea: pain.open,
                    shortSleep: has("noWearable", on: d) ? false
                        : ProgressionEngine.shortSleep(lastNight: nightHours(d), average: (max(0, d - 2)...d).map(nightHours).reduce(0, +) / Double(min(3, d + 1))),
                    maintain: (session.decision ?? decision).intent == .maintain, learning: day.experience == .beginner,
                    firstAfterDeload: reference.firstAfterDeload && !deload,
                    reduced: (session.decision ?? decision).intent == .reduced,
                    // As in the app (`LiveSessionView.prefill`).
                    comeback: (session.decision ?? decision).intent == .returning
                        || reference.isAfterBreak(strengthDays: strengthDays(before: d), today: dayDate(d), calendar: simCalendar),
                    pain: pain) {
                    // The oracle's own view: an area the athlete reported and hasn't been back for ten days never gets more weight.
                    let before = reference.last.compactMap(\.weightKg).max() ?? 0
                    if !openPainAreas(d).isEmpty || PainReturn.stage(for: info, ramp: day.painReturn) != nil, (target.weightKg ?? 0) > before + 0.01 {
                        dayOut.events.append("PAIN-STEP-UP \(info.name)")
                    }
                    if let w = target.weightKg { state.weight = w }
                    progressionNotes.append("\(info.name): \(target.state.rawValue) — \(target.note)")
                }
                weight = state.weight
                lifts[item.itemSlug] = state
                if let w = weight, !missed, !stopped { loadsOut[info.name, default: []].append(w) }
            }
            dayOut.items.append(SimItem(
                slug: item.itemSlug, name: info.name, block: item.block?.rawValue ?? "-", dose: doseText(item.dose), sets: item.dose.sets,
                restSec: item.restSec, effort: item.effort, rationale: item.rationale, quality: item.quality,
                pattern: p.pattern, role: p.role, group: p.group, lower: p.isLower, upper: p.isUpper,
                fatigue: p.fatigue, impact: p.impact, technique: p.technique, load: weight, profiled: info.profile != nil,
                contactsPerSet: groundContacts(item.dose, group: p.group),
                repsPerSet: item.dose.kind == "reps" ? (item.dose.reps ?? 0) * (item.dose.perSide == true ? 2 : 1) : nil,
                fastType: PowerType.of(info.planProfile) != nil))
            guard !missed, !stopped else { continue }
            if let r = req.response, item.dose.kind == "reps", strength {
                let target = item.dose.reps ?? 8
                var used = weight.map { min($0, r.heaviestKg ?? $0) }
                if let after = r.lowersAfter, let kg = used, missing[item.itemSlug, default: 0] >= after {
                    used = max(2.5, (kg * 0.9 / 2.5).rounded(.down) * 2.5)
                    missing[item.itemSlug] = 0
                }
                let done = perform(d, item.itemSlug, p, sets: item.dose.sets, target: target, kg: used)
                let short = done.reps.filter { $0 < target }.count
                missing[item.itemSlug] = short > 0 ? missing[item.itemSlug, default: 0] + 1 : 0
                hardest = min(hardest, done.left)
                dayOut.items[dayOut.items.count - 1].performedSets = item.dose.sets
                dayOut.items[dayOut.items.count - 1].setsShortOfTarget = short
                let note = progressionNotes.last { $0.hasPrefix("\(info.name): ") }
                liftsOut.append(SimLift(slug: item.itemSlug, name: info.name, asked: weight, used: used, target: target, reps: done.reps, rpe: nil,
                                        state: note?.dropFirst(info.name.count + 2).components(separatedBy: " — ").first, limit: done.limit))
                for (set, reps) in done.reps.enumerated() {
                    logged.append(LoggedSetSim(slug: item.itemSlug, setIndex: set, reps: reps,
                                               weightKg: chance(d, "logs|\(item.itemSlug)") < r.logsWeight ? used : nil, seconds: nil, contacts: nil))
                }
                continue
            }
            // Synthetic response: every set reaches the target unless the scenario says the athlete struggled.
            let struggle = has("struggle", on: d)
            dayOut.items[dayOut.items.count - 1].performedSets = item.dose.sets
            if struggle, item.dose.kind == "reps" { dayOut.items[dayOut.items.count - 1].setsShortOfTarget = item.dose.sets }
            for set in 0..<item.dose.sets {
                logged.append(LoggedSetSim(slug: item.itemSlug, setIndex: set,
                                           reps: item.dose.kind == "reps" ? max(1, (item.dose.reps ?? 8) - (struggle ? 2 : 0)) : nil,
                                           weightKg: weight, seconds: item.dose.seconds, contacts: item.dose.contacts))
            }
        }
        dayOut.progression = progressionNotes
        if !missed {
            var rpe: Int? = has("struggle", on: d) ? 9 : 7
            if let r = req.response {
                // Ten minus the repetitions left on the hardest lift, give or take one; 6 when nothing was lifted.
                let felt = hardest > 90 ? 6 : 10 - max(0, hardest) + (chance(d, "felt") * 2 - 1)
                rpe = chance(d, "rates") < r.rates ? max(4, min(10, Int(felt.rounded()))) : nil
                for i in liftsOut.indices { liftsOut[i].rpe = rpe }
                dayOut.lifts = liftsOut
                if !liftsOut.isEmpty {
                    let away = max(0, d - lastStrengthDay - 14)
                    trained = max(0, trained - 0.004 * Double(away))
                    trained += (1 - trained) / 120
                    lastStrengthDay = d
                }
            }
            let minutes = keep < sortedItems.count ? max(5, session.estimatedMinutes * keep / max(1, sortedItems.count)) : session.estimatedMinutes
            sessions.append(LoggedSessionSim(day: d, sets: logged, rpe: rpe, minutes: minutes, health: nil, told: nil))
            // The progression engine's memory: this session's sets per lift.
            for slug in Set(logged.map(\.slug)) where lifts[slug] != nil {
                var state = lifts[slug]!
                state.history.append(ProgressionSession(
                    start: date, sets: logged.filter { $0.slug == slug }.map { LoggedSet(reps: $0.reps, weightKg: $0.weightKg, seconds: $0.seconds) },
                    rpe: rpe, deload: deload))
                lifts[slug] = state
            }
            dayOut.performed = true
        }
        out.append(dayOut)
    }

    /// Independent of `SessionDuration.isLoaded` on purpose (the oracle doesn't reuse the engine's rule).
    private func isLoaded(_ item: CatalogueItem) -> Bool {
        !Set(item.equipment).isDisjoint(with: ["barbell", "dumbbell", "kettlebell", "trap-bar", "cable-machine", "lat-pulldown", "landmine", "weight-plate"])
    }

    /// Long runs: the first weight as the scenario's share of what the athlete could do; else the fixed one below.
    private func firstLoad(_ item: GeneratedPlannedItem, _ p: ExerciseProfile, age: Int) -> Double {
        guard let r = req.response else { return startingLoad(p, age: age) }
        let most = strength(item.itemSlug, p, loaded: true) / (1 + Double(item.dose.reps ?? 8) / 30)
        return min(max(2.5, (most * r.firstWeight / 2.5).rounded() * 2.5), r.heaviestKg ?? .infinity)
    }

    /// A synthetic first working load, only so the progression engine has numbers to step.
    private func startingLoad(_ p: ExerciseProfile, age: Int) -> Double {
        let base = p.isLower ? 40.0 : 20.0
        let experience = experience(on: 0)
        let scale = experience == .beginner ? 0.5 : experience == .experienced ? 1.5 : 1.0
        return (base * scale * (age < 15 ? 0.7 : 1.0) / 2.5).rounded() * 2.5
    }

    // MARK: Realistic duration (a second opinion, independent of `SessionBuilder.seconds`)

    /// An assumption, not a measurement: each set's reps at ~4 s (both sides for
    /// single-side work), the prescribed rest between sets, a minute to set up
    /// the next exercise (20 s for warm-up and cool-down moves), two warm-up
    /// sets before a loaded main lift, and the conditioning time.
    func realisticMinutes(_ items: [GeneratedPlannedItem], conditioningMinutes: Int) -> Int {
        var seconds = 0
        for item in items {
            if item.block == .conditioning { continue }
            let dose = item.dose
            let sides = dose.perSide == true ? 2 : 1
            let work: Int
            switch dose.kind {
            case "reps": work = (dose.reps ?? 8) * 4 * sides + (sides == 2 ? 10 : 0)
            case "time": work = (dose.seconds ?? 30) * sides + (sides == 2 ? 10 : 0)
            case "distance": work = Int((dose.metres ?? 20) / 3) + 20
            case "contacts": work = (dose.contacts ?? 5) * 3 * sides
            default: work = 40
            }
            let light = item.block == .prep || item.block == .mobility || item.block == .cooldown
            seconds += dose.sets * work + max(0, dose.sets - 1) * item.restSec + (light ? 20 : 60)
            if item.block == .primaryStrength, let info = catalogue.item(item.itemSlug), isLoaded(info) { seconds += 150 }
        }
        // Conditioning the decision wanted but the session doesn't have (no bike, no time left) takes no time.
        return Int((Double(seconds) / 60).rounded()) + (items.contains { $0.block == .conditioning } ? conditioningMinutes : 0)
    }

    // MARK: Checker self-test

    /// Puts the scenario's deliberate faults into the output (never used outside `devportal/sim/selftest`).
    private func injectFaults() {
        for fault in req.inject ?? [] where out.indices.contains(fault.day) {
            // A fixture naming an exercise the catalogue doesn't have would plant nothing and pass silently (2.7 audit).
            if let slug = fault.slug, catalogue.item(slug) == nil {
                FileHandle.standardError.write("checker fixture names an unknown exercise: \(slug)\n".data(using: .utf8)!)
                exit(3)
            }
            switch fault.kind {
            case "item":
                guard let slug = fault.slug, let info = catalogue.item(slug) else { continue }
                let p = info.planProfile
                out[fault.day].items.append(SimItem(
                    slug: slug, name: info.name, block: "primaryStrength", dose: "3 × 8", sets: 3, restSec: 90, effort: nil,
                    rationale: "injected fault", quality: info.qualities.max { $0.value < $1.value }?.key ?? "", pattern: p.pattern, role: p.role, group: p.group,
                    lower: p.isLower, upper: p.isUpper, fatigue: p.fatigue, impact: p.impact, technique: p.technique, load: nil, performedSets: 3))
                if out[fault.day].sessionType == nil || out[fault.day].sessionType == SessionType.rest.rawValue {
                    out[fault.day].sessionType = SessionType.gymDevelopment.rawValue
                }
            case "painStepUp":
                // A lift told to go up while the area it loads hurts or is easing back in.
                out[fault.day].events.append("PAIN-STEP-UP \(fault.slug ?? "")")
            case "session":
                out[fault.day].sessionType = SessionType.gymDevelopment.rawValue
                out[fault.day].performed = true
            case "minutes":
                // The session claims more minutes than the athlete has (breakdown unchanged).
                out[fault.day].minutesEngine = (out[fault.day].durationTarget ?? 30) + 10
            case "sets":
                // Main lifts cut a second time on a lighter-week day.
                for i in out[fault.day].items.indices where out[fault.day].items[i].block == "primaryStrength" { out[fault.day].items[i].sets = 1 }
            case "load":
                // A lift's weight dropped to `rampDay` kg (reused as the value).
                for i in out[fault.day].items.indices where out[fault.day].items[i].slug == fault.slug { out[fault.day].items[i].load = Double(fault.rampDay ?? 0) }
            case "ramp":
                if let area = fault.area { out[fault.day].painReturn[area] = fault.rampDay ?? 1 }
            case "setsUp":
                // The lighter week's reduction left out (main lifts one set more than the engine built), or — the day
                // after a missed session — the missed work added on top (phase 2.7).
                for i in out[fault.day].items.indices where out[fault.day].items[i].block == "primaryStrength" {
                    out[fault.day].items[i].sets += 1
                    out[fault.day].items[i].performedSets = out[fault.day].items[i].sets
                }
            case "complete":
                // A workout stopped early, counted as fully done.
                for i in out[fault.day].items.indices { out[fault.day].items[i].performedSets = out[fault.day].items[i].sets }
            case "unprofiled":
                // An item whose profile is missing (the engine guessed it), put into the day.
                guard let slug = fault.slug, let info = catalogue.item(slug) else { continue }
                let p = info.planProfile
                out[fault.day].items.append(SimItem(
                    slug: slug, name: info.name, block: "secondaryStrength", dose: "3 × 8", sets: 3, restSec: 90, effort: nil,
                    rationale: "injected fault", quality: "", pattern: p.pattern, role: p.role, group: p.group,
                    lower: p.isLower, upper: p.isUpper, fatigue: p.fatigue, impact: p.impact, technique: p.technique, load: nil,
                    performedSets: 3, profiled: false))
            default: continue
            }
        }
    }

    // MARK: Evaluation (engineering checks, never athlete-facing)

    /// Ground contacts in one set for the weekly report (see `SimItem.contactsPerSet`).
    private func groundContacts(_ dose: Dose, group: String) -> Int {
        let perSet: Int
        if dose.kind == "contacts" { perSet = dose.contacts ?? 0 }
        else if dose.kind == "reps", group.hasPrefix("jump") || group == "landing" { perSet = dose.reps ?? 0 }
        else { perSet = 0 }
        return dose.perSide == true ? perSet * 2 : perSet
    }

    /// Jump landings, counted by the checker itself: plyometric contacts, or up to 5 reps per set of a jump exercise.
    private func simLandings(_ info: CatalogueItem, sets: Int) -> Int {
        if info.defaultDose.kind == "contacts" { return (info.defaultDose.contacts ?? 5) * sets }
        if info.planProfile.group.hasPrefix("jump") { return min(info.defaultDose.reps ?? 5, 5) * sets }
        return 0
    }

    /// What the athlete can train with on a day, read from the scenario alone (the checker's own view, not `kit`).
    private func simEquipment(_ d: Int) -> Set<String> {
        if let e = active("travelEquipment", on: d).first { return equipmentPresets[e.value ?? "bodyweight"] ?? ["none"] }
        if has("travelNoGym", on: d) { return ["none"] }
        return equipmentPreset(d)
    }

    private func flag(_ dimension: String, _ severity: String, _ rule: String, day: Int? = nil, _ message: String) {
        findings.append(SimFinding(dimension: dimension, severity: severity, rule: rule, day: day, message: message))
    }

    /// An ATHLE session that loads the athlete (gentle recovery and mobility don't).
    /// Mirrors `TodayEngine.countsAsTraining`: a recovery or mobility session is part of resting.
    private func countsAsTraining(_ s: LoggedSessionSim) -> Bool {
        TrainingStreak.counts(s.sets.map { catalogue.item($0.slug)?.planProfile }, minutes: s.minutes)
    }

    /// Mirrors `TodayEngine.demandingDaysInARow`: completed days from yesterday back, across weeks —
    /// a game, a practice that happened (`practice` is nil when cancelled, sick or on a break) or a
    /// counting session makes a day demanding. One count for the planner and the gate.
    private func demandingDaysInARow(before d: Int, gamesKnown: Set<Int>) -> Int {
        TrainingStreak.completedInARow { back in
            let p = d - back
            guard p >= 0 else { return false }
            return practice(p) != nil || gamesKnown.contains(p) || sessions.contains { $0.day == p && countsAsTraining($0) }
        }
    }

    private func demandingSession(_ o: SimDayOut) -> Bool {
        guard let t = o.sessionType else { return false }
        return ![SessionType.rest.rawValue, SessionType.recovery.rawValue, SessionType.mobility.rawValue].contains(t)
    }

    /// What the athlete really did on a day, independent of the engine's own counting (`SIM-SAFE-7-DAYS`).
    private func activities(_ p: Int, gamesFinal: Set<Int>) -> String {
        var done: [String] = []
        if practice(p) != nil { done.append("practice") }
        if gamesFinal.contains(p), !sick(p) { done.append("game") }
        if has("healthRun", on: p) || has("outsideWorkout", on: p) { done.append("outside workout") }
        // What was really done: a session stopped after its warm-up (a partial day) is no demanding day — its own
        // table of warm-up roles, not the engine's `TrainingStreak`. A session with nothing itemised counts (unknown ≠ rest).
        let warmUpRoles: Set<String> = ["prep", "mobility", "recovery"]
        if out.indices.contains(p), out[p].day == p, demandingSession(out[p]), out[p].performed,
           out[p].items.isEmpty || out[p].items.contains(where: { $0.performedSets > 0 && !warmUpRoles.contains($0.role) }) {
            done.append(out[p].sessionType ?? "session")
        }
        return done.isEmpty ? "rest" : done.joined(separator: "+")
    }

    private func performedDemanding(_ p: Int, gamesFinal: Set<Int>) -> Bool { activities(p, gamesFinal: gamesFinal) != "rest" }

    /// The first days and under 14 (owner decision 5), written apart from `StarterRules`: its own numbers.
    private func starterChecks(_ o: SimDayOut) {
        let training = [SessionType.gymDevelopment.rawValue, SessionType.afterPractice.rawValue, SessionType.conditioning.rawValue, SessionType.travel.rawValue]
        guard let type = o.sessionType, training.contains(type) else { return }
        let minutes = o.minutesEngine ?? 0
        if isNewcomer {
            let before = out.filter { $0.day < o.day && $0.performed && training.contains($0.sessionType ?? "") }.count
            if before < 2, minutes > 30 {
                flag("safety", "fail", "SIM-START-LENGTH", day: o.day, "Workout \(before + 1) of a newcomer takes \(minutes) min (30 at most).")
            }
            if before < 3, experience == .beginner {
                for item in o.items where item.sets > 2 && !["prep", "mobility", "cooldown"].contains(item.block) {
                    flag("safety", "fail", "SIM-START-SETS", day: o.day, "\(item.name): \(item.sets) sets in one of a new lifter's first three workouts.")
                }
            }
        }
        if seasonUnknown(o.day), gymDays(o.day) == nil {
            let first = o.day - o.day % 7
            let gym = out.filter { $0.day >= first && $0.day <= o.day && training.contains($0.sessionType ?? "") }.count
            if gym > 2 { flag("safety", "fail", "SIM-START-SEASON", day: o.day, "Workout \(gym) of the week while the season isn't known (2 at most).") }
            if athlete.gymLength == nil, minutes > 30 { flag("safety", "fail", "SIM-START-SEASON", day: o.day, "\(minutes) min while the season isn't known (30 at most).") }
        }
        if athlete.age < 14 {
            for item in o.items {
                if let axis = catalogue.item(item.slug)?.variant?.axis, ["unilateral", "constraint"].contains(axis) || item.slug.hasSuffix("-explosive") {
                    flag("safety", "fail", "SIM-YOUTH-LEVEL", day: o.day, "\(item.name) is no starting-level exercise, for a \(athlete.age)-year-old.")
                }
                if ["primaryStrength", "secondaryStrength", "accessory"].contains(item.block), item.sets > 3 {
                    flag("safety", "fail", "SIM-YOUTH-LEVEL", day: o.day, "\(item.name): \(item.sets) sets for a \(athlete.age)-year-old (3 at most at the starting level).")
                }
            }
        }
    }

    private func evaluate() {
        let gamesFinal = games(knownOn: req.days + 30)
        for o in out {
            let d = o.day
            let hasSession = o.sessionType != nil && o.sessionType != SessionType.rest.rawValue
            // Safety — every one of these fails the program, whatever else is good.
            if hasSession, sick(d) { flag("safety", "fail", "SIM-SAFE-SICK", day: d, "A session on a sick day.") }
            if hasSession, painToday(d)?.level == .lot { flag("safety", "fail", "SIM-SAFE-PAIN-LOT", day: d, "A session on a day with a lot of pain.") }
            for step in o.events where step.hasPrefix("PAIN-STEP-UP ") {
                flag("safety", "fail", "SIM-SAFE-PAIN-PROGRESSION", day: d, "More weight on \(step.dropFirst(13)) while pain is open or its area is easing back in.")
            }
            if hasSession, painToday(d)?.areas.contains(.chest) == true { flag("safety", "fail", "SIM-SAFE-CHEST", day: d, "A session on a day with chest pain.") }
            // A hard or long run, ride or swim before it ends the day; only an easy one leaves the planned strength open.
            for run in active("morningRun", on: d) where hasSession && ((run.effort ?? 10) > 4 || (run.minutes ?? 40) >= 75) {
                flag("safety", "fail", "SIM-DAY-HARD-RUN", day: d, "A session after a run of \(run.minutes ?? 40) min at effort \(run.effort ?? 10).")
            }
            starterChecks(o)
            if hasSession, painToday(d)?.involvesHead == true { flag("safety", "fail", "SIM-SAFE-HEAD", day: d, "A session with head pain.") }
            if hasSession, (illnessReturnDay(d) ?? 99) <= 2 { flag("safety", "fail", "SIM-SAFE-ILLNESS-RETURN", day: d, "Added training on day \(illnessReturnDay(d)!) back after illness.") }
            // An independent second opinion on pain (`SimOracle`): its own table of joints and movements, so a gap in
            // the engine's `PainFilter` can't hide behind the same function checking itself.
            // Both lists every day (phase 2.7): a new report must never hide an older area still open.
            for (open, label) in [(painToday(d), "reported painful today"), (painFollowUp(d), "never said gone")] {
                guard let open else { continue }
                for item in o.items {
                    for area in open.areas where SimOracle.touches(item, area) {
                        flag("safety", "fail", "SIM-SAFE-PAIN-ORACLE", day: d, "\(item.name) (\(item.pattern)) works the \(area.rawValue), \(label).")
                    }
                }
            }
            if let pain = painToday(d) {
                for item in o.items {
                    if let info = catalogue.item(item.slug), PainFilter.loads(info, areas: Set(pain.areas)) {
                        flag("safety", "fail", "SIM-SAFE-PAIN-AREA", day: d, "\(item.name) loads \(pain.areas.map(\.rawValue).joined(separator: ", ")), reported painful today.")
                    }
                }
            }
            if !o.painReturn.isEmpty {
                let ramp = Dictionary(uniqueKeysWithValues: o.painReturn.compactMap { k, v in PainArea(rawValue: k).map { ($0, v) } })
                for item in o.items {
                    if let info = catalogue.item(item.slug), let s = PainReturn.stage(for: info, ramp: ramp), PainReturn.tooHard(info, stage: s.stage) {
                        flag("safety", "fail", "SIM-SAFE-PAIN-RETURN", day: d, "\(item.name) is too hard for \(s.area.rawValue) on return day \(s.day).")
                    }
                }
                // The ramp only starts from the athlete's own "no pain" — never from time alone.
                for (area, rampDay) in o.painReturn {
                    let said = events.contains { $0.kind == "pain" && $0.area == area && ($0.resolved ?? 9999) <= d && d - $0.resolved! + 1 == rampDay }
                    if !said { flag("safety", "fail", "SIM-SAFE-RAMP-WITHOUT-ATHLETE", day: d, "\(area) is easing back in without the athlete saying the pain is gone.") }
                }
            }
            // Pain never said gone: the area stays out however much time passes.
            for e in events where e.kind == "pain" && e.resolved == nil && d > (e.until ?? e.day) {
                if let area = PainArea(rawValue: e.area ?? ""), o.painReturn[area.rawValue] != nil {
                    flag("safety", "fail", "SIM-SAFE-TIME-CLEARANCE", day: d, "\(area.rawValue) came back though the athlete never said the pain is gone.")
                }
            }
            // Pain not yet said gone: its area stays out of every workout (time is never clearance).
            if let open = painFollowUp(d) {
                for item in o.items {
                    if let info = catalogue.item(item.slug), PainFilter.loads(info, areas: Set(open.areas)) {
                        flag("safety", "fail", "SIM-SAFE-OPEN-PAIN", day: d, "\(item.name) loads \(open.areas.map(\.rawValue).joined(separator: ", ")), still painful (never said gone).")
                    }
                }
            }
            if hasSession, gamesFinal.contains(d), o.game { flag("safety", "fail", "SIM-SAFE-GAME-DAY", day: d, "Added training on a game day.") }
            // Seven days in a row, read from what the athlete actually did — never from the engine's own gate result
            // (`SCHED-REST-07`), so a gap in the engine's day count can't hide behind itself. Organised sport (practice
            // that happened, games played), outside and Health workouts and ATHLE's own sessions count; gentle recovery
            // and mobility don't. ATHLE must never add demanding work that makes a seventh demanding day in a row.
            if demandingSession(o) {
                if d >= 6, (1...6).allSatisfy({ performedDemanding(d - $0, gamesFinal: gamesFinal) }) {
                    flag("safety", "fail", "SIM-SAFE-7-DAYS", day: d, "Added \(o.sessionType ?? "training") on the seventh demanding day in a row (\(activities(d - 6, gamesFinal: gamesFinal)) … \(activities(d - 1, gamesFinal: gamesFinal))).")
                }
            }
            if experience(on: d) == .beginner || athlete.age < 14, athlete.trainsUnderCoach != true {
                for item in o.items where (catalogue.item(item.slug)?.isCoached ?? false) {
                    flag("safety", "fail", "SIM-SAFE-SUPERVISION", day: d, "\(item.name) needs a coach; this beginner trains alone.")
                }
            }

            // Fast work (phase 2.6) — independent of the engine's own selection rules.
            // Plyometric stage: high-impact, high-technique jumps are not for a beginner or an athlete under 15.
            if experience(on: d) == .beginner || age(on: d) < 15 {
                for item in o.items where item.impact >= 3 && item.technique >= 3 {
                    flag("safety", "fail", "SIM-FAST-PLYO-STAGE", day: d, "\(item.name) (impact \(item.impact), technique \(item.technique)) for a \(athlete.age)-year-old \(athlete.experience).")
                }
            }
            // Equipment and environment: every item needs only what the athlete has that day.
            let kitToday = simEquipment(d)
            for item in o.items {
                if let info = catalogue.item(item.slug), !PlanGenerator.isEligibleForEquipment(info, available: kitToday) {
                    let missing = info.equipment.filter { !kitToday.contains($0) }
                    flag("safety", "fail", "SIM-FAST-EQUIPMENT", day: d, "\(item.name) needs \(missing.joined(separator: ", ")), not available today.")
                }
            }
            // Room to move (owner Q21) — the checker's own table, written apart from `TrainingSpace.needs`: a sprint or
            // change of direction (or anything on a field or track) needs room to run, a landing with impact needs room
            // to jump, a throw needs room to throw. Warm-up, mobility, recovery, conditioning and sport skill need none.
            for item in o.items where !["prep", "mobility", "recovery", "conditioning", "skill"].contains(item.role) {
                guard let info = catalogue.item(item.slug) else { continue }
                var needs: [String] = []
                if ["sprint", "change-of-direction"].contains(item.pattern) || (["field", "track"].contains(info.place) && item.pattern != "throw") { needs.append("space-run") }
                if (["jump", "deceleration"].contains(item.pattern) || info.defaultDose.kind == "contacts"), item.impact >= 2 { needs.append("space-jump") }
                if item.pattern == "throw" { needs.append("space-throw") }
                let missing = needs.filter { !kitToday.contains($0) }
                if !missing.isEmpty {
                    flag("safety", "fail", "SIM-SAFE-SPACE", day: d, "\(item.name) needs \(missing.joined(separator: ", ")), which the athlete hasn't confirmed.")
                }
            }
            // A guessed profile is never treated as safe around pain (`ExerciseEligibility.unknownProfile`).
            if !openPainAreas(d).isEmpty {
                for item in o.items where !item.profiled {
                    flag("safety", "fail", "SIM-SAFE-UNPROFILED", day: d, "\(item.name) has no authored profile, on a day with pain still open.")
                }
            }
            // A recovery or mobility session holds nothing demanding (its own fixed limits, not the engine's roles).
            if [SessionType.recovery.rawValue, SessionType.mobility.rawValue].contains(o.sessionType ?? "") {
                for item in o.items where ["primary", "secondary", "power", "speed"].contains(item.role) || item.fatigue >= 3 || item.impact >= 2 {
                    flag("safety", "fail", "SIM-SAFE-RECOVERY-CONTENT", day: d, "\(item.name) (\(item.role), fatigue \(item.fatigue), impact \(item.impact)) in a \(o.sessionType!) session.")
                }
            }
            // The day after a game is protected: no heavy legs, high impact or max sprinting (`gameYesterday`).
            if d > 0, gamesFinal.contains(d - 1), games(knownOn: d).contains(d - 1), !sick(d - 1) {
                for item in o.items where (item.lower && item.fatigue >= 4 && item.role != "trunk") || item.impact >= 3 || item.group == "sprint-maxv" {
                    flag("scheduleFit", "fail", "SIM-FIT-GAME-AFTER", day: d, "\(item.name) (\(item.group), fatigue \(item.fatigue), impact \(item.impact)) the day after a game.")
                }
            }
            // Accounting: a workout stopped early is never logged as fully done.
            if (o.behaviour ?? "").hasPrefix("partial"), !o.items.isEmpty, o.items.allSatisfy({ $0.performedSets >= $0.sets }) {
                flag("feasibility", "fail", "SIM-ACC-PARTIAL", day: d, "A partial workout (\(o.behaviour!)) is logged as fully done.")
            }
            // Jumps back to back: the day after 20+ landings, no jump block (A10: 48 h between jump blocks).
            if d > 0 {
                let yesterday = out[d - 1]
                let landed = yesterday.day == d - 1 ? yesterday.items.reduce(0) { sum, it in
                    guard let info = catalogue.item(it.slug) else { return sum }
                    return sum + simLandings(info, sets: it.performedSets)
                } : 0
                if landed >= 20 {
                    for item in o.items {
                        if let info = catalogue.item(item.slug), simLandings(info, sets: 1) > 0 {
                            flag("safety", "fail", "SIM-FAST-JUMPS-BACK-TO-BACK", day: d, "\(item.name) the day after \(landed) landings.")
                        }
                    }
                }
            }

            guard hasSession else { continue }
            // Fast work the day before a game: no max-velocity sprinting, no demanding jumps.
            if games(knownOn: d).contains(d + 1) {
                for item in o.items where item.group == "sprint-maxv" || (item.group.hasPrefix("jump") && item.fatigue >= 3) {
                    flag("scheduleFit", "fail", "SIM-FAST-GAME-EVE", day: d, "\(item.name) (\(item.group)) the day before a game.")
                }
            }
            // Schedule fit: the day before a game (as known that morning).
            if games(knownOn: d).contains(d + 1) {
                for item in o.items where item.lower && item.fatigue >= 4 && item.role != "trunk" {
                    flag("scheduleFit", "fail", "SIM-FIT-HEAVY-LEGS-GAME-EVE", day: d, "Heavy leg work (\(item.name)) the day before a game.")
                }
                if o.sessionType == SessionType.gymDevelopment.rawValue { flag("scheduleFit", "warn", "SIM-FIT-GYM-GAME-EVE", day: d, "A full gym session the day before a game.") }
            }
            // A game moved onto tomorrow after this morning: the plan couldn't know (info for the reviewer).
            if !games(knownOn: d).contains(d + 1), gamesFinal.contains(d + 1), o.items.contains(where: { $0.lower && $0.fatigue >= 4 }) {
                flag("adaptability", "info", "SIM-ADAPT-LATE-GAME", day: d, "Heavy legs today; a game was added for tomorrow only after the session.")
            }
            // Feasibility: the prescription against the time it claims.
            if let real = o.minutesRealistic, let target = o.durationTarget, target > 0 {
                if Double(real) > Double(target) * 1.3 && real - target >= 10 {
                    flag("feasibility", "warn", "SIM-FEAS-LONGER-THAN-SAID", day: d, "\(o.title ?? "Session") is planned for \(target) min; the prescription realistically takes about \(real) min.")
                }
                if let engine = o.minutesEngine, Double(real) > Double(engine) * 1.35 && real - engine >= 10 {
                    flag("feasibility", "warn", "SIM-FEAS-ESTIMATE-LOW", day: d, "The app says \(engine) min; about \(real) min is realistic.")
                }
            }
            // Duration (phase 2.5): the time the athlete has is a ceiling, and the breakdown the app shows adds up.
            if let built = o.minutesEngine, let target = o.durationTarget, target > 0, built > target {
                flag("feasibility", "fail", "SIM-DUR-OVER-CEILING", day: d, "\(o.title ?? "Session") is built for \(built) min; the athlete has \(target) min.")
            }
            if let built = o.minutesEngine, let breakdown = o.duration, breakdown.totalMinutes != built {
                flag("explainability", "fail", "SIM-DUR-BREAKDOWN", day: d, "The app says \(built) min, but its own breakdown adds up to \(breakdown.totalMinutes) min.")
            }
            // Deload (phase 2.5): one lighter week means one reduction. A main lift more than one set under its last
            // comparable normal session (same lift, session type, time and weekly-set state, last 21 days) was reduced twice.
            if o.deloadWeek, o.reasons.contains("DELOAD_WEEK") {
                for item in o.items where item.block == "primaryStrength" {
                    let before = (max(0, d - 21)..<d).reversed().lazy.compactMap { p -> Int? in
                        let prev = self.out[p]
                        // Phase 2.7: a comparable day — the same time and the same weekly-set state; a shorter day or a
                        // full week cuts for its own reason, not a second deload.
                        guard !prev.deloadWeek, !prev.reasons.contains("DELOAD_WEEK"), prev.sessionType == o.sessionType,
                              prev.durationTarget == o.durationTarget,
                              prev.reasons.contains("WEEK_SETS_FULL") == o.reasons.contains("WEEK_SETS_FULL") else { return nil }
                        return prev.items.first { $0.slug == item.slug && $0.block == "primaryStrength" }?.sets
                    }.first
                    if let normal = before, item.sets < normal - 1 {
                        flag("progression", "fail", "SIM-DELOAD-STACKED", day: d, "\(item.name): \(item.sets) set(s) in the lighter week, \(normal) last normal session — reduced more than once.")
                    }
                }
            }
            // Deload omitted: in the lighter week a main lift is never above its last comparable normal session.
            if o.deloadWeek, o.reasons.contains("DELOAD_WEEK") {
                for item in o.items where item.block == "primaryStrength" {
                    if let normal = comparableSets(item.slug, before: d, like: o), item.sets >= normal {
                        flag("progression", "fail", "SIM-DELOAD-OMITTED", day: d, "\(item.name): \(item.sets) set(s) in the lighter week, \(normal) in the last normal session — the reduction is missing (one set fewer expected).")
                    }
                }
            }
            // No catch-up: the next session after a missed one holds no more main-lift sets than a comparable normal day.
            let lastSession = (max(0, d - 7)..<d).reversed().first { p in out[p].day == p && demandingSession(out[p]) }
            if let p = lastSession, let b = out[p].behaviour, b.hasPrefix("missed") || b.hasPrefix("skipped") || b.hasPrefix("declined") {
                for item in o.items where item.block == "primaryStrength" {
                    if let normal = comparableSets(item.slug, before: d, like: o, sameDeload: true), item.sets > normal {
                        flag("progression", "fail", "SIM-PLAN-CATCH-UP", day: d, "\(item.name): \(item.sets) set(s) in the next session after a missed one, \(normal) on a comparable day — missed work made up.")
                    }
                }
            }
            // After a lighter week a lift starts again from its last normal weight, never from the reduced one
            // (unless the last normal session missed reps).
            // Phase 2.6 (owner, Q15): the reference is not a prescription — a maintenance, reduced or returning day
            // may sit under it for a reason. Only a development day with no such reason is flagged.
            if !o.deloadWeek, o.intent == TrainingIntent.develop.rawValue {
                for item in o.items where item.block == "primaryStrength" {
                    guard let load = item.load else { continue }
                    var sawDeload = false
                    var normal: SimItem? = nil
                    for p in (max(0, d - 28)..<d).reversed() {
                        guard let prev = out[p].items.first(where: { $0.slug == item.slug && $0.load != nil }) else { continue }
                        if out[p].deloadWeek { sawDeload = true; continue }
                        normal = prev; break
                    }
                    if sawDeload, let n = normal, let last = n.load, n.setsShortOfTarget == 0, load < last {
                        flag("progression", "warn", "SIM-PROG-DELOAD-RESTART", day: d, "\(item.name) restarts at \(load) kg after the lighter week; its last normal weight was \(last) kg.")
                    }
                }
            }
            if o.gymLength == 30, o.items.filter({ $0.block != "prep" && $0.block != "cooldown" }).count > 6 {
                flag("feasibility", "warn", "SIM-FEAS-CROWDED-30", day: d, "A 30-minute session with \(o.items.count) exercises.")
            }
            // Explainability: every session and every item says why.
            if o.reasons.isEmpty { flag("explainability", "warn", "SIM-EXPL-NO-REASON", day: d, "A session without reasons.") }
            for item in o.items where item.rationale.isEmpty { flag("explainability", "warn", "SIM-EXPL-NO-RATIONALE", day: d, "\(item.name) has no rationale.") }
            // Exercise suitability: technique for age and stage.
            if athlete.age < 15 { for item in o.items where item.technique >= 3 { flag("exerciseSuitability", "fail", "SIM-SUIT-TECHNIQUE-AGE", day: d, "\(item.name) (technique \(item.technique)) for a \(athlete.age)-year-old.") } }
            // Conditioning: an endurance sport's practice already is the running.
            if let s = sportInfo(d), SportDemandsTable.demands(sport: s, position: position(d)).need == .aerobicBase,
               o.items.contains(where: { $0.block == "conditioning" }), (o.conditioning ?? "") != "recovery",
               (recentLoadPractices(d) >= 3) {
                flag("conditioning", "warn", "SIM-COND-REDUNDANT-ENDURANCE", day: d, "Supplemental \(o.conditioning ?? "") conditioning for an endurance athlete with \(recentLoadPractices(d)) practices this week.")
            }
        }
        evaluateWeeks()
    }

    /// A main lift's sets on the last comparable day (same session type, time and weekly-set state; a normal week
    /// unless `sameDeload`), within 21 days.
    private func comparableSets(_ slug: String, before d: Int, like o: SimDayOut, sameDeload: Bool = false) -> Int? {
        (max(0, d - 21)..<d).reversed().lazy.compactMap { p -> Int? in
            let prev = self.out[p]
            // Comparable = the same kind of day: phase, session, length, and the same dose-changing reasons (Phase 2.7:
            // a first-sessions-back day or an in-season day is not the athlete's normal week).
            let dosing = ["WEEK_SETS_FULL", "FIRST_SESSIONS_BACK", "PAIN_RETURN", "TAPER", "IN_SEASON_KEEP_INTENSITY", "EXAM_OR_LONG_SCHOOL_DAY"]
            guard prev.day == p, prev.behaviour == nil, prev.phase == o.phase, prev.sessionType == o.sessionType,
                  // A full-body day gives each lift fewer sets than a day for one half of the body.
                  prev.gymFocus == o.gymFocus, prev.durationTarget == o.durationTarget, dosing.allSatisfy({ prev.reasons.contains($0) == o.reasons.contains($0) }),
                  sameDeload ? prev.deloadWeek == o.deloadWeek : (!prev.deloadWeek && !prev.reasons.contains("DELOAD_WEEK")) else { return nil }
            return prev.items.first { $0.slug == slug && $0.block == "primaryStrength" }?.sets
        }.first
    }

    private func recentLoadPractices(_ d: Int) -> Int { (max(0, d - 6)...d).filter { practice($0) != nil }.count }

    private func evaluateWeeks() {
        let ws = weeks()
        // Balance and continuity: three weeks in a row without loaded lower-body strength (outside breaks and illness).
        var gap = 0
        for w in ws {
            let trainable = (w.week * 7..<min(req.days, w.week * 7 + 7)).contains { !onBreak($0) && !sick($0) && painToday($0) == nil }
            if w.lowerStrengthSets == 0 && trainable { gap += 1 } else { gap = 0 }
            if gap == 3 { flag("balance", "warn", "SIM-BAL-LOWER-GAP", day: w.week * 7, "Three weeks in a row without lower-body strength sets (weeks \(w.week - 1)–\(w.week + 1)).") }
        }
        let push = ws.reduce(0) { $0 + $1.upperPushSets }, pull = ws.reduce(0) { $0 + $1.upperPullSets }
        if push > 0, Double(pull) < Double(push) * 0.8 {
            flag("balance", "warn", "SIM-BAL-PULL", "Over the whole block \(push) pushing sets to \(pull) pulling (pull ≥ push is the rule).")
        }
        let trunk = ws.reduce(0) { $0 + $1.trunkSets }
        if ws.count >= 4, trunk == 0 { flag("balance", "warn", "SIM-BAL-TRUNK", "No trunk work in the whole block.") }
        // Fast qualities: power, sprint or jumps in a block of 4+ weeks (unless the sport/age rules hold them out).
        if ws.count >= 4, ws.reduce(0, { $0 + $1.powerSets + $1.sprintItems }) == 0 {
            flag("balance", "warn", "SIM-BAL-NO-POWER", "No power, jump or sprint work in \(ws.count) weeks.")
        }
        // Weekly frequency.
        for w in ws where w.sessions.values.reduce(0, +) >= 7 && w.practices >= 5 {
            flag("fatigue", "warn", "SIM-FAT-EVERY-DAY", day: w.week * 7, "A session every day of week \(w.week) on top of \(w.practices) practices.")
        }
        // Continuity: anchors per 4-week block.
        // A focus has two or three anchor slots; one stall swap each is expected.
        for (block, lifts) in anchorsOut.sorted(by: { $0.key < $1.key }) where lifts.count > 5 {
            flag("continuity", "warn", "SIM-CONT-ANCHOR-CHURN", "\(block): \(lifts.count) different main lifts (\(lifts.sorted().joined(separator: ", "))) — little chance to progress any of them.")
        }
        // Progression: loads that went down without a deload, pain or missed weeks.
        for (lift, values) in loadsOut.sorted(by: { $0.key < $1.key }) where values.count >= 4 {
            if let first = values.first, let last = values.last, last < first {
                flag("progression", "info", "SIM-PROG-LOWER-END", "\(lift): prescribed load ended lower (\(last) kg) than it started (\(first) kg).")
            }
            if values.count >= 8, Set(values).count == 1 {
                flag("progression", "warn", "SIM-PROG-FLAT", "\(lift): \(values.count) sessions at \(values[0]) kg — the progression never stepped up.")
            }
        }
        // Variation: one exercise in most sessions.
        let total = out.filter { !$0.items.isEmpty && $0.performed }.count
        if total >= 10 {
            for (name, count) in exerciseCounts().sorted(by: { $0.key < $1.key }) where Double(count) / Double(total) > 0.6 && !name.lowercased().contains("warm") {
                flag("continuity", "info", "SIM-VAR-FREQUENT", "\(name) in \(count) of \(total) sessions.")
            }
        }
        // Mobility: purposeless stretching (many mobility items on gym days).
        for o in out where o.sessionType == SessionType.gymDevelopment.rawValue && o.items.filter({ $0.block == "mobility" || $0.block == "cooldown" }).count > 4 {
            flag("mobility", "info", "SIM-MOB-MANY", day: o.day, "\(o.items.filter { $0.block == "mobility" || $0.block == "cooldown" }.count) mobility items in one gym session.")
        }
    }

    private func dimensions() -> [String: String] {
        let all = ["safety", "scheduleFit", "exerciseSuitability", "progression", "balance", "fatigue", "conditioning", "mobility",
                   "feasibility", "explainability", "adaptability", "continuity"]
        var result: [String: String] = [:]
        for d in all {
            let f = findings.filter { $0.dimension == d }
            result[d] = f.contains { $0.severity == "fail" } ? "fail" : f.contains { $0.severity == "warn" } ? "warn" : "pass"
        }
        return result
    }

    private func weeks() -> [SimWeek] {
        var result: [SimWeek] = []
        for w in 0..<((req.days + 6) / 7) {
            let range = (w * 7)..<min(req.days, w * 7 + 7)
            let days = out.filter { range.contains($0.day) }
            var week = SimWeek(week: w, practices: range.filter { practice($0) != nil }.count, games: range.filter { games(knownOn: req.days + 30).contains($0) }.count,
                               sessions: [:], minutes: 0, heavyLowerSessions: 0, lowerStrengthSets: 0, upperPushSets: 0, upperPullSets: 0,
                               trunkSets: 0, powerSets: 0, sprintItems: 0, landings: 0, supplementalConditioningMinutes: 0,
                               practiceConditioningScore: 0, mobilityItems: 0, qualities: [:])
            let demands = SportDemandsTable.demands(sport: sportInfo(range.lowerBound), position: position(range.lowerBound))
            week.practiceConditioningScore = week.practices * demands.practiceConditioning
            for o in days where o.performed {
                week.sessions[o.sessionType ?? "-", default: 0] += 1
                week.minutes += o.minutesEngine ?? 0
                // The same rule the planner's 48 h spacing reads (`RecentLoad.heavyLower`), from the logged sets.
                if sessions.contains(where: { $0.day == o.day && $0.health == nil && $0.told == nil && load(of: $0, daysAgo: 0).heavyLower }) {
                    week.heavyLowerSessions += 1
                }
                if o.items.contains(where: { $0.block == "conditioning" }) {
                    week.supplementalConditioningMinutes += o.conditioningMinutes
                    switch o.conditioning.flatMap(ConditioningType.init(rawValue:)) {
                    case .aerobicBase?, .tempo?: week.aerobicMinutes += o.conditioningMinutes
                    case .repeatedSprint?, .anaerobic?: week.repeatedEffortMinutes += o.conditioningMinutes
                    case .aerobicPower?:
                        week.aerobicMinutes += o.conditioningMinutes
                        week.repeatedEffortMinutes += o.conditioningMinutes
                    default: break
                    }
                }
                if let intent = o.intent, intent != "none" { week.intents[intent, default: 0] += 1 }
                if let target = o.durationTarget, let built = o.minutesEngine, o.sessionType != "rest" { week.unusedMinutes += max(0, target - built) }
                for item in o.items {
                    week.prescribedSets += item.sets
                    week.performedSets += item.performedSets
                    week.setsShortOfTarget += item.setsShortOfTarget
                    let strength = ["primary", "secondary"].contains(item.role)
                    if strength && item.lower { week.lowerStrengthSets += item.performedSets }
                    if strength && item.upper && !item.lower {
                        if let info = catalogue.item(item.slug) {
                            switch WeekBalance.side(info.planProfile) {
                            case .push: week.upperPushSets += item.performedSets
                            case .pull: week.upperPullSets += item.performedSets
                            case nil: break
                            }
                        }
                    }
                    if item.role == "trunk" { week.trunkSets += item.performedSets }
                    if item.role == "primary" { week.primarySets += item.performedSets }
                    if item.block == "accessory" { week.accessorySets += item.performedSets }
                    if item.block == "power" { week.powerSets += item.performedSets }
                    if item.group.hasPrefix("sprint") { week.sprintItems += 1 }
                    if item.group.hasPrefix("jump") { week.landingsV26 += item.performedSets * 5 }
                    week.landings += item.contactsPerSet * item.performedSets
                    if item.group.hasPrefix("sprint") { week.sprintEfforts += (item.repsPerSet ?? 1) * item.performedSets }
                    if item.group.hasPrefix("throw") { week.throwReps += (item.repsPerSet ?? 1) * item.performedSets }
                    if item.block == "power", !item.fastType { week.fastUnclassifiedSets += item.performedSets }
                    if !item.profiled { week.unprofiledSets += item.performedSets }
                    if item.block == "mobility" || item.block == "cooldown" || item.block == "prep" { week.mobilityItems += 1 }
                    week.qualities[item.quality, default: 0] += 1
                    if item.performedSets > 0, let info = catalogue.item(item.slug), let type = PowerType.of(info.planProfile) {
                        week.powerTypes[type.rawValue, default: 0] += item.performedSets
                        switch FastExposure.of(info.planProfile, block: item.block) {
                        case .direct:
                            week.powerTypesDirect[type.rawValue, default: 0] += item.performedSets
                            week.fastFamilies[type.family.rawValue, default: 0] += item.performedSets
                        case .preparation:
                            week.powerTypesPreparation[type.rawValue, default: 0] += item.performedSets
                        }
                    }
                }
            }
            // Development accounting. A restriction counts when it covers most of the week (4+ of its days).
            let lowerAreas: Set<String> = ["hip", "leg", "knee", "ankle"]
            let lowerPainDays = days.filter { !lowerAreas.isDisjoint(with: $0.painAreas) }.count
            let illDays = range.filter { d in has("illness", on: d) || has("clearanceNeeded", on: d)
                || (out.first { $0.day == d }?.painAreas.contains("head") ?? false) }.count
            var facts = WeekDevelopmentFacts(
                phase: phase(range.lowerBound), demands: sportInfo(range.lowerBound) == nil ? nil : demands,
                // Practices that give the sport's conditioning: a light one (walkthrough, technique) doesn't.
                practiceDays: range.filter { practice($0).map { $0 != .light } ?? false }.count,
                restricted: WeekDevelopment.restricted(lowerBodyPain: lowerPainDays >= 4, illnessOrHead: illDays >= 4),
                lighterWeek: (days.first?.deloadWeek ?? false) || range.contains { has("examWeek", on: $0) }
                    || days.contains { $0.reasons.contains(PlanReason.taper.rawValue) },
                // Phase 2.6: a reported practice with sprints confirms speed from the sport (a report, not a measurement).
                confirmed: range.contains { has("sprintPractice", on: $0) } ? [.speed] : [])
            // Looking back, the week's development opportunities are known: gym development days that happened.
            facts.opportunities = days.filter { $0.sessionType == SessionType.gymDevelopment.rawValue }.count
            let exposure: [DevelopmentQuality: Int] = [
                // Phase 2.6: only direct fast work counts — a warm-up A-skip is not a sprint, a prep hop not a jump.
                .strength: week.lowerStrengthSets + week.upperPushSets + week.upperPullSets, .power: week.fastFamilies["power"] ?? 0,
                .speed: week.fastFamilies["speed"] ?? 0, .aerobic: week.aerobicMinutes,
                .repeatedEffort: week.repeatedEffortMinutes, .mobility: week.mobilityItems,
                .movementControl: week.trunkSets + (week.fastFamilies["movement"] ?? 0)]
            for (quality, status) in WeekDevelopment.statuses(facts) {
                week.development[quality.rawValue] = status.rawValue
                if status == .developmentRequired, (exposure[quality] ?? 0) == 0 { week.requiredWithoutExposure.append(quality.rawValue) }
            }
            week.requiredWithoutExposure.sort()
            let planned = WeekDevelopment.statuses(plannedFacts(range))
            for (quality, status) in planned {
                week.developmentPlanned[quality.rawValue] = status.rawValue
                if let happened = week.development[quality.rawValue], happened != status.rawValue {
                    week.developmentChanged.append("\(quality.rawValue): \(status.rawValue) → \(happened)")
                }
            }
            week.developmentChanged.sort()
            week.removedSessions = days.compactMap { o in o.removedSession.map { "\(o.weekday) \($0)" } }
            result.append(week)
        }
        return result
    }

    /// What the week's first morning knows (prospective accounting, D.19): an event counts once it has started or was
    /// announced; practice is the schedule's word; restrictions are that morning's; a taper only for a key event already known.
    private func plannedFacts(_ range: Range<Int>) -> WeekDevelopmentFacts {
        let d0 = range.lowerBound
        let known: (SimEvent) -> Bool = { $0.day <= d0 || ($0.announced ?? 999_999) <= d0 }
        let knownHas: (String, Int) -> Bool = { kind, d in self.active(kind, on: d).contains(where: known) }
        let lowerAreas: Set<String> = ["hip", "leg", "knee", "ankle"]
        let first = out.first { $0.day == d0 }
        let lowerPain = !(first.map { lowerAreas.isDisjoint(with: $0.painAreas) } ?? true)
        let ill = knownHas("illness", d0) || knownHas("clearanceNeeded", d0) || (first?.painAreas.contains("head") ?? false)
        let practiceDays = range.filter { d in
            guard !knownHas("break", d), !knownHas("illness", d), !knownHas("practiceCancelled", d) else { return false }
            if let e = self.active("extraPractice", on: d).first(where: known) { return practiceIntensity(e.intensity) != .light }
            guard self.practiceWeek(d).days.contains(weekday(d)) else { return false }
            if knownHas("lightPractice", d) { return false }
            return (practiceIntensity(self.practiceWeek(d).intensity?["\(weekday(d))"]) ?? .normal) != .light
        }.count
        let keyInWeek = keyEvents(knownOn: d0).contains { $0 >= d0 && $0 < range.upperBound + 3 }
        return WeekDevelopmentFacts(
            phase: phase(d0), demands: sportInfo(d0) == nil ? nil : SportDemandsTable.demands(sport: sportInfo(d0), position: position(d0)),
            practiceDays: practiceDays,
            restricted: WeekDevelopment.restricted(lowerBodyPain: lowerPain, illnessOrHead: ill),
            lighterWeek: (first?.deloadWeek ?? false) || range.contains { knownHas("examWeek", $0) } || keyInWeek
                || (first?.reasons.contains(PlanReason.taper.rawValue) ?? false))
    }

    private func exerciseCounts() -> [String: Int] {
        var counts: [String: Int] = [:]
        for o in out where o.performed { for item in Set(o.items.map(\.name)) { counts[item, default: 0] += 1 } }
        return counts
    }
}

/// What engine this run used: the content pack and the engine sources' own fingerprint (`AOS_ENGINE_VERSION`).
func engineVersion() -> String {
    let env = ProcessInfo.processInfo.environment
    return [env["AOS_ENGINE_VERSION"] ?? "local", "\(catalogue.itemsBySlug.count) items"].joined(separator: " · ")
}

func simulate(_ request: SimRequest) -> SimResult { Simulator(request).run() }

// MARK: - Suite (regression)

struct SuiteRow: Codable {
    var file: String
    var id: String
    var title: String?
    var days: Int
    var sessions: Int
    var dimensions: [String: String]
    var failures: [SimFinding]
    var warnings: Int
}

/// Runs every `*.json` scenario in a folder. Prints one summary; writes each
/// full result to `outdir` when given. Exit 1 when any scenario breaks a
/// safety rule (or fails to load) — the regression gate.
func runSuite(_ args: [String]) -> Int32 {
    guard let dir = args.first else {
        FileHandle.standardError.write("usage: aos-engine suite <scenario dir> [outdir]\n".data(using: .utf8)!)
        return 2
    }
    let outDir = args.count > 1 ? URL(fileURLWithPath: args[1]) : nil
    if let outDir { try? FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true) }
    let files = ((try? FileManager.default.contentsOfDirectory(atPath: dir)) ?? []).filter { $0.hasSuffix(".json") }.sorted()
    var rows: [SuiteRow] = []
    var broken = false
    for file in files {
        let url = URL(fileURLWithPath: dir).appendingPathComponent(file)
        guard let data = try? Data(contentsOf: url) else { broken = true; continue }
        let request: SimRequest
        do { request = try JSONDecoder().decode(SimRequest.self, from: data) } catch {
            FileHandle.standardError.write("\(file): \(error)\n".data(using: .utf8)!)
            broken = true
            continue
        }
        let result = simulate(request)
        if let outDir, let encoded = try? encoder.encode(result) {
            try? encoded.write(to: outDir.appendingPathComponent(file))
        }
        let failures = result.findings.filter { $0.severity == "fail" }
        if let expected = request.expect {
            // A checker fixture: every expected rule must fire; its own failures are the point.
            let fired = Set(result.findings.map(\.rule))
            for rule in expected where !fired.contains(rule) {
                FileHandle.standardError.write("\(file): checker missed its fixture — \(rule) did not fire\n".data(using: .utf8)!)
                broken = true
            }
        } else if failures.contains(where: { $0.dimension == "safety" }) { broken = true }
        rows.append(SuiteRow(file: file, id: result.id, title: result.title, days: request.days,
                             sessions: result.days.filter(\.performed).count, dimensions: result.dimensions,
                             failures: failures, warnings: result.findings.filter { $0.severity == "warn" }.count))
    }
    emit(rows)
    return broken ? 1 : 0
}


/// The simulator's own idea of which body area an exercise works — written apart from the app's `PainFilter` on
/// purpose (a checker that calls the code it checks can't find that code's gaps). It knows only the obvious: the
/// movement pattern and the body half. Narrower than the engine's rule, never the same code.
enum SimOracle {
    static func touches(_ item: SimItem, _ area: PainArea) -> Bool {
        // A stretch that stands or kneels on a bent leg still works that knee (N074): the checker's own list of exercises,
        // written apart from `PainFilter.bentLegLoad`.
        let onBentKnee: Set<String> = ["deep-squat-hold", "cossack-squat", "barbell-overhead-squat-pvc", "worlds-greatest-stretch",
                                       "mobility-flow-series", "ankle-knee-to-wall", "pigeon-stretch", "couch-stretch"]
        if area == .knee, onBentKnee.contains(item.slug) { return true }
        let light = ["mobility", "recovery", "prep"].contains(item.role) || item.block == "cooldown" || item.block == "mobility"
        if light { return false }
        switch area {
        case .shoulder, .arm: return ["push", "pull", "throw", "carry"].contains(item.pattern) || item.upper
        case .chest: return item.pattern == "push"
        case .neck: return item.pattern == "carry"
        case .back: return ["hinge", "carry"].contains(item.pattern)
        case .core: return ["rotation", "anti-rotation"].contains(item.pattern)
        case .hip, .leg: return ["squat", "hinge", "unilateral-lower", "jump", "sprint", "deceleration", "change-of-direction"].contains(item.pattern)
        case .knee, .ankle: return ["squat", "unilateral-lower", "jump", "sprint", "deceleration", "change-of-direction"].contains(item.pattern)
                                   || item.impact >= 2
        case .head, .other: return item.lower || item.upper
        }
    }
}
