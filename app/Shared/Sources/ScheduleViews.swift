import SwiftData
import SwiftUI

/// "Practice days" (F209, canon 3.6): the seven days at the top (tap = practice, each with its time), everything else one closed list with
/// its value on the right. Changes save at once. Connected calendars, one-time practices, exams, school hours and the
/// usual game time stay on this page, one tap down.
struct ScheduleSheet: View {
    let athlete: Athlete
    let onChanged: () -> Void

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var feeds = ScheduleStore.feeds
    @State private var imported = ScheduleStore.imported
    @State private var practiceDays = PracticeSchedule.weekdays
    @State private var examThisWeek = ScheduleStore.isManualExamWeek(.now)
    @State private var examNextWeek = ScheduleStore.isManualExamWeek(Calendar.current.date(byAdding: .day, value: 7, to: .now) ?? .now)
    @State private var addingCalendar = false
    @State private var showingPaywall = false
    @State private var feedPendingRemoval: CalendarFeed?
    @State private var refreshing = false
    @State private var extras = ExtraPractices.all
    @State private var addingTraining = false
    @AppStorage(GameTime.usualStartKey) private var gameStartMinutes = GameTime.defaultUsualMinutes
    @State private var practiceTimes = PracticeTimes.all
    /// The practice days were told (or a calendar has them): "no team practice" counts too.
    @State private var answered = PracticeSchedule.isSet
    @State private var editingDay: Int?
    @State private var subpage: Subpage?

    /// A row of the closed list, opened in place of the page (the sheets stay on this one view).
    enum Subpage: String, Identifiable {
        case calendars, oneTime, exams, school, gameTime, coming
        var id: String { rawValue }
    }

    private var calendar: Calendar { .current }
    private var nextWeek: Date { calendar.date(byAdding: .day, value: 7, to: .now) ?? .now }

