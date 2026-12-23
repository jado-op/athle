import SwiftUI

/// The pieces of §15's onboarding (sport → position → season → equipment →
/// coach) as standalone choosers, so first-run setup and the Me tab's edit
/// sheets are literally the same screens.

enum SportIcon {
    static func name(for slug: String) -> String {
        let exact: [String: String] = [
            "soccer": "soccerball", "football": "football.fill", "flag-football": "football.fill",
            "basketball": "basketball.fill", "unified-basketball": "basketball.fill", "wheelchair-basketball": "basketball.fill",
            "baseball": "baseball.fill", "softball": "baseball.fill", "beep-baseball": "baseball.fill",
            "volleyball": "volleyball.fill", "boys-volleyball": "volleyball.fill", "sand-volleyball": "volleyball.fill", "sitting-volleyball": "volleyball.fill",
            "tennis": "tennis.racket", "ice-hockey": "hockey.puck.fill", "inline-hockey": "hockey.puck.fill", "adapted-floor-hockey": "hockey.puck.fill",
            "swimming-diving": "figure.pool.swim", "adapted-swimming": "figure.pool.swim", "water-polo": "figure.pool.swim",
            "cross-country": "figure.run", "track-and-field": "figure.run", "unified-track": "figure.run", "para-track": "figure.run", "orienteering": "figure.run",
            "golf": "figure.golf", "disc-golf": "figure.golf", "wrestling": "figure.wrestling", "judo": "figure.wrestling",
            "skiing": "figure.skiing.downhill", "rowing": "figure.rower", "fencing": "figure.fencing",
            "snowboarding": "figure.snowboarding", "indoor-track-and-field": "figure.run", "unified-sports": "figure.2.arms.open",
            "gymnastics": "figure.gymnastics", "bowling": "figure.bowling", "lacrosse": "figure.lacrosse", "lacrosse-box": "figure.lacrosse",
            "badminton": "figure.badminton", "table-tennis": "figure.table.tennis", "cycling": "bicycle", "mountain-biking": "bicycle", "bmx": "bicycle",
            "weightlifting": "dumbbell.fill", "powerlifting": "dumbbell.fill", "crossfit-style-conditioning": "dumbbell.fill",
            "climbing": "figure.climbing", "surfing": "figure.surfing", "sailing": "sailboat.fill", "archery": "target", "rifle": "scope",
            "competitive-dance": "figure.dance", "step-team": "figure.dance", "competitive-spirit": "megaphone.fill", "cheerleading-sideline": "megaphone.fill",
            "equestrian": "figure.equestrian.sports", "skateboarding": "figure.skateboarding",
        ]
        return exact[slug] ?? "sportscourt.fill"
    }
}

enum EquipmentCatalog {
    /// Everything an athlete might own. `.none` tags (a wall, a step) are
    /// assumed and never asked about.
    static let options: [(level: EquipmentLevel, tags: [String])] = [
        (.minimal, equipmentLevelByTag.filter { $0.value == .minimal }.map(\.key).sorted()),
        (.full, equipmentLevelByTag.filter { $0.value == .full }.map(\.key).sorted()),
    ]

    static func title(for level: EquipmentLevel) -> String {
        switch level {
        case .none: "Bodyweight"
        case .minimal: "Small kit and extras"
        case .full: "Gym equipment"
        }
    }
}

struct SportChooser: View {
    @Binding var selection: String?
    @State private var searchText = ""

    private var sports: [SportInfo] {
        FuzzySearch.rank(allSports.sorted { $0.name < $1.name }, query: searchText, fields: CatalogueSearch.fields)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            HStack(spacing: Space.s) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(AppTheme.secondaryText)
                    .accessibilityHidden(true)
                TextField(tr("Search \(allSports.count) sports"), text: $searchText)
                    .foregroundStyle(AppTheme.ink)
            }
            .fieldSurface()

