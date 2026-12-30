import Charts
import SwiftUI
#if os(iOS)
import UIKit
#endif

// The body page (#40, canon 3.4; still named "Twin" until the name test, `AreaNames.body`): one line on top when there is
// something true to say, safety first; the body with its readings in words; "Something hurts" right under it; tiles only
// with data; then what changed, what ATHLE knows about you and Tell ATHLE. In the first days every line says when its
// value comes, and one button does what brings the next one. The page decides no training: it reads `DayFacts`, as Home.

extension BriefingTopic {
    var color: Color {
        switch self {
        case .recovery: AppTheme.cyan
        case .strength: AppTheme.orange
        case .mind: AppTheme.purple
        case .fuel: AppTheme.yellow
        }
    }
}

extension TwinInsightKind {
    var topic: BriefingTopic? {
        switch self {
        case .sleepBeforeGames, .recoveryAfterGames, .sleepBase, .irregularSleep, .sleepAffectsPractice: .recovery
        case .strengthNotSpeed, .strengthRising, .consistentTraining, .loadSpike: .strength
        case .mistakeReplay, .pressureConfidence, .stressAndSleep: .mind
        case .gameDayFuel: .fuel
        }
    }
}

/// Reading serif (New York on iOS) for the coach's voice and the briefings.
/// Scales with the athlete's text size (Dynamic Type): the long reads are
/// the screens where it matters most.
extension Font {
    static func reading(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        #if os(iOS)
        let scaled = UIFontMetrics(forTextStyle: .body).scaledValue(for: size)
        #else
        let scaled = size
        #endif
        return .system(size: scaled, weight: weight, design: .serif)
    }
}

/// Where the body page goes one level down.
enum TwinRoute: Hashable {
    /// Sleep, Recovery, Trained today, Muscles: one page each.
    case reading(TwinReading.Kind)
    case hrv, resting
    /// "What changed", on a part, with one change open.
    case changes(WhatChanged.Part, open: String? = nil)
    case allHealth
    case evidence(String)
    case knows
}

struct AcademyHomeView: View {
    let athlete: Athlete

    /// Everything the page shows, worked out once per change (`reload`), never per redraw.
    struct Model {
        var state = AcademyState()
        var facts = DayFacts(minute: 0)
        var body = BodyToday.empty
        var report: TwinReport?
        var records: [PerformanceRecord] = []
        var knowledge = TwinKnowledge(lines: [], learning: [], legRecoveryDays: nil)
        var effects: [TwinPlanEffect] = []
        var letter: TwinLetter?
        var readings: [TwinReading] = []
        var changes: [TwinChange] = []
        var hrv: [TwinPoint] = []
        var distance: [TwinPoint] = []
        var heat: [MuscleTraining.GroupWeek] = []
        var recovering: [(region: GymRegion, days: Int)] = []
        var readinessDays: [(date: Date, band: ReadinessBand?)] = []
        var calm: [TwinPoint] = []
        var felt: [TwinPoint] = []
        var stressShift: Double?
        var sources = ""
        var finishedWorkouts = 0
        var trainsRegularly = false
        var loaded = false

        func reading(_ kind: TwinReading.Kind) -> TwinReading? { readings.first { $0.kind == kind } }
    }

    private enum Sheet: String, Identifiable {
        case tell, tests, trends, exercises, games, history, addResult, support, goals, health, help
        var id: String { rawValue }
    }

    struct ReadingTarget: Identifiable {
        let briefing: Briefing
        let insight: TwinInsight?
        var id: String { briefing.id }
    }

