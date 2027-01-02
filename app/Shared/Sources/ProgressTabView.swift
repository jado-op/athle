import SwiftData
import SwiftUI

/// The calendar's colours: four kinds, one colour each (V8 activity colours).
enum ProgressColors {
    /// A workout of any kind: gym, after practice, travel, the athlete's own.
    static let workout = AuraTone.training.mark
    /// Team practice.
    static let practice = AuraTone.body.mark
    /// The extra workout after practice is a workout too: same colour (owner, 2026-11-27: fewer colours).
    static let afterPractice = AuraTone.training.mark
    /// Stretching and mobility.
    static let mobility = AppTheme.cyan
    /// A game or competition.
    static let game = AuraTone.game.mark

    static func color(_ kind: TrainingCalendar.Item.Kind) -> Color {
        switch kind {
        case .workout: workout
        case .practice: practice
        case .game: game
        case .mobility: mobility
        case .off: AppTheme.mutedText
        }
    }
}

/// One mark under a day: filled when it happened, a ring when it's still to
/// come, half-filled for a practice from the schedule nobody logged, a short
/// dash for a day off.
struct CalendarMark: View {
    let item: TrainingCalendar.Item
    var size: CGFloat = 7

    var body: some View {
        let color = ProgressColors.color(item.kind)
        Group {
            if item.kind == .off {
                Capsule().fill(color).frame(width: size * 1.4, height: 2)
            } else {
                switch item.state {
                case .done: Circle().fill(color)
                case .planned: Circle().strokeBorder(color, lineWidth: max(1.4, size / 5))
                case .fromSchedule: Circle().fill(color.opacity(0.45))
                }
            }
        }
        .frame(width: item.kind == .off ? size * 1.4 : size, height: size)
        .accessibilityHidden(true)
    }
}

/// Everything the calendar needs, gathered once per draw and indexed by day.
@MainActor
struct CalendarSource {
    let calendar: Calendar
    let sessionsByDay: [String: [Session]]
    let practiceLogs: [String: [PracticeLog]]
    let games: [String: [PlannedGame]]
    let planned: [String: GeneratedSession]
    let todayPlan: GeneratedSession?
    let workoutDone: Bool
    /// Past practices from the schedule are only shown since the season began. From today on every practice the planner
    /// counts is shown: before the season, a day was planned around a practice the athlete couldn't see.
    let practiceFrom: Date
    let event: String
    let words: SportLanguage
    /// Results by game id, read once per draw (N055, B102).
    let results: [String: CompetitionResult]
    let evenings: [String: GameEvening]
    let venueUnsaid: Set<String>

