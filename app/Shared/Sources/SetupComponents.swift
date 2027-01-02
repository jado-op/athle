import SwiftUI

/// The pieces of §15's onboarding (sport → position → season → equipment →
/// coach) as standalone choosers, so first-run setup and the Me tab's edit
/// sheets are literally the same screens.

enum SportIcon {
    static let general = "sportscourt.fill"

    /// The sport's own figure. A symbol this iPhone's iOS doesn't have would leave an empty mark: then the general one.
    static func name(for slug: String) -> String {
        guard let name = exact[slug] else { return general }
        #if os(iOS)
        if UIImage(systemName: name) == nil { return general }
        #endif
        return name
    }

    static let exact: [String: String] = [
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
}

enum EquipmentCatalog {
    /// Everything an athlete might own. `.none` tags (a wall, a step) are
    /// assumed and never asked about.
    static let options: [(level: EquipmentLevel, tags: [String])] = [
        (.minimal, equipmentLevelByTag.filter { $0.value == .minimal }.map(\.key).sorted()),
        (.full, equipmentLevelByTag.filter { $0.value == .full }.map(\.key).sorted()),
    ]

    /// What "Full gym" stands for: everything but other sports' gear.
    static func fullGym(sportSlug: String?) -> [String] {
        let others = SportKit.others(sportSlug: sportSlug)
        return options.flatMap(\.tags).filter { !others.contains($0) }
    }

    static func title(for level: EquipmentLevel) -> String {
        switch level {
        case .none: "Bodyweight"
        case .minimal: "Small kit and extras"
        case .full: "Gym equipment"
        }
    }
}

/// Search, the eight tiles for the phone's region, then every sport from A to Z (F332). No line claims whose season it is.
struct SportChooser: View {
    @Binding var selection: String?
    @State private var searchText = ""
    @Environment(\.dynamicTypeSize) private var typeSize

    private var sorted: [SportInfo] {
        allSports.sorted { AppLanguage.t($0.name).localizedCaseInsensitiveCompare(AppLanguage.t($1.name)) == .orderedAscending }
    }

    private var tiles: [SportInfo] { SetupSports.tiles(region: Locale.current.region?.identifier).compactMap { allSportsBySlug[$0] } }

    private var isRunning: Bool { SetupSports.meansRunning(searchText) }

    /// "Running" is two sports here: both come first, each with what it means.
    private var found: [SportInfo] {
        let ranked = FuzzySearch.rank(sorted, query: searchText, fields: CatalogueSearch.fields)
        guard isRunning else { return ranked }
        let running = ["cross-country", "track-and-field"].compactMap { allSportsBySlug[$0] }
        return running + ranked.filter { sport in !running.contains { $0.slug == sport.slug } }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            HStack(spacing: Space.s) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(AppTheme.secondaryText)
                    .accessibilityHidden(true)
                TextField(tr("Search \(allSports.count) sports"), text: $searchText)
                    .foregroundStyle(AppTheme.ink)
                    .autocorrectionDisabled()
                    .accessibilityIdentifier("sport.search")
            }
            .fieldSurface()

