import SwiftData
import SwiftUI

/// "Tell ATHLE once. See what changes. Try it before you decide." (Project 1): what's different about a day, what that
/// really does to the plan, and only then the athlete's yes. The first page can be skipped (`starting`): Tell ATHLE opens
/// the second one with what it understood.
struct DayChangeView: View {
    let athlete: Athlete
    /// Already said somewhere else: straight to what it would change.
    var starting: [DayChange] = []
    /// After the athlete kept the new plan.
    var onKept: () -> Void = {}

    @Environment(\.dismiss) private var dismiss
    @State private var catalogue = Catalogue()
    @State private var day = Calendar.current.startOfDay(for: .now)
    @State private var picked: [DayChange.What] = []
    @State private var preview: DayChanges.Preview?
    @State private var working = false
    /// The day moved while the preview was open: what's shown is new.
    @State private var refreshed = false
    @State private var kept = false
    @State private var earlier: DayChanges.Record?
    /// What an undo did, in one line.
    @State private var undone: String?
    @State private var saves = 0

    private var calendar: Calendar { .current }
    private static let top = "top"

    var body: some View {
        NavigationStack {
            ScrollViewReader { scroll in
                ScrollView {
                    VStack(alignment: .leading, spacing: Space.xl) {
                        if kept, let preview { done(preview) }
                        else if let preview { result(preview) }
                        else if starting.isEmpty { question }
                        else { ProgressView().frame(maxWidth: .infinity, minHeight: 200) }
                    }
                    .pageMargins()
                    .padding(.top, Layout.titleTop)
                    .padding(.bottom, Space.xxl)
                    .animation(Motion.reduced ? nil : .easeOut(duration: 0.25), value: preview)
                    .animation(Motion.reduced ? nil : .easeOut(duration: 0.25), value: kept)
                    .id(Self.top)
                }
                // Each page starts at its first line: kept or taken back must be read, not left above the screen.
                .onChange(of: preview) { scroll.scrollTo(Self.top, anchor: .top) }
                .onChange(of: kept) { scroll.scrollTo(Self.top, anchor: .top) }
                .onChange(of: undone) { scroll.scrollTo(Self.top, anchor: .top) }
            }
            .scrollIndicators(.hidden)
            .safeAreaInset(edge: .bottom, spacing: 0) { actions }
            .appScreen()
            .sheetBar(preview == nil && starting.isEmpty ? nil : "What's different?", onClose: { dismiss() })
            .sensoryFeedback(Haptics.saved, trigger: saves)
            .task {
                catalogue = CatalogueLoader.load(from: AppConfig.packsDirectory())
                earlier = DayChanges.last
                if !starting.isEmpty { await look(starting) }
                else if DemoData.initialSheet == "dayPreview" { await look([DayChange(.practice(on: false), day: .now), DayChange(.minutes(25), day: .now), DayChange(.noGym, day: .now)]) }
            }
        }
    }

    // MARK: 1 · What's different

