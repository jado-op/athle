import SwiftUI

/// The sport's guide, to look things up (#40, F225): where the athlete is in the season, their own position, three
/// things that win and the quiz stand open; what else the best do, what the sport takes, the year, the gym, injuries, mind
/// and fuel, the other positions and the sources are rows (closed in Detail Short, open in Full).
struct SportGuideView: View {
    let athlete: Athlete
    @Environment(\.dismiss) private var dismiss
    @State private var slug: String
    @State private var catalogue = Catalogue()
    @State private var detailItem: CatalogueItem?
    @State private var quizzing: SportGuide?
    @State private var passed = SportGuideProgress.passed()

    init(athlete: Athlete, sportSlug: String? = nil) {
        self.athlete = athlete
        _slug = State(initialValue: sportSlug ?? Self.guideSlugs(athlete).first ?? "")
    }

    /// The athlete's sports that have a guide, the active one first.
    static func guideSlugs(_ athlete: Athlete) -> [String] {
        var seen = Set<String>()
        return athlete.sortedSports.map(\.sportSlug).filter { sportGuidesBySlug[$0] != nil && seen.insert($0).inserted }
    }

    private var guide: SportGuide? { sportGuidesBySlug[slug] }
    private var sport: SportInfo? { allSportsBySlug[slug] }
    private var athleteSport: AthleteSport? { athlete.sports.first { $0.sportSlug == slug } }
    private var sportName: String { sport?.name ?? displayName(forSlug: slug) }