    /// `ahead`: planned days beyond this week (the plan of record passes next
    /// week); by default only tomorrow from it, so Sunday's "tomorrow" isn't empty.
    init(athlete: Athlete, sessions: [Session], week: GeneratedWeek?, catalogue: Catalogue, calendar: Calendar,
         ahead: [GeneratedSession]? = nil) {
        self.calendar = calendar
        sessionsByDay = Dictionary(grouping: sessions.filter { $0.endedAt != nil || !$0.sets.isEmpty }) { DayKey.of($0.startedAt, calendar: calendar) }
        practiceLogs = Dictionary(grouping: PracticeLogStore.logs, by: \.day)
        games = Dictionary(grouping: PlannedGame.of(athlete)) { DayKey.of($0.date, calendar: calendar) }
        // This week's plan (the calendar's rule), plus tomorrow from next week
        // so Sunday's "tomorrow" isn't empty; the rest of next week can still move.
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: .now) ?? .now
        let extra = ahead ?? (PlanStore.shared.planned(on: tomorrow, calendar: calendar).map { [$0] } ?? [])
        planned = Dictionary(((week?.sessions ?? []) + extra).map { (DayKey.of($0.date, calendar: calendar), $0) },
                             uniquingKeysWith: { first, _ in first })
        // Today: the one workout Home, Workout, the Watch and the widgets show.
        todayPlan = TodayEngine.todaysPick(athlete: athlete, week: week, catalogue: catalogue)?.session
        workoutDone = TodayEngine.workoutDone(athlete, calendar: calendar)
        // B096: only the past is limited to the season (a practice before it never happened as far as the app knows);
        // today and ahead always show the schedule, even before the season starts.
        practiceFrom = min(athlete.activeSport?.seasonStart ?? calendar.date(byAdding: .year, value: -1, to: .now) ?? .now,
                           calendar.startOfDay(for: .now))
        event = AcademyContent.family(forSport: athlete.activeSport?.sportSlug).tokens["Event"] ?? "Game"
        words = SportLanguage.of(athlete.activeSport?.sportSlug, format: athlete.activeSport?.formatSlug)
        results = CompetitionStore.results()
        evenings = CompetitionStore.evenings()
        venueUnsaid = ScheduleStore.venueUnsaid
    }

    func items(on date: Date) -> [TrainingCalendar.Item] {
        TrainingCalendar.items(facts(on: date))
    }

    func facts(on date: Date) -> TrainingCalendar.Facts {
        let day = calendar.startOfDay(for: date)
        let today = calendar.startOfDay(for: .now)
        var facts = TrainingCalendar.Facts(when: day < today ? .past : day == today ? .today : .future)
        facts.practiceTitle = PracticeSchedule.statedKind(on: date, sport: words, calendar: calendar).flatMap { words.lifts.contains($0) ? $0.name : nil } ?? words.practiceDay
        let key = DayKey.of(date, calendar: calendar)
        let kinds = SessionKinds.all
        for session in sessionsByDay[key] ?? [] {
            let kind = kinds[session.clientId] ?? .gym
            facts.workoutsDone.append((title: Self.title(kind, session, words), detail: HealthWorkoutInbox.historyLine(session, effort: false),
                                       mobility: kind == .mobility))
        }
        if let logs = practiceLogs[key], !logs.isEmpty {
            // Two sports on one day: both are said (B091).
            facts.practiceLogged = logs.map(Self.practiceSummary).filter { !$0.isEmpty }.joined(separator: " + ")
        } else if PracticeSchedule.hasPractice(on: date, calendar: calendar), date >= practiceFrom || isDatedPractice(date, key) {
            facts.practiceScheduled = PracticeSchedule.time(on: date, calendar: calendar)?.label ?? ""
        }
        for game in games[key] ?? [] {
            let title = game.kind == .game ? event : game.kind.rawValue.capitalized
            // Home or away only when it was said (a calendar game may not know).
            let venue: String? = venueUnsaid.contains(game.id) ? nil : AppLanguage.t(game.isHome ? "Home" : "Away")
            let detail = [GameClock.timeText(game.date, calendar: calendar), venue].compactMap { $0 }.joined(separator: " · ")
            facts.games.append((title: title, detail: detail.isEmpty ? nil : detail))
            let result = results[game.id]
            // Played = a result exists or the evening asked about it, "Didn't play" included (B102): no longer "still to come".
            facts.gameInfo.append(.init(id: game.id, played: result != nil || evenings[game.id] != nil, result: result?.summary))
        }
        if facts.when == .today {
            // The one answer to "is today's workout done": an easy run leaves the planned one open.
            facts.plannedWorkout = workoutDone ? nil : todayPlan.map { (title: $0.title, minutes: $0.knownMinutes) }
        } else if facts.when == .future, let session = planned[key] {
            facts.plannedWorkout = (title: session.title, minutes: session.knownMinutes)
        }
        if BusyDays.contains(date, calendar: calendar) {
            facts.off = PlanRecord.dayOff
        } else {
            switch DayStatusStore.status(on: date, calendar: calendar) {
            case .sick: facts.off = "Sick"
            case .concussion: facts.off = "Training paused"
            case .travel: facts.off = facts.when == .past ? nil : "Away"
            case .holiday: facts.off = facts.when == .past ? nil : "Holiday"
            case .active: break
            }
        }
        return facts
    }

    /// An extra training or a team-calendar practice has its own date: it shows whatever the season's start is (B096).
    private func isDatedPractice(_ date: Date, _ key: String) -> Bool {
        !ExtraPractices.on(key).isEmpty || ScheduleStore.imported.practices(on: date, calendar: calendar).contains { !$0.cancelled }
    }

    static func title(_ kind: WorkoutKind, _ session: Session, _ words: SportLanguage) -> String {
        switch kind {
        case .afterPractice: words.afterPractice
        case .mobility: "Stretching & mobility"
        case .travel: "No equipment"
        case .coach: "Workout from your coach"
        case .gym: HealthWorkoutInbox.isTold(session) || session.source != .phone ? "Workout" : "Gym workout"
        }
    }

    /// "Passing & first touch · 120 min · medium effort, went well": words, never bare scores (N065).
    static func practiceSummary(_ log: PracticeLog) -> String {
        var parts: [String] = []
        if !log.types.isEmpty { parts.append(log.types.map(AppLanguage.t).joined(separator: ", ")) }
        if let minutes = log.minutes { parts.append(tr("\(minutes) min")) }
        let words = PracticeEffort.summary(hard: log.hard, hardSaid: log.rpe != nil || log.saidHard != nil, went: log.saidWent)
        if !words.isEmpty { parts.append(words) }
        return parts.joined(separator: " · ")
    }
}

/// The training calendar (owner, 2026-11-27: reworked to be clear): this
/// week in three numbers, the next seven days in words, the month with one
/// mark per kind of thing on each day — done filled, still to come as a
/// ring — then the practice log, what you practised, and the history.
struct ProgressTabView: View {
    let athlete: Athlete
    let onPlanInputsChanged: () -> Void
    /// This week's plan as it is now (`WorkoutTabView.week`).
    private var week: GeneratedWeek? { PlanStore.shared.thisWeek }

    @Query(sort: \Session.startedAt, order: .reverse) private var sessions: [Session]
    @State private var zoom: Zoom = .month
    @State private var month = Calendar.current.date(from: Calendar.current.dateComponents([.year, .month], from: .now)) ?? .now
    @State private var selectedDay: DayBox?
    @State private var loggingPractice: DayBox?
    @State private var sheet: ProgressSheet?
    @State private var statsPeriod: StatsPeriod = ProAccess.isPro ? .season : .month
    @State private var revision = 0
    @State private var paywall: ProFeature?
    @State private var catalogue = Catalogue()
    @Environment(\.dismiss) private var dismiss

    enum Zoom: String, CaseIterable, Identifiable {
        case month = "Month", season = "Season", year = "Year"
        var id: String { rawValue }
    }

    enum StatsPeriod: String, CaseIterable, Identifiable {
        case month = "30 days", season = "This season", all = "All time"
        var id: String { rawValue }
    }

    enum ProgressSheet: String, Identifiable {
        case history, checkIns, seasonReview
        var id: String { rawValue }
    }

    /// A date for `.sheet(item:)`.
    struct DayBox: Identifiable {
        let date: Date
        var id: Double { date.timeIntervalSince1970 }
    }

    /// The month starts on the weekday the athlete's own region starts with, like every other week they see. What counts as
    /// "this week" stays Monday to Sunday (F231).
    private static var firstColumn: Int { Calendar.current.firstWeekday }

    private var calendar: Calendar {
        var cal = Calendar.current
        cal.firstWeekday = 2
        return cal
    }

    private var sportSlug: String? { athlete.activeSport?.sportSlug }

