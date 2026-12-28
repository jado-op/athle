#if os(iOS)
import AVFoundation
import Charts
import SwiftUI

/// Reads a full Campus lesson as one page of two minutes (#40, canon 3.5, `CampusShort`): the title asks, the first
/// sentence answers, then a short paragraph, the picture, one question with reasons and the safety text, whole and open.
/// Everything else stands in "Read the rest", closed in Detail Short, open in Full. Research shows its plain line first and
/// opens to the claims, who was studied and the limits; every chart can be read as a table. Works offline; nothing typed
/// here is saved.
struct CampusReader: View {
    let lesson: CampusRichLesson
    /// The athlete learned this lesson before (an updated lesson says what changed).
    var learnedBefore = false
    var related: [CampusLesson] = []
    /// Why each related lesson connects (lesson id → the graph edge's authored reason); missing = a hand-picked link.
    var reasons: [String: String] = [:]
    /// The athlete's age: a sleep range stands only for the ages it was written for.
    var age: Int? = nil
    var onRead: ((CampusLesson) -> Void)? = nil
    let onFinish: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var phoneSize
    @AppStorage(DetailLevel.key) private var detail = DetailLevel.short.rawValue
    @AppStorage("campus.textSize") private var textStep = 0
    /// Lessons whose rest was opened by hand while Detail is Short; after the third the reader asks once.
    @AppStorage("campus.restOpened") private var restOpened = ""
    @AppStorage("campus.restAsked") private var restAsked = false
    @StateObject private var speaker = LessonSpeaker()
    @State private var short: CampusShort?
    @State private var showingSupport = false
    @State private var showingSources = false
    @State private var restTapped: Bool?
    /// The Done button has been on screen: the lesson was read to its end, so the ✕ counts it too.
    @State private var reachedEnd = false
    /// Done was tapped: the same page says what comes next.
    @State private var learnedNow = false
    /// As it was on opening: finishing the lesson must not bring the "Updated" line.
    @State private var wasLearned = false
    @State private var place: String?

    private var sources: [CampusSource] { CampusPackStore.sources(for: lesson) }
    private var full: Bool { detail == DetailLevel.full.rawValue }
    private var restOpen: Bool { restTapped ?? full }

    var body: some View {
        VStack(spacing: 0) {
            // The app's popup bar, as in the long reads: the text ends under it, never behind the clock or the ✕.
            SheetTopBar(leading: .close, leadingLabel: "Close lesson", onLeading: close) { menu }
            ScrollView {
                if let short {
                    page(short)
                        .scrollTargetLayout()
                        .padding(.horizontal, Layout.page)
                        .padding(.top, Layout.titleTop)
                        .padding(.bottom, Space.xxl)
                        .frame(maxWidth: ReadableWidth.maxWidth, alignment: .leading)
                        .frame(maxWidth: .infinity)
                        .dynamicTypeSize(textSize)
                }
            }
            .scrollPosition(id: $place, anchor: .top)
            .scrollIndicators(.hidden)
        }
        .background(MistBackground().ignoresSafeArea())
        .sheet(isPresented: $showingSupport) { SupportSheet() }
        .sheet(isPresented: $showingSources) { CampusSourcesSheet(sources: sources) }
        .onAppear(perform: open)
        .onDisappear { speaker.stop() }
        .sensoryFeedback(Haptics.done, trigger: learnedNow)
        .onChange(of: place) { _, now in
            if !learnedNow, !reachedEnd, !wasLearned, let now { CampusPlace.keep(lesson.id, block: now) }
        }
    }