            if searchText.trimmingCharacters(in: .whitespaces).isEmpty {
                sportTiles(tiles)
                Text("All sports")
                    .scaledFont(size: 20, weight: .medium, relativeTo: .title3)
                    .foregroundStyle(AppTheme.ink)
                    .padding(.top, Space.xs)
                sportList(sorted)
            } else if found.isEmpty {
                EmptyNote(systemImage: "magnifyingglass", title: tr("No sport matches \"\(searchText)\"."))
            } else {
                sportList(found)
            }
        }
    }

    /// Two columns, one at very large text, where a name needs the whole width (BT06).
    private func sportTiles(_ list: [SportInfo]) -> some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: Space.s), count: typeSize.isAccessibilitySize ? 1 : 2)
        return LazyVGrid(columns: columns, spacing: Space.s) {
            ForEach(list, id: \.slug) { sport in
                Button { selection = sport.slug } label: {
                    HStack(spacing: Space.s) {
                        Image(systemName: SportIcon.name(for: sport.slug))
                            .font(.system(size: 20))
                            .foregroundStyle(AppTheme.ink)
                            .frame(width: 26)
                            .accessibilityHidden(true)
                        Text(sport.name)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(AppTheme.ink)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, Layout.tile)
                    .frame(maxWidth: .infinity, minHeight: 60, alignment: .leading)
                    .selectableSurface(selection == sport.slug, shape: RoundedRectangle(cornerRadius: Radius.tile, style: .continuous))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.pressable)
                .accessibilityAddTraits(selection == sport.slug ? .isSelected : [])
                .accessibilityIdentifier("sport.\(sport.slug)")
            }
        }
    }

    private func sportList(_ list: [SportInfo]) -> some View {
        LazyVStack(spacing: 0) {
            ForEach(list, id: \.slug) { sport in
                let selected = selection == sport.slug
                Button { selection = sport.slug } label: {
                    HStack(spacing: Space.s) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(sport.name)
                                .font(.body)
                                .foregroundStyle(AppTheme.ink)
                            if isRunning, let hint = SetupSports.runningHint(sport.slug) {
                                Text(hint)
                                    .font(.subheadline)
                                    .foregroundStyle(AppTheme.secondaryText)
                            }
                        }
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: Space.xs)
                        if selected { CheckPuck(on: true) }
                    }
                    .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.pressable)
                .accessibilityAddTraits(selected ? .isSelected : [])
                .accessibilityIdentifier("sport.\(sport.slug)")
                Divider().overlay(AppTheme.hairline)
            }
        }
    }
}

/// The setup's position and format under the picked sport: names only, nothing has to be picked.
struct PositionChips: View {
    let sport: SportInfo
    @Binding var position: String?
    @Binding var format: String?

    var body: some View {
        VStack(alignment: .leading, spacing: Space.l) {
            if !sport.formatList.isEmpty {
                VStack(alignment: .leading, spacing: Space.s) {
                    QuestionLabel("How you play")
                    WrapLayout(spacing: Space.xs) {
                        ForEach(Array(sport.formatList.enumerated()), id: \.element.slug) { index, option in
                            // The first one is the sport's usual form: the only thing the setup preselects.
                            let on = format == option.slug || (format == nil && index == 0)
                            Button { format = index == 0 ? nil : option.slug } label: { Chip(option.name, isSelected: on) }
                                .buttonStyle(.pressable)
                        }
                    }
                }
            }
            if !sport.positions.isEmpty {
                VStack(alignment: .leading, spacing: Space.s) {
                    QuestionLabel(Self.question(SportLanguage.of(sport.slug).positionLabel))
                    WrapLayout(spacing: Space.xs) {
                        ForEach(sport.positions, id: \.slug) { option in
                            let on = position == option.slug
                            Button { position = on ? nil : option.slug } label: { Chip(option.name, isSelected: on) }
                                .buttonStyle(.pressable)
                        }
                    }
                }
            }
        }
        .sensoryFeedback(Haptics.pick, trigger: position)
    }

