import SwiftUI

/// Equal columns, as many as the widest answer allows on one line (four in a row, else two by two, else below each other).
/// Text never shrinks and is never cut.
struct FitGrid: SwiftUI.Layout {
    var spacing: CGFloat = Space.xs

    private func columns(_ width: CGFloat, _ subviews: Subviews) -> Int {
        let count = subviews.count
        guard count > 1 else { return 1 }
        let widest = subviews.map { $0.sizeThatFits(.unspecified).width }.max() ?? 0
        for columns in [count, 3, 2] where columns <= count && (columns == count || count % columns == 0 || count > 4) {
            if widest * CGFloat(columns) + spacing * CGFloat(columns - 1) <= width { return columns }
        }
        return 1
    }

    private func column(_ width: CGFloat, _ columns: Int) -> CGFloat { (width - spacing * CGFloat(columns - 1)) / CGFloat(columns) }

    /// The height of each row.
    private func rows(_ width: CGFloat, _ columns: Int, _ subviews: Subviews) -> [CGFloat] {
        let proposal = ProposedViewSize(width: column(width, columns), height: nil)
        let heights = subviews.map { $0.sizeThatFits(proposal).height }
        return stride(from: 0, to: heights.count, by: columns).map { start in
            heights[start..<min(start + columns, heights.count)].max() ?? 0
        }
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard !subviews.isEmpty else { return .zero }
        let widest = subviews.map { $0.sizeThatFits(.unspecified).width }.max() ?? 0
        let full = widest * CGFloat(subviews.count) + spacing * CGFloat(subviews.count - 1)
        let offered = proposal.width ?? full
        let width = offered.isFinite ? offered : full
        let heights = rows(width, columns(width, subviews), subviews)
        return CGSize(width: width, height: heights.reduce(0, +) + spacing * CGFloat(max(0, heights.count - 1)))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard !subviews.isEmpty else { return }
        let count = columns(bounds.width, subviews), width = column(bounds.width, count)
        let heights = rows(bounds.width, count, subviews)
        var y = bounds.minY
        for (row, height) in heights.enumerated() {
            for place in 0..<count {
                let index = row * count + place
                guard index < subviews.count else { break }
                subviews[index].place(at: CGPoint(x: bounds.minX + CGFloat(place) * (width + spacing), y: y),
                                      proposal: ProposedViewSize(width: width, height: height))
            }
            y += height + spacing
        }
    }
}

/// One question of several on a page (#40, F055): its name, then the answers in a row of words. Nothing is lit until it is
/// tapped; the athlete's usual is a small note, never a chosen answer. At the accessibility text sizes the row becomes the
/// one-column list.
struct WordRow: View {
    let title: String
    var detail: String? = nil
    let options: [CheckInOption]
    @Binding var selected: CheckInOption?
    var usual: CheckInOption? = nil
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            QuestionLabel(title, detail: detail)
            if typeSize.isAccessibilitySize {
                ScaleList(options: options, selected: selected, usual: usual) { selected = $0 }
            } else {
                FitGrid {
                    ForEach(options, id: \.self) { option in
                        WordPill(title: option.title, note: option == usual ? "your usual" : nil, isSelected: option == selected) { selected = option }
                    }
                }
            }
        }
        .sensoryFeedback(Haptics.pick, trigger: selected)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(AppLanguage.t(title))
    }
}

/// One answer in a row of words.
struct WordPill: View {
    let title: String
    var note: String? = nil
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 0) {
                Text(title).font(.body.weight(.medium)).foregroundStyle(AppTheme.ink)
                if let note { Text(note).font(.caption).foregroundStyle(AppTheme.secondaryText) }
            }
            .multilineTextAlignment(.center)
            .padding(.horizontal, Space.s)
            .padding(.vertical, Space.xs)
            .frame(maxWidth: .infinity, minHeight: 52, maxHeight: .infinity)
            .selectableSurface(isSelected, shape: RoundedRectangle(cornerRadius: Radius.control, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.pressable)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// Pain told from inside a question flow (`PainPage`), and the way back from a wrong tap in the same visit: the day's
/// report becomes what it was. Never for the head or the chest, never when something else was added since, and it isn't
/// "Gone": nothing counts as pain that went away.
struct PainVisit {
    private var before: PainReport?
    private var mine: PainReport?

    /// Call when the pain page opens.
    mutating func opens() { if mine == nil { before = PainStore.report() } }
    /// Call from its `onSaved`.
    mutating func saved() { mine = PainStore.report() }

    var canTakeBack: Bool {
        guard let mine, mine == PainStore.report() else { return false }
        return mine != before && !mine.areas.contains(.head) && !mine.areas.contains(.chest)
    }

    @MainActor mutating func takeBack() {
        guard canTakeBack else { return }
        PainStore.set(before)
        if let before { HealthShare.send(kind: "pain", areas: before.areas, level: before.level) } else { HealthShare.send(kind: "painGone") }
        mine = nil
        PainIntake.changed()
    }
}