    private var source: CalendarSource {
        _ = revision
        return CalendarSource(athlete: athlete, sessions: Array(sessions), week: week, catalogue: catalogue, calendar: calendar)
    }

    // MARK: Body

    var body: some View {
        let source = source
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Layout.section) {
                    // The week lives once, in the Workout tab's strip (owner, 2026-11-27).
                    calendarCard(source)
                    MuscleTrainingRow(athlete: athlete, catalogue: catalogue)
                    practiceSection
                    statsSection
                    workoutsSection
                }
                .pageMargins()
                .padding(.top, Space.xl)
                .padding(.bottom, Space.xl)
                .containerRelativeFrame(.horizontal)
            }
            .scrollIndicators(.hidden)
            .appScreen(.hero)
            .navigationTitle("Calendar")
            .navigationBarTitleDisplayModeInline()
            .sheetBar("Calendar", onClose: { dismiss() })
            .onAppear {
                revision += 1
                if IntentRoute.take([.logPractice]) != nil { loggingPractice = DayBox(date: .now) }
            }
            .onReceive(NotificationCenter.default.publisher(for: IntentRoute.didChange).receive(on: RunLoop.main)) { _ in
                if IntentRoute.take([.logPractice]) != nil { loggingPractice = DayBox(date: .now) }
            }
            .task { catalogue = CatalogueLoader.load(from: AppConfig.packsDirectory()) }
            .sheet(item: $selectedDay, onDismiss: { revision += 1 }) { box in
                DayDetailSheet(athlete: athlete, date: box.date, items: source.items(on: box.date), onResult: { revision += 1 }) {
                    let date = box.date
                    selectedDay = nil
                    Task { @MainActor in
                        try? await Task.sleep(nanoseconds: 400_000_000)
                        loggingPractice = DayBox(date: date)
                    }
                }
            }
            .sheet(item: $loggingPractice, onDismiss: { revision += 1 }) { box in
                PracticeLogSheet(athlete: athlete, date: box.date)
            }
            .sheet(item: $sheet, onDismiss: { revision += 1 }) { sheet in
                switch sheet {
                case .history: SessionHistoryView()
                case .checkIns: CheckInHistoryView(checkIns: athlete.checkIns)
                case .seasonReview: SeasonReviewSheet(athlete: athlete, sessions: sessions, catalogue: catalogue)
                }
            }
            .proFeature(item: $paywall, athlete: athlete)
        }
    }

    // MARK: Calendar

    private func calendarCard(_ source: CalendarSource) -> some View {
        VStack(alignment: .leading, spacing: Space.m) {
            // The app's one segmented switch. Month is free; the whole season and year are Pro.
            SegmentSwitch(options: Zoom.allCases, selection: Binding(get: { zoom }, set: { value in
                if value != .month && !ProAccess.isPro { paywall = .fullSeasonCalendar } else { zoom = value }
            })) { $0 == .month ? $0.rawValue : proTagged($0.rawValue) }
            .frame(maxWidth: .infinity)
            switch zoom {
            case .month: monthView(source)
            case .season: overview(months: seasonMonths, source)
            case .year: overview(months: yearMonths, source)
            }
            legend
        }
        .cardStyle()
    }

    /// The sport's own words on the legend ("Race", "Training").
    private var words: SportLanguage { SportLanguage.of(athlete.activeSport?.sportSlug, format: athlete.activeSport?.formatSlug) }

    private var legend: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            HStack(spacing: Space.s) {
                ForEach([TrainingCalendar.Item.Kind.workout, .practice, .game, .mobility], id: \.self) { kind in
                    HStack(spacing: Space.xxs) {
                        Circle().fill(ProgressColors.color(kind)).frame(width: 8, height: 8)
                        Text(kind == .workout ? "Workout" : kind == .practice ? words.Practice : kind == .game ? words.Event : "Mobility")
                            .font(.caption)
                            .foregroundStyle(AppTheme.secondaryText)
                            .lineLimit(1)
                    }
                }
            }
            HStack(spacing: Space.s) {
                HStack(spacing: Space.xxs) { Circle().fill(AppTheme.ink).frame(width: 8, height: 8); Text("Done") }
                HStack(spacing: Space.xxs) { Circle().strokeBorder(AppTheme.ink, lineWidth: 1.5).frame(width: 8, height: 8); Text("Coming up") }
                HStack(spacing: Space.xxs) { Capsule().fill(AppTheme.mutedText).frame(width: 11, height: 2); Text("Day off") }
            }
            .font(.caption)
            .foregroundStyle(AppTheme.secondaryText)
        }
        .accessibilityElement(children: .combine)
    }

    private var weekdaySymbols: [String] {
        let symbols = calendar.veryShortStandaloneWeekdaySymbols
        return (0..<7).map { symbols[(Self.firstColumn - 1 + $0) % 7] }
    }

    /// Leading blanks so the 1st lands on its weekday.
    private func leadingBlanks(_ monthStart: Date) -> Int {
        (calendar.component(.weekday, from: monthStart) - Self.firstColumn + 7) % 7
    }

    private func days(in monthStart: Date) -> [Date] {
        guard let range = calendar.range(of: .day, in: .month, for: monthStart) else { return [] }
        return range.compactMap { calendar.date(byAdding: .day, value: $0 - 1, to: monthStart) }
    }

    private func monthView(_ source: CalendarSource) -> some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: Space.xxs), count: 7)
        let blanks = leadingBlanks(month)
        let monthDays = days(in: month)
        return VStack(spacing: Space.s) {
            HStack {
                CircleIconButton(systemImage: "chevron.left", accessibilityLabel: "Previous month") {
                    month = calendar.date(byAdding: .month, value: -1, to: month) ?? month
                }
                Spacer()
                Text(month.formatted(.dateTime.month(.wide).year()))
                    .scaledFont(size: 20, weight: .medium, relativeTo: .title3)
                    .foregroundStyle(AppTheme.ink)
                Spacer()
                CircleIconButton(systemImage: "chevron.right", accessibilityLabel: "Next month") {
                    month = calendar.date(byAdding: .month, value: 1, to: month) ?? month
                }
            }
            .foregroundStyle(AppTheme.ink)
            LazyVGrid(columns: columns, spacing: Space.xs) {
                ForEach(Array(weekdaySymbols.enumerated()), id: \.offset) { _, symbol in
                    Text(symbol).font(.caption.weight(.medium)).foregroundStyle(AppTheme.secondaryText)
                }
                ForEach(0..<blanks, id: \.self) { _ in Color.clear.frame(height: 48) }
                ForEach(monthDays, id: \.self) { day in
                    let isToday = calendar.isDateInToday(day)
                    let items = source.items(on: day)
                    Button { selectedDay = DayBox(date: day) } label: {
                        VStack(spacing: Space.xxs) {
                            Text("\(calendar.component(.day, from: day))")
                                .font(.subheadline.weight(isToday ? .semibold : .regular).monospacedDigit())
                                .foregroundStyle(isToday ? AppTheme.onAccent : AppTheme.ink)
                                .frame(width: 30, height: 26)
                                .background(isToday ? AppTheme.accent : Color.clear, in: Capsule())
                            HStack(spacing: 2) {
                                ForEach(TrainingCalendar.marks(items)) { CalendarMark(item: $0, size: 7) }
                            }
                            .frame(height: 8)
                        }
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.pressable)
                    .accessibilityLabel(day.formatted(date: .complete, time: .omitted) + ". " + TrainingCalendar.line(items))
                }
            }
            .gesture(DragGesture(minimumDistance: 30).onEnded { value in
                if value.translation.width < -60 { month = calendar.date(byAdding: .month, value: 1, to: month) ?? month }
                if value.translation.width > 60 { month = calendar.date(byAdding: .month, value: -1, to: month) ?? month }
            })
        }
    }

    private var seasonMonths: [Date] {
        guard let sport = athlete.activeSport else { return yearMonths }
        let start = calendar.date(from: calendar.dateComponents([.year, .month], from: sport.seasonStart)) ?? sport.seasonStart
        var months: [Date] = []
        var cursor = start
        while cursor <= sport.seasonEnd, months.count < 12 {
            months.append(cursor)
            cursor = calendar.date(byAdding: .month, value: 1, to: cursor) ?? sport.seasonEnd.addingTimeInterval(1)
        }
        return months.isEmpty ? yearMonths : months
    }

    private var yearMonths: [Date] {
        let year = calendar.component(.year, from: month)
        return (1...12).compactMap { calendar.date(from: DateComponents(year: year, month: $0, day: 1)) }
    }

    /// Zoomed out: every month as a small grid, one mark per day (its most important thing).
    private func overview(months: [Date], _ source: CalendarSource) -> some View {
        let columns = [GridItem(.flexible(), spacing: Space.s), GridItem(.flexible(), spacing: Space.s)]
        return VStack(alignment: .leading, spacing: Space.s) {
            if zoom == .year {
                HStack {
                    CircleIconButton(systemImage: "chevron.left", accessibilityLabel: "Previous year") {
                        month = calendar.date(byAdding: .year, value: -1, to: month) ?? month
                    }
                    Spacer()
                    Text(String(calendar.component(.year, from: month))).scaledFont(size: 20, weight: .medium, relativeTo: .title3)
                    Spacer()
                    CircleIconButton(systemImage: "chevron.right", accessibilityLabel: "Next year") {
                        month = calendar.date(byAdding: .year, value: 1, to: month) ?? month
                    }
                }
                .foregroundStyle(AppTheme.ink)
            } else {
                Text("Your season").scaledFont(size: 20, weight: .medium, relativeTo: .title3).foregroundStyle(AppTheme.ink)
            }
            LazyVGrid(columns: columns, spacing: Space.m) {
                ForEach(months, id: \.self) { monthStart in
                    Button {
                        month = monthStart
                        withAnimation { zoom = .month }
                    } label: {
                        VStack(alignment: .leading, spacing: Space.xs) {
                            Text(monthStart.formatted(.dateTime.month(.abbreviated)))
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(calendar.isDate(monthStart, equalTo: .now, toGranularity: .month) ? AppTheme.brand : AppTheme.ink)
                            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 2), count: 7), spacing: Space.xxs) {
                                ForEach(0..<leadingBlanks(monthStart), id: \.self) { _ in Color.clear.frame(height: 10) }
                                ForEach(days(in: monthStart), id: \.self) { day in
                                    if let first = TrainingCalendar.marks(source.items(on: day)).first {
                                        CalendarMark(item: first, size: 8).frame(height: 10)
                                    } else {
                                        Circle().fill(AppTheme.fill).frame(width: 4, height: 4).frame(height: 10)
                                    }
                                }
                            }
                        }
                    }
                    .buttonStyle(.pressable)
                }
            }
        }
    }

    // MARK: Team practice

    private var practiceSection: some View {
        let todayKey = DayKey.of(.now, calendar: calendar)
        let loggedToday = PracticeLogStore.log(on: todayKey, sportSlug: sportSlug) != nil
        let practiceToday = PracticeSchedule.hasPractice(on: .now, calendar: calendar)
        return VStack(alignment: .leading, spacing: Space.s) {
            SectionHeader("Practice log")
            if loggedToday {
                Label("Today's practice is logged", systemImage: "checkmark.circle.fill")
                    .font(.headline)
                    .foregroundStyle(AppTheme.green)
            }
            // Logged already: changing it is possible, not the thing to do.
            if loggedToday {
                Button { loggingPractice = DayBox(date: .now) } label: { Label("Edit today's practice", systemImage: "square.and.pencil") }
                    .buttonStyle(.quiet)
            } else {
                Button { loggingPractice = DayBox(date: .now) } label: {
                    Label(practiceToday ? "Log today's practice" : "Log a practice", systemImage: "square.and.pencil")
                }
                .buttonStyle(.primary)
            }
        }
    }

    private var statsSince: String? {
        switch statsPeriod {
        case .month: return DayKey.of(calendar.date(byAdding: .day, value: -30, to: .now) ?? .now, calendar: calendar)
        case .season: return athlete.activeSport.map { DayKey.of($0.seasonStart, calendar: calendar) }
        case .all: return nil
        }
    }

    private var statsSection: some View {
        _ = revision
        let logs = PracticeLogStore.logs.filter { sportSlug == nil || $0.sportSlug == sportSlug }
        let counts = PracticeStats.counts(logs, since: statsSince)
        let ratings = PracticeStats.ratings(logs, since: statsSince)
        let top = counts.first?.count ?? 1
        let insight = PracticeStats.insight(counts, allTypes: SportPractice.types(for: sportSlug))
        return VStack(alignment: .leading, spacing: Space.s) {
            SectionHeader("What you practiced")
            // The last 30 days are free; longer is Pro.
            SegmentSwitch(options: StatsPeriod.allCases, selection: Binding(get: { statsPeriod }, set: { period in
                if period != .month && !ProAccess.isPro { paywall = .fullHistory } else { statsPeriod = period }
            })) { $0.rawValue }
            if counts.isEmpty {
                EmptyNote(systemImage: "list.bullet.clipboard", title: "Nothing logged yet.",
                          detail: "Log a practice and pick what you worked on.")
            } else {
                VStack(alignment: .leading, spacing: Space.s) {
                    ForEach(counts, id: \.type) { entry in
                        HStack(spacing: Space.s) {
                            Text(entry.type)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(AppTheme.ink)
                                .frame(width: 130, alignment: .leading)
                            GeometryReader { proxy in
                                Capsule().fill(ProgressColors.practice)
                                    .frame(width: max(8, proxy.size.width * Double(entry.count) / Double(top)))
                            }
                            .frame(height: 12)
                            Text("\(entry.count)")
                                .font(.headline.monospacedDigit())
                                .foregroundStyle(AppTheme.ink)
                                .frame(width: 34, alignment: .trailing)
                        }
                    }
                    if let insight {
                        if ProAccess.isPro {
                            Label(insight, systemImage: "lightbulb")
                                .font(.subheadline)
                                .foregroundStyle(AppTheme.ink)
                                .padding(.top, Space.xxs)
                        } else {
                            Button { paywall = .detailedTracking } label: {
                                Label("See what you practise least", systemImage: "lightbulb")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(AppTheme.ink)
                            }
                            .buttonStyle(.pressable)
                            .padding(.top, Space.xxs)
                        }
                    }
                }
                .cardStyle()
            }
            if !ratings.isEmpty, ProAccess.isPro {
                VStack(alignment: .leading, spacing: Space.s) {
                    Text(SportPractice.components(for: sportSlug).title)
                        .scaledFont(size: 20, weight: .medium, relativeTo: .title3)
                        .foregroundStyle(AppTheme.ink)
                    ForEach(ratings, id: \.item) { entry in
                        HStack {
                            Text(entry.item).font(.subheadline.weight(.semibold)).foregroundStyle(AppTheme.ink)
                            Spacer()
                            Text("\(AppLanguage.t(SportPractice.ratingWords[max(0, min(3, Int(entry.average.rounded()) - 1))])) · \(entry.times)×")
                                .font(.subheadline)
                                .foregroundStyle(entry.average >= 3 ? AppTheme.green : (entry.average < 2 ? AppTheme.amber : AppTheme.secondaryText))
                        }
                    }
                }
                .cardStyle()
            }
        }
    }

    // MARK: Workouts

    private var workoutsSection: some View {
        let kinds = SessionKinds.all
        return VStack(alignment: .leading, spacing: Space.s) {
            SectionHeader("Training history", subtitle: tr("\(countedNoun(sessions.count, "workout")) so far."))
            // One list card: the last three workouts, then every look back (docs/CLARITY-PLAN.md). Every row shares
            // ListRow's glyph column (28) and text edge; dividers start at the text.
            VStack(spacing: 0) {
                ForEach(sessions.prefix(3)) { session in
                    let kind = kinds[session.clientId] ?? .gym
                    HStack(spacing: Self.rowGap) {
                        Circle().fill(color(kind)).frame(width: 10, height: 10).frame(width: 28).accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: Space.xxs) {
                            Text(label(kind)).scaledFont(size: 17, weight: .medium, relativeTo: .body).foregroundStyle(AppTheme.ink)
                            Text(session.startedAt.formatted(.dateTime.weekday(.abbreviated).month().day()) + " · " + HealthWorkoutInbox.historyLine(session, effort: false))
                                .font(.subheadline)
                                .foregroundStyle(AppTheme.secondaryText)
                        }
                        Spacer(minLength: 0)
                    }
                    .frame(minHeight: 56)
                    .accessibilityElement(children: .combine)
                    historyDivider
                }
                Button { sheet = .history } label: {
                    ListRow(systemImage: "clock.arrow.circlepath", color: AppTheme.secondaryText, title: "All workouts", detail: "\(sessions.count)")
                }
                .buttonStyle(.pressable)
                historyDivider
                Button { sheet = .checkIns } label: {
                    ListRow(systemImage: "sun.max", color: AppTheme.secondaryText, title: "Past check-ins", detail: "\(athlete.checkIns.count)")
                }
                .buttonStyle(.pressable)
                historyDivider
                Button { sheet = .seasonReview } label: {
                    ListRow(systemImage: "flag.checkered", color: AppTheme.secondaryText, title: "Season review", detail: "Your season, PDF, recruiting")
                }
                .buttonStyle(.pressable)
            }
            .scheduleRowCard()
        }
    }

    /// ListRow's gap between its glyph column and its text (14, set by the shared row).
    private static let rowGap: CGFloat = Space.m

    /// A hairline that starts at the rows' text edge (glyph column 28 + the row's gap), never under the glyph.
    private var historyDivider: some View {
        Rectangle().fill(AppTheme.hairline).frame(height: 1).padding(.leading, 28 + Self.rowGap)
    }

    private func color(_ kind: WorkoutKind) -> Color {
        switch kind {
        case .afterPractice: ProgressColors.afterPractice
        case .mobility: ProgressColors.mobility
        default: ProgressColors.workout
        }
    }

    private func label(_ kind: WorkoutKind) -> String {
        switch kind {
        case .gym: "Gym workout"
        case .afterPractice: words.afterPractice
        case .mobility: "Stretching & mobility"
        case .travel: "No equipment"
        case .coach: "From your coach"
        }
    }
}

