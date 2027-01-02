import SwiftData
import SwiftUI

/// "Tell ATHLE": tap what happened, or write it in your own words. The words are read on the phone (`TellParser`, and
/// Apple's on-device model where there is one), one missing thing is asked, and one page shows what changes. Nothing
/// changes until the athlete saves it. What is shown and said is decided in `TellPage`; the questions are `TellQuestionView`.
struct TellView: View {
    let athlete: Athlete
    /// For "Today: …": today's decision before and after the change.
    var catalogue: Catalogue = Catalogue()
    var plannedGymDay = false
    var onChanged: () -> Void = {}

    private enum Page: Equatable { case write, ask(TellQuestion), confirm, done }

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var page: Page = .write
    @State private var text = ""
    /// What the message (or a tile's answer) says so far, the questions still to ask, and what the answers brought.
    @State private var result = TellParser.Result(proposals: [])
    @State private var questions: [TellQuestion] = []
    /// The confirm page: its rows, the ones taken out, and why something isn't one.
    @State private var rows: [TellParser.Proposal] = []
    @State private var off: Set<TellParser.Proposal> = []
    @State private var reasons: [String] = []
    /// A sent message with nothing to confirm: the answer stands under the field.
    @State private var answered = false
    /// Whether the day was checked in when the check-in opened from here.
    @State private var wasCheckedIn: Bool?
    /// The game whose result page is open from here; kept, because once it is saved there is nothing left to rate.
    @State private var ratingGame: Competition?
    /// What was saved about it when its page opened: closed without a change, Tell stays as it was.
    @State private var resultBefore: CompetitionResult?
    /// The safety signs in what is being typed; everything else waits for the arrow.
    @State private var typed = TellParser.Result(proposals: [])
    @State private var reading = false
    /// Told workouts that are the one the watch saved (session id), or a new one ("").
    @State private var joins: [TellParser.Proposal: String] = [:]
    @State private var lines: [Line] = []
    /// Today's plan before → after, when the change moved it (nil: unchanged or unknown).
    @State private var adjusted: (before: String, now: String, why: String?)?
    @State private var showingWhy = false
    @State private var undo: TellUndo?
    /// Remind the evening before and each morning of days away (on by default: the athlete asked).
    @State private var remind = true
    /// What the message says about a day, shown as "what would change" before it is kept.
    @State private var trying: Trying?
    @State private var keptDay = false
    /// Apple's on-device model read more or something else than the rules did: then what it read is always confirmed first.
    @State private var readByModel = false
    private struct Trying: Identifiable {
        let id = UUID()
        let changes: [DayChange]
        var replacing: DayChanges.Record?
        /// Days away were said: reminders are asked for.
        var away = false
    }
    /// What ATHLE is using from earlier.
    @State private var remembered: [AthleteContextEvent] = []
    @State private var showingPrivacy = false
    @State private var savingPainFirst = false
    @State private var sheet: Sheet?
    @State private var breathing = false
    /// Lasting changes of this message that were saved on their own page.
    @State private var settled: Set<TellParser.Lasting> = []
    @FocusState private var writing: Bool
    /// Messages written so far: after three the field comes first.
    @AppStorage("tell.messages") private var messages = 0

    private enum Sheet: String, Identifiable { case games, workouts, support, whenToStop, checkIn, equipment, gymDays, sport, schedule, gameResult; var id: String { rawValue } }
    /// A saved line and where it went.
    private struct Line: Identifiable { let id = UUID(); let text: String; var opens: Sheet? }