    private var phase: SeasonPhase? {
        athleteSport.map { PhaseCalculator.phase(today: .now, seasonStart: $0.seasonStart, seasonEnd: $0.seasonEnd) }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                if let guide {
                    VStack(alignment: .leading, spacing: Space.xl) {
                        ScreenTitle(sportName)
                        if Self.guideSlugs(athlete).count > 1 { sportPicker }
                        if let phase { nowCard(guide, phase: phase) }
                        myPosition(guide)
                        whatWins(guide)
                        if !guide.quiz.isEmpty { quizButton(guide) }
                        RowGroup {
                            // Two groups: a view builder takes ten parts at most.
                            Group {
                                HowRow(title: "What the best do") { succeed(guide) }
                                line
                                HowRow(title: "What the sport takes") { demands(guide) }
                                line
                                HowRow(title: "Through the year") { season(guide) }
                                line
                                HowRow(title: "In the gym") { gym(guide) }
                                line
                            }
                            Group {
                                HowRow(title: "Common injuries") { injuries(guide) }
                                line
                                HowRow(title: "The mind and fuel") { mindsetAndFuel(guide) }
                                if !otherPositions(guide).isEmpty {
                                    line
                                    HowRow(title: position(in: guide) == nil ? "By position" : "Other positions") { positions(guide) }
                                }
                                line
                                HowRow(title: "Sources") { sources(guide) }
                            }
                        }
                        // The row about injuries is closed: this stays open.
                        Text("Sharp pain or swelling: stop and get it checked.")
                            .font(.body)
                            .foregroundStyle(AppTheme.ink)
                            .fixedSize(horizontal: false, vertical: true)
                        ReviewNote(reviewed: KnowledgeReleaseStore.current.isReviewed(sport: guide.slug), subject: "guide")
                    }
                    // Another sport starts with its own rows closed.
                    .id(guide.slug)
                    .padding(.horizontal, Layout.page)
                    .padding(.top, Space.xs)
                    .padding(.bottom, Space.xxxl)
                    .containerRelativeFrame(.horizontal)
                } else {
                    EmptyNote(systemImage: "book.closed", title: "No guide for this sport yet",
                              detail: "Guides cover the 29 main sports. Switch to one of them in Me → Sports to read its guide.")
                        .padding(.top, Space.xxxl)
                        .pageMargins()
                }
            }
            .scrollIndicators(.hidden)
            .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
            .appScreen()
            .sheetBar(onClose: { dismiss() })
            .task { catalogue = CatalogueLoader.load(from: AppConfig.packsDirectory()) }
            .sheet(item: $detailItem) { item in
                NavigationStack { ItemDetailView(item: item, closes: true) }
            }
            .fullScreenCover(item: $quizzing) { guide in
                CampusLessonPlayer(
                    lesson: CampusLesson(id: "guide-\(guide.slug)", title: sportName, minutes: 3, sections: [], takeaways: []),
                    customSteps: guide.quizSteps
                ) {
                    SportGuideProgress.markPassed(guide.slug)
                    passed = SportGuideProgress.passed()
                }
            }
        }
    }

    // MARK: Parts

    private var line: some View { Rectangle().fill(AppTheme.hairline).frame(height: 1) }

    /// The athlete's own position, when the guide has a sentence for it.
    private func position(in guide: SportGuide) -> (slug: String, name: String, tip: String)? {
        guard let own = athleteSport?.positionSlug, let tip = guide.positions[own],
              let position = sport?.positions.first(where: { $0.slug == own }) else { return nil }
        return (own, position.name, tip)
    }

    private func otherPositions(_ guide: SportGuide) -> [(slug: String, name: String, tip: String)] {
        let own = position(in: guide)?.slug
        return (sport?.positions ?? []).compactMap { p in
            guard p.slug != own, let tip = guide.positions[p.slug] else { return nil }
            return (p.slug, p.name, tip)
        }
    }

    /// "Position · Midfielder", in the sport's own word (event group, seat, weapon).
    @ViewBuilder
    private func myPosition(_ guide: SportGuide) -> some View {
        if let mine = position(in: guide) {
            VStack(alignment: .leading, spacing: Space.xxs) {
                Text(SportLanguage.of(guide.slug).positionLabel)
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(AppTheme.secondaryText)
                Text(mine.name)
                    .scaledFont(size: 20, weight: .medium, relativeTo: .title3)
                    .foregroundStyle(AppTheme.ink)
                Text(mine.tip)
                    .font(.body)
                    .foregroundStyle(AppTheme.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
        }
    }

    /// The first three of what the best do; the others stay in their row.
    private func whatWins(_ guide: SportGuide) -> some View {
        VStack(alignment: .leading, spacing: Space.m) {
            Text("3 things that win")
                .scaledFont(size: 20, weight: .medium, relativeTo: .title3)
                .foregroundStyle(AppTheme.ink)
                .accessibilityAddTraits(.isHeader)
            ForEach(Array(guide.succeed.prefix(3).enumerated()), id: \.offset) { _, tip in entry(title: tip.title, body: tip.body) }
        }
    }

    private func quizButton(_ guide: SportGuide) -> some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            Button { quizzing = guide } label: {
                Text(verbatim: tr("Take the quiz · \(guide.quiz.count) questions")).frame(maxWidth: .infinity)
            }
            .buttonStyle(.secondary)
            .accessibilityIdentifier("guide.quiz")
            if passed.contains(guide.slug) {
                Text("Passed")
                    .font(.footnote)
                    .foregroundStyle(AppTheme.secondaryText)
            }
        }
    }

    private func positions(_ guide: SportGuide) -> some View {
        VStack(alignment: .leading, spacing: Space.m) {
            ForEach(otherPositions(guide), id: \.slug) { entry(title: $0.name, body: $0.tip) }
        }
        .padding(.bottom, Space.s)
    }

    /// A name and what it means, inside an open row.
    private func entry(title: String, body: String) -> some View {
        VStack(alignment: .leading, spacing: Space.xxs) {
            Text(title)
                .font(.body.weight(.medium))
                .foregroundStyle(AppTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
            Text(body)
                .font(.subheadline)
                .foregroundStyle(AppTheme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var sportPicker: some View {
        ScrollView(.horizontal) {
            HStack(spacing: Space.xs) {
                ForEach(Self.guideSlugs(athlete), id: \.self) { s in
                    Button { slug = s } label: {
                        // V9: glass chips; the picked one is the brighter plate with an ink edge.
                        Text(allSportsBySlug[s]?.name ?? displayName(forSlug: s))
                            .font(.subheadline.weight(.medium))
                            .lineLimit(1)
                            .padding(.horizontal, Space.m)
                            .frame(minHeight: 44)
                            .foregroundStyle(AppTheme.ink)
                            .selectableSurface(s == slug, shape: Capsule())
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.pressable)
                    .accessibilityAddTraits(s == slug ? .isSelected : [])
                }
            }
        }
        .scrollIndicators(.hidden)
    }

    /// Where the athlete is in their season, and what that means right now.
    private func nowCard(_ guide: SportGuide, phase: SeasonPhase) -> some View {
        // V8: the one coloured card — the sport (green) and where the athlete is in its year.
        AuraCard(.game, focus: UnitPoint(x: 0.2, y: 0.3), radius: 200) {
            VStack(alignment: .leading, spacing: Space.xs) {
                Text("Right now")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(AppTheme.secondaryText)
                Text(AthleteStats.phaseLabel(phase))
                    .scaledFont(size: 30, weight: .regular, relativeTo: .largeTitle)
                    .tracking(-0.6)
                    .foregroundStyle(AppTheme.ink)
                Text(guide.seasonAdvice(for: phase))
                    .font(.body)
                    .foregroundStyle(AppTheme.ink.opacity(0.85))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .combine)
    }

    private func demands(_ guide: SportGuide) -> some View {
        VStack(alignment: .leading, spacing: Space.m) {
            ForEach(guide.demands, id: \.self) { entry(title: $0.label, body: $0.value) }
        }
        .padding(.bottom, Space.s)
    }

    private func succeed(_ guide: SportGuide) -> some View {
        VStack(alignment: .leading, spacing: Space.m) {
            Text(guide.headline)
                .font(.body)
                .foregroundStyle(AppTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
            ForEach(Array(guide.succeed.dropFirst(3).enumerated()), id: \.offset) { _, tip in entry(title: tip.title, body: tip.body) }
        }
        .padding(.bottom, Space.s)
    }

    private func season(_ guide: SportGuide) -> some View {
        VStack(spacing: 0) {
            seasonRow("Off-season", guide.season.off, current: phase == .offSeason || phase == .postSeason)
            seasonRow("Pre-season", guide.season.pre, current: phase == .preSeason)
            seasonRow("In-season", guide.season.inSeason, current: phase == .inSeason)
        }
    }

    private func seasonRow(_ title: String, _ body: String, current: Bool) -> some View {
        VStack(alignment: .leading, spacing: Space.xxs) {
            HStack(spacing: Space.xs) {
                Text(title)
                    .scaledFont(size: 17, weight: .medium, relativeTo: .headline)
                    .foregroundStyle(AppTheme.ink)
                if current { Tag("Now", color: AuraTone.game.mark) }
            }
            Text(body)
                .font(.subheadline)
                .foregroundStyle(AppTheme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, Space.s)
    }

    private func gym(_ guide: SportGuide) -> some View {
        VStack(alignment: .leading, spacing: Space.s) {
            VStack(alignment: .leading, spacing: Space.xs) {
                ForEach(guide.gym.focus, id: \.self) { f in
                    Label {
                        Text(f).foregroundStyle(AppTheme.ink)
                    } icon: {
                        Image(systemName: "checkmark.circle").foregroundStyle(AppTheme.secondaryText)
                    }
                    .font(.subheadline.weight(.medium))
                }
            }
            exerciseChips(guide.gym.exercises)
        }
        .padding(.bottom, Space.s)
    }

    private func injuries(_ guide: SportGuide) -> some View {
        VStack(alignment: .leading, spacing: Space.l) {
            ForEach(guide.injuries, id: \.self) { injury in
                VStack(alignment: .leading, spacing: Space.s) {
                    entry(title: injury.area, body: injury.body)
                    if !injury.exercises.isEmpty { exerciseChips(injury.exercises) }
                }
            }
        }
        .padding(.bottom, Space.s)
    }

    /// Exercises by name; the ones in the downloaded library open their page.
    private func exerciseChips(_ slugs: [String]) -> some View {
        WrapLayout(spacing: Space.xs) {
            ForEach(slugs, id: \.self) { s in
                let item = catalogue.item(s)
                Button { detailItem = item } label: {
                    HStack(spacing: Space.xs) {
                        Text(item?.name ?? displayName(forSlug: s)).lineLimit(1)
                        if item != nil {
                            Image(systemName: "chevron.right")
                                .font(.caption2.weight(.medium))
                                .foregroundStyle(AppTheme.secondaryText)
                                .accessibilityHidden(true)
                        }
                    }
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(AppTheme.ink)
                    .padding(.horizontal, Space.m)
                    .frame(minHeight: 44)
                    .background(AppTheme.glass, in: Capsule())
                    .overlay { Capsule().strokeBorder(AppTheme.glassEdge, lineWidth: 1) }
                    .contentShape(Capsule())
                }
                .buttonStyle(.pressable)
                .disabled(item == nil)
            }
        }
    }

    private func mindsetAndFuel(_ guide: SportGuide) -> some View {
        VStack(alignment: .leading, spacing: Space.m) {
            VStack(alignment: .leading, spacing: Space.xs) {
                ForEach(guide.mindset, id: \.self) { text in
                    Text(text)
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            entry(title: AppLanguage.t("Fuel"), body: guide.fuel)
        }
        .padding(.bottom, Space.s)
    }

    private func sources(_ guide: SportGuide) -> some View {
        VStack(alignment: .leading, spacing: Space.s) {
            ForEach(guide.sources, id: \.self) { source in
                VStack(alignment: .leading, spacing: Space.xxs) {
                    if let url = URL(string: source.url) {
                        Link(destination: url) {
                            Text(source.title)
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(AppTheme.ink)
                                .underline()
                                .multilineTextAlignment(.leading)
                        }
                    }
                    Text(source.detail)
                        .font(.footnote)
                        .foregroundStyle(AppTheme.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}
