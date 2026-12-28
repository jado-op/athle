import Charts
import SwiftUI

/// A long read, this week first (#40, decision 15): the title, one line, three steps, the help line, "Got it". The whole
/// text — chapters in a reading serif, the athlete's own chart, the example, all five steps, the sources — stands behind
/// "Read it all" (open right away in Detail Full).
struct BriefingReaderView: View {
    let briefing: Briefing
    /// The insight that picked it (its "why" and chart); nil when the athlete opened it from the list.
    let insight: TwinInsight?
    let alreadyRead: Bool
    /// The athlete's sport family: its examples and its words.
    let familyID: String

    @Environment(\.dismiss) private var dismiss
    @AppStorage(DetailLevel.key) private var detail = DetailLevel.short.rawValue
    @State private var tapped: Bool?
    @State private var showingWhy = false
    /// "Got it" was tapped: the same page says what comes next.
    @State private var done = false
    /// Sick, paused or something hurts: the steps that ask for training wait.
    @State private var held = false

    private var family: SportFamily { AcademyContent.pack.families[familyID] ?? .general }
    private func words(_ text: String?) -> String { family.fill(text ?? "") }
    private var isOpen: Bool { tapped ?? (detail == DetailLevel.full.rawValue) }

    var body: some View {
        let short = LongReads.words(for: briefing, family: family)
        VStack(spacing: 0) {
            // The app's popup bar: the same ✕ in the same place as every other sheet.
            SheetTopBar(leading: .close, onLeading: { dismiss() })
            ScrollView {
                VStack(alignment: .leading, spacing: Space.xl) {
                    header(short)
                    thisWeek(short)
                    VStack(alignment: .leading, spacing: Space.s) {
                        if let help = short.help { Text(verbatim: help).fixedSize(horizontal: false, vertical: true) }
                        Text(verbatim: short.helpAlways).fixedSize(horizontal: false, vertical: true)
                    }
                    .font(.body)
                    .foregroundStyle(AppTheme.ink)
                    whole
                    if let insight { why(insight) }
                    Text("This page teaches. It can't tell you what's wrong.")
                        .font(.footnote)
                        .foregroundStyle(AppTheme.quietText)
                        .fixedSize(horizontal: false, vertical: true)
                    ending
                }
                .padding(.horizontal, Layout.page)
                .padding(.top, Layout.titleTop)
                .padding(.bottom, Space.xxxl)
                // A comfortable measure for the reading serif: about 65–70 characters a line on a wide screen.
                .frame(maxWidth: 600, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .scrollIndicators(.hidden)
        }
        .background(MistBackground().ignoresSafeArea())
        .sensoryFeedback(Haptics.done, trigger: done)
        .onAppear {
            let status = DayStatusStore.status()
            held = DayFactsBuilder.pain().any || status == .sick || status == .concussion || IllnessStore.answer() == .yes
        }
    }

    private func header(_ short: LongReads.Words) -> some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            Text(verbatim: short.title)
                .scaledFont(size: 34, weight: .regular, relativeTo: .largeTitle)
                .tracking(-0.8)
                .foregroundStyle(AppTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Text(verbatim: short.line)
                .font(.title3)
                .foregroundStyle(AppTheme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func thisWeek(_ short: LongReads.Words) -> some View {
        let steps = LongReads.steps(short, held: held)
        return VStack(alignment: .leading, spacing: Space.s) {
            Text("This week")
                .scaledFont(size: 20, weight: .medium, relativeTo: .title3)
                .foregroundStyle(AppTheme.ink)
                .accessibilityAddTraits(.isHeader)
            ForEach(Array(steps.enumerated()), id: \.offset) { index, step in stepRow(index, step) }
            if steps.count < short.steps.count {
                Text("Steps with training wait until you feel well and nothing hurts.")
                    .font(.footnote)
                    .foregroundStyle(AppTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(Layout.card)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassSurface(cornerRadius: Radius.card)
    }

    private func stepRow(_ index: Int, _ step: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s) {
            Text("\(index + 1)")
                .font(.body.weight(.medium).monospacedDigit())
                .foregroundStyle(AppTheme.secondaryText)
                .frame(minWidth: 20, alignment: .leading)
                .accessibilityLabel(tr("Step \(index + 1)"))
            Text(verbatim: step)
                .font(.body)
                .foregroundStyle(AppTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: The whole text

    @ViewBuilder
    private var whole: some View {
        foldRow(tr("Read it all · \(briefing.minutes) min"), open: isOpen) { tapped = !isOpen }
            .accessibilityIdentifier("longread.all")
        if isOpen {
            Text(words(briefing.dek))
                .font(.reading(20))
                .lineSpacing(6)
                .foregroundStyle(AppTheme.ink.opacity(0.75))
                .fixedSize(horizontal: false, vertical: true)
            ForEach(Array(briefing.chapters.enumerated()), id: \.offset) { index, chapter in
                chapterView(index, chapter)
            }
            sources
        }
    }

    private func why(_ insight: TwinInsight) -> some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            foldRow(AppLanguage.t("Why you got this"), open: showingWhy) { showingWhy.toggle() }
            if showingWhy {
                Text(insight.why)
                    .font(.body)
                    .foregroundStyle(AppTheme.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func foldRow(_ title: String, open: Bool, _ toggle: @escaping () -> Void) -> some View {
        Button { withAnimation(Motion.reduced ? nil : .easeOut(duration: 0.2)) { toggle() } } label: {
            HStack(spacing: Space.s) {
                Text(verbatim: title)
                    .font(.body.weight(.medium))
                    .foregroundStyle(AppTheme.ink)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.down")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(AppTheme.mutedText)
                    .rotationEffect(.degrees(open ? 180 : 0))
                    .accessibilityHidden(true)
            }
            .frame(minHeight: 48)
            .contentShape(Rectangle())
        }
        .buttonStyle(.pressable)
        .accessibilityValue(AppLanguage.t(open ? "Open" : "Closed"))
    }

    private func chapterView(_ index: Int, _ chapter: BriefingChapter) -> some View {
        VStack(alignment: .leading, spacing: Space.m) {
            VStack(alignment: .leading, spacing: Space.xs) {
                Text(tr("Chapter \(index + 1)"))
                    .font(.footnote.weight(.medium).monospacedDigit())
                    .foregroundStyle(AppTheme.quietText)
                Text(words(chapter.title))
                    .scaledFont(size: 26, weight: .regular, relativeTo: .title2)
                    .tracking(-0.5)
                    .foregroundStyle(AppTheme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
            }
            ForEach(Array(chapter.blocks.enumerated()), id: \.offset) { position, block in
                // Without data the paragraph after the chart talks about the pattern in general, not about "yours above" (F203).
                if insight?.evidence == nil, position > 0, chapter.blocks[position - 1].kind == .yourData, block.kind == .p,
                   let text = LongReads.words(for: briefing, family: family).withoutChart {
                    paragraph(text)
                } else {
                    blockView(block)
                }
            }
        }
        .padding(.top, Space.xl)
    }

    private func paragraph(_ text: String) -> some View {
        Text(verbatim: text)
            .font(.reading(18))
            .lineSpacing(7)
            .foregroundStyle(AppTheme.ink.opacity(0.88))
            .fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder
    private func blockView(_ block: BriefingBlock) -> some View {
        let resolved = block.resolved(for: familyID)
        switch block.kind {
        case .p:
            paragraph(words(resolved.text))
        case .h:
            Text(words(resolved.text))
                .scaledFont(size: 20, weight: .medium, relativeTo: .title3)
                .foregroundStyle(AppTheme.ink)
                .padding(.top, Space.xs)
                .fixedSize(horizontal: false, vertical: true)
        case .quote:
            Text(words(resolved.text))
                .scaledFont(size: 24, weight: .regular, relativeTo: .title2)
                .tracking(-0.4)
                .lineSpacing(5)
                .foregroundStyle(AppTheme.ink)
                .padding(.vertical, Space.s)
                .padding(.leading, Space.m)
                .overlay(alignment: .leading) { Rectangle().fill(briefing.topic.color).frame(width: 2) }
                .fixedSize(horizontal: false, vertical: true)
        case .example:
            VStack(alignment: .leading, spacing: Space.xs) {
                Text("Example")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(briefing.topic.color)
                Text(words(resolved.title))
                    .scaledFont(size: 17, weight: .medium, relativeTo: .headline)
                    .foregroundStyle(AppTheme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Text(words(resolved.text))
                    .font(.reading(17))
                    .lineSpacing(6)
                    .foregroundStyle(AppTheme.ink.opacity(0.82))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(Layout.card)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassSurface(cornerRadius: Radius.card)
        case .yourData:
            if let evidence = insight?.evidence {
                VStack(alignment: .leading, spacing: Space.s) {
                    Text("Your data")
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(AuraTone.mind.mark)
                    LongReadChart(evidence: evidence)
                }
                .padding(Layout.card)
                .frame(maxWidth: .infinity, alignment: .leading)
                .glassSurface(cornerRadius: Radius.card)
            } else {
                Text(verbatim: LongReads.words(for: briefing, family: family).emptyChart)
                    .font(.footnote)
                    .foregroundStyle(AppTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(Layout.tile)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(AppTheme.tile, in: RoundedRectangle(cornerRadius: Radius.tile, style: .continuous))
            }
        case .protocol:
            VStack(alignment: .leading, spacing: Space.s) {
                Text(words(block.title ?? "Your week"))
                    .scaledFont(size: 20, weight: .medium, relativeTo: .title3)
                    .foregroundStyle(AppTheme.ink)
                ForEach(Array((block.steps ?? []).enumerated()), id: \.offset) { index, step in
                    HStack(alignment: .top, spacing: Space.s) {
                        // A quiet numbered disc (colour stays for data; the topic lights the card's edge).
                        Text("\(index + 1)")
                            .font(.subheadline.weight(.medium).monospacedDigit())
                            .foregroundStyle(AppTheme.ink)
                            .frame(width: 28, height: 28) // the glyph column
                            .background(AppTheme.fill, in: Circle())
                            .accessibilityLabel(tr("Step \(index + 1)"))
                        Text(words(step))
                            .font(.body)
                            .lineSpacing(3)
                            .foregroundStyle(AppTheme.ink.opacity(0.9))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .padding(Layout.card)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassSurface(cornerRadius: Radius.card, tint: briefing.topic.color)
        }
    }

    @ViewBuilder
    private var sources: some View {
        if !briefing.sources.isEmpty {
            VStack(alignment: .leading, spacing: Space.xs) {
                Text("Sources")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(AppTheme.secondaryText)
                ForEach(briefing.sources, id: \.url) { source in
                    Text(source.detail)
                        .font(.footnote)
                        .foregroundStyle(AppTheme.quietText)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    @ViewBuilder
    private var ending: some View {
        if done {
            VStack(alignment: .leading, spacing: Space.m) {
                followUps
                Button("Close") { dismiss() }
                    .buttonStyle(.secondary)
            }
        } else {
            // In the page, under the help line: nobody passes it without seeing it.
            Button("Got it") {
                if !alreadyRead {
                    AcademyStore.save(AcademyStore.reading(briefing.id, in: AcademyStore.load(), at: .now))
                    AcademyEvent.log(.lessonCompleted)
                }
                withAnimation(Motion.reduced ? nil : .easeOut(duration: 0.2)) { done = true }
            }
            .buttonStyle(.primary)
        }
    }
}

/// The athlete's own readings as a line with dots, with the numbers that make the claim checkable: the usual, the marked
/// days, and from when to when (N063).
struct LongReadChart: View {
    let evidence: TwinEvidence

    private var span: (first: Date, last: Date)? {
        let dates = evidence.points.map(\.date).sorted()
        guard let first = dates.first, let last = dates.last else { return nil }
        return (first, last)
    }

    private func day(_ date: Date) -> String { date.formatted(.dateTime.day().month(.abbreviated).locale(AppLanguage.locale)) }

    var body: some View {
        let reading = LongReads.reading(evidence)
        VStack(alignment: .leading, spacing: Space.xs) {
            chart(reading).frame(height: 120)
            if let span {
                HStack {
                    Text(verbatim: day(span.first))
                    Spacer(minLength: Space.s)
                    Text(verbatim: day(span.last))
                }
                .font(.caption.monospacedDigit())
                .foregroundStyle(AppTheme.secondaryText)
            }
            if let reading {
                Text(tr("Usual: \(LongReads.text(reading.usual, unit: evidence.unit)). Highlighted: \(LongReads.text(reading.marked, unit: evidence.unit))."))
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(AppTheme.ink)
                    .fixedSize(horizontal: false, vertical: true)
            } else if let last = evidence.points.last {
                let other = evidence.comparison?.last.map { tr("Dotted line: \(LongReads.text($0.value, unit: evidence.unit)).") } ?? ""
                Text(verbatim: NowCard.joined(tr("Now: \(LongReads.text(last.value, unit: evidence.unit))."), other))
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(AppTheme.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text(evidence.caption)
                .font(.footnote)
                .foregroundStyle(AppTheme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }

    private func chart(_ reading: LongReads.Reading?) -> some View {
        let tint = AuraTone.mind.mark
        return Chart {
            if let reading {
                RuleMark(y: .value("Usual", reading.usual))
                    .foregroundStyle(AppTheme.mutedText)
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 3]))
            }
            ForEach(Array(evidence.points.enumerated()), id: \.offset) { _, point in
                LineMark(x: .value("Day", point.date), y: .value("Value", point.value), series: .value("Series", "main"))
                    .foregroundStyle(tint.opacity(0.4))
                    .lineStyle(StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round))
                PointMark(x: .value("Day", point.date), y: .value("Value", point.value))
                    .foregroundStyle(point.marked ? tint : tint.opacity(0.35))
                    .symbolSize(point.marked ? 42 : 22)
            }
            ForEach(Array((evidence.comparison ?? []).enumerated()), id: \.offset) { _, point in
                LineMark(x: .value("Day", point.date), y: .value("Value", point.value), series: .value("Series", "comparison"))
                    .foregroundStyle(AppTheme.secondaryText)
                    .lineStyle(StrokeStyle(lineWidth: 1, lineCap: .round, dash: [2, 3]))
            }
        }
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .accessibilityHidden(true)
    }
}

// MARK: - Short follow-ups

extension BriefingReaderView {
    /// The Campus area that goes with each briefing topic.
    static func campusArea(for topic: BriefingTopic) -> String {
        switch topic {
        case .recovery: "sleep"
        case .strength: "training-science"
        case .mind: "psychology"
        case .fuel: "nutrition"
        }
    }

    /// Two short lessons from the matching Campus area, not yet read: the next step after the long one.
    @ViewBuilder
    var followUps: some View {
        let learned = CampusProgress.learned(UserDefaults.standard.string(forKey: CampusProgress.learnedKey) ?? "")
        let lessons = Array((campusTopics.first { $0.id == Self.campusArea(for: briefing.topic) }?.lessons ?? [])
            .filter { !learned.contains($0.id) }.prefix(2))
        if !lessons.isEmpty {
            RowGroup {
                ForEach(Array(lessons.enumerated()), id: \.element.id) { index, lesson in
                    if index > 0 { Rectangle().fill(AppTheme.hairline).frame(height: 1) }
                    PlainRow(title: index == 0 ? tr("Next: \(lesson.title)") : tr("Or: \(lesson.title)"), value: tr("\(lesson.minutes) min")) {
                        dismiss()
                        // Open the lesson once the reader has gone: Campus starts it as soon as the id is set.
                        Task { @MainActor in
                            try? await Task.sleep(for: .milliseconds(600))
                            CampusLaunch.shared.pendingLessonID = lesson.id
                            AcademyNavigation.shared.showingLessons = true
                        }
                    }
                }
            }
        }
    }
}
