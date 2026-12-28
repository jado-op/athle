import Foundation

// The gym, chosen by the athlete (owner, 2026-11-19): tap Gym, pick what to
// train — upper body, legs, core, full body or "you pick" — and how long.
// Every focus has a few anchor lifts that stay the same for a block of four
// weeks, so progress is real and measurable, and accessories that rotate every
// session, so it never goes stale. "You pick" reads what was trained when,
// what has stalled, the sport, practice, games, readiness and sleep.
// Evidence: docs/GYM-ALGORITHM-RESEARCH.md.

/// What a gym session trains.
public enum GymFocus: String, Codable, Sendable, CaseIterable, Identifiable {
    case auto, upper, lower, core, full

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .auto: "ATHLE's pick"
        case .upper: "Upper body"
        case .lower: "Legs"
        case .core: "Core"
        case .full: "Full body"
        }
    }

    public var symbol: String {
        switch self {
        case .auto: "list.bullet.clipboard"
        case .upper: "figure.arms.open"
        case .lower: "figure.step.training"
        case .core: "figure.core.training"
        case .full: "figure.strengthtraining.traditional"
        }
    }

    /// The focuses an athlete can pick themselves.
    public static let choices: [GymFocus] = [.upper, .lower, .core, .full]

    /// The regions a focus loads with strength work.
    public var regions: Set<GymRegion> {
        switch self {
        case .auto: []
        case .upper: [.upper]
        case .lower: [.lower]
        case .core: [.core]
        case .full: [.upper, .lower, .core]
        }
    }

    /// The regions in a fixed order (a Set's order changes per launch; a choice or a sentence must not follow it).
    public var regionsInOrder: [GymRegion] { GymRegion.allCases.filter(regions.contains) }
}

/// How long the athlete has.
public enum GymLength: Int, Codable, Sendable, CaseIterable, Identifiable {
    case quick = 30
    case standard = 60
    case full = 90

    public var id: Int { rawValue }
    public var minutes: Int { rawValue }

    public var title: String {
        switch self {
        case .quick: "Quick"
        case .standard: "Standard"
        case .full: "Full"
        }
    }

    /// One line on what the length holds.
    public var detail: String {
        switch self {
        case .quick: "The main lifts, nothing extra"
        case .standard: "Main lifts, fast strength, extra exercises"
        case .full: "Everything, with endurance at the end"
        }
    }
}

/// A body region, for "what was trained when".
public enum GymRegion: String, Codable, Sendable, CaseIterable {
    case upper, lower, core

    public var title: String {
        switch self {
        case .upper: "upper body"
        case .lower: "legs"
        case .core: "core"
        }
    }

    /// Days a region wants between hard strength sessions: heavy legs 72 h,
    /// upper body 48 h, core any day (research rule 3, Sousa 2024).
    var recoveryDays: Int {
        switch self {
        case .lower: 3
        case .upper: 2
        case .core: 0
        }
    }

    /// Days between sessions that keep the region developing (about twice a
    /// week per muscle group; core every other day is fine).
    var targetGap: Double {
        switch self {
        case .lower: 3.5
        case .upper: 3.5
        case .core: 2.5
        }
    }
}

