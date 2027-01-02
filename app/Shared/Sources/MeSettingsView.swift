import SwiftData
import SwiftUI
#if os(iOS) && !APP_EXTENSION
import UIKit
import UserNotifications
#endif

/// Names for the areas the Me page points at. Foundation (`AreaNames`) owns them once it lands (hooks/me.md); until then one
/// place here, so the Twin-to-Body switch stays one line.
enum MeAreaWords {
    static var body: String { "Twin" }
}

/// Settings (F230): one page that holds everything rarely needed, every change saves at once.
/// Reminders · Units · Language · Detail · Look · Winter icon, then My data, Account, Coaches and About.
struct MeSettingsView: View {
    let athlete: Athlete
    let onPlanInputsChanged: () -> Void
    /// Closes Me and Settings after log out or delete (the wipe removes what Me draws).
    var onCloseAll: (() -> Void)? = nil
    /// Search lands on one row: it scrolls there (F230).
    var scrollTo: Row? = nil

    enum Row: String, Hashable { case reminders, units, language, detail, look, winter, backup, export, shared, campus, logOut, delete, coach, about }

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Session.startedAt, order: .reverse) private var sessions: [Session]
    @AppStorage(WeightUnit.storageKey) private var weightUnitRaw = WeightUnit.current.rawValue
    @AppStorage(AppAppearance.storageKey) private var darkMode = false
    @State private var winterIcon = false
    @State private var showLanguages = false
    @State private var sheet: SettingsSheet?
    @State private var showingDeleteConfirmation = false
    @State private var showingGuestDelete = false
    @State private var showingCampusReset = false
    @State private var campusResetDone = false
    @State private var showingLogOutConfirmation = false
    @State private var isDeleting = false
    @State private var isLoggingOut = false
    @State private var accountProblem: AccountProblem?
    @State private var notificationsAllowed: Bool?
    var consent = ParentConsentGate()

    enum SettingsSheet: String, Identifiable { case reminders, export, shared, coach, decisions; var id: String { rawValue } }

    /// Something went wrong logging out or deleting, said plainly with the one thing to do about it.
    enum AccountProblem: String, Identifiable {
        case notBackedUp, deleteFailed, notSignedIn
        var id: String { rawValue }
        var title: String {
            switch self {
            case .notBackedUp: "Not everything is backed up"
            case .deleteFailed: "Your account was NOT deleted"
            case .notSignedIn: "You're not signed in on this phone"
            }
        }
        func message(provider: MeLogic.Provider) -> String {
            switch self {
            case .notBackedUp: "We couldn't reach the server, so your latest workouts and progress are only on this phone. Connect to the internet and try again — or log out anyway and lose what isn't backed up."
            case .deleteFailed: "We couldn't reach the server, so nothing was deleted. Connect to the internet and try again."
            case .notSignedIn:
                provider == .google ? "Log out, sign in with Google again, then delete your account."
                                    : "Log out, sign in with Apple again, then delete your account."
            }
        }
    }

    private var apiClient: APIClient { APIClient(baseURL: AppConfig.backendBaseURL) }
    private var provider: MeLogic.Provider { MeLogic.provider(accountKey: athlete.appleUserId) }

    /// Workouts that only exist here: from Apple Health or told to ATHLE (B170). Log out removes them from this phone.
    private var localOnlyWorkouts: Int { sessions.filter { HealthWorkoutInbox.isImported($0) }.count }

    private var backup: MeLogic.Backup {
        MeLogic.backup(isGuest: athlete.isGuest,
                       unsyncedFinishedSessions: sessions.filter { $0.syncedAt == nil && $0.endedAt != nil && !HealthWorkoutInbox.isImported($0) }.count,
                       unsyncedCheckIns: athlete.checkIns.filter { $0.syncedAt == nil }.count)
    }

    private var backupValue: String {
        switch backup {
        case .onlyOnPhone: tr("Only on this phone")
        case .allSaved: tr("All saved")
        case .waiting(let n): tr("\(n) waiting to upload")
        }
    }

    /// B176: the iPhone's own language, read from the global domain, not the one the athlete picked in ATHLE.
    private var languageValue: String {
        if let chosen = AppLanguage.chosen { return AppLanguage.nativeName(chosen) }
        return iPhoneLanguageLabel(prefix: true)
    }

    private func iPhoneLanguageLabel(prefix: Bool) -> String {
        let global = UserDefaults.standard.persistentDomain(forName: UserDefaults.globalDomain)?["AppleLanguages"] as? [String]
        guard let code = MeLogic.iPhoneLanguageCode(globalLanguages: global) else { return tr("Like your iPhone") }
        let supported = Bundle.preferredLocalizations(from: AppLanguage.supported, forPreferences: [code]).first ?? code
        return tr("Like your iPhone · \(AppLanguage.nativeName(supported))")
    }

    var body: some View {
        VStack(spacing: 0) {
            SheetTopBar(leading: .close, title: "Settings", onLeading: { dismiss() })
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: Layout.section) {
                        general
                        myData
                        account
                        coaches
                        about
                    }
                    .padding(.horizontal, Layout.page)
                    .padding(.top, Layout.titleTop)
                    .padding(.bottom, Space.xl)
                    .containerRelativeFrame(.horizontal)
                }
                .scrollIndicators(.hidden)
                .onAppear {
                    guard let scrollTo else { return }
                    Task { @MainActor in withAnimation { proxy.scrollTo(scrollTo, anchor: .center) } }
                }
            }
        }
        .appScreen()
        .task { await refreshNotifications() }
        .confirmationDialog("Language", isPresented: $showLanguages, titleVisibility: .visible) {
            Button(iPhoneLanguageLabel(prefix: false)) { AppLanguage.set(nil) }
            ForEach(AppLanguage.supported, id: \.self) { code in
                Button { AppLanguage.set(code) } label: { Text(verbatim: AppLanguage.nativeName(code)) }
            }
        } message: {
            Text("ATHLE switches at once. Messages from iOS itself follow the next time you open the app.")
        }
        .sheet(item: $sheet) { item in
            AnyView(Group {
                switch item {
                case .reminders: RemindersSheet(athlete: athlete)
                case .export: DataExportView(athlete: athlete, sessions: sessions)
                case .shared: SharedByMeView(athlete: athlete)
                case .coach: CoachView()
                case .decisions: DecisionsView()
                }
            })
        }
        .confirmationDialog("Delete your account?", isPresented: $showingDeleteConfirmation, titleVisibility: .visible) {
            Button("Delete everything", role: .destructive) { deleteAccount() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(provider == .google
                 ? "This permanently deletes your account, everything backed up on our server and everything on this phone. If you coach a team, the team is deleted too, for everyone in it. It can't be undone."
                 : "This permanently deletes your account, everything backed up on our server and everything on this phone, and removes ATHLE from your Apple ID's Sign in with Apple list. If you coach a team, the team is deleted too, for everyone in it. It can't be undone.")
        }
        .confirmationDialog("Start Campus over?", isPresented: $showingCampusReset, titleVisibility: .visible) {
            Button("Start Campus over", role: .destructive) {
                Task { _ = await CloudSync.resetCampus(); campusResetDone = true }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Removes the lessons you've learned, your review questions and where you left off — on this phone and in your backup. Your training, check-ins and twin stay. Campus's interview answers belong to your twin: Delete twin removes them.")
        }
        .confirmationDialog("Log out?", isPresented: $showingLogOutConfirmation, titleVisibility: .visible) {
            Button("Log out") { logOut(force: false) }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(logOutMessage)
        }
        .alert(
            AppLanguage.t(accountProblem?.title ?? ""), isPresented: Binding(
                get: { accountProblem != nil }, set: { if !$0 { accountProblem = nil } }
            ), presenting: accountProblem
        ) { problem in
            if problem == .notBackedUp {
                Button("Log out anyway", role: .destructive) { logOut(force: true) }
                Button("Stay logged in", role: .cancel) {}
            } else {
                Button("OK", role: .cancel) {}
            }
        } message: { problem in
            Text(problem.message(provider: provider))
        }
    }

    /// What logging out really does, by sign-in provider, and the workouts that can't come back (B170, B173).
    private var logOutMessage: String {
        let base = provider == .google
            ? tr("We back everything up first, then remove it from this phone. Sign in with Google again — on this or any phone — to get it back.")
            : tr("We back everything up first, then remove it from this phone. Sign in with Apple again — on this or any phone — to get it back.")
        let n = localOnlyWorkouts
        guard n > 0 else { return base }
        let local = n == 1
            ? tr("One workout from Apple Health or told to ATHLE is not backed up and will be removed from this phone.")
            : tr("\(n) workouts from Apple Health or told to ATHLE are not backed up and will be removed from this phone.")
        return base + "\n\n" + local
    }

    // MARK: Sections

    private var general: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            MeCard {
                MeRow(title: "Reminders", value: remindersValue, icon: "bell.fill") { sheet = .reminders }
                    .id(Row.reminders)
                MeDivider()
                unitsRow.id(Row.units)
                MeDivider()
                MeRow(title: "Language", value: languageValue, icon: "globe") { showLanguages = true }
                    .id(Row.language)
                MeDivider()
                MeDetailRow().id(Row.detail)
                MeDivider()
                lookRow.id(Row.look)
                #if os(iOS) && !APP_EXTENSION
                MeDivider()
                winterRow.id(Row.winter)
                #endif
            }
            if notificationsAllowed == false, ReminderScheduler.settings.anyEnabled {
                Text("Notifications are off for ATHLE. Turn them on in iPhone Settings.")
                    .font(.footnote)
                    .foregroundStyle(AppTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    /// "On" only when iPhone really allows notifications (F238).
    private var remindersValue: String {
        ReminderScheduler.settings.anyEnabled && notificationsAllowed != false ? tr("On") : tr("Off")
    }

    private func refreshNotifications() async {
        #if os(iOS) && !APP_EXTENSION
        let status = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
        notificationsAllowed = status == .authorized || status == .provisional || status == .ephemeral
        #endif
    }

    /// kg | lb as one segmented choice (canon: Units).
    private var unitsRow: some View {
        MeRowBody(title: "Units", value: "", icon: "scalemass.fill") {
            // The app's own switch: a segmented Picker doesn't exist on the Watch, which compiles this file too.
            SegmentSwitch(options: [WeightUnit.kg.rawValue, WeightUnit.lb.rawValue], selection: $weightUnitRaw) { $0 }
                .fixedSize()
        }
    }

    private var lookRow: some View {
        MeRowBody(title: "Dark mode", value: "", icon: "moon.fill") {
            Toggle("Dark mode", isOn: $darkMode)
                .labelsHidden()
                #if os(iOS) && !APP_EXTENSION
                .onChange(of: darkMode) { _, dark in AppAppearance.apply(dark: dark) }
                #endif
                .tint(AppTheme.controlOn)
        }
    }

    #if os(iOS) && !APP_EXTENSION
    private var winterRow: some View {
        MeRowBody(title: "Winter icon", value: "", icon: "snowflake") {
            Toggle("Winter icon", isOn: Binding(
                get: { winterIcon },
                set: { on in
                    winterIcon = on
                    UserDefaults.standard.set(on, forKey: WinterIcon.storageKey)
                    Task { @MainActor in await WinterIcon.apply(userInitiated: true) }
                }
            ))
            .labelsHidden()
            .tint(AppTheme.controlOn)
            .onAppear { winterIcon = WinterIcon.enabled }
        }
    }
    #endif

    private var myData: some View {
        MeSection(title: "My data") {
            MeCard {
                MeRowBody(title: "Backup", value: backupValue, icon: "icloud.fill") { EmptyView() }
                    .id(Row.backup)
                MeDivider()
                MeRow(title: "Export my data", icon: "square.and.arrow.up") { sheet = .export }.id(Row.export)
                MeDivider()
                MeRow(title: "Shared workouts", icon: "qrcode") { sheet = .shared }.id(Row.shared)
                MeDivider()
                MeRow(title: "Start Campus over", value: campusResetDone ? tr("Done") : "", icon: "arrow.counterclockwise") { showingCampusReset = true }
                    .id(Row.campus)
            }
        }
    }

    @ViewBuilder
    private var account: some View {
        if athlete.isGuest {
            MeSection(title: "Account", subtitle: "You're using ATHLE without an account — everything is on this phone only.") {
                if consent.isNeeded {
                    ParentConsentCard()
                } else {
                    AccountLinkCard(athlete: athlete)
                }
                Button(role: .destructive) { showingGuestDelete = true } label: {
                    Text("Delete all my data").foregroundStyle(AppTheme.danger)
                }
                .buttonStyle(.secondary)
                .id(Row.delete)
                .confirmationDialog("Delete everything on this phone?", isPresented: $showingGuestDelete, titleVisibility: .visible) {
                    Button("Delete all my data", role: .destructive) {
                        let context = modelContext
                        closeAll()
                        Task { await LocalWipe.wipe(context: context) }
                    }
                } message: {
                    Text("Without an account nothing is backed up, so this can't be undone.")
                }
            }
        } else {
            MeSection(title: "Account", subtitle: "Logging out keeps your account, backed up online. Deleting removes it for good.") {
                if consent.isNeeded { ParentConsentCard() }
                Button { showingLogOutConfirmation = true } label: {
                    Text(isLoggingOut ? "Backing up and logging out…" : "Log out")
                }
                .buttonStyle(.secondary)
                .disabled(isLoggingOut || isDeleting)
                .id(Row.logOut)
                Button(role: .destructive) { showingDeleteConfirmation = true } label: {
                    Text(isDeleting ? "Deleting…" : "Delete account").foregroundStyle(AppTheme.danger)
                }
                .buttonStyle(.secondary)
                .disabled(isLoggingOut || isDeleting)
                .id(Row.delete)
            }
        }
    }

    private var coaches: some View {
        MeSection(title: "Coaches") {
            MeCard {
                MeRow(title: "I'm a coach", icon: "person.2.badge.gearshape.fill") { sheet = .coach }.id(Row.coach)
            }
        }
    }

    private var about: some View {
        MeSection(title: "About ATHLE") {
            MeCard {
                MeRow(title: "How ATHLE decides", icon: "list.bullet.rectangle") { sheet = .decisions }
                MeDivider()
                MeLinkRow(title: "Privacy policy", icon: "hand.raised.fill", url: AppConfig.backendBaseURL.appending(path: "privacy"))
                MeDivider()
                MeLinkRow(title: "Terms of use", icon: "doc.text.fill", url: AppConfig.backendBaseURL.appending(path: "terms"))
                MeDivider()
                MeLinkRow(title: "Contact us", icon: "envelope.fill", url: AppConfig.backendBaseURL.appending(path: "support"))
            }
            .id(Row.about)
            Text(tr("ATHLE \(BuildEvidence().version) (\(BuildEvidence().build))"))
                .font(.caption)
                .foregroundStyle(AppTheme.secondaryText)
                .frame(maxWidth: .infinity)
                .padding(.top, Space.m)
        }
    }

    // MARK: Log out and delete

    /// Nothing may draw the athlete while its rows go: opened from search there is no Me behind this page, so it closes itself.
    private func closeAll() {
        if let onCloseAll { onCloseAll() } else { dismiss() }
    }

    /// Backs everything up, then removes it from this phone. If the backup can't finish, the athlete decides whether to lose
    /// what's only here.
    private func logOut(force: Bool) {
        isLoggingOut = true
        let context = modelContext
        let client = apiClient
        Task {
            if !force {
                let queue = SyncQueue(apiClient: client, tokenStore: KeychainTokenStore(), modelContext: context)
                let sessions = await queue.drainPendingSessions()
                let checkIns = await queue.drainPendingCheckIns()
                let backedUp = await CloudSync.sync(athlete: athlete, context: context, apiClient: client)
                guard backedUp, CloudSync.leftOut.isEmpty, sessions.failed == 0, checkIns.failed == 0 else {
                    isLoggingOut = false
                    accountProblem = .notBackedUp
                    return
                }
            }
            // Close first: nothing may draw the athlete while its rows go.
            closeAll()
            // Log out keeps a parent's OK, so the same athlete can sign back in.
            await LocalWipe.wipe(context: context, keepParentConsent: true)
        }
    }

    /// Deletes the account on the server first (which also revokes Sign in with Apple), and only then wipes this phone.
    private func deleteAccount() {
        isDeleting = true
        let context = modelContext
        let client = apiClient
        Task {
            guard let token = try? KeychainTokenStore().read() else {
                isDeleting = false
                accountProblem = .notSignedIn
                return
            }
            do {
                try await client.deleteAccount(sessionToken: token)
            } catch APIClient.APIError.http(status: 401, _) {
                isDeleting = false
                accountProblem = .notSignedIn
                return
            } catch {
                isDeleting = false
                accountProblem = .deleteFailed
                return
            }
            closeAll()
            await LocalWipe.wipe(context: context)
        }
    }
}

// MARK: - Small parts

struct MeLinkRow: View {
    let title: String
    let icon: String
    let url: URL
    var body: some View {
        Link(destination: url) {
            MeRowBody(title: title, value: "", icon: icon) {
                Image(systemName: "arrow.up.right")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(AppTheme.secondaryText)
                    .accessibilityHidden(true)
            }
        }
    }
}

/// Detail: Short | Full. Adapter for foundation's `DetailControl(inSettings: true)` (hooks/me.md): same stored key and values,
/// so swapping it in loses nothing.
struct MeDetailRow: View {
    @AppStorage("detail.level") private var detail = "short"
    var body: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            MeRowBody(title: "Detail", value: "", icon: "text.alignleft") {
                SegmentSwitch(options: ["short", "full"], selection: $detail) { $0 == "full" ? tr("Full") : tr("Short") }
                    .fixedSize()
            }
            Text("Full shows numbers and explanations right away.")
                .font(.footnote)
                .foregroundStyle(AppTheme.secondaryText)
                .padding(.leading, 28 + Space.s)
                .padding(.bottom, Space.xs)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// "Save your progress": the sign-in card for a guest, on Me, in Settings, in the team and parent pages (F240).
/// Apple and Google, each one button.
struct AccountLinkCard: View {
    let athlete: Athlete
    @Environment(\.modelContext) private var modelContext
    @State private var linking = false
    @State private var linkMessage: String?
    /// Under 16 in the EU the parent's card takes this one's place, on every page that shows it.
    var consent = ParentConsentGate()
    /// After a finished sign-in (a page that has to load again).
    var onSignedIn: (() -> Void)? = nil

    private var apiClient: APIClient { APIClient(baseURL: AppConfig.backendBaseURL) }

    var body: some View {
        if consent.isNeeded { ParentConsentCard() } else { card }
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Text("Save your progress")
                .scaledFont(size: 20, weight: .medium, relativeTo: .title3)
                .foregroundStyle(AppTheme.ink)
            Text("New phone? You get everything back.")
                .font(.subheadline)
                .foregroundStyle(AppTheme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
            if let linkMessage {
                Text(linkMessage).font(.footnote.weight(.medium)).foregroundStyle(AppTheme.danger)
            }
            if linking {
                ProgressView().frame(maxWidth: .infinity, minHeight: 56)
            } else {
                AppleSignInButton(
                    onSuccess: { identityToken, rawNonce, authorizationCode in
                        linkAccount(identityToken: identityToken, rawNonce: rawNonce, authorizationCode: authorizationCode)
                    },
                    onFailure: { _ in linkMessage = "Sign in didn't finish — try again." }
                )
                .frame(height: 56)
                .clipShape(Capsule())
                if GoogleSignIn.isAvailable {
                    GoogleSignInButton { linkWithGoogle() }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    /// Signs a guest in: the account is created with this phone's data (a new account keeps the same id), then everything is
    /// backed up — or, for an existing account, merged with what's already there.
    private func linkAccount(identityToken: String, rawNonce: String, authorizationCode: String?) {
        let client = apiClient
        let birth = athlete.birthDate
        let id = athlete.id
        link {
            try await client.signInWithApple(identityToken: identityToken, rawNonce: rawNonce, birthDate: birth,
                                             authorizationCode: authorizationCode, athleteId: id)
        }
    }

    private func linkWithGoogle() {
        linkMessage = nil
        let client = apiClient
        let birth = athlete.birthDate
        let id = athlete.id
        Task {
            do {
                let google = try await GoogleSignIn().signIn()
                link {
                    try await client.signInWithGoogle(idToken: google.idToken, rawNonce: google.rawNonce, birthDate: birth, athleteId: id)
                }
            } catch GoogleSignInFailure.cancelled {
            } catch {
                linkMessage = "Sign in didn't finish — try again."
            }
        }
    }

    private func link(_ request: @escaping @Sendable () async throws -> APIClient.AuthResponse) {
        linking = true
        linkMessage = nil
        let context = modelContext
        let client = apiClient
        Task {
            do {
                let response = try await request()
                // Before the first sync: an existing account's copy and this phone's are joined, neither replaces the other (B181).
                GuestMerge.begin()
                try? KeychainTokenStore().save(response.sessionToken)
                if response.parentConsentApproved { ParentConsentStore.recordAccountApproval() }
                athlete.id = response.athlete.id
                athlete.appleUserId = response.athlete.appleUserId
                athlete.createdAt = min(athlete.createdAt, response.athlete.createdAt)
                try? context.save()
                await CloudSync.sync(athlete: athlete, context: context, apiClient: client)
                await CloudSync.restoreRows(athlete: athlete, context: context, apiClient: client, full: true)
                linking = false
                onSignedIn?()
            } catch {
                linking = false
                linkMessage = "Couldn't sign in — check your connection and try again."
            }
        }
    }
}
