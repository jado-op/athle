import Combine
import SwiftData
import SwiftUI

/// Workout (#40, canon 3.2): today's card — the same card, decision and words as Home — the whole week, and plain rows for
/// everything else. The training is decided once (`TodayEngine.todaysPick`); this page only shows it.
struct WorkoutTabView: View {
    let athlete: Athlete
    let apiClient: APIClient
    let onPlanInputsChanged: () -> Void
    /// This week's plan as it is now, never a copy handed over earlier: a page that closes runs the code it was opened with,
    /// and read the week from before the change ("Rest day" over the stretching that was just accepted).
    private var week: GeneratedWeek? { PlanStore.shared.thisWeek }

    @State private var catalogue = Catalogue()
    /// The day as it stands, read once per change and never per redraw.
    @State private var facts: DayFacts?
    @State private var pick: (mode: WorkoutMode, session: GeneratedSession)?
    @State private var strip: [WeekStripDay] = []
    @State private var nothingFits = false
    @State private var practiceUnknown = false

    /// One page at a time over the tab; the next opens when this one has gone.
    @State private var page: Page?
    /// True until the page has really gone: a page may close itself first and then ask for the next one.
    @State private var pageUp = false
    @State private var nextPage: Page?
    @State private var nextLaunch: LiveSessionLaunch?
    @State private var liveLaunch: LiveSessionLaunch?
    @State private var breathing = false
    @State private var askEnd = false
    @State private var showingPaywall = false
    @State private var paywallNext = false
    @State private var lastTouch: Date?
    @ObservedObject private var navigation = WorkoutNavigation.shared
    @Environment(\.dayDoors) private var doors
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver

    private let minute = Timer.publish(every: 60, on: .main, in: .common).autoconnect()
    private var calendar: Calendar { .current }

    /// Everything that opens over this tab.
    private enum Page: Identifiable {
        case preview(PreviewBox)
        case other, mine, library, skillPlans, gym, equipment
        case week(Date?)
        case day(Date), practice(Date)
        case editor(CustomWorkout, heading: String), share(CustomWorkout)
        case code, practiceDays, games, feelBetter, help, travelTips
        /// Screenshots only: the athlete's way there is Change today.
        case dayChange