    @State private var model = Model()
    @State private var catalogue = Catalogue()
    @State private var path: [TwinRoute] = []
    @State private var sheet: Sheet?
    @State private var briefing: ReadingTarget?
    @State private var openRecord: PerformanceRecord?
    @State private var rating: Session?
    @State private var showingInterview = false
    @State private var showingWeek = false
    @State private var showingProPage = false
    /// "Got it": shown after a correction so the athlete sees it was used.
    @State private var note: String?
    /// The part of "What ATHLE knows" a link asked for.
    @State private var knowsTarget: String?
    @State private var onScreen = false
    /// Everything Apple Health holds, for "All health data" and the week on the body.
    @StateObject private var health = HealthInsightsViewModel()
    @ObservedObject private var navigation = AcademyNavigation.shared
    /// When "What ATHLE knows about you" was last open: what came after it is new.
    @AppStorage("ui.knowsSeen") private var knowsSeen = 0.0
    @State private var hintClosed = false
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dayDoors) private var doors
    /// A reading zooms out of its slot on the stage (iOS 18).
    @Namespace private var twinZoom

    private var sportSlug: String? { athlete.activeSport?.sportSlug }
    private var age: Int { PlanGenerator.ageInYears(birthDate: athlete.birthDate, now: .now) }
    private var family: SportFamily { AcademyContent.family(forSport: sportSlug) }
    private var visibleLines: [KnowledgeLine] { TwinKnowledgeStore.visible(model.knowledge, state: model.state) }

    var body: some View {
        NavigationStack(path: $path) {
            page
                .toolbar(.hidden, for: .navigationBar)
                .navigationDestination(for: TwinRoute.self) { route in destination(route) }
        }
        .onAppear(perform: appear)
        .onDisappear { onScreen = false }
        .task { await health.load() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { reload(); Task { await health.load() } }
        }
        // The exercises arrived while the twin was open (a new phone, an update).
        .onReceive(NotificationCenter.default.publisher(for: CatalogueLoader.changed)) { _ in
            catalogue = Catalogue()
            reload()
        }
        // A workout from Health imported or answered while the page is open, and every other input: a night read in the
        // morning, a check-in, a rating (B106). Reading posts nothing itself, so there is no loop.
        .onChange(of: athlete.sessions.count) { reload() }
        .onReceive(NotificationCenter.default.publisher(for: WeeklyPlan.inputsChanged)) { _ in if onScreen { reload() } }
        .onChange(of: health.phase) { openHealthForScreenshots() }
        .onChange(of: navigation.pendingBriefingID) { openPendingBriefing() }
        .onChange(of: navigation.pendingInterview) { openPendingInterview() }
        .onChange(of: navigation.pendingTwinSheet) { openPendingTwinSheet() }
        .modifier(covers)
        .sheet(item: $sheet, onDismiss: reload) { sheet in page(for: sheet) }
        .sheet(item: $openRecord, onDismiss: reload) { record in PerformanceDetailSheet(record: record) }
        .sheet(item: $rating, onDismiss: reload) { session in SessionEditSheet(session: session, catalogue: catalogue) }
        .proFeature(isPresented: $showingProPage, athlete: athlete, feature: .exerciseProgress)
        .closesForRoutes(closeEverything)
    }

    // MARK: The page

    private var isFirstDays: Bool {
        model.loaded && BodyPage.isFirstDays(sleepNights: model.body.sleepNights, hasRecovery: model.body.recovery != nil, hasHistory: model.body.hasHistory)
    }

    private var page: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                AcademyPageSwitcher(name: athlete.displayName, title: AreaNames.body)
                topLines
                TwinStage(today: model.body, sleep: model.reading(.sleep), recoveryLit: model.body.bodySignsOff && model.body.held == nil,
                          heat: TwinHeat.map(model.heat), firstDays: isFirstDays, loaded: model.loaded, zoom: twinZoom) { kind in
                    Hints.done(.readings)
                    path.append(.reading(kind))
                }
                .padding(.top, Space.l)
                if showsHint {
                    HintLine(hint: .readings) { hintClosed = true }.padding(.top, Space.xs)
                }
                // Straight under the figure, so it is on the first screen of a small iPhone.
                RowGroup { PlainRow(title: BodyPage.hurts) { doors?.hurts() }.accessibilityIdentifier("body.hurts") }
                    .padding(.top, Space.s)
                nextStepButton
                tiles
                VStack(spacing: Space.s) { rows }.padding(.top, Layout.section)
                if model.loaded, !isFirstDays { DetailControl().padding(.top, Layout.section) }
                Color.clear.frame(height: Space.xl)
            }
            .padding(.horizontal, Layout.page)
            .padding(.vertical, Space.xs)
        }
        .scrollIndicators(.hidden)
        .appScreen(.hero, sportSlug: sportSlug)
    }

    private var showsHint: Bool {
        model.loaded && !isFirstDays && !hintClosed && model.facts.painLine == nil && !model.facts.isHeld
            && Hints.mayShow(.readings, regular: model.trainsRegularly)
    }

    // MARK: The line on top

    /// Pain that keeps coming back: read in full, on its own card, before anything else.
    private var cameBack: KnowledgeLine? { visibleLines.first(where: \.safety) }

    private var lines: [BodyPage.TopLine] {
        guard model.loaded else { return [] }
        return BodyPage.topLines(model.facts, painCameBack: cameBack != nil, flat: visibleLines.contains { $0.id == "body.flat" },
                                 feelsNormal: model.body.feelsNormal)
    }

    @ViewBuilder private var topLines: some View {
        let lines = lines
        if !lines.isEmpty || cameBack != nil {
            VStack(alignment: .leading, spacing: Space.s) {
                ForEach(lines, id: \.text) { topLine($0) }
                if let cameBack { cameBackCard(cameBack) }
            }
            .padding(.top, Space.l)
        }
    }

    @ViewBuilder
    private func topLine(_ line: BodyPage.TopLine) -> some View {
        let text = Text(verbatim: line.text)
            .scaledFont(size: 20, weight: .regular, relativeTo: .title3)
            .tracking(-0.2)
            .foregroundStyle(AppTheme.ink)
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
        if line.opens == .nowhere {
            text
        } else {
            Button { open(line.opens) } label: {
                HStack(spacing: Space.s) {
                    text
                    Image(systemName: "chevron.right").font(.footnote.weight(.medium)).foregroundStyle(AppTheme.secondaryText).accessibilityHidden(true)
                }
                .frame(minHeight: Layout.barButton)
                .contentShape(Rectangle())
            }
            .buttonStyle(.pressable)
        }
    }

    private func open(_ target: BodyPage.TopLine.Opens) {
        switch target {
        case .headInjury: doors?.paused()
        case .help: sheet = .help
        case .workout: openRoute("workout")
        case .nowhere: break
        }
    }

    private func cameBackCard(_ line: KnowledgeLine) -> some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Text("Worth getting checked").font(.footnote.weight(.medium)).foregroundStyle(AppTheme.danger)
            Text(line.text)
                .scaledFont(size: 20, weight: .regular, relativeTo: .title3)
                .foregroundStyle(AppTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(Layout.card)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppTheme.tile, in: RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous).strokeBorder(AppTheme.danger.opacity(0.35), lineWidth: 1)
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: The one button of the first days

    private var questionIDs: [String] { AcademyContent.intake(forSport: sportSlug).map(\.id) }
    private var questionsAnswered: Int { model.state.intakeDraft.map { AcademyStore.answeredCount($0.answers, of: questionIDs) } ?? 0 }
    private var questionsLeft: Int { max(0, questionIDs.count - questionsAnswered) }
    /// Never answered, or skipped from the first to the last question: the row stays, with its button (B119).
    private var questionsOpen: Bool { model.state.intakeDoneAt == nil || model.state.intake.isEmpty }

    @ViewBuilder private var nextStepButton: some View {
        let missing = isFirstDays || model.body.recovery == nil || model.body.muscles.isEmpty || model.body.sleepNights == 0
        // A skipped interview isn't offered again as the page's button; its row stays under "What ATHLE knows".
        let step = model.loaded ? BodyPage.nextStep(model.facts, finishedWorkouts: model.finishedWorkouts, readingsMissing: missing,
                                                    questionsOpen: model.state.intakeDoneAt == nil && questionsLeft > 0) : nil
        if let step {
            Button { run(step) } label: { Text(title(step)).frame(maxWidth: .infinity) }
                .buttonStyle(.primary)
                .padding(.top, Space.m)
                .accessibilityIdentifier("body.next")
        }
    }

    private func title(_ step: BodyPage.NextStep) -> String {
        switch step {
        case .firstWorkout: "Start your first workout"
        case .checkIn: "Check in"
        case .questions:
            questionsAnswered > 0 ? (questionsLeft == 1 ? tr("1 question left") : tr("\(questionsLeft) questions left"))
                : (questionsLeft == 1 ? tr("1 question about you") : tr("\(questionsLeft) questions about you"))
        }
    }

    private func run(_ step: BodyPage.NextStep) {
        switch step {
        case .firstWorkout: openRoute("workout")
        case .checkIn: openRoute("checkin")
        case .questions: showingInterview = true
        }
    }

    private func openRoute(_ host: String) {
        if let url = URL(string: "athle://\(host)") { _ = IntentRoute.open(url) }
    }

    // MARK: Tiles and rows

    private var lift: TwinChange? { WhatChanged.lift(model.changes) }
    private var week: [TwinPoint] { BodyPage.lastWeek(model.reading(.sleep)?.series ?? [], now: .now) }

    @ViewBuilder private var tiles: some View {
        let nights = week
        if BodyTiles.hasAny(sleep: nights, today: model.body, lift: lift) {
            BodyTiles(sleep: nights, today: model.body, hrv: model.hrv, lift: lift,
                      onSleep: { path.append(.reading(.sleep)) }, onHRV: { path.append(.hrv) },
                      onStrength: { path.append(.changes(.strength, open: lift?.id)) })
                .padding(.top, Space.l)
        }
    }

    @ViewBuilder private var rows: some View {
        if !model.changes.isEmpty || !model.records.isEmpty {
            let headline = WhatChanged.headline(model.changes, shownLift: lift?.id) ?? lift
            BodyRow(title: BodyPage.changed, detail: headline.map { "\(AppLanguage.t($0.name)) \($0.short)" } ?? tr("Records and tests")) {
                path.append(.changes(headline.map(WhatChanged.part(of:)) ?? .strength))
            }
        }
        if let about = knowsDetail {
            BodyRow(title: BodyPage.knows, detail: about, badge: newCount > 0 ? AppLanguage.fill(AppLanguage.t("%@ new"), ["\(newCount)"]) : nil) { path.append(.knows) }
        }
        BodyRow(title: "Tell ATHLE", detail: isFirstDays ? BodyPage.tellExampleFirstDays : BodyPage.tellExample) { sheet = .tell }
            .accessibilityIdentifier("body.tell")
    }

    /// Lines first seen since the page was last open, and a letter that is still closed.
    private var newCount: Int {
        let seen = model.state.knowledgeFirstSeen ?? [:]
        let since = max(knowsSeen, Date.now.addingTimeInterval(-7 * 86_400).timeIntervalSince1970)
        return visibleLines.filter { (seen[$0.id] ?? .distantPast).timeIntervalSince1970 > since }.count + (model.letter == nil ? 0 : 1)
    }

    /// The newest known line, else the counter closest to known; nil: nothing yet, so no row.
    private var knowsDetail: String? {
        let seen = model.state.knowledgeFirstSeen ?? [:]
        if let newest = visibleLines.filter({ !$0.safety }).max(by: { (seen[$0.id] ?? .distantPast) < (seen[$1.id] ?? .distantPast) }) { return newest.text }
        guard let next = TwinPage.stillLearning(model.knowledge.learning, limit: 1).first, next.have > 0 else {
            return visibleLines.isEmpty && model.letter == nil ? nil : tr("Only you see this page.")
        }
        return next.progress
    }

    // MARK: One level down

    @ViewBuilder
    private func destination(_ route: TwinRoute) -> some View {
        switch route {
        case .reading(.recovery):
            RecoveryPage(today: model.body, resting: model.reading(.recovery), lines: known(["body.flat"]), sources: model.sources,
                         onCheckIn: { openRoute("checkin") }, open: { path.append($0) })
                .zoomDestination(TwinReading.Kind.recovery, in: twinZoom)
        case .reading(.sleep):
            if let reading = model.reading(.sleep) {
                SleepPage(today: model.body, reading: reading, lines: known(reading.lineIDs), onCheckIn: { openRoute("checkin") },
                          onConnect: { sheet = .health }, open: { path.append($0) })
                    .zoomDestination(TwinReading.Kind.sleep, in: twinZoom)
            }
        case .reading(.week):
            TrainedTodayPage(today: model.body, week: model.reading(.week), lines: known(["training.rhythm", "training.practice"]),
                             onRate: { id in rating = athlete.sessions.first { $0.clientId == id } }, onWeek: { showingWeek = true },
                             open: { path.append($0) })
                .zoomDestination(TwinReading.Kind.week, in: twinZoom)
        case .reading(.legs):
            MusclesPage(today: model.body, lines: known(["body.legs"]), onWeek: { showingWeek = true }, open: { path.append($0) })
                .zoomDestination(TwinReading.Kind.legs, in: twinZoom)
        case .hrv:
            BodySignPage(sign: .hrv, today: model.body, series: model.hrv, band: TwinBand.of(model.hrv.suffix(28).map(\.value), need: 14),
                         lines: known(["body.hrv"]), open: { path.append($0) })
        case .resting:
            let reading = model.reading(.recovery)
            BodySignPage(sign: .resting, today: model.body, series: reading?.series ?? [], band: reading?.band,
                         lines: known(["body.heart", "body.easyRuns"]), open: { path.append($0) })
        case .changes(let part, let open):
            WhatChangedPage(open: open, part: part, changes: model.changes, records: model.records, week: model.reading(.week), distance: model.distance,
                            mind: MindWidget(calm: model.calm, felt: model.felt, shift: model.stressShift), hasHealth: health.phase == .ready,
                            lines: visibleLines, actions: changeActions)
        case .allHealth: MoreHealthInsightsView(model: health, age: age, readinessDays: model.readinessDays,
                                                       recoveryWord: model.body.shownRecovery?.band.word) { sheet = .health }
        case .evidence(let id):
            if let line = model.knowledge.lines.first(where: { $0.id == id }) {
                TwinEvidenceView(line: line) {
                    if !line.safety {
                        NotRightRow(line: line, inPlan: model.effects.contains { $0.id == line.id }, fix: fix(for: line)) {
                            hide(line)
                            if path.last == TwinRoute.evidence(id) { path.removeLast() }
                        }
                    }
                }
            }
        case .knows: knows
        }
    }

    private func known(_ ids: [String]) -> [KnowledgeLine] { ids.compactMap { id in visibleLines.first { $0.id == id } } }

    private var changeActions: WhatChangedPage.Actions {
        WhatChangedPage.Actions(evidence: { path.append(.evidence($0)) }, record: { openRecord = $0 }, addResult: { sheet = .addResult },
                                tests: { sheet = .tests }, exercises: { if ProAccess.isPro { sheet = .exercises } else { showingProPage = true } },
                                trends: { sheet = .trends }, health: { path.append(.allHealth) })
    }

    private var knows: some View {
        var content = KnowsPage.Content()
        content.letter = model.letter
        content.portrait = TwinPage.portrait(lines: visibleLines, known: Set(model.knowledge.lines.map(\.id)), insights: model.report?.insights ?? [],
                                             strengths: model.report?.strengths ?? [], effects: model.effects)
        content.effects = model.effects
        content.read = Set(model.state.read.keys)
        content.learning = TwinPage.stillLearning(model.knowledge.learning, limit: 2)
        content.questionsLeft = questionsOpen ? questionsLeft : nil
        content.questionsAnswered = questionsAnswered
        content.goals = Struggles.selected.prefix(3).map(\.title)
        content.hiddenCount = model.knowledge.lines.filter { model.state.knowledgeHidden?[$0.id] != nil && !$0.safety }.count
        content.hasData = model.state.hasData
        content.sources = model.sources
        return KnowsPage(content: content, actions: knowsActions, note: $note, target: $knowsTarget)
            .onAppear { knowsSeen = Date.now.timeIntervalSince1970 }
    }

    private var knowsActions: KnowsPage.Actions {
        KnowsPage.Actions(
            closeLetter: { letter in
                TwinKnowledgeStore.closeLetter(letter.month)
                withAnimation { model.letter = nil }
            },
            evidence: { path.append(.evidence($0)) },
            briefing: { read, insight in
                AcademyEvent.log(.insightOpened)
                briefing = ReadingTarget(briefing: read, insight: insight)
            },
            fix: { fix(for: $0) }, hide: { hide($0) }, learn: { learningAction($0) },
            questions: { showingInterview = true }, goals: { sheet = .goals }, support: { sheet = .support },
            showHidden: {
                TwinKnowledgeStore.showHidden()
                note = nil
                NotificationCenter.default.post(name: WeeklyPlan.inputsChanged, object: nil)
                reload()
            },
            delete: {
                Task {
                    await CloudSync.deleteTwin()
                    reload()
                }
            })
    }

    /// Where a line's data can be changed: training lines read logged workouts (each with its edit pencil), game
    /// lines the games and their ratings. Body, sleep and mind lines come from Health and check-ins: hide only.
    private func fix(for line: KnowledgeLine) -> LineFix? {
        if line.area == .training || line.id == "body.legs" {
            return LineFix(title: "Fix what it read") { sheet = .history }
        }
        if line.area == .games {
            return LineFix(title: "Fix what it read") { sheet = .games }
        }
        return nil
    }

    /// "Not right?": the line goes, and the plan stops using it now — the week is rebuilt (the gym planner's history
    /// reads hidden lines).
    private func hide(_ line: KnowledgeLine) {
        let usedInPlan = model.effects.contains { $0.id == line.id }
        TwinKnowledgeStore.hide(line.id)
        withAnimation { note = usedInPlan ? "Hidden. Your plan stops using it." : "Hidden." }
        NotificationCenter.default.post(name: WeeklyPlan.inputsChanged, object: nil)
        reload()
    }

    /// The one thing that adds what an item is missing, when there is one to do right now (nothing for what only time or
    /// a watch can add).
    private func learningAction(_ item: LearningItem) -> (title: String, run: () -> Void)? {
        switch item.id {
        case "habits.sleep", "training.sleep":
            return model.body.checkedIn ? nil : ("Check in", { openRoute("checkin") })
        case "games.best":
            // Only the newest past game: the hub offers a result for that one.
            guard let last = athlete.competitions.filter({ $0.date < .now }).max(by: { $0.date < $1.date }),
                  CompetitionStore.rating(for: last.id) == nil else { return nil }
            return ("Rate one", { sheet = .games })
        default:
            return nil
        }
    }

    // MARK: Sheets

    private var covers: Covers {
        Covers(week: $showingWeek, briefing: $briefing, interview: $showingInterview, reload: reload,
               weekPage: { TwinWeekView(weeks: model.heat, recovering: model.recovering, health: health, training: trainedSessions,
                                        showsHRV: DetailLevel.current() == .full) },
               briefingPage: { target in
                   BriefingReaderView(briefing: target.briefing, insight: target.insight, alreadyRead: model.state.read[target.briefing.id] != nil,
                                      familyID: AcademyContent.familyID(forSport: sportSlug))
               },
               interviewPage: { IntakeInterviewView(sportSummary: meta, sportSlug: sportSlug, startAt: nil) })
    }

    /// The three full pages, apart from the sheets so the compiler reads each on its own.
    private struct Covers: ViewModifier {
        @Binding var week: Bool
        @Binding var briefing: ReadingTarget?
        @Binding var interview: Bool
        let reload: () -> Void
        let weekPage: () -> TwinWeekView
        let briefingPage: (ReadingTarget) -> BriefingReaderView
        let interviewPage: () -> IntakeInterviewView

        func body(content: Content) -> some View {
            content
                .fullScreenCover(isPresented: $week) { weekPage() }
                .fullScreenCover(item: $briefing, onDismiss: reload) { target in briefingPage(target) }
                .fullScreenCover(isPresented: $interview, onDismiss: reload) { interviewPage() }
        }
    }

    /// A workout that was only opened is no training.
    private var trainedSessions: [TwinWeek.Training] {
        athlete.sessions.filter { $0.endedAt != nil || !$0.sets.isEmpty }.map { TwinWeek.Training(date: $0.startedAt, minutes: $0.minutes) }
    }

    @ViewBuilder
    private func page(for sheet: Sheet) -> some View {
        let changed = { NotificationCenter.default.post(name: WeeklyPlan.inputsChanged, object: nil) }
        switch sheet {
        case .tell:
            TellView(athlete: athlete, catalogue: catalogue,
                     plannedGymDay: PlanStore.shared.thisWeek?.sessions.contains { Calendar.current.isDateInToday($0.date) } ?? false,
                     onChanged: changed)
        case .tests: BenchmarksView(sportSlug: sportSlug)
        case .trends: TrendsSheet(athlete: athlete, sessions: athlete.sessions)
        case .exercises: ExerciseProgressListView(sessions: athlete.sessions.sorted { $0.startedAt > $1.startedAt }, catalogue: catalogue)
        case .games: CompetitionHubView(athlete: athlete, onChanged: changed)
        case .history: SessionHistoryView()
        case .addResult: AddPerformanceSheet()
        case .support: SupportSheet()
        case .goals: StrugglesSheet(onSaved: changed)
        case .health: HealthConnectionView(athlete: athlete)
        case .help: SafetyCenterView()
        }
    }

    private func closeEverything() {
        sheet = nil
        briefing = nil
        openRecord = nil
        rating = nil
        showingWeek = false
        showingInterview = false
        showingProPage = false
    }

    /// "Central midfielder · Soccer · In season", for the questions' first page.
    private var meta: String {
        guard let sport = athlete.activeSport else { return tr("Add your sport in Me") }
        var parts: [String] = []
        if let position = sport.positionSlug,
           let name = allSportsBySlug[sport.sportSlug]?.positions.first(where: { $0.slug == position })?.name {
            parts.append(AppLanguage.t(name))
        }
        parts.append(AppLanguage.t(AthleteStats.sportName(athlete)))
        parts.append(AppLanguage.t(AthleteStats.phaseLabel(PhaseCalculator.phase(today: .now, seasonStart: sport.seasonStart, seasonEnd: sport.seasonEnd))))
        return parts.joined(separator: " · ")
    }

    // MARK: Links into this page

    private func appear() {
        onScreen = true
        reload()
        AcademyEvent.log(.twinViewed)
        openForScreenshots()
        openPendingBriefing()
        openPendingInterview()
        openPendingTwinSheet()
    }

    /// `-tab academy -sheet intake|week|know|learning|evidence|health|health2|healthAll`.
    private func openForScreenshots() {
        guard DemoData.initialTab == .academy, let name = DemoData.initialSheet, path.isEmpty else { return }
        switch name {
        case "intake": showingInterview = true
        case "week": showingWeek = true
        // The words come in `-demo.tellText "…"` and wait like Siri's. Read straight from the launch arguments they could never
        // be taken away, and a slow start brought them a second time.
        case "tell":
            guard sheet == nil else { return }
            if let said = UserDefaults.standard.string(forKey: "demo.tellText") { IntentRoute.prefillTell(said) }
            sheet = .tell
        case "know", "learning":
            knowsTarget = name
            path = [.knows]
        case "evidence": path = [.changes(.strength)]
        default: break
        }
    }

    private func openHealthForScreenshots() {
        guard DemoData.initialTab == .academy, health.phase == .ready else { return }
        switch DemoData.initialSheet {
        case "health", "health2": path = [.changes(.body)]
        case "healthAll": path = [.changes(.body), .allHealth]
        default: break
        }
    }

    /// Search's Trends or Tests, a "why" that comes from this page, a lesson's "See yours": each opens its one home.
    private func openPendingTwinSheet() {
        guard let target = navigation.pendingTwinSheet else { return }
        navigation.pendingTwinSheet = nil
        switch target {
        case "trends": sheet = .trends
        case "tests": sheet = .tests
        case "changes", "evidence": path = [.changes(.strength)]
        case "top": path = []
        case "know", "learning":
            // Its part comes into view once the page stands (B121).
            knowsTarget = target
            if path != [.knows] { path = [.knows] }
        case "reading.sleep": path = [.reading(.sleep)]
        case "reading.recovery": path = [.reading(.recovery)]
        case "reading.hrv": path = [.hrv]
        case "reading.resting": path = [.resting]
        case "reading.week": path = [.reading(.week)]
        case "reading.legs": path = [.reading(.legs)]
        default: break
        }
    }

    private func openPendingInterview() {
        guard navigation.pendingInterview else { return }
        navigation.pendingInterview = false
        showingInterview = true
    }

    /// Home's "Next step · read": open that long read, with the insight behind it.
    private func openPendingBriefing() {
        guard let id = navigation.pendingBriefingID, let read = AcademyContent.briefing(id) else { return }
        navigation.pendingBriefingID = nil
        briefing = ReadingTarget(briefing: read, insight: model.report?.insights.first { $0.briefing?.id == id })
    }

    // MARK: Reading the data

    private func reload() {
        let now = Date.now, calendar = Calendar.current
        var m = Model()
        let state = AcademyStore.load()
        m.knowledge = TwinKnowledgeStore.current(athlete, state: state)
        // First-seen dates are noted whenever the page is open, not only on its own page.
        m.state = TwinKnowledgeStore.noteFirstSeen(m.knowledge.lines)
        m.letter = TwinKnowledgeStore.weekOneLetter(m.knowledge, state: m.state, athlete: athlete) ?? TwinKnowledgeStore.letter(m.knowledge, state: m.state, joined: athlete.createdAt)
        let input = TwinInputBuilder.input(athlete: athlete, state: m.state)
        m.report = TwinAnalysis.report(input)
        m.records = Performances.records(lifts: input.lifts, tests: input.tests, custom: m.state.performances)
        if catalogue.itemsBySlug.isEmpty { catalogue = CatalogueLoader.load(from: AppConfig.packsDirectory()) }
        let hasCatalogue = !catalogue.itemsBySlug.isEmpty
        // Workouts, games and practice: a week with a match isn't lighter than it was (B108). Only practices whose
        // length is known: a minute is never made up.
        let weeks = TwinTrends.weeklyLoad(input.loads + input.gameLoads + input.practices.compactMap { practice in
            practice.minutes.map { TwinInput.Load(date: practice.date, minutes: $0, rpe: practice.rpe ?? practice.hard * 2) }
        }, now: now)
        // How the mind evolves reads only mornings the athlete answered.
        let answered = input.mornings.filter { !$0.assumed && !$0.assumedItems.contains("mood") }
        m.calm = TwinTrends.weekly(answered.filter { $0.stress > 0 }.map { ($0.date, Double(6 - $0.stress)) }, now: now)
        m.felt = TwinTrends.weekly(input.reflections.compactMap { r in r.feeling.map { (r.date, Double($0)) } }, now: now)
        m.stressShift = TwinTrends.stressShift(answered, now: now)
        let gym: GymHistory? = hasCatalogue ? GymHistoryBuilder.history(athlete, catalogue: catalogue, now: now) : nil
        m.recovering = gym?.stillRecovering ?? []
        if hasCatalogue { m.heat = MuscleTraining.week(MuscleTraining.loggedSets(athlete.sessions, catalogue: catalogue), now: now) }
        // One place works out what this page changes in the plan.
        m.effects = TwinKnowledgeStore.planEffects(athlete, history: gym, now: now)
        m.body = BodyScoresStore.today(athlete, history: gym, now: now)
        m.facts = DayFactsBuilder.build(athlete: athlete, week: PlanStore.shared.thisWeek, catalogue: catalogue, history: gym, now: now)
        m.hrv = HeartSignals.oneSource(HeartStore.variability, now: now)
            .map { TwinPoint(date: calendar.startOfDay(for: $0.date), value: $0.value) }.sorted { $0.date < $1.date }
        let knowledge = TwinKnowledgeStore.input(athlete, state: m.state, now: now, calendar: calendar)
        m.readings = readings(knowledge, model: m, weeks: weeks, now: now, calendar: calendar)
        m.changes = TwinKnowledgeStore.changes(knowledge, records: m.records, now: now, calendar: calendar)
        m.distance = WhatChanged.weeklyRunning(knowledge.cardio, now: now, calendar: calendar)
        m.sources = sources(m.report, now: now, calendar: calendar)
        let adaptation = AdaptationBuilder.current(athlete)
        m.finishedWorkouts = adaptation.finishedWorkouts
        m.trainsRegularly = adaptation.trainsRegularly
        let today = calendar.startOfDay(for: now)
        m.readinessDays = (0..<7).reversed().compactMap { back -> (date: Date, band: ReadinessBand?)? in
            guard let day = calendar.date(byAdding: .day, value: -back, to: today) else { return nil }
            return (date: day, band: athlete.checkIns.first { calendar.isDate($0.date, inSameDayAs: day) }?.readinessBand)
        }
        m.loaded = true
        model = m
    }

    /// The readings, each against the athlete's own usual.
    private func readings(_ knowledge: KnowledgeInput, model m: Model, weeks: [WeekLoad], now: Date, calendar: Calendar) -> [TwinReading] {
        var input = ReadingsInput(now: now)
        input.sleep = TwinKnowledgeEngine.sleepByDay(knowledge, calendar)
        input.restingHeart = HeartSignals.oneSource(HeartStore.resting, now: now, calendar: calendar)
            .map { TwinPoint(date: calendar.startOfDay(for: $0.date), value: $0.value) }
        input.morning = HeartStore.morning(now: now, calendar: calendar)
        input.checkInWord = athlete.checkIns.first { calendar.isDateInToday($0.date) }?.readinessBand.map(TwinTrends.readinessWord)
        input.weeklyMinutes = weeks.map { TwinPoint(date: $0.start, value: Double($0.minutes)) }
        input.legsReadyIn = m.recovering.first { $0.region == .lower }?.days ?? 0
        // A hidden legs line isn't used here either (as in the plan).
        let legs = TwinKnowledgeStore.visible(m.knowledge, state: m.state).first { $0.id == "body.legs" }
        input.legRecoveryDays = legs == nil ? nil : m.knowledge.legRecoveryDays
        input.legEpisodes = legs?.evidence?.points ?? []
        return TwinReadings.build(input, calendar: calendar)
    }

    /// "Updated 11:29 AM. From your watch and 3 check-ins this week. 3 weeks of your data." — on the pages behind, never
    /// beside the figure.
    private func sources(_ report: TwinReport?, now: Date, calendar: Calendar) -> String {
        let time = now.formatted(Date.FormatStyle(date: .omitted, time: .shortened, locale: AppLanguage.locale))
        let weekStart = calendar.dateInterval(of: .weekOfYear, for: now)?.start ?? now
        let checkIns = athlete.checkIns.filter { $0.date >= weekStart }.count
        let watch = HeartStore.resting.contains { $0.date >= calendar.date(byAdding: .day, value: -2, to: now) ?? now }
        var parts = [tr("Updated \(time).")]
        if watch { parts.append(tr("Your watch counts in.")) }
        if checkIns > 0 { parts.append(checkIns == 1 ? tr("1 check-in this week.") : tr("\(checkIns) check-ins this week.")) }
        // Not on day one: a week of data is one that has passed.
        if let counts = report?.counts, counts.days >= 7 { parts.append(counts.weeks == 1 ? tr("1 week of your data.") : tr("\(counts.weeks) weeks of your data.")) }
        return parts.dropFirst().reduce(parts[0]) { NowCard.joined($0, $1) }
    }
}