    private var upcoming: [ScheduleEvent] {
        let today = calendar.startOfDay(for: .now)
        return imported.events.filter { $0.start >= today && $0.kind != .other }.prefix(8).map { $0 }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                // Page rhythm: title block → first section 24, sections 32 apart.
                VStack(alignment: .leading, spacing: Space.xl) {
                    if let subpage {
                        Button { self.subpage = nil } label: {
                            Label("Practice days", systemImage: "chevron.left")
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(AppTheme.secondaryText)
                                .frame(minHeight: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.pressable)
                        subpageContent(subpage)
                    } else {
                        header
                        daysStrip
                        dayRows
                        closedList
                    }
                }
                .pageMargins()
                .padding(.top, Space.xs)
                .padding(.bottom, Space.xl)
                .containerRelativeFrame(.horizontal)
            }
            .scrollIndicators(.hidden)
            .appScreen()
            .sheetBar(onClose: { dismiss() })
            .proFeature(isPresented: $showingPaywall, athlete: athlete, feature: .moreCalendars, onUnlocked: { addingCalendar = true })
            .sheet(isPresented: $addingCalendar) {
                AddCalendarSheet(sportName: AthleteStats.sportName(athlete), sport: athlete.activeSport?.sportSlug, words: words) { feed, events in
                    feeds.append(feed)
                    ScheduleStore.feeds = feeds
                    imported.byFeed[feed.id] = events
                    imported.fetchedAt = .now
                    ScheduleStore.imported = imported
                    CalendarSync.applyGames(imported, athlete: athlete, context: modelContext)
                    addingCalendar = false
                    onChanged()
                }
            }
            .sheet(isPresented: $addingTraining, onDismiss: { extras = ExtraPractices.all }) {
                ExtraPracticeSheet { onChanged() }
            }
            .sheet(item: Binding(get: { editingDay.map { DayID(weekday: $0) } }, set: { editingDay = $0?.weekday })) { day in
                PracticeDaySheet(weekday: day.weekday, time: practiceTimes[day.weekday], kind: practiceKinds[day.weekday],
                                 words: words, otherDays: practiceDays.subtracting([day.weekday])) { time, kind, forAll in
                    var times = practiceTimes
                    if let time { times[day.weekday] = time } else { times[day.weekday] = nil }
                    if forAll, let time { for other in practiceDays { times[other] = time } }
                    practiceTimes = times
                    PracticeTimes.all = times
                    if let kind { practiceKinds[day.weekday] = kind; PracticeSchedule.kinds = practiceKinds }
                    onChanged()
                }
            }
            .confirmationDialog(
                "Disconnect this calendar?", isPresented: Binding(
                    get: { feedPendingRemoval != nil }, set: { if !$0 { feedPendingRemoval = nil } }
                ), titleVisibility: .visible
            ) {
                Button("Disconnect", role: .destructive) {
                    if let feed = feedPendingRemoval { remove(feed) }
                    feedPendingRemoval = nil
                }
                Button("Cancel", role: .cancel) { feedPendingRemoval = nil }
            } message: {
                Text("Its upcoming games, practices and exams are removed from your plan. Games you added yourself stay.")
            }
        }
    }

    // MARK: - Header

    struct DayID: Identifiable { let weekday: Int; var id: Int { weekday } }

    /// "When do you practice?" — the sport's own word for it.
    private var header: some View {
        let sport = AthleteStats.sportName(athlete)
        let question = !words.team && !sport.isEmpty ? tr("When do you train for \(sport.inSentence)?")
            : words.practice == "practice" ? "When do you practice?" : tr("When is your \(words.practice)?")
        return ScreenTitle(question, subtitle: "Your workouts fit around it.")
    }

    /// M T W T F S S: a tap switches a day on or off, saved at once.
    private var daysStrip: some View {
        let symbols = calendar.veryShortWeekdaySymbols
        return HStack(spacing: Space.xs) {
            ForEach([2, 3, 4, 5, 6, 7, 1], id: \.self) { weekday in
                let on = practiceDays.contains(weekday)
                Button {
                    var days = practiceDays
                    if on { days.remove(weekday) } else { days.insert(weekday) }
                    PracticeSchedule.weekdays = days
                    practiceDays = days
                    answered = true
                    onChanged()
                } label: {
                    Text(symbols[weekday - 1])
                        .font(.subheadline.weight(on ? .semibold : .regular))
                        .foregroundStyle(on ? AppTheme.onAccent : AppTheme.ink)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(on ? AppTheme.accent : AppTheme.glass, in: Capsule())
                        .overlay { Capsule().strokeBorder(on ? Color.clear : AppTheme.glassEdge, lineWidth: 1) }
                        .contentShape(Capsule())
                }
                .buttonStyle(.pressable)
                .accessibilityLabel(calendar.weekdaySymbols[weekday - 1])
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
    }

    /// Each picked day: its time (or "Add time"); a tap opens the day. Practice kinds live there.
    @ViewBuilder private var dayRows: some View {
        let picked = [2, 3, 4, 5, 6, 7, 1].filter(practiceDays.contains)
        if !picked.isEmpty {
            VStack(spacing: 0) {
                ForEach(Array(picked.enumerated()), id: \.element) { index, weekday in
                    if index > 0 { Divider().overlay(AppTheme.hairline) }
                    Button { editingDay = weekday } label: {
                        HStack(spacing: Space.s) {
                            Text(calendar.shortWeekdaySymbols[weekday - 1])
                                .font(.body.weight(.medium))
                                .foregroundStyle(AppTheme.ink)
                                .frame(width: 56, alignment: .leading)
                            Text(practiceTimes[weekday]?.label ?? tr("Add time"))
                                .font(.body)
                                .foregroundStyle(practiceTimes[weekday] == nil ? AppTheme.secondaryText : AppTheme.ink)
                            if let kind = words.kind(named: practiceKinds[weekday]) ?? words.kinds.first, words.hasKinds || kind != words.kinds.first {
                                Text(verbatim: "· \(AppLanguage.t(kind.name))").font(.subheadline).foregroundStyle(AppTheme.secondaryText)
                            }
                            Spacer(minLength: 0)
                            Image(systemName: "chevron.right").font(.footnote.weight(.medium)).foregroundStyle(AppTheme.secondaryText)
                        }
                        .frame(minHeight: 52)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.pressable)
                }
            }
            .scheduleRowCard()
        }
        // Also before the first day is picked: "none" is an answer, and it is asked only until it is given.
        if !picked.isEmpty || !answered {
            Button("I have no team practice") {
                PracticeSchedule.weekdays = []
                practiceDays = []
                answered = true
                onChanged()
            }
            .font(.subheadline.weight(.medium))
            .foregroundStyle(AppTheme.secondaryText)
            .frame(minHeight: 44)
        }
    }

    // MARK: Closed list

    private var needsUsualGameTime: Bool {
        let today = calendar.startOfDay(for: .now)
        func unknown(_ date: Date) -> Bool {
            let parts = calendar.dateComponents([.hour, .minute], from: date)
            return (parts.hour ?? 0) == 0 && (parts.minute ?? 0) == 0
        }
        return athlete.competitions.contains { $0.date >= today && unknown($0.date) }
            || imported.events.contains { $0.kind == .game && !$0.cancelled && $0.start >= today && $0.allDay }
    }

    private var closedList: some View {
        let comingExtras = extras.filter { $0.day >= DayKey.of(.now, calendar: calendar) }.count
        let examsText: String = examThisWeek ? tr("This week") : (examNextWeek ? tr("Next week") : tr("None"))
        let schoolSet = !SchoolHours.ends.isEmpty
        var rows: [(Subpage, String, String)] = [
            (.calendars, "Team calendar", feeds.isEmpty ? tr("Connect") : tr("\(feeds.count) connected")),
            (.oneTime, "One-time practice", comingExtras == 0 ? tr("Add") : "\(comingExtras)"),
            (.exams, "Exams", examsText),
            (.school, "School ends", schoolSet ? tr("Set") : tr("Add")),
        ]
        if needsUsualGameTime { rows.append((.gameTime, "Usual game time", gameStartLabel)) }
        if !upcoming.isEmpty { rows.append((.coming, "Coming from your calendar", "\(upcoming.count)")) }
        return VStack(spacing: 0) {
            ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                if index > 0 { Divider().overlay(AppTheme.hairline) }
                Button { subpage = row.0 } label: {
                    HStack(spacing: Space.s) {
                        Text(row.1).font(.body.weight(.medium)).foregroundStyle(AppTheme.ink)
                        Spacer(minLength: Space.xs)
                        Text(row.2).font(.subheadline).foregroundStyle(AppTheme.secondaryText)
                        Image(systemName: "chevron.right").font(.footnote.weight(.medium)).foregroundStyle(AppTheme.secondaryText)
                    }
                    .frame(minHeight: 52)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.pressable)
            }
        }
        .scheduleRowCard()
    }

    private var gameStartLabel: String {
        (calendar.date(bySettingHour: gameStartMinutes / 60, minute: gameStartMinutes % 60, second: 0, of: .now) ?? .now)
            .formatted(date: .omitted, time: .shortened)
    }

    @ViewBuilder private func subpageContent(_ page: Subpage) -> some View {
        switch page {
        case .calendars: calendarsSection
        case .oneTime: extraTrainingSection
        case .exams: examsSection
        case .school: SchoolHoursSection(onChanged: onChanged)
        case .gameTime: gameTimeSection
        case .coming: upcomingSection
        }
    }

    // MARK: - Calendars

    private var calendarsSection: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            SectionHeader("Team & school calendars", subtitle: "Games, practices and exams come in by themselves and stay up to date.")
            ForEach(feeds) { feed in
                feedRow(feed)
            }
            // One calendar is free; school + club + more is Pro.
            let canAdd = ProGate.canAddCalendar(isPro: ProAccess.isPro, calendarCount: feeds.count)
            Button { if canAdd { addingCalendar = true } else { showingPaywall = true } } label: {
                // "Pro" stands there before the tap (K16).
                Label(feeds.isEmpty ? "Connect a calendar" : (canAdd ? "Connect another calendar" : "Connect another calendar · Pro"),
                      systemImage: "link.badge.plus")
            }
            .buttonStyle(.primary)
            if !feeds.isEmpty {
                Button {
                    refreshing = true
                    Task {
                        await CalendarSync.refresh(athlete: athlete, context: modelContext, force: true)
                        imported = ScheduleStore.imported
                        refreshing = false
                        onChanged()
                    }
                } label: {
                    Label(refreshing ? "Updating…" : "Update now", systemImage: "arrow.clockwise")
                }
                .buttonStyle(.secondary)
                .disabled(refreshing)
            }
        }
    }

    private func feedRow(_ feed: CalendarFeed) -> some View {
        let events = (imported.byFeed[feed.id] ?? []).filter { !$0.cancelled }
        let parts = ScheduleCounts.lines(events, words)
        return HStack(spacing: Self.rowGap) {
            // V9: the glyph stands on its own, no tinted tile (ListRow's glyph column).
            Image(systemName: feed.role == .team ? "sportscourt" : "graduationcap")
                .font(.system(size: 19, weight: .regular))
                .foregroundStyle(AppTheme.secondaryText)
                .frame(width: 28)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Space.xxs) {
                Text(feed.name)
                    .scaledFont(size: 17, weight: .medium, relativeTo: .body)
                    .foregroundStyle(AppTheme.ink)
                Text(parts.isEmpty ? "Nothing found yet in the next months" : parts.joined(separator: " · "))
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryText)
                if let fetched = imported.fetchedAt {
                    Text(tr("Updated \(fetched.formatted(.relative(presentation: .named)))"))
                        .font(.caption)
                        .foregroundStyle(AppTheme.quietText)
                }
            }
            Spacer(minLength: 0)
            Button { feedPendingRemoval = feed } label: {
                Image(systemName: "trash")
                    .font(.system(size: 16, weight: .regular))
                    .foregroundStyle(AppTheme.danger)
                    .frame(width: 44, height: 44)
                    .background(AppTheme.glass, in: Circle())
                    .overlay { Circle().strokeBorder(AppTheme.glassEdge, lineWidth: 1) }
            }
            .buttonStyle(.pressable)
            .accessibilityLabel(tr("Disconnect \(feed.name)"))
        }
        .cardStyle(padding: Layout.tile)
    }

    /// ListRow's gap between its glyph column and its text (14, set by the shared row): rows built here match it.
    fileprivate static let rowGap: CGFloat = Space.m

    private func remove(_ feed: CalendarFeed) {
        feeds.removeAll { $0.id == feed.id }
        ScheduleStore.feeds = feeds
        imported.byFeed[feed.id] = nil
        ScheduleStore.imported = imported
        CalendarSync.applyGames(imported, athlete: athlete, context: modelContext)
        onChanged()
    }

    // MARK: - Practice

    /// The sport's own words (`SportLanguage`).
    private var words: SportLanguage { SportLanguage.of(athlete.activeSport?.sportSlug, format: athlete.activeSport?.formatSlug) }
    @State private var practiceKinds = PracticeSchedule.kinds

    // MARK: - Extra trainings

    /// One-off team sessions (a weekend training, a camp day): each counts
    /// as a practice day, so the gym workout moves off it.
    private var extraTrainingSection: some View {
        let today = DayKey.of(.now, calendar: calendar)
        let coming = extras.filter { $0.day >= today }
        return VStack(alignment: .leading, spacing: Space.s) {
            SectionHeader("One-time practice", subtitle: "It counts as a practice day.")
            if !coming.isEmpty {
                VStack(spacing: 0) {
                    ForEach(Array(coming.enumerated()), id: \.element.id) { index, extra in
                        HStack(spacing: Space.s) {
                            VStack(alignment: .leading, spacing: Space.xxs) {
                                Text(extra.title)
                                    .scaledFont(size: 17, weight: .medium, relativeTo: .body)
                                    .foregroundStyle(AppTheme.ink)
                                Text([dayLabel(extra.day), extra.time?.label].compactMap { $0 }.joined(separator: " · "))
                                    .font(.subheadline)
                                    .foregroundStyle(AppTheme.secondaryText)
                            }
                            Spacer(minLength: 0)
                            Button {
                                ExtraPractices.all = ExtraPractices.all.filter { $0.id != extra.id }
                                extras = ExtraPractices.all
                                onChanged()
                            } label: {
                                Image(systemName: "trash")
                                    .foregroundStyle(AppTheme.secondaryText)
                                    .frame(width: 44, height: 44)
                            }
                            .buttonStyle(.pressable)
                            .accessibilityLabel(tr("Remove \(extra.title)"))
                        }
                        .frame(minHeight: 56)
                        if index < coming.count - 1 { Divider().overlay(AppTheme.hairline) }
                    }
                }
                .scheduleRowCard()
            }
            Button { addingTraining = true } label: { Label("Add a practice", systemImage: "plus") }
                .buttonStyle(.secondary)
        }
    }

    /// "2026-11-21" → "Sat, Nov 21".
    private func dayLabel(_ key: String) -> String {
        let parts = key.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3, let date = calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2])) else { return key }
        return date.formatted(.dateTime.weekday(.abbreviated).month().day())
    }

    // MARK: - Game time

    /// Games from a calendar without a clock time (and games added by hand)
    /// start at this time: Home's game day and the reminders count from it.
    private var gameTimeSection: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            SectionHeader("Usual game start", subtitle: "Used when a game has no time of its own.")
            DatePicker("Usual game start", selection: gameStartBinding, displayedComponents: .hourAndMinute)
                .scaledFont(size: 17, weight: .medium, relativeTo: .body)
                .foregroundStyle(AppTheme.ink)
                .tint(AppTheme.accent)
                .frame(minHeight: 56)
                .scheduleRowCard()
                .onChange(of: gameStartMinutes) { onChanged() }
        }
    }

    private var gameStartBinding: Binding<Date> {
        Binding(
            get: {
                calendar.date(bySettingHour: gameStartMinutes / 60, minute: gameStartMinutes % 60, second: 0, of: .now) ?? .now
            },
            set: { date in
                let parts = calendar.dateComponents([.hour, .minute], from: date)
                gameStartMinutes = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
            }
        )
    }

    // MARK: - Exams

    private var examsSection: some View {
        let calendarExams = imported.events.filter { $0.kind == .exam && !$0.cancelled && $0.start >= calendar.startOfDay(for: .now) }
        return VStack(alignment: .leading, spacing: Space.s) {
            SectionHeader("Exams", subtitle: "Exam weeks get at most two shorter gym sessions, so you keep your strength and still have time to study and sleep.")
            // Both weeks in one list card: one switch per row, the divider at the text's edge.
            VStack(spacing: 0) {
                examToggle("Exams this week", isOn: $examThisWeek, week: .now)
                Divider().overlay(AppTheme.hairline)
                examToggle("Exams next week", isOn: $examNextWeek, week: nextWeek)
            }
            .scheduleRowCard()
            if !calendarExams.isEmpty {
                VStack(alignment: .leading, spacing: Space.xs) {
                    Text("From your school calendar")
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(AppTheme.secondaryText)
                    ForEach(calendarExams.prefix(4)) { exam in
                        Label("\(exam.title) · \(exam.start.formatted(.dateTime.weekday(.abbreviated).month().day()))", systemImage: "book.closed.fill")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.ink)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .cardStyle()
            }
        }
    }

    private func examToggle(_ title: String, isOn: Binding<Bool>, week: Date) -> some View {
        Toggle(isOn: Binding(
            get: { isOn.wrappedValue },
            set: { value in
                isOn.wrappedValue = value
                ScheduleStore.setManualExamWeek(week, value)
                onChanged()
            }
        )) {
            Text(title)
                .scaledFont(size: 17, weight: .medium, relativeTo: .body)
                .foregroundStyle(AppTheme.ink)
        }
        .tint(AppTheme.controlOn)
        .frame(minHeight: 56)
    }

    // MARK: - Coming up

    private var upcomingSection: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            SectionHeader("Coming up from your calendars")
            VStack(spacing: 0) {
                ForEach(Array(upcoming.enumerated()), id: \.element.id) { index, event in
                    ScheduleEventRow(event: event, sport: athlete.activeSport?.sportSlug, words: words)
                    if index < upcoming.count - 1 {
                        // The divider starts at the text, never under the glyph.
                        Divider().overlay(AppTheme.hairline).padding(.leading, 28 + Space.s)
                    }
                }
            }
            .scheduleRowCard()
        }
    }
}

