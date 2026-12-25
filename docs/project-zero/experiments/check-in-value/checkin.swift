// Which morning answers can change today's workout? Every made-up day is planned with the athlete's usual answers, then
// again with ONE answer moved over its whole scale. Same seed, same everything else: a difference can only come from
// that answer. The way from answer to workout is the app's: CheckInStore.submit -> DailyLoop.today -> TodayEngine
// .trainingDay -> todaysPick -> SessionPlanner -> SessionBuilder. The rules are the app's own files; only this glue is copied.
// Compiled after the lab's own runner (devportal/engine/.../main.swift up to "MARK: - Meta"); see README.md.

struct Morning: Hashable { // what the check-in saves; the defaults are the usual
    var hours: Double? = 8.5, quality = 4, energy = 4, soreness = 2, stress = 2
}
struct Context {
    var name: String, history: String                       // history: none | steady | swinging
    var lastNight: Double? = nil, average: Double? = nil     // measured by a watch
    var shortNightBefore = false, flatMornings = false       // what the twin already knows
}
struct Answered { // one planned morning
    var morning: Morning? = Morning()
    var pain: PainReport? = nil, openPain = false, painGone = false
    var illness: IllnessAnswer = .no
    var said: DayAnswer? = nil
    var legs: ContextQuestion.Answer? = nil
}
struct Case { var id: String, sport: SportInfo, scenario: Scenario, kind: String, since: [GymRegion: Int], hardYesterday = false }
struct Workout: Equatable {
    var type: String, slugs: [String], doses: [String], minutes: Int, sets: Int, words: String
    static let none = Workout(type: "none", slugs: [], doses: [], minutes: 0, sets: 0, words: "")
    func sameTraining(_ o: Workout) -> Bool { type == o.type && slugs == o.slugs && doses == o.doses && minutes == o.minutes }
}

let cal = Calendar.current
func ago(_ n: Int) -> Date { cal.date(byAdding: .day, value: -n, to: cal.startOfDay(for: fixedDate))! }

/// CheckInStore.submit: the answers against the athlete's own last four weeks.
var bands: [String: ReadinessBand?] = [:], twins: [String: Set<TwinSteer>] = [:], plainDays: [String: TrainingDay] = [:] // worked out once each
func band(_ m: Morning, _ history: String) -> ReadinessBand? {
    let key = "\(history)|\(m.quality)|\(m.energy)|\(m.soreness)|\(m.stress)"
    if let hit = bands[key] { return hit }
    let q = [4, 3, 4, 5], e = [4, 3, 5, 4], s = [2, 1, 2, 3], t = [2, 1, 2, 4]
    let past: [CheckInAnswers] = history == "none" ? [] : (1...27).map { i in
        history == "steady" ? CheckInAnswers(date: ago(i), sleepQuality: 4, soreness: 2, energy: 4, stress: 2)
            : CheckInAnswers(date: ago(i), sleepQuality: q[i % 4], soreness: s[(i / 2) % 4], energy: e[(i / 3) % 4], stress: t[(i / 5) % 4])
    }
    let found = ReadinessEngine.score(today: CheckInAnswers(date: ago(0), sleepQuality: m.quality, soreness: m.soreness, energy: m.energy, stress: m.stress),
                                 history: past, now: fixedDate)?.band
    bands[key] = .some(found)
    return found
}

/// TodayEngine.twinDecisions, for the two steers a check-in answer can move the same morning.
func steers(_ m: Morning?, _ c: Context) -> Set<TwinSteer> {
    let key = "\(c.name)|\(m?.hours ?? 0)|\(m?.energy ?? 0)"
    if let hit = twins[key] { return hit }
    var nights = (c.shortNightBefore || c.lastNight != nil) ? (1...28).map { (date: ago($0), hours: $0 == 1 && c.shortNightBefore ? 6.5 : 8.5) } : []
    // TwinInputBuilder.sleep: a watch's hours count unless the athlete says something clearly different.
    let told = m?.hours
    let last = c.lastNight.map { measured in told.map { abs($0 - measured) <= 0.75 ? measured : $0 } ?? measured } ?? told
    if let last { nights.append((date: ago(0), hours: last)) }
    var flat = false
    if c.flatMornings {
        var energies = (5...14).map { (date: ago($0), value: 4) } + [(ago(4), 4), (ago(3), 3), (ago(2), 4), (ago(1), 3)].map { (date: $0.0, value: $0.1) }
        if let m { energies.append((date: ago(0), value: m.energy)) }
        flat = HeartSignals.flat(HeartMorning(usual: 52, lastTwo: [58, 58], raised: true, variabilityLow: true), energies: energies, now: fixedDate)
    }
    let found = TwinAgent.steers(TwinAgent.decide(.init(insights: [], nights: nights, bodyFlat: flat, now: fixedDate)))
    twins[key] = found
    return found
}

