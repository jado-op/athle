import SwiftUI

// MARK: - Answer tiles

/// Campus: one lesson first, and a calm card player for the older lessons, reviews and the sport quiz — a thin progress
/// bar, "Check", and a quiet answer sheet; a missed question comes back at the end.

/// An answer tile: glass; the picked one the brighter plate with an ink edge; green/coral once checked.
struct AnswerTile: View {
    enum State { case idle, selected, correct, wrong, done }
    let text: String
    let state: State

    var body: some View {
        let (fill, border, textColor): (Color, Color, Color) = {
            switch state {
            // V9: answers are glass; the picked one is the brighter plate with an ink edge.
            case .idle: (AppTheme.glass, AppTheme.glassEdge, AppTheme.ink)
            case .selected: (AppTheme.selectedPlate, AppTheme.ink.opacity(0.85), AppTheme.ink)
            case .correct: (AppTheme.green.opacity(0.14), AppTheme.green, AppTheme.ink)
            case .wrong: (AppTheme.coral.opacity(0.14), AppTheme.coral, AppTheme.ink)
            case .done: (AppTheme.glass, AppTheme.glassEdge, AppTheme.secondaryText)
            }
        }()
        let edgeWidth: CGFloat = (state == .idle || state == .done) ? 1 : 1.5
        let shape = RoundedRectangle(cornerRadius: AppTheme.controlCornerRadius, style: .continuous)
        Text(text)
            .font(.body.weight(.medium))
            .foregroundStyle(textColor)
            .multilineTextAlignment(.center)
            .padding(.horizontal, Layout.tile)
            .padding(.vertical, Space.s)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(fill, in: shape)
            .overlay(shape.strokeBorder(border, lineWidth: edgeWidth))
            .opacity(state == .done ? 0.6 : 1)
            .animation(.easeOut(duration: 0.18), value: state)
            .accessibilityAddTraits(state == .selected ? .isSelected : [])
    }
}

// MARK: - Progress (learned lessons)

/// What Campus remembers: which lessons are learned. No points, levels or
/// streaks — the lessons are the point (owner, 2026-11-18).
struct CampusProgress {
    static let learnedKey = "campus.learned"
    /// The lesson finished most recently ("Continue").
    static let lastLessonKey = "campus.lastLesson"

    static func learned(_ raw: String) -> Set<String> { Set(raw.split(separator: ",").map(String.init)) }

    /// When new lessons were finished (for the free daily allowance; replays
    /// and reviews don't count). The last few only.
    static let newLessonsKey = "campus.newLessonDates"

    static func newLessonDates(_ defaults: UserDefaults = .standard) -> [Date] {
        (defaults.array(forKey: newLessonsKey) as? [Double] ?? []).map(Date.init(timeIntervalSince1970:))
    }

    static func recordNewLesson(_ date: Date = .now, _ defaults: UserDefaults = .standard) {
        let kept = (newLessonDates(defaults) + [date]).suffix(10).map(\.timeIntervalSince1970)
        defaults.set(Array(kept), forKey: newLessonsKey)
        CampusLog.recordLesson(on: date, defaults: defaults)
    }

    /// When help lessons were finished: they count as read, never against the free allowance.
    static let helpLessonsKey = "campus.helpLessonDates"

    static func recordHelpLesson(_ date: Date = .now, _ defaults: UserDefaults = .standard) {
        let kept = (helpLessonDates(defaults) + [date]).suffix(10).map(\.timeIntervalSince1970)
        defaults.set(Array(kept), forKey: helpLessonsKey)
        CampusLog.recordLesson(on: date, defaults: defaults)
    }

    private static func helpLessonDates(_ defaults: UserDefaults) -> [Date] {
        (defaults.array(forKey: helpLessonsKey) as? [Double] ?? []).map(Date.init(timeIntervalSince1970:))
    }

    /// Every lesson finished for the first time, help lessons included (Home's "read today", the season report).
    static func finishedLessonDates(_ defaults: UserDefaults = .standard) -> [Date] {
        newLessonDates(defaults) + helpLessonDates(defaults)
    }

    /// New lessons left today on free; nil on Pro.
    @MainActor
    static func lessonsLeftToday(_ defaults: UserDefaults = .standard) -> Int? {
        ProGate.remainingLessonsToday(isPro: ProAccess.isPro, lessonDates: newLessonDates(defaults))
    }
}

/// A stable shuffle (the same order every time a question appears).
func stableOrder(_ count: Int, seed: String) -> [Int] {
    var hash: UInt64 = 5381
    for byte in seed.utf8 { hash = (hash &* 33) &+ UInt64(byte) }
    var generator = SeededGenerator(seed: String(hash))
    var order = Array(0..<count)
    for i in stride(from: count - 1, to: 0, by: -1) {
        let j = Int(generator.next() % UInt64(i + 1))
        order.swapAt(i, j)
    }
    return order
}

// MARK: - The page

/// Campus (#40, canon 3.5): one lesson, four tiles, More. The card is the only colour; it shows what `CampusCard` decided
/// from today's reading (`CampusRecommend`) or the start series (`CampusStart`).
struct CampusView: View {
    /// The pages behind the first one.
    enum Destination: Hashable { case more, steps, longReads, aboutYou }

    let athlete: Athlete
    @AppStorage(CampusProgress.learnedKey) private var learnedRaw = ""
    @State private var playing: CampusLesson?
    /// Loaded once, the first time the recommendation needs today's plan.
    @State private var catalogue: Catalogue?
    /// Motion plan 1: the lesson grows out of the card it was started from.
    @Namespace private var lessonZoom
    @State private var playingFromCard = false
    @State private var reviewing: ReviewSession?
    @State private var showingGuide = false
    @State private var showingExercises = false
    @State private var showingPaywall = false
    /// The lesson the free limit held back: it opens once Pro is there.
    @State private var wanted: CampusLesson?
    /// Bumped after a review so the due list redraws.
    @State private var revision = 0
    @State private var card: CampusCard?
    @State private var paused = false
    /// A lesson chosen at the end of the last one; it opens once the player has closed.
    @State private var queuedNext: CampusLesson?
    /// A link led to a lesson that is being reviewed or was withdrawn.
    @State private var unavailableLesson = false
    @Environment(\.dayDoors) private var doors
    @Environment(\.dynamicTypeSize) private var typeSize

