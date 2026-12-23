import Foundation

/// A programmed conditioning prescription (docs/VERSION-6.md §5): what to
/// do, how hard, how long, and why — never "some cardio".
public struct ConditioningPrescription: Sendable, Equatable {
    public var type: ConditioningType
    public var itemSlug: String
    /// Total work intervals (a continuous session is 1).
    public var reps: Int
    public var workSeconds: Int
    public var restSeconds: Int
    /// Blocks of reps with a longer break between (repeated sprints).
    public var blocks: Int
    public var blockRestSeconds: Int
    /// How hard, in words an athlete can use.
    public var intensity: String
    public var minutes: Int

    /// The block in whole sentences, said the way the athlete does it: "10 times: 1 minute hard, 1 minute easy. Hard is
    /// about 8 of 10." One sentence for each kind, never pieces glued together (report text 6).
    public var summary: String {
        switch type {
        case .aerobicBase: return tr("\(minutes) minutes easy. You can talk the whole time.")
        case .recovery: return tr("\(minutes) minutes very easy. You should feel better after.")
        case .aerobicPower where workSeconds >= 60: return tr("\(reps) times: 1 minute hard, 1 minute easy. Hard is about 8 of 10.")
        case .aerobicPower:
            return blocks > 1
                ? tr("\(blocks) rounds, \(blockRestSeconds / 60) minutes rest between. Each round \(reps / max(blocks, 1)) times: \(workSeconds) seconds hard, \(restSeconds) seconds easy.")
                : tr("\(reps) times: \(workSeconds) seconds hard, \(restSeconds) seconds easy. The last one as fast as the first.")
        case .tempo:
            return blocks > 1
                ? tr("\(blocks) rounds, \(blockRestSeconds / 60) minutes rest between. Each round \(reps / max(blocks, 1)) times: \(workSeconds) seconds smooth, \(restSeconds) seconds easy.")
                : tr("\(reps) times: \(workSeconds) seconds smooth, \(restSeconds) seconds easy.")
        case .repeatedSprint:
            return tr("\(blocks) rounds, \(blockRestSeconds / 60) minutes rest between. Each round \(reps / max(blocks, 1)) times: \(workSeconds) seconds fast, \(restSeconds) seconds easy.")
        case .anaerobic: return tr("\(reps) times: \(workSeconds) seconds very hard, then go easy until your breathing is calm.")
        }
    }

    /// How hard, for the live workout: one whole sentence per kind.
    public var effort: String {
        switch type {
        case .aerobicBase: "Easy. You can talk in full sentences."
        case .recovery: "Very easy. You should feel better after."
        case .aerobicPower where workSeconds < 60: "Hard but steady. The last one as fast as the first."
        case .aerobicPower: "About 8 out of 10. Breathe hard, but stay in control."
        case .tempo: "Smooth, about 70% of your top speed."
        case .repeatedSprint: "Fast. Stop the round if you get a lot slower."
        case .anaerobic: "Very hard for 15 seconds, then easy until your breathing is calm."
        }
    }
}

