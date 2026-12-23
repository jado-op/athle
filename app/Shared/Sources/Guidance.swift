import SwiftData
import SwiftUI

// MARK: - Start a workout from anywhere

/// Who is training and how to sync — what a live session needs. Put in the
/// environment once by `MainTabView`, so any preview (a plan day, a skill
/// plan day, a single exercise, even inside a sheet) can show a working
/// "Start" button without threading the athlete through every view.
@MainActor
final class WorkoutContext {
    let athlete: Athlete
    let apiClient: APIClient

    init(athlete: Athlete, apiClient: APIClient) {
        self.athlete = athlete
        self.apiClient = apiClient
    }
}

private struct WorkoutContextKey: EnvironmentKey {
    static var defaultValue: WorkoutContext? { nil }
}

extension EnvironmentValues {
    var workoutContext: WorkoutContext? {
        get { self[WorkoutContextKey.self] }
        set { self[WorkoutContextKey.self] = newValue }
    }
}

extension GeneratedSession {
    /// A one-exercise session, so a single library item can be done right now.
    static func single(_ item: CatalogueItem) -> GeneratedSession {
        let dose = item.defaultDose
        let minutes = max(5, (dose.sets * (item.restSeconds + 45)) / 60)
        return GeneratedSession(
            date: .now, title: item.name, focusQualities: item.primaryQuality.map { [$0.id] } ?? [],
            estimatedMinutes: minutes,
            items: [GeneratedPlannedItem(
                itemSlug: item.slug, order: 0, dose: dose, restSec: item.restSeconds,
                rationale: "", quality: item.primaryQuality?.id ?? ""
            )]
        )
    }
}

/// The one button every workout preview ends with. It presents the live
/// session itself, so it works wherever it sits.
struct StartWorkoutButton: View {
    let title: String
    let session: GeneratedSession
    var prominent = true
    /// Asked before launching; return false to stop (e.g. a paywall shown).
    var shouldStart: (() -> Bool)?

    @Environment(\.workoutContext) private var context
    @State private var launch: LiveSessionLaunch?

    init(_ title: String = "Start workout", session: GeneratedSession, prominent: Bool = true, shouldStart: (() -> Bool)? = nil) {
        self.title = title
        self.session = session
        self.prominent = prominent
        self.shouldStart = shouldStart
    }

    private func start() {
        guard shouldStart?() ?? true else { return }
        launch = LiveSessionLaunch(planned: session)
    }

    var body: some View {
        if let context, !session.items.isEmpty {
            GatedStart(session: session, athlete: context.athlete) {
                if prominent {
                    Button(action: start) {
                        Label(title, systemImage: "play.fill")
                    }
                    .buttonStyle(.primary)
                } else {
                    Button(action: start) {
                        Label(title, systemImage: "play.fill")
                    }
                    .buttonStyle(.secondary)
                }
            }
            .fullScreenCover(item: $launch) { launch in
                GuardedLiveSession(athlete: context.athlete, apiClient: context.apiClient, planned: launch.planned, kind: launch.kind)
            }
        }
    }
}

// MARK: - First-run tour

/// How ATHLE works (owner, 2026-12-15: "ein Tutorial, wie man was nutzt und was was macht"): one page per place,
/// each saying what it is for and the few things to do there. Since #40 it never opens by itself: one-line hints at the
/// thing itself (`Hints`) took its place, and it stays in Me → Help.
struct AppTourView: View {
    let onFinish: () -> Void
    var finishTitle: String = "Let's go"
    @State private var page = 0

    struct Page {
        let icon: String
        let tone: AuraTone
        /// Where it lives ("Home", "Workout tab", "Top left").
        let place: String
        let title: String
        let body: String
        let steps: [String]
    }

