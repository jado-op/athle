import SwiftUI

// The small pieces every page of the redesign shares (#40, canon 3): the one card, the two buttons under it, plain
// rows, the closed "How this works", Detail, a hint line. V9 look: one coloured card a page, everything else quiet.

extension NowCard.Tone {
    var aura: AuraTone {
        switch self {
        case .training: .training
        case .game: .game
        case .body: .body
        case .mind: .mind
        case .calm: .calm
        }
    }
}

/// The one card on Home and Workout. It only draws `NowCard` and hands back the action; the page (or
/// `NowCardActions`) does it.
struct NowCardView: View {
    let card: NowCard
    /// "Mon, Dec 21 · Hi Maya" on Home; nothing on Workout.
    var meta: String? = nil
    let perform: (NowCard.Action) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        AuraCard(card.tone.aura, focus: UnitPoint(x: 0.85, y: 0.15), radius: 200) {
            VStack(alignment: .leading, spacing: Space.s) {
                if let meta {
                    Text(verbatim: meta)
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                VStack(alignment: .leading, spacing: Space.xs) {
                    Text(verbatim: card.title)
                        .scaledFont(size: 32, weight: .regular, relativeTo: .largeTitle)
                        .tracking(-0.6)
                        .foregroundStyle(AppTheme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                    Text(verbatim: card.line)
                        .font(.body)
                        .foregroundStyle(AppTheme.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .id(card.key)
                .transition(.opacity)
                if !card.buttons.isEmpty || card.link != nil {
                    actions.padding(.top, Space.xs)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        // The card fades once when it changes; nothing loops.
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.3), value: card.key)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("now.card")
    }

    private var actions: some View {
        VStack(spacing: Space.xs) {
            if card.buttons.count == 1, let button = card.buttons.first {
                Button { perform(button.action) } label: {
                    Text(verbatim: button.label).frame(maxWidth: .infinity)
                }
                .buttonStyle(.primary)
                .accessibilityIdentifier("now.\(button.action.rawValue)")
            } else {
                // After practice: three answers, equal in weight; below each other when they don't fit.
                FitRow(spacing: Space.xs) {
                    ForEach(card.buttons, id: \.action) { button in
                        Button { perform(button.action) } label: {
                            Text(verbatim: button.label).frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.secondary)
                        .accessibilityIdentifier("now.\(button.action.rawValue)")
                    }
                }
            }
            if let link = card.link { QuietLink(verbatim: link.label) { perform(link.action) } }
        }
    }
}

/// Equal columns when the widest text fits its share on one line, else below each other. Text never shrinks and is
/// never cut.
struct FitRow: SwiftUI.Layout {
    var spacing: CGFloat = Space.s

    private func columns(_ width: CGFloat, _ subviews: Subviews) -> Bool {
        guard subviews.count > 1 else { return false }
        let widest = subviews.map { $0.sizeThatFits(.unspecified).width }.max() ?? 0
        return widest * CGFloat(subviews.count) + spacing * CGFloat(subviews.count - 1) <= width
    }

    private func share(_ width: CGFloat, _ count: Int) -> CGFloat { (width - spacing * CGFloat(count - 1)) / CGFloat(max(count, 1)) }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard !subviews.isEmpty else { return .zero }
        let widest = subviews.map { $0.sizeThatFits(.unspecified).width }.max() ?? 0
        let full = widest * CGFloat(subviews.count) + spacing * CGFloat(subviews.count - 1)
        let offered = proposal.width ?? full
        let width = offered.isFinite ? offered : full
        if columns(width, subviews) {
            let column = share(width, subviews.count)
            let height = subviews.map { $0.sizeThatFits(ProposedViewSize(width: column, height: nil)).height }.max() ?? 0
            return CGSize(width: width, height: height)
        }
        let heights = subviews.map { $0.sizeThatFits(ProposedViewSize(width: width, height: nil)).height }
        return CGSize(width: width, height: heights.reduce(0, +) + spacing * CGFloat(subviews.count - 1))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        if columns(bounds.width, subviews) {
            let column = share(bounds.width, subviews.count)
            for (index, view) in subviews.enumerated() {
                view.place(at: CGPoint(x: bounds.minX + CGFloat(index) * (column + spacing), y: bounds.minY),
                           proposal: ProposedViewSize(width: column, height: bounds.height))
            }
            return
        }
        var y = bounds.minY
        for view in subviews {
            let row = ProposedViewSize(width: bounds.width, height: nil)
            view.place(at: CGPoint(x: bounds.minX, y: y), proposal: row)
            y += view.sizeThatFits(row).height + spacing
        }
    }
}

/// A quiet text button with a full 44 pt target.
struct QuietLink: View {
    private let label: String
    private let action: () -> Void

    /// An English key, looked up in the athlete's language.
    init(_ title: String, action: @escaping () -> Void) {
        label = AppLanguage.t(title)
        self.action = action
    }

    /// Already in the athlete's language (`NowCard`, `tr`).
    init(verbatim: String, action: @escaping () -> Void) {
        label = verbatim
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Text(verbatim: label)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(AppTheme.secondaryText)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.pressable)
    }
}

/// "Something hurts" and "Change today": same words, same place, every day, on Home and Workout. No red: red is only
/// for known pain. While training is paused only the first one stands (B150: nothing here may lift a pause).
struct DayPills: View {
    var paused = false
    let onHurts: () -> Void
    let onChange: () -> Void

    var body: some View {
        FitRow {
            pill("Something hurts", "day.hurts", onHurts)
            if !paused { pill("Change today", "day.change", onChange) }
        }
    }

    private func pill(_ title: String, _ id: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(AppTheme.ink)
                .multilineTextAlignment(.center)
                .padding(.horizontal, Space.m)
                .padding(.vertical, Space.xs)
                .frame(maxWidth: .infinity, minHeight: 44)
                .glassCapsule()
                .contentShape(Capsule())
        }
        .buttonStyle(.pressable)
        .accessibilityIdentifier(id)
    }
}

/// Known pain above the card: "Still hurts: Knee · Update". The only red on the page. The head has its own line and
/// page.
struct PainLine: View {
    let facts: DayFacts
    let onUpdate: () -> Void
    let onHead: () -> Void

