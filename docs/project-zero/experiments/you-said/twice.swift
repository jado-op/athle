// "You said → we changed", tested on the real engine: every made-up day is planned twice, once without and once with one
// answer of the athlete. Same seed, same everything else, so a difference can only come from that answer.
// Compiled after the lab's own runner (devportal/engine/.../main.swift up to "MARK: - Meta"); see README.md.

struct Planned {
    var type: String, minutes: Int, sets: Int, slugs: [String], doses: [String], conditioning: Int
    var reasons: Set<String>
    var words: String
}

func planned(_ s: Scenario, _ change: (inout TrainingDay) -> Void) -> Planned {
    var day = trainingDay(s)
    change(&day)
    let sport = catalogue.sportsBySlug[s.sport] ?? allSportsBySlug[s.sport]
    let advice = GymAdvisor.advise(day: day, history: GymHistory(daysSince: [.lower: 3, .upper: 3, .core: 3]))
    day.gym = GymRequest(focus: advice.focus, length: advice.length, anchorSeed: "you-said|1", note: advice.reason)
    let decision = SessionPlanner.decide(day)
    let kit = AthleteKit(catalogue: catalogue, sport: sport, positionSlug: nil, formatSlug: nil,
                         equipment: day.context.equipment ?? equipmentPresets[s.equipment ?? "fullGym"]!,
                         trainsUnderCoach: false, contactsLeft: 100, seed: "you-said|1")
    let session = decision.sessionType == .rest ? nil : SessionBuilder.build(decision, day: day, kit: kit)
    let items = (session?.items ?? []).sorted { $0.order < $1.order }
    return Planned(type: decision.sessionType.rawValue, minutes: session?.estimatedMinutes ?? 0, sets: items.reduce(0) { $0 + $1.dose.sets },
                   slugs: items.map(\.itemSlug), doses: items.map { doseText($0.dose) },
                   conditioning: decision.conditioningMinutes, reasons: Set(decision.reasons.map(\.rawValue)),
                   words: (session?.explanation?.parts ?? []).map { String(describing: $0) }.joined(separator: "\n"))
}

let answers: [(String, [String], (inout TrainingDay) -> Void)] = [
    ("My legs are sore", ["SORE_LEGS"], { $0.soreLegs = true }),
    ("I feel lower than usual", ["BELOW_NORMAL_READINESS"], { $0.readiness = .belowNormal }),
    ("I feel really low", ["LOW_READINESS"], { $0.readiness = .low }),
    ("Short nights (twin)", ["TWIN_SHORT_SLEEP"], { $0.twin.insert(.shortSleepRun) }),
    ("I have 20 minutes", ["AVAILABLE_TIME_TODAY", "LIMITED_TIME"], { $0.context.minutes = 20; $0.availableMinutes = 20 }),
    ("No gym today", ["LIMITED_EQUIPMENT"], { $0.context.equipment = ["wall"] }),
    ("Game tomorrow", ["GAME_TOMORROW"], { $0.daysToNextGame = 1 }),
    ("Game in two days", ["GAME_WITHIN_48H", "LEGS_SHORT_TWO_DAYS_OUT"], { $0.daysToNextGame = 2 }),
    ("Exam week", ["EXAM_OR_LONG_SCHOOL_DAY"], { $0.examOrLongDay = true }),
    ("My knee hurts a little", ["PAIN_REPORTED"], { $0.painAreas = [.knee] }),
    ("My shoulder hurts a little", ["PAIN_REPORTED"], { $0.painAreas = [.shoulder] }),
    ("Last night: body very tired", ["REFLECTION_VERY_HARD"], { $0.reflection = ReflectionSignal(dayFelt: 5, bodyFelt: 5) }),
    ("Legs very tired (told)", ["HIGH_LOWER_BODY_FATIGUE"], { $0.context.fatigue[.lower] = 3 }),
    ("Practice today", ["PRACTICE_TODAY", "HARD_TEAM_PRACTICE", "LIGHT_TEAM_PRACTICE"], { $0.practice = .normal }),
]

