import SwiftData
import SwiftUI

/// After a workout from Apple Health (owner, 2026-11-20): a few taps, one
/// question at a time, the next time the app opens. Three pages (F038): how hard, in five words (`EffortWord`), what it
/// trained, whether anything hurt — then what the answer changed. One part much harder than the rest is its own tap (K5);
/// pain is told on the one pain page every other door uses (F037). Every step can be put off; the workout counts either way.
/// Rules: `WorkoutTagging`; saving: `HealthWorkoutInbox`.
struct WorkoutCheckSheet: View {
    let session: Session
    let catalogue: Catalogue
    let sports: [SportVisibility.Sport]
    /// The athlete's sport: a workout from Health may have been its practice ("Was this your practice?").
    var sportSlug: String? = nil
    var formatSlug: String? = nil
    /// Screenshots open later steps (`-sheet workoutCheckTrained|workoutCheckDone`).
    var startStep: Step = .effort
    /// Opened from the pencil (owner, 2026-12-08: "watch workouts more editable: select what done"): every answer
    /// can be changed later — what it was, how hard, what it trained, the exercises, the distance, or that it was
    /// practice. Starts from what was saved; pain is never asked again here (it has its own path).
    var editing = false
    let onDone: () -> Void

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    enum Step: Hashable { case practice, what, effort, distance, trained, hurt, done }

    @State private var step: Step = .effort
    @State private var rating: Int?
    @State private var regions: Set<GymRegion> = []
    @State private var cardio = false
    @State private var bands: [GymRegion: WorkoutTagging.Band] = [:]
    @State private var exercises: [CatalogueItem] = []
    @State private var hurt = false
    @State private var showingPain = false
    /// Something was saved on the pain page: it stays, whatever happens to the rest of this check.
    @State private var painSaved = false
    /// "One part much harder?" was tapped, or was answered before.
    @State private var byPart = false
    /// The first time only: where this page comes from.
    @AppStorage("ui.workoutCheckSeen") private var seenBefore = false
    @State private var showsIntro = false
    @State private var estimate: Int?
    @State private var heartRate: Int?
    @State private var pickingExercise = false
    @State private var confirmingRemove = false
    @State private var savedCount = 0
    @State private var prepared = false
    /// Ask "Was this your practice?" first (`HealthWorkoutInbox.mightBePractice`).
    @State private var asksPractice = false
    /// The athlete's answer: it was their practice (then no "what did it train").
    @State private var wasPractice = false
    /// The kind they picked ("Dry land"), only when the sport has kinds.
    @State private var practiceKind: String?
    /// Saved as practice when the sheet closes: the workout is deleted then, not while "Saved." still shows it.
    @State private var practicePending = false
    /// Health said little about it ("Workout", "Cardio"): ask what it was (owner, 2026-12-02).
    @State private var asksWhat = false
    /// What the athlete said it was ("Run", "Strength training"…); nil: as Health named it.
    @State private var chosenActivity: String?
    /// Kilometres: from Health, else what the athlete typed (nil: not said).
    @State private var healthDistance: Double?
    @State private var distanceText = ""
    /// The effort the athlete already gave on the watch (Apple's Workout app): their answer, not asked again.
    @State private var ratedOnWatch = false

    private var words: SportLanguage { SportLanguage.of(sportSlug, format: formatSlug) }

    /// What the page shows of the workout, copied on appear: "Yes, it was practice" deletes the session as the
    /// sheet closes, and a deleted model must not be read while it goes.
    private struct Seen { let minutes: Int; let start: Date; let notes: String? }
    @State private var seen: Seen?
    private var minutes: Int { seen?.minutes ?? session.minutes }
    private var start: Date { seen?.start ?? session.startedAt }
    private var notes: String? {
        if let seen { return seen.notes }
        return session.notes
    }

    private var healthActivity: String { WorkoutNote.activity(notes) }
    private var activity: String { chosenActivity ?? healthActivity }

    /// Activities where distance is the detail that matters (not which muscles).
    private static let distanceActivities: Set<String> = ["Run", "Ride", "Swim", "Walk", "Hike", "Row"]
    private var isDistanceActivity: Bool { Self.distanceActivities.contains(activity) }
    /// Typed distance in km (swims typed in metres; runs and rides in the athlete's km or mi, saved as km).
    private var typedKm: Double? {
        guard let value = Double(distanceText.replacingOccurrences(of: ",", with: ".")), value > 0 else { return nil }
        return activity == "Swim" ? value / 1000 : DistanceUnits.km(fromTyped: value)
    }

    private var device: String {
        let parts = (notes ?? "").components(separatedBy: " · from your ")
        return parts.count > 1 ? parts[1] : "watch"
    }

