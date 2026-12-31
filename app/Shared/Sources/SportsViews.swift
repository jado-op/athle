import SwiftData
import SwiftUI

/// The sport switcher on Home (and Plan and Improve): shows which sport the
/// app is set to, switches in one tap, and adds another sport. Plan, skills, drills and
/// suggestions all follow the active sport; games from every sport still
/// count, so the week never loads you up before any game.
/// When a free athlete changed sport (device-local), for the monthly allowance.
@MainActor
enum SportSwitchLedger {
    private static let key = "freeSportSwitchDates"

    static var dates: [Date] {
        (UserDefaults.standard.array(forKey: key) as? [Double] ?? []).map { Date(timeIntervalSince1970: $0) }
    }

    static var remaining: Int? { ProGate.remainingSportSwitches(isPro: ProAccess.isPro, switchDates: dates) }

    /// False when a free athlete has used this month's changes.
    static var canSwitch: Bool { (remaining ?? 1) > 0 }

    static func record() {
        guard !ProAccess.isPro else { return }
        let recent = dates.filter { $0 > .now.addingTimeInterval(-40 * 86_400) }.map(\.timeIntervalSince1970)
        UserDefaults.standard.set(recent + [Date.now.timeIntervalSince1970], forKey: key)
    }

    /// When this month's allowance starts again: the first of next month (F269).
    static var resetDate: Date {
        let calendar = Calendar.current
        let start = calendar.date(from: calendar.dateComponents([.year, .month], from: .now)) ?? .now
        return calendar.date(byAdding: .month, value: 1, to: start) ?? .now
    }

    /// Why a change isn't possible now, with the date it is again (F269). Own words, not the several-sports text.
    static var limitText: String {
        tr("\(ProLimits.freeSportSwitchesPerMonth) sport changes used. You can change again on \(resetDate.formatted(.dateTime.day().month(.wide))). With Pro, any time.")
    }

    /// "2 of 3 sport changes left this month" (free only).
    static var summary: String? {
        remaining.map { tr("\($0) of \(ProLimits.freeSportSwitchesPerMonth) sport changes left this month") }
    }
}

struct SportSwitcher: View {
    let athlete: Athlete
    let onChanged: () -> Void

    @Environment(\.modelContext) private var modelContext
    @State private var showingAdd = false
    @State private var showingManage = false
    @State private var showingPaywall = false
    @State private var showingChange = false
    @State private var showingLimit = false

    private var canAdd: Bool { ProGate.canAddSport(isPro: ProAccess.isPro, currentSportCount: athlete.sports.count) }

    private var activeName: String {
        athlete.activeSport.map { allSportsBySlug[$0.sportSlug]?.name ?? displayName(forSlug: $0.sportSlug) } ?? "Pick a sport"
    }

    var body: some View {
        Group {
            #if os(iOS)
            Menu {
                Section("Switch sport") {
                    ForEach(athlete.sortedSports) { sport in
                        Button {
                            switchTo(sport)
                        } label: {
                            if sport.id == athlete.activeSport?.id {
                                Label(name(sport), systemImage: "checkmark")
                            } else {
                                Label(name(sport), systemImage: SportIcon.name(for: sport.sportSlug))
                            }
                        }
                    }
                }
                Button {
                    if SportSwitchLedger.canSwitch { showingChange = true } else { showingLimit = true }
                } label: {
                    Label("Change sport", systemImage: "arrow.left.arrow.right")
                    Text(SportSwitchLedger.summary ?? tr("Replace \(activeName) with another sport"))
                }
                Button {
                    if canAdd { showingAdd = true } else { showingPaywall = true }
                } label: {
                    Label("Add a sport", systemImage: "plus")
                }
                Button { showingManage = true } label: { Label("Manage sports", systemImage: "slider.horizontal.3") }
            } label: {
                label
            }
            #else
            Button { showingManage = true } label: { label }
                .buttonStyle(.pressable)
            #endif
        }
        .accessibilityLabel(tr("Sport: \(activeName). Double tap to switch or add a sport."))
        .sheet(isPresented: $showingAdd) {
            AddSportSheet(athlete: athlete, onSaved: onChanged)
        }
        .sheet(isPresented: $showingChange) {
            AddSportSheet(athlete: athlete, replacing: true, onSaved: onChanged)
        }
        .sheet(isPresented: $showingManage) {
            SportsManagerSheet(athlete: athlete, onChanged: onChanged)
        }
        .proFeature(isPresented: $showingPaywall, athlete: athlete, feature: .multipleSports)
        .alert("No sport changes left", isPresented: $showingLimit) {
            Button("See what Pro adds") { showingPaywall = true }
            Button("Not now", role: .cancel) {}
        } message: {
            Text(SportSwitchLedger.limitText)
        }
    }

