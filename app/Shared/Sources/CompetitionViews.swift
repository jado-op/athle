import SwiftData
import SwiftUI

/// Where the hub opens: the overview, straight on the add-a-game form
/// (Home's "+"), or on game prep (Home's game-day "Get your head ready").
enum CompetitionHubFocus {
    case overview, addGame, gamePrep
}

/// The competition hub — the one place for games: the next one (countdown and
/// the athlete's own read of their chance), adding one, what's coming up, game
/// prep (breathing, visualization), what to work on until then, the last
/// result, the record.
struct CompetitionHubView: View {
    let athlete: Athlete
    var onChanged: () -> Void = {}
    var opening: CompetitionHubFocus = .overview

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @State private var results = CompetitionStore.results()
    /// F211: "Get ready" is its own page; the list switches between what is coming and what is done.
    @State private var gettingReady = false
    @State private var showResults = false
    @State private var showWhy = false
    @State private var moreTips = false
    /// F215: any past game opens its result (Edit game is on that page).
    @State private var resultGame: Competition?
    @State private var reading: Briefing?
    @State private var adding = false
    /// The game being changed or deleted.
    @State private var editingGame: Competition?
    @State private var leaned = false
    /// F212: after adding: what really moved in the plan (empty: nothing did). nil = no note.
    @State private var addedNote: [String]?
    /// Bumped after a game is added, so the lists redraw.
    @State private var revision = 0

