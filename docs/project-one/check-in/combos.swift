// Every combination the prototype can be tapped into, for one made-up athlete (basketball, in season, practice and a gym day), so the
// page never has to guess a plan. Compiled after mornings.swift's helpers.
let one = cases.first { $0.id == "basketball/IN_SEASON/practice and gym" }
if let one {
    func plan(_ key: String, _ night: Double?, _ a: Answered) {
        let w = workout(one, Context(name: "\(night ?? 0)", history: "steady", lastNight: night, average: night == nil ? nil : (night! < 6 ? 7.5 : 8.5)), a)
        print(["P", key, w.type, "\(w.minutes)", w.slugs.map { catalogue.item($0)?.name ?? $0 }.joined(separator: "|")].joined(separator: "\t"))
    }
    let nights: [(String, Double?)] = [("w0", nil), ("w8", 8.5), ("w5", 5.5)]
    let pains: [(String, PainReport?)] = [("p0", nil), ("p1", PainReport(day: "", areas: [.knee], level: .little)), ("p2", PainReport(day: "", areas: [.knee], level: .some)),
                                          ("p3", PainReport(day: "", areas: [.knee], level: .lot)), ("ph", PainReport(day: "", areas: [.head], level: .little))]
    let ills: [(String, IllnessAnswer)] = [("i0", .no), ("i1", .unsure), ("i2", .yes)]
    let days: [(String, DayAnswer?)] = [("d0", nil), ("dg", DayAnswer(choices: [.gym], practice: nil)), ("dr", DayAnswer(choices: [.rest], practice: nil)), ("dl", DayAnswer(choices: [.light], practice: nil))]
    for (wn, night) in nights { for (pn, pain) in pains { for (inn, ill) in ills { for (dn, said) in days {
        // Nobody answered the morning questions (a pain, illness or day answer can still be given on its own).
        plan([wn, pn, inn, dn, "-"].joined(separator: " "), night, Answered(morning: nil, pain: pain, illness: ill, said: said))
        for bits in 0..<16 {
            let x = m { if bits & 1 > 0 { $0.hours = 5.5 }; if bits & 2 > 0 { $0.energy = 1 }; if bits & 4 > 0 { $0.soreness = 5 }; if bits & 8 > 0 { $0.stress = 5 } }
            plan([wn, pn, inn, dn, "\(bits)"].joined(separator: " "), night, Answered(morning: x, pain: pain, illness: ill, said: said))
        }
    } } } }
}
