import SwiftData
import SwiftUI

/// "Change today" (#40, canon 3.1): what's different today, in one place, for Home, Workout and the status chip: the one door
/// (docs/project-one/ONE-DOOR.md). Less time, no gym, practice off and a moved game open the live page (`DayChangeView`),
/// which shows the plan before it is kept; the other rows write into the stores that exist. Tell ATHLE is its row
/// "Something else". Being sick, paused or a head injury never passes through the live page. While
/// training is paused it shows only the head injury page (B150). Present it with `.changeToday(isPresented:athlete:)`.
struct ChangeTodaySheet: View {
    let athlete: Athlete
    var onChanged: () -> Void = {}

    @Environment(\.dismiss) private var dismiss
    @State private var catalogue = Catalogue()
    @State private var next: Next?
    @State private var asking: Asking?
    @State private var done: String?
    @State private var revision = 0

    private enum Next: Identifiable {
        /// The live page with what it opens with. The answers travel with the page: kept in a state of their own, the page could
        /// open before they arrived and stand there empty.
        case today([DayChange])
        case todayPlan, move, tell, away, week, better

        var id: String {
            switch self {
            case .today: "today"
            case .todayPlan: "todayPlan"
            case .move: "move"
            case .tell: "tell"
            case .away: "away"
            case .week: "week"
            case .better: "better"
            }
        }
    }

    private enum Asking { case sick, practiceToo, practiceOrGame }

    private var status: DayFacts.Status { _ = revision; return DayFactsBuilder.status(DayStatusStore.status()) }
    private var ill: Bool { _ = revision; return IllnessStore.answer() == .yes }
    private var cantTrain: Bool { _ = revision; return BusyDays.contains(.now) }
    private var rows: [ChangeToday.Row] { ChangeToday.rows(status: status, ill: ill, cantTrain: cantTrain, workoutPending: workoutPending, held: held, over: over) }
    private var held: Bool { _ = revision; return DayChanges.staysClosed }
    private var over: Bool { _ = revision; return DayChanges.todayIsOver(athlete) }
    private var workoutPending: Bool {
        PlanStore.shared.record?.day(on: .now)?.items.contains { $0.kind == .workout && $0.state == .planned } ?? true
    }

    var body: some View {
        Group {
            if status == .paused {
                HeadInjurySheet()
            } else if let done {
                PageWithButton(button: "OK", action: { dismiss() }) {
                    ScreenTitle("Done")
                    Text(verbatim: done).font(.body).foregroundStyle(AppTheme.ink).fixedSize(horizontal: false, vertical: true)
                } link: { EmptyView() }
            } else {
                list
            }
        }
        .appScreen()
        .onAppear { if catalogue.itemsBySlug.isEmpty { catalogue = CatalogueLoader.load(from: AppConfig.packsDirectory()) } }
        .sheet(item: $next, onDismiss: { revision += 1 }) { page in
            switch page {
            case .todayPlan: todayPlan
            case .today(let starting): DayChangeView(athlete: athlete, starting: starting, onKept: { changed(); dismiss() })
            case .move:
                if let game = gameToday {
                    MovedGamePage(game: game, word: gameWord) { changes in next = .today(changes) }
                }
            case .tell:
                TellView(athlete: athlete, catalogue: catalogue,
                         plannedGymDay: PlanStore.shared.thisWeek?.sessions.contains { Calendar.current.isDateInToday($0.date) } ?? false,
                         onChanged: { changed() })
            case .away:
                DayStatusSheet(current: DayStatusStore.status()) { status, days in
                    // "Normal day" never ends being sick here: that takes its own two questions.
                    if status == .active, DayStatusStore.status() == .sick || IllnessStore.answer() == .yes { next = .better; return }
                    DayStatusStore.set(status, days: days)
                    next = nil
                    changed()
                }
            case .week: WeekBendView(athlete: athlete)
            case .better: FeelBetterSheet(onDone: { ended in if ended { changed(); dismiss() } })
            }
        }
    }

