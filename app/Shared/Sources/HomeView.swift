import Accessibility
import Combine
import SwiftData
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// Home (#40, canon 3.1): one page. The one card says what is on now, two buttons stand under it every day, then today's
/// list, what comes next and at most one message. The day is worked out once (`DayFactsBuilder`), the card is `NowCard`,
/// the list `HomeList`; this page only shows them and opens what a tap asks for.
struct HomeView: View {
    let athlete: Athlete
    let apiClient: APIClient
    @Binding var selectedTab: AppTab
    let onPlanInputsChanged: () -> Void
    /// This week's plan as it is now, never a copy handed over earlier: a page that closes runs the code it was opened with,
    /// and read the week from before the change ("Rest day" over the stretching that was just accepted).
    private var week: GeneratedWeek? { PlanStore.shared.thisWeek }

    @Query(sort: \Session.startedAt, order: .reverse) private var allSessions: [Session]
    @AppStorage(CampusProgress.learnedKey) private var campusLearnedRaw = ""
    @State private var catalogue = Catalogue()

    // The day as it stands, read once per change and never per redraw.
    @State private var facts: DayFacts?
    @State private var factsDay = ""
    /// The last reading had this week's plan and the exercises: without them the first full one would look like a change.
    @State private var readWithPlan = false
    @State private var pick: (mode: WorkoutMode, session: GeneratedSession)?
    @State private var history: GymHistory?
    @State private var extras = HomeExtras()
    @State private var skillSessions: [String: GeneratedSession] = [:]
    /// What the last answer changed, once, under the card.
    @State private var note: String?
    /// The change kept last: its own line under the card says what it did (`DayChangedLine`), so the note doesn't say it again.
    @State private var keptChange: UUID?
    /// After the one-tap morning, for a few seconds.
    @State private var undo: OneTapUndo?
    /// The first time the one-tap morning is offered, one line says so.
    @State private var oneTapIsNew = false

    // Messages.
    @State private var waiting: Set<HomeMessage> = []
    @State private var offeredToday: HomeMessage?
    @State private var watchAsk: WatchAsk?
    /// "No" to "Was it practice?": the same workout is only asked about pain then.
    @State private var notPractice: Set<String> = []
    /// "Yes, something hurts": the question stays until a place is reported, so a closed page never loses the answer.
    @State private var watchHurts = false
    @State private var lowEnergy: LowEnergyWarning?
    @State private var letter: TwinLetter?
    @State private var practiceToAsk: Date?
    @State private var routineOffer: Set<Int> = []
    @State private var weekReviewDue: Date?
    #if os(iOS) && !APP_EXTENSION
    /// Reps missing twice in a row at one weight: "What was it?", once and skippable (`LiftQuestion`).
    @State private var liftAsk: LiftQuestion.Ask?
    @State private var seasonOffer: NextSeason.Offer?
    #endif
    @State private var showsAllMessages = false
    @State private var showsAllRows = false
    @State private var practiceOpen = false
    @State private var remindersBlocked = false

    /// One page at a time over the tab; the next opens when this one has gone.
    @State private var page: Page?
    @State private var pageUp = false
    @State private var nextPage: Page?
    @State private var nextLaunch: LiveSessionLaunch?
    /// Picked in search: carried out once the search has closed.
    @State private var pendingSearch: AppSearchTarget?
    @State private var liveLaunch: LiveSessionLaunch?
    @State private var breathing = false
    @State private var askEnd = false
    @State private var proFeature: ProFeature?
    @State private var showingUpgrade = false
    @State private var lastTouch: Date?

    @Environment(\.dayDoors) private var doors
    @Environment(\.modelContext) private var modelContext
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    #if os(iOS)
    @Environment(\.horizontalSizeClass) private var sizeClass
    #endif

    private let minute = Timer.publish(every: 60, on: .main, in: .common).autoconnect()
    private var calendar: Calendar { .current }
    private var words: SportLanguage { SportLanguage.of(athlete.activeSport?.sportSlug, format: athlete.activeSport?.formatSlug) }

    /// Everything that opens over Home.
    private enum Page: Identifiable {
        case checkIn, evening, pain, feelBetter, help, schedule, reminders, health, account, history, season, travelTips, search, tell, widgetSteps, nextSeason
        case hub(CompetitionHubFocus)
        case week(Date?), day(Date), practice(Date)
        case preview(PreviewBox)
        case finished(Session), check(Session, WorkoutCheckSheet.Step), editLog(Session)
        case weekReview(WeekReviewContent)
        /// A page search leads to (`searchView`).
        case found(AppSearchTarget)

        var id: String {
            switch self {
            case .checkIn: "checkIn"
            case .evening: "evening"
            case .pain: "pain"
            case .feelBetter: "feelBetter"
            case .help: "help"
            case .schedule: "schedule"
            case .reminders: "reminders"
            case .health: "health"
            case .account: "account"
            case .history: "history"
            case .season: "season"
            case .travelTips: "travelTips"
            case .search: "search"
            case .tell: "tell"
            case .widgetSteps: "widgetSteps"
            case .nextSeason: "nextSeason"
            case .hub: "hub"
            case .week: "week"
            case .day(let date): "day.\(DayKey.of(date))"
            case .practice(let date): "practice.\(DayKey.of(date))"
            case .preview(let box): "preview.\(box.id)"
            case .finished(let session): "finished.\(session.clientId)"
            case .check(let session, _): "check.\(session.clientId)"
            case .editLog(let session): "edit.\(session.clientId)"
            case .weekReview: "weekReview"
            case .found: "found"
            }
        }
    }

    /// The watch workout the message asks about. No session: it became practice, only the pain question is left.
    private struct WatchAsk: Equatable {
        var sessionID: String?
        var activity: String
        var minutes: Int
        var practice: Bool
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.l) {
                    TabTopBar(name: athlete.displayName, title: AreaNames.home)
                        .environment(\.topBarAction, TopBarAction { answer($0) })
                    if let facts {
                        top(facts)
                        lower(facts)
                    } else {
                        ProgressView().frame(maxWidth: .infinity, minHeight: 200)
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
            .modifier(HomeSignals(refresh: { refresh() }, tick: tick, learned: { refreshMessages() }, route: takeRoute, minute: minute))
            .task {
                refresh()
                openForScreenshots()
                takeRoute()
                takeSearch()
                readLastNight()
            }
            .onAppear { if facts != nil { refresh() } }
            .onChange(of: selectedTab) { _, tab in if tab == .today { refresh() } }
            .onChange(of: week) { _, _ in refresh() }
            .onChange(of: allSessions.count) { _, _ in refresh() }
            .onChange(of: LiveUpdates.shared.tick) { refresh() }
            // Back after a night in the background: today is another day, and last night may have arrived.
            .onChange(of: scenePhase) { _, phase in
                guard phase == .active else { return }
                refresh()
                takeRoute()
                readLastNight()
            }
            .onReceive(TopBarRoute.shared.$pending) { if $0 != nil { takeSearch() } }
            .sheet(item: $page, onDismiss: afterPage) { page in view(page) }
            .fullScreenCover(item: $liveLaunch, onDismiss: { refresh() }) { launch in
                GuardedLiveSession(athlete: athlete, apiClient: apiClient, planned: launch.planned, kind: launch.kind, resuming: launch.resuming)
            }
            .fullScreenCover(isPresented: $breathing) { BreathingView() }
            .confirmationDialog(AppLanguage.t("End this workout?"), isPresented: $askEnd, titleVisibility: .visible) {
                Button("End it here") { endOpenWorkout() }
                Button("Keep going", role: .cancel) {}
            } message: {
                Text("What you did stays saved.")
            }
            .alert("Messages are off for ATHLE.", isPresented: $remindersBlocked) {
                Button("Open Settings") { openNotificationSettings() }
                Button("Not now", role: .cancel) {}
            } message: {
                Text("Turn them on in Settings, then tap Yes again.")
            }
            .proFeature(item: $proFeature, athlete: athlete)
            .proPaywall(isPresented: $showingUpgrade, athlete: athlete, feature: .multipleSports)
            .closesForRoutes {
                nextPage = nil
                nextLaunch = nil
                pendingSearch = nil
                page = nil
                askEnd = false
                remindersBlocked = false
                proFeature = nil
                showingUpgrade = false
            }
        }
    }

    // MARK: - The card and its two buttons

