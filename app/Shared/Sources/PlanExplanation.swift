import Foundation

/// "Why this one?" (docs/VERSION-6.md §9, rewritten for #40): the decision in plain words. It only explains what
/// SessionPlanner decided — it never decides anything. Rules (adaptation-final 2.10): the answer first, one idea a sentence,
/// everyday words, a whole sentence for each case, nothing about the body folded away.
public struct PlanExplanation: Sendable, Equatable, Codable {
    public struct Part: Sendable, Equatable, Codable {
        public var question: String
        public var answer: String
    }

    /// One reason for today, in parts: the line everybody sees, what stands deeper, and the page a reading comes from.
    public struct ReasonLine: Sendable, Equatable, Codable, Identifiable {
        public enum Page: String, Sendable, Codable { case sleep, recovery, twin, checkIn }
        /// The plan's own code ("SORE_LEGS").
        public var code: String
        public var line: String
        /// The rest of the truth, under "How this works".
        public var more: String?
        public var page: Page?
        /// From the athlete's body (pain, illness, sleep, tiredness): never folded away, never on the Lock Screen.
        public var fromBody: Bool

        public var id: String { code }
    }

    /// The answer that comes from the twin (it links to the Twin page).
    public static let twinQuestion = "What does your twin change?"

    /// One or two sentences shown on the workout.
    public var summary: String
    /// Every answer as question and text, for the panel that lists them all. The same sentences as below, each once.
    public var parts: [Part]

    // "Why this one?" page by page. Optional: an explanation from an older build has none of it.
    /// Always first, always open, word for word (a clinician reads these before they change).
    public var pain: [String]? = nil
    /// Every reason from the body, then others until three lines stand there.
    public var today: [ReasonLine]? = nil
    /// "Back, chest, shoulders"
    public var trains: String? = nil
    /// Only when a goal is trained today.
    public var goal: String? = nil
    /// The engine's own effort, never a fixed sentence.
    public var howHard: String? = nil
    /// The closed row "How this works".
    public var how: [Part]? = nil

    /// Reasons shown before the others stop.
    static let visibleReasons = 3

    public static func make(decision: SessionDecision, day: TrainingDay, items: [GeneratedPlannedItem], catalogue: Catalogue,
                            conditioning: ConditioningPrescription?) -> PlanExplanation {
        let r = Set(decision.reasons)
        let pain = painLines(r, day: day)
        let easing = painReturnLines(r, day: day)
        let lines = reasonLines(decision, day: day)
        let body = lines.filter(\.fromBody)
        // The gym's own reason ("Your legs need one more day.") leads the others.
        let others = lines.filter { !$0.fromBody }
        let today = body + others.prefix(max(0, visibleReasons - body.count))
        let folded = Array(others.dropFirst(max(0, visibleReasons - body.count)))

        let strength = [.gymDevelopment, .afterPractice, .travel, .primer].contains(decision.sessionType)
        let trains = trainedMuscles(items, catalogue: catalogue)
        let goal = goalLine(decision, day: day)
        let howHard = strength ? effort(decision, day) : nil

        // How this works: everything else, each once.
        var how: [Part] = []
        func add(_ q: String, _ a: String?) { if let a, !a.isEmpty { how.append(Part(question: q, answer: a)) } }
        add("What did you tell ATHLE?", toldAnswer(r, day: day, decision: decision))
        add("Why this long?", durationReason(decision, day, r) + (timeBreakdown(items, catalogue: catalogue, conditioning: conditioning).map { " " + $0 } ?? ""))
        add("In what order?", order(items))
        add("What does practice already train?", practiceCovered(day))
        if !decision.avoidToday.isEmpty { add("What is left out today?", tr("Not today: \(list(decision.avoidToday.map(\.phrase))).")) }
        if !day.goals.isEmpty, goal == nil { add("What about your goal?", tr("\(AppLanguage.t(day.goals[0].title).capitalizedFirst) gets its turn on another day.")) }
        var behind = (today.compactMap(\.more) + folded.flatMap { [$0.line, $0.more].compactMap { $0 } } + (day.gym?.details ?? []))
        behind += quietRules(decision, day: day)
        if !behind.isEmpty { add("What is behind it?", said(behind)) }
        if [.gymDevelopment, .afterPractice].contains(decision.sessionType) {
            if items.contains(where: { $0.mainLift == true }) {
                add("What stays the same?", "The main lifts stay for four weeks. The rest changes. That way you can see progress.")
            }
            add("When does it get harder?", "After two steady workouts in a row the weight goes up a little.")
        }
        if let conditioning { add("The endurance part", conditioning.summary) }

        // The panel that lists everything: the same sentences, in the page's order.
        var parts: [Part] = []
        if !pain.isEmpty { parts.append(Part(question: "What about the pain?", answer: said(pain))) }
        if !easing.isEmpty { parts.append(Part(question: "Easing back in", answer: said(easing))) }
        let plain = today.filter { $0.page != .twin && $0.code != PlanReason.painReturn.rawValue && $0.code != PlanReason.painReported.rawValue }
        parts.append(Part(question: "Why today?", answer: plain.isEmpty ? quietDay(decision, day: day) : said(plain.map(\.line))))
        let twin = today.filter { $0.page == .twin }
        if !twin.isEmpty { parts.append(Part(question: twinQuestion, answer: said(twin.map(\.line)))) }
        if let trains { parts.append(Part(question: "What does it train?", answer: trains)) }
        if let goal { parts.append(Part(question: "Your goal", answer: goal)) }
        if let howHard { parts.append(Part(question: "How hard should it feel?", answer: howHard)) }
        parts += how

        return PlanExplanation(summary: summary(decision, day: day, conditioning: conditioning, easing: easing), parts: parts,
                               pain: pain + easing, today: today, trains: trains, goal: goal, howHard: howHard, how: how)
    }