    private var list: some View {
        VStack(spacing: 0) {
            SheetTopBar(onLeading: { dismiss() }) { EmptyView() }
            ScrollView {
                VStack(alignment: .leading, spacing: Space.xl) {
                    ScreenTitle("What's different today?")
                    RowGroup {
                        ForEach(rows) { row in
                            rowView(row)
                            if row != rows.last { Rectangle().fill(AppTheme.hairline).frame(height: 1) }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, Layout.page)
                .padding(.top, Layout.titleTop)
                .padding(.bottom, Space.xl)
            }
            .scrollIndicators(.hidden)
        }
    }

    @ViewBuilder
    private func rowView(_ row: ChangeToday.Row) -> some View {
        switch row {
        case .lessTime, .noGym:
            // "No gym" is already said with the tap; how much time there is isn't.
            PlainRow(title: row.title) { look(row == .noGym ? [DayChange(.noGym, day: .now)] : []) }
                .accessibilityIdentifier("change.\(row.rawValue)")
        case .sick:
            VStack(alignment: .leading, spacing: Space.xs) {
                PlainRow(title: row.title, opens: asking != .sick) { asking = asking == .sick ? nil : .sick }
                if asking == .sick {
                    WrapLayout(spacing: Space.xs) {
                        ForEach(ChangeToday.sickLengths, id: \.title) { length in
                            Button { sick(length.days) } label: { Chip(length.title, isSelected: false) }.buttonStyle(.pressable)
                        }
                    }
                    .padding(.bottom, Space.s)
                }
            }
        case .cantTrain:
            VStack(alignment: .leading, spacing: Space.xs) {
                PlainRow(title: row.title, opens: false) {
                    if TodayEngine.practiceRead(on: .now) != nil { asking = .practiceToo } else { cantTrainToday(skipPractice: false) }
                }
                if asking == .practiceToo {
                    QuestionLabel("Practice too?")
                    FitRow(spacing: Space.xs) {
                        ChoicePill(title: "Skip practice", isSelected: false) { cantTrainToday(skipPractice: true) }
                        ChoicePill(title: "Practice is still on", isSelected: false) { cantTrainToday(skipPractice: false) }
                    }
                    .padding(.bottom, Space.s)
                }
            }
        case .backToNormal:
            PlainRow(title: row.title, opens: status == .sick || ill) { backToNormal() }
        case .practiceOrGame:
            VStack(alignment: .leading, spacing: Space.xs) {
                let choices = !held && (practiceToday || gameToday != nil)
                PlainRow(title: row.title, opens: asking != .practiceOrGame) {
                    if choices { asking = asking == .practiceOrGame ? nil : .practiceOrGame } else { next = .todayPlan }
                }
                if choices, asking == .practiceOrGame {
                    VStack(spacing: Space.xs) {
                        if practiceToday {
                            ChoicePill(title: DayChange(.practice(on: false), day: .now).title, isSelected: false) { look([DayChange(.practice(on: false), day: .now)]) }
                        }
                        if let game = gameToday {
                            ChoicePill(title: tr("\(AppLanguage.t(gameWord)): new day or time"), isSelected: false) { next = .move }
                            let off = DayChange(.noGame(gameWord, id: game.id), day: .now)
                            ChoicePill(title: off.title, isSelected: false) { look([off]) }
                        }
                        ChoicePill(title: "Something else is on today", isSelected: false) { next = .todayPlan }
                    }
                    .padding(.bottom, Space.s)
                }
            }
        case .trained:
            PlainRow(title: row.title) {
                IntentRoute.prefillTell(tr("I did a workout: "))
                next = .tell
            }
        case .away:
            PlainRow(title: row.title) { next = .away }
        case .somethingElse:
            PlainRow(title: row.title) { next = .tell }
        case .anotherDay:
            PlainRow(title: row.title) { next = .week }
        }
    }

    /// Today's page "What's on today?", unchanged.
    private var todayPlan: some View {
        let practice = practiceToday, game = gameToday, word = gameWord
        return TodayChoiceSheet(initial: DayChoicePicker.startingAnswer(practiceToday: practice, gameToday: game != nil), gameWord: word,
                                practiceWord: SportLanguage.of(athlete.activeSport?.sportSlug, format: athlete.activeSport?.formatSlug).practiceDay,
                                hint: DayChoicePicker.scheduleHint(practiceToday: practice, practiceTime: PracticeSchedule.time(on: .now), game: game?.date, gameWord: word),
                                onSave: { answer in
                                    DayChoiceStore.set(answer)
                                    next = nil
                                    changed()
                                    dismiss()
                                }, onOtherKindOfDay: { next = .away })
    }

    // MARK: What each row does

    private var practiceToday: Bool { _ = revision; return PracticeSchedule.hasPractice(on: .now) }
    private var gameToday: Competition? { athlete.competitions.first { Calendar.current.isDateInToday($0.date) } }
    private var gameWord: String { AcademyContent.family(forSport: athlete.activeSport?.sportSlug).tokens["Event"] ?? "Game" }

    /// The live page, already filled in. Asked again at the tap: pain or an illness told in between keeps it closed.
    private func look(_ changes: [DayChange]) {
        guard !DayChanges.staysClosed else { revision += 1; asking = nil; return }
        next = .today(changes)
    }

    private func sick(_ days: Int?) {
        DayStatusStore.set(.sick, days: days)
        changed()
        dismiss()
    }

    private func cantTrainToday(skipPractice: Bool) {
        PracticeSkip.cantTrain(skipPractice: skipPractice)
        let before = PlanStore.shared.thisWeek?.sessions.map(\.date) ?? []
        if !BusyDays.contains(.now) { BusyDays.toggle(.now) }
        // The athlete sees where it went right here, so Home doesn't tell it again.
        let after = PlanStore.shared.rebuild(for: athlete, announce: false)?.sessions ?? []
        let moved = ChangeToday.moved(before: before, after: after.map { session in
            (date: session.date, title: session.decision?.gymFocus?.shownTitle ?? session.title)
        }, today: .now)
        MovedWorkoutStore.save(moved)
        done = moved.map { tr("OK. Moved to \(NowCard.weekday($0.date)): \($0.title).") } ?? tr("OK. Your week goes on tomorrow.")
        changed()
    }

    private func backToNormal() {
        // Being sick ends only through its own two questions.
        if status == .sick || ill { next = .better; return }
        DayReset.backToNormal()
        changed()
        dismiss()
    }

    private func changed() {
        revision += 1
        PainIntake.changed()
        onChanged()
    }
}

/// Ends travel, holiday and "can't train today". Never a pause after a head injury and never being sick.
@MainActor
enum DayReset {
    static func backToNormal() {
        let status = DayStatusStore.status()
        guard status != .concussion, status != .sick else { return }
        // A holiday told ahead ends whole, not only today, and its reminders with it.
        let home = DayStatusStore.comeHome()
        if !home.isEmpty { DayChanges.cancelReminders(home) }
        if BusyDays.contains(.now) {
            BusyDays.toggle(.now)
            MovedWorkoutStore.save(nil)
            PracticeSkip.trainsAfterAll()
        }
    }
}

/// "Game moved": its new day and time, then the live page shows what that does to the plan. Nothing is saved here.
private struct MovedGamePage: View {
    let word: String
    let onLook: ([DayChange]) -> Void
    private let id: String, kind: String, notes: String?, isHome: Bool, sport: String, from: Date
    @Environment(\.dismiss) private var dismiss
    @State private var date: Date

    init(game: Competition, word: String, onLook: @escaping ([DayChange]) -> Void) {
        self.word = word
        self.onLook = onLook
        id = game.id
        kind = game.kind.rawValue
        notes = game.notes
        isHome = game.isHome
        sport = game.sportSlug
        from = game.date
        let usual = UserDefaults.standard.object(forKey: GameTime.usualStartKey) as? Int ?? GameTime.defaultUsualMinutes
        _date = State(initialValue: GameTime.start(game.date, usualMinutes: usual))
    }

    /// The days the plan covers (`DayChanges.covers`).
    private var days: ClosedRange<Date> {
        let start = Calendar.current.startOfDay(for: .now)
        return start...(Calendar.current.date(byAdding: DateComponents(day: 8, second: -1), to: start) ?? start)
    }

    private var changes: [DayChange] {
        // The same day only gets the new time; another day takes the competition along, home or away and with its note.
        if Calendar.current.isDate(date, inSameDayAs: from) {
            return [DayChange(.game(.init(kind: kind, word: word, at: date, hasTime: true)), day: date)]
        }
        return [DayChange(.noGame(word, id: id), day: from),
                DayChange(.game(.init(kind: kind, word: word, at: date, hasTime: true, note: notes,
                                      moved: .init(id: id, isHome: isHome, sport: sport))), day: date)]
    }

    var body: some View {
        VStack(spacing: 0) {
            SheetTopBar(onLeading: { dismiss() }) { EmptyView() }
            ScrollView {
                VStack(alignment: .leading, spacing: Space.xl) {
                    ScreenTitle("When is it now?")
                    #if os(watchOS)
                    DatePicker("Day and time", selection: $date, in: days)
                    #else
                    DatePicker("Day and time", selection: $date, in: days)
                        .datePickerStyle(.graphical)
                        .tint(AppTheme.controlOn)
                        .labelsHidden()
                    #endif
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, Layout.page)
                .padding(.top, Layout.titleTop)
                .padding(.bottom, Space.xl)
            }
            QuestionFlowButton(title: "See what changes", enabled: true) { onLook(changes) }
        }
        .appScreen()
    }
}

/// "I feel better": well again, and nobody's order to rest still open. Ends being sick into the easier days, or leaves
/// everything as it is.
struct FeelBetterSheet: View {
    /// true: being sick ended.
    let onDone: (Bool) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var answers = FeelBetter()

    var body: some View {
        VStack(spacing: 0) {
            SheetTopBar(onLeading: { dismiss() }) { EmptyView() }
            ScrollView {
                VStack(alignment: .leading, spacing: Space.xxl) {
                    VStack(alignment: .leading, spacing: Space.s) {
                        QuestionLabel("Do you feel well again?")
                        FitRow(spacing: Space.xs) {
                            ChoicePill(title: "Yes", isSelected: answers.well == true) { answers.well = true }
                            ChoicePill(title: "Not yet", isSelected: answers.well == false) { answers.well = false }
                        }
                    }
                    if answers.well == true {
                        VStack(alignment: .leading, spacing: Space.s) {
                            QuestionLabel("Did a doctor, athletic trainer or coach tell you to rest?")
                            ForEach(FeelBetter.RestOrder.allCases, id: \.self) { order in
                                ChoicePill(title: order.title, isSelected: answers.told == order) { answers.told = order }
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, Layout.page)
                .padding(.top, Layout.titleTop)
                .padding(.bottom, Space.xl)
            }
            QuestionFlowButton(title: "OK", enabled: answers.isComplete) {
                if answers.ends { PainIntake.endIllness() }
                dismiss()
                onDone(answers.ends)
            }
        }
        .appScreen()
    }
}

extension View {
    func changeToday(isPresented: Binding<Bool>, athlete: Athlete, onChanged: @escaping () -> Void = {}) -> some View {
        sheet(isPresented: isPresented) { ChangeTodaySheet(athlete: athlete, onChanged: onChanged) }
    }
}