    @ViewBuilder
    private func top(_ facts: DayFacts) -> some View {
        VStack(alignment: .leading, spacing: Space.s) {
            PainLine(facts: facts, onUpdate: { open(.pain) }, onHead: { undo = nil; doors?.paused() })
            // Only somebody with two or more sports needs it here; everybody has it in Me.
            if athlete.sports.count > 1 { SportSwitcher(athlete: athlete, onChanged: onPlanInputsChanged) }
            NowCardView(card: NowCard.decide(facts), meta: meta(facts), perform: perform)
            DayChangedLine(athlete: athlete, facts: facts)
            if undo != nil { SavedUndoLine(onUndo: takeBack).transition(.opacity) }
            if let note = note ?? (oneTapIsNew ? tr("New: a normal day is one tap now.") : nil) {
                Text(verbatim: note)
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, Space.xs)
                    .transition(.opacity)
                    .accessibilityIdentifier("home.note")
            }
            // Undo puts the morning's answers back: never over something told after them.
            DayPills(paused: facts.isPaused, onHurts: { undo = nil; doors?.hurts() }, onChange: { undo = nil; doors?.change() })
        }
    }

    /// "Mon, Dec 21 · Hi Maya", or "Mon, Dec 21 · Game tomorrow".
    private func meta(_ facts: DayFacts) -> String {
        let date = TimeText.formatted(.now, template: "EEEdMMM", calendar: calendar)
        return facts.cardMeta(date: date, name: athlete.displayName?.split(separator: " ").first.map(String.init))
    }

    private func perform(_ action: NowCard.Action) {
        let before = action == .normalDay ? OneTapUndo() : nil
        undo = nil
        if NowCardActions.perform(action, athlete: athlete, context: modelContext) {
            refresh()
            if let before { offerUndo(before) }
            return
        }
        switch action {
        // Offered a moment ago, but pain or an illness was told in between: the questions, never a dead button.
        case .checkIn, .somethingDifferent, .normalDay: open(.checkIn)
        case .start:
            if let pick, !pick.session.items.isEmpty { launch(LiveSessionLaunch(planned: pick.session, kind: Self.kind(pick.mode))) }
        case .seeExercises:
            if let pick { open(.preview(box(pick.session, mode: pick.mode))) }
        case .startCoach:
            if let coach = coachWorkout { launch(LiveSessionLaunch(planned: coach.session, kind: .coach)) }
        case .seeCoachWorkout:
            if let coach = coachWorkout { open(.preview(coach)) }
        case .continueWorkout: continueWorkout()
        case .endWorkout: askEnd = true
        case .wantMore: selectedTab = .workout
        case .getReady: breathing = true
        case .addGameTime, .rateGame: open(.hub(.overview))
        case .evening, .yesterdayEvening: open(.evening)
        case .feelBetter: open(.feelBetter)
        case .whenToGetHelp: open(.help)
        case .headInjury: doors?.paused()
        case .easyMovement: preview(.mobility)
        case .travelTips: open(.travelTips)
        case .loadExercises: Task { await loadExercises() }
        case .seeWeek: open(.week(nil))
        case .seeTrained: open(.day(.now))
        // Saved above; an open workout that is gone already only needs the page read again.
        default: refresh()
        }
    }

    /// Six seconds; with VoiceOver long enough to get there.
    private func offerUndo(_ step: OneTapUndo) {
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) { undo = step }
        Task {
            try? await Task.sleep(for: .seconds(voiceOver ? 20 : 6))
            if undo == step { withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) { undo = nil } }
        }
    }

    private func takeBack() {
        guard let step = undo else { return }
        undo = nil
        if step.run(athlete, context: modelContext) {
            refresh()
            note = nil
        } else {
            open(.checkIn)
        }
    }

    private var openWorkout: Session? {
        DayFactsBuilder.openSession(athlete.sessions, calendar: calendar)
    }

    /// The workout as it was when the app closed; from before it was kept, today's plan if it still fits.
    private func continueWorkout() {
        guard let open = openWorkout else { refresh(); return }
        let logged = Set(open.sets.map(\.itemSlug))
        let today = pick?.session
        let plan = OpenWorkoutStore.load(sessionID: open.clientId)?.planned(on: open.startedAt)
            ?? today.flatMap { logged.isSubset(of: Set($0.items.map(\.itemSlug))) ? $0 : nil }
        launch(LiveSessionLaunch(planned: plan, kind: SessionKinds.kind(of: open.clientId), resuming: open))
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

    // MARK: - Below the card

    /// Below each other on a phone; on iPad "Next" and the message stand beside the list.
    @ViewBuilder
    private func lower(_ facts: DayFacts) -> some View {
        if isWide {
            HStack(alignment: .top, spacing: Space.l) {
                today(facts).frame(maxWidth: .infinity, alignment: .topLeading)
                VStack(alignment: .leading, spacing: Space.l) { next(facts); messages }
                    .frame(maxWidth: .infinity, alignment: .topLeading)
            }
        } else {
            today(facts)
            next(facts)
            messages
        }
    }

    private var isWide: Bool {
        #if os(iOS)
        sizeClass == .regular && !typeSize.isAccessibilitySize
        #else
        false
        #endif
    }

    @ViewBuilder
    private func today(_ facts: DayFacts) -> some View {
        let list = HomeList.make(facts, card: NowCard.decide(facts), extras: extras)
        let rows = list.rows(open: showsAllRows)
        if !list.isEmpty || facts.bodyLine != nil {
            VStack(alignment: .leading, spacing: Space.s) {
                if !list.isEmpty {
                    HomeLabel("Today")
                    RowGroup {
                        ForEach(rows) { row in
                            if row.kind != rows.first?.kind { HomeRule() }
                            rowView(row, facts, marks: rows.contains { $0.done || $0.isPlanned })
                        }
                        if list.hidden > 0 {
                            HomeRule()
                            PlainRow(title: showsAllRows ? AppLanguage.t("Show less") : tr("Show \(list.hidden) more"), opens: false) {
                                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) { showsAllRows.toggle() }
                            }
                            .accessibilityIdentifier("home.more")
                        }
                    }
                    .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: rows.map(\.id))
                }
                // Only real values; the numbers behind them are one tap away.
                if let line = facts.bodyLine {
                    RowGroup { PlainRow(title: line) { selectedTab = .academy } }
                        .accessibilityIdentifier("home.body")
                }
            }
        }
    }

    @ViewBuilder
    private func rowView(_ row: HomeRow, _ facts: DayFacts, marks: Bool) -> some View {
        if row.kind == .practice, !row.done {
            HomePracticeRow(row: row, facts: facts, isOpen: $practiceOpen, onTime: { open(.schedule) }, perform: perform)
        } else {
            PlainRow(title: row.title, value: row.value, mark: row.done ? .done : row.isPlanned ? .open : marks ? .blank : .none) { openRow(row.kind) }
                .accessibilityIdentifier("home.row")
        }
    }

    private func openRow(_ kind: HomeRow.Kind) {
        switch kind {
        case .checkIn: open(.checkIn)
        case .practice: open(.practice(.now))
        case .game: open(.hub(.overview))
        case .coach: perform(.seeCoachWorkout)
        case .workout: perform(.seeExercises)
        case .finished(let id):
            if let session = athlete.sessions.first(where: { $0.clientId == id }) { open(.finished(session)) }
        case .skill(let id):
            if let session = skillSessions[id] { open(.preview(PreviewBox(session: session))) }
        case .easyMovement: preview(.mobility)
        case .lesson(let id):
            CampusLaunch.shared.pendingLessonID = id
            selectedTab = .campus
        case .read(let id):
            AcademyNavigation.shared.page = .twin
            AcademyNavigation.shared.pendingBriefingID = id
            selectedTab = .academy
        case .questions:
            AcademyNavigation.shared.page = .twin
            AcademyNavigation.shared.pendingInterview = true
            selectedTab = .academy
        case .practiceDays: open(.schedule)
        case .season: open(.season)
        case .evening: open(.evening)
        }
    }

    // MARK: - Next

    @ViewBuilder
    private func next(_ facts: DayFacts) -> some View {
        // While training is paused nothing here may lead into it.
        if !facts.isPaused {
            VStack(alignment: .leading, spacing: Space.s) {
                #if os(iOS)
                if LivingWeekFeature.isEnabled {
                    // The week from the setup, carried on: a day opens the same day sheet as everywhere.
                    HomeLabel("Your week")
                    LivingWeekView(days: LivingHome.days(athlete), language: facts.words, sport: athlete.activeSport?.sportSlug, small: true, isPlanned: true, onTap: { open(.day($0)) })
                } else {
                    HomeLabel("Next")
                }
                #else
                HomeLabel("Next")
                #endif
                RowGroup {
                    PlainRow(title: "Tomorrow", value: tomorrow(facts)) {
                        open(.day(calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: .now)) ?? .now))
                    }
                    .accessibilityIdentifier("home.tomorrow")
                    HomeRule()
                    let game = nextGame
                    PlainRow(title: NowCard.sentence(tr("Next \(NowCard.inside(facts.words.Event))")),
                             value: game.map { nextGameDay($0.date) } ?? AppLanguage.t("Add")) {
                        open(.hub(game == nil ? .addGame : .overview))
                    }
                    .accessibilityIdentifier("home.nextGame")
                }
            }
        }
    }

    /// The day's main thing from the saved plan, with its minutes or its start.
    private func tomorrow(_ facts: DayFacts) -> String {
        guard let next = facts.tomorrow else { return AppLanguage.t("Rest day") }
        if next.isWorkout, let minutes = next.minutes { return tr("\(next.title), \(minutes) min") }
        let day = next.date
        let start: Int? = switch PlanStore.shared.day(on: day, calendar: calendar)?.kind {
        case .game: DayFactsBuilder.games(athlete, on: day, calendar: calendar).first?.start
        case .practice: DayFactsBuilder.practice(athlete, on: day, calendar: calendar)?.start
        default: nil
        }
        return [AppLanguage.t(next.title), start.map(NowCard.time)].compactMap { $0 }.joined(separator: " · ")
    }

    /// Same rule as the games page: a game two hours past its start is over.
    private var nextGame: Competition? {
        let usual = UserDefaults.standard.object(forKey: GameTime.usualStartKey) as? Int ?? GameTime.defaultUsualMinutes
        return AthleteStats.upcomingCompetitions(athlete).first {
            GameTime.start($0.date, usualMinutes: usual).addingTimeInterval(2 * 3600) >= .now
        }
    }

    private func nextGameDay(_ date: Date) -> String {
        switch AthleteStats.daysUntil(date) {
        case 0: AppLanguage.t("Today")
        case 1: AppLanguage.t("Tomorrow")
        case ..<7: TimeText.weekdayShort(date, calendar: calendar)
        default: TimeText.shortDate(date, calendar: calendar)
        }
    }

    // MARK: - Messages

    /// One at a time; health always shows, the rest waits behind "2 more".
    @ViewBuilder
    private var messages: some View {
        let line = HomeMessage.arrange(waiting, offeredToday: offeredToday)
        if !line.now.isEmpty {
            VStack(alignment: .leading, spacing: Space.s) {
                ForEach(line.now, id: \.self) { message($0) }
                if !line.more.isEmpty {
                    if showsAllMessages { ForEach(line.more, id: \.self) { message($0) } }
                    QuietLink(verbatim: showsAllMessages ? AppLanguage.t("Show less") : tr("Show \(line.more.count) more")) {
                        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) { showsAllMessages.toggle() }
                    }
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("home.messages")
        }
    }

    @ViewBuilder
    private func message(_ message: HomeMessage) -> some View {
        switch message {
        case .watchWorkout:
            if let watchAsk {
                WatchWorkoutCard(activity: watchAsk.activity, minutes: watchAsk.minutes, practice: watchAsk.practice ? words.practice : nil,
                                 onAnswer: answerWatch, onDetails: watchSession.map { session in { open(.check(session, .effort)) } },
                                 onLater: watchSession.map { session in { HealthWorkoutInbox.later(session); refreshMessages() } })
            }
        case .lowEnergy:
            if let lowEnergy {
                LowEnergyCard(warning: lowEnergy) {
                    LowEnergyCheck.snoozeForAWeek()
                    refreshMessages()
                }
            }
        case .coachNote:
            if let note = TeamAnnouncements.current {
                AnnouncementCard(announcement: note) {
                    TeamAnnouncements.markSeen(note.id)
                    refreshMessages()
                }
            }
        case .parentAnswer:
            if ParentConsentStore.status() == .approved {
                HomeAskCard(text: "Your parent said yes. Save your progress?", yes: "Sign in", no: "Not now",
                            onYes: { settle(.parentAnswer, then: .account) }, onNo: { settle(.parentAnswer) })
            } else {
                HomeAskCard(text: "Your parent said no. Everything stays on this phone, and training works the same.", yes: "Got it",
                            onYes: { settle(.parentAnswer) })
            }
        case .liftWeight: liftCard
        case .nextSeason: nextSeasonCard
        case .season:
            HomeAskCard(text: "Is your season on right now? Your workouts stay short until ATHLE knows.", yes: "Answer", no: "Not now",
                        onYes: { open(.found(.season)) }, onNo: { settle(.season) })
                .onAppear { HomeMessage.noteOffer(.season) }
        case .account:
            HomeAskCard(text: ParentConsentStore.isNeeded() ? "Save your progress. A parent has to say yes first. Training works without it."
                            : "Save your progress. New phone? Your plan and workouts come back.",
                        yes: ParentConsentStore.isNeeded() ? "Ask a parent" : "Sign in", no: "Not now",
                        onYes: { settle(.account, then: .account) }, onNo: { settle(.account) })
                .onAppear { HomeMessage.noteOffer(.account) }
        case .moveWorkout:
            HomeAskCard(text: "Wrong day? You can move a workout in your week.", yes: "Show me", no: "Got it",
                        onYes: { settle(.moveWorkout, then: .week(nil)) }, onNo: { settle(.moveWorkout) })
                .onAppear { HomeMessage.noteOffer(.moveWorkout) }
        case .planChanged:
            PlanChangeCard(changes: PlanStore.shared.changes, event: words.Event) {
                PlanStore.shared.changesSeen()
                refreshMessages()
            } onOpenWeek: {
                PlanStore.shared.changesSeen()
                refreshMessages()
                open(.week(nil))
            }
        case .yesterdayPractice:
            if let day = practiceToAsk {
                // The kind the athlete set for that day or weekday, never a guess saved as their answer.
                let kind = PracticeSchedule.statedKind(on: day, sport: words)
                PracticeAskCard(noun: kind?.noun ?? words.practice) { answer in
                    PracticeAnswers.save(answer, on: day, sportSlug: athlete.activeSport?.sportSlug, kind: kind?.name)
                    refreshMessages()
                }
            }
        case .firstWeek:
            if let letter {
                FirstWeekCard(letter: letter) { AcademyNavigation.shared.openTwin("know") }
                    .overlay(alignment: .topTrailing) {
                        NoticeCloseButton(accessibilityLabel: "Close") {
                            UserDefaults.standard.set(true, forKey: Self.firstWeekClosedKey)
                            refreshMessages()
                        }
                    }
            }
        case .weekReview:
            if let monday = weekReviewDue {
                WeekReviewCard {
                    let content = WeekReviewStore.content(athlete: athlete, sessions: athlete.countedSessions, monday: monday, now: .now)
                    WeekReviewStore.seen(monday)
                    open(.weekReview(content))
                } onClose: {
                    WeekReviewStore.seen(monday)
                    refreshMessages()
                }
            }
        case .learned: TwinPulseLine(sources: [.checkIn, .workout])
        case .practicePattern:
            RoutineOfferCard(weekdays: routineOffer) { accepted in
                if accepted { PracticeSchedule.weekdays = PracticeSchedule.weekdays.union(routineOffer) } else { PracticeAnswers.declineRoutine() }
                onPlanInputsChanged()
                refresh()
            } adjust: {
                open(.schedule)
            }
        case .optionalSessions:
            OptionalSessionsCard { reason in
                OptionalSessionStore.answer(reason)
                onPlanInputsChanged()
                refresh()
            }
        case .reminder:
            ReminderOfferCard(time: Bedtime.label(ReminderScheduler.settings.checkInHour * 60 + ReminderScheduler.settings.checkInMinute),
                              onYes: turnOnReminder, onChangeTime: { open(.reminders) }) {
                UserDefaults.standard.set(true, forKey: ReminderOfferCard.answeredKey)
                refreshMessages()
            }
            .onAppear { HomeMessage.noteOffer(.reminder) }
        case .watch:
            WatchOfferCard(onConnect: {
                UserDefaults.standard.set(true, forKey: WatchOfferCard.answeredKey)
                open(.health)
            }) {
                UserDefaults.standard.set(true, forKey: WatchOfferCard.answeredKey)
                refreshMessages()
            }
            .onAppear { HomeMessage.noteOffer(.watch) }
        case .widget:
            #if !os(watchOS) && !APP_EXTENSION
            WidgetHelpNotice(onShow: { open(.widgetSteps) }, onDismiss: { refreshMessages() })
                .onAppear { HomeMessage.noteOffer(.widget) }
            #else
            EmptyView()
            #endif
        case .winterIcon:
            #if os(iOS) && !APP_EXTENSION
            WinterIconNotice { refreshMessages() }
                .onAppear { HomeMessage.noteOffer(.winterIcon) }
            #else
            EmptyView()
            #endif
        }
    }

    @ViewBuilder
    private var liftCard: some View {
        #if os(iOS) && !APP_EXTENSION
        if let ask = liftAsk {
            LiftQuestionCard(ask: ask, name: catalogue.item(ask.slug)?.name ?? displayName(forSlug: ask.slug)) { answer in
                LiftQuestionStore.markAsked(ask.slug)
                refreshMessages(letters: true)
                switch answer {
                // The one pain page, as everywhere.
                case .hurt?: doors?.hurts()
                case .wrongLog?:
                    let logged = athlete.sessions.filter { $0.sets.contains { $0.itemSlug == ask.slug } }
                    if let latest = logged.max(by: { $0.startedAt < $1.startedAt }) { open(.editLog(latest)) }
                default: break
                }
            } onWeight: { kg in
                LiftQuestionStore.setOwnWeight(kg, for: ask.slug)
                LiftQuestionStore.markAsked(ask.slug)
                refreshMessages(letters: true)
            }
        }
        #endif
    }

    /// The season and its recovery weeks are over: the next one is offered, never assumed.
    @ViewBuilder
    private var nextSeasonCard: some View {
        #if os(iOS) && !APP_EXTENSION
        if let offer = seasonOffer, let sport = athlete.activeSport {
            NextSeasonCard(offer: offer) { dates in
                sport.seasonStart = dates.start
                sport.seasonEnd = dates.end
                try? modelContext.save()
                SeasonAnswer.markAnswered()
                onPlanInputsChanged()
                refresh()
            } onEdit: {
                open(.nextSeason)
            } onOtherSport: {
                open(.found(.sports))
            } onLater: {
                NextSeasonStore.quiet(sport.sportSlug)
                refreshMessages(letters: true)
            }
        }
        #endif
    }

    private func settle(_ message: HomeMessage, then next: Page? = nil) {
        HomeMessage.answer(message)
        refreshMessages()
        if let next { open(next) }
    }

    static let firstWeekClosedKey = "ui.homeFirstWeekClosed"

    private var watchSession: Session? {
        watchAsk?.sessionID.flatMap { id in athlete.sessions.first { $0.clientId == id } }
    }

    /// First "Was it practice?" (when it could have been), then only "Did anything hurt?".
    private func answerWatch(_ yes: Bool) {
        guard let ask = watchAsk else { return }
        let session = watchSession
        if ask.practice {
            guard let session else { return }
            if yes, let sport = (athlete.activeSport ?? athlete.sports.first)?.sportSlug {
                let kind = PracticeSchedule.statedKind(on: session.startedAt, sport: words)?.name
                HealthWorkoutInbox.saveAsPractice(session, sportSlug: sport, kind: kind, rating: nil, context: modelContext)
                watchAsk = WatchAsk(sessionID: nil, activity: ask.activity, minutes: ask.minutes, practice: false)
                onPlanInputsChanged()
                refresh()
            } else {
                notPractice.insert(session.clientId)
                refreshMessages()
            }
            return
        }
        if yes {
            watchHurts = true
            doors?.hurts()
        } else {
            settleWatch()
        }
    }

    /// Answered: not asked again. Effort and muscles stay one tap away on its row in Today.
    private func settleWatch() {
        if let session = watchSession { HealthWorkoutInbox.skip(session) }
        watchAsk = nil
        watchHurts = false
        refreshMessages()
    }

    /// Yes counts only once iPhone allows messages (B027): refused, the card stays and says where to turn them on.
    private func turnOnReminder() {
        Task {
            guard await ReminderScheduler.requestAuthorization() else {
                remindersBlocked = true
                return
            }
            var settings = ReminderScheduler.settings
            settings.checkInEnabled = true
            ReminderScheduler.settings = settings
            UserDefaults.standard.set(true, forKey: ReminderOfferCard.answeredKey)
            onPlanInputsChanged()
            refreshMessages()
        }
    }

    private func openNotificationSettings() {
        #if os(iOS) && !APP_EXTENSION
        if let url = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(url) }
        #endif
    }

    // MARK: - Pages over Home

    private func open(_ next: Page) {
        note = nil
        undo = nil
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
        note = nil
        undo = nil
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
        if let launch = nextLaunch {
            nextLaunch = nil
            nextPage = nil
            liveLaunch = launch
        } else if let next = nextPage {
            nextPage = nil
            open(next)
        } else if let target = pendingSearch {
            pendingSearch = nil
            go(to: target)
        }
    }

    @ViewBuilder
    private func view(_ page: Page) -> some View {
        switch page {
        case .checkIn: CheckInSheet(athlete: athlete)
        case .evening: evening
        case .pain: PainUpdateSheet(onChanged: { refresh() })
        case .feelBetter: FeelBetterSheet(onDone: { _ in refresh() })
        case .help: SafetyCenterView()
        case .schedule: ScheduleSheet(athlete: athlete, onChanged: onPlanInputsChanged)
        case .reminders: RemindersSheet(athlete: athlete)
        case .health: HealthConnectionView(athlete: athlete)
        case .account: accountPage
        case .history: SessionHistoryView()
        case .season: SeasonReviewSheet(athlete: athlete, sessions: allSessions, catalogue: catalogue)
        case .travelTips: TournamentModeView(onHotelWorkout: { preview(.travel) })
        case .search:
            AppSearchSheet(entries: searchEntries, exercises: searchableExercises, onTell: { words in
                IntentRoute.prefillTell(words)
                open(.tell)
            }) { target in
                pendingSearch = target
                self.page = nil
            }
        case .tell:
            TellView(athlete: athlete, catalogue: catalogue,
                     plannedGymDay: week?.sessions.contains { calendar.isDateInToday($0.date) } ?? false,
                     onChanged: onPlanInputsChanged)
        case .widgetSteps: widgetSteps
        case .nextSeason: nextSeasonPage
        case .editLog(let session): SessionEditSheet(session: session, catalogue: catalogue).onDisappear { onPlanInputsChanged() }
        case .hub(let focus): CompetitionHubView(athlete: athlete, onChanged: onPlanInputsChanged, opening: focus)
        case .week(let day): WeekBendView(athlete: athlete, opening: day)
        case .day(let date): daySheet(date)
        case .practice(let date): PracticeLogSheet(athlete: athlete, date: date)
        case .preview(let box):
            SessionPreviewSheet(session: box.session, catalogue: catalogue, slot: box.slot, coach: box.coach, coachNote: box.coachNote) { session in
                launch(LiveSessionLaunch(planned: session, kind: box.kind))
            }
        case .finished(let session):
            FinishedWorkoutSheet(session: session, catalogue: catalogue,
                                 onDetails: needsDetails(session) ? { open(.check(session, .effort)) } : nil)
        case .check(let session, let step):
            WorkoutCheckSheet(session: session, catalogue: catalogue, sports: SportVisibility.sports(for: athlete),
                              sportSlug: (athlete.activeSport ?? athlete.sports.first)?.sportSlug,
                              formatSlug: (athlete.activeSport ?? athlete.sports.first)?.formatSlug, startStep: step) {
                // The answer sets each region's rest: tomorrow's plan reads it.
                onPlanInputsChanged()
            }
            .interactiveDismissDisabled()
        case .weekReview(let content): WeekReviewSheet(content: content)
        case .found(let target): searchView(target)
        }
    }

    @ViewBuilder
    private var nextSeasonPage: some View {
        #if os(iOS) && !APP_EXTENSION
        if let sport = athlete.activeSport {
            NextSeasonSheet(sport: sport, offer: seasonOffer) {
                SeasonAnswer.markAnswered()
                onPlanInputsChanged()
            }
        }
        #endif
    }

    /// A workout from the watch whose effort and muscles nobody said yet.
    private func needsDetails(_ session: Session) -> Bool {
        HealthWorkoutInbox.isImported(session) && !HealthWorkoutInbox.isTold(session) && HealthWorkoutInbox.answer(for: session) == nil
    }

    @ViewBuilder
    private var widgetSteps: some View {
        #if !os(watchOS) && !APP_EXTENSION
        VStack(spacing: 0) {
            SheetTopBar(onLeading: { page = nil }) { EmptyView() }
            ScrollView {
                WidgetHelpSteps()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .pageMargins()
                    .padding(.top, Layout.titleTop)
                    .padding(.bottom, Space.xl)
            }
        }
        .appScreen()
        .presentationDetents([.medium, .large])
        #else
        EmptyView()
        #endif
    }

    /// The same sign-in (or, under 16, "Ask a parent") as in Me.
    private var accountPage: some View {
        VStack(spacing: 0) {
            SheetTopBar(onLeading: { page = nil }) { EmptyView() }
            ScrollView {
                AccountLinkCard(athlete: athlete, onSignedIn: { page = nil })
                    .pageMargins()
                    .padding(.top, Layout.titleTop)
                    .padding(.bottom, Space.xl)
            }
        }
        .appScreen()
        .presentationDetents([.medium, .large])
    }

    private func daySheet(_ date: Date) -> some View {
        let ahead = calendar.dateComponents([.day], from: calendar.startOfDay(for: .now), to: calendar.startOfDay(for: date)).day ?? 0
        let source = CalendarSource(athlete: athlete, sessions: athlete.countedSessions, week: week, catalogue: catalogue, calendar: calendar,
                                    ahead: PlanStore.shared.weeks.flatMap(\.sessions))
        let items = source.items(on: date)
        let workout = items.contains { $0.kind == .workout && $0.state == .planned } ? plannedWorkout(on: date) : nil
        return WorkoutDaySheet(athlete: athlete, date: date, items: items, painAhead: facts?.painAheadLine(on: calendar.startOfDay(for: date)),
                               onExercises: workout.map { box in { open(.preview(box)) } },
                               onChange: ahead < 0 || ahead > 6 ? nil : { open(.week(date)) },
                               onPractice: { open(.practice(date)) })
    }

    /// Today's is the card's own; another day's, the week plan's.
    private func plannedWorkout(on date: Date) -> PreviewBox? {
        if calendar.isDateInToday(date) { return pick.map { box($0.session, mode: $0.mode) } }
        guard let planned = PlanStore.shared.planned(on: date, calendar: calendar) ?? week?.sessions.first(where: { calendar.isDate($0.date, inSameDayAs: date) })
        else { return nil }
        // Built in place of their own version for that day: an edit here changes this workout, not the saved one.
        return PreviewBox(session: planned, kind: .gym, slot: planned.explanation?.ownIsSetAside == true ? nil : planned.slot.map { PlanSlot.gym($0) })
    }

    // MARK: The evening

    private var evening: some View {
        let facts = reflectionDayFacts
        let completion = DayCompletion(checkedIn: self.facts?.checkedIn ?? false, trained: athlete.countedSessions.contains { calendar.isDateInToday($0.startedAt) },
                                       learned: extras.learned != nil, reflected: MindsetStore.reflection(on: .now) != nil)
        return ReflectionSheet(completion: completion, practiceToday: facts.practice,
                               gameToRate: facts.gameToRate.map { game -> (id: String, team: Bool, event: String) in
                                   let family = AcademyContent.family(forSport: game.sportSlug)
                                   return (game.id, family.team, family.event)
                               },
                               sportSlug: athlete.activeSport?.sportSlug ?? athlete.sports.first?.sportSlug,
                               restDay: !facts.trained && !facts.practice && !facts.game,
                               trained: facts.trained, trainedEffort: facts.effort,
                               scheduledMinutes: facts.practiceMinutes, hadGame: facts.game, athlete: athlete) { refresh() }
    }

    /// The day the evening reflects on (after midnight, until 5:00, still yesterday): its practice — kept when the evening
    /// itself said "Didn't go", so the answer can be changed — its game, and the game not rated yet.
    private var reflectionDayFacts: (practice: Bool, game: Bool, gameToRate: Competition?, trained: Bool, effort: Int?, practiceMinutes: Int?) {
        let day = ReflectionSheet.reflectionDay()
        let practice = PracticeSchedule.hasPractice(on: day) || EveningPractice.skipped(on: DayKey.of(day))
        let games = athlete.competitions.filter { calendar.isDate($0.date, inSameDayAs: day) }
        let sessions = athlete.countedSessions.filter { calendar.isDate($0.startedAt, inSameDayAs: day) }
        // The day's effort is known only when every workout has one the athlete gave (a watch's guess isn't an answer).
        let efforts = sessions.compactMap { session -> Int? in
            HealthWorkoutInbox.isImported(session) && HealthWorkoutInbox.answer(for: session) == nil ? nil : session.sessionRPE
        }
        let effort = !sessions.isEmpty && efforts.count == sessions.count ? efforts.max() : nil
        let minutes = PracticeSchedule.time(on: day, calendar: calendar).map { $0.end - $0.start }.flatMap { $0 > 0 ? $0 : nil }
        let unrated = games.first { CompetitionStore.rating(for: $0.id) == nil }
            ?? games.first { CompetitionStore.evenings()[$0.id] != nil && CompetitionStore.results()[$0.id] == nil }
        return (practice, !games.isEmpty, unrated, !sessions.isEmpty, effort, minutes)
    }

    // MARK: Workouts to look at

    /// A workout of this kind for today: today's own when it is this kind, else the engine builds it on its own.
    private func build(_ mode: WorkoutMode) -> GeneratedSession? {
        if let pick, pick.mode == mode, mode != .mobility { return pick.session }
        let plannedGymDay = week?.sessions.contains { calendar.isDateInToday($0.date) } ?? false
        return TodayEngine.workout(mode, athlete: athlete, sessions: athlete.sessions, catalogue: catalogue,
                                   context: TodayEngine.modeContext(athlete, catalogue: catalogue), plannedGymDay: plannedGymDay).map(safe)
    }

    /// The V6 engine already took today's pain into account; an older plan's workout still needs it.
    private func safe(_ session: GeneratedSession) -> GeneratedSession {
        session.decision != nil ? session : TodaysPain.apply(session, athlete: athlete, catalogue: catalogue)
    }

    /// Nothing to show (paused, or nothing fits today): the Workout tab says why.
    private func preview(_ mode: WorkoutMode) {
        guard let session = build(mode) else {
            selectedTab = .workout
            return
        }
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

    // MARK: - Reading the day

    /// The clock never changes the card under a finger.
    private func tick() {
        guard page == nil, liveLaunch == nil, selectedTab == .today,
              NowCardChange.mayShow(byClock: true, secondsSinceTouch: lastTouch.map { Date.now.timeIntervalSince($0) }, voiceOverOnCard: voiceOver) else { return }
        refresh(byClock: true)
    }

    private func refresh(byClock: Bool = false) {
        guard !athlete.isDeleted else { return }
        let day = DayKey.of(.now, calendar: calendar)
        // A new day reads everything again, also when only the clock moved.
        let byClock = byClock && day == factsDay
        // Decoded once and kept by the loader; a sport added or a pack updated while the app is open comes in here.
        if !byClock || catalogue.itemsBySlug.isEmpty { catalogue = CatalogueLoader.load(from: AppConfig.packsDirectory()) }
        let ready = !catalogue.itemsBySlug.isEmpty
        let today = ready ? TodayEngine.todaysPick(athlete: athlete, week: week, catalogue: catalogue) : nil
        if !byClock { history = ready ? GymHistoryBuilder.history(athlete, catalogue: catalogue) : nil }
        let now = DayFactsBuilder.build(athlete: athlete, week: week, catalogue: catalogue, pick: today, history: history)
        let kept = DayChanges.last?.id
        let saidBelow = kept != keptChange
        keptChange = kept
        if day != factsDay {
            note = nil
            practiceOpen = false
            showsAllRows = false
            showsAllMessages = false
        } else if !byClock, readWithPlan, !saidBelow, let before = facts, let line = HomeNote.line(before: before, after: now) {
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.3)) { note = line }
            AccessibilityNotification.Announcement(line).post()
        } else if note != nil, now.isHeld || now.workoutDone {
            note = nil
        }
        pick = today
        facts = now
        factsDay = day
        readWithPlan = week != nil && ready
        oneTapIsNew = OneTapHint.shows(offered: NowCard.decide(now).buttons.contains { $0.action == .normalDay })
        if !byClock {
            readExtras(now)
            // The record of today's decision (Me → How ATHLE decides), under the name the card shows.
            let context = PlanningRules.context(athlete, sessions: allSessions)
            let evaluation = PlanningRules.evaluate(context, disabled: Set(KnowledgeReleaseStore.current.disabledRules))
            DecisionTraceStore.record(evaluation, context: context, selected: now.workout.map { tr("\($0.title) · \($0.minutes) min") }
                                          ?? (evaluation.decision.allowsAddedTraining ? "No workout planned" : "No added workout"))
        }
        refreshMessages(letters: !byClock)
    }

    private func readExtras(_ facts: DayFacts) {
        var e = HomeExtras()
        e.daysHere = JoinDay.daysSince(TodayEngine.joinDay(athlete, calendar: calendar), today: .now, calendar: calendar)
        e.finished = athlete.countedSessions
            .filter { calendar.isDateInToday($0.startedAt) && $0.endedAt != nil && !TodayEngine.isOnlyOpened($0) }
            .sorted { $0.startedAt < $1.startedAt }
            .map { session in
                let title = HealthWorkoutInbox.isImported(session) ? HealthWorkoutInbox.activity(of: session)
                    : CalendarSource.title(SessionKinds.kind(of: session.clientId) ?? .gym, session, words)
                return HomeExtras.Item(id: session.clientId, title: title, minutes: session.minutes > 0 ? session.minutes : nil)
            }
        if let log = PracticeLogStore.log(on: DayKey.of(.now), sportSlug: athlete.activeSport?.sportSlug) {
            if let effort = log.rpe {
                e.practiceWord = effort >= PracticeAnswer.hard ? "Hard" : "Normal"
            } else if let hard = log.saidHard {
                e.practiceWord = hard >= 4 ? "Hard" : "Normal"
            }
        }
        let results = CompetitionStore.results()
        for game in facts.games {
            guard let result = results[game.id] else { continue }
            e.results[game.id] = [AppLanguage.t(result.outcome.title), result.score].compactMap { $0 }.joined(separator: " ")
        }
        var sessions: [String: GeneratedSession] = [:]
        if !catalogue.itemsBySlug.isEmpty, !facts.isHeld {
            for day in SavedSkillPlans.days(on: .now, athlete: athlete, catalogue: catalogue) {
                sessions[day.id] = day.session
                e.skills.append(HomeExtras.Item(id: day.id, title: tr("\(day.skillName) drills"), minutes: day.session.knownMinutes))
            }
        }
        skillSessions = sessions
        e.practiceDaysUnknown = !PracticeSchedule.isSet && facts.status == .normal
        e.seasonDue = SeasonReviewStore.due(athlete) != nil
        let state = AcademyStore.load()
        e.questionsOpen = facts.isFirstDay ? 0 : TwinKnowledgeStore.openQuestions(athlete, state: state).count
        readLearning(&e, state: state)
        extras = e
    }

    /// The same lesson Campus recommends (N053), else the long read; one thing read a day is enough.
    private func readLearning(_ e: inout HomeExtras, state: AcademyState) {
        if CampusProgress.finishedLessonDates().contains(where: { calendar.isDateInToday($0) }),
           let id = UserDefaults.standard.string(forKey: CampusProgress.lastLessonKey), let found = LessonPicker.lesson(id) {
            e.learned = HomeExtras.Item(id: id, title: found.lesson.title)
            return
        }
        guard !state.read.values.contains(where: { calendar.isDateInToday($0) }) else { return }
        let learned = CampusProgress.learned(campusLearnedRaw)
        let reasons = pick?.session.decision?.reasons.map(\.rawValue) ?? []
        if let found = TodaysLesson.pick(athlete, learned: learned, planReasons: reasons) {
            e.lesson = HomeExtras.Item(id: found.id, title: found.title, minutes: found.minutes)
        } else if let read = TwinAnalysis.report(TwinInputBuilder.input(athlete: athlete, state: state)).insights
            .compactMap(\.briefing).first(where: { state.read[$0.id] == nil }) {
            e.read = HomeExtras.Item(id: read.id, title: read.title, minutes: read.minutes)
        }
    }

    private func refreshMessages(letters: Bool = false) {
        guard let facts, !athlete.isDeleted else { return }
        let normal = facts.status == .normal && !facts.isHeld
        let demo = DemoData.isEnabled
        let checkIns = athlete.checkIns.count
        offeredToday = HomeMessage.offered()
        if watchHurts, facts.isPaused || !facts.pain.today.isEmpty {
            settleWatch()
            return
        }

        var found: Set<HomeMessage> = []
        // A workout that became practice still waits for its pain question; else the newest one nobody was asked about.
        if watchAsk == nil || watchAsk?.sessionID != nil {
            watchAsk = HealthWorkoutInbox.pending(allSessions.filter { !$0.isDeleted }).map { session in
                WatchAsk(sessionID: session.clientId, activity: HealthWorkoutInbox.activity(of: session), minutes: session.minutes,
                         practice: !notPractice.contains(session.clientId)
                             && HealthWorkoutInbox.mightBePractice(session, sportSlug: (athlete.activeSport ?? athlete.sports.first)?.sportSlug))
            }
        }
        if watchAsk != nil { found.insert(.watchWorkout) }
        lowEnergy = normal && !LowEnergyCheck.isSnoozed ? LowEnergyCheck.current(for: athlete) : nil
        if lowEnergy != nil { found.insert(.lowEnergy) }
        if TeamAnnouncements.current != nil { found.insert(.coachNote) }
        if !facts.isPaused, !PlanStore.shared.changes.isEmpty { found.insert(.planChanged) }

        practiceToAsk = !normal || athlete.activeSport == nil ? nil : PracticeRoutine.dayToAsk(
            now: .now,
            hadPractice: { PracticeSchedule.hasPractice(on: $0, calendar: calendar) && DayStatusStore.status(on: $0, calendar: calendar) == .active },
            logged: { PracticeLogStore.log(on: DayKey.of($0, calendar: calendar)) != nil },
            answered: { PracticeAnswers.answered(DayKey.of($0, calendar: calendar)) },
            joined: TodayEngine.joinDay(athlete), calendar: calendar)
        if practiceToAsk != nil { found.insert(.yesterdayPractice) }

        if letters {
            letter = extras.daysHere < 6 || UserDefaults.standard.bool(forKey: Self.firstWeekClosedKey) ? nil : TwinKnowledgeStore.homeWeekOneLetter(athlete)
        }
        #if os(iOS) && !APP_EXTENSION
        if letters {
            // Pain has its say inside: today's pain holds the question, an area still sore holds it for the lifts that load it.
            liftAsk = normal ? LiftQuestionStore.due(athlete, catalogue: catalogue) : nil
            // Never while ATHLE doesn't know the season yet: that is its own question.
            seasonOffer = normal && (demo || !SeasonAnswer.isUnknown()) ? NextSeasonStore.offer(athlete) : nil
        }
        if liftAsk != nil { found.insert(.liftWeight) }
        if seasonOffer != nil { found.insert(.nextSeason) }
        #endif
        if letter != nil, !UserDefaults.standard.bool(forKey: Self.firstWeekClosedKey) { found.insert(.firstWeek) }

        weekReviewDue = facts.isPaused || facts.isResting || demo ? nil : WeekReviewStore.due(athlete: athlete, sessions: athlete.countedSessions, now: .now)
        if weekReviewDue != nil { found.insert(.weekReview) }
        if TwinPulse.shared.current(for: [.checkIn, .workout]) != nil { found.insert(.learned) }

        routineOffer = normal ? practicePattern : []
        if !routineOffer.isEmpty { found.insert(.practicePattern) }
        if normal, !demo, OptionalSessionStore.shouldAsk(sessions: athlete.sessions) { found.insert(.optionalSessions) }

        // The parent's answer, once, on a phone without an account yet.
        let answered = ParentConsentStore.status()
        if athlete.isGuest, !demo, answered == .approved || answered == .declined, !HomeMessage.isOver(.parentAnswer) { found.insert(.parentAnswer) }

        // Offers: things that are off until somebody wants them, each asked once.
        if normal, !demo, facts.minute >= NowCard.nightEnd {
            let workouts = athlete.countedSessions.count
            if SeasonAnswer.isUnknown(), extras.daysHere >= 1, facts.checkedIn { found.insert(.season) }
            if athlete.isGuest, extras.daysHere >= 4, workouts >= 2 || checkIns >= 3, !found.contains(.parentAnswer) { found.insert(.account) }
            // For the first weeks only: who has trained here for long knows the week.
            if workouts >= 2, extras.daysHere < 28 { found.insert(.moveWorkout) }
            if !UserDefaults.standard.bool(forKey: ReminderOfferCard.answeredKey), !ReminderScheduler.settings.checkInEnabled,
               checkIns >= 2 || facts.firstWorkoutFinished {
                found.insert(.reminder)
            }
            if !UserDefaults.standard.bool(forKey: WatchOfferCard.answeredKey), checkIns >= 3, MeasuredSleepStore.all().isEmpty,
               ExternalWorkoutStore.recent.isEmpty {
                found.insert(.watch)
            }
            #if !os(watchOS) && !APP_EXTENSION
            if WidgetHelp.shouldOffer(checkIns: checkIns) { found.insert(.widget) }
            #endif
            #if os(iOS) && !APP_EXTENSION
            // The first look only remembers the day (F320).
            if WinterIconOffer.decide() == .offer { found.insert(.winterIcon) }
            #endif
        }
        found = found.filter { !HomeMessage.isOver($0) }
        if found != waiting { withAnimation(reduceMotion ? nil : .easeOut(duration: 0.25)) { waiting = found } }
    }

    /// Practice weekdays the logs show but the schedule doesn't have.
    private var practicePattern: Set<Int> {
        guard let sport = athlete.activeSport?.sportSlug else { return [] }
        let days = PracticeLogStore.logs.filter { $0.sportSlug == sport }.compactMap { TwinInputBuilder.day($0.day, calendar: calendar) }
        return PracticeRoutine.proposal(inferred: PracticeRoutine.inferredWeekdays(days, now: .now, calendar: calendar),
                                        current: PracticeSchedule.weekdays, hasCalendar: !ScheduleStore.feeds.isEmpty,
                                        declinedUntil: PracticeAnswers.routineDeclinedUntil, now: .now)
    }

    /// Last night, as soon as the watch has written it (B224).
    private func readLastNight() {
        guard !DemoData.isEnabled else { return }
        Task { if await LastNight.read(calendar: calendar), !athlete.isDeleted { refresh() } }
        // A parent decides on their own page: ask for the answer when the app comes back (at most every few minutes).
        guard ParentConsentStore.status() == .pending else { return }
        Task {
            await ParentConsentCheck.checkIfDue(apiClient: apiClient, force: false)
            if !athlete.isDeleted { refreshMessages() }
        }
    }

    // MARK: - Reminders, widgets, Siri, search from another tab

    private func takeRoute() {
        guard let pending = IntentRoute.pending, [.checkIn, .reflection, .tell].contains(pending) else { return }
        Task {
            // Whatever is open closes first; during a workout the request waits.
            guard await RouteGate.clear() else { return }
            switch IntentRoute.take([.checkIn, .reflection, .tell]) {
            case .checkIn?: open(.checkIn)
            case .reflection?: open(.evening)
            case .tell?: open(.tell)
            default: break
            }
        }
    }

    private func answer(_ request: TopBarRoute.Request) {
        switch request {
        case .today: doors?.change()
        case .search: open(.search)
        }
    }

    /// A search tap on another tab: the app switched here, now open it.
    private func takeSearch() {
        guard let request = TopBarRoute.shared.pending else { return }
        TopBarRoute.shared.pending = nil
        DispatchQueue.main.async { answer(request) }
    }

    /// `-tab today -sheet checkIn|reflection|search|addGame|workoutCheck|…`.
    private func openForScreenshots() {
        guard DemoData.initialTab == .today, page == nil, let name = DemoData.initialSheet else { return }
        switch name {
        case "checkIn": open(.checkIn)
        case "reflection": open(.evening)
        case "search": open(.search)
        case "addGame": open(.hub(.addGame))
        case "schedule": open(.schedule)
        case "history": open(.history)
        case "safety": open(.help)
        case "seasonReview": open(.season)
        case "practice": open(.practice(.now))
        case "tournament": open(.travelTips)
        case "dayStatus", "todayPlan": doors?.change()
        case "preview": perform(.seeExercises)
        case let check where check.hasPrefix("workoutCheck"):
            // A gym session the watch recorded an hour ago (never saved).
            let session = Session(startedAt: .now.addingTimeInterval(-6000), endedAt: .now.addingTimeInterval(-3000), sessionRPE: 6,
                                  minutes: 52, source: .watch, notes: "Strength training · from your Apple Watch")
            open(.check(session, check.hasSuffix("Done") ? .done : check.hasSuffix("Trained") ? .trained : .effort))
        default: break
        }
    }

    // MARK: - Search

    /// Everything search can find right now.
    private var searchEntries: [AppSearchEntry] {
        AppSearch.functions + AppSearch.skills(athlete.activeSport.flatMap { allSportsBySlug[$0.sportSlug] }) + AppSearch.workoutModes()
            + AppSearch.gymDays(week) + AppSearch.myWorkouts(MyWorkoutsStore.load()) + AppSearch.lessons(learned: CampusProgress.learned(campusLearnedRaw))
    }

    /// General exercises and the drills of the athlete's own sport(s) only.
    private var searchableExercises: [CatalogueItem] {
        let sports = SportVisibility.sports(for: athlete)
        return catalogue.itemsBySlug.values
            .filter { SportVisibility.isVisible($0, sports: sports) }
            .sorted { $0.name < $1.name }
    }

    /// Search lands in each thing's one home.
    private func go(to target: AppSearchTarget) {
        switch target {
        case .checkIn: open(.checkIn)
        case .addGame: open(.hub(.addGame))
        case .competitions: open(.hub(.overview))
        case .gamePrep: open(.hub(.gamePrep))
        case .history: open(.history)
        case .dayStatus: doors?.change()
        case .schedule: open(.schedule)
        case .reflection: open(.evening)
        case .safety: open(.help)
        case .seasonReview: open(.season)
        case .tests: openBody("tests")
        case .trends: openBody("trends")
        // One door for input: adding goes through Tell ATHLE.
        case .logWorkout:
            IntentRoute.prefillTell("I did a workout: ")
            open(.tell)
        case .addTraining:
            IntentRoute.prefillTell("Extra practice on ")
            open(.tell)
        case .tab(let tab): selectedTab = tab
        case .lesson(let id):
            CampusLaunch.shared.pendingLessonID = id
            selectedTab = .campus
        case .workoutMode(let mode): preview(mode)
        case .gymDay(let index):
            if let sessions = week?.sessions, sessions.indices.contains(index) {
                open(.preview(PreviewBox(session: safe(sessions[index]), kind: .gym, slot: sessions[index].slot.map { PlanSlot.gym($0) })))
            }
        case .myWorkout(let id):
            if let workout = MyWorkoutsStore.load().first(where: { $0.id == id }) {
                open(.preview(PreviewBox(session: safe(workout.session(date: .now, catalogue: catalogue)), kind: .gym, myWorkoutID: id)))
            }
        case .exerciseProgress:
            if ProAccess.isPro { open(.found(target)) } else { proFeature = .exerciseProgress }
        case .upgrade: showingUpgrade = true
        case .link(let path): openURL(AppConfig.backendBaseURL.appending(path: path))
        case .newWorkout:
            if ProGate.canKeepAnotherWorkout(isPro: ProAccess.isPro, myWorkoutCount: MyWorkoutsStore.load().count) {
                open(.found(target))
            } else {
                proFeature = .myWorkouts
            }
        default: open(.found(target))
        }
    }

    /// The body page, with one of its pages open (Trends, Tests).
    private func openBody(_ sheet: String) {
        AcademyNavigation.shared.page = .twin
        AcademyNavigation.shared.pendingTwinSheet = sheet
        selectedTab = .academy
    }

    @ViewBuilder
    private func searchView(_ target: AppSearchTarget) -> some View {
        switch target {
        case .practiceLog: PracticeLogSheet(athlete: athlete, date: .now)
        case .sports, .sportPosition: SportsManagerSheet(athlete: athlete, onChanged: onPlanInputsChanged)
        case .season: SeasonEditorSheet(athlete: athlete, onSaved: {
                SeasonAnswer.markAnswered()
                onPlanInputsChanged()
            })
        case .settings(let row): MeSettingsView(athlete: athlete, onPlanInputsChanged: onPlanInputsChanged, scrollTo: MeSettingsView.Row(rawValue: row))
        case .equipment: EquipmentEditorSheet(athlete: athlete, onSaved: onPlanInputsChanged)
        case .experience: ExperienceEditorSheet(athlete: athlete, onSaved: onPlanInputsChanged)
        case .name: NameEditorSheet(athlete: athlete)
        case .checkIns: CheckInHistoryView(checkIns: athlete.checkIns)
        case .exerciseProgress: ExerciseProgressListView(sessions: allSessions, catalogue: catalogue)
        case .dataExport: DataExportView(athlete: athlete, sessions: allSessions)
        case .reminders: RemindersSheet(athlete: athlete)
        case .health: HealthConnectionView(athlete: athlete)
        case .help: HelpCenterView()
        case .team: MyTeamView()
        case .coach: CoachView()
        case .parent: ParentSummaryView()
        case .goals: StrugglesSheet(onSaved: onPlanInputsChanged)
        case .library: LibraryView(athlete: athlete)
        case .sportGuide: SportGuideView(athlete: athlete)
        case .support: SupportSheet()
        case .mentalSkills: MentalSkillsView()
        case .skillPlans: ImproveView(athlete: athlete, apiClient: apiClient, onPlanInputsChanged: onPlanInputsChanged)
        case .skill(let slug):
            ImproveView(athlete: athlete, apiClient: apiClient, onPlanInputsChanged: onPlanInputsChanged, initialSkillSlug: slug)
        case .planSettings: PlanSettingsSheet(onChanged: onPlanInputsChanged)
        case .newWorkout:
            WorkoutEditorView(heading: "New workout", workout: CustomWorkout(title: AppLanguage.t("My workout"), items: []),
                              sportSlug: athlete.activeSport?.sportSlug) { saved in
                MyWorkoutsStore.upsert(saved)
            }
        case .addWithCode:
            SharedWorkoutSheet(onSaved: { MyWorkoutsStore.upsert($0) }, onStart: { workout in
                launch(LiveSessionLaunch(planned: workout.session(date: .now, catalogue: catalogue), kind: .gym))
            })
        case .calendars: ScheduleSheet(athlete: athlete, onChanged: onPlanInputsChanged)
        default: EmptyView()
        }
    }
}

