import Foundation

// Project Zero stage 3: what the app's own progression rule does to an athlete over a year. sh run.sh <repo> <work dir>
// The athlete is invented. Strength follows a simple curve we made up (a gain that slows down), reps possible at a weight follow
// Epley's formula, and every day varies a little. This shows how the RULE behaves, not how a body responds.

struct Random { var s: UInt64
    mutating func next() -> Double { s = s &* 6364136223846793005 &+ 1442695040888963407; return Double((s >> 33) % 1_000_000) / 1_000_000 }
    mutating func normal() -> Double { (0..<12).reduce(0.0) { sum, _ in sum + next() } - 6 } }

enum Rates: String, CaseIterable { case honest = "rates every workout", never = "never rates" }

struct Outcome { var missed = 0, near = 0, sessions = 0, stepsUp = 0, stepsDown = 0, longestMissing = 0, weeksToUseful: Int?, first = 0.0, last = 0.0, lastMax = 0.0 }

/// `start`: first weight as a share of what the athlete could lift for the target reps.
func year(start: Double, gain: Double, rates: Rates, learning: Bool, step: Double, base: Double, seed: UInt64) -> Outcome {
    var rnd = Random(s: seed &* 7919 &+ 17)
    let dose = Dose(kind: "reps", sets: 3, reps: 8)
    let possible = { (max: Double, kg: Double) in max / kg * 30 - 30 }            // Epley, solved for reps
    let eightMax = { (max: Double) in max / (1 + 8 / 30.0) }
    var out = Outcome(), history: [(sets: [LoggedSet], rpe: Int?)] = [], missing = 0
    var weight = max(step, (eightMax(base) * start / step).rounded() * step)
    out.first = weight
    for session in 0..<104 {
        let week = session / 2
        let strength = base * (1 + gain * (1 - exp(-Double(week) / 26)))
        if let last = history.last,
           let t = ProgressionEngine.next(last: last.sets, dose: dose, sessionRPE: last.rpe, isYouth: true, stepKg: step,
                                          previous: history.count > 1 ? history[history.count - 2].sets : nil,
                                          previousRPE: history.count > 1 ? history[history.count - 2].rpe : nil, learning: learning),
           let kg = t.weightKg {
            if kg > weight { out.stepsUp += 1 } else if kg < weight { out.stepsDown += 1 }
            weight = kg
        }
        let today = strength * (1 + 0.025 * rnd.normal())
        var sets: [LoggedSet] = [], left = 99.0
        for set in 0..<3 {
            let can = possible(today * (1 - 0.015 * Double(set)), weight)          // a little more tired each set
            left = min(left, can - 8)
            sets.append(LoggedSet(reps: max(1, min(8, Int(can))), weightKg: weight))
        }
        out.sessions += 1
        let missedIt = left < 0
        if missedIt { out.missed += 1; missing += 1; out.longestMissing = max(out.longestMissing, missing) } else { missing = 0; if left < 1 { out.near += 1 } }
        if out.weeksToUseful == nil, left < 4 { out.weeksToUseful = week }
        history.append((sets, rates == .never ? nil : max(1, min(10, Int((10 - max(0, left)).rounded())))))
        out.last = weight; out.lastMax = eightMax(strength)
    }
    return out
}

func median(_ v: [Double]) -> Double { let s = v.sorted(); return s.isEmpty ? .nan : s[s.count / 2] }
func f(_ x: Double) -> String { String(format: "%.0f", x) }

print("ONE YEAR, TWO WORKOUTS A WEEK, 3 x 8, 200 invented athletes per row (medians)")
print("lift | first weight | rating | level | first -> last kg | could do 8 with | missed reps, of 104 | last rep left at most one in the tank | longest run of misses | steps up | steps down | weeks until the weight asks something")
for (lift, base, step) in [("squat, 80 kg strong", 80.0, 2.5), ("dumbbell press, 25 kg strong", 25.0, 2.5)] {
    for start in [0.5, 0.9, 1.15] {
        for rates in Rates.allCases {
            for learning in [false, true] {
                let r = (0..<200).map { year(start: start, gain: 0.3, rates: rates, learning: learning, step: step, base: base, seed: UInt64($0)) }
                print([lift, start == 0.5 ? "far too light" : start == 0.9 ? "about right" : "too heavy", rates.rawValue, learning ? "new" : "some experience",
                       "\(f(median(r.map(\.first)))) -> \(f(median(r.map(\.last))))", f(median(r.map(\.lastMax))), f(median(r.map { Double($0.missed) })),
                       f(median(r.map { Double($0.near) })), f(median(r.map { Double($0.longestMissing) })), f(median(r.map { Double($0.stepsUp) })),
                       f(median(r.map { Double($0.stepsDown) })), "\(r.filter { $0.weeksToUseful != nil }.count == 0 ? "never" : f(median(r.map { Double($0.weeksToUseful ?? 52) })))"].joined(separator: " | "))
            }
        }
    }
}

print("\nEVERY SET DONE, EVERY WORKOUT RATED 7 (some experience, 3 x 8): the weight, workout by workout")
var weights = [20.0], logged: [[LoggedSet]] = []
for _ in 0..<9 {
    let sets = (0..<3).map { _ in LoggedSet(reps: 8, weightKg: weights.last!) }
    let t = ProgressionEngine.next(last: sets, dose: Dose(kind: "reps", sets: 3, reps: 8), sessionRPE: 7, isYouth: true, stepKg: 2.5,
                                   previous: logged.last, previousRPE: logged.isEmpty ? nil : 7, learning: false)
    logged.append(sets); weights.append(t?.weightKg ?? weights.last!)
}
print(weights.map { String(format: "%.1f", $0) }.joined(separator: " → "))
