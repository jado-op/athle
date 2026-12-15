import SceneKit
import XCTest

/// The flat 3D figure (RigToonRenderer): every picture the app shows really
/// draws, and the depth buffer decides what lies in front.
@MainActor
final class RigToonTests: XCTestCase {
    private func pixels(_ image: CGImage) -> [UInt8] {
        var out = [UInt8](repeating: 0, count: image.width * image.height * 4)
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(data: &out, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: image.width * 4,
                                      space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return [] }
        context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        return out
    }

    func testEveryStillOfEveryPatternDraws() throws {
        try XCTSkipUnless(RigToonRenderer.shared.works, "no Metal here")
        for pattern in posePatterns {
            let playback = RigPlaybackCache.playback(for: pattern)
            for keyframe in playback.stills {
                let frame = RigFraming.bounds(for: playback, keyframe: keyframe)
                guard let image = RigToonRenderer.shared.image(playback.still(keyframe), playback: playback, frame: frame, width: 60, height: 60, scheme: .light) else {
                    XCTFail("\(pattern.id) still \(keyframe) draws nothing")
                    continue
                }
                let data = pixels(image)
                let filled = stride(from: 3, to: data.count, by: 4).filter { data[$0] > 200 }.count
                XCTAssertGreaterThan(filled, 60, "\(pattern.id) still \(keyframe) is nearly empty")
            }
        }
    }

    /// Every part is made of real numbers: nothing missing or thrown to infinity.
    func testEveryPartIsFinite() {
        let material = SCNMaterial()
        for pattern in posePatterns {
            let playback = RigPlaybackCache.playback(for: pattern)
            for keyframe in playback.stills {
                let scene = RigToonScene(playback.still(keyframe), playback: playback, palette: .forScheme(.light), scheme: .light, material: material)
                scene.root.enumerateChildNodes { node, _ in
                    guard let box = node.geometry?.boundingBox else { return }
                    for v in [box.min.x, box.min.y, box.min.z, box.max.x, box.max.y, box.max.z] {
                        XCTAssertTrue(v.isFinite, "\(pattern.id) still \(keyframe): \(node.name ?? "part")")
                    }
                }
            }
        }
    }

    /// With real depth, a wall on the camera's side covers the athlete: it belongs on the far side (water only tints).
    func testNoWallOrGearHidesTheAthlete() throws {
        try XCTSkipUnless(RigToonRenderer.shared.works, "no Metal here")
        for pattern in posePatterns where pattern.fixture != nil && pattern.fixture?.kind != "water" {
            let playback = RigPlaybackCache.playback(for: pattern)
            for keyframe in playback.stills {
                let frame = RigFraming.bounds(for: playback, keyframe: keyframe)
                func draw(_ fixture: Bool) -> [UInt8] {
                    RigToonRenderer.shared.image(playback.still(keyframe), playback: playback, frame: frame, width: 60, height: 60, scheme: .light, fixture: fixture).map(pixels) ?? []
                }
                let with = draw(true), without = draw(false)
                guard with.count == without.count, !with.isEmpty else { XCTFail("\(pattern.id) still \(keyframe) draws nothing"); continue }
                let people = stride(from: 0, to: without.count, by: 4).filter { without[$0 + 3] > 200 }
                let gone = people.filter { i in (0..<3).contains { abs(Int(with[i + $0]) - Int(without[i + $0])) > 40 } }
                XCTAssertLessThan(Double(gone.count), Double(people.count) * 0.45, "\(pattern.id) still \(keyframe): the \(pattern.fixture?.kind ?? "") hides the athlete")
            }
        }
    }

    /// A downloaded fix keeps the pattern's name: its picture must be drawn anew.
    func testAChangedPatternIsAnotherPicture() throws {
        let pattern = try XCTUnwrap(posePatternsBySlug["push-up"]), other = try XCTUnwrap(posePatternsBySlug["box-jump"])
        func request(_ p: PosePatternInfo, dark: Bool = false) -> RigToonRequest {
            RigToonRequest(pattern: p, keyframe: 0, frame: CGRect(x: 0, y: 0, width: 10, height: 10), width: 10, height: 10, dark: dark)
        }
        XCTAssertEqual(request(pattern), request(pattern))
        XCTAssertNotEqual(request(pattern), request(other))
        XCTAssertNotEqual(request(pattern), request(pattern, dark: true))
    }
}
