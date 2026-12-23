import SwiftUI

// The live workout's small parts (#40, canon 3.3). They show what they are given and report taps; the workout itself stays
// in `LiveSessionView`.

/// One mark per set, filled when saved.
struct SetMarks: View {
    let done: Int
    let sets: Int

    var body: some View {
        HStack(spacing: Space.xs) {
            ForEach(0..<max(sets, 1), id: \.self) { index in
                Capsule()
                    .fill(AppTheme.ink.opacity(index < done ? 0.85 : 0.18))
                    .frame(maxWidth: 44)
                    .frame(height: 6)   // drawing: a mark, as thin as the progress track
            }
        }
        .animation(.easeOut(duration: 0.3), value: done)
        .accessibilityHidden(true)
    }
}

/// Minus, a number that can be typed, plus. Holding minus or plus keeps counting.
struct LiveStepper: View {
    let label: String
    let value: String
    /// "tap to type" while nothing is entered, "one dumbbell" under a weight.
    var hint: String? = nil
    /// Nil: only counted, never typed (seconds, metres).
    var onType: (() -> Void)? = nil
    let onMinus: () -> Void
    let onPlus: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.xxs) {
            Text(label)
                .font(.caption)
                .foregroundStyle(AppTheme.secondaryText)
                // Optically on the capsule's inner edge.
                .padding(.leading, Space.xs)
            HStack(spacing: 0) {
                StepCircle(kind: .minus, size: 44, label: AppLanguage.t("Less") + ", " + AppLanguage.t(label), action: onMinus)
                    .buttonRepeatBehavior(.enabled)
                if let onType {
                    Button(action: onType) { number }
                        .buttonStyle(.pressable)
                        .accessibilityLabel(label)
                        .accessibilityValue(value)
                        .accessibilityHint(AppLanguage.t("Type a number"))
                } else {
                    number
                        .accessibilityLabel(label)
                        .accessibilityValue(value)
                }
                StepCircle(kind: .plus, size: 44, label: AppLanguage.t("More") + ", " + AppLanguage.t(label), action: onPlus)
                    .buttonRepeatBehavior(.enabled)
            }
            .padding(Space.xxs)
            .background(AppTheme.glass, in: Capsule())
            .overlay(Capsule().strokeBorder(AppTheme.glassEdge, lineWidth: 1))
            .animation(.smooth(duration: 0.2), value: value)
            if let hint {
                Text(hint)
                    .font(.caption)
                    .foregroundStyle(AppTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.leading, Space.xs)
            }
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .contain)
    }

    private var number: some View {
        Text(value)
            .scaledFont(size: 26, weight: .light, relativeTo: .title2, monospacedDigit: true)
            .foregroundStyle(AppTheme.ink)
            .contentTransition(.numericText())
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .frame(maxWidth: .infinity, minHeight: 44)
            .contentShape(Rectangle())
    }
}

/// Numbers for the steps of an exercise: at most three, each a whole sentence.
struct ExerciseStepList: View {
    let steps: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                HStack(alignment: .firstTextBaseline, spacing: Space.s) {
                    Text(verbatim: "\(index + 1)")
                        .monospacedDigit()
                        .foregroundStyle(AppTheme.secondaryText)
                    Text(step)
                        .foregroundStyle(AppTheme.ink)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityElement(children: .combine)
            }
        }
        .font(.body)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Something hurts

/// "Something hurts?" inside a workout: where, head and chest first. Head and chest stop everything on their own page; any
/// other place goes back to the workout, which asks what happens with the exercise. ✕ saves nothing.
struct LivePainSheet: View {
    enum Start: String, Identifiable {
        case places, head, chest
        var id: String { rawValue }
    }

    let onArea: (PainArea) -> Void
    let onStop: (LiveGuide) -> Void
    let onClose: () -> Void
    @State private var page: Start

    init(start: Start, onArea: @escaping (PainArea) -> Void, onStop: @escaping (LiveGuide) -> Void, onClose: @escaping () -> Void) {
        self.onArea = onArea
        self.onStop = onStop
        self.onClose = onClose
        _page = State(initialValue: start)
    }

    var body: some View {
        Group {
            switch page {
            case .places: places
            case .head: LiveStopPage(guide: .head, onStop: { onStop(.head) }, onMistake: { page = .places })
            case .chest: LiveStopPage(guide: .chest, onStop: { onStop(.chest) }, onMistake: { page = .places })
            }
        }
        .background(AppTheme.background.ignoresSafeArea())
        // The stop pages aren't lost to a swipe.
        .interactiveDismissDisabled(page != .places)
    }

