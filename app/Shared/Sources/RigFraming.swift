import SwiftUI

/// The camera box for each picture of a pattern (its stills and its
/// thumbnail). One box around all of them, so nothing jumps or zooms when one
/// fades into the next — except a movement that travels with nothing standing
/// on the ground (a long jump): there each picture is centred on the athlete,
/// at the same scale, so the body stays large.
@MainActor
enum RigFraming {
    private static var cache: [String: [Int: CGRect]] = [:]

    /// The keyframe list thumbnails show.
    static func thumbIndex(for playback: RigPlayback) -> Int {
        min(max(playback.info.thumb, 0), playback.info.keyframes.count - 1)
    }

    static func bounds(for playback: RigPlayback, keyframe: Int) -> CGRect {
        let all = boxes(for: playback)
        return all[keyframe] ?? all[thumbIndex(for: playback)] ?? CGRect(x: -50, y: -100, width: 100, height: 104)
    }

    private static func boxes(for playback: RigPlayback) -> [Int: CGRect] {
        if let hit = cache[playback.info.id] { return hit }
        var minX = Double.infinity, maxX = -Double.infinity, minY = Double.infinity, maxY = -Double.infinity
        let palette = RigPalette.forScheme(.light)
        var keyframes = playback.stills
        let thumb = thumbIndex(for: playback)
        if !keyframes.contains(thumb) { keyframes.append(thumb) }
        var spans: [Int: (low: Double, high: Double)] = [:]
        let reach = 24.0
        for keyframe in keyframes {
            var low = Double.infinity, high = -Double.infinity
            let s = playback.still(keyframe)
            let scene = RigShapes.scene(s, playback: playback, glow: [:], palette: palette)
            for shape in scene where shape.depth > -1e5 && !shape.isBall {
                for p in shape.points {
                    low = min(low, p.x); high = max(high, p.x); minY = min(minY, p.y); maxY = max(maxY, p.y)
                }
            }
            // A ball in or near the hands belongs to the picture; one flying off doesn't shrink the athlete.
            for shape in scene where shape.isBall {
                guard shape.points.allSatisfy({ $0.x > low - reach && $0.x < high + reach && $0.y > minY - reach && $0.y < maxY + reach }) else { continue }
                for p in shape.points {
                    low = min(low, p.x); high = max(high, p.x); minY = min(minY, p.y); maxY = max(maxY, p.y)
                }
            }
            spans[keyframe] = (low, high)
            minX = min(minX, low); maxX = max(maxX, high)
        }
        let pad = 4.0
        let top = minY - pad, height = max(maxY, 2) - minY + pad * 2
        let widest = spans.values.map { $0.high - $0.low }.max() ?? 0
        let centres = spans.values.map { ($0.low + $0.high) / 2 }
        let drift = (centres.max() ?? 0) - (centres.min() ?? 0)
        let travels = playback.info.fixture == nil && playback.info.cast == nil && drift > widest * 0.5
        var boxes: [Int: CGRect] = [:]
        for (keyframe, span) in spans {
            boxes[keyframe] = travels
                ? CGRect(x: (span.low + span.high) / 2 - widest / 2 - pad, y: top, width: widest + pad * 2, height: height)
                : CGRect(x: minX - pad, y: top, width: maxX - minX + pad * 2, height: height)
        }
        cache[playback.info.id] = boxes
        return boxes
    }
}