/// A row of the body page: its name, one line of real content under it, a badge for what is new.
struct BodyRow: View {
    let title: String
    let detail: String
    var badge: String? = nil
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Space.s) {
                VStack(alignment: .leading, spacing: Space.xxs) {
                    Text(title).font(.body).foregroundStyle(AppTheme.ink)
                    Text(detail).font(.footnote).foregroundStyle(AppTheme.secondaryText).lineLimit(3)
                }
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                if let badge { Text(verbatim: badge).font(.footnote.weight(.medium)).foregroundStyle(AppTheme.ink) }
                Image(systemName: "chevron.right").font(.footnote.weight(.medium)).foregroundStyle(AppTheme.mutedText).accessibilityHidden(true)
            }
            .padding(.horizontal, Layout.tile)
            .padding(.vertical, Space.s)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(AppTheme.tile, in: RoundedRectangle(cornerRadius: Radius.tile, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.pressable)
        .accessibilityElement(children: .combine)
    }
}

/// The evidence behind an insight: the athlete's own days, the ones that
/// matter highlighted; or two lines to compare.
struct TwinEvidenceChart: View {
    let evidence: TwinEvidence
    /// The insight's topic colour: the days that matter in full, the rest faint.
    var tint: Color = AuraTone.mind.mark

    var body: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            Chart {
                // The twin's charts are lines with dots, never bars (owner): the days that matter are the full dots.
                if evidence.style == .bars {
                    ForEach(Array(evidence.points.enumerated()), id: \.offset) { _, point in
                        LineMark(x: .value("Day", point.date, unit: .day), y: .value("Value", point.value), series: .value("Series", "days"))
                            .foregroundStyle(tint.opacity(0.35))
                            .lineStyle(StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round))
                        PointMark(x: .value("Day", point.date, unit: .day), y: .value("Value", point.value))
                            .foregroundStyle(point.marked ? tint : tint.opacity(0.32))
                            .symbolSize(point.marked ? 42 : 22)
                    }
                } else {
                    ForEach(Array(evidence.points.enumerated()), id: \.offset) { _, point in
                        LineMark(x: .value("Day", point.date), y: .value("Change", point.value), series: .value("Series", "main"))
                            .foregroundStyle(tint)
                            .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                        PointMark(x: .value("Day", point.date), y: .value("Change", point.value))
                            .foregroundStyle(tint)
                            .symbolSize(18)
                    }
                    ForEach(Array((evidence.comparison ?? []).enumerated()), id: \.offset) { _, point in
                        LineMark(x: .value("Day", point.date), y: .value("Change", point.value), series: .value("Series", "comparison"))
                            .foregroundStyle(AppTheme.secondaryText)
                            .lineStyle(StrokeStyle(lineWidth: 1, lineCap: .round, dash: [2, 3]))
                    }
                }
            }
            .chartXAxis(.hidden)
            .chartYAxis(.hidden)
            Text(evidence.caption)
                .font(.footnote)
                .foregroundStyle(AppTheme.secondaryText)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(evidence.caption)
    }
}