    // MARK: The summary

    static func summary(_ decision: SessionDecision, day: TrainingDay, conditioning: ConditioningPrescription?, easing: [String]) -> String {
        let r = Set(decision.reasons)
        var text: [String] = []
        switch decision.sessionType {
        case .afterPractice:
            if r.contains(.choseGym) { text.append("You said gym too. After practice, this is the gym part.") }
            else if r.contains(.strengthAfterPractice) { text.append(tr("No free day this week, so your strength workout comes after \(day.practiceWord).")) }
            else if r.contains(.weeklyHeavyLegs) { text.append("Your legs haven't lifted for a week, so today has one heavy leg lift. A few sets are enough.") }
            else { text.append(decision.legBudget >= 2 ? "Practice trained your sport. This adds strength, with only a little for your legs."
                                                       : "Practice trained your sport. This adds strength and spares your legs.") }
        case .gymDevelopment:
            if decision.gymFocus != nil { text.append(decision.gymNote ?? "You picked this.") }
            else { text.append(r.contains(.choseGym) ? "You picked this." : day.practice != nil ? "Practice was light, so there's room for the gym."
                               : "No practice today, so there's time for the gym.") }
            if let conditioning { text.append(tr("It ends with \(conditioning.minutes) minutes of endurance.")) }
        case .primer:
            text.append(r.contains(.choseGym) ? "You said gym, but you compete tomorrow. So it's short."
                                              : "You compete tomorrow. This is short, so you feel quick and not tired.")
        case .conditioning:
            text.append("This builds your endurance. Your other training has too little of it right now.")
        case .recovery:
            if r.contains(.reflectionSomethingHurt) { text.append(somethingHurt) }
            else if r.contains(.gameYesterday) { text.append("You competed yesterday, so today is easy movement.") }
            else if r.contains(.lowReadiness) { text.append("You feel a lot lower than usual, so today is easy movement.") }
            else if r.contains(.manyDaysInARow) { text.append("You've trained many days in a row, so today is easy movement.") }
            else if r.contains(.returnAfterIllness) { text.append("You're just back from being sick, so today is easy movement.") }
            else { text.append("Today is easy movement.") }
            if r.contains(.choseGymMadeLighter) { text.insert("You said gym, but your body needs an easy day first.", at: 0) }
        case .mobility:
            if r.contains(.choseLight) { text.append("You said something light today.") }
            else if r.contains(.choseGymMadeLighter) {
                text.append(r.contains(.gameToday) ? tr("You said gym, but the \(day.event) is today's training.") : "You said gym, but your body needs an easy day first.")
            }
            if r.contains(.reflectionSomethingHurt) { text.append(somethingHurt) }
            else if r.contains(.noSafeConditioning) { text.append("No endurance work fits today, so this is easy movement.") }
            else {
                switch decision.mobilityPurpose ?? .targeted {
                case .preTraining: text.append(r.contains(.gameToday) ? "A short warm-up. Then save your energy." : "A short warm-up before you train.")
                case .targeted: text.append("For the parts your sport uses most.")
                case .recovery: text.append("Easy movement, so you feel fresher tomorrow.")
                case .eveningDownshift: text.append("A few calm minutes before bed.")
                }
            }
        case .travel:
            text.append(decision.starts(.rightHere)
                ? (day.finishedWorkouts == 0 ? "Strength without equipment. A good first one." : "Strength without equipment, right where you are.")
                : "Strength without equipment, so your week goes on.")
        case .rest:
            return r.contains(.choseRest) ? "You chose a rest day. It never costs you anything."
                : r.contains(.noMeaningfulFocus) ? "Your body did enough for now, so today is a rest day."
                : r.contains(.supplementalNotNeeded) ? tr("Your \(day.practiceWord) is today's training. Nothing to add today.")
                : r.contains(.manyDaysInARow) ? "You've trained many days in a row. Rest today."
                : r.contains(.gameTomorrow) ? "You compete tomorrow. Rest is the best you can do today."
                : "Nothing to do today. Rest is part of training."
        }
        // What the body or the athlete said is never missing from the short text either.
        if let first = easing.first { text.append(first) }
        if let told = contextLines(r, day: day, decision: decision).first { text.append(told) }
        return said(text)
    }