/// What the athlete's own training history says about each region.
public struct GymHistory: Sendable, Equatable {
    /// Days since the region last got strength work (nil: not in the last 14 days).
    public var daysSince: [GymRegion: Int]
    /// Sessions that trained the region in the last 7 days.
    public var weekCount: [GymRegion: Int]
    /// Anchor lifts that haven't gone up in their last three sessions.
    public var stalledAnchors: Set<String>
    /// Regions with a stalled anchor.
    public var stalledRegions: Set<GymRegion>
    /// Regions with a lift that may be on a plateau (`LiftStanding`): only then is a related lift explained by it.
    public var plateauRegions: Set<GymRegion> = []
    /// The accessories of the last session per focus, so the next one rotates.
    public var lastAccessories: [GymFocus: Set<String>]
    /// Hours slept last night when a watch or Health measured it (nil: not measured).
    public var measuredSleepHours: Double?
    /// Average measured sleep over the last three nights (nil: fewer than two nights measured).
    public var measuredSleepAverage: Double?
    /// When the region's last session was a workout from Health the athlete
    /// rated: the days it wants after that effort (`WorkoutTagging.recoveryDays`).
    public var recoveryOverride: [GymRegion: Int]
    /// The twin lengthened leg rest after the newest hard leg session (T10):
    /// the rest the legs would have had otherwise, and the twin's days. Lets
    /// the advisor say *why* legs wait one more day.
    public var legsUsualDays: Int? = nil
    public var legsTwinDays: Int? = nil
    /// A big push-up day that holds the upper body (`PushUpLoad`), so the advisor can name it.
    public var pushUps: PushUpLoad.Exposure? = nil
    /// Any strength workout in the athlete's whole history. Without one nothing is said about the past (F091, F312), and the
    /// first pick is a bit of everything.
    public var everTrained: Bool = true

    /// The upper body's gym-only clock, before push-ups were folded in (nil: no gym upper session in two weeks).
    public var gymUpperDaysSince: Int? = nil
    public var gymUpperRecovery: Int = GymRegion.upper.recoveryDays

    /// The newest hard run, ride or game from Health that keeps heavy legs out (`WeekBalance.legBand`).
    /// Kept apart from `daysSince`: a run isn't leg *strength*, so it never makes leg day less due.
    public var legCardio: LegCardio? = nil
    /// The last 7 days' pushing and pulling sets, push-ups included.
    public var sides = WeekBalance.Sides()
    /// The last 7 days' working sets per muscle group (`WeekBalance.groupSets`).
    public var groupSets: [MuscleGroup: Double] = [:]

    /// The upper body waits only because of push-ups: the gym sessions alone would have it ready.
    var upperHeldByPushUps: Bool {
        guard let push = pushUps, push.recoveryDays - push.daysAgo > 0 else { return false }
        guard let gym = gymUpperDaysSince else { return true }
        return gym >= gymUpperRecovery
    }

    /// Days until legs are ready, while only the twin's extra time holds them.
    public var legsHeldByTwin: Int? {
        guard let usual = legsUsualDays, let twin = legsTwinDays, let since = daysSince[.lower],
              since >= usual, twin - since > 0 else { return nil }
        return twin - since
    }

    public init(daysSince: [GymRegion: Int] = [:], weekCount: [GymRegion: Int] = [:], stalledAnchors: Set<String> = [],
                stalledRegions: Set<GymRegion> = [], lastAccessories: [GymFocus: Set<String>] = [:],
                measuredSleepHours: Double? = nil, measuredSleepAverage: Double? = nil,
                recoveryOverride: [GymRegion: Int] = [:]) {
        self.recoveryOverride = recoveryOverride
        self.daysSince = daysSince
        self.weekCount = weekCount
        self.stalledAnchors = stalledAnchors
        self.stalledRegions = stalledRegions
        self.lastAccessories = lastAccessories
        self.measuredSleepHours = measuredSleepHours
        self.measuredSleepAverage = measuredSleepAverage
    }

    /// Days the region wants between hard sessions, after its last one.
    public func recoveryDays(_ region: GymRegion) -> Int {
        recoveryOverride[region] ?? region.recoveryDays
    }

    /// Regions still recovering, with the days until they're ready for hard
    /// work again (1 = tomorrow). Legs first, then upper body, then core.
    public var stillRecovering: [(region: GymRegion, days: Int)] {
        [GymRegion.lower, .upper, .core].compactMap { region in
            var left = daysSince[region].map { recoveryDays(region) - $0 } ?? 0
            if region == .lower, let cardio = legCardio { left = max(left, cardio.daysLeft) }
            return left > 0 ? (region, left) : nil
        }
    }

