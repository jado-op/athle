import SwiftUI

// The pieces of "What ATHLE knows about you" (#40, canon 3.4): one short sentence a line, the proof one tap away on "How
// ATHLE knows this", which also holds "Not right?". In Detail · Full the numbers stand under the sentence. Pain that came
// back is always whole, first, and never hidden (T9).

/// The tag on a line that changes the plan.
struct InPlanTag: View {
    var body: some View {
        Text("In your plan")
            .font(.footnote.weight(.medium))
            .foregroundStyle(AuraTone.training.mark)
    }
}

/// One thing ATHLE knows: icon, sentence, chevron.
struct KnowledgeRow: View {
    let line: KnowledgeLine
    /// What it changes this week, in a sentence (shown in Full).
    let effect: String?
    var openEvidence: (() -> Void)? = nil
    var fix: LineFix? = nil
    /// It changes the plan, also when not on a day of this week.
    var inPlan = false
    let notRight: () -> Void

    @AppStorage(DetailLevel.key) private var detail = DetailLevel.short.rawValue
    private var full: Bool { detail == DetailLevel.full.rawValue }
    private var steers: Bool { inPlan || effect != nil }

    var body: some View {
        if line.safety {
            safety
        } else if let openEvidence {
            Button(action: openEvidence) { row(chevron: true).contentShape(Rectangle()) }
                .buttonStyle(.pressable)
                .accessibilityHint(AppLanguage.t(BodyPage.howKnown))
        } else {
            HStack(alignment: .top, spacing: 0) {
                row(chevron: false)
                LineMenu(fix: fix, inPlan: steers, hide: notRight)
            }
        }
    }

    private var symbol: String {
        switch line.area {
        case .body: "figure.stand"
        case .training: "dumbbell"
        case .games: "trophy"
        case .mind: "bubble.left"
        case .habits: "moon"
        }
    }

    private func row(chevron: Bool) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s) {
            Image(systemName: symbol)
                .font(.subheadline)
                .foregroundStyle(AppTheme.secondaryText)
                .frame(width: 24)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Space.xxs) {
                Text(line.text)
                    .scaledFont(size: 17, relativeTo: .body)
                    .lineSpacing(4)
                    .foregroundStyle(AppTheme.ink)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                if steers { InPlanTag() }
                if full {
                    if let effect { note(effect) }
                    note(line.basis)
                }
            }
            Spacer(minLength: 0)
            if chevron {
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(AppTheme.secondaryText)
                    .accessibilityHidden(true)
            }
        }
        .padding(.vertical, Space.xs)
        .frame(maxWidth: .infinity, minHeight: Layout.barButton, alignment: .leading)
    }

    private func note(_ text: String) -> some View {
        Text(text)
            .font(.footnote)
            .foregroundStyle(AppTheme.secondaryText)
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
    }

    /// Pain that came back: the whole text, open, with where it comes from.
    private var safety: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s) {
            Image(systemName: "cross.case.fill")
                .font(.subheadline)
                .foregroundStyle(AppTheme.danger)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Space.xs) {
                Text(line.text)
                    .scaledFont(size: 17, relativeTo: .body)
                    .lineSpacing(4)
                    .foregroundStyle(AppTheme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                note(line.basis)
            }
            Spacer(minLength: 0)
        }
        .padding(Layout.card)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppTheme.tile, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

/// Where a wrong line's data can be fixed: the logged workouts (each with its pencil) or the games.
struct LineFix {
    let title: String
    let action: () -> Void
}

/// "Not right?" on a line without a page of its own: fix what it read, or hide the line. A line the plan listens to asks
/// first and says what taking it out does (K12: "delete" sounded like tidying up). Never on a pain line (T9).
struct LineMenu: View {
    let fix: LineFix?
    var inPlan = false
    let hide: () -> Void
    @State private var asking = false