// MARK: - A day

/// One day, in the calendar's own words: what happened, what's coming, the
/// check-in. Never a plan on a past day.
struct DayDetailSheet: View {
    let athlete: Athlete
    let date: Date
    let items: [TrainingCalendar.Item]
    /// A result was saved or changed: the rows are read again.
    let onResult: () -> Void
    let onLogPractice: () -> Void

    @Environment(\.dismiss) private var dismiss
    /// N055: a game row opens that game's result form.
    @State private var gameToOpen: Competition?

    private var calendar: Calendar { .current }
    private var checkInOfDay: CheckIn? { athlete.checkIns.first(where: { calendar.isDate($0.date, inSameDayAs: date) }) }
    private var isFuture: Bool { calendar.startOfDay(for: date) > calendar.startOfDay(for: .now) }
    private var done: [TrainingCalendar.Item] { items.filter { $0.state != .planned } }
    private var coming: [TrainingCalendar.Item] { items.filter { $0.state == .planned } }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.xl) {
                    ScreenTitle(date.formatted(.dateTime.weekday(.wide).month(.wide).day()),
                                subtitle: calendar.isDateInToday(date) ? "Today" : isFuture ? "Coming up" : nil)
                    if items.isEmpty {
                        // N057: with a check-in below, "nothing" would be wrong; only the training is missing.
                        EmptyNote(systemImage: isFuture ? "moon" : "calendar",
                                  title: isFuture ? "Nothing on this day yet." : (checkInOfDay != nil ? "No training on this day." : "Nothing on this day."),
                                  detail: isFuture ? "Rest is part of the plan." : nil)
                    }
                    if !done.isEmpty {
                        group(isFuture ? "" : "What happened", done)
                    }
                    if !coming.isEmpty {
                        group(calendar.isDateInToday(date) ? "Still to come" : "Planned", coming)
                    }
                    if let checkIn = checkInOfDay {
                        row(TrainingCalendar.Item(kind: .off, state: .done, title: "Check-in", detail: checkInSummary(checkIn)), mark: false)
                    }
                    // A game day without practice offers the game's result (in its row), not a practice log (N055).
                    if !isFuture, !(items.contains { $0.kind == .game } && !items.contains { $0.kind == .practice }) {
                        Button { onLogPractice() } label: {
                            Label(PracticeLogStore.log(on: DayKey.of(date)) == nil ? "Log a practice" : "Edit this practice",
                                  systemImage: "square.and.pencil")
                        }
                        .buttonStyle(.secondary)
                    }
                }
                .pageMargins()
                .padding(.vertical, Space.l)
            }
            .appScreen()
            .sheetBar(onClose: { dismiss() })
            .sheet(item: $gameToOpen, onDismiss: onResult) { game in
                CompetitionResultForm(competition: game, existing: CompetitionStore.results()[game.id],
                                      family: AcademyContent.family(forSport: game.sportSlug), athlete: athlete)
            }
        }
        .presentationDetents([.medium, .large])
    }

    @ViewBuilder
    private func group(_ title: String, _ items: [TrainingCalendar.Item]) -> some View {
        VStack(alignment: .leading, spacing: Space.s) {
            if !title.isEmpty {
                Text(title).font(.footnote.weight(.medium)).foregroundStyle(AppTheme.secondaryText)
            }
            ForEach(items) { row($0, mark: true) }
        }
    }

    private func game(for item: TrainingCalendar.Item) -> Competition? {
        guard let id = item.gameID else { return nil }
        return athlete.competitions.first { $0.id == id }
    }

    @ViewBuilder
    private func row(_ item: TrainingCalendar.Item, mark: Bool) -> some View {
        // A game still ahead has no result to give.
        if let game = game(for: item), item.state == .done || calendar.isDateInToday(date) {
            Button { gameToOpen = game } label: { rowBody(item, mark: mark, openable: true) }
                .buttonStyle(.pressable)
        } else {
            rowBody(item, mark: mark, openable: false)
        }
    }

    private func rowBody(_ item: TrainingCalendar.Item, mark: Bool, openable: Bool) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s) {
            // The mark sits optically centred on the title's first line.
            Group {
                if mark {
                    CalendarMark(item: item, size: 12)
                } else {
                    Image(systemName: "sun.max").font(.footnote).foregroundStyle(AppTheme.secondaryText)
                        .accessibilityHidden(true)
                }
            }
            .frame(width: 16)
            .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + 5 }
            VStack(alignment: .leading, spacing: Space.xxs) {
                Text(item.title).scaledFont(size: 17, weight: .medium, relativeTo: .body).foregroundStyle(AppTheme.ink)
                if let detail = item.detail {
                    Text(detail).font(.subheadline).foregroundStyle(AppTheme.secondaryText).fixedSize(horizontal: false, vertical: true)
                }
                if item.resultMissing == true {
                    Text("Add result").font(.subheadline.weight(.semibold)).foregroundStyle(AppTheme.ink)
                }
            }
            Spacer(minLength: 0)
            if openable { Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(AppTheme.quietText) }
        }
        .cardStyle(padding: Layout.tile)
        .accessibilityElement(children: .combine)
    }

    private func checkInSummary(_ checkIn: CheckIn) -> String {
        var parts: [String] = []
        if let hours = checkIn.sleepHours { parts.append(tr("Sleep \(SleepMath.label(hours))")) }
        if let energy = CheckInOptions.nearest(Double(checkIn.energy), in: CheckInOptions.energy) { parts.append(tr("energy \(energy.title.lowercased())")) }
        if let soreness = CheckInOptions.nearest(Double(checkIn.soreness), in: CheckInOptions.soreness) { parts.append(tr("soreness \(soreness.title.lowercased())")) }
        return parts.joined(separator: " · ")
    }
}

