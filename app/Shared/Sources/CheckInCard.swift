import SwiftData
import SwiftUI

extension DailyLoop {
    /// Today's readiness for this athlete: the morning check-in (against
    /// their own normal after a week), reported pain and last night's
    /// reflection. Nil before anything is known.
    @MainActor
    static func today(_ athlete: Athlete, now: Date = .now) -> (level: TodayReadiness, reason: String)? {
        let checkIn = AthleteStats.todaysCheckIn(athlete)
        let answers = checkIn.map {
            MorningAnswers(sleepQuality: $0.sleepQuality, sleepHours: $0.sleepHours, energy: $0.energy, soreness: $0.soreness, stress: $0.stress)
        }
        return readiness(answers: answers, personalBand: checkIn?.readinessBand, pain: PainStore.report(on: now),
                         yesterday: MindsetStore.yesterdaySignal(now: now),
                         painFollowUp: PainFollowUp.pending(on: now),
                         wearable: WearableLoad.reason(ExternalWorkoutStore.recent, now: now,
                                                       age: PlanGenerator.ageInYears(birthDate: athlete.birthDate, now: now),
                                                       practiceToday: PracticeSchedule.hasPractice(on: now) ? PracticeSchedule.time(on: now) : nil),
                         measuredSleep: MeasuredSleepStore.recent(now: now))
    }

    /// How today's training is adjusted (nil: as planned).
    @MainActor
    static func todayBand(_ athlete: Athlete) -> ReadinessBand? {
        guard let level = today(athlete)?.level, level > .normal else { return nil }
        return level.band
    }
}

