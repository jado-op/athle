import SwiftUI

/// The first screen of the app (owner, 2026-12-15: "this is ATHLE… clean, professional, like Hinge"; the best of Hinge,
/// Cal AI and the like): the logo and the name, three short looks at what the app does — each a small piece of the
/// real app, not an illustration — one "Get started" and a way back in for someone who already has an account.
/// The looks turn by themselves every few seconds until the athlete swipes (Reduce Motion or VoiceOver: only by swiping).
struct OnboardingWelcome: View {
    let onStart: () -> Void
    let onSignIn: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @State private var page = 0
    @State private var swiped = false

    private let pages = 3

    var body: some View {
        VStack(spacing: 0) {
            brand
                .padding(.top, Space.xl)

            TabView(selection: $page) {
                look(tone: .training, title: "A plan built around your season.",
                     detail: "Your sport, your position, your next game. Every day decided for you.") { planPreview }
                    .tag(0)
                look(tone: .body, title: "It listens to your body.",
                     detail: "Sleep, recovery and how you feel move the plan. Never guesses.") { bodyPreview }
                    .tag(1)
                look(tone: .mind, title: "Learn why it works.",
                     detail: "Short lessons on training, recovery, food and the mental game.") { campusPreview }
                    .tag(2)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .simultaneousGesture(DragGesture(minimumDistance: 8).onChanged { _ in swiped = true })

            pageDots
                .padding(.bottom, Space.l)

            VStack(spacing: Space.s) {
                Button("Get started", action: onStart)
                    .buttonStyle(.primary)
                Button("I already have an account", action: onSignIn)
                    .buttonStyle(.quiet)
            }
            .padding(.horizontal, Layout.page)
            .padding(.bottom, Layout.actionBottom)
        }
        .appScreen(.hero)
        .task(id: swiped || voiceOver) {
            // With VoiceOver a look must not move away while it is being read.
            guard !reduceMotion, !voiceOver, !swiped else { return }
            for _ in 0..<60 {
                try? await Task.sleep(for: .seconds(4.5))
                guard !Task.isCancelled, !swiped else { return }
                withAnimation(.easeInOut(duration: 0.45)) { page = (page + 1) % pages }
            }
        }
    }

    // MARK: Pieces

    private var brand: some View {
        VStack(spacing: Space.s) {
            Image(AppLogo.assetName)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: 76, height: 76)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .shadow(color: AppTheme.ink.opacity(0.12), radius: 16, y: 8)
                .accessibilityHidden(true)
            Text(verbatim: "ATHLE")
                .font(.system(size: 26, weight: .semibold))
                .tracking(7)
                .foregroundStyle(AppTheme.ink)
                .accessibilityAddTraits(.isHeader)
        }
    }