/// One calendar event: what it is, when, and away or cancelled. The marks are the week's own.
struct ScheduleEventRow: View {
    let event: ScheduleEvent
    let sport: String?
    let words: SportLanguage

    private var icon: String {
        switch event.kind {
        case .game: "trophy"
        case .practice: SportIcon.name(for: sport ?? "")
        case .exam: "book.closed.fill"
        case .other: "calendar"
        }
    }

    private var when: String {
        event.allDay
            ? event.start.formatted(.dateTime.weekday(.wide).month().day())
            : event.start.formatted(.dateTime.weekday(.wide).month().day().hour().minute())
    }

    var body: some View {
        HStack(spacing: Space.s) {
            // V9: a plain glyph, no tinted tile.
            Image(systemName: icon)
                .font(.system(size: 19, weight: .regular))
                .foregroundStyle(event.cancelled ? AppTheme.quietText : AppTheme.secondaryText)
                .frame(width: 28)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Space.xxs) {
                Text(event.title)
                    .scaledFont(size: 17, weight: .medium, relativeTo: .body)
                    .foregroundStyle(event.cancelled ? AppTheme.secondaryText : AppTheme.ink)
                    .strikethrough(event.cancelled)
                Text(when)
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryText)
            }
            Spacer(minLength: 0)
            if event.cancelled {
                Tag("Cancelled", color: AppTheme.danger)
            } else if event.kind == .game, event.isAway, words.hasAway {
                Tag("Away", color: AppTheme.orange)
            }
        }
        .padding(.vertical, Space.xs)
        .frame(minHeight: 56)
    }
}

