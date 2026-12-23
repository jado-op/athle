import SwiftData
import SwiftUI

/// The setup after the birthday (#40, change 2): sport, strength experience, place, week — and then the plan's own first
/// workout. A tap selects, the button moves on; nothing is preselected; every answer is kept at once (`SetupDraft`,
/// `SetupWeekDraft`), so a closed app opens the same page again (B042). Nothing opens over these pages.
///
/// The plan is saved with "Build my plan"; the page after it stays until the athlete starts, or looks around (`SetupGate`).
@MainActor
public struct SetupFlowView: View {
    let athlete: Athlete
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase

    @State private var page: SetupPage
    /// Back from the sport: the birthday again, with its date in it. Changing it changes this athlete, nothing is lost.
    @State private var showsBirthday = false
    @State private var sportSlug: String?
    @State private var positionSlug: String?
    @State private var formatSlug: String?
    /// The tiles are folded away: a sport is picked and its positions show.
    @State private var sportFolded: Bool
    @State private var experience: ExperienceAnswer?
    @State private var place: SetupPlace?
    @State private var equipment: Set<String>
    @State private var usesFullList: Bool
    @State private var showsFullList = false
    @State private var practiceDays: Set<Int>
    @State private var noFixedDays: Bool
    @State private var game: SetupGame?
    @State private var joinAnswered: Bool
    @State private var gameID: String?

    private let apiClient = APIClient(baseURL: AppConfig.backendBaseURL)

