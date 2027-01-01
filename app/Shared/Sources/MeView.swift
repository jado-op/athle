import SwiftData
import SwiftUI
#if os(iOS) && !APP_EXTENSION
import UIKit
#endif

/// Me (a sheet from the profile button), canon 3.6 (#40 F229): the name and one line about the athlete, "Your plan uses this"
/// (five answers that shape training), two safety tiles, then six rows. Everything rarely needed lives in Settings.
struct MeView: View {
    let athlete: Athlete
    let onPlanInputsChanged: () -> Void
    /// Me opens as a sheet from the profile button; this closes it.
    var onClose: (() -> Void)? = nil
    /// Search can open a Settings row directly (F230).
    var settingsRow: MeSettingsView.Row? = nil

    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Session.startedAt, order: .reverse) private var sessions: [Session]
    @State private var activeSheet: MeSheet?
    @State private var teamValue: String?
    /// Under 16 in the EU: no account, backup or sharing until a parent agrees.
    var consent = ParentConsentGate()

    private var apiClient: APIClient { APIClient(baseURL: AppConfig.backendBaseURL) }

    private func takePushRoute() {
        guard let raw = PushRoute.shared.meSheet else { return }
        PushRoute.shared.meSheet = nil
        if let sheet = MeSheet(rawValue: raw) { activeSheet = sheet }
    }

    /// Raw values stay as they were (push routes, search and the screenshots use them); `settings` is new.
    enum MeSheet: String, Identifiable {
        case sport, season, equipment, experience, name, checkIns, dataExport, shared, reminders, health, sports, help, team, coach, parent, safety, struggles, schedule, decisions, emergency, settings
        var id: String { rawValue }
    }

    private var athleteSport: AthleteSport? { athlete.activeSport }
    private var sportInfo: SportInfo? { athleteSport.flatMap { allSportsBySlug[$0.sportSlug] } }
    private var positionName: String? {
        athleteSport?.positionSlug.flatMap { slug in sportInfo?.positions.first { $0.slug == slug }?.name }
    }
    private var age: Int {
        Calendar.current.dateComponents([.year], from: athlete.birthDate, to: .now).year ?? 0
    }
    private var phase: SeasonPhase? {
        athleteSport.map { PhaseCalculator.phase(today: .now, seasonStart: $0.seasonStart, seasonEnd: $0.seasonEnd) }
    }
    private var streak: Int {
        AthleteStats.streak(checkInDates: athlete.checkIns.map(\.date), sessionDates: sessions.map(\.startedAt))
    }

    /// ✕ only when Me is a sheet with somewhere to go back to.
    private var barLeading: SheetTopBar<EmptyView>.Leading { onClose == nil ? .none : .close }

    // MARK: Values

    private var goalTitles: [String] { Struggles.selected.map { AppLanguage.t($0.plainTitle) } }
    private var weekSet: Bool { PracticeSchedule.isSet }
    private var experienceAnswered: Bool { TrainingExperience.saved != nil || TrainingExperience.isUnsure }
    private var pickedEquipment: Int { athlete.equipmentAvailable.filter { !TrainingSpace.tags.contains($0) }.count }
    private var equipmentAnswered: Bool { !athlete.equipmentAvailable.isEmpty || UserDefaults.standard.bool(forKey: "setup.equipmentAnswered") }

    /// The one answer still missing that changes training (F231).
    private var missing: MeLogic.Missing? {
        MeLogic.firstMissing(experienceAnswered: experienceAnswered, weekSet: weekSet,
                             equipmentSet: equipmentAnswered, goalsSet: !goalTitles.isEmpty)
    }

    private var goalsValue: String { goalTitles.isEmpty ? tr("Pick up to 3") : goalTitles.joined(separator: ", ") }

    private var sportValue: String {
        if athlete.sports.count > 1 { return tr("\(athlete.sports.count) sports") }
        return [sportInfo?.name, phaseWord].compactMap { $0 }.map { AppLanguage.t($0) }.joined(separator: " · ")
    }
    private var phaseWord: String? { phase.map { AthleteStats.phaseLabel($0) } }

    private var weekValue: String { weekSet ? practiceDetail : tr("Add days") }

    private var equipmentValue: String {
        switch MeLogic.equipmentValue(picked: pickedEquipment, everAnswered: equipmentAnswered) {
        case .notSet: tr("None")
        case .nothing: tr("Nothing")
        case .items(let n): tr("\(n) items")
        }
    }

    private var experienceValue: String {
        if let saved = TrainingExperience.saved {
            switch saved {
            case .beginner: return tr("New")
            case .intermediate: return tr("Some")
            case .experienced: return tr("Experienced")
            }
        }
        return TrainingExperience.isUnsure ? tr("Not sure") : tr("Pick one")
    }

    private var practiceDetail: String {
        let symbols = Calendar.current.shortWeekdaySymbols
        let days = [2, 3, 4, 5, 6, 7, 1].filter { PracticeSchedule.weekdays.contains($0) }.map { symbols[$0 - 1] }
        return days.isEmpty ? tr("From your calendar") : days.joined(separator: ", ")
    }

    private var healthValue: String {
        if !HealthKitManager.shared.isAvailable { return tr("Unavailable") }
        if GoogleHealthSync.shared.connected { return tr("Connected") }
        guard UserDefaults.standard.bool(forKey: "healthPermissionAsked") else { return tr("Connect") }
        // iOS never says whether reading was allowed: "Connected" only once something really came in.
        let arrived = !ExternalWorkoutStore.recent.isEmpty || !HeartStore.resting.isEmpty || !MeasuredSleepStore.all().isEmpty
        return arrived ? tr("Connected") : tr("Not seen yet")
    }

    private var teamRowValue: String { teamValue ?? tr("Join a team") }

    /// "Soccer · Midfielder · In-season" (canon 3.6, the plain line under the name).
    private var profileLine: String {
        [sportInfo?.name, positionName, phaseWord].compactMap { $0 }.map { AppLanguage.t($0) }.joined(separator: " · ")
    }

    private var hasLoggedAnything: Bool { !athlete.checkIns.isEmpty || sessions.contains { $0.endedAt != nil } }

    // MARK: Body

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if barLeading != .none {
                    SheetTopBar(leading: barLeading, onLeading: { onClose?() })
                }
                ScrollView {
                    // Every block is type-erased (AnyView): one nested type for the whole page overflowed the main thread's stack
                    // when SwiftUI resolved it (build 281: EXC_BAD_ACCESS in swift_getTypeByMangledName on opening Me).
                    VStack(alignment: .leading, spacing: Layout.section) {
                        AnyView(profileCard)
                        if athlete.isGuest, hasLoggedAnything {
                            if consent.isNeeded { AnyView(ParentConsentCard()) } else { AnyView(AccountLinkCard(athlete: athlete)) }
                        }
                        AnyView(planCard)
                        AnyView(MeSafetyTiles(onSafety: { activeSheet = .safety }, onEmergency: { activeSheet = .emergency }))
                        AnyView(mainRows)
                    }
                    .padding(.horizontal, Layout.page)
                    .padding(.top, Layout.titleTop)
                    .padding(.bottom, Space.xl)
                    // Exactly as wide as the screen, so nothing on it (big text) can make the page drift sideways.
                    .containerRelativeFrame(.horizontal)
                }
                .scrollIndicators(.hidden)
                .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
            }
            .appScreen(.hero, sportSlug: athleteSport?.sportSlug)
            .toolbar(.hidden, for: .navigationBar)
            .task {
                if DemoData.initialTab == .me, let name = DemoData.initialSheet { activeSheet = MeSheet(rawValue: name) }
                if settingsRow != nil { activeSheet = .settings }
                await loadTeam()
            }
            .onChange(of: activeSheet) { _, sheet in
                if let sheet { UsageCounts.count("me.\(sheet.rawValue)") }
            }
            // A tapped notification about a team or its health notes.
            .onAppear(perform: takePushRoute)
            .onChange(of: PushRoute.shared.meSheet) { takePushRoute() }
            .sheet(item: $activeSheet) { sheet in
                // Type-erased like the page: twenty cases nest deeply.
                AnyView(Group {
                switch sheet {
                case .sport: SportEditorSheet(athlete: athlete, onSaved: onPlanInputsChanged)
                case .season: SeasonEditorSheet(athlete: athlete, onSaved: onPlanInputsChanged)
                case .equipment: EquipmentEditorSheet(athlete: athlete, onSaved: onPlanInputsChanged)
                case .experience: ExperienceEditorSheet(athlete: athlete, onSaved: onPlanInputsChanged)
                case .name: NameEditorSheet(athlete: athlete)
                case .checkIns: CheckInHistoryView(checkIns: athlete.checkIns)
                case .dataExport: DataExportView(athlete: athlete, sessions: sessions)
                case .shared: SharedByMeView(athlete: athlete)
                case .reminders: RemindersSheet(athlete: athlete)
                case .health: HealthConnectionView(athlete: athlete)
                case .sports: SportsManagerSheet(athlete: athlete, onChanged: onPlanInputsChanged)
                case .help: HelpCenterView()
                case .team: MyTeamView()
                case .coach: CoachView()
                case .parent: ParentSummaryView()
                case .safety: SafetyCenterView()
                case .struggles: StrugglesSheet(onSaved: onPlanInputsChanged)
                case .decisions: DecisionsView()
                case .emergency: EmergencyCardView()
                case .schedule: ScheduleSheet(athlete: athlete, onChanged: onPlanInputsChanged)
                case .settings:
                    MeSettingsView(athlete: athlete, onPlanInputsChanged: onPlanInputsChanged,
                                   onCloseAll: { activeSheet = nil; onClose?() }, scrollTo: settingsRow)
                }
                })
            }
        }
    }

    private func loadTeam() async {
        guard !athlete.isGuest, let token = try? KeychainTokenStore().read() else { return }
        if let teams = try? await apiClient.teams(sessionToken: token) {
            teamValue = teams.member.first?.name ?? teams.coaching.first?.name
        }
    }

    // MARK: Header

    /// The name big with a small pencil beside it, one plain line, the streak from day 3.
    private var profileCard: some View {
        let hasName = athlete.displayName?.isEmpty == false
        return VStack(alignment: .leading, spacing: Space.xs) {
            Button { activeSheet = .name } label: {
                HStack(alignment: .firstTextBaseline, spacing: Space.s) {
                    Text(athlete.displayName.flatMap { $0.isEmpty ? nil : $0 } ?? "Add your name")
                        .font(.system(size: 34, weight: hasName ? .light : .regular))
                        .foregroundStyle(hasName ? AppTheme.ink : AppTheme.secondaryText)
                        .lineLimit(2)
                        .minimumScaleFactor(0.7)
                        .multilineTextAlignment(.leading)
                    Image(systemName: "pencil")
                        .font(.system(size: 15, weight: .regular))
                        .foregroundStyle(AppTheme.secondaryText)
                        .accessibilityHidden(true)
                }
            }
            .buttonStyle(.pressable)
            .accessibilityAddTraits(.isHeader)
            .accessibilityHint("Edit your first name")
            if !profileLine.isEmpty {
                Text(verbatim: profileLine)
                    .font(.system(size: 17))
                    .foregroundStyle(AppTheme.ink)
            }
            if MeLogic.showsStreak(streak) {
                Text(tr("\(streak) days in a row. Rest days don't break it."))
                    .font(.footnote.monospacedDigit())
                    .foregroundStyle(AppTheme.secondaryText)
                    .padding(.top, Space.xxs)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: Your plan uses this

    private var planCard: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Text("Your plan uses this")
                .font(.footnote.weight(.medium))
                .foregroundStyle(AppTheme.secondaryText)
                .accessibilityAddTraits(.isHeader)
            MeCard {
                MeRow(title: "Goals", value: goalsValue, icon: "target", dot: missing == .goals) { activeSheet = .struggles }
                MeDivider()
                MeRow(title: athlete.sports.count > 1 ? "Sports" : "Sport", value: sportValue, icon: sportInfo.map { SportIcon.name(for: $0.slug) } ?? "sportscourt.fill") { activeSheet = .sports }
                MeDivider()
                MeRow(title: "Practice days", value: weekValue, icon: "calendar.badge.clock", dot: missing == .week) { activeSheet = .schedule }
                MeDivider()
                MeRow(title: "Equipment", value: equipmentValue, icon: "dumbbell.fill", dot: missing == .equipment) { activeSheet = .equipment }
                MeDivider()
                MeRow(title: "Gym experience", value: experienceValue, icon: "figure.strengthtraining.traditional", dot: missing == .experience) { activeSheet = .experience }
            }
        }
    }

    // MARK: Rows

    /// Watch & Health, team, parents (under 18 second, from 18 last, renamed), then Settings, Help and Pro.
    private var mainRows: some View {
        let parentFirst = MeLogic.parentSlot(age: age) == .afterTeam
        return VStack(spacing: Space.s) {
            MeCard {
                MeRow(title: "Watch & Health", value: healthValue, icon: "heart.fill") { activeSheet = .health }
                MeDivider()
                MeRow(title: "My team", value: teamRowValue, icon: "person.3.fill") { activeSheet = .team }
                MeDivider()
                MeRow(title: parentFirst ? "For parents" : "Weekly update for family", icon: "house.fill") { activeSheet = .parent }
            }
            MeCard {
                MeRow(title: "Settings", icon: "gearshape.fill") { activeSheet = .settings }
                MeDivider()
                MeRow(title: "Help", icon: "questionmark.circle.fill") { activeSheet = .help }
                #if os(iOS) && !APP_EXTENSION
                MeDivider()
                SubscriptionRow(athlete: athlete)
                    .padding(.vertical, Space.xs)
                #endif
            }
        }
    }
}

