import SwiftData
import SwiftUI

/// "Your next 7 days" (#40, canon 3.2; owner, 2026-11-27: "a plan you can see bend"): today and the six days after it, each
/// opened in place with what can change — practice, a game, can't train, no gym. The planner decides; this only shows it
/// moving: every day that changed says what changed, and one tap undoes it. What is the same every week has its own rows
/// at the foot.
struct WeekBendView: View {
    let athlete: Athlete
    /// "Change this day" from a day's own page: that day stands open.
    var opening: Date? = nil

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var days: [WeekBend.Day] = []
    @State private var words: [[TrainingCalendar.Item]] = []
    @State private var catalogue = Catalogue()
    @State private var changes: [Int: String] = [:]
    @State private var picked: Date?
    @State private var undo: (() -> Void)?
    /// Turning the clock moves a game several times: Undo goes back to the time before the first turn.
    @State private var movedFrom: (id: String, date: Date)?
    @State private var custom = PlanCustomizationStore.load()
    @State private var page: Page?
    @AppStorage(PlanVariant.key) private var planVariant = 0

    private enum Page: String, Identifiable {
        case practiceDays, gymDays
        var id: String { rawValue }
    }

    private var calendar: Calendar { .current }
    private var sport: SportLanguage { SportLanguage.of(athlete.activeSport?.sportSlug, format: athlete.activeSport?.formatSlug) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.xl) {
                    ScreenTitle("Your next 7 days", subtitle: "Change a day. ATHLE moves your workouts.")
                    VStack(spacing: Space.s) {
                        ForEach(Array(days.enumerated()), id: \.element.date) { index, day in
                            dayCard(day, items: words.indices.contains(index) ? words[index] : [], change: changes[index])
                        }
                    }
                    everyWeek
                }
                .pageMargins()
                .padding(.top, Space.s)
                .padding(.bottom, Space.xxl)
            }
            .appScreen()
            .sheetBar(onClose: { dismiss() })
            // Undo stays in reach while a day further down is open.
            .safeAreaInset(edge: .bottom) {
                if let undo {
                    Button {
                        withAnimation(reduceMotion ? nil : .smooth(duration: 0.4)) { undo() }
                    } label: {
                        Label("Undo", systemImage: "arrow.uturn.backward").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.secondary)
                    .pageMargins()
                    .padding(.vertical, Space.s)
                    .background(AppTheme.background.ignoresSafeArea(edges: .bottom))
                }
            }
            .onAppear {
                guard days.isEmpty else { return }
                catalogue = CatalogueLoader.load(from: AppConfig.packsDirectory())
                days = current()
                words = describe(days)
                picked = opening.map { calendar.startOfDay(for: $0) }
            }
            .sheet(item: $page, onDismiss: reload) { page in
                switch page {
                case .practiceDays: ScheduleSheet(athlete: athlete, onChanged: { rebuild() })
                case .gymDays: PlanSettingsSheet(onChanged: { rebuild() })
                }
            }
        }
    }

    // MARK: A day

    private func dayCard(_ day: WeekBend.Day, items: [TrainingCalendar.Item], change: String?) -> some View {
        let open = picked == day.date
        let shape = RoundedRectangle(cornerRadius: Radius.tile, style: .continuous)
        return VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) { picked = open ? nil : day.date }
            } label: { row(day, items: items, change: change, open: open) }
                .buttonStyle(.pressable)
                .accessibilityValue(AppLanguage.t(open ? "Open" : "Closed"))
            if open {
                switches(day)
                    .padding(.bottom, Space.s)
                    .transition(.opacity)
            }
        }
        .padding(.horizontal, Layout.tile)
        // V9: glass rows; a day that just changed is the brighter plate with a training-mark edge (no tone wash).
        .background(change != nil ? AppTheme.selectedPlate : AppTheme.tile, in: shape)
        .overlay {
            shape.strokeBorder(change != nil ? AuraTone.training.mark.opacity(0.7) : AppTheme.glassEdge, lineWidth: change != nil ? 1.5 : 1)
        }
    }

    private func row(_ day: WeekBend.Day, items: [TrainingCalendar.Item], change: String?, open: Bool) -> some View {
        let main = items.first
        let line = items.count > 1 ? WeekStripDay.words(Array(items.dropFirst())) : main?.detail
        return HStack(alignment: .center, spacing: Space.s) {
            VStack(alignment: .leading, spacing: Space.xxs) {
                // A date is never looked up as a sentence: German's "Do" came back as "Machen" (DE01).
                Text(verbatim: Self.title(day.date))
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(AppTheme.secondaryText)
                HStack(spacing: Space.xs) {
                    Text(main?.title ?? "Rest day")
                        .font(.headline)
                        .foregroundStyle(main == nil || main?.kind == .off ? AppTheme.secondaryText : AppTheme.ink)
                        .multilineTextAlignment(.leading)
                    HStack(spacing: Space.xxs) {
                        ForEach(TrainingCalendar.marks(items)) { CalendarMark(item: $0, size: 8) }
                    }
                }
                if let line {
                    Text(line)
                        .font(.footnote)
                        .foregroundStyle(AppTheme.secondaryText)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if let change {
                    Label(change, systemImage: "arrow.triangle.swap")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(AuraTone.training.mark)
                        .transition(.opacity)
                }
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.down")
                .font(.footnote.weight(.medium))
                .foregroundStyle(AppTheme.mutedText)
                .rotationEffect(.degrees(open ? 180 : 0))
                .accessibilityHidden(true)
        }
        .padding(.vertical, Space.s)
        .frame(minHeight: 64)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    static func title(_ date: Date) -> String {
        if Calendar.current.isDateInToday(date) { return AppLanguage.t("Today") }
        return date.formatted(Date.FormatStyle(locale: AppLanguage.locale).weekday(.wide).day().month(.abbreviated))
    }

    /// Practice, game, can't train, no gym: four switches that say what is true for this day.
    private func switches(_ day: WeekBend.Day) -> some View {
        let date = day.date
        let practice = PracticeSchedule.hasPractice(on: date, calendar: calendar)
        let existing = game(on: date)
        let busy = BusyDays.contains(date)
        return VStack(alignment: .leading, spacing: 0) {
            Rectangle().fill(AppTheme.hairline).frame(height: 1)
            option(practiceLabel(date, on: practice), isOn: practice) { setPractice($0, on: date) }
            option(gameLabel(existing), isOn: existing != nil) { on in
                if on { addGame(on: date) } else if let existing { removeGame(existing) }
            }
            if let existing, !CalendarSync.isImported(existing) {
                #if os(iOS)
                // The time is copied: the picker may still read it while the game is being removed.
                let start = existing.date
                DatePicker(selection: Binding(get: { start }, set: { move(existing, to: $0) }), displayedComponents: .hourAndMinute) {
                    Text("Starts at").font(.body).foregroundStyle(AppTheme.secondaryText)
                }
                .frame(minHeight: 48)
                #endif
            }
            option(AppLanguage.t("Can't train"), isOn: busy) { _ in
                bend { BusyDays.toggle(date) } undo: { BusyDays.toggle(date) }
            }
            if day.workout != nil || NoGymDays.contains(date) {
                option(AppLanguage.t("No gym that day"), isOn: NoGymDays.contains(date)) { _ in
                    bend { toggleNoGym(date) } undo: { toggleNoGym(date) }
                }
            }
        }
    }

    private func option(_ title: String, isOn: Bool, set: @escaping (Bool) -> Void) -> some View {
        Toggle(isOn: Binding(get: { isOn }, set: { value in if value != isOn { set(value) } })) {
            Text(verbatim: title).font(.body).foregroundStyle(AppTheme.ink).fixedSize(horizontal: false, vertical: true)
        }
        .tint(AuraTone.training.mark)
        .frame(minHeight: 48)
    }

    private func practiceLabel(_ date: Date, on: Bool) -> String {
        guard on, let start = PracticeSchedule.time(on: date, calendar: calendar)?.start else { return AppLanguage.t(sport.Practice) }
        return tr("\(sport.Practice) at \(NowCard.time(start))")
    }

    private func gameLabel(_ game: Competition?) -> String {
        guard let game else { return AppLanguage.t(sport.Event) }
        let minutes = calendar.component(.hour, from: game.date) * 60 + calendar.component(.minute, from: game.date)
        return minutes == 0 ? AppLanguage.t(sport.Event) : tr("\(sport.Event) at \(NowCard.time(minutes))")
    }

    // MARK: What is the same every week

    private var everyWeek: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            QuestionLabel("The same every week?")
            RowGroup {
                PlainRow(title: "Practice days", value: PracticeSchedule.isSet ? nil : AppLanguage.t("Add")) { page = .practiceDays }
                Rectangle().fill(AppTheme.hairline).frame(height: 1)
                PlainRow(title: "Gym days and length", value: gymDays) { page = .gymDays }
                // Only for athletes who built a new plan before that sheet was cut (focus cut).
                if planVariant > 0 {
                    Rectangle().fill(AppTheme.hairline).frame(height: 1)
                    PlainRow(title: "Back to my first plan", opens: false) {
                        PlanVariant.backToOriginal()
                        rebuild()
                        reload()
                    }
                }
            }
        }
        .padding(.top, Space.m)
    }

    /// "Mon, Wed", "2 gym days a week", or nothing said: ATHLE's pick.
    private var gymDays: String {
        let settings = custom.settings
        guard settings.weekdays.isEmpty else {
            var named = calendar
            named.locale = AppLanguage.locale
            let first = calendar.firstWeekday
            return settings.weekdays.sorted { ($0 - first + 7) % 7 < ($1 - first + 7) % 7 }
                .compactMap { named.shortStandaloneWeekdaySymbols.indices.contains($0 - 1) ? named.shortStandaloneWeekdaySymbols[$0 - 1] : nil }
                .joined(separator: ", ")
        }
        return settings.sessionsPerWeek.map { $0 == 1 ? tr("\($0) gym day a week") : tr("\($0) gym days a week") } ?? "ATHLE's pick"
    }

    // MARK: Changes

    private func setPractice(_ on: Bool, on date: Date) {
        let day = DayKey.of(date, calendar: calendar)
        let override = PracticeOverride.hasPractice(on: day), skipped = EveningPractice.skipped(on: day)
        bend {
            EveningPractice.setSkipped(!on && calendar.isDateInToday(date), on: day)
            // Back to the schedule first; its own word is only written when it says something else.
            PracticeOverride.set(nil, on: day)
            if PracticeSchedule.hasPractice(on: date, calendar: calendar) != on { PracticeOverride.set(on, on: day) }
        } undo: {
            PracticeOverride.set(override, on: day)
            EveningPractice.setSkipped(skipped, on: day)
        }
    }

    private func toggleNoGym(_ date: Date) {
        if NoGymDays.contains(date) { NoGymDays.remove(date) } else { NoGymDays.add(from: date, days: 1) }
    }

    private func addGame(on date: Date) {
        let start = GameTime.start(calendar.startOfDay(for: date), usualMinutes: UserDefaults.standard.object(forKey: GameTime.usualStartKey) as? Int
                                   ?? GameTime.defaultUsualMinutes, calendar: calendar)
        let created = Competition(sportSlug: athlete.activeSport?.sportSlug ?? "general", date: start, kind: .game, athlete: athlete)
        let id = created.id
        bend {
            modelContext.insert(created)
            DayChoiceStore.gameAdded(on: start)
            try? modelContext.save()
        } undo: {
            // Looked up again: a sync can have replaced or removed it meanwhile.
            guard let again = athlete.competitions.first(where: { $0.id == id && !$0.isDeleted }) else { return }
            modelContext.delete(again)
            if game(on: start) == nil { DayChoiceStore.gameRemoved(on: start) }
            try? modelContext.save()
        }
    }

    /// The game comes back whole: the same id with its result, chance and evening answers (B094).
    private func removeGame(_ game: Competition) {
        let removed = RemovedGame(game)
        bend {
            CalendarSync.removeForAthlete(game, context: modelContext)
            try? modelContext.save()
        } undo: {
            removed.restore(athlete: athlete, context: modelContext)
        }
    }

    private func move(_ game: Competition, to time: Date) {
        guard !game.isDeleted, time != game.date else { return }
        let id = game.id
        let before = movedFrom.flatMap { $0.id == id ? $0.date : nil } ?? game.date
        bend {
            game.date = time
            try? modelContext.save()
        } undo: {
            guard let again = athlete.competitions.first(where: { $0.id == id && !$0.isDeleted }) else { return }
            again.date = before
            try? modelContext.save()
        }
        movedFrom = (id: id, date: before)
    }

    private func game(on date: Date) -> Competition? {
        athlete.competitions.first { !$0.isDeleted && calendar.isDate($0.date, inSameDayAs: date) }
    }

    /// Changes the week, rebuilds it and shows what moved; the undo puts it back.
    private func bend(_ change: () -> Void, undo reverse: @escaping () -> Void) {
        let before = days
        movedFrom = nil
        change()
        rebuild()
        let after = current()
        withAnimation(reduceMotion ? nil : .smooth(duration: 0.45)) {
            days = after
            words = describe(after)
            changes = WeekBend.changes(before: before, after: after, event: sport.Event, calendar: calendar)
        }
        undo = {
            reverse()
            rebuild()
            reload()
        }
    }

    /// One rebuild: the athlete sees this change here, so Home won't repeat it.
    private func rebuild() {
        PlanStore.shared.rebuild(for: athlete, announce: false)
        NotificationCenter.default.post(name: WeeklyPlan.inputsChanged, object: nil)
    }

    private func reload() {
        custom = PlanCustomizationStore.load()
        days = current()
        words = describe(days)
        changes = [:]
        undo = nil
        movedFrom = nil
    }

    /// Each day in the strip's and the calendar's own words.
    private func describe(_ days: [WeekBend.Day]) -> [[TrainingCalendar.Item]] {
        let source = CalendarSource(athlete: athlete, sessions: athlete.countedSessions, week: PlanStore.shared.thisWeek,
                                    catalogue: catalogue, calendar: calendar, ahead: PlanStore.shared.weeks.flatMap(\.sessions))
        return days.map { source.items(on: $0.date) }
    }

    /// Today and the six days after it, from the plan of record every other page shows.
    private func current() -> [WeekBend.Day] {
        if PlanStore.shared.weeks.isEmpty { PlanStore.shared.rebuild(for: athlete, announce: false) }
        let start = calendar.startOfDay(for: .now)
        return (0..<7).compactMap { offset -> WeekBend.Day? in
            guard let date = calendar.date(byAdding: .day, value: offset, to: start) else { return nil }
            let session = PlanStore.shared.planned(on: date, calendar: calendar)
            if game(on: date) != nil { return WeekBend.Day(date: date, kind: .game) }
            if BusyDays.contains(date) { return WeekBend.Day(date: date, kind: .blocked) }
            if PracticeSchedule.hasPractice(on: date, calendar: calendar) {
                return WeekBend.Day(date: date, kind: .practice, workout: session?.title, minutes: session?.estimatedMinutes)
            }
            if let session { return WeekBend.Day(date: date, kind: .gym, workout: session.title, minutes: session.estimatedMinutes) }
            return WeekBend.Day(date: date, kind: .rest)
        }
    }
}