    var body: some View {
        #if os(iOS)
        Menu {
            Section("Not right?") {
                if let fix {
                    Button(action: fix.action) { Label(fix.title, systemImage: "pencil") }
                }
                if inPlan {
                    Button { asking = true } label: { Label("This isn't right for me.", systemImage: "hand.thumbsdown") }
                } else {
                    Button(action: hide) { Label("Hide this line", systemImage: "eye.slash") }
                }
            }
        } label: {
            Image(systemName: "ellipsis")
                .font(.footnote.weight(.medium))
                .foregroundStyle(AppTheme.secondaryText)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .accessibilityLabel("Not right?")
        .confirmationDialog(AppLanguage.t("This isn't right for me."), isPresented: $asking, titleVisibility: .visible) {
            Button("Yes, stop using it", action: hide)
            Button("Keep it", role: .cancel) {}
        } message: {
            Text("Your plan stops using it.")
        }
        #else
        Button("Not right?", action: hide).font(.footnote)
        #endif
    }
}

/// Something the analysis found: how sure, the sentence, whether it is in the plan, and the long read behind it. The numbers
/// open on a tap, and by themselves in Full.
struct TwinInsightRow: View {
    let insight: TwinInsight
    let effect: String?
    let read: Bool
    let openBriefing: (Briefing) -> Void

    @AppStorage(DetailLevel.key) private var detail = DetailLevel.short.rawValue
    @State private var tapped: Bool?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var full: Bool { detail == DetailLevel.full.rawValue }
    private var open: Bool { tapped ?? full }
    private var tint: Color { insight.positive ? AppTheme.green : insight.kind.topic?.color ?? AuraTone.mind.mark }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            HStack(alignment: .firstTextBaseline, spacing: Space.xs) {
                Circle().fill(tint).frame(width: 6, height: 6).accessibilityHidden(true)
                Text(insight.positive ? "Going well" : insight.strength == .strong ? "Seen often" : "Early sign")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(tint)
                Spacer(minLength: Space.xs)
                if full, let trend = insight.trend, trend != .steady {
                    Text(trend.label)
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(AppTheme.secondaryText)
                }
            }
            Text(insight.headline)
                .scaledFont(size: 17, weight: .medium, relativeTo: .body)
                .lineSpacing(4)
                .foregroundStyle(AppTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
            if effect != nil { InPlanTag() }
            Button { withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) { tapped = !open } } label: {
                HStack(spacing: Space.xxs) {
                    Text(BodyPage.howKnown)
                    Image(systemName: "chevron.down")
                        .font(.caption.weight(.medium))
                        .rotationEffect(.degrees(open ? 180 : 0))
                        .accessibilityHidden(true)
                }
                .font(.footnote.weight(.medium))
                .foregroundStyle(AppTheme.secondaryText)
                .frame(minHeight: Layout.barButton)
                .contentShape(Rectangle())
            }
            .buttonStyle(.pressable)
            .accessibilityValue(AppLanguage.t(open ? "Open" : "Closed"))
            if open { numbers.transition(.opacity) }
            if let briefing = insight.briefing { longRead(briefing) }
        }
        .padding(Layout.card)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppTheme.tile, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
    }

    private var numbers: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            if let evidence = insight.evidence {
                TwinEvidenceChart(evidence: evidence, tint: tint).frame(height: 110)
            }
            if let effect {
                Text(effect).fixedSize(horizontal: false, vertical: true)
            }
            if !insight.detail.isEmpty {
                Text(insight.detail).fixedSize(horizontal: false, vertical: true)
            }
            Text(tr("From \(insight.basis)")).font(.footnote)
        }
        .font(.subheadline)
        .foregroundStyle(AppTheme.secondaryText)
    }

    private func longRead(_ briefing: Briefing) -> some View {
        Button {
            AcademyEvent.log(.insightOpened)
            openBriefing(briefing)
        } label: {
            HStack(spacing: Space.s) {
                VStack(alignment: .leading, spacing: Space.xxs) {
                    Text(briefing.title)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(AppTheme.ink)
                        .multilineTextAlignment(.leading)
                    Text(read ? tr("Long read · you read it") : tr("Long read · \(briefing.minutes) min"))
                        .font(.footnote)
                        .foregroundStyle(AppTheme.secondaryText)
                }
                Spacer(minLength: Space.xs)
                Image(systemName: read ? "checkmark" : "chevron.right")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(AppTheme.secondaryText)
                    .accessibilityHidden(true)
            }
            .padding(Layout.tile)
            // Pressable = glass; the insight's colour stays in its dot and label. A tile inside the card: card 28 → tile 20.
            .background(AppTheme.glass, in: RoundedRectangle(cornerRadius: Radius.tile, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: Radius.tile, style: .continuous)
                    .strokeBorder(AppTheme.glassEdge, lineWidth: 1)
            }
        }
        .buttonStyle(.pressable)
        .padding(.top, Space.xs)
    }
}

