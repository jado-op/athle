import Foundation

/// "Why this plan?" (docs/VERSION-6.md §9): the decision in plain words. It
/// only explains what SessionPlanner decided — it never decides anything.
/// Copy style (§22): a calm performance coach. Simple, precise.
public struct PlanExplanation: Sendable, Equatable, Codable {
    public struct Part: Sendable, Equatable, Codable {
        public var question: String
        public var answer: String
    }

    /// The answer that comes from the twin (it links to the Twin page).
    public static let twinQuestion = "What does your twin change?"

    /// The athlete made their own version of this workout and it doesn't fit what they said about the day.
    public static let ownQuestion = "Where is your own version?"
    public var ownIsSetAside: Bool { parts.contains { $0.question == Self.ownQuestion } }
    mutating func setOwnAside() {
        guard !ownIsSetAside else { return }
        parts.insert(Part(question: Self.ownQuestion,
                          answer: tr("It needs more time or other equipment than you have that day, so this one is built to fit. Yours stays saved.")), at: 0)
    }

    /// One or two sentences shown on the workout.
    public var summary: String
    /// The ten questions, answered (§9), for "More about this plan".
    public var parts: [Part]

    public static func make(decision: SessionDecision, day: TrainingDay, items: [GeneratedPlannedItem], catalogue: Catalogue,
                            conditioning: ConditioningPrescription?) -> PlanExplanation {
        let r = Set(decision.reasons)
        // Only what the finished workout trains: a short time or no equipment can leave a planned focus without an exercise.
        // Easy movement trains no strength, whatever the day was first planned for: a stretch touching the trunk is no trunk strength.
        let easy = [.mobility, .recovery].contains(decision.sessionType)
        let trains = SessionTrains.trained(decision.primaryTargets, by: items, catalogue: catalogue).filter { !easy || $0 == .mobility }
        let keeps = SessionTrains.trained(decision.maintain, by: items, catalogue: catalogue).filter { !easy || $0 == .mobility }
        // The rules about sets and weights are only told when the workout has some (an explanation without items: by its kind).
        let lifts = items.filter { [.primaryStrength, .secondaryStrength, .accessory].contains($0.block) }
        let strength = items.isEmpty ? !easy : !lifts.isEmpty
        let pulls = items.isEmpty ? !easy : lifts.contains { catalogue.item($0.itemSlug)?.planProfile.pattern == "pull" }
        let targets = trains.isEmpty ? list(SessionTrains.builds(items, catalogue: catalogue)) : list(trains.map(\.title))
        var parts: [Part] = []
        func add(_ q: String, _ a: String?) { if let a, !a.isEmpty { parts.append(Part(question: q, answer: a)) } }

        // What practice already did.
        var practiceCovered: String?
        if let practice = day.practice {
            var gave: [String] = []
            if day.demands.practiceLegLoad >= 2 || practice == .hard { gave.append(practice == .hard ? tr("substantial lower-body") : tr("lower-body")) }
            if day.demands.practiceConditioning >= 2 { gave.append(tr("conditioning")) }
            // Q20 (phase 2.7): what practice gave only once the athlete said how it went; before that, what it
            // usually gives. Never a number taken from the schedule.
            if day.practiceConfirmed {
                practiceCovered = gave.isEmpty ? tr("Practice trained your sport skills today.") : tr("Practice already gave you \(list(gave)) load today.")
            } else {
                practiceCovered = gave.isEmpty ? tr("Practice usually trains your sport skills.") : tr("Practice usually gives you \(list(gave)) load.")
            }
        }

        // Summary.
        var summary: String
        switch decision.sessionType {
        case .afterPractice:
            summary = (practiceCovered ?? tr("You trained with the team today.")) + " "
            if r.contains(.strengthAfterPractice) {
                summary += tr("This week has no free day away from your \(day.events), so your strength session comes after \(day.practiceWord): \(targets), longer than the usual add-on, with few leg sets so you still recover.")
            } else if r.contains(.weeklyHeavyLegs) {
                summary += tr("Your legs haven't lifted for a week, so this short session adds one heavy leg lift with few sets: enough to keep your strength, not enough to slow your recovery.")
            } else {
                summary += decision.legBudget >= 2
                    ? tr("This short session adds \(targets) with only a little leg work, so you still recover.")
                    : tr("This short session focuses on \(targets) without adding unnecessary leg fatigue.")
            }
            if r.contains(.choseGym) { summary += tr(" You said gym too: after a full practice, this is the gym part — more would only add fatigue.") }
        case .gymDevelopment:
            summary = r.contains(.choseGym)
                ? (day.practice != nil ? tr("You said gym after a short, easy practice, so this is a full development session: \(targets).")
                    : tr("You said gym today, so this is your main development session: \(targets)."))
                : day.practice != nil ? tr("After practice, this is your development session: \(targets).")
                : tr("No practice today, so this is your main development session: \(targets).")
            if r.contains(.gameYesterday) { summary += tr(" You played yesterday, so the legs get less and the upper body more.") }
            else if r.contains(.gameWithin48h) { summary += tr(" Leg volume is lower because you compete in two days.") }
            else if r.contains(.lowerBodyTrainedRecently) { summary += tr(" Your legs worked hard recently, so lower-body lifting is lighter.") }
            else if r.contains(.belowNormalReadiness) { summary += tr(" Your check-in was below your normal, so there's less volume today.") }
            else if r.contains(.lighterDay), let why = lighterBecause(r) { summary += " " + why }
            else if r.contains(.returnAfterIllness) { summary += tr(" You're coming back from being sick, so it's lighter than usual.") }
            else if r.contains(.inSeason) { summary += tr(" In season the aim is to keep strength, so sets are lower.") }
            // The athlete's own gym session: its focus and why, first.
            if let focus = decision.gymFocus {
                let note = decision.gymNote.map { AppLanguage.t($0) } ?? tr("\(focus.title) today, your choice.")
                summary = note + tr(" The anchor lifts stay the same for four weeks so you can see them go up; the rest changes every session.")
                    + (items.contains { $0.block == .conditioning } ? conditioning.map { tr(" It ends with \($0.minutes) minutes of conditioning.") } ?? "" : "")
            }
        case .primer:
            summary = r.contains(.choseGym)
                ? tr("You said gym, and you compete tomorrow — so it's a short, sharp session instead of a full one. You'll feel quick, not tired.")
                : tr("You compete tomorrow. A short, sharp session keeps you feeling quick without adding fatigue.")
        case .conditioning:
            summary = tr("Your sport needs \((decision.conditioning ?? .aerobicBase).title.lowercased()), and nothing on your schedule covers enough of it this week. This is a short session for it.")
        case .recovery:
            if r.contains(.gameYesterday) { summary = tr("You played yesterday. Today is easy movement — recovery is part of the plan.") }
            else if r.contains(.reflectionSomethingHurt) { summary = tr("You said something hurt last night, so today is gentle movement only. If it still hurts, tell a coach or athletic trainer.") }
            else if r.contains(.lowReadiness) { summary = tr("Your check-in says you're well below your normal. Easy movement today is the right call.") }
            else if r.contains(.lighterDay), day.readiness == .low, let why = lighterBecause(r) { summary = why }
            else if r.contains(.manyDaysInARow) { summary = tr("You've trained many days in a row. Today is easy, so the hard days keep working.") }
            else if r.contains(.returnAfterIllness) { summary = tr("You're just back from being sick. Easy movement first; training builds back up over the next days.") }
            else { summary = tr("Today is easy movement. Recovery is part of the plan.") }
            if r.contains(.choseGymMadeLighter) { summary = tr("You said gym, but your body needs an easy day first. ") + summary }
        case .mobility:
            switch decision.mobilityPurpose ?? .targeted {
            case .preTraining: summary = r.contains(.gameToday) ? tr("\(day.Event) day: a short movement prep, then save everything for the \(day.event).") : tr("Movement prep: raise your temperature and get the joints moving before you train.")
            case .targeted: summary = tr("Range for the areas your sport loads most.")
            case .recovery: summary = practiceCovered.map { tr("\($0) Easy movement now helps you feel fresher tomorrow.") } ?? tr("Easy movement to feel fresher. It isn't training.")
            case .eveningDownshift: summary = tr("A calm few minutes before bed: slower movement and slower breathing.")
            }
            if r.contains(.choseLight) { summary = tr("You said something light today. ") + summary }
            else if r.contains(.choseGymMadeLighter) { summary = (r.contains(.gameToday) ? tr("You said gym, but the \(day.event) is today's training. ") : tr("You said gym, but your body needs an easy day first. ")) + summary }
        case .travel:
            summary = tr("Away from home: strength with no equipment, so the week stays on track.")
        case .rest:
            if r.contains(.choseRest) { summary = tr("You chose a rest day. Rest is part of the plan — it never costs you anything."); break }
            summary = r.contains(.noMeaningfulFocus) ? tr("Your legs and upper body are still recovering or already had this week's work, and nothing else needs its own session today. Rest is the plan — it costs you nothing.")
                : r.contains(.supplementalNotNeeded) ? tr("Your \(day.practiceWord) is today's training. Nothing to add today.")
                : r.contains(.manyDaysInARow) ? tr("You've trained many days in a row. Rest today is part of the plan.")
                : r.contains(.gameTomorrow) ? tr("You compete tomorrow. Resting today is the best preparation.")
                : tr("Rest is part of the plan today. Doing nothing is the right thing to do.")
        }

        // What the athlete told ATHLE (tired legs, sprint-heavy practice,
        // equipment, time): the first thing it changed goes in the summary.
        // An area easing back in after pain: the first one in the summary, every one under "What's behind it?".
        let easing = painReturnLines(r, day: day)
        if let first = easing.first, decision.sessionType != .rest { summary += " " + first }

        let needed = SessionDuration.of(items, loaded: { slug in catalogue.item(slug).map(SessionDuration.isLoaded) ?? false },
                                        conditioningMinutes: conditioning?.minutes).totalMinutes
        let told = contextLines(r, day: day, decision: decision, needed: needed)
        if let first = told.first, decision.sessionType != .rest { summary += " " + first }
        if told.count > 1 { add("What did you tell ATHLE?", told.joined(separator: " ")) }

        // 1. Why train today?
        // What the athlete told ATHLE about today: their word wins over the schedule.
        let said = DayChoice.order.filter { day.said.contains($0) && $0 != .auto }
        if !said.isEmpty {
            var answer = tr("You said: \(list(said.map(\.shortTitle))) today. Your word wins over the schedule.")
            if r.contains(.choseGymMadeLighter) { answer += tr(" Safety still comes first, so the session is lighter than a full gym day.") }
            add("What did you tell ATHLE?", answer)
        }
        let whyToday: String
        if decision.sessionType == .rest {
            whyToday = r.contains(.choseRest) ? tr("You chose a rest day: fitness is built in the recovery between sessions.")
                : tr("Today is a planned rest day: fitness is built in the recovery between sessions.")
        } else if decision.sessionType == .recovery {
            whyToday = tr("Easy movement helps you recover faster than lying still. It isn't meant to make you tired.")
        } else if r.contains(.choseLight) {
            whyToday = tr("You asked for something light. Easy movement keeps you loose without adding fatigue.")
        } else if r.contains(.choseGym) && decision.sessionType == .gymDevelopment {
            whyToday = tr("You chose the gym today — a good day to build strength and power.")
        } else if day.practice != nil {
            whyToday = tr("Practice trains your sport. A short supplement fills what practice doesn't train.")
        } else if easy {
            whyToday = tr("There's no practice today, so there's room for easy movement.")
        } else {
            whyToday = tr("There's no practice today, which makes it the best day for development work.")
        }
        add("Why train today?", whyToday)
        // 2. Why this session type?
        if !day.painAreas.isEmpty {
            let areas = day.painAreas.map { AppLanguage.t($0.title.lowercased()) }.sorted().joined(separator: ", ")
            add("What about the pain?", tr("Nothing today loads your \(areas). Train around it, not through it — if it's sharp, swelling or getting worse, stop and get it checked."))
        }
        add("Why this kind of session?", sessionTypeReason(decision, r))
        // 3. Why this duration?
        add("Why this long?", durationReason(decision, day, r, needed: items.isEmpty ? nil : needed)
            + (timeBreakdown(items, catalogue: catalogue, conditioning: conditioning, easy: easy).map { " " + $0 } ?? ""))
        // 4. Why these qualities?
        if !trains.isEmpty {
            var answer = tr("Main focus: \(targets).")
            if !keeps.isEmpty { answer += tr(" Kept up with less volume: \(list(keeps.map(\.title))).") }
            add("Why these qualities?", answer)
        }
        // What it builds: qualities and the muscles that do the work.
        add("What does it build?", builds(items, catalogue: catalogue))
        // How hard: by training stage and today's check-in (reps in reserve, never failure).
        if [.gymDevelopment, .afterPractice, .travel, .primer].contains(decision.sessionType) {
            add("How hard should it feel?", effort(decision, day, r))
        }
        // 5. Why these exercises?
        let byBlock = Dictionary(grouping: items.filter { $0.block != nil }, by: { $0.block! })
        let exercises = SessionBlock.allCases.compactMap { block -> String? in
            guard let picked = byBlock[block], !picked.isEmpty else { return nil }
            // Each exercise with the reason it was picked for: the first one's reason isn't everyone's.
            var whys: [String] = []
            for item in picked where !whys.contains(item.rationale) { whys.append(item.rationale) }
            let told = whys.map { why in
                "\(list(picked.filter { $0.rationale == why }.compactMap { catalogue.item($0.itemSlug)?.name })): \(AppLanguage.t(why))"
            }
            return "\(AppLanguage.t(block.title)) — \(told.joined(separator: " "))"
        }
        add("Why these exercises?", exercises.joined(separator: "\n"))
        // 6. Why this order?
        // Told from the blocks actually built (a recovery day has no "heaviest strength work").
        let blocks = Set(items.compactMap(\.block))
        var order: [String] = []
        if blocks.contains(.power) { order.append(tr("fast and explosive work first, while you're fresh")) }
        if blocks.contains(.skill) { order.append(tr("your sport's drill while you're still sharp")) }
        if blocks.contains(.primaryStrength) { order.append(tr("then the heaviest strength work")) }
        if blocks.contains(.secondaryStrength) || blocks.contains(.accessory) { order.append(tr("then smaller exercises")) }
        if blocks.contains(.conditioning) { order.append(blocks.contains(.primaryStrength) ? tr("and conditioning last so it doesn't blunt the strength work") : tr("then the conditioning")) }
        if order.count >= 2 {
            let text = order.joined(separator: ", ")
            add("Why this order?", text.prefix(1).uppercased() + text.dropFirst() + ".")
        }
        // 7. What did practice already train?
        add("What did practice already train?", practiceCovered)
        // 8. What are we avoiding?
        if !decision.avoidToday.isEmpty {
            add("What are we avoiding today?", tr("Not today: \(list(decision.avoidToday.map(\.phrase))). Good exercise, wrong day."))
        }
        // 9. How does it fit your goals?
        if !day.goals.isEmpty {
            let hits = day.goals.filter { trains.contains($0) || keeps.contains($0) }
            add("How does it fit your goals?", hits.isEmpty
                ? tr("Your goal of \(day.goals[0].title) gets its turn on another day this week — today's job is different.")
                : tr("It trains \(list(hits.map(\.title))), which you chose as a development goal."))
        }
        // What the twin knows about this athlete that changed today.
        var twin: [String] = []
        if r.contains(.twinSlowGameRecovery) { twin.append(tr("you usually still feel a \(day.event) two days later, so today stays light on the legs")) }
        if r.contains(.twinLoadSpike) { twin.append(tr("this week was bigger than your usual, so there's a little less volume and no hard conditioning")) }
        if r.contains(.twinSpeedFocus) { twin.append(tr("your strength is rising faster than your speed, so power and acceleration come first")) }
        if r.contains(.twinShortSleep) { twin.append(tr("your last nights were short for you, so it's a bit shorter with nothing all-out")) }
        if r.contains(.twinFlatDays) { twin.append(tr("you've felt flatter than usual and your body signs agree, so it's an easier day")) }
        if !twin.isEmpty {
            let text = twin.joined(separator: "; ")
            add(twinQuestion, tr("From your own data: ") + text + ".")
        }
        // The evidence-based rules that shaped this session.
        var behind: [String] = []
        if strength, r.contains(.inSeasonKeepIntensity) { behind.append(tr("In season the sets go down but the weight stays honest: one strength session a week is enough to keep what you built.")) }
        if strength, r.contains(.strengthBeforeCardio) { behind.append(tr("Lifting first, conditioning after — on a bike or rower where possible, because running straight after leg work gets in the way of strength more than cycling.")) }
        if r.contains(.sportInjuryRisk) { behind.append(tr("Your sport has a well-known injury risk, and this session includes the exercise that measurably lowers it.")) }
        if r.contains(.pullBalancesPush) { behind.append(tr("A little more pulling than pressing keeps the shoulders healthy.")) }
        if pulls, r.contains(.weekPullBehind) { behind.append(day.pushUpsThisWeek
            ? tr("This week had a lot more pushing than pulling, push-ups included, so pulling comes first until it catches up: a strong upper back keeps the shoulders healthy.")
            : tr("This week had a lot more pushing than pulling, so pulling comes first until it catches up: a strong upper back keeps the shoulders healthy.")) }
        if r.contains(.hardLegCardio), let cardio = day.legCardio {
            behind.append(tr("Your \(cardio.noun) \(cardio.daysAgo == 0 ? "today" : cardio.daysAgo == 1 ? "yesterday" : tr("\(cardio.daysAgo) days ago")) was hard on the legs. Legs stay a little weaker for a day or two after that, so no heavy or jumping leg work yet."))
        }
        if r.contains(.optionalPaused) { behind.append(tr("Extra fitness sessions on free days are paused for now, so today stays free. Your planned gym days don't change, and nothing is added later to make up for it.")) }
        if strength, r.contains(.deloadWeek) { behind.append(tr("This is the lighter week of your cycle: one set fewer on the main work and a little less weight. It lets the last weeks' training settle in, and next week builds again.")) }
        if r.contains(.hardPracticeYesterday) { behind.append(tr("You said yesterday's \(day.practiceWord) was hard, so today has fewer leg sets and no extra jumping. Say your legs feel fresh in the morning check-in and the full session comes back.")) }
        if r.contains(.dryLandToday) { behind.append(tr("Today's \(day.practiceKindNoun ?? "dry land") already trains strength and fitness, so after it there's only easy movement — the next session on its own day builds on it.")) }
        if strength, r.contains(.weekSetsFull) { behind.append(tr("You've already done a lot of hard sets this week. The main lifts stay and the extras are shorter: past a point, more sets add tiredness, not strength.")) }
        if easing.count > 1 { behind.append(contentsOf: easing.dropFirst()) }
        if strength, r.contains(.firstSessionsBack) { behind.append(tr("Your first strength sessions back are a bit lighter: muscles get sorest after the first one, and they adapt fast — by the third session you're back to full.")) }
        if strength, r.contains(.taper) { behind.append(tr("A tournament or meet is coming: half the sets at the same weights, so you arrive strong and fresh.")) }
        if r.contains(.jumpsYesterday) { behind.append(tr("You jumped yesterday. Today's fast work is throws, because legs need about 48 hours between jump sessions.")) }
        if r.contains(.landingsCapped) { behind.append(tr("Jumps are capped at what you're ready to land in one session; more come as your training age grows.")) }
        if !behind.isEmpty { add("What's behind it?", behind.joined(separator: " ")) }
        // 10. How does it progress?
        add("How does this build on last time?", progression(decision, day))
        if let conditioning {
            add("Conditioning", "\(AppLanguage.t(conditioning.type.title)): \(AppLanguage.t(conditioning.summary)).")
        }
        return PlanExplanation(summary: summary, parts: parts)
    }

