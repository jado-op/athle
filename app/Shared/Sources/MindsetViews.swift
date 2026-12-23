import SwiftData
import SwiftUI

extension MindsetRoutine: Identifiable {
    public var id: String { rawValue }
}

// MARK: - Reflection

/// "How was today?" (#40, F032 to F041, canon 3.3): what happened that ATHLE can't know, one page for each practice or game,
/// the body, and what comes next. A tap only selects. Every Next, every Skip and the ✕ keep what was answered
/// (`EveningDraft`), so an evening closed halfway goes on where it stopped; it counts as answered at the end only. Tomorrow's
/// plan reads it.
struct ReflectionSheet: View {
    typealias GameToRate = (id: String, team: Bool, event: String)

    /// The evening's day and what happened on it, kept from when the sheet opened: left open overnight (or redrawn by
    /// Home at 5:00), the answers still belong to that day and no question disappears from under the athlete.
    private struct Evening {
        let day: Date
        let gameToRate: GameToRate?
        let sportSlug: String?
        let trained: Bool
        let trainedEffort: Int?
        /// A game that day, rated or not.
        let hadGame: Bool
    }

    @State private var evening: Evening
    private var day: Date { evening.day }
    private var key: String { DayKey.of(evening.day) }
    var athlete: Athlete?
    let onSaved: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    private enum Page: Hashable { case step(EveningPages.Step), extraNote, review, done }
    @State private var page: Page
    /// Next slides the question in from the trailing edge, Back from the leading edge (like the check-in).
    @State private var forward = true
    @State private var pages: EveningPages
    @State private var passed: Set<EveningPages.Step>

    // Practice
    @State private var practice: Int?
    /// Practice effort 0–10 (CR-10) and minutes: practice's load, like a workout's.
    @State private var practiceRPE: Int?
    /// Said on Home or in Tell already: one line with "Change".
    @State private var effortKnown: Bool
    @State private var minutes: Int?
    /// "from your watch", "from your schedule"; nil once the athlete changed it.
    @State private var minutesSource: String?
    @State private var changingMinutes = false
    /// This visit made the day's practice log.
    @State private var wroteLog = false
    /// A watch's heart-rate read of the practice, a small label on its row, never picked.
    @State private var practiceEstimate: Int?
    /// The day's kind of practice as tapped here (nil: what was stated before).
    @State private var practiceKindName: String?

    // Game
    @State private var gameRating: Int?
    @State private var gamePlayed: GameEvening.Played?
    @State private var gameRPE: Int?
    @State private var outcome: CompetitionResult.Outcome?
    /// The day had a result before this sheet: the games page owns it, nothing is asked here.
    private let hadResult: Bool
    /// The game added here ("Game" on the first page); it goes again when that tap is taken back.
    @State private var addedGame: GameToRate?
    @State private var createdGame = false

    // Workout
    @State private var ownRPE: Int?
    @State private var ownWorkout: String?
    @State private var savedOwnRPE: Int?
    /// The effort of a workout from today, when it was skipped at its end or is changed here.
    @State private var trainedRPE: Int?
    @State private var changingEffort = false
    @State private var showingTell = false

    // Body
    @State private var bodyFeel: Int?
    @State private var pain = PainVisit()
    @State private var showingPain = false

    // Notes, next week
    @State private var wentWell: Set<String>
    @State private var needsWork: Set<String>
    @State private var wentWellNote: String
    @State private var improveNote: String
    @State private var showsIdeas = false
    @State private var showsWentWell = false
    /// Sunday evening: "Next week" (nil: not answered).
    @State private var busyNextWeek: Bool?

    /// The day already has a finished evening: there's nothing to skip as a whole.
    private let alreadyReflected: Bool
    private let savedHardness: Int?
    private let savedPractice: Int?
    private let learned: String?
    @State private var tomorrowBefore: EveningEnd.Day?
    @State private var tomorrow: EveningEnd.Day?
    @State private var insight: String?
    @State private var finished = false

    /// One Campus review question (spaced repetition without a screen of its own), only after two weeks with ATHLE.
    private let review: (lessonID: String, question: CampusQuestion)?
    @State private var reviewAnswer: Int?