    private func open() {
        guard short == nil else { return }
        wasLearned = learnedBefore
        short = lesson.short
        CampusRevisionSeen.markSeen(lesson.id, revision: lesson.revision)
        // Back where it was closed; opened for the first time it starts at the top.
        if let kept = CampusPlace.block(in: lesson.id) {
            if kept.hasPrefix("rest") { restTapped = true }
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(120))
                place = kept
            }
        } else if !learnedBefore {
            CampusPlace.keep(lesson.id, block: nil)
        }
    }

    // MARK: ⋯

    private var hasVoice: Bool { LessonSpeaker.voice() != nil }

    private var menu: some View {
        Menu {
            if hasVoice, let short {
                Button { speaker.toggle(text: short.spoken) } label: {
                    Label(speaker.isSpeaking ? "Stop reading" : "Listen", systemImage: speaker.isSpeaking ? "stop.fill" : "speaker.wave.2")
                }
            }
            Picker("Text size", selection: $textStep) {
                Text("Like the phone").tag(0)
                Text("Larger").tag(1)
                Text("Largest").tag(3)
            }
        } label: {
            CircleIconFace(systemImage: "ellipsis")
        }
        .accessibilityLabel("More")
    }

    /// The phone's own size, one or three steps up; never smaller than what the athlete set on the phone.
    private var textSize: DynamicTypeSize {
        let all = Array(DynamicTypeSize.allCases)
        guard textStep > 0, let index = all.firstIndex(of: phoneSize) else { return phoneSize }
        return all[min(index + textStep, all.count - 1)]
    }

    // MARK: The page

    private func page(_ short: CampusShort) -> some View {
        VStack(alignment: .leading, spacing: Space.xl) {
            header(short).id("top")
            if let paragraph = short.paragraph {
                Text(verbatim: paragraph)
                    .font(.body)
                    .foregroundStyle(AppTheme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                    .id("paragraph")
            }
            if let id = short.picture, let visual = CampusPackStore.visual(id) {
                CampusVisualView(visual: visual).id("picture")
            }
            if !short.nodes.isEmpty {
                CRScenarioView(nodes: short.nodes, personalRoute: short.personalRoute, onRoute: route).id("question")
            }
            // Safety, pain, illness and "talk to somebody": whole, open, above Done, in every Detail.
            ForEach(Array(short.open.enumerated()), id: \.offset) { index, part in
                partView(part).id("open.\(index)")
            }
            if let closing = short.closing {
                Text(verbatim: closing)
                    .font(.title3.weight(.medium))
                    .foregroundStyle(AppTheme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                    .id("closing")
            }
            restSection(short)
            ending
        }
    }

    private func header(_ short: CampusShort) -> some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            Text(verbatim: short.title)
                .font(.largeTitle.weight(.regular))
                .foregroundStyle(AppTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Text(tr("\(short.minutes) min"))
                .font(.footnote.weight(.medium))
                .foregroundStyle(AppTheme.secondaryText)
            if lesson.shownInEnglish {
                // §14: the whole lesson in English rather than half translated.
                Text("Shown in English: this lesson isn't fully translated yet.")
                    .font(.footnote)
                    .foregroundStyle(AppTheme.secondaryText)
            }
            if wasLearned, lesson.merged, let change = lesson.changeSummary {
                Text(tr("Updated: \(change)"))
                    .font(.footnote)
                    .foregroundStyle(AppTheme.secondaryText)
            }
            Text(verbatim: short.answer)
                .scaledFont(size: 22, weight: .regular, relativeTo: .title2)
                .foregroundStyle(AppTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, Space.s)
            if let note = short.teenNote, let age, (13...18).contains(age) {
                Text(verbatim: note)
                    .font(.footnote)
                    .foregroundStyle(AppTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    @ViewBuilder
    private func partView(_ part: CampusShort.Part) -> some View {
        switch part {
        case .block(let block): CampusBlockView(block: block, onRoute: route)
        case .research(let block, let charts): CREvidenceBlockView(block: block, charts: charts, startsOpen: full)
        }
    }

    @ViewBuilder
    private func restSection(_ short: CampusShort) -> some View {
        if !short.rest.isEmpty || !sources.isEmpty {
            Button(action: toggleRest) {
                HStack(spacing: Space.s) {
                    Text(tr("Read the rest · \(short.restMinutes) min"))
                        .font(.body.weight(.medium))
                        .foregroundStyle(AppTheme.ink)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: "chevron.down")
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(AppTheme.mutedText)
                        .rotationEffect(.degrees(restOpen ? 180 : 0))
                        .accessibilityHidden(true)
                }
                .frame(minHeight: 48)
                .contentShape(Rectangle())
            }
            .buttonStyle(.pressable)
            .accessibilityValue(AppLanguage.t(restOpen ? "Open" : "Closed"))
            .accessibilityIdentifier("lesson.rest")
            .id("rest")
            if restOpen {
                if asksForFull { fullQuestion }
                ForEach(Array(short.rest.enumerated()), id: \.offset) { index, part in
                    partView(part).id("rest.\(index)")
                }
                if !sources.isEmpty {
                    PlainRow(title: tr("Sources (\(sources.count))")) { showingSources = true }
                }
            }
        }
    }

    private func toggleRest() {
        withAnimation(Motion.reduced ? nil : .easeOut(duration: 0.2)) { restTapped = !restOpen }
        guard restOpen, !full, !restAsked else { return }
        var ids = restOpened.split(separator: ",").map(String.init)
        if !ids.contains(lesson.id) { ids.append(lesson.id) }
        restOpened = ids.suffix(3).joined(separator: ",")
    }

    /// Asked once, after the rest was opened in three lessons. It sets Detail, the one switch for the whole app.
    private var asksForFull: Bool { !full && !restAsked && restOpened.split(separator: ",").count >= 3 }

    private var fullQuestion: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Text("Always open everything?")
                .font(.body)
                .foregroundStyle(AppTheme.ink)
            Text("Sets Detail to Full in the whole app: numbers and explanations right away.")
                .font(.footnote)
                .foregroundStyle(AppTheme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
            FitRow {
                Button("Yes") { restAsked = true; restTapped = true; detail = DetailLevel.full.rawValue }.buttonStyle(.secondary)
                Button("No") { restAsked = true }.buttonStyle(.secondary)
            }
        }
        .padding(Layout.tile)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: Radius.tile, style: .continuous).fill(AppTheme.tile))
    }

    // MARK: The end

    @ViewBuilder
    private var ending: some View {
        if learnedNow {
            learnedPart.id("end")
        } else {
            // In the page, after the safety text; never pinned, so nobody passes that text without seeing it.
            Button("Done") {
                finish()
                withAnimation(Motion.reduced ? nil : .easeOut(duration: 0.2)) { learnedNow = true }
            }
            .buttonStyle(.primary)
            .background {
                GeometryReader { geo in
                    let seen = geo.frame(in: .scrollView).minY < (geo.bounds(of: .scrollView)?.height ?? 0)
                    Color.clear.onChange(of: seen, initial: true) { _, now in
                        if now { reachedEnd = true }
                    }
                }
            }
            .id("end")
        }
    }

    private var learnedPart: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Text("Learned.")
                .font(.title3.weight(.medium))
                .foregroundStyle(AppTheme.ink)
                .accessibilityAddTraits(.isHeader)
            RowGroup {
                if onRead != nil {
                    // One next step; a second one only when the lesson has two.
                    ForEach(Array(related.prefix(2).enumerated()), id: \.element.id) { index, next in
                        if index > 0 { Rectangle().fill(AppTheme.hairline).frame(height: 1) }
                        VStack(alignment: .leading, spacing: 0) {
                            PlainRow(title: index == 0 ? tr("Next: \(next.title)") : tr("Or: \(next.title)"), value: tr("\(next.minutes) min")) {
                                onRead?(next)
                                dismiss()
                            }
                            if index == 0, let reason = reasons[next.id] {
                                Text(verbatim: reason)
                                    .font(.footnote)
                                    .foregroundStyle(AppTheme.secondaryText)
                                    .fixedSize(horizontal: false, vertical: true)
                                    .padding(.bottom, Space.s)
                            }
                        }
                    }
                }
                // The athlete's own numbers for what this lesson explains (spec §8.4): the lesson explains, the page keeps the data.
                if let reading = ownReading {
                    PlainRow(title: reading.title) {
                        dismiss()
                        Task { @MainActor in
                            try? await Task.sleep(for: .milliseconds(500))
                            AcademyNavigation.shared.openTwin(reading.part)
                        }
                    }
                }
            }
            Button("Close") { dismiss() }
                .buttonStyle(.secondary)
        }
    }

    /// Lessons about sleep or the body's signals lead to the matching reading.
    private var ownReading: (part: String, title: String)? {
        switch lesson.subcategory {
        case "sleep": ("reading.sleep", "See your sleep")
        case "body-signals": ("reading.recovery", "See your recovery")
        default: nil
        }
    }

    private func finish() {
        CampusPlace.done(lesson.id)
        onFinish()
    }

    /// The ✕ never asks: read to its end it counts, earlier it keeps the place.
    private func close() {
        if reachedEnd, !learnedNow { finish() }
        dismiss()
    }

    /// "This is me right now": the check-in, someone to talk to, or the emergency number.
    private func route(_ route: CampusRoute) {
        switch route {
        case .checkin:
            if reachedEnd, !learnedNow { finish() }
            dismiss()
            // Home shows the check-in once the lesson has gone (two presentations at once can drop the second).
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(500))
                if let url = URL(string: "athle://checkin") { _ = IntentRoute.open(url) }
            }
        case .support, .emergency:
            showingSupport = true
        }
    }
}