    /// Closes the edit sheet, then deletes the game (a view must never draw a
    /// deleted model) with its result and outlook; the plan rearranges.
    private func delete(_ game: Competition) {
        let context = modelContext
        CompetitionStore.forget(game.id)
        editingGame = nil
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 450_000_000)
            CalendarSync.removeForAthlete(game, context: context)
            try? context.save()
            revision += 1
            results = CompetitionStore.results()
            onChanged()
        }
    }

    private var family: SportFamily { AcademyContent.family(forSport: athlete.activeSport?.sportSlug) }
    /// Over once it has started and had two hours (midnight = time unknown:
    /// the athlete's usual start time).
    private func isOver(_ game: Competition) -> Bool {
        let calendar = Calendar.current
        let start = GameTime.start(game.date, usualMinutes: UserDefaults.standard.object(forKey: GameTime.usualStartKey) as? Int ?? GameTime.defaultUsualMinutes)
        return calendar.startOfDay(for: game.date) < calendar.startOfDay(for: .now) || start.addingTimeInterval(2 * 3600) < .now
    }
    private var upcoming: [Competition] { _ = revision; return AthleteStats.upcomingCompetitions(athlete).filter { !isOver($0) } }
    private var next: Competition? { upcoming.first }
    private var past: [Competition] {
        _ = revision
        return athlete.competitions.filter(isOver).sorted { $0.date > $1.date }
    }
    private var last: Competition? { past.first }
    private var daysToNext: Int? { next.map { AthleteStats.daysUntil($0.date) } }

    /// The twin's insights, read once (not on every redraw of the slider).
    @State private var twinInsights: [TwinInsightKind]?

    private var focus: [CompetitionFocus] {
        let lastResult = past.lazy.compactMap { results[$0.id] }.first
        return CompetitionCoach.focus(last: lastResult, insights: twinInsights ?? [], daysToNext: daysToNext, team: family.team)
    }

    /// What the athlete's best-rated games have in common, once the twin
    /// knows (≥ 10 rated, held twice; "goes with", never "because").
    @State private var bestGames: KnowledgeLine?

    private func loadTwinInsights() {
        let state = AcademyStore.load()
        let input = TwinInputBuilder.input(athlete: athlete, state: state)
        twinInsights = TwinAnalysis.report(input).insights.map(\.kind)
        bestGames = TwinKnowledgeStore.visible(TwinKnowledgeStore.current(athlete, state: state), state: state)
            .first { $0.id.hasPrefix("games.best.") }
    }

    /// F211: the last game (up to 7 days ago) that still has no result: the card on top asks for it.
    private var askedGame: Competition? {
        let id = GameLine.askResult(pastGames: past.map { (id: $0.id, date: $0.date) }, results: Set(results.keys))
        return past.first { $0.id == id }
    }

    /// Saves Won / Draw / Lost at once; nothing else is made up (rating 0 = not said). Details open from the list.
    private func quickResult(_ game: Competition, _ outcome: CompetitionResult.Outcome) {
        CompetitionStore.save(CompetitionResult(id: game.id, outcome: outcome, rating: 0))
        results = CompetitionStore.results()
        onChanged()
    }

    var body: some View {
        NavigationStack {
            // Not a `Group`: its onAppear would run again each time the form and the overview swap.
            ZStack {
                if adding {
                    AddGameForm(athlete: athlete, family: family) { day in
                        let before = PlanStore.shared.record
                        adding = false
                        revision += 1
                        // Rebuilds the plan at once, so the note says what really moved.
                        onChanged()
                        addedNote = GameLine.moved(from: before, to: PlanStore.shared.record, except: day)
                    }
                } else {
                    overview
                }
            }
            .background(AppBackground(.hero).ignoresSafeArea())
            .navigationTitle(adding ? tr("Add \(family.event)") : (family.tokens["Events"] ?? "Competitions"))
            .navigationBarTitleDisplayModeInline()
            .toolbar {
                // V9 popup rule: one round button top left — ✕ closes; while adding a game from inside the hub,
                // ‹ goes back to the overview (no "Cancel" text next to the ✕).
                ToolbarItem(placement: .cancellationAction) {
                    let backToOverview = adding && opening != .addGame
                    Button {
                        if backToOverview { adding = false } else { dismiss() }
                    } label: {
                        ToolbarGlyph(systemImage: backToOverview ? "chevron.left" : "xmark")
                    }
                    .buttonStyle(.pressable)
                    .accessibilityLabel(backToOverview ? BackWord.button : "Close")
                }
                // F211: "+ Add" top right.
                ToolbarItem(placement: .confirmationAction) {
                    if !adding {
                        Button { addedNote = nil; adding = true } label: { ToolbarGlyph(systemImage: "plus") }
                            .buttonStyle(.pressable)
                            .accessibilityLabel(tr("Add \(family.event)"))
                    }
                }
            }
            .onAppear {
                if opening == .addGame { adding = true }
                if opening == .gamePrep, next != nil { gettingReady = true }
                loadTwinInsights()
            }
            .fullScreenCover(item: $reading) { briefing in
                BriefingReaderView(briefing: briefing, insight: nil, alreadyRead: AcademyStore.load().read[briefing.id] != nil,
                                   familyID: AcademyContent.familyID(forSport: athlete.activeSport?.sportSlug))
            }
            .sheet(item: $editingGame) { game in
                NavigationStack {
                    AddGameForm(athlete: athlete, family: family, editing: game, onDelete: delete) { _ in
                        editingGame = nil
                        revision += 1
                        results = CompetitionStore.results()
                        onChanged()
                    }
                    .background(AppBackground(.hero).ignoresSafeArea())
                    .navigationTitle(tr("Edit \(family.event)"))
                    .navigationBarTitleDisplayModeInline()
                    .sheetBar(tr("Edit \(family.event)"), onClose: { editingGame = nil })
                }
            }
            .sheet(item: $resultGame, onDismiss: { results = CompetitionStore.results() }) { game in
                CompetitionResultForm(competition: game, existing: results[game.id], family: family, athlete: athlete, onEditGame: {
                    resultGame = nil
                    Task { @MainActor in
                        try? await Task.sleep(nanoseconds: 450_000_000)
                        editingGame = game
                    }
                })
            }
            .sheet(isPresented: $gettingReady) {
                GetReadyView(athlete: athlete, family: family, game: next, bestGames: bestGames)
            }
        }
    }

    /// F211: only what is due, in order: the result, the next game, one tip, one list.
    private var overview: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Layout.section) {
                // What the rating just taught the twin; tap closes the hub and opens it.
                TwinPulseLine(sources: [.gameRating]) { dismiss() }
                if let addedNote { addedCard(addedNote) }
                if let game = askedGame, daysToNext != 0 { resultAsk(game) }
                nextSection
                if let days = daysToNext, !focus.isEmpty { tipSection(days: days) }
                listSection
            }
            .padding(.horizontal, Layout.page)
            .padding(.top, Space.s)
            .padding(.bottom, Space.xl)
        }
        .scrollIndicators(.hidden)
    }

    /// F212: "Added." and at most two days the plan really changed.
    private func addedCard(_ moved: [String]) -> some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Text("Added.")
                .font(.body.weight(.medium))
                .foregroundStyle(AppTheme.ink)
            if moved.isEmpty {
                Text("Your plan already fits.").font(.subheadline).foregroundStyle(AppTheme.secondaryText)
            }
            ForEach(moved, id: \.self) { line in
                Text(verbatim: line)
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
            ButtonRow {
                Button { addedNote = nil } label: { Text("Done") }.buttonStyle(.secondary)
                Button { addedNote = nil; adding = true } label: { Text("Add another") }.buttonStyle(.secondary)
            }
        }
        .padding(Layout.card)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassSurface()
    }

    /// Home, away, or nil when the athlete never said.
    private func side(_ game: Competition) -> Bool? {
        ScheduleStore.venueUnsaid.contains(game.id) ? nil : game.isHome
    }

    // MARK: Result ask

    /// The outcomes one tap can save: the sport's own (a racket match has no draw). None for a race, a judged sport or a
    /// tournament: their result is a place or a time, so the form asks it.
    private func quickOutcomes(_ game: Competition) -> [CompetitionResult.Outcome] {
        guard game.kind != .tournament else { return [] }
        return ResultEntry.shape(SportLanguage.of(game.sportSlug).result).outcomes
    }

    /// F211 (a): the last game has no result yet: ask in one tap.
    private func resultAsk(_ game: Competition) -> some View {
        let weekday = game.date.formatted(.dateTime.weekday(.wide))
        let outcomes = quickOutcomes(game)
        return VStack(alignment: .leading, spacing: Space.s) {
            Text(verbatim: tr("How did \(weekday)'s \(family.event) go?"))
                .font(.title3.weight(.regular))
                .foregroundStyle(AppTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
            if outcomes.isEmpty {
                Button { resultGame = game } label: { Text("Add result") }
                    .buttonStyle(.secondary)
            } else {
                ButtonRow {
                    ForEach(outcomes, id: \.self) { outcome in
                        Button { quickResult(game, outcome) } label: { Text(outcome.title) }
                            .buttonStyle(.secondary)
                    }
                }
                Button { resultGame = game } label: { Text("Add more").frame(minHeight: 44) }
                    .buttonStyle(.quiet)
            }
        }
        .padding(Layout.card)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassSurface()
    }

    // MARK: Next

    /// "Friday · in 3 days · 4:00 PM" (the time only when it is known: midnight = unknown).
    private func whenLine(_ game: Competition, days: Int) -> String {
        let calendar = Calendar.current
        let known = calendar.component(.hour, from: game.date) * 60 + calendar.component(.minute, from: game.date) > 0
        let time = known ? game.date.formatted(.dateTime.hour().minute()) : nil
        return GameLine.whenLine(weekday: game.date.formatted(.dateTime.weekday(.wide)), days: days, time: time)
    }

    private var nextSection: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            if let next, let days = daysToNext {
                AuraCard(.game, focus: UnitPoint(x: 0.22, y: 0.42), radius: 210) {
                    VStack(alignment: .leading, spacing: Space.xs) {
                        HStack(alignment: .top) {
                            Text(verbatim: whenLine(next, days: days))
                                .font(.title3)
                                .foregroundStyle(AppTheme.ink)
                                .fixedSize(horizontal: false, vertical: true)
                            Spacer(minLength: Space.s)
                            Button { editingGame = next } label: {
                                Image(systemName: "pencil")
                                    .font(.body.weight(.medium))
                                    .foregroundStyle(AppTheme.ink)
                                    .frame(width: 44, height: 44)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.pressable)
                            .accessibilityLabel(tr("Edit \(family.event)"))
                        }
                        Text(verbatim: GameLine.title(word: kindWord(next.kind), isHome: side(next), notes: next.notes))
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                        // One true line from the plan every screen reads, naming its day.
                        if let line = GameLine.dayBefore(next.date, in: PlanStore.shared.record) {
                            Text(verbatim: line).font(.subheadline).foregroundStyle(AppTheme.ink)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                if days == 0 {
                    Button { gettingReady = true } label: { HeroCTALabel("Get ready") }.buttonStyle(.primary)
                } else {
                    Button { gettingReady = true } label: { Text("Get ready") }.buttonStyle(.secondary)
                }
            } else {
                // V9: a calm empty state, the one action under it (the first game asks for nothing else).
                EmptyNote(systemImage: "calendar", title: tr("Nothing planned yet. Add one and the plan works around it."))
                Button { adding = true } label: { HeroCTALabel(tr("Add your next \(family.event)")) }
                    .buttonStyle(.primary)
            }
        }
    }

    private func kindWord(_ kind: CompetitionKind) -> String {
        switch kind {
        case .tournament: "Tournament"
        case .meet: family.event == "game" ? "Meet" : (family.tokens["Event"] ?? "Meet")
        case .game: family.tokens["Event"] ?? "Game"
        }
    }

    // MARK: One tip

    /// F211 (c): "Until Friday", one tip with "Show me how", the rest behind "N more tips".
    private func tipSection(days: Int) -> some View {
        let first = focus[0]
        let rest = Array(focus.dropFirst())
        let style: Date.FormatStyle = days < 7 ? Date.FormatStyle.dateTime.weekday(.wide) : Date.FormatStyle.dateTime.day().month(.wide)
        let until = next.map { $0.date.formatted(style) }
        return VStack(alignment: .leading, spacing: Space.s) {
            if days > 0, let until {
                Text(verbatim: tr("Until \(until)"))
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(AppTheme.secondaryText)
            }
            Text(verbatim: family.fill(AppLanguage.t(first.title)))
                .font(.body.weight(.medium))
                .foregroundStyle(AppTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
            if showWhy {
                tipDetail(first)
            }
            HStack(spacing: Space.m) {
                Button { withAnimation(.easeOut(duration: 0.2)) { showWhy.toggle() } } label: { Text(showWhy ? "Show less" : "Show me how").frame(minHeight: 44) }
                    .buttonStyle(.quiet)
                if !rest.isEmpty {
                    Button { withAnimation(.easeOut(duration: 0.2)) { moreTips.toggle() } } label: {
                        Text(moreTips ? tr("Fewer tips") : (rest.count == 1 ? tr("1 more tip") : tr("\(rest.count) more tips")))
                            .frame(minHeight: 44)
                    }
                    .buttonStyle(.quiet)
                }
            }
            if moreTips {
                ForEach(Array(rest.enumerated()), id: \.element.id) { _, point in
                    VStack(alignment: .leading, spacing: Space.xxs) {
                        Text(verbatim: family.fill(AppLanguage.t(point.title)))
                            .font(.body.weight(.medium))
                            .foregroundStyle(AppTheme.ink)
                            .fixedSize(horizontal: false, vertical: true)
                        tipDetail(point)
                    }
                }
                let goals = focus.compactMap { $0.goal.flatMap(Struggle.init(rawValue:)) }
                if !goals.isEmpty {
                    Button {
                        var merged = goals
                        for goal in Struggles.selected where !merged.contains(goal) { merged.append(goal) }
                        Struggles.selected = Array(merged.prefix(Struggles.maximum))
                        leaned = true
                        onChanged()
                    } label: {
                        Text(leaned ? "Your training leans this way now" : "Train for this")
                    }
                    .buttonStyle(.secondary)
                    .disabled(leaned)
                }
            }
        }
    }

    private func tipDetail(_ point: CompetitionFocus) -> some View {
        VStack(alignment: .leading, spacing: Space.xxs) {
            Text(verbatim: family.fill(AppLanguage.t(point.detail)))
                .font(.subheadline)
                .foregroundStyle(AppTheme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
            if let id = point.briefingID, let briefing = AcademyContent.briefing(id) {
                Button { reading = briefing } label: {
                    Text(tr("Read: \(briefing.title) →"))
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(AppTheme.ink)
                        .multilineTextAlignment(.leading)
                        .frame(minHeight: 44)
                }
                .buttonStyle(.pressable)
            }
        }
    }

    // MARK: Coming up | Results

    /// F211 (d): one list with a switch; every row opens its game (a past one opens its result).
    private var listSection: some View {
        let comingGames = Array(upcoming.dropFirst())
        // Every past game can still get its result.
        let doneGames = past
        let known = past.compactMap { results[$0.id] }
        let record = CompetitionCoach.record(known)
        return VStack(alignment: .leading, spacing: Space.s) {
            SegmentSwitch(options: [false, true], selection: $showResults) { results in
                results ? tr("Results \(doneGames.count)") : tr("Coming up \(comingGames.count)")
            }
            if showResults, let words = GameLine.record(wins: record.wins, draws: record.draws, losses: record.losses) {
                Text(verbatim: words).font(.subheadline).foregroundStyle(AppTheme.secondaryText)
            }
            let games = showResults ? doneGames : comingGames
            if games.isEmpty {
                Text(showResults ? tr("Your results show up here after your first \(family.event).") : tr("Nothing else planned."))
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryText)
            } else {
                LazyVStack(spacing: 0) {
                    ForEach(Array(games.enumerated()), id: \.element.id) { index, game in
                        if index > 0 { Rectangle().fill(AppTheme.hairline).frame(height: 1) }
                        Button { if showResults { resultGame = game } else { editingGame = game } } label: { HStack(spacing: Space.s) {
                            Text(verbatim: game.date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)))
                                .font(.telemetry(12))
                                .foregroundStyle(AppTheme.secondaryText)
                                .frame(width: 96, alignment: .leading)
                            Text(verbatim: GameLine.title(word: kindWord(game.kind), isHome: side(game), notes: game.notes))
                                .font(.subheadline)
                                .foregroundStyle(AppTheme.ink)
                                .lineLimit(2)
                            Spacer(minLength: Space.xs)
                            if showResults {
                                Text(verbatim: results[game.id]?.summary ?? tr("Add result"))
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(AppTheme.ink)
                            }
                            Image(systemName: "chevron.right")
                                .font(.footnote.weight(.medium))
                                .foregroundStyle(AppTheme.secondaryText)
                                .accessibilityHidden(true)
                        }
                        .padding(.vertical, Space.xs)
                        .frame(minHeight: 56)
                        .contentShape(Rectangle()) }
                        .buttonStyle(.pressable)
                    }
                }
                .padding(.horizontal, Layout.tile)
                .glassSurface()
            }
        }
    }
}

