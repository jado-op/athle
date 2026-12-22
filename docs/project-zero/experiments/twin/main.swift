import Foundation

// Project Zero stage 2: experiments on the app's own scoring and pattern code. sh run.sh <repo> <work dir>
// Athletes are invented; "noise" athletes have NO relation between anything, so every pattern found there is a coincidence.

func pct(_ change: (inout BodyScores.RecoveryInput) -> Void, base: BodyScores.RecoveryInput) -> String {
    var i = base; change(&i)
    return BodyScores.recovery(i).map { "\($0.percent)" } ?? "–"
}
var all = BodyScores.RecoveryInput()
all.hrvRecent = 60; all.hrvUsual = 60; all.restingLatest = 55; all.restingUsual = 55; all.sleepLast = 8; all.sleepUsual = 8; all.checkInZ = 0
var noWatch = BodyScores.RecoveryInput(); noWatch.sleepLast = 8; noWatch.sleepUsual = 8; noWatch.checkInZ = 0
var checkOnly = BodyScores.RecoveryInput(); checkOnly.checkInZ = 0
var watchOnly = all; watchOnly.checkInZ = nil
let steps: [(String, (inout BodyScores.RecoveryInput) -> Void)] = [
    ("everything as usual", { _ in }),
    ("HRV 10 % lower", { if let u = $0.hrvUsual { $0.hrvRecent = u * 0.9 } }), ("HRV 20 % lower", { if let u = $0.hrvUsual { $0.hrvRecent = u * 0.8 } }),
    ("HRV 10 % higher", { if let u = $0.hrvUsual { $0.hrvRecent = u * 1.1 } }),
    ("resting heart +3", { if let u = $0.restingUsual { $0.restingLatest = u + 3 } }), ("resting heart +6", { if let u = $0.restingUsual { $0.restingLatest = u + 6 } }),
    ("slept 1 h less", { if let u = $0.sleepUsual { $0.sleepLast = u - 1 } }), ("slept 3 h less", { if let u = $0.sleepUsual { $0.sleepLast = u - 3 } }),
    ("check-in one step worse", { if $0.checkInZ != nil { $0.checkInZ = -1 } }), ("check-in very bad", { if $0.checkInZ != nil { $0.checkInZ = -2.5 } }),
    ("check-in very good", { if $0.checkInZ != nil { $0.checkInZ = 2.5 } }),
    ("breathing raised", { $0.breathingRaised = true }), ("HRV not recorded", { $0.hrvRecent = nil }),
    ("no check-in", { $0.checkInZ = nil }), ("sleep not recorded", { $0.sleepLast = nil }),
]
print("RECOVERY one change at a time | all four | no watch | check-in only | watch, no check-in")
for (name, change) in steps { print("\(name) | \(pct(change, base: all)) | \(pct(change, base: noWatch)) | \(pct(change, base: checkOnly)) | \(pct(change, base: watchOnly))") }

print("\nSAME PERCENT, DIFFERENT DAY")
func show(_ name: String, _ hrv: Double, _ rhr: Double, _ sleep: Double, _ z: Double) {
    var i = all; i.hrvRecent = 60 * hrv; i.restingLatest = 55 + rhr; i.sleepLast = 8 + sleep; i.checkInZ = z
    print("\(name) | \(BodyScores.recovery(i)!.percent) %")
}
show("A: slept 3 h less than usual, feels awful, heart and HRV very good", 1.25, -5, -3, -2.2)
show("B: everything exactly as usual", 1, 0, 0, 0)
show("C: feels great and slept well, HRV 20 % down, resting heart +4", 0.8, 4, 1, 2.2)
show("D: feels awful (check-in as bad as it gets), body signs all good", 1.2, -4, 1, -2.5)

print("\nSTRAIN")
func strain(_ parts: [(Int, Int?)]) -> String { let s = BodyScores.strain(parts.map { .init(minutes: $0.0, rpe: $0.1, name: "x") }); return "\(s.text) \(s.word)" }
for (n, p) in [("60 min at 9, rated", [(60, Optional(9))]), ("the same, not rated", [(60, nil)]), ("60 min walk, not rated", [(60, nil)]), ("30 min heavy strength at 8", [(30, 8)]),
               ("90 min practice at 5", [(90, 5)]), ("90 min practice at 7", [(90, 7)]), ("three matches of 25 min at 9", [(25, 9), (25, 9), (25, 9)]), ("4 h swim meet, not rated", [(240, nil)]),
               ("20 min sprint session at 10", [(20, 10)]), ("120 min easy ride at 3", [(120, 3)]), ("nothing entered", [])] { print("\(n) | \(strain(p))") }

print("\nMUSCLE READINESS after one session, by days")
for region in [GymRegion.lower, .upper] {
    var row: [String] = []
    for d in 0...4 { var h = GymHistory(); h.daysSince = [region: d]; row.append("\(BodyScores.muscles(h).first { $0.region == region }!.score)") }
    print("\(region) | \(row.joined(separator: " → "))  (one easy set and ten hard sets give the same row)")
}

