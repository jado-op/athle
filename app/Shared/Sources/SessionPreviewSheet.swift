import SwiftUI

/// `GeneratedSession` isn't Identifiable; this wraps one for `.sheet(item:)`.
struct PreviewBox: Identifiable {
    let id = UUID()
    let session: GeneratedSession
    var kind: WorkoutKind? = nil
    /// Where the workout comes from, so a change can be kept: a planned workout…
    var slot: PlanSlot? = nil
    /// …or one of the athlete's own.
    var myWorkoutID: UUID? = nil
    /// Opened from Home's today card: the preview grows out of that card (motion plan 1).
    var fromTodayCard = false
    /// "From your coach, Eagles U16", and the coach's own note in full.
    var coach: String? = nil
    var coachNote: String? = nil
}

/// "See exercises" (#40, canon 3.2): what you do, what you need, Start always in sight. A change counts for today; keeping
/// it for every week is its own tap (F088).
struct SessionPreviewSheet: View {
    let catalogue: Catalogue
    /// Starts the workout as shown (with the athlete's edits, when they made any).
    let onStart: (GeneratedSession) -> Void
    /// Where a planned workout comes back every week; nil: a change can only be for today.
    let slot: PlanSlot?
    let coach: String?
    let coachNote: String?
    /// One of the athlete's own workouts is edited and shared on its own page.
    var onEdit: (() -> Void)? = nil
    var onShare: (() -> Void)? = nil

    /// What is shown, with today's changes.
    @State private var session: GeneratedSession
    /// The workout as ATHLE made it, its editable copy, and the copy with the changes.
    @State private var base: GeneratedSession
    @State private var original: CustomWorkout
    @State private var draft: CustomWorkout?
    @State private var changeLine: String?
    @State private var page: Page?
    @State private var detailItem: CatalogueItem?
    @State private var askKeep = false
    @State private var choosingLength = false
    @State private var isToday = false
    @State private var isTodaysPick = false
    @State private var isYours = false
    @State private var kept = 0
    @State private var full: FullVersion?
    @State private var switchable = false
    @State private var lastTime: [String: String] = [:]
    @State private var adaptation = Adaptation(known: false)
    @State private var usedGym = true
    @State private var allNeeds = false
    @AppStorage(FirstGymVisitPage.readKey) private var firstGymRead = false
    /// The first two changes after this version show "Keep this workout" first, to whoever changed workouts for good before.
    @AppStorage("ui.keepWorkoutShown") private var keepShown = 0
    @Environment(\.dismiss) private var dismiss
    @Environment(\.workoutContext) private var context
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private enum Page: String, Identifiable {
        case why, edit, gym, firstGym, share
        var id: String { rawValue }
    }

    init(session: GeneratedSession, catalogue: Catalogue, slot: PlanSlot? = nil, coach: String? = nil, coachNote: String? = nil,
         onEdit: (() -> Void)? = nil, onShare: (() -> Void)? = nil, onStart: @escaping (GeneratedSession) -> Void) {
        _session = State(initialValue: session)
        _base = State(initialValue: session)
        _original = State(initialValue: CustomWorkout(session: session))
        self.catalogue = catalogue
        self.slot = slot
        self.coach = coach
        self.coachNote = coachNote
        self.onEdit = onEdit
        self.onShare = onShare
        self.onStart = onStart
    }

