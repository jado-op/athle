import Foundation
import SwiftData

/// The card's actions that only save something, for Home and Workout alike, so one tap means the same on both pages.
/// What opens a page stays with the page: `perform` returns false for those.
@MainActor
enum NowCardActions {
    @discardableResult
    static func perform(_ action: NowCard.Action, athlete: Athlete, context: ModelContext) -> Bool {
        let sport = athlete.activeSport ?? athlete.sports.first
        switch action {
        case .normalDay:
            // Asked again at the tap: pain or an illness told in between takes the one tap away.
            guard QuickCheckIn.isOffered(athlete) else { return false }
            QuickCheckIn.save(athlete, context: context)
        case .skipCheckIn: PutOff.set(.checkIn)
        case .rateLater: PutOff.set(.game)
        case .eveningLater: PutOff.set(.evening)
        case .practiceLater: PutOff.set(.practice)
        case .enoughForToday: PutOff.set(.workout)
        case .practiceNormal: practice(.normal, effort: PracticeAnswer.normal, sport: sport)
        case .practiceHard: practice(.hard, effort: PracticeAnswer.hard, sport: sport)
        case .practiceMissed: practice(.didntGo, effort: nil, sport: sport)
        case .noPracticeToday: PracticeOverride.set(false, on: DayKey.of(.now))
        case .backToNormal, .trainAfterAll: DayReset.backToNormal()
        case .finishWorkout:
            let today = athlete.sessions.filter { Calendar.current.isDateInToday($0.startedAt) }
            guard let open = DayFactsBuilder.openSession(today) else { return false }
            try? SessionLogger(modelContext: context).close(open)
        default:
            return false
        }
        PainIntake.changed()
        return true
    }

    private static func practice(_ answer: PracticeRoutine.Answer, effort: Int?, sport: AthleteSport?) {
        let day = DayKey.of(.now)
        let kind = PracticeSchedule.statedKind(on: .now, sport: SportLanguage.of(sport?.sportSlug, format: sport?.formatSlug))?.name
        // What is already logged for the day (minutes from the watch, notes) stays; the tap only adds how hard it was.
        if let effort, var log = PracticeLogStore.log(on: day, sportSlug: sport?.sportSlug) {
            log.rpe = effort
            PracticeLogStore.save(log)
            return
        }
        PracticeAnswers.save(answer, on: .now, sportSlug: sport?.sportSlug, kind: kind)
        if let effort, var log = PracticeLogStore.log(on: day, sportSlug: sport?.sportSlug) {
            log.rpe = effort
            PracticeLogStore.save(log)
        }
    }
}
