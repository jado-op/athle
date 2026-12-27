import SwiftUI

/// §9 job 2 — how an exercise looks: a 3D athlete in the movement's key
/// positions (a sit-up lying down, then sitting up), with the equipment in
/// hand and the bench or bar or bike it uses. The figure is never tinted: the
/// muscles it works show on the twin figure under it ("Muscles worked"). The positions are pictures that cross-fade into each
/// other; the movement between them is never played.
///
/// The maths lives in RigEngine.swift, the drawing in RigToonScene.swift and
/// RigToonRenderer.swift (the Watch: RigShapes.swift). Engine and shapes mirror content/src/rig3d.js and rigDraw.js, which the content tests
/// check for feet on the floor, joints in range and nothing through the floor.
public struct RigPoseView: View {
    private let pattern: PosePatternInfo
    private let muscles: [String: Double]
    private let animated: Bool
    /// Library and "How to do it": name the position under the figure, and a tap
    /// steps to the next one and holds it. The live workout keeps the figure quiet.
    private let detailed: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Which of the stills is showing.
    @State private var shown = 0
    /// Bumped by a tap: restarts the cycle so the chosen position holds.
    @State private var holdToken = 0

    /// How long each position stays, fade included, and the fade itself.
    private static let stepSeconds = 1.5
    private static let fadeSeconds = 0.5
    /// After a tap, the chosen position stays this long before the cycle goes on.
    private static let tapHoldSeconds = 5.0

    public init(pattern: PosePatternInfo, muscles: [String: Double] = [:], animated: Bool = true, detailed: Bool = false) {
        self.pattern = pattern
        self.muscles = muscles
        self.animated = animated
        self.detailed = detailed
    }

    /// The word for each position: a rep starts, (passes a middle,) and turns at its far end;
    /// a cyclic movement (running, rowing) has no start or end, so it gets none.
    static func phaseWords(count: Int, loops: Bool) -> [String] {
        guard !loops, count > 1 else { return [] }
        if count == 2 { return ["Start", "End of the rep"] }
        return ["Start"] + Array(repeating: "Middle", count: count - 2) + ["End of the rep"]
    }

    public var body: some View {
        let playback = RigPlaybackCache.playback(for: pattern)
        let stills = animated ? playback.stills : [RigFraming.thumbIndex(for: playback)]
        let words = Self.phaseWords(count: stills.count, loops: pattern.loops)
        if reduceMotion && stills.count > 1 {
            // Reduce Motion: every position at once, side by side, nothing moves.
            HStack(spacing: Space.xs) {
                ForEach(Array(stills.enumerated()), id: \.offset) { entry in
                    VStack(spacing: Space.xs) {
                        picture(entry.element, playback: playback)
                        if detailed, entry.offset < words.count { phaseLabel(words[entry.offset]) }
                    }
                }
            }
            .accessibilityHidden(true)
        } else {
            let visible = shown < stills.count ? shown : 0
            VStack(spacing: Space.xs) {
                ZStack {
                    ForEach(Array(stills.enumerated()), id: \.offset) { entry in
                        picture(entry.element, playback: playback)
                            .opacity(entry.offset == visible ? 1 : 0)
                    }
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    guard detailed, stills.count > 1 else { return }
                    withAnimation(.easeInOut(duration: Self.fadeSeconds)) { shown = (visible + 1) % stills.count }
                    holdToken += 1
                }
                // B005: the quiet figure (live workout) must not swallow the card's tap.
                .allowsHitTesting(detailed)
                if detailed && stills.count > 1 {
                    HStack(spacing: Space.xs) {
                        HStack(spacing: Space.xxs) {
                            ForEach(0..<stills.count, id: \.self) { i in
                                Capsule()
                                    .fill(AppTheme.ink.opacity(i == visible ? 0.9 : 0.25))
                                    .frame(width: i == visible ? 14 : 5, height: 5)
                            }
                        }
                        if visible < words.count { phaseLabel(words[visible]) }
                    }
                    .animation(.easeInOut(duration: Self.fadeSeconds), value: visible)
                }
            }
            .accessibilityHidden(true) // decorative alongside the item's own text
            .modifier(StepHaptic(trigger: holdToken))
            .task(id: "\(pattern.id)-\(stills.count)-\(holdToken)") {
                if holdToken == 0 { shown = 0 }
                let count = stills.count
                guard count > 1 else { return }
                if holdToken > 0 {
                    do { try await Task.sleep(nanoseconds: UInt64(Self.tapHoldSeconds * 1_000_000_000)) } catch { return }
                }
                for _ in 0..<200_000 {
                    do {
                        try await Task.sleep(nanoseconds: UInt64(Self.stepSeconds * 1_000_000_000))
                    } catch {
                        return
                    }
                    withAnimation(.easeInOut(duration: Self.fadeSeconds)) { shown = (shown + 1) % count }
                }
            }
        }
    }

    private func picture(_ keyframe: Int, playback: RigPlayback) -> some View {
        RigPicture(pattern: pattern, playback: playback, keyframe: keyframe)
    }

    private func phaseLabel(_ word: String) -> some View {
        Text(word)
            .scaledFont(size: 13, weight: .medium, relativeTo: .footnote)
            .foregroundStyle(AppTheme.secondaryText)
            .lineLimit(1)
            .contentTransition(.opacity)
    }
}

/// A light pick felt when a tap steps to the next position (phone only).
private struct StepHaptic: ViewModifier {
    let trigger: Int
    func body(content: Content) -> some View {
        #if os(iOS) && !APP_EXTENSION
        content.sensoryFeedback(Haptics.pick, trigger: trigger)
        #else
        content
        #endif
    }
}