    /// A review: questions from the lessons that are due.
    struct ReviewSession: Identifiable {
        let id = UUID()
        /// Each question with its stable id and lesson, so a wrong answer always reaches the right lesson.
        let questions: [CampusReviewQuestion]
        var items: [CampusReviewItem] { questions.map(\.item) }
        var steps: [CampusStep] { questions.map { CampusStep.question($0.item.question) } }
        /// Answers that are all right too, with their reason.
        var acceptable: [CampusQuestion: [Int: String]] {
            Dictionary(questions.map { ($0.item.question, $0.acceptable) }, uniquingKeysWith: { first, _ in first })
        }
    }

    private var learned: Set<String> { CampusProgress.learned(learnedRaw) }

    /// The questions a review would ask now; empty = no review row.
    private var dueQuestions: [CampusReviewQuestion] {
        _ = revision
        return CampusReviewQuestion.forLessons(Array(CampusReview.due(learned: learned).prefix(CampusReview.lessonsPerReview)))
    }

    /// Read next after a lesson (may be empty) and the authored reason behind each graph suggestion.
    private func readNext(after lesson: CampusLesson) -> [CampusLinks.Next] {
        CampusLinks.suggestions(after: lesson.id, learned: learned.union([lesson.id]))
    }

    private func readNextReasons(after lesson: CampusLesson) -> [String: String] {
        Dictionary(readNext(after: lesson).compactMap { next in next.reason.map { (next.lesson.id, $0) } },
                   uniquingKeysWith: { first, _ in first })
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.xl) {
                    TabTopBar(name: athlete.displayName, title: AreaNames.campus)
                    VStack(alignment: .leading, spacing: Space.s) {
                        if paused {
                            Button { doors?.paused() } label: {
                                Text("Training is paused. What to do now")
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(AppTheme.ink)
                                    .multilineTextAlignment(.leading)
                                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.pressable)
                        }
                        cardView
                        reviewRow
                    }
                    tiles
                    VStack(alignment: .leading, spacing: Space.s) {
                        RowGroup {
                            NavigationLink(value: Destination.more) { CampusLinkRow(title: "More") }
                                .buttonStyle(.pressable)
                                .accessibilityIdentifier("campus.more")
                        }
                        if GrowArea.nutrition.lessons.isEmpty {
                            // The lessons wait for an outside review; one honest line, nothing to tap (F218).
                            Text("Nutrition lessons come later.")
                                .font(.footnote)
                                .foregroundStyle(AppTheme.quietText)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, Layout.page)
                .padding(.top, Space.xs)
                .padding(.bottom, Space.xl)
            }
            .scrollIndicators(.hidden)
            .appScreen(.hero)
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: GrowArea.self) { area in
                GrowAreaView(area: area, onPlay: start) { showingExercises = true }
            }
            .navigationDestination(for: Destination.self) { page in
                switch page {
                case .more: CampusMoreView(athlete: athlete) { showingExercises = true }
                case .steps: CampusStepsView()
                case .longReads: CampusLongReadsView(athlete: athlete)
                case .aboutYou: CampusAboutYouView(athlete: athlete)
                }
            }
            .navigationDestination(for: CampusPathwayShown.self) { pathway in
                CampusPathwayView(pathway: pathway, onPlay: start)
            }
        }
        .onAppear(perform: refreshCard)
        .onChange(of: learnedRaw) { refreshCard() }
        .modifier(CampusDayRefresh(refresh: refreshDay))
        .closesForRoutes {
            playing = nil
            reviewing = nil
            showingGuide = false
            showingExercises = false
            showingPaywall = false
        }
        .fullScreenCover(item: $playing, onDismiss: lessonClosed) { lesson in
            player(lesson)
                .zoomDestination("campus.card", in: playingFromCard ? lessonZoom : nil)
                // The zoom adds a swipe-to-close; a lesson ends through its own ✕ (the place is saved there).
                .interactiveDismissDisabled()
        }
        .fullScreenCover(item: $reviewing) { session in
            CampusLessonPlayer(
                lesson: CampusLesson(id: "review", title: "Review", minutes: 3, sections: [], takeaways: []),
                customSteps: session.steps,
                acceptable: session.acceptable,
                onMistakes: { wrong in
                    CampusReview.record(items: session.items, wrong: wrong)
                }
            ) { revision += 1 }
        }
        .proFeature(isPresented: $showingPaywall, athlete: athlete, feature: .unlimitedLessons, onUnlocked: {
            refreshCard()
            if let lesson = wanted { start(lesson) }
        })
        .alert("This lesson is being reviewed", isPresented: $unavailableLesson) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("An outside expert is checking it before it comes back. Everything else in Campus is open as usual.")
        }
        .sheet(isPresented: $showingGuide, onDismiss: { revision += 1 }) {
            SportGuideView(athlete: athlete)
        }
        .sheet(isPresented: $showingExercises) { MentalSkillsView() }
        // A lesson picked in search or from a long read.
        .onAppear { openPendingLesson() }
        .onChange(of: CampusLaunch.shared.pendingLessonID) { openPendingLesson() }
    }

    @ViewBuilder
    private func player(_ lesson: CampusLesson) -> some View {
        // A full lesson from the evidence pack reads in the Campus reader; older lessons keep their player.
        #if os(iOS)
        if let rich = CampusPackStore.lesson(lesson.id) {
            CampusReader(lesson: rich, learnedBefore: learned.contains(lesson.id),
                         related: readNext(after: lesson).map(\.lesson), reasons: readNextReasons(after: lesson),
                         age: PlanGenerator.ageInYears(birthDate: athlete.birthDate, now: .now),
                         onRead: { next in queuedNext = next }) { finish(lesson) }
        } else {
            quizPlayer(lesson)
        }
        #else
        quizPlayer(lesson)
        #endif
    }

    private func quizPlayer(_ lesson: CampusLesson) -> some View {
        CampusLessonPlayer(lesson: lesson, related: readNext(after: lesson).map(\.lesson), reasons: readNextReasons(after: lesson),
                           onRead: { next in queuedNext = next }) { finish(lesson) }
    }

    private func lessonClosed() {
        playingFromCard = false
        refreshCard()
        // "Next": the chosen lesson opens once this one has gone.
        if let next = queuedNext {
            queuedNext = nil
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { start(next) }
        }
    }

    private func openPendingLesson() {
        guard let id = CampusLaunch.shared.pendingLessonID else { return }
        CampusLaunch.shared.pendingLessonID = nil
        if let lesson = campusTopics.flatMap(\.lessons).first(where: { $0.id == id }) {
            start(lesson)
        } else if CampusCatalog.status(of: id) != .unknown {
            // A link to a lesson held for review or withdrawn (an old notification, a search result, a long read):
            // say so calmly instead of opening another version of it.
            unavailableLesson = true
        }
    }

    /// Plays a lesson: replays are always free; new lessons have a daily allowance on free.
    private func start(_ lesson: CampusLesson) {
        // Only lessons the library shows can open (Project 3 §6); help lessons never use the free allowance (§8).
        guard CampusCatalog.isVisible(lesson.id) else { unavailableLesson = true; return }
        if learned.contains(lesson.id) || CampusCatalog.isHelpLesson(lesson.id) || CampusProgress.lessonsLeftToday() != 0 {
            playing = lesson
        } else {
            wanted = lesson
            showingPaywall = true
        }
    }

    // MARK: The card

    @ViewBuilder
    private var cardView: some View {
        if let card {
            AuraCard(card.coloured ? .mind : .calm, focus: UnitPoint(x: 0.2, y: 0.4), radius: 200) {
                VStack(alignment: .leading, spacing: Space.xs) {
                    Text(verbatim: card.label)
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(AppTheme.secondaryText)
                    Text(verbatim: card.title)
                        .scaledFont(size: 26, weight: .regular, relativeTo: .title2)
                        .foregroundStyle(AppTheme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                    if let line = card.line {
                        Text(verbatim: line)
                            .font(.body)
                            .foregroundStyle(AppTheme.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if let allowance = card.allowance {
                        Text(verbatim: allowance)
                            .font(.footnote)
                            .foregroundStyle(AppTheme.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if let button = card.button {
                        Button { open(card) } label: { Text(verbatim: button).frame(maxWidth: .infinity) }
                            .buttonStyle(.primary)
                            .padding(.top, Space.s)
                            .accessibilityIdentifier("campus.read")
                    }
                    if let link = card.link {
                        QuietLink(verbatim: link) { open(card) }
                            .accessibilityIdentifier("campus.read")
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .zoomSource("campus.card", in: lessonZoom)
        } else {
            EmptyNote(systemImage: "checkmark", title: "You've read every lesson.",
                      detail: "Open any of them again below.")
                .glassSurface()
        }
    }

    private func open(_ card: CampusCard) {
        if card.opensPro { wanted = nil; showingPaywall = true; return }
        guard let id = card.lessonID, let lesson = LessonPicker.lesson(id)?.lesson else { return }
        playingFromCard = true
        start(lesson)
        if playing == nil { playingFromCard = false }
    }

    /// "Review, 3 questions": only when one is due.
    @ViewBuilder
    private var reviewRow: some View {
        let due = dueQuestions
        if !due.isEmpty {
            RowGroup {
                PlainRow(title: due.count == 1 ? tr("Review, 1 question") : tr("Review, \(due.count) questions")) {
                    reviewing = ReviewSession(questions: due)
                }
            }
        }
    }

    // MARK: Tiles

    private var tiles: some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: Space.s), count: typeSize.isAccessibilitySize ? 1 : 2)
        return LazyVGrid(columns: columns, spacing: Space.s) {
            areaTile(.training)
            areaTile(.recovery)
            areaTile(.mental)
            if let slug = SportGuideView.guideSlugs(athlete).first {
                Button { showingGuide = true } label: {
                    CampusTile(symbol: "sportscourt", tint: AuraTone.game.mark, title: allSportsBySlug[slug]?.name ?? displayName(forSlug: slug))
                }
                .buttonStyle(.pressable)
                .accessibilityIdentifier("campus.sport")
            } else {
                Button { showingExercises = true } label: {
                    CampusTile(symbol: "figure.mind.and.body", tint: AuraTone.game.mark, title: "Mind exercises")
                }
                .buttonStyle(.pressable)
            }
            // By itself as soon as the first nutrition lesson may be opened (decision 15).
            if !GrowArea.nutrition.lessons.isEmpty { areaTile(.nutrition) }
        }
    }

    /// One tint per area, for its small icon only.
    static func tone(for area: GrowArea) -> AuraTone {
        switch area {
        case .nutrition: .game
        case .recovery: .body
        case .mental: .mind
        case .training: .training
        }
    }

    private func areaTile(_ area: GrowArea) -> some View {
        let read = area.lessons.filter { learned.contains($0.id) }.count
        return NavigationLink(value: area) {
            // Never "0 of 12": the count stands there from the first lesson on.
            CampusTile(symbol: area.symbol, tint: Self.tone(for: area).mark, title: area.title, detail: read > 0 ? tr("\(read) read") : nil)
        }
        .buttonStyle(.pressable)
        .accessibilityIdentifier("campus.\(area.rawValue)")
    }

    // MARK: Picking

    /// Today's plan's reasons, from the one decision everything reads (Campus only explains it).
    private func todaysPlanReasons() -> [String] {
        if catalogue == nil { catalogue = CatalogueLoader.load(from: AppConfig.packsDirectory()) }
        guard let catalogue, TodayEngine.isAvailable(catalogue) else { return [] }
        let planned = PlanStore.shared.record?.days.first.map { day in
            Calendar.current.isDateInToday(day.date) && day.items.contains { $0.kind == .workout }
        } ?? false
        return TodayEngine.decision(athlete: athlete, sessions: athlete.sessions, catalogue: catalogue, plannedGymDay: planned)?
            .0.reasons.map(\.rawValue) ?? []
    }

    private func refreshDay() {
        revision += 1
        refreshCard()
    }

    /// Gathers the facts and lets `CampusCard` decide. Runs when the page opens, a lesson closes or the day changes.
    private func refreshCard() {
        guard !athlete.isDeleted else { return }
        let calendar = Calendar.current
        let today = BodyScoresStore.today(athlete, history: nil)
        let heart = HeartStore.morning()
        let checkIn = athlete.checkIns.first { calendar.isDateInToday($0.date) }
        let pain = DayFactsBuilder.pain()
        let status = DayStatusStore.status()

        var facts = CampusCard.Facts()
        facts.read = CampusCatalog.countedLearned(learned).count
        facts.paused = status == .concussion || pain.head
        facts.unwell = pain.any || status == .sick || IllnessStore.answer() == .yes
        facts.left = CampusProgress.lessonsLeftToday()
        facts.limit = ProLimits.freeLessonsPerDay
        facts.doneToday = CampusProgress.finishedLessonDates().contains { calendar.isDateInToday($0) }
        paused = facts.paused

        let careful = facts.paused || facts.unwell
        let watch = today.sleepLast != nil || today.sleepUsual != nil || heart.signs > 0
        facts.next = CampusStart.next(learned: learned, regular: AdaptationBuilder.current(athlete).trainsRegularly, watch: watch, careful: careful)
            .map { shown($0) }
        if let id = CampusPlace.lesson(), !learned.contains(id), let found = LessonPicker.lesson(id) { facts.opened = shown(found.lesson) }

        if !careful {
            let body = CampusRecommend.Body(lastNight: today.sleepLast, usualNight: today.sleepUsual, hrvLow: heart.variabilityLow,
                                            restingRaised: heart.raised, recoveryPercent: today.recovery?.percent, strain: today.strain.value)
            let day = LessonPicker.Context(
                sleepHours: checkIn?.sleepHours, sleepQuality: checkIn?.sleepQuality, soreness: checkIn?.soreness, energy: checkIn?.energy,
                daysToGame: AthleteStats.upcomingCompetitions(athlete).first.map { AthleteStats.daysUntil($0.date) },
                pain: false, gameYesterday: LessonSignals.gameYesterday(athlete),
                hardDayYesterday: LessonSignals.hardDayYesterday(), shortNights: LessonSignals.shortNights(athlete),
                lowConfidence: LessonSignals.lowConfidence(), inSeason: LessonSignals.inSeason(athlete), learned: learned,
                planReasons: todaysPlanReasons()
            )
            // A reading or the day picks only something not read yet; a lesson to replay never takes the card.
            if let pick = CampusRecommend.pick(body: body, day: day), !learned.contains(pick.id), let found = LessonPicker.lesson(pick.id) {
                facts.picked = shown(found.lesson, line: AppLanguage.t(pick.reason))
            }
        }
        card = CampusCard.decide(facts)
    }

    private func shown(_ lesson: CampusLesson, line: String? = nil) -> CampusCard.Lesson {
        CampusCard.Lesson(id: lesson.id, title: AppLanguage.t(lesson.title), line: line ?? CampusPackStore.lesson(lesson.id)?.short.firstSentence,
                          minutes: lesson.minutes)
    }

    private func finish(_ lesson: CampusLesson) {
        var set = learned
        let firstTime = !set.contains(lesson.id)
        if firstTime {
            // Help lessons never use the free allowance (§8).
            if CampusCatalog.isHelpLesson(lesson.id) { CampusProgress.recordHelpLesson() } else { CampusProgress.recordNewLesson() }
        }
        set.insert(lesson.id)
        learnedRaw = set.sorted().joined(separator: ",")
        UserDefaults.standard.set(lesson.id, forKey: CampusProgress.lastLessonKey)
        if firstTime { CampusReview.schedule(lesson.id) }
    }
}

extension CampusReviewQuestion {
    /// The questions of a review: for a full lesson the one of its short part (nothing from the folded part), for an older
    /// card lesson its own.
    static func forLessons(_ ids: [String]) -> [CampusReviewQuestion] {
        ids.flatMap { id -> [CampusReviewQuestion] in
            guard CampusCatalog.isVisible(id) else { return [] }
            guard let lesson = CampusPackStore.lesson(id) else {
                return CampusReview.items(for: [id]).map { CampusReviewQuestion(item: $0, acceptable: [:]) }
            }
            return lesson.short.nodes.compactMap { make($0, lesson: lesson) }
        }
    }
}

/// The app came back, midnight passed, or this morning's sleep and heart readings arrived: today's
/// recommendation, allowance and reviews, never yesterday's.
private struct CampusDayRefresh: ViewModifier {
    let refresh: () -> Void
    @Environment(\.scenePhase) private var scenePhase

    func body(content: Content) -> some View {
        content
            .onChange(of: scenePhase) { _, phase in if phase == .active { refresh() } }
            .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in refresh() }
            .onReceive(NotificationCenter.default.publisher(for: MainTabView.healthRefreshed)) { _ in refresh() }
    }
}

/// A quiet tile: a tinted icon and one or two words (F324: colour belongs to the card alone).
struct CampusTile: View {
    let symbol: String
    let tint: Color
    let title: String
    var detail: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: Space.xxs) {
            Image(systemName: symbol)
                .scaledFont(size: 19, weight: .regular, relativeTo: .body)
                .foregroundStyle(tint)
                .accessibilityHidden(true)
            Spacer(minLength: Space.s)
            Text(title)
                .scaledFont(size: 18, weight: .medium, relativeTo: .headline)
                .foregroundStyle(AppTheme.ink)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
            if let detail {
                Text(verbatim: detail)
                    .font(.footnote.monospacedDigit())
                    .foregroundStyle(AppTheme.secondaryText)
            }
        }
        .padding(Layout.tile)
        .frame(maxWidth: .infinity, minHeight: 104, maxHeight: .infinity, alignment: .topLeading)
        .glassSurface(cornerRadius: Radius.tile)
        .contentShape(RoundedRectangle(cornerRadius: Radius.tile, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

/// The face of a row that opens a page (`PlainRow` is a button; this sits in a NavigationLink).
struct CampusLinkRow: View {
    let title: String
    var detail: String? = nil
    var value: String? = nil

    var body: some View {
        HStack(spacing: Space.s) {
            VStack(alignment: .leading, spacing: Space.xxs) {
                Text(title)
                    .font(.body)
                    .foregroundStyle(AppTheme.ink)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                if let detail {
                    Text(detail)
                        .font(.footnote)
                        .foregroundStyle(AppTheme.secondaryText)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if let value {
                Text(verbatim: value)
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(AppTheme.secondaryText)
            }
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.medium))
                .foregroundStyle(AppTheme.mutedText)
                .accessibilityHidden(true)
        }
        .padding(.vertical, Space.xs)
        .frame(minHeight: 48)
        .contentShape(Rectangle())
    }
}

/// A lesson in a list: its title, how long it takes, a tick once read. The old title stands small under a read one.
struct CampusLessonRow: View {
    let lesson: CampusLesson
    let done: Bool
    let onPlay: (CampusLesson) -> Void

    var body: some View {
        // A read lesson that has a newer full version since then (owner's Campus spec, 2026-12-09).
        let updated = CampusRevisionSeen.isUpdated(lesson.id, learned: done)
        let earlier = done ? CampusPackStore.lesson(lesson.id)?.earlierTitle : nil
        Button { onPlay(lesson) } label: {
            HStack(spacing: Space.s) {
                VStack(alignment: .leading, spacing: Space.xxs) {
                    Text(lesson.title)
                        .font(.body)
                        .foregroundStyle(AppTheme.ink)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    Group {
                        if updated {
                            Text("Updated. Read the new version.")
                        } else if let earlier {
                            Text(tr("earlier: \(earlier)"))
                        }
                    }
                    .font(.footnote)
                    .foregroundStyle(AppTheme.secondaryText)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Text(tr("\(lesson.minutes) min"))
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(AppTheme.secondaryText)
                if done {
                    Image(systemName: "checkmark")
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(AppTheme.green)
                        .accessibilityLabel("Read")
                }
            }
            .padding(.vertical, Space.xs)
            .frame(minHeight: 48)
            .contentShape(Rectangle())
        }
        .buttonStyle(.pressable)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("campus.lesson")
    }
}

/// One area: the next unread lesson, then each topic as a section with its first lessons and "All 12" (F224). Levels only
/// order the lists.
struct GrowAreaView: View {
    let area: GrowArea
    let onPlay: (CampusLesson) -> Void
    /// Mind ends in the exercises.
    let onExercises: () -> Void
    @AppStorage(CampusProgress.learnedKey) private var learnedRaw = ""
    @State private var opened: Set<String> = []

    private static let first = 4
    private var learned: Set<String> { CampusProgress.learned(learnedRaw) }
    private var topics: [CampusTopic] { area.topics.filter { !$0.lessons.isEmpty } }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.xl) {
                ScreenTitle(area.title)
                if let next = area.lessons.first(where: { !learned.contains($0.id) }), topics.count > 1 {
                    VStack(alignment: .leading, spacing: Space.s) {
                        SectionLabel("Next")
                        RowGroup { CampusLessonRow(lesson: next, done: false, onPlay: onPlay) }
                    }
                }
                ForEach(topics) { topic in section(topic) }
                if area == .mental {
                    RowGroup { PlainRow(title: "Mind exercises", action: onExercises) }
                }
                Text(CampusLibrary.reviewNote)
                    .font(.footnote)
                    .foregroundStyle(AppTheme.quietText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Layout.page)
            .padding(.top, Space.xs)
            .padding(.bottom, Space.xl)
        }
        .appScreen()
    }

    private func section(_ topic: CampusTopic) -> some View {
        let all = opened.contains(topic.id) || topic.lessons.count <= Self.first + 1
        // Unread first in the short list; the whole list keeps its order.
        let unread = topic.lessons.filter { !learned.contains($0.id) } + topic.lessons.filter { learned.contains($0.id) }
        let shown = all ? topic.lessons : Array(unread.prefix(Self.first))
        return VStack(alignment: .leading, spacing: Space.s) {
            SectionLabel(topic.title)
            RowGroup {
                ForEach(Array(shown.enumerated()), id: \.element.id) { index, lesson in
                    if index > 0 { Rectangle().fill(AppTheme.hairline).frame(height: 1) }
                    CampusLessonRow(lesson: lesson, done: learned.contains(lesson.id), onPlay: onPlay)
                }
                if !all {
                    Rectangle().fill(AppTheme.hairline).frame(height: 1)
                    PlainRow(title: tr("All \(topic.lessons.count)"), opens: false) {
                        withAnimation(Motion.reduced ? nil : .easeOut(duration: 0.2)) { _ = opened.insert(topic.id) }
                    }
                }
            }
        }
    }
}

/// One series: what it walks through, then its lessons in order. Open any, skip any, leave and come back —
/// no progress bar, no locks, nothing overdue (Phase 3.1B G).
struct CampusPathwayView: View {
    let pathway: CampusPathwayShown
    let onPlay: (CampusLesson) -> Void
    @AppStorage(CampusProgress.learnedKey) private var learnedRaw = ""

    var body: some View {
        let learned = CampusProgress.learned(learnedRaw)
        ScrollView {
            VStack(alignment: .leading, spacing: Space.xl) {
                ScreenTitle(pathway.title, subtitle: pathway.summary)
                RowGroup {
                    ForEach(Array(pathway.lessons.enumerated()), id: \.element.id) { index, lesson in
                        if index > 0 { Rectangle().fill(AppTheme.hairline).frame(height: 1) }
                        CampusLessonRow(lesson: lesson, done: learned.contains(lesson.id), onPlay: onPlay)
                    }
                }
                if pathway.waiting > 0 {
                    Text(pathway.waiting == 1 ? "One step waits for an outside review." : tr("\(pathway.waiting) steps wait for an outside review."))
                        .font(.footnote)
                        .foregroundStyle(AppTheme.quietText)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Layout.page)
            .padding(.top, Space.xs)
            .padding(.bottom, Space.xl)
        }
        .appScreen()
    }
}

// MARK: - The lesson player

struct CampusLessonPlayer: View {
    let lesson: CampusLesson
    /// A review plays questions from several lessons instead of one lesson's steps.
    var customSteps: [CampusStep]? = nil
    /// Answers besides the best one that are all right too, with their reason: never counted wrong (F208).
    var acceptable: [CampusQuestion: [Int: String]] = [:]
    /// Called with the questions answered wrong at least once (for reviews).
    var onMistakes: (Set<CampusQuestion>) -> Void = { _ in }
    /// V10: lessons to read next (often from another section), shown when the lesson is done.
    var related: [CampusLesson] = []
    /// Why each related lesson connects (lesson id → the authored reason).
    var reasons: [String: String] = [:]
    var onRead: ((CampusLesson) -> Void)? = nil
    /// Called when the lesson is finished.
    let onFinish: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var queue: [CampusStep] = []
    @State private var index = 0
    @State private var completed = 0
    @State private var phase: Phase = .answering
    @State private var choice: Int?
    @State private var fillWord: String?
    @State private var match = MatchState()
    @State private var finished = false
    @State private var feedbackTrigger = 0
    @State private var confirmQuit = false
    @State private var wrong: Set<CampusQuestion> = []
    @StateObject private var speaker = LessonSpeaker()

    enum Phase { case answering, correct, wrong }

    private var allSteps: [CampusStep] { customSteps ?? lesson.steps }
    private var total: Int { allSteps.count }
    private var step: CampusStep? { queue.indices.contains(index) ? queue[index] : nil }

    var body: some View {
        VStack(spacing: 0) {
            if finished {
                CampusComplete(related: onRead == nil ? [] : related, reasons: reasons, onRead: { next in
                                   onMistakes(wrong)
                                   onFinish()
                                   onRead?(next)
                                   dismiss()
                               }) {
                    onMistakes(wrong)
                    onFinish()
                    dismiss()
                }
            } else {
                header
                ScrollView {
                    Group {
                        if let step { stepView(step) }
                    }
                    .padding(.horizontal, Layout.page)
                    .padding(.top, Layout.titleTop)
                    .padding(.bottom, Space.xl)
                }
                .scrollIndicators(.hidden)
                // A new card is a new scroll view, so it always starts at the top.
                .id(index)
                footer
            }
        }
        .background(MistBackground().ignoresSafeArea())
        .onAppear { if queue.isEmpty { queue = allSteps } }
        .onDisappear { speaker.stop() }
        .sensoryFeedback(trigger: feedbackTrigger) { _, _ in phase == .wrong ? Haptics.wrong : Haptics.done }
        .confirmationDialog("Quit this lesson?", isPresented: $confirmQuit, titleVisibility: .visible) {
            Button("Quit", role: .destructive) { dismiss() }
            Button("Keep learning", role: .cancel) {}
        } message: {
            Text("Your progress in this lesson will be lost.")
        }
    }

    private var header: some View {
        // The app's flow bar: ✕ (asks before quitting), the lesson's progress, 🔊 to listen.
        SheetTopBar(leading: .close, progress: Double(completed) / Double(max(1, total)), leadingLabel: "Quit lesson", onLeading: { confirmQuit = true }) {
            if customSteps == nil {
                CircleIconButton(systemImage: speaker.isSpeaking ? "stop.fill" : "speaker.wave.2",
                                 accessibilityLabel: speaker.isSpeaking ? "Stop reading" : "Listen to this lesson") {
                    speaker.toggle(lesson)
                }
            }
        }
    }

    @ViewBuilder
    private func stepView(_ step: CampusStep) -> some View {
        switch step {
        case .teach(let section):
            // V10: the lesson's number, big, on the first card after the hook.
            TeachCard(section: section, lessonTitle: lesson.title,
                      fact: customSteps == nil && lesson.sections.count > 1 && section == lesson.sections[1] ? CampusFacts.fact(for: lesson.id) : nil)
        case .question(let question):
            QuestionView(question: question, phase: phase, choice: $choice, fillWord: $fillWord, match: $match) {
                // A matching exercise checks itself once every pair is found.
                phase = .correct
                feedbackTrigger += 1
            }
        }
    }

    @ViewBuilder
    private var footer: some View {
        switch phase {
        case .answering:
            footerButton
                .padding(.horizontal, Layout.page)
                .padding(.top, Space.s)
                .padding(.bottom, Layout.actionBottom)
        case .correct:
            if let fine = alsoFine {
                FeedbackPanel(correct: true, title: "That works too", detail: fine) { advance() }
            } else {
                FeedbackPanel(correct: true, title: "Correct", detail: nil) { advance() }
            }
        case .wrong:
            FeedbackPanel(correct: false, title: "Not quite. The answer:", detail: wrongDetail) { advance() }
        }
    }

    @ViewBuilder
    private var footerButton: some View {
        if let step {
            switch step {
            case .teach:
                Button("Continue") { advance() }
                    .buttonStyle(.primary)
            case .question(let q):
                if case .match = q {
                    // Matching needs no Check button: it checks itself.
                    Button("Check") {}.buttonStyle(.primary).disabled(true)
                } else {
                    Button("Check") { check(q) }
                        .buttonStyle(.primary)
                        .disabled(!answerReady(q))
                }
            }
        }
    }

    /// Why the picked answer is all right although another one is best; the best one is named under it.
    private var alsoFine: String? {
        guard let step, case .question(let q) = step, case .choice(_, let options, let answer, _) = q,
              let choice, choice != answer, let why = acceptable[q]?[choice], options.indices.contains(answer) else { return nil }
        return AppLanguage.t(why) + "\n" + tr("Best here: \(AppLanguage.t(options[answer]))")
    }

    private var wrongDetail: String {
        guard let step, case .question(let q) = step else { return "" }
        switch q {
        case .choice(_, let options, let answer, let explain): return AppLanguage.t(options[answer]) + "\n" + AppLanguage.t(explain)
        case .trueFalse(_, let answer, let explain): return AppLanguage.t(answer ? "True" : "False") + "\n" + AppLanguage.t(explain)
        case .fill(_, _, _, let answer, let explain): return AppLanguage.t(answer) + "\n" + AppLanguage.t(explain)
        case .match: return ""
        }
    }

    private func answerReady(_ q: CampusQuestion) -> Bool {
        switch q {
        case .choice, .trueFalse: choice != nil
        case .fill: fillWord != nil
        case .match: match.isComplete
        }
    }

    private func check(_ q: CampusQuestion) {
        let right: Bool
        switch q {
        case .choice(_, _, let answer, _): right = choice == answer || choice.map { acceptable[q]?[$0] != nil } == true
        case .trueFalse(_, let answer, _): right = choice == (answer ? 0 : 1)
        case .fill(_, _, _, let answer, _): right = fillWord == answer
        case .match: right = true
        }
        phase = right ? .correct : .wrong
        if !right {
            wrong.insert(q)
            // A missed question comes back at the end of the lesson.
            queue.append(queue[index])
        }
        feedbackTrigger += 1
    }

    private func advance() {
        if phase != .wrong { completed = min(total, completed + 1) }
        phase = .answering
        choice = nil
        fillWord = nil
        match = MatchState()
        if index + 1 < queue.count {
            index += 1
        } else {
            completed = total
            finished = true
        }
    }
}

/// A teaching card: the coach explains one idea in a speech bubble.
private struct TeachCard: View {
    let section: CampusSection
    let lessonTitle: String
    var fact: CampusFact? = nil
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let forYou = section.heading == CampusLesson.meansForYouHeading
        let example = section.heading == CampusLesson.exampleHeading
        VStack(alignment: .leading, spacing: Space.m) {
            Text(lessonTitle)
                .font(.footnote.weight(.medium))
                .foregroundStyle(AppTheme.secondaryText)
            if forYou || example {
                Label(section.heading, systemImage: forYou ? "person.fill.checkmark" : "figure.run")
                    .scaledFont(size: 26, weight: .regular, relativeTo: .title2)
                    .foregroundStyle(AppTheme.ink)
            } else {
                Text(section.heading)
                    .scaledFont(size: 26, weight: .regular, relativeTo: .title2)
                    .foregroundStyle(AppTheme.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text(section.body)
                .scaledFont(size: 18, relativeTo: .body)
                .foregroundStyle(AppTheme.ink)
                .lineSpacing(6)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(forYou || example ? Layout.card : 0)
                .environment(\.colorScheme, forYou || example ? .dark : scheme)
                .background {
                    if forYou || example {
                        AuraBackground(.mind, focus: UnitPoint(x: 0.1, y: 0), radius: 260)
                            .clipShape(RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
                    }
                }
            if let fact { CampusFactCard(fact: fact) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// A statistic as a picture: the number big and thin, what it means, a dotted bar when it's a share, the source.
struct CampusFactCard: View {
    let fact: CampusFact

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            HStack(alignment: .firstTextBaseline, spacing: Space.xs) {
                Text(fact.value)
                    .scaledFont(size: 56, weight: .thin, relativeTo: .largeTitle)
                    .monospacedDigit()
                    .tracking(-1)
                if let unit = fact.unit {
                    Text(unit)
                        .font(.title3)
                        .foregroundStyle(AppTheme.secondaryText)
                }
            }
            .foregroundStyle(AppTheme.ink)
            if let share = fact.share { DotProgressBar(value: share, height: 12) }
            Text(fact.label)
                .font(.body)
                .foregroundStyle(AppTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
            Text(fact.source)
                .font(.footnote)
                .foregroundStyle(AppTheme.quietText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(Layout.card)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassSurface(cornerRadius: Radius.card)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(tr("\(fact.value)\(fact.unit.map { " \($0)" } ?? ""): \(fact.label). Source: \(fact.source)"))
    }
}

/// Matching state: which left/right tiles are picked, which pairs are found, and a brief wrong flash.
struct MatchState: Equatable {
    var left: Int?
    var right: Int?
    var matched: Set<Int> = []
    /// The two tapped tiles that don't belong together (each side its own, so their partners stay quiet).
    var wrongLeft: Int?
    var wrongRight: Int?
    var pairCount = 0
    var isComplete: Bool { pairCount > 0 && matched.count == pairCount }
}

private struct QuestionView: View {
    let question: CampusQuestion
    let phase: CampusLessonPlayer.Phase
    @Binding var choice: Int?
    @Binding var fillWord: String?
    @Binding var match: MatchState
    let onMatched: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.xl) {
            switch question {
            case .choice(let prompt, let options, let answer, _):
                // The eyebrow over the question, as in every one-question flow.
                VStack(alignment: .leading, spacing: Space.xs) {
                    title("Choose the right answer")
                    QuestionTitle(prompt)
                }
                let order = stableOrder(options.count, seed: prompt)
                VStack(spacing: Space.s) {
                    ForEach(order, id: \.self) { i in
                        tile(options[i], index: i, answer: answer)
                    }
                }
            case .trueFalse(let statement, let answer, _):
                VStack(alignment: .leading, spacing: Space.xs) {
                    title("True or false?")
                    QuestionTitle(statement)
                }
                HStack(spacing: Space.s) {
                    tile("True", index: 0, answer: answer ? 0 : 1)
                    tile("False", index: 1, answer: answer ? 0 : 1)
                }
            case .fill(let before, let after, let options, let answer, _):
                title("Fill in the blank")
                sentence(before: before, after: after)
                let order = stableOrder(options.count, seed: before)
                WrapRow(items: order.map { options[$0] }) { word in
                    Button {
                        guard phase == .answering else { return }
                        fillWord = fillWord == word ? nil : word
                    } label: {
                        AnswerTile(text: word, state: fillWord == word ? (phase == .answering ? .done : (word == answer ? .correct : .wrong)) : .idle)
                            .fixedSize()
                    }
                    .buttonStyle(.pressable)
                }
            case .match(let prompt, let pairs):
                QuestionTitle(prompt)
                matchGrid(pairs)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func title(_ text: String) -> some View {
        Text(text)
            .font(.footnote.weight(.medium))
            .foregroundStyle(AppTheme.secondaryText)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func tile(_ text: String, index: Int, answer: Int) -> some View {
        let state: AnswerTile.State = {
            if phase == .answering { return choice == index ? .selected : .idle }
            if index == answer { return .correct }
            // Right although another one is best: marked as picked, never as a mistake.
            if choice == index, phase == .correct { return .selected }
            return choice == index ? .wrong : .idle
        }()
        return Button {
            if phase == .answering { choice = index }
        } label: {
            AnswerTile(text: text, state: state)
        }
        .buttonStyle(.pressable)
    }

    private func sentence(before: String, after: String) -> some View {
        let blank = fillWord ?? "        "
        return (Text(verbatim: AppLanguage.t(before) + " ") + Text(blank).underline().foregroundColor(AppTheme.ink).fontWeight(.medium)
            + Text(verbatim: " " + AppLanguage.t(after)))
            .font(.title2)
            .foregroundStyle(AppTheme.ink)
            .lineSpacing(10)
            .fixedSize(horizontal: false, vertical: true)
            .padding(Layout.card)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassSurface(cornerRadius: Radius.card)
    }

    private func matchGrid(_ pairs: [[String]]) -> some View {
        let rightOrder = stableOrder(pairs.count, seed: pairs.map { $0.first ?? "" }.joined())
        return HStack(alignment: .top, spacing: Space.s) {
            VStack(spacing: Space.s) {
                ForEach(0..<pairs.count, id: \.self) { i in
                    matchTile(pairs[i].first ?? "", pair: i, isLeft: true)
                }
            }
            VStack(spacing: Space.s) {
                ForEach(rightOrder, id: \.self) { i in
                    matchTile(pairs[i].last ?? "", pair: i, isLeft: false)
                }
            }
        }
        .onAppear { if match.pairCount == 0 { match.pairCount = pairs.count } }
    }

    private func matchTile(_ text: String, pair: Int, isLeft: Bool) -> some View {
        let picked = isLeft ? match.left == pair : match.right == pair
        let state: AnswerTile.State = match.matched.contains(pair) ? .done
            : ((isLeft ? match.wrongLeft : match.wrongRight) == pair ? .wrong : (picked ? .selected : .idle))
        return Button {
            guard !match.matched.contains(pair) else { return }
            if isLeft { match.left = pair } else { match.right = pair }
            guard let l = match.left, let r = match.right else { return }
            if l == r {
                match.matched.insert(l)
                match.left = nil; match.right = nil
                if match.isComplete { onMatched() }
            } else {
                match.wrongLeft = l; match.wrongRight = r
                match.left = nil; match.right = nil
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { match.wrongLeft = nil; match.wrongRight = nil }
            }
        } label: {
            AnswerTile(text: text, state: state)
        }
        .buttonStyle(.pressable)
        .disabled(match.matched.contains(pair))
    }
}

/// A simple wrapping row for word-bank chips.
private struct WrapRow<Content: View>: View {
    let items: [String]
    let content: (String) -> Content

    var body: some View {
        WrapLayout(spacing: Space.xs) {
            ForEach(items, id: \.self) { content($0) }
        }
    }
}

struct WrapLayout: SwiftUI.Layout {
    var spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > 0, x + size.width > width { x = 0; y += rowHeight + spacing; rowHeight = 0 }
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
        return CGSize(width: width == .infinity ? x : width, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowHeight: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > bounds.minX, x + size.width > bounds.maxX { x = bounds.minX; y += rowHeight + spacing; rowHeight = 0 }
            view.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

/// The green or red sheet that slides up after "Check".
private struct FeedbackPanel: View {
    let correct: Bool
    let title: String
    let detail: String?
    let onContinue: () -> Void
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            HStack(spacing: Space.xs) {
                Image(systemName: correct ? "checkmark.circle.fill" : "arrow.uturn.backward.circle.fill")
                    .scaledFont(size: 22, weight: .regular, relativeTo: .title2)
                    .foregroundStyle(correct ? AppTheme.green : AppTheme.coral)
                    .accessibilityHidden(true)
                Text(title)
                    .scaledFont(size: 20, weight: .medium, relativeTo: .title3)
                    .foregroundStyle(AppTheme.ink)
            }
            if let detail, !detail.isEmpty {
                // Too long for its share of the screen (large text, a small phone): it scrolls, the button stays.
                ViewThatFits(in: .vertical) {
                    detailText(detail)
                    ScrollView { detailText(detail) }
                }
            }
            Button(correct ? "Continue" : "Got it", action: onContinue)
                .buttonStyle(.primary)
        }
        // The button lands where "Check" was: the page margin, the flow's bottom gap.
        .padding(.horizontal, Layout.page)
        .padding(.top, Layout.card)
        .padding(.bottom, Layout.actionBottom)
        .frame(maxWidth: .infinity, alignment: .leading)
        .environment(\.colorScheme, correct ? .dark : scheme)
        // V8: the answer's own colour — green when right, the calm plate when not.
        .background(AuraBackground(correct ? .game : .calm, focus: UnitPoint(x: 0.1, y: 0), radius: 260).ignoresSafeArea(edges: .bottom))
        .transition(.moving(.move(edge: .bottom)))
    }

    private func detailText(_ detail: String) -> some View {
        Text(verbatim: detail)
            .font(.body)
            .foregroundStyle(AppTheme.secondaryText)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Read to the end, said calmly: no percent, no time (F220).
private struct CampusComplete: View {
    var related: [CampusLesson] = []
    var reasons: [String: String] = [:]
    var onRead: (CampusLesson) -> Void = { _ in }
    let onContinue: () -> Void
    @State private var appeared = false

    var body: some View {
        VStack(spacing: 0) {
            // Centred when it fits; with large text it scrolls and Continue stays on screen.
            GeometryReader { geo in
                ScrollView {
                    result
                        .padding(.horizontal, Layout.page)
                        .padding(.vertical, Space.xl)
                        .frame(maxWidth: .infinity, minHeight: geo.size.height)
                }
                .scrollIndicators(.hidden)
                .scrollBounceBehavior(.basedOnSize)
            }
            Button("Done", action: onContinue)
                .buttonStyle(.primary)
                .padding(.horizontal, Layout.page)
                .padding(.top, Space.s)
                .padding(.bottom, Layout.actionBottom)
        }
        .onAppear { appeared = true }
        .sensoryFeedback(Haptics.done, trigger: appeared)
    }

    private var result: some View {
        VStack(spacing: Space.xl) {
            AuraCard(.mind, focus: UnitPoint(x: 0.25, y: 0.75), radius: 240) {
                Headline([.strong("Done. "), .soft("You know one more thing.")], size: 32)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .opacity(appeared ? 1 : 0)
            .offset(y: appeared || Motion.reduced ? 0 : 16)
            .animation(.spring(response: 0.45, dampingFraction: 0.9), value: appeared)
            if !related.isEmpty {
                // V10: lessons link to each other — often into another section.
                VStack(alignment: .leading, spacing: Space.xs) {
                    Text("Next")
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(AppTheme.secondaryText)
                    CampusListCard {
                        ForEach(Array(related.enumerated()), id: \.element.id) { index, lesson in
                            if index > 0 { CampusRowDivider() }
                            Button { onRead(lesson) } label: {
                                ListRow(systemImage: GrowArea.of(lesson: lesson.id)?.symbol ?? "book", color: AppTheme.secondaryText,
                                        title: lesson.title,
                                        detail: reasons[lesson.id] ?? tr("\(GrowArea.of(lesson: lesson.id)?.title ?? "Campus") · \(lesson.minutes) min"))
                            }
                            .buttonStyle(.pressable)
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Campus list cards

/// A list card on the Campus page (the review, the sport guide and position, the long reads): one glass card,
/// its rows 16 in from the edge, a hairline between rows from the text's edge.
struct CampusListCard<Content: View>: View {
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) { content() }
            .padding(.horizontal, Layout.tile)
            .padding(.vertical, Space.xs)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassSurface(cornerRadius: Radius.card)
    }
}

/// The hairline between two rows of a `CampusListCard`: it starts at the text, never under the glyph
/// (`ListRow`'s 28 pt glyph column + its 14 pt gap).
struct CampusRowDivider: View {
    var body: some View {
        Rectangle()
            .fill(AppTheme.hairline)
            .frame(height: 1)
            .padding(.leading, 28 + Space.m)
    }
}