/// The one add-a-game form (§10: "Add a game → the week visibly
/// rearranges"): the day, the start time when known, the type, home or away,
/// and a note. Shown inside the Competitions hub.
struct AddGameForm: View {
    let athlete: Athlete
    let family: SportFamily
    /// A game to change instead of adding a new one (date, time, type, place, note; or delete it).
    var editing: Competition? = nil
    /// Deleting is the owner's job (it closes the sheet before the model goes).
    var onDelete: ((Competition) -> Void)? = nil
    /// The day it was saved for.
    let onSaved: (Date) -> Void

    @Environment(\.modelContext) private var modelContext
    @State private var day = Calendar.current.startOfDay(for: .now)
    /// F212: no day is preset; Save names the day once one is picked.
    @State private var dayChosen = false
    @State private var showGrid = false
    @State private var showMore = false
    @State private var knowsTime = false
    @State private var time = Calendar.current.date(bySettingHour: 15, minute: 0, second: 0, of: .now) ?? .now
    @State private var kind: CompetitionKind = .game
    /// nil = not said (saved as home, as before).
    @State private var isHome: Bool? = nil
    @State private var notes = ""
    @State private var loaded = false
    @State private var confirmingDelete = false

    /// New games start today at the earliest; an existing one can be moved anywhere.
    private var earliestDay: Date { editing == nil ? Calendar.current.startOfDay(for: .now) : .distantPast }