extension View {
    /// A list card of rows (schedule, school hours, history): glass, 16 at the sides, the rows set their own 56 pt
    /// height, so a one-row card and a many-row card look the same.
    func scheduleRowCard() -> some View {
        padding(.horizontal, Layout.tile)
            .padding(.vertical, Space.xxs)
            .glassSurface()
    }
}

/// Counts as short lines, from `ScheduleCountWords` (B168).
enum ScheduleCounts {
    static func lines(_ events: [ScheduleEvent], _ language: SportLanguage) -> [String] {
        let live = events.filter { !$0.cancelled }
        let games = live.filter { $0.kind == .game }
        return ScheduleCountWords.lines(games: games.count, away: games.filter(\.isAway).count,
                                        practices: live.filter { $0.kind == .practice }.count,
                                        exams: live.filter { $0.kind == .exam }.count, language: language)
    }
}

/// Connect a calendar: the phone first, a link second (F213). Page 1 asks one question; page 2 lists the calendars on
/// the phone; the result shows what was found with the next three events. "I have a link" opens the app-by-app steps.
struct AddCalendarSheet: View {
    let sportName: String
    /// Whose mark and words the calendar's events get.
    let sport: String?
    let words: SportLanguage
    /// The question was asked where the sheet was opened (the setup's week): straight to the calendars on the phone.
    var startsOnPhone = false
    let onAdd: (CalendarFeed, [ScheduleEvent]) -> Void