    private var places: some View {
        VStack(spacing: 0) {
            SheetTopBar(onLeading: onClose)
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s) {
                    QuestionTitle("Where does it hurt?", hint: "Not normal sore muscles.")
                        .padding(.bottom, Space.s)
                    row("Head: a knock, or feeling dizzy", urgent: true) { page = .head }
                    row("Chest pain, or trouble breathing", urgent: true) { page = .chest }
                        .padding(.bottom, Space.m)
                    ForEach(LiveSupport.places) { area in
                        row(area.title, urgent: false) { onArea(area) }
                    }
                }
                .pageMargins()
                .padding(.top, Layout.titleTop)
                .padding(.bottom, Space.xxl)
            }
            .scrollIndicators(.hidden)
        }
    }

    private func row(_ title: String, urgent: Bool, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: Space.s) {
                Text(title)
                    .font(.body.weight(urgent ? .semibold : .regular))
                    .foregroundStyle(urgent ? AppTheme.danger : AppTheme.ink)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: Space.xs)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(AppTheme.secondaryText)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, Layout.tile)
            .padding(.vertical, Space.xs)
            .frame(minHeight: 56)
            .background(AppTheme.glass, in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous))
            .overlay { RoundedRectangle(cornerRadius: Radius.control, style: .continuous).strokeBorder(AppTheme.glassEdge, lineWidth: 1) }
            .contentShape(Rectangle())
        }
        .buttonStyle(.pressable)
    }
}

// MARK: - Swap or skip

/// Two taps for "the bench is taken" (CH18). Every row closes the sheet; the workout does the rest.
struct SwapOrSkipSheet: View {
    enum Choice: Equatable { case later, swap, lessWeight, fewer, easier(String), skip, hurts }

    let name: String
    /// False for the last exercise of its part: there is nowhere to move it.
    let canDoLater: Bool
    let hasWeight: Bool
    /// The exercise's own easier version, when one is noted and allowed today: slug and name.
    let easier: (slug: String, name: String)?
    let isCoachWorkout: Bool
    let onChoice: (Choice) -> Void
    let onClose: () -> Void
    @State private var tooHard = false

    var body: some View {
        VStack(spacing: 0) {
            SheetTopBar(leading: tooHard ? .back : .close, leadingLabel: tooHard ? BackWord.button : nil,
                        onLeading: { if tooHard { tooHard = false } else { onClose() } })
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    ScreenTitle(name, subtitle: isCoachWorkout ? "You may swap in a coach's workout." : nil)
                        .padding(.bottom, Space.l)
                    if tooHard {
                        if hasWeight { row("Use less weight") { onChoice(.lessWeight) } } else { row("Do fewer") { onChoice(.fewer) } }
                        if let easier {
                            line
                            row(verbatim: tr("Easier: \(easier.name)")) { onChoice(.easier(easier.slug)) }
                        }
                        line
                        row("Something else", opens: true) { onChoice(.swap) }
                    } else {
                        if canDoLater {
                            row("It's taken. Do it later") { onChoice(.later) }
                            line
                        }
                        row("Swap for something else", opens: true) { onChoice(.swap) }
                        line
                        row("It's too hard", opens: true) { tooHard = true }
                        line
                        row("Skip it today") { onChoice(.skip) }
                        line
                        row("Something hurts", opens: true) { onChoice(.hurts) }
                            .padding(.top, Space.l)
                    }
                }
                .pageMargins()
                .padding(.top, Layout.titleTop)
                .padding(.bottom, Space.xxl)
            }
            .scrollIndicators(.hidden)
        }
        .background(AppTheme.background.ignoresSafeArea())
    }

    private var line: some View { Rectangle().fill(AppTheme.hairline).frame(height: 1) }

    private func row(_ title: String, opens: Bool = false, _ action: @escaping () -> Void) -> some View {
        row(verbatim: AppLanguage.t(title), opens: opens, action)
    }

    private func row(verbatim title: String, opens: Bool = false, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: Space.s) {
                Text(verbatim: title)
                    .font(.body)
                    .foregroundStyle(AppTheme.ink)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: Space.xs)
                if opens {
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(AppTheme.secondaryText)
                        .accessibilityHidden(true)
                }
            }
            .padding(.vertical, Space.xs)
            .frame(minHeight: 56)
            .contentShape(Rectangle())
        }
        .buttonStyle(.pressable)
    }
}