    /// Today's text about something that hurt last night, word for word until a clinician has read a new one.
    static let somethingHurt = "You said something hurt last night, so today is gentle movement only. If it still hurts, tell a coach or athletic trainer."

    // MARK: Pain

    static func painLines(_ r: Set<PlanReason>, day: TrainingDay) -> [String] {
        var lines: [String] = []
        if !day.painAreas.isEmpty {
            // The place after a colon: pasted into the sentence it stayed English in six languages (B120).
            let places = PainArea.allCases.filter(day.painAreas.contains).map { AppLanguage.t($0.title) }.joined(separator: ", ")
            lines.append(tr("Left out today: \(places). Train around it, not through it — if it's sharp, swelling or getting worse, stop and get it checked."))
        }
        if r.contains(.reflectionSomethingHurt) { lines.append(somethingHurt) }
        return lines
    }

    /// Each area easing back in after pain (`PainReturn`), most recent first — one calm line each.
    public static func painReturnLines(_ r: Set<PlanReason>, day: TrainingDay) -> [String] {
        guard r.contains(.painReturn) else { return [] }
        return day.easing.sorted { $0.value != $1.value ? $0.value < $1.value : $0.key.rawValue < $1.key.rawValue }
            .compactMap { PainReturn.line(area: $0.key, day: $0.value) }
    }

    // MARK: Why today

    /// The reasons in the order they matter: the body, then the calendar, then the week, then the start.
    static func reasonLines(_ decision: SessionDecision, day: TrainingDay) -> [ReasonLine] {
        let r = Set(decision.reasons)
        var out: [ReasonLine] = []
        for reason in PlanReason.shown where r.contains(reason) {
            guard let line = reason.line(day: day, decision: decision), !out.contains(where: { $0.line == line.line }) else { continue }
            out.append(line)
        }
        let bodyCount = out.filter(\.fromBody).count
        // The gym's own reason stands before the calendar's; it already names a game, tired legs or a full week, so those
        // lines aren't said twice.
        if decision.sessionType == .gymDevelopment, let note = decision.gymNote, !out.contains(where: { $0.line == note }) {
            out.insert(ReasonLine(code: "GYM_FOCUS", line: note, more: nil, page: nil, fromBody: false), at: bodyCount)
        }
        for starter in decision.starter ?? [] {
            let line: ReasonLine = switch starter {
            case .rightHere: ReasonLine(code: starter.rawValue, line: "You're not at the gym, so it needs nothing.", more: nil, page: nil, fromBody: false)
            case .firstWorkouts: ReasonLine(code: starter.rawValue, line: "It starts light.", more: "Your first two workouts take half an hour at most.", page: nil, fromBody: false)
            case .seasonUnknown: ReasonLine(code: starter.rawValue, line: "Kept short until you say when your season is.", more: nil, page: nil, fromBody: false)
            }
            if !out.contains(where: { $0.line == line.line }) { out.append(line) }
        }
        return out.filter(\.fromBody) + out.filter { !$0.fromBody }
    }

