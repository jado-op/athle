import Charts
import SwiftUI

// The body with its readings, the chart every page shares, and how ATHLE knows a line (#40, canon 3.4; before: the twin
// rework of 2026-12-02 and the owner's notebook of 2026-12-08). Words first: hours for sleep, one word for recovery and
// for what was trained today, whole sentences for muscles; the numbers stand beside them in Detail: Full and always on
// the reading's own page. Colour lights only past the engine's own line. Nothing loops.

// MARK: - Formatting

enum TwinFormat {
    /// The yes/no factors of the games lines ("a hard leg session before"): their own unit, so a performance added
    /// without a unit is its number and never "yes" (B114).
    static let yesNo = "yesno"

    /// A value in its unit: "7 h 40 min", "22:40", "52 bpm", "6.0 of 10".
    static func value(_ v: Double, _ unit: String) -> String {
        unit == yesNo ? (v >= 0.5 ? "yes" : "no") : TwinChanges.value(v, unit)
    }

    /// The unit of a line's evidence: a games comparison stored without a unit is a yes/no factor.
    static func unit(of evidence: TwinEvidence, area: KnowledgeLine.Area) -> String {
        evidence.unit.isEmpty && area == .games && evidence.groups != nil ? yesNo : evidence.unit
    }

    static func day(_ date: Date) -> String {
        date.formatted(Date.FormatStyle(locale: AppLanguage.locale).weekday(.abbreviated).day().month(.abbreviated))
    }

    /// A chart's scale label, short: "8 h", "48", "5 h" (minutes), "3 d".
    static func short(_ v: Double, _ unit: String) -> String {
        switch unit {
        case "h": "\(Int(v.rounded())) h"
        case "min": v >= 60 ? "\(Int((v / 60).rounded())) h" : tr("\(Int(v.rounded())) min")
        case "bpm", "ms": "\(Int(v.rounded()))"
        case "days": "\(Int(v.rounded())) d"
        default: value(v, unit)
        }
    }
}

// MARK: - The body with its readings

/// The body, lit by this week's training, with its readings pinned to it. Tap a reading, or its place on the body, for
/// its page. In the first days, and at the accessibility text sizes, the readings are a list: below the body, or above it.
struct TwinStage: View {
    let today: BodyToday
    /// Sleep against the athlete's own range (its state, and whether it is short for them).
    let sleep: TwinReading?
    var recoveryLit = false
    let heat: [String: WorkoutTagging.Band]
    /// Nothing real can be read yet: each line says when its value comes.
    var firstDays = false
    /// The page has read its data; the reveal waits for it.
    var loaded = true
    var zoom: Namespace.ID? = nil
    let onReading: (TwinReading.Kind) -> Void

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage(DetailLevel.key) private var detail = DetailLevel.short.rawValue
    @State private var drawn = false
    /// The reveal plays once per new reading, not on every visit (research §8: at most once per new data).
    @AppStorage("ui.twinStageRevealed") private var revealed = ""
    /// Follows the body's size, so a narrower phone has no empty band under the figure.
    @State private var stageHeight: CGFloat = 390

    private var isFull: Bool { detail == DetailLevel.full.rawValue }

    /// Where a reading sits and where its line meets the body (in the 100 × 200 anatomy space).
    private struct Pin {
        let slot: Slot
        let leading: Bool
        let anchor: CGPoint
    }

    /// One reading in words: a value, or a sentence that says when it comes.
    private struct Slot {
        let kind: TwinReading.Kind
        let label: String
        var value: String? = nil
        /// The number beside the word, shown in Full.
        var number: String? = nil
        /// The line under it ("short for you", "5 of 14 nights").
        var note: String? = nil
        /// More than one thing to say (muscles), or a sentence instead of a value.
        var lines: [String] = []
        /// "Legs 3 · Core 1 · Upper body 1", its place kept in Short so nothing moves.
        var numbers: String? = nil
        var lit = false

        var spoken: String { ([value] + lines.map(Optional.some) + [note]).compactMap { $0 }.map(AppLanguage.t).joined(separator: ", ") }
    }

    // MARK: What each says

    private var sleepSlot: Slot {
        guard let last = today.sleepLast else {
            return Slot(kind: .sleep, label: "Sleep", lines: [BodyPage.sleepMissing(nights: today.sleepNights)])
        }
        return Slot(kind: .sleep, label: "Sleep", value: BodyScores.hours(last),
                    note: BodyPage.sleepState(last: last, band: sleep?.band) ?? sleep?.learning, lit: sleep?.band?.isLit(last) ?? false)
    }