/// Every citation of a lesson, and who has not checked it yet.
private struct CampusSourcesSheet: View {
    let sources: [CampusSource]
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.l) {
                    ScreenTitle("Sources")
                    ForEach(sources) { source in
                        VStack(alignment: .leading, spacing: Space.xxs) {
                            Text(source.shortCitation)
                                .font(.footnote.weight(.medium))
                                .foregroundStyle(AppTheme.ink)
                            Text(source.title)
                                .font(.footnote)
                                .foregroundStyle(AppTheme.secondaryText)
                            if let design = source.design {
                                Text(design)
                                    .font(.caption)
                                    .foregroundStyle(AppTheme.quietText)
                            }
                            if let url = URL(string: source.url) {
                                Link("Open the source", destination: url)
                                    .font(.footnote.weight(.medium))
                                    .frame(minHeight: 44)
                            }
                        }
                    }
                    Text(CampusPackStore.shared.reviewNote)
                        .font(.footnote)
                        .foregroundStyle(AppTheme.quietText)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, Layout.page)
                .padding(.vertical, Space.m)
            }
            .appScreen()
            .sheetBar(onClose: { dismiss() })
        }
    }
}

// MARK: - Blocks

private struct CampusBlockView: View {
    let block: CampusBlock
    let onRoute: (CampusRoute) -> Void