    /// `completion` and `restDay` are read by nobody since the evening ends with what comes next (F040); callers may leave them out.
    init(completion: DayCompletion? = nil, practiceToday: Bool = false, gameToRate: GameToRate? = nil, sportSlug: String? = nil,
         restDay: Bool = false, trained: Bool = false, trainedEffort: Int? = nil, scheduledMinutes: Int? = nil,
         hadGame: Bool = false, athlete: Athlete? = nil, onSaved: @escaping () -> Void) {
        self.athlete = athlete
        self.onSaved = onSaved
        let day = Self.reflectionDay()
        let key = DayKey.of(day)
        let calendar = Calendar.current
        let isToday = calendar.isDateInToday(day)
        let now = Self.minute(.now)

        // Still ahead: not asked about yet.
        let gameDate = gameToRate.flatMap { game in athlete?.competitions.first { $0.id == game.id }?.date }
        let game = EveningPages.isAhead(startMinute: gameDate.map { Self.minute($0) }, nowMinute: now, isToday: isToday) ? nil : gameToRate
        let practiceStart = PracticeSchedule.time(on: day)?.start
        let askPractice = practiceToday && !EveningPages.isAhead(startMinute: practiceStart, nowMinute: now, isToday: isToday)
        _evening = State(initialValue: Evening(day: day, gameToRate: game, sportSlug: sportSlug, trained: trained, trainedEffort: trainedEffort, 
                                               hadGame: hadGame && (gameToRate == nil || game != nil)))

        let existing = MindsetStore.reflection(on: day)
        let draft = existing == nil ? EveningDraft.load(day: key) : nil
        alreadyReflected = existing != nil
        savedHardness = existing?.hardness
        savedPractice = existing?.practice
        learned = existing?.learned
        let log = PracticeLogStore.log(on: key, sportSlug: sportSlug)

        var pages = EveningPages()
        pages.practice = askPractice
        pages.game = game != nil
        pages.workout = trained
        // A practice or game on the schedule is known, also when it is still ahead.
        pages.practiceDaysKnown = PracticeSchedule.isSet || practiceToday || hadGame
        pages.did = draft?.didRows ?? []
        // Reopened: a practice told here is on the log, not on the schedule.
        if existing != nil, pages.asksDid, log != nil { pages.did.insert(.practice) }
        if existing != nil, pages.asksDid, pages.did.isEmpty, !trained { pages.did = [.nothing] }
        if let athlete, let monday = Self.nextWeekStart(day),
           (calendar.dateComponents([.day], from: calendar.startOfDay(for: TodayEngine.joinDay(athlete)), to: day).day ?? 0) >= 6,
           !ScheduleStore.isExamWeek(monday) {
            pages.asksNextWeek = true
        }

        // The game as already told tonight.
        let toldGame = game.flatMap { CompetitionStore.evenings()[$0.id] }
        _gameRating = State(initialValue: toldGame?.rating)
        _gamePlayed = State(initialValue: toldGame?.played)
        _gameRPE = State(initialValue: toldGame?.rpe)
        pages.played = toldGame?.played != GameEvening.Played.benched
        hadResult = game.map { CompetitionStore.results()[$0.id] != nil } ?? false

        // Practice as already known: a watch's minutes and heart-rate read, one tap on Home, or tonight's earlier answer.
        _practiceRPE = State(initialValue: log?.rpe)
        _effortKnown = State(initialValue: log?.rpe != nil)
        // Effort measured or guessed (a watch): a label, never picked.
        _practiceEstimate = State(initialValue: log.flatMap { $0.rpe == nil && $0.isFromWatch ? min(10, $0.hard * 2) : nil })
        if let told = log?.minutes, told > 0 {
            _minutes = State(initialValue: told)
            _minutesSource = State(initialValue: log?.isFromWatch == true ? "from your watch" : nil)
        } else if let scheduledMinutes, scheduledMinutes > 0 {
            _minutes = State(initialValue: scheduledMinutes)
            _minutesSource = State(initialValue: "from your schedule")
        } else {
            _minutes = State(initialValue: nil)
        }
        _practice = State(initialValue: existing?.practice ?? draft?.practice
            ?? (EveningPractice.skipped(on: key) ? EveningOptions.didntGo : nil))
        _bodyFeel = State(initialValue: existing?.body ?? draft?.body)

        // Chips are the known areas; anything else is the athlete's own note.
        let areas = Set(EveningOptions.areas)
        let well = existing?.wentWell ?? draft?.wentWell ?? [], improve = existing?.needsWork ?? draft?.needsWork ?? []
        _wentWell = State(initialValue: Set(well.filter { areas.contains($0) }))
        _needsWork = State(initialValue: Set(improve.filter { areas.contains($0) }))
        _wentWellNote = State(initialValue: well.first { !areas.contains($0) } ?? "")
        _improveNote = State(initialValue: improve.first { !areas.contains($0) } ?? "")
        let age = athlete.map { PlanGenerator.ageInYears(birthDate: $0.birthDate, now: .now) } ?? 16
        let regular = EveningNote.wentWellOpen(finishedDays: MindsetStore.reflections.map(\.day), today: key,
                                               startingLevel: TrainingStage.of(age: age, experience: TrainingExperience.current) == .foundation)
        _showsWentWell = State(initialValue: regular || !well.isEmpty)
        _showsIdeas = State(initialValue: improve.contains { areas.contains($0) } || well.contains { areas.contains($0) })

        _pages = State(initialValue: pages)
        let passed = draft?.passedSteps ?? []
        _passed = State(initialValue: passed)
        _page = State(initialValue: .step(pages.resume(passed: passed)))

        let joined = athlete.map { calendar.dateComponents([.day], from: TodayEngine.joinDay($0), to: .now).day ?? 0 } ?? 0
        review = joined < 14 ? nil : Self.dueReview()
    }

    private static func dueReview() -> (lessonID: String, question: CampusQuestion)? {
        let learned = CampusProgress.learned(UserDefaults.standard.string(forKey: CampusProgress.learnedKey) ?? "")
        for id in CampusReview.due(learned: learned) {
            if let question = CampusReview.questions(for: [id]).first(where: {
                if case .choice = $0 { return true }
                if case .trueFalse = $0 { return true }
                return false
            }) { return (id, question) }
        }
        return nil
    }

    private static func minute(_ date: Date) -> Int {
        Calendar.current.component(.hour, from: date) * 60 + Calendar.current.component(.minute, from: date)
    }

    /// The day being reflected on: after midnight (until 5:00) it is still yesterday.
    static func reflectionDay(_ now: Date = .now, calendar: Calendar = .current) -> Date {
        let minute = calendar.component(.hour, from: now) * 60 + calendar.component(.minute, from: now)
        guard minute < TodayPlan.nightEnd else { return now }
        return calendar.date(byAdding: .day, value: -1, to: now) ?? now
    }