    /// A new game starts with no day marked. The usual calendar marks today by itself and then reports nothing when today is
    /// tapped, so a game today could not be added.
    @ViewBuilder private var dayGrid: some View {
        let picked = Binding(get: { day }, set: { day = $0; dayChosen = true })
        #if os(iOS)
        if editing == nil {
            MultiDatePicker("Day", selection: oneDay, in: earliestDay...)
        } else {
            DatePicker("Day", selection: picked, in: earliestDay..., displayedComponents: .date).calendarDatePickerStyle()
        }
        #else
        DatePicker("Day", selection: picked, in: earliestDay..., displayedComponents: .date).calendarDatePickerStyle()
        #endif
    }

    /// At most one day: a tap on another one replaces it, a second tap takes it back.
    private var oneDay: Binding<Set<DateComponents>> {
        let calendar = Calendar.current
        return Binding {
            dayChosen ? [calendar.dateComponents([.calendar, .era, .year, .month, .day], from: day)] : []
        } set: { days in
            let dates = days.compactMap { calendar.date(from: $0) }.map { calendar.startOfDay(for: $0) }
            if let new = dates.first(where: { !dayChosen || !calendar.isDate($0, inSameDayAs: day) }) {
                day = new
                dayChosen = true
            } else if dates.isEmpty {
                dayChosen = false
            }
        }
    }

