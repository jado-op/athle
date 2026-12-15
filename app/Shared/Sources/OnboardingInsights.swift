import SwiftUI

// The picture pages between the setup questions (owner, 2026-12-15, after Cal AI's chart and Apple Health pages).
// Cal AI shows outcomes ("2× more", "80 % of users"); ATHLE shows only how the plan works and the athlete's own
// dates — no promise, no population number (product rules: no claim without a source, never population values
// about the athlete).

/// "Your season, planned": the athlete's own season dates as phases, the plan's training load across them
/// (build before, keep it short in season, recover after — the engine's own phase rules), against a flat line
/// for the same plan all year. Shapes only, no numbers: it shows how the plan is built, not a result.
struct SeasonPlanChart: View {
    let start: Date
    let end: Date
    var today: Date = .now

    private struct Phase: Identifiable {
        let id: Int
        let name: String
        let from: Double
        let to: Double
        let load: Double
    }

    private var phases: [Phase] {
        let day = 86_400.0
        let t0 = today.timeIntervalSince1970
        let s = max(start.timeIntervalSince1970, t0)
        let e = max(end.timeIntervalSince1970, s + 7 * day)
        let pre = max(t0, s - 56 * day)
        let tail = e + 28 * day
        let span = max(tail - t0, day)
        func x(_ t: Double) -> Double { (t - t0) / span }
        let all = [
            Phase(id: 0, name: "Build", from: 0, to: x(pre), load: 0.86),
            Phase(id: 1, name: "Prepare", from: x(pre), to: x(s), load: 0.72),
            Phase(id: 2, name: "Season", from: x(s), to: x(e), load: 0.42),
            Phase(id: 3, name: "Recover", from: x(e), to: 1, load: 0.2),
        ]
        return all.filter { $0.to - $0.from > 0.04 }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            Text("Your training load")
                .scaledFont(size: 20, weight: .medium, relativeTo: .title3)
                .foregroundStyle(AppTheme.ink)
            chart
                .frame(height: 170)
            // Each phase's name under its middle.
            GeometryReader { proxy in
                ForEach(phases.filter { $0.to - $0.from > 0.14 }) { phase in
                    Text(phase.name)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(AppTheme.secondaryText)
                        .lineLimit(1)
                        .fixedSize()
                        .position(x: CGFloat(phase.from + phase.to) / 2 * proxy.size.width, y: 8)
                }
            }
            .frame(height: 16)
            HStack(spacing: Space.l) {
                legend(dashed: false, title: "ATHLE")
                legend(dashed: true, title: "Same plan all year")
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Your training load: more before the season, shorter sessions in season, lighter weeks after it. A plan that stays the same all year stays flat.")
    }

    private var chart: some View {
        Canvas { context, size in
            let w = size.width, h = size.height
            func y(_ load: Double) -> CGFloat { h - 8 - CGFloat(load) * (h - 24) }
            // Phase separators, dotted.
            for phase in phases.dropFirst() {
                var line = Path()
                line.move(to: CGPoint(x: CGFloat(phase.from) * w, y: 6))
                line.addLine(to: CGPoint(x: CGFloat(phase.from) * w, y: h - 2))
                context.stroke(line, with: .color(AppTheme.ink.opacity(0.18)), style: StrokeStyle(lineWidth: 1, dash: [2, 4]))
            }
            // Same plan all year: flat, dashed.
            var flat = Path()
            flat.move(to: CGPoint(x: 0, y: y(0.55)))
            flat.addLine(to: CGPoint(x: w, y: y(0.55)))
            context.stroke(flat, with: .color(AppTheme.ink.opacity(0.35)), style: StrokeStyle(lineWidth: 2, dash: [5, 5]))
            // ATHLE: through the middle of each phase, eased between them.
            let points = phases.map { CGPoint(x: CGFloat($0.from + $0.to) / 2 * w, y: y($0.load)) }
            guard let first = points.first, let last = points.last else { return }
            var curve = Path()
            curve.move(to: CGPoint(x: 0, y: first.y))
            curve.addLine(to: first)
            for (a, b) in zip(points, points.dropFirst()) {
                let mid = (a.x + b.x) / 2
                curve.addCurve(to: b, control1: CGPoint(x: mid, y: a.y), control2: CGPoint(x: mid, y: b.y))
            }
            curve.addLine(to: CGPoint(x: w, y: last.y))
            var fill = curve
            fill.addLine(to: CGPoint(x: w, y: h))
            fill.addLine(to: CGPoint(x: 0, y: h))
            fill.closeSubpath()
            context.fill(fill, with: .linearGradient(Gradient(colors: [AppTheme.spark.opacity(0.55), AppTheme.spark.opacity(0.05)]),
                                                     startPoint: CGPoint(x: 0, y: 0), endPoint: CGPoint(x: 0, y: h)))
            context.stroke(curve, with: .color(AppTheme.ink), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
            // Today, at the start of the line.
            let dot = CGRect(x: -1, y: first.y - 7, width: 14, height: 14)
            context.fill(Path(ellipseIn: dot), with: .color(AppTheme.tile))
            context.stroke(Path(ellipseIn: dot), with: .color(AppTheme.ink), lineWidth: 2.5)
            // Baseline.
            var base = Path()
            base.move(to: CGPoint(x: 0, y: h - 1))
            base.addLine(to: CGPoint(x: w, y: h - 1))
            context.stroke(base, with: .color(AppTheme.ink.opacity(0.6)), lineWidth: 1)
        }
    }

    private func legend(dashed: Bool, title: String) -> some View {
        HStack(spacing: Space.xs) {
            Capsule()
                .stroke(AppTheme.ink.opacity(dashed ? 0.4 : 1), style: StrokeStyle(lineWidth: 2.5, dash: dashed ? [4, 3] : []))
                .frame(width: 22, height: 2)
            Text(title)
                .font(.caption)
                .foregroundStyle(AppTheme.secondaryText)
        }
    }
}

/// "What moves your plan": the things ATHLE reads each morning, wired into one card, today's plan.
struct PlanInputsGraphic: View {
    private let inputs: [(symbol: String, title: String)] = [
        ("moon", "Sleep"), ("heart", "Recovery"), ("sportscourt", "Practice"),
        ("trophy", "Games"), ("face.smiling", "How you feel"), ("bandage", "Pain"),
    ]
    private let chip: CGFloat = 36
    private let gap: CGFloat = 10

    var body: some View {
        let height = CGFloat(inputs.count) * chip + CGFloat(inputs.count - 1) * gap
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: gap) {
                ForEach(inputs, id: \.title) { input in
                    Label(input.title, systemImage: input.symbol)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(AppTheme.ink)
                        .lineLimit(1)
                        .padding(.horizontal, Space.s)
                        .frame(height: chip)
                        .background(AppTheme.glass, in: Capsule())
                        .overlay { Capsule().strokeBorder(AppTheme.glassEdge, lineWidth: 1) }
                }
            }
            .fixedSize()
            Canvas { context, size in
                let target = CGPoint(x: size.width, y: size.height / 2)
                for index in inputs.indices {
                    let y = CGFloat(index) * (chip + gap) + chip / 2
                    var path = Path()
                    path.move(to: CGPoint(x: 4, y: y))
                    path.addCurve(to: target, control1: CGPoint(x: size.width * 0.55, y: y),
                                  control2: CGPoint(x: size.width * 0.45, y: target.y))
                    context.stroke(path, with: .color(AppTheme.ink.opacity(0.3)), style: StrokeStyle(lineWidth: 1.5, dash: [2, 4]))
                }
            }
            .frame(minWidth: 28, maxWidth: 70)
            .frame(height: height)
            VStack(alignment: .leading, spacing: Space.xs) {
                Image(systemName: "checkmark")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(AppTheme.ink)
                    .frame(width: 26, height: 26)
                    .background(AppTheme.spark, in: Circle())
                Text("Today's plan")
                    .font(.headline)
                    .foregroundStyle(AppTheme.ink)
                Text("decided each morning")
                    .font(.caption)
                    .foregroundStyle(AppTheme.secondaryText)
            }
            .padding(Space.m)
            .frame(width: 118, alignment: .leading)
            .background(AppTheme.tile, in: RoundedRectangle(cornerRadius: Radius.tile, style: .continuous))
            .overlay { RoundedRectangle(cornerRadius: Radius.tile, style: .continuous).strokeBorder(AppTheme.glassEdge, lineWidth: 1) }
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Sleep, recovery, practice, games, how you feel and pain decide today's plan.")
    }
}

/// The device page's picture: a watch, band or ring writes into Apple Health, ATHLE reads it.
struct HealthFlowGraphic: View {
    var body: some View {
        HStack(spacing: Space.s) {
            appTile {
                Image(systemName: "applewatch")
                    .font(.system(size: 30, weight: .light))
                    .foregroundStyle(AppTheme.ink)
            }
            arrow
            appTile {
                Image(systemName: "heart.fill")
                    .font(.system(size: 30))
                    .foregroundStyle(LinearGradient(colors: [Color(red: 1, green: 0.42, blue: 0.5), Color(red: 1, green: 0.2, blue: 0.35)],
                                                    startPoint: .top, endPoint: .bottom))
            }
            arrow
            appTile {
                Image(AppLogo.assetName)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            }
        }
        .frame(maxWidth: .infinity)
        .overlay(alignment: .bottom) {
            HStack(spacing: Space.xs) {
                ForEach(["Sleep", "Heart", "Workouts"], id: \.self) { item in
                    Text(item)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(AppTheme.ink)
                        .padding(.horizontal, Space.s)
                        .padding(.vertical, 6)
                        .background(AppTheme.glass, in: Capsule())
                        .overlay { Capsule().strokeBorder(AppTheme.glassEdge, lineWidth: 1) }
                }
            }
            .offset(y: 46)
        }
        .padding(.bottom, 46)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Your watch writes sleep, heart and workouts to Apple Health, and ATHLE reads them.")
    }