    private var label: some View {
        HStack(spacing: Space.xs) {
            Image(systemName: athlete.activeSport.map { SportIcon.name(for: $0.sportSlug) } ?? "sportscourt.fill")
                .font(.footnote)
                .accessibilityHidden(true)
            Text(activeName)
                .font(.subheadline.weight(.medium))
                .lineLimit(1)
            Image(systemName: "chevron.up.chevron.down")
                .font(.caption2.weight(.medium))
                .foregroundStyle(AppTheme.secondaryText)
                .accessibilityHidden(true)
        }
        .foregroundStyle(AppTheme.ink)
        .padding(.horizontal, Space.s)
        .padding(.vertical, Space.xs)
        // V9: pressable = frosted glass with a bright edge.
        .glassCapsule()
    }

    private func name(_ sport: AthleteSport) -> String {
        allSportsBySlug[sport.sportSlug]?.name ?? displayName(forSlug: sport.sportSlug)
    }

    private func switchTo(_ sport: AthleteSport) {
        guard sport.id != athlete.activeSport?.id else { return }
        guard SportSwitchLedger.canSwitch else { showingLimit = true; return }
        SportSwitchLedger.record()
        athlete.switchSport(to: sport)
        try? modelContext.save()
        onChanged()
    }
}

/// Me → Sport: one page for the active sport (F233). Position, season, change sport, add a sport; other sports below.
/// There is no pencil any more: changing a sport always goes through "Change sport", which asks for the season dates and
/// counts against the month's allowance.
struct SportsManagerSheet: View {
    let athlete: Athlete
    let onChanged: () -> Void

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    /// Inactive cards sit on a quiet plate that follows the app's scheme; the active one is always the dark green card (B179).
    @Environment(\.colorScheme) private var scheme
    @State private var showingAdd = false
    @State private var editing: Editing?
    @State private var pendingRemoval: AthleteSport?
    @State private var showingPaywall = false
    @State private var showingChange = false
    @State private var showingLimit = false
    /// What was tapped before Pro was explained: it opens by itself after buying (F265).
    private enum Wants { case nothing, change, add }
    @State private var wants = Wants.nothing
    /// The allowance text appears only after "Change sport" was tapped.
    @State private var showsAllowance = false

    private var canAdd: Bool { ProGate.canAddSport(isPro: ProAccess.isPro, currentSportCount: athlete.sports.count) }

    private var active: AthleteSport? { athlete.activeSport }

    private func name(_ sport: AthleteSport) -> String {
        allSportsBySlug[sport.sportSlug]?.name ?? displayName(forSlug: sport.sportSlug)
    }

    /// "In season until Feb 7".
    private func phaseLine(_ sport: AthleteSport) -> String {
        let phase = PhaseCalculator.phase(today: .now, seasonStart: sport.seasonStart, seasonEnd: sport.seasonEnd)
        let day: (Date) -> String = { $0.formatted(.dateTime.month(.abbreviated).day()) }
        switch phase {
        case .inSeason: return tr("In season until \(day(sport.seasonEnd))")
        case .preSeason: return tr("Season starts \(day(sport.seasonStart))")
        case .postSeason: return "Season is over"
        // After a season the dates are still the old ones: only a start that is ahead is "next".
        case .offSeason: return sport.seasonStart > .now ? tr("Off-season, next season starts \(day(sport.seasonStart))") : "Off-season"
        }
    }