var bases: [Scenario] = []
for sport in catalogue.sportsBySlug.values.filter({ $0.featured == true }).map(\.slug).sorted() {
    for phase in ["IN_SEASON", "PRE_SEASON", "OFF_SEASON"] {
        for (age, experience) in [(14, "beginner"), (17, "intermediate")] {
            bases.append(Scenario(sport: sport, age: age, experience: experience, phase: phase, daysToNextGame: phase == "IN_SEASON" ? 5 : nil, equipment: "fullGym"))
        }
    }
}
/// What may be said: only what the two plans show. Nothing different, nothing claimed.
func sentence(_ before: Planned, _ after: Planned) -> String {
    if before.type == after.type, before.slugs == after.slugs, before.doses == after.doses { return "Your plan already fits. Nothing changed." }
    if after.minutes == 0 { return "No workout today instead of \(before.minutes) min." }
    var parts: [String] = []
    if before.minutes != after.minutes { parts.append("\(after.minutes) min instead of \(before.minutes)") }
    if before.sets != after.sets { parts.append("\(after.sets) sets instead of \(before.sets)") }
    let new = after.slugs.filter { !before.slugs.contains($0) }.count
    parts.append(new == 0 ? "no new exercises" : "\(new) other exercise\(new == 1 ? "" : "s")")
    return "We changed it: " + parts.joined(separator: ", ") + "."
}

let plain = bases.map { planned($0) { _ in } }
let stable = zip(plain, bases.map { planned($0) { _ in } }).filter { $0.slugs == $1.slugs && $0.doses == $1.doses && $0.type == $1.type }.count
print("\(bases.count) made-up days, \(answers.count) answers. Planned twice without an answer, \(stable) of \(bases.count) days come out the same.\n")
print("| The athlete says | Reason given | Session is different | Exactly the same | Shorter | Fewer sets | Different, but neither shorter nor fewer sets | Different, no reason given | Different with the same minutes |")
print("|---|---|---|---|---|---|---|---|---|")
var examples: [String] = []
var total = [0, 0, 0, 0, 0]
for (name, codes, change) in answers {
    var given = 0, different = 0, same = 0, shorter = 0, fewer = 0, neither = 0, silent = 0, sameMinutes = 0
    for (base, before) in zip(bases, plain) {
        let after = planned(base, change)
        let changed = before.type != after.type || before.slugs != after.slugs || before.doses != after.doses
        let said = !after.reasons.subtracting(before.reasons).intersection(codes).isEmpty
        if said { given += 1 }
        if changed { different += 1 }
        if said, !changed { same += 1 }
        if after.minutes < before.minutes { shorter += 1 }
        if after.sets < before.sets { fewer += 1 }
        if changed, after.minutes >= before.minutes, after.sets >= before.sets { neither += 1 }
        if changed, !said { silent += 1 }
        if changed, after.minutes == before.minutes { sameMinutes += 1 }
        if base.sport == "soccer", base.age == 17, base.phase != "PRE_SEASON" { examples.append("| \(base.phase == "IN_SEASON" ? "in season" : "off-season") | \(name) | \(sentence(before, after)) |") }
    }
    total[0] += given; total[1] += same; total[2] += neither; total[3] += silent; total[4] += sameMinutes
    print("| \(name) | \(given) | \(different) | \(same) | \(shorter) | \(fewer) | \(neither) | \(silent) | \(sameMinutes) |")
}
print("\nAll: a reason was given \(total[0]) times. \(total[1]) of those days nothing was different. \(total[2]) days were different but not lighter. \(total[3]) changes had no reason. \(total[4]) were different with the same number of minutes.\n")
print("The sentence made only from the comparison (soccer, 17):\n\n| Season | Said | What may be shown |\n|---|---|---|\n" + examples.sorted().joined(separator: "\n"))
