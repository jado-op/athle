import SwiftData
import SwiftUI

/// "Tell ATHLE once. See what changes. Try it before you decide." (Project 1), as one live page: the day's workout on top, the
/// answers under it in reach of the thumb. Every tap shows at once what it does to the workout; tapping an answer again takes
/// it back. Nothing is saved before "Use this plan", and then the athlete is back where they were, with the way back there
/// (`DayChangedLine`). Tell ATHLE opens the same page with what it understood already picked (`starting`), so a
/// misunderstanding is one tap to correct.
/// Chosen from three clickable versions fed by the real planner: docs/project-one/day-change.
struct DayChangeView: View {
    let athlete: Athlete
    /// Already said somewhere else.
    var starting: [DayChange] = []
    /// Kept earlier today and open to change again: one answer can go while the others stay.
    var replacing: DayChanges.Record?
    /// After the athlete kept the new plan.
    var onKept: () -> Void = {}

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var catalogue: Catalogue?
    @State private var day = Calendar.current.startOfDay(for: .now)
    @State private var said: [DayChange] = []
    /// What was kept earlier today: it stands here already, and one Undo stays the way back for all of it.
    @State private var kept: DayChanges.Record?
    @State private var preview: DayChanges.Preview?
    /// Which answers the shown preview belongs to: the button waits for the plan the athlete is about to accept.
    @State private var shownFor: Ask?
    /// The causes are worked out after the plan itself.
    @State private var explained = false
    @State private var keeping = false
    /// The day moved while the page was open: what's shown is new.
    @State private var refreshed = false
    @State private var inputs = 0
    @State private var saves = 0
    @State private var tried = DayChanges.Tried()

    private var calendar: Calendar { .current }

    private struct Ask: Equatable {
        var said: [DayChange]
        var day: Date
        var inputs: Int
        var ready: Bool
    }

