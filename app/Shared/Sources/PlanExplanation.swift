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

    /// The athlete made their own version of this workout and it doesn't fit what they said about the day.
    public static let ownQuestion = "Where is your own version?"
    public var ownIsSetAside: Bool { parts.contains { $0.question == Self.ownQuestion } }
    mutating func setOwnAside() {
        guard !ownIsSetAside else { return }
        let answer = tr("It needs more time or other equipment than you have that day, so this one is built to fit. Yours stays saved.")
        parts.insert(Part(question: Self.ownQuestion, answer: answer), at: 0)
        // "Why this one?" shows it open, first after what comes from the body.
        if var lines = today {
            lines.insert(ReasonLine(code: "OWN_SET_ASIDE", line: answer, more: nil, page: nil, fromBody: false), at: lines.prefix(while: \.fromBody).count)
            today = lines
        }
    }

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
        // Only what the finished workout trains: a short time or no equipment can leave a planned focus without an exercise.
        // Easy movement trains no strength, whatever the day was first planned for: a stretch touching the trunk is no trunk strength.
        let easy = [.mobility, .recovery].contains(decision.sessionType)
        let trained = SessionTrains.trained(decision.primaryTargets, by: items, catalogue: catalogue).filter { !easy || $0 == .mobility }
        let keeps = SessionTrains.trained(decision.maintain, by: items, catalogue: catalogue).filter { !easy || $0 == .mobility }
        // The rules about sets and weights are only told when the workout has some (an explanation without items: by its kind).
        let lifts = items.filter { [.primaryStrength, .secondaryStrength, .accessory].contains($0.block) }
        let strength = items.isEmpty ? !easy : !lifts.isEmpty
        let pulls = items.isEmpty ? !easy : lifts.contains { catalogue.item($0.itemSlug)?.planProfile.pattern == "pull" }
        let targets = trained.isEmpty ? list(SessionTrains.builds(items, catalogue: catalogue)) : list(trained.map(\.title))
        let finisher = items.isEmpty || items.contains { $0.block == .conditioning } ? conditioning : nil
        let needed = SessionDuration.of(items, loaded: { slug in catalogue.item(slug).map(SessionDuration.isLoaded) ?? false },
                                        conditioningMinutes: conditioning?.minutes).totalMinutes

        let pain = painLines(r, day: day)
        let easing = painReturnLines(r, day: day)
        let lines = reasonLines(decision, day: day).filter { line in
            guard let reason = PlanReason(rawValue: line.code) else { return true }
            return (strength || !PlanReason.aboutLifting.contains(reason)) && (pulls || reason != .weekPullBehind)
        }
        let body = lines.filter(\.fromBody)
        // The gym's own reason ("Your legs need one more day.") leads the others.
        let others = lines.filter { !$0.fromBody }
        let today = body + others.prefix(max(0, visibleReasons - body.count))
        let folded = Array(others.dropFirst(max(0, visibleReasons - body.count)))

        let trains = trainedMuscles(items, catalogue: catalogue)
        let goal = goalLine(day: day, trained: trained + keeps)
        let howHard = [.gymDevelopment, .afterPractice, .travel, .primer].contains(decision.sessionType) && strength ? effort(decision, day) : nil

        // How this works: everything else, each once.
        var how: [Part] = []
        func add(_ q: String, _ a: String?) { if let a, !a.isEmpty { how.append(Part(question: q, answer: a)) } }
        add("What did you tell ATHLE?", toldAnswer(r, day: day, decision: decision, needed: needed))
        // Why it is easy movement, said by the kind of day (a day that names its own reason above says it there).
        if easy { add("Why this kind of session?", easyReason(decision, r)) }
        add("Why this long?", durationReason(decision, day, r, needed: items.isEmpty ? nil : needed)
            + (timeBreakdown(items, catalogue: catalogue, conditioning: conditioning, easy: easy).map { " " + $0 } ?? ""))
        if !trained.isEmpty {
            var answer = tr("Main focus: \(targets).")
            if !keeps.isEmpty { answer += tr(" Kept up with less volume: \(list(keeps.map(\.title))).") }
            add("Why these qualities?", answer)
        }
        add("Why these exercises?", exerciseReasons(items, catalogue: catalogue))
        add("In what order?", order(items))
        add("What does practice already train?", practiceCovered(day))
        if !decision.avoidToday.isEmpty { add("What is left out today?", tr("Not today: \(list(decision.avoidToday.map(\.phrase))).")) }
        if !day.goals.isEmpty, goal == nil { add("What about your goal?", tr("\(AppLanguage.t(day.goals[0].title).capitalizedFirst) gets its turn on another day.")) }
        // The gym advisor's own numbers are about lifting too.
        var behind = (today.compactMap(\.more) + folded.flatMap { [$0.line, $0.more].compactMap { $0 } } + (strength ? day.gym?.details ?? [] : []))
        behind += quietRules(decision, day: day, strength: strength)
        if !behind.isEmpty { add("What is behind it?", said(behind)) }
        if strength, [.gymDevelopment, .afterPractice].contains(decision.sessionType) {
            if items.contains(where: { $0.mainLift == true }) {
                add("What stays the same?", "The main lifts stay for four weeks. The rest changes. That way you can see progress.")
            }
            add("When does it get harder?", "After two steady workouts in a row the weight goes up a little.")
        }
        if let finisher { add("The endurance part", finisher.summary) }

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

        return PlanExplanation(summary: summary(decision, day: day, conditioning: finisher, easing: easing, targets: targets, needed: needed), parts: parts,
                               pain: pain + easing, today: today, trains: trains, goal: goal, howHard: howHard, how: how)
    }

    // MARK: The summary

    static func summary(_ decision: SessionDecision, day: TrainingDay, conditioning: ConditioningPrescription?, easing: [String],
                        targets: String = "", needed: Int = 0) -> String {
        let r = Set(decision.reasons)
        var text: [String] = []
        switch decision.sessionType {
        case .afterPractice:
            if r.contains(.choseGym) { text.append("You said gym too. After practice, this is the gym part.") }
            else if r.contains(.strengthAfterPractice) { text.append(tr("No free day this week, so your strength workout comes after \(day.practiceWord).")) }
            else if r.contains(.weeklyHeavyLegs) {
                // Somebody new may well have lifted yesterday: say what is planned, never what they didn't do.
                text.append(day.hasTrainedBefore ? "Your legs haven't lifted for a week, so today has one heavy leg lift. A few sets are enough."
                                                 : "Today has one leg lift for strength. A few sets are enough.")
            }
            else { text.append(decision.legBudget >= 2 ? "Practice trained your sport. This adds strength, with only a little for your legs."
                                                       : "Practice trained your sport. This adds strength and spares your legs.") }
            if !targets.isEmpty { text.append(tr("Main focus: \(targets).")) }
        case .gymDevelopment:
            if decision.gymFocus != nil { text.append(decision.gymNote ?? "You picked this.") }
            else {
                text.append(r.contains(.choseGym) ? "You picked this." : day.practice != nil ? "Practice was light, so there's room for the gym."
                            : "No practice today, so there's time for the gym.")
                // Only what the finished workout trains.
                if !targets.isEmpty { text.append(tr("Main focus: \(targets).")) }
            }
            if r.contains(.lighterDay), let why = lighterBecause(r) { text.append(why) }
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
            else if r.contains(.lighterDay), day.readiness == .low, let why = lighterBecause(r) { text.append(why) }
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
            else if r.contains(.nothingToTrain) { text.append(Self.nothingToTrain) }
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
        if let told = contextLines(r, day: day, decision: decision, needed: needed).first { text.append(told) }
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
    static func toldAnswer(_ r: Set<PlanReason>, day: TrainingDay, decision: SessionDecision, needed: Int = 0) -> String? {
        var lines: [String] = []
        let said = DayChoice.order.filter { day.said.contains($0) && $0 != .auto }
        if !said.isEmpty {
            lines.append(tr("You said: \(list(said.map(\.shortTitle))). That counts more than the schedule."))
            if r.contains(.choseGymMadeLighter) { lines.append("Safety comes first, so it's lighter than a full gym workout.") }
        }
        lines += contextLines(r, day: day, decision: decision, needed: needed)
        return lines.isEmpty ? nil : self.said(lines)
    }

    /// What the athlete told ATHLE, as it changed today — one calm sentence each.
    /// `needed`: the minutes the built session takes, when it is built.
    public static func contextLines(_ r: Set<PlanReason>, day: TrainingDay, decision: SessionDecision, needed: Int = 0) -> [String] {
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
            // Longer than the time said: the shortest useful version is named, never "that's the time you have".
            let time = day.context.minutes ?? decision.durationTarget
            lines.append(needed > time
                ? tr("You said you have \(time) minutes. The shortest useful version takes about \(needed), warm-up included.")
                : tr("You have \(time) minutes, so the most important exercises come first."))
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

    static func goalLine(day: TrainingDay, trained: [Capacity]) -> String? {
        guard let hit = day.goals.first(where: trained.contains) else { return nil }
        return tr("Your goal gets trained today: \(hit.title).")
    }

    /// Each exercise with the reason it was picked for: the first one's reason isn't everyone's.
    static func exerciseReasons(_ items: [GeneratedPlannedItem], catalogue: Catalogue) -> String {
        let byBlock = Dictionary(grouping: items.filter { $0.block != nil }, by: { $0.block! })
        return SessionBlock.allCases.compactMap { block -> String? in
            guard let picked = byBlock[block], !picked.isEmpty else { return nil }
            var whys: [String] = []
            for item in picked where !whys.contains(item.rationale) { whys.append(item.rationale) }
            let told = whys.map { why in
                "\(list(picked.filter { $0.rationale == why }.compactMap { catalogue.item($0.itemSlug)?.name })): \(AppLanguage.t(why))"
            }
            return "\(AppLanguage.t(block.title)) — \(told.joined(separator: " "))"
        }.joined(separator: "\n")
    }

    /// The one cause to name when the day is lighter and no check-in asked for it: the most careful first.
    static func lighterCause(_ r: Set<PlanReason>) -> PlanReason? {
        [.painReported, .maybeIll, .hardWorkoutLately, .shortNight, .reflectionVeryHard].first { r.contains($0) }
    }

    static func lighterBecause(_ r: Set<PlanReason>) -> String? {
        switch lighterCause(r) {
        case .painReported?: return tr("Because you reported pain, your training is reduced today.")
        case .maybeIll?: return tr("You're not sure if you're ill, so today stays light.")
        case .hardWorkoutLately?: return tr("You did a hard workout since last night, so today is a bit lighter.")
        case .shortNight?: return tr("Short sleep, so today is a bit lighter.")
        case .reflectionVeryHard?: return tr("Yesterday was very hard, so today is a bit lighter.")
        default: return nil
        }
    }

    static let nothingToTrain = "What this session would train either loads what hurts or needs kit you don't have today, so this is easy movement instead."

    /// Easy movement says why it is easy movement.
    static func easyReason(_ d: SessionDecision, _ r: Set<PlanReason>) -> String? {
        if r.contains(.nothingToTrain) || r.contains(.noSafeConditioning) { return nil }
        guard d.sessionType == .mobility else { return tr("Hard days only work if easy days are really easy.") }
        switch d.mobilityPurpose ?? .targeted {
        case .preTraining: return tr("This comes before your main session today, so it only gets you ready.")
        case .targeted: return tr("Range of motion only: nothing here is meant to tire you.")
        case .recovery: return tr("Hard days only work if easy days are really easy.")
        case .eveningDownshift: return tr("It's late in the day, so this is slow, easy movement, not training.")
        }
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
    static func quietRules(_ decision: SessionDecision, day: TrainingDay, strength: Bool) -> [String] {
        let r = Set(decision.reasons)
        var lines: [String] = []
        if strength, r.contains(.inSeasonKeepIntensity) { lines.append("In season you do fewer sets with the same weight. That keeps your strength.") }
        if strength, r.contains(.strengthBeforeCardio) { lines.append("A bike comes before a run after leg work, because running tires your legs more.") }
        if r.contains(.sportInjuryRisk) { lines.append("One exercise is there because it helps prevent an injury that is common in your sport.") }
        if r.contains(.pullBalancesPush) { lines.append("A bit more pulling than pushing, to balance your shoulders.") }
        return lines
    }

    static func durationReason(_ d: SessionDecision, _ day: TrainingDay, _ r: Set<PlanReason>, needed: Int? = nil) -> String {
        guard d.durationTarget > 0 else { return "No workout today." }
        // The time told can't hold even the shortest useful version: never "that's the time you said you have".
        if r.contains(.availableTimeToday), let needed, let said = day.context.minutes, needed > said {
            return tr("About \(needed) minutes: the shortest useful version, warm-up included. You said you have \(said).")
        }
        // The built workout is a good deal shorter than the day allows: its own minutes, never the allowance as if it were the workout.
        if let needed, needed * 5 < d.durationTarget * 4 {
            return tr("About \(needed) minutes. Up to \(d.durationTarget) would fit today; the exercises picked and their rest need less.")
        }
        // The first weeks have their own limits; they say more than the usual range.
        if d.starts(.firstWorkouts) { return said([tr("About \(needed ?? d.durationTarget) minutes."), "Your first two workouts take half an hour at most."]) }
        if d.starts(.seasonUnknown) { return said([tr("About \(needed ?? d.durationTarget) minutes."), "Kept short until you say when your season is."]) }
        var why: [String] = []
        switch d.sessionType {
        case .afterPractice: why.append(tr("after practice, 15–35 minutes is enough"))
        case .gymDevelopment: why.append(tr("a development day is usually 45–75 minutes"))
        default: break
        }
        if r.contains(.inSeason) { why.append(tr("in season it's shorter")) }
        if r.contains(.offSeason), d.sessionType == .gymDevelopment { why.append(tr("the off-season has room for more")) }
        if r.contains(.beginner) { why.append(tr("you're new to lifting, so less is more")) }
        if r.contains(.gameWithin48h) || r.contains(.gameTomorrow) { why.append(tr("competition is close")) }
        if r.contains(.belowNormalReadiness) { why.append(tr("your check-in was below normal")) }
        else if r.contains(.lighterDay) {
            switch lighterCause(r) {
            case .painReported?: why.append(tr("you reported pain"))
            case .maybeIll?: why.append(tr("you're not sure if you're ill"))
            case .hardWorkoutLately?: why.append(tr("you did a hard workout since last night"))
            case .shortNight?: why.append(tr("last night was short"))
            case .reflectionVeryHard?: why.append(tr("yesterday was very hard"))
            default: break
            }
        }
        if r.contains(.examOrLongDay) { why.append(tr("it's a long school day")) }
        if r.contains(.limitedTime) { why.append(tr("you have limited time")) }
        if r.contains(.availableTimeToday) { why.append(tr("that's the time you said you have today")) }
        return tr("About \(needed ?? d.durationTarget) minutes: ") + (why.isEmpty ? tr("the right amount for today") : why.joined(separator: "; ")) + "."
    }

    /// Where the time goes (phase 2.5, `SessionDuration`): the same numbers the builder fitted the session to.
    static func timeBreakdown(_ items: [GeneratedPlannedItem], catalogue: Catalogue, conditioning: ConditioningPrescription?, easy: Bool = false) -> String? {
        guard !items.isEmpty else { return nil }
        let d = SessionDuration.of(items, loaded: { slug in catalogue.item(slug).map(SessionDuration.isLoaded) ?? false },
                                   conditioningMinutes: conditioning?.minutes)
        // Easy movement is the session itself, never "0 min of work" after a long warm-up.
        let warming = d.prepSeconds + d.rampSeconds
        let m = wholeMinutes([easy ? d.workSeconds + warming : d.workSeconds, d.restSeconds, easy ? 0 : warming, d.conditioningSeconds, d.transitionSeconds])
        var parts: [String] = []
        if m[0] > 0 { parts.append(easy ? tr("about \(m[0]) min of easy movement") : tr("about \(m[0]) min of work")) }
        if m[1] > 0 { parts.append(tr("\(m[1]) min of rest between sets")) }
        if m[2] > 0 { parts.append(tr("\(m[2]) min warming up")) }
        if m[3] > 0 { parts.append(tr("\(m[3]) min of endurance")) }
        if m[4] > 0 { parts.append(tr("\(m[4]) min moving between exercises")) }
        guard !parts.isEmpty else { return nil }
        return tr("Where the time goes: \(list(parts)).")
    }

    /// Whole minutes that add up to the session's own minutes: rounding each part by itself made 8 minutes read as 5 + 2 + 2.
    static func wholeMinutes(_ seconds: [Int]) -> [Int] {
        var minutes = seconds.map { $0 / 60 }
        let total = Int((Double(seconds.reduce(0, +)) / 60).rounded())
        // The minutes left over go to the parts that were cut the most.
        let order = seconds.indices.sorted { (seconds[$0] % 60, $1) > (seconds[$1] % 60, $0) }
        for index in order.prefix(max(0, total - minutes.reduce(0, +))) { minutes[index] += 1 }
        return minutes
    }

    /// Whole sentences behind each other. Each is its own text with its own translation, so nothing is glued mid-sentence.
    static func said(_ sentences: [String]) -> String { sentences.map(AppLanguage.t).joined(separator: " ") }

    /// A movement pattern as a word in a sentence.
    private static func movement(_ pattern: String) -> String {
        switch pattern {
        case "squat": tr("squat")
        case "hinge": tr("hinge")
        case "push": tr("push")
        case "pull": tr("pull")
        default: AppLanguage.t(pattern)
        }
    }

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
        .painReported, .painReturn, .reflectionSomethingHurt, .returnAfterIllness, .lowReadiness, .belowNormalReadiness, .lighterDay, .reflectionVeryHard,
        .twinFlatDays, .twinShortSleep, .twinLoadSpike, .twinSlowGameRecovery, .highLowerBodyFatigue, .soreLegs, .lowerBodyFatigue, .highUpperBodyFatigue,
        .firstSessionsBack, .nothingToTrain, .noSafeConditioning,
        .choseRest, .choseLight, .choseGym, .askedAfterPractice,
        .gameToday, .gameTomorrow, .legsShortBeforeGame, .gameWithin48h, .gameYesterday, .taper, .hardPracticeYesterday, .hardLegCardio, .dryLandToday,
        .manyDaysInARow, .supplementalNotNeeded, .noMeaningfulFocus, .examOrLongDay, .availableTimeToday, .limitedTime, .limitedEquipment,
        .strengthAfterPractice, .weeklyHeavyLegs, .deloadWeek, .weekSetsFull, .weekPullBehind, .jumpsYesterday, .landingsCapped, .twinSpeedFocus,
        .optionalPaused, .conditioningGap, .travelling,
    ]

    /// Rules about sets and weights: only told when the finished workout has some.
    static let aboutLifting: Set<PlanReason> = [.firstSessionsBack, .taper, .strengthAfterPractice, .weeklyHeavyLegs, .deloadWeek, .weekSetsFull, .weekPullBehind]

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
        // Lighter for something other than a check-in: it names that, never a check-in nobody made.
        case .lighterDay:
            let r = Set(decision.reasons)
            if PlanExplanation.lighterCause(r) == .reflectionVeryHard { return nil }
            return body(PlanExplanation.lighterBecause(r) ?? "Easier today.")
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
        case .nothingToTrain: return body(PlanExplanation.nothingToTrain)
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
        case .weeklyHeavyLegs: return other(day.hasTrainedBefore ? "Your legs haven't lifted for a week." : "One leg lift for strength this week.")
        case .deloadWeek: return other("A lighter week, on purpose. Next week builds up again.", more: "One set less on the main lifts, a bit less weight.")
        case .weekSetsFull: return other("You've done a lot this week, so today has fewer sets.", more: "Past a point, more sets make you tired, not stronger.")
        case .weekPullBehind: return other("More pulling today, to balance your week.", more: day.pushUpsThisWeek
            ? tr("This week had a lot more pushing than pulling, push-ups included, so pulling comes first until it catches up.")
            : tr("This week had a lot more pushing than pulling, so pulling comes first until it catches up."))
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
             .choseGymMadeLighter, .recentHighSprintExposure, .practiceCoveredConditioning,
             // Said by `.lighterDay` in one line.
             .hardWorkoutLately, .shortNight, .maybeIll: return nil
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
        .highUpperBodyFatigue, .lowReadiness, .belowNormalReadiness, .lighterDay, .hardWorkoutLately, .shortNight, .maybeIll, .reflectionVeryHard, .painReturn, .twinShortSleep, .twinFlatDays,
        .noSafeConditioning, .nothingToTrain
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
            (.gameYesterday, tr("Played yesterday")),
            (.reflectionSomethingHurt, tr("Something hurt yesterday")),
            (.returnAfterIllness, tr("Back from being sick")),
            (.painReturn, tr("Easing back in after pain")),
            (.noSafeConditioning, tr("Easy movement instead of endurance")),
            (.nothingToTrain, tr("Easy movement: nothing else fits today")),
            (.taper, tr("\(event) day close: fewer sets")),
            (.highLowerBodyFatigue, tr("Legs very tired")),
            (.lowerBodyFatigue, tr("Legs tired")),
            (.highUpperBodyFatigue, tr("Upper body tired")),
            (.twinFlatDays, tr("Flatter than usual lately")),
            (.lowReadiness, tr("Well below your normal")),
            (.belowNormalReadiness, tr("A bit below your normal")),
            (.maybeIll, tr("Not sure if you're ill")),
            (.hardWorkoutLately, tr("Hard workout since last night")),
            (.shortNight, tr("Short night")),
            (.reflectionVeryHard, tr("Yesterday took a lot out of you")),
            (.hardTeamPractice, tr("Hard practice")),
            (.recentHighSprintExposure, tr("Lots of sprinting lately")),
            (.lowerBodyTrainedRecently, tr("Legs trained recently")),
            (.hardLegCardio, tr("Legs trained recently")),
            (.hardPracticeYesterday, tr("Hard practice yesterday")),
            (.optionalPaused, tr("Extra workouts paused")),
            (.deloadWeek, tr("Lighter week")),
            (.noMeaningfulFocus, tr("Your body did enough")),
            (.jumpsYesterday, tr("Jumped yesterday")),
            (.practiceCoveredConditioning, tr("Practice was enough endurance")),
            (.manyDaysInARow, tr("Many days in a row")),
            (.supplementalNotNeeded, tr("Practice is today's training")),
            (.askedAfterPractice, tr("You asked for it")),
            (.legsShortBeforeGame, tr("Few leg sets")),
            (.availableTimeToday, tr("The time you have")),
            (.limitedTime, tr("The time you have")),
            (.limitedEquipment, tr("Your equipment")),
            (.examOrLongDay, tr("A long school day")),
            (.twinShortSleep, tr("You slept less than usual")),
            (.firstSessionsBack, tr("It starts light")),
            (.weekSetsFull, tr("Your week was big")),
            (.weekPullBehind, tr("More pulling today")),
            (.choseGym, tr("You chose gym")),
            (.choseLight, tr("You chose light")),
            (.lightTeamPractice, tr("Light practice")),
            (.dryLandToday, tr("Strength and fitness at practice")),
            (.practiceToday, tr("Practice today")),
            (.strengthAfterPractice, tr("This week's strength workout")),
            (.weeklyHeavyLegs, tr("One leg lift this week")),
            (.conditioningGap, tr("Builds your endurance")),
            (.noPracticeToday, tr("No practice today")),
        ]
        var phrases: [String] = []
        for (reason, phrase) in ordered where r.contains(reason) && !phrases.contains(phrase) {
            phrases.append(phrase)
            if phrases.count == 2 { break }
        }
        return phrases.isEmpty ? nil : phrases.joined(separator: " · ")
    }
}