    @Environment(\.dismiss) private var dismiss
    enum Mode { case ask, phone, link }
    @State private var mode: Mode
    @State private var role: CalendarFeed.Role = .team
    @State private var link = ""
    @State private var checking = false
    /// The read that is running: an older one never overwrites what came after it, or after "back".
    @State private var reading: UUID?
    @State private var found: [ScheduleEvent]?
    /// The calendar that was checked: its events carry its id.
    @State private var checkedFeed: CalendarFeed?
    @State private var errorMessage: String?
    @State private var openGuide: Guide?
    /// Calendars on this phone (nil: not looked yet).
    @State private var phoneChoices: [PhoneCalendars.Choice]?
    @State private var phoneDenied = false
    /// What is in each of them, so the team's is found without opening one after the other.
    @State private var phoneHolds: [String: String] = [:]
    @Environment(\.openURL) private var openURL

    enum Guide: String, CaseIterable, Identifiable {
        case teamSnap, gameChanger, sportsEngine, school, google, apple, hudl
        var id: String { rawValue }
        var title: String {
            switch self {
            case .teamSnap: "TeamSnap"
            case .gameChanger: "GameChanger"
            case .sportsEngine: "SportsEngine"
            case .school: "School or league website"
            case .google: "Google Calendar"
            case .apple: "Apple Calendar (iCloud)"
            case .hudl: "Hudl"
            }
        }
        var steps: [String] {
            switch self {
            case .teamSnap: [
                "Open TeamSnap and go to your team's Schedule.",
                "Tap the share or export button and choose \"Sync to calendar\" / \"Subscribe\".",
                "Copy the calendar link (it starts with webcal:// or https://) and paste it here.",
            ]
            case .gameChanger: [
                "Open GameChanger and go to your team's Schedule.",
                "Look for \"Sync\" or \"Subscribe to calendar\" — it gives a calendar link.",
                "Copy that link and paste it here. New games and changes come in by themselves.",
            ]
            case .sportsEngine: [
                "Open your team's page in SportsEngine (app or website) and go to Schedule.",
                "Tap \"Subscribe\" or \"Sync calendar\" and copy the iCal / webcal link.",
                "Paste it here.",
            ]
            case .school: [
                "Most school and league athletics sites (rSchoolToday, ArbiterLive, MaxPreps, school websites) have a calendar with a \"Subscribe\", \"iCal\" or \"Sync\" button.",
                "Copy the link it gives (it ends in .ics or starts with webcal://).",
                "Paste it here as your team or school calendar.",
            ]
            case .hudl: [
                "Hudl doesn't publish a calendar link, so it can't be connected.",
                "If your team also uses TeamSnap, GameChanger, SportsEngine or a school calendar, connect that instead.",
                "Otherwise add games by hand: the trophy on Home → Add a game.",
            ]
            case .google: [
                "On a computer, open calendar.google.com and point at the team or school calendar.",
                "Click ⋮ → Settings and sharing, scroll to \"Integrate calendar\".",
                "Copy \"Secret address in iCal format\" (ends in .ics) and paste it here.",
            ]
            case .apple: [
                "In the Calendar app, tap Calendars and the ⓘ next to the team or school calendar.",
                "Turn on \"Public Calendar\" and tap \"Share Link…\" → Copy.",
                "Paste the link (it starts with webcal://) here.",
            ]
            }
        }
    }

    init(sportName: String, sport: String?, words: SportLanguage, startsOnPhone: Bool = false, onAdd: @escaping (CalendarFeed, [ScheduleEvent]) -> Void) {
        self.sportName = sportName
        self.sport = sport
        self.words = words
        self.startsOnPhone = startsOnPhone
        self.onAdd = onAdd
        _mode = State(initialValue: startsOnPhone ? .phone : .ask)
    }

    private var firstMode: Mode { startsOnPhone ? .phone : .ask }

    private func feedName(_ role: CalendarFeed.Role) -> String { role == .team ? (sportName.isEmpty ? "Team calendar" : tr("\(sportName) team")) : "School calendar" }

    /// More games and practices than exams: a team's calendar.
    private static func looksLikeTeam(_ events: [ScheduleEvent]) -> Bool {
        let live = events.filter { !$0.cancelled }
        let team = live.filter { $0.kind == .game || $0.kind == .practice }.count
        return team > 0 && team >= live.filter { $0.kind == .exam }.count
    }

    private var title: String {
        if found != nil { return "Is this your calendar?" }
        switch mode {
        case .ask: return "Is your schedule on this phone?"
        case .phone: return "Calendars on this phone"
        case .link: return "Which app is it in?"
        }
    }

    private var subtitle: String? {
        if found != nil { return nil }
        switch mode {
        case .ask: return "TeamSnap, school and Google often are. We only read it."
        case .phone: return "Pick your team's or school's. We only read it — nothing is ever changed or shared."
        case .link: return "Pick the app, follow its steps, then paste the link. We only read it — nothing is ever changed or shared."
        }
    }

    private var buttonTitle: String {
        if found != nil, checking { return "Checking…" }
        if found != nil { return (found ?? []).isEmpty ? "Try another" : "Use this calendar" }
        switch mode {
        case .ask: return "Look on this phone"
        case .phone: return "Pick a calendar above"
        case .link: return checking ? "Checking…" : "Check the link"
        }
    }