    private func positionName(_ sport: AthleteSport) -> String? {
        sport.positionSlug.flatMap { slug in allSportsBySlug[sport.sportSlug]?.positions.first { $0.slug == slug }?.name }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.xl) {
                    if let active {
                        ScreenTitle(name(active), subtitle: phaseLine(active))
                        VStack(spacing: 0) {
                            if allSportsBySlug[active.sportSlug]?.hasRoleChoice == true {
                                row(SportLanguage.of(active.sportSlug).positionLabel, positionName(active) ?? "No specific position") {
                                    editing = Editing(sport: active, part: .position)
                                }
                                Divider().overlay(AppTheme.hairline)
                            }
                            seasonRow(active)
                            Divider().overlay(AppTheme.hairline)
                            row("Change sport", nil) {
                                if SportSwitchLedger.canSwitch {
                                    showsAllowance = true
                                    showingChange = true
                                } else {
                                    showsAllowance = true
                                    wants = .change
                                    showingLimit = true
                                }
                            }
                            Divider().overlay(AppTheme.hairline)
                            // "Pro" stands there before the tap (K16).
                            row("Add a sport", canAdd ? nil : "Pro") {
                                wants = .add
                                if canAdd { showingAdd = true } else { showingPaywall = true }
                            }
                        }
                        .cardStyle(padding: Layout.tile)
                        if showsAllowance, let summary = SportSwitchLedger.summary {
                            Text(summary)
                                .font(.caption)
                                .foregroundStyle(AppTheme.secondaryText)
                                .padding(.top, -Space.m)
                        }
                    } else {
                        ScreenTitle("Your sport")
                    }
                    let others = athlete.sortedSports.filter { $0.id != active?.id }
                    if !others.isEmpty {
                        VStack(alignment: .leading, spacing: Space.s) {
                            Text("Your other sports")
                                .scaledFont(size: 20, weight: .medium, relativeTo: .title3)
                                .foregroundStyle(AppTheme.ink)
                            ForEach(others) { sport in
                                sportCard(sport)
                            }
                        }
                    }
                }
                .padding(.horizontal, Layout.page)
                .padding(.top, Space.xs)
                .padding(.bottom, Space.xl)
            }
            .scrollIndicators(.hidden)
            .appScreen()
            .sheetBar(onClose: { dismiss() })
            .sheet(isPresented: $showingAdd) {
                AddSportSheet(athlete: athlete, onSaved: onChanged)
            }
            .sheet(isPresented: $showingChange) {
                AddSportSheet(athlete: athlete, replacing: true, onSaved: onChanged)
            }
            .proFeature(isPresented: $showingPaywall, athlete: athlete, feature: .multipleSports,
                        onUnlocked: {
                            switch wants {
                            case .change: showingChange = true
                            case .add: showingAdd = true
                            case .nothing: break
                            }
                        })
            .alert("No sport changes left", isPresented: $showingLimit) {
                Button("See what Pro adds") { showingPaywall = true }
                Button("Not now", role: .cancel) {}
            } message: {
                Text(SportSwitchLedger.limitText)
            }
            .sheet(item: $editing) { edit in
                SportSettingsSheet(sport: edit.sport, part: edit.part, onSaved: onChanged)
            }
            .confirmationDialog(
                "Remove this sport?", isPresented: Binding(
                    get: { pendingRemoval != nil }, set: { if !$0 { pendingRemoval = nil } }
                ), titleVisibility: .visible
            ) {
                Button("Remove", role: .destructive) { remove() }
                Button("Cancel", role: .cancel) { pendingRemoval = nil }
            } message: {
                Text("Your logged workouts stay. Games for this sport are removed.")
            }
        }
    }

    private func row(_ title: String, _ value: String?, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: Space.s) {
                Text(title).font(.body.weight(.medium)).foregroundStyle(AppTheme.ink)
                Spacer(minLength: Space.xs)
                if let value {
                    Text(value).font(.subheadline).foregroundStyle(AppTheme.secondaryText).multilineTextAlignment(.trailing)
                }
                Image(systemName: "chevron.right").font(.footnote.weight(.medium)).foregroundStyle(AppTheme.secondaryText)
            }
            .frame(minHeight: 52)
            .contentShape(Rectangle())
        }
        .buttonStyle(.pressable)
    }

    /// The sport and which of its settings, together: apart, the page could open with the settings tapped last time.
    private struct Editing: Identifiable {
        let sport: AthleteSport
        let part: SportSettingsSheet.Part
        var id: PersistentIdentifier { sport.persistentModelID }
    }

    /// Season: a small bar with today marked, the two dates under it. Opens the season dates.
    private func seasonRow(_ sport: AthleteSport) -> some View {
        let day: (Date) -> String = { $0.formatted(.dateTime.month(.abbreviated).day()) }
        let span = max(1, sport.seasonEnd.timeIntervalSince(sport.seasonStart))
        let today = min(1, max(0, Date.now.timeIntervalSince(sport.seasonStart) / span))
        return Button {
            editing = Editing(sport: sport, part: .season)
        } label: {
            VStack(alignment: .leading, spacing: Space.xs) {
                HStack {
                    Text("Season").font(.body.weight(.medium)).foregroundStyle(AppTheme.ink)
                    Spacer(minLength: Space.xs)
                    Image(systemName: "chevron.right").font(.footnote.weight(.medium)).foregroundStyle(AppTheme.secondaryText)
                }
                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        Capsule().fill(AppTheme.fill).frame(height: 6)
                        Circle().fill(AppTheme.ink).frame(width: 12, height: 12)
                            .offset(x: max(0, min(proxy.size.width - 12, proxy.size.width * today - 6)))
                    }
                    .frame(maxHeight: .infinity)
                }
                .frame(height: 14)
                .accessibilityHidden(true)
                HStack {
                    Text(day(sport.seasonStart)).font(.caption).foregroundStyle(AppTheme.secondaryText)
                    Spacer()
                    Text(day(sport.seasonEnd)).font(.caption).foregroundStyle(AppTheme.secondaryText)
                }
            }
            .padding(.vertical, Space.xs)
            .frame(minHeight: 52)
            .contentShape(Rectangle())
        }
        .buttonStyle(.pressable)
    }

    /// One of the other sports: switch to it, or remove it.
    private func sportCard(_ sport: AthleteSport) -> some View {
        let position = positionName(sport)
        return VStack(alignment: .leading, spacing: Space.m) {
            HStack(spacing: Space.m) {
                Image(systemName: SportIcon.name(for: sport.sportSlug))
                    .font(.system(size: 20, weight: .light))
                    .foregroundStyle(AppTheme.ink)
                    .frame(width: 44, height: 44)
                    .background(AppTheme.glass, in: Circle())
                    .overlay { Circle().strokeBorder(AppTheme.glassEdge, lineWidth: 1) }
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: Space.xxs) {
                    Text(name(sport))
                        .scaledFont(size: 17, weight: .medium, relativeTo: .headline)
                        .foregroundStyle(AppTheme.ink)
                    Text(position ?? "No specific position")
                        .font(.caption)
                        .foregroundStyle(AppTheme.secondaryText)
                    Text(tr("Season \(sport.seasonStart.formatted(.dateTime.month(.abbreviated).day())) – \(sport.seasonEnd.formatted(.dateTime.month(.abbreviated).day()))"))
                        .font(.caption)
                        .foregroundStyle(AppTheme.secondaryText)
                }
                Spacer(minLength: 0)
            }
            ButtonRow(spacing: Space.s) {
                Button("Switch to it") {
                    guard SportSwitchLedger.canSwitch else { wants = .nothing; showingLimit = true; return }
                    SportSwitchLedger.record()
                    athlete.switchSport(to: sport)
                    try? modelContext.save()
                    onChanged()
                }
                .buttonStyle(.secondary)
                if athlete.sports.count > 1 {
                    Button {
                        pendingRemoval = sport
                    } label: {
                        Image(systemName: "trash")
                            .font(.system(size: 16, weight: .regular))
                            .foregroundStyle(AppTheme.danger)
                            // As tall as the buttons beside it (the button styles' 54).
                            .frame(width: 54, height: 54)
                            .background(AppTheme.glass, in: Circle())
                            .overlay { Circle().strokeBorder(AppTheme.glassEdge, lineWidth: 1) }
                    }
                    .buttonStyle(.pressable)
                    .accessibilityLabel("Remove sport")
                }
            }
        }
        .padding(Layout.card)
        // These cards are never the dark active one: they follow the app's own scheme (B179).
        .environment(\.colorScheme, scheme)
        .background(AuraBackground(.calm, focus: UnitPoint(x: 0.15, y: 0.3), radius: 180))
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous)
                .strokeBorder(AppTheme.glassEdge, lineWidth: 1)
        }
    }

    private func remove() {
        guard let sport = pendingRemoval else { return }
        let wasActive = sport.id == athlete.activeSport?.id
        for game in Array(athlete.competitions) where game.sportSlug == sport.sportSlug {
            CalendarSync.removeForAthlete(game, context: modelContext)
        }
        modelContext.delete(sport)
        pendingRemoval = nil
        if wasActive, let next = athlete.sports.first(where: { $0.id != sport.id }) {
            athlete.switchSport(to: next)
        }
        try? modelContext.save()
        onChanged()
    }
}

