import SwiftData
import SwiftUI

// UI tests must be independent of demo athletes left by earlier simulator launches.
private var onboardingTestStore: Bool {
    #if targetEnvironment(simulator)
    ProcessInfo.processInfo.arguments.contains("-onboardingTestStore")
    #else
    false
    #endif
}

@main
struct AthleApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    /// Light by default; dark only when the athlete turns it on (Me → Settings → Dark mode).
    @AppStorage(AppAppearance.storageKey) private var darkMode = false
    @AppStorage(AppLanguage.storageKey) private var languageChoice = ""
    private let container: ModelContainer

    init() {
        #if targetEnvironment(simulator)
        // The answers are kept outside the store too: without this a test starts with the pain and the practice days of the one before.
        if onboardingTestStore { LocalWipe.forTests() }
        #endif
        // Tell ATHLE's server words from the last download, so they work offline from the first tap.
        TellLexiconStore.shared.loadCached()
        do {
            container = try AthleteStore.makeContainer(inMemory: onboardingTestStore)
        } catch {
            // §14's local store is the device's only copy of everything not
            // yet synced — a container that fails to open is not a state the
            // app can silently paper over with an in-memory fallback.
            fatalError("Could not open the on-device store: \(error)")
        }
        PhoneWatchBridge.shared.activate()
        MetricsReporter.shared.start()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                // Links and QR codes (aos://…, api.lejacob.dev/fitness/…) open
                // the team or workout they point to — after setup, if
                // it isn't done yet. The lock-screen card's links
                // (athle://checkin, athle://workout) open that screen.
                .onOpenURL { url in
                    // Google Health sign-in redirect (com.googleusercontent.apps.…:/oauth2redirect) first.
                    if GoogleHealthSync.handlesRedirect(url) { return }
                    if !IntentRoute.open(url) { DeepLinkCenter.shared.open(url) }
                }
                .onContinueUserActivity(NSUserActivityTypeBrowsingWeb) { activity in
                    if let url = activity.webpageURL { DeepLinkCenter.shared.open(url) }
                }
                .tint(AppTheme.accent)
                // V9: the light mist, unless the athlete switched dark mode on.
                .preferredColorScheme(darkMode ? .dark : .light)
                .onChange(of: darkMode) { _, dark in AppAppearance.apply(dark: dark) }
                .onAppear { AppAppearance.apply(dark: darkMode) }
                // The system's standard text size and up (V3: calmer type; the
                // athlete's own larger sizes still work).
                .dynamicTypeSize(.large ... .accessibility3)
                // The athlete's language (Me → Settings → Language): dates and numbers follow it, and a change
                // redraws every screen at once (each Text looks its sentence up as it is built).
                .environment(\.locale, AppLanguage.locale)
                .id(languageChoice)
        }
        .modelContainer(container)
    }
}

/// §15: onboarding runs once per device. Whether it has already run is
/// decided by whether a local `Athlete` row exists yet, the same signal an
/// offline-first app with no separate "is onboarded" flag would use anywhere
/// else in the store. Once an athlete exists, whether they have a sport
/// picked decides onboarding vs. the real five-tab app.
@MainActor
struct RootView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @Query private var athletes: [Athlete]
    @State private var onboardingComplete = false
    /// Log out / delete account in progress: nothing signed-in stays on
    /// screen while its rows are removed.
    @State private var wiping = false
    /// A returning athlete's backup is coming back down after sign-in.
    @State private var restoring = false
    /// Set at a returning athlete's sign-in until the backup is on this phone, across launches.
    @AppStorage(AccountRestore.pendingKey) private var restorePending = false
    /// The setup's last page ("Your first workout") is still open: the sport is saved by then, so the sport alone can't say it.
    @AppStorage(SetupGate.openKey) private var setupOpen = ""

    private var apiClient: APIClient {
        APIClient(baseURL: AppConfig.backendBaseURL)
    }

    private var packDownloader: PackDownloader {
        PackDownloader(client: apiClient, packsDirectory: AppConfig.packsDirectory())
    }

    var body: some View {
        content
            .task {
                if !onboardingTestStore { DemoData.seedIfNeeded(context: modelContext) }
                SportAliasMigration.migrate(modelContext)
            }
            // Under 16 in the EU: is a parent's OK needed, and has it come?
            .task(id: athletes.first?.birthDate) {
                if let birthDate = athletes.first?.birthDate { ParentConsentRegion.refresh(birthDate: birthDate) }
            }
            .task(id: scenePhase) {
                if scenePhase == .active {
                    await ParentConsentCheck.checkIfDue(apiClient: apiClient)
                    await WinterIcon.apply()
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: LocalWipe.willWipe)) { _ in wiping = true }
            .onReceive(NotificationCenter.default.publisher(for: LocalWipe.didWipe)) { _ in
                onboardingComplete = false
                wiping = false
            }
    }

    @ViewBuilder
    private var content: some View {
        if wiping || LocalWipe.isWiping {
            ProgressView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .appScreen()
        } else if restoring {
            VStack(spacing: 16) {
                ProgressView()
                Text("Getting your account back…")
                    .font(.headline)
                    .foregroundStyle(AppTheme.ink)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .appScreen()
        } else if let athlete = athletes.first {
            if restorePending {
                RestoreAccountView(athlete: athlete, apiClient: apiClient)
            } else if SetupGate.shows(sports: athlete.sports.count, restorePending: restorePending, open: setupOpen, today: DayKey.of(.now)) {
                if LivingWeekFeature.isEnabled { LivingSetupView(athlete: athlete) } else { SetupFlowView(athlete: athlete) }
            } else {
                MainTabView(athlete: athlete, apiClient: apiClient)
            }
        } else if onboardingComplete {
            // @Query can lag a `save()` by a run-loop tick; a nil athlete
            // here is that transient race, not a real "needs onboarding"
            // state, so this falls back to a brief loading state rather than
            // flashing back to the age gate.
            ProgressView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .appScreen()
        } else {
            OnboardingView(apiClient: apiClient, packDownloader: packDownloader, onRestoring: { restoring = $0 }) {
                // The library's download can outlive the athlete (Back from the first setup page wipes the phone):
                // without a row this would leave the spinner above on screen for good.
                guard ((try? modelContext.fetchCount(FetchDescriptor<Athlete>())) ?? 0) > 0 else { return }
                onboardingComplete = true
            }
        }
    }
}
