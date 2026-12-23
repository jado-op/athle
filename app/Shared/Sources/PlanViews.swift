import SwiftUI

// "See exercises" and "Why this one?" (#40, canon 3.2): the exercises first, the reasons one tap away. The engine decides;
// these pages only show it.

/// The workout's parts: warm-up and cool-down closed to one line each, the middle part open.
struct WorkoutPartsList: View {
    let session: GeneratedSession
    let catalogue: Catalogue
    /// Slug → "7.5 kg × 8", from the last workout with it.
    var lastTime: [String: String] = [:]
    /// Position in the workout → "Left out: …", for what won't be done today.
    var leftOut: [Int: String] = [:]
    let onOpen: (CatalogueItem) -> Void
    @State private var opened: Set<SessionPart> = []
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private struct Entry: Identifiable {
        /// Its position in the whole workout.
        let id: Int
        let item: GeneratedPlannedItem
    }

    private func items(_ part: SessionPart) -> [Entry] {
        session.items.enumerated().map { Entry(id: $0.offset, item: $0.element) }
            .filter { ($0.item.block ?? .primaryStrength).part == part }
    }

    /// A stretching session has no middle part of its own: nothing is folded away then.
    private var onlyEnds: Bool { items(.workout).isEmpty }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.l) {
            ForEach(SessionPart.allCases, id: \.self) { part in
                let own = items(part)
                if !own.isEmpty {
                    VStack(alignment: .leading, spacing: Space.xs) {
                        if part == .workout || onlyEnds {
                            Text(part.title)
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(AppTheme.secondaryText)
                                .accessibilityAddTraits(.isHeader)
                            rows(own)
                        } else {
                            folded(part, own)
                        }
                    }
                }
            }
        }
    }

    private func folded(_ part: SessionPart, _ own: [Entry]) -> some View {
        let open = opened.contains(part)
        return VStack(alignment: .leading, spacing: Space.xs) {
            Button {
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) {
                    if open { opened.remove(part) } else { opened.insert(part) }
                }
            } label: {
                HStack(spacing: Space.s) {
                    Text(part.title).foregroundStyle(AppTheme.ink)
                    Spacer(minLength: Space.xs)
                    Text(verbatim: PreviewWords.count(own.count)).foregroundStyle(AppTheme.secondaryText)
                    Image(systemName: "chevron.down")
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(AppTheme.mutedText)
                        .rotationEffect(.degrees(open ? 180 : 0))
                        .accessibilityHidden(true)
                }
                .font(.body)
                .frame(minHeight: 48)
                .contentShape(Rectangle())
            }
            .buttonStyle(.pressable)
            .accessibilityValue(AppLanguage.t(open ? "Open" : "Closed"))
            if open { rows(own).transition(.opacity) }
        }
    }

    private func rows(_ own: [Entry]) -> some View {
        ForEach(own) { entry in row(entry.item, out: leftOut[entry.id]) }
    }

    private func row(_ item: GeneratedPlannedItem, out: String?) -> some View {
        let known = catalogue.item(item.itemSlug)
        return Button { if let known { onOpen(known) } } label: {
            HStack(spacing: Space.s) {
                ItemThumbnail(item: known)
                VStack(alignment: .leading, spacing: Space.xxs) {
                    Text(known?.name ?? displayName(forSlug: item.itemSlug))
                        .font(.headline)
                        .foregroundStyle(AppTheme.ink)
                    Text(verbatim: out ?? line(item))
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.secondaryText)
                }
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                if known != nil {
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(AppTheme.mutedText)
                        .accessibilityHidden(true)
                }
            }
            .padding(.vertical, Space.xs)
            .contentShape(Rectangle())
        }
        .buttonStyle(.pressable)
        .disabled(known == nil)
        .accessibilityElement(children: .combine)
        .accessibilityHint(known == nil ? "" : AppLanguage.t("Shows how it's done"))
    }

    private func line(_ item: GeneratedPlannedItem) -> String {
        if item.block == .conditioning { return conditioning(item) }
        let dose = PreviewWords.dose(item.dose) ?? DoseFormatter.text(item.dose)
        return lastTime[item.itemSlug].map { tr("\(dose) · last time \($0)") } ?? dose
    }

    /// Endurance reads as its plan ("12 × 30 s, 15 s easy between").
    private func conditioning(_ item: GeneratedPlannedItem) -> String {
        let work = item.dose.seconds ?? 30
        if item.dose.sets <= 1 { return tr("\(work / 60) min, easy and steady") }
        let w = work >= 60 ? tr("\(work / 60) min") : tr("\(work) s")
        let r = item.restSec >= 60 ? tr("\(item.restSec / 60) min") : tr("\(item.restSec) s")
        return tr("\(item.dose.sets) × \(w), \(r) easy between")
    }
}

