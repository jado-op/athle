import SwiftUI

/// The whole week in one line (F077, K2, canon 3.2): seven days with a letter, a date and what is on it. Filled: it happened.
/// Outline: it is coming. Today stands on a dark plate. A tap opens that day.
struct WeekStrip: View {
    let days: [WeekStripDay]
    let sport: String?
    let onOpen: (Date) -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if typeSize.isAccessibilitySize {
            // Seven columns can't hold large text: the same days below each other.
            RowGroup {
                ForEach(days) { day in
                    PlainRow(title: Self.weekday(day.date, .wide), value: day.beforeJoining ? nil : day.spoken,
                             mark: day.marks.contains { $0.state == .done } ? .done : .none, opens: !day.beforeJoining) {
                        if !day.beforeJoining { onOpen(day.date) }
                    }
                    .disabled(day.beforeJoining)
                }
            }
        } else {
            HStack(alignment: .top, spacing: 0) {
                ForEach(days) { cell($0) }
            }
        }
    }

    private func cell(_ day: WeekStripDay) -> some View {
        Button { onOpen(day.date) } label: {
            VStack(spacing: Space.xs) {
                // Letters and dates are never looked up as words ("Do" is Thursday in German, DE01).
                Text(verbatim: Self.weekday(day.date, .narrow))
                    .font(.footnote)
                    .foregroundStyle(day.isToday ? AppTheme.onAccent.opacity(0.75) : AppTheme.secondaryText)
                Text(verbatim: day.date.formatted(Date.FormatStyle(locale: AppLanguage.locale).day()))
                    .font(.body.weight(day.isToday ? .semibold : .regular).monospacedDigit())
                    .foregroundStyle(day.isToday ? AppTheme.onAccent : day.beforeJoining ? AppTheme.mutedText : AppTheme.ink)
                VStack(spacing: Space.xxs) {
                    ForEach(day.marks) { mark in
                        Image(systemName: Self.symbol(mark, sport: sport))
                            .font(.system(size: 13, weight: .regular))
                            .foregroundStyle(day.isToday ? AppTheme.onAccent.opacity(mark.state == .done ? 1 : 0.75) : mark.state == .planned ? AppTheme.secondaryText : AppTheme.ink)
                            .frame(height: 16)
                    }
                    if day.marks.isEmpty, !day.beforeJoining {
                        Circle()
                            .fill(day.isToday ? AppTheme.onAccent.opacity(0.6) : AppTheme.mutedText)
                            .frame(width: 3, height: 3)
                            .frame(height: 16)
                    }
                }
                // Two marks fit; every day keeps the same height.
                .frame(height: 36, alignment: .top)
            }
            .padding(.vertical, Space.s)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(day.isToday ? AppTheme.accent : Color.clear, in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.pressable)
        .disabled(day.beforeJoining)
        .accessibilityLabel(Self.spoken(day))
        .accessibilityAddTraits(day.isToday ? .isSelected : [])
        .accessibilityIdentifier("week.\(DayKey.of(day.date))")
    }

    private static func spoken(_ day: WeekStripDay) -> String {
        let name = WeekBendView.title(day.date)
        return day.beforeJoining ? name : "\(name): \(day.spoken)"
    }

    static func weekday(_ date: Date, _ width: Date.FormatStyle.Symbol.Weekday) -> String {
        date.formatted(Date.FormatStyle(locale: AppLanguage.locale).weekday(width))
    }

    /// Filled for what happened, outline for what comes; a practice wears its sport, quieter while it is still to come.
    static func symbol(_ item: TrainingCalendar.Item, sport: String?) -> String {
        let done = item.state == .done
        switch item.kind {
        case .workout: return done ? "dumbbell.fill" : "dumbbell"
        case .practice: return SportIcon.name(for: sport ?? "")
        case .game: return done ? "trophy.fill" : "trophy"
        case .mobility: return "figure.flexibility"
        case .off: return "minus"
        }
    }
}

/// One day: what happened or what is planned, then what can be done about it: see the exercises, change the day, log a
/// practice for exactly this day (B097).
struct WorkoutDaySheet: View {
    let athlete: Athlete
    let date: Date
    let items: [TrainingCalendar.Item]
    /// A later day's workout while something hurts today (`DayFacts.painAheadLine`).
    var painAhead: String? = nil
    /// The workout planned for this day; nil: none.
    let onExercises: (() -> Void)?
    /// Nil on a past day: it stays as it was.
    let onChange: (() -> Void)?
    let onPractice: () -> Void
    @Environment(\.dismiss) private var dismiss

    private var calendar: Calendar { .current }
    private var isFuture: Bool { calendar.startOfDay(for: date) > calendar.startOfDay(for: .now) }
    private var logged: Bool { PracticeLogStore.log(on: DayKey.of(date)) != nil }

    var body: some View {
        VStack(spacing: 0) {
            SheetTopBar(onLeading: { dismiss() }) { EmptyView() }
            ScrollView {
                VStack(alignment: .leading, spacing: Space.xl) {
                    Text(verbatim: WeekBendView.title(date))
                        .scaledFont(size: 30, weight: .regular, relativeTo: .largeTitle)
                        .tracking(-0.6)
                        .foregroundStyle(AppTheme.ink)
                        .accessibilityAddTraits(.isHeader)
                    if items.isEmpty {
                        Text(isFuture || calendar.isDateInToday(date) ? "Rest day. Nothing to do." : "Nothing on this day.")
                            .font(.body)
                            .foregroundStyle(AppTheme.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                    } else {
                        VStack(alignment: .leading, spacing: Space.m) { ForEach(items) { row($0) } }
                    }
                    if let painAhead {
                        Text(verbatim: painAhead).font(.subheadline).foregroundStyle(AppTheme.secondaryText).fixedSize(horizontal: false, vertical: true)
                    }
                    RowGroup {
                        if let onExercises {
                            PlainRow(title: "See exercises", action: onExercises)
                            line
                        }
                        if let onChange {
                            PlainRow(title: "Change this day", action: onChange)
                            if !isFuture { line }
                        }
                        if !isFuture { PlainRow(title: logged ? "Change this practice" : "Log a practice", action: onPractice) }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .pageMargins()
                .padding(.top, Layout.titleTop)
                .padding(.bottom, Space.xl)
            }
        }
        .appScreen()
        .presentationDetents([.medium, .large])
    }

    private var line: some View { Rectangle().fill(AppTheme.hairline).frame(height: 1) }

    private func row(_ item: TrainingCalendar.Item) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s) {
            Image(systemName: WeekStrip.symbol(item, sport: athlete.activeSport?.sportSlug))
                .foregroundStyle(AppTheme.secondaryText)
                .frame(width: 24)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Space.xxs) {
                Text(item.title).font(.body.weight(.medium)).foregroundStyle(AppTheme.ink)
                if let detail = item.detail { Text(detail).font(.subheadline).foregroundStyle(AppTheme.secondaryText) }
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }
}