    /// None while training is paused or the athlete is sick.
    private var recoverySlot: Slot? {
        guard today.held == nil else { return nil }
        guard let recovery = today.shownRecovery else {
            return Slot(kind: .recovery, label: "Recovery", lines: [firstDays ? "After a week of full check-ins" : today.wait.short])
        }
        return Slot(kind: .recovery, label: "Recovery", value: recovery.band.word, number: "\(recovery.percent) %", lit: recoveryLit)
    }

    /// Only once something was logged today: a day without an entry isn't "0.0".
    private var trainedSlot: Slot? {
        guard let shown = today.strain.shown else { return nil }
        return Slot(kind: .week, label: BodyPage.trained, value: shown, number: today.strain.mostlyUnrated ? nil : today.strain.text)
    }

    private var muscleSlot: Slot {
        Slot(kind: .legs, label: BodyPage.muscles, lines: BodyPage.muscleLines(today.muscles), numbers: BodyPage.muscleNumbers(today.muscles))
    }

    private var slots: [Slot] { [sleepSlot, recoverySlot, muscleSlot, trainedSlot].compactMap { $0 } }

    private var pins: [Pin] {
        var pins = [Pin(slot: sleepSlot, leading: true, anchor: CGPoint(x: 42.4, y: 12.2))]
        if let recoverySlot { pins.append(Pin(slot: recoverySlot, leading: false, anchor: CGPoint(x: 59, y: 32))) }
        // 72 units lower than Recovery: also on the narrowest phone the two never touch (N012).
        if let trainedSlot { pins.append(Pin(slot: trainedSlot, leading: false, anchor: CGPoint(x: 58, y: 104))) }
        pins.append(Pin(slot: muscleSlot, leading: true, anchor: CGPoint(x: 42, y: 104)))
        return pins
    }

    // MARK: Layout

    /// The readings' columns: 16 in from the card's edge (a compact tile's inset), 104 wide, so they keep off the body.
    private let slotWidth: CGFloat = 104
    private let slotInset: CGFloat = Layout.tile
    private let bodyTop: CGFloat = 30
    /// From a slot's top to the middle of its value: the leader line meets the value, not the label.
    private let valueMid: CGFloat = 38

    /// The body is 170 × 340 at full size; on a narrower phone it shrinks so the readings stay beside it and off it:
    /// the figure fills about 84 % of its box at the hands (its widest), and that has to fit between the two columns.
    private func bodySize(_ width: CGFloat) -> CGSize {
        let between = width - 2 * (slotInset + slotWidth)
        let w = min(170, max(120, between / 0.84))
        return CGSize(width: w, height: w * 2)
    }

    /// A logged workout changes the heat: the next visit replays the reveal, so the trained regions visibly arrive.
    private var revealKey: String {
        slots.map { "\($0.kind.rawValue)=\($0.value ?? $0.lines.joined(separator: "/"))" }.joined(separator: ",")
            + "|" + heat.sorted { $0.key < $1.key }.map { "\($0.key)=\(String(describing: $0.value))" }.joined(separator: ",")
    }