    private var arrow: some View {
        Image(systemName: "arrow.right")
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(AppTheme.secondaryText)
            .accessibilityHidden(true)
    }

    private func appTile<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        content()
            .frame(width: 72, height: 72)
            .background(AppTheme.tile, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay { RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(AppTheme.glassEdge, lineWidth: 1) }
            .shadow(color: AppTheme.ink.opacity(0.08), radius: 10, y: 4)
    }
}

/// One line with a check puck, for the picture pages' short lists.
struct OnboardingCheckLine: View {
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: Space.s) {
            CheckPuck(on: true, size: 20)
                .padding(.top, 1)
            Text(text)
                .font(.body)
                .foregroundStyle(AppTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }
}

/// "Built for your sport": the sport's own symbol, big, with what that means for the plan.
struct SportFitGraphic: View {
    let sportSlug: String
    let sportName: String
    let positionName: String?

    var body: some View {
        VStack(spacing: Space.xl) {
            ZStack {
                Circle()
                    .fill(AppTheme.spark.opacity(0.35))
                    .frame(width: 170, height: 170)
                    .blur(radius: 30)
                Image(systemName: SportIcon.name(for: sportSlug))
                    .font(.system(size: 64, weight: .light))
                    .foregroundStyle(AppTheme.ink)
                    .frame(width: 132, height: 132)
                    .background(AppTheme.tile, in: Circle())
                    .overlay { Circle().strokeBorder(AppTheme.glassEdge, lineWidth: 1) }
                    .shadow(color: AppTheme.ink.opacity(0.08), radius: 16, y: 8)
            }
            .frame(maxWidth: .infinity)
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Space.m) {
                OnboardingCheckLine(text: tr("Drills from \(sportName) only, never another sport's"))
                if let positionName {
                    OnboardingCheckLine(text: tr("Work for your position: \(positionName)"))
                }
                OnboardingCheckLine(text: "Gym days placed around practice and games")
                OnboardingCheckLine(text: tr("Strength, speed and conditioning for what \(sportName) asks of you"))
            }
        }
    }
}

