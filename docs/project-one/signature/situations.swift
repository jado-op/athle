// Every plan the three versions can be tapped into, for four made-up athletes, from the app's real planner. No plan is written by hand.
// One day only; the app itself also replans the week around it. Appended to the simulator's helpers (`run.sh`).
struct Out: Codable { var title: String; var minutes: Int; var items: [[String]]; var avoid: [String]; var why: [[String]] }
struct Person: Codable { var name: String; var gym: Bool; var practice: Bool; var plans: [String: Out] }

func person(_ name: String, _ change: (inout Scenario) -> Void) -> Person {
    var base = Scenario(sport: "basketball")
    base.plannedGymDay = true; base.lowerDaysAgo = 5; base.upperDaysAgo = 3; base.coreDaysAgo = 1
    change(&base)
    let practises = base.practice != nil, gym = base.equipment == nil
    var plans: [String: Out] = [:]
    for practice in practises ? [true, false] : [false] { for hasGym in gym ? [true, false] : [false] { for minutes in [nil, 5, 15, 25, 35, 45, 60] as [Int?] {
        var s = base
        if !practice { s.practice = nil }
        s.availableMinutes = minutes
        s.gymLength = (minutes ?? 60) >= 60 ? 60 : 30   // the length that fits, as the app picks it
        s.equipment = hasGym ? "fullGym" : "bodyweight"
        s.seed = "signature"
        let p = plan(s)
        plans["\(practice ? 1 : 0)-\(minutes ?? 0)-\(hasGym ? 1 : 0)"] = Out(
            title: p.title ?? "No workout", minutes: p.minutes ?? 0,
            items: zip(p.items, itemSeconds).map { [$0.name, $0.dose, String($1), $0.block ?? ""] },
            avoid: p.avoid.compactMap { $0["text"] }, why: p.explanation.map { [$0.question, $0.answer] })
    } } }
    return Person(name: name, gym: gym, practice: practises, plans: plans)
}
let people = [
    person("Basketball, 17: practice and a gym workout today") { $0.age = 17; $0.experience = "experienced"; $0.phase = "OFF_SEASON"; $0.goals = ["strength"]; $0.practice = "normal" },
    person("Soccer, 15: game in two days") { $0.sport = "soccer"; $0.age = 15; $0.experience = "intermediate"; $0.phase = "IN_SEASON"; $0.daysToNextGame = 2; $0.daysSinceLastGame = 5 },
    person("Volleyball, 16: knee easing back in") { $0.sport = "volleyball"; $0.age = 16; $0.experience = "intermediate"; $0.phase = "PRE_SEASON"; $0.practice = "light"; $0.painReturnArea = "knee"; $0.painReturnDay = 2 },
    person("Tennis, 13: trains at home without equipment") { $0.sport = "tennis"; $0.age = 13; $0.experience = "beginner"; $0.phase = "OFF_SEASON"; $0.equipment = "bodyweight" },
]
let encoder = JSONEncoder(); encoder.outputFormatting = .sortedKeys
print(String(data: try! encoder.encode(people), encoding: .utf8)!)