// MARK: - Editors

struct SportEditorSheet: View {
    let athlete: Athlete
    let onSaved: () -> Void
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var sportSlug: String?
    @State private var positionSlug: String?
    @State private var formatSlug: String?
    @State private var choosingPosition = false
    @State private var showingPaywall = false

    private var sport: SportInfo? { sportSlug.flatMap { allSportsBySlug[$0] } }

    var body: some View {
        Group {
            if choosingPosition, let sport {
                StepScaffold(title: sport.positions.isEmpty ? "How you play" : SportLanguage.of(sport.slug).positionLabel, subtitle: sport.name, onBack: { choosingPosition = false }, onConfirm: save) {
                    PositionChooser(sport: sport, selection: $positionSlug, format: $formatSlug)
                }
            } else {
                StepScaffold(title: "Your sport", buttonTitle: sport?.hasRoleChoice == true ? "Next" : "Save", buttonEnabled: sportSlug != nil,
                             onClose: { dismiss() }, onContinue: {
                    if sport?.hasRoleChoice == true {
                        if sportSlug != athlete.activeSport?.sportSlug { positionSlug = nil; formatSlug = nil }
                        choosingPosition = true
                    } else {
                        positionSlug = nil
                        formatSlug = nil
                        save()
                    }
                }) {
                    SportChooser(selection: $sportSlug)
                }
            }
        }
        .proFeature(isPresented: $showingPaywall, athlete: athlete, feature: .multipleSports)
        .onAppear {
            sportSlug = athlete.activeSport?.sportSlug
            positionSlug = athlete.activeSport?.positionSlug
            formatSlug = athlete.activeSport?.formatSlug
        }
    }

