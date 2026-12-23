import SwiftUI

/// "Anything wrong today?" (#40, canon page 8, decision 6): the two safety questions before a workout on a day without a
/// check-in. Nothing is preselected and it can't be skipped; X leaves without starting anything.
struct StartQuestionsPage: View {
    let onClose: () -> Void
    /// Everything is saved when this is called.
    let onDone: (StartQuestions.Outcome) -> Void

    @State private var answers: StartQuestions?
    @State private var showingPain = false
    /// The pain page was opened from here and saved something.
    @State private var painSaved = false
    @State private var nudge = false

    private var binding: Binding<StartQuestions> {
        Binding(get: { answers ?? StartQuestions() }, set: { answers = $0 })
    }

    var body: some View {
        let current = answers ?? StartQuestions()
        VStack(spacing: 0) {
            SheetTopBar(onLeading: onClose) { EmptyView() }
            ScrollView {
                VStack(alignment: .leading, spacing: Space.xxl) {
                    ScreenTitle("Anything wrong today?")
                    if !current.openPlaces.isEmpty { PainNowRows(places: current.openPlaces, gone: binding.gone) }
                    VStack(alignment: .leading, spacing: Space.s) {
                        QuestionLabel(current.openPlaces.isEmpty ? "Does anything hurt?" : "Anything else that hurts?", detail: "Not normal sore muscles.")
                        FitRow(spacing: Space.xs) {
                            ChoicePill(title: "No", isSelected: current.hurts == false) { binding.wrappedValue.hurts = false }
                                // What was saved a moment ago stays: it is taken back with "Gone", never with a No here.
                                .disabled(painSaved)
                            ChoicePill(title: "Yes", isSelected: current.hurts == true) { showingPain = true }
                                .accessibilityIdentifier("start.hurts.yes")
                        }
                    }
                    VStack(alignment: .leading, spacing: Space.s) {
                        QuestionLabel("Are you sick, or told to rest?", detail: "By a doctor, athletic trainer or coach.")
                        FitRow(spacing: Space.xs) {
                            ForEach([IllnessAnswer.no, .unsure, .yes], id: \.self) { answer in
                                ChoicePill(title: answer.title, isSelected: current.sick == answer) { binding.wrappedValue.sick = answer }
                            }
                        }
                    }
                    if nudge, !current.isComplete {
                        Text("Answer both questions first.")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.secondaryText)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, Layout.page)
                .padding(.top, Layout.titleTop)
                .padding(.bottom, Space.xl)
            }
            // Never disabled: a tap on the quiet button says what is missing.
            Button("Go to workout") {
                guard let outcome = current.outcome else { nudge = true; return }
                PainIntake.save(current)
                onDone(outcome)
            }
            .buttonStyle(.primary)
            .opacity(current.isComplete ? 1 : 0.45)
            .accessibilityHint(current.isComplete ? "" : AppLanguage.t("Answer both questions first."))
            .accessibilityIdentifier("start.go")
            .padding(.horizontal, Layout.page)
            .padding(.bottom, Layout.actionBottom)
        }
        .appScreen()
        .onAppear {
            guard answers == nil else { return }
            answers = StartQuestions(openPlaces: DayFactsBuilder.pain().places, sick: IllnessStore.answer())
        }
        .painPage(isPresented: $showingPain) {
            binding.wrappedValue.hurts = true
            painSaved = true
        }
        .onChange(of: showingPain) { _, open in
            // The head was hit: the pause is on, there is no way back to a workout.
            if !open, DayStatusStore.status() == .concussion { onDone(.rest) }
        }
    }
}

/// The live workout behind its two safety questions: every door opens this instead of `LiveSessionView` (same
/// arguments). With a check-in today, or once answered, it is the live workout at once.
@MainActor
struct GuardedLiveSession: View {
    let athlete: Athlete
    let apiClient: APIClient
    var planned: GeneratedSession? = nil
    var kind: WorkoutKind? = nil
    var resuming: Session? = nil

    private enum Step { case checking, questions, changed(GeneratedSession), nothing(StartCheck?), live(GeneratedSession?) }
    @Environment(\.dismiss) private var dismiss
    @State private var step: Step = .checking
    @State private var showingHelp = false