    var body: some View {
        switch block {
        case .opening(let text):
            Text(text)
                .font(.title3)
                .foregroundStyle(AppTheme.ink)
        case .explanation(let heading, let text, let productRule):
            VStack(alignment: .leading, spacing: Space.xs) {
                if productRule {
                    Label("How ATHLE works", systemImage: "gearshape")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(AppTheme.secondaryText)
                }
                if let heading { CRBlockHeading(heading) }
                Text(text)
                    .font(.body)
                    .foregroundStyle(AppTheme.ink)
            }
        case .example(let heading, let text):
            VStack(alignment: .leading, spacing: Space.xs) {
                Label("Example", systemImage: "person.crop.circle.dashed")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(AppTheme.secondaryText)
                if let heading { CRBlockHeading(heading) }
                Text(text)
                    .font(.body)
                    .foregroundStyle(AppTheme.ink)
            }
            .padding(Layout.tile)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: Radius.card, style: .continuous).fill(AppTheme.tile))
        case .evidence:
            CREvidenceBlockView(block: block, charts: [], startsOpen: false)
        case .visual(let id):
            if let visual = CampusPackStore.visual(id) { CampusVisualView(visual: visual) }
        case .scenario(let nodes, let personalRoute):
            CRScenarioView(nodes: nodes, personalRoute: personalRoute, onRoute: onRoute)
        case .retrieval(let prompt, let reveal, let misconception):
            CRRetrievalView(prompt: prompt, reveal: reveal, misconception: misconception)
        case .reflection(let prompt, _):
            CRReflectionView(prompt: prompt)
        case .safety(let text, let route):
            CRSafetyBlockView(text: text, route: route, onRoute: onRoute)
        case .closing(let text):
            Text(text)
                .font(.title3.weight(.medium))
                .foregroundStyle(AppTheme.ink)
        }
    }
}

private struct CRBlockHeading: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text)
            .font(.headline)
            .foregroundStyle(AppTheme.ink)
            .accessibilityAddTraits(.isHeader)
    }
}

/// Research: one plain sentence in normal ink. "How do we know?" opens the exact text, who was studied, the limits, any
/// data chart and the source.
private struct CREvidenceBlockView: View {
    let block: CampusBlock
    let charts: [String]
    /// Detail Full opens it right away; a tap still closes it.
    let startsOpen: Bool
    @State private var tapped: Bool?

    private var isOpen: Bool { tapped ?? startsOpen }

    var body: some View {
        if case .evidence(let heading, let text, let simple, let claimIDs, let guidance) = block {
            let claims = claimIDs.compactMap(CampusPackStore.claim)
            VStack(alignment: .leading, spacing: Space.s) {
                if let heading { CRBlockHeading(heading) }
                Text(simple ?? text)
                    .font(.body)
                    .foregroundStyle(AppTheme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Button {
                    withAnimation(Motion.reduced ? nil : .easeOut(duration: 0.2)) { tapped = !isOpen }
                } label: {
                    HStack(spacing: Space.xxs) {
                        Text("How do we know?")
                        Image(systemName: isOpen ? "chevron.up" : "chevron.down").accessibilityHidden(true)
                    }
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(AppTheme.ink)
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.pressable)
                .accessibilityValue(AppLanguage.t(isOpen ? "Open" : "Closed"))
                .accessibilityHint("Shows who was studied, what was found and what it can't tell you")
                if isOpen {
                    VStack(alignment: .leading, spacing: Space.m) {
                        Label(guidance ? "Official guidance" : "What research says", systemImage: guidance ? "building.columns" : "doc.text.magnifyingglass")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(AppTheme.secondaryText)
                        if simple != nil {
                            Text(text)
                                .font(.callout)
                                .foregroundStyle(AppTheme.ink)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        ForEach(claims) { claim in CRClaimDetail(claim: claim) }
                        ForEach(charts, id: \.self) { id in
                            if let visual = CampusPackStore.visual(id) { CampusVisualView(visual: visual, framed: false) }
                        }
                    }
                }
            }
            .padding(Layout.card)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassSurface(cornerRadius: Radius.card)
        }
    }
}

private struct CRClaimDetail: View {
    let claim: CampusClaim

    var body: some View {
        VStack(alignment: .leading, spacing: Space.xxs) {
            Text(claim.statement)
                .font(.callout.weight(.medium))
                .foregroundStyle(AppTheme.ink)
            if let population = claim.population {
                Text(tr("Who was studied: \(population)"))
                    .font(.footnote)
                    .foregroundStyle(AppTheme.secondaryText)
            }
            ForEach(claim.limitations, id: \.self) { limit in
                Text(tr("Limit: \(limit)"))
                    .font(.footnote)
                    .foregroundStyle(AppTheme.secondaryText)
            }
            let cited = claim.sourceIDs.compactMap(CampusPackStore.source).map(\.shortCitation)
            if !cited.isEmpty {
                Text(cited.joined(separator: "; "))
                    .font(.caption)
                    .foregroundStyle(AppTheme.quietText)
            }
        }
    }
}

/// A decision scenario: pick, see why, then see every option's reasoning.
private struct CRScenarioView: View {
    let nodes: [CampusScenarioNode]
    let personalRoute: CampusRoute?
    let onRoute: (CampusRoute) -> Void
    @State private var currentID: String?
    @State private var picks: [String: Int] = [:]
    @State private var showAll: Set<String> = []

    private var shown: [CampusScenarioNode] {
        // The first node, then each picked node's next one.
        var out: [CampusScenarioNode] = []
        var node = nodes.first
        for _ in 0..<nodes.count {
            guard let current = node else { break }
            out.append(current)
            guard picks[current.id] != nil, let next = current.next else { break }
            node = nodes.first { $0.id == next }
        }
        return out
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            Label("What would you do?", systemImage: "arrow.triangle.branch")
                .font(.caption.weight(.medium))
                .foregroundStyle(AppTheme.secondaryText)
            ForEach(shown, id: \.id) { node in nodeView(node) }
            if let personalRoute {
                Button { onRoute(personalRoute) } label: {
                    Text(personalRoute == .checkin ? "This is me right now: open my check-in" : "This is me right now: someone to talk to")
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(AppTheme.ink)
                        .frame(minHeight: 44)
                }
            }
        }
        .padding(Layout.card)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassSurface(cornerRadius: Radius.card)
    }

    @ViewBuilder
    private func nodeView(_ node: CampusScenarioNode) -> some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Text(node.prompt)
                .font(.body)
                .foregroundStyle(AppTheme.ink)
            ForEach(Array(node.choices.enumerated()), id: \.offset) { index, choice in
                choiceRow(node: node, index: index, choice: choice)
            }
            if picks[node.id] != nil, !showAll.contains(node.id) {
                Button("Compare all answers") { showAll.insert(node.id) }
                    .font(.footnote.weight(.medium))
                    .frame(minHeight: 44)
            }
        }
        .sensoryFeedback(.selection, trigger: picks[node.id])
    }

    private func choiceRow(node: CampusScenarioNode, index: Int, choice: CampusScenarioChoice) -> some View {
        let picked: Bool = picks[node.id] == index
        let reveal: Bool = picked || showAll.contains(node.id)
        let label: String = AppLanguage.t(choice.semantics.label)
        let feedback: String = reveal ? label + ". " + choice.why : ""
        let fill: Color = picked ? AppTheme.glass : AppTheme.tile
        let edge: Color = picked ? AppTheme.ink.opacity(0.4) : AppTheme.hairline
        let shape = RoundedRectangle(cornerRadius: Radius.tile, style: .continuous)
        return Button {
            picks[node.id] = index
        } label: {
            VStack(alignment: .leading, spacing: Space.xxs) {
                Text(choice.text)
                    .font(.callout)
                    .foregroundStyle(AppTheme.ink)
                    .multilineTextAlignment(.leading)
                if reveal {
                    Text(verbatim: feedback)
                        .font(.footnote)
                        .foregroundStyle(AppTheme.secondaryText)
                }
            }
            .padding(Layout.tile)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(shape.fill(fill))
            .overlay(shape.strokeBorder(edge))
        }
        .buttonStyle(.plain)
        .disabled(picks[node.id] != nil)
        .accessibilityValue(feedback)
    }

}