func engineDay(_ k: Case, _ c: Context, _ a: Answered) -> (day: TrainingDay, history: GymHistory, key: String) {
    var day = plainDays[k.id] ?? trainingDay(k.scenario)
    plainDays[k.id] = day
    let sleep = c.lastNight.map { MeasuredSleep(lastNight: $0, average: c.average) }
    let answers = a.morning.map { MorningAnswers(sleepQuality: $0.quality, sleepHours: $0.hours, energy: $0.energy, soreness: $0.soreness, stress: $0.stress) }
    let open = a.openPain && !a.painGone ? PainReport(day: "", areas: [.knee], level: .little) : nil
    let level = ReadinessRule.readiness(answers: answers, personalBand: a.morning.flatMap { band($0, c.history) }, pain: a.pain, yesterday: nil,
                                        painFollowUp: open, measuredSleep: sleep)?.level
    day.readiness = ReadinessLevel(level)
    if a.illness == .unsure { day.readiness = min(day.readiness, .belowNormal) }
    day.soreLegs = (a.morning?.soreness ?? 0) >= 5
    if let legs = a.legs {
        let tired = legs.level(after: 2)
        day.context.fatigue[.lower] = tired
        day.context.legsFresh = tired == 0
        if tired >= 2 { day.soreLegs = true }
    }
    day.painAreas = Set((a.pain?.areas ?? []) + (open?.areas ?? []))
    if a.painGone { day.painReturn = [.knee: 1] }
    day.twin = steers(a.morning, c)
    if k.hardYesterday {
        day.recent = RecentLoad(days: day.recent.days.filter { $0.daysAgo != 1 } + [DayLoad(daysAgo: 1, practice: .hard, practiceReported: true)])
    }
    let said = a.said.flatMap { $0.isAuto ? nil : $0 }
    if let said {
        day.said = said.engineChoices
        day.gameToday = said.choices.contains(.game)
        day.practice = said.choices.contains(.practice) ? (said.practice ?? .normal) : nil
    }
    day.strengthAfterPractice = day.plannedGymDay && day.practice != nil
    let words = SportLanguage.of(k.scenario.sport, format: nil)
    day.event = words.event; day.events = words.events; day.eventPast = words.past; day.practiceWord = words.practice
    let history = GymHistory(daysSince: k.since, measuredSleepHours: c.lastNight, measuredSleepAverage: c.average)
    let key = "\(k.id)|\(k.hardYesterday)|\(day.readiness)|\(day.soreLegs)|\(day.painAreas.map(\.rawValue).sorted())|\(day.painReturn.count)|\(day.twin.map(\.rawValue).sorted())|"
        + "\(day.said.map(\.rawValue).sorted())|\(day.gameToday)|\(String(describing: day.practice))|\(day.context.lowerFatigue)|\(day.context.legsFresh)|\(String(describing: c.lastNight))|\(String(describing: c.average))"
        + "|\(a.illness)|\(a.pain?.level.rawValue ?? "")"
    return (day, history, key)
}

