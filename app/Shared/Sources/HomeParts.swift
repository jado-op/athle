import SwiftUI

// The pieces only Home uses (#40, home-final 2.4 to 2.6). Quiet on purpose: the card above is the page's one colour.

/// "Today", "Next".
struct HomeLabel: View {
    let text: String
    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .scaledFont(size: 20, weight: .medium, relativeTo: .title3)
            .foregroundStyle(AppTheme.ink)
            .accessibilityAddTraits(.isHeader)
    }
}

/// The hairline between two rows.
struct HomeRule: View {
    var body: some View { Rectangle().fill(AppTheme.hairline).frame(height: 1).accessibilityHidden(true) }
}

extension View {
    /// One look for every message: glass, no colour.
    func homeMessage() -> some View {
        padding(Layout.card)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassSurface()
    }
}

/// Practice in today's list. A tap opens its two answers before, its three after, right in the row.
struct HomePracticeRow: View {
    let row: HomeRow
    let facts: DayFacts
    @Binding var isOpen: Bool
    let onTime: () -> Void
    let perform: (NowCard.Action) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            PlainRow(title: row.title, value: row.value, mark: .open, opens: false) {
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) { isOpen.toggle() }
            }
            .accessibilityIdentifier("home.practice")
            if isOpen {
                FitRow(spacing: Space.xs) {
                    if HomeList.practiceIsOver(facts) {
                        answer("Normal") { perform(.practiceNormal) }
                        answer("Hard") { perform(.practiceHard) }
                        answer("Didn't go") { perform(.practiceMissed) }
                    } else {
                        answer(facts.practice?.start == nil ? "Add the time" : "Change the time", onTime)
                        answer(tr("No \(NowCard.inside(facts.words.Practice)) today")) { perform(.noPracticeToday) }
                    }
                }
                .padding(.bottom, Space.s)
                .transition(.opacity)
            }
        }
    }

    private func answer(_ title: String, _ action: @escaping () -> Void) -> some View {
        Button {
            isOpen = false
            action()
        } label: {
            Text(title).frame(maxWidth: .infinity)
        }
        .buttonStyle(.secondary)
    }
}

/// After a workout from the watch: one question, two answers. Effort and muscles wait behind "Add details"; nothing opens
/// by itself over Home (B023).
struct WatchWorkoutCard: View {
    let activity: String
    let minutes: Int
    /// The sport's word for practice while that is asked first; nil: did anything hurt?
    let practice: String?
    let onAnswer: (Bool) -> Void
    let onDetails: (() -> Void)?
    let onLater: (() -> Void)?

    private var question: String {
        practice.map { NowCard.sentence(tr("Was it \(NowCard.inside($0))?")) } ?? tr("Did anything hurt?")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            VStack(alignment: .leading, spacing: Space.xxs) {
                Text(verbatim: tr("From your watch: \(activity), \(minutes) min"))
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(AppTheme.secondaryText)
                Text(verbatim: question)
                    .font(.body.weight(.medium))
                    .foregroundStyle(AppTheme.ink)
            }
            .fixedSize(horizontal: false, vertical: true)
            FitRow(spacing: Space.xs) {
                Button { onAnswer(practice != nil) } label: { Text(practice != nil ? "Yes" : "No").frame(maxWidth: .infinity) }
                Button { onAnswer(practice == nil) } label: { Text(practice != nil ? "No" : "Yes").frame(maxWidth: .infinity) }
            }
            .buttonStyle(.secondary)
            if let onDetails, let onLater {
                FitRow(spacing: Space.xs) {
                    QuietLink("Add details", action: onDetails)
                    QuietLink("Later", action: onLater)
                }
            }
        }
        .homeMessage()
        .accessibilityIdentifier("home.watchWorkout")
    }
}

/// Once, after a few mornings without a measured night. Me → Watch & Health does the same at any time.
struct WatchOfferCard: View {
    static let answeredKey = "ui.watchOfferAnswered"
    let onConnect: () -> Void
    let onNo: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Text("Do you wear a watch, band or ring? Your sleep can fill in by itself.")
                .font(.body.weight(.medium))
                .foregroundStyle(AppTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
            FitRow(spacing: Space.xs) {
                Button(action: onConnect) { Text("Connect").frame(maxWidth: .infinity) }
                Button(action: onNo) { Text("Not now").frame(maxWidth: .infinity) }
            }
            .buttonStyle(.secondary)
        }
        .homeMessage()
    }
}