    /// Legs wait only because of a hard run, ride or game: lifting alone would have them ready.
    var legsHeldByCardio: LegCardio? {
        guard let cardio = legCardio, cardio.holdsLegs else { return nil }
        guard let since = daysSince[.lower] else { return cardio }
        return since >= recoveryDays(.lower) ? cardio : nil
    }
}

/// The athlete's gym choice for a session, resolved (never `.auto`).
public struct GymRequest: Sendable, Equatable {
    public var focus: GymFocus
    public var length: GymLength
    /// Stable for a block of four weeks: the anchors are picked with it.
    public var anchorSeed: String
    public var stalledAnchors: Set<String>
    public var lastAccessories: Set<String>
    /// Why this focus, in one sentence (from the advisor, or the athlete's own pick).
    public var note: String?
    /// The other reasons and the numbers behind them, whole sentences, for "Why this one?".
    public var details: [String] = []
    /// The advisor found nothing meaningful left to train today (Phase 2.7, owner Q1): only core was open and core
    /// had no reason of its own. Set only when the athlete didn't pick the focus; the planner then plans rest.
    public var noMeaningfulFocus: Bool = false

    public init(focus: GymFocus, length: GymLength, anchorSeed: String, stalledAnchors: Set<String> = [],
                lastAccessories: Set<String> = [], note: String? = nil) {
        self.focus = focus == .auto ? .full : focus
        self.length = length
        self.anchorSeed = anchorSeed
        self.stalledAnchors = stalledAnchors
        self.lastAccessories = lastAccessories
        self.note = note
    }

    /// Anchors stay for four weeks, then the block changes (research rule 3).
    public static func block(for date: Date) -> Int {
        Int(date.timeIntervalSince1970 / (28 * 86_400))
    }
}

/// ATHLE's pick: which focus today, and why — in plain words.
public struct GymAdvice: Sendable, Equatable {
    public var focus: GymFocus
    public var length: GymLength
    /// The strongest reason, one short sentence for the card: "Your legs need one more day."
    public var reason: String
    /// Every other reason and the numbers, for "Why this one?".
    public var details: [String] = []
    /// Focuses that aren't a good idea today, with the reason ("Game tomorrow").
    public var notToday: [GymFocus: String]
    /// Nothing meaningful left to train today (owner Q1, Phase 2.7): upper and lower body are resting or at the week's
    /// ceiling, and a core session would have no reason of its own. Rest is the answer, not a filler session.
    public var noMeaningfulFocus: Bool = false
}