    static let pages: [Page] = [
        Page(icon: "house.fill", tone: .training, place: AreaNames.home,
             title: "What to do today",
             body: "Home has one card with the one thing to do now, and why. Under it stand two buttons for real life, then your day and what comes next.",
             steps: ["Do what the card says", "Something hurts? One tap", "Change today: no time, sick, already trained"]),
        Page(icon: "checklist", tone: .body, place: AreaNames.home,
             title: "Check in, morning and evening",
             body: "In the morning ATHLE asks if anything is wrong, how you slept and how you feel. In the evening, how practice or the game went. Your answers move the plan. Nothing is guessed.",
             steps: ["Morning: a few quick questions", "After a few days, a usual morning is one tap", "Evening: how practice or the game was"]),
        Page(icon: "figure.strengthtraining.traditional", tone: .training, place: AreaNames.workout,
             title: "Your training and your week",
             body: "Workout holds today's workout and your week. Press Start: do the set, tap Done, rest. The next set comes up by itself. Every exercise can be swapped or skipped.",
             steps: ["Start today's workout", "Tap Done after every set. Undo is there for 6 seconds", "Can't train one day? Change your week"]),
        Page(icon: "figure.stand", tone: .mind, place: AreaNames.body,
             title: "How your body is doing",
             body: "Your sleep, your recovery, how much you've trained today and which muscles are tired. Everything is compared with your own normal. Only you can see it.",
             steps: ["Tap a reading to see more", "Tell ATHLE: \u{201C}game on Saturday\u{201D}, \u{201C}my knee hurts\u{201D}", "See what ATHLE knows about you"]),
        Page(icon: "book", tone: .game, place: AreaNames.campus,
             title: "Short lessons",
             body: "Two-minute lessons on training, sleep and recovery, your mind and your sport. The first one is picked for you.",
             steps: ["Read the lesson picked for you", "More lessons by topic below it", "Three new lessons a day are free"]),
        Page(icon: "person.crop.circle", tone: .calm, place: "Top left on every tab",
             title: "Goals, sport, settings",
             body: "The round button opens Me: your goals, sport, practice days, equipment, watch and account. Safety & help is there too. ATHLE never says what an injury is; it tells you to get it checked.",
             steps: ["Set your goals", "Fill in your emergency card", "See this again in Me, then Help"]),
    ]

    var body: some View {
        VStack(spacing: 0) {
            SheetTopBar(leading: .none, onLeading: {}) {
                Button("Skip") { onFinish() }
                    .buttonStyle(.quiet)
                    .opacity(page < Self.pages.count - 1 ? 1 : 0)
            }

            TabView(selection: $page) {
                ForEach(Array(Self.pages.enumerated()), id: \.offset) { index, page in
                    pageView(page).tag(index)
                }
            }
            #if os(iOS)
            .tabViewStyle(.page(indexDisplayMode: .never))
            #endif

            HStack(spacing: Space.xs) {
                ForEach(0..<Self.pages.count, id: \.self) { index in
                    Capsule()
                        .fill(index == page ? AppTheme.accent : AppTheme.hairline)
                        .frame(width: index == page ? 22 : 8, height: 8)
                }
            }
            .animation(.smooth, value: page)
            .padding(.top, Space.s)
            .padding(.bottom, Space.l)
            .accessibilityHidden(true)

            Button(page < Self.pages.count - 1 ? "Next" : finishTitle) {
                if page < Self.pages.count - 1 {
                    withAnimation(.smooth) { page += 1 }
                } else {
                    onFinish()
                }
            }
            .buttonStyle(.primary)
            .padding(.horizontal, Layout.page)
            .padding(.bottom, Layout.actionBottom)
        }
        .appScreen()
    }

