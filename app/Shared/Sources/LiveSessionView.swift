import SwiftData
import SwiftUI
#if os(iOS)
import UIKit
#endif
#if canImport(UserNotifications)
import UserNotifications
#endif

/// §15: "The live session screen gets the most attention after Today:
/// current item with its pose animation and muscle map, prefilled targets
/// from last time, big steppers, an automatic rest timer, collapsible cues,
/// next and previous. One-handed, sweaty-hands, glanceable, screen stays
/// awake. It ends with the single RPE question and nothing else."
///
/// Started from today's plan it walks that plan item by item; started empty
/// ("Log a workout") it's a free log where exercises are added as you go.
@MainActor
public struct LiveSessionView: View {
    let athlete: Athlete
    let apiClient: APIClient
    let planned: GeneratedSession?
    /// Which kind of workout this is, for the Progress calendar's colours.
    let kind: WorkoutKind?

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    /// The main button just changed (set → rest, start → done): taps wait half a second.
    @State private var actionGuardUntil = Date.distantPast
    @State private var session: Session?
    @State private var catalogue = Catalogue()
    @State private var queue: [GeneratedPlannedItem] = []
    @State private var index = 0
    /// Sets logged per queue position (an exercise that appears twice counts twice).
    @State private var setsLogged: [Int: Int] = [:]
    /// Positions the athlete skipped (count as done for finishing).
    @State private var skipped: Set<Int> = []
    /// The picker replaces the current exercise instead of adding one.
    @State private var swapping = false
    @State private var reps = 8
    @State private var weightKg: Double = 0
    @State private var seconds = 30
    @State private var distanceM: Double = 20
    @State private var contacts = 10
    @State private var restRemaining = 0
    @State private var restTotal = 0
    /// When the rest ends — the clock follows this, so a locked phone doesn't pause it.
    @State private var restEndsAt: Date?
    @Environment(\.scenePhase) private var scenePhase
    @State private var restTask: Task<Void, Never>?
    @State private var showingCues = false
    @State private var showingPicker = false
    @State private var showingList = false
    @State private var showingEndOptions = false
    @State private var showingRPE = false
    /// Nothing is picked for the athlete: nil until they rate it, and saved as nil when they don't.
    @State private var rpe: Int?
    /// Heart rate's hint, a dot on the scale; never the answer.
    @State private var effortHint: Int?
    /// Seconds the app was gone during this workout (`OpenWorkout`).
    @State private var awaySeconds = 0.0
    @State private var loggedCount = 0
    @State private var restEndedCount = 0
    @State private var startedAt = Date.now
    /// Why today's target differs from last time (progressive overload).
    @State private var targetNote: String?
    /// "Last time: 3 × 8 · 40 kg" — what this exercise was the last time.
    @State private var lastTimeNote: String?
    /// "New best: 45 kg" after a set heavier than ever before.
    @State private var bestNote: String?
    @State private var bestCount = 0
    @State private var heartRate: HeartRateSummary?
    /// Talking mid-workout (owner, 2026-11-27): what was heard, shown for a moment.
    @State private var voiceNote: String?
    @State private var voiceNoteCount = 0
    /// "My knee hurts": the stop-and-get-checked prompt for that place.
    @State private var painHeard: PainArea?
    /// "Something hurts?" tapped: the place picker, then the same prompt as said out loud.
    @State private var showingPainPicker = false
    @State private var painPicked: PainArea?
    /// The steppers open only when the values are tapped (W2); a first loaded set opens them itself.
    @State private var editingDose = false
    /// "Add weight" on a bodyweight exercise.
    @State private var addingWeight = false
    /// A timed set running by the clock (holds, stretches): start, switch sides, saved at zero.
    @State private var hold: HoldClock?
    @State private var holdReading: HoldClock.Reading?
    @State private var holdTask: Task<Void, Never>?
    @State private var holdPhaseCount = 0
    /// The set just saved, for a few seconds: "Saved · Undo" undoes a mistaken tap.
    @State private var undoable: UndoableSet?
    @State private var undoTask: Task<Void, Never>?

    /// Training is held or nothing in this workout may be done (`TrainingGate`): the page that says so replaces the workout.
    @State private var safety: StartCheck?

    struct UndoableSet {
        let position: Int
        let set: SetLog
        let wasBest: Bool
    }
    #if os(iOS) && !APP_EXTENSION
    @StateObject private var voice = WorkoutVoiceListener()
    #endif
    @AppStorage(WeightUnit.storageKey) private var unitRaw = WeightUnit.current.rawValue

    private var unit: WeightUnit { WeightUnit(rawValue: unitRaw) ?? .kg }

    /// Every planned set is logged — time to finish.
    private var allDone: Bool {
        !queue.isEmpty && queue.indices.allSatisfy { isFinished($0) }
    }

    private func isFinished(_ position: Int) -> Bool {
        skipped.contains(position) || setsLogged[position, default: 0] >= queue[position].dose.sets
    }

    /// An interrupted workout to carry on: its sets stay, the rest continues.
    let resuming: Session?

    public init(athlete: Athlete, apiClient: APIClient, planned: GeneratedSession? = nil, kind: WorkoutKind? = nil,
                resuming: Session? = nil) {
        self.resuming = resuming
        self.athlete = athlete
        self.apiClient = apiClient
        self.planned = planned
        self.kind = kind
    }

    private var current: GeneratedPlannedItem? {
        queue.indices.contains(index) ? queue[index] : nil
    }

    private var currentItem: CatalogueItem? {
        current.flatMap { catalogue.item($0.itemSlug) }
    }

    private var totalTargetSets: Int {
        max(queue.reduce(0) { $0 + $1.dose.sets }, 1)
    }

    private var totalLogged: Int {
        setsLogged.values.reduce(0, +)
    }

    public var body: some View {
        VStack(spacing: 0) {
            topBar
            if let safety, safety.isBlocked {
                heldState(safety)
            } else if let current {
                // V8, one screen: everything a set needs is visible without
                // scrolling — what it is, how it looks, the set and the dose,
                // what comes next. Details open on a tap.
                // One hero per state (W1): the set's values on the card; the
                // steppers only after a tap on them.
                VStack(alignment: .leading, spacing: Space.s) {
                    itemHeader(current)
                    figurePanel
                        .frame(minHeight: 96, maxHeight: .infinity)
                    statusCard(current)
                    if editingDose && !allDone && hold == nil {
                        doseControls(current)
                            .transition(.moving(.opacity.combined(with: .move(edge: .top))))
                    }
                }
                .pageMargins()
                .padding(.bottom, Space.xs)
                .animation(.easeInOut(duration: 0.3), value: restRemaining > 0)
                .animation(.easeInOut(duration: 0.3), value: index)
                .animation(.easeInOut(duration: 0.25), value: editingDose)
                .animation(.easeInOut(duration: 0.3), value: hold == nil)
                bottomBar(current)
            } else {
                emptyState
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .appScreen()
        .sensoryFeedback(Haptics.saved, trigger: loggedCount)
        .sensoryFeedback(Haptics.attention, trigger: restEndedCount)
        .sensoryFeedback(Haptics.clock, trigger: holdPhaseCount)
        .task { await start() }
        // Locked or left during a rest or a hold: one alert when it's over (none while watching).
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                RestAlarm.cancel()
            } else if restRemaining > 0 {
                RestAlarm.schedule(at: restEndsAt)
            } else if let hold {
                RestAlarm.schedule(at: hold.endsAt, title: "Time's up", body: "Set done.")
            }
        }
        .onChange(of: scenePhase) { _, _ in saveOpenWorkout() }
        // Told something in between (the check-in, Tell ATHLE, the Watch): the workout is checked again.
        .onChange(of: scenePhase) { _, phase in if phase == .active { checkAgain() } }
        .onReceive(NotificationCenter.default.publisher(for: WeeklyPlan.inputsChanged)) { _ in checkAgain() }
        .onChange(of: queue) { _, _ in saveOpenWorkout() }
        .onChange(of: skipped) { _, _ in saveOpenWorkout() }
        .onChange(of: loggedCount) { _, _ in saveOpenWorkout() }
        // Pain stops the clock first; the prompt decides what happens next.
        .onChange(of: painHeard) { _, area in
            if area != nil { cancelHold() }
        }
        .onChange(of: session?.persistentModelID) { _, id in SessionLogger.openOnScreen = id }
        .onDisappear {
            SessionLogger.openOnScreen = nil
            restTask?.cancel()
            holdTask?.cancel()
            undoTask?.cancel()
            setIdleTimerDisabled(false)
            #if os(iOS) && !APP_EXTENSION
            voice.stop()
            #endif
        }
        #if os(iOS) && !APP_EXTENSION
        .onAppear { voice.onCommand = { applyVoice($0) } }
        .onChange(of: voice.status) { _, status in
            if case .unavailable(let reason) = status { showVoiceNote(reason) }
        }
        #endif
        .overlay(alignment: .top) {
            if let voiceNote {
                Label(voiceNote, systemImage: "waveform")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.onAccent)
                    .padding(.horizontal, Space.m)
                    .frame(minHeight: 40)
                    .background(AppTheme.accent.opacity(0.92), in: Capsule())
                    // Just under the top bar.
                    .padding(.top, Layout.barTop + Layout.barButton + Space.xs)
                    .transition(.moving(.move(edge: .top).combined(with: .opacity)))
                    .accessibilityAddTraits(.isStaticText)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: voiceNote)
        .alert(painHeard == .head ? "Stop training now" : "Stop this exercise", isPresented: Binding(
            get: { painHeard != nil }, set: { if !$0 { painHeard = nil } })) {
            if painHeard != .head {
                Button("Skip this exercise") {
                    let area = painHeard
                    recordPain()
                    skipCurrent()
                    if let area { leaveOut(area) }
                }
            }
            Button("End the workout", role: .destructive) {
                recordPain()
                if totalLogged == 0 { discard() } else { showingRPE = true }
            }
            if painHeard != .head {
                Button("It's fine, keep going", role: .cancel) { painHeard = nil }
            }
        } message: {
            Text(painHeard == .head
                 ? "A knock to the head or feeling dizzy means no more training today. Tell a coach or parent now."
                 : "Pain means stop. Tell a coach, athletic trainer or parent, and get it checked if it doesn't go away. Today's plan will leave it alone.")
        }
        .sheet(isPresented: $showingPicker) {
            // Phase 2.5: the same rules the plan was built with — a swap offers only same-purpose, eligible
            // replacements; an addition leaves out what today's safety rules keep out. Both checked again on the tap.
            let check = TodayEngine.substitutionCheck(athlete: athlete, catalogue: catalogue, requested: planned?.decision?.sessionType)
            ExercisePickerSheet(catalogue: catalogue, sports: SportVisibility.sports(for: athlete),
                                swapOptions: swapping ? current.flatMap { c in check?.options(for: c.itemSlug, in: Set(queue.map(\.itemSlug))) } : nil,
                                isBlocked: { check?.additionBlocked($0) != nil },
                                refusal: { item in pickRefusal(item) }) { item in
                if swapping { swap(to: item) } else { add(item) }
                swapping = false
            }
        }
        .sheet(isPresented: $showingPainPicker, onDismiss: {
            // The prompt only after the sheet has gone, so it always shows.
            if let painPicked { painHeard = painPicked }
            painPicked = nil
        }) {
            painPickerSheet
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showingCues) {
            HowToSheet(item: currentItem) { showingCues = false }
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showingList) {
            exerciseListSheet
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showingRPE) {
            RPEPromptView(rpe: $rpe, estimate: effortHint, heartRate: heartRate, recap: recap(), onKeepTraining: { showingRPE = false }) { finish() }
                .task {
                    guard let session else { return }
                    EffortProvenance.markOpenQuestion()
                    heartRate = await HealthKitManager.shared.heartRate(from: session.startedAt, to: .now)
                    // A watch saw the effort: a hint beside the scale, how it felt decides.
                    if let heartRate {
                        effortHint = WearableLoad.effort(averageHeartRate: Double(heartRate.average), minutes: activeMinutes,
                                                         age: PlanGenerator.ageInYears(birthDate: athlete.birthDate, now: .now))
                    }
                }
                .presentationDetents([.large])
                .interactiveDismissDisabled()
        }
        .confirmationDialog("End this session?", isPresented: $showingEndOptions, titleVisibility: .visible) {
            Button("Something hurts") { openPainPicker() }
            Button("Finish and save") { finishWorkout() }
            Button("Discard session", role: .destructive) { discard() }
            Button("Keep training", role: .cancel) {}
        }
    }