    public init(athlete: Athlete) {
        self.athlete = athlete
        let draft = SetupDraftStore.load(athleteID: athlete.id)
        let week = SetupWeekDraft.load(athleteID: athlete.id)
        // An account without a finished setup, or a phone closed on the last page: what is known is filled in.
        let saved = athlete.activeSport
        let slug = draft?.sportSlug ?? saved?.sportSlug
        _sportSlug = State(initialValue: slug)
        _positionSlug = State(initialValue: draft == nil ? saved?.positionSlug : draft?.positionSlug)
        _formatSlug = State(initialValue: draft == nil ? saved?.formatSlug : draft?.formatSlug)
        _sportFolded = State(initialValue: slug != nil)
        _experience = State(initialValue: ExperienceAnswer(draft: draft?.experience) ?? ExperienceAnswer.saved)
        _place = State(initialValue: week?.place.flatMap(SetupPlace.init(rawValue:)))
        _equipment = State(initialValue: Set(draft?.equipment ?? athlete.equipmentAvailable))
        _usesFullList = State(initialValue: week?.usesFullList ?? false)
        _practiceDays = State(initialValue: Set(draft?.practiceWeekdays ?? []))
        _noFixedDays = State(initialValue: week?.noFixedDays ?? false)
        _game = State(initialValue: week?.game.flatMap(SetupGame.init(rawValue:)))
        _joinAnswered = State(initialValue: week?.joinAnswered ?? false)
        _gameID = State(initialValue: week?.gameID)
        var start = SetupPage.resume(draft?.page)
        if saved != nil, draft == nil { start = .first }
        // A page after the questions needs the saved plan it shows.
        if saved == nil, start == .join || start == .first { start = .week }
        _page = State(initialValue: start)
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
                case .experience: experiencePage
                case .place: placePage
                case .week: weekPage
                case .join:
                    SetupJoinPage(athlete: athlete, apiClient: apiClient, onBack: { go(.week) }) {
                        joinAnswered = true
                        go(.first)
                    }
                case .first:
                    SetupFirstWorkoutPage(athlete: athlete, apiClient: apiClient, place: place ?? SetupPlace.none, language: language,
                                          onBack: { go(.week) }, onFinish: finish)
                }
            }
        }
        .animation(.easeInOut(duration: 0.25), value: page)
        .animation(.easeInOut(duration: 0.25), value: showsBirthday)
        .onAppear {
            // Somebody setting up now has never seen the app: hints are theirs, "What's new" isn't.
            Hints.settle(hasHistory: false, known: true)
            FirstOpen.markSeen()
        }
        // The library loads while the questions are answered, for the sport as soon as it is known (F008).
        .task(id: sportSlug) { await SportPackInstaller.install(slug: sportSlug ?? "core", context: modelContext) }
        .task(id: DeepLinkCenter.shared.pending) { _ = await SetupInvite.lookUp(apiClient) }
        .onChange(of: answers) { _, _ in keep() }
        .onChange(of: scenePhase) { _, phase in if phase != .active { keep() } }
        // Joining a team signs in: the account's id is the athlete's from then on, and so is the draft.
        .onChange(of: athlete.id) { _, _ in keep() }
    }

    // MARK: Page 3, sport

    private var sportPage: some View {
        SetupScaffold(question: SetupPage.sport.question, title: "What's your sport?", enabled: sport != nil, missing: "Pick your sport",
                      onBack: backFromSport, onContinue: { go(.experience) }) {
            if sportFolded, let sport {
                HStack(spacing: Space.s) {
                    Image(systemName: SportIcon.name(for: sport.slug))
                        .font(.system(size: 22))
                        .foregroundStyle(AppTheme.ink)
                        .accessibilityHidden(true)
                    Text(sport.name)
                        .scaledFont(size: 20, weight: .medium, relativeTo: .title3)
                        .foregroundStyle(AppTheme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: Space.xs)
                    QuietLink("Change") { sportFolded = false }
                        .accessibilityIdentifier("sport.change")
                }
                if sport.hasRoleChoice {
                    PositionChips(sport: sport, position: $positionSlug, format: $formatSlug)
                }
            } else {
                SportChooser(selection: Binding(get: { sportSlug }, set: { pickSport($0) }))
            }
        }
    }

    private func pickSport(_ slug: String?) {
        // The same sport again keeps the position and the format (B047).
        if !SetupSports.keepsRole(configured: sportSlug, picked: slug) {
            positionSlug = nil
            formatSlug = nil
        }
        sportSlug = slug
        sportFolded = slug != nil
    }

    // MARK: Page 4, experience

    private var experiencePage: some View {
        SetupScaffold(question: SetupPage.experience.question, title: "How long have you done strength training?",
                      line: "It sets how much you start with.", enabled: experience != nil, missing: "Pick one",
                      onBack: { go(.sport) }, onContinue: { go(.place) }) {
            ExperienceChooser(selection: $experience)
        }
    }

    // MARK: Page 5, place

    private var placePage: some View {
        SetupScaffold(question: SetupPage.place.question, title: "Where can you do strength training?", enabled: place != nil, missing: "Pick one",
                      onBack: { go(.experience) }, onContinue: { go(.week) }) {
            VStack(alignment: .leading, spacing: Space.s) {
                placeRow(.gym, "In a gym", "Weights and machines")
                placeRow(.home, "At home", "With what I have there")
                placeRow(.none, "No equipment", "Just my body")
            }
            .sensoryFeedback(Haptics.pick, trigger: place)
            if let place {
                if place != .gym, !usesFullList {
                    VStack(alignment: .leading, spacing: Space.s) {
                        QuestionLabel("Got any of these?")
                        WrapLayout(spacing: Space.xs) {
                            ForEach(SetupPlace.extras, id: \.self) { tag in
                                let on = equipment.contains(tag)
                                Button {
                                    if on { equipment.remove(tag) } else { equipment.insert(tag) }
                                } label: { Chip(displayName(forSlug: tag), isSelected: on) }
                                    .buttonStyle(.pressable)
                            }
                        }
                    }
                }
                if place != .none {
                    QuietLink("Pick from the full list") {
                        usesFullList = true
                        showsFullList = true
                    }
                }
            }
        }
        .sheet(isPresented: $showsFullList) {
            StepScaffold(title: "What can you train with?", subtitle: "Your plan only ever uses what you pick here.", buttonTitle: "Done",
                         onClose: { showsFullList = false }, onContinue: { showsFullList = false }) {
                EquipmentChooser(selection: $equipment, sportSlug: sportSlug)
            }
        }
    }

    private func placeRow(_ option: SetupPlace, _ title: String, _ detail: String) -> some View {
        Button {
            guard place != option else { return }
            place = option
            // Another place, another set of things; the full list starts from it.
            equipment = option.kit
            usesFullList = false
        } label: {
            OptionRow(title: title, subtitle: detail, isSelected: place == option)
        }
        .buttonStyle(.pressable)
        .accessibilityIdentifier("place.\(option.rawValue)")
    }

    // MARK: Page 6, week

    private var daysAnswered: Bool { noFixedDays || !practiceDays.isEmpty }

    private var weekPage: some View {
        SetupScaffold(question: SetupPage.week.question, title: SetupWeek.question(sportSlug: sportSlug, language: language),
                      line: "Your workouts go around it.", button: "Build my plan", enabled: daysAnswered && game != nil,
                      missing: daysAnswered ? "Answer the last question" : "Pick your days",
                      onBack: { go(.place) }, onContinue: buildPlan) {
            VStack(alignment: .leading, spacing: Space.m) {
                SetupDayPicker(days: $practiceDays)
                    .onChange(of: practiceDays) { _, days in if !days.isEmpty { noFixedDays = false } }
                ChoicePill(title: "No fixed days", isSelected: noFixedDays) {
                    noFixedDays.toggle()
                    if noFixedDays { practiceDays = [] }
                }
            }
            if daysAnswered {
                VStack(alignment: .leading, spacing: Space.s) {
                    QuestionLabel(SetupWeek.gameQuestion(language))
                    FitRow(spacing: Space.xs) {
                        ChoicePill(title: "No", isSelected: game == .no) { game = .no }
                        ChoicePill(title: "Today", isSelected: game == .today) { game = .today }
                        ChoicePill(title: "Tomorrow", isSelected: game == .tomorrow) { game = .tomorrow }
                    }
                }
                .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.2), value: daysAnswered)
    }

    private func buildPlan() {
        guard savePlan() else { return }
        go(SetupInvite.current != nil && !joinAnswered ? .join : .first)
    }

    // MARK: Saving

    /// Writes the answers into the app's own places. Going back and coming here again changes them, it never adds a second sport
    /// or a second game.
    private func savePlan() -> Bool {
        guard let sport, let place else { return false }
        // First, so the root view stays on the setup while the sport appears (`SetupGate.shows`).
        SetupGate.open(on: DayKey.of(.now))
        athlete.equipmentAvailable = equipment.sorted()
        UserDefaults.standard.set(true, forKey: "setup.equipmentAnswered")
        experience?.save()
        // Nobody was asked for the season: the sport's usual months stand in, and the plan knows that they are only that.
        let usual = SeasonDefaults.dates(for: sport)
        if let existing = athlete.activeSport {
            if existing.sportSlug != sport.slug {
                existing.sportSlug = sport.slug
                existing.seasonStart = usual.start
                existing.seasonEnd = max(usual.start, usual.end)
                SeasonAnswer.markUnknown()
            }
            existing.positionSlug = positionSlug
            existing.formatSlug = formatSlug
        } else {
            modelContext.insert(AthleteSport(sportSlug: sport.slug, positionSlug: positionSlug, formatSlug: formatSlug, seasonStart: usual.start,
                                             seasonEnd: max(usual.start, usual.end), isPrimary: true, athlete: athlete))
            SeasonAnswer.markUnknown()
        }
        PracticeSchedule.weekdays = noFixedDays ? [] : practiceDays
        saveGame(sport)
        try? modelContext.save()
        // "At the gym right now" from an earlier try doesn't outlive another place.
        if place != lastPlace { RightHereStore.set(nil, on: DayKey.of(.now)) }
        lastPlace = place
        return true
    }

    @State private var lastPlace: SetupPlace?

    /// The one game this page can put in, with its time not set. Kept by its id until the setup is over.
    private func saveGame(_ sport: SportInfo) {
        let date = game?.date(from: .now, calendar: .current)
        if let id = gameID, let old = athlete.competitions.first(where: { $0.id == id }) {
            if let date {
                old.date = date
                old.sportSlug = sport.slug
                return
            }
            modelContext.delete(old)
            gameID = nil
            return
        }
        guard let date else { return }
        let kind: CompetitionKind = switch language.event {
        case "tournament": .tournament
        case "meet": .meet
        default: .game
        }
        let created = Competition(sportSlug: sport.slug, date: date, kind: kind, athlete: athlete)
        modelContext.insert(created)
        gameID = created.id
    }

    // MARK: The draft

    /// Everything a page can change, compared as one value: any difference is written down.
    private struct Answers: Equatable {
        var page: SetupPage
        var sport: String?, position: String?, format: String?, experience: String?, place: String?, game: String?, gameID: String?
        var equipment: Set<String>
        var days: Set<Int>
        var noDays: Bool, fullList: Bool, joined: Bool
    }

    private var answers: Answers {
        Answers(page: page, sport: sportSlug, position: positionSlug, format: formatSlug, experience: experience?.draft, place: place?.rawValue,
                game: game?.rawValue, gameID: gameID, equipment: equipment, days: practiceDays, noDays: noFixedDays, fullList: usesFullList,
                joined: joinAnswered)
    }

    @State private var isOver = false

    private func keep() {
        guard !isOver, !athlete.isDeleted, !LocalWipe.isWiping else { return }
        var draft = SetupDraft(athleteID: athlete.id, page: page.rawValue)
        draft.sportSlug = sportSlug
        draft.positionSlug = positionSlug
        draft.formatSlug = formatSlug
        draft.experience = experience?.draft
        draft.equipment = place == nil ? nil : equipment.sorted()
        draft.practiceWeekdays = daysAnswered ? practiceDays.sorted() : nil
        SetupDraftStore.save(draft)
        var week = SetupWeekDraft(athleteID: athlete.id)
        week.place = place?.rawValue
        week.noFixedDays = noFixedDays ? true : nil
        week.game = game?.rawValue
        week.usesFullList = usesFullList ? true : nil
        week.joinAnswered = joinAnswered ? true : nil
        week.gameID = gameID
        SetupWeekDraft.save(week)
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

    /// Back to the first page (or to "Welcome back" for an account without a setup): the phone forgets this athlete. A signed-in
    /// account stays on the server.
    private func leave(asReturning: Bool) {
        isOver = true
        OnboardingView.resumeAsReturning = asReturning
        let context = modelContext
        Task { await LocalWipe.wipe(context: context, keepParentConsent: true) }
    }

    /// The first workout was opened, or the athlete looks around first: from here on the app is Home.
    private func finish() {
        isOver = true
        SetupDraftStore.clear()
        SetupWeekDraft.clear()
        SetupGate.close()
    }
}