    var body: some View {
        Group {
            if typeSize.isAccessibilitySize {
                // Very large text: the values first, the figure under them (K19).
                VStack(alignment: .leading, spacing: Space.m) {
                    list
                    HStack { Spacer(); bodyFigure(CGSize(width: 150, height: 300)); Spacer() }
                }
                .padding(Layout.card)
            } else if firstDays {
                VStack(alignment: .leading, spacing: Space.m) {
                    HStack { Spacer(); bodyFigure(CGSize(width: 130, height: 260)); Spacer() }
                    list
                }
                .padding(Layout.card)
            } else {
                // Always beside the body (a narrow phone shrinks the body, never drops the pins).
                pinnedLayout
            }
        }
        // V9: the stage is a lilac aura card; its content reads in white.
        .environment(\.colorScheme, .dark)
        .background { stageBackground }
        .clipShape(RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                .strokeBorder(LinearGradient(colors: [Color.white.opacity(0.4), Color.white.opacity(0.06)], startPoint: .top, endPoint: .bottom),
                              lineWidth: 1)
        }
        .shadow(color: Color.black.opacity(0.12), radius: 24, x: 0, y: 14)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: detail)
        .onAppear(perform: reveal)
        .onChange(of: loaded) { reveal() }
    }

    /// Waits for the page's data: this view appears before its page has read it, and the empty key would overwrite the
    /// last real one.
    private func reveal() {
        guard loaded, !drawn else { return }
        if reduceMotion || revealed == revealKey {
            var quiet = Transaction()
            quiet.disablesAnimations = true
            withTransaction(quiet) { drawn = true }
        } else {
            revealed = revealKey
            drawn = true
        }
    }

    private var stageBackground: some View {
        ZStack {
            AuraBackground(.body, focus: UnitPoint(x: 0.5, y: 0.42), radius: 260)
            // A warm light high on the card. Kept off the reading columns and faint: white words over it stay readable.
            LinearGradient(colors: [Color(rgb: 0xE8DDB0).opacity(0.14), .clear], startPoint: .top, endPoint: UnitPoint(x: 0.5, y: 0.35))
        }
        .accessibilityHidden(true)
    }

    private func motion(_ delay: Double, _ duration: Double = 0.5) -> Animation? {
        reduceMotion ? nil : .easeOut(duration: duration).delay(delay)
    }

    /// Which reading a tap on the body opens (owner, 2026-12-08): head → Sleep, chest and shoulders → Recovery, arms and
    /// core → Trained today, hips down → Muscles, in the 100 × 200 anatomy space.
    private func kind(atBodyY y: CGFloat) -> TwinReading.Kind { y < 26 ? .sleep : y < 58 ? .recovery : y < 98 ? .week : .legs }

    private func bodyFigure(_ size: CGSize) -> some View {
        ZStack {
            // The resting halftone is there first; the week's heat arrives on it.
            TrainingBodyView(brightness: [:], showsLabels: false, facing: .front, heat: [:])
                .opacity(drawn ? 0 : 1)
            TrainingBodyView(brightness: [:], showsLabels: false, facing: .front, heat: heat)
                .opacity(drawn ? 1 : 0)
        }
        .animation(motion(0.2, 0.9), value: drawn)
        .frame(width: size.width, height: size.height)
        .contentShape(Rectangle())
        .onTapGesture(coordinateSpace: .local) { location in onReading(kind(atBodyY: location.y / size.height * 200)) }
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel("Your body this week")
        .accessibilityHint("Opens which muscles are ready")
        .accessibilityAction { onReading(.legs) }
    }

    /// The glass puck where a reading's line meets the body is a button too: it opens that reading.
    private func puckButton(_ kind: TwinReading.Kind, at point: CGPoint) -> some View {
        Button { onReading(kind) } label: {
            Color.clear
                .frame(width: Layout.barButton, height: Layout.barButton)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .position(x: point.x, y: point.y)
        .accessibilityHidden(true) // the reading's own slot is the accessible button
    }

    private var pinnedLayout: some View {
        GeometryReader { proxy in
            let size = bodySize(proxy.size.width)
            let origin = CGPoint(x: (proxy.size.width - size.width) / 2, y: bodyTop)
            ZStack(alignment: .topLeading) {
                guides(width: proxy.size.width, origin: origin, size: size)
                bodyFigure(size).offset(x: origin.x, y: origin.y)
                ForEach(Array(pins.enumerated()), id: \.element.slot.kind) { index, pin in
                    let end = CGPoint(x: origin.x + pin.anchor.x / 100 * size.width, y: origin.y + pin.anchor.y / 200 * size.height)
                    let start = CGPoint(x: pin.leading ? slotInset + slotWidth + Space.xs : proxy.size.width - slotInset - slotWidth - Space.xs, y: end.y)
                    leader(lit: pin.slot.lit, from: start, to: end, order: index)
                    puckButton(pin.slot.kind, at: end)
                    slotButton(pin.slot, leading: pin.leading)
                        .frame(width: slotWidth, alignment: pin.leading ? .leading : .trailing)
                        .offset(x: pin.leading ? slotInset : proxy.size.width - slotInset - slotWidth, y: end.y - valueMid)
                        .opacity(drawn ? 1 : 0)
                        .offset(y: drawn ? 0 : 6)
                        .animation(motion(0.45 + 0.08 * Double(index), 0.4), value: drawn)
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
        }
        .frame(height: stageHeight)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width in
            let height = bodyTop + bodySize(width).height + Space.l
            if abs(height - stageHeight) > 0.5 { stageHeight = height }
        }
    }

    /// The reference's dotted crosshair: a vertical guide down the body's middle and a level one across the hips,
    /// each ending in a small node. Pure orientation, drawn faint.
    private func guides(width: CGFloat, origin: CGPoint, size: CGSize) -> some View {
        let midX = origin.x + size.width / 2
        let hipY = origin.y + size.height * 0.5
        return ZStack {
            DottedGuide(from: CGPoint(x: midX, y: origin.y - 14), to: CGPoint(x: midX, y: origin.y + size.height + 6),
                        color: AppTheme.ink.opacity(0.3), pitch: 6, dot: 1.2, progress: drawn ? 1 : 0)
            DottedGuide(from: CGPoint(x: slotInset + 18, y: hipY), to: CGPoint(x: width - slotInset - 18, y: hipY),
                        color: AppTheme.ink.opacity(0.22), pitch: 6, dot: 1.2, progress: drawn ? 1 : 0)
        }
        .animation(motion(0.1, 0.8), value: drawn)
        .frame(width: width, height: origin.y + size.height + 20, alignment: .topLeading)
    }

    /// A dotted guide from the slot to the body: a node where it leaves the reading, a glass puck where it meets the
    /// body (lemon-centred, with a still ring, when the reading is lit). It draws itself once, slot to body.
    private func leader(lit: Bool, from: CGPoint, to: CGPoint, order: Int) -> some View {
        let color: Color = lit ? AppTheme.spark.opacity(0.9) : AppTheme.ink.opacity(0.55)
        return ZStack(alignment: .topLeading) {
            DottedGuide(from: from, to: to, color: color, pitch: 4.5, dot: 1.5, nodes: false, progress: drawn ? 1 : 0)
                .animation(motion(0.3 + 0.08 * Double(order)), value: drawn)
            Circle().fill(color)
                .frame(width: 4, height: 4)
                .position(x: from.x, y: from.y)
                .opacity(drawn ? 1 : 0)
                .animation(motion(0.3 + 0.08 * Double(order), 0.2), value: drawn)
            GlassPuck(size: 22, lit: lit)
                .scaleEffect(drawn ? 1 : 0.6)
                .position(x: to.x, y: to.y)
                .opacity(drawn ? 1 : 0)
                .animation(motion(0.75 + 0.08 * Double(order), 0.35), value: drawn)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    // MARK: The readings

    /// The readings as rows: the name above, its words below, so nothing is printed over anything in any language.
    private var list: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(slots, id: \.kind) { slot in
                Button { onReading(slot.kind) } label: {
                    HStack(spacing: Space.s) {
                        VStack(alignment: .leading, spacing: Space.xxs) {
                            Text(slot.label).font(.footnote).foregroundStyle(AppTheme.secondaryText)
                            words(slot, leading: true, size: 20)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        Image(systemName: "chevron.right").font(.footnote.weight(.medium)).foregroundStyle(AppTheme.secondaryText).accessibilityHidden(true)
                    }
                    .padding(.vertical, Space.xs)
                    .frame(minHeight: 48)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.pressable)
                .modifier(SlotSpeech(label: slot.label, value: spoken(slot)))
            }
        }
    }

    private func slotButton(_ slot: Slot, leading: Bool) -> some View {
        Button { onReading(slot.kind) } label: {
            VStack(alignment: leading ? .leading : .trailing, spacing: Space.xxs) {
                Text(slot.label)
                    .font(.footnote)
                    .foregroundStyle(AppTheme.secondaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                words(slot, leading: leading, size: 24)
            }
            .multilineTextAlignment(leading ? .leading : .trailing)
            .padding(.vertical, Space.xs)
            .frame(minWidth: Layout.barButton, minHeight: Layout.barButton)
            .contentShape(Rectangle())
        }
        .buttonStyle(.pressable)
        .zoomSource(slot.kind, in: zoom)
        .modifier(SlotSpeech(label: slot.label, value: spoken(slot)))
    }

    /// "Low, 11 percent" in Full, "Low" in Short.
    private func spoken(_ slot: Slot) -> String {
        [slot.spoken, isFull ? slot.number ?? slot.numbers : nil].compactMap { $0 }.joined(separator: ", ")
    }

    @ViewBuilder
    private func words(_ slot: Slot, leading: Bool, size: CGFloat) -> some View {
        if let value = slot.value {
            HStack(alignment: .firstTextBaseline, spacing: Space.xs) {
                Text(value)
                    .scaledFont(size: size, weight: .light, relativeTo: .title2)
                    .monospacedDigit()
                    .tracking(-0.4)
                    .foregroundStyle(slot.lit ? AppTheme.spark : AppTheme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .contentTransition(.numericText())
                if let number = slot.number, isFull {
                    Text(verbatim: number).font(.footnote).monospacedDigit().foregroundStyle(AppTheme.secondaryText).lineLimit(1)
                        .transition(.opacity)
                }
            }
        }
        ForEach(slot.lines, id: \.self) { line in
            Text(line)
                .font(slot.lines.count == 1 && slot.numbers != nil ? .body : .footnote)
                .foregroundStyle(AppTheme.ink.opacity(0.92))
                .lineLimit(3)
                .fixedSize(horizontal: false, vertical: true)
        }
        if let note = slot.note {
            Text(note).font(.caption).foregroundStyle(slot.lit ? AppTheme.spark : AppTheme.secondaryText)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        if let numbers = slot.numbers {
            Text(verbatim: numbers)
                .font(.caption2)
                .monospacedDigit()
                .foregroundStyle(AppTheme.secondaryText)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
                .opacity(isFull ? 1 : 0)
        }
    }

    private struct SlotSpeech: ViewModifier {
        let label: String
        let value: String

        func body(content: Content) -> some View {
            content
                .accessibilityElement(children: .ignore)
                .accessibilityAddTraits(.isButton)
                .accessibilityLabel(label)
                .accessibilityValue(value)
                .accessibilityHint("Opens the page behind it")
        }
    }
}

// MARK: - The zoom from a slot into its reading (iOS 18; a plain push before)

extension View {
    /// Motion rule (docs/MOTION-RESEARCH.md): a card opens into what it is — the detail grows out of the card.
    @ViewBuilder
    func zoomSource<ID: Hashable>(_ kind: ID, in namespace: Namespace.ID?) -> some View {
        #if os(iOS)
        if #available(iOS 18.0, *), let namespace {
            matchedTransitionSource(id: kind, in: namespace)
        } else {
            self
        }
        #else
        self
        #endif
    }

    @ViewBuilder
    func zoomDestination<ID: Hashable>(_ kind: ID, in namespace: Namespace.ID?) -> some View {
        #if os(iOS)
        if #available(iOS 18.0, *), let namespace {
            navigationTransition(.zoom(sourceID: kind, in: namespace))
        } else {
            self
        }
        #else
        self
        #endif
    }
}

/// A word-sized line, no axes (Tufte): the shape of a change.
struct TwinSparkline: View {
    let points: [TwinPoint]
    let tone: Color

    var body: some View {
        Canvas { context, size in
            let values = points.map(\.value)
            guard values.count > 1, let low = values.min(), let high = values.max() else { return }
            let span = max(high - low, 1e-9)
            func point(_ index: Int) -> CGPoint {
                CGPoint(x: 2 + CGFloat(index) / CGFloat(values.count - 1) * (size.width - 4),
                        y: size.height - 2 - CGFloat((values[index] - low) / span) * (size.height - 4))
            }
            var path = Path()
            path.move(to: point(0))
            for index in 1..<values.count { path.addLine(to: point(index)) }
            context.stroke(path, with: .color(AppTheme.ink.opacity(0.55)), style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round))
            let last = point(values.count - 1)
            context.fill(Path(ellipseIn: CGRect(x: last.x - 2.5, y: last.y - 2.5, width: 5, height: 5)), with: .color(tone))
        }
        .accessibilityHidden(true)
    }
}

// MARK: - The chart every depth shares

/// One series against the athlete's own band: a line with dots, gaps left as gaps, the engine's line when it
/// has one, scrubbing with a light tick.
struct SeriesChart: View {
    let points: [TwinPoint]
    let band: TwinBand?
    let bars: Bool
    let unit: String
    let tone: Color
    let daily: Bool
    /// One point per day or per week; nil = one point per event. (`bars` is kept for callers; every chart is a line.)
    var bins: Calendar.Component? = nil
    /// The reading's fixed half-span around the usual (sleep 2.5 h, resting heart 10 bpm).
    var span: Double? = nil

    @State private var selected: Date?

    /// One point per day or week when binned (a week's minutes summed, a day's longest night), else every point.
    private var plotted: [TwinPoint] {
        guard let bins else { return points }
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: points) { calendar.dateInterval(of: bins, for: $0.date)?.start ?? $0.date }
        return grouped.map { start, group in
            let values = group.map(\.value)
            return TwinPoint(date: start, value: bins == .day ? (values.max() ?? 0) : values.reduce(0, +),
                             marked: group.contains { $0.marked })
        }
        .sorted { $0.date < $1.date }
    }

    private var selectedPoint: TwinPoint? {
        guard let selected else { return nil }
        return plotted.min { abs($0.date.timeIntervalSince(selected)) < abs($1.date.timeIntervalSince(selected)) }
    }

    /// Runs of points without a gap of more than two days (weekly series: more than ten).
    private var runs: [(id: Int, point: TwinPoint)] {
        var out: [(Int, TwinPoint)] = []
        var run = 0
        let limit: TimeInterval = (daily ? 2 : 10) * 86_400 + 3_600
        let points = plotted
        for (index, point) in points.enumerated() {
            if index > 0, point.date.timeIntervalSince(points[index - 1].date) > limit { run += 1 }
            out.append((run, point))
        }
        return out
    }

    private func isLit(_ point: TwinPoint) -> Bool { band?.isLit(point.value) ?? false || point.marked }

    var body: some View {
        VStack(spacing: Space.xs) {
            chart
            // Only where the span starts and ends (WWDC22: label the span, not every tick).
            if let first = plotted.first?.date, let last = plotted.last?.date, first < last {
                HStack {
                    Text(TwinFormat.day(first))
                    Spacer()
                    Text(TwinFormat.day(last))
                }
                .font(.caption2)
                .monospacedDigit()
                .foregroundStyle(AppTheme.quietText)
                // Ends where the plot ends: the scale's labels take the right gutter.
                .padding(.trailing, band == nil ? 44 : 64)
                .accessibilityHidden(true)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilitySummary)
    }

    private var chart: some View {
        Chart {
            if let band, let first = plotted.first?.date, let last = plotted.last?.date, first < last {
                RectangleMark(xStart: .value("From", first), xEnd: .value("To", last),
                              yStart: .value("Low", band.low), yEnd: .value("High", band.high))
                    .foregroundStyle(AppTheme.ink.opacity(0.07))
                RuleMark(y: .value("Usual", band.usual))
                    .foregroundStyle(AppTheme.ink.opacity(0.45))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                if let limit = band.limit, let label = band.limitLabel {
                    RuleMark(y: .value("Line", limit))
                        .foregroundStyle(tone.opacity(0.55))
                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [1, 3]))
                        .annotation(position: .bottom, alignment: .leading, spacing: 3) {
                            Text(label).font(.caption2).foregroundStyle(tone.opacity(selectedPoint == nil ? 1 : 0.3))
                        }
                }
            }
            // Always a plain line with its dots (owner, 2026-12-02: line charts like the mockup, not bars). Straight
            // segments: a smoothed curve makes real data look tidier than it is.
            ForEach(Array(runs.enumerated()), id: \.offset) { _, entry in
                LineMark(x: .value("Day", entry.point.date), y: .value("Value", entry.point.value), series: .value("Run", entry.id))
                    .foregroundStyle(AppTheme.ink.opacity(0.55))
                    .lineStyle(StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round))
                    .interpolationMethod(.linear)
            }
            ForEach(Array(plotted.enumerated()), id: \.offset) { _, point in
                if isLit(point) {
                    // A ring around a lit point: it reads without colour too.
                    PointMark(x: .value("Day", point.date), y: .value("Value", point.value))
                        .symbol { Circle().strokeBorder(tone.opacity(0.4), lineWidth: 1).frame(width: 11, height: 11) }
                    PointMark(x: .value("Day", point.date), y: .value("Value", point.value))
                        .foregroundStyle(tone)
                        .symbolSize(32)
                } else {
                    PointMark(x: .value("Day", point.date), y: .value("Value", point.value))
                        .foregroundStyle(AppTheme.ink.opacity(0.85))
                        .symbolSize(plotted.count > 40 ? 8 : 18)
                }
            }
            if let point = selectedPoint {
                RuleMark(x: .value("Day", point.date))
                    .foregroundStyle(AppTheme.ink.opacity(0.6))
                    .annotation(position: .top, spacing: 8, overflowResolution: .init(x: .fit(to: .chart), y: .disabled)) {
                        Text("\(TwinFormat.day(point.date)) · \(TwinFormat.value(point.value, unit))")
                            .font(.footnote)
                            .monospacedDigit()
                            .foregroundStyle(AppTheme.ink)
                            .padding(.horizontal, Space.xs)
                            .padding(.vertical, Space.xxs)
                            .background(AppTheme.solid, in: RoundedRectangle(cornerRadius: Radius.small, style: .continuous))
                            .overlay { RoundedRectangle(cornerRadius: Radius.small, style: .continuous).strokeBorder(AppTheme.hairline, lineWidth: 1) }
                    }
                PointMark(x: .value("Day", point.date), y: .value("Value", point.value))
                    .foregroundStyle(AppTheme.ink)
                    .symbolSize(60)
            }
        }
        .drawIn()
        .chartXSelection(value: $selected)
        .sensoryFeedback(Haptics.pick, trigger: selectedPoint?.date)
        .chartYScale(domain: yDomain)
        // The top and bottom of the scale in a right gutter, short ("8 h", "48"); three quiet grid lines.
        .chartYAxis {
            AxisMarks(position: .trailing, values: axisValues) { value in
                // V9: a dotted grid (the reference's guides), quiet enough to let the line lead.
                AxisGridLine(stroke: StrokeStyle(lineWidth: 1, lineCap: .round, dash: [1, 4]))
                    .foregroundStyle(AppTheme.ink.opacity(0.18))
                AxisValueLabel {
                    if let v = value.as(Double.self), let label = axisLabel(v) {
                        Text(label).font(.caption2).monospacedDigit().foregroundStyle(AppTheme.quietText)
                    }
                }
            }
        }
        .chartXAxis(.hidden)
        .chartPlotStyle { $0.padding(.trailing, 4) }
        .animation(.easeInOut(duration: 0.35), value: plotted.count)
    }

    /// The scale's ends, and the usual in place of its middle: its label stands in the gutter, never on the line (N081).
    private var axisValues: [Double] {
        let d = yDomain
        return [d.lowerBound, band?.usual ?? (d.lowerBound + d.upperBound) / 2, d.upperBound]
    }

    private func axisLabel(_ v: Double) -> String? {
        let d = yDomain
        if let usual = band?.usual {
            if v == usual { return AppLanguage.fill(AppLanguage.t("usual %@"), [TwinFormat.short(usual, unit)]) }
            // An end that would touch the usual's label stays quiet.
            if abs(v - usual) < (d.upperBound - d.lowerBound) * 0.12 { return nil }
        }
        return v == d.lowerBound || v == d.upperBound ? TwinFormat.short(v, unit) : nil
    }

    /// The data and the band, padded, then rounded out to the unit's own step (whole hours, 5 bpm, whole days), with
    /// the reading's fixed span around the usual when it has one, so 7 d, 4 wk and 3 mo stay comparable (HIG).
    private var yDomain: ClosedRange<Double> {
        var values = plotted.map(\.value)
        if let band {
            values += [band.low, band.high, band.usual] + [band.limit].compactMap { $0 }
            if let span { values += [band.usual - span, band.usual + span] }
        }
        guard var low = values.min(), var high = values.max() else { return 0...1 }
        let pad = max((high - low) * 0.1, abs(high) * 0.02, 0.1)
        low -= pad
        high += pad
        let step: Double? = switch unit {
        case "h": 1
        case "bpm", "ms": 5
        case "min": 60
        case "days": 1
        default: nil
        }
        if let step {
            low = (low / step).rounded(.down) * step
            high = (high / step).rounded(.up) * step
            if unit != "bpm", unit != "ms" { low = max(low, 0) }
        }
        return low...max(high, low + (step ?? 1))
    }

    private var accessibilitySummary: String {
        guard let first = points.first, let last = points.last else { return "No readings yet" }
        var text = tr("\(points.count) readings from \(TwinFormat.day(first.date)) to \(TwinFormat.day(last.date)). Latest \(TwinFormat.value(last.value, unit)).")
        if let band { text = NowCard.joined(text, tr("Your usual \(TwinFormat.value(band.usual, unit)).")) }
        return text
    }
}

