import SwiftData
import SwiftUI

extension QualityGroup {
    var color: Color {
        switch self {
        case .speed: AppTheme.orange
        case .power: AppTheme.brand
        case .strength: AppTheme.blue
        case .endurance: AppTheme.green
        case .control: AppTheme.purple
        }
    }

    var systemImage: String {
        switch self {
        case .speed: "hare.fill"
        case .power: "bolt.fill"
        case .strength: "dumbbell.fill"
        case .endurance: "heart.fill"
        case .control: "figure.mind.and.body"
        }
    }

    var displayName: String {
        rawValue.capitalized
    }
}

struct RankedQuality: Identifiable {
    let quality: QualityInfo
    let weight: Double
    var id: String { quality.id }
}

extension SportSkill {
    /// The skill's qualities, strongest first.
    var rankedQualities: [RankedQuality] {
        qualityWeights
            .sorted { $0.value != $1.value ? $0.value > $1.value : $0.key < $1.key }
            .compactMap { entry in qualitiesBySlug[entry.key].map { RankedQuality(quality: $0, weight: entry.value) } }
    }
}

enum ImproveRoute: Hashable {
    case setup(skillSlug: String)
    case block(skillSlug: String, gameDate: Date, seed: String, isSaved: Bool)
}

/// §8's skill menu — "the screen worth the most care." Three taps, no
/// typing: a skill, a game date, a dated plan that explains itself.
struct ImproveView: View {
    let athlete: Athlete
    let apiClient: APIClient
    let onPlanInputsChanged: () -> Void

    @Query(sort: \SkillBlock.generatedAt, order: .reverse) private var allSkillBlocks: [SkillBlock]
    @Environment(\.modelContext) private var modelContext
    @State private var blockPendingDelete: SkillBlock?
    @State private var path: [ImproveRoute] = []
    @State private var searchText = ""

    /// Opened from search: straight to one skill's plan.
    init(athlete: Athlete, apiClient: APIClient, onPlanInputsChanged: @escaping () -> Void,
         initialSkillSlug: String? = nil) {
        self.athlete = athlete
        self.apiClient = apiClient
        self.onPlanInputsChanged = onPlanInputsChanged
        _path = State(initialValue: initialSkillSlug.map { [.setup(skillSlug: $0)] } ?? [])
    }

    private var sportSlug: String? { athlete.activeSport?.sportSlug }
    private var sportInfo: SportInfo? { sportSlug.flatMap { allSportsBySlug[$0] } }

    private var skills: [SportSkill] {
        let all = sportInfo?.skills ?? []
        return FuzzySearch.rank(all, query: searchText, fields: CatalogueSearch.fields)
    }

