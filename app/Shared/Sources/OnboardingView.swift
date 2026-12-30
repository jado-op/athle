import SwiftData
import SwiftUI

/// The first pages (#40, change 2): Welcome, a team code if there is one, the birthday — and then the setup, on this phone
/// alone. No account is asked for before there is something to save; "I already have an account" signs in directly.
///
/// Marked `@MainActor` explicitly (redundant with `View`'s own `body`, but
/// not with its other methods) so every method here — including the ones
/// called from async `Task` closures — stays on the same isolation domain as
/// the `ModelContext` and SwiftUI state it touches; `SWIFT_STRICT_CONCURRENCY
/// = complete` (project.yml) enforces this at compile time, not just review.
@MainActor
public struct OnboardingView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var step: Step = .welcome
    @State private var signingIn = false
    @State private var problem: Problem?
    @State private var invite: SetupInvite.Team?
    @State private var asking = false
    @AppStorage(ParentConsentStore.statusKey) private var consentStatus = ""
    /// "Go back" after a backup that didn't load (`RestoreAccountView`), or "I already have an account" from inside the
    /// setup: onboarding opens on "Welcome back".
    static var resumeAsReturning = false

    private let apiClient: APIClient
    private let packDownloader: PackDownloader
    private let onComplete: () -> Void
    private let onRestoring: (Bool) -> Void

    private enum Step { case welcome, teamCode, birthday, signIn }

    /// What went wrong at "Welcome back", each with its own way on (F009).
    private enum Problem: Equatable {
        case noAccount
        case parentFirst
        case message(String)
    }

    /// `onRestoring(true)` while a returning athlete's backup is brought
    /// back after sign-in, so the root view can hold off deciding between
    /// setup and the app until the restored sports are in.
    public init(apiClient: APIClient, packDownloader: PackDownloader,
                onRestoring: @escaping (Bool) -> Void = { _ in }, onComplete: @escaping () -> Void) {
        self.apiClient = apiClient
        self.packDownloader = packDownloader
        self.onRestoring = onRestoring
        self.onComplete = onComplete
        if Self.resumeAsReturning {
            _step = State(initialValue: .signIn)
            Self.resumeAsReturning = false
        }
    }

    @ViewBuilder
    private var welcome: some View {
        #if os(iOS)
        if LivingWeekFeature.isEnabled {
            LivingOpening(invite: invite, onStart: { step = .birthday }, onSignIn: { problem = nil; step = .signIn }, onTeamCode: { step = .teamCode })
        } else {
            OnboardingWelcome(invite: invite, onStart: { step = .birthday }, onSignIn: { problem = nil; step = .signIn }, onTeamCode: { step = .teamCode })
        }
        #else
        OnboardingWelcome(invite: invite, onStart: { step = .birthday }, onSignIn: { problem = nil; step = .signIn }, onTeamCode: { step = .teamCode })
        #endif
    }

    public var body: some View {
        Group {
            switch step {
            case .welcome:
                welcome
            case .teamCode:
                SetupTeamCodePage(apiClient: apiClient, onBack: { step = .welcome }, onDone: {
                    invite = SetupInvite.current
                    step = .birthday
                })
            case .birthday:
                AgeGateView(onBack: { step = .welcome }, onEligible: startSetup)
            case .signIn:
                signInStep
            }
        }
        .animation(.easeInOut(duration: 0.25), value: step)
        // The exercise library loads from the first second; the request says nothing about anybody (F008).
        .task { await SportPackInstaller.install(slug: "core", context: modelContext) }
        // A tapped invitation: the coach's team stands on the first page.
        .task(id: DeepLinkCenter.shared.pending) { invite = await SetupInvite.lookUp(apiClient) }
    }

    // MARK: Welcome back

    private var signInStep: some View {
        VStack(spacing: 0) {
            SheetTopBar(leading: .back, onLeading: { step = .welcome })
                // Leaving now would end in two athletes: the sign-in still finishes behind it.
                .disabled(signingIn)
            // Everything scrolls, the buttons follow the words: nothing is cut at large text (BT04).
            ScrollView {
                VStack(alignment: .leading, spacing: Space.xl) {
                    QuestionTitle("Welcome back", hint: "Sign in the way you did before.")
                    if let problem { explain(problem) }
                    if problem != .parentFirst { providers }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, Layout.page)
                .padding(.top, Layout.titleTop)
                .padding(.bottom, Space.xl)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .appScreen()
        .sheet(isPresented: $asking) { AskParentSheet() }
    }

    @ViewBuilder
    private var providers: some View {
        if signingIn {
            ProgressView()
                .tint(AppTheme.ink)
                .frame(maxWidth: .infinity, minHeight: 56)
        } else {
            VStack(spacing: Space.s) {
                AppleSignInButton(
                    onSuccess: { identityToken, rawNonce, authorizationCode in
                        handleSignIn(identityToken: identityToken, rawNonce: rawNonce, authorizationCode: authorizationCode)
                    },
                    onFailure: { _ in problem = .message("Sign in didn't finish — try again.") }
                )
                .frame(height: 56)
                .clipShape(Capsule())
                // Only here until Google has reviewed ATHLE: for people who already use it (decision 11).
                if GoogleSignIn.isAvailable {
                    GoogleSignInButton { signInWithGoogle() }
                }
                TermsLine(agrees: false)
                    .padding(.top, Space.xs)
            }
        }
    }

    @ViewBuilder
    private func explain(_ problem: Problem) -> some View {
        VStack(alignment: .leading, spacing: Space.s) {
            switch problem {
            case .noAccount:
                line("No ATHLE account with this sign-in.")
                Button("Start new") { step = .birthday }
                    .buttonStyle(.primary)
                QuietLink("Try another way") { self.problem = nil }
            case .parentFirst:
                if consentStatus == ParentConsentStore.Status.pending.rawValue, let email = ParentConsentStore.parentEmail() {
                    line(tr("Email sent to \(email)."))
                    line("It can take 10 minutes. You can start now.")
                } else {
                    line("A parent has to say yes before your training comes back. You can train on this phone until then.")
                }
                Button("Start on this phone") { step = .birthday }
                    .buttonStyle(.primary)
                QuietLink(consentStatus == ParentConsentStore.Status.pending.rawValue ? "Use another email" : "Ask a parent") { asking = true }
                QuietLink("Try again") { self.problem = nil }
            case .message(let text):
                line(text)
            }
        }
    }

    private func line(_ text: String) -> some View {
        Text(text)
            .font(.body)
            .foregroundStyle(AppTheme.ink)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func handleSignIn(identityToken: String, rawNonce: String, authorizationCode: String?) {
        let client = apiClient
        completeSignIn {
            try await client.signInWithApple(identityToken: identityToken, rawNonce: rawNonce, birthDate: nil,
                                             authorizationCode: authorizationCode)
        }
    }

    private func signInWithGoogle() {
        guard !signingIn else { return }
        problem = nil
        // From the tap on: after the browser closes, Google's answer still takes a moment.
        signingIn = true
        let client = apiClient
        Task {
            do {
                let google = try await GoogleSignIn().signIn()
                UserDefaults.standard.set(true, forKey: GoogleReview.testKey)
                completeSignIn {
                    try await client.signInWithGoogle(idToken: google.idToken, rawNonce: google.rawNonce, birthDate: nil)
                }
            } catch GoogleSignInFailure.cancelled {
                // Closed the sheet: nothing to say.
                signingIn = false
            } catch GoogleSignInFailure.refused {
                signingIn = false
                problem = .message("Google didn't sign you in. Try again or use another way.")
            } catch {
                signingIn = false
                problem = .message("Couldn't reach Google — check your connection and try again.")
            }
        }
    }

    /// Everything after the provider's sign-in, the same for Apple and Google.
    private func completeSignIn(_ request: @escaping @Sendable () async throws -> APIClient.AuthResponse) {
        problem = nil
        signingIn = true
        // Captured while this view is on screen: the root view swaps it out
        // as soon as the athlete exists, and the work below carries on.
        let context = modelContext
        Task {
            do {
                let response = try await request()
                // Best-effort: a Keychain write failing here shouldn't block
                // onboarding — it only means the very first sync drain after
                // this session has nothing to authenticate with and quietly
                // no-ops (SyncQueue) until the athlete signs in again.
                try? KeychainTokenStore().save(response.sessionToken)
                // A parent's yes that belongs to the account counts on this phone too (B050).
                if response.parentConsentApproved { ParentConsentStore.recordAccountApproval() }
                // Everybody here said they have an account: the root view shows `RestoreAccountView` until the backup is
                // in, also after a relaunch, and only then chooses between the app and the setup.
                AccountRestore.isPending = true
                persistAthlete(from: response, in: context)
                signingIn = false
                onComplete()
            } catch APIClient.APIError.http(status: 400, code: .some("missing_birth_date")) {
                signingIn = false
                problem = .noAccount
            } catch APIClient.APIError.http(status: 451, _) {
                signingIn = false
                problem = .parentFirst
            } catch {
                signingIn = false
                problem = .message("Couldn't sign in — check your connection and try again.")
            }
        }
    }

    // MARK: Starting new

    /// The birthday is known: a local athlete, and the root view opens the setup. Signing in later keeps all of it.
    private func startSetup(_ birthDate: Date) {
        guard !signingIn else { return }
        AccountRestore.isPending = false
        ParentConsentRegion.refresh(birthDate: birthDate)
        if ((try? modelContext.fetchCount(FetchDescriptor<Athlete>())) ?? 0) == 0 {
            modelContext.insert(Athlete(appleUserId: Athlete.guestPrefix + UUID().uuidString, birthDate: birthDate))
            try? modelContext.save()
        }
        onComplete()
    }

    /// One athlete per phone: a row that is already here takes the account instead of getting a second one beside it.
    @discardableResult
    private func persistAthlete(from response: APIClient.AuthResponse, in context: ModelContext) -> Athlete {
        if let existing = (try? context.fetch(FetchDescriptor<Athlete>()))?.first {
            // What this phone already holds is put together with the account's, never replaced (B181).
            if existing.isGuest { GuestMerge.begin() }
            existing.id = response.athlete.id
            existing.appleUserId = response.athlete.appleUserId
            existing.birthDate = response.athlete.birthDate
            existing.createdAt = min(existing.createdAt, response.athlete.createdAt)
            try? context.save()
            return existing
        }
        // The account's real start, not the day of this sign-in: a new phone isn't a new athlete (F295).
        let athlete = Athlete(id: response.athlete.id, appleUserId: response.athlete.appleUserId, birthDate: response.athlete.birthDate,
                              createdAt: response.athlete.createdAt)
        context.insert(athlete)
        try? context.save()
        return athlete
    }
}