    private var when: String {
        let calendar = Calendar.current
        let time = start.formatted(Date.FormatStyle(date: .omitted, time: .shortened, locale: AppLanguage.locale))
        if calendar.isDateInToday(start) { return time }
        // The import looks back two days: only yesterday is called yesterday.
        return calendar.isDateInYesterday(start) ? tr("yesterday, \(time)") : "\(WeekStrip.weekday(start, .wide)), \(time)"
    }

    private var steps: [Step] {
        if editing {
            var list: [Step] = asksPractice ? [.practice] : []
            if !wasPractice { list.append(.what) }
            list.append(.effort)
            if !wasPractice {
                if isDistanceActivity {
                    if healthDistance == nil { list.append(.distance) }
                } else {
                    list.append(.trained)
                }
            }
            return list + [.done]
        }
        var list: [Step] = asksPractice ? [.practice] : []
        if asksWhat, !wasPractice { list.append(.what) }
        if !ratedOnWatch { list.append(.effort) }
        if !wasPractice {
            if isDistanceActivity {
                if healthDistance == nil { list.append(.distance) }
            } else {
                list.append(.trained)
            }
        }
        return list + [.hurt, .done]
    }

    private var isFirst: Bool { steps.first == step }
    private func goNext() {
        guard let index = steps.firstIndex(of: step), index + 1 < steps.count else { return }
        // Editing has no pain question: the last answer saves.
        if editing, steps[index + 1] == .done { save(); return }
        go(steps[index + 1])
    }
    private var back: (() -> Void)? {
        guard let index = steps.firstIndex(of: step), index > 0 else { return nil }
        let previous = steps[index - 1]
        return { go(previous) }
    }

    /// Later · Don't count this, under the first question.
    @ViewBuilder private var firstPageButtons: some View {
        if editing {
            QuietLink("Don't count this") { confirmingRemove = true }
        } else {
            askLaterButtons
        }
    }

    private var askLaterButtons: some View {
        FitRow(spacing: Space.s) {
            QuietLink("Later", action: later)
            QuietLink("Don't count this") { confirmingRemove = true }
        }
    }

    private var progress: Double {
        Double((steps.firstIndex(of: step) ?? 0) + 1) / Double(steps.count)
    }

    private var answer: WorkoutTagging.Answer {
        var picked: [GymRegion: WorkoutTagging.Band] = [:]
        for region in regions { picked[region] = byPart ? bands[region] ?? defaultBand : defaultBand }
        var answer = WorkoutTagging.Answer(rating: rating, regions: picked, cardio: cardio, hurt: hurt, exercises: exercises.map(\.slug))
        answer.activity = chosenActivity
        answer.distanceKm = healthDistance == nil ? typedKm : nil
        return answer
    }

    var body: some View {
        // Deleted elsewhere before this opened: a deleted workout must never be drawn (B089).
        if seen == nil, SessionRemoval.isGone(session) {
            Color.clear.onAppear { onDone(); dismiss() }
        } else {
            check
        }
    }

    private var check: some View {
        page
            .animation(.easeInOut(duration: 0.22), value: step)
            .sensoryFeedback(.selection, trigger: rating)
            .sensoryFeedback(trigger: savedCount) { _, _ in hurt ? Haptics.attention : Haptics.done }
            .sheet(isPresented: $pickingExercise) {
                ExercisePickerSheet(catalogue: catalogue, sports: sports) { item in
                    if !exercises.contains(where: { $0.slug == item.slug }) { exercises.append(item) }
                    regions.formUnion(Self.regions(of: item))
                }
            }
            .sheet(isPresented: $showingPain, onDismiss: afterPain) { PainPage(onSaved: { painSaved = true }) }
            .confirmationDialog(AppLanguage.t("Don't count this workout?"), isPresented: $confirmingRemove, titleVisibility: .visible) {
                Button("Don't count it", role: .destructive) {
                    if !SessionRemoval.isGone(session) { HealthWorkoutInbox.remove(session, context: modelContext) }
                    finish()
                }
            } message: {
                Text("It won't count as today's training, and ATHLE won't add it again.")
            }
            .onAppear(perform: prepare)
    }