            // The featured sports first; everything else under "More sports".
            // While searching, one ranked list.
            if searchText.trimmingCharacters(in: .whitespaces).isEmpty {
                sportTiles(sports.filter { $0.featured == true })
                Text("More sports")
                    .scaledFont(size: 20, weight: .medium, relativeTo: .title3)
                    .foregroundStyle(AppTheme.ink)
                    .padding(.top, Space.xs)
                sportList(sports.filter { $0.featured != true })
            } else {
                sportList(sports)
            }
            if sports.isEmpty {
                EmptyNote(systemImage: "magnifyingglass", title: tr("No sport matches \"\(searchText)\"."))
            }
        }
    }

    /// Two columns of tiles for the common sports (F054): quicker to scan than seven tall rows.
    private func sportTiles(_ list: [SportInfo]) -> some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: Space.s), GridItem(.flexible(), spacing: Space.s)], spacing: Space.s) {
            ForEach(list, id: \.slug) { sport in
                Button { selection = sport.slug } label: {
                    VStack(alignment: .leading, spacing: Space.xs) {
                        Image(systemName: SportIcon.name(for: sport.slug))
                            .font(.system(size: 22))
                            .foregroundStyle(AppTheme.ink)
                            .accessibilityHidden(true)
                        Text(sport.name)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(AppTheme.ink)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, minHeight: 72, alignment: .leading)
                    .padding(Layout.tile)
                    .glassSurface(cornerRadius: Radius.tile)
                    .overlay {
                        RoundedRectangle(cornerRadius: Radius.tile, style: .continuous)
                            .strokeBorder(selection == sport.slug ? AppTheme.ink : Color.clear, lineWidth: 2)
                    }
                }
                .buttonStyle(.pressable)
                .accessibilityAddTraits(selection == sport.slug ? .isSelected : [])
                .accessibilityHint(SeasonLine.text(sport.season))
            }
        }
    }

    private func sportList(_ list: [SportInfo]) -> some View {
        LazyVStack(spacing: Space.s) {
            ForEach(list, id: \.slug) { sport in
                Button {
                    selection = sport.slug
                } label: {
                    OptionRow(
                        title: sport.name,
                        systemImage: SportIcon.name(for: sport.slug), isSelected: selection == sport.slug
                    )
                }
                .buttonStyle(.pressable)
                .accessibilityHint(SeasonLine.text(sport.season))
            }
        }
    }
}

struct PositionChooser: View {
    let sport: SportInfo
    @Binding var selection: String?
    /// The sport's format (beach, sitting…), when it has more than one; nil is the first, standard one.
    var format: Binding<String?>? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            if let format, !sport.formatList.isEmpty {
                VStack(alignment: .leading, spacing: Space.s) {
                    Text("How you play")
                        .scaledFont(size: 20, weight: .medium, relativeTo: .title3)
                        .foregroundStyle(AppTheme.ink)
                    ForEach(Array(sport.formatList.enumerated()), id: \.element.slug) { index, option in
                        let isSelected = format.wrappedValue == option.slug || (format.wrappedValue == nil && index == 0)
                        Button {
                            format.wrappedValue = index == 0 ? nil : option.slug
                        } label: {
                            OptionRow(title: option.name, systemImage: SportIcon.name(for: sport.slug), isSelected: isSelected)
                        }
                        .buttonStyle(.pressable)
                    }
                }
            }
            if !sport.positions.isEmpty {
                if format != nil, !sport.formatList.isEmpty {
                    Text(SportLanguage.of(sport.slug).positionLabel)
                        .scaledFont(size: 20, weight: .medium, relativeTo: .title3)
                        .foregroundStyle(AppTheme.ink)
                }
                positions
            }
        }
    }

    private var positions: some View {
        VStack(spacing: Space.s) {
            Button {
                selection = nil
            } label: {
                OptionRow(title: "No specific position", subtitle: "Train for the sport as a whole", isSelected: selection == nil)
            }
            .buttonStyle(.pressable)
            ForEach(sport.positions, id: \.slug) { position in
                Button {
                    selection = position.slug
                } label: {
                    OptionRow(title: position.name, isSelected: selection == position.slug)
                }
                .buttonStyle(.pressable)
            }
        }
    }
}

struct SeasonEditor: View {
    @Binding var start: Date
    @Binding var end: Date
    @Environment(\.dynamicTypeSize) private var typeSize