    /// B178: a changed sport counts against the monthly allowance and never makes a second copy of a sport
    /// the athlete already has; changing only the position or format stays free.
    private func save() {
        guard let sport else { return }
        if let existing = athlete.activeSport {
            if existing.sportSlug != sport.slug {
                guard SportSwitchLedger.canSwitch else { showingPaywall = true; return }
                if let other = athlete.sports.first(where: { $0.sportSlug == sport.slug && $0.id != existing.id }) {
                    other.positionSlug = positionSlug
                    other.formatSlug = formatSlug
                    athlete.switchSport(to: other)
                } else {
                    let defaults = SeasonDefaults.dates(for: sport)
                    existing.seasonStart = defaults.start
                    existing.seasonEnd = defaults.end
                    existing.sportSlug = sport.slug
                    existing.positionSlug = positionSlug
                    existing.formatSlug = formatSlug
                }
                SportSwitchLedger.record()
            } else {
                existing.positionSlug = positionSlug
                existing.formatSlug = formatSlug
            }
        } else {
            let defaults = SeasonDefaults.dates(for: sport)
            modelContext.insert(AthleteSport(sportSlug: sport.slug, positionSlug: positionSlug, formatSlug: formatSlug, seasonStart: defaults.start, seasonEnd: defaults.end, isPrimary: true, athlete: athlete))
        }
        try? modelContext.save()
        let slug = sport.slug
        Task { await SportPackInstaller.install(slug: slug, context: modelContext) }
        onSaved()
        dismiss()
    }
}