    /// A day on which nothing special happened.
    static func quietDay(_ d: SessionDecision, day: TrainingDay) -> String {
        switch d.sessionType {
        case .rest: "Rest is when your body gets stronger."
        case .conditioning: "This builds your endurance. Your other training has too little of it right now."
        case .mobility, .recovery: "For the parts your sport uses most."
        case .afterPractice: "Practice trained your sport. This adds strength."
        case .gymDevelopment, .primer, .travel: day.practice == nil ? "No practice today, so there's time for this." : "It's today's workout in your week."
        }
    }

    // MARK: What the athlete told ATHLE

    /// What was told and today's own choice in one answer: the question stands there once (F166).
    static func toldAnswer(_ r: Set<PlanReason>, day: TrainingDay, decision: SessionDecision) -> String? {
        var lines: [String] = []
        let said = DayChoice.order.filter { day.said.contains($0) && $0 != .auto }
        if !said.isEmpty {
            lines.append(tr("You said: \(list(said.map(\.shortTitle))). That counts more than the schedule."))
            if r.contains(.choseGymMadeLighter) { lines.append("Safety comes first, so it's lighter than a full gym workout.") }
        }
        lines += contextLines(r, day: day, decision: decision)
        return lines.isEmpty ? nil : self.said(lines)
    }

    /// What the athlete told ATHLE, as it changed today — one calm sentence each.
    public static func contextLines(_ r: Set<PlanReason>, day: TrainingDay, decision: SessionDecision) -> [String] {
        var lines: [String] = []
        let sprint = r.contains(.recentHighSprintExposure)
        if r.contains(.highLowerBodyFatigue) {
            lines.append("You said your legs are very tired, so no hard leg work, jumps or sprints today.")
        } else if r.contains(.lowerBodyFatigue) {
            lines.append("You said your legs are tired, so they get less today.")
        }
        if sprint { lines.append("You sprinted a lot at practice, so no sprints today.") }
        if r.contains(.highUpperBodyFatigue) { lines.append("You said your upper body is tired, so no heavy pushing or pulling today.") }
        if r.contains(.practiceCoveredConditioning), !sprint {
            // Told ("practice was all running") = confirmed; from the practice kind alone = expected.
            lines.append(day.context.conditioningCovered ? "Practice was enough endurance, so none is added." : "Practice usually has enough endurance, so none is added.")
        }
        if r.contains(.availableTimeToday) {
            lines.append(tr("You have \(day.context.minutes ?? decision.durationTarget) minutes, so the most important exercises come first."))
        }
        if r.contains(.limitedEquipment) { lines.append("It only uses the equipment you said you have.") }
        return lines
    }

    // MARK: The other answers

    /// "Back, chest, shoulders": the muscle groups that do most of the work.
    static func trainedMuscles(_ items: [GeneratedPlannedItem], catalogue: Catalogue) -> String? {
        let groups = SessionTrains.sets(items.filter { ![.prep, .cooldown].contains($0.block) }, catalogue: catalogue)
            .sorted { $0.value != $1.value ? $0.value > $1.value : $0.key.order < $1.key.order }
            .prefix(3).map { AppLanguage.t($0.key.name) }
        return groups.isEmpty ? nil : groups.joined(separator: ", ")
    }

    static func goalLine(_ decision: SessionDecision, day: TrainingDay) -> String? {
        guard let hit = day.goals.first(where: { decision.primaryTargets.contains($0) || decision.maintain.contains($0) }) else { return nil }
        return tr("Your goal gets trained today: \(hit.title).")
    }