    private func pageView(_ page: Page) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.xl) {
                // One coloured card per place — its tone says what it is about.
                AuraCard(page.tone, focus: UnitPoint(x: 0.8, y: 0.2), radius: 220) {
                    VStack(alignment: .leading, spacing: Space.s) {
                        HStack {
                            Text(page.place)
                                .font(.footnote.weight(.medium))
                                .foregroundStyle(AppTheme.secondaryText)
                            Spacer()
                            Image(systemName: page.icon)
                                .scaledFont(size: 30, weight: .light, relativeTo: .largeTitle)
                                .foregroundStyle(AppTheme.ink)
                                .accessibilityHidden(true)
                        }
                        Headline([.strong(page.title)], size: 32)
                        Text(page.body)
                            .font(.body)
                            .lineSpacing(3)
                            .foregroundStyle(AppTheme.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.top, Layout.titleTop)

                VStack(alignment: .leading, spacing: Space.s) {
                    ForEach(Array(page.steps.enumerated()), id: \.offset) { index, step in
                        HStack(spacing: Space.s) {
                            // A quiet numbered disc: charcoal stays for "Next".
                            Text("\(index + 1)")
                                .font(.subheadline.weight(.medium).monospacedDigit())
                                .foregroundStyle(AppTheme.ink)
                                .frame(width: 30, height: 30)
                                .background(AppTheme.glass, in: Circle())
                                .overlay { Circle().strokeBorder(AppTheme.glassEdge, lineWidth: 1) }
                                .accessibilityHidden(true)
                            Text(step)
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(AppTheme.ink)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                // The steps start where the card's text starts.
                .padding(.horizontal, Layout.card)
            }
            .padding(.horizontal, Layout.page)
            .padding(.bottom, Space.xl)
        }
        // Large text runs past the fold: the bar says there is more (BT10).
        .scrollIndicators(.visible)
    }
}

// MARK: - Contextual tips

/// A one-time hint at the top of a screen: what this screen is for and
/// where to tap. Dismissed for good with the ×; Me → Help brings all back.
struct TipCard: View {
    let id: String
    let icon: String
    let title: String
    let message: String

    @AppStorage private var dismissed: Bool

    init(id: String, icon: String, title: String, message: String) {
        self.id = id
        self.icon = icon
        self.title = title
        self.message = message
        _dismissed = AppStorage(wrappedValue: false, "tip.\(id)")
    }

    static let allIDs = ["plan", "improve", "muscles", "library", "live"]

    static func resetAll() {
        for id in allIDs { UserDefaults.standard.removeObject(forKey: "tip.\(id)") }
    }

    var body: some View {
        if !dismissed {
            HStack(alignment: .top, spacing: Space.s) {
                // V9: a thin glyph in a glass circle, no charcoal tile.
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .regular))
                    .foregroundStyle(AppTheme.secondaryText)
                    .frame(width: 34, height: 34)
                    .background(AppTheme.glass, in: Circle())
                    .overlay { Circle().strokeBorder(AppTheme.glassEdge, lineWidth: 1) }
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: Space.xxs) {
                    Text(title)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(AppTheme.ink)
                    Text(message)
                        .font(.footnote)
                        .foregroundStyle(AppTheme.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                Button {
                    withAnimation(.smooth) { dismissed = true }
                } label: {
                    // The app's small ✕: a glass circle in a 44 pt target.
                    Image(systemName: "xmark")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(AppTheme.secondaryText)
                        .frame(width: 30, height: 30)
                        .background(AppTheme.glass, in: Circle())
                        .overlay { Circle().strokeBorder(AppTheme.glassEdge, lineWidth: 1) }
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.pressable)
                .accessibilityLabel("Got it")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .cardStyle(padding: Layout.tile)
            .transition(.moving(.opacity.combined(with: .move(edge: .top))))
        }
    }
}

// MARK: - Help

/// Where an answer in Help leads.
enum HelpDoor {
    case tab(AppTab), me(String), hurts, tell
}

/// Me → Help (#40; F029, F242, F305, B015): short true answers, each with a button that goes there. What hurts comes first;
/// "Show me around", the old tour and the hints stand at the end.
struct HelpCenterView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.workoutContext) private var context
    @State private var showingTour = false
    @State private var showingPain = false
    @State private var showingTell = false
    @State private var hintsReset = false
    @State private var expanded: String?

    struct Answer {
        let q: String
        let a: String
        var button: String? = nil
        var door: HelpDoor? = nil
    }

    private let answers: [Answer] = [
        Answer(q: "Something hurts",
               a: "Stop. In a workout tap Something hurts?, anywhere else tap Something hurts. Tell an adult and get it checked.",
               button: "Something hurts", door: .hurts),
        Answer(q: "How do I start a workout?", a: "It's on Home and in Workout. Tap Start.", button: "Open Workout", door: .tab(.workout)),
        Answer(q: "What do I do in a workout?",
               a: "Do the set, then tap Done. Rest starts by itself. You can swap or skip any exercise."),
        Answer(q: "Why did my workout change?",
               a: "Your check-in, a game or a hard day changed it. The card says why, and See exercises has the whole answer."),
        Answer(q: "I can't train one day, or I have a game",
               a: "Today: tap Change today on Home. Another day: change your week in Workout.", button: "Open Workout", door: .tab(.workout)),
        Answer(q: "How do I log practice?",
               a: "Set your practice days once. After practice, say how it was with one tap, or write it to Tell ATHLE.",
               button: "Practice days", door: .me("schedule")),
        Answer(q: "How do I get better at one thing?", a: "Pick up to three goals. Your workouts lean that way.", button: "Goals", door: .me("struggles")),
        Answer(q: "How do I change my sport or equipment?", a: "Both are in Me. Your workouts change right away.",
               button: "Equipment", door: .me("equipment")),
        Answer(q: "What do the marks in the calendar mean?",
               a: "Full means done, a ring means still to come, a dash is a day off. Gold is a workout, violet practice, cyan stretching, green a game."),
        Answer(q: "What do the dots on the body mean?", a: "Bigger dots worked harder."),
        Answer(q: "Does it work without internet?", a: "Yes. Only backup, teams and new downloads need it."),
    ]

    /// Five rows, each opens the place it talks about.
    private let places: [(title: String, line: String, tab: AppTab)] = [
        (AreaNames.home, "What to do today", .today),
        (AreaNames.workout, "Your training and your week", .workout),
        (AreaNames.body, "How your body is doing", .academy),
        (AreaNames.campus, "Short lessons", .campus),
        ("Me", "Goals, sport, settings", .me),
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Layout.section) {
                    ScreenTitle("Help")
                    RowGroup {
                        ForEach(Array(answers.enumerated()), id: \.offset) { index, answer in
                            row(answer)
                            if index < answers.count - 1 { Rectangle().fill(AppTheme.hairline).frame(height: 1) }
                        }
                    }
                    VStack(alignment: .leading, spacing: Space.s) {
                        SectionHeader("Show me around")
                        RowGroup {
                            ForEach(Array(places.enumerated()), id: \.offset) { index, place in
                                PlainRow(title: place.title, value: place.line) { open(.tab(place.tab)) }
                                if index < places.count - 1 { Rectangle().fill(AppTheme.hairline).frame(height: 1) }
                            }
                        }
                    }
                    VStack(alignment: .leading, spacing: Space.s) {
                        SectionHeader("Words")
                        RowGroup {
                            ForEach(Array(HelpWords.all.enumerated()), id: \.offset) { index, word in
                                VStack(alignment: .leading, spacing: Space.xxs) {
                                    Text(word.word).font(.body.weight(.medium)).foregroundStyle(AppTheme.ink)
                                    Text(word.line).font(.subheadline).foregroundStyle(AppTheme.secondaryText)
                                }
                                .fixedSize(horizontal: false, vertical: true)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.vertical, Space.s)
                                .accessibilityElement(children: .combine)
                                if index < HelpWords.all.count - 1 { Rectangle().fill(AppTheme.hairline).frame(height: 1) }
                            }
                        }
                    }
                    VStack(spacing: Space.s) {
                        Button("Take the tour") { showingTour = true }.buttonStyle(.secondary)
                        // Says what it did only because it did it: the hints count from the next workout.
                        Button(hintsReset ? "Hints are back" : "Show hints again") {
                            Hints.reset()
                            TipCard.resetAll()
                            hintsReset = true
                        }
                        .buttonStyle(.secondary)
                        .disabled(hintsReset)
                    }
                }
                .padding(Layout.page)
            }
            .scrollIndicators(.hidden)
            .appScreen()
            .sheetBar(onClose: { dismiss() })
            .fullScreenCover(isPresented: $showingTour) {
                AppTourView { showingTour = false }
            }
            .painPage(isPresented: $showingPain)
            .sheet(isPresented: $showingTell) {
                if let context { TellView(athlete: context.athlete, onChanged: { PainIntake.changed() }) }
            }
        }
    }

    private func row(_ answer: Answer) -> some View {
        let isOpen = expanded == answer.q
        return VStack(alignment: .leading, spacing: Space.xs) {
            Button { withAnimation(Motion.reduced ? nil : .smooth) { expanded = isOpen ? nil : answer.q } } label: {
                HStack(spacing: Space.s) {
                    Text(answer.q)
                        .font(.body)
                        .foregroundStyle(AppTheme.ink)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: "chevron.down")
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(AppTheme.mutedText)
                        .rotationEffect(.degrees(isOpen ? 180 : 0))
                        .accessibilityHidden(true)
                }
                .frame(minHeight: 52)
                .contentShape(Rectangle())
            }
            .buttonStyle(.pressable)
            .accessibilityValue(AppLanguage.t(isOpen ? "Open" : "Closed"))
            if isOpen {
                Text(answer.a)
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                if let title = answer.button, let door = answer.door {
                    Button(title) { open(door) }.buttonStyle(.secondaryCompact)
                }
                Color.clear.frame(height: Space.xs)
            }
        }
    }

    private func open(_ door: HelpDoor) {
        switch door {
        case .hurts: showingPain = true
        case .tell: showingTell = true
        case .tab(let tab): leave { PushRoute.shared.tab = tab }
        case .me(let sheet): leave { PushRoute.shared.tab = .me; PushRoute.shared.meSheet = sheet }
        }
    }

    /// Help closes first, then the place opens: two sheets can't change at once.
    private func leave(_ then: @escaping @MainActor () -> Void) {
        dismiss()
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(600))
            then()
        }
    }
}