    private var buttonEnabled: Bool {
        if found != nil { return !checking }
        switch mode {
        case .ask: return true
        case .phone: return false
        case .link: return !checking && CalendarFeed.normalizedURL(link) != nil
        }
    }

    var body: some View {
        StepScaffold(
            title: title,
            subtitle: subtitle,
            buttonTitle: buttonTitle,
            buttonEnabled: buttonEnabled,
            onBack: mode == firstMode && found == nil ? nil : { back() },
            onClose: { dismiss() },
            onContinue: { primary() }
        ) {
            if let found {
                foundSummary(found)
            } else {
                switch mode {
                case .ask: askPage
                case .phone: phonePage
                case .link: linkPage
                }
            }
            if let errorMessage {
                Label(errorMessage, systemImage: "exclamationmark.circle")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.danger)
            }
        }
        .task { if mode == .phone, phoneChoices == nil { lookOnPhone() } }
    }

    private func back() {
        reading = nil
        checking = false
        if found != nil {
            found = nil
            checkedFeed = nil
        } else {
            mode = firstMode
            if mode == .phone, phoneChoices == nil { lookOnPhone() }
        }
        errorMessage = nil
    }

    private func primary() {
        if let found {
            if let checkedFeed, !found.isEmpty { onAdd(checkedFeed, found) } else { back() }
            return
        }
        switch mode {
        case .ask: mode = .phone; lookOnPhone()
        case .phone: break
        case .link: check()
        }
    }

    // MARK: Pages

    private var askPage: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Image(systemName: "iphone.gen3")
                .font(.system(size: 44, weight: .ultraLight))
                .foregroundStyle(AppTheme.ink)
                .accessibilityHidden(true)
            Button("I have a link") { mode = .link }
                .font(.subheadline.weight(.medium))
                .foregroundStyle(AppTheme.secondaryText)
                .frame(minHeight: 44)
        }
    }

    /// The quickest way in: a team or school calendar that already syncs to this phone.
    @ViewBuilder
    private var phonePage: some View {
        #if os(iOS)
        VStack(alignment: .leading, spacing: Space.s) {
            if checking { ProgressView().frame(maxWidth: .infinity) }
            if let choices = phoneChoices {
                if choices.isEmpty {
                    Text(phoneDenied ? "ATHLE can't read your calendars. Allow it in Settings → ATHLE → Calendars, or use a link."
                                     : "No calendars on this phone yet. Use a link instead.")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                    if phoneDenied {
                        Button("Open Settings") {
                            if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                        }
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(AppTheme.ink)
                        .frame(minHeight: 44)
                    }
                }
                ForEach(choices) { choice in
                    Button { pickPhone(choice) } label: {
                        OptionRow(title: choice.title, subtitle: phoneHolds[choice.id] ?? (choice.account.isEmpty ? "On this phone" : choice.account),
                                  systemImage: "calendar", isSelected: checkedFeed?.url == PhoneCalendars.prefix + choice.id)
                    }
                    .buttonStyle(.pressable)
                }
            } else {
                ProgressView().frame(maxWidth: .infinity)
            }
            Button("I have a link") { mode = .link }
                .font(.subheadline.weight(.medium))
                .foregroundStyle(AppTheme.secondaryText)
                .frame(minHeight: 44)
        }
        #endif
    }

    private var linkPage: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            // One list card of apps; each opens its steps in place.
            VStack(spacing: 0) {
                ForEach(Array(Guide.allCases.enumerated()), id: \.element) { index, guide in
                    if index > 0 { Divider().overlay(AppTheme.hairline) }
                    guideCard(guide)
                }
            }
            .scheduleRowCard()
            Text("Paste the link")
                .font(.headline)
                .foregroundStyle(AppTheme.ink)
                .padding(.top, Space.xs)
            TextField("Calendar link", text: $link)
                #if os(iOS)
                .keyboardType(.URL)
                .textInputAutocapitalization(.never)
                #endif
                .autocorrectionDisabled()
                .font(.body)
                .fieldSurface()
                .onChange(of: link) { found = nil; errorMessage = nil }
            Button("Look on this phone instead") { mode = .phone; if phoneChoices == nil { lookOnPhone() } }
                .font(.subheadline.weight(.medium))
                .foregroundStyle(AppTheme.secondaryText)
                .frame(minHeight: 44)
        }
    }

    // MARK: Phone

    private func lookOnPhone() {
        Task {
            let allowed = await PhoneCalendars.requestAccess()
            phoneDenied = !allowed
            guard allowed else { phoneChoices = []; return }
            // The ones with games and practices first: a phone often has ten calendars, and only one is the team's.
            var holds: [String: String] = [:], counts: [String: Int] = [:]
            let choices = PhoneCalendars.choices(), today = Calendar.current.startOfDay(for: .now)
            for choice in choices {
                let feed = CalendarFeed(url: PhoneCalendars.prefix + choice.id, name: choice.title, role: .team)
                let coming = ((try? PhoneCalendars.events(for: feed)) ?? []).filter { !$0.cancelled && $0.start >= today }
                let sport = coming.filter { $0.kind == .game || $0.kind == .practice }
                guard !sport.isEmpty else { continue }
                counts[choice.id] = sport.count
                holds[choice.id] = ScheduleCounts.lines(sport, words).joined(separator: " · ")
                await Task.yield()
            }
            phoneHolds = holds
            phoneChoices = choices.filter { counts[$0.id] != nil }.sorted { (counts[$0.id] ?? 0) > (counts[$1.id] ?? 0) } + choices.filter { counts[$0.id] == nil }
        }
    }

    private func pickPhone(_ choice: PhoneCalendars.Choice) {
        link = ""
        read(CalendarFeed(url: PhoneCalendars.prefix + choice.id, name: choice.title, role: .team), guesses: true,
             failure: "That calendar couldn't be read. Try another one, or use a link.")
    }

    /// Reads a calendar. Its role decides what the events mean (a "test" is an exam only on a school calendar, and a
    /// school's calendar brings no games), so a guessed or changed role reads the same calendar again with it (B162).
    private func read(_ feed: CalendarFeed, guesses: Bool, failure: String) {
        let run = UUID()
        reading = run
        checking = true
        errorMessage = nil
        Task {
            do {
                var picked = feed
                var events = try await picked.fetchEvents()
                if guesses, !Self.looksLikeTeam(events) {
                    var school = feed
                    school.role = .school
                    let schoolEvents = try await school.fetchEvents()
                    if schoolEvents.contains(where: { $0.kind == .exam && !$0.cancelled }) {
                        picked = school
                        events = schoolEvents
                    }
                }
                if !PhoneCalendars.isPhone(picked) { picked.name = feedName(picked.role) }
                guard reading == run else { return }
                role = picked.role
                found = events
                checkedFeed = picked
            } catch {
                guard reading == run else { return }
                errorMessage = failure
            }
            checking = false
        }
    }

    // MARK: Result

    private func foundSummary(_ events: [ScheduleEvent]) -> some View {
        let lines = ScheduleCounts.lines(events, words)
        let today = Calendar.current.startOfDay(for: .now)
        let next = events.filter { !$0.cancelled && $0.start >= today && $0.kind != .other }.sorted { $0.start < $1.start }.prefix(3)
        return VStack(alignment: .leading, spacing: Space.s) {
            VStack(alignment: .leading, spacing: Space.xs) {
                Label(lines.isEmpty ? "Nothing coming up in this calendar." : "Found in the next months:", systemImage: lines.isEmpty ? "tray" : "checkmark.circle.fill")
                    .font(.headline)
                    .foregroundStyle(lines.isEmpty ? AppTheme.ink : AppTheme.green)
                ForEach(lines, id: \.self) { line in
                    Text("• \(line)")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.ink)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .cardStyle()
            if !next.isEmpty {
                Text("Next up").font(.footnote.weight(.medium)).foregroundStyle(AppTheme.secondaryText)
                VStack(spacing: 0) {
                    ForEach(Array(next.enumerated()), id: \.element.id) { index, event in
                        ScheduleEventRow(event: event, sport: sport, words: words)
                        if index < next.count - 1 { Divider().overlay(AppTheme.hairline).padding(.leading, 28 + Space.s) }
                    }
                }
                .scheduleRowCard()
            }
            if !events.isEmpty {
                // Guessed from what is in it; one tap changes it and reads it again.
                VStack(alignment: .leading, spacing: Space.xs) {
                    Text("This is my").font(.footnote.weight(.medium)).foregroundStyle(AppTheme.secondaryText)
                    HStack(spacing: Space.xs) {
                        roleButton("Team calendar", .team)
                        roleButton("School calendar", .school)
                    }
                }
            }
        }
    }

    private func roleButton(_ title: String, _ value: CalendarFeed.Role) -> some View {
        Button {
            guard value != role, var feed = checkedFeed else { return }
            feed.role = value
            read(feed, guesses: false, failure: "That calendar couldn't be read. Try another one, or use a link.")
        } label: {
            Text(title)
                .font(.subheadline.weight(role == value ? .semibold : .regular))
                .foregroundStyle(role == value ? AppTheme.onAccent : AppTheme.ink)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(role == value ? AppTheme.accent : AppTheme.glass, in: Capsule())
                .overlay { Capsule().strokeBorder(role == value ? Color.clear : AppTheme.glassEdge, lineWidth: 1) }
                .contentShape(Capsule())
        }
        .buttonStyle(.pressable)
        .disabled(checking)
        .accessibilityAddTraits(role == value ? .isSelected : [])
    }

    private func guideCard(_ guide: Guide) -> some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Button { openGuide = openGuide == guide ? nil : guide } label: {
                HStack {
                    Text(guide.title)
                        .scaledFont(size: 17, weight: .medium, relativeTo: .body)
                        .foregroundStyle(AppTheme.ink)
                    Spacer()
                    Image(systemName: openGuide == guide ? "chevron.up" : "chevron.down")
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(AppTheme.secondaryText)
                        .accessibilityHidden(true)
                }
                .frame(minHeight: 56)
                .contentShape(Rectangle())
            }
            .buttonStyle(.pressable)
            .accessibilityValue(openGuide == guide ? "Shown" : "Hidden")
            if openGuide == guide {
                ForEach(Array(guide.steps.enumerated()), id: \.offset) { index, step in
                    HStack(alignment: .top, spacing: Space.s) {
                        Text("\(index + 1)")
                            .font(.subheadline.weight(.medium).monospacedDigit())
                            .foregroundStyle(AppTheme.ink)
                            .frame(width: 24, height: 24)
                            .background(AppTheme.glass, in: Circle())
                            .overlay { Circle().strokeBorder(AppTheme.glassEdge, lineWidth: 1) }
                        Text(step)
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.ink)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
        .padding(.bottom, openGuide == guide ? Space.m : 0)
    }

    private func check() {
        read(CalendarFeed(url: link, name: feedName(.team), role: .team), guesses: true,
             failure: "That link didn't open a calendar. Check it's the full calendar link (webcal://, or https://… ending in .ics) and that you're online.")
    }
}

/// One practice day: its time, the kind of practice for sports with more than one, and "Use for all days".
struct PracticeDaySheet: View {
    let weekday: Int
    let words: SportLanguage
    let otherDays: Set<Int>
    /// time (nil = none), kind (nil = unchanged), use for all days.
    let onSave: (PracticeTime?, String?, Bool) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var start: Date
    @State private var end: Date
    @State private var kind: String?
    @State private var forAll = false

    init(weekday: Int, time: PracticeTime?, kind: String?, words: SportLanguage, otherDays: Set<Int>,
         onSave: @escaping (PracticeTime?, String?, Bool) -> Void) {
        self.weekday = weekday
        self.words = words
        self.otherDays = otherDays
        self.onSave = onSave
        let calendar = Calendar.current
        func date(_ minutes: Int) -> Date { calendar.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: .now) ?? .now }
        _start = State(initialValue: date(time?.start ?? 16 * 60))
        _end = State(initialValue: date(time?.end ?? 18 * 60))
        _kind = State(initialValue: kind)
    }

    var body: some View {
        StepScaffold(title: Calendar.current.weekdaySymbols[weekday - 1], subtitle: "When does it start and end?",
                     onClose: { dismiss() }, onConfirm: { save(clear: false) }) {
            VStack(spacing: 0) {
                DatePicker("From", selection: $start, displayedComponents: .hourAndMinute)
                    .frame(minHeight: 56)
                Divider().overlay(AppTheme.hairline)
                DatePicker("To", selection: $end, displayedComponents: .hourAndMinute)
                    .frame(minHeight: 56)
            }
            .scaledFont(size: 17, weight: .medium, relativeTo: .body)
            .foregroundStyle(AppTheme.ink)
            .tint(AppTheme.accent)
            .scheduleRowCard()
            if !otherDays.isEmpty {
                Toggle("Use for all days", isOn: $forAll)
                    .scaledFont(size: 17, weight: .medium, relativeTo: .body)
                    .foregroundStyle(AppTheme.ink)
                    .tint(AppTheme.controlOn)
                    .frame(minHeight: 44)
            }
            if words.choices.count > 1 {
                VStack(alignment: .leading, spacing: Space.xs) {
                    Text("What kind of practice?").font(.footnote.weight(.medium)).foregroundStyle(AppTheme.secondaryText)
                    FlowLayout(spacing: Space.xs) {
                        ForEach(words.choices, id: \.name) { option in
                            let on = (words.kind(named: kind) ?? words.kinds.first) == option
                            Button { kind = option.name } label: {
                                Text(option.name)
                                    .font(.subheadline.weight(on ? .semibold : .regular))
                                    .foregroundStyle(on ? AppTheme.onAccent : AppTheme.ink)
                                    .padding(.horizontal, Space.s)
                                    .frame(minHeight: 44)
                                    .background(on ? AppTheme.accent : AppTheme.glass, in: Capsule())
                                    .overlay { Capsule().strokeBorder(on ? Color.clear : AppTheme.glassEdge, lineWidth: 1) }
                                    .contentShape(Capsule())
                            }
                            .buttonStyle(.pressable)
                            .accessibilityAddTraits(on ? .isSelected : [])
                        }
                    }
                }
            }
            Button("No set time") { save(clear: true) }
                .font(.subheadline.weight(.medium))
                .foregroundStyle(AppTheme.secondaryText)
                .frame(minHeight: 44)
        }
    }

    private func save(clear: Bool) {
        let calendar = Calendar.current
        func minutes(_ date: Date) -> Int { calendar.component(.hour, from: date) * 60 + calendar.component(.minute, from: date) }
        let time = clear ? nil : PracticeTime(start: minutes(start), end: max(minutes(end), minutes(start) + 15))
        // The kind only when the athlete said it: never the sport's first one as a guess.
        onSave(time, kind, forAll && !clear)
        dismiss()
    }
}

