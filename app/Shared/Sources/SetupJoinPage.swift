import SwiftData
import SwiftUI

/// "Join Varsity Soccer": between the last question and the first workout, only for somebody who came with a coach's link or
/// code (#40, change 25). What the coach sees stands here in full, the OK is a switch that starts off, and one tap signs in and
/// joins. No system question follows. "Not now" keeps the code (`SetupInvite.keepForLater`).
@MainActor
struct SetupJoinPage: View {
    let athlete: Athlete
    let apiClient: APIClient
    let onBack: () -> Void
    let onDone: () -> Void

    @Environment(\.modelContext) private var modelContext
    @State private var team: SetupInvite.Team?
    @State private var nickname = ""
    @State private var agreed = false
    @State private var working = false
    @State private var message: String?
    @State private var joined = false
    @State private var asking = false
    private var consent = ParentConsentGate()

    init(athlete: Athlete, apiClient: APIClient, onBack: @escaping () -> Void, onDone: @escaping () -> Void) {
        self.athlete = athlete
        self.apiClient = apiClient
        self.onBack = onBack
        self.onDone = onDone
        _team = State(initialValue: SetupInvite.current)
    }

    private var name: String { nickname.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var isReady: Bool { name.count >= 2 && agreed && !working }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                CircleIconButton(systemImage: "chevron.left", accessibilityLabel: BackWord.button, action: onBack)
                    .disabled(working || joined)
                    .opacity(joined ? 0 : 1)
                Spacer(minLength: 0)
            }
            .frame(height: Layout.barButton)
            .padding(.horizontal, Layout.page)
            .padding(.top, Layout.barTop)
            ScrollView {
                VStack(alignment: .leading, spacing: Space.xl) {
                    if joined { done } else if consent.isNeeded { parentFirst } else { form }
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
        // The name behind the code, when there was no connection before.
        .task { if team?.name == nil, let found = await SetupInvite.lookUp(apiClient) { team = found } }
        .onAppear { if team == nil { onDone() } }
    }

    private var title: String { team?.name.map { tr("Join \($0)") } ?? tr("Join your team") }

    // MARK: Joining

    @ViewBuilder
    private var form: some View {
        QuestionTitle(title)
        TextField("Your name on the team", text: $nickname)
            .font(.title3)
            .submitLabel(.done)
            .fieldSurface()
        VStack(alignment: .leading, spacing: Space.s) {
            QuestionLabel("Your coach sees:")
            ForEach(["Your team name, not your real name",
                     "Every day, for the last 14 days: if you checked in, and if you're ready, steady or should go easy",
                     "This week: how many workouts and minutes",
                     "Never what you write. Pain only if you turn it on later.",
                     "Leave any time."], id: \.self) { fact in
                line(fact)
            }
        }
        Toggle("I'm OK with that", isOn: $agreed)
            .font(.body.weight(.medium))
            .foregroundStyle(AppTheme.ink)
            .tint(AppTheme.controlOn)
            .frame(minHeight: 44)
        if let message {
            Text(message)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(AppTheme.danger)
                .fixedSize(horizontal: false, vertical: true)
        }
        VStack(spacing: Space.xs) {
            joinButton
            QuietLink("Not now") { later() }
                .disabled(working)
        }
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private var joinButton: some View {
        if working {
            ProgressView().tint(AppTheme.ink).frame(maxWidth: .infinity, minHeight: 56)
        } else if athlete.isGuest {
            AppleSignInButton(
                onSuccess: { identityToken, rawNonce, authorizationCode in
                    signInAndJoin(identityToken: identityToken, rawNonce: rawNonce, authorizationCode: authorizationCode)
                },
                onFailure: { _ in message = "Sign in didn't finish — try again." }
            )
            .frame(height: 56)
            .clipShape(Capsule())
            .disabled(!isReady)
            .opacity(isReady ? 1 : 0.45)
        } else {
            Button("Join") {
                working = true
                Task { await join() }
            }
            .buttonStyle(.primary)
            .disabled(!isReady)
        }
    }

    // MARK: Under 16 without a parent's yes

    @ViewBuilder
    private var parentFirst: some View {
        QuestionTitle(title)
        line("A parent has to say yes before you join. We'll keep your code.")
        VStack(spacing: Space.xs) {
            Button("Ask a parent") { asking = true }
                .buttonStyle(.secondary)
            Button("Start training") { later() }
                .buttonStyle(.primary)
        }
    }

    @ViewBuilder
    private var done: some View {
        QuestionTitle(team?.name.map { tr("You're in \($0).") } ?? tr("You're in."))
        Button("Continue", action: onDone)
            .buttonStyle(.primary)
    }

    private func line(_ text: String) -> some View {
        Text(text)
            .font(.body)
            .foregroundStyle(AppTheme.ink)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func later() {
        SetupInvite.keepForLater()
        onDone()
    }

    /// The account first (this phone's athlete keeps its id when the account is new), then the team. An account that already holds
    /// training is put together with this phone's, never replaced.
    private func signInAndJoin(identityToken: String, rawNonce: String, authorizationCode: String?) {
        guard !working else { return }
        working = true
        message = nil
        let client = apiClient, context = modelContext
        let birth = athlete.birthDate, id = athlete.id
        Task {
            do {
                let response = try await client.signInWithApple(identityToken: identityToken, rawNonce: rawNonce, birthDate: birth,
                                                                authorizationCode: authorizationCode, athleteId: id)
                try? KeychainTokenStore().save(response.sessionToken)
                if response.parentConsentApproved { ParentConsentStore.recordAccountApproval() }
                GuestMerge.begin()
                athlete.id = response.athlete.id
                athlete.appleUserId = response.athlete.appleUserId
                athlete.createdAt = min(athlete.createdAt, response.athlete.createdAt)
                try? context.save()
                if await CloudSync.sync(athlete: athlete, context: context, apiClient: client) {
                    await CloudSync.restoreRows(athlete: athlete, context: context, apiClient: client, full: true)
                }
                await join()
            } catch {
                working = false
                message = "Couldn't sign in — check your connection and try again."
            }
        }
    }

    private func join() async {
        defer { working = false }
        message = nil
        guard let team, let token = try? KeychainTokenStore().read() else {
            message = "Couldn't sign in — check your connection and try again."
            return
        }
        do {
            try await apiClient.joinTeam(code: team.code, nickname: name, sessionToken: token)
            DeepLinkCenter.shared.handled()
            await CoachAssignments.refresh(apiClient: apiClient)
            joined = true
        } catch {
            message = MyTeamView.joinMessage(for: error)
        }
    }
}