    /// The same value the exercises show (`StrengthEffort`).
    static func effort(_ d: SessionDecision, _ day: TrainingDay) -> String {
        StrengthEffort.of(day: day, stage: d.stage ?? day.stage, primary: true, easier: StrengthEffort.isEasier(day: day, decision: d)).sentence
    }

    static func practiceCovered(_ day: TrainingDay) -> String? {
        guard let practice = day.practice else { return nil }
        let legs = day.demands.practiceLegLoad >= 2 || practice == .hard, endurance = day.demands.practiceConditioning >= 2
        // Q20 (phase 2.7): what practice gave only once the athlete said how it went; before that, what it usually gives.
        switch (day.practiceConfirmed, legs, endurance) {
        case (true, true, true): return "Practice trained your legs and your endurance today."
        case (true, true, false): return "Practice trained your legs today."
        case (true, false, true): return "Practice trained your endurance today."
        case (true, false, false): return "Practice trained your sport today."
        case (false, true, true): return "Practice usually trains your legs and your endurance."
        case (false, true, false): return "Practice usually trains your legs."
        case (false, false, true): return "Practice usually trains your endurance."
        case (false, false, false): return "Practice usually trains your sport."
        }
    }

    static func order(_ items: [GeneratedPlannedItem]) -> String? {
        let blocks = Set(items.compactMap(\.block))
        var lines: [String] = []
        if blocks.contains(.power) || blocks.contains(.skill) { lines.append("Fast work and your sport come first, while you're fresh.") }
        if blocks.contains(.primaryStrength), blocks.contains(.secondaryStrength) || blocks.contains(.accessory) { lines.append("Then the main lifts, then the smaller exercises.") }
        if blocks.contains(.conditioning), blocks.contains(.primaryStrength) { lines.append("Endurance comes last, so it doesn't tire you for the lifts.") }
        return lines.isEmpty ? nil : said(lines)
    }

    /// The rules that shaped the session without being a reason of the day.
    static func quietRules(_ decision: SessionDecision, day: TrainingDay) -> [String] {
        let r = Set(decision.reasons)
        var lines: [String] = []
        if r.contains(.inSeasonKeepIntensity) { lines.append("In season you do fewer sets with the same weight. That keeps your strength.") }
        if r.contains(.strengthBeforeCardio) { lines.append("A bike comes before a run after leg work, because running tires your legs more.") }
        if r.contains(.sportInjuryRisk) { lines.append("One exercise is there because it helps prevent an injury that is common in your sport.") }
        if r.contains(.pullBalancesPush) { lines.append("A bit more pulling than pushing, to balance your shoulders.") }
        return lines
    }

    static func durationReason(_ d: SessionDecision, _ day: TrainingDay, _ r: Set<PlanReason>) -> String {
        guard d.durationTarget > 0 else { return "No workout today." }
        var lines = [tr("About \(d.durationTarget) minutes.")]
        if d.starts(.firstWorkouts) { lines.append("Your first two workouts take half an hour at most.") }
        else if d.starts(.seasonUnknown) { lines.append("Kept short until you say when your season is.") }
        else if r.contains(.availableTimeToday) { lines.append("That's the time you have today.") }
        else if r.contains(.limitedTime) { lines.append("That's the time you set for a workout.") }
        else if r.contains(.examOrLongDay) { lines.append("Shorter, because school is busy.") }
        else if r.contains(.gameWithin48h) || r.contains(.gameTomorrow) { lines.append("Shorter, because you compete soon.") }
        else if r.contains(.inSeason), [.gymDevelopment, .afterPractice].contains(d.sessionType) { lines.append("In season workouts are shorter.") }
        else if r.contains(.beginner), d.sessionType == .gymDevelopment { lines.append("At the start, less is more.") }
        return said(lines)
    }

