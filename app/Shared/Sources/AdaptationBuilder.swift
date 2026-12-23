import Foundation

@MainActor
enum AdaptationBuilder {
    /// Set once this phone has read the signed-in athlete's backup.
    static let backupReadKey = "ui.backupRead"

    static func current(_ athlete: Athlete) -> Adaptation {
        let finished = finishedWorkouts(athlete)
        let age = PlanGenerator.ageInYears(birthDate: athlete.birthDate, now: .now)
        return Adaptation(detail: DetailLevel.current(), finishedWorkouts: finished, mornings: athlete.checkIns.count,
                          trainsRegularly: Adaptation.regular(experience: TrainingExperience.current, answered: !TrainingExperience.wasNeverAsked,
                                                              age: age, finishedWorkouts: finished),
                          known: isKnown(athlete))
    }

    static func finishedWorkouts(_ athlete: Athlete) -> Int {
        athlete.sessions.filter { $0.endedAt != nil && !$0.sets.isEmpty && !HealthWorkoutInbox.isImported($0) && !HealthWorkoutInbox.isTold($0) }.count
    }

    static func hasHistory(_ athlete: Athlete) -> Bool { !athlete.sessions.isEmpty || !athlete.checkIns.isEmpty }

    static func isKnown(_ athlete: Athlete) -> Bool {
        (try? KeychainTokenStore().read()) == nil || UserDefaults.standard.bool(forKey: backupReadKey) || hasHistory(athlete)
    }

    /// Detail's start value and whether hints are for this athlete, decided once.
    static func settle(_ athlete: Athlete) {
        let known = isKnown(athlete)
        DetailLevel.settle(mornings: athlete.checkIns.count, finishedWorkouts: finishedWorkouts(athlete), known: known)
        Hints.settle(hasHistory: hasHistory(athlete), known: known)
    }
}
