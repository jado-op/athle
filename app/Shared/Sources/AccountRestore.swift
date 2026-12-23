import SwiftData
import SwiftUI

/// Bringing a returning athlete's backup onto this phone (new phone, reinstall). Remembered until it worked, so a lost
/// connection or a closed app never leads into the setup: answers given there would lose to the server's copy (B043).
@MainActor
enum AccountRestore {
    enum Outcome: Equatable {
        case restored
        /// The server says a backup exists, but it isn't on this phone yet.
        case notLoaded
        /// No answer that says so (no connection, a server error, a refused sign-in): never promise that nothing is lost.
        case unreachable
    }

    nonisolated static let pendingKey = "onboarding.restorePending"

    static var isPending: Bool {
        get { UserDefaults.standard.bool(forKey: pendingKey) }
        set { UserDefaults.standard.set(newValue, forKey: pendingKey) }
    }

    /// Whether the server can already hold something: the athlete said so, or the account is clearly older than
    /// this sign-in. A new account has nothing to bring back and goes on to the setup.
    nonisolated static func isReturning(saidSo: Bool, accountCreatedAt: Date, now: Date = .now) -> Bool {
        saidSo || now.timeIntervalSince(accountCreatedAt) > 10 * 60
    }

    static func run(athlete: Athlete, context: ModelContext, apiClient: APIClient,
                    tokenStore: any TokenStore = KeychainTokenStore()) async -> Outcome {
        var reached = await CloudSync.sync(athlete: athlete, context: context, apiClient: apiClient, tokenStore: tokenStore)
        if !reached {
            // Sync also says no when only the upload failed: then nothing is missing here.
            guard let token = try? tokenStore.read() else { return .unreachable }
            do {
                let stored = try await apiClient.fetchState(sessionToken: token)
                guard !athlete.isDeleted, athlete.modelContext != nil else { return .notLoaded }
                let nothingToRestore = stored["sports"].map { $0.json == Data("[]".utf8) } ?? true
                reached = nothingToRestore || !athlete.sports.isEmpty
            } catch {
                return .unreachable
            }
        }
        guard reached else { return .notLoaded }
        await CloudSync.restoreRows(athlete: athlete, context: context, apiClient: apiClient, full: true, tokenStore: tokenStore)
        return .restored
    }
}

/// Shown after a returning athlete signed in, and again at every launch until the backup is here: a spinner, or what
/// went wrong with a way to try again. Never the setup.
@MainActor
struct RestoreAccountView: View {
    let athlete: Athlete
    let apiClient: APIClient

    @Environment(\.modelContext) private var modelContext
    @State private var problem: AccountRestore.Outcome?
    @State private var attempt = 0

    var body: some View {
        Group {
            if let problem {
                VStack(alignment: .leading, spacing: Space.l) {
                    ScrollView {
                        QuestionTitle(problem == .unreachable
                                        ? "We can't reach ATHLE. Check your connection."
                                        : "We couldn't load your training yet. Nothing on our side is lost.")
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.top, Layout.titleTop + Space.xl)
                    }
                    .scrollBounceBehavior(.basedOnSize)
                    VStack(spacing: Space.s) {
                        Button("Try again") {
                            self.problem = nil
                            attempt += 1
                        }
                        .buttonStyle(.primary)
                        Button("Go back") { goBack() }
                            .buttonStyle(.quiet)
                    }
                    .padding(.bottom, Layout.actionBottom)
                }
                .padding(.horizontal, Layout.page)
            } else {
                VStack(spacing: Space.m) {
                    ProgressView()
                    Text("Getting your training back…")
                        .font(.headline)
                        .foregroundStyle(AppTheme.ink)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .appScreen()
        .task(id: attempt) {
            let outcome = await AccountRestore.run(athlete: athlete, context: modelContext, apiClient: apiClient)
            guard !Task.isCancelled else { return }
            if outcome == .restored {
                AccountRestore.isPending = false
            } else {
                problem = outcome
            }
        }
    }

    /// The account stays on the server; this phone forgets the sign-in and opens "Welcome back" again.
    private func goBack() {
        OnboardingView.resumeAsReturning = true
        let context = modelContext
        Task {
            await LocalWipe.wipe(context: context, keepParentConsent: true)
            // Only now: cleared while the athlete is still here, the root view would open the setup for a moment.
            AccountRestore.isPending = false
        }
    }
}