    /// The next Saturday, Sunday and the Saturday after.
    private var dayOptions: [Date] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        func next(_ weekday: Int, after: Date) -> Date {
            calendar.nextDate(after: after.addingTimeInterval(-1), matching: DateComponents(weekday: weekday), matchingPolicy: .nextTime) ?? after
        }
        let saturday = next(7, after: today)
        let sunday = next(1, after: today)
        let later = next(7, after: calendar.date(byAdding: .day, value: 1, to: saturday) ?? saturday)
        return [saturday, sunday, later].sorted()
    }

    /// The sport's own word, plus Tournament only when that is a different word.
    private var kindOptions: [CompetitionKind] {
        // `.game` is the sport's usual event whatever its word: `.meet` and `.tournament` are the key events the plan
        // tapers ten days for, so a swimmer's weekly meet must not become one by itself.
        var options: [CompetitionKind] = [.game]
        if family.event != "tournament" { options.append(.tournament) }
        if let current = editing?.kind, !options.contains(current) { options.append(current) }
        return options
    }

    private func typeWord(_ kind: CompetitionKind) -> String {
        switch kind {
        case .tournament: "Tournament"
        case .meet: family.event == "game" ? "Meet" : (family.tokens["Event"] ?? "Meet")
        case .game: family.tokens["Event"] ?? "Game"
        }
    }

    /// F214: a game from the team calendar shows day, time and place as they are there; changes belong to the calendar.
    private func calendarCard(_ game: Competition) -> some View {
        VStack(alignment: .leading, spacing: Space.m) {
            VStack(alignment: .leading, spacing: Space.xs) {
                Text(verbatim: calendarWhen(game))
                    .font(.body.weight(.medium))
                    .foregroundStyle(AppTheme.ink)
                if let note = game.notes, !note.isEmpty {
                    Text(verbatim: note).font(.subheadline).foregroundStyle(AppTheme.secondaryText)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Layout.tile)
            .glassSurface()
            Text("This comes from your team calendar. Changes there show up here by themselves.")
                .font(.subheadline)
                .foregroundStyle(AppTheme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
            Button { confirmingDelete = true } label: {
                Text("Hide this game")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(AppTheme.danger)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.pressable)
            .confirmationDialog("Hide this game?", isPresented: $confirmingDelete, titleVisibility: .visible) {
                Button("Hide this game", role: .destructive, action: delete)
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("It stays hidden until you show it again under Schedule.")
            }
        }
    }

    /// Midnight = no start time in the calendar: only the day then.
    private func calendarWhen(_ game: Competition) -> String {
        let clock = Calendar.current.dateComponents([.hour, .minute], from: game.date)
        let known = (clock.hour ?? 0) * 60 + (clock.minute ?? 0) > 0
        return known ? game.date.formatted(.dateTime.weekday(.wide).day().month(.abbreviated).hour().minute())
            : game.date.formatted(.dateTime.weekday(.wide).day().month(.abbreviated))
    }

    private var saveTitle: String {
        if editing != nil { return "Save changes" }
        guard dayChosen else { return "Pick a day" }
        return tr("Add \(family.event) · \(day.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day()))")
    }

    /// The button stays at the bottom and names the day; a game from the calendar has nothing to save.
    var body: some View {
        Group {
            if let game = editing, CalendarSync.isImported(game) {
                ScrollView {
                    calendarCard(game)
                        .padding(.horizontal, Layout.page)
                        .padding(.top, Space.s)
                        .padding(.bottom, Space.xl)
                }
            } else {
                PageWithButton(button: saveTitle, enabled: dayChosen, underBar: true, action: save) { fields } link: { EmptyView() }
            }
        }
        .onAppear { load() }
    }

    private var fields: some View {
        VStack(alignment: .leading, spacing: Space.xl) {
            if editing != nil {
                Text("Change anything — your week rearranges around the new day.")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Group {
                // F212: nothing is chosen for the athlete. Day chips first, "Other day" opens the month grid.
                group("Which day?") {
                    VStack(alignment: .leading, spacing: Space.s) {
                        if editing == nil {
                            FitRow(spacing: Space.xs) {
                                ForEach(Array(dayOptions.enumerated()), id: \.offset) { _, option in
                                    chip(option.formatted(.dateTime.weekday(.abbreviated).day()),
                                         on: dayChosen && !showGrid && Calendar.current.isDate(day, inSameDayAs: option)) {
                                        day = option; dayChosen = true; showGrid = false
                                    }
                                }
                                chip(tr("Other day"), on: showGrid) { showGrid = true }
                            }
                        }
                        if showGrid || editing != nil {
                            dayGrid
                                .labelsHidden()
                                .tint(AppTheme.controlOn)
                                .padding(Layout.tile)
                                .glassSurface()
                        }
                    }
                }
                group("What time?") {
                    VStack(alignment: .leading, spacing: Space.s) {
                        Toggle("I know the start time", isOn: $knowsTime)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(AppTheme.ink)
                            .tint(AppTheme.controlOn)
                            .frame(minHeight: 44)
                        if knowsTime {
                            DatePicker("Starts at", selection: $time, displayedComponents: .hourAndMinute)
                                .font(.subheadline)
                                .foregroundStyle(AppTheme.ink)
                                .frame(minHeight: 44)
                        } else {
                            Text("Not sure yet")
                                .font(.footnote)
                                .foregroundStyle(AppTheme.secondaryText)
                        }
                    }
                    .padding(Layout.tile)
                    .glassSurface()
                }
                group("Who against? (optional)") {
                    TextField("Opponent or event (optional)", text: $notes)
                        .fieldSurface()
                }
                // Type and home or away: under More, nothing chosen for the athlete.
                FoldRow(title: "More", isOpen: $showMore) {
                    VStack(alignment: .leading, spacing: Space.m) {
                        if kindOptions.count > 1 {
                            group("Type") {
                                HStack(spacing: Space.s) {
                                    ForEach(kindOptions, id: \.self) { option in
                                        chip(typeWord(option), on: kind == option) { kind = option }
                                    }
                                }
                            }
                        }
                        group("Where") {
                            HStack(spacing: Space.s) {
                                chip("At home", on: isHome == true) { isHome = true }
                                chip("Away", on: isHome == false) { isHome = false }
                            }
                        }
                    }
                    .padding(.top, Space.s)
                }
                if editing != nil, onDelete != nil {
                    Button(role: .destructive) { confirmingDelete = true } label: {
                        Label(tr("Delete this \(family.event)"), systemImage: "trash")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(AppTheme.danger)
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.pressable)
                    .confirmationDialog(tr("Delete this \(family.event)?"), isPresented: $confirmingDelete, titleVisibility: .visible) {
                        Button("Delete", role: .destructive, action: delete)
                        Button("Cancel", role: .cancel) {}
                    } message: {
                        Text("Your plan around it goes back to normal. Its result and notes are deleted too.")
                    }
                }
            }
        }
    }

    /// Fills the form from the game being changed (once).
    private func load() {
        guard !loaded, let game = editing else { return }
        loaded = true
        let calendar = Calendar.current
        day = game.date
        dayChosen = true
        let minutes = calendar.component(.hour, from: game.date) * 60 + calendar.component(.minute, from: game.date)
        knowsTime = minutes > 0
        if knowsTime { time = game.date }
        kind = game.kind
        isHome = ScheduleStore.venueUnsaid.contains(game.id) ? nil : game.isHome
        notes = game.notes ?? ""
        showMore = false
    }

    private func delete() {
        guard let game = editing else { return }
        onDelete?(game)
    }

    /// Midnight means "time unknown" (the usual start time is used then).
    private var date: Date {
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: day)
        guard knowsTime else { return start }
        let minutes = calendar.component(.hour, from: time) * 60 + calendar.component(.minute, from: time)
        // B165: set the clock time on that day (adding minutes is an hour off on clock-change days);
        // 00:00 stays "unknown", so a game at midnight is stored at 00:01.
        if minutes == 0 { return calendar.date(byAdding: .minute, value: 1, to: start) ?? start }
        return calendar.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: start) ?? start
    }

    private func save() {
        let trimmed = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        if let game = editing {
            CalendarSync.keepAthleteVersion(of: game)
            let calendar = Calendar.current
            if !calendar.isDate(game.date, inSameDayAs: date) {
                // Moved to another day: both days' answers follow.
                let others = athlete.competitions.filter { $0.id != game.id && calendar.isDate($0.date, inSameDayAs: game.date) }
                if others.isEmpty { DayChoiceStore.gameRemoved(on: game.date) }
                DayChoiceStore.gameAdded(on: date)
            }
            game.date = date
            game.kind = kind
            if let isHome {
                game.isHome = isHome
                ScheduleStore.venueUnsaid.remove(game.id)
            }
            game.notes = trimmed.isEmpty ? nil : trimmed
            try? modelContext.save()
            onSaved(date)
            return
        }
        let game = Competition(sportSlug: athlete.activeSport?.sportSlug ?? "general", date: date, kind: kind, isHome: isHome ?? true,
                               notes: trimmed.isEmpty ? nil : trimmed, athlete: athlete)
        if isHome == nil { ScheduleStore.venueUnsaid.insert(game.id) }
        modelContext.insert(game)
        DayChoiceStore.gameAdded(on: date)
        try? modelContext.save()
        onSaved(date)
    }

    private func group<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Text(title).font(.subheadline.weight(.medium)).foregroundStyle(AppTheme.secondaryText)
            content()
        }
    }

    private func chip(_ title: String, on: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.footnote.weight(.medium))
                .lineLimit(1)
                .foregroundStyle(on ? AppTheme.onAccent : AppTheme.ink)
                .padding(.horizontal, Space.s)
                .frame(minHeight: 44)
                .frame(maxWidth: .infinity)
                // V9: a compact value row — charcoal for the pick, glass for the rest.
                .background(Capsule().fill(on ? AppTheme.accent : AppTheme.glass))
                .overlay { Capsule().strokeBorder(on ? Color.clear : AppTheme.glassEdge, lineWidth: 1) }
        }
        .buttonStyle(.pressable)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// How the last competition went: result, score, how you played, what went