public enum GymAdvisor {
    /// The best focus and length for today. Safety first (games, sore legs,
    /// recovery between sessions), then what's been missing longest, then the
    /// sport and the athlete's goals.
    public static func advise(day: TrainingDay, history: GymHistory) -> GymAdvice {
        var notToday: [GymFocus: String] = [:]
        // Legs: recovery between sessions, games, practice, soreness.
        var legsBlocked: String?
        // Open pain first (stop-and-get-checked stays in force): the half it sits in isn't
        // the session's focus, whatever else is due (phase 2 §1; `PainFilter` keeps it out).
        let lowerPain = PainArea.allCases.first { PainFilter.isLowerBody($0) && day.painAreas.contains($0) }
        let upperPain = PainArea.allCases.first { [.shoulder, .chest, .arm, .back, .neck].contains($0) && day.painAreas.contains($0) }
        // Beside each focus a few words ("Rest one more day"); on the card one whole sentence (`GymReason`).
        var legsWhy: GymReason?
        if lowerPain != nil { (legsBlocked, legsWhy) = ("Leaves out what hurts", .pain) }
        else if day.gameToday { (legsBlocked, legsWhy) = (tr("\(day.Event) today"), nil) }
        else if day.daysToNextGame == 1 { (legsBlocked, legsWhy) = (tr("\(day.Event) tomorrow"), .legsFreshTomorrow(day.Event)) }
        else if day.daysSinceLastGame == 1 { (legsBlocked, legsWhy) = (tr("You \(day.eventPast) yesterday"), .legsAfterGame) }
        else if day.twinHoldsLegsAfterGame { (legsBlocked, legsWhy) = (tr("You usually still feel a \(day.event) two days later"), .legsAfterGame) }
        else if day.context.lowerFatigue >= 2 { (legsBlocked, legsWhy) = ("You said your legs are tired", .legsTired) }
        else if day.soreLegs { (legsBlocked, legsWhy) = ("Your legs are sore", .legsTired) }
        else if let area = PainReturn.firstLight(day, among: [.hip, .leg, .knee, .ankle]) {
            // The first days back after pain (`PainReturn`): legs aren't the session's focus yet.
            (legsBlocked, legsWhy) = (tr("Easing back in: \(area.title)"), .easing)
        }
        else if day.practice == .hard { (legsBlocked, legsWhy) = ("Practice was enough for your legs", .legsPractice) }
        else if let left = history.legsHeldByTwin {
            // The twin's own finding: this athlete's legs usually need longer (its number stands under "Why this one?").
            (legsBlocked, legsWhy) = (Self.restDays(left), .legsNeedDays(left))
        }
        else if let since = history.daysSince[.lower], since < history.recoveryDays(.lower) {
            let left = history.recoveryDays(.lower) - since
            (legsBlocked, legsWhy) = (since == 0 ? "Legs trained today" : Self.restDays(left), .legsNeedDays(left))
        }
        else if let cardio = history.legsHeldByCardio { (legsBlocked, legsWhy) = (Self.restDays(cardio.daysLeft), .legsAfterCardio(cardio)) }
        else if let hours = history.measuredSleepHours, hours < 6 { (legsBlocked, legsWhy) = ("Too little sleep for heavy legs", nil) }
        else if let heavy = day.recent.daysSinceHeavyLower, heavy <= 1 { (legsBlocked, legsWhy) = (Self.restDays(1), .legsNeedDays(1)) }
        if let legsBlocked {
            notToday[.lower] = legsBlocked
            notToday[.full] = legsBlocked
        }
        var upperWhy: GymReason?
        var upperBlocked: String?
        if upperPain != nil { (upperBlocked, upperWhy) = ("Leaves out what hurts", .pain) }
        else if let area = PainReturn.firstLight(day, among: [.shoulder, .chest, .arm, .back, .neck]) {
            (upperBlocked, upperWhy) = (tr("Easing back in: \(area.title)"), .easing)
        } else if day.context.upperFatigue >= 2 {
            (upperBlocked, upperWhy) = ("You said your upper body is tired", .upperTired)
        } else if history.upperHeldByPushUps, let push = history.pushUps {
            (upperBlocked, upperWhy) = (push.daysAgo == 0 ? tr("\(push.count) push-ups today. Rest your arms")
                                        : push.daysAgo == 1 ? tr("\(push.count) push-ups yesterday. Rest your arms")
                                        : tr("\(push.count) push-ups \(push.daysAgo) days ago. Rest your arms"), .pushUps(push))
        } else if let since = history.daysSince[.upper], since < history.recoveryDays(.upper) {
            let left = history.recoveryDays(.upper) - since
            (upperBlocked, upperWhy) = (since == 0 ? "Upper body trained today" : Self.restDays(left), .upperNeedsDays(left))
        }
        if let upperBlocked {
            notToday[.upper] = upperBlocked
            if notToday[.full] == nil { notToday[.full] = upperBlocked }
        }

        // Two days before a game legs may train, but short and light (Part 2, A6):
        // allowed, not first choice.
        let gameInTwo = day.daysToNextGame == 2 && legsBlocked == nil
        // The week so far: pulling behind pushing makes the upper body due; a region at its
        // weekly set ceiling waits for next week unless nothing else fits.
        let full = WeekBalance.fullRegions(history.groupSets, stage: day.stage, phase: day.phase)
        let pullBehind = history.sides.pullBehind

        // Need: how overdue each region is, plus the sport and goals.
        func need(_ region: GymRegion) -> Double {
            let gap = history.daysSince[region].map(Double.init) ?? 14
            var value = min(gap / region.targetGap, 2.5)
            switch region {
            case .lower:
                if day.goals.contains(where: { [.strength, .power, .acceleration, .speed].contains($0) }) { value += 0.3 }
                if day.phase == .inSeason {
                    // In season practice loads the legs most days — but leg strength
                    // fades after about a week without a heavy exposure (Part 2, A4).
                    if gap >= 8 { value += 0.6 } else if day.demands.practiceLegLoad >= 2 { value -= 0.3 }
                }
                if gameInTwo { value -= 0.5 }
            case .upper:
                if day.goals.contains(.upperStrength) { value += 0.3 }
                value += 0.2 * (day.demands.weights[.upperStrength] ?? 0)
                if pullBehind { value += 0.3 }
            case .core:
                value -= 0.35 // core rides along in every session; on its own only when it's the gap
            }
            if history.stalledRegions.contains(region) { value += 0.15 }
            if full.contains(region) { value -= 0.8 }
            return value
        }
        var scores: [GymFocus: Double] = [
            .upper: need(.upper),
            .lower: need(.lower),
            .core: need(.core),
        ]
        // Full body is best when both halves are due — and for athletes who
        // only get to the gym once or twice a week (research rule 2).
        let fewGymDays = day.recent.gymSessions <= 1 || day.stage == .foundation
        scores[.full] = min(need(.upper), need(.lower)) + (fewGymDays ? 0.45 : 0.05)
        let ranked = GymFocus.choices
            .filter { notToday[$0] == nil }
            .sorted { (scores[$0] ?? 0) != (scores[$1] ?? 0) ? (scores[$0] ?? 0) > (scores[$1] ?? 0) : $0.rawValue < $1.rawValue }
        var focus = ranked.first ?? .core
        // Never lifted with ATHLE: a bit of everything, unless something above holds one half back.
        if !history.everTrained, notToday[.full] == nil { focus = .full }
        // A core session needs its own reason (owner Q1, Phase 2.7): a trunk or movement-control goal, trunk work
        // missing for a week, or a sport where the trunk leads with none in four days. Otherwise the next open focus
        // that still has something to build trains; with none, nothing is added — rest, not a filler session.
        var noMeaningfulFocus = false
        if focus == .core, !coreHasPurpose(day: day, history: history) {
            if let next = ranked.first(where: { $0 != .core && !$0.regions.allSatisfy(full.contains) }) { focus = next }
            else { noMeaningfulFocus = true }
        }

        // Length: shorter when sleep was short or the body is below normal;
        // in season the gym keeps strength, it doesn't chase more.
        var length: GymLength = day.phase == .inSeason || day.stage == .foundation ? .quick : .standard
        if day.phase == .offSeason, day.experience != .beginner, day.age >= 15 { length = .standard }
        // The first workouts and an unknown season: half an hour (`StarterRules`).
        if StarterRules.isFirst(day) || day.seasonUnknown { length = .quick }
        var sleep: GymReason?
        if let hours = history.measuredSleepHours, hours < 7 {
            length = .quick
            sleep = .shortNight(Self.hours(hours))
        } else if let average = history.measuredSleepAverage, average < 7 {
            length = .quick
            sleep = .shortNights(Self.hours(average))
        } else if day.readiness < .normal {
            length = .quick
        }
        // A focus with nothing left to build this week isn't stretched to fill the hour (Phase 2.3:
        // the window is a limit, not a goal): its regions at the week's set ceiling, or core only
        // because both halves are held or full — the session does its job and ends.
        let regionsDone = !focus.regions.isEmpty && focus.regions.allSatisfy { full.contains($0) }
        let fallbackCore = focus == .core && (notToday[.upper] != nil || full.contains(.upper)) && (notToday[.lower] != nil || full.contains(.lower))
        if regionsDone || fallbackCore { length = .quick }

        if noMeaningfulFocus {
            return GymAdvice(focus: focus, length: length, reason: noFocusReason(notToday: notToday, full: full), notToday: notToday, noMeaningfulFocus: true)
        }
        let why = reasons(focus, history: history, legs: legsWhy, upper: upperWhy, sleep: sleep, day: day, full: full)
        return GymAdvice(focus: focus, length: length, reason: (why.first ?? .turn(focus)).sentence,
                         details: details(why, history: history, full: full, focus: focus), notToday: notToday)
    }

