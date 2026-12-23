import SwiftUI

// "What ATHLE knows about you" (#40, canon 3.4): private first, the letter while it is new, three lines and "Show all",
// what is almost known, then the quiet rows. How it reads, hidden lines and deleting are in "How this works".

struct KnowsPage: View {
    struct Content {
        var letter: TwinLetter?
        var portrait: [TwinPageArea] = []
        var effects: [TwinPlanEffect] = []
        var read: Set<String> = []
        var learning: [LearningItem] = []
        /// Questions about the athlete still open, of all of them (nil: answered).
        var questionsLeft: Int?
        var questionsAnswered = 0
        var goals: [String] = []
        var hiddenCount = 0
        var hasData = false
        /// "Updated 11:29 AM. Watch, 3 check-ins." and the weeks it has read.
        var sources = ""
    }

    struct Actions {
        let closeLetter: (TwinLetter) -> Void
        let evidence: (String) -> Void
        let briefing: (Briefing, TwinInsight) -> Void
        let fix: (KnowledgeLine) -> LineFix?
        let hide: (KnowledgeLine) -> Void
        let learn: (LearningItem) -> (title: String, run: () -> Void)?
        let questions: () -> Void
        let goals: () -> Void
        let support: () -> Void
        let showHidden: () -> Void
        let delete: () -> Void
    }

    let content: Content
    let actions: Actions
    /// Set after a correction, so the athlete sees it was used; it goes by itself (B127).
    @Binding var note: String?
    /// The part a link asked for ("know", "learning"): shown once the page stands, then cleared (B121).
    @Binding var target: String?

    @State private var showsAll = false
    @State private var confirmsDelete = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var known: Int { TwinPage.entryCount(content.portrait) }