/// Retrieval: think first, then reveal. Nothing is scored.
private struct CRRetrievalView: View {
    let prompt: String
    let reveal: String
    let misconception: String?
    @State private var revealed = false

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Label("Quick check", systemImage: "brain")
                .font(.caption.weight(.medium))
                .foregroundStyle(AppTheme.secondaryText)
            Text(prompt)
                .font(.body)
                .foregroundStyle(AppTheme.ink)
            if revealed {
                Text(reveal)
                    .font(.callout)
                    .foregroundStyle(AppTheme.ink)
                if let misconception {
                    Text(misconception)
                        .font(.footnote)
                        .foregroundStyle(AppTheme.secondaryText)
                }
            } else {
                Button("Show answer") {
                    withAnimation(Motion.reduced ? nil : .easeOut(duration: 0.2)) { revealed = true }
                }
                .font(.footnote.weight(.medium))
                .frame(minHeight: 44)
            }
        }
        .padding(Layout.card)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassSurface(cornerRadius: Radius.card)
    }
}

/// An optional reflection: a private scratch field. Nothing typed here is saved.
private struct CRReflectionView: View {
    let prompt: String
    @State private var text = ""
    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Label("If you like", systemImage: "pencil.line")
                .font(.caption.weight(.medium))
                .foregroundStyle(AppTheme.secondaryText)
            Text(prompt)
                .font(.body)
                .foregroundStyle(AppTheme.ink)
            TextField("Think it through here, or just in your head", text: $text, axis: .vertical)
                .lineLimit(2...6)
                .focused($focused)
                .padding(Layout.tile)
                .background(RoundedRectangle(cornerRadius: Radius.tile, style: .continuous).fill(AppTheme.tile))
            Text("Nothing you type here is saved or sent anywhere.")
                .font(.caption)
                .foregroundStyle(AppTheme.quietText)
        }
    }
}

private struct CRSafetyBlockView: View {
    let text: String
    let route: CampusRoute
    let onRoute: (CampusRoute) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Label("Safety first", systemImage: "cross.case")
                .font(.caption.weight(.medium))
                .foregroundStyle(AppTheme.danger)
            Text(text)
                .font(.body)
                .foregroundStyle(AppTheme.ink)
            Button { onRoute(route) } label: {
                Text(route == .checkin ? "Open my check-in" : route == .support ? "Someone to talk to" : "Emergency help")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(AppTheme.ink)
                    .frame(minHeight: 44)
            }
        }
        .padding(Layout.card)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassSurface(cornerRadius: Radius.card)
    }
}

// MARK: - Visuals