/// Everything that tells Home to read the day again. Kept apart so the page's own chain stays short for the compiler.
private struct HomeSignals: ViewModifier {
    let refresh: () -> Void
    let tick: () -> Void
    let learned: () -> Void
    let route: () -> Void
    let minute: Publishers.Autoconnect<Timer.TimerPublisher>

    func body(content: Content) -> some View {
        content
            // After the tabs have rebuilt the plan: they hear the same notice.
            .onReceive(NotificationCenter.default.publisher(for: WeeklyPlan.inputsChanged).receive(on: RunLoop.main)) { _ in refresh() }
            // Last night, the heart and workouts have been read (B226).
            .onReceive(NotificationCenter.default.publisher(for: MainTabView.healthRefreshed).receive(on: RunLoop.main)) { _ in refresh() }
            .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in refresh() }
            // The exercises arrived while this page was open (a new phone, an update).
            .onReceive(NotificationCenter.default.publisher(for: CatalogueLoader.changed).receive(on: RunLoop.main)) { _ in refresh() }
            // Paused or cleared in Me, in Tell or on the Watch (B016): the bar's chip, the plan and the Workout tab hear it too.
            .onReceive(NotificationCenter.default.publisher(for: DayStatusStore.changed).receive(on: RunLoop.main)) { _ in
                TopBarRoute.shared.revision += 1
                NotificationCenter.default.post(name: WeeklyPlan.inputsChanged, object: nil)
            }
            .onReceive(TopBarRoute.shared.$revision.dropFirst().receive(on: RunLoop.main)) { _ in refresh() }
            .onReceive(TwinPulse.shared.$message.dropFirst().receive(on: RunLoop.main)) { _ in learned() }
            .onReceive(minute) { _ in tick() }
            // A widget or reminder tapped while the app was open.
            .onReceive(NotificationCenter.default.publisher(for: IntentRoute.didChange).receive(on: RunLoop.main)) { _ in route() }
    }
}

