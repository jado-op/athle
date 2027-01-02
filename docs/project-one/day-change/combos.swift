// Every plan the prototype can be tapped into, for one made-up athlete, from the app's real planner: the page never guesses a plan.
// One day only; the app itself also replans the week around it. Appended to the simulator's helpers (`run.sh`).
func show(_ practice: Bool, _ minutes: Int?, _ gym: Bool) {
    var s = Scenario(sport: "basketball")
    s.age = 17; s.experience = "experienced"; s.phase = "OFF_SEASON"; s.goals = ["strength"]
    s.practice = practice ? "normal" : nil
    s.lowerDaysAgo = 5; s.upperDaysAgo = 3; s.coreDaysAgo = 1
    s.plannedGymDay = true
    s.availableMinutes = minutes
    s.gymLength = (minutes ?? 60) >= 60 ? 60 : 30   // the length that fits, as the app picks it
    s.equipment = gym ? "fullGym" : "bodyweight"
    s.seed = "day-change"
    let p = plan(s)
    let work = p.items.filter { !["prep", "mobility", "cooldown"].contains($0.block ?? "") }
    print(["P", "\(practice ? 1 : 0)-\(minutes ?? 0)-\(gym ? 1 : 0)", p.title ?? "No workout", "\(p.minutes ?? 0)",
           (work.isEmpty ? p.items : work).map { "\($0.name)~\($0.dose)" }.joined(separator: "|")].joined(separator: "\t"))
}
for practice in [true, false] { for gym in [true, false] { for m in [nil, 15, 25, 35, 45, 60] as [Int?] { show(practice, m, gym) } } }