// MARK: - Logging a practice

struct PracticeLogSheet: View {
    let athlete: Athlete
    let date: Date

    @Environment(\.dismiss) private var dismiss
    @State private var sportSlug: String
    @State private var showingPaywall = false
    @State private var draft: PracticeLogDraft
    /// The form as it opened: closing asks only when something changed.
    @State private var opened: PracticeLogDraft
    @State private var askSave = false
    @State private var existing: PracticeLog?
    @State private var showMore: Bool

    init(athlete: Athlete, date: Date) {
        self.athlete = athlete
        self.date = date
        let sport = athlete.activeSport?.sportSlug ?? athlete.sports.first?.sportSlug ?? ""
        _sportSlug = State(initialValue: sport)
        let log = PracticeLogStore.log(on: DayKey.of(date), sportSlug: sport)
        _existing = State(initialValue: log)
        let draft = Self.draft(for: log, date: date)
        _draft = State(initialValue: draft)
        _opened = State(initialValue: draft)
        _showMore = State(initialValue: log.map { $0.mood > 0 || $0.intent != nil || $0.enjoyment != nil || !$0.types.isEmpty || $0.note != nil } ?? false)
    }

    /// Only the schedule fills in minutes; nothing else is preset.
    private static func draft(for log: PracticeLog?, date: Date) -> PracticeLogDraft {
        let time = PracticeSchedule.time(on: date)
        return PracticeLogDraft(log: log, scheduledMinutes: time.map { max(15, $0.end - $0.start) })
    }