/// A chart or diagram. A real measurement keeps its caption; what a drawn model can't show, who was studied, the limits and
/// the table stand behind the (i) (F207).
struct CampusVisualView: View {
    let visual: CampusVisual
    /// false inside a research card, which has its own surface.
    var framed = true
    @State private var asTable = false
    @State private var showingInfo = false
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if framed {
            content
                .padding(Layout.card)
                .frame(maxWidth: .infinity, alignment: .leading)
                .glassSurface(cornerRadius: Radius.card)
        } else {
            content
        }
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            HStack(alignment: .firstTextBaseline, spacing: Space.s) {
                CRBlockHeading(visual.title)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Button { withAnimation(Motion.reduced ? nil : .easeOut(duration: 0.2)) { showingInfo.toggle() } } label: {
                    Image(systemName: showingInfo ? "info.circle.fill" : "info.circle")
                        .font(.body)
                        .foregroundStyle(AppTheme.secondaryText)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.pressable)
                .accessibilityLabel("About this picture")
                .accessibilityValue(AppLanguage.t(showingInfo ? "Open" : "Closed"))
            }
            if visual.isIllustrative {
                Label("Example numbers", systemImage: "person.crop.circle.dashed")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(AppTheme.secondaryText)
            }
            Group {
                if asTable || tableOnly {
                    CampusTableView(table: visual.table)
                } else if visual.chartType == "cards" {
                    // Cards are typed into: each title and field stays reachable with VoiceOver.
                    chart
                        .accessibilityElement(children: .contain)
                        .accessibilityLabel(visual.altText)
                } else {
                    chart
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(visual.altText)
                }
            }
            if isDataChart || showingInfo {
                Text(visual.caption)
                    .font(.footnote)
                    .foregroundStyle(AppTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if showingInfo {
                if let population = visual.populationLabel {
                    Text(tr("Who: \(population)"))
                        .font(.caption)
                        .foregroundStyle(AppTheme.quietText)
                }
                if let limit = visual.limitationLabel {
                    Text(tr("Limit: \(limit)"))
                        .font(.caption)
                        .foregroundStyle(AppTheme.quietText)
                }
                if !tableOnly {
                    Button(asTable ? "Show as a chart" : "Show as a table") { asTable.toggle() }
                        .font(.footnote.weight(.medium))
                        .frame(minHeight: 44)
                }
            }
        }
    }

    /// With accessibility text sizes a data chart is always its table (nothing to switch).
    private var tableOnly: Bool { typeSize.isAccessibilitySize && isDataChart }

    private var isDataChart: Bool { ["interval", "guidance", "counts", "series"].contains(visual.chartType) }

    @ViewBuilder
    private var chart: some View {
        switch visual.chartType {
        case "interval": CRIntervalChart(panels: visual.panels ?? [])
        case "guidance": CRGuidanceChart(rows: visual.rows ?? [], units: visual.units ?? "")
        case "counts": CRCountsChart(rows: visual.rows ?? [])
        case "series": CRSeriesChart(points: visual.points ?? [], units: visual.units ?? "")
        case "iconArray": CRIconArray(panels: visual.panels ?? [])
        case "flow": CRFlowDiagram(steps: visual.steps ?? [], branches: visual.branches ?? [])
        case "columns": CRColumnsDiagram(columns: visual.columns ?? [])
        case "circles": CRCirclesDiagram(labels: visual.labels ?? [])
        case "cards": CRCardsDiagram(cards: visual.cards ?? [])
        case "pitch": CRPitchDiagram(players: visual.players ?? [], space: visual.space)
        default: CampusTableView(table: visual.table)
        }
    }
}

struct CampusTableView: View {
    let table: CampusVisual.Table

    var body: some View {
        Grid(alignment: .leading, horizontalSpacing: Space.s, verticalSpacing: Space.xs) {
            GridRow {
                ForEach(Array(table.columns.enumerated()), id: \.offset) { _, column in
                    Text(column).font(.caption.weight(.semibold)).foregroundStyle(AppTheme.ink)
                }
            }
            Divider()
            ForEach(Array(table.rows.enumerated()), id: \.offset) { _, row in
                GridRow {
                    ForEach(Array(row.enumerated()), id: \.offset) { _, cell in
                        Text(cell).font(.caption).foregroundStyle(AppTheme.secondaryText)
                    }
                }
            }
        }
    }
}

/// Estimates with their intervals against the "no difference" line; ratios on a log scale.
private struct CRIntervalChart: View {
    let panels: [CampusVisual.Panel]

    var body: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            ForEach(Array(panels.enumerated()), id: \.offset) { _, panel in
                VStack(alignment: .leading, spacing: Space.xxs) {
                    Text([panel.label, panel.units].compactMap { $0 }.joined(separator: " · "))
                        .font(.caption.weight(.medium))
                        .foregroundStyle(AppTheme.secondaryText)
                    let rows = panel.rows ?? []
                    let chart = Chart {
                        if let null = panel.nullValue {
                            RuleMark(x: .value("No difference", null))
                                .lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 3]))
                                .foregroundStyle(AppTheme.mutedText)
                        }
                        ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                            RuleMark(xStart: .value("Lower", row.lower), xEnd: .value("Upper", row.upper), y: .value("Estimate", row.label))
                                .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round))
                                .foregroundStyle(row.sensitivity == true ? AppTheme.mutedText : AppTheme.ink.opacity(0.55))
                            PointMark(x: .value("Value", row.value), y: .value("Estimate", row.label))
                                .symbolSize(70)
                                .foregroundStyle(AppTheme.ink)
                        }
                    }
                    .chartYAxis { AxisMarks { _ in AxisValueLabel().font(.caption2) } }
                    .frame(height: CGFloat(max(rows.count, 1)) * 44 + 28)
                    if panel.scale == "log" {
                        chart.chartXScale(type: .log)
                    } else {
                        chart
                    }
                }
            }
        }
    }
}

