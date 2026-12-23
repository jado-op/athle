import SwiftUI

/// The questions about the athlete (F109, K8): three that are used at once, the others later or one at a time in Campus.
/// No intro page. No right or wrong; every answer is kept as it is given and read from then on (`IntakeRounds.answers`).
/// - a tapped answer opens alone, with Save (B142);
/// - a round runs through its questions; skipping everything is "Not now" and keeps the button;
/// - after the first round one page says what the answers did.
struct IntakeInterviewView: View {
    /// Not shown any more (the intro page is gone); callers still give it.
    var sportSummary = ""
    let sportSlug: String?
    /// Only this question (changing one answer); nil = the next round.
    var startAt: String? = nil
    /// Nights ATHLE knows (`TwinKnowledgeStore.nightsKnown`); nil: counted from the watch's nights.
    var nights: Int? = nil

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Set once on opening: an answer given on the way must not take its question out of the round.
    @State private var questions: [IntakeQuestion] = []
    @State private var index = 0
    @State private var answers: [String: String] = [:]
    /// The answers as they were when the page opened, to spot changes.
    @State private var original: [String: String] = [:]
    @State private var firstRound = false
    @State private var finished = false
    @State private var firstRead: TwinInsight?
    @State private var reading: Briefing?
    @State private var loaded = false
    @State private var confirmingClose = false
    @FocusState private var typing: Bool