    private var savedBlocks: [SkillBlock] {
        allSkillBlocks.filter { $0.athlete?.id == athlete.id && $0.sportSlug == sportSlug }
    }

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                // Rhythm: the title block → the first section 24, sections 32 apart, a section's parts 12 apart.
                VStack(alignment: .leading, spacing: Space.xl) {
                    VStack(alignment: .leading, spacing: Space.s) {
                        ScreenTitle("Get better at a skill")
                        HStack(spacing: Space.xs) {
                            Text("Training for")
                                .font(.subheadline)
                                .foregroundStyle(AppTheme.secondaryText)
                            SportSwitcher(athlete: athlete, onChanged: onPlanInputsChanged)
                        }
                    }
                    VStack(alignment: .leading, spacing: Layout.section) {
                        if !savedBlocks.isEmpty {
                            savedSection
                        }
                        VStack(alignment: .leading, spacing: Space.s) {
                            // Only skill tiles: a tap opens the finished plan at once (F338, N082).
                            if (sportInfo?.skills.count ?? 0) > 8 { searchField }
                            skillGrid
                        }
                    }
                }
                .padding(.horizontal, Layout.page)
                .padding(.top, Space.xs)
                .padding(.bottom, Space.xl)
            }
            .scrollIndicators(.hidden)
            .appScreen()
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: ImproveRoute.self) { route in
                switch route {
                case .setup(let skillSlug):
                    if let skill = sportInfo?.skills.first(where: { $0.slug == skillSlug }) {
                        SkillPlanView(athlete: athlete, skill: skill, saved: nil) { path.removeAll() }
                    }
                case .block(let skillSlug, let gameDate, let seed, let isSaved):
                    if let skill = sportInfo?.skills.first(where: { $0.slug == skillSlug }) {
                        SkillPlanView(athlete: athlete, skill: skill, saved: isSaved ? (gameDate, seed) : nil) { path.removeAll() }
                    }
                }
            }
        }
    }

    private var searchField: some View {
        HStack(spacing: Space.xs) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(AppTheme.secondaryText)
                .accessibilityHidden(true)
            TextField(tr("Search \(sportInfo?.name.inSentence ?? "") skills"), text: $searchText)
                .foregroundStyle(AppTheme.ink)
        }
        .fieldSurface()
    }

    @ViewBuilder
    private var skillGrid: some View {
        if skills.isEmpty {
            EmptyNote(systemImage: sportInfo == nil ? "sportscourt" : "magnifyingglass",
                      title: sportInfo == nil ? "Pick a sport first — the skill menu works from your sport." : tr("No skill matches \"\(searchText)\"."))
                .glassSurface()
        } else {
            LazyVGrid(columns: [GridItem(.flexible(), spacing: Space.s), GridItem(.flexible(), spacing: Space.s)], spacing: Space.s) {
                ForEach(skills, id: \.slug) { skill in
                    NavigationLink(value: ImproveRoute.setup(skillSlug: skill.slug)) {
                        skillCard(skill)
                    }
                    .buttonStyle(.pressable)
                }
            }
        }
    }

    /// A tile is the skill's name alone (N082: the quality icons said "rabbit" for shooting power).
    private func skillCard(_ skill: SportSkill) -> some View {
        Text(skill.name)
            .scaledFont(size: 17, weight: .medium, relativeTo: .headline)
            .foregroundStyle(AppTheme.ink)
            .multilineTextAlignment(.leading)
            .lineLimit(3)
            .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
            .padding(Layout.tile)
            .glassSurface(cornerRadius: Radius.tile)
    }

    private var savedSection: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            SectionHeader("Your skills")
            ForEach(savedBlocks) { saved in
                HStack(spacing: Space.s) {
                    NavigationLink(value: ImproveRoute.block(skillSlug: saved.skillSlug, gameDate: saved.targetDate, seed: saved.seed, isSaved: true)) {
                        HStack(spacing: Space.s) {
                            Image(systemName: "bookmark")
                                .font(.system(size: 17, weight: .regular))
                                .foregroundStyle(AppTheme.secondaryText)
                                .frame(width: 44, height: 44)
                                .background(AppTheme.glass, in: Circle())
                                .overlay { Circle().strokeBorder(AppTheme.glassEdge, lineWidth: 1) }
                                .accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: Space.xxs) {
                                Text(sportInfo?.skills.first { $0.slug == saved.skillSlug }?.name ?? displayName(forSlug: saved.skillSlug))
                                    .scaledFont(size: 17, weight: .medium, relativeTo: .headline)
                                    .foregroundStyle(AppTheme.ink)
                                Text(tr("Ready by \(saved.targetDate.formatted(.dateTime.weekday(.abbreviated).month().day()))"))
                                    .font(.caption)
                                    .foregroundStyle(AppTheme.secondaryText)
                            }
                            Spacer(minLength: Space.xs)
                            Image(systemName: "chevron.right")
                                .font(.footnote.weight(.medium))
                                .foregroundStyle(AppTheme.secondaryText)
                                .accessibilityHidden(true)
                        }
                    }
                    .buttonStyle(.pressable)
                    Button {
                        blockPendingDelete = saved
                    } label: {
                        Image(systemName: "trash")
                            .font(.system(size: 16, weight: .regular))
                            .foregroundStyle(AppTheme.danger)
                            .frame(width: 44, height: 44)
                            .background(AppTheme.glass, in: Circle())
                            .overlay { Circle().strokeBorder(AppTheme.glassEdge, lineWidth: 1) }
                    }
                    .buttonStyle(.pressable)
                    .accessibilityLabel("Delete this skill plan")
                }
                // A row card: 16 to the sides, like every list row.
                .padding(.horizontal, Layout.tile)
                .padding(.vertical, Space.s)
                .cardStyle(padding: 0)
            }
        }
        .confirmationDialog(
            "Delete this skill plan?", isPresented: Binding(
                get: { blockPendingDelete != nil }, set: { if !$0 { blockPendingDelete = nil } }
            ), titleVisibility: .visible
        ) {
            Button("Delete plan", role: .destructive) {
                if let block = blockPendingDelete { try? SkillBlockStore(modelContext: modelContext).delete(block) }
                blockPendingDelete = nil
            }
            Button("Cancel", role: .cancel) { blockPendingDelete = nil }
        } message: {
            Text("Its drills stop showing on your Home screen. Your logged workouts stay.")
        }
    }
}