// MARK: - How ATHLE knows this

/// One line, opened (canon: "How ATHLE knows this"): the sentence, its chart, what it is based on, all values behind a
/// closed row, and "Not right?" as the caller's own row.
struct TwinEvidenceView<Footer: View>: View {
    let line: KnowledgeLine
    @ViewBuilder let notRight: () -> Footer

    private var evidence: TwinEvidence? { line.evidence }
    private var unit: String { evidence.map { TwinFormat.unit(of: $0, area: line.area) } ?? "" }
    private var tone: Color { line.area == .games ? AuraTone.game.mark : line.area == .training ? AuraTone.training.mark : AuraTone.body.mark }
    /// Only a line that puts two things side by side needs the sentence about cause.
    private var compares: Bool { evidence?.groups != nil || line.id == "body.legs" }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.l) {
                Text(line.text)
                    .scaledFont(size: 24, weight: .regular, relativeTo: .title2)
                    .tracking(-0.3)
                    .foregroundStyle(AppTheme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                if let evidence {
                    VStack(alignment: .leading, spacing: Space.s) {
                        Text(evidence.caption).font(.footnote).foregroundStyle(AppTheme.secondaryText)
                        if let groups = evidence.groups, groups.count == 2 {
                            PairedDots(groups: groups, unit: unit, tone: tone).frame(height: 220)
                        } else if !evidence.points.isEmpty {
                            // No band here: the line's own sentence says the usual, by its own rule.
                            SeriesChart(points: evidence.points, band: nil, bars: evidence.style == .bars, unit: unit, tone: tone, daily: true)
                                .frame(height: 200)
                        }
                    }
                    .padding(Layout.card)
                    .background(AppTheme.tile, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
                }
                VStack(alignment: .leading, spacing: Space.xs) {
                    Text(line.basis)
                    if compares { Text("They happen together. That doesn't prove one causes the other.") }
                }
                .font(.subheadline)
                .foregroundStyle(AppTheme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
                if let evidence { HowRow(title: "All values") { values(evidence) } }
                notRight()
            }
            .padding(.horizontal, Layout.page)
            .padding(.top, Space.xs)
            .padding(.bottom, Space.xxxl)
        }
        .scrollIndicators(.hidden)
        .appScreen(.hero, sportSlug: nil)
        .navigationTitle(BodyPage.howKnown)
        .navigationBarTitleDisplayModeInline()
        .toolbar(.visible, for: .navigationBar)
    }

    /// The raw values: newest first for a series, each group's values for a comparison.
    private func values(_ evidence: TwinEvidence) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            if evidence.halvesAgree == true {
                Text("Seen in older and newer weeks.").font(.footnote).foregroundStyle(AppTheme.secondaryText).padding(.bottom, Space.xs)
            }
            if let groups = evidence.groups {
                ForEach(groups, id: \.label) { group in
                    row(group.label, group.values.map { AppLanguage.t(TwinFormat.value($0, unit)) }.joined(separator: ", "), marked: false)
                }
            } else {
                ForEach(Array(evidence.points.reversed().prefix(40).enumerated()), id: \.offset) { _, point in
                    row(TwinFormat.day(point.date), TwinFormat.value(point.value, unit), marked: point.marked)
                }
            }
        }
    }

    private func row(_ name: String, _ value: String, marked: Bool) -> some View {
        HStack(alignment: .top) {
            Text(name).foregroundStyle(AppTheme.secondaryText)
            Spacer()
            Text(value).foregroundStyle(marked ? tone : AppTheme.ink).multilineTextAlignment(.trailing)
        }
        .font(.subheadline)
        .monospacedDigit()
        .padding(.vertical, Space.s)
        .overlay(alignment: .top) { Rectangle().fill(AppTheme.hairline).frame(height: 1) }
        .accessibilityElement(children: .combine)
    }
}