/// Guidance ranges, one band per group; a band with no upper limit fades out.
private struct CRGuidanceChart: View {
    let rows: [CampusVisual.Row]
    let units: String

    var body: some View {
        Chart {
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                let lower = row.lower ?? 0
                let upper = row.upper ?? (lower + 2)
                BarMark(xStart: .value("From", lower), xEnd: .value("To", upper), y: .value("Group", row.label), height: .fixed(18))
                    .foregroundStyle(row.highlight == true ? AppTheme.ink : AppTheme.ink.opacity(row.upper == nil ? 0.15 : 0.3))
                    .annotation(position: .trailing) {
                        Text(row.upper.map { "\(Self.format(lower))–\(Self.format($0)) \(units)" } ?? "\(Self.format(lower))+ \(units)")
                            .font(.caption2)
                            .foregroundStyle(AppTheme.secondaryText)
                    }
            }
        }
        .frame(height: CGFloat(rows.count) * 44 + 28)
    }

    static func format(_ value: Double) -> String { value.formatted(.number.precision(.fractionLength(0...1))) }
}

/// Counts of people out of one denominator.
private struct CRCountsChart: View {
    let rows: [CampusVisual.Row]

    var body: some View {
        Chart {
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                BarMark(x: .value("People", row.value ?? 0), y: .value("Step", row.label), height: .fixed(18))
                    .foregroundStyle(AppTheme.ink.opacity(0.55))
                    .annotation(position: .trailing) {
                        Text((row.value ?? 0).formatted())
                            .font(.caption2)
                            .foregroundStyle(AppTheme.secondaryText)
                    }
            }
        }
        .frame(height: CGFloat(rows.count) * 44 + 28)
    }
}

/// A short series; a missing value breaks the line rather than being guessed.
private struct CRSeriesChart: View {
    let points: [CampusVisual.Point]
    let units: String

    private var segments: [(index: Int, label: String, value: Double, segment: Int)] {
        var out: [(Int, String, Double, Int)] = []
        var segment = 0
        for (i, point) in points.enumerated() {
            if let value = point.value { out.append((i, point.label, value, segment)) } else { segment += 1 }
        }
        return out
    }

    var body: some View {
        Chart {
            ForEach(segments, id: \.index) { point in
                LineMark(x: .value("Day", point.label), y: .value(units, point.value), series: .value("Run", point.segment))
                    .foregroundStyle(AppTheme.ink.opacity(0.6))
                PointMark(x: .value("Day", point.label), y: .value(units, point.value))
                    .foregroundStyle(AppTheme.ink)
            }
            ForEach(Array(points.enumerated()).filter { $0.element.note != nil }, id: \.offset) { _, point in
                RuleMark(x: .value("Day", point.label))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [2, 3]))
                    .foregroundStyle(AppTheme.mutedText)
                    .annotation(position: .top) {
                        Text(point.note ?? "").font(.caption2).foregroundStyle(AppTheme.secondaryText)
                    }
            }
        }
        .chartXScale(domain: points.map(\.label))
        .frame(height: 180)
    }
}

/// Marks out of a total, so a relative change can be seen as an absolute one.
private struct CRIconArray: View {
    let panels: [CampusVisual.Panel]

    var body: some View {
        HStack(alignment: .top, spacing: Space.m) {
            ForEach(Array(panels.enumerated()), id: \.offset) { _, panel in
                VStack(alignment: .leading, spacing: Space.xs) {
                    Text(tr("\(panel.label): \(panel.marked ?? 0) in \(panel.total ?? 0)"))
                        .font(.caption.weight(.medium))
                        .foregroundStyle(AppTheme.secondaryText)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 2), count: 10), spacing: 2) {
                        ForEach(0..<(panel.total ?? 0), id: \.self) { i in
                            Circle()
                                .fill(i < (panel.marked ?? 0) ? AppTheme.ink : AppTheme.hairline)
                                .aspectRatio(1, contentMode: .fit)
                        }
                    }
                }
            }
        }
    }
}

private struct CRFlowDiagram: View {
    let steps: [CampusVisual.Step]
    let branches: [CampusVisual.Branch]