        var id: String {
            switch self {
            case .preview(let box): "preview.\(box.id)"
            case .other: "other"
            case .mine: "mine"
            case .library: "library"
            case .skillPlans: "skillPlans"
            case .gym: "gym"
            case .equipment: "equipment"
            case .week: "week"
            case .day(let date): "day.\(DayKey.of(date))"
            case .practice(let date): "practice.\(DayKey.of(date))"
            case .editor(let workout, _): "editor.\(workout.id)"
            case .share(let workout): "share.\(workout.id)"
            case .code: "code"
            case .practiceDays: "practiceDays"
            case .games: "games"
            case .feelBetter: "feelBetter"
            case .help: "help"
            case .travelTips: "travelTips"
            case .dayChange: "dayChange"
            }
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.l) {
                    ProfileButtonBar(name: athlete.displayName, title: AreaNames.workout)
                    if let facts {
                        VStack(alignment: .leading, spacing: Space.s) {
                            PainLine(facts: facts, onUpdate: { doors?.hurts() }, onHead: { doors?.paused() })
                            // What the athlete kept stands over the workout it changed, with the way back (Project 1).
                            DayChangedLine(athlete: athlete, facts: facts)
                            card(facts)
                            DayPills(paused: facts.isPaused, onHurts: { doors?.hurts() }, onChange: { doors?.change() })
                        }
                        weekSection
                        rows(facts)
                    }
                }
                .pageMargins()
                .padding(.top, Space.xs)
                .padding(.bottom, Space.xl)
                .containerRelativeFrame(.horizontal)
            }
            .scrollIndicators(.hidden)
            .simultaneousGesture(TapGesture().onEnded { lastTouch = .now })
            .appScreen(.hero)
            .toolbar(.hidden, for: .navigationBar)
            .task {
                catalogue = CatalogueLoader.load(from: AppConfig.packsDirectory())
                refresh()
                openForScreenshots()
            }
            .onAppear { if !catalogue.itemsBySlug.isEmpty { refresh() } }
            .onChange(of: week) { _, _ in refresh() }
            .onReceive(NotificationCenter.default.publisher(for: WeeklyPlan.inputsChanged)) { _ in refresh() }
            // The exercises arrived while this page was open (a new phone, an update).
            .onReceive(NotificationCenter.default.publisher(for: CatalogueLoader.changed).receive(on: RunLoop.main)) { _ in
                catalogue = CatalogueLoader.load(from: AppConfig.packsDirectory())
                refresh()
            }
            // Back after a night in the background, or open past midnight: today is another day (B009, B103).
            .onChange(of: scenePhase) { _, phase in if phase == .active { refresh() } }
            .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in refresh() }
            .onReceive(minute) { _ in
                // The clock never changes the card under a finger.
                guard page == nil, liveLaunch == nil,
                      NowCardChange.mayShow(byClock: true, secondsSinceTouch: lastTouch.map { Date.now.timeIntervalSince($0) }, voiceOverOnCard: voiceOver) else { return }
                refresh()
            }
            .sheet(item: $page, onDismiss: afterPage) { page in view(page) }
            .sheet(isPresented: $navigation.showingCalendar, onDismiss: refresh) {
                ProgressTabView(athlete: athlete, onPlanInputsChanged: onPlanInputsChanged)
            }
            .proFeature(isPresented: $showingPaywall, athlete: athlete, feature: .myWorkouts)
            .fullScreenCover(item: $liveLaunch, onDismiss: refresh) { launch in
                GuardedLiveSession(athlete: athlete, apiClient: apiClient, planned: launch.planned, kind: launch.kind, resuming: launch.resuming)
            }
            .fullScreenCover(isPresented: $breathing) { BreathingView() }
            .confirmationDialog(AppLanguage.t("End this workout?"), isPresented: $askEnd, titleVisibility: .visible) {
                Button("End it here") { endOpenWorkout() }
                Button("Keep going", role: .cancel) {}
            } message: {
                Text("What you did stays saved.")
            }
            .closesForRoutes {
                nextPage = nil
                nextLaunch = nil
                page = nil
                navigation.showingCalendar = false
                askEnd = false
            }
        }
    }

    // MARK: - The card

    @ViewBuilder
    private func card(_ facts: DayFacts) -> some View {
        if nothingFits {
            AuraCard(.calm, focus: UnitPoint(x: 0.85, y: 0.15), radius: 200) {
                VStack(alignment: .leading, spacing: Space.s) {
                    Text("Nothing fits your equipment")
                        .scaledFont(size: 32, weight: .regular, relativeTo: .largeTitle)
                        .tracking(-0.6)
                        .foregroundStyle(AppTheme.ink)
                        .accessibilityAddTraits(.isHeader)
                    Text("Add what you have, or train without any.")
                        .font(.body)
                        .foregroundStyle(AppTheme.secondaryText)
                    Button { open(.equipment) } label: { Text("Add equipment").frame(maxWidth: .infinity) }
                        .buttonStyle(.primary)
                    QuietLink("Train without equipment") { preview(.travel) }
                }
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        } else {
            NowCardView(card: NowCard.forWorkoutTab(facts), perform: perform)
        }
    }

    private func perform(_ action: NowCard.Action) {
        if NowCardActions.perform(action, athlete: athlete, context: modelContext) {
            refresh()
            return
        }
        switch action {
        case .start:
            if let pick, !pick.session.items.isEmpty { liveLaunch = LiveSessionLaunch(planned: pick.session, kind: Self.kind(pick.mode)) }
        case .seeExercises:
            if let pick { open(.preview(box(pick.session, mode: pick.mode))) }
        case .startCoach:
            if let coach = coachWorkout { liveLaunch = LiveSessionLaunch(planned: coach.session, kind: .coach) }
        case .seeCoachWorkout:
            if let coach = coachWorkout { open(.preview(coach)) }
        case .continueWorkout: continueWorkout()
        case .endWorkout: askEnd = true
        case .wantMore: open(.other)
        case .getReady: breathing = true
        case .addGameTime, .rateGame: open(.games)
        case .feelBetter: open(.feelBetter)
        case .whenToGetHelp: open(.help)
        case .travelTips: open(.travelTips)
        case .headInjury: doors?.paused()
        case .easyMovement: preview(.mobility)
        case .loadExercises: Task { await loadExercises() }
        case .seeWeek: open(.week(nil))
        case .seeTrained: open(.day(.now))
        // Home's questions: this tab never shows them.
        default: break
        }
    }

    private var openWorkout: Session? {
        DayFactsBuilder.openSession(athlete.sessions.filter { calendar.isDateInToday($0.startedAt) })
    }

    /// The workout as it was when the app closed; from before it was kept, today's plan if it still fits (as on Home).
    private func continueWorkout() {
        guard let open = openWorkout else { refresh(); return }
        let logged = Set(open.sets.map(\.itemSlug))
        let today = pick?.session
        let plan = OpenWorkoutStore.load(sessionID: open.clientId)?.planned(on: open.startedAt)
            ?? today.flatMap { logged.isSubset(of: Set($0.items.map(\.itemSlug))) ? $0 : nil }
        liveLaunch = LiveSessionLaunch(planned: plan, kind: SessionKinds.kind(of: open.clientId), resuming: open)
    }

    private func endOpenWorkout() {
        if let open = openWorkout { try? SessionLogger(modelContext: modelContext).close(open) }
        NotificationCenter.default.post(name: WeeklyPlan.inputsChanged, object: nil)
        refresh()
    }

    private var coachWorkout: PreviewBox? {
        let today = athlete.sessions.filter { calendar.isDateInToday($0.startedAt) }
        guard let assignment = DayFactsBuilder.openAssignment(today: today) else { return nil }
        let from = assignment.teamName.map { tr("From your coach, \($0).") } ?? tr("From your coach.")
        return PreviewBox(session: CoachAssignments.session(assignment, catalogue: catalogue), kind: .coach, coach: from, coachNote: assignment.note)
    }

    private func loadExercises() async {
        guard let slug = athlete.activeSport?.sportSlug else { return }
        await SportPackInstaller.install(slug: slug, context: modelContext)
        catalogue = CatalogueLoader.load(from: AppConfig.packsDirectory())
        onPlanInputsChanged()
        refresh()
    }

    // MARK: - The week

    private var weekSection: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            // Very large text: under each other instead of a word broken in two.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: Space.s) {
                    weekTitle
                    Spacer(minLength: Space.xs)
                    calendarLink
                }
                VStack(alignment: .leading, spacing: 0) {
                    weekTitle
                    calendarLink
                }
            }
            WeekStrip(days: strip, sport: athlete.activeSport?.sportSlug) { open(.day($0)) }
            if let next = WeekStripDay.next(PlanStore.shared.record?.days ?? [], after: .now, calendar: calendar) {
                PlainRow(title: tr("Next: \(WeekStrip.weekday(next.date, .wide)) · \(next.title)")) { open(.day(next.date)) }
                // Only about the day named above it; every other day says it on its own page.
                if let line = facts?.painAheadLine(on: calendar.startOfDay(for: next.date)) {
                    Text(verbatim: line).font(.footnote).foregroundStyle(AppTheme.secondaryText).fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("week.painAhead")
                }
            }
            if let week, Deload.isDeloadWeek(weekStart: week.weekStart, anchor: athlete.createdAt, phase: week.phase) {
                Text("A lighter week, on purpose.").font(.footnote).foregroundStyle(AppTheme.secondaryText)
            }
        }
    }

    private var weekTitle: some View {
        Text("This week")
            .scaledFont(size: 20, weight: .medium, relativeTo: .title3)
            .foregroundStyle(AppTheme.ink)
            .accessibilityAddTraits(.isHeader)
    }

    private var calendarLink: some View {
        Button { navigation.showingCalendar = true } label: {
            HStack(spacing: Space.xxs) {
                Text("Calendar")
                Image(systemName: "chevron.right").font(.footnote.weight(.medium)).accessibilityHidden(true)
            }
            .font(.body)
            .foregroundStyle(AppTheme.secondaryText)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.pressable)
        .accessibilityIdentifier("workout.calendar")
    }

    private func items(on date: Date) -> [TrainingCalendar.Item] {
        source.items(on: date)
    }

    private var source: CalendarSource {
        CalendarSource(athlete: athlete, sessions: athlete.countedSessions, week: week, catalogue: catalogue, calendar: calendar,
                       ahead: PlanStore.shared.weeks.flatMap(\.sessions))
    }

    /// The workout a day opens: today's is the card's own; another day's, the week plan's (never on a past day).
    private func plannedWorkout(on date: Date) -> PreviewBox? {
        guard items(on: date).contains(where: { $0.kind == .workout && $0.state == .planned }) else { return nil }
        if calendar.isDateInToday(date) { return pick.map { box($0.session, mode: $0.mode) } }
        guard let planned = PlanStore.shared.planned(on: date, calendar: calendar) ?? week?.sessions.first(where: { calendar.isDate($0.date, inSameDayAs: date) })
        else { return nil }
        // Built in place of their own version for that day: an edit here changes this workout, not the saved one.
        return PreviewBox(session: planned, kind: .gym, slot: planned.explanation?.ownIsSetAside == true ? nil : planned.slot.map { PlanSlot.gym($0) })
    }

    // MARK: - The rows

    private func rows(_ facts: DayFacts) -> some View {
        VStack(alignment: .leading, spacing: Space.s) {
            if facts.isHeld {
                Text("Workouts are back when you are.")
                    .font(.body)
                    .foregroundStyle(AppTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            RowGroup {
                if practiceUnknown {
                    PlainRow(title: "When do you practice?", value: AppLanguage.t("Add")) { open(.practiceDays) }
                    hairline
                }
                PlainRow(title: "Change your week") { open(.week(nil)) }
                hairline
                // Nothing may start: looking at exercises, the week and the calendar stays (F121).
                if !facts.isHeld {
                    PlainRow(title: "Train something else") { open(.other) }
                    hairline
                }
                PlainRow(title: "My workouts") { open(.mine) }
                hairline
                PlainRow(title: "Exercises") { open(.library) }
            }
            if !facts.isHeld { PushUpRow() }
        }
    }

    private var hairline: some View { Rectangle().fill(AppTheme.hairline).frame(height: 1) }

    // MARK: - Pages over the tab

    private func open(_ next: Page) {
        // One sheet closes before the next opens.
        if pageUp {
            nextPage = next
            page = nil
        } else {
            pageUp = true
            page = next
        }
    }

    private func launch(_ next: LiveSessionLaunch) {
        if pageUp {
            nextLaunch = next
            page = nil
        } else {
            liveLaunch = next
        }
    }

    private func afterPage() {
        pageUp = false
        refresh()
        if let next = nextLaunch {
            nextLaunch = nil
            nextPage = nil
            liveLaunch = next
        } else if let next = nextPage {
            nextPage = nil
            open(next)
        }
        if paywallNext {
            paywallNext = false
            showingPaywall = true
        }
    }

    @ViewBuilder
    private func view(_ page: Page) -> some View {
        switch page {
        case .preview(let box):
            SessionPreviewSheet(session: box.session, catalogue: catalogue, slot: box.slot, coach: box.coach, coachNote: box.coachNote,
                                onEdit: mine(box).map { mine in { open(.editor(mine, heading: "Change workout")) } },
                                onShare: mine(box).map { mine in { open(.share(mine)) } }) { session in
                launch(LiveSessionLaunch(planned: session, kind: box.kind))
            }
        case .other: otherTraining
        case .mine: MyWorkoutsSheet(catalogue: catalogue, onPick: pickMine)
        case .library: LibraryView(athlete: athlete)
        case .skillPlans: ImproveView(athlete: athlete, apiClient: apiClient, onPlanInputsChanged: onPlanInputsChanged)
        case .gym:
            GymSetupView(athlete: athlete, catalogue: catalogue,
                         onStart: { launch(LiveSessionLaunch(planned: $0, kind: .gym)) },
                         onPreview: { open(.preview(PreviewBox(session: $0, kind: .gym))) })
        case .equipment: EquipmentEditorSheet(athlete: athlete, onSaved: onPlanInputsChanged)
        case .week(let day): WeekBendView(athlete: athlete, opening: day)
        case .day(let date): daySheet(date)
        case .practice(let date): PracticeLogSheet(athlete: athlete, date: date)
        case .editor(let workout, let heading):
            WorkoutEditorView(heading: heading, workout: workout, sportSlug: athlete.activeSport?.sportSlug) { saved in
                MyWorkoutsStore.upsert(saved)
                open(.mine)
            }
        case .share(let workout):
            ShareWorkoutSheet(workout: workout, athlete: athlete) { code in
                guard var mine = MyWorkoutsStore.load().first(where: { $0.id == workout.id }) else { return }
                mine.shareCode = code
                MyWorkoutsStore.upsert(mine)
            }
        case .code:
            SharedWorkoutSheet(onSaved: { MyWorkoutsStore.upsert($0) },
                               onStart: { launch(LiveSessionLaunch(planned: $0.session(date: .now, catalogue: catalogue), kind: .gym)) })
        case .practiceDays: ScheduleSheet(athlete: athlete, onChanged: onPlanInputsChanged)
        case .games: CompetitionHubView(athlete: athlete, onChanged: onPlanInputsChanged)
        case .feelBetter: FeelBetterSheet(onDone: { _ in refresh() })
        case .help: SafetyCenterView()
        case .dayChange: DayChangeView(athlete: athlete)
        case .travelTips: TournamentModeView(onHotelWorkout: { preview(.travel) })
        }
    }

    private func daySheet(_ date: Date) -> some View {
        let isPast = calendar.startOfDay(for: date) < calendar.startOfDay(for: .now)
        let ahead = calendar.dateComponents([.day], from: calendar.startOfDay(for: .now), to: calendar.startOfDay(for: date)).day ?? 0
        let workout = plannedWorkout(on: date)
        return WorkoutDaySheet(athlete: athlete, date: date, items: items(on: date), painAhead: facts?.painAheadLine(on: calendar.startOfDay(for: date)),
                               onExercises: workout.map { box in { open(.preview(box)) } },
                               onChange: isPast || ahead > 6 ? nil : { open(.week(date)) },
                               onPractice: { open(.practice(date)) })
    }

    // MARK: Train something else

    private var otherTraining: some View {
        let hold = TodayEngine.trainingHold()
        let kinds = OtherTraining.rows(held: hold.map { !$0.allowsGentle } ?? false, gentleOnly: hold?.allowsGentle ?? false)
        let rows = kinds.map { kind -> OtherTrainingSheet.Row in
            switch kind {
            case .afterPractice, .stretching, .noEquipment:
                let session = Self.mode(kind).flatMap { build($0) }
                return .init(kind: kind, minutes: session?.knownMinutes, closed: session?.knownMinutes == nil)
            default: return .init(kind: kind)
            }
        }
        let easy = hold != nil || !(facts?.games.isEmpty ?? true) || facts?.isJustBack == true
        return OtherTrainingSheet(rows: rows, drills: hold == nil ? drills : [],
                                  line: OtherTraining.line(pain: facts?.pain.any ?? false, trained: facts?.workoutDone ?? false), easyDay: easy,
                                  afterPractice: SportLanguage.of(athlete.activeSport?.sportSlug, format: athlete.activeSport?.formatSlug).afterPractice) { choice in
            switch choice {
            case .gym: open(.gym)
            case .mode(let mode): preview(mode)
            case .skillPlans: open(.skillPlans)
            case .drills(let session): open(.preview(PreviewBox(session: session)))
            case .own: newWorkout()
            }
        }
    }

    private static func mode(_ kind: OtherTraining) -> WorkoutMode? {
        switch kind {
        case .afterPractice: .afterPractice
        case .stretching: .mobility
        case .noEquipment: .travel
        default: nil
        }
    }

    /// Today's drills from saved skill plans.
    private var drills: [SkillPlanDay] {
        catalogue.itemsBySlug.isEmpty ? [] : SavedSkillPlans.days(on: .now, athlete: athlete, catalogue: catalogue)
    }

    /// A workout of this kind for today: today's own when it is this kind, else the engine builds it on its own.
    private func build(_ mode: WorkoutMode) -> GeneratedSession? {
        if let pick, pick.mode == mode, mode != .mobility { return pick.session }
        let plannedGymDay = week?.sessions.contains { calendar.isDateInToday($0.date) } ?? false
        let session = TodayEngine.workout(mode, athlete: athlete, sessions: athlete.sessions, catalogue: catalogue,
                                          context: TodayEngine.modeContext(athlete, catalogue: catalogue), plannedGymDay: plannedGymDay)
        return session.map { $0.decision != nil ? $0 : TodaysPain.apply($0, athlete: athlete, catalogue: catalogue) }
    }

    private func preview(_ mode: WorkoutMode) {
        guard let session = build(mode) else { return }
        open(.preview(box(session, mode: mode)))
    }

    private func box(_ session: GeneratedSession, mode: WorkoutMode) -> PreviewBox {
        let slot: PlanSlot? = if session.explanation?.ownIsSetAside == true {
            // Built in place of their own version: an edit here never overwrites the saved one.
            nil
        } else if mode == .gymDay {
            (session.slot ?? week?.sessions.first { calendar.isDateInToday($0.date) }?.slot).map { PlanSlot.gym($0) }
        } else {
            .mode(mode)
        }
        return PreviewBox(session: session, kind: Self.kind(mode), slot: slot)
    }

    private static func kind(_ mode: WorkoutMode) -> WorkoutKind {
        switch mode {
        case .afterPractice: .afterPractice
        case .gymDay: .gym
        case .mobility: .mobility
        case .travel: .travel
        }
    }

    // MARK: My workouts

    private func mine(_ box: PreviewBox) -> CustomWorkout? {
        box.myWorkoutID.flatMap { id in MyWorkoutsStore.load().first { $0.id == id } }
    }

    private func pickMine(_ choice: MyWorkoutsSheet.Choice) {
        switch choice {
        case .open(let workout):
            open(.preview(PreviewBox(session: workout.session(date: .now, catalogue: catalogue), kind: .gym, myWorkoutID: workout.id)))
        case .edit(let workout): open(.editor(workout, heading: "Change workout"))
        case .share(let workout): open(.share(workout))
        case .new: newWorkout()
        case .code: open(.code)
        case .planned(let slot):
            guard let workout = PlanCustomizationStore.load().workout(for: slot) else { return }
            var day = Date.now
            var index: Int?
            var kind = WorkoutKind.gym
            switch slot {
            case .mode(let mode): kind = Self.kind(mode)
            case .gym(let own):
                index = own
                day = PlanStore.shared.weeks.flatMap(\.sessions).first { $0.slot == own && $0.date >= calendar.startOfDay(for: .now) }?.date ?? .now
            }
            open(.preview(PreviewBox(session: workout.session(date: day, catalogue: catalogue, slot: index), kind: kind, slot: slot)))
        }
    }

    private func newWorkout() {
        guard ProGate.canKeepAnotherWorkout(isPro: ProAccess.isPro, myWorkoutCount: MyWorkoutsStore.load().count) else {
            if pageUp { paywallNext = true; page = nil } else { showingPaywall = true }
            return
        }
        open(.editor(CustomWorkout(title: AppLanguage.t("My workout"), items: []), heading: "New workout"))
    }

    // MARK: - Reading the day

    private func refresh() {
        let today = catalogue.itemsBySlug.isEmpty ? nil : TodayEngine.todaysPick(athlete: athlete, week: week, catalogue: catalogue)
        let now = DayFactsBuilder.build(athlete: athlete, week: week, catalogue: catalogue, pick: today)
        let source = self.source
        pick = today
        facts = now
        strip = WeekStripDay.week(now: .now, joined: TodayEngine.joinDay(athlete, calendar: calendar), calendar: calendar) { source.items(on: $0) }
        practiceUnknown = !PracticeSchedule.isSet
        // Not even easy movement can be built on a day the week has a workout: the equipment, nothing else.
        let planned = week?.sessions.contains { calendar.isDateInToday($0.date) } ?? false
        nothingFits = now.exercisesLoaded && planned && today == nil && now.easyMinutes == nil && !now.isHeld && !now.pain.any && !now.workoutDone
            && !now.enoughForToday && !now.cantTrain && now.games.isEmpty && now.open == nil && now.coach == nil && now.status == .normal
    }

    /// `-tab workout -sheet gym|live|liveGym|preview|week|other|mine|day`.
    private func openForScreenshots() {
        guard DemoData.initialTab == .workout, page == nil, liveLaunch == nil else { return }
        switch DemoData.initialSheet {
        case "gym": open(.gym)
        case "week": open(.week(nil))
        case "other": open(.other)
        case "mine": open(.mine)
        case "day": open(.day(.now))
        case "changeToday": doors?.change()
        case "dayChange", "dayPreview": open(.dayChange)
        case "preview": if let pick { open(.preview(box(pick.session, mode: pick.mode))) }
        case "live":
            if let session = TodayEngine.session(.gymDevelopment, athlete: athlete, sessions: athlete.sessions, catalogue: catalogue, plannedGymDay: true) {
                liveLaunch = LiveSessionLaunch(planned: session, kind: .gym)
            }
        case "liveGym":
            // The hour for the upper body from the gym page. The planner still decides: on a practice day it is less than half of that.
            if let session = TodayEngine.gymPreview(.init(focus: .upper, length: .standard), athlete: athlete, catalogue: catalogue) {
                liveLaunch = LiveSessionLaunch(planned: session, kind: .gym)
            }
        default: break
        }
    }
}