/// The finished plan, dated to the next game or 7 days ahead (F338): day 1 open, the other days one line each, one
/// fixed button. How the skill is built and the best exercises sit behind "Why these exercises?".
struct SkillPlanView: View {
    let athlete: Athlete
    let skill: SportSkill
    /// A saved plan keeps its date and seed, so its days don't shift each time it's opened.
    let saved: (date: Date, seed: String)?
    let onFinished: () -> Void

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var gameDate: Date
    @State private var block: GeneratedSkillBlock?
    @State private var catalogue = Catalogue()
    @State private var isSaved: Bool
    @State private var detailItem: CatalogueItem?
    @State private var showingPaywall = false
    @State private var openDays: Set<Int> = [0]

    init(athlete: Athlete, skill: SportSkill, saved: (date: Date, seed: String)?, onFinished: @escaping () -> Void) {
        self.athlete = athlete
        self.skill = skill
        self.saved = saved
        self.onFinished = onFinished
        let nextGame = AthleteStats.upcomingCompetitions(athlete).first?.date
        _gameDate = State(initialValue: saved?.date ?? nextGame ?? Calendar.current.date(byAdding: .day, value: 7, to: .now) ?? .now)
        _isSaved = State(initialValue: saved != nil)
    }

    private var seed: String { saved?.seed ?? "\(athlete.id)-\(skill.slug)-\(Int(gameDate.timeIntervalSince1970))" }

    private var upcomingGames: [Competition] { Array(AthleteStats.upcomingCompetitions(athlete).prefix(3)) }

    /// "2 of 3 free plans left this month": only when one or none is left.
    private var limitLine: String? {
        #if os(iOS) && !APP_EXTENSION
        let remaining = ProGate.remainingSkillBlocks(isPro: ProAccess.isPro, savedBlockDates: SkillBlockStore.quotaDates(for: athlete))
        guard let remaining, remaining <= 1 else { return nil }
        return tr("\(remaining) of \(ProLimits.freeSkillBlocksPerMonth) free plans left this month.")
        #else
        return nil
        #endif
    }

    /// Drills written for exactly this skill, then the library items that best match its qualities.
    private var bestDrills: [CatalogueItem] {
        let sport = athlete.activeSport?.sportSlug
        let tagged = catalogue.itemsBySlug.values
            .filter { $0.baseSlug == nil && $0.itemSportSlug == sport && ($0.skills ?? []).contains(skill.slug) }
            .sorted { $0.name < $1.name }
        let weights = skill.qualityWeights
        func score(_ item: CatalogueItem) -> Double {
            item.qualities.reduce(0) { $0 + $1.value * (weights[$1.key] ?? 0) }
        }
        let matched = catalogue.itemsBySlug.values
            .filter { $0.baseSlug == nil && !tagged.contains($0) && ($0.itemSportSlug == nil || $0.itemSportSlug == sport) }
            .sorted { score($0) != score($1) ? score($0) > score($1) : $0.slug < $1.slug }
        return Array((tagged + matched).prefix(8))
    }

    var body: some View {
        VStack(spacing: 0) {
            SheetTopBar(leading: .back, onLeading: { dismiss() })
            ScrollView {
                VStack(alignment: .leading, spacing: Space.l) {
                    ScreenTitle(skill.name)
                    dateMenu
                    if let block {
                        VStack(alignment: .leading, spacing: Space.s) {
                            ForEach(Array(block.days.enumerated()), id: \.offset) { index, day in
                                dayCard(day, index: index)
                            }
                        }
                        why(block)
                    } else {
                        ProgressView().frame(maxWidth: .infinity, minHeight: 200)
                    }
                }
                .padding(.horizontal, Layout.page)
                .padding(.top, Layout.titleTop)
                .padding(.bottom, Space.xl)
            }
            .scrollIndicators(.hidden)
            bottomButton
        }
        .appScreen()
        .toolbar(.hidden, for: .navigationBar)
        .sheet(item: $detailItem) { item in
            NavigationStack { ItemDetailView(item: item, closes: true) }
        }
        .skillPlanPaywall(isPresented: $showingPaywall, athlete: athlete)
        // One task, in this order: a plan made before the exercises are read would stay empty.
        .task(id: gameDate) {
            if catalogue.itemsBySlug.isEmpty { catalogue = CatalogueLoader.load(from: AppConfig.packsDirectory()) }
            generate()
        }
    }