    /// The whole look where it fits; without the card on a small iPhone or with larger text; and scrolling when even
    /// the words need more room than there is.
    private func look<Preview: View>(tone: AuraTone, title: String, detail: String,
                                     @ViewBuilder preview: () -> Preview) -> some View {
        let card = preview()
        return ViewThatFits(in: .vertical) {
            VStack(spacing: Space.xl) {
                Spacer(minLength: Space.s)
                AuraCard(tone, focus: .topTrailing) {
                    card
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(maxWidth: 340)
                .accessibilityHidden(true)
                lookText(title: title, detail: detail)
                Spacer(minLength: 0)
            }
            VStack(spacing: 0) {
                Spacer(minLength: 0)
                lookText(title: title, detail: detail)
                Spacer(minLength: 0)
            }
            ScrollView(.vertical) {
                lookText(title: title, detail: detail)
                    .padding(.vertical, Space.m)
            }
            .scrollIndicators(.hidden)
        }
        .padding(.horizontal, Layout.page)
    }

    private func lookText(title: String, detail: String) -> some View {
        VStack(spacing: Space.s) {
            Text(title)
                .scaledFont(size: 30, weight: .semibold, relativeTo: .largeTitle)
                .foregroundStyle(AppTheme.ink)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Text(detail)
                .font(.body)
                .foregroundStyle(AppTheme.secondaryText)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, Space.s)
        .accessibilityElement(children: .combine)
    }

    private var pageDots: some View {
        HStack(spacing: 6) {
            ForEach(0..<pages, id: \.self) { index in
                Capsule()
                    .fill(AppTheme.ink.opacity(index == page ? 0.85 : 0.2))
                    .frame(width: index == page ? 20 : 6, height: 6)
            }
        }
        .animation(.easeOut(duration: 0.25), value: page)
        .accessibilityElement()
        .accessibilityLabel(tr("Page \(page + 1) of \(pages)"))
    }

    // Small pieces of the real app (example values, as on the App Store screenshots).

    private var planPreview: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Text("Today")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(AppTheme.secondaryText)
            Text("Speed and upper body")
                .scaledFont(size: 24, weight: .regular, relativeTo: .title2)
                .foregroundStyle(AppTheme.ink)
            Text("45 min · legs stay fresh for Saturday's game")
                .font(.subheadline)
                .foregroundStyle(AppTheme.secondaryText)
            HStack(spacing: Space.xs) {
                // Monday first; the example week: gym Mon, Wed, Thu, the game on Saturday.
                let symbols = Calendar.current.veryShortStandaloneWeekdaySymbols
                ForEach(0..<7, id: \.self) { index in
                    VStack(spacing: 4) {
                        Text(verbatim: symbols[(index + 1) % 7])
                            .font(.caption2)
                            .foregroundStyle(AppTheme.secondaryText)
                        Circle()
                            .fill(index == 5 ? AuraTone.game.mark : AppTheme.ink.opacity([0, 2, 3].contains(index) ? 0.75 : 0.15))
                            .frame(width: 8, height: 8)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(.top, Space.xs)
        }
    }

    private var bodyPreview: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Text("Recovery")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(AppTheme.secondaryText)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(verbatim: "72")
                    .font(.system(size: 52, weight: .thin))
                    .foregroundStyle(AppTheme.ink)
                Text(verbatim: "%")
                    .font(.title3)
                    .foregroundStyle(AppTheme.secondaryText)
            }
            HStack(spacing: 5) {
                ForEach(0..<10, id: \.self) { index in
                    Circle()
                        .fill(AppTheme.ink.opacity(index < 7 ? 0.8 : 0.18))
                        .frame(width: 9, height: 9)
                }
            }
            Text("You slept 7 h 40 min, close to your usual.")
                .font(.subheadline)
                .foregroundStyle(AppTheme.secondaryText)
        }
    }

    private var campusPreview: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Text("Campus · Recovery")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(AppTheme.secondaryText)
            Text("Why sleep makes you faster")
                .scaledFont(size: 24, weight: .regular, relativeTo: .title2)
                .foregroundStyle(AppTheme.ink)
            Text("4 min read")
                .font(.subheadline)
                .foregroundStyle(AppTheme.secondaryText)
            HStack(spacing: Space.xs) {
                ForEach(0..<5, id: \.self) { index in
                    Capsule()
                        .fill(AppTheme.ink.opacity(index < 2 ? 0.8 : 0.18))
                        .frame(height: 4)
                }
            }
            .padding(.top, Space.xs)
        }
    }
}

/// One reason to have an account on the sign-in page: a quiet glyph, a title, one line.
struct AccountReason: View {
    let systemImage: String
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: Space.m) {
            Image(systemName: systemImage)
                .font(.system(size: 17, weight: .regular))
                .foregroundStyle(AppTheme.ink)
                .frame(width: 40, height: 40)
                .background(AppTheme.glass, in: Circle())
                .overlay { Circle().strokeBorder(AppTheme.glassEdge, lineWidth: 1) }
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Space.xxs) {
                Text(title)
                    .scaledFont(size: 17, weight: .medium, relativeTo: .body)
                    .foregroundStyle(AppTheme.ink)
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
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
    OnboardingWelcome(onStart: {}, onSignIn: {})
}