// MARK: patterns in noise
var calendar = Calendar(identifier: .gregorian); calendar.timeZone = TimeZone(identifier: "UTC")!
struct RNG: RandomNumberGenerator { var s: UInt64; mutating func next() -> UInt64 { s &+= 0x9E3779B97F4A7C15; var z = s; z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9; z = (z ^ (z >> 27)) &* 0x94D049BB133111EB; return z ^ (z >> 31) } }
func normal(_ g: inout RNG) -> Double { let u = Double.random(in: 1e-9..<1, using: &g), v = Double.random(in: 0..<1, using: &g); return (-2 * log(u)).squareRoot() * cos(2 * .pi * v) }
func scale(_ x: Double) -> Int { min(5, max(1, Int(x.rounded()))) }
/// One season: a game and three practices a week. `effect`: how many rating points an hour of sleep is worth.
func season(_ seed: Int, weeks: Int, effect: Double) -> (KnowledgeInput, Date) {
    var g = RNG(s: UInt64(seed) &* 7919 &+ 13)
    let start = Date(timeIntervalSince1970: 1_790_000_000), now = start.addingTimeInterval(Double(weeks * 7) * 86_400)
    var base = TwinInput(now: now)
    var games: [KnowledgeInput.RatedGame] = [], steps: [Date: Double] = [:], beds: [Date: Double] = [:], slept: [Double] = []
    for d in 0..<(weeks * 7) {
        let day = calendar.startOfDay(for: start.addingTimeInterval(Double(d) * 86_400)), sleep = 7.8 + 0.9 * normal(&g)
        slept.append(sleep)
        base.mornings.append(.init(date: day.addingTimeInterval(7 * 3600), sleepHours: sleep, energy: scale(3.6 + 0.9 * normal(&g)), soreness: scale(2.3 + 0.9 * normal(&g)), stress: scale(2.5 + 0.9 * normal(&g))))
        steps[day] = 9000 + 3000 * normal(&g); beds[day] = -75 + 40 * normal(&g)
        if d % 7 == 5 { let when = day.addingTimeInterval(15 * 3600); base.games.append(when); games.append(.init(date: when, rating: scale(3.4 + 0.9 * normal(&g) + effect * (sleep - 7.8)))) }
        if [0, 2, 3].contains(d % 7) { base.practices.append(.init(date: day.addingTimeInterval(17 * 3600), went: scale(3.4 + 0.8 * normal(&g) + effect * (sleep - 7.8)), hard: scale(3 + 0.9 * normal(&g)), minutes: 90)) }
    }
    var input = KnowledgeInput(base: base, ratedGames: games)
    input.steps = steps; input.bedtimes = beds
    return (input, now)
}
func upTo(_ week: Int, _ full: KnowledgeInput, _ end: Date, _ weeks: Int) -> KnowledgeInput {
    let now = end.addingTimeInterval(Double(week - weeks) * 7 * 86_400)
    var i = full; i.base.now = now
    i.base.mornings.removeAll { $0.date > now }; i.base.games.removeAll { $0 > now }; i.base.practices.removeAll { $0.date > now }; i.ratedGames.removeAll { $0.date > now }
    i.steps = i.steps.filter { $0.key <= now }; i.bedtimes = i.bedtimes.filter { $0.key <= now }
    return i
}
let patternIDs = ["games.best.sleep", "games.best.soreness", "games.best.stress", "games.best.practice", "games.best.legs", "training.sleep", "habits.activeSleep"]
func run(_ title: String, effect: Double, athletes: Int, weeks: Int) {
    var at: [String: Int] = [:], ever: [String: Int] = [:], anyAt = 0, anyEver = 0, insights: [String: Int] = [:]
    for a in 0..<athletes {
        let (full, end) = season(a, weeks: weeks, effect: effect)
        var seen = Set<String>()
        for w in stride(from: 8, through: weeks, by: 2) {
            let k = TwinKnowledgeEngine.build(upTo(w, full, end, weeks), calendar: calendar)
            let found = Set(k.lines.map(\.id)).intersection(patternIDs)
            seen.formUnion(found)
            if w == weeks { for f in found { at[f, default: 0] += 1 }; if !found.isEmpty { anyAt += 1 }
                for i in TwinAnalysis.report(full.base, calendar: calendar).insights { insights[i.id, default: 0] += 1 } }
        }
        for s in seen { ever[s, default: 0] += 1 }
        if !seen.isEmpty { anyEver += 1 }
    }
    print("\n\(title): \(athletes) athletes, \(weeks) weeks, looked at every second week")
    for id in patternIDs { print("\(id) | shown in the last week \(at[id] ?? 0) | shown at some time \(ever[id] ?? 0)") }
    print("any pattern | last week \(anyAt) | at some time \(anyEver)")
    print("other insights in the last week: " + insights.sorted { $0.value > $1.value }.map { "\($0.key) \($0.value)" }.joined(separator: ", "))
}
run("PURE NOISE", effect: 0, athletes: 400, weeks: 26)
run("A REAL LINK (one hour of sleep = 0.6 rating points)", effect: 0.6, athletes: 400, weeks: 26)