    private func generate() {
        guard let sportSlug = athlete.activeSport?.sportSlug else { return }
        let seed = seed
        block = SkillMenuEngine.generate(SkillMenuInput(
            sportSlug: sportSlug, skillSlug: skill.slug, skillName: skill.name,
            qualityWeights: skill.qualityWeights,
            today: athlete.skillBlocks.first { $0.seed == seed }?.generatedAt ?? .now, gameDate: gameDate,
            birthDate: athlete.birthDate, trainsUnderCoach: athlete.trainsUnderCoach,
            equipmentAvailable: Set(athlete.equipmentAvailable), catalogue: catalogue, seed: seed,
            positionSlug: athlete.activeSport?.positionSlug, formatSlug: athlete.activeSport?.formatSlug
        ))
        // Today's day is the open one; before the plan starts it is day 1.
        openDays = [block?.days.firstIndex { Calendar.current.isDateInToday($0.date) } ?? 0]
    }

    /// "Ready by Sat, Dec 26" with a small menu: the next games, then a few days ahead. A saved plan keeps its date.
    @ViewBuilder
    private var dateMenu: some View {
        let label = HStack(spacing: Space.xxs) {
            Text(tr("Ready by \(gameDate.formatted(.dateTime.weekday(.abbreviated).month().day()))"))
                .font(.subheadline.weight(.medium))
            if !isSaved { Image(systemName: "chevron.down").font(.caption.weight(.semibold)).accessibilityHidden(true) }
        }
        .foregroundStyle(AppTheme.ink)
        if !isSaved {
            Menu {
                ForEach(upcomingGames) { game in
                    Button(tr("Game · \(game.date.formatted(.dateTime.month(.abbreviated).day()))")) { gameDate = game.date }
                }
                Button("In 3 days") { gameDate = Calendar.current.date(byAdding: .day, value: 3, to: .now) ?? .now }
                Button("In 1 week") { gameDate = Calendar.current.date(byAdding: .day, value: 7, to: .now) ?? .now }
                Button("In 2 weeks") { gameDate = Calendar.current.date(byAdding: .day, value: 14, to: .now) ?? .now }
            } label: { label }
        } else {
            label
        }
    }