    /// Both dates one format (N002); at large text the label sits above its date instead of beside it (BT01).
    @ViewBuilder
    private func dateRow(_ title: String, icon: String, date: Binding<Date>, range: ClosedRange<Date>) -> some View {
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: Space.xs) {
                Label(title, systemImage: icon).foregroundStyle(AppTheme.ink)
                DatePicker(AppLanguage.t(title), selection: date, in: range, displayedComponents: .date).labelsHidden()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, Space.s)
        } else {
            HStack(spacing: Space.s) {
                Label(title, systemImage: icon).foregroundStyle(AppTheme.ink)
                Spacer(minLength: Space.xs)
                // Its full width: squeezed, the picker falls back to "11/30/26" beside "Aug 1, 2026" (N002).
                DatePicker(AppLanguage.t(title), selection: date, in: range, displayedComponents: .date).labelsHidden().fixedSize()
            }
            .padding(.vertical, Space.s)
        }
    }

    private var weeks: Int {
        max(0, (Calendar.current.dateComponents([.day], from: start, to: end).day ?? 0) / 7)
    }

    var body: some View {
        VStack(spacing: Space.s) {
            VStack(spacing: 0) {
                dateRow("Season starts", icon: "flag.fill", date: $start, range: .distantPast ... .distantFuture)
                Divider().overlay(AppTheme.hairline)
                dateRow("Season ends", icon: "flag.checkered", date: $end, range: start ... .distantFuture)
            }
            .tint(AppTheme.accent)
            .cardStyle()
            HStack(alignment: .firstTextBaseline, spacing: Space.s) {
                Image(systemName: "calendar")
                    .font(.footnote)
                    .foregroundStyle(AppTheme.secondaryText)
                    .accessibilityHidden(true)
                Text(tr("\(weeks) weeks of season: build before, stay fresh during, recover after."))
                    .font(.footnote)
                    .foregroundStyle(AppTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .cardStyle(padding: Layout.tile)
        }
    }
}

struct EquipmentChooser: View {
    @Binding var selection: Set<String>
    /// The athlete's sport: its own gear leads, other sports' gear sits under "Other sports" (N006).
    var sportSlug: String? = nil
    @State private var showList = false
    @State private var showOthers = false

    /// What "Some things at home" fills in: small things most homes can hold.
    private static let homeKit = ["dumbbell", "band", "mini-band", "jump-rope", "foam-roller", "kettlebell", "pull-up-bar"]

    private var others: Set<String> { SportKit.others(sportSlug: sportSlug) }
    private var own: [String] { allTags.filter { SportKit.own(sportSlug: sportSlug).contains($0) }.sorted() }
    private var allTags: [String] { EquipmentCatalog.options.flatMap(\.tags) }
    private var pickedCount: Int { selection.filter { !TrainingSpace.tags.contains($0) }.count }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.xl) {
            // Three big answers first (F237): the long list is one tap behind.
            VStack(spacing: Space.s) {
                answer("Full gym", detail: "Racks, barbells, benches, machines", icon: "dumbbell.fill") {
                    selection.formUnion(allTags.filter { !others.contains($0) })
                }
                answer("Some things at home", detail: "Dumbbells, bands, a bar", icon: "house.fill") {
                    // Room to move and their sport's own gear stay as said; the list opens, so nothing is assumed unseen.
                    let kept = selection.filter { TrainingSpace.tags.contains($0) || own.contains($0) }
                    selection = kept.union(Self.homeKit.filter { allTags.contains($0) })
                    withAnimation { showList = true }
                }
                answer("Nothing", detail: "Bodyweight only is a real answer", icon: "figure.strengthtraining.functional") {
                    selection = selection.filter { TrainingSpace.tags.contains($0) }
                }
            }
            HStack {
                Text(pickedCount == 1 ? tr("1 thing picked") : tr("\(pickedCount) things picked"))
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryText)
                Spacer(minLength: Space.xs)
                Button(showList ? "Hide the list" : "Change the list") { withAnimation { showList.toggle() } }
                    .buttonStyle(.quiet)
            }

            if showList {
                // The athlete's own sport first.
                if !own.isEmpty { chipGroup(sportSlug.flatMap { allSportsBySlug[$0]?.name }, tags: own) }
                ForEach(EquipmentCatalog.options, id: \.level) { group in
                    chipGroup(EquipmentCatalog.title(for: group.level), tags: group.tags.filter { !others.contains($0) && !own.contains($0) })
                }
                if !others.isEmpty {
                    FoldRow(title: "Other sports", isOpen: $showOthers) {
                        chipGroup(nil, tags: allTags.filter { others.contains($0) }.sorted())
                            .padding(.top, Space.xs)
                    }
                }
            }

            // Room to move (owner Q21): sprints, jumps and throws need room the plan can't see. Unknown means
            // not there, so these stay off until the athlete says so.
            VStack(alignment: .leading, spacing: Space.s) {
                Text("Room to move")
                    .font(.body.weight(.medium))
                    .foregroundStyle(AppTheme.ink)
                Text("Sprints, jumps and throws only come into your plan once you tell ATHLE you have room for them.")
                    .font(.footnote)
                    .foregroundStyle(AppTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                ForEach(TrainingSpace.allCases, id: \.self) { space in
                    Button {
                        if selection.contains(space.tag) { selection.remove(space.tag) } else { selection.insert(space.tag) }
                    } label: {
                        HStack(alignment: .top, spacing: Space.s) {
                            Image(systemName: selection.contains(space.tag) ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(selection.contains(space.tag) ? AppTheme.ink : AppTheme.secondaryText)
                                .accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(space.title)
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(AppTheme.ink)
                                Text(space.detail)
                                    .font(.footnote)
                                    .foregroundStyle(AppTheme.secondaryText)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            Spacer(minLength: 0)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.pressable)
                    .accessibilityAddTraits(selection.contains(space.tag) ? .isSelected : [])
                }
            }
        }
    }

    private func answer(_ title: String, detail: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: Space.s) {
                Image(systemName: icon)
                    .font(.system(size: 20))
                    .foregroundStyle(AppTheme.secondaryText)
                    .frame(width: 28)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: Space.xxs) {
                    Text(title)
                        .scaledFont(size: 17, weight: .medium, relativeTo: .body)
                        .foregroundStyle(AppTheme.ink)
                    Text(detail)
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(Layout.tile)
            .frame(minHeight: 64)
            .glassSurface(cornerRadius: Radius.tile)
        }
        .buttonStyle(.pressable)
    }

    private func chipGroup(_ title: String?, tags: [String]) -> some View {
        VStack(alignment: .leading, spacing: Space.s) {
            HStack {
                if let title {
                    Text(title)
                        .font(.body.weight(.medium))
                        .foregroundStyle(AppTheme.ink)
                }
                Spacer()
                let allSelected = Set(tags).isSubset(of: selection)
                Button(allSelected ? "Clear" : "Select all") {
                    if allSelected { selection.subtract(tags) } else { selection.formUnion(tags) }
                }
                .buttonStyle(.quiet)
            }
            FlowLayout(spacing: Space.xs) {
                ForEach(tags, id: \.self) { tag in
                    Button {
                        if selection.contains(tag) { selection.remove(tag) } else { selection.insert(tag) }
                    } label: {
                        Chip(displayName(forSlug: tag), isSelected: selection.contains(tag))
                    }
                    .buttonStyle(.pressable)
                }
            }
        }
    }
}

