import SwiftData
import SwiftUI

/// "Tell ATHLE": write what's going on in your own words; the app reads it
/// (TellParser, on the phone) and proposes how to change itself — a
/// competition, a pain report, an exam week, a day status, goals. Nothing
/// changes until the athlete ticks it and taps Apply.
struct TellView: View {
    let athlete: Athlete
    /// For "Plan adjusted": today's decision before and after the change.
    var catalogue: Catalogue = Catalogue()
    var plannedGymDay = false
    var onChanged: () -> Void = {}

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @State private var text = ""
    @State private var skipped: Set<Int> = []
    @State private var applied: [String]?
    /// Today's plan before → after, when the change moved it (nil: unchanged or unknown).
    @State private var adjusted: (before: String, now: String, why: String?)?
    /// Remind the evening before and each morning of days away (on by default: the athlete asked).
    @State private var remind = true
    /// What the message says about a day, shown as "what would change" before it is kept.
    @State private var trying: Trying?
    @State private var keptDay = false
    /// What the athlete answered to something Tell understood but couldn't place, by their own sentence.
    @State private var answeredDay: [String: Date] = [:]
    @State private var answeredMinutes: [String: Int] = [:]
    private struct Trying: Identifiable {
        let id = UUID()
        let changes: [DayChange]
        var replacing: DayChanges.Record?
        /// Days away were said: reminders are asked for.
        var away = false
    }
    /// A told workout was saved as training (shown on the done screen).
    @State private var savedWorkout = false
    /// What ATHLE is using from earlier (shown under the empty editor).
    @State private var remembered: [AthleteContextEvent] = []
    /// What the on-device language model read (nil: the rules' reading shows).
    @State private var modelResult: TellParser.Result?
    @State private var reading = false
    @FocusState private var writing: Bool