    var body: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                if index > 0 {
                    Image(systemName: "arrow.down").font(.caption).foregroundStyle(AppTheme.mutedText).padding(.leading, Space.m)
                }
                box(step.title, step.text)
            }
            if !branches.isEmpty {
                Image(systemName: "arrow.down").font(.caption).foregroundStyle(AppTheme.mutedText).padding(.leading, Space.m)
                ForEach(Array(branches.enumerated()), id: \.offset) { _, branch in
                    HStack(alignment: .firstTextBaseline, spacing: Space.xs) {
                        Text(branch.label)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(branch.safety == true ? AppTheme.danger : AppTheme.secondaryText)
                            .frame(minWidth: 56, alignment: .leading)
                        box(branch.title, nil)
                    }
                }
            }
        }
    }

    private func box(_ title: String, _ text: String?) -> some View {
        VStack(alignment: .leading, spacing: Space.xxs) {
            Text(title).font(.callout.weight(.medium)).foregroundStyle(AppTheme.ink)
            if let text { Text(text).font(.footnote).foregroundStyle(AppTheme.secondaryText) }
        }
        .padding(Space.s)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: Radius.tile, style: .continuous).fill(AppTheme.tile))
    }
}

private struct CRColumnsDiagram: View {
    let columns: [CampusVisual.Column]

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .top, spacing: Space.s) { content }
            VStack(alignment: .leading, spacing: Space.s) { content }
        }
    }

    @ViewBuilder
    private var content: some View {
        ForEach(Array(columns.enumerated()), id: \.offset) { _, column in
            VStack(alignment: .leading, spacing: Space.xs) {
                Text(column.title).font(.callout.weight(.medium)).foregroundStyle(AppTheme.ink)
                ForEach(column.items, id: \.self) { item in
                    Text("• \(item)").font(.footnote).foregroundStyle(AppTheme.secondaryText)
                }
            }
            .padding(Space.s)
            .frame(maxWidth: .infinity, alignment: .topLeading)
            .background(RoundedRectangle(cornerRadius: Radius.tile, style: .continuous).fill(AppTheme.tile))
        }
    }
}

/// Equal circles, never ranked.
private struct CRCirclesDiagram: View {
    let labels: [String]

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: Space.s)], spacing: Space.s) {
            ForEach(labels, id: \.self) { label in
                Text(label)
                    .font(.footnote)
                    .foregroundStyle(AppTheme.ink)
                    .multilineTextAlignment(.center)
                    .padding(Space.xs)
                    .frame(width: 96, height: 96)
                    .background(Circle().fill(AppTheme.tile))
                    .overlay(Circle().strokeBorder(AppTheme.hairline))
            }
        }
    }
}

/// Cards the athlete may type into. Kept in memory only, never saved.
private struct CRCardsDiagram: View {
    let cards: [CampusVisual.Card]
    @State private var texts: [String] = []

    var body: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            ForEach(Array(cards.enumerated()), id: \.offset) { index, card in
                if index > 0 {
                    Image(systemName: "arrow.down").font(.caption).foregroundStyle(AppTheme.mutedText).padding(.leading, Space.m)
                }
                VStack(alignment: .leading, spacing: Space.xxs) {
                    Text(card.title).font(.callout.weight(.medium)).foregroundStyle(AppTheme.ink)
                    TextField(card.placeholder ?? "", text: binding(index), axis: .vertical)
                        .font(.footnote)
                        .lineLimit(1...3)
                        .accessibilityLabel(card.title)
                }
                .padding(Space.s)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: Radius.tile, style: .continuous).fill(AppTheme.tile))
            }
        }
        .onAppear { if texts.count != cards.count { texts = Array(repeating: "", count: cards.count) } }
    }

    private func binding(_ index: Int) -> Binding<String> {
        Binding(get: { texts.indices.contains(index) ? texts[index] : "" },
                set: { if texts.indices.contains(index) { texts[index] = $0 } })
    }
}

/// A top-down freeze frame from no sport in particular.
private struct CRPitchDiagram: View {
    let players: [CampusVisual.Player]
    let space: CampusVisual.Player?

    var body: some View {
        GeometryReader { geo in
            let size = geo.size
            ZStack {
                RoundedRectangle(cornerRadius: Radius.tile, style: .continuous).fill(AppTheme.tile)
                RoundedRectangle(cornerRadius: Radius.tile, style: .continuous).strokeBorder(AppTheme.hairline)
                if let space {
                    Ellipse()
                        .fill(AppTheme.spark.opacity(0.45))
                        .frame(width: size.width * 0.22, height: size.height * 0.2)
                        .overlay(Text(space.label).font(.caption2).foregroundStyle(AppTheme.ink))
                        .position(x: space.x * size.width, y: space.y * size.height)
                }
                ForEach(Array(players.enumerated()), id: \.offset) { _, player in
                    VStack(spacing: 2) {
                        Circle()
                            .fill(player.side == "opponent" ? Color.clear : AppTheme.ink)
                            .overlay(Circle().strokeBorder(AppTheme.ink, lineWidth: 2))
                            .frame(width: player.side == "you" ? 20 : 14, height: player.side == "you" ? 20 : 14)
                        Text(player.label).font(.caption2).foregroundStyle(AppTheme.secondaryText)
                    }
                    .position(x: player.x * size.width, y: player.y * size.height)
                }
            }
        }
        .aspectRatio(1.4, contentMode: .fit)
    }
}
#endif