    var body: some View {
        Group {
            switch step {
            case .checking:
                Color.clear.appScreen()
            case .questions:
                StartQuestionsPage(onClose: { dismiss() }, onDone: answered)
            case .changed(let session):
                changed(session)
            case .nothing(let check):
                nothing(check)
            case .live(let session):
                LiveSessionView(athlete: athlete, apiClient: apiClient, planned: session, kind: kind, resuming: resuming)
            }
        }
        .onAppear {
            guard case .checking = step else { return }
            let due = !DemoData.isEnabled
                && StartQuestions.isDue(checkedInToday: AthleteStats.todaysCheckIn(athlete) != nil, resuming: resuming != nil,
                                        held: TodayEngine.trainingHold()?.allowsGentle == false)
            step = due ? .questions : .live(planned)
        }
        .sheet(isPresented: $showingHelp) { SafetyCenterView() }
    }

    private func answered(_ outcome: StartQuestions.Outcome) {
        switch outcome {
        case .go:
            // "No, not sick anymore" can start the easy days after an illness: then the old workout isn't today's.
            if let planned, TodayEngine.trainingHold() != nil {
                step = Self.rebuilt(planned, kind: kind, athlete: athlete)
            } else {
                step = .live(planned)
            }
        case .rest:
            // Home's card says what now ("Rest up", "Training is paused").
            dismiss()
        case .changed:
            // An empty log ("Log a workout") has nothing to build again.
            guard let planned else { step = .live(nil); return }
            step = Self.rebuilt(planned, kind: kind, athlete: athlete)
        }
    }

    /// The workout with what was just told: ATHLE's own is decided again, anything else goes through the gate exercise by
    /// exercise. Never the old one.
    private static func rebuilt(_ planned: GeneratedSession, kind: WorkoutKind?, athlete: Athlete) -> Step {
        let catalogue = CatalogueLoader.load(from: AppConfig.packsDirectory())
        let coach = kind == .coach
        var session = planned
        if let type = planned.decision?.sessionType,
           let fresh = TodayEngine.session(type, athlete: athlete, sessions: athlete.sessions, catalogue: catalogue, plannedGymDay: true) {
            session = fresh
            session.slot = planned.slot
        }
        let check = TodayEngine.startCheck(session.items, decision: session.decision, coach: coach, athlete: athlete, catalogue: catalogue)
        guard !check.isBlocked else { return .nothing(check) }
        var safe = GeneratedSession(date: session.date, title: session.title, focusQualities: session.focusQualities,
                                    estimatedMinutes: session.estimatedMinutes,
                                    items: check.items.indices.filter { check.leftOut[$0] == nil }.map { check.items[$0] },
                                    slot: session.slot, decision: session.decision)
        safe.explanation = session.explanation
        return safe.items.isEmpty ? .nothing(check) : .changed(safe)
    }

    /// The new workout, shown before it starts.
    private func changed(_ session: GeneratedSession) -> some View {
        let catalogue = CatalogueLoader.load(from: AppConfig.packsDirectory())
        let hurts = !TodaysPain.areas().isEmpty
        return VStack(spacing: 0) {
            SheetTopBar(onLeading: { dismiss() }) { EmptyView() }
            PageWithButton(button: "Start", underBar: true, action: { step = .live(session) }) {
                ScreenTitle(session.title)
                VStack(alignment: .leading, spacing: Space.xs) {
                    if hurts { line("We changed it. It leaves out what hurts.") }
                    if IllnessStore.answer() == .unsure { line("Light today. Tell a coach, athletic trainer or parent how you feel.") }
                    if (IllnessReturn.day() ?? 9) <= 2 { line("Light movement only. Fever or feeling worse? Stop and rest.") }
                }
                RowGroup {
                    ForEach(Array(session.items.enumerated()), id: \.offset) { _, item in
                        HStack(alignment: .firstTextBaseline, spacing: Space.s) {
                            Text(verbatim: catalogue.item(item.itemSlug)?.name ?? item.itemSlug)
                                .foregroundStyle(AppTheme.ink)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            Text(verbatim: DoseFormatter.text(item.dose))
                                .foregroundStyle(AppTheme.secondaryText)
                        }
                        .font(.body)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(minHeight: 44)
                    }
                }
            } link: { EmptyView() }
        }
        .appScreen()
    }

    private func nothing(_ check: StartCheck?) -> some View {
        PageWithButton(button: "OK", action: { dismiss() }) {
            ScreenTitle(check?.hold == nil ? "No workout today" : "No training today")
            line(check?.sentence ?? "Give it time.")
        } link: {
            QuietLink("When to get help") { showingHelp = true }
        }
        .appScreen()
    }

    private func line(_ text: String) -> some View {
        Text(text)
            .font(.body)
            .foregroundStyle(AppTheme.ink)
            .fixedSize(horizontal: false, vertical: true)
    }
}
