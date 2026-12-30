#if os(iOS)
import SwiftUI

/// The first page of the Living Week: the athlete's real next seven days, still empty, and one sentence. The dots of the logo
/// settle into the days once, in well under a second; the buttons work from the first moment, and with Reduce Motion the dots
/// are simply there.
struct LivingOpening: View {
    var invite: SetupInvite.Team? = nil
    let onStart: () -> Void
    let onSignIn: () -> Void
    let onTeamCode: () -> Void

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var progress = Self.played ? 1.0 : 0
    @State private var settled = Self.played
    /// Once a launch: coming back from the birthday doesn't play it again.
    private static var played = false

    var body: some View {
        Group {
            if typeSize.isAccessibilitySize {
                ScrollView {
                    VStack(alignment: .leading, spacing: Space.xl) {
                        brand.frame(maxWidth: .infinity)
                        words
                        buttons
                    }
                    .padding(.horizontal, Layout.page)
                    .padding(.vertical, Space.xl)
                }
            } else {
                VStack(spacing: 0) {
                    ViewThatFits(in: .vertical) {
                        page(small: false)
                        page(small: true)
                        ScrollView { page(small: true) }.scrollIndicators(.hidden)
                    }
                    buttons
                        .padding(.horizontal, Layout.page)
                        .padding(.bottom, Layout.actionBottom)
                }
                .overlayPreferenceValue(LivingAnchors.self) { places in
                    if !settled {
                        GeometryReader { box in
                            if let logo = places[-1] {
                                LogoDots(progress: progress, logo: box[logo], days: (0..<7).compactMap { places[$0].map { box[$0] } })
                            }
                        }
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                    }
                }
            }
        }
        .appScreen(.hero)
        .onAppear(perform: settle)
    }

    private func settle() {
        guard !settled else { return }
        Self.played = true
        guard !reduceMotion, !typeSize.isAccessibilitySize else {
            progress = 1
            settled = true
            return
        }
        withAnimation(.easeInOut(duration: 0.7)) { progress = 1 } completion: { settled = true }
    }

    /// `small`: a short phone gets the shorter week, never one cut off by the button.
    private func page(small: Bool) -> some View {
        VStack(alignment: .leading, spacing: small ? Space.l : Space.xl) {
            brand.frame(maxWidth: .infinity).padding(.top, small ? Space.m : Space.xl)
            Spacer(minLength: 0)
            words
            LivingWeekView(days: LivingDay.week(LivingWeek()), language: SportLanguage.of(nil), sport: nil, small: small, emptyDots: settled ? 1 : 0)
                // Nothing to fill in here yet: a tap on the week means "let's go".
                .contentShape(Rectangle())
                .onTapGesture(perform: onStart)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Your next seven days, still empty")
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
                .anchorPreference(key: LivingAnchors.self, value: .bounds) { [-1: $0] }
                .accessibilityHidden(true)
            Text(verbatim: "ATHLE")
                .font(.system(size: 24, weight: .semibold))
                .tracking(6)
                .foregroundStyle(AppTheme.ink)
                .accessibilityAddTraits(.isHeader)
        }
    }

    @ViewBuilder
    private var words: some View {
        if let invite {
            VStack(alignment: .leading, spacing: Space.xs) {
                Text("Join your team.")
                    .scaledFont(size: 30, weight: .semibold, relativeTo: .largeTitle)
                    .foregroundStyle(AppTheme.ink)
                Text(verbatim: invite.name ?? invite.code).font(.title3).foregroundStyle(AppTheme.ink)
                Text("Your coach invited you.").font(.body).foregroundStyle(AppTheme.secondaryText)
            }
            .fixedSize(horizontal: false, vertical: true)
        } else {
            Headline([.strong("Your week comes first."), .soft(" Training fits around it.")])
        }
    }

    private var buttons: some View {
        VStack(spacing: Space.xs) {
            Button("Get started", action: onStart)
                .buttonStyle(.primary)
                .accessibilityIdentifier("welcome.start")
            QuietLink("I already have an account", action: onSignIn)
            if invite == nil { QuietLink("I have a team code", action: onTeamCode) }
        }
    }
}

/// The two chevrons of the logo as dots, each on its way to the day below it: the left of the A becomes today, the right the
/// last of the seven days.
private struct LogoDots: View, Animatable {
    var progress: Double
    let logo: CGRect
    let days: [CGRect]

    nonisolated var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    var body: some View {
        Canvas { context, _ in
            guard days.count == 7 else { return }
            for (rank, dot) in Self.dots.enumerated() {
                let day = rank * 7 / Self.dots.count
                // The mark fills about half of the icon.
                let from = CGPoint(x: logo.midX + (dot.x - 62) / 124 * logo.width * 0.56, y: logo.midY + (dot.y - 50) / 124 * logo.width * 0.56)
                let to = CGPoint(x: days[day].midX, y: days[day].midY)
                let start = Double(day) * 0.04
                let part = min(max((progress - start) / (1 - 0.24), 0), 1)
                let at = CGPoint(x: from.x + (to.x - from.x) * part, y: from.y + (to.y - from.y) * part * part)
                let size = 2.0 + 2.0 * part
                context.fill(Path(ellipseIn: CGRect(x: at.x - size / 2, y: at.y - size / 2, width: size, height: size)), with: .color(AppTheme.mutedText))
            }
        }
    }

    /// Left to right, on a grid inside the logo's own shapes (`website/src/assets/logo/athle.svg`).
    private static let dots: [CGPoint] = {
        func shape(_ points: [(Double, Double)]) -> Path {
            var path = Path()
            path.addLines(points.map { CGPoint(x: $0.0, y: $0.1) })
            path.closeSubpath()
            return path
        }
        let outer = shape([(0, 100), (62, 0), (124, 100), (113.41, 100), (62, 17.08), (10.59, 100)])
        let inner = shape([(24.71, 100), (62, 39.85), (99.29, 100), (88.70, 100), (62, 56.93), (35.30, 100)])
        var out: [CGPoint] = []
        for x in stride(from: 2.0, through: 122, by: 6) {
            for y in stride(from: 2.0, through: 98, by: 6) {
                let point = CGPoint(x: x, y: y)
                if outer.contains(point) || inner.contains(point) { out.append(point) }
            }
        }
        return out
    }()
}
#endif