    private var ask: Ask { Ask(said: said, day: day, inputs: inputs, ready: catalogue != nil) }
    private var working: Bool { shownFor != ask }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // The workout stays in sight while the answers scroll. With large text it would fill the screen: then it scrolls too.
                if !typeSize.isAccessibilitySize { plan.pageMargins().padding(.top, Space.xs) }
                ScrollView {
                    VStack(alignment: .leading, spacing: Space.xl) {
                        if typeSize.isAccessibilitySize { plan }
                        answers
                        effects
                    }
                    .pageMargins()
                    .padding(.top, typeSize.isAccessibilitySize ? Space.xs : Space.m)
                    .padding(.bottom, Space.xxl)
                }
                .scrollIndicators(.hidden)
                // Answers and list fade out under the card and above the button instead of being cut off.
                .mask {
                    VStack(spacing: 0) {
                        LinearGradient(colors: [.clear, AppTheme.ink], startPoint: .top, endPoint: .bottom).frame(height: Space.m)
                        AppTheme.ink
                        LinearGradient(colors: [AppTheme.ink, .clear], startPoint: .top, endPoint: .bottom).frame(height: Space.l)
                    }
                }
                action
            }
            .appScreen()
            .sheetBar("What's different?", onClose: { dismiss() })
            .sensoryFeedback(Haptics.saved, trigger: saves)
            .sensoryFeedback(Haptics.pick, trigger: said)
            .onAppear(perform: open)
            .onReceive(NotificationCenter.default.publisher(for: WeeklyPlan.inputsChanged)) { _ in
                guard !keeping else { return }
                tried.forget()
                inputs += 1
            }
            .onReceive(NotificationCenter.default.publisher(for: CatalogueLoader.changed)) { _ in
                guard catalogue != nil, !keeping else { return }
                catalogue = CatalogueLoader.load(from: AppConfig.packsDirectory())
                tried.forget()
                inputs += 1
            }
            .task(id: ask) { await work(ask) }
        }
    }

    private func open() {
        guard catalogue == nil, said.isEmpty else { return }
        kept = replacing ?? DayChanges.toJoin
        said = replacing != nil ? starting : starting.reduce(kept?.changes ?? []) { DayChanges.adding($1, to: $0) }
        if starting.isEmpty, DemoData.initialSheet == "dayPreview" {
            said = [DayChange(.practice(on: false), day: .now), DayChange(.minutes(25), day: .now), DayChange(.noGym, day: .now)]
        }
        // What was just said, not a day kept earlier.
        day = (starting.isEmpty && kept == nil ? said : starting).map(\.day).min() ?? day
    }

    private func work(_ asked: Ask) async {
        guard let catalogue else {
            // After the page has opened; the plan follows (`ready`).
            self.catalogue = CatalogueLoader.load(from: AppConfig.packsDirectory())
            return
        }
        guard !keeping, shownFor != asked else { return }
        // A short breath: the tapped answer lights up first, and quick taps become one calculation.
        try? await Task.sleep(for: .milliseconds(preview == nil ? 50 : 180))
        guard !Task.isCancelled else { return }
        let whole = await DayChanges.look(asked.said, instead: kept, on: asked.day, tried: tried, athlete: athlete, catalogue: catalogue) { plan in
            show(plan, for: asked, explained: asked.said.count < 2)
        }
        guard let whole, !Task.isCancelled, !keeping else { return }
        show(whole, for: asked, explained: true)
        if !asked.said.isEmpty { AccessibilityNotification.Announcement(spokenPlan(whole)).post() }
    }

    private func show(_ plan: DayChanges.Preview, for asked: Ask, explained: Bool) {
        withAnimation(Motion.reduced ? nil : .easeOut(duration: 0.28)) {
            preview = plan
            shownFor = asked
            self.explained = explained
        }
    }

    // MARK: The workout, as it would be

    private var now: PlanSnapshot.Workout? { preview?.after.day(day)?.workout }
    private var was: PlanSnapshot.Workout? { preview?.before.day(day)?.workout }
    private var moved: Bool { preview?.differences.contains { calendar.isDate($0.day, inSameDayAs: day) } ?? false }

    private var plan: some View {
        AuraCard(.training, focus: UnitPoint(x: 0.22, y: 0.6), radius: 180) {
            VStack(alignment: .leading, spacing: Space.xxs) {
                HStack(spacing: Space.xs) {
                    Text(eyebrow)
                        .font(.footnote.weight(.medium))
                        // The top of the card is its darkest part.
                        .foregroundStyle(AppTheme.ink.opacity(0.8))
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                    if working { ProgressView().controlSize(.small).accessibilityLabel("Working it out…") }
                }
                if let missing {
                    Text(missing)
                        .font(.title3)
                        .foregroundStyle(AppTheme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                } else if let preview {
                    if let fixed = todayNote(preview) {
                        Text(fixed)
                            .font(.title3)
                            .foregroundStyle(AppTheme.ink)
                            .fixedSize(horizontal: false, vertical: true)
                    } else {
                        // Side by side: the card stays low enough that every answer fits under it on a small phone.
                        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.xxs))
                            : AnyLayout(HStackLayout(alignment: .lastTextBaseline, spacing: Space.s))
                        layout {
                            Text(dayTitle(preview))
                                .scaledFont(size: 28, weight: .regular, relativeTo: .title)
                                .foregroundStyle(AppTheme.ink)
                                .lineLimit(2)
                                .minimumScaleFactor(0.7)
                                .contentTransition(.opacity)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            if let now { BigFigure("\(now.minutes)", unit: "min", size: 56).fixedSize() }
                        }
                    }
                    // Without a workout there is nothing to measure: the pale bar alone looks like something still loading.
                    if todayNote(preview) == nil, let now {
                        PlanStrip(workout: now, before: was?.minutes, limit: minutesSaid).padding(.top, Space.xxs)
                    }
                    // What it was, or that it stays. There before anything is said too, so the card doesn't jump.
                    if let earlier = earlierLine(preview) {
                        Text(earlier)
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if let honest = tooShort(preview) ?? notPossible(preview) {
                        Text(honest)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(AppTheme.ink)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if todayNote(preview) == nil, now?.explanation?.ownIsSetAside == true {
                        Text("Your own version stays saved. This one is built to fit.")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if offersStrength(preview) {
                        Text("Strength afterwards stays optional and follows what you say here.")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if offersMovement(preview) {
                        Text("Easy movement stays there if you feel like it.")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if !preview.stillCounts.isEmpty {
                        Text(preview.stillCounts.map { AppLanguage.t($0) }.joined(separator: " · "))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(AppTheme.ink)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                } else {
                    Color.clear.frame(height: 96)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("day-change-plan")
    }

    /// A new phone without a connection has no exercises yet. Then there is no plan to compare, and none is made up: what the
    /// athlete says is kept and counts as soon as the exercises are there.
    private var missing: String? {
        guard let catalogue, !TodayEngine.isAvailable(catalogue), preview.flatMap(todayNote) == nil else { return nil }
        return tr("Your exercises aren't on this phone yet. They load with the next connection, and what you say here counts then.")
    }

    /// The time the athlete has on the day shown.
    private var minutesSaid: Int? {
        for change in said where calendar.isDate(change.day, inSameDayAs: day) {
            if case .minutes(let count) = change.what { return count }
        }
        return nil
    }

    private func dayTitle(_ preview: DayChanges.Preview) -> String { AppLanguage.t(preview.after.day(day)?.title ?? "Rest day") }

    /// The Workout tab offers a few easy minutes on a rest day. Said here too, or the two pages would disagree.
    private func offersMovement(_ preview: DayChanges.Preview) -> Bool {
        calendar.isDateInToday(day) && todayNote(preview) == nil && preview.after.day(day)?.isRest == true
            && TodayEngine.said(on: .now)?.choices.contains(.rest) != true
    }

    /// On a practice day the Workout tab offers strength afterwards, "only if you feel like it". It is no part of the plan, but
    /// it takes the same answers: without this line "No gym" would look as if it had no effect.
    private func offersStrength(_ preview: DayChanges.Preview) -> Bool {
        guard calendar.isDateInToday(day), todayNote(preview) == nil, let today = preview.after.day(day), today.workout == nil,
              today.items.contains(where: { $0.kind == .practice }), today.items.allSatisfy({ $0.kind == .practice || $0.kind == .mobility }),
              TodayEngine.said(on: .now)?.choices.contains(.rest) != true, DayStatusStore.status() == .active else { return false }
        return PlanningRules.today(athlete, sessions: athlete.sessions).decision.allowsAddedTraining
    }

    /// Something here isn't kept yet.
    private var isNew: Bool {
        guard let kept else { return !said.isEmpty }
        return Set(said.map(\.what)) != Set(kept.changes.map(\.what)) || Set(said.map(\.id)) != Set(kept.changes.map(\.id))
    }

    private var eyebrow: String {
        let name = DayChanges.dayName(day)
        return isNew ? tr("\(name) · not saved yet") : name
    }

    private func earlierLine(_ preview: DayChanges.Preview) -> String? {
        if refreshed { return tr("Your day changed while you were looking. This is the new comparison.") }
        // A fixed day has said it all, unless the days after it move.
        if todayNote(preview) != nil { return preview.differences.isEmpty ? nil : tr("Only the days ahead change.") }
        guard isNew else { return tr("Your plan as it is") }
        if said.isEmpty, preview.changesNothing { return tr("The plan stays the same without it.") }
        if preview.changesNothing {
            // Never "it fits" about a workout that is longer than the time there is.
            if let minutesSaid, let now, now.minutes > minutesSaid { return tooShort(preview) == nil ? tr("Your plan as it is") : nil }
            if notPossible(preview) != nil { return tr("Your plan as it is") }
            return tr("It already fits what you said.")
        }
        guard moved else { return tr("Only the days ahead change.") }
        // The same words the card showed before the tap: "Team practice", never "no workout" over a practice.
        guard let was else { return tr("Before: \(AppLanguage.t(preview.before.day(day)?.title ?? "Rest day"))") }
        return tr("Before: \(AppLanguage.t(was.title)), \(was.minutes) min")
    }

    /// Even the shortest useful version takes longer than the time there is: said plainly, never a plan that can't be done.
    private func tooShort(_ preview: DayChanges.Preview) -> String? {
        guard todayNote(preview) == nil, let now, let said = now.timeSaid else { return nil }
        return tr("You said \(said) minutes. The shortest useful version takes about \(now.minutes).")
    }

    /// "No legs" on a day without a gym workout (a run, easy movement before a game): said plainly, never "it already fits".
    private func notPossible(_ preview: DayChanges.Preview) -> String? {
        guard todayNote(preview) == nil, let now, now.focus == nil,
              said.contains(where: { if case .focus = $0.what { calendar.isDate($0.day, inSameDayAs: day) } else { false } }) else { return nil }
        return tr("This isn't a gym workout, so what it trains can't be picked.")
    }

    /// A day that can't move, said before the athlete wonders why.
    private func todayNote(_ preview: DayChanges.Preview) -> String? {
        guard calendar.isDateInToday(day) else { return nil }
        return switch preview.today {
        case .ahead: nil
        case .done: tr("Today's workout is done and stays as it is.")
        case .underWay: tr("The workout you started stays as it is.")
        case .held(let why): AppLanguage.t(why) + " " + tr("That stays, whatever you change here.")
        }
    }

    private func spokenPlan(_ preview: DayChanges.Preview) -> String {
        if let missing { return missing }
        let plan = todayNote(preview) ?? ([dayTitle(preview)] + (now.map { [tr("\($0.minutes) min")] } ?? [])).joined(separator: ", ")
        return [plan, earlierLine(preview), tooShort(preview) ?? notPossible(preview)].compactMap { $0 }.joined(separator: ". ")
    }

    // MARK: The answers

    private var answers: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            row { ForEach(days, id: \.self) { date in
                Button { day = date } label: { Chip(DayChanges.dayName(date), isSelected: calendar.isDate(day, inSameDayAs: date)) }
                    .buttonStyle(.pressable)
            } }
            row { ForEach(whats, id: \.self) { option($0) } }
            if !holds(.cantTrain), !minutes.isEmpty {
                VStack(alignment: .leading, spacing: Space.xs) {
                    Text("How many minutes do you have?")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.secondaryText)
                    row { ForEach(minutes, id: \.self) { option(.minutes($0), "\($0)") } }
                }
            }
            // Said about another day: named here, so nothing is accepted unseen.
            let others = said.filter { !calendar.isDate($0.day, inSameDayAs: day) }
            if !others.isEmpty {
                Text(DayChanges.facts(others))
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func row<Content: View>(@ViewBuilder _ chips: () -> Content) -> some View {
        WrapLayout(spacing: Space.xs) { chips() }
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Today, tomorrow, and any other day Tell ATHLE understood.
    private var days: [Date] {
        let near = [0, 1].compactMap { calendar.date(byAdding: .day, value: $0, to: calendar.startOfDay(for: .now)) }
        return Array(Set(near + (starting + said).map(\.day))).sorted()
    }

    private var whats: [DayChange.What] {
        let practice = said.first { change in
            if case .practice = change.what { return calendar.isDate(change.day, inSameDayAs: day) }
            return false
        }
        let kit = (said + starting).compactMap { change -> DayChange.What? in
            if case .equipment = change.what, calendar.isDate(change.day, inSameDayAs: day) { return change.what }
            return nil
        }
        // A competition is only offered when it was said: the page is about the day, the hub about the season.
        var games: [DayChange.What] = []
        for change in said + starting where change.what.isGame && calendar.isDate(change.day, inSameDayAs: day) && !games.contains(change.what) {
            games.append(change.what)
        }
        // What to train instead is offered next to what was said, so the answer ATHLE understood can be changed in place.
        let trains = (said + starting).contains { if case .focus = $0.what { calendar.isDate($0.day, inSameDayAs: day) } else { false } }
        let aboutWorkout: [DayChange.What] = (trains ? GymFocus.choices.map { .focus($0) } : []) + [.noGym, .cantTrain]
        return [practice?.what ?? .practice(on: !PracticeSchedule.hasPractice(on: day, calendar: calendar))] + games + Array(kit.prefix(1))
            + aboutWorkout.filter { !over || wasSaid($0) }
    }

    private var minutes: [Int] {
        let told = (said + starting + (kept?.changes ?? [])).compactMap { change -> Int? in
            if case .minutes(let count) = change.what, calendar.isDate(change.day, inSameDayAs: day) { return count }
            return nil
        }
        return Array(Set((over ? [] : [15, 25, 35, 45, 60]) + told)).sorted()
    }

    /// Today's workout is done or under way: only what can still make a difference is asked, and what was said stays to be taken back.
    private var over: Bool { calendar.isDateInToday(day) && DayChanges.todayIsOver(athlete) }

    private func wasSaid(_ what: DayChange.What) -> Bool {
        (said + starting + (kept?.changes ?? [])).contains { $0.what == what && calendar.isDate($0.day, inSameDayAs: day) }
    }

    private func holds(_ what: DayChange.What) -> Bool {
        said.contains { $0.what == what && calendar.isDate($0.day, inSameDayAs: day) }
    }

    private func option(_ what: DayChange.What, _ short: String? = nil) -> some View {
        let title = words(what)
        return Button { toggle(what) } label: { Chip(short ?? title, isSelected: holds(what)) }
            .buttonStyle(.pressable)
            .disabled(keeping)
            .accessibilityLabel(title)
    }

    /// The answer in the sport's own word: a ski racer has training, not practice.
    private func words(_ what: DayChange.What) -> String {
        // The button is what somebody says, the page then says what the day is.
        if what == .cantTrain { return tr("Can't train") }
        guard case .practice(let on) = what, saysTraining else { return DayChange(what, day: day).title }
        return on ? tr("There is training") : tr("Training is off")
    }

    /// The reason says the same word as the answer that was tapped.
    private func because(_ what: DayChange.What) -> String? {
        // "Day off, because it is a day off" says nothing.
        if what == .cantTrain { return nil }
        guard case .practice(let on) = what, saysTraining else { return DayChange(what, day: day).because }
        return on ? tr("Because there is training.") : tr("Because training is off.")
    }

    private var saysTraining: Bool { SportLanguage.of(athlete.activeSport?.sportSlug).practice == "training" }

    private func toggle(_ what: DayChange.What) {
        refreshed = false
        let change = DayChange(what, day: day)
        if holds(what) { said.removeAll { $0.id == change.id }; return }
        said = DayChanges.adding(change, to: said)
    }

    // MARK: What it changes, and why

    @ViewBuilder
    private var effects: some View {
        if let preview, missing == nil, isNew, !preview.differences.isEmpty {
            if explained {
                VStack(alignment: .leading, spacing: Space.s) {
                    SectionLabel("What changes")
                    ForEach(causes(preview), id: \.why) { group in
                        VStack(alignment: .leading, spacing: Space.xs) {
                            if let why = group.why {
                                Text(why)
                                    .font(.footnote.weight(.medium))
                                    .foregroundStyle(AppTheme.secondaryText)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            ForEach(group.differences) { line($0) }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(Layout.tile)
                        .background(AppTheme.tile, in: RoundedRectangle(cornerRadius: Radius.tile, style: .continuous))
                        .accessibilityElement(children: .combine)
                    }
                }
                .transition(.opacity)
            }
            if moved, let now { exercises(now, before: was) }
        }
        if let preview, missing == nil, todayNote(preview) == nil, let explanation = now?.explanation { reasons(honest(explanation)) }
    }

    private func reasons(_ explanation: PlanExplanation) -> some View {
        FoldGroup("Why this plan?") {
            VStack(alignment: .leading, spacing: Space.m) {
                ForEach(explanation.parts, id: \.question) { part in
                    VStack(alignment: .leading, spacing: Space.xxs) {
                        Text(part.question)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(AppTheme.ink)
                        Text(part.answer)
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
        .cardStyle()
    }

    /// The planner's own reasons, and what it can't know. For whoever wants to look closer; closed until then.
    private func honest(_ explanation: PlanExplanation) -> PlanExplanation {
        var open = [tr("The minutes are an estimate for sets, rest and moving between exercises. You may need more or less.")]
        if calendar.isDateInToday(day), AthleteStats.todaysCheckIn(athlete) == nil {
            open.insert(tr("You haven't checked in today, so this plan doesn't know how you feel."), at: 0)
        }
        var out = explanation
        out.parts.append(.init(question: "What isn't certain?", answer: open.joined(separator: " ")))
        return out
    }

    private struct Effect {
        var why: String?
        var differences: [PlanDifference]
    }

    /// The differences under the answer that made them.
    private func causes(_ preview: DayChanges.Preview) -> [Effect] {
        var out: [Effect] = []
        for difference in preview.differences {
            let why = cause(difference)
            if let index = out.firstIndex(where: { $0.why == why }) { out[index].differences.append(difference) }
            else { out.append(Effect(why: why, differences: [difference])) }
        }
        return out
    }

    private func line(_ difference: PlanDifference) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(label(difference))
                .font(.footnote)
                .foregroundStyle(AppTheme.secondaryText)
            // Old and new on one line; large text puts them under each other.
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: Space.xs) { values(difference) }
                VStack(alignment: .leading, spacing: Space.xxs) { values(difference) }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken(difference))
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

    private func spoken(_ difference: PlanDifference) -> String {
        let before = difference.before.map { AppLanguage.t($0) } ?? String(), after = difference.after.map { AppLanguage.t($0) } ?? String()
        return AppLanguage.t(label(difference)) + ". " + (difference.before == nil ? after : tr("from \(before) to \(after)"))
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
        // The day asked about in the page's own word ("Today"), the others by their name.
        case .otherDay: calendar.isDate(difference.day, inSameDayAs: day) ? DayChanges.dayName(day) : difference.day.formatted(.dateTime.weekday(.wide))
        }
    }

    private func cause(_ difference: PlanDifference) -> String? {
        switch difference.cause {
        case .because(let change): because(change.what)
        case .together: tr("Because of these together.")
        case .takenBack: tr("Because the earlier change is gone.")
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

    // MARK: The one action

    private var action: some View {
        Button { Task { await keep() } } label: {
            HeroCTALabel(said.isEmpty && kept != nil ? "Take it back" : (missing != nil || preview?.changesNothing == true) && !said.isEmpty && !working ? "Remember it" : "Use this plan")
        }
        .buttonStyle(.primary)
        .disabled(!isNew || working || keeping)
        .accessibilityIdentifier("day-change-keep")
        .padding(.horizontal, Layout.page)
        .padding(.top, Space.s)
        .padding(.bottom, Layout.actionBottom)
    }

    private func keep() async {
        guard let preview, let catalogue, !working, !keeping else { return }
        keeping = true
        switch await DayChanges.confirm(preview, athlete: athlete, catalogue: catalogue) {
        case .kept:
            saves += 1
            AccessibilityNotification.Announcement(tr("Your plan is changed.")).post()
            onKept()
            dismiss()
        case .stale(let new):
            tried.forget()
            keeping = false
            refreshed = true
            show(new, for: ask, explained: true)
            AccessibilityNotification.Announcement(tr("Your day changed while you were looking. This is the new comparison.")).post()
        }
    }
}

/// The workout as time: one block per exercise as long as it takes, the plan before it as a pale bar behind, and a mark at the
/// time the athlete has. On a change the blocks that stay glide, the others leave and arrive.
/// Chosen from three versions: docs/project-one/signature.
private struct PlanStrip: View {
    let workout: PlanSnapshot.Workout
    var before: Int?
    var limit: Int?

    var body: some View {
        let parts = workout.timeline
        let longest = Double(max(workout.minutes, before ?? 0, limit ?? 0, 1))
        VStack(spacing: Space.xxs) {
            // The place is kept, so the card doesn't jump when a time is picked.
            Text(verbatim: " ")
                .font(.caption.weight(.semibold))
                .frame(maxWidth: .infinity)
                .overlay { GeometryReader { space in
                    if let limit {
                        let x = space.size.width * Double(limit) / longest, end = x > space.size.width / 2
                        Text(tr("\(limit) min"))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(AppTheme.ink)
                            .fixedSize()
                            .frame(width: end ? x : nil, alignment: .trailing)
                            .offset(x: end ? 0 : x)
                            .transition(.opacity)
                    }
                } }
            GeometryReader { space in
                let minute = space.size.width / longest
                ZStack(alignment: .topLeading) {
                    if let before {
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(AppTheme.ink.opacity(0.14))
                            .frame(width: Double(before) * minute, height: 14)
                            .offset(y: 3)
                    }
                    ForEach(parts, id: \.exercise.slug) { part in
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(AppTheme.ink.opacity(part.exercise.counts ? 1 : 0.5))
                            .frame(width: max(2, part.minutes * minute - 2), height: 14)
                            .offset(x: part.start * minute, y: 3)
                            .transition(.opacity)
                    }
                    if let limit {
                        Capsule().fill(AppTheme.ink)
                            .frame(width: 2, height: 20)
                            .offset(x: max(0, min(space.size.width - 2, Double(limit) * minute - 1)))
                            .transition(.opacity)
                    }
                }
            }
            .frame(height: 20)
        }
        // The title, the minutes and the line under it say the same in words.
        .accessibilityHidden(true)
    }
}

/// "Changed today: practice is off · 25 minutes · no gym" with Undo, over the workout it changed. There from the moment the
/// athlete keeps a plan until the day ends, after a restart too.
/// What the athlete's own calendar changed about today stands there as well ("Practice at 4:00 PM is off today"), until it is closed.
/// Hidden while the athlete is sick, paused or has pain that stops training: those pages say what counts (`DayChanges.staysClosed`).
struct DayChangedLine: View {
    let athlete: Athlete
    /// The day as the page around it reads it, so both hide and show together.
    var facts: DayFacts?
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var record = DayChanges.last
    /// What an undo did, in one line.
    @State private var undone: String?
    @State private var undos = 0
    @State private var changing: DayChanges.Record?
    @State private var fromCalendar: [String] = []

    var body: some View {
        // The stack is always there, so the line can appear on a page that was already open.
        VStack(alignment: .leading, spacing: 0) { content }
            .frame(maxWidth: .infinity, alignment: .leading)
            .onReceive(NotificationCenter.default.publisher(for: WeeklyPlan.inputsChanged)) { _ in
                readCalendar()
                let last = DayChanges.last
                guard last != record else { return }
                withAnimation(Motion.reduced ? nil : .easeOut(duration: 0.25)) {
                    if last != nil { undone = nil }
                    record = last
                }
            }
            // Closed on the other page.
            .onReceive(NotificationCenter.default.publisher(for: CalendarSync.todayWasSeen)) { _ in readCalendar() }
            .onAppear { fromCalendar = calendarLines }
            .sensoryFeedback(Haptics.saved, trigger: undos)
            .sheet(item: $changing) { DayChangeView(athlete: athlete, starting: $0.changes, replacing: $0) }
    }

    @ViewBuilder
    private var content: some View {
        if record != nil || undone != nil || !fromCalendar.isEmpty, !(facts?.isHeld ?? DayChanges.staysClosed) {
            VStack(alignment: .leading, spacing: Space.xs) {
                if !fromCalendar.isEmpty { calendarRow }
                if let undone {
                    Text(undone)
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if let record {
                    // Beside the words, not under them: on a small phone the tab bar would cover it.
                    let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.xs))
                        : AnyLayout(HStackLayout(alignment: .center, spacing: Space.s))
                    layout {
                        // The words open the page again: one answer can be taken back while the others stay.
                        Button { changing = record } label: {
                            VStack(alignment: .leading, spacing: Space.xxs) {
                                HStack(spacing: Space.xxs) {
                                    Text("Changed today")
                                    Image(systemName: "pencil").accessibilityHidden(true)
                                }
                                .font(.footnote.weight(.medium))
                                .foregroundStyle(AppTheme.secondaryText)
                                Text(DayChanges.facts(record))
                                    .font(.subheadline)
                                    .foregroundStyle(AppTheme.ink)
                                    .multilineTextAlignment(.leading)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.pressable)
                        .accessibilityIdentifier("day-change-edit")
                        .accessibilityHint("Change or take back one of these")
                        Button { undo(record) } label: {
                            Label("Undo", systemImage: "arrow.uturn.backward")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(AppTheme.ink)
                                .fixedSize()
                                .frame(minHeight: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.pressable)
                        .accessibilityIdentifier("day-change-undo")
                        .accessibilityHint("Your plan goes back to what it was")
                    }
                }
            }
            .padding(.horizontal, Layout.tile)
            .padding(.bottom, Space.s)
            .transition(.opacity)
        }
    }

    private var calendarRow: some View {
        HStack(alignment: .top, spacing: Space.s) {
            VStack(alignment: .leading, spacing: Space.xxs) {
                Text("From your calendar")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(AppTheme.secondaryText)
                ForEach(fromCalendar, id: \.self) { line in
                    Text(verbatim: line)
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("day-change-calendar")
            NoticeCloseButton(accessibilityLabel: "Close") { CalendarSync.todaySeen() }
                .accessibilityIdentifier("day-change-calendar-close")
        }
    }

    /// Only on Home and the Workout page, not in Tell.
    private var calendarLines: [String] {
        guard facts != nil else { return [] }
        let sport = athlete.activeSport
        return CalendarSync.todayLines(athlete: athlete, words: SportLanguage.of(sport?.sportSlug, format: sport?.formatSlug))
    }

    private func readCalendar() {
        let lines = calendarLines
        guard lines != fromCalendar else { return }
        withAnimation(Motion.reduced ? nil : .easeOut(duration: 0.25)) { fromCalendar = lines }
    }

    private func undo(_ record: DayChanges.Record) {
        let words = DayChanges.undo(record, athlete: athlete) ? tr("Taken back. Your plan is as it was.")
            : tr("Taken back, except what you changed again since.")
        undos += 1
        withAnimation(Motion.reduced ? nil : .easeOut(duration: 0.25)) {
            undone = words
            self.record = DayChanges.last
        }
        AccessibilityNotification.Announcement(words).post()
    }
}