/// TodayEngine.todaysPick.
func build(_ k: Case, _ a: Answered, _ plain: TrainingDay, _ history: GymHistory) -> Workout {
    var day = plain
    let practice = day.practice != nil
    if day.gameToday || day.said.contains(.rest) { return .none }
    var facts = PlanningContext()
    facts.headPainToday = a.pain?.involvesHead == true
    facts.painToday = a.pain?.involvesHead == true ? nil : a.pain
    facts.painFollowUp = a.openPain && !a.painGone ? PainReport(day: "", areas: [.knee], level: .little) : nil
    facts.illness = a.illness
    facts.experience = day.experience
    facts.checkedInToday = a.morning != nil
    facts.practiceToday = practice
    facts.competitionTomorrow = day.daysToNextGame == 1
    facts.daysTrainedInARow = day.daysTrainedInARow
    guard PlanningRules.evaluate(facts).decision.allowsAddedTraining else { return .none }
    let advice = GymAdvisor.advise(day: day, history: history)
    var gym = GymRequest(focus: advice.focus, length: advice.length, anchorSeed: "check-in|1", note: advice.reason)
    gym.noMeaningfulFocus = advice.noMeaningfulFocus
    day.gym = gym
    var ask: SessionType?
    if day.said.contains(.light), !day.said.contains(.gym) { ask = .mobility }
    else if practice, day.plannedGymDay || day.said.contains(.gym) { ask = .afterPractice }
    let decision = SessionPlanner.decide(day, requested: ask)
    guard decision.sessionType != .rest else { return .none }
    let kit = AthleteKit(catalogue: catalogue, sport: k.sport, positionSlug: k.scenario.position, equipment: equipmentPresets["fullGym"]!, seed: "check-in|1")
    let session = SessionBuilder.build(decision, day: day, kit: kit)
    guard !session.items.isEmpty else { return .none }
    let items = session.items.sorted { $0.order < $1.order }
    return Workout(type: decision.sessionType.rawValue, slugs: items.map(\.itemSlug), doses: items.map { doseText($0.dose) + " rest \($0.restSec) \($0.effort ?? "")" },
                   minutes: session.estimatedMinutes, sets: items.reduce(0) { $0 + $1.dose.sets },
                   words: (session.explanation?.parts ?? []).map { String(describing: $0) }.joined(separator: " / ") + "|" + decision.reasons.map(\.rawValue).sorted().joined(separator: ","))
}
var made: [String: Workout] = [:]
func workout(_ k: Case, _ c: Context, _ a: Answered) -> Workout {
    let (day, history, key) = engineDay(k, c, a)
    if let hit = made[key] { return hit }
    let w = build(k, a, day, history)
    made[key] = w
    return w
}
func change(_ before: Workout, _ after: Workout) -> String {
    if before.sameTraining(after) { return before.words == after.words ? "same" : "words" }
    if after.type == "none" { return "gone" }
    if before.type == "none" { return "appears" }
    if before.type != after.type { return "kind" }
    if after.sets < before.sets { return "fewer sets" }
    if after.minutes < before.minutes { return "shorter" }
    if after.sets > before.sets || after.minutes > before.minutes { return "more" }
    return before.slugs == after.slugs ? "doses" : "exercises"
}

// MARK: the made-up days
let shard = Int(CommandLine.arguments.dropFirst().first ?? "0")!, shards = Int(CommandLine.arguments.dropFirst(2).first ?? "1")!
let sports = catalogue.sportsBySlug.values.filter { $0.featured == true }.sorted { $0.slug < $1.slug }
let sinces: [[GymRegion: Int]] = [[.lower: 3, .upper: 2, .core: 2], [.lower: 2, .upper: 4, .core: 3], [.lower: 8, .upper: 3, .core: 3]]
let athletes = [(14, "beginner"), (16, "intermediate"), (18, "experienced")]
var cases: [Case] = []
for (i, sport) in sports.enumerated() {
    var j = 0
    for phase in ["IN_SEASON", "PRE_SEASON", "OFF_SEASON"] {
        for kind in ["gym day", "practice and gym", "practice only", "free day"] + (phase == "IN_SEASON" ? ["day before a game", "day after a game", "game day"] : []) {
            let (age, experience) = athletes[(i + j) % 3], since = sinces[(i + j / 3) % 3]
            var recent = (phase == "OFF_SEASON" ? [4] : [2, 4, 6]).map { RecentDay(daysAgo: $0, practice: "normal") }
            if kind == "day after a game" { recent.append(RecentDay(daysAgo: 1, game: true)) }
            if since[.lower]! <= 7 { recent.append(RecentDay(daysAgo: since[.lower]!, heavyLower: true, lowerPattern: "squat", sessionType: SessionType.gymDevelopment.rawValue)) }
            recent.append(RecentDay(daysAgo: since[.upper]!, upperPattern: "push", sessionType: SessionType.gymDevelopment.rawValue))
            // One entry a day, as the app keeps them.
            let merged = Dictionary(grouping: recent, by: \.daysAgo).values.map { same -> RecentDay in
                var one = same[0]
                for r in same.dropFirst() { one.lowerPattern = r.lowerPattern ?? one.lowerPattern; one.upperPattern = r.upperPattern ?? one.upperPattern
                    one.heavyLower = r.heavyLower ?? one.heavyLower; one.sessionType = r.sessionType ?? one.sessionType; one.game = r.game ?? one.game }
                return one
            }.sorted { $0.daysAgo < $1.daysAgo }
            var s = Scenario(sport: sport.slug, age: age, experience: experience, phase: phase, recent: merged)
            s.position = sport.positions.isEmpty ? nil : sport.positions[j % sport.positions.count].slug
            s.practice = kind.hasPrefix("practice") ? "normal" : nil
            s.plannedGymDay = kind != "practice only" && kind != "free day" && kind != "game day"
            s.gameToday = kind == "game day"
            s.daysTrainedInARow = 1
            if phase == "IN_SEASON" {
                s.daysToNextGame = kind == "day before a game" ? 1 : kind == "day after a game" ? 6 : kind == "game day" ? 7 : 4
                s.daysSinceLastGame = kind == "day after a game" ? 1 : kind == "day before a game" ? 6 : kind == "game day" ? 7 : 3
            }
            if i % shards == shard { cases.append(Case(id: "\(sport.slug)/\(phase)/\(kind)", sport: sport, scenario: s, kind: kind, since: since)) }
            j += 1
        }
    }
}