    /// Each area easing back in after pain (`PainReturn`), most recent first — one calm line each.
    public static func painReturnLines(_ r: Set<PlanReason>, day: TrainingDay) -> [String] {
        guard r.contains(.painReturn) else { return [] }
        return day.easing.sorted { $0.value != $1.value ? $0.value < $1.value : $0.key.rawValue < $1.key.rawValue }
            .compactMap { PainReturn.line(area: $0.key, day: $0.value) }
    }

    /// What the athlete told ATHLE, as it changed today — one calm sentence each.
    /// `needed`: the minutes the built session takes, when it is built.
    public static func contextLines(_ r: Set<PlanReason>, day: TrainingDay, decision: SessionDecision, needed: Int = 0) -> [String] {
        var lines: [String] = []
        let named = day.context.fatigueRegions.filter { $0.gymRegions.contains(.lower) || $0 == .wholeBody }
        let regions = named.isEmpty ? tr("your legs") : list(named.map(\.phrase))
        let are = named.count == 1 && [.wholeBody, .core, .back, .chest, .upperBody].contains(named[0]) ? "is" : "are"
        let sprint = r.contains(.recentHighSprintExposure)
        if r.contains(.highLowerBodyFatigue) {
            lines.append(sprint
                ? tr("Practice gave you a lot of sprinting, and you said \(regions) \(are) still very tired. Today stays away from hard leg work, jumps and sprints.")
                : tr("You said \(regions) \(are) still very tired, so today stays away from hard leg work, jumps and sprints."))
        } else if r.contains(.lowerBodyFatigue) {
            lines.append(sprint
                ? tr("Practice gave you a lot of sprinting, and \(regions) \(are) still a bit tired, so leg work is lighter and there's no sprinting.")
                : tr("You said \(regions) \(are) a bit tired, so leg work is lighter today."))
        } else if sprint {
            lines.append(tr("Practice already gave you a lot of sprinting, so there's no sprinting or hard conditioning here."))
        }
        if r.contains(.highUpperBodyFatigue) { lines.append(tr("You said your upper body is tired, so no heavy pressing or pulling today.")) }
        if r.contains(.practiceCoveredConditioning), !sprint {
            // Told ("practice was all running") = confirmed; from the practice kind alone = expected.
            lines.append(day.context.conditioningCovered ? tr("Practice already covered the conditioning, so none is added.")
                : tr("Practice usually covers the conditioning, so none is added."))
        }
        if r.contains(.availableTimeToday) {
            let said = day.context.minutes ?? decision.durationTarget
            lines.append(needed > said
                ? tr("You said you have \(said) minutes. The shortest useful version takes about \(needed), warm-up included.")
                : tr("You said you have \(said) minutes, so the session is built for that time: the most important work first, the rest left out."))
        }
        if r.contains(.limitedEquipment) { lines.append(tr("You told ATHLE what equipment you have these days, so every exercise uses only that.")) }
        return lines
    }