    /// The Monday after the reflected Sunday (nil on any other evening).
    private static func nextWeekStart(_ day: Date) -> Date? {
        let calendar = Calendar.current
        guard calendar.component(.weekday, from: day) == 1 else { return nil }
        return calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: day))
    }

    // MARK: What is known

    /// The athlete's sport in its own words.
    private var words: SportLanguage { SportLanguage.of(athlete?.activeSport?.sportSlug ?? evening.sportSlug, format: athlete?.activeSport?.formatSlug) }
    private var game: GameToRate? { evening.gameToRate ?? addedGame }
    private var asksPractice: Bool { pages.practice || pages.did.contains(.practice) }
    private var practiceWent: Bool { asksPractice && practice != nil && practice != EveningOptions.didntGo }
    private var playedGame: Bool { game != nil && gamePlayed != GameEvening.Played.benched }
    /// The day had training whose effort nobody said: asked once, with the body.
    private var asksEffort: Bool {
        EveningOptions.asksHardness(restDay: false, trained: evening.trained, trainedEffort: evening.trainedEffort,
                                    game: evening.hadGame && evening.gameToRate == nil && addedGame == nil)
    }

    /// The day's hardness (1 easy … 4 very hard) for tomorrow's plan: the hardest effort of the day.
    private var dayHardness: Int? {
        let efforts = [practiceWent ? practiceRPE : nil, playedGame ? gameRPE : nil, pages.did.contains(.ownWorkout) ? ownRPE : nil,
                       trainedRPE ?? evening.trainedEffort].compactMap { $0 }
        // Nothing said tonight: a finished evening keeps what it had.
        return efforts.max().map(EveningOptions.hardness(fromRPE:)) ?? savedHardness
    }

    private var step: EveningPages.Step? {
        if case .step(let step) = page { return step }
        return nil
    }
    private var progress: Double {
        guard let step, let index = pages.steps.firstIndex(of: step) else { return 1 }
        return Double(index + 1) / Double(pages.steps.count + 1)
    }
    private var back: (() -> Void)? {
        guard let step, let index = pages.steps.firstIndex(of: step), index > 0 else { return nil }
        let previous = pages.steps[index - 1]
        return {
            forward = false
            withAnimation(.easeInOut(duration: 0.2)) { page = .step(previous) }
        }
    }

    var body: some View {
        ZStack {
            content
                .questionFlowPage(page)
                .id(page)
                .transition(.asymmetric(insertion: .moving(.move(edge: forward ? .trailing : .leading).combined(with: .opacity)), removal: .opacity))
        }
        // Only the question moves between steps; the bar and the button stay where they are.
        .questionFlowHost(page)
        .sensoryFeedback(trigger: page == .done) { _, isDone in isDone ? (bodyFeel == 4 ? Haptics.attention : Haptics.done) : nil }
        .onAppear { if tomorrowBefore == nil { tomorrowBefore = plannedTomorrow() } }
        // A swipe down keeps the answers like the ✕ does.
        .onDisappear { if !finished { persist(replan: true) } }
        .painPage(isPresented: $showingPain) {
            pain.saved()
            bodyFeel = 4
        }
        .onChange(of: showingPain) { _, open in
            // A head injury ends the evening: the pause is what counts now.
            if !open, bodyFeel == 4, PainStore.report()?.involvesHead == true, DayStatusStore.status() == .concussion { finish() }
        }
        .sheet(isPresented: $showingTell) {
            if let athlete {
                TellView(athlete: athlete, catalogue: CatalogueLoader.load(from: AppConfig.packsDirectory()),
                         onChanged: { NotificationCenter.default.post(name: WeeklyPlan.inputsChanged, object: nil) })
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        switch page {
        case .step(.did): didPage
        case .step(.game): gamePage
        case .step(.practice): practicePage
        case .step(.ownWorkout): ownWorkoutPage
        case .step(.body): bodyPage
        case .step(.note):
            QuestionPage(progress: progress, question: "One thing for next time?", onClose: close, onBack: back, onButton: next, tone: .mind) {
                noteFields
                skip
            }
        case .extraNote:
            QuestionPage(progress: 1, question: "One thing for next time?", buttonTitle: "Save", onClose: { dismiss() },
                         onBack: { show(.done, forward: false) }, onButton: {
                             saveEvening()
                             saveGame()
                             show(.done, forward: false)
                         }, tone: .mind) { noteFields }
        case .step(.nextWeek):
            QuestionPage(progress: progress, question: "How does next week look?", buttonEnabled: busyNextWeek != nil, onClose: close, onBack: back,
                         onButton: next, tone: .mind) {
                nextWeekPills
                Text("Busy at school: two shorter gym workouts at most.")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                skip
            }
        case .review:
            if let review { reviewPage(review) }
        case .done: donePage
        }
    }

    /// Quiet, on every page but pain. The first page of a new evening skips the evening.
    @ViewBuilder
    private var skip: some View {
        if step == pages.steps.first, !alreadyReflected, passed.isEmpty {
            QuietLink("Skip today") { saveNothing() }
        } else {
            QuietLink("Skip") { skipPage() }
        }
    }

    // MARK: What did you do today?

    private var didPage: some View {
        QuestionPage(progress: progress, question: "What did you do today?", buttonEnabled: !pages.did.isEmpty || evening.trained,
                     onClose: close, onBack: back, onButton: next, tone: .mind) {
            VStack(spacing: Space.s) {
                if evening.trained {
                    // What ATHLE knows stands ticked; practice can still be told beside it.
                    RowGroup { PlainRow(title: "Your workout", value: AppLanguage.t("Done"), mark: .done, opens: false) {}.disabled(true) }
                }
                AnswerList(didRows, title: { (row: EveningPages.Did) -> String in didTitle(row) },
                           isSelected: { (row: EveningPages.Did) -> Bool in pages.did.contains(row) }) { (row: EveningPages.Did) in
                    pages.did = EveningPages.tapped(row, in: pages.did)
                }
            }
            skip
        }
    }

    /// Without a sport or an athlete there is nothing to save a practice or a game to.
    private var didRows: [EveningPages.Did] {
        EveningPages.Did.allCases.filter { row in
            switch row {
            case .practice: evening.sportSlug != nil
            case .game, .ownWorkout: athlete != nil
            // With a finished workout the day wasn't "nothing": Next goes on without a pick.
            case .nothing: !evening.trained
            }
        }
    }

    private func didTitle(_ row: EveningPages.Did) -> String {
        switch row {
        case .practice: words.Practice
        case .game: words.Event
        case .ownWorkout: "My own workout"
        case .nothing: "Nothing, rest day"
        }
    }

    /// "Game" was tapped: it stands in the athlete's games from now on, today, without a time. Taken back, it goes again.
    private func fileGame() {
        guard let athlete, evening.gameToRate == nil else { return }
        if pages.did.contains(.game) {
            guard addedGame == nil else { return }
            let family = AcademyContent.family(forSport: athlete.activeSport?.sportSlug)
            let start = Calendar.current.startOfDay(for: day)
            // Told before this evening was closed halfway: that game, not a second one.
            let known = athlete.competitions.first { Calendar.current.isDate($0.date, inSameDayAs: day) }
            let created = known ?? Competition(sportSlug: athlete.activeSport?.sportSlug ?? "general", date: start, kind: .game, athlete: athlete)
            if known == nil {
                modelContext.insert(created)
                DayChoiceStore.gameAdded(on: start)
                try? modelContext.save()
            }
            addedGame = (created.id, family.team, family.event)
            createdGame = known == nil
        } else if let added = addedGame {
            addedGame = nil
            (gameRating, gamePlayed, gameRPE, outcome) = (nil, nil, nil, nil)
            pages.played = true
            guard createdGame, let model = athlete.competitions.first(where: { $0.id == added.id }) else { return }
            CompetitionStore.forget(added.id)
            DayChoiceStore.gameRemoved(on: model.date)
            modelContext.delete(model)
            try? modelContext.save()
        }
    }

    // MARK: One page per practice

    private var practiceKind: SportLanguage.PracticeKind? {
        // Only what the athlete picked here or stated before (day, weekday), never the sport's first kind as a guess.
        words.kind(named: practiceKindName) ?? PracticeSchedule.statedKind(on: day, sport: words)
    }

    private var practicePage: some View {
        QuestionPage(progress: progress, question: NowCard.sentence(tr("How was \(NowCard.inside(practiceKind?.noun ?? words.practice))?")),
                     buttonEnabled: practiceWent && practiceRPE != nil, onClose: close, onBack: back, onButton: next, tone: .mind) {
            if words.hasKinds {
                FitGrid {
                    ForEach(words.kinds, id: \.name) { kind in
                        WordPill(title: kind.name, isSelected: practiceKind == kind) { practiceKindName = kind.name }
                    }
                }
            }
            if practice == EveningOptions.didntGo {
                Text("You said you didn't go.")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryText)
            }
            FitGrid {
                ForEach(Array(EveningOptions.practice.enumerated()), id: \.offset) { index, word in
                    WordPill(title: word, isSelected: practice == index + 1) { practice = index + 1 }
                }
            }
            VStack(alignment: .leading, spacing: Space.s) {
                QuestionLabel("How hard was it?")
                if effortKnown, let practiceRPE {
                    RowGroup {
                        PlainRow(title: EffortWord.of(practiceRPE).title, value: AppLanguage.t("Change"), opens: false) { effortKnown = false }
                    }
                } else {
                    EffortChoice(rating: $practiceRPE, estimate: practiceEstimate, breath: true)
                }
            }
            minutesRow
            QuietLink("I didn't go") {
                practice = EveningOptions.didntGo
                next()
            }
            skip
        }
    }

    /// "90 min, from your schedule · Change"; without a known length four answers and "Not sure".
    @ViewBuilder
    private var minutesRow: some View {
        if let minutes, !changingMinutes {
            RowGroup {
                PlainRow(title: minutesTitle(minutes), value: AppLanguage.t("Change"), opens: false) { changingMinutes = true }
            }
        } else {
            VStack(alignment: .leading, spacing: Space.s) {
                QuestionLabel("How long?")
                FitGrid {
                    ForEach([30, 60, 90, 120], id: \.self) { value in
                        WordPill(title: tr("\(value) min"), isSelected: minutes == value) {
                            minutes = value
                            minutesSource = nil
                        }
                    }
                }
                // A length nobody knows is never made up.
                WordPill(title: "Not sure", isSelected: changingMinutes && minutes == nil) {
                    minutes = nil
                    minutesSource = nil
                    changingMinutes = true
                }
            }
        }
    }

    private func minutesTitle(_ minutes: Int) -> String {
        switch minutesSource {
        case "from your watch"?: tr("\(minutes) min, from your watch")
        case "from your schedule"?: tr("\(minutes) min, from your schedule")
        default: tr("\(minutes) min")
        }
    }

    // MARK: One page per game

    private var gamePage: some View {
        // The sport's words (`SportLanguage`): "How did the race go?", never "How did you play?" to a skier.
        let team = game?.team ?? false
        return QuestionPage(progress: progress, question: team ? words.didYou : words.howDidItGo,
                            buttonEnabled: gamePlayed == GameEvening.Played.benched || (gameRating != nil && gameRPE != nil && (!team || gamePlayed != nil)),
                            onClose: close, onBack: back, onButton: next, tone: .mind) {
            if team {
                FitGrid {
                    ForEach(GameEvening.Played.allCases, id: \.self) { played in
                        WordPill(title: played.title, isSelected: gamePlayed == played) {
                            gamePlayed = played
                            pages.played = played != .benched
                        }
                    }
                }
            }
            if !team || (gamePlayed != nil && playedGame) {
                VStack(alignment: .leading, spacing: Space.s) {
                    if team { QuestionLabel(words.howDidItGo) }
                    // The stored 1 to 5 keep the words the games page uses for them.
                    FitGrid {
                        ForEach(Array(GameEvening.ratings.enumerated()), id: \.offset) { index, word in
                            WordPill(title: word, isSelected: gameRating == index + 1) { gameRating = index + 1 }
                        }
                    }
                }
                VStack(alignment: .leading, spacing: Space.s) {
                    QuestionLabel("How hard was it?")
                    EffortChoice(rating: $gameRPE, breath: true)
                }
            }
            if !outcomes.isEmpty {
                VStack(alignment: .leading, spacing: Space.s) {
                    QuestionLabel("Result", detail: "Only if you want.")
                    FitGrid {
                        ForEach(outcomes, id: \.self) { value in
                            WordPill(title: value.title, isSelected: outcome == value) { outcome = outcome == value ? nil : value }
                        }
                    }
                }
            }
            skip
        }
    }

    /// Won, Draw, Lost in the sport's own form. Empty: a place or a time, asked on the games page; or a result exists.
    private var outcomes: [CompetitionResult.Outcome] {
        guard !hadResult, let game else { return [] }
        let model = athlete?.competitions.first { $0.id == game.id }
        let sport = SportLanguage.of(model?.sportSlug ?? athlete?.activeSport?.sportSlug, format: athlete?.activeSport?.formatSlug)
        return ResultEntry.shape(sport.result, tournament: model?.kind == .tournament).outcomes
    }

    // MARK: My own workout

    private var ownWorkoutPage: some View {
        QuestionPage(progress: progress, question: "How hard was your workout?", buttonEnabled: ownRPE != nil, onClose: close, onBack: back,
                     onButton: next, tone: .training) {
            EffortChoice(rating: $ownRPE)
            RowGroup {
                PlainRow(title: "Add details", value: AppLanguage.t("Tell ATHLE")) { showingTell = true }
            }
            skip
        }
    }

    /// Saved like a workout told to ATHLE: one a day, never a second one, and its effort stands as tapped.
    private func saveOwnWorkout() {
        guard let athlete else { return }
        guard pages.did.contains(.ownWorkout) else {
            // The tick was taken back: only the workout made here goes.
            if let id = ownWorkout, let session = athlete.sessions.first(where: { $0.clientId == id }) {
                HealthWorkoutInbox.remove(session, context: modelContext)
            }
            (ownWorkout, savedOwnRPE) = (nil, nil)
            return
        }
        guard let ownRPE, ownRPE != savedOwnRPE else { return }
        savedOwnRPE = ownRPE
        let known = Set(athlete.sessions.map(\.clientId))
        let session = HealthWorkoutInbox.logTold(day: day, names: [], patterns: [], qualities: [], level: ownRPE >= 7 ? 3 : ownRPE <= 3 ? 1 : 2,
                                                 minutes: nil, athlete: athlete, context: modelContext)
        session.sessionRPE = max(1, ownRPE)
        HealthWorkoutInbox.changeRating(ownRPE, for: session)
        if !known.contains(session.clientId) { ownWorkout = session.clientId }
        try? modelContext.save()
    }

    // MARK: How does your body feel?

    private var bodyPage: some View {
        QuestionPage(progress: progress, question: "How does your body feel?", buttonEnabled: bodyFeel != nil, onClose: close, onBack: back,
                     onButton: next, tone: .mind) {
            AnswerList(Array(1...EveningOptions.body.count), title: { (value: Int) -> String in EveningOptions.body[value - 1] },
                       isSelected: { (value: Int) -> Bool in bodyFeel == value }) { (value: Int) in
                if value == 4 {
                    // The one pain page of every door (F037); the answer stands once something is saved there.
                    pain.opens()
                    showingPain = true
                } else {
                    // The last answer counts: pain told on this visit goes with it (B058). A pause for the head stays.
                    pain.takeBack()
                    bodyFeel = value
                }
            }
            if bodyFeel == 4, let report = PainStore.report() {
                Text(verbatim: tr("Already saved: \(PainNames.list(report.areas))"))
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            effortBlock
            skip
        }
    }

    /// A workout whose effort was skipped asks here once; a rated one is a line with "Change".
    @ViewBuilder
    private var effortBlock: some View {
        if asksEffort || changingEffort {
            VStack(alignment: .leading, spacing: Space.s) {
                QuestionLabel(evening.trained ? "How hard was your workout?" : "How hard was today?")
                EffortChoice(rating: $trainedRPE, breath: !evening.trained)
            }
        } else if let effort = trainedRPE ?? evening.trainedEffort {
            RowGroup {
                PlainRow(title: tr("Your workout: \(EffortWord.of(effort).title)"), value: AppLanguage.t("Change"), opens: false) {
                    trainedRPE = effort
                    changingEffort = true
                }
            }
        }
    }

    /// The effort belongs to the day's workout; a watch workout that waits for its own questions keeps them.
    private func saveTrainedEffort() {
        guard let trainedRPE, let athlete else { return }
        let done = athlete.countedSessions.filter { session in
            Calendar.current.isDate(session.startedAt, inSameDayAs: day)
                && !(HealthWorkoutInbox.isImported(session) && HealthWorkoutInbox.answer(for: session) == nil)
        }
        // Asked because one was skipped: that one. Changed from its line: the hardest, which the line shows.
        let target = done.first { $0.sessionRPE == nil } ?? (evening.trainedEffort == nil ? nil : done.max { ($0.sessionRPE ?? 0) < ($1.sessionRPE ?? 0) })
        guard let session = target, session.sessionRPE != trainedRPE else { return }
        session.sessionRPE = max(1, trainedRPE)
        HealthWorkoutInbox.changeRating(trainedRPE, for: session)
        // Changed since its last upload; a Health or told workout stays on this phone.
        if !HealthWorkoutInbox.isImported(session) { session.syncedAt = nil }
        try? modelContext.save()
    }

    // MARK: One thing for next time?

    @ViewBuilder
    private var noteFields: some View {
        TextField("", text: $improveNote, prompt: Text.placeholder("One small thing to try"), axis: .vertical)
            .lineLimit(1...3)
            .font(.body)
            .fieldSurface()
            .accessibilityLabel(AppLanguage.t("One thing for next time?"))
        if showsIdeas { areaChips($needsWork) }
        if showsWentWell {
            VStack(alignment: .leading, spacing: Space.s) {
                QuestionLabel("What went well?")
                TextField("", text: $wentWellNote, prompt: Text.placeholder("In your own words"), axis: .vertical)
                    .lineLimit(1...3)
                    .font(.body)
                    .fieldSurface()
                    .accessibilityLabel(AppLanguage.t("What went well?"))
                if showsIdeas { areaChips($wentWell) }
            }
        }
        FitRow(spacing: Space.s) {
            if !showsIdeas { QuietLink("Need ideas?") { showsIdeas = true } }
            if !showsWentWell { QuietLink("Add what went well") { showsWentWell = true } }
        }
    }

    private func areaChips(_ selection: Binding<Set<String>>) -> some View {
        WrapLayout(spacing: Space.xs) {
            ForEach(EveningOptions.areas, id: \.self) { area in
                Button { selection.wrappedValue.formSymmetricDifference([area]) } label: {
                    Chip(EveningNote.title(area, team: words.team), isSelected: selection.wrappedValue.contains(area))
                }
                .buttonStyle(.pressable)
            }
        }
    }

    private var wentWellAnswers: [String] { answers(wentWell, wentWellNote) }
    private var needsWorkAnswers: [String] { answers(needsWork, improveNote) }
    /// The stored English area names in their order, then the athlete's own words.
    private func answers(_ picked: Set<String>, _ note: String) -> [String] {
        let words = note.trimmingCharacters(in: .whitespacesAndNewlines)
        return EveningOptions.areas.filter { picked.contains($0) } + (words.isEmpty ? [] : [words])
    }

    // MARK: Next week

    private var nextWeekPills: some View {
        FitGrid {
            WordPill(title: "Normal", isSelected: busyNextWeek == false) { setNextWeek(false) }
            WordPill(title: "Busy at school", isSelected: busyNextWeek == true) { setNextWeek(true) }
        }
    }

    /// "Busy": the coming week is lighter (the exam-week plan) and its nights stay out of the sleep comparisons. Saved with
    /// the tap, because it also stands on the last page.
    private func setNextWeek(_ busy: Bool) {
        guard let monday = Self.nextWeekStart(day) else { return }
        // "Normal" only takes back what was tapped here a moment ago.
        if busy { ScheduleStore.setManualExamWeek(monday, true) } else if busyNextWeek == true { ScheduleStore.setManualExamWeek(monday, false) }
        busyNextWeek = busy
        NotificationCenter.default.post(name: WeeklyPlan.inputsChanged, object: nil)
    }

    // MARK: Moving through

    private func show(_ target: Page, forward: Bool) {
        self.forward = forward
        withAnimation(.easeInOut(duration: forward ? 0.25 : 0.2)) { page = target }
    }

    /// Every Next saves its page.
    private func next() {
        guard let step else { return }
        // The first page decides which pages follow.
        if step == .did { fileGame() }
        advance(from: step)
    }

    /// Nothing of this page counts; what was saved before stays.
    private func skipPage() {
        guard let step else { return }
        switch step {
        case .did: pages.did = []; fileGame()
        case .practice: if practice != EveningOptions.didntGo, !practiceComplete { practice = nil }
        case .game: if gamePlayed != GameEvening.Played.benched, gameRating == nil || gameRPE == nil { (gameRating, gameRPE) = (nil, nil) }
        case .ownWorkout: ownRPE = nil
        case .body: if bodyFeel != 4, !alreadyReflected { (bodyFeel, trainedRPE) = (nil, nil) }
        default: break
        }
        advance(from: step)
    }

    private var practiceComplete: Bool { practiceWent && practiceRPE != nil }

    private func advance(from step: EveningPages.Step) {
        passed.insert(step)
        persist()
        let steps = pages.steps
        guard let index = steps.firstIndex(of: step), index + 1 < steps.count else { finish(); return }
        show(.step(steps[index + 1]), forward: true)
    }

    /// ✕: the page's answers are kept too.
    private func close() {
        persist(replan: true)
        dismiss()
    }

    /// What is answered so far, each part where it belongs. The evening itself isn't finished by it (F035).
    private func persist(replan: Bool = false) {
        guard !finished else { return }
        // Opened and closed again: nothing to keep.
        guard !passed.isEmpty || practice != nil || bodyFeel != nil || gameRating != nil || gamePlayed != nil || ownRPE != nil || trainedRPE != nil
                || !needsWorkAnswers.isEmpty || !wentWellAnswers.isEmpty || !pages.did.isEmpty else { return }
        savePractice()
        saveGame()
        saveOwnWorkout()
        saveTrainedEffort()
        saveBody()
        var draft = EveningDraft(day: key)
        draft.passed = EveningPages.Step.allCases.filter { passed.contains($0) }.map(\.rawValue)
        draft.did = pages.did.map(\.rawValue).sorted()
        draft.hardness = dayHardness
        draft.body = bodyFeel
        draft.practice = asksPractice ? practice : nil
        draft.wentWell = wentWellAnswers
        draft.needsWork = needsWorkAnswers
        // A finished evening that was reopened stays the one that counts; it is saved again as a whole.
        if alreadyReflected { saveEvening() } else { draft.save() }
        // The week is built again once, when the page closes, not under every Next.
        if replan { NotificationCenter.default.post(name: WeeklyPlan.inputsChanged, object: nil) }
    }

    private func saveEvening() {
        MindsetStore.saveEvening(hardness: dayHardness, body: bodyFeel, practice: practiceWent ? practice : asksPractice ? nil : savedPractice,
                                 wentWell: wentWellAnswers,
                                 needsWork: needsWorkAnswers, learned: learned, on: day)
    }

    /// "Skip today": the day counts as reflected, nothing asked.
    private func saveNothing() {
        finished = true
        // An evening already saved (the Watch, earlier tonight) is never wiped by skipping.
        if MindsetStore.reflection(on: day) == nil {
            MindsetStore.saveEvening(hardness: nil, body: nil, practice: nil, wentWell: [], needsWork: [], learned: nil, on: day)
        }
        EveningDraft.clear(day: key)
        // That evening's reminder goes too (the reflected day's, also after midnight).
        ReminderScheduler.markDone(reflection: true, now: day)
        onSaved()
        dismiss()
    }

    /// The end: now the evening counts as answered.
    private func finish() {
        guard !finished else { return }
        // What a rated practice or game taught the twin, never next to pain (its own path).
        let twinBefore = athlete.map { TwinPulse.before($0) }
        persist()
        finished = true
        saveEvening()
        EveningDraft.clear(day: key)
        if let athlete, let twinBefore, (practiceWent && practiceRPE != nil) || gameRating != nil, bodyFeel != 4 {
            TwinPulse.after(athlete, before: twinBefore, input: .evening)
        }
        ReminderScheduler.markDone(reflection: true, now: day)
        // Tonight's answers shape tomorrow: the saved plan (Lock Screen card, Home's Tomorrow) is rebuilt now, and the last
        // page reads it, so "lighter" is only said when it is.
        if let athlete { PlanStore.shared.rebuild(for: athlete, announce: false) }
        tomorrow = plannedTomorrow()
        if let today = MindsetStore.reflection(on: day) {
            let last = UserDefaults.standard.string(forKey: "reflection.lastInsight")
            if let found = ReflectionInsight.make(today: today, recent: MindsetStore.reflections, practiceToday: practiceWent,
                                                  lighter: EveningEnd.isLighter(before: tomorrowBefore, after: tomorrow), lastShown: last) {
                insight = found.text
                UserDefaults.standard.set(found.key, forKey: "reflection.lastInsight")
            }
        }
        onSaved()
        NotificationCenter.default.post(name: WeeklyPlan.inputsChanged, object: nil)
        show(review != nil && bodyFeel != 4 ? .review : .done, forward: true)
    }

    private func plannedTomorrow() -> EveningEnd.Day? {
        let calendar = Calendar.current
        guard let date = calendar.date(byAdding: .day, value: 1, to: day), let planned = PlanStore.shared.record?.day(on: date) else { return nil }
        return EveningEnd.Day(title: AppLanguage.t(planned.title), minutes: planned.minutes, isWorkout: planned.kind == .workout)
    }

    // MARK: Saving each part

    /// The practice answer is the practice: saved as (or joined into) the day's `PracticeLog`, so the morning doesn't ask
    /// again and the twin reads how it went. A log from a watch or Tell keeps its minutes and effort.
    private func savePractice() {
        guard asksPractice, let practice else {
            // The tick on the first page was taken back: only what this visit wrote goes.
            if !asksPractice, wroteLog { removeOwnLog() }
            return
        }
        if practice == EveningOptions.didntGo {
            // An answer this evening gave earlier goes; a log from a watch or Tell stands (something happened then).
            removeOwnLog()
            if PracticeLogStore.log(on: key) == nil {
                PracticeOverride.set(false, on: key)
                EveningPractice.setSkipped(true, on: key)
            }
            return
        }
        // Went after all: the evening's own "didn't go" is undone.
        if EveningPractice.skipped(on: key) {
            EveningPractice.setSkipped(false, on: key)
            if PracticeOverride.hasPractice(on: key) == false { PracticeOverride.set(nil, on: key) }
        }
        guard let sportSlug = evening.sportSlug else { return }
        let existing = PracticeLogStore.log(on: key, sportSlug: sportSlug)
        var log = existing ?? PracticeLog(day: key, sportSlug: sportSlug, types: [], hard: EveningOptions.practiceHard(dayHardness: nil),
                                          went: 0, mood: 0, note: EveningPractice.note)
        log.went = EveningOptions.practiceWent(practice)
        // The kind it was (on snow, dry land): on the log, and for the plan that day.
        if let kind = practiceKind {
            log.kind = kind.name
            if practiceKindName != nil { PracticeSchedule.setKind(kind.name, on: day) }
        }
        // The athlete's own effort and minutes: their word wins over a watch's estimate.
        if let practiceRPE {
            log.rpe = practiceRPE
            log.hard = PracticeLog.hard(fromRPE: practiceRPE)
            log.minutes = minutes
        }
        if log != existing { PracticeLogStore.save(log) }
        if existing == nil { wroteLog = true }
    }

    private func removeOwnLog() {
        for log in PracticeLogStore.logs where log.day == key && log.note == EveningPractice.note { PracticeLogStore.delete(log) }
    }

    /// The game's evening answers: its rating (the games page shows it, never asks it again), how much was played, how hard.
    private func saveGame() {
        guard let game, gameRating != nil || gamePlayed != nil || gameRPE != nil || outcome != nil else { return }
        if !hadResult {
            if let outcome {
                CompetitionStore.save(CompetitionResult(id: game.id, outcome: outcome, rating: playedGame ? gameRating ?? 0 : 0))
            } else if CompetitionStore.results()[game.id] != nil {
                // The result tapped a moment ago was taken back.
                var all = CompetitionStore.results()
                all[game.id] = nil
                UserDefaults.standard.set(try? JSONEncoder().encode(all), forKey: CompetitionStore.resultsKey)
            }
        }
        CompetitionStore.save(GameEvening(id: game.id, rating: playedGame ? gameRating : nil, played: game.team ? gamePlayed : nil,
                                          rpe: playedGame ? gameRPE : nil, wentWell: EveningOptions.areas.filter { wentWell.contains($0) },
                                          toImprove: EveningOptions.areas.filter { needsWork.contains($0) }))
    }

    /// A very tired body (physical, kept apart from how hard the day was): the morning check-in asks how it feels, and
    /// today's plan stays easier until then.
    private func saveBody() {
        guard let bodyFeel else { return }
        let tired = AthleteContextStore.all.filter { $0.source == .reflection && $0.kind == .fatigue && Calendar.current.isDate($0.from, inSameDayAs: day) }
        if bodyFeel == 3 {
            // Saved again the same evening: the one event stands.
            if tired.isEmpty {
                AthleteContextStore.add(AthleteContextEvent(from: Calendar.current.startOfDay(for: day), kind: .fatigue, source: .reflection,
                                                            reported: ["Body very tired in the evening"], regions: [.wholeBody], level: 2))
            }
        } else {
            // Corrected the same evening: the morning doesn't ask about it, tomorrow isn't eased for it.
            for event in tired where event.status == .open { AthleteContextStore.remove(event.id) }
        }
    }

    // MARK: The end

    private var donePage: some View {
        PageWithButton(button: "Done", action: { dismiss() }) {
            VStack(alignment: .leading, spacing: Space.s) {
                ScreenTitle("Done for today.")
                if let line = EveningEnd.line(before: tomorrowBefore, after: tomorrow), !isPaused {
                    Text(verbatim: line)
                        .font(.title3)
                        .foregroundStyle(AppTheme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            if isPaused {
                careLine("Training is paused until a doctor clears you. Tell a parent or coach tonight.")
            } else if bodyFeel == 4 {
                careLine("Pain is saved, and tomorrow stays lighter around it until you say it's gone. Tell a coach or parent.")
            } else if let insight {
                Text(insight)
                    .font(.body)
                    .foregroundStyle(AppTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if !isPaused {
                RowGroup {
                    PlainRow(title: "Add a note for next time") { show(.extraNote, forward: true) }
                }
            }
            if pages.asksNextWeek, !pages.steps.contains(.nextWeek), !isPaused {
                VStack(alignment: .leading, spacing: Space.s) {
                    QuestionLabel("How does next week look?")
                    nextWeekPills
                }
            }
        } link: { EmptyView() }
        .appScreen()
    }

    private var isPaused: Bool { DayStatusStore.status() == .concussion }

    private func careLine(_ text: String) -> some View {
        Text(text)
            .font(.body.weight(.medium))
            .foregroundStyle(AppTheme.danger)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func reviewPage(_ review: (lessonID: String, question: CampusQuestion)) -> some View {
        let (prompt, options, answer, explain): (String, [String], Int, String) = {
            switch review.question {
            case .choice(let prompt, let options, let answer, let explain): return (prompt, options, answer, explain)
            case .trueFalse(let statement, let answer, let explain): return (statement, ["True", "False"], answer ? 0 : 1, explain)
            default: return ("", [], 0, "")
            }
        }()
        return QuestionPage(progress: 1, question: "One quick question", hint: prompt,
                            buttonTitle: reviewAnswer == nil ? nil : "Next", onClose: { dismiss() }, onButton: { finishReview(review, right: reviewAnswer == answer) },
                            tone: .mind) {
            VStack(alignment: .leading, spacing: Space.m) {
                AnswerList(Array(options.indices), title: { (index: Int) -> String in options[index] },
                           isSelected: { (index: Int) -> Bool in reviewAnswer == index }) { (index: Int) in
                    if reviewAnswer == nil { reviewAnswer = index }
                }
                if let reviewAnswer {
                    Label(reviewAnswer == answer ? AppLanguage.t("Right. ") + explain : tr("The answer: \(options[answer]). ") + explain,
                          systemImage: reviewAnswer == answer ? "checkmark.circle.fill" : "arrow.uturn.backward.circle.fill")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    // Optional: the day is already saved.
                    QuietLink("Not now") { show(.done, forward: true) }
                }
            }
        }
    }

    private func finishReview(_ review: (lessonID: String, question: CampusQuestion), right: Bool) {
        CampusReview.record(reviewed: [review.lessonID], wrong: right ? [] : [review.lessonID])
        show(.done, forward: true)
    }
}

// MARK: - Breathing

/// Breathing and visualization are followed without touching the phone: it doesn't lock while one runs.
@MainActor
private func keepScreenOn(_ on: Bool) {
    #if os(iOS) && !APP_EXTENSION
    UIApplication.shared.isIdleTimerDisabled = on
    #endif
}

/// A circle that grows as you breathe in and shrinks as you breathe out.
struct BreathingView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pattern: BreathingPattern = .calm
    @State private var minutes = 2
    @State private var startedAt: Date?
    @State private var finished = false
    @State private var lastPhase = -1

    private var total: Double { Double(minutes * 60) }

    var body: some View {
        VStack(spacing: 0) {
            SheetTopBar(leading: .close, onLeading: { dismiss() })
            content
                .padding(.horizontal, Layout.page)
                .padding(.top, Layout.titleTop)
                .padding(.bottom, Layout.actionBottom)
        }
        .appScreen()
        .onDisappear { keepScreenOn(false) }
        // A new breathing phase: a soft tap (see `Haptics`).
        .sensoryFeedback(Haptics.breath, trigger: lastPhase)
    }

    @ViewBuilder
    private var content: some View {
        VStack(spacing: Space.xl) {
            if let startedAt, !finished {
                // Reduce Motion: the circle stays still and only its fill tells the phase, redrawn a few times a second.
                TimelineView(.animation(minimumInterval: reduceMotion ? 0.25 : nil)) { context in
                    let elapsed = min(total, context.date.timeIntervalSince(startedAt))
                    let phase = pattern.phase(at: elapsed)
                    let hold = phase.label == "Hold"
                    let scale = hold ? (phase.expand ? 1 : 0.5) : (phase.expand ? 0.5 + 0.5 * phase.progress : 1 - 0.5 * phase.progress)
                    VStack(spacing: Space.xl) {
                        Spacer()
                        ZStack {
                            Circle()
                                .fill(AppTheme.fill)
                                .frame(width: 280, height: 280)
                            Circle()
                                .fill(AppTheme.solid)
                                .frame(width: 280, height: 280)
                                .scaleEffect(reduceMotion ? 0.75 : scale)
                                .opacity(reduceMotion ? 0.45 + 0.55 * (scale - 0.5) * 2 : 1)
                            Text(phase.label)
                                .font(.title.weight(.medium))
                                .foregroundStyle(AppTheme.ink)
                                .multilineTextAlignment(.center)
                                .padding(Space.xxxl)
                        }
                        .onChange(of: phase.index) { _, index in phaseChanged(index) }
                        Text(remainingText(total - elapsed))
                            .font(.title2.monospacedDigit().weight(.light))
                            .foregroundStyle(AppTheme.secondaryText)
                        Spacer()
                    }
                }
                .task {
                    try? await Task.sleep(nanoseconds: UInt64(total * 1_000_000_000))
                    guard !Task.isCancelled else { return }
                    MindsetStore.logRoutine(.breathing)
                    finished = true
                    keepScreenOn(false)
                }
                Button("Stop") {
                    if let started = self.startedAt, Date.now.timeIntervalSince(started) >= 60 { MindsetStore.logRoutine(.breathing) }
                    dismiss()
                }
                .buttonStyle(.secondary)
            } else if finished {
                Spacer()
                // V9: a thin glyph in ink, no green badge.
                Image(systemName: "checkmark.circle")
                    .font(.system(size: 64, weight: .thin))
                    .foregroundStyle(AppTheme.ink)
                    .accessibilityHidden(true)
                Text("Nice. Calm and ready.")
                    .font(.largeTitle)
                    .foregroundStyle(AppTheme.ink)
                Text("Use the same breathing whenever the nerves come back — before a free throw, a serve, a start.")
                    .font(.body)
                    .foregroundStyle(AppTheme.secondaryText)
                    .multilineTextAlignment(.center)
                Spacer()
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: Space.xl) {
                        ScreenTitle("Breathing", subtitle: "Sit or stand still, relax your shoulders, and follow the circle.")
                        VStack(spacing: Space.s) {
                            ForEach(BreathingPattern.allCases) { value in
                                Button { pattern = value } label: {
                                    OptionRow(title: value.title, subtitle: value.explanation, systemImage: value == .calm ? "wind" : "square", isSelected: pattern == value)
                                }
                                .buttonStyle(.pressable)
                            }
                        }
                        VStack(alignment: .leading, spacing: Space.s) {
                            QuestionSubtitle("How long?")
                            HStack(spacing: Space.s) {
                                ForEach([1, 2, 3], id: \.self) { value in
                                    Button { minutes = value } label: {
                                        Text(tr("\(value) min"))
                                            .font(.headline)
                                            .foregroundStyle(AppTheme.choiceInk(minutes == value))
                                            .frame(maxWidth: .infinity, minHeight: 56)
                                            .choicePlate(minutes == value, in: Capsule())
                                    }
                                    .buttonStyle(.pressable)
                                    .accessibilityAddTraits(minutes == value ? .isSelected : [])
                                }
                            }
                        }
                    }
                }
                .scrollIndicators(.hidden)
                Button {
                    startedAt = .now
                    keepScreenOn(true)
                } label: { Label("Start", systemImage: "play.fill") }
                    .buttonStyle(.primary)
            }
        }
    }

    private func remainingText(_ seconds: Double) -> String {
        let s = max(0, Int(seconds.rounded(.up)))
        return String(format: "%d:%02d", s / 60, s % 60)
    }

    private func phaseChanged(_ index: Int) {
        guard index != lastPhase else { return }
        lastPhase = index
    }
}

// MARK: - Visualization

/// The game-day visualization: seven short steps, each on its own timer.
struct VisualizationView: View {
    let sportName: String

    @Environment(\.dismiss) private var dismiss
    @State private var cueWord = MindsetStore.cueWord
    @State private var step: Int?
    @State private var stepStartedAt = Date.now

    private var steps: [VisualizationStep] { GameDayVisualization.steps(sportName: sportName, cueWord: cueWord) }

    var body: some View {
        VStack(spacing: 0) {
            SheetTopBar(leading: .close, progress: step.map { Double($0 + 1) / Double(steps.count) }, onLeading: { dismiss() })
            content
                .padding(.horizontal, Layout.page)
                .padding(.top, Layout.titleTop)
                .padding(.bottom, Layout.actionBottom)
        }
        .appScreen()
        .onDisappear { keepScreenOn(false) }
    }

    @ViewBuilder
    private var content: some View {
        VStack(spacing: Space.xl) {
            if let step, step < steps.count {
                let current = steps[step]
                Spacer()
                VStack(alignment: .leading, spacing: Space.m) {
                    Text(tr("Step \(step + 1) of \(steps.count)"))
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(AppTheme.secondaryText)
                    Text(current.title)
                        .font(.largeTitle)
                        .foregroundStyle(AppTheme.ink)
                    Text(current.text)
                        .font(.title3)
                        .foregroundStyle(AppTheme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    TimelineView(.periodic(from: stepStartedAt, by: 1)) { context in
                        let left = max(0, current.seconds - Int(context.date.timeIntervalSince(stepStartedAt)))
                        Text(left > 0 ? "\(left) s" : "…")
                            .font(.title2.monospacedDigit().weight(.light))
                            .foregroundStyle(AppTheme.secondaryText)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .task(id: step) {
                    stepStartedAt = .now
                    try? await Task.sleep(nanoseconds: UInt64(current.seconds) * 1_000_000_000)
                    guard !Task.isCancelled else { return }
                    advance()
                }
                Spacer()
                ButtonRow {
                    if step > 0 {
                        Button(BackWord.button) { self.step = step - 1 }
                            .buttonStyle(.secondary)
                    }
                    Button(step == steps.count - 1 ? "Finish" : "Next") { advance() }
                        .buttonStyle(.primary)
                }
            } else if step != nil {
                Spacer()
                Image(systemName: "checkmark.circle")
                    .font(.system(size: 64, weight: .thin))
                    .foregroundStyle(AppTheme.ink)
                    .accessibilityHidden(true)
                Text("You've played it once already.")
                    .font(.largeTitle)
                    .foregroundStyle(AppTheme.ink)
                    .multilineTextAlignment(.center)
                Text(tr("Remember your word: \"\(cueWord)\". Say it after any mistake, then go to the next play."))
                    .font(.body)
                    .foregroundStyle(AppTheme.secondaryText)
                    .multilineTextAlignment(.center)
                Spacer()
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: Space.xl) {
                        ScreenTitle("Game-day visualization", subtitle: "About 5 minutes, somewhere quiet. Picture the game going well, and bouncing back from a mistake.")
                        VStack(alignment: .leading, spacing: Space.s) {
                            QuestionSubtitle("Your reset word")
                            Text("One word you say in your head after a mistake, to let it go and play the next play.")
                                .font(.subheadline)
                                .foregroundStyle(AppTheme.secondaryText)
                            TextField("Next", text: $cueWord)
                                .font(.title3)
                                .fieldSurface()
                            WrapLayout(spacing: Space.xs) {
                                ForEach(["Next", "Reset", "Attack", "Smooth", "Breathe"], id: \.self) { word in
                                    Button(word) { cueWord = word }
                                        .font(.subheadline.weight(.medium))
                                        .foregroundStyle(AppTheme.choiceInk(cueWord == word))
                                        .padding(.horizontal, Space.m)
                                        .frame(minHeight: 44)
                                        .choicePlate(cueWord == word, in: Capsule())
                                        .buttonStyle(.pressable)
                                        .accessibilityAddTraits(cueWord == word ? .isSelected : [])
                                }
                            }
                        }
                    }
                }
                Button {
                    let word = cueWord.trimmingCharacters(in: .whitespacesAndNewlines)
                    cueWord = word.isEmpty ? "Next" : word
                    MindsetStore.cueWord = cueWord
                    step = 0
                    keepScreenOn(true)
                } label: {
                    Label("Start", systemImage: "play.fill")
                }
                .buttonStyle(.primary)
            }
        }
    }

    private func advance() {
        guard let step else { return }
        if step + 1 >= steps.count {
            MindsetStore.logRoutine(.visualization)
            keepScreenOn(false)
        }
        self.step = step + 1
    }
}