    private var family: SportFamily { AcademyContent.family(forSport: sportSlug) }
    private var question: IntakeQuestion? { questions.indices.contains(index) ? questions[index] : nil }
    private var isLast: Bool { index >= questions.count - 1 }
    private var single: Bool { startAt != nil }
    private var hasChanges: Bool { cleaned(answers) != cleaned(original) }

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                Group {
                    if finished { ending } else if let question { questionView(question) }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, Layout.page)
                .padding(.top, Layout.titleTop)
                .padding(.bottom, Space.xl)
            }
            .scrollIndicators(.hidden)
            #if os(iOS)
            .scrollDismissesKeyboard(.interactively)
            #endif
            // A new question is a new scroll view, so it always starts at the top.
            .id(finished ? -1 : index)
            footer
        }
        .background(MistBackground().ignoresSafeArea())
        .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: index)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: finished)
        .onAppear(perform: load)
        .confirmationDialog(AppLanguage.t("Save your change?"), isPresented: $confirmingClose, titleVisibility: .visible) {
            Button("Save") { saveOne() }
            Button("Discard changes", role: .destructive) { dismiss() }
            Button("Keep editing", role: .cancel) {}
        }
        .modifier(FirstReadCover(briefing: $reading, insight: firstRead, familyID: AcademyContent.familyID(forSport: sportSlug)) { dismiss() })
    }

    // MARK: Opening, saving, closing

    private func load() {
        guard !loaded else { return }
        loaded = true
        let state = AcademyStore.load()
        answers = IntakeRounds.answers(state)
        original = answers
        let all = AcademyContent.intake(forSport: sportSlug)
        questions = IntakeRounds.round(all, answers: answers, nights: nights ?? Self.watchNights(), only: startAt)
        guard !single else { return }
        firstRound = questions.contains { IntakeRounds.first.contains($0.id) && answers[$0.id] == nil }
        // Pick up at the first one still open.
        index = questions.firstIndex { answers[$0.id] == nil } ?? 0
    }

    /// Nights of the last four weeks from the watch.
    private static func watchNights(now: Date = .now, calendar: Calendar = .current) -> Int {
        let since = DayKey.of(calendar.date(byAdding: .day, value: -28, to: now) ?? now, calendar: calendar)
        return MeasuredSleepStore.all().keys.filter { $0 >= since }.count
    }

    /// Kept after every step, so closing half-way loses nothing. Before the first round is through it is a draft, which is
    /// read like a finished answer.
    private func keep(done: Bool) {
        let before = AcademyStore.load()
        var given = answers
        for question in questions where given[question.id] == nil { given[question.id] = "" }
        if before.intakeDoneAt != nil || done {
            let after = AcademyStore.answering(given, in: before, at: .now)
            AcademyStore.save(after)
            if before.intakeDoneAt == nil, after.intakeDoneAt != nil { AcademyEvent.log(.twinBorn) }
        } else {
            AcademyStore.save(AcademyStore.savingDraft(answers, at: question?.id, in: before, date: .now))
        }
    }

    private func saveOne() {
        typing = false
        keep(done: false)
        dismiss()
    }

    private func close() {
        typing = false
        if single {
            if hasChanges { confirmingClose = true } else { dismiss() }
            return
        }
        if !finished, hasChanges { keep(done: false) }
        dismiss()
    }

    private func advance() {
        typing = false
        guard isLast else {
            if hasChanges { keep(done: false) }
            index += 1
            return
        }
        // Nothing answered at all: "Not now". The questions stay open, with their button.
        guard questions.contains(where: { !(cleaned(answers)[$0.id] ?? "").isEmpty }) else { return dismiss() }
        keep(done: true)
        guard firstRound else { return dismiss() }
        // What the answers did: the long read ATHLE picked because of them.
        firstRead = TwinAnalysis.report(TwinInput(intake: cleaned(answers), sportSlug: sportSlug)).insights.first { $0.briefing != nil }
        finished = true
    }

    private func back() {
        typing = false
        if index > 0 { index -= 1 }
    }

    // MARK: Header

    private var header: some View {
        SheetTopBar(leading: .close, progress: single || finished || questions.count < 2 ? nil : Double(index + 1) / Double(questions.count),
                    progressTint: AuraTone.mind.mark, leadingLabel: single || finished ? "Close" : "Close. Your answers so far are kept.",
                    onLeading: close) { EmptyView() }
    }

    // MARK: A question

    private func questionView(_ question: IntakeQuestion) -> some View {
        VStack(alignment: .leading, spacing: Space.xl) {
            VStack(alignment: .leading, spacing: Space.xs) {
                Text("No right or wrong. Only you see this.")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(AppTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                if !single, questions.count > 1 {
                    Text(tr("\(index + 1) of \(questions.count)"))
                        .font(.footnote.weight(.medium).monospacedDigit())
                        .foregroundStyle(AppTheme.secondaryText)
                }
                // The same question title as every other one-question flow.
                QuestionTitle(family.fill(question.prompt))
            }
            if question.freeText {
                freeText(question)
            } else {
                options(question)
            }
        }
    }

    private func freeText(_ question: IntakeQuestion) -> some View {
        let text = answers[question.id] ?? ""
        return VStack(alignment: .leading, spacing: Space.xs) {
            TextField(question.placeholder ?? "Your answer", text: Binding(
                get: { answers[question.id] ?? "" },
                set: { answers[question.id] = String($0.prefix(AcademyStore.freeTextLimit)) }), axis: .vertical)
                .lineLimit(2...6)
                .font(.body)
                .foregroundStyle(AppTheme.ink)
                .focused($typing)
                .submitLabel(.done)
                .fieldSurface()
            HStack {
                if question.id == "injuries" {
                    // It changes nothing in the plan: said here, so nobody relies on it (F109).
                    Text("This is a note for you. If something hurts now, tell us in the check-in.")
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    Text("Optional.")
                }
                Spacer(minLength: Space.s)
                if text.count > AcademyStore.freeTextLimit - 60 {
                    Text(tr("\(AcademyStore.freeTextLimit - text.count) left"))
                        .monospacedDigit()
                }
            }
            .font(.footnote)
            .foregroundStyle(AppTheme.secondaryText)
        }
    }

    private func options(_ question: IntakeQuestion) -> some View {
        VStack(spacing: Space.s) {
            ForEach(question.options) { option in
                let picked = answers[question.id] == option.id
                Button {
                    // Tap the chosen answer again to take it back.
                    withAnimation(.easeInOut(duration: 0.15)) { answers[question.id] = picked ? "" : option.id }
                } label: {
                    HStack(spacing: Space.s) {
                        Text(family.fill(option.text))
                            .font(.body.weight(.medium))
                            .foregroundStyle(AppTheme.ink)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: Space.xs)
                        // V9: the chosen answer is the brighter plate with an ink edge and a check puck.
                        CheckPuck(on: picked)
                    }
                    .padding(Layout.tile)
                    .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
                    .selectableSurface(picked, shape: RoundedRectangle(cornerRadius: AppTheme.controlCornerRadius, style: .continuous))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.pressable)
                .accessibilityAddTraits(picked ? .isSelected : [])
                .accessibilityHint(picked ? "Tap again to clear" : "")
            }
        }
        .sensoryFeedback(Haptics.pick, trigger: answers[question.id])
    }

    // MARK: The end of the first round

    private var ending: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            Text("Got it.")
                .scaledFont(size: 30, weight: .medium, relativeTo: .title)
                .foregroundStyle(AppTheme.ink)
                .accessibilityAddTraits(.isHeader)
            if let title = firstRead?.briefing?.title {
                VStack(alignment: .leading, spacing: Space.xxs) {
                    Text("Your first read")
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(AppTheme.secondaryText)
                    Text(title)
                        .font(.title3)
                        .foregroundStyle(AppTheme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if let because = firstRead?.reason, !because.isEmpty {
                    Text(because)
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
            } else {
                Text("Your answers are saved. You can change them any time in Campus.")
                    .font(.body)
                    .foregroundStyle(AppTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    // MARK: Footer

    private var answeredCurrent: Bool {
        guard let question else { return true }
        return !(answers[question.id]?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true)
    }

    private var footer: some View {
        Group {
            if finished { endingButtons } else if single { saveButton } else { roundButtons }
        }
        .padding(.horizontal, Layout.page)
        .padding(.top, Space.s)
        .padding(.bottom, Layout.actionBottom)
    }

    private var endingButtons: some View {
        VStack(spacing: Space.s) {
            if let briefing = firstRead?.briefing {
                Button { reading = briefing } label: { Text("Read").frame(maxWidth: .infinity) }
                    .buttonStyle(.primary)
                Button("Done") { dismiss() }.buttonStyle(.secondary)
            } else {
                Button { dismiss() } label: { Text("Done").frame(maxWidth: .infinity) }
                    .buttonStyle(.primary)
            }
        }
    }

    private var saveButton: some View {
        Button(action: saveOne) { Text("Save").frame(maxWidth: .infinity) }
            .buttonStyle(.primary)
            .disabled(!hasChanges)
    }

    private var roundButtons: some View {
        HStack(spacing: Space.s) {
            if index > 0 {
                Button(action: back) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 17, weight: .medium))
                        .foregroundStyle(AppTheme.ink)
                        // As tall as the button beside it (the primary/secondary styles' 54).
                        .frame(width: 54, height: 54)
                        .background(AppTheme.glass, in: Circle())
                        .overlay { Circle().strokeBorder(AppTheme.glassEdge, lineWidth: 1) }
                        .contentShape(Circle())
                }
                .buttonStyle(.pressable)
                .accessibilityLabel("Previous question")
            }
            if answeredCurrent {
                Button(action: advance) { Text(isLast ? "Done" : "Next").frame(maxWidth: .infinity) }
                    .buttonStyle(.primary)
            } else {
                Button("Skip", action: advance).buttonStyle(.secondary)
            }
        }
    }

    // MARK: Helpers

    /// Answers without the empty ones, trimmed: what is really saved.
    private func cleaned(_ answers: [String: String]) -> [String: String] {
        answers.compactMapValues { value in
            let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? nil : trimmed
        }
    }
}

/// The long read over the questions; closing it closes both.
private struct FirstReadCover: ViewModifier {
    @Binding var briefing: Briefing?
    let insight: TwinInsight?
    let familyID: String
    let closed: () -> Void

    func body(content: Content) -> some View {
        #if os(iOS)
        content.fullScreenCover(item: $briefing, onDismiss: closed) { briefing in
            BriefingReaderView(briefing: briefing, insight: insight, alreadyRead: false, familyID: familyID)
        }
        #else
        content
        #endif
    }
}
