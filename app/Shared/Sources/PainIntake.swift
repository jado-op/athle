import Foundation

/// Writes what the pain page, the two start questions, the pain line and "Change today" say into the stores that exist
/// (`PainStore`, `PainFollowUp`, `IllnessStore`, `DayStatusStore`), tells the team what the athlete shares, and has the
/// plan built again. The one place for it: every door reaches the same gate (`TrainingGate`) right after.
@MainActor
enum PainIntake {
    /// Save on the pain page: added to today's report.
    static func save(_ draft: PainDraft, now: Date = .now) {
        let existing = PainStore.report(on: now)
        guard let report = draft.report(day: DayKey.of(now), existing: existing), report != existing else { return }
        store(report, now: now)
    }

    /// "Chest pain, or trouble breathing": saved at once, nothing starts today.
    static func saveChest(also draft: PainDraft? = nil, now: Date = .now) {
        store(PainDraft.chest(day: DayKey.of(now), existing: PainStore.report(on: now), also: draft?.unsaved ?? []), now: now)
    }

    /// "Pause my training" after a knock to the head: paused until a doctor clears the athlete (Safety Center only).
    static func pauseForHead(also draft: PainDraft? = nil, now: Date = .now) {
        PainStore.set(PainDraft.head(day: DayKey.of(now), existing: PainStore.report(on: now), also: draft?.unsaved ?? [], level: draft?.level), on: now)
        if DayStatusStore.status() != .concussion {
            DayStatusStore.set(.concussion, days: nil)
            HealthShare.send(kind: "paused")
        }
        changed()
    }

    /// "Gone" for these places, one by one: each eases back in over ten days. The others stay open.
    static func gone(_ areas: Set<PainArea>, now: Date = .now) {
        let closing = areas.subtracting([.head])
        guard !closing.isEmpty else { return }
        if let today = PainStore.report(on: now), !closing.isDisjoint(with: today.areas) {
            let left = today.areas.filter { !closing.contains($0) }
            // Only the closed places count as said gone today, so they ease back in; what still hurts stays reported and
            // can't be closed overnight with them.
            keepCleared(today.day, areas: today.areas.filter { closing.contains($0) }, level: today.level)
            if left.isEmpty {
                PainStore.set(nil, on: now)
                HealthShare.send(kind: "painGone")
            } else {
                let still = PainReport(day: today.day, areas: left, level: today.level)
                PainStore.set(still, on: now)
                HealthShare.send(kind: "pain", areas: still.areas, level: still.level)
            }
        }
        PainFollowUp.markResolved(areas: closing, on: now)
        changed()
    }

    /// The same record `PainStore.clearToday` keeps, for some of the day's places.
    private static func keepCleared(_ day: String, areas: [PainArea], level: PainLevel) {
        var all = PainStore.cleared()
        let before = all.first { $0.day == day }
        all.removeAll { $0.day == day }
        all.append(PainReport.joining(before, day: day, areas: Set(areas), level: level))
        UserDefaults.standard.set(try? JSONEncoder().encode(Array(all.sorted { $0.day < $1.day }.suffix(60))), forKey: PainStore.clearedKey)
    }

    /// The two questions before a workout.
    static func save(_ questions: StartQuestions, now: Date = .now) {
        guard questions.isComplete, let sick = questions.sick else { return }
        IllnessStore.set(sick, on: now)
        if !questions.closed.isEmpty { gone(questions.closed, now: now) }
        StartQuestions.markAnswered(on: now)
        changed()
    }

    /// "I feel better", answered so that it ends: the easier days start today, whichever way being sick was told.
    static func endIllness(now: Date = .now) {
        IllnessStore.set(.no, on: now)
        if DayStatusStore.status() == .sick { DayStatusStore.set(.active, days: nil) }
        IllnessReturn.markRecovered(on: now)
        changed()
    }

    private static func store(_ report: PainReport, now: Date) {
        PainStore.set(report, on: now)
        HealthShare.send(kind: "pain", areas: report.areas, level: report.level, day: now)
        changed()
    }

    static func changed() {
        TopBarRoute.shared.revision += 1
        NotificationCenter.default.post(name: WeeklyPlan.inputsChanged, object: nil)
    }
}