    /// "Rest one more day": the few words beside a focus.
    static func restDays(_ left: Int) -> String { left <= 1 ? "Rest one more day" : tr("Rest \(left) more days") }

    /// Days without trunk work before it is "repeatedly unavailable" (owner Q1). A coaching heuristic, not a finding.
    static let coreGapDays = 7
    /// A sport whose demand on the trunk is at least this weight may give the trunk its own session after
    /// `coreSportGapDays` without any. Heuristic thresholds, listed in `docs/EXPERT-REVIEW-MASTER.md`.
    static let coreSportWeight = 0.8
    static let coreSportGapDays = 4

    /// Whether a session whose focus is the trunk has a reason of its own (owner Q1, Phase 2.7). A high training
    /// frequency, a resting upper or lower body, or an unused gym day are never reasons on their own.
    static func coreHasPurpose(day: TrainingDay, history: GymHistory) -> Bool {
        if day.goals.contains(.trunk) || day.goals.contains(.balance) { return true }
        let since = history.daysSince[.core] ?? 14
        if since >= coreGapDays { return true }
        if (day.demands.weights[.trunk] ?? 0) >= coreSportWeight, since >= coreSportGapDays { return true }
        return false
    }

    static func noFocusReason(notToday: [GymFocus: String], full: Set<GymRegion>) -> String {
        let lower = notToday[.lower] ?? (full.contains(.lower) ? "Your legs did enough this week" : nil)
        let upper = notToday[.upper] ?? (full.contains(.upper) ? "Your upper body did enough this week" : nil)
        // Each piece is its own sentence and its own key (already said in the language when it came through `tr`).
        let pieces = [lower, upper].compactMap { $0 }.map { AppLanguage.t($0) }.map { $0.hasSuffix(".") ? $0 : $0 + "." }
        return (pieces + [AppLanguage.t("Nothing left to train today. Rest is the plan.")]).joined(separator: " ")
    }

