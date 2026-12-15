#if canImport(SceneKit) && !os(watchOS)
import CoreGraphics
import SwiftUI

/// One still at one size, drawn in the background and kept, so lists scroll
/// and positions fade without drawing anything again.
struct RigToonRequest: Hashable, Sendable {
    let pattern: PosePatternInfo
    let keyframe: Int
    let frame: CGRect
    /// Pixels.
    let width: Int
    let height: Int
    let dark: Bool

    // The pattern's own data is compared, so a downloaded fix is drawn anew; the hash stays cheap.
    func hash(into hasher: inout Hasher) {
        hasher.combine(pattern.id)
        hasher.combine(keyframe)
        hasher.combine(width)
        hasher.combine(height)
        hasher.combine(dark)
    }
}

/// The pictures drawn so far. Readable from anywhere (NSCache is thread-safe).
final class RigToonCache: @unchecked Sendable {
    static let shared = RigToonCache()

    private final class Key: NSObject {
        let request: RigToonRequest
        init(_ request: RigToonRequest) { self.request = request }
        override var hash: Int { request.hashValue }
        override func isEqual(_ object: Any?) -> Bool { (object as? Key)?.request == request }
    }
    private final class Entry { let image: CGImage; init(_ image: CGImage) { self.image = image } }

    private let images = NSCache<Key, Entry>()

    private init() { images.totalCostLimit = 64 * 1024 * 1024 }

    func image(_ request: RigToonRequest) -> CGImage? { images.object(forKey: Key(request))?.image }
    func keep(_ image: CGImage, for request: RigToonRequest) {
        images.setObject(Entry(image), forKey: Key(request), cost: image.bytesPerRow * image.height)
    }
}

/// Draws one picture after the other, off the main thread.
actor RigToonArtist {
    static let shared = RigToonArtist()

    /// Its own playbacks: the views' ones belong to the main thread.
    private var playbacks: [String: RigPlayback] = [:]

    func draw(_ request: RigToonRequest) -> CGImage? {
        // A row scrolled away before its turn.
        if Task.isCancelled { return nil }
        if let hit = RigToonCache.shared.image(request) { return hit }
        let playback: RigPlayback
        if let known = playbacks[request.pattern.id], known.info == request.pattern { playback = known } else {
            playback = RigPlayback(request.pattern)
            playbacks[request.pattern.id] = playback
        }
        let image = autoreleasepool {
            RigToonRenderer.shared.image(playback.still(request.keyframe), playback: playback, frame: request.frame,
                                         width: request.width, height: request.height, scheme: request.dark ? .dark : .light)
        }
        if let image { RigToonCache.shared.keep(image, for: request) }
        return image
    }
}

/// Shows a still once it is drawn; until then the space stays empty.
struct RigToonPicture: View {
    let pattern: PosePatternInfo
    let keyframe: Int
    let frame: CGRect
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.displayScale) private var displayScale
    @State private var drawn: (request: RigToonRequest, image: CGImage)?

    var body: some View {
        GeometryReader { space in
            let request = RigToonRequest(pattern: pattern, keyframe: keyframe, frame: frame,
                                         width: Int((space.size.width * displayScale).rounded()), height: Int((space.size.height * displayScale).rounded()),
                                         dark: colorScheme == .dark)
            ZStack {
                if let image = RigToonCache.shared.image(request) ?? picture(for: request) {
                    Image(decorative: image, scale: displayScale)
                        .resizable()
                }
            }
            .frame(width: space.size.width, height: space.size.height)
            .task(id: request) {
                guard request.width > 0, request.height > 0 else { return }
                // Drawing fails while the app is in the background: try again a little later.
                for attempt in 0..<5 {
                    if let image = await RigToonArtist.shared.draw(request) {
                        drawn = (request, image)
                        return
                    }
                    if Task.isCancelled { return }
                    try? await Task.sleep(nanoseconds: UInt64(attempt + 1) * 300_000_000)
                }
            }
        }
    }

    /// The last picture of this still also stands in while its size or colours change.
    private func picture(for request: RigToonRequest) -> CGImage? {
        guard let drawn, drawn.request.pattern == request.pattern, drawn.request.keyframe == request.keyframe else { return nil }
        return drawn.image
    }
}
#endif