    /// Where the time goes (phase 2.5, `SessionDuration`): the same numbers the builder fitted the session to.
    static func timeBreakdown(_ items: [GeneratedPlannedItem], catalogue: Catalogue, conditioning: ConditioningPrescription?) -> String? {
        guard !items.isEmpty else { return nil }
        let d = SessionDuration.of(items, loaded: { slug in catalogue.item(slug).map(SessionDuration.isLoaded) ?? false },
                                   conditioningMinutes: conditioning?.minutes)
        func m(_ seconds: Int) -> Int { Int((Double(seconds) / 60).rounded()) }
        let work = m(d.workSeconds + d.conditioningSeconds), rest = m(d.restSeconds), other = m(d.prepSeconds + d.rampSeconds + d.transitionSeconds)
        return tr("\(work) minutes are exercise, \(rest) are rest, \(other) are warming up and changing exercises.")
    }

    /// Whole sentences behind each other. Each is its own text with its own translation, so nothing is glued mid-sentence.
    static func said(_ sentences: [String]) -> String { sentences.map(AppLanguage.t).joined(separator: " ") }

    static func list(_ items: [String]) -> String {
        let items = items.map(AppLanguage.t)
        switch items.count {
        case 0: return ""
        case 1: return items[0]
        default: return tr("\(items.dropLast().joined(separator: ", ")) and \(items[items.count - 1])")
        }
    }
}

extension String {
    var capitalizedFirst: String { prefix(1).uppercased() + dropFirst() }
}

public extension PlanReason {
    /// The order lines stand in: the body first, then what the day holds, then the week.
    static let shown: [PlanReason] = [
        .painReported, .painReturn, .reflectionSomethingHurt, .returnAfterIllness, .lowReadiness, .belowNormalReadiness, .reflectionVeryHard,
        .twinFlatDays, .twinShortSleep, .twinLoadSpike, .twinSlowGameRecovery, .highLowerBodyFatigue, .soreLegs, .lowerBodyFatigue, .highUpperBodyFatigue,
        .firstSessionsBack, .noSafeConditioning,
        .choseRest, .choseLight, .choseGym, .askedAfterPractice,
        .gameToday, .gameTomorrow, .legsShortBeforeGame, .gameWithin48h, .gameYesterday, .taper, .hardPracticeYesterday, .hardLegCardio, .dryLandToday,
        .manyDaysInARow, .supplementalNotNeeded, .noMeaningfulFocus, .examOrLongDay, .availableTimeToday, .limitedTime, .limitedEquipment,
        .strengthAfterPractice, .weeklyHeavyLegs, .deloadWeek, .weekSetsFull, .weekPullBehind, .jumpsYesterday, .landingsCapped, .twinSpeedFocus,
        .optionalPaused, .conditioningGap, .travelling,
    ]