/// The few words athletes meet elsewhere too, each with one line, the same for every age (adaptation-final 2.6). The line
/// also stands on the word's own page.
enum HelpWords {
    static let all: [(word: String, line: String)] = [
        ("Set, rep", "A rep is doing it once. A set is all your reps, then you rest."),
        ("Main lift", "The big exercise that stays for four weeks."),
        ("Recovery", "How rested you are this morning, compared with your normal."),
        ("HRV", "How much the time between your heartbeats changes. Only compare it with yourself."),
        ("Resting heart rate", "How fast your heart beats when you rest."),
        ("Effort", "How hard it felt. 1 is very easy, 10 is all you had."),
        ("In season, off-season", "In season you play games, so workouts are short. Off-season you build."),
        ("Core", "Your belly, back and sides."),
    ]
}


// MARK: - Pro

/// Whether the athlete has Pro, wherever the code runs. StoreKit only
/// exists in the iOS app; the watch and widgets never gate anything.
@MainActor
enum ProAccess {
    static var isPro: Bool {
        #if os(iOS) && !APP_EXTENSION
        ProStore.shared.isPro
        #else
        true
        #endif
    }
}

extension View {
    /// The paywall, opened on the feature that was tapped — a no-op outside
    /// the iOS app.
    @ViewBuilder
    func proPaywall(isPresented: Binding<Bool>, athlete: Athlete?, feature: ProFeature) -> some View {
        #if os(iOS) && !APP_EXTENSION
        if let athlete {
            paywallSheet(isPresented: isPresented, athlete: athlete, highlight: feature)
        } else {
            self
        }
        #else
        self
        #endif
    }