/// Add another sport: pick it, the position, the season — and it becomes
/// the active sport straight away.
struct AddSportSheet: View {
    let athlete: Athlete
    /// Free: the new sport replaces the current one (one of the month's changes).
    var replacing = false
    let onSaved: () -> Void

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var step = 0
    @State private var sportSlug: String?
    @State private var positionSlug: String?
    @State private var formatSlug: String?
    @State private var seasonStart = Date.now
    @State private var seasonEnd = Date.now

    private var sport: SportInfo? { sportSlug.flatMap { allSportsBySlug[$0] } }
    private var alreadyPlays: Bool { athlete.sports.contains { $0.sportSlug == sportSlug } }

    var body: some View {
        switch step {
        case 0:
            StepScaffold(
                progress: 0.33, title: replacing ? "Change sport" : "Add a sport",
                subtitle: alreadyPlays ? "You already have this sport." : (replacing ? (SportSwitchLedger.summary.map { tr("Your plan switches to the new sport. \($0).") } ?? "Your plan switches to the new sport.") : "Which other sport do you play?"),
                buttonTitle: "Next", buttonEnabled: sport != nil && !alreadyPlays, onClose: { dismiss() }, onContinue: {
                    guard let sport else { return }
                    let defaults = SeasonDefaults.dates(for: sport)
                    seasonStart = defaults.start
                    seasonEnd = defaults.end
                    positionSlug = nil
                    formatSlug = nil
                    step = sport.hasRoleChoice ? 1 : 2
                }
            ) {
                SportChooser(selection: $sportSlug)
            }
        case 1:
            if let sport {
                StepScaffold(progress: 0.66, title: sport.positions.isEmpty ? "How you play" : SportLanguage.of(sport.slug).positionLabel, subtitle: sport.name, buttonTitle: "Next",
                             onBack: { step = 0 }, onContinue: { step = 2 }) {
                    PositionChooser(sport: sport, selection: $positionSlug, format: $formatSlug)
                }
            }
        default:
            StepScaffold(progress: 1, title: "Season dates", subtitle: tr("When does your \(sport?.name.inSentence ?? "") season run? Your plan's phases hang off these."),
                         buttonTitle: replacing ? "Change sport" : "Add sport", onBack: { step = sport?.hasRoleChoice == true ? 1 : 0 }, onContinue: save) {
                SeasonEditor(start: $seasonStart, end: $seasonEnd)
            }
        }
    }