    private var hasUnsaved: Bool { draft != opened }

    /// A different sport's chip (B091): that sport's own log of the day is the one edited, deleted or started. With
    /// nothing logged for either, what was answered so far comes along: the wrong sport costs one tap, not the answers.
    private func switchSport(to slug: String) {
        guard slug != sportSlug else { return }
        sportSlug = slug
        let log = PracticeLogStore.log(on: DayKey.of(date), sportSlug: slug)
        let fresh = Self.draft(for: log, date: date)
        draft = existing == nil && log == nil ? draft.forAnotherSport : fresh
        opened = fresh
        existing = log
    }

    var body: some View {
        StepScaffold(
            title: SportLanguage.of(sportSlug).practiceDay,
            subtitle: date.formatted(.dateTime.weekday(.wide).month().day()),
            buttonEnabled: draft.canSave(over: existing),
            onClose: { if hasUnsaved { askSave = true } else { dismiss() } },
            onConfirm: save
        ) {
            if athlete.sports.count > 1 {
                WrapLayout(spacing: Space.xs) {
                    ForEach(athlete.sports, id: \.id) { sport in
                        Button { switchSport(to: sport.sportSlug) } label: {
                            Chip(allSportsBySlug[sport.sportSlug]?.name ?? sport.sportSlug, isSelected: sportSlug == sport.sportSlug)
                        }
                        .buttonStyle(.pressable)
                    }
                }
            }

            section(draft.minutes.map { tr("How long? \($0) min") } ?? tr("How long?")) {
                // V9: the app's round - / + (glass minus, charcoal plus), 15 min a step. Empty until the schedule or a tap says.
                HStack(spacing: Space.s) {
                    StepCircle(kind: .minus, label: "Decrease minutes") { draft.minutes = max(15, (draft.minutes ?? 75) - 15) }
                        .disabled((draft.minutes ?? 75) <= 15)
                    StepCircle(kind: .plus, label: "Increase minutes") { draft.minutes = min(300, (draft.minutes ?? 45) + 15) }
                        .disabled((draft.minutes ?? 0) >= 300)
                }
            }
            section("How hard?") { words(PracticeEffort.words, value: $draft.hard) }
            section("How did it go?") { words(Self.wentWords, value: $draft.went, canClear: true) }

            Button { withAnimation { showMore.toggle() } } label: {
                HStack {
                    Text("Add more").font(.headline)
                    Spacer()
                    Image(systemName: showMore ? "chevron.up" : "chevron.down").font(.footnote.weight(.semibold))
                }
                .foregroundStyle(AppTheme.ink)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.pressable)
            .accessibilityAddTraits(.isButton)

            if showMore { more }

            if let existing {
                Button("Delete this log", role: .destructive) {
                    PracticeLogStore.delete(existing)
                    dismiss()
                }
                .font(.headline)
                .foregroundStyle(AppTheme.danger)
                .frame(maxWidth: .infinity, minHeight: 44)
            }
        }
        .asksToSave($askSave, unsaved: hasUnsaved, canSave: draft.canSave(over: existing), save: save, leave: { dismiss() })
        .proFeature(isPresented: $showingPaywall, athlete: athlete, feature: .detailedTracking)
    }