/// Seven days, several allowed, in the order the phone's region starts its week. Two rows (4 and 3) when one is too narrow.
struct SetupDayPicker: View {
    @Binding var days: Set<Int>
    private let calendar = Calendar.current

    var body: some View {
        let all = SetupWeek.weekdays(calendar: calendar)
        ViewThatFits(in: .horizontal) {
            row(all)
            VStack(alignment: .leading, spacing: Space.s) {
                row(Array(all.prefix(4)))
                row(Array(all.suffix(3)))
            }
            // Very large text: one day a line, whole words.
            VStack(spacing: Space.xs) {
                ForEach(all, id: \.self) { day in
                    ChoicePill(title: name(day, whole: true), isSelected: days.contains(day)) { toggle(day) }
                }
            }
        }
        .sensoryFeedback(Haptics.pick, trigger: days)
    }

    private func row(_ list: [Int]) -> some View {
        HStack(alignment: .top, spacing: Space.xxs) {
            ForEach(list, id: \.self) { day in
                let isToday = calendar.component(.weekday, from: .now) == day
                let on = days.contains(day)
                let whole = name(day, whole: true)
                Button { toggle(day) } label: {
                    VStack(spacing: Space.xxs) {
                        Text(verbatim: name(day, whole: false))
                            .font(.subheadline.weight(.medium))
                            .lineLimit(1)
                            .fixedSize()
                            .foregroundStyle(AppTheme.ink)
                            .frame(minWidth: 44, minHeight: 44)
                            .padding(.horizontal, 1)
                            .selectableSurface(on, shape: Capsule())
                        if isToday {
                            Text("Today")
                                .font(.caption2)
                                .foregroundStyle(AppTheme.secondaryText)
                                .lineLimit(1)
                                .fixedSize()
                                .frame(maxWidth: 46)
                        }
                    }
                }
                .buttonStyle(.pressable)
                .accessibilityLabel(isToday ? tr("\(whole), today") : whole)
                .accessibilityAddTraits(on ? .isSelected : [])
                .accessibilityIdentifier("day.\(day)")
            }
        }
    }

    private func toggle(_ day: Int) {
        if days.contains(day) { days.remove(day) } else { days.insert(day) }
    }

    /// The day's name in the app's language, not only the phone's.
    private func name(_ day: Int, whole: Bool) -> String {
        var own = calendar
        own.locale = AppLanguage.locale
        let symbols = whole ? own.weekdaySymbols : own.shortWeekdaySymbols
        return symbols.indices.contains(day - 1) ? symbols[day - 1] : ""
    }
}

/// Downloads one sport's pack if it can. §3 offline-first: the sport's
/// profile is compiled in, so a failed download never blocks anything.
@MainActor
enum SportPackInstaller {
    static func install(slug: String, context: ModelContext) async {
        let client = APIClient(baseURL: AppConfig.backendBaseURL)
        let downloader = PackDownloader(client: client, packsDirectory: AppConfig.packsDirectory())
        guard let manifest = try? await downloader.fetchManifest() else { return }
        for pack in manifest.packs where pack.slug == slug || pack.slug == "core" {
            if (try? await downloader.download(slug: pack.slug, manifest: manifest)) != nil {
                try? DownloadedPackRecorder(context: context).record(slug: pack.slug, version: pack.version)
            }
        }
    }
}
