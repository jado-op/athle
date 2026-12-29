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
    let place: SetupPlace
    let language: SportLanguage
    let onBack: () -> Void
    /// The setup is over: a workout was started, or the athlete looks around first.
    let onFinish: () -> Void

    @Environment(\.modelContext) private var modelContext
    @State private var page: FirstWorkoutPage?
    @State private var catalogue: Catalogue?
    @State private var workout: (mode: WorkoutMode, session: GeneratedSession)?
    @State private var easy: GeneratedSession?
    @State private var progress = 0.1
    @State private var showsAll = false
    @State private var showing: CatalogueItem?
    @State private var launch: LiveSessionLaunch?

    /// How long the page waits for the exercises before it uses the ones inside the app.
    private static let longestWait = 5.0

    var body: some View {
        Group {
            if let page { result(page) } else { building }
        }
        .task {
            guard page == nil else { return }
            // Closed during the first workout, or an old account came back while joining a team: Home carries on.
            guard athlete.sessions.isEmpty else { onFinish(); return }
            await waitForLibrary()
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.2)) { progress = 1 }
            read()
            await switchToLibrary()
        }
        .sheet(item: $showing) { item in HowToSheet(item: item) { showing = nil } }
        .fullScreenCover(item: $launch, onDismiss: afterWorkout) { launch in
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
            StepProgressBar(progress: progress)
                .accessibilityHidden(true)
            Spacer()
            Spacer()
        }
        .padding(.horizontal, Layout.page)
        .frame(maxWidth: .infinity, alignment: .leading)
        .appScreen(.hero)
    }

    private var libraryFile: URL { AppConfig.packsDirectory().appendingPathComponent("core.json") }
    private var libraryIsHere: Bool { FileManager.default.fileExists(atPath: libraryFile.path) }

    /// The bar follows the wait for the library, the only part that takes time.
    private func waitForLibrary() async {
        let steps = Int(Self.longestWait / 0.25)
        for step in 0..<steps {
            if libraryIsHere || Task.isCancelled { return }
            withAnimation(.linear(duration: 0.25)) { progress = 0.1 + 0.8 * Double(step + 1) / Double(steps) }
            try? await Task.sleep(for: .milliseconds(250))
        }
    }

    /// Started without internet and it came back: the page becomes the real one, unless a workout is open. The setup's own
    /// download has given up by then, so this asks again.
    private func switchToLibrary() async {
        guard !libraryIsHere else { return }
        for attempt in 0..<120 {
            try? await Task.sleep(for: .seconds(2))
            if Task.isCancelled { return }
            if attempt % 5 == 4, !libraryIsHere {
                await SportPackInstaller.install(slug: athlete.activeSport?.sportSlug ?? "core", context: modelContext)
                if Task.isCancelled { return }
            }
            if libraryIsHere {
                if launch == nil { read() }
                return
            }
        }
    }

    // MARK: What today is

    private func read() {
        let calendar = Calendar.current, now = Date.now
        let offline = BuiltInPack.installIfNeeded(in: AppConfig.packsDirectory())
        let catalogue = CatalogueLoader.load(from: AppConfig.packsDirectory())
        PlanStore.shared.rebuild(for: athlete, announce: false)

        var facts = FirstWorkoutPage.Facts(hour: calendar.component(.hour, from: now), experience: TodayEngine.experience(of: athlete), place: place)
        facts.offline = offline
        facts.gameDayTitle = SetupWeek.eventDay(language)
        facts.gameTomorrowTitle = SetupWeek.eventTomorrow(language)
        facts.gameToday = TodayEngine.gameOn(athlete, date: now)
        facts.gameTomorrow = calendar.date(byAdding: .day, value: 1, to: now).map { TodayEngine.gameOn(athlete, date: $0) } ?? false
        facts.practiceToday = PracticeSchedule.hasPractice(on: now)

        let pick = training(catalogue)
        workout = pick
        if let pick {
            facts.workout = .init(title: pick.session.title, minutes: pick.session.estimatedMinutes, rightHere: isRightHere(pick.session))
            // The other length, built for real: its minutes are the engine's own.
            let other = alternative(isRightHere(pick.session) ? .gym : .here, catalogue)
            facts.otherMinutes = other.flatMap { $0.estimatedMinutes == pick.session.estimatedMinutes ? nil : $0.estimatedMinutes }
        }
        easy = TodayEngine.trainingHold()?.allowsGentle == false ? nil
            : TodayEngine.workout(.mobility, athlete: athlete, sessions: athlete.sessions, catalogue: catalogue,
                                  context: TodayEngine.modeContext(athlete, catalogue: catalogue), plannedGymDay: false)
        facts.easyMinutes = easy?.estimatedMinutes
        facts.next = nextWorkout(after: now, calendar)
        self.catalogue = catalogue
        page = FirstWorkoutPage.decide(facts)
    }

    /// Today's pick when it is training. Easy movement and rest have their own words on this page.
    private func training(_ catalogue: Catalogue) -> (mode: WorkoutMode, session: GeneratedSession)? {
        guard let pick = TodayEngine.todaysPick(athlete: athlete, week: PlanStore.shared.thisWeek, catalogue: catalogue),
              !pick.session.items.isEmpty else { return nil }
        switch pick.session.decision?.sessionType {
        case .mobility?, .recovery?, .rest?, .primer?: return nil
        default: return pick
        }
    }

    private func isRightHere(_ session: GeneratedSession) -> Bool { session.decision?.starts(.rightHere) ?? false }

    /// The same day in the other place, without leaving a trace.
    private func alternative(_ place: RightHereStore.Place, _ catalogue: Catalogue) -> GeneratedSession? {
        let day = DayKey.of(.now)
        let before = RightHereStore.place(on: day)
        RightHereStore.set(place, on: day)
        defer { RightHereStore.set(before, on: day) }
        return training(catalogue)?.session
    }

    private func nextWorkout(after now: Date, _ calendar: Calendar) -> (day: String, title: String)? {
        for offset in 1...7 {
            guard let date = calendar.date(byAdding: .day, value: offset, to: now) else { continue }
            if let session = PlanStore.shared.planned(on: date), !TodayEngine.gameOn(athlete, date: date) {
                return (TimeText.weekday(date), session.title)
            }
        }
        return nil
    }

    private func swapPlace() {
        guard let workout else { return }
        RightHereStore.set(isRightHere(workout.session) ? .gym : .here, on: DayKey.of(.now))
        showsAll = false
        read()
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
                    if page.action == .start || page.linkAction == .start, let workout {
                        QuestionTitle(page.title, hint: page.card == nil ? page.line : nil)
                        card(page, workout.session)
                        if let row = page.otherRow {
                            RowGroup { PlainRow(title: row) { swapPlace() } }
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
        let middle = session.items.filter { ($0.block ?? .primaryStrength).part == .workout }
        let items = middle.isEmpty ? session.items : middle
        let shown = showsAll ? items : Array(items.prefix(3))
        return AuraCard(.training, focus: .topTrailing) {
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
                VStack(spacing: 0) {
                    ForEach(Array(shown.enumerated()), id: \.offset) { _, item in exercise(item) }
                }
                if items.count > shown.count {
                    let hidden = items.count - shown.count
                    QuietLink(tr("\(hidden) more")) { showsAll = true }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func exercise(_ planned: GeneratedPlannedItem) -> some View {
        let item = catalogue?.item(planned.itemSlug)
        return Button { showing = item } label: {
            HStack(alignment: .firstTextBaseline, spacing: Space.s) {
                Text(verbatim: item?.name ?? planned.itemSlug)
                    .foregroundStyle(AppTheme.ink)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(verbatim: Self.dose(planned.dose))
                    .foregroundStyle(AppTheme.secondaryText)
                    .accessibilityLabel(DoseFormatter.text(planned.dose))
            }
            .font(.body)
            .fixedSize(horizontal: false, vertical: true)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.pressable)
        .disabled(item == nil)
        .accessibilityHint("How to do it")
    }

    /// "2 × 8", "2 × 30 s": short beside a name; VoiceOver reads the whole sentence.
    private static func dose(_ dose: Dose) -> String {
        let sets = dose.sets, seconds = dose.seconds ?? 0
        switch dose.kind {
        case "reps": return "\(sets) × \(dose.reps ?? 0)"
        case "time": return tr("\(sets) × \(seconds) s")
        default: return DoseFormatter.text(dose)
        }
    }

    // MARK: Start, and coming back

    private func act(_ action: FirstWorkoutPage.Action) {
        switch action {
        case .home:
            onFinish()
        case .easy:
            if let easy { open(easy, .mobility) } else { onFinish() }
        case .start:
            guard let workout else { return }
            let kind: WorkoutKind = switch workout.mode {
            case .afterPractice: .afterPractice
            case .gymDay: .gym
            case .mobility: .mobility
            case .travel: .travel
            }
            open(workout.session, kind)
        }
    }

    private func open(_ session: GeneratedSession, _ kind: WorkoutKind) {
        launch = LiveSessionLaunch(planned: session, kind: kind)
    }

    /// A workout was opened, or an answer paused today: Home goes on from there. Closed at the two questions: this page again, with
    /// whatever was told meanwhile left out.
    private func afterWorkout() {
        if !athlete.sessions.isEmpty || TodayEngine.trainingHold() != nil {
            onFinish()
        } else {
            read()
        }
    }
}
