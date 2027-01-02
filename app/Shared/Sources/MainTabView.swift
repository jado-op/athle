import SwiftData
import SwiftUI
#if os(iOS)
import UIKit
#endif
#if canImport(WidgetKit)
import WidgetKit
#endif

/// The tabs: Home (today), Academy (Twin · Campus) and Workout (what to do and,
/// in its training calendar, what was done) (owner, 2026-11-18; Progress moved
/// to Workout 2026-11-26). `.campus` routes into the Academy, `.progress` opens
/// the Workout tab's calendar.
/// Me is not a tab:
/// it opens from the profile button at the top left of every tab, and
/// anything that routes to `.me` opens it there.
enum AppTab: Hashable {
    case today, campus, academy, workout, progress, me
}

/// §15's five tabs. Owns the one generated week so Today and Plan can never
/// disagree about it, and regenerates it whenever something that feeds the
/// generator changes (a game added, the sport/season/equipment edited).
@MainActor
public struct MainTabView: View {
    let athlete: Athlete
    let apiClient: APIClient

    @Environment(\.modelContext) private var modelContext
    /// Posted when the open app has read the latest sleep and heart data (Campus picks its lesson again).
    static let healthRefreshed = Notification.Name("ATHLE.healthRefreshed")

    @Environment(\.scenePhase) private var scenePhase
    @State private var week: GeneratedWeek?
    @State private var selectedTab: AppTab = DemoData.initialTab
    @State private var showingMe = false
    /// "What's new" after an update, waiting for a moment when nothing else is open (`FirstOpen`).
    @State private var whatsNewPending: [WhatsNewItem]?
    @State private var showingWhatsNew = false
    @State private var workoutContext: WorkoutContext?
    @State private var backingUp = false
    @State private var demoPaywall = false
    @State private var demoExercise: CatalogueItem?
    // Opened with a link or QR code: the team or workout it points to.
    @State private var linkSheet: DeepLink?
    @State private var linkMessage: String?
    @State private var startFromLink: CustomWorkout?
    @State private var liveFromLink: LiveSessionLaunch?
    /// "Something hurts", "Change today" or the paused page, from any tab.
    @State private var door: DayDoor?

    public init(athlete: Athlete, apiClient: APIClient) {
        self.athlete = athlete
        self.apiClient = apiClient
    }

    private var tabView: some View {
        TabView(selection: $selectedTab) {
            // Home has the tab bar again (owner, 2026-12-09; the notebook had taken it away on 2026-12-08).
            HomeView(athlete: athlete, apiClient: apiClient, selectedTab: $selectedTab, onPlanInputsChanged: regenerate)
                .tabItem { Label(AreaNames.home, systemImage: "house.fill") }
                .tint(AppTheme.accent)
                .modifier(FloatingTabBarSpace())
                .tag(AppTab.today)

            // Twin and Campus are tabs of their own (owner, 2026-12-08; were one Academy tab with a switch).
            AcademyHomeView(athlete: athlete)
                .tabItem { Label(AreaNames.body, systemImage: "figure.stand") }
                .tint(AppTheme.accent)
                .modifier(FloatingTabBarSpace())
                .tag(AppTab.academy)

            CampusPage(athlete: athlete)
                .tabItem { Label(AreaNames.campus, systemImage: "book") }
                .tint(AppTheme.accent)
                .modifier(FloatingTabBarSpace())
                .tag(AppTab.campus)

            WorkoutTabView(athlete: athlete, apiClient: apiClient, onPlanInputsChanged: regenerate)
                .tabItem { Label(AreaNames.workout, systemImage: "figure.strengthtraining.traditional") }
                .tint(AppTheme.accent)
                .modifier(FloatingTabBarSpace())
                .tag(AppTab.workout)
        }
        #if os(iOS)
        // The app's own bar replaces the system's: icon and word on solid ground (#40).
        .overlay(alignment: .bottom) {
            WordTabBar(selection: $selectedTab, items: WordTabBar.areas)
            .padding(.bottom, WordTabBar.lift)
            .ignoresSafeArea(.keyboard, edges: .bottom)
        }
        #endif
        .environment(\.openMe, OpenMeAction { showingMe = true })
        .environment(\.dayDoors, DayDoors(hurts: { door = .hurts }, change: { door = .change }, paused: { door = .paused }))
        // The top bar's day chip and search on Twin, Campus and Workout: their sheets live on Home (owner, 2026-12-09).
        .environment(\.topBarAction, TopBarAction { request in
            selectedTab = .today
            TopBarRoute.shared.pending = request
        })
        // V5: the selected tab is lit red; each screen keeps the white tint.
        .tint(AppTheme.accent)
        // Counted after the switch, never inside the tab bar's own binding
        // (a hand-made binding there sent lesson taps to the Me tab).
        .onChange(of: selectedTab) { previous, tab in
            // Me opens over the current tab instead of being one.
            if tab == .me {
                selectedTab = previous == .me ? .today : previous
                showingMe = true
                return
            }
            // The training calendar lives in the Workout tab.
            if tab == .progress {
                WorkoutNavigation.shared.showingCalendar = true
                selectedTab = .workout
                return
            }
            // The old Academy page flag follows the tab (code that still reads it stays right).
            if tab == .academy { AcademyNavigation.shared.page = .twin }
            if tab == .campus { AcademyNavigation.shared.page = .campus }
            UsageCounts.count("tab.\(tab)")
            showWhatsNewIfPending()
        }
        // A cold start from Siri / Shortcuts.
        .onAppear {
            if selectedTab == .me {
                selectedTab = .today
                showingMe = true
            }
            if selectedTab == .progress {
                WorkoutNavigation.shared.showingCalendar = true
                selectedTab = .workout
            }
            switch IntentRoute.pending {
            case .workout?: _ = IntentRoute.take([.workout]); selectedTab = .workout
            case .logPractice?:
                WorkoutNavigation.shared.showingCalendar = true
                selectedTab = .workout
            case .tell?: selectedTab = .today
            default: break
            }
        }
    }