    /// "Power, single-leg strength and trunk control — mostly glutes, quads and hamstrings."
    static func builds(_ items: [GeneratedPlannedItem], catalogue: Catalogue) -> String? {
        let qualities = SessionTrains.builds(items, catalogue: catalogue)
        guard !qualities.isEmpty else { return nil }
        let text = list(qualities)
        var answer = text.prefix(1).uppercased() + String(text.dropFirst())
        let groups = SessionTrains.sets(items.filter { ![.prep, .cooldown].contains($0.block) }, catalogue: catalogue)
            .sorted { $0.value != $1.value ? $0.value > $1.value : $0.key.order < $1.key.order }
            .prefix(3).map(\.key.name)
        if !groups.isEmpty { answer += tr(" — most of the work for your \(list(Array(groups)))") }
        return answer + "."
    }

    static func effort(_ d: SessionDecision, _ day: TrainingDay, _ r: Set<PlanReason>) -> String {
        var text: String
        switch d.stage ?? day.stage {
        case .foundation:
            text = tr("You're building the base: perfect form, 3–4 reps left in every set, and many different movements. Athletes who reach the top usually learned to move in lots of ways first.")
        case .development:
            text = tr("Stop each set with 2–3 good reps left. Strength comes first; power is built on top of it.")
        case .performance:
            text = tr("You have the training age for more specific power and speed work. Fast work at full intent with full rest; strength sets stop 1–2 reps short — never to failure, and no max testing.")
        }
        if r.contains(.belowNormalReadiness) || r.contains(.lighterDay) || r.contains(.returnAfterIllness) {
            text += tr(" Today one notch easier: leave an extra rep or two in the tank.")
        }
        return text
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

    static func sessionTypeReason(_ d: SessionDecision, _ r: Set<PlanReason>) -> String {
        switch d.sessionType {
        case .afterPractice: return tr("After practice your legs and lungs have worked. Upper-body strength, trunk and small injury-prevention work are what's missing.")
        case .gymDevelopment: return tr("A day without practice or a game coming up: the time to build strength and power.")
        case .primer: return tr("The day before competition: short, fast and light, so you feel sharp — not tired.")
        case .conditioning: return r.contains(.sportProvidesConditioning) ? tr("Practice gives some conditioning, but not the kind your sport needs most.") : tr("Your sport's practice doesn't build the fitness you need, so it's programmed here.")
        case .recovery: return tr("Hard days only work if easy days are really easy.")
        case .mobility:
            // The planned session couldn't be trained: that is the reason, before anything about mobility.
            if r.contains(.nothingToTrain) { return tr("What this session would train either loads what hurts or needs kit you don't have today, so this is easy movement instead.") }
            if r.contains(.noSafeConditioning) { return tr("Every conditioning option today would load what hurts or needs kit you don't have, so this is easy movement instead. Conditioning comes back when it fits again.") }
            switch d.mobilityPurpose ?? .targeted {
            case .preTraining: return tr("This comes before your main session today, so it only gets you ready.")
            case .targeted: return tr("Range of motion only: nothing here is meant to tire you.")
            case .recovery: return tr("Hard days only work if easy days are really easy.")
            case .eveningDownshift: return tr("It's late in the day, so this is slow, easy movement, not training.")
            }
        case .travel: return tr("No gym on the road, so bodyweight strength keeps the habit.")
        case .rest: return tr("Rest is when the body adapts to the training.")
        }
    }

    static func durationReason(_ d: SessionDecision, _ day: TrainingDay, _ r: Set<PlanReason>, needed: Int? = nil) -> String {
        guard d.durationTarget > 0 else { return tr("No session today.") }
        // The time told can't hold even the shortest useful version: never "that's the time you said you have".
        if r.contains(.availableTimeToday), let needed, let said = day.context.minutes, needed > said {
            return tr("About \(needed) minutes: the shortest useful version, warm-up included. You said you have \(said).")
        }
        // The built workout is a good deal shorter than the day allows: its own minutes, never the allowance as if it were the workout.
        if let needed, needed * 5 < d.durationTarget * 4 {
            return tr("About \(needed) minutes. Up to \(d.durationTarget) would fit today; the exercises picked and their rest need less.")
        }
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
        if m[3] > 0 { parts.append(tr("\(m[3]) min of conditioning")) }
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

    static func progression(_ d: SessionDecision, _ day: TrainingDay) -> String? {
        guard [.gymDevelopment, .afterPractice].contains(d.sessionType) else { return nil }
        var parts: [String] = []
        if let lower = d.lowerPattern, d.legBudget >= 2 {
            parts.append(day.recent.lastLowerPattern == nil ? tr("The first \(movement(lower)) session of the week.")
                : tr("Last time the main leg exercise was a \(movement(day.recent.lastLowerPattern!)); today it's a \(movement(lower)), so both get trained each week."))
        }
        if let upper = d.upperPattern {
            parts.append(tr("The main upper-body pattern is \(movement(upper))\(day.recent.lastUpperPattern.map { $0 != upper ? tr(" (last time: \(movement($0)))") : "" } ?? "")."))
        }
        parts.append(tr("When every set feels smooth, add a little weight or a couple of reps next time."))
        return parts.joined(separator: " ")
    }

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
            (.noSafeConditioning, tr("Easy movement instead of conditioning")),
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
            (.optionalPaused, tr("Extra sessions paused")),
            (.deloadWeek, tr("Lighter week")),
            (.noMeaningfulFocus, tr("Nothing left to build today")),
            (.jumpsYesterday, tr("Jumped yesterday")),
            (.practiceCoveredConditioning, tr("Practice covered conditioning")),
            (.manyDaysInARow, tr("Many days in a row")),
            (.supplementalNotNeeded, tr("Practice is today's training")),
            (.askedAfterPractice, tr("You asked for it")),
            (.legsShortBeforeGame, tr("Short legs, two days out")),
            (.availableTimeToday, tr("The time you have")),
            (.limitedTime, tr("The time you have")),
            (.limitedEquipment, tr("The kit you have")),
            (.examOrLongDay, tr("A long school day")),
            (.twinShortSleep, tr("Short nights for you")),
            (.firstSessionsBack, tr("First sessions back")),
            (.weekSetsFull, tr("A big week of sets")),
            (.weekPullBehind, tr("Pulling catches up")),
            (.choseGym, tr("You chose gym")),
            (.choseLight, tr("You chose light")),
            (.lightTeamPractice, tr("Light practice")),
            (.dryLandToday, tr("Strength and fitness at practice")),
            (.practiceToday, tr("Practice today")),
            (.strengthAfterPractice, tr("This week's strength session")),
            (.weeklyHeavyLegs, tr("A week without heavy legs")),
            (.conditioningGap, tr("Your sport needs more engine")),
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