struct SeasonEditorSheet: View {
    let athlete: Athlete
    let onSaved: () -> Void
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var start = Date.now
    @State private var end = Date.now

    var body: some View {
        StepScaffold(title: "Season dates", subtitle: "Your plan changes through the season — getting stronger before it, staying fresh during it, recovering after — based on these dates.", 
                     onClose: { dismiss() }, onConfirm: save) {
            SeasonEditor(start: $start, end: $end)
        }
        .onAppear {
            start = athlete.activeSport?.seasonStart ?? .now
            end = athlete.activeSport?.seasonEnd ?? .now
        }
    }

    private func save() {
        athlete.activeSport?.seasonStart = start
        athlete.activeSport?.seasonEnd = max(start, end)
        try? modelContext.save()
        onSaved()
        dismiss()
    }
}

struct EquipmentEditorSheet: View {
    let athlete: Athlete
    let onSaved: () -> Void
    /// Said to Tell ATHLE ("I joined a gym", "I bought dumbbells"): already picked here, saved only with the button.
    var fullGym = false
    var adds: [String] = []
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var selection: Set<String> = []

    var body: some View {
        StepScaffold(title: "What can you train with?", subtitle: "Your plan only ever uses what you pick here.", 
                     onClose: { dismiss() }, onConfirm: save) {
            EquipmentChooser(selection: $selection, sportSlug: athlete.activeSport?.sportSlug, opensList: !adds.isEmpty)
        }
        .onAppear {
            selection = Set(athlete.equipmentAvailable).union(adds)
            if fullGym { selection.formUnion(EquipmentCatalog.fullGym(sportSlug: athlete.activeSport?.sportSlug)) }
        }
    }