    /// The paywall on whichever feature was tapped last (nil: closed).
    func proPaywall(item: Binding<ProFeature?>, athlete: Athlete?) -> some View {
        proPaywall(isPresented: Binding(get: { item.wrappedValue != nil }, set: { if !$0 { item.wrappedValue = nil } }),
                   athlete: athlete, feature: item.wrappedValue ?? .skillBlocks)
    }
}

extension ProFeature: Identifiable {
    public var id: String { rawValue }
}

/// Entering a Pro feature: one page for Pro, led by what was tapped (F264, K16). After buying it closes, one line says so
/// and what was tapped opens by itself (F265).
private struct ProFeatureDoor: ViewModifier {
    @Binding var isPresented: Bool
    let athlete: Athlete?
    let feature: ProFeature
    let onUnlocked: (() -> Void)?
    @State private var showsLine = false

    func body(content: Content) -> some View {
        #if os(iOS) && !APP_EXTENSION
        content
            .sheet(isPresented: $isPresented, onDismiss: closed) { ProPage(athlete: athlete, feature: feature) }
            .overlay(alignment: .bottom) {
                if showsLine { ProUnlockedLine().padding(.bottom, Space.xl) }
            }
        #else
        content
        #endif
    }

    /// The door opens only without Pro: Pro now means it was just bought (or a parent just said yes).
    @MainActor private func closed() {
        guard ProAccess.isPro else { return }
        ProApproval.isWaiting = false
        showsLine = true
        AccessibilityNotification.Announcement(tr("You're Pro. This is open now.")).post()
        Task {
            // Long enough to read the line before the page it announces covers it.
            try? await Task.sleep(for: .seconds(1.2))
            onUnlocked?()
            try? await Task.sleep(for: .seconds(3))
            showsLine = false
        }
    }
}

