#if os(iOS)
import SwiftData
import SwiftUI

/// The athlete's week with the plan in it: what they said stays solid, what ATHLE suggests comes in with a dashed edge. Below
/// it the day that was tapped with its reason, the first workout, and a way to try a change before deciding.
///
/// Nothing is worked out here: the days come from `PlanStore`, the first workout from `FirstWorkoutModel`.
@MainActor
struct LivingPlanPage: View {
    typealias Answer = (title: String, value: String, change: () -> Void)

    let athlete: Athlete
    let apiClient: APIClient
    let language: SportLanguage
    let week: LivingWeek
    let answers: [Answer]
    let onBack: () -> Void
    /// A change tried on the plan was kept.
    let onKept: () -> Void
    let onFinish: () -> Void

    @Environment(\.modelContext) private var modelContext
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var model: FirstWorkoutModel
    /// First the week as the athlete left it, then the plan in it: what changes on the page is what ATHLE added.
    @State private var days: [LivingDay]
    @State private var selected: Date?
    @State private var showsAll = false
    @State private var showing: CatalogueItem?
    @State private var tries = false

    init(athlete: Athlete, apiClient: APIClient, place: SetupPlace, language: SportLanguage, week: LivingWeek, answers: [Answer],
         onBack: @escaping () -> Void, onKept: @escaping () -> Void, onFinish: @escaping () -> Void) {
        self.athlete = athlete
        self.apiClient = apiClient
        self.language = language
        self.week = week
        self.answers = answers
        self.onBack = onBack
        self.onKept = onKept
        self.onFinish = onFinish
        _model = State(initialValue: FirstWorkoutModel(athlete: athlete, place: place, language: language))
        _days = State(initialValue: LivingDay.week(week))
    }

