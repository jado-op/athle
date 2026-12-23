import Foundation
import SwiftUI

/// The live workout's one door to what other parts own (#40): the shared pain page's rules, who is new to workouts, breaks
/// in the clock, the engine's own flags, the question about experience. Nothing is decided here. Everything the live
/// workout takes from the branches `fix/foundation`, `fix/engine` and `fix/data` goes through this file.
@MainActor
enum LiveSupport {
    // MARK: Who sees which help

    static func adaptation(_ athlete: Athlete) -> Adaptation { AdaptationBuilder.current(athlete) }

    // MARK: Pain

    /// "Skip this exercise" or "End the workout" after pain in a place that isn't the head or the chest. The level already
    /// said today stays; without one it counts as "Quite a bit", as before.
    static func savePain(_ area: PainArea) {
        let today = PainStore.report()
        var draft = PainDraft(today: today, suggested: [area])
        draft.level = today?.level ?? .some
        PainIntake.save(draft)
    }

    /// Saved at the strictest level: nothing else starts today.
    static func saveChest() { PainIntake.saveChest() }
    /// Paused until a doctor clears the athlete.
    static func pauseForHead() { PainIntake.pauseForHead() }

    /// Places with a row of their own; head and chest stand above them.
    static var places: [PainArea] { PainDraft.places }

    // MARK: Time

    /// Seconds that weren't training: the app closed, or a long break with the app open (B080).
    static func away(_ session: Session?, closed: Double, now: Date = .now) -> Double {
        guard let session else { return closed }
        return WorkoutClockStore.away(sessionID: session.clientId, closed: closed, now: now)
    }

    // MARK: Engine flags

    /// The level every rule uses (`TodayEngine.experience`): under 14 and "Not sure" count as the starting level too (F301).
    static func isStartingLevel(_ athlete: Athlete) -> Bool { TodayEngine.experience(of: athlete) == .beginner }

    /// One of the session's main lifts. Workouts saved by an older version only say it in their reason.
    static func isMainLift(_ item: GeneratedPlannedItem) -> Bool {
        item.mainLift ?? item.rationale.hasPrefix("Anchor")
    }

    // MARK: The next workout

    /// From the saved plan, a day after today; nil: nothing planned.
    static func nextWorkout(now: Date = .now, calendar: Calendar = .current) -> String? {
        guard let days = PlanStore.shared.record?.days else { return nil }
        let today = calendar.startOfDay(for: now)
        for day in days.sorted(by: { $0.date < $1.date }) where calendar.startOfDay(for: day.date) > today {
            guard let item = day.items.first(where: { $0.kind == .workout && $0.state == .planned }) else { continue }
            let weekday = day.date.formatted(.dateTime.weekday(.wide).locale(AppLanguage.locale))
            return LiveEnd.next(day: weekday, title: item.title, minutes: day.minutes)
        }
        return nil
    }

    // MARK: The question about experience, below the result

    /// Backed up with the profile. New keys, nothing older reads them.
    private static let laterKey = "profile.experienceLater"
    private static let keptKey = "profile.experienceKeptOn"

    static func experienceQuestion(_ athlete: Athlete, catalogue: Catalogue, now: Date = .now) -> ExperienceQuestion? {
        let defaults = UserDefaults.standard
        let days = TodayEngine.strengthDays(athlete.sessions, catalogue: catalogue)
        let answered = TrainingExperience.answeredOn
        let kept = defaults.double(forKey: keptKey)
        return ExperienceQuestion.due(answer: TrainingExperience.saved, unsure: TrainingExperience.isUnsure, answeredOn: answered,
                                      trainingSince: days.min(), birthDate: athlete.birthDate, today: now,
                                      strengthWorkouts: days.filter { day in answered.map { day >= $0 } ?? true }.count,
                                      later: defaults.bool(forKey: laterKey), keptOn: kept > 0 ? Date(timeIntervalSince1970: kept) : nil,
                                      openPain: !TodaysPain.areas().isEmpty,
                                      sick: IllnessStore.answer() == .yes || DayStatusStore.status() != .active)
    }

    static func answer(_ question: ExperienceQuestion, _ level: TrainingExperience) {
        TrainingExperience.saved = level
        NotificationCenter.default.post(name: WeeklyPlan.inputsChanged, object: nil)
    }

    /// "Later": not asked again by itself. "Keep it as it is": quiet for twelve weeks.
    static func putOff(_ question: ExperienceQuestion, now: Date = .now) {
        switch question {
        case .ask, .askAgainAt14: UserDefaults.standard.set(true, forKey: laterKey)
        case .readyForMoreFromNew, .readyForMoreFromBasics: UserDefaults.standard.set(now.timeIntervalSince1970, forKey: keptKey)
        }
    }
}

/// After a knock to the head or chest pain: the help page, never a question about effort and never a result.
enum LiveGuide: Equatable { case head, chest }

struct LiveGuidePage: View {
    let guide: LiveGuide
    let onDone: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            SheetTopBar(onLeading: onDone)
            switch guide {
            case .head: ConcussionGuideContent()
            case .chest: SafetyTopicView(topic: .whenToStop)
            }
        }
    }
}

/// "Stop training now": the head and the chest inside "Where does it hurt?".
struct LiveStopPage: View {
    let guide: LiveGuide
    /// "Pause my training" or "End the workout".
    let onStop: () -> Void
    /// "Tapped by mistake": nothing is saved.
    let onMistake: () -> Void

    var body: some View {
        PageWithButton(button: guide == .head ? "Pause my training" : "End the workout", action: onStop) {
            ScreenTitle("Stop training now")
            sentence(guide == .head ? "A knock to the head or feeling dizzy means no more training today. Tell a coach or parent now."
                                    : "Chest pain needs checking. Tell an adult now.")
            if guide == .chest {
                EmergencyCallButton()
                VStack(alignment: .leading, spacing: Space.s) {
                    ForEach(SafetyTopic.whenToStop.points, id: \.self) { sentence($0) }
                }
                .padding(Layout.card)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(AppTheme.tile, in: RoundedRectangle(cornerRadius: Radius.tile, style: .continuous))
            }
        } link: {
            QuietLink("Tapped by mistake", action: onMistake)
        }
    }

    private func sentence(_ text: String) -> some View {
        Text(text)
            .font(.body)
            .foregroundStyle(AppTheme.ink)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}