/// "What kind of day is it?" — each option says what the app does about it.
struct DayStatusSheet: View {
    let current: DayStatus
    let onSave: (DayStatus, Int?) -> Void
    @State private var choice: DayStatus = .active
    @State private var days: Int? = 1
    @Environment(\.dismiss) private var dismiss

    private let lengths: [(String, Int?)] = [("Just today", 1), ("3 days", 3), ("A week", 7), ("Two weeks", 14), ("Until I change it", nil)]

    var body: some View {
        StepScaffold(title: "What kind of day is it?", subtitle: "Your plan and reminders follow it.",
                     onClose: { dismiss() }, onConfirm: { onSave(choice, choice == .active ? nil : days) }) {
            VStack(spacing: Space.s) {
                ForEach(DayStatus.menu) { status in
                    Button { choice = status } label: {
                        OptionRow(title: status.title, subtitle: status.explanation, systemImage: status.systemImage, isSelected: choice == status)
                    }
                    .buttonStyle(.pressable)
                }
            }
            if choice != .active {
                VStack(alignment: .leading, spacing: Space.s) {
                    Text("For how long?")
                        .scaledFont(size: 20, weight: .medium, relativeTo: .title3)
                        .foregroundStyle(AppTheme.ink)
                        .accessibilityAddTraits(.isHeader)
                    // Chips flow like every other chip choice (no ragged grid with an orphan).
                    WrapLayout(spacing: Space.xs) {
                        ForEach(lengths.indices, id: \.self) { index in
                            Button { days = lengths[index].1 } label: { Chip(lengths[index].0, isSelected: days == lengths[index].1) }
                                .buttonStyle(.pressable)
                        }
                    }
                }
            }
        }
        .onAppear { choice = DayStatus.menu.contains(current) ? current : .active }
    }
}