/// What the athlete can say about their training experience: a level, or that they don't know.
enum ExperienceAnswer: Hashable {
    case level(TrainingExperience)
    case unsure

    static var saved: ExperienceAnswer? {
        TrainingExperience.saved.map { .level($0) } ?? (TrainingExperience.isUnsure ? .unsure : nil)
    }

    func save() {
        switch self {
        case .level(let level): TrainingExperience.saved = level
        case .unsure: TrainingExperience.answerUnsure()
        }
    }
}

/// The three levels and "Not sure": the same choice in the setup and in Me.
struct ExperienceChooser: View {
    @Binding var selection: ExperienceAnswer?

    var body: some View {
        VStack(spacing: Space.s) {
            ForEach(TrainingExperience.allCases, id: \.self) { level in
                Button { selection = .level(level) } label: {
                    OptionRow(title: level.title, subtitle: level.detail, isSelected: selection == .level(level))
                }
                .buttonStyle(.pressable)
            }
            Button { selection = .unsure } label: {
                OptionRow(title: "Not sure", subtitle: "We start easy and careful", isSelected: selection == .unsure)
            }
            .buttonStyle(.pressable)
        }
    }
}

/// The season line under a sport (B054): whole translated sentences, never "Year Round season".
enum SeasonLine {
    static func text(_ season: String) -> String {
        switch season.uppercased().replacingOccurrences(of: " ", with: "_") {
        case "FALL": return tr("Fall season")
        case "WINTER": return tr("Winter season")
        case "SPRING": return tr("Spring season")
        case "SUMMER": return tr("Summer season")
        default: return tr("All year")
        }
    }
}