    private var family: SportFamily { AcademyContent.family(forSport: athlete.activeSport?.sportSlug) }
    private var sportWords: SportLanguage { SportLanguage.of(athlete.activeSport?.sportSlug, format: athlete.activeSport?.formatSlug) }
    private var words: TellPage.Words {
        TellPage.Words(event: family.event) { Struggle(rawValue: $0)?.title ?? $0 }
    }
    private var chosen: [TellParser.Proposal] { rows.filter { !off.contains($0) } }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.xl) {
                    pageContent
                }
                .padding(.horizontal, Layout.page)
                .padding(.top, Layout.titleTop)
                .padding(.bottom, Space.xl)
            }
            .scrollIndicators(.hidden)
            // What was understood stands under the field: a scroll puts the keyboard away.
            .scrollDismissesKeyboard(.immediately)
            .background(AppBackground(.subtle).ignoresSafeArea())
            .safeAreaInset(edge: .bottom) { if page == .confirm { saveBar } }
            .navigationTitle("Tell ATHLE")
            .navigationBarTitleDisplayModeInline()
            .sheetBar("Tell ATHLE", onClose: close)
            .onAppear(perform: appear)
            // Said to Siri while this page is open: the words arrive here, not next time.
            .onReceive(NotificationCenter.default.publisher(for: IntentRoute.didChange)) { _ in takeSaid() }
            .onChange(of: scenePhase) { _, phase in if phase == .active { takeSaid() } }
            .onChange(of: text) { answered = false; TellPage.keepDraft(text) }
            .task(id: text) { await watchForSafety() }
            .sheet(item: $sheet, onDismiss: {
                if undo?.isOutdated == true { undo = nil }
                // The check-in they came for is saved: back to the day, not to a sentence that is already answered.
                if wasCheckedIn == false, page == .write, world.checkedIn { TellPage.keepDraft(""); dismiss() }
                wasCheckedIn = nil
                // The result they came for is saved: nothing is left to do here either.
                if let game = ratingGame {
                    ratingGame = nil
                    if CompetitionStore.results()[game.id] != resultBefore {
                        onChanged()
                        if page == .write, !hasMore, lasting.isEmpty { TellPage.keepDraft(""); dismiss() }
                    }
                }
                // Everything that was said is saved on its page: nothing is left to do here.
                if !settled.isEmpty, page == .write, lasting.allSatisfy({ settled.contains($0) }), !hasMore { TellPage.keepDraft(""); dismiss() }
            }) { opened($0) }
            .fullScreenCover(isPresented: $breathing) { BreathingView() }
            // Pain and a head knock are never lost by closing (a swipe only bounces while one is unsaved).
            .interactiveDismissDisabled(unsavedSafety)
            .confirmationDialog(AppLanguage.t(unsavedHead ? "Pause your training first?" : "Save the pain first?"), isPresented: $savingPainFirst, titleVisibility: .visible) {
                Button("Save") { savePainThenClose() }
                Button("Don't save", role: .destructive) { TellPage.keepDraft(""); dismiss() }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text(unsavedHead ? "No training until a doctor clears you. Tell a parent or coach today." : "Your workout will leave it alone.")
            }
            .sheet(item: $trying, onDismiss: {
                guard keptDay else { return }
                keptDay = false
                text = ""
                TellPage.keepDraft("")
                rows = []
                result = TellParser.Result(proposals: [])
                reasons = []
                answered = false
                // Back to the field: the kept change stands there, with the way back.
                page = .write
                remembered = AthleteContextStore.remembered()
            }) { asked in
                DayChangeView(athlete: athlete, starting: asked.changes, replacing: asked.replacing) {
                    #if canImport(UserNotifications)
                    // What was kept, not what was said: a day can be changed or taken out on the page.
                    let away = DayChanges.last?.changes.filter { $0.what == .noGym }.map { (day: $0.day, kind: "noGym") } ?? []
                    if remind, asked.away, !away.isEmpty { Task { await AwayReminders.schedule(days: away) } }
                    #endif
                    keptDay = true
                    onChanged()
                }
            }
        }
    }

    @ViewBuilder private var pageContent: some View {
        switch page {
        case .write: writePage
        case .ask(let question):
            safety(result)
            VStack(alignment: .leading, spacing: Space.xxs) {
                ownWords
                TellQuestionView(question: question, words: words, plannedWorkout: plannedWorkout, onAnswer: take) { next(skipping: true) }
                    .id(question)
            }
        case .confirm: confirmPage
        case .done: donePage
        }
    }

    /// Their own words over what ATHLE made of them: why it is asked, and read wrong, a tap changes them.
    @ViewBuilder private var ownWords: some View {
        let said = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if !said.isEmpty {
            if canChangeWords {
                Button {
                    page = .write
                    // The field has to stand before it can take the keyboard.
                    Task { @MainActor in
                        try? await Task.sleep(for: .milliseconds(150))
                        if page == .write { writing = true }
                    }
                } label: {
                    HStack(alignment: .firstTextBaseline, spacing: Space.xs) {
                        quote(said)
                        Image(systemName: "pencil")
                            .font(.footnote)
                            .foregroundStyle(AppTheme.secondaryText)
                            .accessibilityHidden(true)
                    }
                    .frame(minHeight: Layout.barButton, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.pressable)
                .accessibilityLabel(tr("Change what I wrote: \(said)"))
                .accessibilityIdentifier("tell-said")
            } else {
                quote(said)
                    .padding(.bottom, Space.xxs)
                    .accessibilityIdentifier("tell-said")
            }
        }
    }

    private func quote(_ said: String) -> some View {
        Text(verbatim: "“\(said)”")
            .font(.footnote)
            .foregroundStyle(AppTheme.secondaryText)
            .multilineTextAlignment(.leading)
            .lineLimit(3)
    }

    /// Pain that was tapped and doesn't stand in the words would be gone with this page.
    private var canChangeWords: Bool {
        !tappedPain || TellPage.mustNotBeLost(typed.proposals) || typed.asks.contains { if case .painPlace = $0 { true } else { false } }
    }

    @ViewBuilder private func opened(_ place: Sheet) -> some View {
        switch place {
        case .games: CompetitionHubView(athlete: athlete, onChanged: onChanged)
        case .gameResult:
            if let game = ratingGame ?? gameToRate {
                CompetitionResultForm(competition: game, existing: CompetitionStore.results()[game.id], family: family, athlete: athlete)
            }
        case .workouts: SessionHistoryView()
        case .support: SupportSheet()
        case .checkIn: CheckInSheet(athlete: athlete)
        // Their own pages, with what was said already picked. Saved there or not at all.
        case .equipment:
            if case .equipment(let gym, let adds)? = lasting.first(where: { ownPage($0) == .equipment }) {
                EquipmentEditorSheet(athlete: athlete, onSaved: { settle(.equipment) }, fullGym: gym, adds: adds)
            }
        case .gymDays:
            if case .gymDays(let count, let weekdays)? = lasting.first(where: { ownPage($0) == .gymDays }) {
                PlanSettingsSheet(onChanged: { settle(.gymDays) }, count: count, pickedDays: weekdays)
            }
        case .sport: SportsManagerSheet(athlete: athlete, onChanged: { settle(.sport) })
        case .schedule: ScheduleSheet(athlete: athlete, onChanged: { settle(.schedule) })
        case .whenToStop: NavigationStack { SafetyTopicView(topic: .whenToStop).sheetBar(onClose: { sheet = nil }) }
        }
    }

    // MARK: Opening and closing

    private func appear() {
        remembered = AthleteContextStore.remembered()
        guard text.isEmpty else { return }
        takeSaid()
        if text.isEmpty, page == .write, let draft = TellPage.draft() { text = draft }
        // Words from Siri or search are already being read: the keyboard would come up over the answer.
        if messages >= 3, page == .write, !reading { writing = true }
    }

    /// The words from Siri or search: into the field, on a new line when there is text already. A bare beginning
    /// ("I did a workout: ") opens its question instead.
    private func takeSaid() {
        // Pain tapped (not written) and not saved yet: the new words wait, or it would be gone.
        if text.isEmpty, tappedPain { return }
        guard let said = IntentRoute.takeTellText() else { return }
        switch TellPage.starter(said) {
        case .workout?: ask(.workout(day: Calendar.current.startOfDay(for: .now), level: nil, minutes: nil))
        case .extraPractice?: ask(.extraPractice)
        case nil:
            // On the confirm page or a question the open message comes back first, so nothing of it is lost.
            if page != .write { page = .write }
            // Nothing written yet: the words are already here, so they are read at once. Nothing is saved by that.
            if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { text = said; send(opening: true) } else { text += "\n" + said }
        }
    }

    private var unsavedChanges: [TellParser.Proposal] {
        switch page {
        case .confirm: chosen
        case .ask: result.proposals
        case .write: text.isEmpty ? [] : typed.proposals
        case .done: []
        }
    }
    private var tappedPain: Bool {
        if case .ask(.pain) = page { return true }
        return page != .write && TellPage.mustNotBeLost(unsavedChanges)
    }
    private var unsavedHead: Bool { unsavedChanges.contains(.headKnock) }
    private var unsavedSafety: Bool {
        if TellPage.mustNotBeLost(unsavedChanges) { return true }
        guard !text.isEmpty else { return false }
        switch page {
        case .write: return typed.asks.contains { if case .painPlace = $0 { true } else { false } }
        // "It hurts" was written and the place isn't said yet.
        case .ask(let question): return (questions + [question]).contains { if case .pain = $0 { true } else { false } }
        case .confirm, .done: return false
        }
    }

    private func close() {
        writing = false
        // Closed right after the last letter: read now, not after the short wait while typing.
        if page == .write, !text.isEmpty { typed = TellParser.parse(text) }
        if unsavedSafety { savingPainFirst = true } else { dismiss() }
    }

    /// Only the pain or the pause is saved. When the text said more, it stays as today's draft. Pain without a place is asked first.
    private func savePainThenClose() {
        let safe = TellPage.changes(TellParser.Result(proposals: unsavedChanges), world: world, words: words).rows.filter { TellPage.mustNotBeLost([$0]) }
        guard !safe.isEmpty else {
            // The question where it hurts is already open: it stays, with what was tapped.
            if case .ask(.pain) = page { return }
            if case .ask = page {} else { result = TellParser.Result(proposals: []) }
            ask(.pain(level: nil))
            return
        }
        apply(safe)
        if questions.isEmpty, !unsavedChanges.contains(where: { !TellPage.mustNotBeLost([$0]) }) { TellPage.keepDraft("") }
        dismiss()
    }

    /// While typing only the signs that never wait are read; the plan waits for the arrow.
    private func watchForSafety() async {
        let words = text
        guard !words.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { typed = TellParser.Result(proposals: []); return }
        try? await Task.sleep(for: .milliseconds(350))
        guard !Task.isCancelled else { return }
        let read = await Task.detached(priority: .userInitiated) { TellParser.parse(words) }.value
        guard !Task.isCancelled else { return }
        typed = read
    }

    // MARK: Reading

    /// The arrow: read once, ask what is missing, then one page to confirm (one plain thing goes straight to the day). Apple's on-device model helps where it is there
    /// (never in an emergency or when somebody needs to talk) and has a few seconds; the rules' reading always stands.
    /// `opening`: this page is only just coming up, and the next one can't open over it before it stands.
    private func send(opening: Bool = false) {
        let said = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !said.isEmpty, !reading else { return }
        writing = false
        reading = true
        Task {
            let rules = await Task.detached(priority: .userInitiated) { TellParser.parse(said) }.value
            var read = rules
            if TellModelReader.isAvailable, said.count > 8, !rules.support, !rules.emergency, rules.plan == nil, !TellPage.isOnlyLasting(rules) {
                read = await Self.modelReading(said) ?? rules
            }
            if opening { try? await Task.sleep(for: .milliseconds(700)) }
            reading = false
            // The words changed while reading: they get their own turn.
            guard page == .write, text.trimmingCharacters(in: .whitespacesAndNewlines) == said else { return }
            messages += 1
            // A question is answered here: it doesn't wait in the field next time.
            if read.plan != nil { TellPage.keepDraft("") }
            result = read
            readByModel = read != rules
            off = []
            settled = []
            questions = missing(in: read)
            if questions.isEmpty, openDay() { result = TellParser.Result(proposals: []) } else { next() }
        }
    }

    /// What today's workout would have trained, from its own exercises. nil once it is done, or on a day without one.
    private func plannedWorkout() -> TellPage.PlannedWorkout? {
        guard let today = PlanStore.shared.day(on: .now), today.items.contains(where: { $0.kind == .workout && $0.state == .planned }),
              let session = TodayEngine.todaysPick(athlete: athlete, week: PlanStore.shared.thisWeek, catalogue: catalogue)?.session else { return nil }
        let strength: Set<SessionBlock> = [.power, .primaryStrength, .secondaryStrength, .accessory]
        let regions = session.items.filter { $0.block.map { block in strength.contains(block) } ?? false }
            .compactMap { catalogue.itemsBySlug[$0.itemSlug] }
            .reduce(into: Set<GymRegion>()) { $0.formUnion(WorkoutCheckSheet.regions(of: $1)) }
        return TellPage.PlannedWorkout(regions: regions, cardio: session.items.contains { $0.block == .conditioning }, minutes: session.knownMinutes)
    }

    /// What is left to ask. Whether to do less is only asked where that day has a workout or a practice still to come.
    private func missing(in read: TellParser.Result) -> [TellQuestion] {
        guard !read.support else { return [] }
        let known = world
        var out: [TellQuestion] = []
        for ask in read.asks {
            if case .lessToday(let day) = ask {
                let choices = TellPage.lessChoices(on: day, planned: PlanStore.shared.day(on: day)?.minutes, world: known)
                if !choices.isEmpty { out.append(.less(day: day, choices: choices)) }
            } else {
                out.append(TellQuestion(ask))
            }
        }
        return out + read.needs.map { TellQuestion($0) }
    }

    private static func modelReading(_ said: String) async -> TellParser.Result? {
        await TimeLimit.run(.seconds(8)) { await TellModelReader.read(said) }
    }

    private func ask(_ question: TellQuestion) {
        writing = false
        questions = []
        page = .ask(question)
    }

    /// A tile: its question alone.
    private func start(_ tile: TellPage.Tile) {
        let today = Calendar.current.startOfDay(for: .now)
        if tile == .result { sheet = .games; return }
        result = TellParser.Result(proposals: [])
        readByModel = false
        off = []
        switch tile {
        case .workout: ask(.workout(day: today, level: nil, minutes: nil))
        case .practice: ask(.practice(day: today))
        case .tired: ask(.tired(day: today))
        case .game: ask(.game(kind: family.event == "game" ? .game : family.event == "match" ? .game : family.event == "tournament" ? .tournament : .meet, note: nil, hour: nil, minute: nil))
        case .pain: ask(.pain(level: nil))
        case .cannotTrain: ask(.cannotTrain)
        case .sick: ask(.sick)
        case .noGym: ask(.noGym)
        case .exams: ask(.exams)
        case .result: break
        }
    }

    private func take(_ answer: TellAnswer) {
        let before = result
        result.proposals += answer.proposals
        result.moves += answer.moves
        if answer.emergency { result.emergency = true; result.safety = TellSafety.emergency }
        if answer.proposals.contains(.headKnock), result.safety == nil { result.safety = TellSafety.head }
        // Closing the day's page leads back to the question, with nothing answered yet.
        if questions.isEmpty, openDay() { result = before } else { next() }
    }

    /// One plain thing about one day: straight to the day as it would be. This page stays as it is behind it.
    private func openDay() -> Bool {
        let changes = TellPage.changes(result, world: world, words: words)
        guard !readByModel, TellPage.needsNoConfirming(changes, reading: result), let day = dayChanges(changes.rows) else { return false }
        look(day)
        return true
    }

    /// The next question, the confirm page, or back to the field with an answer.
    private func next(skipping: Bool = false) {
        if !questions.isEmpty {
            page = .ask(questions.removeFirst())
            return
        }
        if night.said { ToldSleep.say(night.hours) }
        let changes = TellPage.changes(result, world: world, words: words)
        rows = changes.rows
        reasons = changes.reasons
        joins = [:]
        for row in rows { if let saved = watchWorkouts(for: row), let same = saved.same { joins[row] = same } }
        if rows.isEmpty {
            // A skipped tile is no "didn't get that".
            answered = !(skipping && text.isEmpty)
            page = .write
        } else {
            page = .confirm
        }
    }

    /// What the app already holds.
    private var world: TellPage.World {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        let ahead = (0..<60).compactMap { calendar.date(byAdding: .day, value: $0, to: today) }
        var world = TellPage.World(games: athlete.competitions.map { TellParser.Known(date: $0.date, kind: $0.kind == .tournament ? .tournament : $0.kind == .meet ? .meet : .game, note: $0.notes) },
                              busy: Set(ahead.filter { BusyDays.contains($0) }), saidGame: Set(ahead.prefix(2).filter { DayChoiceStore.saysGame(on: $0) == true }),
                              practiceWeekdays: PracticeSchedule.weekdays, sick: DayStatusStore.status() == .sick, paused: DayStatusStore.status() == .concussion,
                              openPain: PainStore.report() != nil)
        world.liftWeekdays = PracticeSchedule.liftWeekdays
        world.noWorkout = Set(ahead.filter { day in
            PlanStore.shared.day(on: day).map { !$0.items.contains { $0.kind == .workout && $0.state == .planned } } ?? false
        })
        var now = DayFacts(minute: calendar.component(.hour, from: .now) * 60 + calendar.component(.minute, from: .now))
        now.practice = DayFactsBuilder.practice(athlete)
        let practiceOver = now.practice == nil || HomeList.practiceIsOver(now)
        world.practiceAhead = Set(ahead.filter { day in
            guard let items = PlanStore.shared.day(on: day)?.items, !items.contains(where: { $0.kind == .off }) else { return false }
            return items.contains { $0.kind == .practice && $0.state == .planned } && !(day == today && practiceOver)
        })
        for back in 1...7 {
            guard let day = calendar.date(byAdding: .day, value: -back, to: today) else { continue }
            let key = DayKey.of(day, calendar: calendar)
            if PracticeLogStore.log(on: key) != nil { world.practiceLogged.insert(day) }
            else if PracticeSchedule.hasPractice(on: day, calendar: calendar), !EveningPractice.skipped(on: key) { world.practiceBehind.insert(day) }
        }
        let results = CompetitionStore.results()
        world.gameRated = Set(athlete.competitions.filter { results[$0.id] != nil }.map { calendar.startOfDay(for: $0.date) })
        world.checkedIn = AthleteStats.todaysCheckIn(athlete) != nil
        world.away = DayStatusStore.status().isAway
        world.examWeek = Set(ahead.filter { ScheduleStore.isManualExamWeek($0) })
        world.calendarExams = Set(ahead.filter { ScheduleStore.hasCalendarExams($0) })
        return world
    }

    /// The night said in the message: the hours, if any were.
    private var night: (hours: Double?, said: Bool) {
        for case .slept(let hours) in result.notes { return (hours, true) }
        return (nil, false)
    }

    /// How they said they feel, if they did. Never saved.
    private var feeling: TellParser.Feeling? {
        for case .feeling(let said) in result.notes { return said }
        return nil
    }

    /// What is already in the app for such a moment: the breathing exercise, one short lesson, somebody to talk to. All of it only offered.
    private func calm(_ feeling: TellParser.Feeling) -> some View {
        VStack(alignment: .leading, spacing: Space.s) {
            if feeling == .nervous || feeling == .stressed {
                // The one thing to do now; with a change to keep on the page that one stays the main button.
                Button { writing = false; breathing = true } label: { Label("Breathe for two minutes", systemImage: "wind") }
                    .buttonStyle(.secondary)
                    .accessibilityIdentifier("tell-breathe")
            }
            if let lesson = TellPage.lesson(for: feeling).flatMap({ LessonPicker.lesson($0)?.lesson }) { lessonRow(lesson) }
            Button { writing = false; sheet = .support } label: { Text("Need to talk to someone?") }
                .buttonStyle(.quiet)
                .accessibilityIdentifier("tell-talk")
        }
    }

    /// "I had a game on Saturday": that one, to save how it went, or to change it once it is saved.
    private var gameToRate: Competition? {
        guard let day = TellPage.stillToRate(result, world: world) ?? TellPage.alreadyRated(result, world: world) else { return nil }
        return athlete.competitions.first { Calendar.current.isDate($0.date, inSameDayAs: day) }
    }

    private var resultButton: some View {
        Button {
            writing = false
            resultBefore = gameToRate.flatMap { CompetitionStore.results()[$0.id] }
            ratingGame = gameToRate
            sheet = .gameResult
        } label: { Text(tr("\(family.tokens["Event"] ?? "Game") result")) }
            .buttonStyle(.secondary)
            .accessibilityIdentifier("tell-result")
    }

    // MARK: For good

    private var lasting: [TellParser.Lasting] {
        result.notes.compactMap { if case .lasting(let said) = $0 { said } else { nil } }
    }

    /// Something else in the message still wants an answer on this page.
    private var hasMore: Bool { !unused.isEmpty || !result.conflicts.isEmpty || !result.questions.isEmpty || night.said || feeling != nil || result.support || result.safety != nil }

    private func ownPage(_ said: TellParser.Lasting) -> Sheet? {
        switch said {
        case .equipment: .equipment
        case .gymDays: .gymDays
        case .sport: .sport
        case .teamLift: .schedule
        case .exercises: nil
        }
    }

    private func settle(_ saved: Sheet) {
        settled.formUnion(lasting.filter { ownPage($0) == saved })
        onChanged()
    }

    /// The page where it is set, one tap away. `leads`: nothing else on this page wants to be the main button.
    private func ownPages(leads: Bool) -> some View {
        VStack(alignment: .leading, spacing: Space.s) {
            ForEach(lasting, id: \.self) { said in
                if settled.contains(said) {
                    ListRow(systemImage: "checkmark", color: AppTheme.secondaryText, title: title(said)) { EmptyView() }
                } else if leads, said == lasting.first(where: { !settled.contains($0) }) {
                    if opens(said) { Button { openPage(said) } label: { HeroCTALabel(title(said)) }.buttonStyle(.primary).accessibilityIdentifier("tell-lasting") }
                } else if opens(said) {
                    Button { openPage(said) } label: { Text(title(said)) }.buttonStyle(.secondary).accessibilityIdentifier("tell-lasting")
                }
            }
        }
    }

    /// An exercise is swapped in the workout: without one today there is nothing to open.
    private func opens(_ said: TellParser.Lasting) -> Bool {
        said != .exercises || !world.noWorkout.contains(Calendar.current.startOfDay(for: .now))
    }

    private func title(_ said: TellParser.Lasting) -> String {
        switch said {
        case .equipment: "Equipment"
        case .gymDays: "Gym days"
        case .sport: "Sports"
        case .teamLift: "Practice days"
        case .exercises: "Open today's workout"
        }
    }

    private func openPage(_ said: TellParser.Lasting) {
        writing = false
        if let page = ownPage(said) { sheet = page; return }
        TellPage.keepDraft("")
        dismiss()
        // Once this page is gone, or the tab would change under it.
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(600))
            NotificationCenter.default.post(name: IntentRoute.didChange, object: IntentRoute.workout.rawValue)
        }
    }

    // MARK: Write

    private var writePage: some View {
        let shown = answered ? result : typed
        return VStack(alignment: .leading, spacing: Space.l) {
            QuestionTitle("What's up?")
            // Kept from here a moment ago: what it was, and the way back.
            if text.isEmpty { DayChangedLine(athlete: athlete) }
            if text.isEmpty == false || answered { safety(shown) }
            HStack(alignment: .bottom, spacing: Space.xs) {
                TextField(tr("\(family.tokens["Event"] ?? "Game") on Saturday at 4"), text: $text, axis: .vertical)
                    .accessibilityLabel("What's up?")
                    .lineLimit(1...5)
                    .font(.title3)
                    .foregroundStyle(AppTheme.ink)
                    .focused($writing)
                    .padding(.vertical, Space.xs)
                Button { send() } label: {
                    ZStack {
                        Circle().fill(text.isEmpty ? AppTheme.ink.opacity(0.12) : AppTheme.accent)
                        if reading {
                            ProgressView().controlSize(.small).tint(AppTheme.onAccent)
                        } else {
                            Image(systemName: "arrow.up").font(.body.weight(.semibold)).foregroundStyle(text.isEmpty ? AppTheme.mutedText : AppTheme.onAccent)
                        }
                    }
                    .frame(width: Layout.barButton, height: Layout.barButton)
                    .contentShape(Circle())
                }
                .buttonStyle(.pressable)
                .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || reading)
                .accessibilityLabel(reading ? "Reading…" : "Send")
            }
            .fieldSurface(cornerRadius: Radius.control)
            privacy
            if answered { reply }
            if messages >= 3 {
                // Written often: the field first, the tiles in one row.
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: Space.xs) { ForEach(tiles.first + tiles.more) { tile in pill(title(tile)) { start(tile) } } }
                }
            } else {
                Text("Or tap one")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(AppTheme.secondaryText)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 140), spacing: Space.s)], spacing: Space.s) {
                    ForEach(tiles.first) { tile in
                        Button { start(tile) } label: {
                            Text(title(tile))
                                .font(.headline)
                                .foregroundStyle(AppTheme.ink)
                                .multilineTextAlignment(.leading)
                                .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
                                .padding(.horizontal, Layout.tile)
                                .glassSurface(cornerRadius: Radius.tile)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.pressable)
                    }
                }
                FlowLayout(spacing: Space.xs) { ForEach(tiles.more) { tile in pill(title(tile)) { start(tile) } } }
            }
            if !remembered.isEmpty { rememberedList }
        }
    }

    private var tiles: (first: [TellPage.Tile], more: [TellPage.Tile]) {
        let calendar = Calendar.current
        let results = CompetitionStore.results()
        // Over about two hours after its start; without a time from six in the evening.
        let toRate = athlete.competitions.contains { game in
            guard calendar.isDateInToday(game.date), results[game.id] == nil else { return false }
            let timed = calendar.component(.hour, from: game.date) != 0
            return timed ? game.date.addingTimeInterval(2 * 3600) < .now : calendar.component(.hour, from: .now) >= 18
        }
        let all = TellPage.tiles(gameToRate: toRate, practiceToday: PracticeSchedule.hasPractice(on: .now))
        guard asksMeaning else { return all }
        let asked = meanings.compactMap(\.tile)
        return (all.first.filter { !asked.contains($0) }, all.more.filter { !asked.contains($0) })
    }

    private func title(_ tile: TellPage.Tile) -> String {
        switch tile {
        case .workout: "I did a workout"
        case .practice: "Practice today"
        case .tired: "I'm tired"
        case .game: tr("I have a \(family.event)")
        case .pain: "Something hurts"
        case .cannotTrain: "I can't train"
        case .sick: "I'm sick"
        case .noGym: "No gym"
        case .exams: "Exams"
        case .result: tr("\(family.tokens["Event"] ?? "Game") result")
        }
    }

    private func pill(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(AppTheme.ink)
                .padding(.horizontal, Space.m)
                .frame(minHeight: Layout.barButton)
                .glassCapsule()
                .contentShape(Capsule())
        }
        .buttonStyle(.pressable)
    }

    private var privacy: some View {
        VStack(alignment: .leading, spacing: Space.xxs) {
            Button { withAnimation { showingPrivacy.toggle() } } label: {
                HStack(spacing: Space.xs) {
                    Text("Your words stay on this phone.")
                    Image(systemName: "info.circle").accessibilityHidden(true)
                }
                .font(.footnote)
                .foregroundStyle(AppTheme.quietText)
                .frame(minHeight: Layout.barButton, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.pressable)
            if showingPrivacy {
                Text("If you share health with your team, they see pain you report and when your training is paused. Never your words.")
                    .font(.footnote)
                    .foregroundStyle(AppTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    /// The signs that never wait: above everything, in full.
    @ViewBuilder private func safety(_ read: TellParser.Result) -> some View {
        if read.support {
            VStack(alignment: .leading, spacing: Space.s) {
                Text("Need to talk to someone?")
                    .font(.headline)
                    .foregroundStyle(AppTheme.ink)
                Text("You don't have to sort it out alone. Talking helps — to a parent, a coach, a teacher, or someone at a helpline.")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                Button { writing = false; sheet = .support } label: { HeroCTALabel("Free, confidential help") }
                    .buttonStyle(.primary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .cardStyle()
        }
        if let line = read.safety {
            VStack(alignment: .leading, spacing: Space.s) {
                Label(line, systemImage: "exclamationmark.triangle.fill")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(AppTheme.danger)
                    .fixedSize(horizontal: false, vertical: true)
                if read.emergency {
                    let number = SupportResources.resource(region: Locale.current.region?.identifier).emergency
                    if number.allSatisfy(\.isNumber), let url = URL(string: "tel:\(number)") {
                        Button { openURL(url) } label: { HeroCTALabel(tr("Call \(number)")) }
                            .buttonStyle(.primary)
                    }
                    Button("When to stop training") { writing = false; sheet = .whenToStop }
                        .buttonStyle(.secondary)
                }
            }
        }
    }

    /// The answer to a message with nothing to confirm: why nothing changes, a lesson for a question, or three to try.
    @ViewBuilder private var reply: some View {
        if let asked = result.plan {
            planAnswer(asked)
        } else {
            plainReply
        }
    }

    /// A question about the athlete's own plan: what the plan says, and the page it is on.
    @ViewBuilder private func planAnswer(_ asked: TellParser.PlanQuestion) -> some View {
        if let answer = TellPage.answer(asked, record: PlanStore.shared.record, games: coming, reasons: asked == .why ? whyToday : [],
                                        practiceOver: !world.practiceAhead.contains(Calendar.current.startOfDay(for: .now)), words: words) {
            VStack(alignment: .leading, spacing: Space.s) {
                if let day = answer.day { hint(day) }
                Text(answer.plan)
                    .font(.title2)
                    .foregroundStyle(AppTheme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                ForEach(answer.lines, id: \.self) { hint($0) }
                if !answer.rows.isEmpty { week(answer.rows) }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("tell-plan-answer")
            switch answer.page {
            case .workout:
                Button { openPage(.exercises) } label: { HeroCTALabel("Open today's workout") }
                    .buttonStyle(.primary)
                    .accessibilityIdentifier("tell-open-workout")
                if !world.checkedIn {
                    Button { writing = false; sheet = .checkIn } label: { Text("Check in") }.buttonStyle(.secondary)
                }
            case .games:
                Button { writing = false; sheet = .games } label: { Text(family.tokens["Events"] ?? "Competitions") }.buttonStyle(.secondary)
            case .practiceDays:
                Button { writing = false; sheet = .schedule } label: { Text("Practice days") }.buttonStyle(.secondary)
            case nil: EmptyView()
            }
        } else {
            hint("There is no plan for that day yet.")
        }
    }

    /// One line a day; with very large text the plan stands under its day.
    private func week(_ rows: [TellPage.PlanAnswer.Row]) -> some View {
        Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: Space.m, verticalSpacing: Space.xs) {
            ForEach(rows) { row in
                let day = Text(row.day).foregroundStyle(AppTheme.secondaryText)
                let plan = Text(row.plan).foregroundStyle(AppTheme.ink)
                if typeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: 0) { day; plan }.fixedSize(horizontal: false, vertical: true).accessibilityElement(children: .combine)
                } else {
                    GridRow { day; plan.fixedSize(horizontal: false, vertical: true) }.accessibilityElement(children: .combine)
                }
            }
        }
        .font(.subheadline)
    }

    private var coming: [TellPage.Coming] {
        AthleteStats.upcomingCompetitions(athlete).map { game in
            let event = family.tokens["Event"] ?? "Game"
            let word = game.kind == .tournament ? "Tournament" : game.kind == .meet && family.event == "game" ? "Meet" : event
            let isHome = ScheduleStore.venueUnsaid.contains(game.id) ? nil : game.isHome
            return TellPage.Coming(date: game.date, title: GameLine.title(word: word, isHome: isHome, notes: game.notes),
                                   hasTime: Calendar.current.component(.hour, from: game.date) != 0)
        }
    }

    /// The plan's own reasons for today's workout, the ones its preview leads with.
    private var whyToday: [String] {
        let session = TodayEngine.todaysPick(athlete: athlete, week: PlanStore.shared.thisWeek, catalogue: catalogue)?.session
        return Array((session?.explanation?.today ?? []).map(\.line).prefix(3))
    }

    /// What was said, when it asked nothing about the plan.
    @ViewBuilder private var plainReply: some View {
        contradictions
        corrections
        ForEach(reasons, id: \.self) { line in
            Text(line)
                .font(.subheadline)
                .foregroundStyle(AppTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
        if night.said {
            // The hours are in the check-in already: said once.
            Button {
                writing = false
                wasCheckedIn = world.checkedIn
                sheet = .checkIn
            } label: { HeroCTALabel(world.checkedIn ? "Change my check-in" : "Check in") }
                .buttonStyle(.primary)
                .accessibilityIdentifier("tell-checkin")
        }
        if let feeling {
            hint("Your plan stays as it is.")
            calm(feeling)
        }
        if gameToRate != nil { resultButton }
        if !lasting.isEmpty { ownPages(leads: !night.said) }
        if !result.questions.isEmpty { lessons }
        // Something else in the message was understood: the rest is named, not the whole message.
        if !reasons.isEmpty || !result.conflicts.isEmpty || result.undo || result.redirect != nil {
            notUsed
        } else if let maybe = justInCase {
            VStack(alignment: .leading, spacing: Space.m) {
                Headline([.soft(tr("Not certain yet.")), .soft(" "), .strong(DayChanges.facts(maybe))], size: 28)
                Button { look(maybe) } label: { HeroCTALabel("See how the day would look") }
                    .buttonStyle(.primary)
                    .accessibilityIdentifier("tell-look")
                hint("Your plan stays as it is. Once you know, tell ATHLE.")
            }
        } else if !unused.isEmpty, !result.support {
            VStack(alignment: .leading, spacing: Space.s) {
                Text("ATHLE didn't get that, and nothing was saved. What does it change?")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(AppTheme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                FlowLayout(spacing: Space.xs) {
                    ForEach(meanings) { meaning in
                        pill(title(meaning)) { choose(meaning) }
                            .accessibilityIdentifier("tell.meaning.\(meaning.rawValue)")
                    }
                }
            }
        } else if result.questions.isEmpty, !result.support, result.safety == nil {
            Text("Got it. Nothing in your plan changes.")
                .font(.subheadline)
                .foregroundStyle(AppTheme.ink)
        }
    }

    /// The reply that asks what the words change is open.
    private var asksMeaning: Bool {
        answered && !unused.isEmpty && !result.support && reasons.isEmpty && result.conflicts.isEmpty && !result.undo && result.redirect == nil && justInCase == nil
    }

    private var meanings: [TellPage.Meaning] {
        TellPage.meanings(workoutToday: !world.noWorkout.contains(Calendar.current.startOfDay(for: .now)), closed: DayChanges.staysClosed)
    }

    private func title(_ meaning: TellPage.Meaning) -> String {
        switch meaning {
        case .lessTime: "Less time today"
        case .nothing: "Nothing"
        case .noGym, .cannotTrain, .pain: meaning.tile.map { title($0) } ?? ""
        }
    }

    private func choose(_ meaning: TellPage.Meaning) {
        if let tile = meaning.tile { start(tile); return }
        result = TellParser.Result(proposals: [])
        readByModel = false
        off = []
        if meaning == .lessTime {
            ask(.minutes(day: Calendar.current.startOfDay(for: .now)))
        } else {
            // "Nothing": said and answered, so the words don't wait as a draft.
            writing = false
            TellPage.keepDraft("")
        }
    }

    /// "Practice might be cancelled": the day as it would be then, through the same page as every change. Never while it stays closed.
    private var justInCase: [DayChange]? {
        TellPage.justInCase(result, games: athlete.competitions.map(\.date), hasPractice: { PracticeSchedule.hasPractice(on: $0) }).flatMap { dayChanges([$0]) }
    }

    /// §16: a question changes nothing — Campus may have the answer.
    private var lessons: some View {
        let found = result.questions.flatMap { CampusCatalog.lessons(answering: $0) }
            .reduce(into: [CampusLesson]()) { list, lesson in if !list.contains(where: { $0.id == lesson.id }) { list.append(lesson) } }
            .prefix(3)
        return VStack(alignment: .leading, spacing: Space.xs) {
            Text(found.isEmpty ? "That's a question. There is no lesson on it yet." : "That's a question. This can help:")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(AppTheme.ink)
            ForEach(Array(found)) { lessonRow($0) }
        }
    }

    private func lessonRow(_ lesson: CampusLesson) -> some View {
        Button {
            let id = lesson.id
            dismiss()
            // Asked for once this page is gone: a cover can't open over a closing one.
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(600))
                CampusLaunch.shared.pendingLessonID = id
                AcademyNavigation.shared.showingLessons = true
            }
        } label: {
            ListRow(systemImage: "book", color: AppTheme.secondaryText, title: lesson.title, detail: tr("Campus · \(lesson.minutes) min"))
        }
        .buttonStyle(.pressable)
    }

    // MARK: What ATHLE remembers

    /// What the app is going by right now, from earlier: told once, used until it
    /// ends — and removable when it's wrong or over.
    private var rememberedList: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            Text("ATHLE is using this")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(AppTheme.secondaryText)
                .padding(.top, Space.s)
            ForEach(remembered) { event in
                let fact = TellPage.withoutDay(event.reported.first ?? "")
                HStack(alignment: .firstTextBaseline, spacing: Space.s) {
                    VStack(alignment: .leading, spacing: Space.xxs) {
                        Text(fact)
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.ink)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(rememberedWhen(event))
                            .font(.footnote)
                            .foregroundStyle(AppTheme.quietText)
                    }
                    Spacer(minLength: Space.xs)
                    Button { forget(event) } label: {
                        Image(systemName: "xmark.circle")
                            .font(.body)
                            .foregroundStyle(AppTheme.secondaryText)
                            .frame(width: Layout.barButton, height: Layout.barButton)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.pressable)
                    .accessibilityLabel(tr("Forget: \(fact)"))
                }
            }
        }
    }

    private func rememberedWhen(_ event: AthleteContextEvent) -> String {
        let told = words.when(event.from)
        return switch event.kind {
        case .fatigue: tr("Told \(told) · asked each morning until it's back to normal")
        case .equipment: tr("Until \(words.day(event.until ?? event.from))")
        case .time: words.When(event.from)
        case .exposure: tr("Counted \(told) · the plan doesn't repeat it")
        }
    }

    /// Gone everywhere it went: the workout it saved (never one from the watch), or the practice it wrote and how hard the
    /// day's check-in called it.
    private func forget(_ event: AthleteContextEvent) {
        let calendar = Calendar.current
        AthleteContextStore.remove(event.id)
        if event.kind == .exposure, event.source == .tellATHLE {
            if event.practice {
                let key = DayKey.of(event.from)
                if let log = PracticeLogStore.logs.first(where: { $0.day == key && $0.note == Self.toldNote }) { PracticeLogStore.delete(log) }
                if var said = DayChoiceStore.answer(on: event.from), said.practice != nil, said.practice != .normal {
                    said.practice = .normal
                    DayChoiceStore.set(said, on: event.from)
                }
            } else if let session = athlete.sessions.first(where: { calendar.isDate($0.startedAt, inSameDayAs: event.from) && HealthWorkoutInbox.isTold($0) }) {
                CloudSync.discard(sessionClientId: session.clientId)
                AthleteContextStore.forgetToldWorkout(on: session.startedAt)
                modelContext.delete(session)
                try? modelContext.save()
            }
        }
        withAnimation { remembered = AthleteContextStore.remembered() }
        NotificationCenter.default.post(name: WeeklyPlan.inputsChanged, object: nil)
        onChanged()
    }

    // MARK: Confirm

    private var confirmPage: some View {
        VStack(alignment: .leading, spacing: Space.l) {
            VStack(alignment: .leading, spacing: Space.xxs) {
                ownWords
                QuestionTitle("Did we get this right?")
            }
            safety(result)
            VStack(spacing: 0) {
                ForEach(rows, id: \.self) { row in
                    VStack(alignment: .leading, spacing: 0) {
                        changeRow(row)
                        if result.guessedEffort.contains(row), !off.contains(row) { effortChips(row) }
                        if let saved = watchWorkouts(for: row), !off.contains(row) { joinChips(row, saved.sessions) }
                    }
                }
            }
            contradictions
            corrections
            if chosen.contains(where: { TellPage.isRemindable($0) }) {
                Toggle("Remind me on those days", isOn: $remind)
                    .font(.body)
                    .foregroundStyle(AppTheme.ink)
                    .tint(AppTheme.controlOn)
            }
            ForEach(reasons, id: \.self) { hint($0) }
            if let feeling { calm(feeling) }
            if gameToRate != nil { resultButton }
            if !lasting.isEmpty { ownPages(leads: false) }
            notUsed
            if !result.questions.isEmpty { lessons }
        }
    }

    // MARK: Corrections and contradictions

    /// Two statements that can't both be true: neither is used, and that stands before the button, not after it.
    @ViewBuilder private var contradictions: some View {
        if !result.conflicts.isEmpty {
            VStack(alignment: .leading, spacing: Space.xs) {
                Text("You said two different things").font(.body.weight(.medium)).foregroundStyle(AppTheme.ink)
                quoted(result.conflicts)
                hint("Leave out the one that's wrong. Until then neither is used.")
            }
        }
    }

    private var unused: [String] { result.unread.filter { !result.conflicts.contains($0) } }

    /// The words the app did nothing with. Read before the decision: nothing the athlete said goes missing quietly.
    @ViewBuilder private var notUsed: some View {
        if !unused.isEmpty, !result.support {
            VStack(alignment: .leading, spacing: Space.xxs) {
                Text("Not used")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(AppTheme.secondaryText)
                quoted(unused)
            }
        }
    }

    private func quoted(_ lines: [String]) -> some View {
        ForEach(lines, id: \.self) { line in
            Text(verbatim: "“\(TellParser.asWritten(line, in: text))”")
                .font(.footnote)
                .foregroundStyle(AppTheme.quietText)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// "Forget the last change" and "I meant tomorrow": about what was kept before this message.
    @ViewBuilder private var corrections: some View {
        if result.undo {
            if DayChanges.last == nil { hint("Nothing was changed today, so there is nothing to take back.") }
            else if DayChanges.staysClosed { hint("Got it. Nothing in your plan changes.") }
            else { DayChangedLine(athlete: athlete) }
        }
        if let meant = result.redirect { redirected(meant) }
    }

    /// The last change on the day that was meant, shown before it is kept. Never while the day's page stays closed.
    @ViewBuilder private func redirected(_ meant: TellParser.Redirect) -> some View {
        let last = DayChanges.last
        let from = meant.from ?? last?.changes.map(\.day).first
        let moved = (last?.changes ?? []).map { change in
            guard !change.what.isGame, let from, Calendar.current.isDate(change.day, inSameDayAs: from) else { return change }
            return DayChange(change.what, day: meant.to, source: .tellATHLE)
        }
        if DayChanges.staysClosed {
            hint("Got it. Nothing in your plan changes.")
        } else if let last, moved != last.changes, moved.allSatisfy({ DayChanges.covers($0.day) }) {
            VStack(alignment: .leading, spacing: Space.m) {
                Headline([.strong(DayChanges.facts(moved)), .soft(" "), .soft(tr("Your last change, moved."))], size: 28)
                Button { look(moved, replacing: last) } label: { HeroCTALabel("See what changes") }
                    .buttonStyle(.primary)
                    .accessibilityIdentifier("tell-look")
            }
        } else {
            hint("There is no change from today to move. Say what is different and on which day.")
        }
    }

    /// Opens the real before and after. The one place that does: it never opens while the athlete is sick, paused or has
    /// pain that stops training, also when that was said while this page was open.
    private func look(_ changes: [DayChange], replacing: DayChanges.Record? = nil, away: Bool = false) {
        guard !DayChanges.staysClosed else { return }
        writing = false
        trying = Trying(changes: changes, replacing: replacing, away: away)
    }

    private func hint(_ words: String) -> some View {
        Text(words)
            .font(.subheadline)
            .foregroundStyle(AppTheme.secondaryText)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var saveBar: some View {
        // Only about the day (practice, time, gym, a game): the real before and after first, then the athlete decides.
        let day = dayChanges(chosen)
        return Button {
            // Asked again at the tap: what was just told elsewhere (sick, strong pain) counts.
            if let changes = dayChanges(chosen) { look(changes, away: chosen.contains { TellPage.isRemindable($0) }) } else { save() }
        } label: { HeroCTALabel(day == nil ? "Save" : "See what changes") }
            .buttonStyle(.primary)
            .accessibilityIdentifier(day == nil ? "tell-save" : "tell-look")
            .disabled(chosen.isEmpty)
            .padding(.horizontal, Layout.page)
            .padding(.top, Space.s)
            .padding(.bottom, Layout.actionBottom)
            .background(.ultraThinMaterial)
    }

    /// One change: the fact, one short line, a tick. A possible head injury comes first and starts ticked like the rest.
    private func changeRow(_ row: TellParser.Proposal) -> some View {
        let on = !off.contains(row)
        return Button {
            if on { off.insert(row) } else { off.remove(row) }
        } label: {
            HStack(alignment: .center, spacing: Space.s) {
                VStack(alignment: .leading, spacing: Space.xxs) {
                    Text(verbatim: rowTitle(row))
                        .font(.body.weight(.medium))
                        .foregroundStyle(on ? AppTheme.ink : AppTheme.mutedText)
                    Text(words.line(row))
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.secondaryText)
                }
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                CheckPuck(on: on)
            }
            .padding(.vertical, Space.s)
            .frame(minHeight: 56)
            .contentShape(Rectangle())
        }
        .buttonStyle(.pressable)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    /// Several competitions on the day one is called off: the row says which one goes, by its time.
    private func rowTitle(_ row: TellParser.Proposal) -> String {
        guard case .competitionOff(let day) = row, let gone = calledOff(day),
              athlete.competitions.filter({ Calendar.current.isDate($0.date, inSameDayAs: day) }).count > 1 else { return words.title(row) }
        return words.title(row) + " · " + gone.date.formatted(Date.FormatStyle(locale: AppLanguage.locale).hour().minute())
    }

    /// "Practice was good" is saved as normal, and says so: one tap makes it easy or hard.
    private func effortChips(_ row: TellParser.Proposal) -> some View {
        HStack(spacing: Space.xs) {
            ForEach([1, 2, 3], id: \.self) { level in
                choice(level == 1 ? "Easy" : level == 2 ? "Normal" : "Hard", on: TellPage.level(of: row) == level) {
                    let changed = TellPage.withLevel(level, row)
                    guard changed != row, let index = rows.firstIndex(of: row) else { return }
                    rows[index] = changed
                    result.guessedEffort.insert(changed)
                    joins[changed] = joins[row]
                }
            }
        }
        .padding(.bottom, Space.s)
    }

    private func choice(_ title: String, on: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(on ? AppTheme.onAccent : AppTheme.ink)
                .padding(.horizontal, Space.m)
                .frame(minHeight: Layout.barButton)
                .background { if on { Capsule().fill(AppTheme.accent) } }
                .glassCapsule()
                .contentShape(Capsule())
        }
        .buttonStyle(.pressable)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    /// The watch's workouts of that day the athlete already answered: is this one of them? `same`: the only one, when nothing
    /// says otherwise. (An unanswered one takes the words as its answer without asking.)
    private func watchWorkouts(for row: TellParser.Proposal) -> (sessions: [Session], same: String?)? {
        guard case .workout(let day, let patterns, let qualities, _, _, _) = row else { return nil }
        let calendar = Calendar.current
        let sameDay = athlete.sessions.filter { calendar.isDate($0.startedAt, inSameDayAs: day) && HealthWorkoutInbox.isImported($0) }
        guard !sameDay.contains(where: { HealthWorkoutInbox.isTold($0) || HealthWorkoutInbox.answer(for: $0) == nil }), !sameDay.isEmpty else { return nil }
        let told = Set(HealthWorkoutInbox.toldRegions(patterns: patterns, qualities: qualities).map(\.rawValue))
        let fits = sameDay.filter { session in
            let answer = HealthWorkoutInbox.answer(for: session)
            return TellPage.sameWorkout(toldRegions: told, toldCardio: qualities.contains("conditioning"),
                                        savedRegions: Set((answer?.bands ?? [:]).keys.map(\.rawValue)), savedCardio: answer?.cardio ?? false)
        }
        return (sameDay.sorted { $0.startedAt < $1.startedAt }, sameDay.count == 1 ? fits.first?.clientId : nil)
    }

    private func joinChips(_ row: TellParser.Proposal, _ sessions: [Session]) -> some View {
        FlowLayout(spacing: Space.xs) {
            ForEach(sessions, id: \.clientId) { session in
                let time = session.startedAt.formatted(Date.FormatStyle(locale: AppLanguage.locale).hour().minute())
                choice(tr("Add to your \(time) workout"), on: joins[row] == session.clientId) { joins[row] = session.clientId }
            }
            choice("It was another one", on: (joins[row] ?? "") == "") { joins[row] = "" }
        }
        .padding(.bottom, Space.s)
    }

    // MARK: Done

    private var donePage: some View {
        VStack(alignment: .leading, spacing: Space.l) {
            QuestionTitle("Saved")
            if let adjusted {
                VStack(alignment: .leading, spacing: Space.xs) {
                    Text(tr("Today: \(adjusted.now)"))
                        .font(.title3.weight(.medium))
                        .foregroundStyle(AppTheme.ink)
                    if adjusted.before != adjusted.now {
                        Text(tr("It was: \(adjusted.before)"))
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.quietText)
                    }
                    if let why = adjusted.why {
                        if showingWhy {
                            Text(why)
                                .font(.subheadline)
                                .foregroundStyle(AppTheme.secondaryText)
                        } else {
                            Button("Why?") { withAnimation { showingWhy = true } }
                                .buttonStyle(.quiet)
                        }
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .cardStyle()
            }
            VStack(spacing: 0) {
                ForEach(lines) { line in
                    if let place = line.opens {
                        Button { sheet = place } label: { ListRow(systemImage: "checkmark", color: AppTheme.secondaryText, title: line.text) }
                            .buttonStyle(.pressable)
                    } else {
                        ListRow(systemImage: "checkmark", color: AppTheme.secondaryText, title: line.text) { EmptyView() }
                    }
                }
            }
            Button { dismiss() } label: { HeroCTALabel("Done") }
                .buttonStyle(.primary)
            // Never for pain or a head knock: those are taken back where they are asked about.
            if undo != nil {
                Button("Undo", action: takeBack)
                    .buttonStyle(.quiet)
                    .frame(maxWidth: .infinity)
            }
        }
    }

    private func save() {
        let now = chosen
        // Pain and a pause are saved first and stay, whatever is taken back afterwards.
        let safe = now.filter { TellPage.mustNotBeLost([$0]) }
        let rest = now.filter { !TellPage.mustNotBeLost([$0]) }
        let before = planLine()
        lines = []
        if !safe.isEmpty { apply(safe) }
        if !rest.isEmpty {
            let recorder = TellUndo(athlete: athlete)
            apply(rest, undo: recorder)
            recorder.finish(athlete: athlete)
            undo = recorder
        }
        // What it did to today's plan (only when it changed).
        if let before, let after = planLine(), before.title != after.title || after.why != before.why {
            adjusted = (before.title, after.title, after.why ?? (before.title == after.title ? nil : before.why))
        } else {
            adjusted = nil
        }
        showingWhy = false
        text = ""
        TellPage.keepDraft("")
        withAnimation { page = .done }
    }

    /// Everything of this save except pain and a head knock goes back to what it was, and the words can be changed.
    private func takeBack() {
        undo?.run(context: modelContext)
        undo = nil
        #if canImport(UserNotifications)
        AwayReminders.cancel(rows.compactMap { row in
            switch row {
            case .dayStatus(_, let day, _), .noGym(let day, _): day
            default: nil
            }
        })
        #endif
        NotificationCenter.default.post(name: WeeklyPlan.inputsChanged, object: nil)
        onChanged()
        remembered = AthleteContextStore.remembered()
        rows = []
        result = TellParser.Result(proposals: [])
        reasons = ["Taken back. Your plan is as it was."]
        answered = true
        page = .write
    }

    static let toldNote = "Told ATHLE"

    // MARK: Apply

    /// "Practice was hard": a practice log for that day (effort only; how it
    /// went stays unsaid until the athlete adds it). An existing log keeps
    /// everything the athlete wrote; only its effort follows what they said.
    private func logToldPractice(on date: Date, level: Int) {
        guard let sport = athlete.activeSport?.sportSlug ?? athlete.sports.first?.sportSlug else { return }
        let day = DayKey.of(date)
        let hard = level >= 3 ? 4 : level <= 1 ? 2 : 3
        var log = PracticeLogStore.log(on: day, sportSlug: sport)
            ?? PracticeLog(day: day, sportSlug: sport, types: [], hard: hard, went: 0, mood: 0, note: Self.toldNote)
        log.hard = hard
        // "Dry land was brutal": that day's practice was that kind (on the log and for the plan).
        // Only when the message names one kind: "dry land yesterday, on snow today" can't be split safely here.
        let named = SportLanguage.of(sport, format: athlete.activeSport?.formatSlug).kindsMentioned(in: text)
        if named.count == 1, let kind = named.first {
            log.kind = kind.name
            PracticeSchedule.setKind(kind.name, on: date)
        }
        // What was just told wins over an earlier evening's 0–10 that says otherwise.
        if let rpe = log.rpe, PracticeLog.hard(fromRPE: rpe) != hard { log.rpe = nil }
        PracticeLogStore.save(log)
    }

    /// "We won 3-1": onto that day's competition (or the one just before, told the
    /// morning after), or a new one for the day; what the athlete already wrote stays.
    private func saveResult(day date: Date, outcome: String, score: String?, placement: Int?, rating: Int?) {
        let calendar = Calendar.current
        let day = calendar.startOfDay(for: date)
        let recent = calendar.date(byAdding: .day, value: -1, to: day) ?? day
        let target: Competition
        if let same = athlete.competitions.first(where: { calendar.isDate($0.date, inSameDayAs: day) }) {
            target = same
        } else if calendar.isDateInToday(day),
                  let before = athlete.competitions.filter({ $0.date >= recent && $0.date < day && CompetitionStore.results()[$0.id] == nil })
                      .max(by: { $0.date < $1.date }) {
            target = before
        } else {
            let created = Competition(sportSlug: athlete.activeSport?.sportSlug ?? "general", date: day, kind: outcome == "placed" ? .meet : .game,
                                      isHome: true, notes: nil, athlete: athlete)
            modelContext.insert(created)
            target = created
        }
        var result = CompetitionStore.results()[target.id]
            ?? CompetitionResult(id: target.id, outcome: CompetitionResult.Outcome(rawValue: outcome) ?? .win, rating: rating ?? 0)
        result.outcome = CompetitionResult.Outcome(rawValue: outcome) ?? result.outcome
        if let score { result.score = score }
        if let placement { result.placement = placement }
        if let rating { result.rating = rating }
        result.savedAt = .now
        CompetitionStore.save(result)
        try? modelContext.save()
    }

    private static func word(_ kind: CompetitionKind) -> TellParser.CompetitionWord {
        switch kind {
        case .tournament: .tournament
        case .meet: .meet
        default: .game
        }
    }

    /// The competition that was meant: on the day that was said, else the next one; of the kind that was said when there is one.
    private func movedCompetition(_ move: TellParser.Move) -> Competition? {
        let calendar = Calendar.current, today = calendar.startOfDay(for: .now)
        let upcoming = athlete.competitions.filter { $0.date >= today }.sorted { $0.date < $1.date }
        let there = move.from.map { day in upcoming.filter { calendar.isDate($0.date, inSameDayAs: day) } } ?? upcoming
        return there.first { $0.kind == Self.stored(move.kind) } ?? there.first
    }

    private static func stored(_ word: TellParser.CompetitionWord) -> CompetitionKind {
        switch word {
        case .game: .game
        case .tournament: .tournament
        case .meet: .meet
        }
    }

    /// Which competitions stay the same one on another day: only when both halves of the move are still ticked.
    private func carried(_ proposals: [TellParser.Proposal]) -> [(old: Competition, to: Date)] {
        let calendar = Calendar.current
        return result.moves.compactMap { move in
            guard let old = movedCompetition(move),
                  proposals.contains(where: { if case .competitionOff(let day) = $0 { calendar.isDate(day, inSameDayAs: old.date) } else { false } }),
                  proposals.contains(where: { if case .competition(let day, _, _, _) = $0 { day == move.to } else { false } }) else { return nil }
            return (old, move.to)
        }
    }

    /// The competition a "called off" is about when several are on that day: the one that moves, else the first, which the
    /// row names. The others stay.
    private func calledOff(_ day: Date) -> Competition? {
        let that = athlete.competitions.filter { Calendar.current.isDate($0.date, inSameDayAs: day) }.sorted { $0.date < $1.date }
        return result.moves.lazy.compactMap { movedCompetition($0) }.first { old in that.contains { $0.id == old.id } } ?? that.first
    }

    /// The message as day changes, when that is all it says and the days are ones the plan already covers (nil: apply as before).
    private func dayChanges(_ proposals: [TellParser.Proposal]) -> [DayChange]? {
        // Sick, paused, a head injury, strong or chest pain: nothing is tried out, the message is saved the ordinary way.
        guard TellPage.opensDayPage(proposals, reading: result, held: DayChanges.staysClosed) else { return nil }
        var out: [DayChange] = []
        for proposal in proposals {
            guard let changes = Self.dayChanges(proposal, sport: athlete.activeSport?.sportSlug), changes.allSatisfy({ DayChanges.covers($0.day) }) else { return nil }
            out += changes
        }
        let calendar = Calendar.current
        for index in out.indices {
            guard case .noGame(let word, _) = out[index].what, let gone = calledOff(out[index].day) else { continue }
            out[index].what = .noGame(word, id: gone.id)
        }
        for move in carried(proposals) {
            for index in out.indices {
                guard case .game(var game) = out[index].what, calendar.isDate(out[index].day, inSameDayAs: move.to) else { continue }
                game.kind = move.old.kind.rawValue
                game.note = game.note ?? move.old.notes
                game.moved = .init(id: move.old.id, isHome: move.old.isHome, sport: move.old.sportSlug)
                out[index].what = .game(game)
            }
        }
        // Two competitions on one day are two facts: the page holds one per day, so both are applied as they were said.
        let games = out.filter(\.what.isGame)
        guard Set(games.map(\.id)).count == games.count else { return nil }
        return out
    }

    /// One proposal as day changes, one per day (nil: it is about something else).
    static func dayChanges(_ proposal: TellParser.Proposal, sport: String? = nil, calendar: Calendar = .current) -> [DayChange]? {
        let event = AcademyContent.family(forSport: sport).tokens["Event"] ?? "Game"
        func each(_ from: Date, _ days: Int, _ what: DayChange.What) -> [DayChange] {
            (0..<max(1, min(days, 31))).compactMap { offset in
                calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: from)).map { DayChange(what, day: $0, source: .tellATHLE) }
            }
        }
        return switch proposal {
        case .practice(let from, let days, let happening): each(from, days, .practice(on: happening))
        case .time(let date, let minutes): each(date, 1, .minutes(minutes))
        case .noGym(let from, let days): each(from, days, .noGym)
        case .busy(let from, let days): each(from, days, .cantTrain)
        case .focus(let date, let focus): each(date, 1, .focus(focus))
        case .equipment(let from, let days, let tags) where days == 1: each(from, 1, .equipment(tags))
        case .competition(let date, let kind, let note, let hasTime):
            each(date, 1, .game(.init(kind: (kind == .game ? CompetitionKind.game : kind == .tournament ? .tournament : .meet).rawValue,
                                      word: kind == .tournament ? "Tournament" : kind == .meet && event == "Game" ? "Meet" : event,
                                      at: date, hasTime: hasTime, note: note)))
        case .competitionOff(let date): each(date, 1, .noGame(event))
        default: nil
        }
    }

    private func apply(_ proposals: [TellParser.Proposal], undo: TellUndo? = nil) {
        let words = self.words
        func done(_ text: String, _ opens: Sheet? = nil) { if !lines.contains(where: { $0.text == text }) { lines.append(Line(text: text, opens: opens)) } }
        let calendar = Calendar.current
        var statusDays: [(DayStatus, Date)] = []
        var awayDays: [(day: Date, kind: String)] = []
        // A head knock goes last, so no other status can replace the pause;
        // and nothing typed here lifts a pause that is already on.
        let paused = DayStatusStore.status() == .concussion
        // `proposals` are already the ticked changes.
        let chosen = proposals
        let isKnock: (TellParser.Proposal) -> Bool = { if case .headKnock = $0 { true } else { false } }
        // Pre-season before the season start, so a season day told together wins.
        let isPre: (TellParser.Proposal) -> Bool = { if case .season("pre", _) = $0 { true } else { false } }
        let ordered = chosen.filter(isPre) + chosen.filter { !isKnock($0) && !isPre($0) } + chosen.filter(isKnock)
        let toldSeasonStart = chosen.contains { if case .season("in", _) = $0 { true } else { false } }
        var exposures: [Date: UUID] = [:]
        var fatigues: [TellParser.Proposal] = []
        // Day statuses are confirmed only when they are really saved (not past, not replaced by a head knock).
        var statusLines: [String] = []
        var pastStatus = false
        // Read before anything is taken out: a moved competition keeps what the athlete had on it.
        let moving = carried(ordered).map { move in
            DayChange.Game(kind: move.old.kind.rawValue, word: "", at: move.to, hasTime: true, note: move.old.notes,
                           moved: .init(id: move.old.id, isHome: move.old.isHome, sport: move.old.sportSlug))
        }
        let off = Dictionary(ordered.compactMap { proposal -> (Date, String)? in
            guard case .competitionOff(let day) = proposal, let gone = calledOff(day) else { return nil }
            return (day, gone.id)
        }, uniquingKeysWith: { first, _ in first })
        for proposal in ordered {
            switch proposal {
            case .competition(let date, let kind, let note, let hasTime):
                DayChoiceStore.told(date, game: true)
                if let game = moving.first(where: { $0.at == date }) {
                    PlannedGame.add(game, for: athlete)
                    done(words.title(proposal), .games)
                    continue
                }
                // Told again ("match Saturday 4pm"): the one already there gets the time and note.
                PlannedGame.add(.init(kind: Self.stored(kind).rawValue, word: "", at: date, hasTime: hasTime, note: note), for: athlete)
                done(words.title(proposal), .games)
                continue
            case .pain(let areas, let level):
                ToldHealth.save(areas: areas, level: level)
            case .headKnock:
                ToldHealth.saveHeadKnock()
            case .examWeek(let date):
                ScheduleStore.setManualExamWeek(date, true)
            case .examsOver(let date):
                ScheduleStore.endExams(from: date)
            case .dayStatus(let status, let from, let days):
                guard !paused else {
                    done("Training stays paused until a doctor clears you")
                    continue
                }
                guard let kind = DayStatus(rawValue: status) else { continue }
                var future = false
                for offset in 0..<max(1, min(days, 31)) {
                    guard let day = calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: from)) else { continue }
                    // Days already over stay as they were.
                    if day < calendar.startOfDay(for: .now) { pastStatus = true; continue }
                    statusDays.append((kind, day))
                    future = true
                }
                if future { statusLines.append(words.title(proposal)) }
                continue
            case .noGym(let from, let days):
                // "No gym, only dumbbells": what they have was said in the same message, so it stays.
                let toldKit = chosen.contains { if case .equipment = $0 { true } else { false } }
                NoGymDays.add(from: from, days: days)
                for offset in 0..<max(1, min(days, 31)) {
                    guard let day = calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: from)) else { continue }
                    if !toldKit { DayChanges.apply(DayChange(.noGym, day: day, source: .tellATHLE), calendar: calendar) }
                    awayDays.append((day: day, kind: "noGym"))
                }
            case .practice(let from, _, _) where TellPage.isPracticeBehind(proposal, calendar: calendar):
                // The same answer as Home's "Didn't go".
                PracticeAnswers.save(.didntGo, on: from, sportSlug: athlete.activeSport?.sportSlug, calendar: calendar)
            case .practice(let from, let days, let happening):
                for offset in 0..<max(1, min(days, 31)) {
                    if let day = calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: from)) {
                        DayChanges.apply(DayChange(.practice(on: happening), day: day, source: .tellATHLE), calendar: calendar)
                    }
                }
            case .goals(let goals):
                var merged = goals.compactMap(Struggle.init(rawValue:))
                for goal in Struggles.selected where !merged.contains(goal) { merged.append(goal) }
                Struggles.selected = Array(merged.prefix(Struggles.maximum))
            case .season(let part, let from):
                guard let sport = athlete.activeSport else { continue }
                func weeks(_ n: Int, _ date: Date) -> Date { calendar.date(byAdding: .day, value: 7 * n, to: date) ?? date }
                switch part {
                case "pre":
                    PreSeasonStore.start = from
                    // The season itself comes after pre-season; if it isn't set that way yet, assume about eight weeks.
                    if !toldSeasonStart && sport.seasonStart <= from {
                        sport.seasonStart = weeks(8, from)
                    }
                case "end":
                    sport.seasonEnd = from
                    if sport.seasonStart >= from { sport.seasonStart = weeks(-16, from) }
                default:
                    sport.seasonStart = from
                    if let pre = PreSeasonStore.start, pre >= from { PreSeasonStore.start = nil }
                }
                if sport.seasonEnd <= weeks(4, sport.seasonStart) { sport.seasonEnd = weeks(20, sport.seasonStart) }
                try? modelContext.save()
            case .gameReport(let date, let qualities, let level):
                // What the game was like: the plan and the twin read it, but it is no practice.
                AthleteContextStore.add(AthleteContextEvent(from: calendar.startOfDay(for: date), kind: .exposure, source: .tellATHLE,
                                                            reported: [words.fact(proposal)], qualities: qualities.compactMap(ContextQuality.init(rawValue:)),
                                                            level: level, practice: false))
            case .practiceDays(let weekdays):
                PracticeSchedule.weekdays.formUnion(weekdays)
            case .teamLifts(let weekdays):
                let had = PracticeSchedule.weekdays, known = PracticeSchedule.liftWeekdays
                for weekday in weekdays where !known.contains(weekday) { PracticeSchedule.kinds[weekday] = sportWords.lift(withPractice: had.contains(weekday)).name }
                PracticeSchedule.weekdays = had.union(weekdays)
            case .teamLift(let date):
                let practice = PracticeSchedule.hasPractice(on: date, calendar: calendar)
                if !practice { DayChanges.apply(DayChange(.practice(on: true), day: date, source: .tellATHLE), calendar: calendar) }
                PracticeSchedule.setKind(sportWords.lift(withPractice: practice).name, on: date, calendar: calendar)
            case .practiceAhead(let date, let hard):
                if !PracticeSchedule.hasPractice(on: date, calendar: calendar) { DayChanges.apply(DayChange(.practice(on: true), day: date, source: .tellATHLE), calendar: calendar) }
                DayChoiceStore.told(date, intensity: hard ? .hard : .light)
                PracticeSchedule.expect(hard ? .hard : .light, on: date, calendar: calendar)
            case .fatigueOver(let regions):
                let over = Set(regions.compactMap(ContextRegion.init(rawValue:)))
                for event in AthleteContextStore.all where event.kind == .fatigue && event.status == .open && (over.contains(.wholeBody) || !over.isDisjoint(with: event.regions)) {
                    AthleteContextStore.all = AthleteContext.answering(.backToNormal, to: event.id, in: AthleteContextStore.all, now: .now)
                }
            case .training(let date, let qualities, let level):
                let event = AthleteContextEvent(from: calendar.startOfDay(for: date), kind: .exposure, source: .tellATHLE,
                                                reported: [words.fact(proposal)], qualities: qualities.compactMap(ContextQuality.init(rawValue:)),
                                                level: level, practice: true)
                AthleteContextStore.add(event)
                exposures[calendar.startOfDay(for: date)] = event.id
                DayChoiceStore.told(date, intensity: level >= 3 ? .hard : level <= 1 ? .light : .normal)
                // Saved as a practice too, so the training calendar and the twin see it (owner, 2026-11-26).
                logToldPractice(on: date, level: level)
            case .workout(let date, let patterns, let qualities, let names, let level, let minutes):
                // Saved as training (Training History, "Training done", body map), and as context for the plan.
                if let id = joins[proposal], !id.isEmpty, let session = athlete.sessions.first(where: { $0.clientId == id }) {
                    HealthWorkoutInbox.addTold(to: session, patterns: patterns, qualities: qualities, level: level, context: modelContext)
                } else {
                    HealthWorkoutInbox.logTold(day: date, names: names, patterns: patterns, qualities: qualities, level: level,
                                               minutes: minutes, athlete: athlete, context: modelContext)
                }
                AthleteContextStore.add(AthleteContextEvent(from: calendar.startOfDay(for: date), kind: .exposure, source: .tellATHLE,
                                                            reported: [words.fact(proposal)], qualities: qualities.compactMap(ContextQuality.init(rawValue:)),
                                                            level: level, patterns: patterns, minutes: minutes))
                done(words.title(proposal), .workouts)
                continue
            case .fatigue:
                // After the exposures, so tired legs link to the practice that tired them.
                fatigues.append(proposal)
            case .equipment(let from, let days, let tags):
                let start = calendar.startOfDay(for: from)
                AthleteContextStore.add(AthleteContextEvent(from: start, until: calendar.date(byAdding: .day, value: max(0, days - 1), to: start),
                                                            kind: .equipment, source: .tellATHLE, reported: [words.fact(proposal)], equipment: tags))
            case .result(let date, let outcome, let score, let placement, let rating):
                saveResult(day: date, outcome: outcome, score: score, placement: placement, rating: rating)
                done(words.title(proposal), .games)
                continue
            case .time(let date, let minutes):
                DayChanges.apply(DayChange(.minutes(minutes), day: date, source: .tellATHLE), calendar: calendar)
            case .focus(let date, let focus):
                DayChanges.apply(DayChange(.focus(focus), day: date, source: .tellATHLE), calendar: calendar)
            case .busy(let from, let days):
                for offset in 0..<max(1, min(days, 31)) {
                    if let day = calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: from)),
                       day >= calendar.startOfDay(for: .now), !BusyDays.contains(day, calendar: calendar) {
                        BusyDays.toggle(day, calendar: calendar)
                    }
                }
            case .pushUps(let date, let count):
                var log = PushUpStore.load()
                log.add(count, on: PushUpStore.today(date, calendar: calendar))
                PushUpStore.save(log)
            case .competitionOff(let date):
                if let gone = athlete.competitions.first(where: { $0.id == off[date] }) { CalendarSync.removeForAthlete(gone, context: modelContext) }
                // The check-in's "game" goes too, even when no game was ever saved; another game that day keeps it.
                else { DayChoiceStore.gameRemoved(on: date) }
                try? modelContext.save()
                done(tr("Removed: \(family.tokens["Event"] ?? "Game") · \(words.when(date))"))
                continue
            case .wellAgain:
                guard !paused, DayStatusStore.status() == .sick else { continue }
                DayStatusStore.set(.active, days: nil)
            case .backHome:
                let days = DayStatusStore.comeHome()
                guard !days.isEmpty else { continue }
                DayChanges.cancelReminders(days)
            }
            done(words.title(proposal))
        }
        for case .fatigue(let date, let regions, let level) in fatigues {
            let day = calendar.startOfDay(for: date)
            AthleteContextStore.add(AthleteContextEvent(from: day, kind: .fatigue, source: .tellATHLE, reported: [words.fact(.fatigue(day: date, regions: regions, level: level))],
                                                        regions: regions.compactMap(ContextRegion.init(rawValue:)), level: level,
                                                        relatedID: exposures[day]))
        }
        // Day statuses: consecutive days of one kind become one span (today's starts now, later ones wait).
        // A head knock told now keeps training paused: no other status replaces it.
        let sortedDays = chosen.contains(where: isKnock) ? [] : statusDays.sorted { $0.1 < $1.1 }
        if !chosen.contains(where: isKnock) { statusLines.forEach { done($0) } }
        if pastStatus { done("Days already over stay as they were") }
        var index = 0
        while index < sortedDays.count {
            let (status, start) = sortedDays[index]
            var count = 1
            while index + count < sortedDays.count, sortedDays[index + count].0 == status,
                  let next = calendar.date(byAdding: .day, value: count, to: start),
                  calendar.isDate(sortedDays[index + count].1, inSameDayAs: next) {
                count += 1
            }
            DayStatusStore.schedule(status, from: start, days: count)
            if status == .travel || status == .holiday {
                for offset in 0..<count {
                    if let day = calendar.date(byAdding: .day, value: offset, to: start) { awayDays.append((day: day, kind: status.rawValue)) }
                }
            }
            index += count
        }
        #if canImport(UserNotifications)
        if remind, !awayDays.isEmpty {
            let days = awayDays
            Task { await AwayReminders.schedule(days: days) }
        }
        #endif
        NotificationCenter.default.post(name: WeeklyPlan.inputsChanged, object: nil)
        onChanged()
    }

    /// Today's plan in a few words, and the first thing the athlete told that shaped it.
    private func planLine() -> (title: String, why: String?)? {
        guard TodayEngine.isAvailable(catalogue),
              let result = TodayEngine.decision(athlete: athlete, sessions: athlete.sessions, catalogue: catalogue,
                                                plannedGymDay: plannedGymDay) else { return nil }
        let (decision, day) = result
        var title = AppLanguage.t(decision.gymFocus?.title ?? decision.sessionType.title)
        if decision.gymFocus == nil, decision.legBudget <= 1, [.gymDevelopment, .afterPractice].contains(decision.sessionType) { title = tr("\(title), light on the legs") }
        title = decision.durationTarget > 0 ? tr("\(title) · \(decision.durationTarget) min") : title
        return (title, PlanExplanation.contextLines(Set(decision.reasons), day: day, decision: decision).first)
    }
}

/// Pain and a knock to the head, said in words: saved in one way, whichever page they were said on.
@MainActor
enum ToldHealth {
    /// Added to today's report, never replacing it; the higher level wins.
    static func save(areas: [String], level: String) {
        let new = areas.compactMap(PainArea.init(rawValue:))
        let told = PainLevel(rawValue: level) ?? .some
        let today = PainStore.report()
        let merged = (today?.areas ?? []) + new.filter { !(today?.areas ?? []).contains($0) }
        let order: [PainLevel] = [.little, .some, .lot]
        let higher = max(order.firstIndex(of: told) ?? 1, today.flatMap { order.firstIndex(of: $0.level) } ?? 0)
        PainStore.set(PainReport(day: DayKey.of(.now), areas: merged, level: order[higher]))
        HealthShare.send(kind: "pain", areas: merged, level: order[higher])
    }

    static func saveHeadKnock() {
        DayStatusStore.set(.concussion, days: nil)
        HealthShare.send(kind: "paused")
    }
}