    static func hours(_ value: Double) -> String {
        let rounded = (value * 2).rounded() / 2
        return rounded == rounded.rounded() ? "\(Int(rounded)) h" : String(format: "%.1f h", rounded)
    }

    /// Every reason for today's pick, strongest first. Safety, then what rests, then the week, then whose turn it is.
    static func reasons(_ focus: GymFocus, history: GymHistory, legs: GymReason?, upper: GymReason?, sleep: GymReason?, day: TrainingDay,
                        full: Set<GymRegion>) -> [GymReason] {
        var out: [GymReason] = []
        func add(_ reason: GymReason?) { if let reason, !out.contains(reason) { out.append(reason) } }
        let trainsLegs = focus.regions.contains(.lower), trainsUpper = focus.regions.contains(.upper)
        for reason in [legs, upper] where reason == .pain || reason == .easing { add(reason) }
        add(sleep)
        if !trainsLegs { add(legs) }
        if !trainsUpper { add(upper) }
        // Told before the week's bookkeeping: somebody who never trained isn't told what the week lacked.
        if !history.everTrained { add(.first(focus)) }
        if day.daysToNextGame == 2, legs == nil { add(trainsLegs ? .fewLegSets(day.Event) : .legsFreshInTwo(day.Event)) }
        if full.contains(where: focus.regions.contains) { add(.weekFull) }
        if trainsUpper, history.sides.pullBehind { add(.pullFirst) }
        // Said only when the logs show it (`LiftStanding`): a weight held on purpose is no plateau.
        if let region = focus.regionsInOrder.first(where: history.plateauRegions.contains) { add(.plateau(region)) }
        if history.everTrained { add(.turn(focus)) }
        return out
    }