    private func save() {
        guard let sport, !alreadyPlays else { return }
        // Read before the new sport exists: it is inserted as the primary one (B171).
        let replaced = athlete.activeSport
        let added = AthleteSport(
            sportSlug: sport.slug, positionSlug: positionSlug, formatSlug: formatSlug,
            seasonStart: seasonStart, seasonEnd: max(seasonStart, seasonEnd), isPrimary: true, athlete: athlete
        )
        modelContext.insert(added)
        if replacing {
            SportSwitchLedger.record()
            // Only the sport that is replaced goes; a Pro athlete's other sports stay.
            if let replaced, replaced.id != added.id { modelContext.delete(replaced) }
        }
        athlete.switchSport(to: added)
        try? modelContext.save()
        let slug = sport.slug
        Task { await SportPackInstaller.install(slug: slug, context: modelContext) }
        onSaved()
        dismiss()
    }
}

/// One sport's own settings: position and season.
struct SportSettingsSheet: View {
    enum Part { case position, season, both }

    let sport: AthleteSport
    var part: Part = .both
    let onSaved: () -> Void

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var positionSlug: String?
    @State private var formatSlug: String?
    @State private var start = Date.now
    @State private var end = Date.now

    private var info: SportInfo? { allSportsBySlug[sport.sportSlug] }

    var body: some View {
        StepScaffold(title: info?.name ?? displayName(forSlug: sport.sportSlug), subtitle: part == .both ? tr("\(info.map { SportLanguage.of($0.slug).positionLabel } ?? "Position") and season for this sport.") : nil,
                     onClose: { dismiss() }, onConfirm: save) {
            if let info, info.hasRoleChoice, part != .season {
                VStack(alignment: .leading, spacing: Space.s) {
                    if info.formatList.isEmpty {
                        Text(SportLanguage.of(info.slug).positionLabel)
                            .scaledFont(size: 17, weight: .medium, relativeTo: .headline)
                            .foregroundStyle(AppTheme.ink)
                    }
                    PositionChooser(sport: info, selection: $positionSlug, format: $formatSlug)
                }
            }
            if part != .position {
                VStack(alignment: .leading, spacing: Space.s) {
                    Text("Season")
                        .scaledFont(size: 17, weight: .medium, relativeTo: .headline)
                        .foregroundStyle(AppTheme.ink)
                    SeasonEditor(start: $start, end: $end)
                }
            }
        }
        .onAppear {
            positionSlug = sport.positionSlug
            formatSlug = sport.formatSlug
            start = sport.seasonStart
            end = sport.seasonEnd
        }
    }

    private func save() {
        sport.positionSlug = positionSlug
        sport.formatSlug = formatSlug
        sport.seasonStart = start
        sport.seasonEnd = max(start, end)
        try? modelContext.save()
        onSaved()
        dismiss()
    }
}