    /// This reason as the athlete reads it, nil when it never stands alone. No default case on purpose: a new reason doesn't
    /// compile until somebody has decided whether it comes from the body, so none can slip into the closed row.
    func line(day: TrainingDay, decision: SessionDecision) -> PlanExplanation.ReasonLine? {
        func body(_ line: String, more: String? = nil, page: PlanExplanation.ReasonLine.Page? = nil) -> PlanExplanation.ReasonLine {
            .init(code: rawValue, line: line, more: more, page: page, fromBody: true)
        }
        func other(_ line: String, more: String? = nil, page: PlanExplanation.ReasonLine.Page? = nil) -> PlanExplanation.ReasonLine {
            .init(code: rawValue, line: line, more: more, page: page, fromBody: false)
        }
        switch self {
        // The body: every one of these stays visible.
        case .painReported: return body("It leaves out what hurts.")
        case .painReturn: return body("Easy start for the sore spot.")
        case .reflectionSomethingHurt: return body("Something hurt last night, so today is gentle.")
        case .returnAfterIllness: return body("Easy start after being sick.")
        case .lowReadiness: return body("You feel a lot lower than usual, so today is easy.", page: .checkIn)
        case .belowNormalReadiness: return body("Easier today, you feel lower than usual.", page: .checkIn)
        case .reflectionVeryHard: return body("Easier today, yesterday was very hard.")
        case .twinFlatDays: return body("Easier today. You've felt flat for a few days.", more: "Your body signs say the same.", page: .twin)
        case .twinShortSleep: return body("Easier today, you slept less than usual.", page: .twin)
        case .twinLoadSpike: return body("Easier today, your week was much bigger than usual.", page: .twin)
        case .twinSlowGameRecovery: return body("Your legs rest. You usually still feel it two days after you compete.", page: .twin)
        case .highLowerBodyFatigue, .lowerBodyFatigue, .soreLegs: return body("Your legs are tired, so they rest.")
        case .highUpperBodyFatigue: return body("Your arms and shoulders are tired, so they rest.")
        case .firstSessionsBack:
            // "Back" only to somebody who was here before (F301).
            return day.isBackFromBreak ? body("Easy start after your break.", more: "Muscles get sorest after the first workout. The third one is a normal one again.")
                                       : body("It starts light.", more: "Muscles get sorest after the first workout.")
        case .noSafeConditioning: return body("No endurance work fits today, so this is easy movement.", more: "Every option would load what hurts, or needs equipment you don't have.")
        // The day.
        case .choseRest: return other("You chose a rest day.")
        case .choseLight: return other("You said something light today.")
        case .choseGym: return other("You picked this.")
        case .askedAfterPractice: return other("You picked this.")
        case .gameToday: return other("You compete today, so save your energy.")
        case .gameTomorrow: return other("Light, you compete tomorrow.")
        case .legsShortBeforeGame: return other("Few leg sets, you compete in two days.")
        case .gameWithin48h: return other("Fewer leg sets, you compete in two days.")
        case .gameYesterday: return other("Easier, you competed yesterday.")
        case .taper: return other("Fewer sets, your big day is close.", more: "Half the sets with the same weights, so you arrive fresh.")
        case .hardPracticeYesterday:
            return other("Practice was hard yesterday, so your legs get less today.", more: "Fewer leg sets, no extra jumps. Legs feel fine? Say so in the check-in.", page: .checkIn)
        case .hardLegCardio: return day.legCardio.map { other($0.restSentence, more: $0.sentence) }
        case .dryLandToday: return other("Easy, practice was your strength work today.")
        case .manyDaysInARow: return other("You've trained many days in a row.")
        case .supplementalNotNeeded: return other(tr("Your \(day.practiceWord) is today's training. Nothing to add today."))
        case .noMeaningfulFocus: return other("Your body did enough for now.")
        case .examOrLongDay: return other("Shorter, school is busy.")
        case .availableTimeToday, .limitedTime: return other("Fits the time you have.")
        case .limitedEquipment: return other("Fits your equipment.")
        // The week.
        case .strengthAfterPractice: return other("No free day this week, so strength comes after practice.")
        case .weeklyHeavyLegs: return other("Your legs haven't lifted for a week.")
        case .deloadWeek: return other("A lighter week, on purpose. Next week builds up again.", more: "One set less on the main lifts, a bit less weight.")
        case .weekSetsFull: return other("You've done a lot this week, so today has fewer sets.", more: "Past a point, more sets make you tired, not stronger.")
        case .weekPullBehind: return other("More pulling today, to balance your week.")
        case .jumpsYesterday: return other("You jumped yesterday, so no jumps today.")
        case .landingsCapped: return other("Fewer jumps for now, so your body can get used to them.")
        case .twinSpeedFocus: return other("Fast work first, because your strength grows faster than your speed.", page: .twin)
        case .optionalPaused: return other("Extra workouts are paused, so today stays free.")
        case .conditioningGap:
            return decision.sessionType == .conditioning ? other("This builds your endurance. Your other training has too little of it right now.") : nil
        case .travelling: return other("You're away, so it needs no equipment.")
        // Never a line of their own: facts of the plan, said under "How this works" or by another reason.
        case .practiceToday, .hardTeamPractice, .lightTeamPractice, .noPracticeToday, .inSeason, .preSeason, .offSeason, .postSeason,
             .sportProvidesConditioning, .lowerBodyTrainedRecently, .plannedRestDay, .beginner, .developmentGoal, .youngAthlete,
             .stageFoundation, .stagePerformance, .inSeasonKeepIntensity, .strengthBeforeCardio, .sportInjuryRisk, .pullBalancesPush,
             .choseGymMadeLighter, .recentHighSprintExposure, .practiceCoveredConditioning: return nil
        }
    }
}

