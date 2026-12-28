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
        case .practiceMissed:
            practice(.didntGo, effort: nil, sport: sport)
            PracticeSkip.set()
            // A practice the watch logged stays logged; the card still doesn't ask twice.
            PutOff.set(.practice)
        case .noPracticeToday: PracticeSkip.set()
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

/// "No practice today", from the card, "Change today" or a kept change: off the schedule, and also when the athlete had said
/// "practice" for the day before (their own later word wins, else the card would ask again at once). Also only tried out
/// (`DaySandbox`): both write to the copy then.
@MainActor
enum PracticeSkip {
    static func set(on now: Date = .now) {
        PracticeOverride.set(false, on: DayKey.of(now))
        // Only today's evening asks about practice; a later day is only off the schedule, as in "Change your week".
        if Calendar.current.isDateInToday(now) { EveningPractice.setSkipped(true, on: DayKey.of(now), .day) }
    }

    /// Training after all: the schedule counts again.
    static func undo(on now: Date = .now) {
        let day = DayKey.of(now)
        if PracticeOverride.hasPractice(on: day) == false { PracticeOverride.set(nil, on: day) }
        EveningPractice.setSkipped(false, on: day, .day)
    }
}