    var body: some View {
        if facts.pain.head {
            row(AppLanguage.t("Hit your head? Stop training and tell an adult."), action: AppLanguage.t("What to do now"), onHead)
        } else if let line = facts.painLine {
            row(line, action: AppLanguage.t("Update"), onUpdate)
        }
    }

    private func row(_ text: String, action: String, _ tap: @escaping () -> Void) -> some View {
        Button(action: tap) {
            HStack(alignment: .firstTextBaseline, spacing: Space.s) {
                Image(systemName: "bandage.fill").foregroundStyle(AppTheme.danger).accessibilityHidden(true)
                Text(verbatim: text)
                    .foregroundStyle(AppTheme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(verbatim: action).foregroundStyle(AppTheme.secondaryText)
            }
            .font(.subheadline.weight(.medium))
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.pressable)
        .accessibilityIdentifier("pain.line")
    }
}

/// A plain row: a name on the left, its value on the right, an arrow when it opens something. At the accessibility text
/// sizes the value stands under its name. Put several in one `RowGroup`.
struct PlainRow: View {
    /// `blank` keeps the column free, so the title lines up with the rows that have a mark.
    enum Mark { case none, blank, open, done, rest }
    let title: String
    var value: String? = nil
    var mark: Mark = .none
    var opens = true
    let action: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Button(action: action) {
            HStack(spacing: Space.s) {
                if mark != .none {
                    Image(systemName: mark == .done ? "checkmark.circle" : mark == .rest ? "leaf" : "circle")
                        .foregroundStyle(AppTheme.secondaryText)
                        .opacity(mark == .blank ? 0 : 1)
                        .frame(width: 24)
                        .accessibilityHidden(true)
                }
                let stack = typeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.xxs))
                    : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: Space.s))
                stack {
                    Text(title)
                        .foregroundStyle(AppTheme.ink)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    if let value {
                        Text(value)
                            .foregroundStyle(AppTheme.secondaryText)
                            .multilineTextAlignment(typeSize.isAccessibilitySize ? .leading : .trailing)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .font(.body)
                if opens {
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(AppTheme.mutedText)
                        .accessibilityHidden(true)
                }
            }
            .padding(.vertical, Space.xs)
            .frame(minHeight: 48)
            .contentShape(Rectangle())
        }
        .buttonStyle(.pressable)
        .accessibilityElement(children: .combine)
        .accessibilityValue(mark == .done ? AppLanguage.t("Done") : "")
    }
}

/// Rows on one quiet surface, a hairline between them.
struct RowGroup<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(spacing: 0) { content() }
            .padding(.horizontal, Layout.tile)
            .padding(.vertical, Space.xxs)
            .background(AppTheme.tile, in: RoundedRectangle(cornerRadius: Radius.tile, style: .continuous))
    }
}