// MARK: the answers
let sliders: [(String, [(String, (inout Morning) -> Void)])] = [
    ("Sleep hours", [("Under 6 h", { $0.hours = 5.5 }), ("6-7 h", { $0.hours = 6.5 }), ("7-8 h", { $0.hours = 7.5 }), ("8-9 h (usual)", { $0.hours = 8.5 }), ("9 h +", { $0.hours = 9.5 }), ("Not sure", { $0.hours = nil })]),
    ("Sleep quality", [("Poor", { $0.quality = 1 }), ("Okay", { $0.quality = 3 }), ("Good (usual)", { $0.quality = 4 }), ("Great", { $0.quality = 5 })]),
    ("Energy", [("Low", { $0.energy = 1 }), ("Okay", { $0.energy = 3 }), ("Good (usual)", { $0.energy = 4 }), ("Great", { $0.energy = 5 })]),
    ("Soreness", [("None", { $0.soreness = 1 }), ("Mild (usual)", { $0.soreness = 2 }), ("Moderate", { $0.soreness = 3 }), ("High", { $0.soreness = 5 })]),
    ("Mood", [("Calm", { $0.stress = 1 }), ("Okay (usual)", { $0.stress = 2 }), ("Stressed", { $0.stress = 4 }), ("Very stressed", { $0.stress = 5 })]),
]
func painful(_ area: PainArea, _ level: PainLevel) -> Answered { Answered(pain: PainReport(day: "", areas: [area], level: level)) }
func says(_ c: Set<DayChoice>, _ p: PracticeIntensity? = nil) -> Answered { Answered(said: DayAnswer(choices: c, practice: p)) }
var others: [(String, String, Answered)] = [("Illness", "Not sure", Answered(illness: .unsure)), ("Illness", "Yes", Answered(illness: .yes))]
others += PainArea.allCases.map { ("Pain, a little", $0.title, painful($0, .little)) }
others += [PainArea.shoulder, .back, .knee, .ankle].map { ("Pain, quite a bit", $0.title, painful($0, .some)) }
others += [PainArea.shoulder, .back, .knee, .ankle].map { ("Pain, a lot", $0.title, painful($0, .lot)) }
others += [("Today's plan", "Practice, easy", says([.practice], .light)), ("Today's plan", "Practice, normal", says([.practice], .normal)), ("Today's plan", "Practice, hard", says([.practice], .hard)),
           ("Today's plan", "Practice and gym", says([.practice, .gym], .normal)), ("Today's plan", "Gym", says([.gym])), ("Today's plan", "Game", says([.game])),
           ("Today's plan", "Something light", says([.light])), ("Today's plan", "Rest day", says([.rest]))]