/// well, what to improve. Feeds "until the next one".
struct CompetitionResultForm: View {
    let competition: Competition
    let existing: CompetitionResult?
    let family: SportFamily
    /// Whose twin learns from the rating ("Your twin is learning …").
    var athlete: Athlete? = nil
    /// F215: "Edit game" (date, place) on the game's own page.
    var onEditGame: (() -> Void)? = nil

    @Environment(\.dismiss) private var dismiss
    /// Nothing is preset: the twin learns only from what the athlete picks.
    @State private var outcome: CompetitionResult.Outcome?
    /// Typed, never preset: empty means not said.
    @State private var placeText = ""
    @State private var score = ""
    @State private var us = ""
    @State private var them = ""
    /// The athlete tapped an outcome chip: a score typed after it no longer changes it.
    @State private var outcomeTapped = false

    /// How this sport writes a result down (`ResultEntry`, `SportLanguage.Result`).
    private var shape: ResultEntry.Shape {
        ResultEntry.shape(SportLanguage.of(competition.sportSlug).result, tournament: competition.kind == .tournament)
    }
    /// The sport's chips, plus a saved outcome it doesn't offer (Tell's "we came 3rd" on a league game), so nothing
    /// saved is hidden or silently dropped.
    private var outcomes: [CompetitionResult.Outcome] {
        guard !shape.outcomes.isEmpty else { return [] }
        if let saved = existing?.outcome, !shape.outcomes.contains(saved) { return shape.outcomes + [saved] }
        return shape.outcomes
    }
    private var placeAllowed: Bool { (shape.asksPlace && (shape.outcomes.isEmpty || outcome == .placed)) || outcome == .placed }
    /// Chips: one picked. A race, a routine, a round: always — a place or a time is optional, how it went still counts.
    private var canSave: Bool { shape.outcomes.isEmpty || outcome != nil }
    @State private var rating = 0
    @State private var wentWell: Set<String> = []
    @State private var toImprove: Set<String> = []
    @State private var note = ""
    /// F039: went well, to improve and the note wait here; open when something is in them.
    @State private var showDetails = false
    /// The evening already answered "how did it go": one line with Edit instead of asking again.
    @State private var ratingSaid = false
    /// What the form held when it opened: closing asks only when something changed.
    @State private var opened: Filled?
    @State private var askSave = false
    /// Asked on the way to "Edit game": that page opens after the answer.
    @State private var thenEdit = false

    private struct Filled: Equatable {
        var outcome: CompetitionResult.Outcome?
        var typed: [String]
        var rating: Int
        var areas: [Set<String>]
    }