    private var chrome: some View {
        tabView
        .modifier(CompactTabBar())
        .environment(\.workoutContext, workoutContext)
        .sheet(isPresented: $showingWhatsNew, onDismiss: { whatsNewPending = [] }) {
            WhatsNewView(items: whatsNewPending ?? []) { place in
                Task {
                    _ = await RouteGate.clear()
                    go(place.tab)
                }
            }
        }
        .sheet(isPresented: $showingMe) {
            MeView(athlete: athlete, onPlanInputsChanged: regenerate, onClose: { showingMe = false })
                .environment(\.workoutContext, workoutContext)
        }
        // Switching or adding a sport rebuilds the week for it.
        .onChange(of: athlete.activeSport?.id) { regenerate() }
        .onChange(of: athlete.sports.count) { regenerate() }
        .onChange(of: ProAccess.isPro) { regenerate() }
        // A check-in or a finished workout: the same week everywhere (Home,
        // Workout, widgets, Watch), not a throwaway copy for the widget.
        .onReceive(NotificationCenter.default.publisher(for: WeeklyPlan.inputsChanged)) { _ in regenerate() }
        // A workout Health delivered while the app runs counts straight away.
        .onReceive(NotificationCenter.default.publisher(for: ExternalWorkoutStore.changed)) { _ in
            if !DemoData.isEnabled, !athlete.isDeleted, HealthWorkoutInbox.importNew(athlete: athlete, context: modelContext) > 0 { regenerate() }
        }
        // A calendar on the phone changed while the app is open.
        .onReceive(NotificationCenter.default.publisher(for: PhoneCalendars.changed).receive(on: RunLoop.main)) { _ in
            Task { await readPhoneCalendars() }
        }
        // A check-in answered on the Watch: filed as today's when the phone has none, then the day is planned again.
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("WatchCheckInInbox.arrived"))) { _ in fileWatchCheckIn() }
        // A "why" from the twin, tapped anywhere: its home is the Twin page.
        .onReceive(NotificationCenter.default.publisher(for: AcademyNavigation.openTwinRequested)) { _ in selectedTab = .academy }
        // A lesson picked in a briefing: Campus is its own tab now.
        .onReceive(AcademyNavigation.shared.$showingLessons) { asked in
            guard asked else { return }
            AcademyNavigation.shared.showingLessons = false
            selectedTab = .campus
        }
        .proPaywall(isPresented: $demoPaywall, athlete: athlete, feature: .skillBlocks)
    }

    private var doors: some View {
        chrome
        .sheet(item: $door) { DayDoorPage(door: $0, athlete: athlete) }
        .closesForRoutes(closeSheets)
        // Midnight, or a new time zone, with the app open: today's plan at once (B028, B036, B164).
        .modifier(DayChanged(run: regenerateIfNewDay))
    }

    private var links: some View {
        doors
        .sheet(item: $linkSheet, onDismiss: {
            if let workout = startFromLink {
                startFromLink = nil
                liveFromLink = LiveSessionLaunch(planned: workout.session(date: .now), kind: .gym)
            }
        }) { link in
            switch link {
            case .team(let code):
                MyTeamView(initialCode: code)
            case .workout(let code):
                SharedWorkoutSheet(initialCode: code, onSaved: { workout in
                    MyWorkoutsStore.upsert(workout)
                    selectedTab = .workout
                }, onStart: { workout in
                    startFromLink = workout
                })
            case .webLogin(let id):
                WebLoginApproveSheet(loginID: id)
            case .code:
                EmptyView()
            }
        }
        .fullScreenCover(item: $demoExercise) { item in
            if DemoData.initialExercise?.howTo == true {
                HowToSheet(item: item) { demoExercise = nil }
            } else {
                NavigationStack { ItemDetailView(item: item, closes: true) }
            }
        }
        .onAppear {
            guard let slug = DemoData.initialExercise?.slug else { return }
            demoExercise = CatalogueLoader.load(from: AppConfig.packsDirectory()).item(slug)
        }
        .fullScreenCover(item: $liveFromLink) { launch in
            GuardedLiveSession(athlete: athlete, apiClient: apiClient, planned: launch.planned, kind: launch.kind)
        }
        .alert("Couldn't open that code", isPresented: Binding(get: { linkMessage != nil }, set: { if !$0 { linkMessage = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(linkMessage ?? "")
        }
        .onChange(of: DeepLinkCenter.shared.pending) {
            Task { await openPendingLink() }
        }
    }

    private var lifecycle: some View {
        links
        // A tapped notification opens the screen it is about.
        .onAppear(perform: takePushRoute)
        .onChange(of: PushRoute.shared.tab) { takePushRoute() }
        // Quietly checks for the coach's news while the app is open.
        .task(id: scenePhase) { await pollLiveUpdates() }
        // A tap on the lock-screen card while the app is already open.
        .onReceive(NotificationCenter.default.publisher(for: IntentRoute.didChange)) { note in
            // The route rides along: Home may already have taken it off the shelf.
            switch (note.object as? String).flatMap(IntentRoute.init(rawValue:)) {
            case .workout?: _ = IntentRoute.take([.workout]); go(.workout)
            case .checkIn?, .reflection?, .tell?: go(.today)
            default: break
            }
        }
    }

    private func closeSheets() {
        showingMe = false
        showingWhatsNew = false
        linkSheet = nil
        door = nil
    }

    /// The tab a reminder, widget, Siri or a coach's message asks for, with nothing left standing over it.
    private func go(_ tab: AppTab) {
        guard !RouteGate.workoutOnScreen else { return }
        guard tab == .me else { closeSheets(); selectedTab = tab; return }
        // Me is open already: it takes the page it is asked for itself (`PushRoute.meSheet`).
        guard !showingMe else { return }
        closeSheets()
        selectedTab = .today
        Task {
            // Two sheets can't change at once: Me opens when the others are gone.
            _ = await RouteGate.clear()
            showingMe = true
        }
    }

    /// A plan built on an earlier day is rebuilt before anything waits for the network.
    private func regenerateIfNewDay() {
        guard !athlete.isDeleted else { return }
        if let built = PlanStore.shared.record?.builtAt, Calendar.current.isDateInToday(built) { return }
        regenerate()
    }

    public var body: some View {
        lifecycle
        // Back up when the athlete leaves the app, pick up other phones'
        // changes when they come back.
        .onChange(of: scenePhase) { _, phase in
            if phase == .background || phase == .active {
                Task { await backUp() }
            }
            if phase == .active {
                // Siri / Shortcuts: open the right tab (the screen takes the rest).
                switch IntentRoute.pending {
                case .workout?: _ = IntentRoute.take([.workout]); go(.workout)
                case .checkIn?, .reflection?, .tell?: go(.today)
                case .logPractice?: go(.progress)
                case nil: break
                }
                regenerateIfNewDay()
                // Before anything that waits for the network: is practice still on?
                Task { await readPhoneCalendars() }
                takePushRoute()
                StreakFreeze.protectTodayIfResting()
                fileWatchCheckIn()
                SessionRemoval.finishLeftovers(context: modelContext)
                showWhatsNewIfPending()
                Task {
                    await GoogleHealthSync.shared.refresh()
                    await ExternalWorkoutStore.refresh(sportSlug: athlete.activeSport?.sportSlug, birthDate: athlete.birthDate)
                    await HeartStore.refresh()
                    await MeasuredSleepStore.backfill()
                    NotificationCenter.default.post(name: Self.healthRefreshed, object: nil)
                    // A workout from Health counts as today's training straight away.
                    if !athlete.isDeleted, HealthWorkoutInbox.importNew(athlete: athlete, context: modelContext) > 0 { regenerate() }
                }
            }
            if phase == .active, !DemoData.isEnabled {
                // Set up without a connection: the exercises are asked for again each time the app comes back, not only at its next start.
                if CatalogueLoader.load(from: AppConfig.packsDirectory()).itemsBySlug.isEmpty, let slug = athlete.activeSport?.sportSlug {
                    Task {
                        await SportPackInstaller.install(slug: slug, context: modelContext)
                        if !athlete.isDeleted, athlete.modelContext != nil { regenerate() }
                    }
                }
                Task { await refreshAnimations() }
                Task { await LiveUpdates.shared.refresh(apiClient: apiClient) }
            }
        }
        .task {
            _ = RatingMoment.firstUse
            StreakFreeze.protectTodayIfResting()
            // Finished, but the app was closed on the effort question: done before the first plan is made.
            let ended = SessionLogger(modelContext: modelContext).endFinished()
            if !ended.isEmpty, !athlete.isDeleted {
                let sportSlug = athlete.activeSport?.sportSlug
                Task { for session in ended { await SessionLogger(modelContext: modelContext).writeToHealth(session, sportSlug: sportSlug) } }
            }
            // This week's plan first, before anything waits for the network (B036).
            if week == nil, !athlete.isDeleted { regenerate() }
            if !DemoData.isEnabled {
                await GoogleHealthSync.shared.refresh()
                await ExternalWorkoutStore.refresh(sportSlug: athlete.activeSport?.sportSlug, birthDate: athlete.birthDate)
                await HeartStore.refresh()
                await MeasuredSleepStore.backfill()
                NotificationCenter.default.post(name: Self.healthRefreshed, object: nil)
                guard !Task.isCancelled, !athlete.isDeleted, athlete.modelContext != nil else { return }
                HealthWorkoutInbox.importNew(athlete: athlete, context: modelContext)
            }
            workoutContext = WorkoutContext(athlete: athlete, apiClient: apiClient)
            #if os(iOS) && !APP_EXTENSION
            ProStore.shared.start(athlete: athlete)
            #endif
            if DemoData.showsPaywall { demoPaywall = true }
            // Nothing opens by itself on a first launch (#40, decision 16): Health is asked where it helps (the sleep
            // question, Me → Watch & Health), the tour waits in Help, What's new only tells people who had the app before.
            if !DemoData.isEnabled, whatsNewPending == nil {
                switch FirstOpen.news(hasHistory: hasHistory) {
                case .show(let items): whatsNewPending = items
                case .remember: FirstOpen.markSeen()
                case .nothing: break
                }
            }
            settleHelp()
            regenerate()
            await openPendingLink()
            showWhatsNewIfPending()
            await backUp()
            guard !Task.isCancelled, !athlete.isDeleted, athlete.modelContext != nil else { return }
            // Keep the offline packs current: newer exercises, cues and
            // animations arrive without re-running setup.
            if !DemoData.isEnabled {
                for slug in athlete.sports.map(\.sportSlug) {
                    await SportPackInstaller.install(slug: slug, context: modelContext)
                }
                guard !Task.isCancelled, !athlete.isDeleted, athlete.modelContext != nil else { return }
                regenerate()
                await refreshAnimations()
            }
        }
    }

    /// Pushes queued workouts and check-ins, syncs the backed-up documents
    /// (sports, games, plans, settings, Campus progress…) and pulls
    /// in recent workouts logged on another phone.
    private func backUp() async {
        guard !DemoData.isEnabled, !athlete.isDeleted, !backingUp else { return }
        backingUp = true
        defer { backingUp = false }
        SessionLogger(modelContext: modelContext).removeAbandoned()
        #if canImport(ActivityKit) && os(iOS) && !APP_EXTENSION
        if scenePhase == .active, liveFromLink == nil { WorkoutActivity.endLeftovers() }
        #endif
        #if os(iOS) && !APP_EXTENSION
        // Leaving the app: ask iOS for the few seconds the upload needs.
        let backgroundTask = UIApplication.shared.beginBackgroundTask(withName: "backup")
        defer { UIApplication.shared.endBackgroundTask(backgroundTask) }
        #endif
        let sync = SyncQueue(apiClient: apiClient, tokenStore: KeychainTokenStore(), modelContext: modelContext)
        await sync.drainPendingSessions()
        await sync.drainPendingCheckIns()
        let reached = await CloudSync.sync(athlete: athlete, context: modelContext, apiClient: apiClient)
        if reached {
            await CloudSync.restoreRows(athlete: athlete, context: modelContext, apiClient: apiClient, full: false)
            UserDefaults.standard.set(true, forKey: AdaptationBuilder.backupReadKey)
        }
        settleHelp()
        // Team and school calendars: new games, moved or cancelled practices, exams.
        if !athlete.isDeleted, scenePhase != .background {
            await CalendarSync.refresh(athlete: athlete, context: modelContext)
        }
        // Workouts and announcements from the coach.
        await CoachAssignments.refresh(apiClient: apiClient)
        await TeamAnnouncements.refresh(apiClient: apiClient)
        // Pain notes that waited for a connection, and who sees them (the pain page says so offline too).
        await HealthOutboxSender.flush(apiClient: apiClient)
        await TeamSharing.refresh(apiClient: apiClient)
        await PushSettings.syncIfNeeded(apiClient: apiClient)
        if !athlete.isDeleted, scenePhase != .background { regenerate() }
    }

    private func readPhoneCalendars() async {
        guard !DemoData.isEnabled, !athlete.isDeleted, athlete.modelContext != nil else { return }
        await CalendarSync.refresh(athlete: athlete, context: modelContext, phoneOnly: true)
    }

    private func pollLiveUpdates() async {
        guard scenePhase == .active, !DemoData.isEnabled else { return }
        for _ in 0..<2000 {
            try? await Task.sleep(for: .seconds(45))
            if Task.isCancelled { break }
            await LiveUpdates.shared.refresh(apiClient: apiClient)
        }
    }

    private func takePushRoute() {
        // During a workout the request waits; it is taken the next time the app comes to the front.
        guard let tab = PushRoute.shared.tab, !RouteGate.workoutOnScreen else { return }
        go(tab)
        PushRoute.shared.tab = nil
    }

    /// Shows what a link or QR code points to. A bare code (aos://ABC234)
    /// is looked up first: is it a team or a workout?
    private func openPendingLink() async {
        guard let link = DeepLinkCenter.shared.pending, !DemoData.isEnabled else { return }
        DeepLinkCenter.shared.handled()
        guard case .code(let code) = link else {
            linkSheet = link
            return
        }
        do {
            let info = try await apiClient.lookUpCode(code)
            if let resolved = DeepLink.resolved(code: code, kind: info.kind) {
                linkSheet = resolved
            } else {
                linkMessage = tr("This version of the app doesn't know what \(code) is — update ATHLE.")
            }
        } catch APIClient.APIError.http(status: 404, _) {
            linkMessage = tr("No team or workout has the code \(code).")
        } catch {
            linkMessage = tr("Couldn't reach ATHLE to open \(code) — check your connection and open the link again.")
        }
    }

    /// Fixed or re-assigned exercise animations, published on the server,
    /// arrive without a new app version (AnimationLibrary).
    private func refreshAnimations() async {
        await AnimationLibrary.shared.refresh(packsBaseURL: apiClient.baseURL.appending(path: "packs"))
        await KnowledgeReleaseStore.refresh(baseURL: apiClient.baseURL)
        // Tell ATHLE's extra words from the server (offline: the last download stays in use).
        await TellLexiconStore.shared.refresh(packsBaseURL: apiClient.baseURL.appending(path: "packs"))
        // A newer signed Campus pack (used from the next launch; offline the bundled one stays).
        await CampusPackUpdater.refresh(packsBaseURL: apiClient.baseURL.appending(path: "packs"))
    }

    /// Only while the app rests on a tab: never over a check-in, a workout, a link or a reminder's page (B037). Not shown
    /// now means asked again at the next tab change or return, and the build counts as seen only once it was on screen.
    private func showWhatsNewIfPending() {
        guard let items = whatsNewPending, !items.isEmpty, !showingWhatsNew, !showingMe, linkSheet == nil, liveFromLink == nil,
              IntentRoute.pending == nil, DeepLinkCenter.shared.pending == nil, !TabTop.somethingIsOpen else { return }
        showingWhatsNew = true
    }

    private var hasHistory: Bool { AdaptationBuilder.hasHistory(athlete) }

    /// Detail's start value and whether hints are for this athlete (`AdaptationBuilder`).
    private func settleHelp() {
        guard !DemoData.isEnabled, !athlete.isDeleted else { return }
        AdaptationBuilder.settle(athlete)
    }

    /// What arrived from the Watch: today's check-in, if the phone has none (`WatchCheckInInbox`), and finished workouts
    /// (`WatchSessionInbox`, B217).
    private func fileWatchCheckIn() {
        #if os(iOS) && canImport(WatchConnectivity) && !APP_EXTENSION
        guard !athlete.isDeleted, !DemoData.isEnabled else { return }
        let checkIn = WatchCheckInInbox.apply(athlete: athlete, context: modelContext)
        let workout = WatchSessionInbox.file(athlete: athlete, context: modelContext)
        if checkIn || workout { regenerate() }
        #endif
    }

    private func regenerate() {
        // The one place the plan is made; every screen reads PlanStore.
        week = PlanStore.shared.rebuild(for: athlete)
        WidgetSnapshotWriter.write(for: athlete, week: week)
        let settings = ReminderScheduler.settings
        if settings.anyEnabled {
            // The sport's own word ("Race", "Match"…) for a plain game.
            let event = AcademyContent.family(forSport: athlete.activeSport?.sportSlug).tokens["Event"] ?? "Game"
            let games = AthleteStats.upcomingCompetitions(athlete).map { (date: $0.date, kind: $0.kind == .game ? event : $0.kind.rawValue.capitalized) }
            let tomorrow = PlanStore.shared.eveningLines()
            Task { await ReminderScheduler.reschedule(games: games, tomorrow: tomorrow) }
        }
    }
}

/// The tab bar shrinks while scrolling (iOS 26), so it never covers content.
private struct CompactTabBar: ViewModifier {
    func body(content: Content) -> some View {
        #if os(iOS)
        if #available(iOS 26.0, *) {
            content.tabBarMinimizeBehavior(.onScrollDown)
        } else {
            content
        }
        #else
        content
        #endif
    }
}

/// "Delete my plan and give me a new one": the weekly plan is built from the
/// athlete's inputs, so deleting it means building a different one — a new
/// variant changes the generator's seed (different exercises, same rules).
enum PlanVariant {
    static let key = "plans.variant"
    static var current: Int { UserDefaults.standard.integer(forKey: key) }
    static func buildNew() { UserDefaults.standard.set(current + 1, forKey: key) }
    static func set(_ variant: Int) { UserDefaults.standard.set(variant, forKey: key) }
    static func backToOriginal() { UserDefaults.standard.removeObject(forKey: key) }
    static func seed(_ base: String, variant: Int = current) -> String { variant == 0 ? base : "\(base)-v\(variant)" }
}

/// Shared by the Today and Plan tabs so the two can never disagree about
/// what "this week" is.
enum WeeklyPlan {
    /// Posted after a check-in is saved or a workout is finished: the tab
    /// view rebuilds the week once, and the widgets and the Watch with it.
    static let inputsChanged = Notification.Name("ATHLE.weeklyPlanInputsChanged")

    /// What this week's plan is generated from (a plan variant other than the
    /// current one when building a new plan, and exercises to leave out).
    @MainActor
    static func input(for athlete: Athlete, variant: Int = PlanVariant.current, avoid: Set<String> = [],
                      catalogue: Catalogue? = nil, painAreas: Set<PainArea> = [], weekOf reference: Date = .now) -> PlanGeneratorInput? {
        guard let athleteSport = athlete.activeSport, let sportInfo = allSportsBySlug[athleteSport.sportSlug] else { return nil }
        let calendar = Calendar.current
        let weekStart = calendar.date(from: calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: reference)) ?? reference
        let basePosition = athleteSport.positionSlug.flatMap { slug in
            sportInfo.positions.first { $0.slug == slug }?.qualityProfile
        }
        let struggles: [Struggle] = Struggles.selected
        let positionProfile = struggles.isEmpty ? basePosition
            : Struggles.profile(base: basePosition ?? sportInfo.qualityProfile, struggles: struggles)
        let custom = PlanCustomizationStore.load()
        return PlanGeneratorInput(
            sportProfile: sportInfo.qualityProfile, positionProfile: positionProfile,
            seasonStart: athleteSport.seasonStart, seasonEnd: athleteSport.seasonEnd,
            weekStart: weekStart, birthDate: athlete.birthDate,
            trainsUnderCoach: athlete.trainsUnderCoach,
            equipmentAvailable: Set(athlete.equipmentAvailable),
            catalogue: catalogue ?? CatalogueLoader.load(from: AppConfig.packsDirectory()),
            seed: PlanVariant.seed("\(athlete.id)-\(Int(weekStart.timeIntervalSince1970))", variant: variant),
            timeBudgetMinutesPerSession: custom.settings.effectiveMinutesPerSession ?? 60,
            sportSlug: athleteSport.sportSlug, positionSlug: athleteSport.positionSlug, formatSlug: athleteSport.formatSlug,
            // While nobody has said when the season is: two gym days, unless the athlete set their own number (decision 5).
            sessionsPerWeek: custom.settings.effectiveSessionsPerWeek ?? (SeasonAnswer.isUnknown() ? StarterRules.unknownSeasonGymDays : nil),
            experience: TodayEngine.experience(of: athlete), avoid: avoid, painAreas: painAreas
        )
    }

    @MainActor
    /// The week that contains `reference` (this week by default; the plan of
    /// record also builds next week, so Sunday's "tomorrow" is real).
    static func generate(for athlete: Athlete, weekOf reference: Date = .now, catalogue: Catalogue? = nil) -> GeneratedWeek? {
        guard
            let athleteSport = athlete.activeSport,
            let sportInfo = allSportsBySlug[athleteSport.sportSlug]
        else { return nil }

        let calendar = Calendar.current
        let weekStart = calendar.date(
            from: calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: reference)
        ) ?? reference

        // The athlete's own say: how many gym days, which days, how long, and
        // their own version of any gym day.
        let custom = PlanCustomizationStore.load()
        guard let planInput = Self.input(for: athlete, catalogue: catalogue, weekOf: reference) else { return nil }
        let catalogue = planInput.catalogue
        let customized = PlanCustomizer.apply(custom, to: PlanGenerator.generate(planInput), catalogue: catalogue)
        // Every fifth week of the building phases is a planned deload, applied once at the end (phase 2.5): the
        // engine's sessions carry it from their own decision, `Deload.apply` lightens only the others.
        let isDeload = Deload.isDeloadWeek(weekStart: weekStart, anchor: athlete.createdAt, phase: customized.phase, calendar: calendar)
        let deloaded = customized
        // Every gym day the app built starts with a warm-up for the sport
        // (the athlete's own versions stay exactly as they made them).
        let warmUpContext = WorkoutModeContext(
            catalogue: catalogue, sport: sportInfo, positionSlug: athleteSport.positionSlug, formatSlug: athleteSport.formatSlug,
            equipment: Set(athlete.equipmentAvailable), trainsUnderCoach: athlete.trainsUnderCoach,
            age: PlanGenerator.ageInYears(birthDate: athlete.birthDate, now: .now), prepMoment: .beforePractice
        )
        let generated = GeneratedWeek(phase: deloaded.phase, weekStart: deloaded.weekStart, sessions: deloaded.sessions.map { session in
            if let slot = session.slot, custom.workout(for: .gym(slot)) != nil { return session }
            return WorkoutModeBuilder.withWarmUp(session, warmUpContext)
        })
        // Every game counts, whatever sport it's for: the body that plays a
        // basketball game on Friday shouldn't squat heavy on Thursday.
        // Free tapers for the next game; Pro for every game in the week.
        // Next week (built ahead by the plan of record) tapers as that Monday will.
        let competitions = ProGate.competitionsForTaper(PlannedGame.of(athlete).map(\.date), isPro: ProAccess.isPro,
                                                        now: max(reference, .now), calendar: calendar)
        let sportWords = SportLanguage.of(athleteSport.sportSlug, format: athleteSport.formatSlug)
        let lifts = custom.settings.effectiveSessionsPerWeek != nil ? 0
            : calendar.dateInterval(of: .weekOfYear, for: weekStart).map { PracticeSchedule.liftDays(in: $0, sport: sportWords, calendar: calendar) } ?? 0
        let tapered = WeekPlacement.afterTeamLifts(lifts, in: TaperApplier.apply(to: generated, competitions: competitions, contactLevel: sportInfo.contactLevel))
        // A practice cancelled today or later pulls a gym day onto that day.
        let startOfToday = calendar.startOfDay(for: .now)
        let freed = calendar.dateInterval(of: .weekOfYear, for: weekStart).map { PracticeSchedule.cancelledDays(in: $0, calendar: calendar) } ?? []
        let cancelled = freed.filter { $0 >= startOfToday }
        // A freed day that went by without real training didn't hold the gym session: it isn't spent on that day.
        let unused = freed.filter {
            $0 < startOfToday && !TodayEngine.demandingDay($0, athlete: athlete, sessions: athlete.sessions, catalogue: catalogue, calendar: calendar)
        }
        // `notHere`: freed days that can't hold a gym session. The week is placed as if practice were still on there.
        func place(_ notHere: [Date]) -> GeneratedWeek? {
            // Days the athlete picked win over the automatic placement.
            let placed = custom.settings.weekdays.isEmpty
                ? alignToSchedule(tapered, isPracticeDay: { PracticeSchedule.hasPractice(on: $0, calendar: calendar) || notHere.contains($0) },
                                  preferredDays: cancelled.filter { !notHere.contains($0) }, gameDays: PlannedGame.of(athlete).map(\.date),
                                  // Dry land already is a strength session: no gym day on top of it.
                                  isDryLandDay: { day in
                                      PracticeSchedule.hasPractice(on: day, calendar: calendar)
                                          && PracticeSchedule.kind(on: day, sport: sportWords, calendar: calendar)?.covers == .dryLand
                                  },
                                  // A gym session moved to keep a day off never goes after a hard practice.
                                  isHardPracticeDay: { TodayEngine.practiceIntensity(on: $0, calendar: calendar) == .hard },
                                  calendar: calendar)
                : PlanCustomizer.place(tapered, weekdays: custom.settings.weekdays, calendar: calendar)
            // The week they join in is planned from that day on, not from a Monday they weren't here for (F311).
            let joined = athlete.createdAt
            let started = custom.settings.weekdays.isEmpty && calendar.isDate(joined, equalTo: weekStart, toGranularity: .weekOfYear)
                ? placed.map { WeekPlacement.joinWeek($0, joined: joined, isNew: TodayEngine.experience(of: athlete) == .beginner,
                                                      isPracticeDay: { PracticeSchedule.hasPractice(on: $0, calendar: calendar) || notHere.contains($0) },
                                                      gameDays: PlannedGame.of(athlete).map(\.date), calendar: calendar) }
                : placed
            // Days the athlete can't train: the workout moves to the nearest free day.
            return BusyDays.moveOff(started, isPracticeDay: { PracticeSchedule.hasPractice(on: $0, calendar: calendar) },
                                    gameDays: PlannedGame.of(athlete).map(\.date), calendar: calendar)
        }
        let aligned = place(unused)
        // V6: each gym day of the week is built by the engine for that day
        // (its games, school and season); the athlete's own versions stay theirs.
        if let aligned, TodayEngine.isAvailable(catalogue) {
            func build(_ planned: GeneratedSession) -> GeneratedSession {
                if let slot = planned.slot, TodayEngine.ownVersion(.gym(slot), on: planned.date, catalogue: catalogue) != nil { return planned }
                // On a practice day the strength session follows practice (the same one Today shows).
                let practiceDay = PracticeSchedule.hasPractice(on: planned.date, calendar: calendar)
                // The day before a game and the day after it the engine decides, as it will on the day: asking for a gym
                // session here showed 40 minutes that became a 20-minute primer in the morning (Project Zero B9).
                let besideGame = PlannedGame.of(athlete).contains { game in
                    abs(calendar.dateComponents([.day], from: calendar.startOfDay(for: game.date), to: calendar.startOfDay(for: planned.date)).day ?? 9) == 1
                }
                // "Right here" too: the week shows the same workout as today's card.
                let here = TodayEngine.rightHere(athlete, sessions: athlete.sessions, date: planned.date, experience: TodayEngine.experience(of: athlete),
                                                 daysToNextGame: nil, calendar: calendar)
                let ask: SessionType? = practiceDay ? .afterPractice : besideGame || here ? nil : .gymDevelopment
                guard var built = TodayEngine.session(ask, athlete: athlete,
                                                      sessions: athlete.sessions, catalogue: catalogue,
                                                      date: planned.date, plannedGymDay: true, offered: false) else { return planned }
                built.slot = planned.slot
                return TodayEngine.insteadOfOwn(built, planned.slot.map { .gym($0) }, on: planned.date, catalogue: catalogue) ?? built
            }
            var week = GeneratedWeek(phase: aligned.phase, weekStart: aligned.weekStart, sessions: aligned.sessions.map(build))
            let easy = custom.settings.weekdays.isEmpty
                ? week.sessions.filter { session in cancelled.contains { calendar.isDate($0, inSameDayAs: session.date) } && WeekPlacement.isEasy(session) } : []
            if !easy.isEmpty, let usual = place(unused + easy.map { calendar.startOfDay(for: $0.date) }) {
                week = GeneratedWeek(phase: usual.phase, weekStart: usual.weekStart, sessions: usual.sessions.map(build))
            }
            // Exam weeks: two sessions at most (each already shorter from the engine).
            if ScheduleStore.isExamWeek(weekStart, calendar: calendar) { week = ExamWeek.fewer(week) }
            if !easy.isEmpty { week = WeekPlacement.giveBack(week, easy: easy, calendar: calendar) }
            return isDeload ? Deload.apply(to: week) : week
        }
        // Exam weeks: fewer, shorter sessions — already lighter, so the deload isn't stacked on them.
        guard let aligned else { return nil }
        if ScheduleStore.isExamWeek(weekStart, calendar: calendar) { return ExamWeek.lighten(aligned) }
        return isDeload ? Deload.apply(to: aligned) : aligned
    }

    /// Gym days go on free days away from games first, then after a practice
    /// two or more days from a game, spread across the week, never on a game day.
    static func alignToSchedule(_ week: GeneratedWeek?, practiceWeekdays: Set<Int>, gameDays: [Date], calendar: Calendar = .current) -> GeneratedWeek? {
        alignToSchedule(week, isPracticeDay: { practiceWeekdays.contains(calendar.component(.weekday, from: $0)) },
                        preferredDays: [], gameDays: gameDays, calendar: calendar)
    }

    /// The same, for a schedule that changes week to week (a team calendar).
    /// The rules live in Foundation (`WeekPlacement.align`) so the developer
    /// portal's simulator places gym days exactly as the app does.
    static func alignToSchedule(_ week: GeneratedWeek?, isPracticeDay: (Date) -> Bool, preferredDays: [Date],
                                gameDays: [Date], isDryLandDay: (Date) -> Bool = { _ in false },
                                isHardPracticeDay: (Date) -> Bool = { _ in false },
                                calendar: Calendar = .current) -> GeneratedWeek? {
        WeekPlacement.align(week, isPracticeDay: isPracticeDay, preferredDays: preferredDays, gameDays: gameDays,
                            isDryLandDay: isDryLandDay, isHardPracticeDay: isHardPracticeDay, calendar: calendar)
    }
}

