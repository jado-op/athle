#if os(iOS)
import SwiftData
import SwiftUI

/// The setup built around the athlete's own week (Project 2C): the sport, the week, two short questions about strength
/// training, and the plan growing into the same seven days. Behind `LivingWeekFeature`; `SetupFlowView` stays the setup every
/// build shows until the two were compared with athletes.
///
/// It writes to the same places, keeps the same drafts and ends the same way as the setup before it.
@MainActor
public struct LivingSetupView: View {
    let athlete: Athlete
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase

    @State private var page: SetupPage
    @State private var showsBirthday = false
    @State private var sportSlug: String?
    @State private var positionSlug: String?
    @State private var formatSlug: String?
    @State private var sportFolded: Bool
    @State private var week: LivingWeek
    @State private var said: String
    @State private var experience: ExperienceAnswer?
    @State private var experienceFolded: Bool
    @State private var place: SetupPlace?
    @State private var equipment: Set<String>
    @State private var usesFullList: Bool
    @State private var joinAnswered: Bool
    @State private var games: [String: String]
    @State private var writtenDays: [String]
    @State private var writtenBusy: [String]
    @State private var lastPlace: SetupPlace?
    @State private var isOver = false

    private let apiClient = APIClient(baseURL: AppConfig.backendBaseURL)

    public init(athlete: Athlete) {
        self.athlete = athlete
        let draft = SetupDraftStore.load(athleteID: athlete.id)
        let more = SetupWeekDraft.load(athleteID: athlete.id)
        let saved = athlete.activeSport
        let slug = draft?.sportSlug ?? saved?.sportSlug
        _sportSlug = State(initialValue: slug)
        _positionSlug = State(initialValue: draft == nil ? saved?.positionSlug : draft?.positionSlug)
        _formatSlug = State(initialValue: draft == nil ? saved?.formatSlug : draft?.formatSlug)
        _sportFolded = State(initialValue: slug != nil)
        var week = more?.living ?? LivingWeek()
        if more?.living == nil {
            // Half way through the setup from before, or an account that already has its practice days.
            if let days = draft?.practiceWeekdays { week.weekly = Set(days) } else if saved != nil, PracticeSchedule.isSet { week.weekly = PracticeSchedule.weekdays }
            if week.weekly.isEmpty, more?.noFixedDays == true { week.answerNoFixedDays() }
        }
        // Opened again on another day: what was said about a day that is over goes, and the calendar is read for the new days.
        week = SetupCalendars.renewed(week, athleteID: athlete.id)
        _week = State(initialValue: week)
        _said = State(initialValue: more?.said ?? "")
        let known = ExperienceAnswer(draft: draft?.experience) ?? ExperienceAnswer.saved
        _experience = State(initialValue: known)
        _experienceFolded = State(initialValue: known != nil)
        _place = State(initialValue: more?.place.flatMap(SetupPlace.init(rawValue:)))
        _equipment = State(initialValue: Set(draft?.equipment ?? athlete.equipmentAvailable))
        _usesFullList = State(initialValue: more?.usesFullList ?? false)
        _joinAnswered = State(initialValue: more?.joinAnswered ?? false)
        _games = State(initialValue: more?.livingGames ?? [:])
        _writtenDays = State(initialValue: more?.livingDays ?? [])
        _writtenBusy = State(initialValue: more?.livingBusy ?? [])
        var start = SetupPage.resume(draft?.page)
        if saved != nil, draft == nil { start = .first }
        // Strength experience and place share one page here.
        if start == .place { start = .experience }
        if saved == nil, start == .join || start == .first { start = .experience }
        // A new day can leave the week without an answer: then it is asked again, not skipped.
        _page = State(initialValue: draft == nil ? start : start.resumed(weekAnswered: week.practiceAnswered))
    }

    private var sport: SportInfo? { sportSlug.flatMap { allSportsBySlug[$0] } }
    private var language: SportLanguage { SportLanguage.of(sportSlug, format: formatSlug) }

