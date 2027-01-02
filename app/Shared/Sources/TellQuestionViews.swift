import SwiftUI

/// One thing Tell ATHLE asks: opened by a tile, or because the words left one thing out.
enum TellQuestion: Hashable, Identifiable {
    case workout(day: Date, level: Int?, minutes: Int?)
    case practice(day: Date)
    case tired(day: Date)
    case game(kind: TellParser.CompetitionWord, note: String?, hour: Int?, minute: Int?, among: [Date] = [])
    case finals(days: [Date], kind: TellParser.CompetitionWord, hour: Int?, minute: Int?)
    case gameMoved(kind: TellParser.CompetitionWord, from: Date?)
    case minutes(day: Date)
    case less(day: Date, choices: [TellPage.Less])
    case pain(level: String?)
    case headHit
    case cannotTrain
    case sick
    case noGym
    case exams
    case season(String)
    case extraPractice

    var id: Self { self }

    init(_ ask: TellParser.Ask) {
        switch ask {
        case .painPlace(let level): self = .pain(level: level == "some" ? nil : level)
        case .tiredPlace(let day, _): self = .tired(day: day)
        case .gameDay(let kind, let note, let hour, let minute, let among): self = .game(kind: kind, note: note, hour: hour, minute: minute, among: among)
        case .finals(let days, let kind, let hour, let minute): self = .finals(days: days, kind: kind, hour: hour, minute: minute)
        case .seasonDay(let part): self = .season(part)
        case .headHit: self = .headHit
        case .lessToday(let day): self = .less(day: day, choices: TellPage.lessChoices(planned: nil))
        }
    }

    /// Understood, one thing missing: nothing is assumed when it stays open.
    init(_ need: TellParser.Need) {
        let day = need.day ?? Calendar.current.startOfDay(for: .now)
        switch need.kind {
        case .newGameDay: self = .gameMoved(kind: need.competition, from: need.day)
        case .minutesNow: self = .minutes(day: day)
        case .whatWasTrained: self = .workout(day: day, level: need.level, minutes: nil)
        }
    }
}

/// What an answer brings: changes to confirm, a moved game to look up, or signs that never wait for a plan.
struct TellAnswer {
    var proposals: [TellParser.Proposal] = []
    var moves: [TellParser.Move] = []
    var emergency = false
}

/// One question on one page: big words to tap, the button moves on. Nothing is chosen beforehand except what was said.
struct TellQuestionView: View {
    let question: TellQuestion
    let words: TellPage.Words
    /// Today's workout from the plan, when it is still to come.
    var plannedWorkout: () -> TellPage.PlannedWorkout? = { nil }
    let onAnswer: (TellAnswer) -> Void
    let onSkip: () -> Void

    @State private var parts: Set<TellPage.Part> = []
    @State private var planned: TellPage.PlannedWorkout?
    @State private var level: Int?
    @State private var minutes: Int?
    @State private var running = false
    @State private var jumping = false
    @State private var regions: Set<String> = []
    @State private var days: Set<Date> = []
    @State private var picking = false
    @State private var picked = Calendar.current.startOfDay(for: .now)
    @State private var hasTime = false
    @State private var time = Calendar.current.date(bySettingHour: 16, minute: 0, second: 0, of: .now) ?? .now
    @State private var areas: Set<PainArea> = []
    @State private var painLevel: PainLevel?
    @State private var head = false
    @State private var chest = false
    @State private var week: Int?
    @State private var length: Int?