/// Small, pure helpers over the athlete's own data that more than one tab
/// shows.
@MainActor
enum AthleteStats {
    static func todaysCheckIn(_ athlete: Athlete) -> CheckIn? {
        athlete.checkIns.first { Calendar.current.isDateInToday($0.date) }
    }

    static func upcomingCompetitions(_ athlete: Athlete) -> [Competition] {
        let today = Calendar.current.startOfDay(for: .now)
        return athlete.competitions
            .filter { Calendar.current.startOfDay(for: $0.date) >= today }
            .sorted { $0.date < $1.date }
    }

    static func daysUntil(_ date: Date) -> Int {
        let calendar = Calendar.current
        return calendar.dateComponents([.day], from: calendar.startOfDay(for: .now), to: calendar.startOfDay(for: date)).day ?? 0
    }

    /// The one streak: days with a check-in or a workout, and rest never
    /// breaks it. Up to two days in a row without either are rest days
    /// (they neither count nor break it); sick, travel, holiday and
    /// head-injury days (StreakFreeze) are skipped however many. Today not
    /// done yet is never a missed day. Only three days away in a row end it.
    static let restDaysAllowed = 2

    static func streak(checkInDates: [Date], sessionDates: [Date], frozen: Set<String> = StreakFreeze.days(),
                       now: Date = .now, calendar: Calendar = .current) -> Int {
        let active = Set((checkInDates + sessionDates).map { calendar.startOfDay(for: $0) })
        let today = calendar.startOfDay(for: now)
        var day = today
        var count = 0
        var rest = 0
        for _ in 0..<3650 {
            if active.contains(day) {
                count += 1
                rest = 0
            } else if day != today, !frozen.contains(DayKey.of(day, calendar: calendar)) {
                rest += 1
                if rest > restDaysAllowed { break }
            }
            guard let previous = calendar.date(byAdding: .day, value: -1, to: day) else { break }
            day = previous
        }
        return count
    }

    static func sportName(_ athlete: Athlete) -> String {
        guard let slug = athlete.activeSport?.sportSlug else { return "" }
        return allSportsBySlug[slug]?.name ?? displayName(forSlug: slug)
    }

    static func phaseLabel(_ phase: SeasonPhase?) -> String {
        switch phase {
        case .offSeason: "Off-season"
        case .preSeason: "Pre-season"
        case .inSeason: "In-season"
        case .postSeason: "Post-season"
        case nil: "This week"
        }
    }
}

private extension WhatsNewPlace {
    var tab: AppTab {
        switch self {
        case .home: .today
        case .body: .academy
        case .campus: .campus
        case .workout: .workout
        case .me: .me
        }
    }
}

/// The day changed while the app is open.
private struct DayChanged: ViewModifier {
    let run: () -> Void

    func body(content: Content) -> some View {
        #if os(iOS)
        content.onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in run() }
        #else
        content
        #endif
    }
}