    private func save() {
        athlete.equipmentAvailable = Array(selection).sorted()
        // The page was answered, even with nothing picked (additive key; Me stops asking for it).
        UserDefaults.standard.set(true, forKey: "setup.equipmentAnswered")
        try? modelContext.save()
        onSaved()
        dismiss()
    }
}

/// How long the athlete has done strength training (changes sets, reps and jumps), with the coach question below it (F236).
struct ExperienceEditorSheet: View {
    /// With the athlete the coach switch shows; without (an old route) only the question.
    var athlete: Athlete? = nil
    let onSaved: () -> Void
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    /// Nothing is ticked for an athlete who was never asked.
    @State private var selection: ExperienceAnswer? = .saved
    @State private var coachWatches = false

    var body: some View {
        StepScaffold(title: "How long have you done strength training?", subtitle: "Your plan's sets, reps and jumps follow this.",
                     buttonEnabled: selection != nil, onClose: { dismiss() }, onConfirm: save) {
            VStack(alignment: .leading, spacing: Space.l) {
                ExperienceChooser(selection: $selection)
                if athlete != nil {
                    VStack(alignment: .leading, spacing: Space.xs) {
                        Toggle("A coach watches me lift", isOn: $coachWatches)
                            .tint(AppTheme.controlOn)
                            .frame(minHeight: 44)
                        Text("Adds lifts that need a coach next to you.")
                            .font(.footnote)
                            .foregroundStyle(AppTheme.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(Layout.tile)
                    .glassSurface(cornerRadius: Radius.tile)
                }
            }
        }
        .onAppear { coachWatches = athlete?.trainsUnderCoach ?? false }
    }

    private func save() {
        selection?.save()
        if let athlete, athlete.trainsUnderCoach != coachWatches {
            athlete.trainsUnderCoach = coachWatches
            try? modelContext.save()
        }
        onSaved()
        dismiss()
    }
}

/// An optional first name, only for the greeting on Home. It stays on this
/// phone: it isn't backed up or sent anywhere.
struct NameEditorSheet: View {
    let athlete: Athlete
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""

    var body: some View {
        StepScaffold(title: "Your first name", subtitle: "Optional. Only used to greet you, and it stays on this phone.",
                     onClose: { dismiss() }, onConfirm: save) {
            TextField("First name", text: $name)
                .font(.title3)
                .autocorrectionDisabled()
                .submitLabel(.done)
                .onSubmit(save)
                .frame(minHeight: 32)
                .fieldSurface()
        }
        .onAppear { name = athlete.displayName ?? "" }
    }

    private func save() {
        let first = name.trimmingCharacters(in: .whitespacesAndNewlines).split(separator: " ").first.map(String.init) ?? ""
        athlete.displayName = first.isEmpty ? nil : String(first.prefix(30))
        try? modelContext.save()
        dismiss()
    }
}

// MARK: - Histories

struct CheckInHistoryView: View {
    let checkIns: [CheckIn]
    @Environment(\.dismiss) private var dismiss

    private var sorted: [CheckIn] { checkIns.sorted { $0.date > $1.date } }

    var body: some View {
        VStack(spacing: 0) {
            SheetTopBar(onLeading: { dismiss() })
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ScreenTitle("Check-ins", subtitle: tr("\(countedNoun(checkIns.count, "morning")) logged"))
                        .padding(.bottom, Space.xl)
                    if sorted.isEmpty {
                        EmptyNote(systemImage: "sun.max", title: "No check-ins yet.",
                                  detail: "Your first one takes a few taps on Home.")
                    }
                    // V8: each morning in words, not a grid of numbers.
                    ForEach(sorted) { checkIn in
                        VStack(alignment: .leading, spacing: Space.xxs) {
                            HStack(alignment: .firstTextBaseline) {
                                Text(checkIn.date.formatted(.dateTime.weekday(.wide).month().day()))
                                    .scaledFont(size: 17, weight: .medium, relativeTo: .body)
                                    .foregroundStyle(AppTheme.ink)
                                Spacer(minLength: Space.xs)
                                if let band = checkIn.readinessBand {
                                    Text(Self.word(band))
                                        .font(.subheadline.weight(.medium))
                                        .foregroundStyle(AuraTone.body.mark)
                                }
                            }
                            Text(Self.summary(checkIn))
                                .font(.subheadline)
                                .foregroundStyle(AppTheme.secondaryText)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(.vertical, Space.s)
                        .frame(minHeight: 56)
                        .accessibilityElement(children: .combine)
                        Divider().overlay(AppTheme.hairline)
                    }
                }
                .padding(.horizontal, Layout.page)
                .padding(.top, Layout.titleTop)
                .padding(.bottom, Space.xl)
            }
        }
        .appScreen()
    }

    /// Readiness as a word, never a score.
    static func word(_ band: ReadinessBand) -> String {
        switch band {
        case .green: "Ready"
        case .amber: "Go easier"
        case .red: "Recover"
        }
    }

    /// "Slept well · a little sore · good energy · calm" (answers are 1…5).
    static func summary(_ checkIn: CheckIn) -> String {
        let sleep = checkIn.sleepQuality >= 4 ? "Slept well" : (checkIn.sleepQuality <= 2 ? "Slept badly" : "Slept okay")
        let sore = checkIn.soreness >= 4 ? "very sore" : (checkIn.soreness == 3 ? "sore" : (checkIn.soreness == 2 ? "a little sore" : "not sore"))
        let energy = checkIn.energy >= 4 ? "good energy" : (checkIn.energy <= 2 ? "low energy" : "okay energy")
        let stress = checkIn.stress >= 4 ? "stressed" : (checkIn.stress == 1 ? "calm" : "okay mood")
        return [sleep, sore, energy, stress].said(" · ")
    }
}

/// §15: "export for Pro" — here for everyone for now; the paywall milestone
/// gates it. Plain JSON of the athlete's own data, shared through the system
/// share sheet.
struct DataExportView: View {
    let athlete: Athlete
    let sessions: [Session]
    @Environment(\.dismiss) private var dismiss
    /// The JSON written to a temporary file (B186): a file the athlete can save or send, not pasted text.
    @State private var exportURL: URL?
    @State private var exportFailed = false