/// The athlete's team-practice days.
struct PracticeDaysSheet: View {
    @State var selection: Set<Int>
    let onSave: (Set<Int>) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        StepScaffold(title: "Your practice days", subtitle: "Tap every day you have team practice. Practice days get a short after-practice workout; gym days go on the others.",
                     onClose: { dismiss() }, onConfirm: { onSave(selection) }) {
            let calendar = Calendar.current
            // Monday first.
            let order = [2, 3, 4, 5, 6, 7, 1]
            VStack(spacing: Space.s) {
                ForEach(order, id: \.self) { weekday in
                    Button {
                        if selection.contains(weekday) { selection.remove(weekday) } else { selection.insert(weekday) }
                    } label: {
                        OptionRow(title: calendar.weekdaySymbols[weekday - 1], subtitle: selection.contains(weekday) ? "Practice" : "No practice",
                                  systemImage: selection.contains(weekday) ? "sportscourt.fill" : "circle", isSelected: selection.contains(weekday))
                    }
                    .buttonStyle(.pressable)
                }
            }
        }
    }
}

/// "Your plan changed" (docs/PLAN-CHANGES-RESEARCH.md P3–P5): one line per day, before → after and the cause; more than
/// three days fold into one line with the list behind a tap. Gone once seen.
struct PlanChangeCard: View {
    let changes: [PlanChange]
    let event: String
    let onClose: () -> Void
    let onOpenWeek: () -> Void
    @State private var expanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Text("Plan changed")
                .font(.footnote.weight(.medium))
                .foregroundStyle(AppTheme.secondaryText)
                // Room for the ✕ in the corner.
                .padding(.trailing, Layout.barButton)
            if changes.count > PlanChanges.summaryAfter && !expanded {
                Button { expanded = true } label: {
                    HStack {
                        Text(verbatim: tr("Your plan changed on \(changes.count) days"))
                            .font(.body)
                            .foregroundStyle(AppTheme.ink)
                            .multilineTextAlignment(.leading)
                        Spacer(minLength: Space.xs)
                        Image(systemName: "chevron.down")
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(AppTheme.secondaryText)
                            .accessibilityHidden(true)
                    }
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.pressable)
            } else {
                ForEach(changes) { change in
                    Text(verbatim: PlanChangeWords.line(change, event: event))
                        .font(.body)
                        .foregroundStyle(AppTheme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Button("See my week", action: onOpenWeek)
                .buttonStyle(.secondary)
        }
        .padding(Layout.card)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(alignment: .topTrailing) {
            NoticeCloseButton(accessibilityLabel: "Close", action: onClose)
        }
        .glassSurface()
    }
}

/// A one-way message from the coach, until the athlete closes it.
struct AnnouncementCard: View {
    let announcement: APIClient.Announcement
    let onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Text(verbatim: announcement.teamName.map { tr("From your coach, \($0).") } ?? tr("From your coach."))
                .font(.footnote.weight(.medium))
                .foregroundStyle(AppTheme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
                // Room for the ✕ in the corner.
                .padding(.trailing, Layout.barButton)
            Text(announcement.text)
                .font(.body)
                .foregroundStyle(AppTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(Layout.card)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(alignment: .topTrailing) {
            NoticeCloseButton(accessibilityLabel: "Close the announcement", action: onClose)
        }
        .glassSurface()
    }
}

/// The small ✕ in a notice card's top corner: a 44 pt target whose glyph sits optically on the card's first line
/// (the card's 20 pt inset, centred on an eyebrow line).
struct NoticeCloseButton: View {
    let accessibilityLabel: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "xmark")
                .font(.footnote.weight(.medium))
                .foregroundStyle(AppTheme.secondaryText)
                .frame(width: Layout.barButton, height: Layout.barButton)
                .contentShape(Rectangle())
        }
        .buttonStyle(.pressable)
        .padding(Space.xxs)
        .accessibilityLabel(accessibilityLabel)
    }
}
