#if os(iOS)
import SwiftUI

/// The athlete's next seven days, one column a day. The same week from the first page of the setup to Home: it is drawn on,
/// it fills, and it stays.
///
/// Two hands are kept apart. What the athlete said is solid, in the colour of its kind. What ATHLE suggests has a dashed edge.
/// A hollow mark with "?" is a question nobody has answered yet.
struct LivingWeekView: View {
    /// What a finger does on its way over the days, by column.
    enum Draw: Equatable { case began(Int), moved(Int), ended }

    let days: [LivingDay]
    let language: SportLanguage
    /// For the mark of a practice; nil: not picked yet.
    let sport: String?
    /// Under a heading on Home and above the later questions: the same week, less tall.
    var small = false
    /// The plan is in it: a day with nothing is a rest day, not a day nobody has filled in yet.
    var isPlanned = false
    var selected: Date? = nil
    /// While the week is drawn on: what a tap puts in, so VoiceOver can say it.
    var brush: LivingWeek.Brush? = nil
    /// The quiet dot of a day with nothing in it; the opening lets them arrive.
    var emptyDots = 1.0
    var onTap: ((Date) -> Void)? = nil
    var onDraw: ((Draw) -> Void)? = nil

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var width: CGFloat = 0
    /// The column under the finger; nil: nothing is being drawn.
    @State private var column: Int?
    /// False again when the system takes the finger away (a call, the notification center), which never "ends" the gesture.
    @GestureState private var isDrawing = false
    /// A stroke that ends where it began must not count as a tap as well.
    @State private var lastStroke = Date.distantPast

    var body: some View {
        if typeSize.isAccessibilitySize { list } else { columns }
    }

    // MARK: Seven columns

    private var columns: some View {
        HStack(alignment: .top, spacing: 0) {
            ForEach(Array(days.enumerated()), id: \.element.id) { index, day in
                cell(day, index)
                    .frame(maxWidth: .infinity)
            }
        }
        .contentShape(Rectangle())
        .background { GeometryReader { box in Color.clear.onAppear { width = box.size.width }.onChange(of: box.size.width) { _, new in width = new } } }
        .simultaneousGesture(stroke, including: onDraw == nil ? .subviews : .all)
        .onChange(of: isDrawing) { _, now in if !now { finish() } }
        .animation(reduceMotion ? nil : .snappy(duration: 0.2), value: days)
    }

    @ViewBuilder
    private func cell(_ day: LivingDay, _ index: Int) -> some View {
        let face = VStack(spacing: Space.xs) {
            head(day)
            well(day, index)
        }
        .padding(.horizontal, 2)
        .contentShape(Rectangle())
        if let onTap {
            Button {
                guard column == nil, Date.now.timeIntervalSince(lastStroke) > 0.3 else { return }
                onTap(day.date)
            } label: { face }
                .buttonStyle(.pressable)
                .modifier(DayWords(day: day, language: language, isPlanned: isPlanned, brush: brush, selected: selected == day.date))
        } else {
            face.accessibilityElement(children: .ignore).modifier(DayWords(day: day, language: language, isPlanned: isPlanned, brush: nil, selected: false))
        }
    }