    private func prepareExport() {
        exportURL = writeExport()
        exportFailed = exportURL == nil
    }

    /// Writes `ATHLE-export-<date>.json` into the temporary folder; nil when writing fails.
    private func writeExport() -> URL? {
        let day = Date.now.formatted(.iso8601.year().month().day())
        let url = FileManager.default.temporaryDirectory.appending(path: "ATHLE-export-\(day).json")
        do {
            try exportText.write(to: url, atomically: true, encoding: .utf8)
            return url
        } catch {
            return nil
        }
    }

    private var exportText: String {
        let iso = ISO8601DateFormatter()
        var checkIns: [[String: Any]] = []
        for checkIn in athlete.checkIns.sorted(by: { $0.date < $1.date }) {
            var row: [String: Any] = [:]
            row["date"] = iso.string(from: checkIn.date)
            row["sleep"] = checkIn.sleepQuality
            row["soreness"] = checkIn.soreness
            row["energy"] = checkIn.energy
            row["stress"] = checkIn.stress
            row["readiness"] = checkIn.readinessBand?.rawValue ?? ""
            checkIns.append(row)
        }
        var sessionRows: [[String: Any]] = []
        for session in sessions.sorted(by: { $0.startedAt < $1.startedAt }) {
            var setRows: [[String: Any]] = []
            for set in session.sets.sorted(by: { $0.setIndex < $1.setIndex }) {
                var setRow: [String: Any] = ["item": set.itemSlug, "setIndex": set.setIndex]
                if let reps = set.reps { setRow["reps"] = reps }
                if let weight = set.weightKg { setRow["weightKg"] = weight }
                if let seconds = set.seconds { setRow["seconds"] = seconds }
                if let distance = set.distanceM { setRow["distanceM"] = distance }
                if let contacts = set.contacts { setRow["contacts"] = contacts }
                setRows.append(setRow)
            }
            var row: [String: Any] = ["startedAt": iso.string(from: session.startedAt), "minutes": session.minutes, "sets": setRows]
            if let rpe = session.sessionRPE { row["rpe"] = rpe }
            sessionRows.append(row)
        }
        var games: [[String: Any]] = []
        for game in athlete.competitions {
            games.append(["date": iso.string(from: game.date), "kind": game.kind.rawValue, "home": game.isHome])
        }
        // Why each day's plan looked the way it did, and reported pain (§29).
        let traces: [[String: Any]] = DecisionTraceStore.all().map { trace in
            ["day": trace.day, "decision": trace.decision.rawValue, "rules": trace.rules, "reasons": trace.reasonCodes,
             "unknown": trace.uncertainties, "shown": trace.selected, "release": trace.knowledgeRelease,
             "contentStatus": trace.contentStatus.rawValue, "inputs": trace.inputs]
        }
        let pain: [[String: Any]] = PainStore.all().map { ["day": $0.day, "areas": $0.areas.map(\.rawValue), "level": $0.level.rawValue] }
        // Practice logs are Codable: written out as they are stored.
        let practice: Any = (try? JSONEncoder().encode(PracticeLogStore.logs)).flatMap { try? JSONSerialization.jsonObject(with: $0) } ?? []
        let sports: [[String: Any]] = athlete.sports.map {
            ["sport": $0.sportSlug, "position": $0.positionSlug ?? "", "seasonStart": iso.string(from: $0.seasonStart),
             "seasonEnd": iso.string(from: $0.seasonEnd), "active": $0.isPrimary]
        }
        let payload: [String: Any] = [
            "exportedAt": iso.string(from: .now),
            "sports": sports,
            "equipment": athlete.equipmentAvailable,
            "practiceLogs": practice,
            "sport": athlete.activeSport?.sportSlug ?? "",
            "checkIns": checkIns,
            "sessions": sessionRows,
            "games": games,
            "decisions": traces,
            "painReports": pain,
        ]
        guard let data = try? JSONSerialization.data(withJSONObject: payload, options: [.prettyPrinted, .sortedKeys]) else { return "{}" }
        return String(data: data, encoding: .utf8) ?? "{}"
    }