    // MARK: - Chrome

    /// One exit, the clock, the options (W6, W12); the segments open the list.
    private var topBar: some View {
        VStack(spacing: Space.xxs) {
            // The popup bar every flow shares: ✕ left (the only exit), ⋯ right, the clock where a title would sit.
            SheetTopBar(leading: .close, leadingLabel: "End session", onLeading: {
                if totalLogged == 0 {
                    discard()
                } else {
                    showingEndOptions = true
                }
            }) {
                #if os(iOS) && !APP_EXTENSION
                if voice.isListening {
                    // Only while listening: a small pill, tap to stop.
                    Button { voice.toggle() } label: {
                        Label("Listening", systemImage: "waveform")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(AppTheme.ink)
                            .padding(.horizontal, Space.s)
                            .frame(minHeight: 36)
                            .background(AppTheme.glass, in: Capsule())
                            .overlay { Capsule().strokeBorder(AppTheme.glassEdge, lineWidth: 1) }
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.pressable)
                    .accessibilityLabel("Stop listening")
                    .transition(.opacity)
                }
                #endif
                if current != nil, safety?.isBlocked != true {
                    exerciseMenu(done: setsLogged[index, default: 0])
                }
            }
            .overlay(alignment: .top) {
                TimelineView(.periodic(from: startedAt, by: 1)) { context in
                    Text(elapsedText(context.date))
                        .scaledFont(size: 20, weight: .regular, relativeTo: .title3, monospacedDigit: true)
                        .foregroundStyle(AppTheme.ink)
                        .accessibilityLabel("Time")
                        .accessibilityValue(elapsedText(context.date))
                }
                .frame(height: Layout.barButton)
                .padding(.top, Layout.barTop)
                .allowsHitTesting(false)
            }
            if !queue.isEmpty, safety?.isBlocked != true {
                Button { showingList = true } label: {
                    segments
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.pressable)
                .accessibilityLabel("All exercises")
                .accessibilityValue(tr("Exercise \(index + 1) of \(queue.count), \(totalLogged) of \(totalTargetSets) sets done"))
                .pageMargins()
            }
        }
        .padding(.bottom, Space.xs)
    }

