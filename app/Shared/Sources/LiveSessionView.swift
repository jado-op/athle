import SwiftData
import SwiftUI
#if os(iOS)
import UIKit
#endif
#if canImport(UserNotifications)
import UserNotifications
#endif

/// The live workout (#40, canon 3.3): reading on top, tapping at the bottom. Same places in every state: **Swap or skip**
/// left, **Something hurts?** right, one big button (Start, Done, Skip rest or Finish). It ends with one question about
/// effort and then the result; after a knock to the head or chest pain it ends at once, with the help page.
///
/// Started from today's plan it walks that plan exercise by exercise; started empty ("Log a workout") it's a free log where
/// exercises are added on the way. The list is `LiveQueue` (every entry has its own identity, so a saved set never moves to
/// another exercise), the sentences are `LiveWords`, the parts `LiveParts`, the end `LiveEndViews`; what other parts of the
/// app own comes through `LiveSupport`.
@MainActor
public struct LiveSessionView: View {
    let athlete: Athlete
    let apiClient: APIClient
    let planned: GeneratedSession?
    /// Which kind of workout this is, for the calendar's colours.
    let kind: WorkoutKind?
    /// An interrupted workout to carry on: its sets stay, the rest continues.
    let resuming: Session?

    private enum Stage { case training, effort, result(LiveResult), stopped(LiveGuide) }
    private enum Picker: Identifiable {
        case add, swap(Int)
        /// The entry a swap replaces, fixed when the list opens (B075, B076).
        var swaps: Int? {
            if case .swap(let id) = self { return id }
            return nil
        }
        var id: Int { swaps ?? -1 }
    }
    /// What the number pad fills.
    private enum Typing { case reps, weight, savedSet }
    /// Asked once before a number that can't be right, or that ATHLE wouldn't put on an easing area, counts.
    private enum Confirm {
        case reps(Int, planned: Int)
        case weight(Double, last: Double)
        case easing(Double, last: Double, area: PainArea)
    }
    private enum Undo {
        case set(entry: Int, set: SetLog, wasBest: Bool)
        case skip(LiveQueue)
        case later(LiveQueue, name: String)
        case shorter(LiveQueue)
    }

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dynamicTypeSize) private var typeSize
    @AppStorage(WeightUnit.storageKey) private var unitRaw = WeightUnit.current.rawValue
    /// The card keeps one height through set and rest, so the picture above it doesn't jump (N040).
    @ScaledMetric(relativeTo: .body) private var cardHeight: CGFloat = 148

    @State private var stage: Stage = .training
    @State private var session: Session?
    @State private var catalogue = Catalogue()
    @State private var queue = LiveQueue()
    /// Training is held or nothing in this workout may be done (`TrainingGate`): the page that says so replaces the workout.
    @State private var safety: StartCheck?
    /// Who sees which help; read once, so nothing changes in the middle of a workout.
    @State private var help = Adaptation()
    @State private var startedAt = Date.now
    /// Seconds the app was gone during this workout (`OpenWorkout`).
    @State private var awaySeconds = 0.0
    /// Finish was tapped: the minutes stop here, not when the effort question is answered.
    @State private var finishedAt: Date?

    // The set at hand
    @State private var reps = 8
    @State private var weightKg: Double = 0
    @State private var seconds = 30
    @State private var distanceM: Double = 20
    @State private var contacts = 10
    /// The steppers open only when the values are tapped (W2); a first loaded set opens them itself.
    @State private var editingDose = false
    /// "Add weight" on a bodyweight exercise.
    @State private var addingWeight = false
    /// No set from an earlier workout: the steps stand beside the picture.
    @State private var isNew = false
    /// Why the number is what it is (`LiveWords.reason`), and whether pain is the reason.
    @State private var reason: String?
    @State private var pain = PainProgression.none
    /// The weight of the last time, in kg.
    @State private var lastKg: Double?
    /// The one rule for any step up inside this workout (`WeightHelp.stepAllowed`).
    @State private var mayStepUp = false
    @State private var stepsTaken: [Int: Int] = [:]
    @State private var confirmed: Set<String> = []
    @State private var confirm: Confirm?
    @State private var typing: Typing?
    @State private var typed = ""
    /// First weight found ("Find your weight", behind the coach constant).
    @State private var foundWeight: Set<Int> = []

    // Rest
    @State private var restRemaining = 0
    @State private var restTotal = 0
    /// When the rest ends: the clock follows this, so a locked phone doesn't pause it.
    @State private var restEndsAt: Date?
    @State private var restTask: Task<Void, Never>?
    @State private var restEndedCount = 0
    @State private var showsFirstRest = false
    /// The line that took the weight question's place.
    @State private var weightReply: String?
    /// A loaded set saved without a weight: asked for in the rest.
    @State private var unweighed: SetLog?
    /// The entry the last set belongs to: what is said in the rest after it is about that one (B079).
    @State private var lastLoggedID: Int?
    @State private var bestNote: String?

    // A timed set
    @State private var hold: HoldClock?
    @State private var holdReading: HoldClock.Reading?
    @State private var holdTask: Task<Void, Never>?
    @State private var holdPhaseCount = 0

    /// The main button just changed (rest → set, set → set): taps wait a second, so a late one saves nothing (B078).
    @State private var actionGuardUntil = Date.distantPast
    @State private var actionDimmed = false
    @State private var loggedCount = 0
    @State private var bestCount = 0
    @State private var undo: Undo?
    @State private var undoTask: Task<Void, Never>?

    // Pages over the workout
    @State private var showingCues = false
    @State private var showingList = false
    @State private var picker: Picker?
    @State private var showingSwap = false
    @State private var swapChoice: SwapOrSkipSheet.Choice?
    /// "I'm short on time": the minutes to choose from, worked out when a page that offers it opens.
    @State private var timeChoices: [Int] = []
    @State private var showingShort = false
    /// The minutes said out loud, ready on the page that opens.
    @State private var saidMinutes: Int?
    /// Practice or a game today that this workout would run into, and whether the athlete has put that line away.
    @State private var nextUp: LiveQueue.NextUp?
    @State private var nextUpClosed = false
    @State private var painSheet: LivePainSheet.Start?
    /// Picked in the pain sheet; acted on once it has gone.
    @State private var painPicked: PainArea?
    @State private var stopPicked: LiveGuide?
    /// "My knee hurts": the stop-and-get-checked prompt for that place.
    @State private var painHeard: PainArea?
    /// Pain was told during this workout: no praise and no question at the end.
    @State private var hadPain = false
    @State private var showingLeave = false
    @State private var askDelete = false

    // The end
    /// Nothing is picked for the athlete: nil until they rate it, and saved as nil when they don't.
    @State private var rpe: Int?
    @State private var effortHint: Int?
    @State private var heartRate: HeartRateSummary?

    /// What was heard or changed, shown for a moment.
    @State private var note: String?
    @State private var noteCount = 0
    #if os(iOS) && !APP_EXTENSION
    @StateObject private var voice = WorkoutVoiceListener()
    #endif

    public init(athlete: Athlete, apiClient: APIClient, planned: GeneratedSession? = nil, kind: WorkoutKind? = nil,
                resuming: Session? = nil) {
        self.resuming = resuming
        self.athlete = athlete
        self.apiClient = apiClient
        self.planned = planned
        self.kind = kind
    }

    private var unit: WeightUnit { WeightUnit(rawValue: unitRaw) ?? .kg }
    private var entry: LiveQueue.Entry? { queue.current }
    private var currentItem: CatalogueItem? { entry.flatMap { catalogue.item($0.item.itemSlug) } }
    private var isTraining: Bool {
        if case .training = stage { return true }
        return false
    }
    /// Every exercise is done, skipped or left out.
    private var allDone: Bool { queue.allClosed }

    private func name(_ slug: String) -> String { catalogue.item(slug)?.name ?? displayName(forSlug: slug) }

    /// One rule for the plan and for the weights (F301).
    private var isStartingLevel: Bool { LiveSupport.isStartingLevel(athlete) }

    // MARK: - Page

    /// In four pieces, so the compiler can check each on its own.
    public var body: some View { withDialogs(withSheets(withEvents(currentPage))) }

    private var currentPage: some View {
        Group {
            switch stage {
            case .training: training
            case .effort:
                LiveEffortPage(rpe: $rpe, estimate: effortHint, breath: planned?.decision?.sessionType == .conditioning,
                               onBack: { backToTraining() }, onSave: { save(rating: rpe) }, onSkip: { save(rating: nil) })
                    .task { await readHeart() }
            case .result(let result):
                LiveResultPage(result: result, heartRate: heartRate, onAnswer: { question, level in
                    guard case .experience(let kind, _) = question else { return }
                    if let level { LiveSupport.answer(kind, level) } else { LiveSupport.putOff(kind) }
                }, onDone: { dismiss() })
            case .stopped(let guide):
                LiveGuidePage(guide: guide, onDone: { dismiss() })
            }
        }
    }

    private func withEvents<Page: View>(_ page: Page) -> some View {
        page
        .appScreen()
        .sensoryFeedback(Haptics.saved, trigger: loggedCount)
        .sensoryFeedback(Haptics.attention, trigger: restEndedCount)
        .sensoryFeedback(Haptics.clock, trigger: holdPhaseCount)
        .sensoryFeedback(Haptics.done, trigger: bestCount) { old, new in new > old }
        .task { await start() }
        // Locked or left during a rest or a hold: one alert when it's over (none while watching).
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                RestAlarm.cancel()
                // Told something in between (the check-in, Tell ATHLE, the Watch): the workout is checked again.
                checkAgain()
            } else if restRemaining > 0 {
                RestAlarm.schedule(at: restEndsAt, title: "Rest's over", body: setLine ?? "Next set.")
            } else if let hold {
                RestAlarm.schedule(at: hold.endsAt, title: "Time's up", body: "Set done.")
            }
            saveOpenWorkout()
        }
        .onReceive(NotificationCenter.default.publisher(for: WeeklyPlan.inputsChanged)) { _ in checkAgain() }
        .onChange(of: queue) { _, _ in saveOpenWorkout(); readNextUp() }
        // Pain stops the clock first; the prompt decides what happens next.
        .onChange(of: painHeard) { _, area in if area != nil { cancelHold() } }
        .onChange(of: session?.persistentModelID) { _, id in SessionLogger.openOnScreen = id }
        .onDisappear {
            SessionLogger.openOnScreen = nil
            restTask?.cancel()
            holdTask?.cancel()
            undoTask?.cancel()
            setIdleTimerDisabled(false)
            stopListening()
        }
        #if os(iOS) && !APP_EXTENSION
        .onAppear {
            voice.onCommand = { applyVoice($0) }
            // Every failed start says why, also the second one in a row (B087).
            voice.onUnavailable = { show(AppLanguage.t($0)) }
        }
        .onChange(of: voice.status) { _, status in
            if status == .listening { show(tr("Say: \(WorkoutVoiceCommand.example)")) }
        }
        #endif
        .overlay(alignment: .top) { noteBanner }
        .animation(.easeInOut(duration: 0.25), value: note)
    }

    private func withSheets<Page: View>(_ page: Page) -> some View {
        page
        .alert(AppLanguage.t("Stop this exercise"), isPresented: Binding(get: { painHeard != nil }, set: { if !$0 { painHeard = nil } }),
               presenting: painHeard) { area in
            Button("Skip this exercise") { stopExercise(area) }
            Button("End the workout", role: .destructive) { endBecauseOfPain(area) }
            // Whether this button is right is a question for a doctor (NP02); without it the only way back is a false tap.
            Button("It's fine, keep going", role: .cancel) {}
        } message: { _ in
            Text("Pain means stop. Tell a coach, athletic trainer or parent, and get it checked if it doesn't go away. Today's plan will leave it alone.")
        }
        .sheet(item: $painSheet, onDismiss: painSheetClosed) { start in
            // The prompt only after the sheet has gone, so it always shows.
            LivePainSheet(start: start, onArea: { painPicked = $0; painSheet = nil }, onStop: { stopPicked = $0; painSheet = nil },
                          onClose: { painSheet = nil })
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showingSwap, onDismiss: swapSheetClosed) {
            if let entry {
                SwapOrSkipSheet(name: name(entry.item.itemSlug), canDoLater: queue.laterPosition(entry.id) != nil,
                                hasWeight: weightKg > 0 && showsWeightRow(entry.item), easier: easierVersion(entry.item),
                                isCoachWorkout: kind == .coach, canBeShorter: !timeChoices.isEmpty, onChoice: { swapChoice = $0; showingSwap = false },
                                onClose: { showingSwap = false })
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
            }
        }
        .sheet(isPresented: $showingShort, onDismiss: { saidMinutes = nil }) { shortOnTimeSheet }
        .sheet(item: $picker) { purpose in pickerSheet(purpose) }
        .sheet(isPresented: $showingCues) {
            HowToSheet(item: currentItem, planned: entry?.item) { showingCues = false }
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showingList) {
            exerciseListSheet
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
    }

    private func withDialogs<Page: View>(_ page: Page) -> some View {
        page
        .confirmationDialog(AppLanguage.t(queue.totalLogged > 0 ? "Stop here?" : "Nothing done yet."), isPresented: $showingLeave, titleVisibility: .visible) {
            if queue.totalLogged > 0 {
                Button("Save what I did") { finishWorkout() }
                // Whoever leaves early may only have to be somewhere: the rest can be shorter instead of gone.
                if !timeChoices.isEmpty { Button("I'm short on time") { openShortOnTime() } }
                // The clock stops at once; the page after the dialog has gone, so it always shows.
                Button("Something hurts") { cancelHold(); soon { openPain() } }
                Button("Delete workout", role: .destructive) { soon { askDelete = true } }
            } else {
                if !timeChoices.isEmpty { Button("I'm short on time") { openShortOnTime() } }
                Button("Leave", role: .destructive) { discard() }
            }
            Button("Keep going", role: .cancel) {}
        } message: {
            if queue.totalLogged > 0 { Text(verbatim: LiveEnd.soFar(queue.exercisesDone)) }
        }
        .alert(AppLanguage.t("Delete it?"), isPresented: $askDelete) {
            Button("Delete", role: .destructive) { discard() }
            Button("Keep it", role: .cancel) {}
        } message: {
            Text("This can't be undone.")
        }
        .alert(confirmTitle, isPresented: Binding(get: { confirm != nil }, set: { if !$0 { confirm = nil } }), presenting: confirm) { asked in
            confirmButtons(asked)
        }
        .alert(AppLanguage.t(typing == .reps ? "How many?" : "Weight"), isPresented: Binding(get: { typing != nil }, set: { if !$0 { typing = nil } }),
               presenting: typing) { target in
            TextField(target == .reps ? AppLanguage.t("Number") : unit.rawValue, text: $typed)
                #if os(iOS)
                .keyboardType(target == .reps ? .numberPad : .decimalPad)
                #endif
            Button("OK") { takeTyped(target) }
            Button("Cancel", role: .cancel) {}
        }
    }

    private var training: some View {
        VStack(spacing: 0) {
            topBar
            if let safety, safety.isBlocked {
                heldState(safety)
            } else if let entry {
                // The first that fits: picture and steps, then the steps alone, then all of it in a scroll view (B234). The bars
                // above and below stay on screen at every size.
                ViewThatFits(in: .vertical) {
                    middle(entry, picture: true)
                    middle(entry, picture: false)
                    ScrollView { middle(entry, picture: typeSize.isAccessibilitySize) }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .animation(.easeInOut(duration: 0.3), value: restRemaining > 0)
                .animation(.easeInOut(duration: 0.3), value: queue.currentID)
                .animation(.easeInOut(duration: 0.25), value: editingDose)
                .animation(.easeInOut(duration: 0.3), value: hold == nil)
                bottomBar(entry)
            } else {
                emptyState
            }
        }
    }

    private func middle(_ entry: LiveQueue.Entry, picture: Bool) -> some View {
        VStack(alignment: .leading, spacing: Space.s) {
            itemHeader(entry)
            if let nextUp, saysNextUp { nextUpLine(nextUp) }
            // At the largest text sizes the picture pushed the reps and the rest clock under the buttons: there it comes after them.
            if !typeSize.isAccessibilitySize { figurePanel(entry, picture: picture) }
            statusCard(entry)
            if editingDose, !allDone, hold == nil, !findsWeight(entry) {
                doseControls(entry.item)
                    .transition(.moving(.opacity.combined(with: .move(edge: .top))))
            }
            if typeSize.isAccessibilitySize { figurePanel(entry, picture: picture) }
        }
        .pageMargins()
        .padding(.bottom, Space.xs)
    }

    @ViewBuilder
    private var noteBanner: some View {
        if let note {
            Text(verbatim: note)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(AppTheme.onAccent)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, Space.m)
                .padding(.vertical, Space.xs)
                .frame(minHeight: 40)
                .background(AppTheme.accent.opacity(0.92), in: RoundedRectangle(cornerRadius: Radius.tile, style: .continuous))
                .padding(.horizontal, Layout.page)
                // Just under the top bar.
                .padding(.top, Layout.barTop + Layout.barButton + Space.xs)
                .transition(.moving(.move(edge: .top).combined(with: .opacity)))
                .accessibilityAddTraits(.isStaticText)
        }
    }

    // MARK: - Bars

    /// One exit, the clock, the rare things; the segments open the list.
    private var topBar: some View {
        VStack(spacing: Space.xxs) {
            SheetTopBar(leading: .close, leadingLabel: "End workout", onLeading: leaveTapped) {
                #if os(iOS) && !APP_EXTENSION
                if voice.isListening {
                    // Only while listening: a small pill, tap to stop.
                    Button { voice.toggle() } label: {
                        pill { Label("Listening", systemImage: "waveform") }
                    }
                    .buttonStyle(.pressable)
                    .accessibilityLabel("Stop listening")
                    .transition(.opacity)
                }
                #endif
                if entry != nil, safety?.isBlocked != true { exerciseMenu }
            }
            .overlay(alignment: .top) {
                TimelineView(.periodic(from: startedAt, by: 1)) { context in
                    Text(verbatim: elapsedText(context.date))
                        .scaledFont(size: 20, weight: .regular, relativeTo: .title3, monospacedDigit: true)
                        .foregroundStyle(AppTheme.ink)
                        .accessibilityLabel("Time")
                        .accessibilityValue(elapsedText(context.date))
                }
                // Between the two round buttons: this one line stops growing before it meets them.
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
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
                .accessibilityValue(tr("\(queue.totalLogged) of \(queue.totalSets) sets done"))
                .pageMargins()
            }
        }
        .padding(.bottom, Space.xs)
    }

    /// One bar per exercise, filling set by set; a wider gap between warm-up, workout and cool-down.
    private var segments: some View {
        HStack(spacing: Space.xxs) {
            ForEach(Array(queue.entries.enumerated()), id: \.element.id) { position, entry in
                let isCurrent = entry.id == queue.currentID
                let fraction = Double(min(entry.logged, entry.sets)) / Double(entry.sets)
                let isOut = entry.isClosed && !entry.setsDone
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(AppTheme.ink.opacity(isCurrent ? 0.28 : 0.14))
                        Capsule()
                            .fill(isOut ? AppTheme.ink.opacity(0.3) : AuraTone.training.mark)
                            .frame(width: geo.size.width * (isOut ? 1 : fraction))
                    }
                }
                .frame(height: 4)   // drawing: the progress track, as thin as StepProgressBar
                .padding(.leading, position > 0 && queue.hasParts && queue.entries[position - 1].part != entry.part ? Space.xs : 0)
            }
        }
        .animation(.easeOut(duration: 0.4), value: queue.totalLogged)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private var exerciseMenu: some View {
        #if os(iOS)
        Menu {
            Button { picker = .add } label: { Label("Add an exercise", systemImage: "plus") }
            Button { showingList = true } label: { Label("All exercises", systemImage: "list.bullet") }
            #if !APP_EXTENSION
            if WorkoutVoiceListener.isOffered {
                Button {
                    voice.toggle()
                } label: {
                    Label(voice.isListening ? "Stop listening" : "Use your voice", systemImage: voice.isListening ? "mic.slash" : "mic")
                }
            }
            #endif
            SwiftUI.Picker("Units", selection: $unitRaw) {
                ForEach(WeightUnit.allCases, id: \.self) { option in
                    Text(option == .lb ? "Pounds (lb)" : "Kilograms (kg)").tag(option.rawValue)
                }
            }
        } label: {
            CircleIconFace(systemImage: "ellipsis")
        }
        .accessibilityLabel("More")
        #else
        Button { showingList = true } label: { CircleIconFace(systemImage: "ellipsis") }
            .accessibilityLabel("All exercises")
        #endif
    }

    /// Swap or skip left, Something hurts? right, one big button under them, in every state (CH05, CH18).
    private func bottomBar(_ entry: LiveQueue.Entry) -> some View {
        let sides = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0))
                                                 : AnyLayout(HStackLayout(alignment: .top, spacing: Space.m))
        return VStack(spacing: Space.xs) {
            // Above the others, so nothing moves under a finger while it is there.
            if typeSize.isAccessibilitySize { undoPill.frame(maxWidth: .infinity, alignment: .leading) }
            sides {
                Button { cancelHoldBeforeSwap(); readTimeChoices(); showingSwap = true } label: { sideLabel("Swap or skip") }
                    .buttonStyle(.pressable)
                    // Its place stays when everything is done; there is nothing left to swap.
                    .opacity(entry.isClosed ? 0 : 1)
                    .disabled(entry.isClosed)
                    .accessibilityHidden(entry.isClosed)
                if !typeSize.isAccessibilitySize { Spacer(minLength: 0) }
                Button { openPain() } label: {
                    VStack(alignment: typeSize.isAccessibilitySize ? .leading : .trailing, spacing: 0) {
                        sideLabel("Something hurts?", minHeight: help.longPainLabel ? 28 : 44)
                        if help.longPainLabel {
                            Text("Stop and tap here.")
                                .font(.footnote)
                                .foregroundStyle(AppTheme.secondaryText)
                                .multilineTextAlignment(.trailing)
                        }
                    }
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.pressable)
                .accessibilityIdentifier("live.hurts")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            mainButton(entry)
                .opacity(actionDimmed ? 0.5 : 1)
                .accessibilityIdentifier("live.action")
        }
        .pageMargins()
        .padding(.top, Space.xxs)
        .padding(.bottom, Layout.actionBottom)
    }

    private func sideLabel(_ title: String, minHeight: CGFloat = 44) -> some View {
        Text(title)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(AppTheme.ink.opacity(0.8))
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .frame(minHeight: minHeight)
            .contentShape(Rectangle())
    }

    @ViewBuilder
    private func mainButton(_ entry: LiveQueue.Entry) -> some View {
        if allDone {
            Button("Finish") { tapped { if queue.totalLogged > 0 { finishWorkout() } else { timeChoices = []; showingLeave = true } } }
                .buttonStyle(.primary)
        } else if restRemaining > 0 {
            // Quiet on purpose: the strong button never means less rest.
            Button("Skip rest") { tapped { endRest() } }
                .buttonStyle(.secondary)
        } else if hold != nil, holdReading?.phase == .getReady {
            Button("Start") { tapped { skipReady() } }
                .buttonStyle(.primary)
        } else if hold != nil {
            Button("Done") { tapped { finishHold(at: .now) } }
                .buttonStyle(.primary)
                .accessibilityHint(AppLanguage.t("Saves the time so far"))
        } else if findsWeight(entry) {
            Button("Start") { tapped { foundWeight.insert(entry.id); editingDose = true } }
                .buttonStyle(.primary)
        } else if LiveSet.isTimed(kind: entry.item.dose.kind) {
            Button("Start") { tapped { startHold(entry) } }
                .buttonStyle(.primary)
        } else {
            Button("Done") { tapped { doneTapped(entry) } }
                .buttonStyle(.primary)
        }
    }

    /// A tap on the big button counts only when it has had this meaning for a moment.
    private func tapped(_ action: () -> Void) {
        guard Date.now >= actionGuardUntil else { return }
        action()
    }

    private func guardAction(dimmed: Bool) {
        actionGuardUntil = .now.addingTimeInterval(1)
        guard dimmed else { return }
        actionDimmed = true
        Task {
            try? await Task.sleep(for: .seconds(1))
            actionDimmed = false
        }
    }

    private func pill<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        content()
            .font(.footnote.weight(.semibold))
            .foregroundStyle(AppTheme.ink)
            .padding(.horizontal, Space.s)
            .padding(.vertical, Space.xxs)
            .frame(minHeight: 36)
            .background(AppTheme.glass, in: Capsule())
            .overlay { Capsule().strokeBorder(AppTheme.glassEdge, lineWidth: 1) }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
    }

    // MARK: - What it is and how it looks

    /// "Warm-up · 1 of 3" and the name. The part of the workout, not the trained quality (F150).
    private func itemHeader(_ entry: LiveQueue.Entry) -> some View {
        VStack(alignment: .leading, spacing: Space.xxs) {
            // At the largest text sizes the line about practice needs this room; the bars above say where the workout is.
            if !typeSize.isAccessibilitySize || !saysNextUp {
                Text(verbatim: placeLine(entry))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.secondaryText)
            }
            Text(verbatim: name(entry.item.itemSlug))
                .scaledFont(size: 30, weight: .regular, relativeTo: .largeTitle)
                .tracking(-0.7)
                .foregroundStyle(AppTheme.ink)
                .lineLimit(typeSize.isAccessibilitySize ? nil : 2)
                .minimumScaleFactor(0.7)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
                .contentTransition(.opacity)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func placeLine(_ entry: LiveQueue.Entry) -> String {
        if queue.hasParts, let place = queue.place(of: entry.id) { return LiveWords.place(place) }
        return tr("\((queue.index(of: entry.id) ?? 0) + 1) of \(queue.entries.count)")
    }

    private var steps: [String]? {
        guard isNew, !help.trainsRegularly, !typeSize.isAccessibilitySize else { return nil }
        return entry.flatMap { ExerciseSteps.steps($0.item.itemSlug) }
    }

    /// The picture, the steps of an exercise that is new, and the way to all of it. A tap anywhere opens How to do it (B005).
    private func figurePanel(_ entry: LiveQueue.Entry, picture: Bool) -> some View {
        Button { showingCues = true } label: {
            VStack(alignment: .leading, spacing: Space.s) {
                if picture, let pattern = currentItem?.posePattern {
                    RigPoseView(pattern: pattern, muscles: currentItem?.muscles ?? [:])
                        // The figure has a tap of its own elsewhere; here the whole card is the button.
                        .allowsHitTesting(false)
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 96, idealHeight: typeSize.isAccessibilitySize ? 96 : 120,
                               maxHeight: typeSize.isAccessibilitySize ? 96 : .infinity)
                }
                if let steps { ExerciseStepList(steps: steps) }
                HStack(spacing: Space.xxs) {
                    Text(panelLink)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: Space.xs)
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.medium))
                        .accessibilityHidden(true)
                }
                .font(.footnote.weight(.medium))
                .foregroundStyle(AppTheme.secondaryText)
            }
            .padding(.horizontal, Layout.card)
            .padding(.vertical, Space.s)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppTheme.tile, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
            .overlay { RoundedRectangle(cornerRadius: Radius.card, style: .continuous).strokeBorder(AppTheme.glassEdge, lineWidth: 1) }
            .contentShape(Rectangle())
            .id(entry.item.itemSlug)
            .transition(.opacity)
        }
        .buttonStyle(.pressable)
        .accessibilityLabel("How to do it")
        .accessibilityValue(steps.map { $0.map { AppLanguage.t($0) }.joined(separator: " ") } ?? "")
    }

    private var panelLink: String {
        if steps != nil || typeSize.isAccessibilitySize { return "How to do it" }
        if isNew { return "New to you? See how it works" }
        return currentItem?.cues.first ?? "How to do it"
    }

    // MARK: - The card

    /// The set, the rest, the clock or "all done": one card of one height.
    @ViewBuilder
    private func statusCard(_ entry: LiveQueue.Entry) -> some View {
        if allDone {
            doneCard
        } else if restRemaining > 0 {
            restCard(entry)
        } else if let hold, let holdReading {
            holdCard(entry, hold, holdReading)
        } else if findsWeight(entry) {
            findWeightCard
        } else {
            workCard(entry)
        }
    }

    private func card<Content: View>(_ tone: AuraTone, @ViewBuilder _ content: () -> Content) -> some View {
        AuraCard(tone, focus: UnitPoint(x: 0.18, y: 0.5), radius: 170) {
            VStack(alignment: .leading, spacing: Space.xs, content: content)
                .frame(maxWidth: .infinity, minHeight: cardHeight, alignment: .topLeading)
        }
    }

    private func cardLine(_ text: String) -> some View {
        Text(verbatim: text)
            .font(.subheadline)
            .foregroundStyle(AppTheme.ink.opacity(0.85))
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// What stands top left, and Undo top right for a moment.
    private func cardTop(_ title: String?, marks entry: LiveQueue.Entry? = nil) -> some View {
        HStack(spacing: Space.s) {
            VStack(alignment: .leading, spacing: Space.xs) {
                if let title {
                    Text(verbatim: title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.ink.opacity(0.8))
                        .fixedSize(horizontal: false, vertical: true)
                }
                if let entry { SetMarks(done: entry.logged, sets: entry.sets) }
            }
            Spacer(minLength: 0)
            // At the largest text sizes the card can start under the buttons: there Undo stands with them (`bottomBar`).
            if !typeSize.isAccessibilitySize { undoPill }
        }
        .animation(.easeInOut(duration: 0.2), value: undo != nil)
    }

    @ViewBuilder
    private var undoPill: some View {
        if let undo {
            Button { undoLast() } label: { pill { Text(verbatim: undoText(undo)).multilineTextAlignment(.leading) } }
                .buttonStyle(.pressable)
                .transition(.opacity)
                .accessibilityIdentifier("live.undo")
        }
    }

    private func undoText(_ undo: Undo) -> String {
        switch undo {
        case .set: help.newToWorkouts && help.finishedWorkouts == 0 && queue.totalLogged == 1 ? tr("First set done · Undo") : tr("Saved · Undo")
        case .skip: tr("Skipped · Undo")
        case .later(_, let name): tr("\(name) comes later · Undo")
        case .shorter: tr("Shorter now · Undo")
        }
    }

    private var doneCard: some View {
        let skipped = queue.skippedByChoice
        return card(.game) {
            cardTop(nil)
            Text(queue.totalLogged > 0 ? "Every set done." : "Nothing done yet.")
                .font(.title2)
                .foregroundStyle(AppTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
            if queue.totalLogged > 0 { cardLine(tr("Tap Finish to save it.")) }
            if !skipped.isEmpty {
                // Skipped isn't gone: the machine may be free now (B073).
                Button { showingList = true } label: {
                    pill { Text(verbatim: skipped.count == 1 ? tr("Do the skipped exercise") : tr("Do a skipped exercise")) }
                }
                .buttonStyle(.pressable)
            }
        }
    }

    private func workCard(_ entry: LiveQueue.Entry) -> some View {
        card(.training) {
            if entry.sets > 1 {
                cardTop(tr("Set \(min(entry.logged + 1, entry.sets)) of \(entry.sets)"), marks: entry)
            } else if undo != nil {
                cardTop(nil)
            }
            valuesButton(entry.item, size: 32)
            ForEach(cardLines(entry), id: \.self) { cardLine($0) }
        }
    }

    /// What to do, when to stop, why the number is what it is, what comes after: at most two of them (`LiveWords.lines`).
    private func cardLines(_ entry: LiveQueue.Entry) -> [String] {
        let item = entry.item
        let next = queue.next(after: entry.id)
        return LiveWords.lines(LiveWords.SetFacts(
            done: entry.logged, sets: entry.sets,
            doIt: help.newToWorkouts ? doIt(item) : nil,
            reason: reason,
            effort: LiveWords.effort(item.effort, limit: isStartingLevel && item.dose.kind == "reps" ? reps : nil),
            easing: pain.easing.flatMap { area in pain.stage.map { LiveWords.easingEffort(area, $0) } },
            reasonIsPain: reason != nil && (pain.open || (pain.easing != nil && lastKg != nil)),
            lighterSets: weightKg > 0 ? item.rampSets ?? 0 : 0,
            next: next.map { name($0.item.itemSlug) }))
    }

    private func doIt(_ item: GeneratedPlannedItem) -> String {
        LiveWords.doIt(kind: item.dose.kind, sets: item.dose.sets, reps: reps, distance: Measure.distance(m: distanceM), contacts: contacts,
                       perSide: item.dose.perSide == true, clock: clockKind(item))
    }

    private func clockKind(_ item: GeneratedPlannedItem) -> LiveSet.Clock {
        let profile = catalogue.item(item.itemSlug)?.planProfile
        return LiveSet.clockKind(block: item.block, role: profile?.role, pattern: profile?.pattern)
    }

    /// "8 reps · 60 kg", "8 times", "30 seconds on each side": what this set asks, from the values that will be saved.
    private func valuesText(_ item: GeneratedPlannedItem) -> String {
        let text = LiveSet.values(kind: item.dose.kind, reps: reps, weight: showsWeightRow(item) && weightKg > 0 ? unit.format(kg: weightKg) : nil,
                                  seconds: seconds, distance: Measure.distance(m: distanceM), contacts: contacts,
                                  perSide: item.dose.perSide == true, newcomer: help.newToWorkouts)
        return text.isEmpty ? DoseFormatter.text(item.dose) : text
    }

    /// The values as the card's hero; a tap opens the steppers (W2).
    private func valuesButton(_ item: GeneratedPlannedItem, size: CGFloat) -> some View {
        let text = valuesText(item)
        return Button { editingDose.toggle() } label: {
            HStack(alignment: .firstTextBaseline, spacing: Space.xs) {
                Text(verbatim: text)
                    .scaledFont(size: size, weight: .light, relativeTo: .title, monospacedDigit: true)
                    .foregroundStyle(AppTheme.ink)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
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
        .accessibilityHint(AppLanguage.t(editingDose ? "Hides the controls" : "Change it"))
        .accessibilityIdentifier("live.values")
    }

    /// First moment of a new exercise with weight: get it. Only with the coach's OK (`WeightHelp.isApprovedByCoach`).
    private func findsWeight(_ entry: LiveQueue.Entry) -> Bool {
        WeightHelp.isApprovedByCoach && isNew && !help.trainsRegularly && entry.logged == 0 && !foundWeight.contains(entry.id)
            && weightKg < 0.1 && showsWeightRow(entry.item) && weightKind != nil && restRemaining == 0
    }

    private var weightKind: WeightHelp.Kind? {
        currentItem.flatMap { WeightHelp.kind(slug: $0.slug, equipment: $0.equipment) }
    }

    private var findWeightCard: some View {
        card(.training) {
            cardTop(nil)
            Text("Find your weight")
                .font(.title2)
                .foregroundStyle(AppTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
            if let weightKind { cardLine(AppLanguage.t(weightKind.find)) }
        }
    }

    /// A timed set running: get ready, the clock, the other side.
    private func holdCard(_ entry: LiveQueue.Entry, _ clock: HoldClock, _ reading: HoldClock.Reading) -> some View {
        let word: String
        switch reading.phase {
        case .getReady: word = tr("Get ready")
        case .switchSides: word = tr("Other side")
        case .work(let side):
            if clock.perSide {
                word = side == 0 ? tr("First side") : tr("Second side")
            } else {
                switch clockKind(entry.item) {
                case .hold: word = tr("Hold")
                case .stretch: word = tr("Stretch")
                case .interval: word = tr("Go")
                }
            }
        }
        return card(.training) {
            HStack(spacing: Space.m) {
                RingTimer(progress: reading.total > 0 ? Double(reading.remaining) / Double(reading.total) : 0,
                          value: LiveSet.clock(reading.remaining), caption: tr("Time"), size: 112, countdown: true)
                VStack(alignment: .leading, spacing: Space.xxs) {
                    Text(verbatim: word)
                        .font(.title2)
                        .foregroundStyle(AppTheme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    cardLine(tr("It saves itself at 0."))
                }
                Spacer(minLength: 0)
            }
            .accessibilityElement(children: .combine)
        }
    }

    /// The rest: the time, and one thing to say. The next exercise already stands above when this one is done.
    private func restCard(_ entry: LiveQueue.Entry) -> some View {
        card(.body) {
            cardTop(tr("Rest"))
            HStack(spacing: Space.s) {
                Text(verbatim: LiveSet.clock(restRemaining))
                    .scaledFont(size: 44, weight: .light, relativeTo: .largeTitle, monospacedDigit: true)
                    .foregroundStyle(AppTheme.ink)
                    .contentTransition(.numericText())
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .accessibilityLabel(tr("Rest \(LiveSet.clock(restRemaining))"))
                Spacer(minLength: 0)
                restAdjustButton(-15)
                restAdjustButton(15)
            }
            // A new best is told here, between sets.
            if let bestNote { cardLine(bestNote) }
            restBelow(entry)
        }
    }

    @ViewBuilder
    private func restBelow(_ entry: LiveQueue.Entry) -> some View {
        if unweighed != nil {
            cardLine(tr("Which weight was it?"))
            FitRow(spacing: Space.xs) {
                ChoicePill(title: "Type it", isSelected: false) { typed = ""; typing = .savedSet }
                ChoicePill(title: "I don't know", isSelected: false) { unweighed = nil }
            }
        } else if entry.id != lastLoggedID {
            cardLine(LiveWords.need(next: catalogue.item(entry.item.itemSlug)?.equipment ?? [], now: lastEquipment))
            cardLine(tr("You can go there now."))
        } else if let weightReply {
            cardLine(weightReply)
        } else if WeightHelp.asks(weightKg: weightKg, setsLeft: entry.sets - entry.logged, settledKg: WeightSettled.kg(entry.item.itemSlug), pain: pain) {
            cardLine(tr("How was the weight?"))
            FitRow(spacing: Space.xs) {
                ForEach(WeightHelp.Answer.allCases, id: \.self) { answer in
                    ChoicePill(title: answer.title, isSelected: false) { answerWeight(answer, entry) }
                }
            }
        } else if showsFirstRest {
            cardLine(tr("Catch your breath. The next set comes up by itself."))
        } else {
            // The next set's values, changeable now.
            valuesButton(entry.item, size: 22)
        }
    }

    private var lastEquipment: [String] {
        lastLoggedID.flatMap { queue.entry($0) }.flatMap { catalogue.item($0.item.itemSlug)?.equipment } ?? []
    }

    /// −15 s / +15 s on the rest; down to zero ends it.
    private func restAdjustButton(_ delta: Int) -> some View {
        Button {
            if delta < 0, restRemaining + delta <= 0 { endRest(); return }
            restEndsAt = (restEndsAt ?? .now).addingTimeInterval(Double(delta))
            restRemaining += delta
            if delta > 0 { restTotal += delta }
            updateActivity()
        } label: {
            Text(verbatim: delta < 0 ? "\u{2212}15 s" : "+15 s")
                .font(.subheadline.weight(.semibold).monospacedDigit())
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .foregroundStyle(AppTheme.ink)
                .padding(.horizontal, Space.s)
                .frame(minWidth: 60, minHeight: 44)
                .background(AppTheme.glass, in: Capsule())
                .overlay { Capsule().strokeBorder(AppTheme.glassEdge, lineWidth: 1) }
        }
        .buttonStyle(.pressable)
        .accessibilityLabel(delta < 0 ? "15 seconds less rest" : "15 seconds more rest")
    }

    // MARK: - The numbers

    /// Whether this exercise gets a weight row (W3): real load, a weight used before, or "Add weight" tapped.
    private func showsWeightRow(_ item: GeneratedPlannedItem) -> Bool {
        addingWeight || LiveSet.showsWeight(kind: item.dose.kind, load: item.dose.load ?? currentItem?.defaultDose.load,
                                            equipment: currentItem?.equipment ?? [], weightKg: max(weightKg, lastKg ?? 0))
    }

    /// Never on a warm-up or a stretch: there it would only invite a mistake.
    private func canAddWeight(_ item: GeneratedPlannedItem) -> Bool {
        item.block != .prep && item.block != .cooldown && item.block != .mobility && currentItem?.planProfile.role != "mobility"
    }

    @ViewBuilder
    private func doseControls(_ item: GeneratedPlannedItem) -> some View {
        switch item.dose.kind {
        case "reps":
            VStack(alignment: .leading, spacing: Space.xs) {
                if showsWeightRow(item) {
                    // Side by side where both fit whole, else below each other.
                    ViewThatFits(in: .horizontal) {
                        HStack(alignment: .top, spacing: Space.s) { weightStepper; repsStepper }
                        VStack(alignment: .leading, spacing: Space.xs) { weightStepper; repsStepper }
                    }
                } else {
                    repsStepper
                    if canAddWeight(item) {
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
            }
        case "time":
            LiveStepper(label: "Seconds", value: "\(seconds)", onMinus: { seconds = max(5, seconds - 5) }, onPlus: { seconds = min(3600, seconds + 5) })
        case "distance":
            LiveStepper(label: "Distance", value: Measure.distance(m: distanceM), onMinus: { distanceM = max(5, distanceM - 5) },
                        onPlus: { distanceM = min(20_000, distanceM + 5) })
        case "contacts":
            LiveStepper(label: "Jumps", value: "\(contacts)", onMinus: { contacts = max(1, contacts - 1) }, onPlus: { contacts = min(100, contacts + 1) })
        default:
            EmptyView()
        }
    }

    private var repsStepper: some View {
        LiveStepper(label: "How many", value: "\(reps)", onType: { typed = "\(reps)"; typing = .reps }, onMinus: { reps = max(1, reps - 1) },
                    onPlus: { reps = min(100, reps + 1) })
    }

    private var weightStepper: some View {
        let hint = weightKind.map { WeightHelp.meaning($0, equipment: currentItem?.equipment ?? []) }
        return LiveStepper(label: "Weight", value: weightKg < 0.1 ? AppLanguage.t("tap to type") : unit.format(kg: weightKg), hint: hint,
                           onType: { typed = ""; typing = .weight }, onMinus: { weightKg = max(0, weightKg - unit.stepKg) },
                           onPlus: { setWeight(weightKg + unit.stepKg) })
    }

    private func key(_ what: String) -> String { "\(queue.currentID ?? -1).\(what)" }

    /// Nothing goes on top of the last weight of an area easing back in without being asked once.
    private func setWeight(_ kg: Double) {
        let new = min(400, max(0, kg))
        if let area = pain.easing, let lastKg, new > lastKg + 0.01, !confirmed.contains(key("easing")) {
            confirm = .easing(new, last: lastKg, area: area)
        } else {
            weightKg = new
        }
    }

    private func takeTyped(_ target: Typing) {
        guard let value = SessionEditSheet.number(typed), value > 0 else { return }
        switch target {
        case .reps: reps = min(100, max(1, Int(min(value, 100))))
        case .weight:
            // After the number pad has gone: it may ask once more.
            soon { setWeight(unit.kg(from: value)) }
        case .savedSet:
            guard let set = unweighed, let session else { return }
            let kg = min(400, unit.kg(from: value))
            set.weightKg = kg
            session.syncedAt = nil
            try? modelContext.save()
            unweighed = nil
            if entry?.item.itemSlug == set.itemSlug { weightKg = kg }
        }
    }

    private var confirmTitle: String {
        switch confirm {
        case .reps(let entered, let planned)?: tr("\(entered) instead of \(planned). Is that right?")
        case .weight(let kg, let last)?: tr("\(unit.format(kg: kg)) instead of \(unit.format(kg: last)). Is that right?")
        case .easing(_, let last, let area)?: LiveWords.stillEasing(area, lastWeight: unit.format(kg: last))
        case nil: ""
        }
    }

    @ViewBuilder
    private func confirmButtons(_ asked: Confirm) -> some View {
        switch asked {
        case .reps:
            Button("Yes") {
                confirmed.insert(key("reps"))
                // After the alert has gone: the next question may follow.
                soon { if let entry { doneTapped(entry) } }
            }
            Button("Change", role: .cancel) { editingDose = true }
        case .weight:
            Button("Yes") {
                confirmed.insert(key("weight"))
                // After the alert has gone: the next question may follow.
                soon { if let entry { doneTapped(entry) } }
            }
            Button("Change", role: .cancel) { editingDose = true }
        case .easing(let kg, let last, _):
            Button(tr("Stay at \(unit.format(kg: last))"), role: .cancel) { weightKg = last }
            Button(tr("Use \(unit.format(kg: kg))")) { confirmed.insert(key("easing")); weightKg = kg }
        }
    }

    /// Done on a counted set: a number that can't be right is asked about once, then it's saved.
    private func doneTapped(_ entry: LiveQueue.Entry) {
        let dose = entry.item.dose
        if dose.kind == "reps", LiveSet.looksWrong(entered: reps, planned: dose.reps), !confirmed.contains(key("reps")) {
            confirm = .reps(reps, planned: dose.reps ?? reps)
        } else if showsWeightRow(entry.item), LiveSet.looksWrong(kg: weightKg, last: lastKg), !confirmed.contains(key("weight")) {
            confirm = .weight(weightKg, last: lastKg ?? weightKg)
        } else {
            logSet(entry)
        }
    }

    private func answerWeight(_ answer: WeightHelp.Answer, _ entry: LiveQueue.Entry) {
        let slug = entry.item.itemSlug
        let reply = WeightHelp.reply(answer, weightKg: weightKg, stepKg: unit.stepKg, allowed: mayStepUp, stepsTaken: stepsTaken[entry.id, default: 0],
                                     startingLevel: isStartingLevel)
        if reply.settled { WeightSettled.set(weightKg, for: slug) }
        if reply.steppedUp { stepsTaken[entry.id, default: 0] += 1 }
        weightKg = reply.weightKg ?? 0
        weightReply = WeightHelp.text(reply, reps: reps, weight: reply.weightKg.map { unit.format(kg: $0) })
        updateActivity()
    }

    // MARK: - Pages over the workout

    private func pickerSheet(_ purpose: Picker) -> some View {
        // The same rules the plan was built with: a swap offers only same-purpose, eligible replacements; an addition leaves
        // out what today's safety rules keep out. Both are checked again on the tap.
        let check = TodayEngine.substitutionCheck(athlete: athlete, catalogue: catalogue, requested: planned?.decision?.sessionType)
        let slugs = Set(queue.items.map(\.itemSlug))
        let old = purpose.swaps.flatMap { queue.entry($0) }?.item.itemSlug
        let dayHold = TodayEngine.trainingHold()
        return ExercisePickerSheet(catalogue: catalogue, sports: SportVisibility.sports(for: athlete),
                                   swapOptions: old.flatMap { check?.options(for: $0, in: slugs) }?
                                       .filter { TrainingGate.pickRefusal($0, hold: dayHold) == nil },
                                   isBlocked: { TrainingGate.pickRefusal($0, hold: dayHold) != nil || check?.additionBlocked($0) != nil },
                                   refusal: { pickRefusal($0, replacing: old) }) { item in
            if case .swap(let id) = purpose { swap(id, to: item) } else { add(item) }
        }
    }

    /// All exercises by part: tap one to go there; what is left out for safety says why and stays out.
    private var exerciseListSheet: some View {
        VStack(spacing: 0) {
            SheetTopBar(onLeading: { showingList = false })
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    ScreenTitle("All exercises")
                        .padding(.bottom, Space.l)
                    ForEach(Array(queue.entries.enumerated()), id: \.element.id) { position, entry in
                        if queue.hasParts, position == 0 || queue.entries[position - 1].part != entry.part {
                            Text(entry.part.title)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(AppTheme.secondaryText)
                                .padding(.top, position == 0 ? 0 : Space.l)
                                .accessibilityAddTraits(.isHeader)
                        }
                        listRow(entry, number: queue.hasParts ? queue.place(of: entry.id)?.number ?? position + 1 : position + 1)
                    }
                    Button {
                        showingList = false
                        soon { picker = .add }
                    } label: {
                        Label("Add an exercise", systemImage: "plus")
                    }
                    .buttonStyle(.secondary)
                    .padding(.top, Space.l)
                }
                .pageMargins()
                .padding(.top, Layout.titleTop)
                .padding(.bottom, Space.xxl)
            }
            .scrollIndicators(.hidden)
        }
        .background(AppTheme.background.ignoresSafeArea())
    }

    private func listRow(_ entry: LiveQueue.Entry, number: Int) -> some View {
        let isCurrent = entry.id == queue.currentID
        let filled = entry.setsDone ? AppTheme.green : (isCurrent ? AppTheme.accent : AppTheme.glass)
        return Button {
            showingList = false
            go(to: entry.id)
        } label: {
            HStack(spacing: Space.m) {
                // Done = green, here = the charcoal puck, the rest glass.
                ZStack {
                    Circle().fill(filled)
                    Circle().strokeBorder(entry.setsDone || isCurrent ? Color.clear : AppTheme.glassEdge, lineWidth: 1)
                    if entry.setsDone {
                        Image(systemName: "checkmark").font(.caption.weight(.semibold)).foregroundStyle(AppTheme.onAccent)
                    } else {
                        Text(verbatim: "\(number)").font(.footnote.weight(.medium).monospacedDigit())
                            .foregroundStyle(isCurrent ? AppTheme.onAccent : AppTheme.ink)
                    }
                }
                // The rows' one glyph column.
                .frame(width: 28, height: 28)
                .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: Space.xxs) {
                    Text(verbatim: name(entry.item.itemSlug))
                        .font(.body.weight(isCurrent ? .semibold : .regular))
                        .foregroundStyle(AppTheme.ink)
                    Text(verbatim: listDetail(entry))
                        .font(.footnote)
                        .foregroundStyle(AppTheme.secondaryText)
                }
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .padding(.vertical, Space.xs)
            .frame(minHeight: 56)
            .contentShape(Rectangle())
        }
        .buttonStyle(.pressable)
    }

    private func listDetail(_ entry: LiveQueue.Entry) -> String {
        if !entry.setsDone {
            if let area = entry.hurt { return tr("Left out: \(AppLanguage.t(area.title))") }
            if entry.leftOut == .pain {
                let places = PainArea.allCases.filter { TodaysPain.areas().contains($0) }.map { AppLanguage.t($0.title) }
                if !places.isEmpty { return tr("Left out: \(places.joined(separator: ", "))") }
            }
            if let reason = entry.leftOut { return tr("Left out: \(AppLanguage.t(reason.sentence))") }
            if entry.skipped { return tr("Skipped. Tap to do it after all.") }
        }
        return tr("\(entry.logged) of \(entry.sets) sets done")
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: Space.xl) {
            Spacer()
            Headline([.strong("Log a workout. "), .soft("Add exercises on the way. Every set is saved right away, also without internet.")], size: 30)
            Button("Add first exercise") { picker = .add }
                .buttonStyle(.primary)
            Spacer()
        }
        .pageMargins()
    }

    /// Not today: the reason in ATHLE's own calm words. What was already done can still be saved.
    private func heldState(_ check: StartCheck) -> some View {
        VStack(spacing: 0) {
            ScrollView {
                TrainingHoldMessage(check: check, size: 30)
                    .pageMargins()
                    .padding(.top, Layout.section)
            }
            Group {
                if queue.totalLogged > 0 {
                    Button("Save what I did") { finishWorkout() }
                        .buttonStyle(.primary)
                        .accessibilityIdentifier("hold.save")
                } else {
                    Button("Close") { if session == nil { dismiss() } else { discard() } }
                        .buttonStyle(.primary)
                        .accessibilityIdentifier("hold.close")
                }
            }
            .pageMargins()
            .padding(.bottom, Layout.actionBottom)
        }
    }

    // MARK: - Safety

    /// Asks the one gate again with what ATHLE knows now: what hurts is left out, an area easing back in gets its lighter
    /// dose, and a hold stops the workout. The sets already logged stay.
    private func recheck() {
        guard !catalogue.itemsBySlug.isEmpty, !queue.isEmpty || resuming != nil || planned != nil else {
            // A workout logged from scratch has no list to check; a hold still counts.
            safety = TodayEngine.trainingHold().map { StartCheck(items: [], hold: $0) }
            if safety != nil { stopForHold() }
            return
        }
        let check = TodayEngine.startCheck(queue.items, decision: planned?.decision, coach: kind == .coach, done: queue.donePositions,
                                           athlete: athlete, catalogue: catalogue)
        safety = check
        guard !check.isBlocked else { stopForHold(); return }
        let before = queue.currentID
        let new = queue.apply(items: check.items, leftOut: check.leftOut)
        if let first = new.first, let reason = queue.entry(first)?.leftOut {
            let why = AppLanguage.t(reason.sentence)
            show(new.count == 1 ? tr("1 exercise left out: \(why)") : tr("\(new.count) exercises left out: \(why)"))
        }
        if let before, new.contains(before) { leaveCurrent() }
    }

    /// After something was told. A workout that couldn't start begins once the reason is gone (an answer corrected).
    private func checkAgain() {
        guard isTraining else { return }
        let wasHeld = safety?.isBlocked == true
        if session == nil {
            if wasHeld { Task { await start() } }
        } else {
            recheck()
            readNextUp()
            if wasHeld, safety?.isBlocked != true { prefill(); setIdleTimerDisabled(true); updateActivity() }
        }
    }

    private func stopForHold() {
        cancelHold()
        endRest()
        endActivity()
        picker = nil
        showingList = false
        showingShort = false
        stopListening()
    }

    // MARK: - Something hurts

    /// The clock stops first, so nothing is saved behind the page.
    private func openPain(_ start: LivePainSheet.Start = .places) {
        cancelHold()
        painSheet = start
    }

    /// Pain said out loud while another page is open: that page goes first, or the prompt would never show.
    private func overThePage(_ action: @escaping @MainActor () -> Void) {
        cancelHold()
        guard showingList || showingCues || showingSwap || showingShort || picker != nil || showingLeave || askDelete || confirm != nil || typing != nil else {
            action()
            return
        }
        showingList = false
        showingCues = false
        swapChoice = nil
        showingSwap = false
        showingShort = false
        picker = nil
        showingLeave = false
        askDelete = false
        confirm = nil
        typing = nil
        soon(action)
    }

    private func painSheetClosed() {
        if let stopPicked {
            self.stopPicked = nil
            painPicked = nil
            stop(for: stopPicked)
        } else if let painPicked {
            self.painPicked = nil
            painHeard = painPicked
        }
    }

    /// Pain is saved like pain anywhere else: this workout and the next ones leave the place alone.
    private func stopExercise(_ area: PainArea) {
        hadPain = true
        cancelHold()
        endRest()
        clearUndo()
        if let id = queue.currentID { queue.stop(id, hurt: area) }
        let before = queue.keptOutCount
        LiveSupport.savePain(area)
        recheck()
        guard safety?.isBlocked != true else { return }
        // What the gate can't judge is left out too: with pain, unknown never means safe. Out for the whole workout, like the
        // exercise that hurt: the next check, asked when the app comes back, would open it again.
        let open = LivePain.positionsToLeave(queue.items, catalogue: catalogue, areas: [area]) { position in
            !queue.entries[position].isClosed && queue.entries[position].logged == 0
        }
        open.map { queue.entries[$0].id }.forEach { queue.stop($0, hurt: area) }
        let more = queue.keptOutCount - before
        if more > 0 {
            let place = AppLanguage.t(area.title)
            show(more == 1 ? tr("\(place): 1 more exercise left out") : tr("\(place): \(more) more exercises left out"))
        }
        leaveCurrent()
    }

    private func endBecauseOfPain(_ area: PainArea) {
        hadPain = true
        LiveSupport.savePain(area)
        if queue.totalLogged == 0 { discard() } else { finishWorkout() }
    }

    /// The head or the chest: no question about effort, no result, no way back into the workout. What was done is saved
    /// without a rating, then the help page opens (B084, F244).
    private func stop(for guide: LiveGuide) {
        stopClocks()
        stage = .stopped(guide)
        switch guide {
        case .head: LiveSupport.pauseForHead()
        case .chest: LiveSupport.saveChest()
        }
        if queue.totalLogged > 0 { finishSession(rating: nil) } else { removeSession() }
    }

    // MARK: - Start

    private func start() async {
        guard isTraining else { return }
        help = LiveSupport.adaptation(athlete)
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
                queue = LiveQueue(items: open.items, skipped: Set(open.skipped), logged: logged)
            } else if let planned {
                queue = LiveQueue(items: planned.items, logged: logged)
            } else {
                queue = LiveQueue(items: logged.keys.sorted().map { slug in
                    let item = catalogue.item(slug)
                    var dose = item?.defaultDose ?? Dose(kind: "reps", sets: 3, reps: 8)
                    dose.sets = max(dose.sets, logged[slug] ?? 0)
                    return GeneratedPlannedItem(itemSlug: slug, order: 0, dose: dose, restSec: item?.restSeconds ?? 60, rationale: "", quality: "")
                }, logged: logged)
                // Left open by a version that didn't keep the list.
                if open == nil, !logged.isEmpty { show(tr("We couldn't bring back the rest. Add what's missing.")) }
            }
            loggedCount = resuming.sets.count
            recheck()
            prefill()
        } else if session == nil {
            queue = LiveQueue(items: planned?.items ?? [])
            recheck()
            // Held: no session is started, so nothing is logged that never happened.
            guard safety?.isBlocked != true else { return }
            session = try? SessionLogger(modelContext: modelContext).startSession(athlete: athlete)
            if let session { SessionKinds.record(session.clientId, kind ?? (planned == nil ? nil : .gym)) }
            startedAt = session?.startedAt ?? .now
            prefill()
        }
        guard safety?.isBlocked != true else { return }
        setIdleTimerDisabled(true)
        updateActivity()
        readNextUp()
    }

    // MARK: - Moving through the list

    /// From the list. The exercise at hand just closes the list: its rest, its clock and its numbers go on (B082).
    private func go(to id: Int) {
        guard id != queue.currentID else {
            _ = queue.select(id)   // skipped, and now done after all
            return
        }
        // Left out for safety stays left out, also from the list.
        guard let target = queue.entry(id) else { return }
        if let area = target.hurt, !target.setsDone { show(tr("Left out: \(AppLanguage.t(area.title))")); return }
        if let refused = refusedNow(id) {
            show(AppLanguage.t(refused.sentence))
            return
        }
        lastLoggedID = nil
        move(to: id)
    }

    /// Why the gate keeps this exercise out right now (nil: it may be done, or all its sets are).
    private func refusedNow(_ id: Int) -> IneligibleReason? {
        guard let target = queue.entry(id), !target.setsDone, let position = queue.index(of: id) else { return nil }
        return TodayEngine.startCheck(queue.items, decision: planned?.decision, coach: kind == .coach, done: queue.donePositions,
                                      athlete: athlete, catalogue: catalogue).leftOut[position]
    }

    /// A finished exercise is open again (Undo, "two more") although something it loads was told to hurt since: it stays
    /// left out, like every other one (S9). True when it does.
    private func staysOut(_ id: Int) -> Bool {
        guard queue.entry(id)?.hurt != nil || refusedNow(id) != nil else { return false }
        if queue.currentID == id {
            cancelHold()
            endRest()
        }
        recheck()
        if safety?.isBlocked != true, queue.currentID == id { leaveCurrent() }
        updateActivity()
        return true
    }

    private func move(to id: Int, keepsRest: Bool = false) {
        cancelHold()
        withAnimation(.easeInOut(duration: 0.25)) { _ = queue.select(id) }
        if !keepsRest { endRest() }
        showingCues = false
        prefill()
        updateActivity()
    }

    /// The exercise at hand is closed: on to the next open one. Nothing open any more: the card says so.
    private func leaveCurrent() {
        // Already moved on: saving the pain asks the safety check, which may have done it.
        if let entry, !entry.isClosed { return }
        // Without a next exercise nothing else would stop the clock, and it would save a set on a closed one.
        cancelHold()
        if let next = queue.next(after: queue.currentID) { move(to: next.id) } else { endRest(); updateActivity() }
    }

    private func skipCurrent() {
        guard let id = queue.currentID, entry?.isClosed == false else { return }
        let before = queue
        queue.skip(id)
        leaveCurrent()
        offer(.skip(before))
    }

    private func doLater() {
        guard let id = queue.currentID, let slug = entry?.item.itemSlug else { return }
        let before = queue
        guard queue.moveLater(id) else { return }
        if let now = queue.currentID { move(to: now) }
        offer(.later(before, name: name(slug)))
    }

    // MARK: - Short on time

    private var timePlan: LiveQueue.Plan { LiveQueue.Plan(planned?.decision) }
    private func isLoaded(_ slug: String) -> Bool { catalogue.item(slug).map(SessionDuration.isLoaded) ?? false }

    /// The rest between two sets of the same exercise is already in the time that is left; one before the next exercise isn't.
    private var restOnTop: Int { queue.entries.contains { !$0.isClosed && $0.logged > 0 } ? 0 : restRemaining }

    /// Never for a coach's workout: what matters most in it is the coach's call.
    private func readTimeChoices() {
        timeChoices = kind == .coach || safety?.isBlocked == true ? [] : queue.shorterMinutes(timePlan, loaded: isLoaded)
    }

    /// Read again with every set and when the app comes back: a workout that takes longer than planned runs into practice too.
    private func readNextUp() {
        guard isTraining, kind != .coach, safety?.isBlocked != true, !nextUpClosed else { nextUp = nil; return }
        nextUp = queue.nextUp(DayFactsBuilder.starts(athlete), now: .now, restSeconds: restOnTop, timePlan, loaded: isLoaded)
    }

    private var saysNextUp: Bool { nextUp != nil && !nextUpClosed }

    private func nextUpWords(_ next: LiveQueue.NextUp) -> String {
        let sport = athlete.activeSport ?? athlete.sports.first
        let words = SportLanguage.of(sport?.sportSlug, format: sport?.formatSlug)
        let practice = words.practice.prefix(1).uppercased() + words.practice.dropFirst()
        return tr("\(AppLanguage.t(next.isGame ? words.Event : practice)) at \(DayCard.clock(next.start))")
    }

    /// One line, only when it matters: both times, and one tap to what fits. Put away with the x, it stays away.
    /// At the largest text sizes only what comes and the way out: the whole sentence pushed the reps under the buttons on a small
    /// phone. VoiceOver reads all of it at every size.
    private func nextUpLine(_ next: LiveQueue.NextUp) -> some View {
        let sentence = tr("\(nextUpWords(next)). This won't end until about \(DayCard.clock(next.end)).")
        return HStack(alignment: .center, spacing: Space.xs) {
            Button { cancelHoldBeforeSwap(); readTimeChoices(); showingShort = true } label: {
                VStack(alignment: .leading, spacing: Space.xxs) {
                    Text(verbatim: typeSize.isAccessibilitySize ? nextUpWords(next) : sentence)
                        .foregroundStyle(AppTheme.secondaryText)
                    Text("Make it shorter")
                        .fontWeight(.semibold)
                        .foregroundStyle(AppTheme.ink)
                }
                .font(.subheadline)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.pressable)
            .accessibilityLabel(Text(verbatim: sentence + " " + AppLanguage.t("Make it shorter")))
            .accessibilityIdentifier("live.nextUp")
            Button { nextUpClosed = true; nextUp = nil } label: {
                Image(systemName: "xmark")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(AppTheme.secondaryText)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.pressable)
            .accessibilityLabel("Keep the workout as it is")
        }
    }

    /// The clock stops at once; the page comes after the dialog has gone, so it always shows.
    private func openShortOnTime() {
        cancelHold()
        soon { showingShort = true }
    }

    private var shortOnTimeSheet: some View {
        ShortOnTimeSheet(choices: timeChoices, minutesLeft: max(1, (queue.secondsLeft(timePlan, loaded: isLoaded) + 59) / 60),
                         restSeconds: restOnTop, nextUp: nextUp.map { nextUpWords($0) }, suggested: saidMinutes ?? nextUp?.fits, name: name,
                         shortened: { queue.shortened(to: $0, timePlan, loaded: isLoaded) },
                         onAccept: { showingShort = false; shorten(to: $0) },
                         onFinish: queue.totalLogged > 0 ? { showingShort = false; soon { finishWorkout() } } : nil,
                         onClose: { showingShort = false })
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
    }

    /// The rest of the workout for the minutes there are. A rest that is running goes on: it isn't what makes a workout long.
    private func shorten(to minutes: Int) {
        guard isTraining, safety?.isBlocked != true else { return }
        let before = queue
        queue = queue.shortened(to: minutes, timePlan, loaded: isLoaded).queue
        guard queue != before else { return }
        // Answered: said once, not again a few sets later.
        nextUpClosed = true
        nextUp = nil
        if let entry, entry.isClosed, let next = queue.next(after: nil) { move(to: next.id, keepsRest: true) } else { updateActivity() }
        offer(.shorter(before))
    }

    /// A running clock ends before a swap, so the pick can't land on the next exercise (B076).
    private func cancelHoldBeforeSwap() { cancelHold() }

    private func swapSheetClosed() {
        guard let choice = swapChoice else { return }
        swapChoice = nil
        guard let entry, !entry.isClosed else { return }
        switch choice {
        case .later: doLater()
        case .swap: picker = .swap(entry.id)
        case .lessWeight:
            let reply = WeightHelp.reply(.tooHeavy, weightKg: weightKg, stepKg: unit.stepKg, allowed: false, stepsTaken: 0, startingLevel: true)
            weightKg = reply.weightKg ?? 0
            show(WeightHelp.text(reply, reps: reps, weight: reply.weightKg.map { unit.format(kg: $0) }))
        case .fewer:
            switch entry.item.dose.kind {
            case "time": seconds = max(5, seconds - 10)
            case "distance": distanceM = max(5, distanceM - 5)
            case "contacts": contacts = max(1, contacts - 2)
            default: reps = max(1, reps - 2)
            }
            show(tr("Next: \(valuesText(entry.item))"))
        case .easier(let slug): if let item = catalogue.item(slug) { swap(entry.id, to: item, isEasier: true) }
        case .skip: skipCurrent()
        case .shortOnTime: showingShort = true
        case .hurts: openPain()
        }
        updateActivity()
    }

    /// The exercise's own noted easier version, when today's safety rules allow it and it isn't in the workout yet.
    private func easierVersion(_ item: GeneratedPlannedItem) -> (slug: String, name: String)? {
        let slugs = Set(queue.items.map(\.itemSlug))
        for slug in catalogue.item(item.itemSlug)?.regressions ?? [] where !slugs.contains(slug) {
            guard let easier = catalogue.item(slug), pickRefusal(easier, replacing: nil) == nil else { continue }
            return (slug, easier.name)
        }
        return nil
    }

    /// Another exercise in this one's place, also after the first set: finished sets stay with the old exercise.
    private func swap(_ id: Int, to item: CatalogueItem, isEasier: Bool = false) {
        guard let old = queue.entry(id), !old.setsDone else { return }
        // Checked again at the moment of the swap: pain told since the list opened still counts.
        guard pickRefusal(item, replacing: isEasier ? nil : old.item.itemSlug) == nil else { return }
        cancelHold()
        clearUndo()
        // The prescribed sets, rest, place and effort stay: a lighter week or a reduced session stays as reduced.
        // An area easing back in keeps its lighter dose, also when only the new exercise loads it.
        let new = TrainingGate.eased(Substitution.replacement(for: old.item, with: item), item: item, ramp: PainFollowUp.returning())
        guard queue.swap(id, with: new) != nil else { return }
        recheck()
        prefill()
        updateActivity()
    }

    /// Why `item` can't go in right now (nil = it can): a swap must do the same job and pass every rule, an addition only
    /// today's safety rules. Worked out fresh on every tap.
    private func pickRefusal(_ item: CatalogueItem, replacing old: String?) -> String? {
        // Ill or just back: the plan's own rules don't know it, the gate does (S2).
        if let held = TrainingGate.pickRefusal(item, hold: TodayEngine.trainingHold()) { return held.sentence }
        guard let check = TodayEngine.substitutionCheck(athlete: athlete, catalogue: catalogue, requested: planned?.decision?.sessionType)
        else {
            // No profiles or no sport yet: what hurts still counts.
            return PainFilter.loads(item, areas: TodaysPain.areas()) ? IneligibleReason.pain.sentence : nil
        }
        if let old { return check.refusal(replacing: old, with: item, in: Set(queue.items.map(\.itemSlug)))?.sentence }
        return check.additionBlocked(item)?.sentence
    }

    private func add(_ item: CatalogueItem) {
        guard pickRefusal(item, replacing: nil) == nil else { return }
        var added = GeneratedPlannedItem(
            itemSlug: item.slug, order: queue.entries.count, dose: item.defaultDose, restSec: item.restSeconds,
            rationale: "", quality: item.primaryQuality?.id ?? ""
        )
        // The athlete's own addition: logged like any set, never read as part of the prescription.
        added.origin = .athleteAdded
        clearUndo()
        lastLoggedID = nil
        let id = queue.add(TrainingGate.eased(added, item: item, ramp: PainFollowUp.returning()))
        move(to: id)
        recheck()
    }

    // MARK: - What the next set asks

    /// The most recent logged set of this exercise, a step on when that went well (ProgressionEngine), else the plan's own
    /// dose. Sets of this workout come last: a half-done exercise keeps the numbers the athlete used (B077).
    private func prefill() {
        guard let entry else { return }
        let current = entry.item
        let slug = current.itemSlug
        let descriptor = FetchDescriptor<SetLog>(predicate: #Predicate { $0.itemSlug == slug })
        let earlier = ((try? modelContext.fetch(descriptor)) ?? []).filter { $0.session?.id != session?.id }
        // The last set of the most recent session (not any set of it).
        let previous = earlier.max {
            let a = $0.session?.startedAt ?? .distantPast, b = $1.session?.startedAt ?? .distantPast
            return a == b ? $0.setIndex < $1.setIndex : a < b
        }
        let lastSession = previous?.session
        // A set logged without a weight (the Watch) never wipes the weight used before.
        let lastWeight = earlier.filter { ($0.weightKg ?? 0) > 0 }
            .max { ($0.session?.startedAt ?? .distantPast, $0.setIndex) < ($1.session?.startedAt ?? .distantPast, $1.setIndex) }?.weightKg

        isNew = earlier.isEmpty
        lastKg = lastWeight
        reps = previous?.reps ?? current.dose.reps ?? 8
        weightKg = lastWeight ?? 0
        seconds = previous?.seconds ?? current.dose.seconds ?? 30
        distanceM = previous?.distanceM ?? current.dose.metres ?? 20
        contacts = previous?.contacts ?? current.dose.contacts ?? 10
        weightReply = nil
        // Pain in an area this exercise loads: nothing grows past the plan because of what was done before (N6).
        pain = TodayEngine.painProgression(currentItem)
        if pain.holdsLoad {
            reps = pain.capped(previous?.reps, plan: current.dose.reps) ?? reps
            seconds = pain.capped(previous?.seconds, plan: current.dose.seconds) ?? seconds
            distanceM = pain.capped(previous?.distanceM, plan: current.dose.metres) ?? distanceM
            contacts = pain.capped(previous?.contacts, plan: current.dose.contacts) ?? contacts
        }
        // A weight used before keeps its row, even when stepped down to none.
        addingWeight = (lastWeight ?? 0) > 0

        let target = progression(current, earlier: earlier)
        if let value = target?.reps { reps = pain.holdsLoad ? (pain.capped(value, plan: current.dose.reps) ?? value) : value }
        if let value = target?.weightKg { weightKg = value }
        if let value = target?.seconds { seconds = pain.holdsLoad ? (pain.capped(value, plan: current.dose.seconds) ?? value) : value }
        // The weight the athlete picked after "Too heavy" (`LiftQuestion`): the last word, and only ever lighter than the target.
        let own = lastSession == nil ? nil : LiftQuestionStore.ownWeight(slug)
        let usesOwn = own.map { $0 < weightKg } ?? false
        if usesOwn, let own { weightKg = own }
        let step = lastWeight.flatMap { last in weightKg > last + 0.01 ? unit.format(kg: weightKg - last) : nil }
        reason = LiveWords.reason(.init(note: target?.note, pain: pain, lastWeight: lastWeight.map { unit.format(kg: $0) }, step: step,
                                        lastTime: previous.flatMap { Self.setText($0, unit: unit, weight: lastWeight) }),
                                  unrated: lastSession != nil && lastSession?.sessionRPE == nil && isStartingLevel)
        // What pain asks for stays the reason that is said.
        if usesOwn, !pain.open, pain.easing == nil, !pain.earnedBefore { reason = AppLanguage.t("The weight you picked. Change it any time.") }
        // Days 1 to 3 after pain the field stays empty: a filled one reads like a recommendation.
        if pain.stage == .light, !pain.open { weightKg = 0 }

        if entry.logged > 0, let mine = session?.sets.filter({ $0.itemSlug == slug }).max(by: { $0.setIndex < $1.setIndex }) {
            if let value = mine.reps { reps = value }
            if let value = mine.weightKg { weightKg = value }
            if let value = mine.distanceM { distanceM = value }
            if let value = mine.contacts { contacts = value }
            // A timed set keeps its target: an early stop shouldn't become the next one.
        }
        // A lift with real load and no weight in the field: the steppers open by themselves, so the first set isn't saved
        // without one.
        editingDose = showsWeightRow(current) && weightKg < 0.1 && entry.logged == 0 && restRemaining == 0
    }

    /// What `ProgressionEngine` makes of the last workouts with this exercise; also settles `mayStepUp` and the pain's
    /// "earned before".
    private func progression(_ current: GeneratedPlannedItem, earlier: [SetLog]) -> ProgressionTarget? {
        let age = PlanGenerator.ageInYears(birthDate: athlete.birthDate, now: .now)
        let calendar = Calendar.current
        func isDeload(_ date: Date) -> Bool {
            guard let sport = athlete.activeSport else { return false }
            let weekStart = calendar.dateInterval(of: .weekOfYear, for: date)?.start ?? date
            let phase = PhaseCalculator.phase(today: date, seasonStart: sport.seasonStart, seasonEnd: sport.seasonEnd)
            return Deload.isDeloadWeek(weekStart: weekStart, anchor: athlete.createdAt, phase: phase)
        }
        let deload = isDeload(.now)
        // Watch-measured sleep: a short run of nights holds the weight (Part 2, A27).
        let sleep = MeasuredSleepStore.recent()
        let shortSleep = ProgressionEngine.shortSleep(lastNight: sleep?.lastNight, average: sleep?.average)
        let reduced = planned?.decision?.intent == .reduced
        // What progression reads: the last two normal sessions. A deload week's lighter sets are never the base for the
        // next deload (0.9 × 0.9) or for the week after.
        let history = Self.progressionHistory(earlier, learning: isStartingLevel, isDeload: isDeload)
        let read = ProgressionReference.from(history)
        var comeback = planned?.decision?.intent == .returning
        var firstAfterDeload = false
        let since = read.map { $0.since(pain: pain.lastPainDay) }
        if let (reference, beforePain) = since {
            pain.earnedBefore = beforePain
            firstAfterDeload = reference.firstAfterDeload && !deload
            comeback = comeback || reference.isAfterBreak(strengthDays: TodayEngine.strengthDays(athlete.sessions, catalogue: catalogue), today: .now)
        }
        // One rule for every step up inside the workout, whatever the exercise: buttons and voice ask it alike. A day the
        // check-in or illness made easier counts through the decision's intent, a tournament close by through the taper.
        mayStepUp = WeightHelp.stepAllowed(dose: Dose(kind: "reps", sets: 2, reps: 8), weightKg: max(weightKg, unit.stepKg), stepKg: unit.stepKg,
                                           deload: deload, shortSleep: shortSleep, firstAfterDeload: firstAfterDeload, reduced: reduced,
                                           comeback: comeback, pain: pain)
        guard let (reference, _) = since else { return nil }
        return ProgressionEngine.next(last: reference.last, dose: current.dose, sessionRPE: reference.lastRPE,
                                      isYouth: age < 18, stepKg: unit.stepKg, deload: deload,
                                      previous: reference.previous, previousRPE: reference.previousRPE,
                                      painInArea: pain.open, shortSleep: shortSleep,
                                      maintain: planned?.decision?.intent == .maintain,
                                      learning: isStartingLevel,
                                      firstAfterDeload: firstAfterDeload, reduced: reduced, comeback: comeback, pain: pain)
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

    /// "60 kg × 8", "8 reps", "30 seconds", "20 m": one saved set.
    static func setText(_ set: SetLog, unit: WeightUnit, weight: Double? = nil) -> String? {
        if let reps = set.reps {
            if let kg = set.weightKg ?? weight, kg > 0 { return "\(unit.format(kg: kg)) × \(reps)" }
            return LiveSet.values(kind: "reps", reps: reps, weight: nil, seconds: 0, distance: "", contacts: 0, perSide: false)
        }
        if let seconds = set.seconds {
            return LiveSet.values(kind: "time", reps: 0, weight: nil, seconds: seconds, distance: "", contacts: 0, perSide: false)
        }
        if let metres = set.distanceM { return Measure.distance(m: metres) }
        if let contacts = set.contacts {
            return LiveSet.values(kind: "contacts", reps: 0, weight: nil, seconds: 0, distance: "", contacts: contacts, perSide: false)
        }
        return nil
    }

    // MARK: - Saving a set

    private func logSet(_ entry: LiveQueue.Entry, heldSeconds: Int? = nil) {
        guard let session else { return }
        let current = entry.item
        let doseKind = current.dose.kind
        let loaded = doseKind == "reps" && showsWeightRow(current)
        let withWeight = loaded && weightKg > 0
        let isBest = withWeight && beatsEarlier(current.itemSlug)
        bestNote = isBest ? tr("New best: \(unit.format(kg: weightKg))") : nil
        let saved = try? SessionLogger(modelContext: modelContext).logSet(
            session: session, itemSlug: current.itemSlug, setIndex: entry.logged,
            reps: doseKind == "reps" ? reps : nil,
            weightKg: withWeight ? weightKg : nil,
            seconds: doseKind == "time" ? (heldSeconds ?? seconds) : nil,
            distanceM: doseKind == "distance" ? distanceM : nil,
            contacts: doseKind == "contacts" ? contacts : nil
        )
        // Nothing is ticked that wasn't saved.
        guard let saved else { show(tr("That didn't save. Tap Done again.")); return }
        if isBest { bestCount += 1 }
        queue.log(entry.id)
        loggedCount += 1
        lastLoggedID = entry.id
        editingDose = false
        weightReply = nil
        unweighed = loaded && !withWeight ? saved : nil
        Hints.done(doseKind == "time" ? .firstHold : .firstReps)
        offer(.set(entry: entry.id, set: saved, wasBest: isBest))
        // All sets done: the next open exercise is there already, the rest runs on the way.
        if queue.entry(entry.id)?.setsDone == true, let next = queue.next(after: entry.id) { move(to: next.id) }
        startRest(current.restSec)
        // The next exercise's empty weight waits until the rest is over (`restIsOver`).
        if restRemaining > 0 { editingDose = false }
    }

    /// Heavier than in every earlier workout. Not in the first two workouts with an exercise (everything is a best there),
    /// never on an area easing back in.
    private func beatsEarlier(_ slug: String) -> Bool {
        guard !TodayEngine.painProgression(currentItem).holdsLoad else { return false }
        let descriptor = FetchDescriptor<SetLog>(predicate: #Predicate { $0.itemSlug == slug })
        let earlier = ((try? modelContext.fetch(descriptor)) ?? []).filter { $0.session?.id != session?.id }
        guard Set(earlier.compactMap { $0.session?.id }).count >= 2, let heaviest = earlier.compactMap(\.weightKg).max() else { return false }
        let today = (session?.sets ?? []).filter { $0.itemSlug == slug }.compactMap(\.weightKg).max() ?? 0
        return weightKg > max(heaviest, today) + 0.01
    }

    // MARK: - Rest

    private func startRest(_ duration: Int) {
        restTask?.cancel()
        // The button changes its meaning under the finger: a double tap saves nothing.
        guardAction(dimmed: false)
        // No rest to take (intervals) or nothing left to do.
        guard duration > 0, !allDone else {
            restRemaining = 0
            restEndsAt = nil
            updateActivity()
            return
        }
        restTotal = duration
        restRemaining = duration
        restEndsAt = Date.now.addingTimeInterval(Double(duration))
        showsFirstRest = Hints.mayShow(.firstRest, regular: help.trainsRegularly)
        updateActivity()
        restTask = Task {
            for _ in 0..<7200 {
                try? await Task.sleep(for: .milliseconds(500))
                if Task.isCancelled { return }
                // From the end time: right again the moment the phone is unlocked.
                let left = max(0, Int(ceil((restEndsAt ?? .now).timeIntervalSinceNow)))
                // The guard first: the button turns into Done in the same place (B078).
                if left == 0 { guardAction(dimmed: true) }
                restRemaining = left
                if left == 0 { break }
            }
            restEndsAt = nil
            restEndedCount += 1
            restIsOver()
        }
    }

    private func endRest() {
        restTask?.cancel()
        let wasResting = restRemaining > 0
        restRemaining = 0
        restEndsAt = nil
        RestAlarm.cancel()
        if wasResting { guardAction(dimmed: false); restIsOver() } else { updateActivity() }
    }

    private func restIsOver() {
        if showsFirstRest { Hints.done(.firstRest); showsFirstRest = false }
        if let entry, entry.logged == 0, showsWeightRow(entry.item), weightKg < 0.1 { editingDose = true }
        updateActivity()
    }

    // MARK: - Timed sets

    /// Three seconds to get into position, the clock, the other side: everything from the start time.
    private func startHold(_ entry: LiveQueue.Entry) {
        guard hold == nil, restRemaining == 0, !allDone else { return }
        guardAction(dimmed: false)
        editingDose = false
        run(HoldClock(startedAt: .now, seconds: seconds, perSide: entry.item.dose.perSide == true, ready: HoldClock.readySeconds))
    }

    private func skipReady() {
        guard let hold else { return }
        run(hold.skippingReady(at: .now))
    }

    private func run(_ clock: HoldClock) {
        hold = clock
        holdReading = clock.reading(at: .now)
        updateActivity()
        holdTask?.cancel()
        holdTask = Task {
            var phase = clock.reading(at: .now).phase
            for _ in 0..<36_000 {
                try? await Task.sleep(for: .milliseconds(250))
                if Task.isCancelled { return }
                guard let running = hold, running == clock else { return }
                let reading = running.reading(at: .now)
                // "Get ready" becomes "Done" in the same place.
                if phase == .getReady, reading.phase != .getReady { guardAction(dimmed: false) }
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

    /// The clock ran out, or Done: save what was held and move on as after any set. Nothing while getting ready.
    private func finishHold(at date: Date) {
        guard let clock = hold, let entry else { return }
        let held = clock.loggedSeconds(at: date)
        guard held > 0, date.timeIntervalSince(clock.workStartsAt) >= 1 else { return }
        cancelHold()
        logSet(entry, heldSeconds: held)
    }

    /// Stopped without saving (another exercise, pain, swap, delete).
    private func cancelHold() {
        holdTask?.cancel()
        holdTask = nil
        hold = nil
        holdReading = nil
    }

    // MARK: - Undo

    private func offer(_ step: Undo) {
        undo = step
        undoTask?.cancel()
        undoTask = Task {
            // VoiceOver users need longer to reach Undo: it stays until the next set.
            if Motion.voiceOver { return }
            try? await Task.sleep(for: .seconds(6))
            if Task.isCancelled { return }
            undo = nil
        }
    }

    private func clearUndo() {
        undoTask?.cancel()
        undo = nil
    }

    private func undoLast() {
        guard let step = undo else { return }
        clearUndo()
        switch step {
        case .skip(let before), .later(let before, _), .shorter(let before):
            if case .shorter = step { nextUpClosed = false }
            queue = before
            if let id = before.currentID { move(to: id) }
            recheck()
        case .set(let id, let set, let wasBest):
            guard let session else { return }
            let values = (reps: set.reps, weightKg: set.weightKg, distanceM: set.distanceM, contacts: set.contacts)
            if unweighed?.id == set.id { unweighed = nil }
            try? SessionLogger(modelContext: modelContext).removeSet(set, from: session)
            queue.unlog(id)
            lastLoggedID = nil
            if wasBest { bestCount = max(0, bestCount - 1) }
            bestNote = nil
            // Pain told since: the set is taken back, but the exercise stays left out (S9).
            if staysOut(id) { return }
            move(to: id)
            // The values the set was saved with, ready to save again. A timed set keeps its target time.
            if let value = values.reps { reps = value }
            if let value = values.weightKg { weightKg = value }
            if let value = values.distanceM { distanceM = value }
            if let value = values.contacts { contacts = value }
            editingDose = false
            updateActivity()
        }
    }

    // MARK: - Voice

    /// What the athlete said, done: the next set lighter or heavier, more sets, skip, log the set. Pain always stops the
    /// exercise first.
    private func applyVoice(_ command: WorkoutVoiceCommand) {
        guard isTraining, let entry, safety?.isBlocked != true else { return }
        switch command {
        case .pain(let area):
            // The head and the chest have their own page, the same as tapped.
            switch area {
            case .head: overThePage { openPain(.head) }
            case .chest: overThePage { openPain(.chest) }
            default: overThePage { painHeard = area }
            }
            show(command.heard)
        case .shortOnTime(let minutes):
            // Never over a question about pain or a value that is being typed.
            guard !showingShort, picker == nil, painHeard == nil, confirm == nil, typing == nil else { return }
            readTimeChoices()
            guard !timeChoices.isEmpty else {
                show(tr("What's left takes about \(max(1, (queue.secondsLeft(timePlan, loaded: isLoaded) + 59) / 60)) min."))
                return
            }
            // Twelve minutes said: the version for ten. Less than the least there is, or none said: the athlete picks.
            saidMinutes = minutes.flatMap { said in timeChoices.last { $0 <= said } }
            overThePage { showingShort = true }
        case .skip:
            skipCurrent()
        case .logSet:
            guard restRemaining == 0, !allDone, confirm == nil, typing == nil else { return }
            if hold != nil { finishHold(at: .now) } else if LiveSet.isTimed(kind: entry.item.dose.kind) { startHold(entry) } else { doneTapped(entry) }
        case .lighter, .heavier, .moreSets:
            // Said in the rest after an exercise's last set: it is about that exercise, not the next one (B079).
            if restRemaining > 0, let last = lastLoggedID, last != entry.id, let done = queue.entry(last) {
                guard case .moreSets(let n) = command else {
                    show(tr("\(name(done.item.itemSlug)) is done. The next exercise stays as planned."))
                    return
                }
                let left = restRemaining
                queue.addSets(last, n)
                if staysOut(last) { return }
                move(to: last)
                startRest(left)
                show(command.heard)
            } else {
                adjust(command, entry)
            }
        }
    }

    private func adjust(_ command: WorkoutVoiceCommand, _ entry: LiveQueue.Entry) {
        if case .moreSets(let n) = command {
            queue.addSets(entry.id, n)
            if staysOut(entry.id) { return }
            updateActivity()
            show(command.heard)
            return
        }
        guard hold == nil else { return }
        let up = command == .heavier
        // A step up goes through the same rule as everywhere: never after pain, on short sleep, an easier day…
        if up {
            guard mayStepUp, stepsTaken[entry.id, default: 0] < WeightHelp.stepsPerWorkout(startingLevel: isStartingLevel) else {
                show(tr("Stay with this one today."))
                return
            }
            stepsTaken[entry.id, default: 0] += 1
        }
        switch entry.item.dose.kind {
        case "reps" where weightKg > 0: weightKg = max(0, weightKg + (up ? 1 : -2) * unit.stepKg)
        case "reps": reps = max(1, reps + (up ? 2 : -2))
        case "time": seconds = max(5, seconds + (up ? 10 : -10))
        case "distance": distanceM = max(5, distanceM + (up ? 5 : -5))
        default: contacts = max(1, contacts + (up ? 1 : -2))
        }
        updateActivity()
        show(tr("Next: \(valuesText(entry.item))"))
    }

    private func stopListening() {
        #if os(iOS) && !APP_EXTENSION
        if voice.isListening { voice.stop() }
        #endif
    }

    /// Shown for a moment under the bar. Already in the athlete's language.
    private func show(_ text: String) {
        note = AppLanguage.t(text)
        noteCount += 1
        let shown = noteCount
        Task {
            try? await Task.sleep(for: .seconds(Motion.voiceOver ? 8 : 4))
            if noteCount == shown { note = nil }
        }
    }

    /// After a sheet or a dialog has gone: two at once don't show.
    private func soon(_ action: @escaping @MainActor () -> Void) {
        Task {
            try? await Task.sleep(for: .milliseconds(450))
            action()
        }
    }

    // MARK: - Leaving and the end

    private func leaveTapped() {
        // Held before anything was done: there is nothing to ask.
        if safety?.isBlocked == true, queue.totalLogged == 0 {
            if session == nil { dismiss() } else { discard() }
        } else {
            readTimeChoices()
            showingLeave = true
        }
    }

    private func stopClocks() {
        cancelHold()
        endRest()
        clearUndo()
        stopListening()
    }

    /// To the effort question. A running clock counts so far; the rest clock and the voice end here (B081). Without a set
    /// there is nothing to save (B083).
    private func finishWorkout() {
        if hold != nil { finishHold(at: .now) }
        stopClocks()
        guard queue.totalLogged > 0 else { timeChoices = []; showingLeave = true; return }
        // From this workout's start, so that its own answer already counts.
        EffortProvenance.markOpenQuestion(session?.startedAt ?? startedAt)
        // The workout is over here, whatever happens to the question: the phone may go into the bag now.
        finishedAt = .now
        saveOpenWorkout()
        endActivity()
        setIdleTimerDisabled(false)
        stage = .effort
    }

    /// A mistaken Finish: the workout goes on as it was.
    private func backToTraining() {
        finishedAt = nil
        stage = .training
        saveOpenWorkout()
        setIdleTimerDisabled(safety?.isBlocked != true)
        updateActivity()
        checkAgain()
    }

    private func readHeart() async {
        guard let session, heartRate == nil else { return }
        heartRate = await HealthKitManager.shared.heartRate(from: session.startedAt, to: finishedAt ?? .now)
        // A watch saw the effort: a line beside the question, how it felt decides.
        guard let heartRate else { return }
        effortHint = WearableLoad.effort(averageHeartRate: Double(heartRate.average), minutes: activeMinutes,
                                         age: PlanGenerator.ageInYears(birthDate: athlete.birthDate, now: .now))
    }

    private func save(rating: Int?) {
        guard session != nil else { dismiss(); return }
        let minutes = max(1, activeMinutes)
        finishSession(rating: rating)
        stage = .result(result(minutes: minutes))
    }

    /// The session is over and saved; Health and the backup follow on their own.
    private func finishSession(rating: Int?) {
        endActivity()
        setIdleTimerDisabled(false)
        guard let session else { return }
        try? SessionLogger(modelContext: modelContext).finishSession(session, sessionRPE: rating, awaySeconds: awaySeconds, now: finishedAt ?? .now)
        OpenWorkoutStore.clear()
        // Home says what it means for the legs ("ready again Sunday").
        TwinPulse.afterWorkout(athlete, session: session, catalogue: catalogue)
        // The reps it asked for: only so that reps missing twice in a row can be asked about (`LiftQuestion`).
        LiftQuestionStore.finished(session: session.clientId, items: queue.items, decision: planned?.decision, loggedSlugs: Set(session.sets.map(\.itemSlug)))
        NotificationCenter.default.post(name: WeeklyPlan.inputsChanged, object: nil)
        let sessionRef = session
        let sportSlug = athlete.activeSport?.sportSlug
        Task {
            // One Apple Health workout per session, never a duplicate: saveWorkout returns the existing id if one is stored.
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
    }

    /// Minutes, what was trained, weights, what comes next: only what is true, no points.
    private func result(minutes: Int) -> LiveResult {
        let sets = (session?.sets ?? []).sorted { $0.setIndex < $1.setIndex }
        let done = queue.exercisesDone
        let title = LiveEnd.title(finishedBefore: help.known ? help.finishedWorkouts : 1, everythingDone: queue.allClosed, pain: hadPain)
        var result = LiveResult(title: title, minutes: minutes, exercises: done.warmUpOnly ? queue.entries.filter { $0.logged > 0 }.count : done.done)

        var credits: [MuscleGroup: Double] = [:]
        var lit: [String: Double] = [:]
        for set in sets {
            guard let muscles = catalogue.item(set.itemSlug)?.muscles else { continue }
            for (group, credit) in MuscleTraining.groupCredits(muscles) { credits[group, default: 0] += credit }
            for (muscle, credit) in MuscleTraining.drawableCredits(muscles) { lit[muscle, default: 0] += credit }
        }
        let most = lit.values.max() ?? 0
        if most > 0 { result.muscles = lit.mapValues { $0 / most } }
        let groups = credits.sorted { $0.value != $1.value ? $0.value > $1.value : $0.key.rawValue < $1.key.rawValue }.prefix(3)
        if !groups.isEmpty { result.parts = groups.map { AppLanguage.t($0.key.name) }.joined(separator: ", ") }

        var seen = Set<String>()
        for entry in queue.entries where entry.logged > 0 && seen.insert(entry.item.itemSlug).inserted {
            let slug = entry.item.itemSlug
            let mine = sets.filter { $0.itemSlug == slug }
            result.all.append(LiveResult.Exercise(id: entry.id, name: name(slug), sets: mine.compactMap { Self.setText($0, unit: unit) }))
            if result.lifts.count < 3, let line = liftLine(entry.item, mine) { result.lifts.append(.init(name: name(slug), line: line)) }
        }
        result.lines = resultLines()
        if !hadPain, TodaysPain.areas().isEmpty {
            if help.known, help.finishedWorkouts == 0, Struggles.selected.isEmpty {
                result.question = .goals
            } else if let question = LiveSupport.experienceQuestion(athlete, catalogue: catalogue) {
                result.question = .experience(question, workouts: TodayEngine.strengthDays(athlete.sessions, catalogue: catalogue).count)
            }
        }
        return result
    }

    /// A weight for the first time or more than last time; who trains regularly sees every main lift against the last time.
    private func liftLine(_ item: GeneratedPlannedItem, _ mine: [SetLog]) -> String? {
        func best(_ sets: [SetLog]) -> SetLog? {
            sets.filter { ($0.weightKg ?? 0) > 0 }.max { ($0.weightKg ?? 0, $0.reps ?? 0) < ($1.weightKg ?? 0, $1.reps ?? 0) }
        }
        guard let today = best(mine), let kg = today.weightKg else { return nil }
        let before = athlete.sessions
            .filter { $0.id != session?.id && $0.sets.contains { $0.itemSlug == item.itemSlug && ($0.weightKg ?? 0) > 0 } }
            .max { $0.startedAt < $1.startedAt }
            .flatMap { best($0.sets.filter { $0.itemSlug == item.itemSlug }) }
        if help.trainsRegularly, LiveSupport.isMainLift(item), let before, let now = Self.setText(today, unit: unit), let then = Self.setText(before, unit: unit) {
            return tr("\(now), last time \(then)")
        }
        return LiveEnd.change(weight: unit.format(kg: kg), before: before?.weightKg.map { unit.format(kg: $0) }, wentUp: kg > (before?.weightKg ?? 0) + 0.01)
    }

    private func resultLines() -> [String] {
        let hurting = PainArea.allCases.filter { TodaysPain.areas().contains($0) }
        if !hurting.isEmpty {
            // Pain first, and then no praise, no legs line and no next date: the plan is being built again.
            return [tr("\(hurting.map { AppLanguage.t($0.title) }.joined(separator: ", ")): stays out until you say it's gone.")]
        }
        let easingDays: Int = PainReturn.days
        var lines = PainFollowUp.returning().sorted { $0.key.rawValue < $1.key.rawValue }.map { area, day in
            tr("\(AppLanguage.t(area.title)): day \(day) of \(easingDays). No more weight on it yet.")
        }
        if let legs = TwinPulse.shared.current(for: [.workout])?.text { lines.append(AppLanguage.t(legs)) }
        let strength = TodayEngine.strengthDays(athlete.sessions, catalogue: catalogue)
        if (1...2).contains(strength.count), let session, strength.contains(session.startedAt) {
            lines.append(tr("Sore muscles tomorrow or the day after are normal. Sharp pain isn't. Then tap Something hurts."))
        }
        if let next = LiveSupport.nextWorkout() { lines.append(next) }
        return lines
    }

    /// Never restored from the backup later (it may have gone up already), and its push-ups leave the counter.
    private func removeSession() {
        endActivity()
        guard let session else { return }
        CloudSync.discard(sessionClientId: session.clientId)
        OpenWorkoutStore.clear()
        for set in session.sets { PushUpStore.removeWorkoutSet(id: set.clientId) }
        unweighed = nil
        self.session = nil
        modelContext.delete(session)
        try? modelContext.save()
    }

    private func discard() {
        stopClocks()
        removeSession()
        dismiss()
    }

    // MARK: - Time, Lock Screen, saving the open workout

    /// Minutes on the workout so far, without the time the app was closed and long breaks.
    private var activeMinutes: Int {
        let end = finishedAt ?? .now
        return Int(OpenWorkout.activeSeconds(start: session?.startedAt ?? startedAt, now: end, away: LiveSupport.away(session, closed: awaySeconds, now: end)) / 60)
    }

    private func elapsedText(_ now: Date) -> String {
        LiveSet.clock(Int(OpenWorkout.activeSeconds(start: startedAt, now: now, away: LiveSupport.away(session, closed: awaySeconds, now: now))))
    }

    /// Keeps what's left of the workout, in case the app is closed (`OpenWorkout`).
    private func saveOpenWorkout() {
        guard isTraining, let session, session.endedAt == nil else { return }
        OpenWorkoutStore.save(OpenWorkout(sessionID: session.clientId, title: planned?.title ?? "", items: queue.items, skipped: queue.skippedPositions,
                                          decision: planned?.decision, lastActive: .now, awaySeconds: awaySeconds, finishedAt: finishedAt))
    }

    /// "Set 3 of 4 · 8 reps · 60 kg": the next set for the Lock Screen and the rest alarm. Never a word about the body.
    private var setLine: String? {
        guard let entry, !entry.isClosed else { return nil }
        return tr("Set \(min(entry.logged + 1, entry.sets)) of \(entry.sets) · \(valuesText(entry.item))")
    }

    /// Keeps the Lock Screen and the Dynamic Island in step: the rest and the set after it go over together (F282, B086).
    private func updateActivity() {
        #if os(iOS) && !APP_EXTENSION
        guard isTraining, let entry, safety?.isBlocked != true else { return }
        let next = setLine ?? tr("Every set done.")
        let state = WorkoutActivityAttributes.ContentState(
            exercise: name(entry.item.itemSlug),
            detail: restRemaining > 0 ? tr("Rest") : next,
            restEndsAt: restRemaining > 0 ? (restEndsAt ?? Date.now.addingTimeInterval(Double(restRemaining))) : nil,
            setsDone: queue.totalLogged, setsTotal: queue.totalSets, next: restRemaining > 0 ? next : nil
        )
        WorkoutActivity.show(title: AppLanguage.t(planned?.title ?? "Workout"), state: state)
        #endif
    }

    private func endActivity() {
        #if os(iOS) && !APP_EXTENSION
        WorkoutActivity.end()
        #endif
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
                    ScreenTitle(swapOptions == nil ? "Add an exercise" : "Swap for something else", subtitle: swapOptions == nil ? nil : "These train the same.")
                        .padding(.bottom, Space.s)
                    if let swapOptions, swapOptions.isEmpty {
                        Text("Nothing else fits today. You can skip this exercise instead.")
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
            .alert(AppLanguage.t("Not today"), isPresented: Binding(get: { refused != nil }, set: { if !$0 { refused = nil } })) {
                Button("OK", role: .cancel) { refused = nil }
            } message: {
                Text(refused ?? "")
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
        content.title = AppLanguage.t(title)
        content.body = AppLanguage.t(body)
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

/// "How to do it" (F100): the picture, at most four steps, one thing to watch out for; everything else behind "More tips".
struct HowToSheet: View {
    let item: CatalogueItem?
    /// In a workout: the rest between sets and why the exercise is in it.
    var planned: GeneratedPlannedItem? = nil
    let onClose: () -> Void
    @State private var showsAll = false

    var body: some View {
        VStack(spacing: 0) {
            SheetTopBar(onLeading: onClose)
            ScrollView {
                VStack(alignment: .leading, spacing: Space.xl) {
                    ScreenTitle(item?.name ?? "How to do it")
                    if let item { page(item) }
                }
                .pageMargins()
                .padding(.top, Layout.titleTop)
                .padding(.bottom, Space.xxl)
            }
            .scrollIndicators(.hidden)
        }
        .background(AppTheme.background.ignoresSafeArea())
    }

    @ViewBuilder
    private func page(_ item: CatalogueItem) -> some View {
        let all = item.setup + item.execution
        let short = ExerciseSteps.steps(item.slug) ?? ExerciseSteps.visible(all, perSide: item.defaultDose.perSide == true)
        if let pattern = item.posePattern {
            RigPoseView(pattern: pattern, muscles: item.muscles, detailed: true)
                .frame(maxWidth: .infinity)
                .frame(height: 220)
        }
        VStack(alignment: .leading, spacing: Space.xs) {
            ExerciseStepList(steps: showsAll ? all : short)
            if !all.isEmpty, all != short {
                QuietLink(showsAll ? "Show less" : "Show all") { showsAll.toggle() }
            }
        }
        if let mistake = item.mistakes.first {
            VStack(alignment: .leading, spacing: Space.s) {
                SectionHeader("Watch out")
                sentence(mistake)
            }
        }
        HowRow(title: "More tips") { more(item) }
    }

    private func more(_ item: CatalogueItem) -> some View {
        VStack(alignment: .leading, spacing: Space.l) {
            if let quality = item.primaryQuality { sentence(tr("Good for: \(AppLanguage.t(quality.name))")) }
            if !item.cues.isEmpty { list("Look for", item.cues, icon: "checkmark") }
            if item.mistakes.count > 1 { list("Avoid", Array(item.mistakes.dropFirst()), icon: "xmark") }
            if let planned {
                if !planned.rationale.isEmpty { sentence(AppLanguage.t(planned.rationale)) }
                if planned.restSec > 0 { sentence(DoseFormatter.rest(planned.restSec)) }
            }
            if let easier = item.regressions.first { sentence(tr("Easier: \(displayName(forSlug: easier))")) }
            if let harder = item.progressions.first { sentence(tr("Harder: \(displayName(forSlug: harder))")) }
            if !item.muscles.isEmpty {
                VStack(alignment: .leading, spacing: Space.s) {
                    SectionHeader("Muscles worked")
                    HStack(spacing: Space.s) {
                        MuscleMapView(side: .front, weights: item.muscles).frame(height: 190)
                        MuscleMapView(side: .back, weights: item.muscles).frame(height: 190)
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityHidden(true)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func list(_ title: String, _ lines: [String], icon: String) -> some View {
        VStack(alignment: .leading, spacing: Space.s) {
            SectionHeader(title)
            ForEach(lines, id: \.self) { line in
                Label(line, systemImage: icon)
                    .font(.body)
                    .foregroundStyle(AppTheme.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func sentence(_ text: String) -> some View {
        Text(text)
            .font(.body)
            .foregroundStyle(AppTheme.ink)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}