    public var body: some View {
        Group {
            if showsBirthday {
                AgeGateView(initial: athlete.birthDate, onBack: { leave(asReturning: false) }, onEligible: changeBirthday)
            } else {
                switch page {
                case .sport: sportPage
                case .week:
                    LivingWeekPage(week: $week, said: $said, writtenBusy: $writtenBusy, athleteID: athlete.id, language: language, sport: sportSlug, onBack: { go(.sport) }, onContinue: { go(.experience) })
                case .experience, .place: aroundPage
                case .join:
                    SetupJoinPage(athlete: athlete, apiClient: apiClient, onBack: { go(.experience) }) {
                        joinAnswered = true
                        go(.first)
                    }
                case .first:
                    LivingPlanPage(athlete: athlete, apiClient: apiClient, place: place ?? SetupPlace.none, language: language, week: week,
                                   answers: [("Your week", LivingWords.short(week, language), { go(.week) }),
                                             ("Strength training", strengthAnswer, { go(.experience) })],
                                   onBack: { go(.experience) }, onKept: learnFromPlan, onFinish: finish)
                }
            }
        }
        .animation(.easeInOut(duration: 0.25), value: page)
        .animation(.easeInOut(duration: 0.25), value: showsBirthday)
        .onAppear {
            Hints.settle(hasHistory: false, known: true)
            FirstOpen.markSeen()
        }
        .task(id: sportSlug) { await SportPackInstaller.install(slug: sportSlug ?? "core", context: modelContext) }
        .task(id: DeepLinkCenter.shared.pending) { _ = await SetupInvite.lookUp(apiClient) }
        .task(id: scenePhase) { await readCalendarAgain() }
        .onChange(of: answers) { _, _ in keep() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                week = SetupCalendars.renewed(week, athleteID: athlete.id)
                if page != .first { page = page.resumed(weekAnswered: week.practiceAnswered) }
            } else {
                // Saved first: the draft then remembers what is already in the plan, and nothing is added twice.
                saveChangedAnswers()
                keep()
            }
        }
        .onChange(of: athlete.id) { old, new in
            SetupCalendars.move(from: old, to: new)
            keep()
        }
    }

    // MARK: Sport

    private var sportPage: some View {
        SetupScaffold(question: 2, title: "What's your sport?", enabled: sport != nil, hidesButton: sport == nil,
                      onBack: backFromSport, onContinue: { go(.week) }) {
            SportAnswer(sport: $sportSlug, position: $positionSlug, format: $formatSlug, folded: $sportFolded)
        }
        .scrollDismissesKeyboard(.interactively)
    }

    // MARK: Experience and place, with the week above them

    private var aroundPage: some View {
        SetupScaffold(question: experience == nil || !experienceFolded ? 4 : 5,
                      title: experienceFolded ? "Where can you do strength training?" : "How long have you done strength training?",
                      line: experienceFolded ? nil : "It sets how much you start with.", button: "Build my plan",
                      enabled: experience != nil && place != nil, missing: "Pick one",
                      onBack: { go(.week) }, onContinue: buildPlan) {
            LivingWeekView(days: LivingDay.week(week), language: language, sport: sportSlug, small: true)
            if experienceFolded, let experience {
                RowGroup { PlainRow(title: experience.title, value: AppLanguage.t("Change"), opens: false) { experienceFolded = false } }
                    .accessibilityIdentifier("experience.change")
                PlaceAnswer(place: $place, equipment: $equipment, usesFullList: $usesFullList, sportSlug: sportSlug)
            } else {
                ExperienceChooser(selection: Binding(get: { experience }, set: {
                    experience = $0
                    experienceFolded = $0 != nil
                }))
            }
        }
        .animation(.easeOut(duration: 0.2), value: experienceFolded)
    }

    private var strengthAnswer: String {
        let where_: String? = switch place {
        case .gym?: "In a gym"
        case .home?: "At home"
        case .some(SetupPlace.none): "No equipment"
        case nil: nil
        }
        return [experience?.title, where_].compactMap { $0 }.map { AppLanguage.t($0) }.joined(separator: " · ")
    }

    private func buildPlan() {
        guard savePlan() else { return }
        go(SetupInvite.current != nil && !joinAnswered ? .join : .first)
    }

    // MARK: Saving

    private func savePlan() -> Bool {
        guard let sport, let place else { return false }
        SetupSave.basics(athlete, sport: sport, position: positionSlug, format: formatSlug, experience: experience, equipment: equipment,
                         context: modelContext)
        saveWeek(sport)
        try? modelContext.save()
        if place != lastPlace { RightHereStore.set(nil, on: DayKey.of(.now)) }
        lastPlace = place
        return true
    }

    /// The plan is there and an answer was changed, then the app was left: tomorrow opens Home, and it has to know the new answer.
    private func saveChangedAnswers() {
        guard !isOver, !athlete.isDeleted, !LocalWipe.isWiping, page != .first, athlete.activeSport != nil else { return }
        guard week.practiceAnswered else {
            // The practice days are open again, so nothing is written over them. A calendar that was taken out goes at once.
            SetupCalendars.connect(week, athlete: athlete, context: modelContext)
            try? modelContext.save()
            return
        }
        _ = savePlan()
    }

    /// The app was opened: what changed in the calendar since is in the week before the plan is built from it. With the plan
    /// on the page nothing moves under the athlete's eyes; Home reads the calendar again by itself.
    private func readCalendarAgain() async {
        guard scenePhase == .active, page != .first, let id = week.linked?.feedID,
              let new = await SetupCalendars.refresh(id, athleteID: athlete.id),
              !isOver, page != .first, week.linked?.feedID == id else { return }
        week.link(new)
    }

    /// "Try a change" was kept: it is saved already, and from now on it is this week's answer too.
    private func learnFromPlan() {
        let kept = LivingWeek.dates(from: .now).map { DayKey.of($0) }
        let all = athlete.competitions.map { (day: DayKey.of($0.date), id: $0.id) }
        // A competition that moved is still ours, on its new day; one added while trying becomes ours.
        var ours: [String: String] = [:]
        for game in all where games.values.contains(game.id) || kept.contains(game.day) && ours[game.day] == nil && !CalendarSync.isFromCalendar(game.id) { ours[game.day] = game.id }
        games = ours
        week.learn(practice: { PracticeOverride.hasPractice(on: $0) }, competitions: Set(all.map { $0.day }),
                   busy: { day in LivingWeek.date(day).map { BusyDays.contains($0) } ?? false })
        // Taken back while trying, then said again there: that day off isn't this setup's any more.
        writtenBusy = writtenBusy.filter(week.busy.contains)
        writtenDays = Set(writtenDays + kept.filter { PracticeOverride.hasPractice(on: $0) != nil }).sorted()
    }

    /// The same places every other page writes to. Coming here again changes what this setup wrote and nothing else.
    private func saveWeek(_ sport: SportInfo) {
        let save = LivingSave(week)
        if let weekly = save.weekly { PracticeSchedule.weekdays = weekly } else { PracticeSchedule.forget() }
        for day in save.cleared(written: writtenDays) { PracticeOverride.set(nil, on: day) }
        for (day, practice) in save.overrides { PracticeOverride.set(practice, on: day) }
        writtenDays = save.overrides.keys.sorted()
        UnsurePractice.save(save.unsure)
        let off = save.busyChanges(written: writtenBusy) { day in LivingWeek.date(day).map { BusyDays.contains($0) } ?? false }
        for day in off.add + off.remove { if let date = LivingWeek.date(day) { BusyDays.toggle(date) } }
        writtenBusy = Set(writtenBusy).union(off.add).intersection(save.busy).sorted()

        // A competition taken out somewhere else meanwhile isn't ours any more.
        games = games.filter { entry in athlete.competitions.contains { $0.id == entry.value } }
        let own = Set(games.values)
        let there = Set(athlete.competitions.filter { !own.contains($0.id) }.map { DayKey.of($0.date) })
        let changes = save.gameChanges(written: games, there: there)
        for id in changes.remove {
            if let game = athlete.competitions.first(where: { $0.id == id }) { modelContext.delete(game) }
            games = games.filter { $0.value != id }
        }
        // Only another sport changes them: a tournament told while trying a change stays a tournament.
        for game in athlete.competitions where own.contains(game.id) && game.sportSlug != sport.slug {
            game.sportSlug = sport.slug
            game.kind = SetupSave.kind(language)
        }
        for day in changes.add {
            // Midnight = "time not set" everywhere in the app (`GameTime`).
            guard let date = LivingWeek.date(day) else { continue }
            let game = Competition(sportSlug: sport.slug, date: date, kind: SetupSave.kind(language), athlete: athlete)
            modelContext.insert(game)
            games[day] = game.id
        }
        SetupCalendars.connect(week, athlete: athlete, context: modelContext)
    }

    // MARK: The draft

    private struct Answers: Equatable {
        var page: SetupPage
        var sport: String?, position: String?, format: String?, experience: String?, place: String?
        var equipment: Set<String>
        var week: LivingWeek
        var said: String
        var games: [String: String]
        var days: [String], busy: [String]
        var fullList: Bool, joined: Bool
    }

    private var answers: Answers {
        Answers(page: page, sport: sportSlug, position: positionSlug, format: formatSlug, experience: experience?.draft, place: place?.rawValue,
                equipment: equipment, week: week, said: said, games: games, days: writtenDays, busy: writtenBusy, fullList: usesFullList, joined: joinAnswered)
    }

    private func keep() {
        guard !isOver, !athlete.isDeleted, !LocalWipe.isWiping else { return }
        var draft = SetupDraft(athleteID: athlete.id, page: page.rawValue)
        draft.sportSlug = sportSlug
        draft.positionSlug = positionSlug
        draft.formatSlug = formatSlug
        draft.experience = experience?.draft
        draft.equipment = place == nil ? nil : equipment.sorted()
        // The setup from before opens with the same days should this one be switched off in between.
        draft.practiceWeekdays = week.weeklyAnswer?.sorted()
        SetupDraftStore.save(draft)
        var more = SetupWeekDraft(athleteID: athlete.id)
        more.place = place?.rawValue
        more.noFixedDays = week.noFixedDays ? true : nil
        more.usesFullList = usesFullList ? true : nil
        more.joinAnswered = joinAnswered ? true : nil
        more.living = week
        more.livingGames = games
        more.livingDays = writtenDays
        more.livingBusy = writtenBusy
        more.said = said.isEmpty ? nil : said
        SetupWeekDraft.save(more)
    }

    // MARK: Moving

    private func go(_ next: SetupPage) { page = next }

    private func backFromSport() {
        if athlete.isGuest { showsBirthday = true } else { leave(asReturning: true) }
    }

    private func changeBirthday(_ date: Date) {
        athlete.birthDate = date
        try? modelContext.save()
        ParentConsentRegion.refresh(birthDate: date)
        showsBirthday = false
    }

    private func leave(asReturning: Bool) {
        isOver = true
        OnboardingView.resumeAsReturning = asReturning
        let context = modelContext
        Task { await LocalWipe.wipe(context: context, keepParentConsent: true) }
    }

    private func finish() {
        isOver = true
        SetupDraftStore.clear()
        SetupWeekDraft.clear()
        SetupCalendars.clear()
        SetupGate.close()
    }
}