    /// One bar per exercise, filling set by set; the current one in ember.
    private var segments: some View {
        HStack(spacing: Space.xxs) {
            ForEach(Array(queue.enumerated()), id: \.offset) { position, item in
                let fraction = Double(min(setsLogged[position, default: 0], max(item.dose.sets, 1))) / Double(max(item.dose.sets, 1))
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(AppTheme.ink.opacity(position == index ? 0.28 : 0.14))
                        Capsule()
                            .fill(skipped.contains(position) && fraction < 1 ? AppTheme.ink.opacity(0.3) : AuraTone.training.mark)
                            .frame(width: geo.size.width * (skipped.contains(position) && fraction < 1 ? 1 : fraction))
                    }
                }
                .frame(height: 4)   // drawing: the progress track, as thin as StepProgressBar
            }
        }
        .animation(.easeOut(duration: 0.4), value: totalLogged)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(tr("Exercise \(index + 1) of \(queue.count), \(totalLogged) of \(totalTargetSets) sets done"))
    }

    /// Minutes on the workout so far, without the time the app was closed.
    private var activeMinutes: Int {
        Int(OpenWorkout.activeSeconds(start: session?.startedAt ?? startedAt, now: .now, away: awaySeconds) / 60)
    }

    /// Keeps what's left of the workout, in case the app is closed (`OpenWorkout`).
    private func saveOpenWorkout() {
        guard let session, session.endedAt == nil else { return }
        OpenWorkoutStore.save(OpenWorkout(sessionID: session.clientId, title: planned?.title ?? "", items: queue, skipped: skipped.sorted(),
                                          decision: planned?.decision, lastActive: .now, awaySeconds: awaySeconds))
    }

    private func elapsedText(_ now: Date) -> String {
        let total = Int(OpenWorkout.activeSeconds(start: startedAt, now: now, away: awaySeconds))
        return String(format: "%d:%02d", total / 60, total % 60)
    }

    /// "3 of 8 · Power", the name big, and one small note before the first
    /// set (a target or last time). A new best shows in the rest (W10).
    private func itemHeader(_ current: GeneratedPlannedItem) -> some View {
        let done = setsLogged[index, default: 0]
        return HStack(alignment: .top, spacing: Space.s) {
            VStack(alignment: .leading, spacing: Space.xxs) {
                HStack(spacing: Space.xxs) {
                    Text(tr("\(index + 1) of \(queue.count)"))
                        .foregroundStyle(AppTheme.secondaryText)
                    if let whyLine {
                        Text("·").foregroundStyle(AppTheme.secondaryText)
                        Text(whyLine).foregroundStyle(AuraTone.training.mark)
                    }
                }
                .font(.subheadline.weight(.semibold))
                Text(currentItem?.name ?? displayName(forSlug: current.itemSlug))
                    .scaledFont(size: 30, weight: .regular, relativeTo: .largeTitle)
                    .tracking(-0.7)
                    .foregroundStyle(AppTheme.ink)
                    .lineLimit(2)
                    .minimumScaleFactor(0.7)
                    .accessibilityAddTraits(.isHeader)
                    .contentTransition(.opacity)
                if let note = (done == 0 && restRemaining == 0 && hold == nil ? (targetNote ?? lastTimeNote) : nil) {
                    Text(note)
                        .font(.footnote)
                        .foregroundStyle(AppTheme.secondaryText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
            }
            Spacer(minLength: 0)
        }
        .sensoryFeedback(Haptics.done, trigger: bestCount) { old, new in new > old }
    }

    @ViewBuilder
    private func exerciseMenu(done: Int) -> some View {
        #if os(iOS)
        Menu {
            if !isFinished(index) {
                if done == 0 {
                    Button { swapping = true; showingPicker = true } label: { Label("Swap exercise", systemImage: "arrow.triangle.2.circlepath") }
                }
                Button { skipCurrent() } label: { Label("Skip exercise", systemImage: "forward.end") }
            }
            Button { showingPicker = true } label: { Label("Add an exercise", systemImage: "plus") }
            Button { showingList = true } label: { Label("All exercises", systemImage: "list.bullet") }
            Button { showingCues = true } label: { Label("How to do it", systemImage: "figure.mixed.cardio") }
            #if !APP_EXTENSION
            Button {
                let wasListening = voice.isListening
                voice.toggle()
                if !wasListening { showVoiceNote("Listening: say \u{201C}that was heavy\u{201D}, \u{201C}two more\u{201D}, \u{201C}skip\u{201D}") }
            } label: {
                Label(voice.isListening ? "Stop listening" : "Talk to ATHLE", systemImage: voice.isListening ? "mic.slash" : "mic")
            }
            #endif
            Button { openPainPicker() } label: { Label("Something hurts", systemImage: "cross.case") }
            Picker("Weights in", selection: $unitRaw) {
                ForEach(WeightUnit.allCases, id: \.self) { option in
                    Text(option == .lb ? "Pounds (lb)" : "Kilograms (kg)").tag(option.rawValue)
                }
            }
        } label: {
            CircleIconFace(systemImage: "ellipsis")
        }
        .accessibilityLabel("Exercise options")
        #else
        Button { showingCues = true } label: {
            Image(systemName: "ellipsis")
                .font(.headline)
                .foregroundStyle(AppTheme.ink)
        }
        .accessibilityLabel("How to do it")
        #endif
    }

    /// What the exercise is mainly for, in a word or two ("Power").
    private var whyLine: String? {
        // Conditioning is named by what the plan prescribes, as on the workout card ("Aerobic intervals"): the same bike
        // serves several kinds, so its own strongest quality said "Anaerobic" under an aerobic session.
        if current?.block == .conditioning, let type = planned?.decision?.conditioning { return type.title }
        guard let top = currentItem?.qualities.max(by: { $0.value < $1.value })?.key else { return nil }
        return qualitiesBySlug[top]?.shortName
    }

    /// How it looks: the moving figure and the first coaching cue under it.
    /// Tap for every cue and the muscles it works (W8).
    private var figurePanel: some View {
        Button { showingCues = true } label: {
            ZStack(alignment: .bottomLeading) {
                RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                    .fill(AppTheme.tile)
                    .overlay { RoundedRectangle(cornerRadius: Radius.card, style: .continuous).strokeBorder(AppTheme.glassEdge, lineWidth: 1) }
                Group {
                    if let pattern = currentItem?.posePattern {
                        RigPoseView(pattern: pattern, muscles: currentItem?.muscles ?? [:])
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else {
                        Color.clear
                    }
                }
                .padding(.horizontal, Layout.tile)
                .padding(.top, Space.s)
                // Room for the cue line under the figure.
                .padding(.bottom, Space.xxl)
                if let cue = currentItem?.cues.first {
                    HStack(spacing: Space.xxs) {
                        Text(cue)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.medium))
                            .accessibilityHidden(true)
                    }
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(AppTheme.secondaryText)
                    // On the card's text edge, like the set card's values under it.
                    .padding(.horizontal, Layout.card)
                    .padding(.bottom, Space.m)
                }
            }
            .id(current?.itemSlug)
            .transition(.opacity)
        }
        .buttonStyle(.pressable)
        .accessibilityLabel("How to do it")
    }

    // MARK: - Logging

    /// The set, the rest or "all done": one coloured card, the ring on the
    /// left where the eye lands, the dose and what's next beside it.
    @ViewBuilder
    private func statusCard(_ current: GeneratedPlannedItem) -> some View {
        if allDone {
            AuraCard(.game, focus: UnitPoint(x: 0.15, y: 0.5), radius: 160) {
                HStack(spacing: Space.m) {
                    Image(systemName: "checkmark")
                        .font(.system(size: 34, weight: .light))
                        .foregroundStyle(AppTheme.ink)
                        .frame(width: 76, height: 76)
                        .background(AppTheme.ink.opacity(0.18), in: Circle())
                    VStack(alignment: .leading, spacing: Space.xxs) {
                        Text("Every set done.")
                            .font(.title2)
                            .foregroundStyle(AppTheme.ink)
                        Text("Finish to save it — or add an exercise for more.")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.ink.opacity(0.78))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                }
            }
        } else if restRemaining > 0 {
            restCard
        } else if let hold, let holdReading {
            holdCard(hold, holdReading)
        } else {
            workCard(current)
        }
    }

    /// Whether this exercise gets a weight row (W3): real load, a weight used
    /// before, or "Add weight" tapped.
    private func showsWeightRow(_ item: GeneratedPlannedItem) -> Bool {
        addingWeight || LiveSet.showsWeight(kind: item.dose.kind, load: item.dose.load ?? currentItem?.defaultDose.load,
                                            equipment: currentItem?.equipment ?? [], weightKg: weightKg)
    }

    /// "8 reps · 60 kg", "0:30 each side": what this set asks, from the values
    /// that will be saved.
    private func valuesText(_ item: GeneratedPlannedItem) -> String {
        let text = LiveSet.values(kind: item.dose.kind, reps: reps,
                                  weight: showsWeightRow(item) && weightKg > 0 ? unit.format(kg: weightKg) : nil,
                                  seconds: seconds, distance: Measure.distance(m: distanceM), contacts: contacts,
                                  perSide: item.dose.perSide == true)
        return text.isEmpty ? DoseFormatter.text(item.dose) : text
    }

    /// The values as the card's hero; a tap opens the steppers (W2).
    private func valuesButton(_ item: GeneratedPlannedItem, size: CGFloat) -> some View {
        let text = valuesText(item)
        return Button {
            editingDose.toggle()
        } label: {
            HStack(alignment: .firstTextBaseline, spacing: Space.xs) {
                Text(text)
                    .scaledFont(size: size, weight: .light, relativeTo: .title, monospacedDigit: true)
                    .foregroundStyle(AppTheme.ink)
                    .lineLimit(2)
                    .minimumScaleFactor(0.6)
                    .contentTransition(.numericText())
                Image(systemName: editingDose ? "chevron.up" : "pencil")
                    .scaledFont(size: size * 0.5, weight: .regular, relativeTo: .title)
                    .foregroundStyle(AppTheme.secondaryText)
                    .accessibilityHidden(true)
            }
            .frame(minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.pressable)
        .animation(.smooth(duration: 0.2), value: text)
        .accessibilityLabel(text)
        .accessibilityHint(editingDose ? "Hides the controls" : "Change it")
    }

    /// The working set: ember, the values big; the set ring only with more
    /// than one set; one effort line and the one "Then" (W5).
    private func workCard(_ current: GeneratedPlannedItem) -> some View {
        let done = setsLogged[index, default: 0]
        let sets = max(current.dose.sets, 1)
        let finished = done >= current.dose.sets
        return AuraCard(.training, focus: UnitPoint(x: 0.18, y: 0.5), radius: 170) {
            HStack(spacing: Space.m) {
                if LiveSet.showsRing(sets: current.dose.sets) {
                    RingTimer(progress: Double(min(done, sets)) / Double(sets),
                              value: finished ? "✓" : "\(min(done + 1, sets))",
                              unit: finished ? "" : "/\(sets)",
                              caption: "Set", size: 104)
                }
                VStack(alignment: .leading, spacing: Space.xxs) {
                    valuesButton(current, size: 30)
                    if let ramp = current.rampSets, ramp > 0, setsLogged[index, default: 0] == 0 {
                        Text(ramp == 1 ? "First, one lighter warm-up set." : "First, two lighter warm-up sets, the second close to your working weight.")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.secondaryText)
                            .lineLimit(2)
                            .minimumScaleFactor(0.8)
                    }
                    if let effort = current.effort {
                        Text(effort)
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.ink.opacity(0.8))
                            .lineLimit(2)
                            .minimumScaleFactor(0.8)
                    }
                    if let line = workDetailLine(current, done: done) {
                        Text(line)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(AppTheme.ink.opacity(0.7))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                }
                Spacer(minLength: 0)
            }
        }
    }

    /// A timed set running: the clock in the ring, the side, "switch sides".
    private func holdCard(_ clock: HoldClock, _ reading: HoldClock.Reading) -> some View {
        let caption: String
        let title: String
        switch reading.phase {
        case .switchSides:
            caption = "Switch"
            title = "Switch sides."
        case .work(let side):
            caption = clock.perSide ? (side == 0 ? "Side 1" : "Side 2") : "Hold"
            title = clock.perSide ? (side == 0 ? "First side." : "Second side.") : "Keep going."
        }
        return AuraCard(.training, focus: UnitPoint(x: 0.18, y: 0.5), radius: 170) {
            HStack(spacing: Space.m) {
                RingTimer(progress: reading.total > 0 ? Double(reading.remaining) / Double(reading.total) : 0,
                          value: LiveSet.clock(reading.remaining), caption: caption, size: 112, countdown: true)
                VStack(alignment: .leading, spacing: Space.xxs) {
                    Text(title)
                        .font(.title2)
                        .foregroundStyle(AppTheme.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Text("Saves itself at zero.")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.ink.opacity(0.75))
                        .lineLimit(2)
                }
                Spacer(minLength: 0)
            }
            .accessibilityElement(children: .combine)
        }
    }

    /// "Then: rest 90 s" — or the next exercise on the last set.
    private func workDetailLine(_ current: GeneratedPlannedItem, done: Int) -> String? {
        if done + 1 >= current.dose.sets, let next = nextOpenName {
            return tr("Then: \(next)")
        } else if current.restSec > 0, done < current.dose.sets {
            return tr("Then: rest \(current.restSec) s")
        }
        return nil
    }

    /// The next exercise still open after this one.
    private var nextOpenPosition: Int? {
        queue.indices.first(where: { $0 > index && !isFinished($0) })
            ?? queue.indices.first(where: { $0 != index && !isFinished($0) })
    }

    private var nextOpenName: String? {
        guard let next = nextOpenPosition else { return nil }
        return catalogue.item(queue[next].itemSlug)?.name ?? displayName(forSlug: queue[next].itemSlug)
    }

    /// What comes when the rest is over: "Next: set 3 of 4".
    private var restNextLine: String? {
        guard let current else { return nil }
        let done = setsLogged[index, default: 0]
        guard done < current.dose.sets else { return nextOpenName.map { tr("Next: \($0)") } }
        return tr("Next: set \(done + 1) of \(current.dose.sets)")
    }

    /// The rest: calm blue, the countdown inside the ring.
    private var restCard: some View {
        AuraCard(.body, focus: UnitPoint(x: 0.18, y: 0.5), radius: 170) {
            HStack(spacing: Space.m) {
                RingTimer(progress: restTotal > 0 ? Double(restRemaining) / Double(restTotal) : 0,
                          value: String(format: "%d:%02d", restRemaining / 60, restRemaining % 60),
                          caption: "Rest", size: 112, countdown: true)
                VStack(alignment: .leading, spacing: Space.xs) {
                    // A new best is told here, between sets (W10).
                    if let bestNote {
                        Label(bestNote, systemImage: "trophy.fill")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(AppTheme.amber)
                            .lineLimit(2)
                            .minimumScaleFactor(0.85)
                    }
                    if let restNextLine {
                        Text(restNextLine)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(AppTheme.ink.opacity(0.8))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    // The next set's values, changeable now.
                    if let current {
                        valuesButton(current, size: 22)
                    }
                    HStack(spacing: Space.xs) {
                        restAdjustButton(-15)
                        restAdjustButton(15)
                    }
                }
                Spacer(minLength: 0)
            }
        }
    }

    /// −15 s / +15 s on the rest; down to zero ends it.
    private func restAdjustButton(_ delta: Int) -> some View {
        Button {
            if delta < 0, restRemaining + delta <= 0 {
                endRest(silently: true)
                return
            }
            restEndsAt = (restEndsAt ?? .now).addingTimeInterval(Double(delta))
            restRemaining += delta
            if delta > 0 { restTotal += delta }
            updateActivity()
        } label: {
            Text(delta < 0 ? "\u{2212}15 s" : "+15 s")
                .font(.subheadline.weight(.semibold).monospacedDigit())
                .foregroundStyle(AppTheme.ink)
                .padding(.horizontal, Space.s)
                .frame(minWidth: 64, minHeight: 44)
                .background(AppTheme.glass, in: Capsule())
                .overlay { Capsule().strokeBorder(AppTheme.glassEdge, lineWidth: 1) }
        }
        .buttonStyle(.pressable)
        .accessibilityLabel(delta < 0 ? "15 seconds less rest" : "15 seconds more rest")
    }

    /// Reps and weight side by side (or seconds, distance, contacts).
    @ViewBuilder
    private func doseControls(_ current: GeneratedPlannedItem) -> some View {
        switch current.dose.kind {
        case "reps":
            let weightRow = showsWeightRow(current)
            VStack(alignment: .leading, spacing: Space.xs) {
                HStack(spacing: Space.s) {
                    DoseStepper(label: "Reps", value: "\(reps)", onMinus: { reps = max(1, reps - 1) }, onPlus: { reps = min(100, reps + 1) })
                    if weightRow {
                        DoseStepper(label: "Weight", value: weightKg < 0.1 ? "None" : unit.format(kg: weightKg),
                                    onMinus: { weightKg = max(0, weightKg - unit.stepKg) }, onPlus: { weightKg = min(400, weightKg + unit.stepKg) })
                    }
                }
                if !weightRow {
                    Button { addingWeight = true } label: {
                        Label("Add weight", systemImage: "plus")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(AppTheme.secondaryText)
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.pressable)
                    // On the steppers' label edge.
                    .padding(.leading, Space.xs)
                }
            }
        case "time":
            DoseStepper(label: "Seconds", value: "\(seconds)", onMinus: { seconds = max(5, seconds - 5) }, onPlus: { seconds = min(900, seconds + 5) })
        case "distance":
            DoseStepper(label: "Distance", value: Measure.distance(m: distanceM), onMinus: { distanceM = max(5, distanceM - 5) }, onPlus: { distanceM = min(2000, distanceM + 5) })
        case "contacts":
            DoseStepper(label: "Contacts", value: "\(contacts)", onMinus: { contacts = max(1, contacts - 1) }, onPlus: { contacts = min(100, contacts + 1) })
        default:
            EmptyView()
        }
    }

    /// "Something hurts?": where, head first; then the same stop prompt as
    /// pain said out loud — never a diagnosis (W11).
    private var painPickerSheet: some View {
        VStack(spacing: 0) {
            SheetTopBar(onLeading: { showingPainPicker = false })
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s) {
                    QuestionTitle("Where does it hurt?",
                                  hint: "Pain means stop. Pick the place and the next workouts leave it alone.")
                        .padding(.bottom, Space.s)
                    ForEach(PainArea.allCases) { area in
                        Button {
                            painPicked = area
                            showingPainPicker = false
                        } label: {
                            HStack(spacing: Space.s) {
                                Text(area == .head ? "Head \u{2014} a knock or feeling dizzy" : area.title)
                                    .font(.body.weight(area == .head ? .semibold : .regular))
                                    .foregroundStyle(area == .head ? AppTheme.danger : AppTheme.ink)
                                    .multilineTextAlignment(.leading)
                                Spacer(minLength: Space.xs)
                                Image(systemName: "chevron.right")
                                    .font(.footnote.weight(.medium))
                                    .foregroundStyle(AppTheme.secondaryText)
                                    .accessibilityHidden(true)
                            }
                            .padding(.horizontal, Layout.tile)
                            .frame(minHeight: 56)
                            .background(AppTheme.glass, in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous))
                            .overlay { RoundedRectangle(cornerRadius: Radius.control, style: .continuous).strokeBorder(AppTheme.glassEdge, lineWidth: 1) }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.pressable)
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

    /// All exercises: tap one to go there; add another at the end.
    private var exerciseListSheet: some View {
        VStack(spacing: 0) {
            SheetTopBar(onLeading: { showingList = false })
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    ScreenTitle("This workout")
                        .padding(.bottom, Space.xl)
                    ForEach(Array(queue.enumerated()), id: \.offset) { position, item in
                        let done = setsLogged[position, default: 0]
                        let finished = done >= item.dose.sets
                        Button {
                            showingList = false
                            // Left out for safety stays left out, also from the list.
                            if let reason = safetyRefusal(position) { showVoiceNote(reason.sentence) } else { jump(to: position) }
                        } label: {
                            HStack(spacing: Space.m) {
                                // V9: done = green, here = the charcoal puck, the rest glass.
                                ZStack {
                                    Circle()
                                        .fill(finished ? AppTheme.green : (position == index ? AppTheme.accent : AppTheme.glass))
                                    Circle()
                                        .strokeBorder(finished || position == index ? Color.clear : AppTheme.glassEdge, lineWidth: 1)
                                    if finished {
                                        Image(systemName: "checkmark").font(.caption.weight(.semibold)).foregroundStyle(AppTheme.onAccent)
                                    } else {
                                        Text("\(position + 1)").font(.footnote.weight(.medium).monospacedDigit())
                                            .foregroundStyle(position == index ? AppTheme.onAccent : AppTheme.ink)
                                    }
                                }
                                // The rows' one glyph column.
                                .frame(width: 28, height: 28)
                                .accessibilityHidden(true)
                                VStack(alignment: .leading, spacing: Space.xxs) {
                                    Text(catalogue.item(item.itemSlug)?.name ?? displayName(forSlug: item.itemSlug))
                                        .font(.body.weight(position == index ? .semibold : .regular))
                                        .foregroundStyle(AppTheme.ink)
                                        .lineLimit(1)
                                    Text(skipped.contains(position) && !finished ? "Skipped" : tr("\(DoseFormatter.text(item.dose)) · \(done) of \(countedNoun(item.dose.sets, "set"))"))
                                        .font(.footnote)
                                        .foregroundStyle(AppTheme.secondaryText)
                                        .lineLimit(1)
                                }
                                Spacer(minLength: 0)
                            }
                            .padding(.vertical, Space.xs)
                            .frame(minHeight: 56)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.pressable)
                    }
                    Button {
                        showingList = false
                        showingPicker = true
                    } label: {
                        Label("Add an exercise", systemImage: "plus")
                    }
                    .buttonStyle(.secondary)
                    .padding(.top, Space.m)
                }
                .pageMargins()
                .padding(.top, Layout.titleTop)
                .padding(.bottom, Space.xxl)
            }
            .scrollIndicators(.hidden)
        }
        .background(AppTheme.background.ignoresSafeArea())
    }

    /// One full-width action at the bottom centre (W1); "Something hurts?"
    /// always one tap away (W11), "Saved · Undo" for a moment after a set.
    /// Moving between exercises goes through the list (W7).
    private func bottomBar(_ current: GeneratedPlannedItem) -> some View {
        VStack(spacing: Space.xs) {
            HStack(spacing: Space.s) {
                if undoable != nil {
                    Button { undoLastSet() } label: {
                        Label("Saved \u{00B7} Undo", systemImage: "arrow.uturn.backward")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(AppTheme.ink)
                            .padding(.horizontal, Space.s)
                            .frame(minHeight: 36)
                            .background(AppTheme.glass, in: Capsule())
                            .overlay { Capsule().strokeBorder(AppTheme.glassEdge, lineWidth: 1) }
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.pressable)
                    .accessibilityLabel("Undo the last set")
                    .transition(.opacity)
                }
                Spacer(minLength: 0)
                if !allDone {
                    Button { openPainPicker() } label: {
                        Text("Something hurts?")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(AppTheme.secondaryText)
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.pressable)
                }
            }
            .animation(.easeInOut(duration: 0.2), value: undoable != nil)
            if allDone {
                Button { finishWorkout() } label: { HeroCTALabel("Finish workout") }
                    .buttonStyle(.primary)
            } else if restRemaining > 0 {
                Button("Skip rest") { if Date.now >= actionGuardUntil { endRest(silently: true) } }
                    .buttonStyle(.secondary)
            } else if hold != nil {
                Button { if Date.now >= actionGuardUntil { finishHold(at: .now) } } label: { HeroCTALabel("Done") }
                    .buttonStyle(.primary)
                    .accessibilityHint("Saves the time held so far")
            } else if LiveSet.isTimed(kind: current.dose.kind) {
                Button { startHold(current) } label: { HeroCTALabel("Start") }
                    .buttonStyle(.primary)
            } else {
                Button { logSet(current) } label: { HeroCTALabel("Complete set") }
                    .buttonStyle(.primary)
            }
        }
        .pageMargins()
        .padding(.top, Space.xxs)
        .padding(.bottom, Layout.actionBottom)
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: Space.xl) {
            Spacer()
            Headline([.strong("Log a workout. "), .soft("Add exercises as you go — every set is saved the moment you log it, even offline.")], size: 30)
            Button {
                showingPicker = true
            } label: {
                HeroCTALabel("Add first exercise")
            }
            .buttonStyle(.primary)
            Spacer()
        }
        .pageMargins()
    }

    /// Not today: the reason in ATHLE's own calm words. What was already done can still be saved.
    private func heldState(_ check: StartCheck) -> some View {
        VStack(alignment: .leading, spacing: Space.l) {
            Spacer()
            TrainingHoldMessage(check: check, size: 30)
            if totalLogged > 0 {
                Button { finishWorkout() } label: { HeroCTALabel("Save what you did") }
                    .buttonStyle(.primary)
                    .accessibilityIdentifier("hold.save")
            } else {
                Button { if session == nil { dismiss() } else { discard() } } label: { HeroCTALabel("Close") }
                    .buttonStyle(.primary)
                    .accessibilityIdentifier("hold.close")
            }
            Spacer()
        }
        .pageMargins()
    }

    // MARK: - Safety

    /// The positions whose planned sets are all logged.
    private var finishedPositions: Set<Int> {
        Set(queue.indices.filter { setsLogged[$0, default: 0] >= queue[$0].dose.sets })
    }

    /// Asks the one gate again with what ATHLE knows now: what hurts is left out, an area easing back in gets its lighter
    /// dose, and a hold stops the workout. The sets already logged stay.
    private func recheck() {
        guard !catalogue.itemsBySlug.isEmpty, !queue.isEmpty || resuming != nil || planned != nil else {
            // A workout logged from scratch has no list to check; a hold still counts.
            safety = TodayEngine.trainingHold().map { StartCheck(items: [], hold: $0) }
            if safety != nil { stopForHold() }
            return
        }
        let check = TodayEngine.startCheck(queue, decision: planned?.decision, coach: kind == .coach, done: finishedPositions,
                                           athlete: athlete, catalogue: catalogue)
        safety = check
        guard !check.isBlocked else { stopForHold(); return }
        if check.items != queue { queue = check.items }
        let new = Set(check.leftOut.keys).subtracting(skipped)
        guard !new.isEmpty else { return }
        skipped.formUnion(new)
        if let reason = check.leftOut[new.sorted()[0]] {
            showVoiceNote(new.count == 1 ? tr("1 exercise left out: \(reason.sentence)") : tr("\(new.count) exercises left out: \(reason.sentence)"))
        }
        if queue.indices.contains(index), isFinished(index), let next = queue.indices.first(where: { !isFinished($0) }) { jump(to: next) }
    }

    /// After something was told. A workout that couldn't start begins once the reason is gone (an answer corrected).
    private func checkAgain() {
        let wasHeld = safety?.isBlocked == true
        if session == nil {
            if wasHeld { Task { await start() } }
        } else {
            recheck()
            if wasHeld, safety?.isBlocked != true { prefill(); setIdleTimerDisabled(true); updateActivity() }
        }
    }

    /// Why this position may not be done now (finished ones may always be looked at).
    private func safetyRefusal(_ position: Int) -> IneligibleReason? {
        guard queue.indices.contains(position), !finishedPositions.contains(position) else { return nil }
        return TodayEngine.startCheck(queue, decision: planned?.decision, coach: kind == .coach, done: finishedPositions,
                                      athlete: athlete, catalogue: catalogue).leftOut[position]
    }

    private func stopForHold() {
        cancelHold()
        endRest(silently: true)
        endActivity()
        showingPicker = false
        showingList = false
        #if os(iOS) && !APP_EXTENSION
        voice.stop()
        #endif
    }

    // MARK: - Actions

    private func start() async {
        catalogue = CatalogueLoader.load(from: AppConfig.packsDirectory())
        if session == nil, let resuming {
            // Carry on: the plan if there is one, else what was logged; logged sets count.
            session = resuming
            startedAt = resuming.startedAt
            let logged = Dictionary(grouping: resuming.sets, by: \.itemSlug).mapValues(\.count)
            let open = OpenWorkoutStore.load(sessionID: resuming.clientId)?.resumed(at: .now)
            awaySeconds = open?.awaySeconds ?? 0
            if let open, !open.items.isEmpty {
                // As it was when the app closed: swapped, added and left-out exercises included.
                queue = open.items
                skipped = Set(open.skipped)
            } else if let planned {
                queue = planned.items
            } else {
                queue = logged.keys.sorted().map { slug in
                    let item = catalogue.item(slug)
                    var dose = item?.defaultDose ?? Dose(kind: "reps", sets: 3, reps: 8)
                    dose.sets = max(dose.sets, logged[slug] ?? 0)
                    return GeneratedPlannedItem(itemSlug: slug, order: 0, dose: dose, restSec: item?.restSeconds ?? 60, rationale: "", quality: "")
                }
            }
            var remaining = logged
            for (position, item) in queue.enumerated() {
                let count = min(remaining[item.itemSlug, default: 0], item.dose.sets)
                if count > 0 { setsLogged[position] = count; remaining[item.itemSlug, default: 0] -= count }
            }
            loggedCount = resuming.sets.count
            recheck()
            index = queue.indices.first { !isFinished($0) } ?? 0
            prefill()
        } else if session == nil {
            queue = planned?.items ?? []
            recheck()
            // Held: no session is started, so nothing is logged that never happened.
            guard safety?.isBlocked != true else { return }
            session = try? SessionLogger(modelContext: modelContext).startSession(athlete: athlete)
            if let session { SessionKinds.record(session.clientId, kind ?? (planned == nil ? nil : .gym)) }
            startedAt = session?.startedAt ?? .now
            index = queue.indices.first { !isFinished($0) } ?? 0
            prefill()
        }
        guard safety?.isBlocked != true else { return }
        setIdleTimerDisabled(true)
        updateActivity()
    }

    /// Keeps the Lock Screen / Dynamic Island in step with the workout.
    private func updateActivity() {
        #if os(iOS) && !APP_EXTENSION
        guard let current else { return }
        let done = setsLogged[index, default: 0]
        let state = WorkoutActivityAttributes.ContentState(
            exercise: currentItem?.name ?? displayName(forSlug: current.itemSlug),
            detail: restRemaining > 0 ? "Rest" : hold != nil ? "Timed set" : tr("Set \(min(done + 1, current.dose.sets)) of \(current.dose.sets)"),
            restEndsAt: restRemaining > 0 ? (restEndsAt ?? Date.now.addingTimeInterval(Double(restRemaining))) : nil,
            setsDone: totalLogged, setsTotal: totalTargetSets
        )
        WorkoutActivity.show(title: planned?.title ?? "Workout", state: state)
        #endif
    }

    private func endActivity() {
        #if os(iOS) && !APP_EXTENSION
        WorkoutActivity.end()
        #endif
    }

    // MARK: - Voice

    /// What the athlete said, done: the next set lighter or heavier, more sets,
    /// skip, log the set — and pain always stops the exercise first.
    private func applyVoice(_ command: WorkoutVoiceCommand) {
        guard let current, safety?.isBlocked != true else { return }
        let kind = current.dose.kind
        switch command {
        case .lighter, .heavier:
            let up = command == .heavier
            // "Too easy" on a lift that's held after pain: ATHLE doesn't put anything on top (the steppers stay the athlete's).
            if up, TodayEngine.painProgression(currentItem).holdsLoad {
                showVoiceNote(targetNote ?? "No step up on this one today.")
                return
            }
            if kind == "reps", weightKg > 0 {
                weightKg = max(0, weightKg + (up ? 1 : -2) * unit.stepKg)
                showVoiceNote((up ? "A step up: " : "Lighter: ") + unit.format(kg: weightKg))
            } else if kind == "reps" {
                reps = max(1, reps + (up ? 2 : -2))
                showVoiceNote((up ? "More: " : "Fewer: ") + tr("\(reps) reps"))
            } else if kind == "time", hold == nil {
                seconds = max(5, seconds + (up ? 10 : -10))
                showVoiceNote((up ? "Longer: " : "Shorter: ") + "\(seconds) s")
            } else {
                showVoiceNote(command.heard)
            }
        case .moreSets(let n):
            let old = queue[index]
            var dose = old.dose
            dose.sets = min(dose.sets + n, 10)
            var item = GeneratedPlannedItem(itemSlug: old.itemSlug, order: old.order, dose: dose, restSec: old.restSec,
                                            rationale: old.rationale, quality: old.quality)
            item.block = old.block
            item.effort = old.effort
            queue[index] = item
            updateActivity()
            showVoiceNote(command.heard)
        case .skip:
            skipCurrent()
            showVoiceNote(command.heard)
        case .logSet:
            guard restRemaining == 0, !allDone else { return }
            if hold != nil {
                finishHold(at: .now)
            } else if LiveSet.isTimed(kind: kind) {
                startHold(current)
            } else {
                logSet(current)
            }
            showVoiceNote(command.heard)
        case .pain(let area):
            painHeard = area
            showVoiceNote(command.heard)
        }
    }

    private func showVoiceNote(_ text: String) {
        voiceNote = text
        voiceNoteCount += 1
        let shown = voiceNoteCount
        Task {
            try? await Task.sleep(for: .seconds(3))
            if voiceNoteCount == shown { voiceNote = nil }
        }
    }

    /// Pain said out loud is saved like pain in the check-in: today's plan
    /// and the next workouts leave that place alone.
    private func recordPain() {
        guard let area = painHeard else { return }
        let today = DayKey.of(.now)
        let existing = PainStore.report()
        let areas = Array(Set((existing?.areas ?? []) + [area]))
        PainStore.set(PainReport(day: today, areas: PainArea.allCases.filter { areas.contains($0) }, level: existing?.level ?? .some))
        // A head pauses training at once, like the check-in, the Watch and the workout check.
        if area == .head, DayStatusStore.status() != .concussion {
            DayStatusStore.set(.concussion, days: nil)
            HealthShare.send(kind: "paused")
        }
        painHeard = nil
        recheck()
    }

    /// Replaces the current exercise (nothing logged on it yet): same number
    /// of sets and rest, the new exercise's own reps or time.
    private func swap(to item: CatalogueItem) {
        guard queue.indices.contains(index), setsLogged[index, default: 0] == 0 else { return }
        let old = queue[index]
        // Checked again at the moment of the swap: pain told since the list opened still counts.
        guard pickRefusal(item, swapping: true) == nil else { return }
        cancelHold()
        // The prescribed sets, rest, place and effort stay: a lighter week or a reduced session stays as reduced.
        // An area easing back in keeps its lighter dose, also when only the new exercise loads it (stage 1C).
        queue[index] = TrainingGate.eased(Substitution.replacement(for: old, with: item), item: item, ramp: PainFollowUp.returning())
        prefill()
        updateActivity()
    }

    /// Leaves the current exercise out and moves to the next one still open.
    /// Why `item` can't go in right now (nil = it can): a swap must do the same job and pass every rule, an
    /// addition only today's safety rules. Worked out fresh on every tap (phase 2.5).
    private func pickRefusal(_ item: CatalogueItem, swapping: Bool? = nil) -> String? {
        guard let check = TodayEngine.substitutionCheck(athlete: athlete, catalogue: catalogue, requested: planned?.decision?.sessionType)
        else {
            // No profiles or no sport yet: what hurts and a hold still count.
            if TodayEngine.trainingHold() != nil { return IneligibleReason.resting.sentence }
            return PainFilter.loads(item, areas: TodaysPain.areas()) ? IneligibleReason.pain.sentence : nil
        }
        if swapping ?? self.swapping, let old = current {
            return check.refusal(replacing: old.itemSlug, with: item, in: Set(queue.map(\.itemSlug)))?.sentence
        }
        return check.additionBlocked(item)?.sentence
    }

    /// The rest of today's workout leaves the hurting area alone (the plan's own pain rule), said once.
    private func leaveOut(_ area: PainArea) {
        let positions = LivePain.positionsToLeave(queue, catalogue: catalogue, areas: [area],
                                                  open: { $0 != index && !isFinished($0) && setsLogged[$0, default: 0] == 0 })
        guard !positions.isEmpty else { return }
        skipped.formUnion(positions)
        showVoiceNote(positions.count == 1 ? tr("1 more exercise left out for your \(area.title.lowercased())")
                                           : tr("\(positions.count) more exercises left out for your \(area.title.lowercased())"))
        if isFinished(index), let next = queue.indices.first(where: { !isFinished($0) }) { jump(to: next) }
        updateActivity()
    }

    private func skipCurrent() {
        cancelHold()
        skipped.insert(index)
        endRest(silently: true)
        if let next = queue.indices.first(where: { $0 > index && !isFinished($0) }) ?? queue.indices.first(where: { !isFinished($0) }) {
            jump(to: next)
        } else {
            updateActivity()
        }
    }

    private func add(_ item: CatalogueItem) {
        guard pickRefusal(item, swapping: false) == nil else { return }
        var added = GeneratedPlannedItem(
            itemSlug: item.slug, order: queue.count, dose: item.defaultDose, restSec: item.restSeconds,
            rationale: "", quality: item.primaryQuality?.id ?? ""
        )
        // The athlete's own addition: logged like any set, never read as part of the prescription.
        added.origin = .athleteAdded
        queue.append(TrainingGate.eased(added, item: item, ramp: PainFollowUp.returning()))
        jump(to: queue.count - 1)
    }

    private func jump(to position: Int) {
        guard queue.indices.contains(position) else { return }
        withAnimation(.easeInOut(duration: 0.25)) { index = position }
        endRest(silently: true)
        cancelHold()
        showingCues = false
        prefill()
        updateActivity()
    }

    /// §15: "prefilled targets from last time" — the most recent logged set
    /// of this item wins; otherwise the plan's own dose. When last time went
    /// well, the target moves on a step (ProgressionEngine).
    private func prefill() {
        guard let current else { return }
        let slug = current.itemSlug
        let descriptor = FetchDescriptor<SetLog>(predicate: #Predicate { $0.itemSlug == slug })
        let earlier = ((try? modelContext.fetch(descriptor)) ?? []).filter { $0.session?.id != session?.id }
        // The last set of the most recent session (not any set of it).
        let previous = earlier.max {
            let a = $0.session?.startedAt ?? .distantPast, b = $1.session?.startedAt ?? .distantPast
            return a == b ? $0.setIndex < $1.setIndex : a < b
        }
        let lastSession = previous?.session
        let sameSession = earlier.filter { $0.session?.id == lastSession?.id && lastSession != nil }.sorted { $0.setIndex < $1.setIndex }
        // A set logged without a weight (the Watch) never wipes the weight used before.
        let lastWeight = earlier.filter { ($0.weightKg ?? 0) > 0 }
            .max { ($0.session?.startedAt ?? .distantPast, $0.setIndex) < ($1.session?.startedAt ?? .distantPast, $1.setIndex) }?.weightKg

        reps = previous?.reps ?? current.dose.reps ?? 8
        weightKg = lastWeight ?? 0
        lastTimeNote = Self.lastTime(sameSession, unit: unit)
        seconds = previous?.seconds ?? current.dose.seconds ?? 30
        distanceM = previous?.distanceM ?? current.dose.metres ?? 20
        contacts = previous?.contacts ?? current.dose.contacts ?? 10
        targetNote = nil
        // Pain in an area this exercise loads: nothing grows past the plan because of what was done before (N6).
        var pain = TodayEngine.painProgression(currentItem)
        if pain.holdsLoad {
            reps = pain.capped(previous?.reps, plan: current.dose.reps) ?? reps
            seconds = pain.capped(previous?.seconds, plan: current.dose.seconds) ?? seconds
            distanceM = pain.capped(previous?.distanceM, plan: current.dose.metres) ?? distanceM
            contacts = pain.capped(previous?.contacts, plan: current.dose.contacts) ?? contacts
        }
        // A weight used before keeps its row, even when stepped down to none.
        addingWeight = (lastWeight ?? 0) > 0
        defer {
            // A lift with real load and no weight known yet: the steppers open by
            // themselves, so the first set isn't saved without one.
            // The same on the light days after pain: last time's weight is looked at, never just taken over.
            editingDose = showsWeightRow(current) && (weightKg < 0.1 || pain.stage == .light) && setsLogged[index, default: 0] == 0
        }

        guard lastSession != nil else { return }
        // The weight the athlete picked after "Too heavy": the last word, and only ever lighter than the target.
        defer {
            if let own = LiftQuestionStore.ownWeight(slug), own < weightKg {
                weightKg = own
                targetNote = "The weight you picked. Change it any time."
            }
        }
        let age = PlanGenerator.ageInYears(birthDate: athlete.birthDate, now: .now)
        let calendar = Calendar.current
        func isDeload(_ date: Date) -> Bool {
            guard let sport = athlete.activeSport else { return false }
            let weekStart = calendar.dateInterval(of: .weekOfYear, for: date)?.start ?? date
            let phase = PhaseCalculator.phase(today: date, seasonStart: sport.seasonStart, seasonEnd: sport.seasonEnd)
            return Deload.isDeloadWeek(weekStart: weekStart, anchor: athlete.createdAt, phase: phase)
        }
        let deload = isDeload(.now)
        // What progression reads (phase 2.5): the last two normal sessions. A deload week's lighter sets are
        // never the base for the next deload (0.9 × 0.9) or for the week after.
        let history = Self.progressionHistory(earlier, learning: TrainingExperience.current == .beginner, isDeload: isDeload)
        guard let read = ProgressionReference.from(history) else { return }
        let (reference, beforePain) = read.since(pain: pain.lastPainDay)
        pain.earnedBefore = beforePain
        // Watch-measured sleep: a short run of nights holds the weight (Part 2, A27).
        let sleep = MeasuredSleepStore.recent()
        let shortSleep = ProgressionEngine.shortSleep(lastNight: sleep?.lastNight, average: sleep?.average)
        if let target = ProgressionEngine.next(last: reference.last, dose: current.dose, sessionRPE: reference.lastRPE,
                                               isYouth: age < 18, stepKg: unit.stepKg, deload: deload,
                                               previous: reference.previous, previousRPE: reference.previousRPE,
                                               painInArea: pain.open,
                                               shortSleep: shortSleep,
                                               maintain: planned?.decision?.intent == .maintain,
                                               learning: TrainingExperience.current == .beginner,
                                               firstAfterDeload: reference.firstAfterDeload && !deload,
                                               reduced: planned?.decision?.intent == .reduced,
                                               comeback: planned?.decision?.intent == .returning
                                                   || reference.isAfterBreak(strengthDays: TodayEngine.strengthDays(athlete.sessions, catalogue: catalogue),
                                                                             today: .now),
                                               pain: pain) {
            if let value = target.reps { reps = pain.holdsLoad ? (pain.capped(value, plan: current.dose.reps) ?? value) : value }
            if let value = target.weightKg { weightKg = value }
            if let value = target.seconds { seconds = pain.holdsLoad ? (pain.capped(value, plan: current.dose.seconds) ?? value) : value }
            targetNote = target.note
        }
    }

    /// One exercise's logged sets as the workouts progression reads. Straight from the store, so an edited or removed set
    /// counts as it is now. `learning`: only the athlete's own ratings.
    static func progressionHistory(_ sets: [SetLog], learning: Bool, isDeload: (Date) -> Bool) -> [ProgressionSession] {
        var bySession: [String: (start: Date, rpe: Int?, sets: [SetLog])] = [:]
        for set in sets {
            guard let owner = set.session else { continue }
            bySession[owner.id, default: (owner.startedAt, owner.sessionRPE, [])].sets.append(set)
        }
        return bySession.values.map { entry in
            ProgressionSession(start: entry.start,
                               sets: entry.sets.sorted { $0.setIndex < $1.setIndex }
                                   .map { LoggedSet(reps: $0.reps, weightKg: $0.weightKg, seconds: $0.seconds) },
                               rpe: learning ? EffortProvenance.ownAnswer(entry.rpe, sessionStart: entry.start) : entry.rpe,
                               deload: isDeload(entry.start))
        }
    }

    private func logSet(_ current: GeneratedPlannedItem, heldSeconds: Int? = nil) {
        guard let session else { return }
        let kind = current.dose.kind
        let position = index
        let withWeight = kind == "reps" && weightKg > 0 && showsWeightRow(current)
        var wasBest = false
        bestNote = nil
        if withWeight {
            let slug = current.itemSlug
            let descriptor = FetchDescriptor<SetLog>(predicate: #Predicate { $0.itemSlug == slug })
            let heaviest = ((try? modelContext.fetch(descriptor)) ?? []).compactMap(\.weightKg).max()
            // "No new bests for it yet" while an area eases back in: none is announced either.
            if let heaviest, weightKg > heaviest + 0.01, !TodayEngine.painProgression(currentItem).holdsLoad {
                bestNote = tr("New best on \(currentItem?.name ?? displayName(forSlug: slug)): \(unit.format(kg: weightKg))")
                bestCount += 1
                wasBest = true
            }
        }
        let setIndex = setsLogged[index, default: 0]
        let saved = try? SessionLogger(modelContext: modelContext).logSet(
            session: session, itemSlug: current.itemSlug, setIndex: setIndex,
            reps: kind == "reps" ? reps : nil,
            weightKg: withWeight ? weightKg : nil,
            seconds: kind == "time" ? (heldSeconds ?? seconds) : nil,
            distanceM: kind == "distance" ? distanceM : nil,
            contacts: kind == "contacts" ? contacts : nil
        )
        setsLogged[index] = setIndex + 1
        loggedCount += 1
        editingDose = false
        if let saved { offerUndo(UndoableSet(position: position, set: saved, wasBest: wasBest)) }

        if setIndex + 1 >= current.dose.sets,
           let next = queue.indices.first(where: { $0 > index && !isFinished($0) }) ?? queue.indices.first(where: { !isFinished($0) }) {
            // All sets done: move on to the next open exercise, resting on the way.
            jump(to: next)
            startRest(current.restSec)
        } else {
            startRest(current.restSec)
        }
    }

    /// "Last time: 3 × 8 · 40 kg", "Last time: 3 × 30 s".
    static func lastTime(_ sets: [SetLog], unit: WeightUnit) -> String? {
        guard let first = sets.first else { return nil }
        var text = tr("Last time: \(sets.count) × ")
        if let reps = first.reps { text += "\(reps)" } else if let seconds = first.seconds { text += "\(seconds) s" }
        else if let metres = first.distanceM { text += "\(Int(metres)) m" } else if let contacts = first.contacts { text += "\(contacts)" } else { return nil }
        if let top = sets.compactMap(\.weightKg).filter({ $0 > 0 }).max() { text += " · " + unit.format(kg: top) }
        return text
    }

    private func startRest(_ duration: Int) {
        actionGuardUntil = .now.addingTimeInterval(0.5)
        restTask?.cancel()
        // No rest to take (conditioning intervals) or nothing left to do.
        guard duration > 0, !allDone else {
            restRemaining = 0
            restEndsAt = nil
            updateActivity()
            return
        }
        restTotal = duration
        restRemaining = duration
        restEndsAt = Date.now.addingTimeInterval(Double(duration))
        updateActivity()
        restTask = Task {
            for _ in 0..<3600 {
                try? await Task.sleep(for: .milliseconds(500))
                if Task.isCancelled { return }
                // From the end time: right again the moment the phone is unlocked.
                restRemaining = max(0, Int(ceil((restEndsAt ?? .now).timeIntervalSinceNow)))
                if restRemaining == 0 { break }
            }
            restEndsAt = nil
            restEndedCount += 1
            updateActivity()
        }
    }

    private func endRest(silently: Bool) {
        restTask?.cancel()
        restRemaining = 0
        restEndsAt = nil
        RestAlarm.cancel()
        if !silently { restEndedCount += 1 }
        updateActivity()
    }

    /// "Something hurts": the clock stops first, so nothing is saved behind the picker.
    private func openPainPicker() {
        cancelHold()
        showingPainPicker = true
    }

    /// Finishing mid-hold: the time held so far counts, then the effort question.
    private func finishWorkout() {
        if hold != nil { finishHold(at: .now) }
        showingRPE = true
    }

    // MARK: - Timed sets

    /// Start: the clock runs from now; the first side, "switch sides", the second.
    private func startHold(_ current: GeneratedPlannedItem) {
        guard hold == nil, restRemaining == 0, !allDone else { return }
        actionGuardUntil = .now.addingTimeInterval(0.5)
        editingDose = false
        let clock = HoldClock(startedAt: .now, seconds: seconds, perSide: current.dose.perSide == true)
        hold = clock
        holdReading = clock.reading(at: .now)
        updateActivity()
        holdTask?.cancel()
        holdTask = Task {
            var phase = clock.reading(at: .now).phase
            for _ in 0..<14_400 {
                try? await Task.sleep(for: .milliseconds(250))
                if Task.isCancelled { return }
                guard let running = hold, running == clock else { return }
                let reading = running.reading(at: .now)
                holdReading = reading
                if reading.phase != phase {
                    phase = reading.phase
                    holdPhaseCount += 1
                }
                if reading.finished { break }
            }
            if Task.isCancelled { return }
            finishHold(at: .now)
        }
    }

    /// The clock ran out, or Done: save what was held and move on as after any set.
    private func finishHold(at date: Date) {
        guard let clock = hold, let current else { return }
        // A double tap on Start lands here: nothing held yet, nothing saved.
        guard date.timeIntervalSince(clock.startedAt) >= 1 else { return }
        let held = clock.loggedSeconds(at: date)
        holdTask?.cancel()
        holdTask = nil
        hold = nil
        holdReading = nil
        logSet(current, heldSeconds: held)
    }

    /// Stopped without saving (another exercise, pain, swap, discard).
    private func cancelHold() {
        holdTask?.cancel()
        holdTask = nil
        hold = nil
        holdReading = nil
    }

    // MARK: - Undo

    private func offerUndo(_ set: UndoableSet) {
        undoable = set
        undoTask?.cancel()
        undoTask = Task {
            // VoiceOver users need longer to reach Undo: it stays until the next set.
            if Motion.voiceOver { return }
            try? await Task.sleep(for: .seconds(6))
            if Task.isCancelled { return }
            undoable = nil
        }
    }

    /// Takes the last set back: removed from the session, the exercise and its
    /// values back as they were, no rest running.
    private func undoLastSet() {
        guard let undo = undoable, let session, queue.indices.contains(undo.position) else { undoable = nil; return }
        undoTask?.cancel()
        undoable = nil
        let set = undo.set
        let values = (reps: set.reps, weightKg: set.weightKg, distanceM: set.distanceM, contacts: set.contacts)
        try? SessionLogger(modelContext: modelContext).removeSet(set, from: session)
        setsLogged[undo.position] = max(0, setsLogged[undo.position, default: 0] - 1)
        if undo.wasBest {
            bestCount = max(0, bestCount - 1)
            bestNote = nil
        }
        if index != undo.position {
            jump(to: undo.position)
        } else {
            endRest(silently: true)
            cancelHold()
        }
        // The values the set was saved with, ready to save again.
        if let value = values.reps { reps = value }
        if let value = values.weightKg { weightKg = value }
        // A timed set keeps its target time: an early stop shouldn't become the next target.
        if let value = values.distanceM { distanceM = value }
        if let value = values.contacts { contacts = value }
        editingDose = false
        updateActivity()
    }

    /// What this session did, for the finish screen: minutes, sets, new bests,
    /// and each anchor lift against its last session — progress the athlete
    /// can see, never points.
    private func recap() -> SessionRecap {
        let minutes = max(1, activeMinutes)
        var lines: [SessionRecap.Line] = []
        let todaySets = session?.sets ?? []
        var seen = Set<String>()
        for item in queue where item.rationale.hasPrefix("Anchor") && seen.insert(item.itemSlug).inserted {
            let slug = item.itemSlug
            let mine = todaySets.filter { $0.itemSlug == slug }
            guard let best = SessionRecap.best(mine) else { continue }
            let before = athlete.sessions
                .filter { $0.id != session?.id && $0.sets.contains { $0.itemSlug == slug } }
                .max { $0.startedAt < $1.startedAt }
            let previous = before.flatMap { SessionRecap.best($0.sets.filter { $0.itemSlug == slug }) }
            let name = catalogue.item(slug)?.name ?? displayName(forSlug: slug)
            lines.append(SessionRecap.line(name: name, best: best, previous: previous, unit: unit))
        }
        return SessionRecap(minutes: minutes, sets: totalLogged, bests: bestCount, lines: lines)
    }

    private func finish() {
        endActivity()
        guard let session else { return }
        try? SessionLogger(modelContext: modelContext).finishSession(session, sessionRPE: rpe, awaySeconds: awaySeconds)
        OpenWorkoutStore.clear()
        // Home says what the twin makes of it ("legs ready again Sunday").
        TwinPulse.afterWorkout(athlete, session: session, catalogue: catalogue)
        // The reps it asked for: only so that reps missing twice in a row can be asked about (`LiftQuestion`).
        LiftQuestionStore.finished(session: session.clientId, items: queue, decision: planned?.decision, loggedSlugs: Set(session.sets.map(\.itemSlug)))
        NotificationCenter.default.post(name: WeeklyPlan.inputsChanged, object: nil)
        let sessionRef = session
        let sportSlug = athlete.activeSport?.sportSlug
        Task {
            // §17: one Apple Health workout per session, never a duplicate —
            // saveWorkout returns the existing id if one is already stored.
            let id = await HealthKitManager.shared.saveWorkout(
                start: sessionRef.startedAt, end: sessionRef.endedAt ?? .now,
                sportSlug: sportSlug, existingId: sessionRef.healthKitWorkoutId
            )
            guard !sessionRef.isDeleted, sessionRef.modelContext != nil else { return }
            if let id, sessionRef.healthKitWorkoutId == nil {
                sessionRef.healthKitWorkoutId = id
                sessionRef.syncedAt = nil
                try? modelContext.save()
            }
            await SyncQueue(apiClient: apiClient, tokenStore: KeychainTokenStore(), modelContext: modelContext).drainPendingSessions()
        }
        dismiss()
    }

    private func discard() {
        cancelHold()
        endActivity()
        if let session {
            // Never restored from the backup later (it may have gone up already).
            CloudSync.discard(sessionClientId: session.clientId)
            OpenWorkoutStore.clear()
            // Its push-ups leave the push-up counter too.
            for set in session.sets { PushUpStore.removeWorkoutSet(id: set.clientId) }
            modelContext.delete(session)
            try? modelContext.save()
        }
        dismiss()
    }

    private func setIdleTimerDisabled(_ disabled: Bool) {
        #if os(iOS) && !APP_EXTENSION
        UIApplication.shared.isIdleTimerDisabled = disabled
        #endif
    }
}

/// A huge minus / value / plus row — built for sweaty thumbs.
struct BigStepper: View {
    let label: String
    let value: String
    let onMinus: () -> Void
    let onPlus: () -> Void

    var body: some View {
        // V9: glass minus, charcoal plus, a thin big number with a small label under it.
        HStack {
            StepCircle(kind: .minus, size: 56, label: tr("Decrease \(label.lowercased())"), action: onMinus)
            Spacer()
            VStack(spacing: Space.xxs) {
                Text(value)
                    .scaledFont(size: 38, weight: .light, relativeTo: .largeTitle, monospacedDigit: true)
                    .foregroundStyle(AppTheme.ink)
                    .contentTransition(.numericText())
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                Text(label)
                    .font(.caption)
                    .foregroundStyle(AppTheme.secondaryText)
            }
            Spacer()
            StepCircle(kind: .plus, size: 56, label: tr("Increase \(label.lowercased())"), action: onPlus)
        }
        .cardStyle(padding: Layout.tile)
        .accessibilityElement(children: .contain)
        .accessibilityValue(value)
    }
}

/// V8 live-set stepper: small label, then minus · value · plus in one dark
/// capsule — two fit side by side so the whole set stays on one screen.
struct DoseStepper: View {
    let label: String
    let value: String
    let onMinus: () -> Void
    let onPlus: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            Text(label)
                .font(.caption)
                .foregroundStyle(AppTheme.secondaryText)
                // Optically on the capsule's inner edge.
                .padding(.leading, Space.xs)
            HStack(spacing: 0) {
                StepCircle(kind: .minus, size: 40, label: tr("Decrease \(label.lowercased())"), action: onMinus)
                    .padding(.leading, Space.xxs)
                Text(value)
                    .scaledFont(size: 26, weight: .light, relativeTo: .title2, monospacedDigit: true)
                    .contentTransition(.numericText())
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .frame(maxWidth: .infinity)
                    .accessibilityLabel(label)
                    .accessibilityValue(value)
                StepCircle(kind: .plus, size: 40, label: tr("Increase \(label.lowercased())"), action: onPlus)
                    .padding(.trailing, Space.xxs)
            }
            .padding(.vertical, Space.xxs)
            .foregroundStyle(AppTheme.ink)
            .background(AppTheme.glass, in: Capsule())
            .overlay(Capsule().strokeBorder(AppTheme.glassEdge, lineWidth: 1))
            .animation(.smooth(duration: 0.2), value: value)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .contain)
    }
}