// MARK: - The short "because" (the lock screen, the morning card)

public extension PlanExplanation {
    /// What shaped the day, in at most two short phrases, most important first:
    /// "Game in 2 days · legs tired". Nil when nothing in particular did.
    /// `event` is the athlete's word for a competition ("Game", "Match", "Race").
    /// Reasons about the athlete's body, health or mood: never on a Lock
    /// Screen anyone nearby can read (docs/PLAN-CHANGES-RESEARCH.md P13).
    static let privateReasons: Set<PlanReason> = [
        .reflectionSomethingHurt, .returnAfterIllness, .highLowerBodyFatigue, .lowerBodyFatigue,
        .highUpperBodyFatigue, .lowReadiness, .belowNormalReadiness, .painReturn, .twinShortSleep, .twinFlatDays,
        .noSafeConditioning
    ]

    /// The same short because, without anything private.
    static func lockScreenBecause(_ reasons: [PlanReason], event: String = "Game") -> String? {
        because(reasons.filter { !privateReasons.contains($0) }, event: event)
    }

    static func because(_ reasons: [PlanReason], event: String = "Game") -> String? {
        let r = Set(reasons)
        let ordered: [(PlanReason, String)] = [
            (.gameToday, tr("\(event) today")),
            (.gameTomorrow, tr("\(event) tomorrow")),
            (.gameWithin48h, tr("\(event) in 2 days")),
            (.gameYesterday, "Played yesterday"),
            (.reflectionSomethingHurt, "Something hurt yesterday"),
            (.returnAfterIllness, "Back from being sick"),
            (.painReturn, "Easing back in after pain"),
            (.noSafeConditioning, "Easy movement instead of endurance"),
            (.taper, tr("\(event) day close: fewer sets")),
            (.highLowerBodyFatigue, "Legs very tired"),
            (.lowerBodyFatigue, "Legs tired"),
            (.highUpperBodyFatigue, "Upper body tired"),
            (.twinFlatDays, "Flatter than usual lately"),
            (.lowReadiness, "Well below your normal"),
            (.belowNormalReadiness, "A bit below your normal"),
            (.hardTeamPractice, "Hard practice"),
            (.recentHighSprintExposure, "Lots of sprinting lately"),
            (.lowerBodyTrainedRecently, "Legs trained recently"),
            (.hardLegCardio, "Legs trained recently"),
            (.hardPracticeYesterday, "Hard practice yesterday"),
            (.optionalPaused, "Extra workouts paused"),
            (.deloadWeek, "Lighter week"),
            (.noMeaningfulFocus, "Your body did enough"),
            (.jumpsYesterday, "Jumped yesterday"),
            (.practiceCoveredConditioning, "Practice was enough endurance"),
            (.manyDaysInARow, "Many days in a row"),
            (.supplementalNotNeeded, "Practice is today's training"),
            (.askedAfterPractice, "You asked for it"),
            (.legsShortBeforeGame, "Few leg sets"),
            (.availableTimeToday, "The time you have"),
            (.limitedTime, "The time you have"),
            (.limitedEquipment, "Your equipment"),
            (.examOrLongDay, "A long school day"),
            (.twinShortSleep, "You slept less than usual"),
            (.firstSessionsBack, "It starts light"),
            (.weekSetsFull, "Your week was big"),
            (.weekPullBehind, "More pulling today"),
            (.choseGym, "You chose gym"),
            (.choseLight, "You chose light"),
            (.lightTeamPractice, "Light practice"),
            (.dryLandToday, "Strength and fitness at practice"),
            (.practiceToday, "Practice today"),
            (.strengthAfterPractice, "This week's strength workout"),
            (.weeklyHeavyLegs, "A week without heavy legs"),
            (.conditioningGap, "Builds your endurance"),
            (.noPracticeToday, "No practice today"),
        ]
        var phrases: [String] = []
        for (reason, phrase) in ordered where r.contains(reason) && !phrases.contains(phrase) {
            phrases.append(phrase)
            if phrases.count == 2 { break }
        }
        return phrases.isEmpty ? nil : phrases.joined(separator: " · ")
    }
}