    var body: some View {
        ScrollViewReader { scroller in
            ScrollView {
                VStack(alignment: .leading, spacing: Layout.section) {
                    ScreenTitle(BodyPage.knows, subtitle: "Only you see this page.")
                    if let letter = content.letter {
                        TwinLetterCard(letter: letter) { actions.closeLetter(letter) }
                    }
                    lines.id("know")
                    if !content.learning.isEmpty || content.questionsLeft != nil { almost.id("learning") }
                    rows
                }
                .padding(.horizontal, Layout.page)
                .padding(.top, Space.xs)
                .padding(.bottom, Space.xxxl)
            }
            .scrollIndicators(.hidden)
            .onAppear { go(scroller) }
            .onChange(of: target) { go(scroller) }
        }
        .appScreen()
        .navigationTitle("")
        .navigationBarTitleDisplayModeInline()
        .toolbar(.visible, for: .navigationBar)
        .task(id: note) {
            guard note != nil else { return }
            try? await Task.sleep(for: .seconds(6))
            guard !Task.isCancelled else { return }
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) { note = nil }
        }
        .onDisappear { note = nil }
        .confirmationDialog(AppLanguage.t("Delete your answers and added records?"), isPresented: $confirmsDelete, titleVisibility: .visible) {
            Button("Delete", role: .destructive, action: actions.delete)
        } message: {
            Text("Your answers about you, long reads you finished and records you added are deleted on this phone and from your backup. Your training data stays.")
        }
    }

    private func go(_ scroller: ScrollViewProxy) {
        guard let target else { return }
        // After the push has settled.
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(550))
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.25)) { scroller.scrollTo(target, anchor: .top) }
            self.target = nil
        }
    }

    // MARK: What is known

    private var lines: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            if let note {
                Label(note, systemImage: "checkmark")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(AppTheme.green)
                    .transition(.opacity)
            }
            if known == 0 {
                Text("ATHLE is getting to know you.").font(.title3).foregroundStyle(AppTheme.ink).fixedSize(horizontal: false, vertical: true)
            }
            let shown = showsAll ? content.portrait : TwinPage.trimmed(content.portrait, limit: 3)
            ForEach(shown, id: \.area) { area in
                VStack(alignment: .leading, spacing: Space.s) {
                    // The first few read as one page; the areas name themselves only in the full list.
                    if showsAll {
                        Text(area.area.title)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(AppTheme.secondaryText)
                            .padding(.top, Space.xs)
                            .accessibilityAddTraits(.isHeader)
                    }
                    ForEach(area.entries) { entry($0) }
                }
            }
            if known > TwinPage.entryCount(shown) || (showsAll && known > 3) {
                QuietLink(verbatim: showsAll ? tr("Show less") : tr("Show all \(known)")) {
                    withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) { showsAll.toggle() }
                }
            }
        }
    }

    @ViewBuilder
    private func entry(_ entry: TwinPageEntry) -> some View {
        let effect = content.effects.first { $0.id == entry.effectKey }
        switch entry {
        case .line(let line):
            // A line already says what the plan does; the note adds only this week's day. Every line with data behind it
            // opens how it is known (never a pain line: its own safety path).
            KnowledgeRow(line: line, effect: effect?.now ?? false ? effect?.text : nil,
                         openEvidence: line.evidence != nil && !line.safety ? { actions.evidence(line.id) } : nil,
                         fix: actions.fix(line)) { actions.hide(line) }
        case .insight(let insight), .strength(let insight):
            TwinInsightRow(insight: insight, effect: effect?.text, read: insight.briefing.map { content.read.contains($0.id) } ?? false) { briefing in
                actions.briefing(briefing, insight)
            }
        }
    }

    // MARK: Almost there

    private var almost: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Text("Almost there")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(AppTheme.secondaryText)
                .accessibilityAddTraits(.isHeader)
            if let left = content.questionsLeft {
                let total = left + content.questionsAnswered
                LearningRow(question: left == 1 ? tr("1 question about you") : tr("\(left) questions about you"),
                            progress: content.questionsAnswered > 0 ? tr("\(content.questionsAnswered) of \(total) answered. Your answers are kept.")
                                : tr("There are no right answers. Only you see this."),
                            fraction: content.questionsAnswered > 0 ? Double(content.questionsAnswered) / Double(max(total, 1)) : nil,
                            actionTitle: content.questionsAnswered > 0 ? "Continue" : "Start", action: actions.questions)
            }
            ForEach(content.learning) { item in
                let action = actions.learn(item)
                LearningRow(question: item.question, progress: item.progress,
                            fraction: item.checking ? nil : Double(min(item.have, item.need)) / Double(max(item.need, 1)),
                            actionTitle: action?.title) { action?.run() }
            }
        }
    }

    // MARK: The quiet rows

    private var rows: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            RowGroup {
                if !content.goals.isEmpty {
                    PlainRow(title: "Your goals", value: content.goals.map(AppLanguage.t).joined(separator: ", "), action: actions.goals)
                }
                PlainRow(title: "Need to talk?", value: "Free, confidential help", action: actions.support)
            }
            HowRow {
                VStack(alignment: .leading, spacing: Space.m) {
                    HowText(paragraphs: ["Worked out on your phone, from your own data, compared only with you. It says what goes together, never what causes what.",
                                         "A line shows up once there is enough behind it. Something that stops being true goes away.", content.sources],
                            showsDetail: false)
                    if content.hiddenCount > 0 {
                        Button(content.hiddenCount == 1 ? tr("Show 1 hidden line") : tr("Show \(content.hiddenCount) hidden lines"), action: actions.showHidden)
                            .buttonStyle(.secondaryCompact)
                    }
                    if content.hasData {
                        Button(role: .destructive) { confirmsDelete = true } label: {
                            Text("Delete my answers and added records")
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(AppTheme.danger)
                                .frame(minHeight: Layout.barButton)
                        }
                        .buttonStyle(.pressable)
                    }
                }
            }
            Text("Coaches, parents and teammates never see this page. Your backup of it is encrypted.")
                .font(.footnote)
                .foregroundStyle(AppTheme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// "Not right?" under an opened line. A line that changes the plan says first what taking it out does; any other is
/// fixed where it was read or hidden. Never under a pain line.
struct NotRightRow: View {
    let line: KnowledgeLine
    let inPlan: Bool
    let fix: LineFix?
    let hide: () -> Void
    @State private var asking = false

    private var legs: Bool { line.id == "body.legs" }

    var body: some View {
        RowGroup { PlainRow(title: "Not right?", opens: false) { asking = true } }
            .confirmationDialog(AppLanguage.t(inPlan ? "This isn't right for me." : "Not right?"), isPresented: $asking, titleVisibility: .visible) {
                if inPlan {
                    Button(legs ? "Yes, go back" : "Yes, stop using it", action: hide)
                    if let fix { Button(fix.title, action: fix.action) }
                    Button("Keep it", role: .cancel) {}
                } else {
                    if let fix { Button(fix.title, action: fix.action) }
                    Button("Hide this line", action: hide)
                }
            } message: {
                if inPlan {
                    Text(legs ? "Your plan goes back to the usual 3 days of rest for your legs." : "Your plan stops using it.")
                }
            }
    }
}