// MARK: - Extra training

/// A one-off team training (a weekend session, a camp day).
struct ExtraPracticeSheet: View {
    let onSaved: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var date = Calendar.current.date(byAdding: .day, value: 1, to: .now) ?? .now
    @State private var title = "Team training"
    @State private var start = Calendar.current.date(bySettingHour: 10, minute: 0, second: 0, of: .now) ?? .now
    @State private var end = Calendar.current.date(bySettingHour: 12, minute: 0, second: 0, of: .now) ?? .now

    var body: some View {
        StepScaffold(title: "One-time practice", subtitle: "It counts as a practice day, so your gym workout moves off it.",
                     onClose: { dismiss() }, onConfirm: save) {
            TextField("What is it?", text: $title)
                .font(.title3)
                .fieldSurface()
            // Day, from and to as one list card of rows (side by side the two times squeezed their labels).
            VStack(spacing: 0) {
                DatePicker("Day", selection: $date, displayedComponents: .date)
                    .frame(minHeight: 56)
                Divider().overlay(AppTheme.hairline)
                DatePicker("From", selection: $start, displayedComponents: .hourAndMinute)
                    .frame(minHeight: 56)
                Divider().overlay(AppTheme.hairline)
                DatePicker("To", selection: $end, displayedComponents: .hourAndMinute)
                    .frame(minHeight: 56)
            }
            .scaledFont(size: 17, weight: .medium, relativeTo: .body)
            .foregroundStyle(AppTheme.ink)
            .tint(AppTheme.controlOn)
            .scheduleRowCard()
        }
    }

    private func save() {
        let calendar = Calendar.current
        func minutes(_ date: Date) -> Int { calendar.component(.hour, from: date) * 60 + calendar.component(.minute, from: date) }
        let trimmed = title.trimmingCharacters(in: .whitespaces)
        ExtraPractices.all = ExtraPractices.all + [ExtraPractice(day: DayKey.of(date), title: trimmed.isEmpty ? "Team training" : trimmed,
                                                               time: PracticeTime(start: minutes(start), end: max(minutes(end), minutes(start) + 15)))]
        onSaved()
        dismiss()
    }
}
