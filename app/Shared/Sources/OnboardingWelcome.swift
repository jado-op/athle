import SwiftUI

/// The first page (#40, change 2): one still example of what the app gives, one title, one line. Nothing turns by itself,
/// nothing is asked and nobody agrees to anything here: the terms wait for the age on the next page.
struct OnboardingWelcome: View {
    /// A team link or code that is waiting: the coach's invitation takes the example's place.
    var invite: SetupInvite.Team? = nil
    let onStart: () -> Void
    let onSignIn: () -> Void
    let onTeamCode: () -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Group {
            if typeSize.isAccessibilitySize {
                // Everything scrolls, buttons included, and the drawing goes: words are never cut (BT05, F327).
                ScrollView {
                    VStack(spacing: Space.xl) {
                        brand
                        words
                        buttons
                    }
                    .padding(.horizontal, Layout.page)
                    .padding(.vertical, Space.xl)
                }
            } else {
                VStack(spacing: 0) {
                    ViewThatFits(in: .vertical) {
                        page(figure: true)
                        page(figure: false)
                        ScrollView { page(figure: false) }
                            .scrollIndicators(.hidden)
                    }
                    buttons
                        .padding(.horizontal, Layout.page)
                        .padding(.bottom, Layout.actionBottom)
                }
            }
        }
        .appScreen(.hero)
    }

    private func page(figure: Bool) -> some View {
        VStack(spacing: Space.xl) {
            brand
                .padding(.top, Space.xl)
            Spacer(minLength: 0)
            card(figure: figure)
                .frame(maxWidth: 360)
            words
            Spacer(minLength: 0)
        }
        .padding(.horizontal, Layout.page)
        .padding(.bottom, Space.l)
    }

    private var brand: some View {
        VStack(spacing: Space.s) {
            Image(AppLogo.assetName)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: 64, height: 64)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .shadow(color: AppTheme.ink.opacity(0.12), radius: 16, y: 8)
                .accessibilityHidden(true)
            Text(verbatim: "ATHLE")
                .font(.system(size: 24, weight: .semibold))
                .tracking(6)
                .foregroundStyle(AppTheme.ink)
                .accessibilityAddTraits(.isHeader)
        }
    }

    // MARK: The card

    private func card(figure: Bool) -> some View {
        AuraCard(.training, focus: .topTrailing) {
            HStack(alignment: .center, spacing: Space.m) {
                VStack(alignment: .leading, spacing: Space.xs) {
                    if let invite {
                        Text(verbatim: invite.name ?? invite.code)
                            .scaledFont(size: 24, weight: .regular, relativeTo: .title2)
                            .foregroundStyle(AppTheme.ink)
                        Text("Your coach invited you.")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.secondaryText)
                    } else {
                        Text("Example")
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(AppTheme.secondaryText)
                        Text("Today · 30 min")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(AppTheme.ink)
                        Text("Upper body")
                            .scaledFont(size: 24, weight: .regular, relativeTo: .title2)
                            .foregroundStyle(AppTheme.ink)
                        Text("Game on Friday, legs rest")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.secondaryText)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                if figure, invite == nil {
                    // The dotted body, upper half lit: what "Upper body" means without a word.
                    TrainingBodyView(brightness: [:], showsLabels: false, facing: .front, heat: Self.upperBody)
                        .frame(width: 92, height: 200)
                        .accessibilityHidden(true)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }

    private static let upperBody: [String: WorkoutTagging.Band] = {
        var lit: [String: WorkoutTagging.Band] = [:]
        for group in [MuscleGroup.chest, .shoulders, .arms] {
            for muscle in group.drawableMuscles { lit[muscle] = .solid }
        }
        return lit
    }()

    private var words: some View {
        VStack(spacing: Space.s) {
            Text(invite == nil ? "Know what to train today." : "Join your team.")
                .scaledFont(size: 30, weight: .semibold, relativeTo: .largeTitle)
                .foregroundStyle(AppTheme.ink)
            Text(invite == nil ? "Made for your sport and your next game." : "A few quick questions first.")
                .font(.body)
                .foregroundStyle(AppTheme.secondaryText)
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    // MARK: The three ways in

    private var buttons: some View {
        VStack(spacing: Space.xs) {
            Button("Get started", action: onStart)
                .buttonStyle(.primary)
                .accessibilityIdentifier("welcome.start")
            QuietLink("I already have an account", action: onSignIn)
            if invite == nil {
                QuietLink("I have a team code", action: onTeamCode)
            }
        }
    }
}

/// "What's your team code?": typed or scanned, before anything else is asked. The code waits with the team's link until the
/// page before the first workout.
struct SetupTeamCodePage: View {
    let apiClient: APIClient
    let onBack: () -> Void
    let onDone: () -> Void

    @State private var code = ""
    @State private var looking = false
    @State private var problem: String?
    /// No connection: the code is kept as typed, and looked up when the join page opens.
    @State private var kept = false

    private var clean: String? { DeepLink.normalize(code) }

    var body: some View {
        VStack(spacing: 0) {
            SheetTopBar(leading: .back, onLeading: onBack)
            PageWithButton(button: looking ? "Looking…" : kept ? "Continue" : "Next", enabled: clean != nil && !looking, underBar: true, action: next) {
                QuestionTitle("What's your team code?", hint: "Your coach has it. 6 letters and numbers.")
                CodeField(placeholder: "Team code, like K7MP3Q", text: $code)
                if let problem {
                    Text(problem)
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
            } link: { EmptyView() }
        }
        .appScreen()
        .onChange(of: code) { _, _ in
            problem = nil
            kept = false
        }
    }

    private func next() {
        guard let clean else { return }
        if kept {
            SetupInvite.remember(clean, name: nil)
            onDone()
            return
        }
        looking = true
        Task {
            defer { looking = false }
            do {
                let found = try await apiClient.lookUpCode(clean)
                guard found.kind == "team" else {
                    problem = "No team has that code. Check it with your coach."
                    return
                }
                SetupInvite.remember(clean, name: found.name)
                onDone()
            } catch APIClient.APIError.http(status: 404, _) {
                problem = "No team has that code. Check it with your coach."
            } catch {
                problem = "No connection. We'll keep your code and try again."
                kept = true
            }
        }
    }
}

/// The coach's invitation during the setup: the link or code waits in `DeepLinkCenter` (on disk, as before) and is taken by
/// the join page, never by a page that opens over Home.
@MainActor
enum SetupInvite {
    struct Team: Equatable {
        var code: String
        var name: String?
    }

    /// The team's name, once looked up. Not stored: it is asked for again after a relaunch.
    private static var names: [String: String] = [:]

    static var current: Team? {
        guard case .team(let code)? = DeepLinkCenter.shared.pending else { return nil }
        return Team(code: code, name: names[code])
    }

    static func remember(_ code: String, name: String?) {
        names[code] = name
        _ = DeepLinkCenter.shared.open(DeepLink.team(code).appURL)
    }

    /// Finds the name behind a tapped link; a bare code (athle://ABC234) becomes the team's link when it is a team.
    static func lookUp(_ apiClient: APIClient) async -> Team? {
        switch DeepLinkCenter.shared.pending {
        case .team(let code)?:
            if names[code] == nil, let found = try? await apiClient.lookUpCode(code), found.kind == "team" { names[code] = found.name }
        case .code(let code)?:
            if let found = try? await apiClient.lookUpCode(code), found.kind == "team" { remember(code, name: found.name) }
        default:
            break
        }
        return current
    }

    /// "Not now": the code stays, and Home offers it ("… is waiting · Join"). Written the way the team page keeps a code
    /// that waits for a parent (`PendingTeamJoin`, key and fields).
    static func keepForLater() {
        guard let team = current else { return }
        struct Entry: Encodable {
            var code: String
            var name: String
            var teamName: String?
        }
        if let data = try? JSONEncoder().encode(Entry(code: team.code, name: "", teamName: team.name)) {
            UserDefaults.standard.set(data, forKey: "teamsCache.pendingJoin")
        }
        DeepLinkCenter.shared.handled()
    }
}

/// "Sign in with Google", the same height and shape as Apple's button beside it.
struct GoogleSignInButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Space.s) {
                Image(systemName: "g.circle.fill")
                    .font(.system(size: 20, weight: .regular))
                    .accessibilityHidden(true)
                Text("Sign in with Google")
                    .font(.system(size: 19, weight: .medium))
            }
            .foregroundStyle(AppTheme.ink)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(AppTheme.glass, in: Capsule())
            .overlay { Capsule().strokeBorder(AppTheme.ink.opacity(0.18), lineWidth: 1) }
            .contentShape(Capsule())
        }
        .buttonStyle(.pressable)
    }
}

#Preview {
    OnboardingWelcome(onStart: {}, onSignIn: {}, onTeamCode: {})
}