    private static let wentWords = ["Badly", "Not so well", "OK", "Well", "Great"]

    /// Mood, kind, fun, what was practised, and (Pro) each part of the sport and a note.
    @ViewBuilder
    private var more: some View {
        section("Mood afterwards") {
            HStack(spacing: Space.xs) {
                ForEach(1...5, id: \.self) { value in
                    let faces = ["😣", "😕", "😐", "🙂", "😄"]
                    // Selected: a solid ring, the others faded.
                    let selected = draft.mood == value
                    Button { draft.mood = selected ? 0 : value } label: {
                        Text(faces[value - 1])
                            .scaledFont(size: 30, relativeTo: .largeTitle)
                            .opacity(selected ? 1 : 0.45)
                            .frame(maxWidth: .infinity, minHeight: 56)
                            .selectableSurface(selected, shape: RoundedRectangle(cornerRadius: AppTheme.controlCornerRadius, style: .continuous))
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.pressable)
                    .accessibilityLabel(tr("Mood \(value) of 5"))
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
        }
        section("What kind of practice?") {
            WrapLayout(spacing: Space.xs) {
                ForEach(PracticeIntent.keys, id: \.self) { key in
                    Button { draft.intent = draft.intent == key ? nil : key } label: { Chip(PracticeIntent.title(key), isSelected: draft.intent == key) }
                        .buttonStyle(.pressable)
                }
            }
        }
        section("Enjoyed it? (optional)") {
            WrapLayout(spacing: Space.xs) {
                ForEach([1, 2, 3], id: \.self) { value in
                    Button { draft.enjoyment = draft.enjoyment == value ? nil : value } label: {
                        Chip(value == 1 ? "Not much" : (value == 2 ? "It was OK" : "A lot"), isSelected: draft.enjoyment == value)
                    }
                    .buttonStyle(.pressable)
                }
            }
        }
        section("Worked on (optional)") {
            WrapLayout(spacing: Space.xs) {
                ForEach(SportPractice.types(for: sportSlug), id: \.self) { type in
                    Button {
                        if draft.types.contains(type) { draft.types.remove(type) } else { draft.types.insert(type) }
                    } label: { Chip(type, isSelected: draft.types.contains(type)) }
                        .buttonStyle(.pressable)
                }
            }
        }
        if ProAccess.isPro {
            details
        } else {
            Button { showingPaywall = true } label: {
                HStack {
                    Text(proTagged("Details")).font(.headline)
                    Spacer()
                    Image(systemName: "chevron.right").font(.footnote.weight(.semibold))
                }
                .foregroundStyle(AppTheme.ink)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.pressable)
        }
    }

    /// Detailed log (Pro): how each part of the sport went, and a note. Written back only when touched.
    @ViewBuilder
    private var details: some View {
        let components = SportPractice.components(for: sportSlug)
        section(components.title) {
            VStack(alignment: .leading, spacing: Space.m) {
                ForEach(components.items, id: \.self) { component in
                    VStack(alignment: .leading, spacing: Space.xs) {
                        Text(component).font(.subheadline.weight(.semibold)).foregroundStyle(AppTheme.ink)
                        HStack(spacing: Space.xs) {
                            ForEach(1...4, id: \.self) { value in
                                Button {
                                    draft.ratings[component] = draft.ratings[component] == value ? nil : value
                                } label: {
                                    Text(SportPractice.ratingWords[value - 1])
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(draft.ratings[component] == value ? AppTheme.onAccent : AppTheme.ink)
                                        .frame(maxWidth: .infinity, minHeight: 44)
                                        .background(draft.ratings[component] == value ? AppTheme.accent : AppTheme.glass, in: Capsule())
                                        .overlay { Capsule().strokeBorder(draft.ratings[component] == value ? Color.clear : AppTheme.glassEdge, lineWidth: 1) }
                                }
                                .buttonStyle(.pressable)
                                .accessibilityAddTraits(draft.ratings[component] == value ? .isSelected : [])
                            }
                        }
                    }
                }
            }
        }
        section("Note (optional)") {
            TextField("Anything to remember?", text: $draft.note, axis: .vertical)
                .lineLimit(2...4)
                .fieldSurface()
        }
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Text(title).font(.headline).foregroundStyle(AppTheme.ink)
            content()
        }
    }

    /// Five words for a 1 to 5 answer. Nothing is chosen beforehand; a tap on the pick again takes it back (`canClear`).
    private func words(_ options: [String], value: Binding<Int>, canClear: Bool = false) -> some View {
        WrapLayout(spacing: Space.xs) {
            ForEach(Array(options.enumerated()), id: \.offset) { index, word in
                let selected = value.wrappedValue == index + 1
                Button { value.wrappedValue = selected && canClear ? 0 : index + 1 } label: { Chip(word, isSelected: selected) }
                    .buttonStyle(.pressable)
                    .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
    }

    private func save() {
        guard draft.canSave(over: existing) else { return }
        PracticeLogStore.save(draft.log(over: existing, id: existing?.id ?? UUID().uuidString, day: DayKey.of(date), sportSlug: sportSlug,
                                         typeOrder: SportPractice.types(for: sportSlug)))
        dismiss()
    }
}
