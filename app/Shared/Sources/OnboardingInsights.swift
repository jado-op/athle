import SwiftUI

// What is left of the setup's picture pages (#40, change 2): the season, under the season dates in Me and with a new sport.
// It shows how the plan works with the athlete's own dates: no promise, no population number.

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
        SeasonOutline.parts(today: today, seasonStart: start, seasonEnd: end).enumerated().map { index, part -> Phase in
            switch part.phase {
            case .offSeason: return Phase(id: index, name: "Build", from: part.from, to: part.to, load: 0.86)
            case .preSeason: return Phase(id: index, name: "Prepare", from: part.from, to: part.to, load: 0.72)
            case .inSeason: return Phase(id: index, name: "Season", from: part.from, to: part.to, load: 0.42)
            case .postSeason: return Phase(id: index, name: "Recover", from: part.from, to: part.to, load: 0.2)
            }
        }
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