    private func head(_ day: LivingDay) -> some View {
        let today = Calendar.current.isDateInToday(day.date)
        return VStack(spacing: 0) {
            // Never looked up as words: "Do" is Thursday in German (DE01).
            Text(verbatim: TimeText.weekdayShort(day.date))
                .font(.caption)
                .foregroundStyle(today ? AppTheme.ink : AppTheme.secondaryText)
            Text(verbatim: day.date.formatted(Date.FormatStyle(locale: AppLanguage.locale).day()))
                .font(.subheadline.weight(today ? .semibold : .regular).monospacedDigit())
                .foregroundStyle(AppTheme.ink)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
    }

    private func well(_ day: LivingDay, _ index: Int) -> some View {
        let today = Calendar.current.isDateInToday(day.date)
        let shape = RoundedRectangle(cornerRadius: Radius.control, style: .continuous)
        let edge = selected == day.date ? AppTheme.ink : today ? AppTheme.ink.opacity(0.45) : AppTheme.hairline
        return VStack(spacing: Space.xxs) {
            ForEach(LivingMark.all(day)) { mark in
                LivingMarkView(mark: mark, sport: sport, small: small)
                    .transition(reduceMotion ? .opacity : .scale(scale: 0.6).combined(with: .opacity))
            }
        }
        .padding(Space.xxs)
        .frame(maxWidth: .infinity)
        .frame(height: small ? 68 : 112, alignment: .top)
        .background { if day.isEmpty { Circle().fill(AppTheme.mutedText).frame(width: 4, height: 4).opacity(emptyDots) } }
        .background(AppTheme.tile, in: shape)
        .overlay { shape.strokeBorder(edge, lineWidth: selected == day.date ? 1.5 : 1) }
        .anchorPreference(key: LivingAnchors.self, value: .bounds) { [index: $0] }
    }

    // MARK: Drawing

    /// Sideways only: a finger going up or down scrolls the page, as everywhere else.
    private var stroke: some Gesture {
        DragGesture(minimumDistance: 8)
            .updating($isDrawing) { _, state, _ in state = true }
            .onChanged { value in
                guard let onDraw, let now = index(at: value.location.x) else { return }
                if let column {
                    guard now != column else { return }
                    self.column = now
                    onDraw(.moved(now))
                } else {
                    guard abs(value.translation.width) > abs(value.translation.height), let first = index(at: value.startLocation.x) else { return }
                    column = now
                    onDraw(.began(first))
                    if now != first { onDraw(.moved(now)) }
                }
            }
            .onEnded { _ in finish() }
    }

    private func index(at x: CGFloat) -> Int? {
        guard width > 0, !days.isEmpty else { return nil }
        return min(max(Int(x / (width / CGFloat(days.count))), 0), days.count - 1)
    }

    private func finish() {
        guard column != nil else { return }
        column = nil
        lastStroke = .now
        onDraw?(.ended)
    }

    // MARK: Large text: the same days below each other, in words

    private var list: some View {
        RowGroup {
            ForEach(days) { day in
                let marks = LivingMark.all(day)
                PlainRow(title: LivingWords.day(day.date), value: marks.isEmpty ? (isPlanned ? AppLanguage.t("Rest day") : "–") : LivingWords.list(marks.map { LivingWords.name($0, language) }),
                         opens: false) { onTap?(day.date) }
                    .disabled(onTap == nil)
                    .modifier(DayWords(day: day, language: language, isPlanned: isPlanned, brush: brush, selected: selected == day.date))
            }
        }
    }
}

/// Where the days are on the page, so the opening's dots know where to go. −1 is the logo.
struct LivingAnchors: PreferenceKey {
    static let defaultValue: [Int: Anchor<CGRect>] = [:]
    static func reduce(value: inout [Int: Anchor<CGRect>], nextValue: () -> [Int: Anchor<CGRect>]) {
        value.merge(nextValue()) { _, new in new }
    }
}

// MARK: - One mark

struct LivingMark: Identifiable, Equatable {
    enum Kind: String { case practice, game, workout, off }
    enum Hand: Equatable {
        /// The athlete said it.
        case said
        /// Not answered or not confirmed.
        case asked
        /// ATHLE suggests it. `open`: it may still change.
        case suggested(open: Bool)
        case done
    }

    let kind: Kind
    let hand: Hand
    var title: String? = nil
    var minutes: Int? = nil
    var isEasy = false

    var id: String { kind.rawValue }

    static func all(_ day: LivingDay) -> [LivingMark] {
        var out: [LivingMark] = []
        if day.game { out.append(.init(kind: .game, hand: .said)) } else if day.readsGame { out.append(.init(kind: .game, hand: .asked)) }
        if day.practice == .yes { out.append(.init(kind: .practice, hand: .said)) }
        else if day.practice == .maybe || day.readsPractice { out.append(.init(kind: .practice, hand: .asked)) }
        if let off = day.off { out.append(.init(kind: .off, hand: .said, title: off)) }
        if let workout = day.workout {
            out.append(.init(kind: .workout, hand: workout.done ? .done : .suggested(open: day.open != nil), title: workout.title, minutes: workout.minutes, isEasy: workout.isEasy))
        }
        return out
    }

    var colour: Color {
        switch kind {
        case .practice: AppTheme.orange
        case .game: AppTheme.green
        case .workout: AppTheme.brand
        case .off: AppTheme.secondaryText
        }
    }