public enum ConditioningEngine {
    /// The protocol for `type` that fits in `minutes`, using what the athlete
    /// can do (`usable`), with low-impact options when impact is limited.
    /// `afterLifting`: the legs just lifted, so cycling or rowing comes before
    /// running where the type allows (Wilson et al. 2012: running, not cycling,
    /// blunted strength and size gains in concurrent training).
    public static func prescribe(_ type: ConditioningType, minutes: Int, lowImpact: Bool, age: Int,
                                 experience: TrainingExperience, afterLifting: Bool = false,
                                 usable: (String) -> Bool) -> ConditioningPrescription? {
        let minutes = max(6, minutes)
        let cycleFirst = ["easy-bike-ride", "bike-intervals", "rowing-machine-intervals"]
        func first(_ slugs: [String]) -> String? {
            guard afterLifting else { return slugs.first(where: usable) }
            let preferred = slugs.filter { cycleFirst.contains($0) } + slugs.filter { !cycleFirst.contains($0) }
            return preferred.first(where: usable)
        }
        let youngOrNew = age < 14 || experience == .beginner

        switch type {
        case .aerobicBase:
            // Long and easy: you can talk in full sentences. With low impact asked for (sore legs, a hard run yesterday, few
            // leg sets left) never a run, however easy: without a bike the day becomes easy movement. Not the rowing
            // intervals either: their own instructions say "row hard" (review of 782b74c).
            guard let slug = first(lowImpact ? ["easy-bike-ride"]
                                             : ["continuous-easy-run", "easy-bike-ride", "fartlek-run", "long-easy-run"]) else { return nil }
            let total = min(minutes, youngOrNew ? 25 : 40)
            return ConditioningPrescription(type: type, itemSlug: slug, reps: 1, workSeconds: total * 60, restSeconds: 0, blocks: 1,
                                            blockRestSeconds: 0, intensity: "easy, you can talk in full sentences", minutes: total)
        case .aerobicPower:
            // Hard but steady intervals with equal or shorter rest.
            if !lowImpact, !youngOrNew, !afterLifting, let slug = first(["30-15-intermittent-run"]) {
                let reps = min(24, max(8, minutes * 60 / 45))
                return ConditioningPrescription(type: type, itemSlug: slug, reps: reps, workSeconds: 30, restSeconds: 15, blocks: reps >= 16 ? 2 : 1,
                                                blockRestSeconds: 180, intensity: "hard but steady — the last rep as fast as the first",
                                                minutes: reps * 45 / 60 + (reps >= 16 ? 3 : 0))
            }
            guard let slug = first(lowImpact ? ["bike-intervals", "rowing-machine-intervals", "jump-rope-intervals"]
                                             : ["bike-intervals", "jump-rope-intervals", "rowing-machine-intervals", "box-step-over-conditioning"]) else { return nil }
            // Not the 30-15 run: its instructions say 30 s on, 15 s off, these are 60 s on, 60 s off.
            let reps = min(10, max(4, minutes / 2))
            return ConditioningPrescription(type: type, itemSlug: slug, reps: reps, workSeconds: 60, restSeconds: 60, blocks: 1, blockRestSeconds: 0,
                                            intensity: "hard — about 8 out of 10, breathing hard but in control", minutes: reps * 2)
        case .tempo:
            // Controlled running: about 70% of top speed, walk back.
            guard let slug = first(lowImpact ? ["bike-intervals", "rowing-machine-intervals"] : ["tempo-200s", "tempo-run", "bike-intervals"]) else { return nil }
            let reps = min(12, max(6, minutes * 60 / 90))
            return ConditioningPrescription(type: type, itemSlug: slug, reps: reps, workSeconds: 30, restSeconds: 60, blocks: reps >= 10 ? 2 : 1,
                                            blockRestSeconds: 120, intensity: "smooth, about 70% of your top speed", minutes: reps * 90 / 60 + 2)
        case .repeatedSprint:
            // Fast efforts, short rest, a long break between sets.
            guard !lowImpact else {
                return prescribe(.aerobicPower, minutes: minutes, lowImpact: true, age: age, experience: experience, afterLifting: afterLifting, usable: usable)
            }
            guard let slug = first(["shuttle-repeat-sprints", "repeat-shuttle-10m", "in-place-suicide-sprints", "bike-intervals"]) else { return nil }
            let blocks = youngOrNew || minutes < 12 ? 2 : 3
            let perBlock = 6
            return ConditioningPrescription(type: type, itemSlug: slug, reps: blocks * perBlock, workSeconds: 6, restSeconds: 20, blocks: blocks,
                                            blockRestSeconds: 180, intensity: "fast — near full speed, stop the set if you slow down a lot",
                                            minutes: blocks * (perBlock * 26 / 60 + 3))
        case .anaerobic:
            guard let slug = first(lowImpact ? ["bike-intervals", "battle-rope-waves", "rowing-machine-intervals"]
                                             : ["hill-sprint-repeats", "bike-intervals", "stair-runs", "burpee"]) else { return nil }
            let reps = youngOrNew ? 5 : min(8, max(5, minutes / 2))
            return ConditioningPrescription(type: type, itemSlug: slug, reps: reps, workSeconds: 15, restSeconds: 90, blocks: 1, blockRestSeconds: 0,
                                            intensity: "very hard for 15 seconds, then walk until your breathing settles", minutes: reps * 105 / 60 + 1)
        case .recovery:
            // Never a run: landing on every step isn't recovery. Without a bike the day keeps its easy movement. The rower
            // only exists as hard intervals ("row hard for each interval"), so it is no recovery either.
            guard let slug = first(["easy-bike-ride"]) else { return nil }
            let total = min(minutes, 20)
            return ConditioningPrescription(type: type, itemSlug: slug, reps: 1, workSeconds: total * 60, restSeconds: 0, blocks: 1, blockRestSeconds: 0,
                                            intensity: "very easy — an easy bike, walk or swim; you should feel better after", minutes: total)
        }
    }
}