/// Search the downloaded library and add an exercise to the session.
struct ExercisePickerSheet: View {
    let catalogue: Catalogue
    /// Whose drills may show (SportVisibility): never another sport's.
    let sports: [SportVisibility.Sport]
    /// Swapping: only these (the engine's eligible, same-purpose replacements, best first). Nil = adding.
    var swapOptions: [CatalogueItem]? = nil
    /// Adding: what today's safety rules keep out (pain, coach, age) is not listed.
    var isBlocked: (CatalogueItem) -> Bool = { _ in false }
    /// The last check, on the tap: why this one can't go in (nil = it can).
    var refusal: (CatalogueItem) -> String? = { _ in nil }
    let onPick: (CatalogueItem) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var searchText = ""
    @State private var refused: String?
    @State private var group: QualityGroup?

    private var items: [CatalogueItem] {
        if let swapOptions {
            let query = searchText.trimmingCharacters(in: .whitespaces)
            return query.isEmpty ? swapOptions : CatalogueSearch.rank(swapOptions, query: query)
        }
        let filtered = catalogue.itemsBySlug.values
            .filter { (group == nil || $0.primaryQuality?.group == group) && SportVisibility.isVisible($0, sports: sports) && !isBlocked($0) }
            .sorted { $0.name < $1.name }
        return CatalogueSearch.rank(filtered, query: searchText)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: Space.s) {
                    ScreenTitle(swapOptions == nil ? "Add exercise" : "Swap exercise")
                        .padding(.bottom, Space.s)
                    if let swapOptions, swapOptions.isEmpty {
                        Text("Nothing in the library does the same job safely today. You can skip this exercise instead.")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    HStack(spacing: Space.xs) {
                        Image(systemName: "magnifyingglass")
                            .foregroundStyle(AppTheme.secondaryText)
                            .accessibilityHidden(true)
                        TextField("Search", text: $searchText)
                    }
                    .fieldSurface()
                    // The chips scroll edge to edge and start on the page margin.
                    if swapOptions == nil {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: Space.xs) {
                            Button { group = nil } label: { Chip("All", isSelected: group == nil) }
                                .buttonStyle(.pressable)
                            ForEach(QualityGroup.allCases, id: \.self) { value in
                                Button { group = value } label: { Chip(value.displayName, isSelected: group == value) }
                                    .buttonStyle(.pressable)
                            }
                        }
                        .pageMargins()
                    }
                    .padding(.horizontal, -Layout.page)
                    }
                    ForEach(items) { item in
                        Button {
                            if let why = refusal(item) { refused = why; return }
                            onPick(item)
                            dismiss()
                        } label: {
                            LibraryRow(item: item)
                        }
                        .buttonStyle(.pressable)
                    }
                }
                .pageMargins()
                .padding(.top, Space.xs)
                .padding(.bottom, Space.xxl)
            }
            .appScreen()
            .sheetBar(onClose: { dismiss() })
            .alert("Not today", isPresented: Binding(get: { refused != nil }, set: { if !$0 { refused = nil } })) {
                Button("OK", role: .cancel) { refused = nil }
            } message: {
                Text(refused ?? "")
            }
        }
    }
}