extension ExperienceAnswer {
    var title: String {
        switch self {
        case .level(let level): level.title
        case .unsure: "Not sure"
        }
    }
}

// MARK: - The week page

/// "What does your week look like?": tap a day or draw over several, for practice or a competition; or say it in one sentence.
struct LivingWeekPage: View {
    @Binding var week: LivingWeek
    @Binding var said: String
    /// The days off this setup put in itself (`LivingSetupView`).
    @Binding var writtenBusy: [String]
    let athleteID: String
    let language: SportLanguage
    let sport: String?
    let onBack: () -> Void
    let onContinue: () -> Void

    @State private var brush = LivingWeek.Brush.practice
    @State private var stroke: LivingWeek.Stroke?
    /// The week before the last change: one step back, also for "No fixed days", which clears the days.
    @State private var before: LivingWeek?
    @State private var reading: LivingReading?
    @State private var readText = ""
    /// Words whose question was answered with "Not right" or "OK": Continue doesn't ask about them a second time.
    @State private var closedText = ""
    @State private var showsHelp = false
    @State private var picksCalendar = false
    @State private var editing: LivingWeek.Brush?
    @State private var picks = 0
    @FocusState private var typing: Bool
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var dates: [Date] { LivingWeek.dates(from: .now) }

    var body: some View {
        ScrollViewReader { place in
            page.onChange(of: typing) { _, now in
                guard now else { return }
                // On a small phone the keyboard leaves only the text in view: once it is up, the whole field stands above it.
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(350))
                    guard typing else { return }
                    withAnimation(.easeOut(duration: 0.2)) { place.scrollTo("living.sayRow", anchor: .bottom) }
                }
            }
            .onChange(of: reading == nil) { _, isGone in
                guard !isGone else { return }
                // The keyboard goes, the question comes: the page starts at its title again, never half behind the bar.
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(350))
                    guard reading != nil else { return }
                    withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) { place.scrollTo("setup.top", anchor: .top) }
                }
            }
        }
    }

    private var page: some View {
        SetupScaffold(question: 3, title: "What does your week look like?", line: reading != nil ? nil : typeSize.isAccessibilitySize ? "Tap your days." : "Tap your days, or draw across them.",
                      button: reading == nil ? "Continue" : "OK",
                      enabled: week.practiceAnswered || isUnread || reading != nil, missing: LivingExample.daysFirst(language),
                      // A question has its own answers, and nothing at the foot competes with them.
                      hidesButton: typing || reading.map { !isNotice($0) } ?? false,
                      onBack: onBack, onContinue: { if reading == nil { next() } else { close() } }) {
            VStack(alignment: .leading, spacing: Space.m) {
                LivingWeekView(days: LivingDay.week(week, reading: reading), language: language, sport: sport, brush: brush, onTap: tap, onDraw: draw)
                    .disabled(reading != nil)
                if let reading {
                    question(reading)
                } else {
                    brushes
                    sentences
                    calendarRow
                }
            }
            if reading == nil { own }
        }
        .scrollDismissesKeyboard(.immediately)
        .animation(.easeOut(duration: 0.2), value: reading)
        .sensoryFeedback(Haptics.pick, trigger: picks)
        .sheet(item: $editing) { brush in
            LivingDaysSheet(brush: brush, week: Binding(get: { week }, set: { change($0) }), language: language)
        }
        .sheet(isPresented: $showsHelp) { SupportSheet() }
        .sheet(isPresented: $picksCalendar) {
            AddCalendarSheet(sportName: sport.flatMap { allSportsBySlug[$0]?.name } ?? "", startsOnPhone: true) { feed, events in
                SetupCalendars.pick(feed, events, athleteID: athleteID)
                var new = week
                new.unlink()
                new.link(SetupCalendars.reading(feed, events))
                change(new)
                picksCalendar = false
            }
        }
    }

    /// What was typed is read before the page goes on, also without the arrow: it could be the one sentence that matters.
    private func next() {
        if isUnread { return read() }
        typing = false
        said = ""
        onContinue()
    }

    /// Only something to read, nothing to choose: the one button at the foot is its "OK". Help and an emergency keep theirs beside
    /// the way to get help.
    private func isNotice(_ reading: LivingReading) -> Bool {
        reading.isEmpty && reading.mustNotBeLost.isEmpty && reading.asks.isEmpty && !reading.support && reading.safety != TellSafety.emergency
    }

    private var isUnread: Bool { !words.isEmpty && words != closedText }

    // MARK: Drawing

    private func change(_ new: LivingWeek) {
        // Back to the week: the keyboard goes, and Continue is there again.
        typing = false
        guard new != week else { return }
        before = week
        week = new
        picks += 1
    }

    private func tap(_ date: Date) {
        var new = week
        new.toggle(brush, on: date)
        change(new)
    }

    private func draw(_ draw: LivingWeekView.Draw) {
        switch draw {
        case .began(let index):
            typing = false
            stroke = LivingWeek.Stroke(brush, from: index, in: week, dates: dates)
            before = week
            paint(to: index)
        case .moved(let index): paint(to: index)
        case .ended: stroke = nil
        }
    }

    private func paint(to index: Int) {
        guard let stroke else { return }
        let new = stroke.week(to: index)
        if new != week {
            week = new
            picks += 1
        }
    }

    private var brushes: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: Space.xs) {
                Text("A tap adds").font(.subheadline).foregroundStyle(AppTheme.secondaryText)
                Spacer(minLength: 0)
                // Its place is kept from the start: nothing moves under the finger when it comes.
                if let before, before != week {
                    Button {
                        // Only the change goes back, not the time: a calendar read again since stays as it is now.
                        week = SetupCalendars.renewed(before, athleteID: athleteID)
                        self.before = nil
                        picks += 1
                    } label: {
                        Text("Undo")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(AppTheme.ink)
                            .padding(.leading, Space.l)
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.pressable)
                    .accessibilityIdentifier("living.undo")
                }
            }
            .frame(minHeight: 44)
            WrapLayout(spacing: Space.xs) {
                chip(.practice, language.Practice)
                chip(.game, language.Event)
            }
        }
    }

    private func chip(_ kind: LivingWeek.Brush, _ title: String) -> some View {
        Button {
            typing = false
            brush = kind
        } label: {
            HStack(spacing: Space.xs) {
                Circle().fill(kind == .practice ? AppTheme.orange : AppTheme.green).frame(width: 10, height: 10)
                Text(title).font(.headline).foregroundStyle(AppTheme.ink)
            }
            .padding(.horizontal, Space.m)
            .frame(minHeight: 44)
            .selectableSurface(brush == kind, shape: Capsule())
        }
        .buttonStyle(.pressable)
        .accessibilityAddTraits(brush == kind ? .isSelected : [])
        .accessibilityIdentifier("living.brush.\(kind.rawValue)")
    }

    // MARK: The same in words

    @ViewBuilder
    private var sentences: some View {
        let practice = LivingWords.practice(week), games = LivingWords.games(week), busy = LivingWords.busy(week)
        if practice != nil || games != nil || busy != nil {
            RowGroup {
                if let practice {
                    SetupAnswerRow(title: language.Practice, value: practice) { editing = .practice }
                        .accessibilityIdentifier("living.edit.practice")
                }
                if practice != nil, games != nil { HomeRule() }
                if let games {
                    SetupAnswerRow(title: language.Events, value: games) { editing = .game }
                        .accessibilityIdentifier("living.edit.game")
                }
                if let busy {
                    if practice != nil || games != nil { HomeRule() }
                    Menu {
                        Section {
                            ForEach(week.busy.sorted().compactMap { LivingWeek.date($0) }, id: \.self) { date in
                                Button(WeekBendView.title(date), role: .destructive) {
                                    var new = week
                                    new.busy.remove(DayKey.of(date))
                                    change(new)
                                }
                            }
                        } header: { Text("Remove") }
                    } label: { SetupAnswerFace(title: PlanRecord.cantTrain, value: busy, symbol: "chevron.up.chevron.down") }
                        .accessibilityIdentifier("living.edit.busy")
                }
            }
        }
        // Answers for a week without practice in it. They clear nothing the athlete drew: with days on the page they are gone.
        if week.weekly.isEmpty, week.days.isEmpty, week.linked?.hasPractice != true {
            FitRow(spacing: Space.xs) {
                ChoicePill(title: "No fixed days", isSelected: week.noFixedDays) {
                    var new = week
                    if new.noFixedDays { new.noFixedDays = false } else { new.answerNoFixedDays() }
                    change(new)
                }
                ChoicePill(title: "Not sure yet", isSelected: week.notSure) {
                    var new = week
                    if new.notSure { new.notSure = false } else { new.answerNotSure() }
                    change(new)
                }
            }
        }
    }

    // MARK: The calendar that has it already

    /// The one way to fill the week that asks for no day at all, and keeps it right afterwards.
    @ViewBuilder
    private var calendarRow: some View {
        if let linked = week.linked {
            // One connected before this setup is changed in My week, where it was connected.
            let isOurs = SetupCalendars.all(athleteID: athleteID).contains { $0.feed.id == linked.feedID }
            RowGroup {
                Menu {
                    Button("Another calendar") { picksCalendar = true }
                    Button("Don't use it", role: .destructive) {
                        var new = week
                        new.unlink()
                        change(new)
                    }
                } label: {
                    SetupAnswerFace(title: "From your calendar", value: linked.name + "\n" + LivingWords.calendar(linked, language),
                                    symbol: isOurs ? "chevron.up.chevron.down" : "checkmark")
                }
                .disabled(!isOurs)
                .accessibilityIdentifier("living.calendar.linked")
            }
        } else if ScheduleStore.feeds.isEmpty || !SetupCalendars.all(athleteID: athleteID).isEmpty {
            RowGroup {
                PlainRow(title: "Already in your calendar?", value: AppLanguage.t("Use it")) {
                    typing = false
                    picksCalendar = true
                }
                .accessibilityIdentifier("living.calendar")
            }
        }
    }

    // MARK: In the athlete's own words

    private var own: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            // Very large text would cut the example in the field: there it stands above it.
            let example = AppLanguage.t(LivingExample.text(for: language)), large = typeSize.isAccessibilitySize
            QuestionLabel("Or say it", detail: large ? example : nil)
            HStack(spacing: Space.xs) {
                TextField(large ? "" : example, text: $said, axis: .vertical)
                    .lineLimit(1...4)
                    .font(.body)
                    .foregroundStyle(AppTheme.ink)
                    .focused($typing)
                    .submitLabel(.done)
                    .onSubmit(read)
                    .accessibilityLabel("Or say it")
                    .fieldSurface(cornerRadius: Radius.control)
                    .accessibilityIdentifier("living.say")
                if !words.isEmpty {
                    CircleIconButton(systemImage: "arrow.up", accessibilityLabel: "Read it", action: read)
                        .accessibilityIdentifier("living.read")
                }
            }
            .padding(.bottom, Space.xs)
            .id("living.sayRow")
        }
        // Return on the keyboard of a growing field writes a new line; here it means "read it".
        .onChange(of: said) { _, text in
            guard text.contains("\n") else { return }
            said = text.replacingOccurrences(of: "\n", with: " ")
            read()
        }
    }

    private var words: String { said.trimmingCharacters(in: .whitespacesAndNewlines) }

    private func read() {
        typing = false
        // Only spaces or an empty line: the example in the field comes back.
        guard !words.isEmpty else { return said = "" }
        readText = words
        reading = LivingReading.read(words, locale: AppLanguage.locale)
    }

    private func question(_ reading: LivingReading) -> some View {
        VStack(alignment: .leading, spacing: Space.m) {
            Text(verbatim: LivingWords.quoted(readText))
                .font(.body)
                .foregroundStyle(AppTheme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
            // Before anything about the week: what to do now, in the words the app always uses.
            if reading.support { helpOffer }
            if let safety = reading.safety, !asksPlace(reading) || safety != TellSafety.pain {
                Label { Text(AppLanguage.t(safety)).fixedSize(horizontal: false, vertical: true) } icon: { Image(systemName: "exclamationmark.triangle") }
                    .font(.body.weight(.medium))
                    .foregroundStyle(AppTheme.danger)
                    .accessibilityIdentifier("living.safety")
                if reading.safety == TellSafety.emergency { EmergencyCallButton() }
            }
            if !reading.mustNotBeLost.isEmpty {
                let names = TellPage.Words(event: language.event)
                ForEach(Array(reading.mustNotBeLost.enumerated()), id: \.offset) { _, item in
                    VStack(alignment: .leading, spacing: Space.xxs) {
                        Text(verbatim: names.title(item)).font(.body.weight(.medium)).foregroundStyle(AppTheme.ink)
                        Text(names.line(item)).font(.subheadline).foregroundStyle(AppTheme.secondaryText)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityElement(children: .combine)
                }
                FitRow(spacing: Space.xs) {
                    ChoicePill(title: "Save it", isSelected: false) { settle(save: true) }
                    ChoicePill(title: "Not right", isSelected: false) { settle(save: false) }
                }
            } else if let ask = reading.asks.first {
                // Where it hurts, or whether the head was hit: the same questions as in Tell ATHLE, before the days.
                TellQuestionView(question: TellQuestion(ask), words: TellPage.Words(event: language.event), onAnswer: answer) { answer(TellAnswer()) }
                    .id(ask)
            } else if reading.isEmpty {
                if reading.safety == nil, !reading.support {
                    Text("No days found in that. Tap them instead, or name the weekdays.")
                        .font(.body)
                        .foregroundStyle(AppTheme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if !isNotice(reading) { ChoicePill(title: "OK", isSelected: false) { close() } }
            } else {
                VStack(alignment: .leading, spacing: Space.xs) {
                    QuestionLabel("Is this right?")
                    ForEach(LivingWords.read(reading, language), id: \.self) { line in
                        Text(verbatim: line).font(.body).foregroundStyle(AppTheme.ink).fixedSize(horizontal: false, vertical: true)
                    }
                    if reading.leftSomething {
                        Text("Part of it isn't about these days, so it's left out.")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                VStack(spacing: Space.xs) {
                    if reading.asksHowOften {
                        ChoicePill(title: "Yes, every week", isSelected: false) { accept(everyWeek: true) }
                        ChoicePill(title: "Yes, only this week", isSelected: false) { accept(everyWeek: false) }
                    } else {
                        ChoicePill(title: "Yes", isSelected: false) { accept(everyWeek: false) }
                    }
                    ChoicePill(title: "Not right", isSelected: false) {
                        close()
                        typing = true
                    }
                }
            }
        }
        .transition(.opacity)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("living.question")
    }

    private func accept(everyWeek: Bool) {
        guard let reading else { return }
        change(reading.added(to: week, everyWeek: everyWeek))
        said = ""
        self.reading = nil
    }

    private func close() {
        closedText = readText
        reading = nil
    }

    private func asksPlace(_ reading: LivingReading) -> Bool {
        guard reading.mustNotBeLost.isEmpty, case .painPlace? = reading.asks.first else { return false }
        return true
    }

    /// Pain and a knock to the head are answered on their own; the days that were read with them come right after.
    private func settle(save: Bool) {
        guard var now = reading else { return }
        if save { for item in now.mustNotBeLost { keep(item) } }
        now.settle()
        show(now)
    }

    private func answer(_ answer: TellAnswer) {
        guard var now = reading else { return }
        for item in answer.proposals { keep(item) }
        now.answered(headKnock: answer.proposals.contains(.headKnock), emergency: answer.emergency)
        show(now)
    }

    private func show(_ now: LivingReading) {
        if now.isEmpty { said = "" }
        reading = now.isOpen ? now : nil
    }

    /// Saved where Tell ATHLE saves it, so the first plan already knows.
    private func keep(_ item: TellParser.Proposal) {
        switch item {
        case .pain(let areas, let level): ToldHealth.save(areas: areas, level: level)
        case .headKnock: ToldHealth.saveHeadKnock()
        case .dayStatus(let status, let from, let days): if let status = DayStatus(rawValue: status) { DayStatusStore.schedule(status, from: from, days: days) }
        case .busy(let from, _):
            // After an emergency the day off belongs to the emergency: no answer here takes it out again.
            if !BusyDays.contains(from) { BusyDays.toggle(from) }
            let day = DayKey.of(from)
            week.busy.remove(day)
            writtenBusy.removeAll { $0 == day }
        default: break
        }
    }

    private var helpOffer: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            QuestionLabel("Need to talk to someone?")
            Text("You don't have to sort it out alone. Talking helps — to a parent, a coach, a teacher, or someone at a helpline.")
                .font(.subheadline)
                .foregroundStyle(AppTheme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
            Button { showsHelp = true } label: { HeroCTALabel("Free, confidential help") }
                .buttonStyle(.primary)
        }
        .accessibilityIdentifier("living.help")
    }
}

extension LivingWeek.Brush: Identifiable {
    public var id: String { rawValue }
}

// MARK: - One day differently

/// Every day by itself: every week, only this once, maybe, not this week. And the competitions with their dates.
struct LivingDaysSheet: View {
    let brush: LivingWeek.Brush
    @Binding var week: LivingWeek
    let language: SportLanguage
    @Environment(\.dismiss) private var dismiss
    @State private var newDate = Calendar.current.date(byAdding: .day, value: 7, to: Calendar.current.startOfDay(for: .now)) ?? .now
    @State private var picksDate = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.l) {
                    if brush == .practice {
                        practice
                        // One week holds every sport's days; which sport they belong to is asked nowhere, so it is said here.
                        Text(language.practice == "training" ? "You do another sport too? Set its training days here as well. Later you can add the sport in Me."
                                                             : "You play another sport too? Set its practice days here as well. Later you can add the sport in Me.")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                    } else {
                        competitions
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, Layout.page)
                .padding(.vertical, Space.m)
            }
            .appScreen()
            .sheetBar(brush == .practice ? language.Practice : language.Events, onClose: { dismiss() })
        }
        .presentationDetents([.medium, .large])
    }

    private var practice: some View {
        RowGroup {
            ForEach(Array(LivingWeek.dates(from: .now).enumerated()), id: \.element) { index, date in
                if index > 0 { HomeRule() }
                let now = week.practice(on: date), covered = week.isCovered(date), planned = week.linked?.practice[DayKey.of(date)] == true
                // The calendar answers for its days: there it is only "yes, as it says" or "not this time".
                let options: [LivingWeek.Practice] = !covered ? [.weekly, .once, .unsure, .off] : planned ? [.once, .off] : [.once, .unsure]
                Menu {
                    Picker(LivingWords.day(date), selection: Binding(get: { now }, set: { new in week.setPractice(new, on: date) })) {
                        ForEach(options, id: \.self) { option in
                            Text(LivingWords.often(option, planned: planned)).tag(LivingWeek.Practice?.some(option))
                        }
                        if !planned { Text(LivingWords.often(nil)).tag(LivingWeek.Practice?.none) }
                    }
                } label: {
                    HStack(spacing: Space.s) {
                        Text(verbatim: WeekBendView.title(date)).foregroundStyle(AppTheme.ink)
                        Spacer(minLength: Space.xs)
                        Text(LivingWords.often(now, planned: planned)).foregroundStyle(AppTheme.secondaryText)
                        Image(systemName: "chevron.up.chevron.down").font(.footnote).foregroundStyle(AppTheme.mutedText).accessibilityHidden(true)
                    }
                    .font(.body)
                    .multilineTextAlignment(.leading)
                    .frame(minHeight: 52)
                    .contentShape(Rectangle())
                }
                .accessibilityIdentifier("living.often.\(DayKey.of(date))")
            }
        }
    }

    private var competitions: some View {
        VStack(alignment: .leading, spacing: Space.l) {
            let dates = week.allGames.sorted().compactMap { LivingWeek.date($0) }
            if !dates.isEmpty {
                RowGroup {
                    ForEach(Array(dates.enumerated()), id: \.element) { index, date in
                        if index > 0 { HomeRule() }
                        HStack(spacing: Space.s) {
                            Text(verbatim: WeekBendView.title(date)).font(.body).foregroundStyle(AppTheme.ink)
                            Spacer(minLength: Space.xs)
                            Menu {
                                if week.games.contains(DayKey.of(date)) {
                                    Button("Next 4 weeks too") {
                                        var new = week
                                        for day in LivingWeek.repeats(of: date, weeks: 5) { new.setGame(true, on: day) }
                                        week = new
                                    }
                                }
                                Button("Remove", role: .destructive) { week.setGame(false, on: date) }
                            } label: { CircleIconFace(systemImage: "ellipsis") }
                                .accessibilityLabel(tr("Change \(WeekBendView.title(date))"))
                        }
                        .frame(minHeight: 52)
                    }
                }
            }
            if picksDate {
                DatePicker("Date", selection: $newDate, in: Calendar.current.startOfDay(for: .now)..., displayedComponents: .date)
                    .datePickerStyle(.graphical)
                    .tint(AppTheme.accent)
                Button("Add") {
                    week.setGame(true, on: newDate)
                    picksDate = false
                }
                .buttonStyle(.primary)
            } else {
                QuietLink("Add a later date") { picksDate = true }
            }
        }
    }
}

// MARK: - An answer and the way back to it

/// What was said, one fact a line under its name, over the whole width: beside the name "Every week: Mon, Tue" broke in the middle.
struct SetupAnswerRow: View {
    let title: String
    let value: String
    let action: () -> Void

    var body: some View {
        Button(action: action) { SetupAnswerFace(title: title, value: value) }
            .buttonStyle(.pressable)
    }
}

struct SetupAnswerFace: View {
    let title: String
    let value: String
    var symbol = "chevron.right"

    var body: some View {
        HStack(spacing: Space.s) {
            VStack(alignment: .leading, spacing: Space.xxs) {
                Text(title).font(.subheadline).foregroundStyle(AppTheme.secondaryText)
                Text(verbatim: value).font(.body).foregroundStyle(AppTheme.ink)
            }
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            Image(systemName: symbol)
                .font(.footnote.weight(.medium))
                .foregroundStyle(AppTheme.mutedText)
                .accessibilityHidden(true)
        }
        .padding(.vertical, Space.s)
        .frame(minHeight: 60)
        .contentShape(Rectangle())
    }
}

// MARK: - Words

extension LivingWords {
    /// `planned`: the calendar has a practice that day.
    static func often(_ practice: LivingWeek.Practice?, planned: Bool = false) -> String {
        switch practice {
        case .once? where planned: AppLanguage.t("In your calendar")
        case .weekly?: AppLanguage.t("Every week")
        case .once?: AppLanguage.t("Only this week")
        case .unsure?: AppLanguage.t("Not sure yet")
        case .off?: AppLanguage.t("Not this week")
        case nil: AppLanguage.t("No")
        }
    }

    /// What to expect from the calendar in the week: it keeps the days right, or the practice days are still missing.
    static func calendar(_ calendar: LivingCalendar, _ language: SportLanguage) -> String {
        if calendar.hasPractice { return AppLanguage.t("Changes in it arrive by themselves.") }
        return AppLanguage.t(language.practice == "training" ? "It has no training in these seven days. Tap the days you train." : "It has no practice in these seven days. Tap the days you practice.")
    }

    /// The athlete's own words in the quotation marks of the app's language: „…“, «…», 「…」.
    static func quoted(_ text: String) -> String {
        let language = AppLanguage.current, locale = Locale(identifier: language)
        let space = language.hasPrefix("fr") ? "\u{202F}" : ""
        return (locale.quotationBeginDelimiter ?? "“") + space + text + space + (locale.quotationEndDelimiter ?? "”")
    }

    private static func shortDays(_ dates: [Date]) -> String { list(dates.map { TimeText.weekdayShort($0) }) }

    /// "Every week: Mon, Tue" and what differs, one line each; nil without a practice day.
    static func practice(_ week: LivingWeek) -> String? {
        let dates = LivingWeek.dates(from: .now)
        func days(_ kinds: Set<LivingWeek.Practice>) -> [Date] { dates.filter { week.practice(on: $0).map(kinds.contains) ?? false } }
        var lines: [String] = []
        // For its days the calendar is the answer, so a weekday it doesn't have isn't listed as one.
        let weekly = dates.filter { week.weekly.contains(Calendar.current.component(.weekday, from: $0)) && (!week.isCovered($0) || week.days[DayKey.of($0)] == .once) }
        let planned = dates.filter { week.isFromCalendar($0) }
        let once = days([.once]).filter { !planned.contains($0) && !weekly.contains($0) }, maybe = days([.unsure]), off = days([.off])
        if weekly.count == 7 { lines.append(tr("Every day")) } else if !weekly.isEmpty { lines.append(tr("Every week: \(shortDays(weekly))")) }
        if !planned.isEmpty { lines.append(tr("In your calendar: \(shortDays(planned))")) }
        if !once.isEmpty { lines.append(tr("Only this week: \(shortDays(once))")) }
        if !maybe.isEmpty { lines.append(tr("Maybe: \(shortDays(maybe))")) }
        if !off.isEmpty { lines.append(tr("Not this week: \(shortDays(off))")) }
        return lines.isEmpty ? nil : lines.joined(separator: "\n")
    }

    /// "Sat, Jan 2, Sat, Jan 9" would read as four things: each date stands on its own line.
    static func games(_ week: LivingWeek) -> String? { dated(week.allGames) }

    static func busy(_ week: LivingWeek) -> String? { dated(week.busy) }

    private static func dated(_ days: Set<String>) -> String? {
        let dates = days.sorted().compactMap { LivingWeek.date($0) }
        guard !dates.isEmpty else { return nil }
        var lines = dates.prefix(3).map(date)
        if dates.count > 3 { lines.append("+\(dates.count - 3)") }
        return lines.joined(separator: "\n")
    }

    static func date(_ date: Date) -> String {
        date.formatted(Date.FormatStyle(locale: AppLanguage.locale).weekday(.abbreviated).month(.abbreviated).day())
    }

    static func read(_ reading: LivingReading, _ language: SportLanguage) -> [String] {
        func days(_ keys: Set<String>) -> [Date] { keys.sorted().compactMap { LivingWeek.date($0) } }
        var out: [String] = []
        let practice = days(reading.practice), off = days(reading.off), games = days(reading.games)
        let name = AppLanguage.t(language.Practice)
        if !practice.isEmpty {
            // Days after this week keep their date: "Mon" alone would be the wrong Monday.
            let last = LivingWeek.dates(from: .now).last ?? .now
            let text = practice.contains { $0 > last } ? list(practice.map(date)) : shortDays(practice)
            out.append(reading.saidWeekly ? tr("\(name), every week: \(text)") : "\(name): \(text)")
        }
        if !off.isEmpty { out.append(tr("No practice: \(list(off.map(date)))")) }
        if !reading.busy.isEmpty { out.append("\(AppLanguage.t(PlanRecord.cantTrain)): \(list(days(reading.busy).map(date)))") }
        if !games.isEmpty { out.append("\(AppLanguage.t(language.Event)): \(list(games.map(date)))") }
        return out
    }

    /// The whole week in one line, for the row that leads back to it.
    static func short(_ week: LivingWeek, _ language: SportLanguage) -> String {
        var lines: [String] = []
        if let practice = practice(week) { lines.append(practice) }
        else if week.noFixedDays { lines.append(AppLanguage.t("No fixed days")) }
        else if week.notSure { lines.append(AppLanguage.t("Not sure yet")) }
        if let games = games(week) { lines.append(games) }
        if let busy = busy(week) { lines.append("\(AppLanguage.t(PlanRecord.cantTrain)): \(busy.replacingOccurrences(of: "\n", with: ", "))") }
        return lines.joined(separator: "\n")
    }
}
#endif