/// The morning check-in on three pages (#40, decision 6, F055): anything wrong, how you slept, how you feel. With a usual to
/// compare with it is two: anything wrong, then "What's different?" (F060). A tap only selects, Next or Save moves on,
/// nothing is chosen before a tap. Pain and being sick are saved on their page, so closing never loses them (B065). Checking
/// in again the same day edits the day's answers.
struct CheckInSheet: View {
    let athlete: Athlete

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.workoutContext) private var workoutContext

    enum Step: Hashable { case safety, sleep, feel, different, result }

    /// The morning these answers are about: left open overnight, the sheet closes instead of saving them as today's.
    @State private var openedDay = DayKey.of(.now)
    @State private var step: Step = .safety
    /// Which way the last step went: Back slides in from the left.
    @State private var forward = true

    // Page 1
    /// At most two follow-ups on what the athlete told ATHLE, each with its reason: only what can change today's plan.
    @State private var contextQuestions: [ContextQuestion]
    @State private var contextAnswers: [UUID: ContextQuestion.Answer] = [:]
    @State private var safety: StartQuestions
    /// Answered today already, before a workout or in an earlier check-in: one line with "Change".
    @State private var alreadyTold: Bool
    @State private var pain = PainVisit()
    @State private var painSaved = false
    @State private var showingPain = false
    @State private var askSave = false

    // Page 2 and 3
    @State private var sleepHours: CheckInOption?
    @State private var sleepQuality: CheckInOption?
    @State private var energy: CheckInOption?
    @State private var soreness: CheckInOption?
    @State private var stress: CheckInOption?
    @State private var different: Set<CheckInDifferent>
    /// The athlete's usual answers (median of the last 14 days' answered check-ins; nil: not enough yet).
    private let usual: (sleepQuality: Int, energy: Int, soreness: Int, stress: Int)?
    /// Hours slept from Apple Health: said instead of asked.
    @State private var healthHours: Double?
    /// Resting heart rate and the other signs read the careful way (two nights, own usual; `HeartSignals`).
    @State private var heart: HeartMorning?
    @State private var canConnectHealth = false
    @State private var showingHealth = false

    // The last page
    @State private var minutesBefore: Int?
    @State private var saveCount = 0
    @State private var result: CheckInResult?
    @State private var resultFacts: DayFacts?
    @State private var catalogue = Catalogue()
    @State private var preview: PreviewBox?
    /// Started from the exercises: opens once their page is gone.
    @State private var starting: LiveSessionLaunch?
    @State private var live: LiveSessionLaunch?
    @State private var showingChange = false
    @State private var showingHelp = false

    init(athlete: Athlete) {
        self.athlete = athlete
        _contextQuestions = State(initialValue: AthleteContextStore.questions(athlete: athlete))
        usual = QuickCheckIn.usual(athlete)
        // A one-tap morning saved the athlete's usual, not answers: reopened, the felt questions start empty (saving would
        // turn the usual into answers). What was answered stays; what was left as the usual starts empty too.
        let existing = OneTapCheckIns.isWholeDay(.now) ? nil : AthleteStats.todaysCheckIn(athlete)
        let assumed = existing == nil ? [] : OneTapCheckIns.items(on: .now)
        func kept(_ item: CheckInDifferent, _ value: Int?, _ options: [CheckInOption]) -> CheckInOption? {
            assumed.contains(item.answerName) ? nil : CheckInOptions.nearest(value.map(Double.init), in: options)
        }
        // Hours nobody told ("Not sure") aren't stored: they show as that answer again.
        let slept = existing.map { $0.sleepHours ?? 0 }
        _sleepHours = State(initialValue: assumed.contains(CheckInDifferent.sleep.answerName) ? nil : CheckInOptions.nearest(slept, in: CheckInWords.sleepHours))
        _sleepQuality = State(initialValue: kept(.sleep, existing?.sleepQuality, CheckInWords.sleepQuality))
        _energy = State(initialValue: kept(.energy, existing?.energy, CheckInWords.energy))
        _soreness = State(initialValue: kept(.soreness, existing?.soreness, CheckInWords.soreness))
        _stress = State(initialValue: kept(.stress, existing?.stress, CheckInWords.stress))
        _different = State(initialValue: existing == nil ? [] : Set(CheckInDifferent.allCases.filter { !assumed.contains($0.answerName) }))
        let sick = IllnessStore.answer()
        _safety = State(initialValue: StartQuestions(openPlaces: DayFactsBuilder.pain().places, sick: sick))
        _alreadyTold = State(initialValue: sick != nil && UserDefaults.standard.string(forKey: StartQuestions.key) == DayKey.of(.now))
    }

    private var quick: Bool { usual != nil }
    private var steps: [Step] { quick ? [.safety, .different] : [.safety, .sleep, .feel] }
    private var progress: Double { Double((steps.firstIndex(of: step) ?? 0) + 1) / Double(steps.count + 1) }
    private var isStillToday: Bool { DayKey.of(.now) == openedDay }
    /// Any body sign: energy is asked, never assumed (T12).
    private var heartSign: Bool { (heart?.signs ?? 0) > 0 }
    /// A follow-up covers the legs, so its answer stands in for "Sore muscles".
    private var legsAsked: Bool { contextQuestions.contains { $0.covers.contains(.lower) } }

    var body: some View {
        ZStack {
            page
                .questionFlowPage(step)
                .id(step)
                .transition(.asymmetric(insertion: .moving(.move(edge: forward ? .trailing : .leading).combined(with: .opacity)), removal: .opacity))
        }
        // Only the question moves between steps; the bar and the button stay where they are.
        .questionFlowHost(step)
        .sensoryFeedback(trigger: saveCount) { _, _ in result?.kind == .held || result?.kind == .pain ? Haptics.attention : Haptics.done }
        .task {
            if catalogue.itemsBySlug.isEmpty { catalogue = CatalogueLoader.load(from: AppConfig.packsDirectory()) }
            if minutesBefore == nil {
                minutesBefore = TodayEngine.todaysPick(athlete: athlete, week: PlanStore.shared.thisWeek, catalogue: catalogue)?.session.estimatedMinutes
            }
            canConnectHealth = await HealthKitManager.shared.needsAuthorization()
            await loadHealth()
        }
        // Something picked on the first page isn't lost to a swipe.
        .interactiveDismissDisabled(hasUnsaved)
        .painPage(isPresented: $showingPain) {
            pain.saved()
            painSaved = true
            safety.hurts = true
        }
        .onChange(of: showingPain) { _, open in
            // The head was hit: the pause is on, and there is nothing left to ask this morning.
            if !open, DayStatusStore.status() == .concussion { finish() }
        }
        .sheet(isPresented: $showingHealth) {
            HealthPermissionView(onFinished: {
                canConnectHealth = false
                Task { await loadHealth() }
            })
        }
        .confirmationDialog(AppLanguage.t("Save this first?"), isPresented: $askSave, titleVisibility: .visible) {
            Button("Save") {
                saveSafety()
                dismiss()
            }
            Button("Don't save", role: .destructive) { dismiss() }
            Button("Cancel", role: .cancel) {}
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active, !isStillToday { dismiss() }
        }
    }

    @ViewBuilder
    private var page: some View {
        switch step {
        case .safety: safetyPage
        case .sleep:
            QuestionPage(progress: progress, question: "How did you sleep?", buttonEnabled: sleepAnswered, onClose: { dismiss() }, onBack: back,
                         onButton: next, tone: .body) { sleepRows }
        case .feel:
            QuestionPage(progress: progress, question: "How do you feel?", buttonTitle: "Save",
                         buttonEnabled: energy != nil && (soreness != nil || legsAsked) && stress != nil,
                         onClose: { dismiss() }, onBack: back, onButton: next, tone: .body) {
                row(.energy)
                if !legsAsked { row(.soreness) }
                row(.stress)
            }
        case .different: differentPage
        case .result: resultPage
        }
    }

    // MARK: 1 Anything wrong today?

    private var contextAnswered: Bool { contextQuestions.allSatisfy { contextAnswers[$0.id] != nil } }
    private var safetyAnswered: Bool { contextAnswered && (alreadyTold || safety.isComplete) }
    /// Picked on the first page and not saved yet (pain itself is saved on its own page).
    private var hasUnsaved: Bool {
        step == .safety && !alreadyTold && (safety.sick != IllnessStore.answer() || !safety.gone.isEmpty)
    }

    private var safetyPage: some View {
        QuestionPage(progress: progress, question: "Anything wrong today?", buttonEnabled: safetyAnswered,
                     onClose: { if hasUnsaved { askSave = true } else { dismiss() } }, onButton: next, tone: .body) {
            ForEach(contextQuestions) { followUp($0) }
            if alreadyTold {
                RowGroup {
                    PlainRow(title: "Already told", value: AppLanguage.t("Change"), mark: .done, opens: false) { askAgain() }
                }
                Text(verbatim: toldLine)
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                if !safety.openPlaces.isEmpty { PainNowRows(places: safety.openPlaces, gone: $safety.gone) }
                VStack(alignment: .leading, spacing: Space.s) {
                    QuestionLabel(safety.openPlaces.isEmpty ? "Does anything hurt?" : "Anything else that hurts?", detail: "Not normal sore muscles.")
                    FitRow(spacing: Space.xs) {
                        // What was saved a moment ago is never taken away by a No: that is "Tapped by mistake", or "Gone" later.
                        ChoicePill(title: "No", isSelected: safety.hurts == false) { safety.hurts = false }
                            .disabled(painSaved)
                        ChoicePill(title: "Yes", isSelected: safety.hurts == true) {
                            pain.opens()
                            showingPain = true
                        }
                        .accessibilityIdentifier("checkin.hurts.yes")
                    }
                    if painSaved, let report = PainStore.report() {
                        Text(verbatim: tr("Already saved: \(PainNames.list(report.areas))"))
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if painSaved, pain.canTakeBack {
                        QuietLink("Tapped by mistake") {
                            pain.takeBack()
                            painSaved = false
                            safety.hurts = nil
                        }
                    }
                }
                VStack(alignment: .leading, spacing: Space.s) {
                    QuestionLabel("Are you sick, or told to rest?", detail: "By a doctor, athletic trainer or coach.")
                    FitRow(spacing: Space.xs) {
                        ForEach([IllnessAnswer.no, .unsure, .yes], id: \.self) { answer in
                            ChoicePill(title: answer.title, isSelected: safety.sick == answer) { safety.sick = answer }
                        }
                    }
                }
            }
        }
    }

    /// The questions again, from what is saved now.
    private func askAgain() {
        safety = StartQuestions(openPlaces: DayFactsBuilder.pain().places, sick: IllnessStore.answer())
        painSaved = false
        alreadyTold = false
    }

    /// "Still hurts: Knee", or that nothing does, and the answer about being sick.
    private var toldLine: String {
        let places = DayFactsBuilder.pain().places
        let hurts = places.isEmpty ? tr("Nothing hurts.") : tr("Hurts: \(PainNames.list(places))")
        switch IllnessStore.answer() {
        case .yes?: return hurts + "\n" + tr("Sick, or told to rest.")
        case .unsure?: return hurts + "\n" + tr("Not sure if you're sick.")
        default: return hurts + "\n" + tr("Not sick.")
        }
    }

    /// A follow-up with its reason, in front of the pain question: it uncovers pain.
    private func followUp(_ question: ContextQuestion) -> some View {
        VStack(alignment: .leading, spacing: Space.s) {
            QuestionLabel(question.question, detail: [question.eyebrow, question.context].compactMap { $0 }.map { AppLanguage.t($0) }.joined(separator: " · "))
            AnswerList(question.options.map(\.answer), title: { (answer: ContextQuestion.Answer) -> String in
                question.options.first { $0.answer == answer }?.title ?? ""
            }, isSelected: { (answer: ContextQuestion.Answer) -> Bool in contextAnswers[question.id] == answer }) { answerContext(question, $0) }
            if contextAnswers[question.id] == .worse {
                // Worse can mean pain, and pain is never trained through.
                Text("Does it hurt, or is it tired? If it hurts, tap Yes below.")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func answerContext(_ question: ContextQuestion, _ answer: ContextQuestion.Answer) {
        contextAnswers[question.id] = answer
        // It may be pain: the question below is asked again, whatever was said before a workout.
        if answer == .worse, alreadyTold { askAgain() }
        guard question.covers.contains(.lower) else { return }
        // The most tired legs answer sets how sore they are.
        let values = contextQuestions.filter { $0.covers.contains(.lower) }.compactMap { contextAnswers[$0.id] }.map { AthleteContext.soreness(for: $0) }
        soreness = CheckInOptions.nearest(Double(values.max() ?? 1), in: CheckInWords.soreness)
    }

    /// What was answered on the first page counts from here on, not only after the last page.
    private func saveSafety() {
        guard isStillToday, !alreadyTold else { return }
        if safety.isComplete {
            PainIntake.save(safety)
            // Back from page 2 it reads "Already told · Change".
            alreadyTold = true
        } else {
            if let sick = safety.sick { IllnessStore.set(sick) }
            if !safety.closed.isEmpty { PainIntake.gone(safety.closed) }
            PainIntake.changed()
        }
    }

    // MARK: 2 How did you sleep?

    private var sleepAnswered: Bool { sleepQuality != nil && (healthHours != nil || sleepHours != nil) }

    @ViewBuilder
    private var sleepRows: some View {
        if let healthHours {
            // Measured: said, not asked. How well isn't how long, so that stays a question.
            Text(verbatim: tr("\(SleepMath.label(healthHours)), from Apple Health"))
                .font(.title3)
                .foregroundStyle(AppTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
        } else {
            WordRow(title: "How long?", options: CheckInWords.sleepHours, selected: $sleepHours)
            if canConnectHealth {
                RowGroup { PlainRow(title: "Fill in from Apple Health") { showingHealth = true } }
            }
        }
        WordRow(title: "How well?", options: CheckInWords.sleepQuality, selected: $sleepQuality,
                usual: usual.flatMap { CheckInOptions.nearest(Double($0.sleepQuality), in: CheckInWords.sleepQuality) })
    }

    // MARK: 3 How do you feel?

    @ViewBuilder
    private func row(_ item: CheckInDifferent) -> some View {
        switch item {
        case .sleep: sleepRows
        case .energy:
            if let note = heart?.note {
                // Two signs: the calm sentence, where the athlete answers how they feel.
                bodyNote(note)
            } else if heartSign, quick {
                bodyNote("Your heart was a little off its usual. How is your energy?")
            }
            WordRow(title: "Energy", options: CheckInWords.energy, selected: $energy,
                    usual: usual.flatMap { CheckInOptions.nearest(Double($0.energy), in: CheckInWords.energy) })
        case .soreness:
            WordRow(title: "Sore muscles", options: CheckInWords.soreness, selected: $soreness,
                    usual: usual.flatMap { CheckInOptions.nearest(Double($0.soreness), in: CheckInWords.soreness) })
        case .stress:
            WordRow(title: "Stress", options: CheckInWords.stress, selected: $stress,
                    usual: usual.flatMap { CheckInOptions.nearest(Double($0.stress), in: CheckInWords.stress) })
        }
    }

    private func bodyNote(_ text: String) -> some View {
        Text(text)
            .font(.body)
            .foregroundStyle(AppTheme.ink)
            .fixedSize(horizontal: false, vertical: true)
    }

    // MARK: What's different?

    private var openRows: Set<CheckInDifferent> { CheckInDifferent.open(different, heartSign: heartSign) }

    private func isAnswered(_ item: CheckInDifferent) -> Bool {
        switch item {
        case .sleep: sleepAnswered
        case .energy: energy != nil
        case .soreness: soreness != nil
        case .stress: stress != nil
        }
    }

    private var differentPage: some View {
        let shown = CheckInDifferent.shown(legsAsked: legsAsked)
        return QuestionPage(progress: progress, question: "What's different?", hint: "Tap what isn't like usual.", buttonTitle: "Save",
                            buttonEnabled: shown.filter { openRows.contains($0) }.allSatisfy { isAnswered($0) },
                            onClose: { dismiss() }, onBack: back, onButton: next, tone: .body) {
            WrapLayout(spacing: Space.xs) {
                ForEach(shown) { item in
                    Button { toggle(item) } label: { Chip(item.title, isSelected: openRows.contains(item)) }
                        .buttonStyle(.pressable)
                        // A body sign keeps Energy open: it can't be closed.
                        .disabled(item == .energy && heartSign)
                }
            }
            ForEach(shown.filter { openRows.contains($0) }) { row($0) }
            Text("The rest is saved as your usual.")
                .font(.subheadline)
                .foregroundStyle(AppTheme.secondaryText)
        }
    }

    /// Not different after all: the item goes back to the usual, its answer with it (B070).
    private func toggle(_ item: CheckInDifferent) {
        guard different.contains(item) else {
            different.insert(item)
            return
        }
        different.remove(item)
        switch item {
        case .sleep: (sleepQuality, sleepHours) = (nil, nil)
        case .energy: energy = nil
        case .soreness: soreness = nil
        case .stress: stress = nil
        }
    }

    // MARK: Moving through

    private func next() {
        guard isStillToday else { dismiss(); return }
        // Pain and being sick count from here on.
        if step == .safety { saveSafety() }
        guard let index = steps.firstIndex(of: step) else { return }
        forward = true
        if index + 1 < steps.count {
            withAnimation(.easeInOut(duration: 0.25)) { step = steps[index + 1] }
        } else {
            save()
        }
    }

    private func back() {
        guard let index = steps.firstIndex(of: step), index > 0 else { return }
        forward = false
        withAnimation(.easeInOut(duration: 0.2)) { step = steps[index - 1] }
    }

    private func loadHealth() async {
        healthHours = await HealthKitManager.shared.sleepHours()
        if let healthHours { MeasuredSleepStore.save(healthHours) }
        // The heart, read one way everywhere (`HeartSignals`): one device, two nights, the athlete's own 28-night usual.
        // It never fills in an answer: it only makes sure energy is asked.
        await HeartStore.refresh()
        heart = HeartStore.morning()
    }

    private func save() {
        guard isStillToday, result == nil else { return }
        // "What's different?": a row that wasn't opened is the athlete's usual, marked so.
        var assumed: Set<String> = []
        func value(_ item: CheckInDifferent, _ said: CheckInOption?, _ usually: Int?) -> Int? {
            let answered = !quick || openRows.contains(item) || (item == .soreness && legsAsked)
            if answered { return said?.scale }
            assumed.insert(item.answerName)
            return usually
        }
        guard let quality = value(.sleep, sleepQuality, usual?.sleepQuality), let felt = value(.energy, energy, usual?.energy),
              let sore = value(.soreness, soreness, usual?.soreness), let tense = value(.stress, stress, usual?.stress) else { return }
        OneTapCheckIns.setItems(assumed, on: .now)
        ReminderScheduler.markDone(checkIn: true)
        let twinBefore = TwinPulse.before(athlete)
        // The follow-ups: back to normal closes them; anything else keeps them open for tomorrow.
        for question in contextQuestions {
            if let answer = contextAnswers[question.id] { AthleteContextStore.answer(answer, to: question) }
        }
        // The exact hours from Apple Health, else the band that was tapped; "Not sure" is stored as no hours.
        let hours = healthHours ?? sleepHours.flatMap { $0.value > 0 ? $0.value : nil }
        OneTapCheckIns.set(false, on: .now)
        _ = try? CheckInStore(modelContext: modelContext).submit(
            athlete: athlete, sleepQuality: quality, sleepHours: hours, soreness: sore, energy: felt, stress: tense)
        // Pain has its own path and words: no line about what was learned next to it.
        if !DayFactsBuilder.pain().any { TwinPulse.after(athlete, before: twinBefore, input: .checkIn) }
        NotificationCenter.default.post(name: WeeklyPlan.inputsChanged, object: nil)
        finish(CheckInResult.Said(hours: hours, quality: assumed.contains("sleepQuality") ? nil : quality, energy: assumed.contains("energy") ? nil : felt,
                                  soreness: assumed.contains("soreness") ? nil : sore, stress: assumed.contains("mood") ? nil : tense, hasUsual: quick))
    }

    // MARK: What it changed

    /// The result page, read from the new day. After a head injury there is no check-in, only the pause.
    private func finish(_ said: CheckInResult.Said = .init()) {
        readResult(said)
        saveCount += 1
        forward = true
        withAnimation(.easeInOut(duration: 0.25)) { step = .result }
    }

    @State private var said = CheckInResult.Said()

    private func readResult(_ answers: CheckInResult.Said? = nil) {
        if let answers { said = answers }
        if catalogue.itemsBySlug.isEmpty { catalogue = CatalogueLoader.load(from: AppConfig.packsDirectory()) }
        let pick = TodayEngine.todaysPick(athlete: athlete, week: PlanStore.shared.thisWeek, catalogue: catalogue)
        let facts = DayFactsBuilder.build(athlete: athlete, week: PlanStore.shared.thisWeek, catalogue: catalogue, pick: pick)
        resultFacts = facts
        result = CheckInResult.make(facts, said: said, readiness: DailyLoop.today(athlete),
                                    belowUsual: DayFacts.RecoveryWord.feelsWorse(AthleteStats.todaysCheckIn(athlete)?.readinessZ), minutesBefore: minutesBefore)
    }

    @ViewBuilder
    private var resultPage: some View {
        if let result {
            PageWithButton(button: result.workout == nil ? "Done" : "See exercises", action: { result.workout == nil ? dismiss() : openExercises() }) {
                VStack(alignment: .leading, spacing: Space.s) {
                    ScreenTitle(result.title)
                    if !result.line.isEmpty {
                        Text(verbatim: result.line)
                            .font(.title3)
                            .foregroundStyle(AppTheme.ink)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                if let workout = result.workout { workoutLine(workout) }
                if result.kind != .held {
                    RowGroup { PlainRow(title: todayRow, value: AppLanguage.t("Change")) { showingChange = true } }
                }
                if let coachLine {
                    Text(verbatim: coachLine)
                        .font(.footnote)
                        .foregroundStyle(AppTheme.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if result.kind == .held || result.kind == .pain || result.kind == .unsure || result.kind == .easingBack {
                    QuietLink("When to get help") { showingHelp = true }
                }
            } link: {
                if result.workout != nil { QuietLink("Done") { dismiss() } }
            }
            .appScreen()
            .sheet(isPresented: $showingHelp) { SafetyCenterView() }
            .changeToday(isPresented: $showingChange, athlete: athlete) { readResult() }
            .sheet(item: $preview, onDismiss: {
                live = starting
                starting = nil
            }) { box in
                SessionPreviewSheet(session: box.session, catalogue: catalogue, slot: box.slot) { session in
                    starting = LiveSessionLaunch(planned: session, kind: box.kind)
                    preview = nil
                }
            }
            .fullScreenCover(item: $live, onDismiss: { dismiss() }) { launch in
                if let workoutContext {
                    GuardedLiveSession(athlete: athlete, apiClient: workoutContext.apiClient, planned: launch.planned, kind: launch.kind)
                }
            }
        }
    }

    private func workoutLine(_ workout: CheckInResult.Workout) -> some View {
        VStack(alignment: .leading, spacing: Space.xxs) {
            Text(verbatim: tr("\(workout.title) · \(workout.minutes) min"))
                .font(.title3.weight(.medium))
                .foregroundStyle(AppTheme.ink)
            if let was = workout.was {
                Text(verbatim: tr("was \(was) min"))
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryText)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
    }

    /// "Today: Practice at 4:00 PM", so a day that turned out differently is one tap away.
    private var todayRow: String {
        guard let facts = resultFacts else { return "Change today" }
        if let game = facts.games.first { return todayLine(facts.words.Event, game.start) }
        if let practice = facts.practice { return todayLine(facts.words.Practice, practice.start) }
        return "Change today"
    }

    private func todayLine(_ word: String, _ start: Int?) -> String {
        let what = AppLanguage.t(word)
        guard let start else { return tr("Today: \(what)") }
        let time = NowCard.time(start)
        return tr("Today: \(what) at \(time)")
    }

    /// A coach reads one word for this morning; the athlete sees which.
    private var coachLine: String? {
        guard let teams = TeamSharing.teams, !teams.isEmpty,
              let word = CheckInResult.coachWord(AthleteStats.todaysCheckIn(athlete)?.readinessBand) else { return nil }
        return tr("\(teams.map(\.name).joined(separator: ", ")) sees: \(AppLanguage.t(word))")
    }

    private func openExercises() {
        guard let pick = TodayEngine.todaysPick(athlete: athlete, week: PlanStore.shared.thisWeek, catalogue: catalogue) else { dismiss(); return }
        let slot: PlanSlot? = pick.mode == .gymDay ? pick.session.slot.map { PlanSlot.gym($0) } : .mode(pick.mode)
        let kind: WorkoutKind = switch pick.mode {
        case .afterPractice: .afterPractice
        case .gymDay: .gym
        case .mobility: .mobility
        case .travel: .travel
        }
        preview = PreviewBox(session: pick.session, kind: kind, slot: slot)
    }
}

// MARK: - Decided before you look (owner, 2026-11-27)

/// The plan is already made from the calendar, the watch and what the
/// athlete told ATHLE; the morning check-in can be one tap: "feeling
/// like my usual self, no pain, not sick". That answer is saved as the
/// athlete's own usual (the middle of their last two weeks), never as an
/// invented "good" day. Only offered when nothing needs asking: no open
/// follow-up, no pain still open, a normal day, and a few check-ins to know
/// what "usual" is.
@MainActor
enum QuickCheckIn {
    static func isOffered(_ athlete: Athlete, now: Date = .now) -> Bool {
        DayStatusStore.status() == .active
            && PainStore.report() == nil
            // Open pain from an earlier day is asked area by area, never closed by one tap.
            && PainFollowUp.pending(on: now) == nil
            && AthleteContextStore.questions(athlete: athlete, now: now).isEmpty
            // Any body sign (resting HR, HRV, breathing; temperature only with another): ask, don't assume "normal".
            && HeartStore.morning(now: now).signs == 0
            && usual(athlete, now: now) != nil
    }

    /// The middle answer of the last 14 days' answered check-ins, per question
    /// (at least 3). One-tap days don't count: they'd repeat the median forever.
    static func usual(_ athlete: Athlete, now: Date = .now) -> (sleepQuality: Int, energy: Int, soreness: Int, stress: Int)? {
        let since = Calendar.current.date(byAdding: .day, value: -14, to: Calendar.current.startOfDay(for: now)) ?? now
        // Answered days only (a whole one-tap day repeats the usual); per item, the
        // values the athlete gave — "Something's different" days still count for
        // what they answered, so the usual never fades out.
        let recent = athlete.checkIns.filter {
            $0.date >= since && !Calendar.current.isDate($0.date, inSameDayAs: now) && !OneTapCheckIns.isWholeDay($0.date)
        }
        guard recent.count >= 3 else { return nil }
        func middle(_ item: String, _ value: (CheckIn) -> Int) -> Int {
            let said = recent.filter { !OneTapCheckIns.items(on: $0.date).contains(item) }.map(value)
            let values = (said.count >= 3 ? said : recent.map(value)).sorted()
            return values[values.count / 2]
        }
        return (middle("sleepQuality") { $0.sleepQuality }, middle("energy") { $0.energy },
                middle("soreness") { $0.soreness }, middle("mood") { $0.stress })
    }

    /// Saves "usual, no pain, not sick" with last night's measured sleep when the watch has it.
    static func save(_ athlete: Athlete, context: ModelContext) {
        guard let values = usual(athlete) else { return }
        ReminderScheduler.markDone(checkIn: true)
        let twinBefore = TwinPulse.before(athlete)
        OneTapCheckIns.set(true, on: .now)
        _ = try? CheckInStore(modelContext: context).submit(
            athlete: athlete, sleepQuality: values.sleepQuality, sleepHours: MeasuredSleepStore.recent()?.lastNight,
            soreness: values.soreness, energy: values.energy, stress: values.stress
        )
        IllnessStore.set(.no)
        // The one tap says it in words: nothing hurts, not sick. A workout doesn't ask again.
        StartQuestions.markAnswered()
        // Only offered with nothing open, so "no pain" closes nothing that was open.
        PainFollowUp.markResolved()
        TwinPulse.after(athlete, before: twinBefore, input: .checkIn)
        NotificationCenter.default.post(name: WeeklyPlan.inputsChanged, object: nil)
    }
}



/// An ordered scale as one column of full-width rows (easier check-ins: in
/// thumb reach, read top to bottom, low to high). Each row shows where it sits
/// on the scale (small level bars, in ink); the pick gets the brighter plate and
/// the check puck. The usual shows as a small marker, never as a preselected
/// answer. An `unscaled` answer ("Didn't go", "Not sure") is no step on the scale: no bars, a little apart from it.
struct ScaleList: View {
    let options: [CheckInOption]
    let selected: CheckInOption?
    var usual: CheckInOption? = nil
    var unscaled: CheckInOption? = nil
    let pick: (CheckInOption) -> Void

    var body: some View {
        let scaled = options.filter { $0 != unscaled }
        VStack(spacing: Space.s) {
            ForEach(options, id: \.self) { option in
                let isSelected = option == selected
                Button { pick(option) } label: {
                    AnswerRow(title: option.title, note: option == usual ? "your usual" : nil, isSelected: isSelected) {
                        LevelBars(level: (scaled.firstIndex(of: option) ?? -1) + 1, of: scaled.count)
                            .opacity(option == unscaled ? 0 : 1)
                    }
                }
                .buttonStyle(.pressable)
                .padding(.top, option == unscaled ? Space.s : 0)
                .accessibilityLabel(option == usual ? tr("\(option.title), your usual") : AppLanguage.t(option.title))
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .sensoryFeedback(Haptics.pick, trigger: selected)
    }
}

/// One answer from a few (yes / no, not sure…): the same rows as `ScaleList`, without the level bars.
/// Many answers, or several at once, stay a `ChoiceGrid`.
struct AnswerList<Option: Hashable>: View {
    let options: [Option]
    let title: (Option) -> String
    let isSelected: (Option) -> Bool
    let pick: (Option) -> Void

    init(_ options: [Option], title: @escaping (Option) -> String, isSelected: @escaping (Option) -> Bool,
         pick: @escaping (Option) -> Void) {
        self.options = options
        self.title = title
        self.isSelected = isSelected
        self.pick = pick
    }

    var body: some View {
        VStack(spacing: Space.s) {
            ForEach(options, id: \.self) { option in
                let selected = isSelected(option)
                Button { pick(option) } label: {
                    AnswerRow(title: title(option), isSelected: selected) { EmptyView() }
                }
                .buttonStyle(.pressable)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .sensoryFeedback(Haptics.pick, trigger: options.firstIndex(where: isSelected))
    }
}

/// An answer row of a question flow: an optional glyph, the answer, an optional quiet note, the check puck.
struct AnswerRow<Leading: View>: View {
    let title: String
    var note: String? = nil
    let isSelected: Bool
    @ViewBuilder var leading: () -> Leading

    var body: some View {
        HStack(spacing: Space.m) {
            leading()
            Text(title)
                .scaledFont(size: 18, weight: .medium, relativeTo: .body)
                .foregroundStyle(AppTheme.ink)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: Space.xs)
            if let note {
                Text(note)
                    .font(.footnote)
                    .foregroundStyle(AppTheme.secondaryText)
            }
            // V9: an answer is glass; the chosen one gets the brighter plate, an ink edge and a check puck.
            CheckPuck(on: isSelected)
        }
        .padding(.horizontal, Layout.tile)
        .padding(.vertical, Space.s)
        .frame(maxWidth: .infinity, minHeight: 56)
        .selectableSurface(isSelected, shape: RoundedRectangle(cornerRadius: Radius.control, style: .continuous))
        .contentShape(Rectangle())
        .animation(.easeOut(duration: 0.15), value: isSelected)
    }
}

/// A second question on a question page ("How much?" under "Where does it hurt?"): card-title size, so it
/// reads as part of the page, under the page's own question. The same in every flow.
struct QuestionSubtitle: View {
    let text: String

    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .scaledFont(size: 20, weight: .medium, relativeTo: .title3)
            .foregroundStyle(AppTheme.ink)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }
}

/// Where a row sits on its scale: small bars in ink, the first `level` filled.
struct LevelBars: View {
    let level: Int
    let of: Int

    var body: some View {
        // Drawing geometry: 4 pt bars, 3 pt apart, each 4 pt taller.
        HStack(alignment: .bottom, spacing: 3) {
            ForEach(0..<max(of, 1), id: \.self) { bar in
                RoundedRectangle(cornerRadius: 1.5)
                    .fill(bar < level ? AppTheme.ink : AppTheme.ink.opacity(0.16))
                    .frame(width: 4, height: CGFloat(8 + bar * 4))
            }
        }
        .frame(width: CGFloat(max(of, 1)) * 7, alignment: .leading)
        .accessibilityHidden(true)
    }
}
