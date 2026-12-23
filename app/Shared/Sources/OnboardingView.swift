import SwiftData
import SwiftUI

/// New athletes can skip the first question. Everyone still goes through the age
/// and consent checks before account creation. Returning athletes sign in directly.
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
    /// "I already have an account" on the welcome page: straight to sign-in, no age question, no guest way.
    @State private var returning = false
    @State private var signingIn = false
    @State private var birthDate: Date?
    @State private var errorMessage: String?
    /// Set by the setup's first page "back": the phone forgot the account just made, so onboarding
    /// opens again on the account page with the birthday already answered (owner, 2026-12-15).
    public static var resumeAtSignIn: Date?
    /// "Go back" after a backup that didn't load (`RestoreAccountView`): onboarding opens on "Welcome back".
    static var resumeAsReturning = false
    /// Under 16 in the EU: no account until a parent agrees (ParentConsent).
    private var consent = ParentConsentGate()

    private let apiClient: APIClient
    private let packDownloader: PackDownloader
    private let onComplete: () -> Void
    private let onRestoring: (Bool) -> Void

    // Never put this selection in Athlete, defaults, analytics or a sign-in request.
    @State private var gender: String?

    private enum Step {
        case welcome
        case gender
        case ageGate
        case signIn
        case downloadingCore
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
        if let birthDate = Self.resumeAtSignIn {
            _step = State(initialValue: .signIn)
            _birthDate = State(initialValue: birthDate)
            Self.resumeAtSignIn = nil
        } else if Self.resumeAsReturning {
            _step = State(initialValue: .signIn)
            _returning = State(initialValue: true)
            Self.resumeAsReturning = false
        }
    }

    public var body: some View {
        Group {
            switch step {
            case .welcome:
                OnboardingWelcome(
                    onStart: { returning = false; errorMessage = nil; step = .gender },
                    onSignIn: { returning = true; errorMessage = nil; step = .signIn }
                )
            case .gender:
                QuestionStep(
                    progress: 0.06, question: "What is your gender?",
                    hint: "Optional. Your answer is only visible here and won’t change your training.",
                    buttonEnabled: gender != nil, onBack: { gender = nil; step = .welcome },
                    secondaryTitle: "Skip", onSecondary: { gender = nil; step = .ageGate },
                    onContinue: { step = .ageGate }
                ) {
                    SetupAnswers(options: ["Female", "Male", "Nonbinary", "Another gender"], selection: $gender)
                }
            case .ageGate:
                AgeGateView(initial: birthDate, onBack: { step = .gender }) { dob in
                    birthDate = dob
                    ParentConsentRegion.refresh(birthDate: dob)
                    step = .signIn
                }
            case .signIn:
                signInStep
            case .downloadingCore:
                downloadingStep
            }
        }
        .animation(.easeInOut(duration: 0.25), value: step)
    }

    /// The account page (owner, 2026-12-15: "clean… highly professional"): what an account is for, then the ways in
    /// at the bottom — Apple, Google, or none — and the terms in one line. The buttons sit in their own bar, so
    /// nothing above them is ever covered.
    private var signInStep: some View {
        VStack(spacing: 0) {
            SheetTopBar(leading: .back, progress: returning ? nil : 0.3,
                        onLeading: { step = returning ? .welcome : .ageGate })
                // Leaving now would end in two athletes: the sign-in still finishes behind it.
                .disabled(signingIn)

            ScrollView {
                VStack(alignment: .leading, spacing: Space.xl) {
                    QuestionTitle(returning ? "Welcome back" : "Keep your training safe",
                                  hint: returning
                                    ? "Sign in the way you did before. Everything comes back onto this phone."
                                    : "An account backs up your plan, your workouts and your twin. ATHLE works without one too.")
                    if askingParentFirst {
                        // GDPR Art. 8: the whole app on the phone, no account until a parent agrees. The card says
                        // where the request stands; the list is short, so the privacy promise isn't cut off.
                        ParentConsentCard()
                    }
                    VStack(alignment: .leading, spacing: Space.l) {
                        if !askingParentFirst {
                            AccountReason(systemImage: "arrow.triangle.2.circlepath", title: "Backed up, encrypted",
                                          detail: "A new phone gets everything back, down to the last set.")
                        }
                        AccountReason(systemImage: "hand.raised", title: "Private by design",
                                      detail: "No email, no name, no ads. Your health data stays on your phone.")
                        if !askingParentFirst {
                            AccountReason(systemImage: "person.2", title: "Ready for your team",
                                          detail: "Join your coach's team later. You decide what they see.")
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, Layout.page)
                .padding(.top, Layout.titleTop)
                .padding(.bottom, Space.xl)
            }
            .scrollBounceBehavior(.basedOnSize)

            signInActions
                .padding(.horizontal, Layout.page)
                .padding(.top, Space.m)
                .padding(.bottom, Layout.actionBottom)
        }
        .appScreen()
    }

    /// Under 16 where a parent has to agree, and nobody has yet.
    private var askingParentFirst: Bool { consent.isNeeded && !returning }

    @ViewBuilder private var signInActions: some View {
        VStack(spacing: Space.s) {
            if let errorMessage {
                Text(errorMessage)
                    .font(.footnote)
                    .foregroundStyle(AppTheme.ink)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.bottom, Space.xs)
            }
            if askingParentFirst {
                Button("Continue on this phone") { continueAsGuest() }
                    .buttonStyle(.primary)
            } else if signingIn {
                ProgressView()
                    .tint(AppTheme.ink)
                    .frame(maxWidth: .infinity, minHeight: 56)
            } else {
                if !returning {
                    // Guideline 5.1.1(v): the training itself needs no account.
                    Button("Continue without an account") { continueAsGuest() }
                        .buttonStyle(.primary)
                }
                AppleSignInButton(
                    onSuccess: { identityToken, rawNonce, authorizationCode in
                        handleSignIn(identityToken: identityToken, rawNonce: rawNonce, authorizationCode: authorizationCode)
                    },
                    onFailure: { _ in
                        errorMessage = "Sign in didn't finish — try again."
                    }
                )
                .frame(height: 56)
                .clipShape(Capsule())
                if GoogleSignIn.isAvailable {
                    GoogleSignInButton { signInWithGoogle() }
                }
                legalLine
                    .padding(.top, Space.xxs)
            }
        }
    }

    /// The terms in one line, both links inside it.
    private var legalLine: some View {
        let terms = AppConfig.backendBaseURL.appending(path: "terms").absoluteString
        let privacy = AppConfig.backendBaseURL.appending(path: "privacy").absoluteString
        let line = tr("By continuing you agree to the [Terms of Use](\(terms)) and the [Privacy Policy](\(privacy)).")
        let text = (try? AttributedString(markdown: line)) ?? AttributedString(line)
        return Text(text)
            .font(.caption)
            .foregroundStyle(AppTheme.secondaryText)
            .tint(AppTheme.ink)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var downloadingStep: some View {
        // V8: one big sentence while the library downloads.
        VStack(alignment: .leading, spacing: Space.l) {
            Spacer()
            Headline([.strong("Getting your library ready."),
                      .soft(" Exercises, drills and their pictures — downloaded once, then everything works offline.")], size: 34)
                .padding(.horizontal, Layout.page)
            if let errorMessage {
                Text(errorMessage)
                    .font(.footnote)
                    .foregroundStyle(AppTheme.secondaryText)
                    .padding(.horizontal, Layout.page)
                Button("Continue offline") { onComplete() }
                    .buttonStyle(.primary)
                    .padding(.horizontal, Layout.page)
            } else {
                ProgressView()
                    .tint(AppTheme.ink)
                    .padding(.horizontal, Layout.page)
            }
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .appScreen()
    }

    private func handleSignIn(identityToken: String, rawNonce: String, authorizationCode: String?) {
        let client = apiClient
        let birth = returning ? nil : birthDate
        completeSignIn {
            try await client.signInWithApple(identityToken: identityToken, rawNonce: rawNonce, birthDate: birth,
                                             authorizationCode: authorizationCode)
        }
    }

    private func signInWithGoogle() {
        guard !signingIn else { return }
        errorMessage = nil
        // From the tap on: after the browser closes, Google's answer still takes a moment.
        signingIn = true
        let client = apiClient
        let birth = returning ? nil : birthDate
        Task {
            do {
                let google = try await GoogleSignIn().signIn()
                completeSignIn {
                    try await client.signInWithGoogle(idToken: google.idToken, rawNonce: google.rawNonce, birthDate: birth)
                }
            } catch GoogleSignInFailure.cancelled {
                // Closed the sheet: nothing to say.
                signingIn = false
            } catch GoogleSignInFailure.refused {
                signingIn = false
                errorMessage = "Google didn't sign you in. Try again or use another way."
            } catch {
                signingIn = false
                errorMessage = "Couldn't reach Google — check your connection and try again."
            }
        }
    }

    /// Everything after the provider's sign-in, the same for Apple and Google.
    private func completeSignIn(_ request: @escaping @Sendable () async throws -> APIClient.AuthResponse) {
        errorMessage = nil
        signingIn = true
        let saidReturning = returning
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
                // A returning athlete (new phone, reinstall) gets everything
                // back before choosing between setup and the app: the root view
                // shows `RestoreAccountView` until that worked, also after a relaunch.
                let hasBackup = AccountRestore.isReturning(saidSo: saidReturning, accountCreatedAt: response.athlete.createdAt)
                AccountRestore.isPending = hasBackup
                if hasBackup {
                    persistAthlete(from: response, in: context)
                } else {
                    onRestoring(true)
                    let athlete = persistAthlete(from: response, in: context)
                    await CloudSync.sync(athlete: athlete, context: context, apiClient: apiClient)
                    await CloudSync.restoreRows(athlete: athlete, context: context, apiClient: apiClient, full: true)
                    onRestoring(false)
                }
                signingIn = false
                step = .downloadingCore
                await downloadCorePack(into: context)
            } catch APIClient.APIError.http(status: 400, code: .some("missing_birth_date")) {
                // "I already have an account", but there is none for this sign-in yet.
                signingIn = false
                errorMessage = "There's no ATHLE account for this sign-in yet. Go back and tap Get started."
            } catch APIClient.APIError.http(status: 451, _) {
                signingIn = false
                errorMessage = "A parent needs to agree first. Go back, tap Get started and continue on this phone."
            } catch {
                signingIn = false
                errorMessage = "Couldn't sign in — check your connection and try again."
            }
        }
    }

    /// No account: a local athlete (the age gate still applies), the core
    /// library, and the same setup. Signing in later keeps all of it.
    private func continueAsGuest() {
        guard !signingIn else { return }
        errorMessage = nil
        AccountRestore.isPending = false
        let context = modelContext
        let athlete = Athlete(appleUserId: Athlete.guestPrefix + UUID().uuidString, birthDate: birthDate ?? .now)
        context.insert(athlete)
        try? context.save()
        step = .downloadingCore
        Task { await downloadCorePack(into: context) }
    }

    /// One athlete per phone: a row that is already here takes the account instead of getting a second one beside it.
    @discardableResult
    private func persistAthlete(from response: APIClient.AuthResponse, in context: ModelContext) -> Athlete {
        if let existing = (try? context.fetch(FetchDescriptor<Athlete>()))?.first {
            existing.id = response.athlete.id
            existing.appleUserId = response.athlete.appleUserId
            existing.birthDate = response.athlete.birthDate
            try? context.save()
            return existing
        }
        let athlete = Athlete(
            id: response.athlete.id,
            appleUserId: response.athlete.appleUserId,
            birthDate: response.athlete.birthDate
        )
        context.insert(athlete)
        try? context.save()
        return athlete
    }

    private func downloadCorePack(into context: ModelContext) async {
        do {
            let manifest = try await packDownloader.fetchManifest()
            guard let coreEntry = manifest.packs.first(where: { $0.slug == "core" }) else {
                onComplete()
                return
            }
            try await packDownloader.download(slug: "core", manifest: manifest)
            try DownloadedPackRecorder(context: context).record(slug: "core", version: coreEntry.version)
            onComplete()
        } catch {
            // §3: "a free user always has at least one sport downloaded and
            // fully usable offline" is a steady-state guarantee, not a
            // first-launch one — a first launch with zero signal shouldn't
            // strand someone on a spinner forever, so let them continue and
            // retry the download later from Tab 5.
            errorMessage = "No connection — you can finish downloading from Settings later."
        }
    }
}