/// "Your twin learns you": the halftone body and when the twin knows what — honest about the days it needs.
struct TwinTimelineGraphic: View {
    private let steps: [(when: String, what: String)] = [
        ("Today", "Your sleep from Apple Health, if you connect it"),
        ("First week", "How you usually feel in the morning"),
        ("About two weeks", "Your usual sleep and heart, then your Recovery score"),
        ("A month and more", "Patterns: what goes with your best games"),
    ]

    var body: some View {
        HStack(alignment: .center, spacing: Space.m) {
            TrainingBodyView(brightness: [:], showsLabels: false, facing: .front, heat: [:])
                .frame(width: 104, height: 250)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                    HStack(alignment: .top, spacing: Space.s) {
                        VStack(spacing: 0) {
                            Circle()
                                .fill(index == 0 ? AppTheme.spark : AppTheme.tile)
                                .overlay { Circle().strokeBorder(AppTheme.ink.opacity(index == 0 ? 0.9 : 0.35), lineWidth: 1.5) }
                                .frame(width: 12, height: 12)
                                .padding(.top, 3)
                            if index < steps.count - 1 {
                                Rectangle()
                                    .fill(AppTheme.ink.opacity(0.18))
                                    .frame(width: 1.5)
                                    .frame(maxHeight: .infinity)
                            }
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(step.when)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(AppTheme.ink)
                            Text(step.what)
                                .font(.footnote)
                                .foregroundStyle(AppTheme.secondaryText)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(.bottom, Space.m)
                    }
                }
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// Campus's four areas as small aura tiles.
struct CampusAreasGraphic: View {
    private func tone(_ area: GrowArea) -> AuraTone {
        switch area {
        case .nutrition: .training
        case .recovery: .body
        case .mental: .mind
        case .training: .game
        }
    }

    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: Space.s), GridItem(.flexible(), spacing: Space.s)], spacing: Space.s) {
            ForEach(GrowArea.allCases, id: \.self) { area in
                AuraCard(tone(area), focus: .topTrailing, radius: 120, padding: Layout.tile) {
                    VStack(alignment: .leading, spacing: Space.xs) {
                        Image(systemName: area.symbol)
                            .font(.system(size: 22, weight: .light))
                            .foregroundStyle(AppTheme.ink)
                        Spacer(minLength: Space.s)
                        Text(area.title)
                            .font(.headline)
                            .foregroundStyle(AppTheme.ink)
                        Text(area.line)
                            .font(.caption)
                            .foregroundStyle(AppTheme.secondaryText)
                            .lineLimit(2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, minHeight: 116, alignment: .leading)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// The morning reminder as it will look on the Lock Screen.
struct ReminderPreview: View {
    let time: String

    var body: some View {
        VStack(spacing: Space.m) {
            Text(verbatim: time)
                .font(.system(size: 64, weight: .thin))
                .monospacedDigit()
                .foregroundStyle(AppTheme.ink)
            HStack(alignment: .top, spacing: Space.s) {
                Image(AppLogo.assetName)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 38, height: 38)
                    .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    HStack {
                        Text(verbatim: "ATHLE")
                            .font(.subheadline.weight(.semibold))
                        Spacer()
                        Text("now")
                            .font(.caption)
                            .foregroundStyle(AppTheme.secondaryText)
                    }
                    Text("Good morning. How did you sleep? Your check-in takes 30 seconds.")
                        .font(.subheadline)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .foregroundStyle(AppTheme.ink)
            }
            .padding(Space.m)
            .background(AppTheme.glass, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay { RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(AppTheme.glassEdge, lineWidth: 1) }
            .shadow(color: AppTheme.ink.opacity(0.08), radius: 14, y: 6)
        }
        .accessibilityElement(children: .combine)
    }
}

/// "Your data stays yours": a shield and the three promises the app keeps.
struct PrivacyGraphic: View {
    var body: some View {
        VStack(spacing: Space.xl) {
            Image(systemName: "lock.shield")
                .font(.system(size: 58, weight: .light))
                .foregroundStyle(AppTheme.ink)
                .frame(width: 128, height: 128)
                .background(AppTheme.tile, in: Circle())
                .overlay { Circle().strokeBorder(AppTheme.glassEdge, lineWidth: 1) }
                .shadow(color: AppTheme.ink.opacity(0.08), radius: 16, y: 8)
                .frame(maxWidth: .infinity)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Space.m) {
                OnboardingCheckLine(text: "Health data stays on your phone")
                OnboardingCheckLine(text: "Your twin and your answers: only you see them")
                OnboardingCheckLine(text: "A coach sees only what you agree to")
                OnboardingCheckLine(text: "No ads. Nothing is ever sold")
            }
        }
    }
}