/// §11: "After every training session, exactly one more question: how hard
/// was that, 1–10?"
/// The finish screen's summary of one session.
struct SessionRecap {
    struct Line: Identifiable {
        let name: String
        let today: String
        let change: String?
        let up: Bool
        var id: String { name }
    }
    let minutes: Int
    let sets: Int
    let bests: Int
    let lines: [Line]

    /// The heaviest set (then the most reps).
    static func best(_ sets: [SetLog]) -> SetLog? {
        sets.max { (($0.weightKg ?? 0), ($0.reps ?? 0), ($0.seconds ?? 0)) < (($1.weightKg ?? 0), ($1.reps ?? 0), ($1.seconds ?? 0)) }
    }

    static func line(name: String, best: SetLog, previous: SetLog?, unit: WeightUnit) -> Line {
        let kg = best.weightKg ?? 0, reps = best.reps ?? 0
        let today = kg > 0 ? "\(unit.format(kg: kg)) × \(reps)" : best.seconds.map { "\($0) s" } ?? "× \(reps)"
        guard let previous else { return Line(name: name, today: today, change: "First time", up: false) }
        let lastKg = previous.weightKg ?? 0, lastReps = previous.reps ?? 0
        if kg > lastKg + 0.01 {
            return Line(name: name, today: today, change: "+\(unit.format(kg: kg - lastKg))", up: true)
        }
        if abs(kg - lastKg) < 0.01, reps > lastReps {
            return Line(name: name, today: today, change: (reps - lastReps == 1 ? tr("+\(reps - lastReps) rep") : tr("+\(reps - lastReps) reps")), up: true)
        }
        if let secs = best.seconds, let last = previous.seconds, secs > last {
            return Line(name: name, today: today, change: tr("+\(secs - last) s"), up: true)
        }
        return Line(name: name, today: today, change: "Same as last time", up: false)
    }
}

