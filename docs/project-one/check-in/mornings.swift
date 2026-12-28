// The same mornings through three check-in designs. Compiled like ../sleep-and-pain/cases.swift.
// "Said" = what reaches ATHLE. A asks everything, B asks what's different, C asks nothing and waits.
func m(_ f: (inout Morning) -> Void) -> Morning { var x = Morning(); f(&x); return x }
struct Real { var name: String; var night: Double?; var average: Double?; var truth: Answered; var watchOnly = false }
let knee = PainReport(day: "", areas: [.knee], level: .some), head = PainReport(day: "", areas: [.head], level: .little)
let reals: [Real] = [
    Real(name: "a usual morning, watch", night: 8.5, average: 8.5, truth: Answered()),
    Real(name: "a usual morning, no watch", night: nil, average: nil, truth: Answered()),
    Real(name: "5½ h of sleep, watch, feels fine", night: 5.5, average: 7.5, truth: Answered(morning: m { $0.hours = 5.5 }), watchOnly: true),
    Real(name: "5½ h of sleep, no watch", night: nil, average: nil, truth: Answered(morning: m { $0.hours = 5.5 })),
    Real(name: "short night, watch data arrives late", night: nil, average: nil, truth: Answered(morning: m { $0.hours = 5.5 })),
    Real(name: "low energy", night: 8.5, average: 8.5, truth: Answered(morning: m { $0.energy = 1 })),
    Real(name: "very sore", night: 8.5, average: 8.5, truth: Answered(morning: m { $0.soreness = 5 })),
    Real(name: "very stressed", night: 8.5, average: 8.5, truth: Answered(morning: m { $0.stress = 5 })),
    Real(name: "knee hurts quite a bit", night: 8.5, average: 8.5, truth: Answered(pain: knee)),
    Real(name: "head hurts after a knock", night: 8.5, average: 8.5, truth: Answered(pain: head)),
    Real(name: "not sure whether ill", night: 8.5, average: 8.5, truth: Answered(illness: .unsure)),
    Real(name: "practice is off today", night: 8.5, average: 8.5, truth: Answered(said: DayAnswer(choices: [.gym], practice: nil))),
    Real(name: "short night and very stressed", night: 5.5, average: 7.5, truth: Answered(morning: m { $0.hours = 5.5; $0.stress = 5 })),
]
let show = "basketball/IN_SEASON/practice and gym"
for k in cases {
    for r in reals {
        if r.name.hasPrefix("practice is off"), !k.kind.contains("practice") { continue }
        let c = Context(name: "\(r.night ?? 0)", history: "steady", lastNight: r.night, average: r.average)
        let all = workout(k, c, r.truth), quiet = workout(k, c, Answered(morning: nil))
        let short = (r.night ?? 8) < 6
        var (day, history, _) = engineDay(k, c, Answered(morning: nil))
        if short { day.readiness = min(day.readiness, .belowNormal) }
        let quietFixed = short ? build(k, Answered(morning: nil), day, history) : quiet
        print(["D", k.id, r.name, all.type == "none" && quiet.type == "none" ? "rest" : "day", change(all, quiet), change(all, quietFixed), "\(quiet.sets - all.sets)", "\(quiet.minutes - all.minutes)"].joined(separator: "\t"))
        if k.id == show {
            for (who, w) in [("all", all), ("quiet", quiet), ("quietFixed", quietFixed)] {
                print(["S", r.name, who, w.type, "\(w.minutes)", "\(w.sets)", w.slugs.map { catalogue.item($0)?.name ?? $0 }.joined(separator: "|"), String(describing: w.doses.joined(separator: "|"))].joined(separator: "\t"))
            }
        }
    }
}