#if os(iOS) && !APP_EXTENSION
/// The Pro page for whoever is on this phone: a page that doesn't know its athlete still opens it.
private struct ProPage: View {
    let athlete: Athlete?
    let feature: ProFeature
    @Query private var athletes: [Athlete]

    var body: some View {
        if let athlete = athlete ?? athletes.first { PaywallView(athlete: athlete, highlight: feature) }
    }
}
#endif

/// "You're Pro. This is open now."
struct ProUnlockedLine: View {
    var body: some View {
        Text("You're Pro. This is open now.")
            .font(.subheadline.weight(.medium))
            .foregroundStyle(AppTheme.ink)
            .padding(.horizontal, Space.m)
            .frame(minHeight: 44)
            .background(AppTheme.background, in: Capsule())
            .overlay { Capsule().strokeBorder(AppTheme.hairline, lineWidth: 1) }
    }
}

/// A purchase that waited for a parent (Ask to Buy): the yes often comes while the app is closed, so the next time it is
/// open one line says that Pro is on (F265). On this phone only.
enum ProApproval {
    static let key = "ui.proWaitsForParent"

    static var isWaiting: Bool {
        get { UserDefaults.standard.bool(forKey: key) }
        set {
            if newValue { UserDefaults.standard.set(true, forKey: key) } else { UserDefaults.standard.removeObject(forKey: key) }
        }
    }
}

private struct ProApprovedLine: ViewModifier {
    @State private var shows = false

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .top) {
                if shows {
                    Button { shows = false } label: {
                        Text("Your parent said yes. You're Pro now.")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(AppTheme.ink)
                            .padding(.horizontal, Space.m)
                            .frame(minHeight: 44)
                            .background(AppTheme.background, in: Capsule())
                            .overlay { Capsule().strokeBorder(AppTheme.hairline, lineWidth: 1) }
                    }
                    .buttonStyle(.pressable)
                    .padding(.top, Space.xs)
                }
            }
            .onAppear { check() }
            .onChange(of: ProAccess.isPro) { check() }
    }

    @MainActor private func check() {
        guard ProAccess.isPro, ProApproval.isWaiting else { return }
        ProApproval.isWaiting = false
        shows = true
    }
}

extension View {
    /// The one Pro page, opened on the feature that was tapped. `onUnlocked` is the tapped action: it runs after buying.
    func proFeature(isPresented: Binding<Bool>, athlete: Athlete?, feature: ProFeature, onUnlocked: (() -> Void)? = nil) -> some View {
        modifier(ProFeatureDoor(isPresented: isPresented, athlete: athlete, feature: feature, onUnlocked: onUnlocked))
    }