let contexts = [
    Context(name: "usual known", history: "steady"),
    Context(name: "first week", history: "none"),
    Context(name: "answers that swing", history: "swinging"),
    Context(name: "one short night before", history: "steady", shortNightBefore: true),
    Context(name: "two body signs, two flat mornings", history: "steady", flatMornings: true),
    Context(name: "watch: 8 h", history: "steady", lastNight: 8, average: 8),
    Context(name: "watch: 6.5 h", history: "steady", lastNight: 6.5, average: 7.5),
    Context(name: "watch: 5.5 h", history: "steady", lastNight: 5.5, average: 7.5),
    Context(name: "watch: 4.5 h", history: "steady", lastNight: 4.5, average: 7.2),
    Context(name: "watch: 7 h after short nights", history: "steady", lastNight: 7, average: 6.2),
]
func out(_ k: Case, _ c: String, _ q: String, _ o: String, _ before: Workout, _ after: Workout, _ tired: Workout? = nil) {
    print([k.id, k.kind, c, q, o, change(before, after), "\(before.sets - after.sets)", "\(before.minutes - after.minutes)", tired.map { after.sameTraining($0) ? "1" : "0" } ?? "", after.type].joined(separator: "\t"))
}
for k in cases {
    for c in contexts {
        let base = workout(k, c, Answered())
        var low = Morning(); low.energy = 1
        let tired = workout(k, c, Answered(morning: low))
        for (q, options) in sliders { for (o, set) in options {
            var m = Morning(); set(&m)
            out(k, c.name, q, o, base, workout(k, c, Answered(morning: m)), tired)
        } }
        // Pain areas and the day's plan don't depend on the watch or the history: all of them once, one of each elsewhere.
        for (q, o, a) in others where c.name == "usual known" || q == "Illness" || o == "Knee" || o == "Head" { out(k, c.name, q, o, base, workout(k, c, a), tired) }
        out(k, c.name, "No check-in", "nothing known this morning", base, workout(k, c, Answered(morning: nil)))
    }
    // Follow-ups that are only asked when due.
    let c = contexts[0]
    let still = workout(k, c, Answered(openPain: true))
    out(k, c.name, "Open pain (knee)", "Gone", still, workout(k, c, Answered(openPain: true, painGone: true)))
    var hard = k; hard.hardYesterday = true
    let fresh = workout(hard, c, Answered(legs: .backToNormal))
    for (o, answer) in [("A little tired", ContextQuestion.Answer.aLittleTired), ("Very tired", .veryTired), ("Sore and heavy", .worse)] {
        var m = Morning(); m.soreness = AthleteContext.soreness(for: answer)
        out(k, c.name, "Legs after a hard practice", o, fresh, workout(hard, c, Answered(morning: m, legs: answer)))
    }
    out(k, c.name, "Legs after a hard practice", "not asked", fresh, workout(hard, c, Answered()))
    // Two answers at once.
    for i in 0..<sliders.count { for j in (i + 1)..<sliders.count {
        for (o1, s1) in sliders[i].1 where !o1.contains("usual") { for (o2, s2) in sliders[j].1 where !o2.contains("usual") {
            var one = Morning(), two = Morning(), both = Morning(); s1(&one); s2(&two); s1(&both); s2(&both)
            let base = workout(k, c, Answered()), a = workout(k, c, Answered(morning: one)), b = workout(k, c, Answered(morning: two)), ab = workout(k, c, Answered(morning: both))
            print([k.id, k.kind, "pair", sliders[i].0 + " + " + sliders[j].0, o1 + " + " + o2, change(base, ab), a.sameTraining(base) && b.sameTraining(base) ? "alone:no" : "alone:yes", a.sameTraining(ab) || b.sameTraining(ab) ? "more:no" : "more:yes", ""].joined(separator: "\t"))
        } }
    } }
    // Checks: planned again from scratch, and with a fault planted.
    let (day, history, _) = engineDay(k, c, Answered())
    let first = workout(k, c, Answered()), again = build(k, Answered(), day, history)
    out(k, "check", "planned twice", "-", first, again)
    if !first.slugs.isEmpty {
        var rep = first; rep.doses[rep.doses.count / 2] += "+1"; out(k, "check", "planted: one dose", "-", first, rep)
        var swap = first; swap.slugs[swap.slugs.count / 2] = "other"; out(k, "check", "planted: one exercise", "-", first, swap)
        var fault = day; fault.examOrLongDay = true; out(k, "check", "planted: an exam day slipped in", "-", first, build(k, Answered(), fault, history))
    }
}
FileHandle.standardError.write("shard \(shard): \(cases.count) days, \(made.count) plans built\n".data(using: .utf8)!)