/// A finished workout, opened from its row. One from the watch takes its effort and muscles here.
struct FinishedWorkoutSheet: View {
    let session: Session
    let catalogue: Catalogue
    let onDetails: (() -> Void)?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            SessionDetailView(session: session, catalogue: catalogue)
                .sheetBar(onClose: { dismiss() })
                .safeAreaInset(edge: .bottom) {
                    if let onDetails {
                        Button(action: onDetails) { Text("Add details").frame(maxWidth: .infinity) }
                            .buttonStyle(.primary)
                            .pageMargins()
                            .padding(.bottom, Space.s)
                    }
                }
        }
    }
}

/// "Thursday: Legs → Game · game added", every part in the athlete's language (B022).
enum PlanChangeWords {
    static func line(_ change: PlanChange, event: String, calendar: Calendar = .current, now: Date = .now) -> String {
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: now)
        let day = tomorrow.map { calendar.isDate(change.date, inSameDayAs: $0) } ?? false
            ? AppLanguage.t("Tomorrow") : TimeText.weekday(change.date, calendar: calendar)
        let was = change.before.title, now = change.after.title
        let what: String = if was == now, let before = change.before.minutes, let after = change.after.minutes {
            tr("\(day): \(now), \(before) → \(after) min")
        } else {
            tr("\(day): \(was) → \(now)")
        }
        // The reason of the workout itself is on its own page.
        return [what, PlanChanges.cause(change, event: event).map { AppLanguage.t($0) }].compactMap { $0 }.joined(separator: " · ")
    }
}

/// The one lesson for today: the same readings and rules as "Picked for you" in Campus, so both pages name the same (N053).
@MainActor
enum TodaysLesson {
    static func pick(_ athlete: Athlete, learned: Set<String>, planReasons: [String], now: Date = .now, calendar: Calendar = .current) -> CampusLesson? {
        let today = BodyScoresStore.today(athlete, history: nil)
        let heart = HeartStore.morning()
        let checkIn = athlete.checkIns.first { calendar.isDate($0.date, inSameDayAs: now) }
        let body = CampusRecommend.Body(lastNight: today.sleepLast, usualNight: today.sleepUsual, hrvLow: heart.variabilityLow,
                                        restingRaised: heart.raised, recoveryPercent: today.recovery?.percent, strain: today.strain.value)
        let day = LessonPicker.Context(
            sleepHours: checkIn?.sleepHours, sleepQuality: checkIn?.sleepQuality, soreness: checkIn?.soreness, energy: checkIn?.energy,
            daysToGame: AthleteStats.upcomingCompetitions(athlete).first.map { AthleteStats.daysUntil($0.date) },
            pain: PainStore.report() != nil, gameYesterday: LessonSignals.gameYesterday(athlete),
            hardDayYesterday: LessonSignals.hardDayYesterday(), shortNights: LessonSignals.shortNights(athlete),
            lowConfidence: LessonSignals.lowConfidence(), inSeason: LessonSignals.inSeason(athlete), learned: learned,
            planReasons: planReasons
        )
        return CampusRecommend.pick(body: body, day: day).flatMap { LessonPicker.lesson($0.id)?.lesson }
    }
}

/// Last night from Health on every opening of the app, not only once a day (B224). Before 5:00 the night may still be
/// running; a later read takes the longer one.
@MainActor
enum LastNight {
    /// true: a night came in, or changed.
    static func read(now: Date = .now, calendar: Calendar = .current) async -> Bool {
        guard calendar.component(.hour, from: now) >= 5 else { return false }
        let today = calendar.startOfDay(for: now)
        let nights = (try? await HealthKitManager.shared.healthNights(from: today, to: now, calendar: calendar)) ?? []
        guard let night = nights.last(where: { calendar.isDate($0.morning, inSameDayAs: now) }) else { return false }
        let known = MeasuredSleepStore.all()[DayKey.of(now, calendar: calendar)]
        guard known != night.asleepHours else { return false }
        MeasuredSleepStore.save(night.asleepHours, on: now, calendar: calendar)
        return true
    }
}