    private func dayCard(_ day: GeneratedSession, index: Int) -> some View {
        let isOpen = openDays.contains(index)
        let isToday = Calendar.current.isDateInToday(day.date)
        let when = isToday ? tr("today") : day.date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
        return VStack(alignment: .leading, spacing: Space.m) {
            Button {
                withAnimation(.easeOut(duration: 0.2)) {
                    if isOpen { openDays.remove(index) } else { openDays.insert(index) }
                }
            } label: {
                HStack(spacing: Space.s) {
                    Text(tr("Day \(index + 1) \(when)"))
                        .scaledFont(size: 17, weight: .medium, relativeTo: .headline)
                        .foregroundStyle(AppTheme.ink)
                    if day.estimatedMinutes > 0 {
                        Text(tr("\(day.estimatedMinutes) min"))
                            .font(.subheadline.monospacedDigit())
                            .foregroundStyle(AppTheme.secondaryText)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: isOpen ? "chevron.up" : "chevron.down")
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(AppTheme.secondaryText)
                        .accessibilityHidden(true)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityValue(isOpen ? "Open" : "Closed")
            if isOpen {
                Text(day.title)
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryText)
                ForEach(day.items, id: \.order) { item in
                    let catalogueItem = catalogue.item(item.itemSlug)
                    Button {
                        detailItem = catalogueItem
                    } label: {
                        HStack(alignment: .top, spacing: Space.s) {
                            ItemThumbnail(item: catalogueItem, size: 48)
                            VStack(alignment: .leading, spacing: Space.xxs) {
                                Text(catalogueItem?.name ?? displayName(forSlug: item.itemSlug))
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(AppTheme.ink)
                                    .multilineTextAlignment(.leading)
                                Text(DoseFormatter.text(item.dose))
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(AuraTone.training.mark)
                            }
                            Spacer(minLength: 0)
                        }
                    }
                    .buttonStyle(.pressable)
                    .disabled(catalogueItem == nil)
                }
                if !day.items.isEmpty {
                    StartWorkoutButton(isToday ? "Start" : tr("Do day \(index + 1) now"), session: day, prominent: isToday)
                        .padding(.top, Space.xxs)
                }
            }
        }
        .cardStyle()
    }

    /// What the skill depends on, what to expect and the best exercises: for whoever wants the reasons.
    private func why(_ block: GeneratedSkillBlock) -> some View {
        DisclosureGroup {
            VStack(alignment: .leading, spacing: Space.m) {
                Text(block.realisticExpectation)
                    .font(.footnote)
                    .foregroundStyle(AppTheme.secondaryText)
                ForEach(skill.rankedQualities.prefix(5)) { entry in
                    VStack(alignment: .leading, spacing: Space.xs) {
                        HStack(spacing: Space.xs) {
                            Text(entry.quality.name)
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(AppTheme.ink)
                            Spacer()
                        }
                        GeometryReader { proxy in
                            ZStack(alignment: .leading) {
                                Capsule().fill(AppTheme.fill)
                                Capsule()
                                    .fill(entry.quality.group.color)
                                    .frame(width: proxy.size.width * entry.weight)
                            }
                        }
                        .frame(height: 6)
                        Text(entry.quality.info)
                            .font(.caption)
                            .foregroundStyle(AppTheme.secondaryText)
                    }
                }
                ForEach(reasons(block), id: \.slug) { reason in
                    VStack(alignment: .leading, spacing: Space.xxs) {
                        Text(catalogue.item(reason.slug)?.name ?? displayName(forSlug: reason.slug))
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(AppTheme.ink)
                        Text(reason.text)
                            .font(.caption)
                            .foregroundStyle(AppTheme.secondaryText)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                }
                ForEach(bestDrills) { item in
                    Button { detailItem = item } label: {
                        HStack(spacing: Space.s) {
                            ItemThumbnail(item: item, size: 40)
                            Text(item.name)
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(AppTheme.ink)
                                .multilineTextAlignment(.leading)
                            Spacer(minLength: 0)
                        }
                    }
                    .buttonStyle(.pressable)
                }
            }
            .padding(.top, Space.s)
        } label: {
            Text("Why these exercises?")
                .scaledFont(size: 17, weight: .medium, relativeTo: .headline)
                .foregroundStyle(AppTheme.ink)
        }
        .cardStyle()
    }

    private var hasToday: Bool { block?.days.contains { Calendar.current.isDateInToday($0.date) } ?? false }

    /// The plan's own exercises, each once, with the reason it was picked.
    private func reasons(_ block: GeneratedSkillBlock) -> [(slug: String, text: String)] {
        var seen = Set<String>()
        return block.days.flatMap(\.items).filter { !$0.rationale.isEmpty && seen.insert($0.itemSlug).inserted }.map { ($0.itemSlug, $0.rationale) }
    }

    /// One fixed button: add the plan to the days, then say it is on Home.
    private var bottomButton: some View {
        VStack(spacing: Space.xs) {
            if isSaved {
                Text(hasToday ? "Added. Today's drills are on Home." : "Added. Each day's drills show on Home.")
                    .scaledFont(size: 15, weight: .medium, relativeTo: .subheadline)
                    .foregroundStyle(AppTheme.green)
                    .multilineTextAlignment(.center)
                Button("Done", action: onFinished).buttonStyle(.secondary)
            } else {
                if let limitLine {
                    Text(limitLine).font(.caption).foregroundStyle(AppTheme.secondaryText)
                }
                Button("Add to my days", action: save)
                    .buttonStyle(.primary)
                    .disabled(block == nil)
            }
        }
        .padding(.horizontal, Layout.page)
        .padding(.vertical, Space.s)
    }

    private func save() {
        guard let sportSlug = athlete.activeSport?.sportSlug else { return }
        #if os(iOS) && !APP_EXTENSION
        // §4: three saved skill plans a month on free, unlimited on Pro.
        guard ProGate.canSaveSkillBlock(isPro: ProStore.shared.isPro, savedBlockDates: SkillBlockStore.quotaDates(for: athlete)) else {
            showingPaywall = true
            return
        }
        #endif
        try? SkillBlockStore(modelContext: modelContext).save(
            athlete: athlete, sportSlug: sportSlug, skillSlug: skill.slug, targetDate: gameDate, seed: seed
        )
        isSaved = true
    }
}

extension View {
    /// What skill plans add with Pro, and the Upgrade button (the paywall
    /// itself only exists in the iOS app).
    @ViewBuilder
    func skillPlanPaywall(isPresented: Binding<Bool>, athlete: Athlete) -> some View {
        proFeature(isPresented: isPresented, athlete: athlete, feature: .skillBlocks)
    }
}