    @ViewBuilder
    private var question: some View {
        QuestionTitle("What's different?", hint: "Say it once. You see what changes before anything is saved.")
        if let undone {
            Text(undone)
                .font(.subheadline)
                .foregroundStyle(AppTheme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        } else if let earlier {
            VStack(alignment: .leading, spacing: Space.s) {
                Text(tr("Changed earlier: \(facts(earlier.changes))"))
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                Button { undo(earlier) } label: {
                    Label("Undo", systemImage: "arrow.uturn.backward")
                        .font(.subheadline.weight(.semibold))
                        .frame(minHeight: 44)
                }
                .buttonStyle(.secondary)
            }
        }
        group("Day") {
            ForEach([0, 1], id: \.self) { offset in
                let date = calendar.startOfDay(for: calendar.date(byAdding: .day, value: offset, to: .now) ?? .now)
                chip(offset == 0 ? "Today" : "Tomorrow", on: calendar.isDate(day, inSameDayAs: date)) {
                    day = date
                    picked = []
                }
            }
        }
        group("What") {
            let practice = PracticeSchedule.hasPractice(on: day, calendar: calendar)
            option(.practice(on: !practice))
            option(.noGym)
            option(.cantTrain)
        }
        if !picked.contains(.cantTrain) {
            group("How much time do you have?") {
                ForEach([15, 25, 35, 45, 60], id: \.self) { option(.minutes($0)) }
            }
        }
    }

    private func group<Content: View>(_ title: String, @ViewBuilder _ chips: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: Space.s) {
            SectionLabel(title)
            WrapLayout(spacing: Space.xs) { chips() }
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func option(_ what: DayChange.What) -> some View {
        chip(DayChange(what, day: day).title, on: picked.contains(what)) { toggle(what) }
    }

    private func chip(_ title: String, on: Bool, _ action: @escaping () -> Void) -> some View {
        Button(action: action) { Chip(title, isSelected: on) }
            .buttonStyle(.pressable)
            .sensoryFeedback(Haptics.pick, trigger: on)
    }

    private func toggle(_ what: DayChange.What) {
        if picked.contains(what) { picked.removeAll { $0 == what }; return }
        // Can't train says it all; every other answer means there is something to plan.
        if what == .cantTrain { picked = picked.filter { if case .practice = $0 { true } else { false } } } else { picked.removeAll { $0 == .cantTrain } }
        let id = DayChange(what, day: day).id
        picked.removeAll { DayChange($0, day: day).id == id }
        picked.append(what)
    }

    // MARK: 2 · What would change

    @ViewBuilder
    private func result(_ preview: DayChanges.Preview) -> some View {
        VStack(alignment: .leading, spacing: Space.m) {
            Headline(headline(preview), size: 30)
            if refreshed {
                Text("Your day changed while you were looking. This is the new comparison.")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        VStack(alignment: .leading, spacing: Space.s) {
            SectionLabel("You said")
            Text(facts(preview.changes))
                .font(.body)
                .foregroundStyle(AppTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
        if let note = todayNote(preview) {
            Text(note)
                .font(.body)
                .foregroundStyle(AppTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
        if !preview.differences.isEmpty {
            VStack(alignment: .leading, spacing: Space.s) {
                SectionLabel("What would change")
                VStack(spacing: Space.xs) {
                    ForEach(preview.differences) { row($0, several: preview.changes.count > 1) }
                }
            }
        }
        ForEach(preview.about, id: \.self) { date in
            if preview.differences.contains(where: { $0.day == date }), let workout = preview.after.day(date)?.workout {
                exercises(workout, before: preview.before.day(date)?.workout)
            }
        }
        if !preview.stillCounts.isEmpty {
            VStack(alignment: .leading, spacing: Space.s) {
                SectionLabel("Still counts")
                ForEach(preview.stillCounts, id: \.self) { rule in
                    Text(rule)
                        .font(.body)
                        .foregroundStyle(AppTheme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private func headline(_ preview: DayChanges.Preview) -> [Headline.Part] {
        if preview.changesNothing { return [.strong(tr("Your plan stays the same.")), .soft(" " + tr("It already fits what you said."))] }
        let about = Set(preview.about)
        if !preview.differences.contains(where: { about.contains($0.day) }) {
            return [.strong(tr("Only the days ahead change.")), .soft(" " + tr("Nothing is saved yet."))]
        }
        guard preview.about.count == 1, let date = preview.about.first else {
            return [.strong(tr("Your plan would change.")), .soft(" " + tr("Nothing is saved yet."))]
        }
        if let workout = preview.after.day(date)?.workout {
            return [.strong(AppLanguage.t(workout.title) + ", " + tr("\(workout.minutes) min") + "."), .soft(" " + tr("Nothing is saved yet."))]
        }
        return [.strong(tr("No workout that day.")), .soft(" " + tr("Nothing is saved yet."))]
    }

    /// A day that can't move, said before the athlete wonders why.
    private func todayNote(_ preview: DayChanges.Preview) -> String? {
        guard preview.about.contains(where: { calendar.isDateInToday($0) }) else { return nil }
        return switch preview.today {
        case .ahead: nil
        case .done: tr("Today's workout is done and stays as it is.")
        case .underWay: tr("The workout you started stays as it is.")
        case .held(let why): AppLanguage.t(why) + " " + tr("That stays, whatever you change here.")
        }
    }

    private func row(_ difference: PlanDifference, several: Bool) -> some View {
        VStack(alignment: .leading, spacing: Space.xxs) {
            Text(label(difference))
                .font(.footnote.weight(.medium))
                .foregroundStyle(AppTheme.secondaryText)
            // Old and new on one line; large text puts them under each other.
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: Space.xs) { values(difference) }
                VStack(alignment: .leading, spacing: Space.xxs) { values(difference) }
            }
            if several, let why = cause(difference) {
                Text(why)
                    .font(.footnote)
                    .foregroundStyle(AppTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Layout.tile)
        .background(AppTheme.tile, in: RoundedRectangle(cornerRadius: Radius.tile, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken(difference, several: several))
    }

    @ViewBuilder
    private func values(_ difference: PlanDifference) -> some View {
        if let before = difference.before {
            Text(before)
                .font(.body)
                .foregroundStyle(AppTheme.secondaryText)
            Image(systemName: "arrow.right")
                .font(.footnote.weight(.medium))
                .foregroundStyle(AppTheme.quietText)
        }
        if let after = difference.after {
            Text(after)
                .font(.body.weight(.semibold))
                .foregroundStyle(AppTheme.ink)
        }
    }

    private func spoken(_ difference: PlanDifference, several: Bool) -> String {
        let before = difference.before.map { AppLanguage.t($0) } ?? String(), after = difference.after.map { AppLanguage.t($0) } ?? String()
        let change = difference.before == nil ? after : tr("from \(before) to \(after)")
        return [AppLanguage.t(label(difference)), change, several ? cause(difference) : nil].compactMap { $0 }.joined(separator: ". ")
    }

    private func label(_ difference: PlanDifference) -> String {
        switch difference.kind {
        case .workout: "Workout"
        case .minutes: "Length"
        case .equipment: "Equipment"
        case .exercises: "Exercises"
        case .sets: "Sets"
        case .amounts: "Reps"
        case .legs: "Legs"
        case .otherDay: difference.day.formatted(.dateTime.weekday(.wide))
        }
    }

    private func cause(_ difference: PlanDifference) -> String? {
        switch difference.cause {
        case .because(let change): change.because
        case .together: tr("Because of these together.")
        case nil: nil
        }
    }

    /// The new workout, exercise by exercise, and what went.
    private func exercises(_ workout: PlanSnapshot.Workout, before: PlanSnapshot.Workout?) -> some View {
        let was = Dictionary((before?.exercises ?? []).map { ($0.slug, $0) }, uniquingKeysWith: { first, _ in first })
        let now = Set(workout.exercises.map(\.slug))
        let gone = (before?.exercises ?? []).filter { $0.counts && !now.contains($0.slug) }.map { AppLanguage.t($0.name) }
        // Easy movement is all warm-up blocks: then those are the workout.
        let shown = workout.working.isEmpty ? workout.exercises : workout.working
        return VStack(alignment: .leading, spacing: Space.s) {
            SectionLabel("The new workout")
            VStack(spacing: 0) {
                ForEach(shown) { exercise in
                    HStack(alignment: .firstTextBaseline, spacing: Space.s) {
                        VStack(alignment: .leading, spacing: Space.xxs) {
                            Text(exercise.name)
                                .font(.body)
                                .foregroundStyle(AppTheme.ink)
                                .fixedSize(horizontal: false, vertical: true)
                            if before != nil, was[exercise.slug] == nil {
                                Text("New")
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(AppTheme.secondaryText)
                            }
                        }
                        Spacer(minLength: Space.xs)
                        Text(exercise.amount)
                            .font(.body)
                            .monospacedDigit()
                            .foregroundStyle(AppTheme.secondaryText)
                    }
                    .padding(.vertical, Space.s)
                    .accessibilityElement(children: .combine)
                }
            }
            if !gone.isEmpty {
                Text(tr("Left out: \(PlanExplanation.list(gone))"))
                    .font(.footnote)
                    .foregroundStyle(AppTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    // MARK: 3 · Kept

    @ViewBuilder
    private func done(_ preview: DayChanges.Preview) -> some View {
        Headline(preview.changesNothing ? [.strong(tr("Noted.")), .soft(" " + tr("Your plan stays the same."))]
                 : [.strong(tr("Your plan is changed.")), .soft(" " + tr("Every screen shows the new one."))], size: 30)
        if !preview.differences.isEmpty {
            VStack(spacing: Space.xs) {
                ForEach(preview.differences) { row($0, several: preview.changes.count > 1) }
            }
        }
        Text("You can take this back until the end of the day.")
            .font(.footnote)
            .foregroundStyle(AppTheme.quietText)
            .fixedSize(horizontal: false, vertical: true)
    }

    // MARK: Actions, in reach of the thumb

    private var actions: some View {
        VStack(spacing: Space.xs) {
            if kept {
                Button { dismiss() } label: { HeroCTALabel("Done") }
                    .buttonStyle(.primary)
                if let earlier {
                    quiet("Undo") { undo(earlier) }
                }
            } else if let preview {
                Button { Task { await keep(preview) } } label: { HeroCTALabel(preview.changesNothing ? "Remember it" : "Use this plan") }
                    .buttonStyle(.primary)
                    .disabled(working)
                    .accessibilityIdentifier("day-change-keep")
                quiet("Keep my plan") {
                    // Nothing was saved, so there is nothing to put back.
                    if starting.isEmpty { self.preview = nil; refreshed = false } else { dismiss() }
                }
            } else if starting.isEmpty {
                Button { Task { await look(picked.map { DayChange($0, day: day) }) } } label: { HeroCTALabel(working ? "Working it out…" : "See what changes") }
                    .buttonStyle(.primary)
                    .disabled(picked.isEmpty || working)
                    .accessibilityIdentifier("day-change-look")
            }
        }
        .padding(.horizontal, Layout.page)
        .padding(.top, Space.s)
        .padding(.bottom, Layout.actionBottom)
        // Solid: the list scrolls away under it, it doesn't show through the buttons.
        .background(AppTheme.background)
    }

    private func quiet(_ title: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(AppTheme.ink)
                .frame(maxWidth: .infinity, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.pressable)
        .disabled(working)
    }

    private func look(_ changes: [DayChange]) async {
        guard !changes.isEmpty, !working else { return }
        working = true
        undone = nil
        // One frame for the button to answer before the planner works.
        try? await Task.sleep(for: .milliseconds(50))
        preview = await DayChanges.preview(changes, athlete: athlete, catalogue: catalogue)
        refreshed = false
        working = false
    }

    private func keep(_ shown: DayChanges.Preview) async {
        guard !working else { return }
        working = true
        switch await DayChanges.confirm(shown, athlete: athlete, catalogue: catalogue) {
        case .kept:
            earlier = DayChanges.last
            kept = true
            saves += 1
            onKept()
        case .stale(let new):
            preview = new
            refreshed = true
        }
        working = false
    }

    private func undo(_ record: DayChanges.Record) {
        undone = DayChanges.undo(record, athlete: athlete) ? tr("Taken back. Your plan is as it was.")
            : tr("Taken back, except what you changed again since.")
        saves += 1
        earlier = DayChanges.last
        if starting.isEmpty {
            kept = false
            preview = nil
            picked = []
        } else {
            dismiss()
        }
    }

    /// "Practice is off · 25 minutes · No gym", with the day when it isn't today.
    private func facts(_ changes: [DayChange]) -> String {
        let days = Array(Set(changes.map(\.day))).sorted()
        return days.map { date in
            let words = changes.filter { $0.day == date }.map(\.title).joined(separator: " · ")
            if calendar.isDateInToday(date) { return words }
            return (calendar.isDateInTomorrow(date) ? AppLanguage.t("Tomorrow") : date.formatted(.dateTime.weekday(.wide))) + ": " + words
        }
        .joined(separator: "\n")
    }
}