    private var result: TellParser.Result { modelResult ?? TellParser.parse(text) }
    private var family: SportFamily { AcademyContent.family(forSport: athlete.activeSport?.sportSlug) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.xl) {
                    if let applied {
                        done(applied)
                    } else {
                        editor
                        proposals
                    }
                }
                .padding(.horizontal, Layout.page)
                .padding(.top, Layout.titleTop)
                .padding(.bottom, Space.xl)
            }
            .scrollIndicators(.hidden)
            // What was understood stands under the field: a scroll puts the keyboard away.
            .scrollDismissesKeyboard(.immediately)
            .background(AppBackground(.subtle).ignoresSafeArea())
            .navigationTitle("Tell ATHLE")
            .navigationBarTitleDisplayModeInline()
            .sheetBar("Tell ATHLE", onClose: { dismiss() })
            .onAppear {
                // Said to Siri ("Tell ATHLE my legs are dead"): the words are already here to confirm.
                if text.isEmpty, let said = IntentRoute.takeTellText() { text = said }
                remembered = AthleteContextStore.remembered()
                // With the words already here, the keyboard would only hide what was understood.
                writing = text.isEmpty
            }
            .task(id: text) { await readWithModel() }
            .sheet(item: $trying, onDismiss: {
                guard keptDay else { return }
                keptDay = false
                text = ""
                remembered = AthleteContextStore.remembered()
            }) { asked in
                DayChangeView(athlete: athlete, starting: asked.changes, replacing: asked.replacing) {
                    #if canImport(UserNotifications)
                    // What was kept, not what was said: a day can be changed or taken out on the page.
                    let away = DayChanges.last?.changes.filter { $0.what == .noGym }.map { (day: $0.day, kind: "noGym") } ?? []
                    if remind, asked.away, !away.isEmpty { Task { await AwayReminders.schedule(days: away) } }
                    #endif
                    keptDay = true
                    onChanged()
                }
            }
        }
    }

    /// When the athlete pauses typing, Apple's on-device model reads the whole
    /// text (TellModelReader); until then — and on phones without it — the rules do.
    private func readWithModel() async {
        modelResult = nil
        reading = false
        guard TellModelReader.isAvailable, text.trimmingCharacters(in: .whitespacesAndNewlines).count > 8 else { return }
        try? await Task.sleep(for: .milliseconds(900))
        guard !Task.isCancelled else { return }
        reading = true
        let read = await TellModelReader.read(text)
        guard !Task.isCancelled else { return }
        reading = false
        if let read {
            skipped = []
            modelResult = read
        }
    }

    private var editor: some View {
        // V8: calm — one big question, then a big, quiet place to write.
        // The question as every flow asks one (`QuestionTitle`), then the field and what helps fill it.
        VStack(alignment: .leading, spacing: Space.xl) {
            QuestionTitle("What's going on?", hint: "Practice, tired legs, games, no gym, time, pain, exams — in your words. The app adjusts.")
            // Kept from here a moment ago: what it was, and the way back.
            if text.isEmpty { DayChangedLine(athlete: athlete) }
            VStack(alignment: .leading, spacing: Space.s) {
                ZStack(alignment: .topLeading) {
                    if text.isEmpty {
                        Text("e.g. Practice was brutal, tons of sprints, my legs are cooked. Only 30 minutes tomorrow. Match on Saturday at 4pm.")
                            .font(.title3)
                            .foregroundStyle(AppTheme.mutedText)
                            // Optical: on the field's first line of text.
                            .padding(.top, 2)
                            .accessibilityHidden(true)
                    }
                    TextField("", text: $text, axis: .vertical)
                        .accessibilityLabel("What's going on")
                        .lineLimit(5...12)
                        .font(.title3)
                        .foregroundStyle(AppTheme.ink)
                        .focused($writing)
                        .onChange(of: text) { skipped = []; answeredDay = [:]; answeredMinutes = [:] }
                }
                .padding(Space.xxs)
                .frame(minHeight: 144, alignment: .topLeading)
                // V9: the one place to write is a field — frosted glass with its bright edge, the control radius.
                .fieldSurface(cornerRadius: Radius.control)
                HStack(spacing: Space.xs) {
                    if reading { ProgressView().controlSize(.small) }
                    Text(reading ? "Reading…" : "Read on your phone. Nothing is sent anywhere.")
                        .font(.caption)
                        .foregroundStyle(AppTheme.quietText)
                }
                if text.isEmpty { starters }
                if text.isEmpty, !remembered.isEmpty { rememberedList }
            }
        }
    }

    /// One tap to start the usual things (Tell is the one place to add anything;
    /// owner, 2026-11-26): the sentence begins, the athlete finishes it.
    private var starters: some View {
        let game = family.event.lowercased()
        let items: [(String, String, String)] = [
            ("figure.strengthtraining.traditional", "Did a workout", "Did a workout today: "),
            ("person.3.fill", "Practice was…", "Practice today was "),
            ("figure.walk", "Legs feel…", "My legs feel "),
            ("sportscourt.fill", tr("Next \(game)"), tr("\(family.tokens["Event"] ?? "Game") on ")),
            ("trophy.fill", "Result", "We "),
            ("bandage.fill", "Something hurts", "Pain in my "),
            ("house.fill", "No gym", "No gym "),
            ("bed.double.fill", "Sick", "I'm sick today"),
        ]
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Space.xs) {
                ForEach(items, id: \.1) { item in
                    Button {
                        text = item.2
                        writing = true
                    } label: {
                        Label(item.1, systemImage: item.0)
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(AppTheme.ink)
                            .padding(.horizontal, Space.s)
                            .frame(height: 36)
                            .glassCapsule()
                            // A 44 pt target around the 36 pt pill.
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.pressable)
                }
            }
        }
    }

    /// What the app is going by right now, from earlier: told once, used until it
    /// ends — and removable when it's wrong or over.
    private var rememberedList: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            Text("ATHLE remembers")
                .font(.footnote.weight(.medium))
                .foregroundStyle(AppTheme.secondaryText)
                .padding(.top, Space.s)
            ForEach(remembered) { event in
                HStack(alignment: .firstTextBaseline, spacing: Space.s) {
                    Circle().fill(event.kind == .fatigue ? AuraTone.body.mark : AuraTone.training.mark).frame(width: 8, height: 8)
                    VStack(alignment: .leading, spacing: Space.xxs) {
                        Text(event.reported.first ?? "")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.ink)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(rememberedWhen(event))
                            .font(.caption)
                            .foregroundStyle(AppTheme.quietText)
                    }
                    Spacer(minLength: Space.xs)
                    Button {
                        AthleteContextStore.remove(event.id)
                        withAnimation { remembered = AthleteContextStore.remembered() }
                        NotificationCenter.default.post(name: WeeklyPlan.inputsChanged, object: nil)
                        onChanged()
                    } label: {
                        Image(systemName: "xmark.circle")
                            .font(.body)
                            .foregroundStyle(AppTheme.secondaryText)
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.pressable)
                    .accessibilityLabel(tr("Forget: \(event.reported.first ?? "")"))
                }
            }
        }
    }

    private func rememberedWhen(_ event: AthleteContextEvent) -> String {
        let told = relative(event.from)
        switch event.kind {
        case .fatigue: return tr("Told \(told) · asked each morning until it's back to normal")
        case .equipment: return tr("Until \(day(event.until ?? event.from, time: false))")
        case .time:
            let when = AppLanguage.t(relative(event.from))
            return when.prefix(1).uppercased() + when.dropFirst()
        case .exposure: return tr("Counted \(told) · the plan doesn't repeat it")
        }
    }

    /// Everything this message changes, a moved competition looked up in the athlete's own list.
    private func allChanges(_ parsed: TellParser.Result) -> [TellParser.Proposal] {
        let times = parsed.needs.compactMap { need in
            answeredMinutes[need.sentence].map { TellParser.Proposal.time(day: need.day ?? .now, minutes: $0) }
        }
        return changes(moves(parsed).flatMap { move in
            TellParser.moved(move, known: [movedCompetition(move)].compactMap { $0?.date })
        } + takenOff(parsed).compactMap(\.proposal) + parsed.proposals + times)
    }

    /// "The game got cancelled" without a day: the next one in the athlete's list, or none to take off.
    private func takenOff(_ parsed: TellParser.Result) -> [(proposal: TellParser.Proposal?, sentence: String)] {
        let known = athlete.competitions.map { (date: $0.date, kind: Self.word($0.kind)) }
        return parsed.off.map { (TellParser.calledOff($0, known: known), $0.sentence) }
    }

    private static func word(_ kind: CompetitionKind) -> TellParser.CompetitionWord {
        switch kind {
        case .tournament: .tournament
        case .meet: .meet
        default: .game
        }
    }

    /// Competitions that change their day, with the days the athlete added when asked.
    private func moves(_ parsed: TellParser.Result) -> [TellParser.Move] {
        parsed.moves + parsed.needs.compactMap { need in
            guard need.kind == .newGameDay, let to = answeredDay[need.sentence] else { return nil }
            return TellParser.Move(from: need.day, to: to, hasTime: false, kind: need.competition, sentence: need.sentence)
        }
    }

    /// The competition that was meant: on the day that was said, else the next one; of the kind that was said when there is one.
    private func movedCompetition(_ move: TellParser.Move) -> Competition? {
        let calendar = Calendar.current, today = calendar.startOfDay(for: .now)
        let upcoming = athlete.competitions.filter { $0.date >= today }.sorted { $0.date < $1.date }
        let there = move.from.map { day in upcoming.filter { calendar.isDate($0.date, inSameDayAs: day) } } ?? upcoming
        return there.first { $0.kind == Self.stored(move.kind) } ?? there.first
    }

    private static func stored(_ word: TellParser.CompetitionWord) -> CompetitionKind {
        switch word {
        case .game: .game
        case .tournament: .tournament
        case .meet: .meet
        }
    }

    /// Which competitions stay the same one on another day: only when both halves of the move are still ticked.
    private func carried(_ proposals: [TellParser.Proposal]) -> [(old: Competition, to: Date)] {
        let calendar = Calendar.current
        return moves(result).compactMap { move in
            guard let old = movedCompetition(move),
                  proposals.contains(where: { if case .competitionOff(let day) = $0 { calendar.isDate(day, inSameDayAs: old.date) } else { false } }),
                  proposals.contains(where: { if case .competition(let day, _, _, _) = $0 { day == move.to } else { false } }) else { return nil }
            return (old, move.to)
        }
    }

    /// The competition a "called off" is about when several are on that day: the one that moves, else the first, which the
    /// row names. The others stay.
    private func calledOff(_ day: Date) -> Competition? {
        let that = athlete.competitions.filter { Calendar.current.isDate($0.date, inSameDayAs: day) }.sorted { $0.date < $1.date }
        return moves(result).lazy.compactMap { movedCompetition($0) }.first { old in that.contains { $0.id == old.id } } ?? that.first
    }

    /// The proposals, a span ("holiday Friday until Monday") as one row per
    /// day so any single day can be unticked.
    private func changes(_ proposals: [TellParser.Proposal]) -> [TellParser.Proposal] {
        let calendar = Calendar.current
        func days(_ from: Date, _ count: Int) -> [Date] {
            (0..<count).compactMap { calendar.date(byAdding: .day, value: $0, to: calendar.startOfDay(for: from)) }
        }
        var out: [TellParser.Proposal] = []
        for proposal in proposals {
            switch proposal {
            case .dayStatus(let status, let from, let count) where count > 1 && count <= 14:
                out += days(from, count).map { TellParser.Proposal.dayStatus(status, from: $0, days: 1) }
            case .noGym(let from, let count) where count > 1 && count <= 14:
                out += days(from, count).map { TellParser.Proposal.noGym(from: $0, days: 1) }
            case .practice(let from, let count, let happening) where count > 1 && count <= 14:
                out += days(from, count).map { TellParser.Proposal.practice(from: $0, days: 1, happening: happening) }
            case .busy(let from, let count):
                // Days already marked stay as they are (there's nothing to change).
                out += days(from, max(1, min(count, 14))).filter { !BusyDays.contains($0) }.map { TellParser.Proposal.busy(from: $0, days: 1) }
            case .wellAgain where DayStatusStore.status() != .sick:
                continue
            case .competitionOff(let date) where !athlete.competitions.contains(where: { calendar.isDate($0.date, inSameDayAs: date) }):
                continue
            default:
                out.append(proposal)
            }
        }
        return out
    }

    @ViewBuilder
    private var proposals: some View {
        let parsed = result
        let all = allChanges(parsed)
        let chosen = all.enumerated().filter { !skipped.contains($0.offset) }.map(\.element)
        if let safety = parsed.safety {
            Label(safety, systemImage: "exclamationmark.triangle.fill")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(AppTheme.danger)
                .fixedSize(horizontal: false, vertical: true)
        }
        if !all.isEmpty {
            VStack(alignment: .leading, spacing: Space.m) {
                // V8: the whole change in one sentence, then a row per day or thing.
                Headline(summary(chosen.isEmpty ? all : chosen), size: 28)
                SectionLabel("What changes") { Text(tr("\(chosen.count) of \(all.count)")) }
                VStack(spacing: 0) {
                    ForEach(Array(all.enumerated()), id: \.offset) { index, proposal in
                        changeRow(proposal, on: !skipped.contains(index)) {
                            if skipped.contains(index) { skipped.remove(index) } else { skipped.insert(index) }
                        }
                    }
                }
                contradictions(parsed)
                notUsed(parsed, nothing: false)
                if chosen.contains(where: { awayKind($0) != nil }) {
                    Toggle(isOn: $remind) {
                        VStack(alignment: .leading, spacing: Space.xxs) {
                            Text("Remind me")
                                .font(.body.weight(.medium))
                                .foregroundStyle(AppTheme.ink)
                            Text("The evening before and each morning: today's bodyweight workout, if you feel like it.")
                                .font(.footnote)
                                .foregroundStyle(AppTheme.secondaryText)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    // V9: system controls are charcoal.
                    .tint(AppTheme.accent)
                    .padding(.vertical, Space.xs)
                }
                if let day = dayChanges(chosen) {
                    // Only about the day (practice, time, gym): the real before and after first, then the athlete decides.
                    Button {
                        writing = false
                        trying = Trying(changes: day, away: chosen.contains { awayKind($0) != nil })
                    } label: { HeroCTALabel("See what changes") }
                        .buttonStyle(.primary)
                        .accessibilityIdentifier("tell-look")
                } else {
                    Button { apply(chosen) } label: {
                        HeroCTALabel(chosen.count == 1 ? "Apply" : tr("Apply \(chosen.count) changes"))
                    }
                    .buttonStyle(.primary)
                    .disabled(chosen.isEmpty)
                }
                Text("Nothing is forced: workouts stay optional, and you can change any day later.")
                    .font(.footnote)
                    .foregroundStyle(AppTheme.quietText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        if parsed.undo { takeBack }
        if let meant = parsed.redirect { redirected(meant) }
        ForEach(parsed.needs, id: \.sentence) { ask($0) }
        if all.isEmpty { contradictions(parsed) }
        if !parsed.questions.isEmpty && !reading {
            // §16: a question changes nothing — Campus may have the answer.
            let lessons = parsed.questions.flatMap { CampusCatalog.lessons(answering: $0) }
                .reduce(into: [CampusLesson]()) { list, lesson in if !list.contains(where: { $0.id == lesson.id }) { list.append(lesson) } }
                .prefix(3)
            VStack(alignment: .leading, spacing: Space.xs) {
                Text("That's a question — nothing in your plan changes")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(AppTheme.secondaryText)
                if lessons.isEmpty {
                    Text("Campus has no lesson on that yet. To change your plan, say what happens: \u{201C}I can't train today\u{201D}.")
                        .font(.footnote)
                        .foregroundStyle(AppTheme.quietText)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    ForEach(Array(lessons)) { lesson in
                        Button {
                            CampusLaunch.shared.pendingLessonID = lesson.id
                            dismiss()
                            Task { @MainActor in
                                try? await Task.sleep(for: .milliseconds(600))
                                AcademyNavigation.shared.showingLessons = true
                            }
                        } label: {
                            ListRow(systemImage: "book", color: AppTheme.secondaryText, title: lesson.title,
                                    detail: tr("Campus · \(lesson.minutes) min"))
                        }
                        .buttonStyle(.pressable)
                    }
                }
            }
        }
        if all.isEmpty { notUsed(parsed, nothing: parsed.needs.isEmpty && !parsed.undo && parsed.redirect == nil) }
    }

    /// Two statements that can't both be true: neither is used, and that stands before the button, not after it.
    @ViewBuilder
    private func contradictions(_ parsed: TellParser.Result) -> some View {
        if !parsed.conflicts.isEmpty && !reading {
            note("You said two different things", parsed.conflicts, "Leave out the one that's wrong. Until then neither is used.")
        }
    }

    /// The words the app did nothing with. Read before the decision: nothing the athlete said goes missing quietly.
    @ViewBuilder
    private func notUsed(_ parsed: TellParser.Result, nothing: Bool) -> some View {
        let unread = parsed.unread.filter { !parsed.conflicts.contains($0) } + takenOff(parsed).filter { $0.proposal == nil }.map(\.sentence)
        if !unread.isEmpty && !reading {
            VStack(alignment: .leading, spacing: Space.xs) {
                Text(nothing ? "Nothing the app can change from that yet" : "Not used")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(AppTheme.secondaryText)
                ForEach(unread, id: \.self) { line in
                    Text(verbatim: "“\(TellParser.asWritten(line, in: text))”")
                        .font(.footnote)
                        .foregroundStyle(AppTheme.quietText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if nothing {
                    Text("Tell works with days and what happens on them: games, practice and what it was like, how your body feels, workouts you did, the equipment and time you have, the season, pain, exams, being sick or away, and what you want to get better at.")
                        .font(.caption)
                        .foregroundStyle(AppTheme.quietText)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    // MARK: Corrections, and what is still missing

    /// "Forget the last change": the same line with Undo that stands over the workout.
    @ViewBuilder
    private var takeBack: some View {
        if DayChanges.last == nil { hint("Nothing was changed today, so there is nothing to take back.") }
        DayChangedLine(athlete: athlete).padding(.horizontal, -Layout.tile)
    }

    /// "I meant tomorrow": the last change on the day that was meant, shown before it is kept.
    @ViewBuilder
    private func redirected(_ meant: TellParser.Redirect) -> some View {
        let last = DayChanges.last
        let from = meant.from ?? last?.changes.map(\.day).first
        let moved = (last?.changes ?? []).map { change in
            guard !change.what.isGame, let from, Calendar.current.isDate(change.day, inSameDayAs: from) else { return change }
            return DayChange(change.what, day: meant.to, source: .tellATHLE)
        }
        if let last, moved != last.changes, moved.allSatisfy({ DayChanges.covers($0.day) }) {
            VStack(alignment: .leading, spacing: Space.m) {
                Headline([.strong(DayChanges.facts(moved)), .soft(" "), .soft(tr("Your last change, moved."))], size: 28)
                Button {
                    writing = false
                    trying = Trying(changes: moved, replacing: last)
                } label: { HeroCTALabel("See what changes") }
                    .buttonStyle(.primary)
                    .accessibilityIdentifier("tell-look")
            }
        } else {
            hint("There is no change from today to move. Say what is different and on which day.")
        }
    }

    /// Understood, one thing missing: one tap answers it. Nothing is assumed when it stays open.
    @ViewBuilder
    private func ask(_ need: TellParser.Need) -> some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Text(verbatim: "“\(TellParser.asWritten(need.sentence, in: text))”")
                .font(.footnote)
                .foregroundStyle(AppTheme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
            switch need.kind {
            case .newGameDay:
                Text("Which day is it now?").font(.body.weight(.medium)).foregroundStyle(AppTheme.ink)
                WrapLayout(spacing: Space.xs) {
                    ForEach(nextDays(except: need.day), id: \.self) { date in
                        Button { answeredDay[need.sentence] = answeredDay[need.sentence] == date ? nil : date } label: {
                            Chip(DayChanges.dayName(date), isSelected: answeredDay[need.sentence] == date)
                        }
                        .buttonStyle(.pressable)
                    }
                }
            case .minutesNow:
                Text("How many minutes do you have?").font(.body.weight(.medium)).foregroundStyle(AppTheme.ink)
                WrapLayout(spacing: Space.xs) {
                    ForEach([15, 25, 35, 45, 60], id: \.self) { minutes in
                        Button { answeredMinutes[need.sentence] = answeredMinutes[need.sentence] == minutes ? nil : minutes } label: {
                            Chip("\(minutes)", isSelected: answeredMinutes[need.sentence] == minutes)
                        }
                        .buttonStyle(.pressable)
                        .accessibilityLabel(tr("\(minutes) minutes"))
                    }
                }
            case .whatWasTrained:
                Text("What did you train?").font(.body.weight(.medium)).foregroundStyle(AppTheme.ink)
                Text("Then it counts and your next workouts plan around it.")
                    .font(.footnote)
                    .foregroundStyle(AppTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                Button {
                    text = "Did a workout today: "
                    writing = true
                } label: { Chip("Say what you did", isSelected: false) }
                    .buttonStyle(.pressable)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Layout.tile)
        .background(AppTheme.tile, in: RoundedRectangle(cornerRadius: Radius.tile, style: .continuous))
    }

    private func nextDays(except day: Date?) -> [Date] {
        let calendar = Calendar.current, today = calendar.startOfDay(for: .now)
        return (0...7).compactMap { calendar.date(byAdding: .day, value: $0, to: today) }
            .filter { date in day.map { !calendar.isDate($0, inSameDayAs: date) } ?? true }
            // The same weekday a week on would read like today.
            .prefix(7).map { $0 }
    }

    private func hint(_ words: String) -> some View {
        Text(words)
            .font(.subheadline)
            .foregroundStyle(AppTheme.secondaryText)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func note(_ title: String, _ lines: [String], _ after: String) -> some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            Text(title).font(.body.weight(.medium)).foregroundStyle(AppTheme.ink)
            ForEach(lines, id: \.self) { line in
                Text(verbatim: "“\(TellParser.asWritten(line, in: text))”").font(.footnote).foregroundStyle(AppTheme.secondaryText).fixedSize(horizontal: false, vertical: true)
            }
            hint(after)
        }
    }

    /// One change: its colour mark, what changes, what that day looks like, a tick.
    private func changeRow(_ proposal: TellParser.Proposal, on: Bool, toggle: @escaping () -> Void) -> some View {
        Button(action: toggle) {
            HStack(alignment: .center, spacing: Space.s) {
                Capsule()
                    .fill(color(proposal).opacity(on ? 1 : 0.3))
                    .frame(width: 4, height: 38)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: Space.xxs) {
                    Text(title(proposal))
                        .font(.body.weight(.medium))
                        .foregroundStyle(on ? AppTheme.ink : AppTheme.mutedText)
                        .multilineTextAlignment(.leading)
                    Text(detail(proposal))
                        .font(.footnote)
                        .foregroundStyle(AppTheme.secondaryText)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                // V9: the check puck, as on every other choice.
                CheckPuck(on: on)
            }
            .padding(.vertical, Space.s)
            .frame(minHeight: 56)
            .contentShape(Rectangle())
        }
        .buttonStyle(.pressable)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    /// The activity colour of a change (V8).
    private func color(_ proposal: TellParser.Proposal) -> Color {
        switch proposal {
        case .competition, .result: AuraTone.game.mark
        case .pain, .headKnock: AppTheme.danger
        case .examWeek: AuraTone.mind.mark
        case .dayStatus(let status, _, _): status == "sick" ? AuraTone.calm.mark : AuraTone.training.mark
        case .noGym, .goals: AuraTone.training.mark
        case .practice, .season: AuraTone.body.mark
        case .fatigue: AuraTone.body.mark
        case .training, .workout, .equipment, .time, .pushUps: AuraTone.training.mark
        case .busy, .wellAgain: AuraTone.calm.mark
        case .competitionOff: AuraTone.game.mark
        }
    }

    /// "holiday", "travel" or "noGym" for a day that gets a bodyweight workout (and a reminder).
    private func awayKind(_ proposal: TellParser.Proposal) -> String? {
        switch proposal {
        case .dayStatus(let status, _, _) where status == "holiday" || status == "travel": return status
        case .noGym: return "noGym"
        default: return nil
        }
    }

    /// The headline: the main change in white, what it means dimmed.
    private func summary(_ chosen: [TellParser.Proposal]) -> [Headline.Part] {
        // Only about the day: everything that was understood, not the first thing and a count.
        if let day = dayChanges(chosen), Set(day.map(\.day)).count <= 2 { return [.strong(DayChanges.facts(day) + ".")] }
        let calendar = Calendar.current
        func span(_ days: [Date]) -> String {
            guard let first = days.min(), let last = days.max() else { return "" }
            let f = first.formatted(.dateTime.weekday(.abbreviated))
            return calendar.isDate(first, inSameDayAs: last) ? f : "\(f)–\(last.formatted(.dateTime.weekday(.abbreviated)))"
        }
        var away: [Date] = []
        var awayName = ""
        var sick: [Date] = []
        var noGym: [Date] = []
        for proposal in chosen {
            switch proposal {
            case .dayStatus(let status, let from, let days):
                let all = (0..<max(1, days)).compactMap { calendar.date(byAdding: .day, value: $0, to: from) }
                if status == "sick" { sick += all } else { away += all; awayName = status == "travel" ? "Away" : "Holiday" }
            case .noGym(let from, let days):
                noGym += (0..<max(1, days)).compactMap { calendar.date(byAdding: .day, value: $0, to: from) }
            default: break
            }
        }
        let others = chosen.count - chosen.filter { if case .dayStatus = $0 { true } else if case .noGym = $0 { true } else { false } }.count
        let more: Headline.Part = .soft(others > 0 ? tr(" Plus \(others) more.") : "")
        if !away.isEmpty {
            return [.strong("\(AppLanguage.t(awayName)) \(span(away))."), .soft(" A quick bodyweight workout each day — all optional."), more]
        }
        if !noGym.isEmpty {
            return [.strong(tr("No gym \(span(noGym)).")), .soft(" Your workouts switch to bodyweight."), more]
        }
        if !sick.isEmpty {
            return [.strong(tr("Rest \(span(sick)).")), .soft(" No training while you're sick."), more]
        }
        guard let first = chosen.first else { return [.soft("Nothing ticked.")] }
        return [.strong(title(first) + "."), .soft(chosen.count > 1 ? tr(" Plus \(chosen.count - 1) more.") : "")]
    }

    private func done(_ lines: [String]) -> some View {
        VStack(alignment: .leading, spacing: Space.m) {
            Headline([.strong("Done. "), .soft("The app follows it from now on.")], size: 34)
            ForEach(lines, id: \.self) { line in
                Label(line, systemImage: "checkmark")
                    .font(.body)
                    .foregroundStyle(AppTheme.ink)
            }
            if savedWorkout {
                Label("Saved to your training: Progress, Training History and the body map count it.", systemImage: "figure.strengthtraining.traditional")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let adjusted {
                // V8: one card, the change in two lines and the reason under it.
                VStack(alignment: .leading, spacing: Space.s) {
                    Text("Plan adjusted")
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(AuraTone.training.mark)
                    if adjusted.before != adjusted.now {
                        VStack(alignment: .leading, spacing: Space.xxs) {
                            Text("Before").font(.caption.weight(.medium)).foregroundStyle(AppTheme.quietText)
                            Text(adjusted.before).font(.body).foregroundStyle(AppTheme.secondaryText).strikethrough(true, color: AppTheme.mutedText)
                        }
                        VStack(alignment: .leading, spacing: Space.xxs) {
                            Text("Now").font(.caption.weight(.medium)).foregroundStyle(AppTheme.quietText)
                            Text(adjusted.now).font(.title3.weight(.medium)).foregroundStyle(AppTheme.ink)
                        }
                    }
                    if let why = adjusted.why {
                        Text(why)
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .cardStyle()
            }
            Button { dismiss() } label: { HeroCTALabel("Close") }
                .buttonStyle(.primary)
                .padding(.top, Space.xs)
        }
    }

    // MARK: Words

    private func day(_ date: Date, time: Bool) -> String {
        time ? date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).hour().minute())
            : date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
    }

    private func kindWord(_ kind: TellParser.CompetitionWord) -> String {
        switch kind {
        case .game: family.event
        case .tournament: "tournament"
        case .meet: family.event == "game" ? "meet" : family.event
        }
    }

    private func title(_ proposal: TellParser.Proposal) -> String {
        switch proposal {
        case .competition(let date, let kind, let note, let time):
            return tr("Add a \(kindWord(kind)) · \(day(date, time: time))\(note.map { " · \($0)" } ?? "")")
        case .pain(let areas, let level):
            let names = areas.compactMap { PainArea(rawValue: $0)?.title.lowercased() }.said(", ")
            return tr("Report pain: \(names) (\((PainLevel(rawValue: level) ?? .some).title.lowercased()))")
        case .headKnock:
            return tr("Pause training — possible head injury")
        case .examWeek(let date):
            return tr("Exam week from \(day(ScheduleStore.weekStart(of: date), time: false))")
        case .dayStatus(let status, let from, let days):
            let name = status == "travel" ? "Away" : DayStatus(rawValue: status)?.title ?? status
            if days == 1 { return "\(day(from, time: false)) · \(AppLanguage.t(status == "sick" ? "Sick" : name))" }
            return tr("\(name) from \(day(from, time: false)) for \(days) days")
        case .noGym(let from, let days):
            if days == 1 { return tr("\(day(from, time: false)) · No gym") }
            return tr("No gym from \(day(from, time: false)) for \(days) days")
        case .practice(let from, let days, let happening):
            let what = happening ? "Team practice" : "No team practice"
            return days == 1 ? "\(day(from, time: false)) · \(AppLanguage.t(what))" : tr("\(what) from \(day(from, time: false)) for \(days) days")
        case .goals(let goals):
            return AppLanguage.t("Goals: ") + goals.compactMap { Struggle(rawValue: $0).map { AppLanguage.t($0.title) } }.joined(separator: ", ")
        case .season(let part, let from):
            switch part {
            case "pre": return tr("Pre-season training from \(day(from, time: false))")
            case "end": return tr("Season ends \(day(from, time: false))")
            default: return tr("Season starts \(day(from, time: false))")
            }
        case .fatigue(let date, let regions, let level):
            let names = regions.compactMap(ContextRegion.init(rawValue:)).map { $0.phrase.replacingOccurrences(of: "your ", with: "") }
            let word = level >= 3 ? "very tired" : level == 2 ? tr("tired") : "a little tired"
            let text = PlanExplanation.list(names)
            return "\(text.prefix(1).uppercased() + text.dropFirst()): \(AppLanguage.t(word)) · \(AppLanguage.t(relative(date)))"
        case .training(let date, let qualities, let level):
            let parts = qualities.compactMap(ContextQuality.init(rawValue:)).filter { $0 != .skill || qualities.count == 1 }
                .map { $0 == .lowRunning ? "little running" : (level >= 3 ? tr("a lot of \($0.title)") : $0.title) }
            let load = level >= 3 ? "Hard practice" : level <= 1 ? "Light practice" : "Practice"
            return "\(AppLanguage.t(load))\(parts.isEmpty ? "" : ": \(PlanExplanation.list(parts))") · \(AppLanguage.t(relative(date)))"
        case .workout(let date, _, _, let names, let level, let minutes):
            var facts: [String] = []
            if level >= 3 { facts.append(tr("hard")) } else if level <= 1 { facts.append(tr("easy")) }
            if let minutes { facts.append(minutes % 60 == 0 ? "\(minutes / 60) h" : tr("\(minutes) min")) }
            let what = names.isEmpty ? tr("Your workout") : tr("Your workout: \(PlanExplanation.list(names))")
            return ([what] + facts + [AppLanguage.t(relative(date))]).joined(separator: " · ")
        case .equipment(let from, let days, let tags):
            let names = DayChange.names(of: tags)
            let when = days == 1 ? day(from, time: false) : "\(day(from, time: false)) – \(day(Calendar.current.date(byAdding: .day, value: days - 1, to: from) ?? from, time: false))"
            return tr("Only \(PlanExplanation.list(names)) · \(when)")
        case .time(let date, let minutes):
            return "\(minutes >= 90 ? tr("Plenty of time") : tr("\(minutes) minutes")) · \(day(date, time: false))"
        case .result(let date, let outcome, let score, let placement, let rating):
            let result = CompetitionResult(id: "", outcome: CompetitionResult.Outcome(rawValue: outcome) ?? .win, placement: placement,
                                           score: score, rating: rating ?? 0)
            let played = rating.map { $0 >= 5 ? "played great" : $0 == 4 ? "played well" : $0 <= 2 ? "not your best game" : "played okay" }
            return ([tr("Result: \(result.summary)")] + (played.map { [AppLanguage.t($0)] } ?? []) + [AppLanguage.t(relative(date))]).joined(separator: " · ")
        case .busy(let from, let days):
            if days == 1 { return tr("\(day(from, time: false)) · No training") }
            return tr("No training from \(day(from, time: false)) for \(days) days")
        case .pushUps(let date, let count):
            return tr("\(count) push-ups · \(relative(date))")
        case .competitionOff(let date):
            let several = athlete.competitions.filter { Calendar.current.isDate($0.date, inSameDayAs: date) }.count > 1
            let gone = calledOff(date), stored = gone?.kind
            let kind = stored == .tournament ? "tournament" : stored == .meet ? kindWord(.meet) : kindWord(.game)
            // Several that day: the time says which one.
            return tr("Remove the \(kind) · \(several ? day(gone?.date ?? date, time: true) : day(date, time: false))")
        case .wellAgain:
            return tr("Back to training — not sick anymore")
        }
    }

    /// "today", "yesterday", or the date.
    private func relative(_ date: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) { return "today" }
        if calendar.isDateInYesterday(date) { return "yesterday" }
        return day(date, time: false)
    }

    private func detail(_ proposal: TellParser.Proposal) -> String {
        switch proposal {
        case .competition: "Your training tapers for it; it shows up in Competitions and on Home."
        case .pain: "Today's training leaves it alone. Sharp or getting worse: stop and get it checked."
        case .headKnock: "No training until a doctor clears you. Tell a parent or coach today."
        case .examWeek: "Fewer, shorter sessions that week — time and sleep for studying."
        case .dayStatus(let status, _, _):
            status == "sick" ? "No training. Rest and recover — it never counts against you."
                : "Bodyweight workout, about 20 min — only if you feel like it."
        case .noGym: "Your planned workout with bodyweight exercises only. Skip it or do more — your call."
        case .practice(_, _, let happening):
            happening ? "Counted as practice; the gym part that day gets lighter." : "Your plan uses the free day — or rest, your call."
        case .goals: "Your training leans towards them (up to three)."
        case .season(let part, _):
            part == "pre" ? "Strength and speed for the season ahead from then; until then you build in the off-season."
                : part == "end" ? "A few lighter weeks after it, then building again."
                : "Training switches to short sessions that keep what you built, fresh for competitions."
        case .fatigue:
            "Leg or upper-body work stays lighter while it lasts. The morning check-in asks how it feels until it's back to normal."
        case .training:
            "Counted as what practice gave you, so the gym doesn't repeat it."
        case .workout:
            "Counted in your training: the next gym session knows what you already did."
        case .equipment:
            "Workouts on those days use only this. Your usual setup comes back by itself afterwards."
        case .time(_, let minutes):
            minutes >= 90 ? "Room for the full session." : "The session is built for that time — the most important work first."
        case .result:
            "Saved in Competitions with your record; add what went well there. The next focus points build on it."
        case .busy:
            "A day off in your week: gym days move to the days you have. Change it any time in Edit week."
        case .pushUps:
            "Added to your push-up counter in the Workout tab."
        case .competitionOff:
            "Taken out of Competitions; the days around it train normally again."
        case .wellAgain:
            "The first days back are easier and build up. Still feeling off? Rest longer — it never counts against you."
        }
    }

    // MARK: Apply

    /// "Practice was hard": a practice log for that day (effort only; how it
    /// went stays unsaid until the athlete adds it). An existing log keeps
    /// everything the athlete wrote; only its effort follows what they said.
    private func logToldPractice(on date: Date, level: Int) {
        guard let sport = athlete.activeSport?.sportSlug ?? athlete.sports.first?.sportSlug else { return }
        let day = DayKey.of(date)
        let hard = level >= 3 ? 4 : level <= 1 ? 2 : 3
        var log = PracticeLogStore.log(on: day, sportSlug: sport)
            ?? PracticeLog(day: day, sportSlug: sport, types: [], hard: hard, went: 0, mood: 0, note: "Told ATHLE")
        log.hard = hard
        // "Dry land was brutal": that day's practice was that kind (on the log and for the plan).
        // Only when the message names one kind: "dry land yesterday, on snow today" can't be split safely here.
        let named = SportLanguage.of(sport, format: athlete.activeSport?.formatSlug).kindsMentioned(in: text)
        if named.count == 1, let kind = named.first {
            log.kind = kind.name
            PracticeSchedule.setKind(kind.name, on: date)
        }
        // What was just told wins over an earlier evening's 0–10 that says otherwise.
        if let rpe = log.rpe, PracticeLog.hard(fromRPE: rpe) != hard { log.rpe = nil }
        PracticeLogStore.save(log)
    }

    /// "We won 3-1": onto that day's competition (or the one just before, told the
    /// morning after), or a new one for the day; what the athlete already wrote stays.
    private func saveResult(day date: Date, outcome: String, score: String?, placement: Int?, rating: Int?) {
        let calendar = Calendar.current
        let day = calendar.startOfDay(for: date)
        let recent = calendar.date(byAdding: .day, value: -1, to: day) ?? day
        let target: Competition
        if let same = athlete.competitions.first(where: { calendar.isDate($0.date, inSameDayAs: day) }) {
            target = same
        } else if calendar.isDateInToday(day),
                  let before = athlete.competitions.filter({ $0.date >= recent && $0.date < day && CompetitionStore.results()[$0.id] == nil })
                      .max(by: { $0.date < $1.date }) {
            target = before
        } else {
            let created = Competition(sportSlug: athlete.activeSport?.sportSlug ?? "general", date: day, kind: outcome == "placed" ? .meet : .game,
                                      isHome: true, notes: nil, athlete: athlete)
            modelContext.insert(created)
            target = created
        }
        var result = CompetitionStore.results()[target.id]
            ?? CompetitionResult(id: target.id, outcome: CompetitionResult.Outcome(rawValue: outcome) ?? .win, rating: rating ?? 0)
        result.outcome = CompetitionResult.Outcome(rawValue: outcome) ?? result.outcome
        if let score { result.score = score }
        if let placement { result.placement = placement }
        if let rating { result.rating = rating }
        result.savedAt = .now
        CompetitionStore.save(result)
        try? modelContext.save()
    }

    /// The message as day changes, when that is all it says and the days are ones the plan already covers (nil: apply as before).
    private func dayChanges(_ proposals: [TellParser.Proposal]) -> [DayChange]? {
        guard !proposals.isEmpty else { return nil }
        var out: [DayChange] = []
        for proposal in proposals {
            guard let changes = Self.dayChanges(proposal, sport: athlete.activeSport?.sportSlug), changes.allSatisfy({ DayChanges.covers($0.day) }) else { return nil }
            out += changes
        }
        let calendar = Calendar.current
        for index in out.indices {
            guard case .noGame(let word, _) = out[index].what, let gone = calledOff(out[index].day) else { continue }
            out[index].what = .noGame(word, id: gone.id)
        }
        for move in carried(proposals) {
            for index in out.indices {
                guard case .game(var game) = out[index].what, calendar.isDate(out[index].day, inSameDayAs: move.to) else { continue }
                game.kind = move.old.kind.rawValue
                game.note = game.note ?? move.old.notes
                game.moved = .init(id: move.old.id, isHome: move.old.isHome, sport: move.old.sportSlug)
                out[index].what = .game(game)
            }
        }
        // Two competitions on one day are two facts: the page holds one per day, so both are applied as they were said.
        let games = out.filter(\.what.isGame)
        guard Set(games.map(\.id)).count == games.count else { return nil }
        return out
    }

    /// One proposal as day changes, one per day (nil: it is about something else).
    static func dayChanges(_ proposal: TellParser.Proposal, sport: String? = nil, calendar: Calendar = .current) -> [DayChange]? {
        let event = AcademyContent.family(forSport: sport).tokens["Event"] ?? "Game"
        func each(_ from: Date, _ days: Int, _ what: DayChange.What) -> [DayChange] {
            (0..<max(1, min(days, 31))).compactMap { offset in
                calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: from)).map { DayChange(what, day: $0, source: .tellATHLE) }
            }
        }
        return switch proposal {
        case .practice(let from, let days, let happening): each(from, days, .practice(on: happening))
        case .time(let date, let minutes): each(date, 1, .minutes(minutes))
        case .noGym(let from, let days): each(from, days, .noGym)
        case .busy(let from, let days): each(from, days, .cantTrain)
        case .equipment(let from, let days, let tags) where days == 1: each(from, 1, .equipment(tags))
        case .competition(let date, let kind, let note, let hasTime):
            each(date, 1, .game(.init(kind: (kind == .game ? CompetitionKind.game : kind == .tournament ? .tournament : .meet).rawValue,
                                      word: kind == .tournament ? "Tournament" : kind == .meet && event == "Game" ? "Meet" : event,
                                      at: date, hasTime: hasTime, note: note)))
        case .competitionOff(let date): each(date, 1, .noGame(event))
        default: nil
        }
    }

    private func apply(_ proposals: [TellParser.Proposal]) {
        var lines: [String] = []
        let calendar = Calendar.current
        var statusDays: [(DayStatus, Date)] = []
        var awayDays: [(day: Date, kind: String)] = []
        // A head knock goes last, so no other status can replace the pause;
        // and nothing typed here lifts a pause that is already on.
        let paused = DayStatusStore.status() == .concussion
        // `proposals` are already the ticked changes.
        let chosen = proposals
        let isKnock: (TellParser.Proposal) -> Bool = { if case .headKnock = $0 { true } else { false } }
        // Pre-season before the season start, so a season day told together wins.
        let isPre: (TellParser.Proposal) -> Bool = { if case .season("pre", _) = $0 { true } else { false } }
        let ordered = chosen.filter(isPre) + chosen.filter { !isKnock($0) && !isPre($0) } + chosen.filter(isKnock)
        let toldSeasonStart = chosen.contains { if case .season("in", _) = $0 { true } else { false } }
        var exposures: [Date: UUID] = [:]
        var fatigues: [TellParser.Proposal] = []
        // Day statuses are confirmed only when they are really saved (not past, not replaced by a head knock).
        var statusLines: [String] = []
        var pastStatus = false
        let before = planLine()
        // Read before anything is taken out: a moved competition keeps what the athlete had on it.
        let moving = carried(ordered).map { move in
            DayChange.Game(kind: move.old.kind.rawValue, word: "", at: move.to, hasTime: true, note: move.old.notes,
                           moved: .init(id: move.old.id, isHome: move.old.isHome, sport: move.old.sportSlug))
        }
        let off = Dictionary(ordered.compactMap { proposal -> (Date, String)? in
            guard case .competitionOff(let day) = proposal, let gone = calledOff(day) else { return nil }
            return (day, gone.id)
        }, uniquingKeysWith: { first, _ in first })
        for proposal in ordered {
            switch proposal {
            case .competition(let date, let kind, let note, _):
                let stored = Self.stored(kind)
                DayChoiceStore.told(date, game: true)
                if let game = moving.first(where: { $0.at == date }) {
                    PlannedGame.add(game, for: athlete)
                    lines.append(title(proposal))
                    continue
                }
                // Told again ("match Saturday 4pm"): the one already there gets the time and note.
                if let same = athlete.competitions.first(where: { calendar.isDate($0.date, inSameDayAs: date) && $0.kind == stored }) {
                    if case .competition(_, _, _, true) = proposal { CalendarSync.keepAthleteVersion(of: same); same.date = date }
                    if let note, !note.isEmpty { same.notes = note }
                    try? modelContext.save()
                    lines.append(title(proposal))
                    continue
                }
                modelContext.insert(Competition(sportSlug: athlete.activeSport?.sportSlug ?? "general", date: date, kind: stored,
                                                isHome: true, notes: note, athlete: athlete))
                try? modelContext.save()
            case .pain(let areas, let level):
                // Added to today's report, never replacing it; the higher level wins.
                let new = areas.compactMap(PainArea.init(rawValue:))
                let told = PainLevel(rawValue: level) ?? .some
                let today = PainStore.report()
                let merged = (today?.areas ?? []) + new.filter { !(today?.areas ?? []).contains($0) }
                let order: [PainLevel] = [.little, .some, .lot]
                let higher = max(order.firstIndex(of: told) ?? 1, today.flatMap { order.firstIndex(of: $0.level) } ?? 0)
                PainStore.set(PainReport(day: DayKey.of(.now), areas: merged, level: order[higher]))
                HealthShare.send(kind: "pain", areas: merged, level: order[higher])
            case .headKnock:
                DayStatusStore.set(.concussion, days: nil)
                HealthShare.send(kind: "paused")
            case .examWeek(let date):
                ScheduleStore.setManualExamWeek(date, true)
            case .dayStatus(let status, let from, let days):
                guard !paused else {
                    lines.append("Training stays paused until a doctor clears you")
                    continue
                }
                guard let kind = DayStatus(rawValue: status) else { continue }
                var future = false
                for offset in 0..<max(1, min(days, 31)) {
                    guard let day = calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: from)) else { continue }
                    // Days already over stay as they were.
                    if day < calendar.startOfDay(for: .now) { pastStatus = true; continue }
                    statusDays.append((kind, day))
                    future = true
                }
                if future { statusLines.append(title(proposal)) }
                continue
            case .noGym(let from, let days):
                NoGymDays.add(from: from, days: days)
                for offset in 0..<max(1, min(days, 31)) {
                    if let day = calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: from)) { awayDays.append((day: day, kind: "noGym")) }
                }
            case .practice(let from, let days, let happening):
                for offset in 0..<max(1, min(days, 31)) {
                    if let day = calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: from)) {
                        PracticeOverride.set(happening, on: DayKey.of(day, calendar: calendar))
                        DayChoiceStore.told(day, practice: happening)
                    }
                }
            case .goals(let goals):
                var merged = goals.compactMap(Struggle.init(rawValue:))
                for goal in Struggles.selected where !merged.contains(goal) { merged.append(goal) }
                Struggles.selected = Array(merged.prefix(Struggles.maximum))
            case .season(let part, let from):
                guard let sport = athlete.activeSport else { continue }
                func weeks(_ n: Int, _ date: Date) -> Date { calendar.date(byAdding: .day, value: 7 * n, to: date) ?? date }
                switch part {
                case "pre":
                    PreSeasonStore.start = from
                    // The season itself comes after pre-season; if it isn't set that way yet, assume about eight weeks.
                    if !toldSeasonStart && sport.seasonStart <= from {
                        sport.seasonStart = weeks(8, from)
                    }
                case "end":
                    sport.seasonEnd = from
                    if sport.seasonStart >= from { sport.seasonStart = weeks(-16, from) }
                default:
                    sport.seasonStart = from
                    if let pre = PreSeasonStore.start, pre >= from { PreSeasonStore.start = nil }
                }
                if sport.seasonEnd <= weeks(4, sport.seasonStart) { sport.seasonEnd = weeks(20, sport.seasonStart) }
                try? modelContext.save()
            case .training(let date, let qualities, let level):
                let event = AthleteContextEvent(from: calendar.startOfDay(for: date), kind: .exposure, source: .tellATHLE,
                                                reported: [title(proposal)], qualities: qualities.compactMap(ContextQuality.init(rawValue:)),
                                                level: level, practice: true)
                AthleteContextStore.add(event)
                exposures[calendar.startOfDay(for: date)] = event.id
                DayChoiceStore.told(date, intensity: level >= 3 ? .hard : level <= 1 ? .light : .normal)
                // Saved as a practice too, so the training calendar and the twin see it (owner, 2026-11-26).
                logToldPractice(on: date, level: level)
            case .workout(let date, let patterns, let qualities, let names, let level, let minutes):
                // Saved as training (Training History, "Training done", body map), and as context for the plan.
                HealthWorkoutInbox.logTold(day: date, names: names, patterns: patterns, qualities: qualities, level: level,
                                           minutes: minutes, athlete: athlete, context: modelContext)
                savedWorkout = true
                AthleteContextStore.add(AthleteContextEvent(from: calendar.startOfDay(for: date), kind: .exposure, source: .tellATHLE,
                                                            reported: [title(proposal)], qualities: qualities.compactMap(ContextQuality.init(rawValue:)),
                                                            level: level, patterns: patterns, minutes: minutes))
            case .fatigue:
                // After the exposures, so tired legs link to the practice that tired them.
                fatigues.append(proposal)
            case .equipment(let from, let days, let tags):
                let start = calendar.startOfDay(for: from)
                AthleteContextStore.add(AthleteContextEvent(from: start, until: calendar.date(byAdding: .day, value: max(0, days - 1), to: start),
                                                            kind: .equipment, source: .tellATHLE, reported: [title(proposal)], equipment: tags))
            case .result(let date, let outcome, let score, let placement, let rating):
                saveResult(day: date, outcome: outcome, score: score, placement: placement, rating: rating)
            case .time(let date, let minutes):
                let start = calendar.startOfDay(for: date)
                AthleteContextStore.add(AthleteContextEvent(from: start, until: start, kind: .time, source: .tellATHLE,
                                                            reported: [title(proposal)], minutes: minutes))
            case .busy(let from, let days):
                for offset in 0..<max(1, min(days, 31)) {
                    if let day = calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: from)),
                       day >= calendar.startOfDay(for: .now), !BusyDays.contains(day, calendar: calendar) {
                        BusyDays.toggle(day, calendar: calendar)
                    }
                }
            case .pushUps(let date, let count):
                var log = PushUpStore.load()
                log.add(count, on: PushUpStore.today(date, calendar: calendar))
                PushUpStore.save(log)
            case .competitionOff(let date):
                let line = title(proposal)
                guard let gone = athlete.competitions.first(where: { $0.id == off[date] }) else { continue }
                CalendarSync.removeForAthlete(gone, context: modelContext)
                try? modelContext.save()
                lines.append(line.replacingOccurrences(of: "Remove the", with: "Removed the"))
                continue
            case .wellAgain:
                guard !paused, DayStatusStore.status() == .sick else { continue }
                DayStatusStore.set(.active, days: nil)
            }
            lines.append(title(proposal))
        }
        for case .fatigue(let date, let regions, let level) in fatigues {
            let day = calendar.startOfDay(for: date)
            AthleteContextStore.add(AthleteContextEvent(from: day, kind: .fatigue, source: .tellATHLE, reported: [title(.fatigue(day: date, regions: regions, level: level))],
                                                        regions: regions.compactMap(ContextRegion.init(rawValue:)), level: level,
                                                        relatedID: exposures[day]))
        }
        // Day statuses: consecutive days of one kind become one span (today's starts now, later ones wait).
        // A head knock told now keeps training paused: no other status replaces it.
        let sortedDays = chosen.contains(where: isKnock) ? [] : statusDays.sorted { $0.1 < $1.1 }
        if !chosen.contains(where: isKnock) { lines += statusLines }
        if pastStatus { lines.append("Days already over stay as they were") }
        var index = 0
        while index < sortedDays.count {
            let (status, start) = sortedDays[index]
            var count = 1
            while index + count < sortedDays.count, sortedDays[index + count].0 == status,
                  let next = calendar.date(byAdding: .day, value: count, to: start),
                  calendar.isDate(sortedDays[index + count].1, inSameDayAs: next) {
                count += 1
            }
            DayStatusStore.schedule(status, from: start, days: count)
            if status == .travel || status == .holiday {
                for offset in 0..<count {
                    if let day = calendar.date(byAdding: .day, value: offset, to: start) { awayDays.append((day: day, kind: status.rawValue)) }
                }
            }
            index += count
        }
        #if canImport(UserNotifications)
        if remind, !awayDays.isEmpty {
            let days = awayDays
            Task { await AwayReminders.schedule(days: days) }
        }
        #endif
        NotificationCenter.default.post(name: WeeklyPlan.inputsChanged, object: nil)
        onChanged()
        // What it did to today's plan, in one line (only when it changed).
        if let before, let after = planLine(), before.title != after.title || after.why != before.why, let why = after.why ?? before.why {
            adjusted = (before.title, after.title, before.title == after.title ? why : (after.why ?? why))
        }
        var shown: [String] = []
        for line in lines where !shown.contains(line) { shown.append(line) }
        withAnimation { applied = shown }
    }

    /// Today's plan in a few words, and the first thing the athlete told that shaped it.
    private func planLine() -> (title: String, why: String?)? {
        guard TodayEngine.isAvailable(catalogue),
              let result = TodayEngine.decision(athlete: athlete, sessions: athlete.sessions, catalogue: catalogue,
                                                plannedGymDay: plannedGymDay) else { return nil }
        let (decision, day) = result
        var title = AppLanguage.t(decision.sessionType.title)
        if let focus = decision.gymFocus { title += " · " + AppLanguage.t(focus.title) }
        else if decision.legBudget <= 1, [.gymDevelopment, .afterPractice].contains(decision.sessionType) { title += tr(" · light on the legs") }
        return (title, PlanExplanation.contextLines(Set(decision.reasons), day: day, decision: decision).first)
    }
}