    /// Whole sentences: "Your event group", never a noun glued into one.
    private static func question(_ label: String) -> String {
        switch label {
        case "Position": "Your position (optional)"
        case "Event", "Event group": "Your events (optional)"
        case "Discipline": "Your discipline (optional)"
        case "Weight class": "Your weight class (optional)"
        case "Weapon": "Your weapon (optional)"
        case "Seat": "Your seat (optional)"
        default: "What you do in your sport (optional)"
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
            .tint(AppTheme.controlOn)
            .cardStyle()
            // A start after the end takes the end along: a season is never saved as over before it begins (B046).
            .onChange(of: start) { _, new in if end < new { end = new } }
            SeasonPlanChart(start: start, end: end)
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
    /// Something was picked before the page opened: the list is open, so it can be seen.
    var opensList = false
    @State private var showList = false
    @State private var showOthers = false

    /// What "Some things at home" fills in: small things most homes can hold.
    private static let homeKit = ["dumbbell", "band", "mini-band", "jump-rope", "foam-roller", "kettlebell", "pull-up-bar"]

    private var others: Set<String> { SportKit.others(sportSlug: sportSlug) }
    private var own: [String] { allTags.filter { SportKit.own(sportSlug: sportSlug).contains($0) }.sorted() }
    private var allTags: [String] { EquipmentCatalog.options.flatMap(\.tags) }
    private var pickedCount: Int { selection.filter { !TrainingSpace.tags.contains($0) }.count }

    // Which of the three answers the picks are. A list changed by hand is none of them: the count below says what is picked.
    private var hasFullGym: Bool { selection.isSuperset(of: EquipmentCatalog.fullGym(sportSlug: sportSlug)) }
    private var hasHomeKit: Bool {
        !pickedNothing && selection.filter { !TrainingSpace.tags.contains($0) && !own.contains($0) } == Set(Self.homeKit.filter { allTags.contains($0) && !own.contains($0) })
    }
    private var pickedNothing: Bool { pickedCount == 0 }
    /// Nothing picked is an answer only once it was given.
    @State private var saidNothing = UserDefaults.standard.bool(forKey: "setup.equipmentAnswered")

    var body: some View {
        VStack(alignment: .leading, spacing: Space.xl) {
            // Three big answers first (F237): the long list is one tap behind.
            VStack(spacing: Space.s) {
                answer("Full gym", detail: "Racks, barbells, benches, machines", icon: "dumbbell.fill", on: hasFullGym) {
                    selection.formUnion(EquipmentCatalog.fullGym(sportSlug: sportSlug))
                }
                answer("Some things at home", detail: "Dumbbells, bands, a bar", icon: "house.fill", on: hasHomeKit) {
                    // Room to move and their sport's own gear stay as said; the list opens, so nothing is assumed unseen.
                    let kept = selection.filter { TrainingSpace.tags.contains($0) || own.contains($0) }
                    selection = kept.union(Self.homeKit.filter { allTags.contains($0) })
                    withAnimation { showList = true }
                }
                answer("Nothing", detail: "Bodyweight only is a real answer", icon: "figure.strengthtraining.functional", on: pickedNothing && saidNothing) {
                    saidNothing = true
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
        .onAppear { if opensList { showList = true } }
    }

    private func answer(_ title: String, detail: String, icon: String, on: Bool, action: @escaping () -> Void) -> some View {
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
                CheckPuck(on: on)
            }
            .padding(Layout.tile)
            .frame(minHeight: 64)
            .selectableSurface(on, shape: RoundedRectangle(cornerRadius: Radius.tile, style: .continuous))
        }
        .buttonStyle(.pressable)
        .accessibilityAddTraits(on ? .isSelected : [])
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

    /// `SetupDraft.experience`: the level's raw value, or "unsure".
    init?(draft: String?) {
        if draft == "unsure" { self = .unsure; return }
        guard let level = draft.flatMap(TrainingExperience.init(rawValue:)) else { return nil }
        self = .level(level)
    }

    var draft: String {
        switch self {
        case .level(let level): level.rawValue
        case .unsure: "unsure"
        }
    }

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
                .accessibilityIdentifier("experience.\(level.rawValue)")
            }
            // A small way out, not a fourth level: the plan then starts as if it was all new.
            Button { selection = .unsure } label: {
                HStack(spacing: Space.xs) {
                    if selection == .unsure { Image(systemName: "checkmark").accessibilityHidden(true) }
                    Text("Not sure")
                }
                .font(.body.weight(selection == .unsure ? .medium : .regular))
                .foregroundStyle(selection == .unsure ? AppTheme.ink : AppTheme.secondaryText)
                .frame(minWidth: 88, minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.pressable)
            .accessibilityAddTraits(selection == .unsure ? .isSelected : [])
        }
        .sensoryFeedback(Haptics.pick, trigger: selection)
    }
}