/// A still frame for list thumbnails — the pattern's most telling keyframe.
struct RigStillView: View {
    let pattern: PosePatternInfo

    var body: some View {
        let playback = RigPlaybackCache.playback(for: pattern)
        RigPicture(pattern: pattern, playback: playback, keyframe: RigFraming.thumbIndex(for: playback))
            .accessibilityHidden(true)
    }
}

/// One position as a picture: solid parts with a depth buffer, drawn flat
/// (RigToonRenderer). The Watch, and a device without Metal, paint the shapes.
struct RigPicture: View {
    let pattern: PosePatternInfo
    let playback: RigPlayback
    let keyframe: Int

    var body: some View {
        #if canImport(SceneKit) && !os(watchOS)
        if RigToonRenderer.shared.works {
            RigToonPicture(pattern: pattern, keyframe: keyframe, frame: RigFraming.bounds(for: playback, keyframe: keyframe))
        } else {
            RigPaintedPicture(playback: playback, keyframe: keyframe)
        }
        #else
        RigPaintedPicture(playback: playback, keyframe: keyframe)
        #endif
    }
}

/// The painted shapes (RigShapes), far to near.
private struct RigPaintedPicture: View {
    let playback: RigPlayback
    let keyframe: Int
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        // The figure stays plain: the worked muscles show on the twin figure under it ("Muscles worked").
        let palette = RigPalette.forScheme(colorScheme)
        let skeleton = playback.still(keyframe)
        let frame = RigFraming.bounds(for: playback, keyframe: keyframe)
        Canvas { context, size in
            RigCanvas.draw(RigShapes.scene(skeleton, playback: playback, glow: [:], palette: palette, scheme: colorScheme), in: &context,
                           size: size, frame: frame, ground: playback.info.fixture?.kind != "water" ? Color(hex: palette.ground) : nil)
        }
        .clipped() // water and backdrops are drawn wider than the view
    }
}

enum RigCanvas {
    static func draw(_ shapes: [RigShape], in context: inout GraphicsContext, size: CGSize, frame: CGRect, ground: Color?) {
        let scale = min(size.width / frame.width, size.height / frame.height)
        let offsetX = (size.width - frame.width * scale) / 2 - frame.minX * scale
        let offsetY = (size.height - frame.height * scale) / 2 - frame.minY * scale
        let transform = CGAffineTransform(translationX: offsetX, y: offsetY).scaledBy(x: scale, y: scale)
        if let ground {
            var line = Path()
            line.move(to: CGPoint(x: frame.minX, y: 0))
            line.addLine(to: CGPoint(x: frame.maxX, y: 0))
            context.stroke(line.applying(transform), with: .color(ground), lineWidth: 1.2)
        }
        for shape in shapes where shape.points.count >= 2 {
            var path = Path()
            path.addLines(shape.points)
            path.closeSubpath()
            let transformed = path.applying(transform)
            if let width = shape.stroke {
                context.stroke(transformed, with: .color(shape.color.opacity(shape.opacity)), lineWidth: width * scale * 0.5)
            } else {
                context.fill(transformed, with: .color(shape.color.opacity(shape.opacity)))
            }
        }
    }
}

/// Which body region a muscle glows on.
enum RigMuscleRegion: String {
    case thighFront, thighBack, thigh, shinFront, shinBack, chest, abs, upperBack, lowerBack, glutes
    case shoulderCap, upperArmFront, upperArmBack, forearm, neck, foot

    static func region(for muscleRegion: MuscleRegion, slug: String) -> RigMuscleRegion {
        switch slug {
        case "biceps-brachii", "brachialis": return .upperArmFront
        case "triceps-brachii": return .upperArmBack
        case "tibialis-anterior", "peroneals": return .shinFront
        case "gastrocnemius", "soleus": return .shinBack
        case "pectoralis-major", "pectoralis-minor", "serratus-anterior": return .chest
        case "iliopsoas", "tensor-fasciae-latae", "sartorius": return .thighFront
        case "adductors": return .thigh
        default: break
        }
        switch muscleRegion {
        case .neck: return .neck
        case .shoulder: return .shoulderCap
        case .upperBack: return .upperBack
        case .chest: return .chest
        case .lowerBack: return .lowerBack
        case .arm: return .upperArmFront
        case .forearm: return .forearm
        case .trunk: return .abs
        case .hip: return .glutes
        case .quadriceps: return .thighFront
        case .hamstrings: return .thighBack
        case .calf: return .shinBack
        case .foot: return .foot
        }
    }

    /// Region key → strongest role opacity for an item's muscles.
    static func glow(for muscles: [String: Double]) -> [String: Double] {
        var out: [String: Double] = [:]
        for (slug, weight) in muscles {
            guard let info = musclesBySlug[slug] else { continue }
            let key = region(for: info.region, slug: slug).rawValue
            out[key] = max(out[key] ?? 0, MuscleRole(weight: weight).opacity)
        }
        return out
    }
}

#Preview("Back squat") {
    if let pattern = posePatternsBySlug["back-squat"] {
        RigPoseView(pattern: pattern, muscles: ["rectus-femoris": 1, "gluteus-maximus": 1])
            .frame(height: 280)
            .padding()
    }
}

#Preview("Slap shot") {
    if let pattern = posePatternsBySlug["hockey-slap-shot"] {
        RigPoseView(pattern: pattern).frame(height: 280).padding()
    }
}