    func proFeature(item: Binding<ProFeature?>, athlete: Athlete?) -> some View {
        proFeature(isPresented: Binding(get: { item.wrappedValue != nil }, set: { if !$0 { item.wrappedValue = nil } }),
                   athlete: athlete, feature: item.wrappedValue ?? .skillBlocks)
    }

    /// On the app's main page: says once that a parent's later yes turned Pro on.
    func proApprovedLine() -> some View { modifier(ProApprovedLine()) }
}

/// A calm card where a Pro feature would be: what it adds and one button.
/// Never a pop-up on its own.
struct ProLockCard: View {
    let feature: ProFeature
    let title: String
    let message: String

    @Environment(\.workoutContext) private var context
    @State private var showingPaywall = false
    @State private var unlockedHere = false

    /// Pro turned on: the card goes, and one line stands in its place where it was bought (F265).
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if !ProAccess.isPro { card } else if unlockedHere { ProUnlockedLine() }
        }
        .proPaywall(isPresented: $showingPaywall, athlete: context?.athlete, feature: feature)
        .onChange(of: showingPaywall) {
            if !showingPaywall, ProAccess.isPro { unlockedHere = true; ProApproval.isWaiting = false }
        }
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            HStack(spacing: Space.s) {
                Image(systemName: "lightbulb")
                    .font(.footnote)
                    .foregroundStyle(AppTheme.secondaryText)
                    .frame(width: 32, height: 32)
                    .background(AppTheme.glass, in: Circle())
                    .overlay { Circle().strokeBorder(AppTheme.glassEdge, lineWidth: 1) }
                    .accessibilityHidden(true)
                Text(title)
                    .scaledFont(size: 20, weight: .medium, relativeTo: .title3)
                    .foregroundStyle(AppTheme.ink)
                Spacer(minLength: 0)
            }
            Text(message)
                .font(.footnote)
                .foregroundStyle(AppTheme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
            Text("Available with ATHLE Pro.")
                .font(.footnote)
                .foregroundStyle(AppTheme.secondaryText)
            Button("Upgrade") { showingPaywall = true }
                .buttonStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }
}

// MARK: - Saved skill plans on Today

/// A saved skill plan's session for one day.
struct SkillPlanDay: Identifiable {
    let block: SkillBlock
    let skillName: String
    let session: GeneratedSession
    var id: String { block.id }
}

@MainActor
enum SavedSkillPlans {
    /// Every saved plan (for the active sport) that has drills on `date`,
    /// regenerated exactly as it was saved.
    static func days(on date: Date, athlete: Athlete, catalogue: Catalogue) -> [SkillPlanDay] {
        guard let sportSlug = athlete.activeSport?.sportSlug, let sport = allSportsBySlug[sportSlug] else { return [] }
        let calendar = Calendar.current
        return athlete.skillBlocks
            .filter { $0.sportSlug == sportSlug && calendar.startOfDay(for: $0.targetDate) >= calendar.startOfDay(for: date) }
            .compactMap { block in
                guard let skill = sport.skills.first(where: { $0.slug == block.skillSlug }) else { return nil }
                let generated = SkillMenuEngine.generate(SkillMenuInput(
                    sportSlug: sportSlug, skillSlug: skill.slug, skillName: skill.name,
                    qualityWeights: skill.qualityWeights, today: block.generatedAt, gameDate: block.targetDate,
                    birthDate: athlete.birthDate, trainsUnderCoach: athlete.trainsUnderCoach,
                    equipmentAvailable: Set(athlete.equipmentAvailable), catalogue: catalogue, seed: block.seed,
                    positionSlug: athlete.activeSport?.positionSlug, formatSlug: athlete.activeSport?.formatSlug
                ))
                guard let day = generated.days.first(where: { calendar.isDate($0.date, inSameDayAs: date) }), !day.items.isEmpty else { return nil }
                return SkillPlanDay(block: block, skillName: skill.name, session: day)
            }
    }
}