    private var sport: String? { athlete.activeSport?.sportSlug }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                CircleIconButton(systemImage: "chevron.left", accessibilityLabel: BackWord.button, action: onBack)
                Spacer(minLength: 0)
            }
            .frame(height: Layout.barButton)
            .padding(.horizontal, Layout.page)
            .padding(.top, Layout.barTop)
            if let page = model.page {
                // Practice, a game or rest is the answer for today: a few easy minutes are only an offer beside it.
                let offersEasy = page.action == .easy
                PageWithButton(button: offersEasy ? tr("Go to Home") : page.button, underBar: true, action: { act(offersEasy ? .home : page.action) }) {
                    VStack(alignment: .leading, spacing: Space.xl) {
                        // Paused: no title may promise a workout, and the reason comes before the week.
                        if let hold = TodayEngine.trainingHold() {
                            QuestionTitle("Training is paused", hint: AppLanguage.t(hold.explanation))
                            weekBlock
                        } else {
                            QuestionTitle(page.title, hint: page.line)
                            weekBlock
                            detail
                            first(page)
                            if page.action == .start || page.linkAction == .start { change }
                        }
                        corrections
                    }
                } link: {
                    if offersEasy {
                        if (model.easy?.estimatedMinutes ?? 0) >= 5 { QuietLink(verbatim: page.button) { act(.easy) } }
                    } else if let link = page.link {
                        QuietLink(verbatim: link) { act(page.linkAction) }
                    }
                }
            } else {
                building
            }
        }
        .appScreen()
        .task { if await !model.load(modelContext) { onFinish() } }
        // The plan enters the week the moment it exists, never on a timer.
        .onChange(of: model.page) { _, page in if page != nil { show() } }
        .sheet(item: $showing) { item in HowToSheet(item: item) { showing = nil } }
        .sheet(isPresented: $tries) { DayChangeView(athlete: athlete, onKept: { onKept(); model.read(); show() }) }
        .fullScreenCover(item: $model.launch, onDismiss: { if model.isOverAfterWorkout() { onFinish() } else { show() } }) { launch in
            GuardedLiveSession(athlete: athlete, apiClient: apiClient, planned: launch.planned, kind: launch.kind)
        }
    }

    private func show() {
        // Paused: only what the athlete said, no workout that looks like a promise.
        let now = TodayEngine.trainingHold() == nil ? LivingHome.days(athlete) : LivingDay.week(week)
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.35)) { days = now }
    }

    private func act(_ action: FirstWorkoutPage.Action) {
        if !model.act(action) { onFinish() }
    }

    private var building: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.xl) {
                QuestionTitle("Building your plan")
                LivingWeekView(days: days, language: language, sport: sport)
                StepProgressBar(progress: model.progress).accessibilityHidden(true)
            }
            .padding(.horizontal, Layout.page)
            .padding(.top, Layout.titleTop)
        }
    }

    // MARK: The week

    private var weekBlock: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            LivingWeekView(days: days, language: language, sport: sport, isPlanned: TodayEngine.trainingHold() == nil, selected: selected, onTap: { date in
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) { selected = selected == date ? nil : date }
            })
            if days.contains(where: { $0.workout != nil }) {
                LivingLegend(open: days.contains { $0.open != nil }, fromCalendar: week.linked != nil)
            }
            if week.notSure {
                Text("You're not sure of your practice days yet. Workouts move once you add them.")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .sensoryFeedback(Haptics.pick, trigger: selected)
    }

    @ViewBuilder
    private var detail: some View {
        if let day = days.first(where: { $0.date == selected }) {
            VStack(alignment: .leading, spacing: Space.xs) {
                Text(verbatim: WeekBendView.title(day.date)).font(.headline).foregroundStyle(AppTheme.ink)
                let marks = LivingMark.all(day)
                if marks.isEmpty {
                    Text("Rest day").font(.body).foregroundStyle(AppTheme.ink)
                } else {
                    ForEach(marks) { mark in
                        HStack(alignment: .firstTextBaseline, spacing: Space.xs) {
                            Circle().fill(mark.colour).frame(width: 8, height: 8).accessibilityHidden(true)
                            Text(verbatim: LivingWords.name(mark, language)).font(.body).foregroundStyle(AppTheme.ink)
                        }
                    }
                }
                if let because = day.workout?.because {
                    Text(verbatim: because).font(.subheadline).foregroundStyle(AppTheme.secondaryText)
                }
                if let open = day.open {
                    Text(open == .pain ? "Something hurts, so this day is decided when it comes." : "It may get shorter or move if you have practice.")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.secondaryText)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Layout.tile)
            .background(AppTheme.tile, in: RoundedRectangle(cornerRadius: Radius.tile, style: .continuous))
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("living.detail")
            .transition(.opacity)
        }
    }

    // MARK: The first workout

    @ViewBuilder
    private func first(_ page: FirstWorkoutPage) -> some View {
        if page.action == .start || page.linkAction == .start, let workout = model.workout {
            AuraCard(.training, focus: .topTrailing) {
                VStack(alignment: .leading, spacing: Space.s) {
                    // Another day is open above it: the card says which day it belongs to.
                    if let selected, !Calendar.current.isDateInToday(selected) {
                        Text("Today").font(.subheadline).foregroundStyle(AppTheme.secondaryText)
                    }
                    if let title = page.card {
                        Text(verbatim: title)
                            .scaledFont(size: 24, weight: .regular, relativeTo: .title2)
                            .foregroundStyle(AppTheme.ink)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    FirstExercises(session: workout.session, catalogue: model.catalogue, showsAll: $showsAll) { showing = $0 }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            if let row = page.otherRow {
                RowGroup { PlainRow(title: row) {
                    showsAll = false
                    model.swapPlace()
                    show()
                } }
                    .accessibilityIdentifier("first.otherPlace")
            }
        }
    }

    private var change: some View {
        RowGroup { SetupAnswerRow(title: "Try a change", value: AppLanguage.t("Nothing is saved until you say so")) { tries = true } }
            .accessibilityIdentifier("living.try")
    }

    // MARK: Where it comes from

    private var corrections: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            HomeLabel("Built from your answers")
            RowGroup {
                ForEach(Array(answers.enumerated()), id: \.offset) { index, answer in
                    if index > 0 { HomeRule() }
                    SetupAnswerRow(title: answer.title, value: answer.value, action: answer.change)
                        .accessibilityIdentifier("living.answer.\(index)")
                }
            }
            if SeasonAnswer.isUnknown() {
                Text("Your season dates aren't known yet. Until then your sport's usual months count.")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

/// The saved plan as the athlete's week: read on the setup's last page and on Home, so both show the same days.
@MainActor
enum LivingHome {
    static func days(_ athlete: Athlete, now: Date = .now) -> [LivingDay] {
        let calendar = Calendar.current
        let unsure = UnsurePractice.days(today: DayKey.of(now)) { key in
            if PracticeOverride.hasPractice(on: key) != nil { return true }
            return LivingWeek.date(key, calendar: calendar).map { PracticeSchedule.hasPractice(on: $0) } ?? true
        }
        // No answer about practice at all: every later workout can still move.
        return LivingDay.week(PlanStore.shared.record?.days ?? [], unsure: unsure, notSure: !PracticeSchedule.isSet, hurts: !TodaysPain.areas(now: now).isEmpty, now: now, calendar: calendar)
    }
}
#endif