/// "How this works": closed in Short, open in Full. A tap counts for this visit only; the setting stays what it is.
struct HowRow<Content: View>: View {
    var title = "How this works"
    @ViewBuilder let content: () -> Content
    @AppStorage(DetailLevel.key) private var detail = DetailLevel.short.rawValue
    @State private var tapped: Bool?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var isOpen: Bool { tapped ?? (detail == DetailLevel.full.rawValue) }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Button { withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) { tapped = !isOpen } } label: {
                HStack(spacing: Space.s) {
                    Text(title)
                        .font(.body)
                        .foregroundStyle(AppTheme.ink)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: "chevron.down")
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(AppTheme.mutedText)
                        .rotationEffect(.degrees(isOpen ? 180 : 0))
                        .accessibilityHidden(true)
                }
                .frame(minHeight: 48)
                .contentShape(Rectangle())
            }
            .buttonStyle(.pressable)
            .accessibilityValue(AppLanguage.t(isOpen ? "Open" : "Closed"))
            if isOpen { content().transition(.opacity) }
        }
    }
}

/// Detail · Short | Full, with its one line. Last row of the body page and in Settings; not before the first real
/// reading, because there would be nothing to show.
struct DetailControl: View {
    /// In Settings the line under it also says that training doesn't change.
    var inSettings = false
    @AppStorage(DetailLevel.key) private var detail = DetailLevel.short.rawValue
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            let layout = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.xs)) : AnyLayout(HStackLayout(spacing: Space.s))
            layout {
                Text("Detail")
                    .font(.body)
                    .foregroundStyle(AppTheme.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
                ForEach(DetailLevel.allCases, id: \.self) { half($0) }
            }
            .frame(minHeight: 52)
            Text(DetailLevel.explanation)
                .font(.footnote)
                .foregroundStyle(AppTheme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
            if inSettings {
                Text("Your training stays the same.")
                    .font(.footnote)
                    .foregroundStyle(AppTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Detail")
    }

    private func half(_ level: DetailLevel) -> some View {
        let selected = (DetailLevel(rawValue: detail) ?? .short) == level
        return Button { withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) { detail = level.rawValue } } label: {
            HStack(spacing: Space.xs) {
                Text(level.title)
                if selected, typeSize.isAccessibilitySize { Image(systemName: "checkmark").accessibilityHidden(true) }
            }
            .font(.subheadline.weight(.medium))
            .foregroundStyle(AppTheme.ink)
            .padding(.horizontal, Space.m)
            .frame(maxWidth: typeSize.isAccessibilitySize ? .infinity : nil, minHeight: 44)
            .selectableSurface(selected, shape: Capsule())
        }
        .buttonStyle(.pressable)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// One hint inside the thing it explains: a small lemon dot, the line, an x. The page decides which one with
/// `Hints.mayShow` and calls `Hints.done` when the athlete did it.
struct HintLine: View {
    let hint: Hint
    /// The page's own words when they hold a number ("Do it 8 times, then tap Done."), already in the athlete's language.
    var text: String? = nil
    /// Leads to what it talks about (the swap list, Tell ATHLE).
    var action: (() -> Void)? = nil
    let onClose: () -> Void

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.xs) {
            Circle().fill(AppTheme.spark).frame(width: 7, height: 7).accessibilityHidden(true)
            if let action {
                Button { Hints.done(hint); action() } label: { line }.buttonStyle(.pressable)
            } else {
                line
            }
            Button { Hints.done(hint); onClose() } label: {
                Image(systemName: "xmark")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(AppTheme.mutedText)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.pressable)
            .accessibilityLabel("Close hint")
        }
        .onAppear { Hints.shown(hint) }
    }

    private var line: some View {
        Text(verbatim: text ?? AppLanguage.t(hint.text))
            .font(.footnote)
            .foregroundStyle(AppTheme.secondaryText)
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// The emergency number of the phone's region as a button, else the plain line (F249).
struct EmergencyCallButton: View {
    @Environment(\.openURL) private var openURL
    private let region = Locale.current.region?.identifier
    private var number: String { SupportResources.resource(region: region).emergency }
    /// The phone's region setting, not where the athlete is: the country is named with it.
    private var country: String? { region.flatMap { AppLanguage.locale.localizedString(forRegionCode: $0) } }

    private var url: URL? {
        !number.isEmpty && number.allSatisfy(\.isNumber) ? URL(string: "tel:\(number)") : nil
    }

    var body: some View {
        if let url {
            VStack(alignment: .leading, spacing: Space.xs) {
                Button { openURL(url) } label: {
                    Label(tr("Call \(number)"), systemImage: "phone.fill").frame(maxWidth: .infinity)
                }
                .buttonStyle(.primary)
                Text(verbatim: NowCard.joined(country.map { tr("Emergency number in \($0).") } ?? "", tr("In another country? Use the number there.")).trimmingCharacters(in: .whitespaces))
                    .font(.footnote)
                    .foregroundStyle(AppTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        } else {
            Text("Call your local emergency number.")
                .font(.body.weight(.medium))
                .foregroundStyle(AppTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