    /// The reasons after the first, and the numbers behind them: whole sentences for "Why this one?".
    static func details(_ reasons: [GymReason], history: GymHistory, full: Set<GymRegion>, focus: GymFocus) -> [String] {
        var lines = reasons.dropFirst().filter { if case .turn = $0 { false } else { true } }.map(\.sentence)
        if reasons.contains(.pullFirst) {
            lines.append(tr("This week: \(history.sides.push) pushing sets, \(history.sides.pull) pulling."))
        }
        if reasons.contains(.weekFull) {
            for region in [GymRegion.lower, .upper] where focus.regions.contains(region) && full.contains(region) {
                if let top = WeekBalance.fullest(region, in: history.groupSets) { lines.append(tr("\(top.group.name): \(top.sets) hard sets this week.")) }
            }
        }
        if let days = history.legsTwinDays, history.legsHeldByTwin != nil {
            lines.append(tr("Your legs usually need \(days) days after a hard workout."))
        }
        return lines
    }
}

/// Why ATHLE picked today's focus. A case per reason and one whole sentence for each, so nothing is glued together and
/// every language can say it its own way (F091, F162, DE02, B245).
public enum GymReason: Sendable, Equatable {
    case pain, easing
    case shortNight(String), shortNights(String)
    case legsFreshTomorrow(String), legsAfterGame, legsTired, legsPractice, legsNeedDays(Int), legsAfterCardio(LegCardio)
    case upperTired, upperNeedsDays(Int), pushUps(PushUpLoad.Exposure)
    case fewLegSets(String), legsFreshInTwo(String)
    case weekFull, pullFirst, plateau(GymRegion)
    case first(GymFocus), turn(GymFocus)

    public var sentence: String {
        switch self {
        case .pain: "It leaves out what hurts."
        case .easing: "Easy start for the sore spot."
        case .shortNight(let hours): tr("Shorter today, you slept \(hours).")
        case .shortNights(let hours): tr("Shorter today, you've slept about \(hours) a night lately.")
        case .legsFreshTomorrow(let event): tr("\(event) tomorrow, so your legs stay fresh.")
        case .legsAfterGame: "You competed lately, so your legs rest."
        case .legsTired: "Your legs are tired, so they rest."
        case .legsPractice: "Practice was enough for your legs."
        case .legsNeedDays(let days): days <= 1 ? "Your legs need one more day." : tr("Your legs need \(days) more days.")
        case .legsAfterCardio(let cardio): cardio.restSentence
        case .upperTired: "Your arms and shoulders are tired, so they rest."
        case .upperNeedsDays(let days): days <= 1 ? "Your upper body needs one more day." : tr("Your upper body needs \(days) more days.")
        case .pushUps(let push): tr("You did \(push.count) push-ups, so your arms rest.")
        case .fewLegSets(let event): tr("\(event) in two days, so only a few leg sets.")
        case .legsFreshInTwo(let event): tr("\(event) in two days, so your legs stay fresh.")
        case .weekFull: "Fewer sets, your week was big."
        case .pullFirst: "More pulling today, to balance your week."
        case .plateau(let region): tr("No new best lately on a main lift (\(region.title)), so a related one may take its place.")
        case .first(.full), .first(.auto): "A good first gym workout: a bit of everything."
        case .first(.upper): "Your first gym workout: upper body."
        case .first(.lower): "Your first gym workout: legs."
        case .first(.core): "Your first gym workout: core."
        case .turn(.full), .turn(.auto): "Everything is rested, so a bit of everything."
        case .turn(.upper): "It's time for your upper body again."
        case .turn(.lower): "It's time for your legs again."
        case .turn(.core): "It's time for your core again."
        }
    }
}

/// Anchor lifts per focus: the slots the block keeps for four weeks. Each slot
/// lists substitution families, best first (equipment, age and pain decide).
enum GymSlots {
    struct Slot {
        let block: SessionBlock
        let groups: [String]
        let why: String
    }

