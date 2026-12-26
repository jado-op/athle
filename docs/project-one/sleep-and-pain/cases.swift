// N24 and N25 on the app's real rules. Compiled after check-in-value/checkin.swift up to "MARK: the answers", which holds the
// 435 made-up days and the copied way from an answer to a workout. The alternatives exist only here, never in the app.
func row(_ parts: [String]) { print(parts.joined(separator: "\t")) }
func steady(_ night: Double?, _ average: Double?) -> Context { Context(name: "night \(night ?? 0) avg \(average ?? 0)", history: "steady", lastNight: night, average: average) }

/// The plan with the day's level set by hand: how an alternative rule is tried without touching the app's.
func workout(_ k: Case, _ c: Context, _ a: Answered, level: ReadinessLevel) -> Workout {
    var (day, history, _) = engineDay(k, c, a)
    day.readiness = min(day.readiness, level)
    return build(k, a, day, history)
}
let nights: [(String, Double?, Double?)] = [("8 h", 8, 8), ("6.5 h", 6.5, 7.5), ("5.5 h", 5.5, 7.5), ("4.5 h", 4.5, 7.2), ("7 h after short nights", 7, 6.2), ("no watch", nil, nil)]
for k in cases {
    for (name, night, average) in nights {
        let c = steady(night, average), silent = Answered(morning: nil)
        let asked = workout(k, c, Answered()), now = workout(k, c, silent)
        // The app's own two limits (6 h last night, 6.5 h on average), read without an answer.
        let short = (night ?? 8) < 6 || (average ?? 9) < 6.5
        let all = short ? workout(k, c, silent, level: .belowNormal) : now
        let nightOnly = (night ?? 8) < 6 ? workout(k, c, silent, level: .belowNormal) : now
        row(["N24", k.id, k.kind, name, change(now, asked), change(all, asked), change(nightOnly, asked), "\(now.sets - asked.sets)", "\(now.minutes - asked.minutes)", now.type, asked.type])
    }
    let c = contexts[0], plain = workout(k, c, Answered())
    var low = Morning(); low.energy = 1; low.stress = 5
    for (name, a) in [("a little, knee", painful(.knee, .little)), ("quite a bit, knee", painful(.knee, .some)), ("a lot, knee", painful(.knee, .lot)),
                      ("quite a bit, shoulder", painful(.shoulder, .some)), ("head", painful(.head, .little)), ("low energy and very stressed, no pain", Answered(morning: low))] {
        let w = workout(k, c, a)
        row(["N25", k.id, k.kind, name, change(plain, w), w.type, "\(w.minutes)", "\(w.sets)", plain.type, w.slugs.joined(separator: ",")])
    }
}
