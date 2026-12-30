import SwiftData
import SwiftUI

/// Page 7 of the setup (#40, change 2): the plan's own first workout, or what today really is (practice, a game, too late in the
/// evening). A thin bar while it is built, never longer than the work takes and at most five seconds; no percent.
///
/// The workout, its minutes and the weekday come from the saved plan (`TodayEngine.todaysPick`, `PlanStore`): the same ones
/// Home shows afterwards. Start goes through the two safety questions like every other door (`GuardedLiveSession`).
@MainActor
struct SetupFirstWorkoutPage: View {
    let athlete: Athlete
    let apiClient: APIClient
    let onBack: () -> Void
    /// The setup is over: a workout was started, or the athlete looks around first.
    let onFinish: () -> Void

    @Environment(\.modelContext) private var modelContext
    @State private var model: FirstWorkoutModel
    @State private var showsAll = false
    @State private var showing: CatalogueItem?

    init(athlete: Athlete, apiClient: APIClient, place: SetupPlace, language: SportLanguage, onBack: @escaping () -> Void,
         onFinish: @escaping () -> Void) {
        self.athlete = athlete
        self.apiClient = apiClient
        self.onBack = onBack
        self.onFinish = onFinish
        _model = State(initialValue: FirstWorkoutModel(athlete: athlete, place: place, language: language))
    }

    var body: some View {
        Group {
            if let page = model.page { result(page) } else { building }
        }
        .task { if await !model.load(modelContext) { onFinish() } }
        .sheet(item: $showing) { item in HowToSheet(item: item) { showing = nil } }
        .fullScreenCover(item: $model.launch, onDismiss: { if model.isOverAfterWorkout() { onFinish() } }) { launch in
            GuardedLiveSession(athlete: athlete, apiClient: apiClient, planned: launch.planned, kind: launch.kind)
        }
    }

    // MARK: Building

    private var building: some View {
        VStack(alignment: .leading, spacing: Space.l) {
            Spacer()
            Text("Building your plan")
                .scaledFont(size: 30, weight: .medium, relativeTo: .largeTitle)
                .foregroundStyle(AppTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
            StepProgressBar(progress: model.progress)
                .accessibilityHidden(true)
            Spacer()
            Spacer()
        }
        .padding(.horizontal, Layout.page)
        .frame(maxWidth: .infinity, alignment: .leading)
        .appScreen(.hero)
    }

    // MARK: The page

    private func result(_ page: FirstWorkoutPage) -> some View {
        VStack(spacing: 0) {
            HStack {
                CircleIconButton(systemImage: "chevron.left", accessibilityLabel: BackWord.button, action: onBack)
                Spacer(minLength: 0)
            }
            .frame(height: Layout.barButton)
            .padding(.horizontal, Layout.page)
            .padding(.top, Layout.barTop)
            PageWithButton(button: page.button, underBar: true, action: { act(page.action) }) {
                VStack(alignment: .leading, spacing: Space.l) {
                    if page.action == .start || page.linkAction == .start, let workout = model.workout {
                        QuestionTitle(page.title, hint: page.card == nil ? page.line : nil)
                        card(page, workout.session)
                        if let row = page.otherRow {
                            RowGroup { PlainRow(title: row) {
                                showsAll = false
                                model.swapPlace()
                            } }
                                .accessibilityIdentifier("first.otherPlace")
                        }
                    } else {
                        QuestionTitle(page.title, hint: page.line)
                    }
                }
            } link: {
                if let link = page.link { QuietLink(link) { act(page.linkAction) } }
            }
        }
        .appScreen()
        .animation(.easeOut(duration: 0.2), value: page)
    }

    private func card(_ page: FirstWorkoutPage, _ session: GeneratedSession) -> some View {
        AuraCard(.training, focus: .topTrailing) {
            VStack(alignment: .leading, spacing: Space.s) {
                if let title = page.card {
                    VStack(alignment: .leading, spacing: Space.xxs) {
                        Text(verbatim: title)
                            .scaledFont(size: 24, weight: .regular, relativeTo: .title2)
                            .foregroundStyle(AppTheme.ink)
                        Text(verbatim: page.line)
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.secondaryText)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityElement(children: .combine)
                }
                FirstExercises(session: session, catalogue: model.catalogue, showsAll: $showsAll) { showing = $0 }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func act(_ action: FirstWorkoutPage.Action) {
        if !model.act(action) { onFinish() }
    }
}