/// Two groups side by side: every real value as a dot, each group's median as a tick, each group's count.
struct PairedDots: View {
    let groups: [TwinEvidenceGroup]
    let unit: String
    let tone: Color

    var body: some View {
        VStack(spacing: Space.xs) {
            Canvas { context, size in
                let all = groups.flatMap(\.values)
                guard let low = all.min(), let high = all.max() else { return }
                let pad = max((high - low) * 0.15, 0.5)
                let domain = (low - pad)...(high + pad)
                func y(_ v: Double) -> CGFloat {
                    size.height - 8 - CGFloat((v - domain.lowerBound) / (domain.upperBound - domain.lowerBound)) * (size.height - 16)
                }
                for k in 0..<4 {
                    let gy = 8 + CGFloat(k) * (size.height - 16) / 3
                    context.stroke(Path { $0.move(to: CGPoint(x: 0, y: gy)); $0.addLine(to: CGPoint(x: size.width, y: gy)) },
                                   with: .color(AppTheme.ink.opacity(0.18)),
                                   style: StrokeStyle(lineWidth: 1, lineCap: .round, dash: [1, 4]))
                }
                for (index, group) in groups.enumerated() {
                    let center = size.width * (index == 0 ? 0.27 : 0.73)
                    var seen: [Double: Int] = [:]
                    for value in group.values {
                        let key = (value * 100).rounded() / 100
                        let count = (seen[key] ?? 0) + 1
                        seen[key] = count
                        let offset = CGFloat(count % 2 == 1 ? 1 : -1) * CGFloat(count / 2) * 9
                        let dot = CGRect(x: center + offset - 3.6, y: y(value) - 3.6, width: 7.2, height: 7.2)
                        context.fill(Path(ellipseIn: dot), with: .color(index == 0 ? tone : AppTheme.ink.opacity(0.55)))
                    }
                    if let median = TwinKnowledgeEngine.median(group.values) {
                        let my = y(median)
                        context.stroke(Path { $0.move(to: CGPoint(x: center - 40, y: my)); $0.addLine(to: CGPoint(x: center + 40, y: my)) },
                                       with: .color(AppTheme.ink), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                        context.draw(Text(TwinFormat.value(median, unit)).font(.caption2).foregroundColor(AppTheme.ink),
                                     at: CGPoint(x: center + 46, y: my), anchor: .leading)
                    }
                }
            }
            HStack {
                ForEach(groups, id: \.label) { group in
                    VStack(spacing: Space.xxs) {
                        Text(group.label).font(.footnote).foregroundStyle(AppTheme.ink).multilineTextAlignment(.center)
                        Text(countedNoun(group.values.count, "time")).font(.caption).foregroundStyle(AppTheme.secondaryText)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(groups.map { group in
            TwinKnowledgeEngine.median(group.values).map { tr("\(group.label): middle value \(TwinFormat.value($0, unit)), \(countedNoun(group.values.count, "time"))") }
                ?? tr("\(group.label): no values yet")
        }.joined(separator: ". "))
    }
}