    private var athlete: Athlete? { context?.athlete }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.l) {
                    VStack(alignment: .leading, spacing: Space.s) {
                        Text(session.title)
                            .scaledFont(size: 32, weight: .regular, relativeTo: .largeTitle)
                            .tracking(-0.6)
                            .foregroundStyle(AppTheme.ink)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityAddTraits(.isHeader)
                        lines
                    }
                    needs
                    WorkoutPartsList(session: session, catalogue: catalogue, lastTime: lastTime) { detailItem = $0 }
                    if adaptation.newToWorkouts, let sentence = PreviewWords.setsSentence(session.items) {
                        Text(verbatim: sentence)
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    RowGroup {
                        PlainRow(title: "Edit exercises") { if let onEdit { onEdit() } else { page = .edit } }
                    }
                }
                .pageMargins()
                .padding(.top, Space.s)
                .padding(.bottom, Space.xl)
            }
            .appScreen()
            .sheetBar(onClose: { dismiss() }) { more }
            .safeAreaInset(edge: .bottom, spacing: 0) { foot }
            .task { read() }
            .sheet(item: $detailItem) { item in
                NavigationStack { ItemDetailView(item: item, closes: true) }
            }
            .sheet(item: $page) { page in pageView(page) }
            .confirmationDialog("Keep the whole workout like this?", isPresented: $askKeep, titleVisibility: .visible) {
                Button("Keep it") { keep() }
                Button("Just today", role: .cancel) {}
            } message: {
                Text("ATHLE stops changing its exercises. What hurts still stays out.")
            }
            .sensoryFeedback(Haptics.saved, trigger: kept)
        }
    }

    // MARK: The top

    private var lines: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: Space.s) {
                Text(verbatim: PreviewWords.size(minutes: session.estimatedMinutes, items: session.items))
                    .font(.body.monospacedDigit())
                    .foregroundStyle(AppTheme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: Space.xs)
                if canChange {
                    Button {
                        if isGym { page = .gym } else {
                            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) { choosingLength.toggle() }
                        }
                    } label: {
                        HStack(spacing: Space.xxs) {
                            Text("Change")
                            Image(systemName: "chevron.right").font(.footnote.weight(.medium)).accessibilityHidden(true)
                        }
                        .font(.body)
                        .foregroundStyle(AppTheme.secondaryText)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.pressable)
                    .accessibilityHint(AppLanguage.t(isGym ? "What you train and how long" : "How long"))
                }
            }
            .frame(minHeight: 44)
            if choosingLength { lengths.padding(.bottom, Space.s) }
            // Pain and easing back never fold; a coach's note stands beside them.
            if let pain = painLine { quiet(pain) }
            if let easing = easingLine { quiet(easing) }
            if let coach { quiet(coach) }
            if let coachNote, !coachNote.isEmpty { quiet(coachNote, own: true) }
            if isYours, draft == nil {
                HStack(spacing: Space.s) {
                    quiet(AppLanguage.t("Your version."))
                    Button("Undo changes") { reset() }
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(AppTheme.ink)
                        .frame(minHeight: 44)
                        .buttonStyle(.pressable)
                }
            } else if coach == nil, painLine == nil, easingLine == nil, let reason = session.explanation?.today?.first {
                reasonLine(reason)
            }
            if session.explanation != nil {
                Button { page = .why } label: {
                    HStack(spacing: Space.xs) {
                        Text("Why this one?")
                        Image(systemName: "chevron.right").font(.footnote.weight(.medium)).accessibilityHidden(true)
                    }
                    .font(.body)
                    .foregroundStyle(AppTheme.secondaryText)
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.pressable)
                .accessibilityIdentifier("preview.why")
            }
        }
    }

    /// One line, only when it is true. Read from the athlete's own data: its arrow opens the page of that value (F095, K4).
    @ViewBuilder
    private func reasonLine(_ reason: PlanExplanation.ReasonLine) -> some View {
        if reason.page != nil, reason.page != .checkIn {
            Button { openBody() } label: {
                HStack(alignment: .firstTextBaseline, spacing: Space.xs) {
                    Text(reason.line).multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                    Image(systemName: "chevron.right").font(.footnote.weight(.medium)).accessibilityHidden(true)
                }
                .font(.body)
                .foregroundStyle(AppTheme.ink)
                .frame(minHeight: 44, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.pressable)
            .accessibilityHint(AppLanguage.t("Shows what it was read from"))
        } else {
            quiet(AppLanguage.t(reason.line))
        }
    }

    /// `own`: somebody's own words, never looked up.
    private func quiet(_ text: String, own: Bool = false) -> some View {
        Text(verbatim: own ? "“\(text)”" : text)
            .font(.body)
            .foregroundStyle(own ? AppTheme.secondaryText : AppTheme.ink)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, Space.xxs)
    }

    private var painLine: String? {
        guard isToday else { return nil }
        let hurting = TodaysPain.areas()
        guard !hurting.isEmpty else { return nil }
        return tr("Leaves out what hurts: \(PainNames.list(PainArea.allCases.filter(hurting.contains)))")
    }

    private var easingLine: String? {
        guard isToday else { return nil }
        let hurting = TodaysPain.areas()
        // The place that came back last is the one that limits today.
        guard let (area, day) = PainFollowUp.returning().filter({ !hurting.contains($0.key) }).min(by: { ($0.value, $0.key.rawValue) < ($1.value, $1.key.rawValue) })
        else { return nil }
        let place = AppLanguage.t(area.title)
        return day >= 8 ? tr("Easing back in: \(place), day \(day) of 10. Normal work, no more weight yet.")
            : tr("Easing back in: \(place), day \(day) of 10. Light work only.")
    }

    // MARK: How long

    private var isGym: Bool { session.decision?.sessionType == .gymDevelopment }
    /// ATHLE's own workout for today can be made shorter or something else; a changed, coach's or own workout stays as it is.
    private var canChange: Bool { isToday && coach == nil && onEdit == nil && draft == nil && !isYours && session.decision != nil && athlete != nil }

    /// "20 min" appears with its simulation (`ChangeToday.lengths`).
    private var lengths: some View {
        let told = AthleteContextStore.signals(on: .now).minutes
        return FitRow(spacing: Space.xs) {
            ForEach(ChangeToday.lengths, id: \.self) { minutes in
                ChoicePill(title: tr("\(minutes) min"), isSelected: told == minutes) { setTime(minutes) }
            }
            ChoicePill(title: "As planned", isSelected: told == nil) { setTime(nil) }
        }
    }

    /// The time the athlete has today, told once, as everywhere (`AthleteContextStore`).
    private func setTime(_ minutes: Int?) {
        let today = Calendar.current.startOfDay(for: .now)
        for event in AthleteContextStore.all where event.kind == .time && event.status == .open
            && Calendar.current.startOfDay(for: event.until ?? event.from) >= today && Calendar.current.startOfDay(for: event.from) <= today {
            AthleteContextStore.remove(event.id)
        }
        if let minutes {
            AthleteContextStore.add(AthleteContextEvent(from: today, until: today, kind: .time, source: .tellATHLE,
                                                        reported: [tr("Only \(minutes) min today")], minutes: minutes))
        }
        rebuilt()
    }

    // MARK: You need

    private static let gymOnly: Set<String> = ["barbell", "rack", "trap-bar", "cable-machine", "lat-pulldown", "leg-curl-machine", "landmine",
                                               "reverse-hyper", "bumper-plates"]
    private var tags: [[String]] { session.items.map { catalogue.item($0.itemSlug)?.equipment ?? [] } }
    private var needed: [String] { PreviewWords.needs(tags, names: LiveWords.equipment) }
    private var isRightHere: Bool { session.decision?.starts(.rightHere) ?? false }

    private var needs: some View {
        VStack(alignment: .leading, spacing: Space.xxs) {
            if needed.isEmpty {
                Text("No equipment").font(.body).foregroundStyle(AppTheme.ink)
            } else {
                Text("You need")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(AppTheme.secondaryText)
                Text(verbatim: (allNeeds || needed.count <= 4 ? needed : Array(needed.prefix(3))).map { NowCard.sentence(AppLanguage.t($0)) }.joined(separator: " · "))
                    .font(.body)
                    .foregroundStyle(AppTheme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                if needed.count > 4, !allNeeds {
                    link(tr("and \(needed.count - 3) more")) { allNeeds = true }
                }
            }
            if !firstGymRead, !usedGym, !adaptation.trainsRegularly, adaptation.known, tags.contains(where: { !Self.gymOnly.isDisjoint(with: $0) }) {
                link(tr("First time in a gym? · 1 min")) { page = .firstGym }
            }
            if canChange, isTodaysPick, adaptation.newToWorkouts {
                if isRightHere {
                    link(tr("At the gym? \(StarterRules.firstMinutes) min")) { setPlace(.gym) }
                } else if isGym, !needed.isEmpty {
                    link(tr("Not at the gym? \(StarterRules.rightHereMinutes) min, no equipment")) { setPlace(.here) }
                }
            }
        }
    }

    private func link(_ text: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: Space.xs) {
                Text(verbatim: text).multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                Image(systemName: "chevron.right").font(.footnote.weight(.medium)).accessibilityHidden(true)
            }
            .font(.body)
            .foregroundStyle(AppTheme.secondaryText)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.pressable)
    }

    private func setPlace(_ place: RightHereStore.Place) {
        RightHereStore.set(place, on: DayKey.of(.now))
        NotificationCenter.default.post(name: WeeklyPlan.inputsChanged, object: nil)
        guard let athlete, let pick = TodayEngine.todaysPick(athlete: athlete, week: PlanStore.shared.thisWeek, catalogue: catalogue) else { return }
        show(pick.session)
    }

    // MARK: The foot

    private var foot: some View {
        VStack(spacing: Space.xs) {
            if let changeLine {
                let first = keepFirst
                VStack(alignment: .leading, spacing: 0) {
                    Text(verbatim: changeLine)
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    FitRow(spacing: Space.l) {
                        if slot != nil, first {
                            Button("Keep this workout") { askKeep = true }.buttonStyle(.secondaryCompact)
                            strip("Undo") { undo() }
                        } else {
                            strip("Undo") { undo() }
                            if slot != nil { strip("Keep this workout") { askKeep = true } }
                        }
                    }
                }
                .padding(.horizontal, Layout.tile)
                .padding(.top, Space.s)
                .padding(.bottom, Space.xxs)
                .background(AppTheme.tile, in: RoundedRectangle(cornerRadius: Radius.tile, style: .continuous))
                .transition(.opacity)
            }
            GatedStart(session: session, athlete: athlete, coach: coach != nil) {
                Button { onStart(session) } label: { Text("Start").frame(maxWidth: .infinity) }
                    .buttonStyle(.primary)
                    .accessibilityIdentifier("preview.start")
            }
        }
        .pageMargins()
        .padding(.top, Space.s)
        .padding(.bottom, Layout.actionBottom)
        // Solid: the exercises scrolling under it never read through the button.
        .background(AppTheme.background.ignoresSafeArea(edges: .bottom))
    }

    private func strip(_ title: String, _ action: @escaping () -> Void) -> some View {
        Button(title, action: action)
            .font(.subheadline.weight(.medium))
            .foregroundStyle(AppTheme.ink)
            .frame(minHeight: 44)
            .buttonStyle(.pressable)
    }

    private var keepFirst: Bool { keepShown <= 2 && !PlanCustomizationStore.load().sessions.isEmpty }

    @ViewBuilder
    private var more: some View {
        #if os(iOS)
        if coach == nil, athlete != nil {
            Menu {
                Button { if let onShare { onShare() } else { page = .share } } label: { Label("Share", systemImage: "qrcode") }
            } label: {
                CircleIconFace(systemImage: "ellipsis")
            }
            .accessibilityLabel("More")
        }
        #endif
    }

    // MARK: The other pages

    @ViewBuilder
    private func pageView(_ page: Page) -> some View {
        switch page {
        case .why:
            if let explanation = session.explanation {
                WhyThisOnePage(explanation: explanation, muscles: muscles, full: draft == nil ? full : nil,
                               isFull: switchable && ReadinessOverride.isOn(), onSwitch: switchable && draft == nil ? { switchVersion() } : nil,
                               openBody: { openBody() })
            }
        case .edit:
            // Always the workout on screen, never another builder's (B092).
            WorkoutEditorView(heading: "Edit exercises", workout: draft ?? original, sportSlug: athlete?.activeSport?.sportSlug) { edited($0) }
        case .gym:
            if let athlete {
                GymSetupView(athlete: athlete, catalogue: catalogue, onStart: onStart, onPreview: { show($0) })
            }
        case .firstGym: FirstGymVisitPage()
        case .share:
            if let athlete { ShareWorkoutSheet(workout: draft ?? original, athlete: athlete) }
        }
    }

    private var muscles: [String: Double] {
        let sets = session.items.filter { ($0.block ?? .primaryStrength).part == .workout }.flatMap { planned -> [MuscleTraining.LoggedSet] in
            guard let item = catalogue.item(planned.itemSlug) else { return [] }
            return Array(repeating: MuscleTraining.LoggedSet(date: .now, exercise: item.name, muscles: item.muscles, effort: 5), count: max(1, planned.dose.sets))
        }
        return sets.isEmpty ? [:] : MuscleTraining.report(sets, now: .now).brightness
    }

    private func openBody() {
        dismiss()
        AcademyNavigation.shared.openTwin()
    }

    // MARK: Changes

    private func read() {
        isToday = Calendar.current.isDateInToday(session.date) || session.slot == nil
        isYours = slot.map { PlanCustomizationStore.load().workout(for: $0) != nil } ?? false
        guard let athlete else { return }
        adaptation = AdaptationBuilder.current(athlete)
        usedGym = athlete.sessions.contains { $0.sets.contains { set in !Self.gymOnly.isDisjoint(with: catalogue.item(set.itemSlug)?.equipment ?? []) } }
        lastTime = GymSetupView.lastTime(for: Set(session.items.map(\.itemSlug)), sessions: athlete.sessions, withWeight: true)
        // ATHLE's own pick for today: only then "not at the gym" and the full version mean this workout.
        let pick = TodayEngine.todaysPick(athlete: athlete, week: PlanStore.shared.thisWeek, catalogue: catalogue)?.session
        isTodaysPick = pick?.items.map(\.itemSlug) == session.items.map(\.itemSlug)
        readFullVersion(athlete)
    }

    /// Never with pain, an illness, a place easing back in or a head injury: the easier version stays.
    private func readFullVersion(_ athlete: Athlete) {
        full = nil
        switchable = false
        guard isTodaysPick, TodaysPain.areas().isEmpty, PainFollowUp.returning().isEmpty, IllnessReturn.day() == nil,
              IllnessStore.answer().map({ $0 == .no }) ?? true, TodayEngine.trainingHold() == nil, let type = session.decision?.sessionType else { return }
        let on = ReadinessOverride.isOn()
        guard on || DailyLoop.todayBand(athlete) != nil else { return }
        guard let other = Self.build(type, athlete: athlete, catalogue: catalogue, full: !on) else { return }
        full = FullVersion.compare(easier: on ? other : session, full: on ? session : other)
        // The same sets and minutes: there is nothing to switch (N076).
        switchable = full != nil
    }

    /// Today's workout with the check-in's easing on or off; the athlete's own choice stands again right after.
    private static func build(_ type: SessionType, athlete: Athlete, catalogue: Catalogue, full: Bool) -> GeneratedSession? {
        let defaults = UserDefaults.standard
        let before = defaults.string(forKey: ReadinessOverride.key)
        defer { defaults.set(before, forKey: ReadinessOverride.key) }
        defaults.set(full ? DayKey.of(.now) : nil, forKey: ReadinessOverride.key)
        return TodayEngine.session(type, athlete: athlete, sessions: athlete.sessions, catalogue: catalogue, plannedGymDay: true)
    }

    private func switchVersion() {
        UserDefaults.standard.set(ReadinessOverride.isOn() ? nil : DayKey.of(.now), forKey: ReadinessOverride.key)
        rebuilt()
    }

    /// The same workout decided again after something was said here.
    private func rebuilt() {
        NotificationCenter.default.post(name: WeeklyPlan.inputsChanged, object: nil)
        guard let athlete, let type = session.decision?.sessionType,
              let fresh = TodayEngine.session(type, athlete: athlete, sessions: athlete.sessions, catalogue: catalogue, plannedGymDay: true) else { return }
        show(fresh)
    }

    private func show(_ fresh: GeneratedSession) {
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.25)) {
            var next = fresh
            next.slot = next.slot ?? session.slot
            session = next
            base = next
            original = CustomWorkout(session: next)
            draft = nil
            changeLine = nil
            choosingLength = false
        }
        read()
    }

    private func edited(_ saved: CustomWorkout) {
        let changes = SessionEdit.changes(from: original, to: saved)
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.25)) {
            guard let line = SessionEdit.line(changes, name: { catalogue.item($0)?.name ?? displayName(forSlug: $0) }) else {
                session = base
                draft = nil
                changeLine = nil
                return
            }
            if draft == nil, keepShown <= 2 { keepShown += 1 }
            draft = saved
            session = SessionEdit.apply(saved, original: original, to: base, catalogue: catalogue)
            changeLine = line
        }
    }

    private func undo() {
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.25)) {
            session = base
            draft = nil
            changeLine = nil
        }
    }

    /// "Keep this workout": ATHLE stops building this one, exactly as "Edit exercises" used to do without asking.
    private func keep() {
        guard let slot, let draft else { return }
        PlanCustomizationStore.setWorkout(draft, for: slot)
        NotificationCenter.default.post(name: WeeklyPlan.inputsChanged, object: nil)
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.25)) {
            base = session
            original = CustomWorkout(session: session)
            self.draft = nil
            changeLine = nil
            isYours = true
        }
        kept += 1
    }

    /// "Undo changes": ATHLE builds this workout again.
    private func reset() {
        guard let slot else { return }
        PlanCustomizationStore.setWorkout(nil, for: slot)
        isYours = false
        guard let athlete else { return }
        PlanStore.shared.rebuild(for: athlete, announce: false)
        NotificationCenter.default.post(name: WeeklyPlan.inputsChanged, object: nil)
        let fresh: GeneratedSession? = switch slot {
        case .mode(let mode):
            TodayEngine.workout(mode, athlete: athlete, sessions: athlete.sessions, catalogue: catalogue,
                                context: TodayEngine.modeContext(athlete, catalogue: catalogue), plannedGymDay: false)
        case .gym:
            Calendar.current.isDateInToday(session.date)
                ? TodayEngine.todaysPick(athlete: athlete, week: PlanStore.shared.thisWeek, catalogue: catalogue)?.session
                : PlanStore.shared.planned(on: session.date)
        }
        if let fresh { show(fresh) }
    }
}
