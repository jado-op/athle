import Foundation

// T13: the weight the app asks for, workout by workout, for the same logged workouts. Run on the code before and after the
// correction (run.sh takes any checkout): the history goes through ProgressionReference and ProgressionEngine as in the app.
// Invented workouts. They show the rule, not how a body responds.
struct Workout { var kg: Double?; var reps: [Int]; var rpe: Int? = 7; var kgPerSet: [Double]? = nil }

func run(_ name: String, sets: Int = 3, reps: Int = 8, first: Double, step: Double = 2.5, unit: Double = 1, learning: Bool = false,
         count: Int = 10, _ done: (Int, Double) -> Workout) {
    var history: [ProgressionSession] = [], out: [String] = [], weight = first
    for n in 0..<count {
        let w = done(n, weight), kg = w.kg ?? weight
        out.append(String(format: "%g", ((w.kgPerSet?.max() ?? kg) / unit * 10).rounded() / 10) + (w.reps.contains { $0 < reps } ? "x" : ""))
        history.append(ProgressionSession(start: Date(timeIntervalSince1970: 1_790_000_000 + Double(n) * 3 * 86_400),
                                          sets: w.reps.enumerated().map { LoggedSet(reps: $0.element, weightKg: w.kgPerSet?[$0.offset] ?? kg) }, rpe: w.rpe, deload: false))
        let read = ProgressionReference.from(history)!
        let t = ProgressionEngine.next(last: read.last, dose: Dose(kind: "reps", sets: sets, reps: reps), sessionRPE: read.lastRPE, isYouth: true,
                                       stepKg: step, previous: read.previous, previousRPE: read.previousRPE, learning: learning)
        weight = t?.weightKg ?? kg
    }
    print("\(name): \(out.joined(separator: " "))")
}

let lb = 0.45359237
print("(x = missed reps)")
run("Goblet squat 3x8, all done, rated 7", first: 20) { _, _ in Workout(reps: [8, 8, 8]) }
run("Dumbbell press 3x8, new to lifting, rated 6", first: 8, learning: true) { _, _ in Workout(reps: [8, 8, 8], rpe: 6) }
run("Dumbbell press 3x8, new to lifting, never rated", first: 8, learning: true) { _, _ in Workout(reps: [8, 8, 8], rpe: nil) }
run("Barbell squat 4x5, misses reps in workouts 4 and 5", sets: 4, reps: 5, first: 80) { n, _ in Workout(reps: n == 3 || n == 4 ? [5, 5, 4, 3] : [5, 5, 5, 5]) }
run("Row in pounds 3x10, all done (lb)", reps: 10, first: 50 * lb, step: 5 * lb, unit: lb) { _, _ in Workout(reps: [10, 10, 10]) }
run("Bench 3x8, workout 4 rated 9", first: 50) { n, _ in Workout(reps: [8, 8, 8], rpe: n == 3 ? 9 : 7) }
run("Squat, two warm-ups logged and one real set", first: 40) { _, kg in Workout(reps: [8, 8, 8], kgPerSet: [kg * 0.5, kg * 0.75, kg]) }
run("Romanian deadlift, last set clearly easy (10 of 8)", first: 60) { _, _ in Workout(reps: [8, 8, 10]) }
run("Shoulder press, athlete goes to 25 alone in workout 3", first: 20) { n, _ in Workout(kg: n == 2 ? 25 : nil, reps: [8, 8, 8]) }