    @ViewBuilder private var page: some View {
        switch step {
        case .practice:
            QuestionPage(progress: progress, question: tr("Was this your \(words.practice)?"),
                         hint: tr("Then it counts as your \(words.practice), not as an extra workout."),
                         buttonTitle: nil, onClose: later, tone: .training) {
                workoutCard
                VStack(spacing: Space.s) {
                    let kinds = PracticeSchedule.asked(words)
                    if !kinds.isEmpty {
                        ForEach(kinds, id: \.name) { kind in
                            Button { answerPractice(kind.name) } label: {
                                OptionRow(title: tr("Yes · \(kind.name)"), subtitle: nil, systemImage: "person.3.fill", isSelected: false)
                            }
                            .buttonStyle(.pressable)
                        }
                    } else {
                        Button { answerPractice(nil) } label: {
                            OptionRow(title: tr("Yes, it was \(words.practice)"), subtitle: nil, systemImage: "person.3.fill", isSelected: false)
                        }
                        .buttonStyle(.pressable)
                    }
                    Button {
                        wasPractice = false
                        practiceKind = nil
                        goNext()
                    } label: {
                        OptionRow(title: "No, my own workout", subtitle: nil, systemImage: "figure.run", isSelected: false)
                    }
                    .buttonStyle(.pressable)
                }
                firstPageButtons
            }
        case .what:
            QuestionPage(progress: progress, question: "What did you do?",
                         hint: editing ? "Pick what it really was. Everything after this follows it."
                             : healthActivity == "Workout" ? tr("Your \(device) saved it as a workout without more detail.")
                             : tr("Your \(device) saved it as \(healthActivity.lowercased()) without more detail."),
                         buttonTitle: nil, onClose: later, onBack: back, tone: .training) {
                if isFirst { workoutCard }
                VStack(spacing: Space.s) {
                    ForEach(Self.whatChoices, id: \.activity) { choice in
                        Button { pick(choice.activity) } label: {
                            OptionRow(title: choice.title, subtitle: choice.detail, systemImage: choice.symbol, isSelected: chosenActivity == choice.activity)
                        }
                        .buttonStyle(.pressable)
                    }
                }
                if isFirst { firstPageButtons }
            }
        case .effort:
            QuestionPage(progress: progress, question: wasPractice ? tr("How hard was \(practiceNoun)?") : "How hard was this workout?",
                         buttonTitle: rating == nil ? nil : "Next", onClose: later,
                         onBack: back, onButton: goNext, tone: .training) {
                if isFirst { workoutCard }
                EffortChoice(rating: $rating, estimate: estimate, breath: wasPractice || isDistanceActivity || cardio)
                if isFirst { firstPageButtons }
            }
        case .distance:
            QuestionPage(progress: progress, question: Self.howFar(activity),
                         hint: "Your watch didn't save a distance. Leave it empty if you're not sure.",
                         buttonTitle: typedKm == nil ? "Skip" : "Next", onClose: later, onBack: back, onButton: goNext, tone: .training) {
                if isFirst { workoutCard }
                distanceField
                if let pace = paceLine(km: typedKm) {
                    Text(pace)
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.secondaryText)
                }
                if isFirst { firstPageButtons }
            }
        case .trained:
            QuestionPage(progress: progress, question: "What did you train?",
                         buttonTitle: "Next", buttonEnabled: !regions.isEmpty || cardio, onClose: later, onBack: back,
                         onButton: goNext, tone: .training) {
                if isFirst { workoutCard }
                regionGrid
                if regions.count > 1 { partEffort }
                RowGroup {
                    PlainRow(title: "Mostly running or cardio", mark: cardio ? .done : .open, opens: false) { cardio.toggle() }
                }
                exerciseList
                if isFirst { firstPageButtons }
            }
        case .hurt:
            QuestionPage(progress: progress, question: "Did anything hurt?", hint: "Not normal sore muscles.",
                         buttonTitle: nil, onClose: later, onBack: back, tone: .training) {
                if isFirst { workoutCard }
                HStack(spacing: Space.s) {
                    Button { hurt = painSaved; save() } label: {
                        IconTile(symbol: "checkmark", title: "No", detail: "Nothing hurt", tint: AppTheme.secondaryText, isSelected: false)
                    }
                    .buttonStyle(.pressable)
                    Button { showingPain = true } label: {
                        IconTile(symbol: "bandage", title: "Something hurt", detail: "Say where", tint: AppTheme.danger, isSelected: false)
                    }
                    .buttonStyle(.pressable)
                }
                if isFirst { firstPageButtons }
            }
        case .done:
            QuestionPage(progress: 1, question: editing ? "Changed." : "Saved.", hint: "Here's what it changes now.", buttonTitle: "Done",
                         onClose: finish, onButton: finish, tone: .training) {
                summary
            }
        }
    }

    // MARK: The workout

    /// One line above the question: what "it" is. The first time also where it comes from.
    private var workoutCard: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            if showsIntro {
                Text("Your watch saved a workout. Three quick questions and your plan knows about it.")
                    .font(.body)
                    .foregroundStyle(AppTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack(alignment: .firstTextBaseline, spacing: Space.s) {
                Image(systemName: WorkoutTagging.symbol(forActivity: activity))
                    .foregroundStyle(AppTheme.secondaryText)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: Space.xxs) {
                    Text(verbatim: tr("\(activity) · \(minutes) min · \(when)"))
                        .font(.body.weight(.medium))
                        .foregroundStyle(AppTheme.ink)
                    if healthDistance != nil || heartRate != nil {
                        Text(verbatim: [healthDistance.map { DistanceUnits.amount(km: $0) }, heartRate.map { tr("heart rate \($0) on average") }]
                            .compactMap { $0 }.joined(separator: " · "))
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.secondaryText)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .padding(Layout.tile)
            .background(AppTheme.tile, in: RoundedRectangle(cornerRadius: Radius.tile, style: .continuous))
            .accessibilityElement(children: .combine)
        }
    }

    // MARK: What it trained

    private struct RegionChoice: Identifiable {
        let region: GymRegion?
        let symbol: String
        let title: String
        let detail: String?
        var id: String { region?.rawValue ?? "full" }
    }

    private static let choices: [RegionChoice] = [
        RegionChoice(region: .upper, symbol: "figure.arms.open", title: "Upper body", detail: nil),
        RegionChoice(region: .lower, symbol: "figure.step.training", title: "Legs", detail: nil),
        RegionChoice(region: .core, symbol: "figure.core.training", title: "Core", detail: nil),
        RegionChoice(region: nil, symbol: "figure.strengthtraining.functional", title: "Full body", detail: nil),
    ]

    private static func symbol(_ region: GymRegion) -> String {
        choices.first { $0.region == region }?.symbol ?? "figure.walk"
    }

    private var regionGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: Space.s), GridItem(.flexible(), spacing: Space.s)], spacing: Space.s) {
            ForEach(Self.choices) { choice in
                let selected = choice.region.map { regions.contains($0) } ?? (regions.count == GymRegion.allCases.count)
                Button {
                    if let region = choice.region {
                        if regions.contains(region) { regions.remove(region) } else { regions.insert(region) }
                    } else {
                        regions = regions.count == GymRegion.allCases.count ? [] : Set(GymRegion.allCases)
                    }
                } label: {
                    IconTile(symbol: choice.symbol, title: choice.title, detail: choice.detail, tint: AppTheme.secondaryText, isSelected: selected)
                }
                .buttonStyle(.pressable)
            }
        }
        .sensoryFeedback(.selection, trigger: regions)
    }

    @ViewBuilder private var exerciseList: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            if !exercises.isEmpty {
                QuestionSubtitle("Exercises")
                WrapLayout(spacing: Space.xs) {
                    ForEach(exercises) { item in
                        Button {
                            exercises.removeAll { $0.slug == item.slug }
                        } label: {
                            HStack(spacing: Space.xs) {
                                Text(item.name).lineLimit(1)
                                Image(systemName: "xmark").font(.caption.weight(.medium))
                            }
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(AppTheme.ink)
                            .padding(.horizontal, Space.m)
                            .frame(minHeight: 44)
                            // V9: a picked chip is the selected plate with an ink edge (no tone wash).
                            .selectableSurface(true, shape: Capsule())
                        }
                        .buttonStyle(.pressable)
                        .accessibilityLabel(tr("Remove \(item.name)"))
                    }
                }
            }
            Button { pickingExercise = true } label: {
                Label(exercises.isEmpty ? "Add the exact exercises" : "Add another exercise", systemImage: "plus")
            }
            .buttonStyle(.secondary)
        }
    }

    // MARK: Per-part effort

    /// Every part takes the workout's own effort; one much harder part is a tap away.
    @ViewBuilder private var partEffort: some View {
        if byPart {
            ForEach([GymRegion.lower, .upper, .core].filter { regions.contains($0) }, id: \.self) { bandPicker($0) }
        } else {
            QuietLink("One part much harder?") { byPart = true }
        }
    }

    private func bandPicker(_ region: GymRegion) -> some View {
        let chosen = bands[region] ?? defaultBand
        return VStack(alignment: .leading, spacing: Space.s) {
            Label(MuscleTraining.capitalized(region.title), systemImage: Self.symbol(region))
                .scaledFont(size: 20, weight: .medium, relativeTo: .title3)
                .foregroundStyle(AppTheme.ink)
            HStack(spacing: Space.xxs) {
                ForEach(WorkoutTagging.Band.allCases, id: \.self) { band in
                    let selected = chosen == band
                    Button { bands[region] = band } label: {
                        Text(band.title)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(selected ? AppTheme.onAccent : AppTheme.ink)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            // V9: a compact value grid — charcoal for the pick, glass for the rest.
                            // Concentric with the track: its control radius less the 4 pt inset.
                            .background(selected ? AppTheme.accent : AppTheme.glass,
                                        in: RoundedRectangle(cornerRadius: Radius.control - Space.xxs, style: .continuous))
                    }
                    .buttonStyle(.pressable)
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
            .padding(Space.xxs)
            .background(AppTheme.tile, in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous))
            .animation(.smooth(duration: 0.18), value: chosen)
        }
    }

    // MARK: What it changed

    @ViewBuilder private var summary: some View {
        if wasPractice { practiceSummary } else { workoutSummary }
    }

    /// The same words as every other door to pain. After a head injury it is about the pause, nothing else.
    private var painResult: some View {
        Label(isPaused ? "Training is paused until a doctor clears you. Tell a parent or coach now."
              : "Stop that movement and get it checked. Tomorrow's plan stays lighter.", systemImage: "cross.case.fill")
            .font(.subheadline.weight(.medium))
            .foregroundStyle(AppTheme.danger)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var isPaused: Bool { DayStatusStore.status() == .concussion }

    /// Saved as practice: what it now counts as.
    private var practiceSummary: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            AuraCard(.training, focus: .topLeading, radius: 230) {
                VStack(alignment: .leading, spacing: Space.xs) {
                    Text(rating.map(WorkoutTagging.word) ?? "Not rated")
                        .scaledFont(size: 32, weight: .regular, relativeTo: .largeTitle)
                        .foregroundStyle(AppTheme.ink)
                    Text(tr("\(minutes) min of \(practiceNoun), counted as your \(words.practice), not as an extra workout."))
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            ListRow(systemImage: "calendar", color: AppTheme.secondaryText, title: "In your calendar",
                    detail: tr("\(words.Practice) on \(start.formatted(.dateTime.weekday(.wide)))")) { EmptyView() }
            if hurt { painResult }
        }
    }

    private var workoutSummary: some View {
        let ready = WorkoutTagging.readyAfter(answer, minutes: minutes)
        return VStack(alignment: .leading, spacing: Space.m) {
            AuraCard(.training, focus: .topLeading, radius: 230) {
                VStack(alignment: .leading, spacing: Space.xs) {
                    Text(rating.map(WorkoutTagging.word) ?? "Not rated")
                        .scaledFont(size: 32, weight: .regular, relativeTo: .largeTitle)
                        .foregroundStyle(AppTheme.ink)
                    Text(tr("\(minutes) min of \(activity.lowercased())\((healthDistance ?? typedKm).map { ", " + DistanceUnits.amount(km: $0) } ?? ""), counted as today's training."))
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            if !ready.isEmpty, !isPaused {
                VStack(alignment: .leading, spacing: Space.xxs) {
                    QuestionSubtitle("Ready for hard work again")
                    ForEach(ready, id: \.region) { entry in
                        ListRow(systemImage: Self.symbol(entry.region), color: AuraTone.training.mark,
                                title: MuscleTraining.capitalized(entry.region.title)) {
                            Text(readyText(entry.days))
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(AppTheme.ink)
                                .padding(.horizontal, Space.s)
                                .padding(.vertical, Space.xs)
                                .background(AppTheme.glass, in: Capsule())
                                .overlay(Capsule().strokeBorder(AppTheme.glassEdge, lineWidth: 1))
                        }
                    }
                }
            }
            ListRow(systemImage: "figure.stand.line.dotted.figure.stand", color: AppTheme.secondaryText, title: "ATHLE counts it",
                    detail: "In your week and your muscles") { EmptyView() }
            if hurt { painResult }
        }
    }

    private func readyText(_ days: Int) -> String {
        let calendar = Calendar.current
        let day = calendar.date(byAdding: .day, value: days, to: calendar.startOfDay(for: start)) ?? .now
        if day <= calendar.startOfDay(for: .now) { return "Ready now" }
        if calendar.isDateInTomorrow(day) { return "Tomorrow" }
        return day.formatted(.dateTime.weekday(.wide))
    }

    private var defaultBand: WorkoutTagging.Band { WorkoutTagging.band(forRating: rating ?? 5) }

    // MARK: Actions

    private func prepare() {
        guard !prepared else { return }
        prepared = true
        showsIntro = !editing && !seenBefore && HealthWorkoutInbox.answer(for: session) == nil
        if showsIntro { seenBefore = true }
        seen = Seen(minutes: session.minutes, start: session.startedAt, notes: session.notes)
        if editing {
            prepareEditing()
            return
        }
        asksPractice = startStep == .effort && HealthWorkoutInbox.answer(for: session) == nil
            && HealthWorkoutInbox.mightBePractice(session, sportSlug: sportSlug)
        // Health saved it without saying what it was: ask (owner, 2026-12-02).
        asksWhat = startStep == .effort && ["Workout", "Cardio", "Cross training"].contains(healthActivity)
        let external = session.healthKitWorkoutId.flatMap { id in ExternalWorkoutStore.recent.first { $0.id == id } }
        healthDistance = external?.distanceKm
        if HealthWorkoutInbox.answer(for: session) == nil, let rated = external?.ratedEffort {
            // Rated on the watch already: that is the athlete's answer, not asked again.
            rating = rated
            ratedOnWatch = startStep == .effort
        }
        step = steps.first ?? startStep
        if startStep != .effort { step = startStep }
        if regions.isEmpty { regions = WorkoutTagging.guessedRegions(activity: activity) }
        if WorkoutTagging.kind(ofActivity: activity) == .cardio { cardio = true }
        // The import's heart-rate estimate, shown as a hint, never pre-picked.
        if HealthWorkoutInbox.answer(for: session) == nil { estimate = session.sessionRPE }
        if let average = external?.averageHeartRate { heartRate = Int(average.rounded()) }
        if DemoData.isEnabled, startStep != .effort {
            rating = 7
            regions = [.lower, .core]
            bands[.core] = .light
            byPart = true
        }
    }

    /// The pencil: every answer as it was saved, ready to change.
    private func prepareEditing() {
        let saved = HealthWorkoutInbox.answer(for: session)
        let external = session.healthKitWorkoutId.flatMap { id in ExternalWorkoutStore.recent.first { $0.id == id } }
        healthDistance = external?.distanceKm
        if let average = external?.averageHeartRate { heartRate = Int(average.rounded()) }
        rating = saved?.rating ?? session.sessionRPE
        chosenActivity = saved?.activity
        let savedBands = saved?.bands ?? [:]
        regions = Set(savedBands.keys)
        bands = savedBands
        byPart = Set(savedBands.values).count > 1
        cardio = saved?.cardio ?? (WorkoutTagging.kind(ofActivity: activity) == .cardio)
        var picked: [CatalogueItem] = []
        for slug in saved?.exercises ?? session.sets.map(\.itemSlug) {
            if let item = catalogue.item(slug), !picked.contains(where: { $0.slug == item.slug }) { picked.append(item) }
        }
        exercises = picked
        if let km = saved?.distanceKm {
            distanceText = activity == "Swim" ? String(Int((km * 1000).rounded())) : SessionEditSheet.text(DistanceUnits.value(km: km))
        }
        hurt = saved?.hurt ?? false
        asksPractice = sportSlug != nil && HealthWorkoutInbox.mightBePractice(session, sportSlug: sportSlug)
        if regions.isEmpty, exercises.isEmpty { regions = WorkoutTagging.guessedRegions(activity: activity) }
        step = steps.first ?? .what
    }

    private func go(_ next: Step) { step = next }

    /// "Dry land", or the sport's word ("practice"), inside a sentence.
    private var practiceNoun: String {
        words.kind(named: practiceKind)?.noun ?? words.practice
    }

    /// "Yes, it was practice" (with the kind they tapped, when the sport has kinds).
    private func answerPractice(_ kind: String?) {
        wasPractice = true
        practiceKind = kind
        goNext()
    }

    // MARK: What it was, how far

    private struct WhatChoice { let activity: String; let title: String; let detail: String?; let symbol: String }

    /// For a workout Health saved without detail: the athlete says what it was.
    private static let whatChoices: [WhatChoice] = [
        WhatChoice(activity: "Strength training", title: "Gym or strength", detail: "Then: which muscles or exercises", symbol: "dumbbell.fill"),
        WhatChoice(activity: "Run", title: "Run", detail: "Then: how far", symbol: "figure.run"),
        WhatChoice(activity: "Ride", title: "Bike ride", detail: "Then: how far", symbol: "figure.outdoor.cycle"),
        WhatChoice(activity: "Swim", title: "Swim", detail: "Then: how far", symbol: "figure.pool.swim"),
        WhatChoice(activity: "Cardio", title: "Other cardio", detail: "Rower, bike machine, circuits…", symbol: "heart.fill"),
        WhatChoice(activity: "Mobility", title: "Stretching", detail: nil, symbol: "figure.flexibility"),
    ]

    private func pick(_ choice: String) {
        // The same pick again (after Back) keeps what was answered since.
        guard choice != chosenActivity else { goNext(); return }
        chosenActivity = choice
        // What it usually trains, ticked again for the new activity (the athlete can change it).
        regions = WorkoutTagging.guessedRegions(activity: choice)
        cardio = WorkoutTagging.kind(ofActivity: choice) == .cardio
        exercises = []
        bands = [:]
        goNext()
    }

    /// One whole sentence per activity: "run" is a verb here and a noun elsewhere, and most languages need two words.
    static func howFar(_ activity: String) -> String {
        switch activity {
        case "Ride": AppLanguage.t("How far did you ride?")
        case "Swim": AppLanguage.t("How far did you swim?")
        case "Row": AppLanguage.t("How far did you row?")
        case "Walk", "Hike": AppLanguage.t("How far did you go?")
        default: AppLanguage.t("How far did you run?")
        }
    }

    private var distanceField: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s) {
            TextField(activity == "Swim" ? "1500" : "5.0", text: $distanceText)
                .font(.system(size: 44, weight: .light).monospacedDigit())
                .foregroundStyle(AppTheme.ink)
                #if os(iOS)
                .keyboardType(.decimalPad)
                #endif
                .frame(maxWidth: 180)
            Text(activity == "Swim" ? "m" : DistanceUnits.unit())
                .font(.title3)
                .foregroundStyle(AppTheme.secondaryText)
            Spacer(minLength: 0)
        }
        .padding(.vertical, Space.xs)
        // V9: a field is frosted glass with a bright edge.
        .fieldSurface()
    }

    /// "5:30 min per km" (or per mi) for runs and walks, "24 km/h" (or mph) for rides, "2:05 per 100 m" for swims.
    private func paceLine(km: Double?) -> String? {
        guard let km, km > 0, minutes > 0 else { return nil }
        switch activity {
        case "Ride": return DistanceUnits.speed(km: km, minutes: minutes).map { tr("About \($0)") }
        case "Swim":
            let per100 = Double(minutes) * 60 / (km * 10)
            return tr("About \(Int(per100) / 60):\(String(format: "%02ld", Int(per100) % 60)) per 100 m")
        default:
            return DistanceUnits.pace(km: km, minutes: minutes).map { tr("About \($0)") }
        }
    }

    /// Back from the pain page. Saved there: the check ends with it. Closed without saving: the question stays.
    private func afterPain() {
        guard painSaved else { return }
        hurt = true
        save()
    }

    private func save() {
        // Pain is saved already; there is nothing left to answer about a workout that went away meanwhile.
        guard !SessionRemoval.isGone(session) else { finish(); return }
        if !DemoData.isEnabled {
            if wasPractice, sportSlug != nil {
                // Pain is saved already, on its own page; only the workout's delete waits.
                practicePending = true
            } else {
                // The day's own report goes along unchanged: the inbox joins it with what is saved, so nothing is added twice.
                let report = PainStore.report()
                HealthWorkoutInbox.save(answer, for: session, painAreas: report?.areas ?? [], painLevel: report?.level ?? .some,
                                        context: modelContext, replacing: editing)
            }
        }
        savedCount += 1
        go(.done)
    }

    /// "Later" (and ✕ before saving): asked again in a few hours.
    private func later() {
        // From the pencil, ✕ just closes: what was saved before stays.
        if editing { finish(); return }
        if !SessionRemoval.isGone(session) { HealthWorkoutInbox.later(session) }
        finish()
    }

    private func finish() {
        if practicePending, let sportSlug, !SessionRemoval.isGone(session) {
            practicePending = false
            HealthWorkoutInbox.saveAsPractice(session, sportSlug: sportSlug, kind: practiceKind, rating: rating, context: modelContext)
        }
        onDone()
        dismiss()
    }

    /// The regions an exercise works, from its profile (as the gym planner reads them).
    static func regions(of item: CatalogueItem) -> Set<GymRegion> {
        let profile = item.planProfile
        var result: Set<GymRegion> = []
        if profile.isLower { result.insert(.lower) }
        if profile.isUpper, !profile.isLower { result.insert(.upper) }
        if profile.role == "trunk" { result.insert(.core) }
        return result
    }
}

/// A big square choice with an icon: tinted edge and glow when picked.
struct IconTile: View {
    let symbol: String
    let title: String
    let detail: String?
    let tint: Color
    let isSelected: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            HStack(alignment: .top) {
                // V9: a thin glyph in a glass circle (no tinted tile); the pick shows by the plate and the check puck.
                // Glyph and circle as in `OptionRow`, so tiles and rows on one page match.
                Image(systemName: symbol)
                    .font(.system(size: 19, weight: .regular))
                    .foregroundStyle(isSelected ? AppTheme.ink : tint)
                    .frame(width: 44, height: 44)
                    .background(AppTheme.glass, in: Circle())
                    .overlay { Circle().strokeBorder(AppTheme.glassEdge, lineWidth: 1) }
                Spacer(minLength: 0)
                CheckPuck(on: isSelected)
            }
            VStack(alignment: .leading, spacing: Space.xxs) {
                Text(title)
                    .font(.title3.weight(isSelected ? .semibold : .medium))
                    .foregroundStyle(AppTheme.ink)
                if let detail {
                    Text(detail)
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.secondaryText)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(Layout.tile)
        // Every tile of a grid the same height: room for a two-line detail in each
        // (16 + 44 glyph + 12 + title + 4 + two lines + 16).
        .frame(maxWidth: .infinity, minHeight: 160, alignment: .topLeading)
        .selectableSurface(isSelected, shape: RoundedRectangle(cornerRadius: Radius.tile, style: .continuous))
        .contentShape(Rectangle())
        .animation(.easeOut(duration: 0.18), value: isSelected)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// "How hard?" in five words (F034, canon conflict 13): Very easy, Easy, Medium, Hard, As hard as I can, saved as 2, 3, 5, 7, 9.
/// Nothing is chosen before a tap; the watch's reading is a small label on its row. "Pick a number instead" keeps the 0–10
/// grid, and the choice is remembered.
struct EffortChoice: View {
    @Binding var rating: Int?
    var estimate: Int? = nil
    /// After a run, a practice or a game the small lines speak about breath.
    var breath = false
    @AppStorage("ui.effortByNumber") private var byNumber = false

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            if byNumber {
                EffortScale(rating: $rating, estimate: estimate)
            } else {
                ForEach(EffortWord.allCases) { row($0) }
            }
            QuietLink(byNumber ? "Pick a word instead" : "Pick a number instead") { byNumber.toggle() }
        }
    }

    private func row(_ word: EffortWord) -> some View {
        // A number picked before still shows its word.
        let selected = rating.map(EffortWord.of) == word
        return Button { rating = word.rawValue } label: {
            HStack(alignment: .firstTextBaseline, spacing: Space.s) {
                VStack(alignment: .leading, spacing: Space.xxs) {
                    Text(word.title).font(.body.weight(.medium)).foregroundStyle(AppTheme.ink)
                    Text(word.detail(breath: breath)).font(.subheadline).foregroundStyle(AppTheme.secondaryText)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if estimate.map(EffortWord.of) == word {
                    Label("Your watch says this", systemImage: "applewatch").font(.footnote).foregroundStyle(AppTheme.secondaryText)
                }
            }
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .frame(minHeight: 56)
            .padding(.horizontal, Layout.tile)
            .padding(.vertical, Space.xs)
            .selectableSurface(selected, shape: RoundedRectangle(cornerRadius: Radius.control, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.pressable)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier("effort.\(word.rawValue)")
    }
}

/// The session-effort scale (CR-10, Foster): the chosen number big with Foster's word and how it feels;
/// 0–10 as one neutral row of tiles, the picked one lit (unslop, 2026-12-01: no rainbow).
/// Shared by the workout check and the evening's practice.
struct EffortScale: View {
    @Binding var rating: Int?
    /// A measured hint (heart rate), shown as a dot — never pre-picked.
    var estimate: Int?
    var estimateNote: String?

    var body: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            HStack(alignment: .firstTextBaseline, spacing: Space.s) {
                // Always in place (a dash before a pick), so the grid below never moves under the finger.
                Text(rating.map(String.init) ?? "–")
                    .font(.system(size: 64, weight: .thin).monospacedDigit())
                    .foregroundStyle(rating == nil ? AppTheme.mutedText : AppTheme.ink)
                    .contentTransition(.numericText())
                    .accessibilityHidden(rating == nil)
                VStack(alignment: .leading, spacing: Space.xxs) {
                    Text(rating.map(WorkoutTagging.word) ?? "Pick a number")
                        .font(.title3.weight(.medium))
                        .foregroundStyle(AppTheme.ink)
                    Text(rating.map(WorkoutTagging.feel) ?? "0 is rest, 10 is the hardest you can go")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.secondaryText)
                        .lineLimit(2, reservesSpace: true)
                }
            }
            .animation(.smooth(duration: 0.2), value: rating)
            // Two full rows, no orphan: 0–5 over 6–10, each row spanning the width.
            VStack(spacing: Space.s) {
                HStack(spacing: Space.s) {
                    ForEach(0...5, id: \.self) { value in tile(value) }
                }
                HStack(spacing: Space.s) {
                    ForEach(6...10, id: \.self) { value in tile(value) }
                }
            }
            if let estimateNote {
                Label(estimateNote, systemImage: "heart.text.square")
                    .font(.footnote)
                    .foregroundStyle(AppTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func tile(_ value: Int) -> some View {
        // Unslop (2026-12-01): one neutral scale, the picked number lit — not a rainbow.
        let selected = rating == value
        return Button { rating = value } label: {
            Text("\(value)")
                .font(.title3.weight(.medium).monospacedDigit())
                .foregroundStyle(selected ? AppTheme.onAccent : AppTheme.ink)
                .frame(maxWidth: .infinity, minHeight: 56)
                // V9: a compact value grid — charcoal for the pick, glass for the rest.
                .background(selected ? AppTheme.accent : AppTheme.glass, in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: Radius.control, style: .continuous)
                        .strokeBorder(selected ? Color.clear : AppTheme.glassEdge, lineWidth: 1)
                }
                .overlay(alignment: .topTrailing) {
                    if estimate == value {
                        Circle().fill(selected ? AppTheme.onAccent : AuraTone.training.mark).frame(width: 6, height: 6).padding(Space.xs)
                    }
                }
                .animation(.easeOut(duration: 0.15), value: selected)
        }
        .buttonStyle(.pressable)
        .accessibilityLabel("\(value), \(AppLanguage.t(WorkoutTagging.word(value)))")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