    private let calendar = Calendar.current
    private var today: Date { calendar.startOfDay(for: .now) }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.xl) {
            switch question {
            case .workout(let day, _, _): workout(day)
            case .practice(let day): practice(day)
            case .tired(let day): tired(day)
            case .game: game
            case .finals(let days, let kind, let hour, let minute): finals(days, kind, hour, minute)
            case .gameMoved: QuestionTitle("Which day is it now?"); whenPicker
            case .minutes(let day):
                QuestionTitle("How long can you train?", hint: words.When(day))
                chips([15, 25, 35, 45, 60].map { ($0, tr("\($0) min")) }, selection: $minutes)
            case .less(let day, let choices):
                QuestionTitle("What would help?", hint: words.When(day))
                VStack(spacing: Space.xs) {
                    // One tap each: nothing is saved before the page that shows the day as it would be.
                    ForEach(choices, id: \.self) { choice in
                        Button { onAnswer(TellAnswer(proposals: choice.proposal(day: day).map { [$0] } ?? [])) } label: {
                            Text(choice.title).frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.secondary)
                    }
                }
            case .pain: pain
            case .headHit: headHit
            case .cannotTrain: QuestionTitle("Which days can't you train?"); dayChips(count: 7)
            case .sick: sick
            case .noGym: QuestionTitle("Which days have no gym?"); dayChips(count: 7)
            case .exams: exams
            case .season(let part): season(part)
            case .extraPractice: QuestionTitle("Which day is the extra practice?"); dayChips(count: 7)
            }
            if !answersInOneTap {
                Button { finish() } label: { HeroCTALabel("Next") }
                    .buttonStyle(.primary)
                    .disabled(!ready)
            }
            // "Keep my plan" is the way past that question.
            if !isLess {
                // Skipping the minutes leaves the workout as it is: the button says so.
                Button(isMinutes ? AppLanguage.t("Keep my plan") : AppLanguage.t("Skip"), action: onSkip)
                    .buttonStyle(.quiet)
                    .frame(maxWidth: .infinity)
            }
        }
        .onAppear(perform: startWithWhatWasSaid)
    }

    private var isLess: Bool { if case .less = question { true } else { false } }
    private var isFinals: Bool { if case .finals = question { true } else { false } }
    private var isMinutes: Bool { if case .minutes = question { true } else { false } }
    private var answersInOneTap: Bool { question == .headHit || isLess || isFinals }

    private func startWithWhatWasSaid() {
        switch question {
        case .workout(let day, let said, let length):
            level = said
            minutes = length
            if calendar.isDateInToday(day) { planned = plannedWorkout() }
        case .game(_, _, let hour?, let minute, _):
            hasTime = true
            time = calendar.date(bySettingHour: hour, minute: minute ?? 0, second: 0, of: .now) ?? time
        case .pain(let said): painLevel = said.flatMap(PainLevel.init(rawValue:))
        default: break
        }
    }

    // MARK: Pages

    @ViewBuilder private func workout(_ day: Date) -> some View {
        QuestionTitle("What did you train?", hint: words.When(day))
        // One tap says what and how long; how hard it was only they know.
        if let planned {
            let on = parts == Set(planned.parts) && minutes == planned.minutes
            row("As planned", detail: (planned.parts.map { AppLanguage.t($0.title) } + (planned.minutes.map { [tr("\($0) min")] } ?? [])).joined(separator: " · "), on: on) {
                parts = on ? [] : Set(planned.parts)
                minutes = on ? nil : planned.minutes
            }
        }
        ChoiceGrid(TellPage.Part.allCases, title: \.title, isSelected: { parts.contains($0) }) { part in
            if parts.contains(part) { parts.remove(part) } else { parts.insert(part) }
        }
        label("How hard?")
        chips([(1, "Easy"), (2, "OK"), (3, "Hard")], selection: $level)
        label("How long? (optional)")
        chips([15, 30, 45, 60, 90].map { ($0, tr("\($0) min")) }, selection: $minutes)
    }

    @ViewBuilder private func practice(_ day: Date) -> some View {
        QuestionTitle("How was practice?", hint: words.When(day))
        ChoiceGrid([1, 2, 3], title: { $0 == 1 ? "Easy" : $0 == 2 ? "Normal" : "Hard" }, isSelected: { level == $0 }) { level = $0 }
        label("Was there a lot of one thing? (optional)")
        HStack(spacing: Space.xs) {
            chip("Lots of running", on: running) { running.toggle() }
            chip("Lots of jumping", on: jumping) { jumping.toggle() }
        }
    }

    @ViewBuilder private func tired(_ day: Date) -> some View {
        QuestionTitle("What feels tired?", hint: words.When(day))
        ChoiceGrid(["legs", "upperBody", "wholeBody"], title: { $0 == "legs" ? "Legs" : $0 == "upperBody" ? "Upper body" : "Everywhere" },
                   isSelected: { regions.contains($0) }) { regions = [$0] }
        label("How much?")
        chips([(1, "A little"), (3, "A lot")], selection: $level)
    }

    @ViewBuilder private var game: some View {
        if case .game(let kind, let note, _, _, _) = question {
            QuestionTitle(tr("Which day is the \(words.kindWord(kind))?"), hint: note)
        }
        whenPicker
    }

    /// Today, tomorrow, the coming Saturday, or any day; the time when they know it.
    @ViewBuilder private var whenPicker: some View {
        let saturday = TellParser.nextWeekday(7, after: today, skipThisWeek: false, calendar: calendar)
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: today) ?? today
        // The day it was on is no answer to "which day is it now?".
        let was: Date? = if case .gameMoved(_, let from) = question { from.map { calendar.startOfDay(for: $0) } } else { nil }
        let near = ([today, tomorrow] + (saturday > tomorrow ? [saturday] : [])).filter { $0 != was }
        // "A game next week": the days of that week, and more than one of them if it is more than one game.
        let among: [Date] = if case .game(_, _, _, _, let open) = question { open } else { [] }
        FlowLayout(spacing: Space.xs) {
            ForEach(among, id: \.self) { day in
                chip(words.When(day), on: !picking && days.contains(day)) {
                    if picking { picking = false; days = [day] } else if days.contains(day) { days.remove(day) } else { days.insert(day) }
                }
            }
            ForEach(among.isEmpty ? near : [], id: \.self) { day in
                chip(words.When(day), on: !picking && days == [day]) { days = [day]; picking = false }
            }
            chip("Pick a day", on: picking) { picking = true; days = [picked] }
        }
        if picking {
            DatePicker(selection: $picked, in: today..., displayedComponents: .date) { Text("Day") }
                .tint(AppTheme.controlOn)
                .onChange(of: picked) { days = [calendar.startOfDay(for: picked)] }
        }
        Toggle("I know the time", isOn: $hasTime)
            .tint(AppTheme.controlOn)
        if hasTime {
            DatePicker(selection: $time, displayedComponents: .hourAndMinute) { Text("Start time") }
                .tint(AppTheme.accent)
        }
    }

    @ViewBuilder private var pain: some View {
        QuestionTitle("Where does it hurt?", hint: "Not normal sore muscles.")
        VStack(spacing: Space.xs) {
            row("Head: a knock, or feeling dizzy", on: head) { head.toggle() }
            row("Chest pain, or trouble breathing", on: chest) { chest.toggle() }
        }
        FlowLayout(spacing: Space.xs) {
            ForEach(PainArea.allCases.filter { $0 != .head && $0 != .chest }) { area in
                chip(area.title, on: areas.contains(area)) { if areas.contains(area) { areas.remove(area) } else { areas.insert(area) } }
            }
        }
        if !areas.isEmpty {
            label("How much?")
            HStack(spacing: Space.xs) {
                ForEach(PainLevel.allCases) { step in chip(step.title, on: painLevel == step) { painLevel = step } }
            }
        }
        Text(TellSafety.pain)
            .font(.footnote.weight(.medium))
            .foregroundStyle(AppTheme.danger)
            .fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder private var headHit: some View {
        QuestionTitle("Did you hit your head?", hint: "Or did somebody or something hit it?")
        VStack(spacing: Space.xs) {
            Button { onAnswer(TellAnswer(proposals: [.headKnock])) } label: { Text("Yes, or I'm not sure").frame(maxWidth: .infinity) }
                .buttonStyle(.secondary)
            Button { onAnswer(TellAnswer()) } label: { Text("No").frame(maxWidth: .infinity) }
                .buttonStyle(.secondary)
        }
    }

    @ViewBuilder private func finals(_ days: [Date], _ kind: TellParser.CompetitionWord, _ hour: Int?, _ minute: Int?) -> some View {
        QuestionTitle("School or sport?", hint: days.first.map(words.When))
        VStack(spacing: Space.xs) {
            Button { onAnswer(TellAnswer(proposals: days.prefix(1).map { .examWeek($0) })) } label: { Text("Exams at school").frame(maxWidth: .infinity) }
                .buttonStyle(.secondary)
            Button {
                onAnswer(TellAnswer(proposals: days.map { TellPage.game(day: $0, kind: kind, note: nil, hour: hour, minute: minute) }))
            } label: { Text("A final in my sport").frame(maxWidth: .infinity) }
                .buttonStyle(.secondary)
        }
    }

    @ViewBuilder private var sick: some View {
        QuestionTitle("How long?", hint: "I'm sick")
        chips([(1, "Just today"), (3, "3 days"), (7, "A week")], selection: $length)
    }

    @ViewBuilder private var exams: some View {
        QuestionTitle("Which week are your exams?")
        chips([(0, "This week"), (1, "Next week")], selection: $week)
    }

    @ViewBuilder private func season(_ part: String) -> some View {
        QuestionTitle(part == "pre" ? "When does pre-season start?" : part == "end" ? "When did the season end, or when will it?" : "When does the season start?")
        DatePicker(selection: $picked, displayedComponents: .date) { Text("Day") }
            .calendarDatePickerStyle()
            .tint(AppTheme.controlOn)
    }

    // MARK: Pieces

    private func label(_ text: String) -> some View {
        Text(text)
            .font(.headline)
            .foregroundStyle(AppTheme.ink)
            .accessibilityAddTraits(.isHeader)
    }

    private func chip(_ title: String, on: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(on ? AppTheme.onAccent : AppTheme.ink)
                .padding(.horizontal, Space.m)
                .frame(minHeight: Layout.barButton)
                .background { if on { Capsule().fill(AppTheme.accent) } }
                .glassCapsule()
                .contentShape(Capsule())
        }
        .buttonStyle(.pressable)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private func chips(_ options: [(Int, String)], selection: Binding<Int?>) -> some View {
        FlowLayout(spacing: Space.xs) {
            ForEach(options, id: \.0) { option in
                chip(option.1, on: selection.wrappedValue == option.0) { selection.wrappedValue = option.0 }
            }
        }
    }

    private func row(_ title: String, detail: String? = nil, on: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: Space.s) {
                VStack(alignment: .leading, spacing: Space.xxs) {
                    Text(title)
                        .font(.body.weight(.medium))
                        .foregroundStyle(AppTheme.ink)
                    if let detail {
                        Text(verbatim: detail)
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.secondaryText)
                    }
                }
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: Space.xs)
                CheckPuck(on: on)
            }
            .padding(.horizontal, Layout.tile)
            .padding(.vertical, Space.s)
            .frame(minHeight: 56)
            .glassSurface()
            .contentShape(Rectangle())
        }
        .buttonStyle(.pressable)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private func dayChips(count: Int) -> some View {
        FlowLayout(spacing: Space.xs) {
            ForEach((0..<count).compactMap { calendar.date(byAdding: .day, value: $0, to: today) }, id: \.self) { day in
                chip(words.When(day), on: days.contains(day)) { if days.contains(day) { days.remove(day) } else { days.insert(day) } }
            }
        }
    }

    // MARK: Answer

    private var ready: Bool {
        switch question {
        case .workout: !parts.isEmpty && level != nil
        case .practice: level != nil
        case .tired: !regions.isEmpty && level != nil
        case .game, .gameMoved, .cannotTrain, .noGym, .extraPractice: !days.isEmpty
        case .minutes: minutes != nil
        case .pain: head || chest || (!areas.isEmpty && painLevel != nil)
        case .sick: length != nil
        case .exams: week != nil
        case .season, .headHit, .less, .finals: true
        }
    }

    private func finish() {
        var answer = TellAnswer()
        let clock = calendar.dateComponents([.hour, .minute], from: time)
        let chosen = days.sorted()
        switch question {
        case .workout(let day, _, _):
            answer.proposals = [TellPage.workout(day: day, parts: Array(parts), level: level ?? 2, minutes: minutes)]
        case .practice(let day):
            answer.proposals = [TellPage.practice(day: day, level: level ?? 2, running: running, jumping: jumping)]
        case .tired(let day):
            answer.proposals = [.fatigue(day: day, regions: Array(regions), level: level ?? 2)]
        case .game(let kind, let note, _, _, _):
            answer.proposals = chosen.map { TellPage.game(day: $0, kind: kind, note: note, hour: hasTime ? clock.hour : nil, minute: hasTime ? clock.minute : nil) }
        case .gameMoved(let kind, let from):
            if let day = chosen.first {
                let at = hasTime ? calendar.date(bySettingHour: clock.hour ?? 0, minute: clock.minute ?? 0, second: 0, of: day) ?? day : day
                answer.moves = [TellParser.Move(from: from, to: at, hasTime: hasTime, kind: kind, sentence: "")]
            }
        case .minutes(let day): answer.proposals = minutes.map { [.time(day: day, minutes: $0)] } ?? []
        case .pain:
            if head { answer.proposals.append(.headKnock) }
            if chest { answer.emergency = true }
            let places = (chest ? [PainArea.chest] : []) + PainArea.allCases.filter(areas.contains)
            if !places.isEmpty { answer.proposals.append(.pain(areas: places.map(\.rawValue), level: chest ? PainLevel.lot.rawValue : (painLevel ?? .some).rawValue)) }
            if chest, !head { answer.proposals.append(.busy(from: today, days: 1)) }
        case .cannotTrain: answer.proposals = chosen.map { .busy(from: $0, days: 1) }
        case .noGym: answer.proposals = chosen.map { .noGym(from: $0, days: 1) }
        case .extraPractice: answer.proposals = chosen.map { .practice(from: $0, days: 1, happening: true) }
        case .sick: answer.proposals = [.dayStatus("sick", from: today, days: length ?? 1)]
        case .exams: answer.proposals = [.examWeek(calendar.date(byAdding: .day, value: 7 * (week ?? 0), to: today) ?? today)]
        case .season(let part): answer.proposals = [.season(part, from: calendar.startOfDay(for: picked))]
        case .headHit, .less, .finals: break
        }
        onAnswer(answer)
    }
}