    /// A practice wears its sport, so the kinds are told apart without their colours.
    func symbol(_ sport: String?) -> String {
        switch kind {
        case .practice: SportIcon.name(for: sport ?? "")
        case .game: "trophy"
        case .workout: hand == .done ? "checkmark" : isEasy ? "figure.flexibility" : "dumbbell"
        case .off: "minus"
        }
    }
}

struct LivingMarkView: View {
    let mark: LivingMark
    let sport: String?
    var small = false

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: small ? 6 : 10, style: .continuous)
        Group {
            switch mark.hand {
            case .said, .done:
                icon(mark.symbol(sport)).foregroundStyle(mark.kind == .off ? AppTheme.secondaryText : AppTheme.onAccent)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(mark.kind == .off ? AppTheme.fill : mark.colour, in: shape)
            case .asked:
                icon("questionmark").foregroundStyle(mark.colour)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .overlay { shape.strokeBorder(mark.colour, lineWidth: 1.5) }
            case .suggested(let open):
                icon(open ? "questionmark" : mark.symbol(sport)).foregroundStyle(mark.colour)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .overlay { shape.strokeBorder(mark.colour, style: StrokeStyle(lineWidth: 1.5, dash: [4, 3])) }
            }
        }
        .frame(height: small ? 18 : 32)
        .accessibilityHidden(true)
    }

    private func icon(_ name: String) -> some View { Image(systemName: name).font(.system(size: small ? 10 : 14, weight: .medium)) }
}

/// What the edges mean, only as long as both kinds are on the page.
struct LivingLegend: View {
    var open = false
    /// Days a calendar answered are the athlete's week too, but they didn't say them here.
    var fromCalendar = false

    var body: some View {
        WrapLayout(spacing: Space.m) {
            entry(fromCalendar ? "Your week" : "You said it") { RoundedRectangle(cornerRadius: 4).fill(AppTheme.ink.opacity(0.75)) }
            entry("ATHLE suggests it") { RoundedRectangle(cornerRadius: 4).strokeBorder(AppTheme.brand, style: StrokeStyle(lineWidth: 1.5, dash: [3, 2])) }
            if open { entry("Can still change") { Image(systemName: "questionmark").font(.system(size: 11, weight: .medium)).foregroundStyle(AppTheme.brand) } }
        }
        .accessibilityHidden(true)
    }

    private func entry(_ text: String, @ViewBuilder swatch: () -> some View) -> some View {
        HStack(spacing: Space.xs) {
            swatch().frame(width: 18, height: 12)
            Text(text).font(.footnote).foregroundStyle(AppTheme.secondaryText)
        }
    }
}

// MARK: - The same in words

@MainActor
enum LivingWords {
    static func day(_ date: Date) -> String {
        Calendar.current.isDateInToday(date) ? AppLanguage.t("Today") : TimeText.weekday(date)
    }

    /// "Mon, Tue, Thu".
    static func list(_ names: [String]) -> String {
        names.formatted(.list(type: .and, width: .narrow).locale(AppLanguage.locale))
    }

    static func name(_ mark: LivingMark, _ language: SportLanguage) -> String {
        switch (mark.kind, mark.hand) {
        case (.practice, .asked): return tr("Maybe: \(AppLanguage.t(language.Practice))")
        case (.practice, _): return AppLanguage.t(language.Practice)
        case (.game, .asked): return tr("Maybe: \(AppLanguage.t(language.Event))")
        case (.game, _): return AppLanguage.t(language.Event)
        case (.off, _): return AppLanguage.t(mark.title ?? "Rest day")
        case (.workout, .done): return tr("Done: \(AppLanguage.t(mark.title ?? "Workout"))")
        case (.workout, let hand):
            let title = AppLanguage.t(mark.title ?? "Workout")
            let whole = mark.minutes.map { tr("\(title), \($0) min") } ?? title
            return hand == .suggested(open: true) ? tr("\(whole), can still change") : whole
        }
    }

    static func spoken(_ day: LivingDay, _ language: SportLanguage, isPlanned: Bool = false) -> String {
        let marks = LivingMark.all(day)
        return marks.isEmpty ? AppLanguage.t(isPlanned ? "Rest day" : "Nothing yet") : list(marks.map { name($0, language) })
    }
}

/// VoiceOver: the day, what is on it, and what a double tap does.
private struct DayWords: ViewModifier {
    let day: LivingDay
    let language: SportLanguage
    let isPlanned: Bool
    let brush: LivingWeek.Brush?
    let selected: Bool

    func body(content: Content) -> some View {
        content
            .accessibilityLabel(WeekBendView.title(day.date))
            .accessibilityValue(LivingWords.spoken(day, language, isPlanned: isPlanned))
            .accessibilityHint(hint)
            .accessibilityAddTraits(selected ? .isSelected : [])
            .accessibilityIdentifier("living.\(DayKey.of(day.date))")
    }

    private var hint: String {
        switch brush {
        case .practice?: day.practice == .yes ? tr("Takes out: \(AppLanguage.t(language.Practice))") : tr("Adds: \(AppLanguage.t(language.Practice))")
        case .game?: day.game ? tr("Takes out: \(AppLanguage.t(language.Event))") : tr("Adds: \(AppLanguage.t(language.Event))")
        case nil: ""
        }
    }
}
#endif