    /// `pullFirst`: the week pushed well more than it pulled (`WeekBalance`) — the row leads, a vertical
    /// pull joins as an anchor, and the press comes last (a quick session keeps the two pulls).
    static func anchors(_ focus: GymFocus, legBudget: Int, pullFirst: Bool = false) -> [Slot] {
        let squat = Slot(block: .primaryStrength, groups: ["squat-bilateral", "single-leg-knee"],
                         why: "Main lift: strong legs for fast starts, jumps and landings.")
        let hinge = Slot(block: .primaryStrength, groups: ["hinge-bilateral", "hinge-hip-extension", "single-leg-hip"],
                         why: "Main lift: the back of your legs. It drives sprints and jumps.")
        let singleLeg = Slot(block: .secondaryStrength, groups: ["single-leg-knee", "single-leg-hip", "single-leg-lateral"],
                             why: "Main lift: one leg at a time, the way you run, turn and land.")
        let pressH = Slot(block: .primaryStrength, groups: ["push-horizontal", "push-incline"],
                          why: "Main lift: pushing strength for your chest, shoulders and arms.")
        let rowH = Slot(block: .primaryStrength, groups: ["pull-horizontal", "pull-vertical"],
                        why: "Main lift: pulling strength. It balances the pushing and throwing in sport.")
        let pullV = Slot(block: .secondaryStrength, groups: ["pull-vertical", "pull-horizontal"],
                         why: "Main lift: pulling down, for your back and shoulders.")
        let pressV = Slot(block: .secondaryStrength, groups: ["push-vertical", "push-incline"],
                          why: "Main lift: pushing overhead, for throwing and reaching.")
        let antiExt = Slot(block: .accessory, groups: ["anti-extension"], why: "Main lift: a core that keeps your back steady.")
        let antiRot = Slot(block: .accessory, groups: ["anti-rotation"], why: "Main lift: a core that carries power from your legs to your arms.")
        let antiLat = Slot(block: .accessory, groups: ["anti-lateral", "carry"], why: "Main lift: strong sides for turning, contact and balance.")
        // Research rule 5: upper = one push + one pull, legs = one squat + one
        // hinge, core = anti-extension + anti-rotation, full = lower + upper.
        _ = (pullV, pressV, antiLat)
        switch focus {
        case .lower, .auto:
            return legBudget >= 2 ? [squat, hinge] : [singleLeg]
        case .upper:
            return pullFirst ? [rowH, Slot(block: .primaryStrength, groups: pullV.groups, why: pullV.why), pressH] : [pressH, rowH]
        case .core:
            return [antiExt, antiRot]
        case .full:
            let upper = pullFirst ? [rowH, pressH] : [pressH, rowH]
            return legBudget >= 2 ? [squat] + upper : upper
        }
    }

    /// Rotating accessories per focus: picked fresh every session.
    /// Pulling families an upper-body session leads its accessories with while pulling is behind.
    static let pullFamilies: [[String]] = [["pull-vertical", "pull-horizontal"], ["shoulder-health"]]

    static func accessories(_ focus: GymFocus) -> [[String]] {
        switch focus {
        case .lower, .auto:
            return [["single-leg-knee", "single-leg-hip"], ["hamstring-eccentric"], ["single-leg-lateral"], ["calf-ankle"], ["hip-adductor"],
                    ["knee-isometric", "knee-eccentric"], ["hinge-hip-extension"]]
        case .upper:
            return [["pull-vertical"], ["push-vertical", "push-incline"], ["shoulder-health"], ["arm-isolation"], ["grip"], ["neck"]]
        case .core:
            return [["anti-lateral", "carry"], ["rotation"], ["trunk-flexion"], ["back-extension"], ["balance"]]
        case .full:
            return [["single-leg-knee", "single-leg-hip"], ["pull-vertical"], ["hamstring-eccentric", "single-leg-lateral"], ["shoulder-health"], ["carry"]]
        }
    }
}