    var body: some View {
        VStack(spacing: 0) {
            SheetTopBar(onLeading: { dismiss() })
            ScrollView {
                VStack(alignment: .leading, spacing: Space.xl) {
                    ScreenTitle("Export my data", subtitle: "Your check-ins, workouts and sets, practice logs, games, sports, pain reports and why each day's plan looked as it did, in a file you own. Not in the file: reflections, results, push-ups and your twin.")
                    HStack(spacing: Space.s) {
                        exportStat("\(sessions.count)", "sessions")
                        exportStat("\(sessions.reduce(0) { $0 + $1.sets.count })", "sets")
                        exportStat("\(athlete.checkIns.count)", "check-ins")
                    }
                    VStack(spacing: Space.s) {
                        if let exportURL {
                            ShareLink(item: exportURL, preview: SharePreview("ATHLE export")) {
                                Label("Share export", systemImage: "square.and.arrow.up")
                            }
                            .buttonStyle(.primary)
                        } else if exportFailed {
                            Text("Couldn't write the file.")
                                .font(.subheadline)
                                .foregroundStyle(AppTheme.danger)
                            Button("Try again") { prepareExport() }
                                .buttonStyle(.secondary)
                        } else {
                            ProgressView().frame(maxWidth: .infinity, minHeight: 56)
                        }
                        if !UsageCounts.all.isEmpty {
                            ShareLink(item: "ATHLE app usage (counted on this phone only)\n\n" + UsageCounts.summary) {
                                Label("Share app usage with support", systemImage: "chart.bar")
                            }
                            .buttonStyle(.secondary)
                        }
                    }
                }
                .padding(.horizontal, Layout.page)
                .padding(.top, Layout.titleTop)
                .padding(.bottom, Space.xl)
            }
        }
        .appScreen()
        .task { prepareExport() }
    }

    private func exportStat(_ value: String, _ label: String) -> some View {
        VStack(spacing: Space.xxs) {
            Text(value)
                .scaledFont(size: 30, weight: .light, relativeTo: .title2, monospacedDigit: true)
                .foregroundStyle(AppTheme.ink)
            Text(label)
                .font(.caption)
                .foregroundStyle(AppTheme.secondaryText)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Layout.tile)
        .glassSurface(cornerRadius: Radius.tile)
    }
}