/// "Need to talk to someone?" — the helpline for the phone's country
/// (SupportResources), a trusted adult, and the emergency number.
struct SupportSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    private let resource = SupportResources.resource(region: Locale.current.region?.identifier)

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.xl) {
                    Text("You don't have to sort it out alone. Talking helps — to a parent, a coach, a teacher, or someone at a helpline.")
                        .font(.body)
                        .foregroundStyle(AppTheme.secondaryText)
                    VStack(alignment: .leading, spacing: Space.xs) {
                        Text(resource.name)
                            .font(.title3.weight(.medium))
                            .foregroundStyle(AppTheme.ink)
                        if let display = resource.display {
                            Text(display)
                                .font(.system(size: 40, weight: .light).monospacedDigit())
                                .foregroundStyle(AppTheme.ink)
                        }
                        Text(resource.detail)
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.secondaryText)
                        if let phone = resource.phone, let url = URL(string: "tel:\(phone)") {
                            Button { openURL(url) } label: { HeroCTALabel(tr("Call \(resource.display ?? phone)")) }
                                .buttonStyle(.primary)
                                .padding(.top, Space.xs)
                        }
                        if let website = resource.website, let url = URL(string: website) {
                            Button("Website") { openURL(url) }
                                .buttonStyle(.secondary)
                        }
                    }
                    .cardStyle()
                    // The emergency number right under the helpline, as a button (F249).
                    VStack(alignment: .leading, spacing: Space.s) {
                        Text("In danger, or thinking about hurting yourself?")
                            .font(.body.weight(.medium))
                            .foregroundStyle(AppTheme.ink)
                            .fixedSize(horizontal: false, vertical: true)
                        EmergencyCallButton()
                    }
                    Text("The long reads about the mind teach skills for sport. They are not therapy.")
                        .font(.footnote)
                        .foregroundStyle(AppTheme.secondaryText)
                }
                .padding(.horizontal, Layout.page)
                .padding(.vertical, Space.xl)
            }
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle("Need to talk?")
            .sheetBar("Need to talk?", onClose: { dismiss() })
        }
    }
}