struct RPEPromptView: View {
    /// nil: not rated. Saving without a rating is fine and is kept as unknown.
    @Binding var rpe: Int?
    var estimate: Int?
    var heartRate: HeartRateSummary? = nil
    var recap: SessionRecap? = nil
    /// "Keep training": back to the workout (a mistaken Finish).
    var onKeepTraining: (() -> Void)? = nil
    let onDone: () -> Void

    private func recapFigure(_ value: String, unit: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: Space.xxs) {
            BigFigure(value, unit: unit, size: 34)
            Text(label)
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.secondaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private func recapCard(_ recap: SessionRecap) -> some View {
        VStack(alignment: .leading, spacing: Space.m) {
            HStack(alignment: .top, spacing: 0) {
                recapFigure("\(recap.minutes)", unit: "min", label: "Time")
                recapFigure("\(recap.sets)", unit: "", label: "Sets")
                recapFigure("\(recap.bests)", unit: "", label: recap.bests == 1 ? "New best" : "New bests")
            }
            if !recap.lines.isEmpty {
                VStack(alignment: .leading, spacing: Space.s) {
                    ForEach(recap.lines) { line in
                        HStack(spacing: Space.xs) {
                            Text(line.name)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(AppTheme.ink)
                                .lineLimit(1)
                            Spacer(minLength: Space.xs)
                            Text(line.today)
                                .font(.subheadline.monospacedDigit())
                                .foregroundStyle(AppTheme.secondaryText)
                            if let change = line.change {
                                Text(change)
                                    .font(.caption.weight(.semibold).monospacedDigit())
                                    .foregroundStyle(line.up ? AppTheme.onAccent : AppTheme.secondaryText)
                                    .padding(.horizontal, Space.xs)
                                    .padding(.vertical, Space.xxs)
                                    .background(line.up ? AppTheme.accent : AppTheme.glass, in: Capsule())
                            }
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
            }
        }
    }

    var body: some View {
        StepScaffold(title: "How hard was that?", subtitle: "It tells us how to plan your next days. Not sure? Save without a rating.",
                     buttonTitle: rpe == nil ? "Save without a rating" : "Save session", onBack: onKeepTraining, onContinue: onDone) {
            VStack(spacing: Space.m) {
                if let heartRate {
                    Label(tr("Heart rate \(heartRate.average) bpm on average, \(heartRate.max) at the top"), systemImage: "heart.fill")
                        .font(.subheadline.weight(.medium).monospacedDigit())
                        .foregroundStyle(AppTheme.secondaryText)
                        .frame(maxWidth: .infinity)
                }
                // The one effort scale of the app: the gym's rating means the same as a practice's or a game's.
                EffortScale(rating: $rpe, estimate: estimate,
                            estimateNote: estimate.map { tr("Your heart rate suggests about \($0) (the dot). How it felt decides.") })
                if let recap {
                    VStack(alignment: .leading, spacing: Space.s) {
                        SectionHeader("This session")
                        recapCard(recap)
                    }
                    // A new section: 32 above (16 of the stack + 16).
                    .padding(.top, Space.m)
                }
            }
        }
    }
}

/// A quiet alert when the rest is over and the phone is locked.
enum RestAlarm {
    static let identifier = "workout.rest-over"

    static func schedule(at date: Date?, title: String = "Rest's over", body: String = "Next set.") {
        #if canImport(UserNotifications) && os(iOS)
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [identifier])
        guard let date, date.timeIntervalSinceNow > 1 else { return }
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        content.interruptionLevel = .timeSensitive
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: date.timeIntervalSinceNow, repeats: false)
        center.add(UNNotificationRequest(identifier: identifier, content: content, trigger: trigger))
        #endif
    }

    static func cancel() {
        #if canImport(UserNotifications) && os(iOS)
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [identifier])
        #endif
    }
}

/// "How to do it": every cue and mistake for an exercise, with the figure.
struct HowToSheet: View {
    let item: CatalogueItem?
    let onClose: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            SheetTopBar(onLeading: onClose)
            ScrollView {
                VStack(alignment: .leading, spacing: Space.xl) {
                    ScreenTitle(item?.name ?? "How to do it")
                    if let item {
                        VStack(alignment: .leading, spacing: Layout.section) {
                            if let pattern = item.posePattern {
                                HStack(spacing: Space.xs) {
                                    RigPoseView(pattern: pattern, muscles: item.muscles, detailed: true)
                                        .frame(maxWidth: .infinity)
                                    if !item.muscles.isEmpty {
                                        MuscleMapView(side: .front, weights: item.muscles)
                                            .frame(width: 80)
                                            .accessibilityHidden(true)
                                    }
                                }
                                .frame(height: 220)
                            }
                            if !item.cues.isEmpty {
                                VStack(alignment: .leading, spacing: Space.s) {
                                    SectionHeader("Do")
                                    ForEach(item.cues, id: \.self) { cue in
                                        Label(cue, systemImage: "checkmark")
                                            .font(.body)
                                            .foregroundStyle(AppTheme.ink)
                                            .fixedSize(horizontal: false, vertical: true)
                                    }
                                }
                            }
                            if !item.setup.isEmpty {
                                // How to get into it, first asked by anyone who hasn't done it before.
                                VStack(alignment: .leading, spacing: Space.s) {
                                    SectionHeader("Setup")
                                    ForEach(item.setup, id: \.self) { line in
                                        Text(line)
                                            .font(.body)
                                            .foregroundStyle(AppTheme.ink)
                                            .fixedSize(horizontal: false, vertical: true)
                                    }
                                }
                            }
                            if !item.mistakes.isEmpty {
                                VStack(alignment: .leading, spacing: Space.s) {
                                    SectionHeader("Avoid")
                                    ForEach(item.mistakes, id: \.self) { mistake in
                                        Label(mistake, systemImage: "xmark")
                                            .font(.body)
                                            .foregroundStyle(AppTheme.ink.opacity(0.85))
                                            .fixedSize(horizontal: false, vertical: true)
                                    }
                                }
                            }
                        }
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
}