/// Something ATHLE can't say yet: the question, a real count (never a
/// head start, never a %), and the one thing that adds what's missing.
struct LearningRow: View {
    let question: String
    let progress: String
    /// nil for a pattern being checked (no bar: it's waiting, not filling).
    let fraction: Double?
    let actionTitle: String?
    let action: () -> Void

    /// One slim line (redesign 2026-11-28: the page was busy): the question,
    /// how far, a thin bar, and the one thing to do as a text link.
    var body: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            Text(question)
                .font(.body.weight(.medium))
                .foregroundStyle(AppTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
            if let fraction {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(AppTheme.ink.opacity(0.08))
                        Capsule().fill(AuraTone.mind.mark).frame(width: max(4, geo.size.width * min(1, max(0, fraction))))
                    }
                }
                .frame(height: 4)
                .accessibilityHidden(true)
            }
            Text(progress)
                .font(.footnote)
                .foregroundStyle(AppTheme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
            if let actionTitle {
                Button(action: action) {
                    HStack(spacing: Space.xxs) {
                        Text(actionTitle)
                        Image(systemName: "arrow.right").accessibilityHidden(true)
                    }
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(AuraTone.mind.mark)
                    .frame(minHeight: Layout.barButton)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.pressable)
            }
        }
        .padding(.vertical, Space.xs)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// The first week's or last month's letter on top of the page (F119): counts, up to two lines that open how ATHLE knows
/// them ("Not right?" is there), one next thing, Done.
struct TwinLetterCard: View {
    let letter: TwinLetter
    /// Opens "How ATHLE knows this" for a line; nil: the lines are plain text, and nothing points elsewhere (B128).
    var open: ((KnowledgeLine) -> Void)? = nil
    let close: () -> Void

    var body: some View {
        AuraCard(.mind, focus: UnitPoint(x: 0.85, y: 0.15), radius: 200) {
            VStack(alignment: .leading, spacing: Space.s) {
                LetterHead(letter: letter)
                ForEach(letter.learned) { line in
                    if let open {
                        Button { open(line) } label: { sentence(line.text, chevron: true) }
                            .buttonStyle(.pressable)
                            .accessibilityHint(AppLanguage.t(BodyPage.howKnown))
                    } else {
                        sentence(line.text, chevron: false)
                    }
                }
                if let next = letter.next { nextUp(next) }
                Button("Done", action: close)
                    .buttonStyle(.secondaryCompact)
                    .padding(.top, Space.xs)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .onAppear { if letter.month == TwinLetters.firstWeekKey { TwinKnowledgeStore.weekOneSeen() } }
    }

    private func sentence(_ text: String, chevron: Bool) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s) {
            Text(text)
                .font(.body)
                .foregroundStyle(AppTheme.ink)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            if chevron {
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(AppTheme.secondaryText)
                    .accessibilityHidden(true)
            }
        }
        .frame(minHeight: chevron ? Layout.barButton : 0)
        .contentShape(Rectangle())
    }

    @ViewBuilder
    private func nextUp(_ item: LearningItem) -> some View {
        VStack(alignment: .leading, spacing: Space.xxs) {
            if let nearly = item.nearly {
                Text(nearly)
            } else {
                Text(tr("Next: \(item.question)"))
                Text(item.progress)
            }
        }
        .font(.subheadline)
        .foregroundStyle(AppTheme.secondaryText)
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// Title and counts, the same on Home and on the page.
private struct LetterHead: View {
    let letter: TwinLetter

    var body: some View {
        VStack(alignment: .leading, spacing: Space.xxs) {
            Text(letter.title)
                .scaledFont(size: 20, weight: .medium, relativeTo: .title3)
                .foregroundStyle(AppTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            if let counts = letter.counts {
                Text(counts)
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(AppTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

/// "Your first week" on Home, once, on the first visit from day 7 to day 21 (F316, K8): what was done, one true fact, and
/// the way to the rest. `TwinKnowledgeStore.homeWeekOneLetter` says whether there is one; never with a zero.
struct FirstWeekCard: View {
    let letter: TwinLetter
    let seeMore: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            LetterHead(letter: letter)
            if let fact = letter.fact {
                Text(fact)
                    .font(.body)
                    .foregroundStyle(AppTheme.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Button("See more", action: seeMore)
                .buttonStyle(.secondaryCompact)
        }
        .padding(Layout.card)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppTheme.tile, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .onAppear { TwinKnowledgeStore.weekOneSeen() }
        .accessibilityIdentifier("home.firstWeek")
    }
}