/// "Why this one?": pain first and whole, then why today, what it trains, the goal, how hard; everything else stands under
/// "How this works" (F089). Reasons from the body are never folded away.
struct WhyThisOnePage: View {
    let explanation: PlanExplanation
    /// Drawable muscle → 0…1, for the figure.
    var muscles: [String: Double] = [:]
    /// What the full version changes; nil: there is nothing to switch.
    var full: FullVersion? = nil
    /// The full version is on already: the way back.
    var isFull = false
    var onSwitch: (() -> Void)? = nil
    /// A reason read from the athlete's own data opens the page it comes from.
    var openBody: (() -> Void)? = nil
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            SheetTopBar(onLeading: { dismiss() }) { EmptyView() }
            PageWithButton(button: "OK", underBar: true, action: { dismiss() }) {
                ScreenTitle("Why this one?")
                if let pain = explanation.pain, !pain.isEmpty {
                    VStack(alignment: .leading, spacing: Space.s) {
                        ForEach(pain, id: \.self) { sentence($0) }
                    }
                    .padding(Layout.card)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(AppTheme.tile, in: RoundedRectangle(cornerRadius: Radius.tile, style: .continuous))
                    .overlay(alignment: .topTrailing) {
                        Image(systemName: "bandage.fill").foregroundStyle(AppTheme.danger).padding(Space.s).accessibilityHidden(true)
                    }
                }
                if let today = explanation.today {
                    block("Why today") {
                        // A day on which nothing special happened has its own short sentence.
                        if today.isEmpty { sentence(quiet) } else { ForEach(today) { reason($0) } }
                    }
                    if let trains = explanation.trains {
                        block("What it trains") {
                            if !muscles.isEmpty {
                                TrainingBodyView(brightness: muscles, showsLabels: false)
                                    .frame(height: 190)
                                    .frame(maxWidth: .infinity)
                                    .accessibilityHidden(true)
                            }
                            sentence(trains)
                        }
                    }
                    if let goal = explanation.goal { block("Your goal") { sentence(goal) } }
                    if let hard = explanation.howHard { block("How hard") { sentence(hard) } }
                    if let how = explanation.how, !how.isEmpty { HowRow { parts(how) } }
                } else {
                    // Kept by an older version: the same answers, the first three open.
                    parts(Array(explanation.parts.prefix(3)))
                    if explanation.parts.count > 3 { HowRow { parts(Array(explanation.parts.dropFirst(3))) } }
                }
                if let onSwitch, isFull || full != nil {
                    VStack(alignment: .leading, spacing: Space.xs) {
                        RowGroup {
                            PlainRow(title: isFull ? "Use the easier version" : "Do the full version", opens: false) {
                                onSwitch()
                                dismiss()
                            }
                        }
                        // What changes stands beside the switch (N076).
                        if !isFull, let full {
                            ForEach(full.lines, id: \.self) { line in
                                Text(verbatim: line)
                                    .font(.footnote)
                                    .foregroundStyle(AppTheme.secondaryText)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                }
            } link: { EmptyView() }
        }
        .appScreen()
    }

    private var quiet: String {
        explanation.parts.first { $0.question == "Why today?" }?.answer ?? explanation.summary
    }

    @ViewBuilder
    private func reason(_ line: PlanExplanation.ReasonLine) -> some View {
        if line.page != nil, line.page != .checkIn, let openBody {
            Button { dismiss(); openBody() } label: {
                HStack(alignment: .firstTextBaseline, spacing: Space.s) {
                    sentence(line.line)
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(AppTheme.mutedText)
                        .accessibilityHidden(true)
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.pressable)
            .accessibilityHint(AppLanguage.t("Shows what it was read from"))
        } else {
            sentence(line.line)
        }
    }

    private func block<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            Text(title)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(AppTheme.secondaryText)
                .accessibilityAddTraits(.isHeader)
            content()
        }
    }

    private func parts(_ parts: [PlanExplanation.Part]) -> some View {
        VStack(alignment: .leading, spacing: Space.m) {
            ForEach(Array(parts.enumerated()), id: \.offset) { _, part in
                block(part.question) { sentence(part.answer) }
            }
        }
    }

    private func sentence(_ text: String) -> some View {
        Text(text)
            .font(.body)
            .foregroundStyle(AppTheme.ink)
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// "First time in a gym?": one page, offered, never pushed. Also for Help and search.
struct FirstGymVisitPage: View {
    static let readKey = "ui.firstGymRead"
    @Environment(\.dismiss) private var dismiss

    private let lines: [(title: String, text: String)] = [
        ("Bring", "Clean shoes, water, a towel."),
        ("At the desk", "Ask if you may train alone, and what you may use."),
        ("A machine", "Not sure how it works? Ask the staff."),
        ("It's taken", "Ask: “How many sets do you have left?” Or tap Swap or skip."),
        ("Weights", "Start with the lightest. Put them back."),
        ("Pain", "Stop and tap “Something hurts?”."),
    ]

    var body: some View {
        VStack(spacing: 0) {
            SheetTopBar(onLeading: { dismiss() }) { EmptyView() }
            PageWithButton(button: "Got it", underBar: true, action: {
                UserDefaults.standard.set(true, forKey: Self.readKey)
                dismiss()
            }) {
                ScreenTitle("First time in a gym?")
                VStack(alignment: .leading, spacing: Space.l) {
                    ForEach(lines, id: \.title) { line in
                        VStack(alignment: .leading, spacing: Space.xxs) {
                            Text(line.title).font(.headline).foregroundStyle(AppTheme.ink)
                            Text(line.text).font(.body).foregroundStyle(AppTheme.secondaryText)
                        }
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityElement(children: .combine)
                    }
                }
            } link: { EmptyView() }
        }
        .appScreen()
    }
}