    private var filled: Filled {
        Filled(outcome: outcome, typed: [placeText, score, us, them, note], rating: rating, areas: [wentWell, toImprove])
    }

    private var hasUnsaved: Bool { opened.map { $0 != filled } ?? false }

    /// Why Save is grey, in the words the chips really have.
    private var missing: String { shape.outcomes.contains(.draw) ? "Pick Won, Draw or Lost" : "Pick Won or Lost" }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.xl) {
                    group("Result") {
                        if !outcomes.isEmpty {
                            HStack(spacing: Space.s) {
                                ForEach(outcomes, id: \.self) { option in
                                    chip(option.title, on: outcome == option) {
                                        outcome = option
                                        outcomeTapped = true
                                    }
                                }
                            }
                        }
                        // A team game: your score and theirs, and the score decides won, drawn or lost.
                        if shape.usThem {
                            // Only the athlete's own typing decides (never loading a saved result).
                            HStack(spacing: Space.s) {
                                numberField("You", text: digits($us, decides: true))
                                Text("–").font(.title3).foregroundStyle(AppTheme.secondaryText)
                                numberField("Them", text: digits($them, decides: true))
                            }
                        }
                        if let label = shape.valueLabel {
                            TextField(AppLanguage.t(label) + (shape.placeholder.map { tr(", e.g. \($0)") } ?? "") + (shape.outcomes.isEmpty ? "" : tr(" (optional)")), text: $score)
                                .fieldSurface()
                        }
                        if placeAllowed {
                            numberField("Place (optional)", text: digits($placeText))
                        }
                    }
                    group("How did it go?") {
                        if ratingSaid, (1...5).contains(rating) {
                            HStack(spacing: Space.s) {
                                Text(verbatim: tr("You said: \(GameEvening.ratings[rating - 1])"))
                                    .font(.subheadline)
                                    .foregroundStyle(AppTheme.ink)
                                Spacer(minLength: 0)
                                Button { ratingSaid = false } label: { Text("Edit").frame(minHeight: 44) }
                                    .buttonStyle(.quiet)
                            }
                        } else {
                        // F039: the same five words as the evening, one column, nothing preset.
                        VStack(spacing: Space.xs) {
                            ForEach(1...5, id: \.self) { n in
                                Button { rating = n } label: {
                                    Text(GameEvening.ratings[n - 1])
                                        .font(.subheadline.weight(.medium))
                                        .foregroundStyle(n == rating ? AppTheme.onAccent : AppTheme.ink)
                                        .frame(maxWidth: .infinity, minHeight: 44)
                                        .background(Capsule().fill(n == rating ? AppTheme.accent : AppTheme.glass))
                                        .overlay { Capsule().strokeBorder(n == rating ? Color.clear : AppTheme.glassEdge, lineWidth: 1) }
                                }
                                .buttonStyle(.pressable)
                                .accessibilityAddTraits(n == rating ? .isSelected : [])
                            }
                        }
                        }
                    }
                    FoldRow(title: "Add details", isOpen: $showDetails) {
                        VStack(alignment: .leading, spacing: Space.xl) {
                            group("Went well") { areaChips($wentWell) }
                            group("To improve") { areaChips($toImprove) }
                            group("Note") {
                                TextField("Anything to remember (optional)", text: $note, axis: .vertical)
                                    .lineLimit(2...4)
                                    .fieldSurface()
                            }
                        }
                        .padding(.top, Space.s)
                    }
                    Button(action: save) { HeroCTALabel("Save") }
                        .buttonStyle(.primary)
                        .disabled(!canSave)
                        .opacity(canSave ? 1 : 0.5)
                    // Why Save is grey.
                    if !canSave {
                        Text(missing)
                            .font(.footnote)
                            .foregroundStyle(AppTheme.secondaryText)
                    }
                    if let onEditGame {
                        Button {
                            thenEdit = true
                            if hasUnsaved { askSave = true } else { onEditGame() }
                        } label: {
                            Text(tr("Edit \(family.event)"))
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(AppTheme.ink)
                                .frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(.pressable)
                    }
                }
                .padding(.horizontal, Layout.page)
                .padding(.top, Space.s)
                .padding(.bottom, Space.xl)
            }
            .background(AppBackground(.subtle).ignoresSafeArea())
            .navigationTitle(tr("Your \(family.event)"))
            .navigationBarTitleDisplayModeInline()
            .sheetBar(tr("Your \(family.event)"), onClose: {
                thenEdit = false
                if hasUnsaved { askSave = true } else { dismiss() }
            })
            .interactiveDismissDisabled(hasUnsaved)
            .confirmationDialog("Save this first?", isPresented: $askSave, titleVisibility: .visible) {
                if canSave { Button("Save") { save(); if thenEdit { onEditGame?() } } }
                Button("Don't save", role: .destructive) { if thenEdit { onEditGame?() } else { dismiss() } }
                Button("Cancel", role: .cancel) {}
            }
            // After the values below are in.
            .task { if opened == nil { opened = filled } }
            .onAppear {
                // Once: coming back from another page keeps what was typed since.
                guard opened == nil else { return }
                guard let existing else {
                    // Said the evening after: shown here, not asked again.
                    if let evening = CompetitionStore.evenings()[competition.id] {
                        rating = evening.rating ?? 0
                        ratingSaid = rating > 0
                        showDetails = !evening.wentWell.isEmpty || !evening.toImprove.isEmpty
                        wentWell = Set(evening.wentWell)
                        toImprove = Set(evening.toImprove)
                    }
                    return
                }
                outcome = existing.outcome
                // A result Tell made ("we won 3-1") without a rating: the evening's answers fill it.
                let evening = CompetitionStore.evenings()[competition.id]
                placeText = existing.placement.map(String.init) ?? ""
                // B163: the athlete's tap stands only where the saved outcome differs from what the score says,
                // so correcting a score later changes Won / Lost with it.
                outcomeTapped = true
                if shape.usThem, let pair = ResultEntry.usThem(existing.score) {
                    // Tell keeps the order said ("we lost 3-1"): read it the way the outcome says.
                    let ours = existing.outcome == .loss ? min(pair.us, pair.them) : existing.outcome == .win ? max(pair.us, pair.them) : pair.us
                    let theirs = existing.outcome == .loss ? max(pair.us, pair.them) : existing.outcome == .win ? min(pair.us, pair.them) : pair.them
                    us = String(ours)
                    them = String(theirs)
                    outcomeTapped = ResultEntry.outcome(us: ours, them: theirs) != existing.outcome
                } else {
                    score = existing.score ?? ""
                }
                rating = (1...5).contains(existing.rating) ? existing.rating : (evening?.rating ?? 0)
                wentWell = Set(existing.wentWell.isEmpty ? evening?.wentWell ?? [] : existing.wentWell)
                toImprove = Set(existing.toImprove.isEmpty ? evening?.toImprove ?? [] : existing.toImprove)
                note = existing.note ?? ""
                ratingSaid = rating > 0
                showDetails = !wentWell.isEmpty || !toImprove.isEmpty || !note.isEmpty
            }
        }
    }

    private func save() {
        var twinBefore: TwinKnowledge?
        if let athlete { twinBefore = TwinPulse.before(athlete) }
        // Place-based sports (a race, a judged routine, a round) are saved as placed; the others need their pick.
        // Place-based sports save as placed — unless a saved outcome stands and nothing new was typed ("I won the race").
        let typedSomething = !placeText.isEmpty || !score.trimmingCharacters(in: .whitespaces).isEmpty
        let keep = existing.map { $0.outcome != .placed && !typedSomething } ?? false
        let picked: CompetitionResult.Outcome? = shape.outcomes.isEmpty ? (keep ? existing?.outcome : .placed) : outcome
        guard let outcome = picked else { return }
        let value: String? = {
            if shape.usThem, let a = Int(us), let b = Int(them) { return ResultEntry.score(us: a, them: b) }
            let typed = score.trimmingCharacters(in: .whitespaces)
            return typed.isEmpty ? nil : typed
        }()
        CompetitionStore.save(CompetitionResult(
            id: competition.id, outcome: outcome, placement: placeAllowed ? Int(placeText).flatMap { $0 > 0 ? $0 : nil } : nil,
            score: value,
            rating: rating, wentWell: EveningOptions.areas.filter(wentWell.contains), toImprove: EveningOptions.areas.filter(toImprove.contains),
            note: note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : note))
        AcademyEvent.log(.reflectionSubmitted)
        if let athlete, let twinBefore { TwinPulse.after(athlete, before: twinBefore, input: .gameRating) }
        dismiss()
    }

    /// The athlete typed a score: it picks the outcome, unless they picked one themselves (a shootout win at 1–1,
    /// "Placed" in a tournament) — then their tap stands.
    private func scoreDecides() {
        guard !outcomeTapped, let a = Int(us), let b = Int(them) else { return }
        outcome = ResultEntry.outcome(us: a, them: b)
    }

    /// Digits only (a pasted "3rd" keeps its 3), so a place always reads back.
    private func digits(_ text: Binding<String>, decides: Bool = false) -> Binding<String> {
        Binding(get: { text.wrappedValue }, set: { value in
            text.wrappedValue = String(value.filter(\.isNumber).prefix(3))
            if decides { scoreDecides() }
        })
    }

    private func numberField(_ title: String, text: Binding<String>) -> some View {
        TextField(title, text: text)
            #if os(iOS)
            .keyboardType(.numberPad)
            #endif
            .multilineTextAlignment(.center)
            .monospacedDigit()
            .frame(maxWidth: .infinity)
            .fieldSurface()
    }

    private func group<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Text(title).font(.subheadline.weight(.medium)).foregroundStyle(AppTheme.secondaryText)
            content()
        }
    }

    private func areaChips(_ selection: Binding<Set<String>>) -> some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: Space.s)], spacing: Space.s) {
            ForEach(EveningOptions.areas, id: \.self) { area in
                chip(area, on: selection.wrappedValue.contains(area)) {
                    if selection.wrappedValue.contains(area) { selection.wrappedValue.remove(area) } else { selection.wrappedValue.insert(area) }
                }
            }
        }
    }

    private func chip(_ title: String, on: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.footnote.weight(.medium))
                .foregroundStyle(on ? AppTheme.onAccent : AppTheme.ink)
                .padding(.horizontal, Space.s)
                .frame(minHeight: 44)
                .frame(maxWidth: .infinity)
                // V9: a compact value grid — charcoal for the pick, glass for the rest.
                .background(Capsule().fill(on ? AppTheme.accent : AppTheme.glass))
                .overlay { Capsule().strokeBorder(on ? Color.clear : AppTheme.glassEdge, lineWidth: 1) }
        }
        .buttonStyle(.pressable)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

extension View {
    /// Inline titles on iOS; watchOS has no display modes.
    @ViewBuilder
    func navigationBarTitleDisplayModeInline() -> some View {
        #if os(iOS)
        navigationBarTitleDisplayMode(.inline)
        #else
        self
        #endif
    }
}

extension View {
    /// A month-grid date picker on iPhone; watchOS has no graphical style, so
    /// it keeps the platform default there.
    @ViewBuilder
    func calendarDatePickerStyle() -> some View {
        #if os(iOS)
        datePickerStyle(.graphical)
        #else
        self
        #endif
    }
}
