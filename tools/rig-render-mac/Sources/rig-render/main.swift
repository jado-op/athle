import AppKit
import SwiftUI
import UniformTypeIdentifiers

// Contact sheets from content/dist/animations.json: a row a pattern, every
// keyframe in it, the ones the app shows marked with a dot.
//
//   swift run -c release rig-render --patterns slug,slug|all [--out dir] [--name file]
//     --data path     another animations.json
//     --stills        only the pictures the app shows
//     --dark          dark palette on a dark card
//     --cell 300x320  points a cell (drawn at 2x)
//     --page 20       patterns a sheet
//     --hidden 25     no pictures: lists stills whose wall, bench or net hides more than 25 % of the people

struct Options {
    var patterns = "all", out = "~/athle-renders", name = "sheet", data = "../../content/dist/animations.json"
    var stills = false, dark = false, hidden: Double?, cell = CGSize(width: 260, height: 280), page = 20
}

func fail(_ text: String) -> Never { FileHandle.standardError.write(Data((text + "\n").utf8)); exit(1) }

@MainActor
func run() {
    var o = Options()
    var args = Array(CommandLine.arguments.dropFirst())
    func next(_ flag: String) -> String { args.isEmpty ? { fail("\(flag) needs a value") }() : args.removeFirst() }
    while !args.isEmpty {
        let flag = args.removeFirst()
        switch flag {
        case "--patterns": o.patterns = next(flag)
        case "--out": o.out = next(flag)
        case "--name": o.name = next(flag)
        case "--data": o.data = next(flag)
        case "--stills": o.stills = true
        case "--dark": o.dark = true
        case "--hidden": o.hidden = Double(next(flag)) ?? 25
        case "--page": o.page = max(1, Int(next(flag)) ?? 20)
        case "--cell":
            let parts = next(flag).split(separator: "x").compactMap { Double($0) }
            if parts.count == 2 { o.cell = CGSize(width: parts[0], height: parts[1]) }
        default: fail("Unknown option \(flag)")
        }
    }
    struct Pack: Decodable { let patterns: [PosePatternInfo] }
    let url = URL(fileURLWithPath: (o.data as NSString).expandingTildeInPath)
    guard let data = try? Data(contentsOf: url) else { fail("No \(url.path) — run `npm run build` in content/ first") }
    let pack: Pack
    do { pack = try JSONDecoder().decode(Pack.self, from: data) } catch { fail("Can't read \(url.path): \(error)") }
    posePatternsBySlug = Dictionary(pack.patterns.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })

    var chosen = pack.patterns
    if o.patterns != "all" {
        chosen = o.patterns.split(separator: ",").map { slug in
            posePatternsBySlug[String(slug)] ?? { fail("No pattern called \(slug)") }()
        }
    }
    if let limit = o.hidden {
        for pattern in chosen where pattern.fixture != nil {
            let playback = RigPlaybackCache.playback(for: pattern)
            for keyframe in o.stills ? playback.stills : Array(pattern.keyframes.indices) {
                let share = hiddenShare(playback, keyframe) * 100
                if share > limit { print("\(pattern.id)\t\(keyframe)\t\(Int(share.rounded())) %\t\(pattern.fixture?.kind ?? "")\t\(pattern.view)") }
            }
        }
        return
    }
    let dir = URL(fileURLWithPath: (o.out as NSString).expandingTildeInPath)
    try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    let pages = stride(from: 0, to: chosen.count, by: o.page).map { Array(chosen[$0..<min($0 + o.page, chosen.count)]) }
    for (i, page) in pages.enumerated() {
        let file = dir.appendingPathComponent(pages.count == 1 ? "\(o.name).png" : String(format: "%@-%02d.png", o.name, i + 1))
        guard let image = sheet(page, o) else { fail("Couldn't draw \(file.lastPathComponent)") }
        guard let target = CGImageDestinationCreateWithURL(file as CFURL, UTType.png.identifier as CFString, 1, nil) else { fail("Can't write \(file.path)") }
        CGImageDestinationAddImage(target, image, nil)
        CGImageDestinationFinalize(target)
        print(file.path)
    }
}

/// How much of the people (and what they hold) the fixture covers: the same still drawn with and without it.
@MainActor
func hiddenShare(_ playback: RigPlayback, _ keyframe: Int) -> Double {
    let frame = RigFraming.bounds(for: playback, keyframe: keyframe), size = 240
    func pixels(_ fixture: Bool) -> [UInt8] {
        var out = [UInt8](repeating: 0, count: size * size * 4)
        guard let image = RigToonRenderer.shared.image(playback.still(keyframe), playback: playback, frame: frame, width: size, height: size, scheme: .light, fixture: fixture),
              let context = CGContext(data: &out, width: size, height: size, bitsPerComponent: 8, bytesPerRow: size * 4,
                                      space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return out }
        context.draw(image, in: CGRect(x: 0, y: 0, width: size, height: size))
        return out
    }
    let with = pixels(true), without = pixels(false)
    var people = 0, gone = 0
    for i in stride(from: 0, to: without.count, by: 4) where without[i + 3] > 200 {
        people += 1
        if (0..<3).contains(where: { abs(Int(with[i + $0]) - Int(without[i + $0])) > 40 }) { gone += 1 }
    }
    return people == 0 ? 0 : Double(gone) / Double(people)
}

@MainActor
func sheet(_ patterns: [PosePatternInfo], _ o: Options) -> CGImage? {
    let k = 2.0, gap = 8.0, title = 22.0
    let rows = patterns.map { pattern -> (RigPlayback, [Int]) in
        let playback = RigPlaybackCache.playback(for: pattern)
        return (playback, o.stills ? playback.stills : Array(pattern.keyframes.indices))
    }
    let columns = rows.map(\.1.count).max() ?? 1
    let width = Double(columns) * (o.cell.width + gap) + gap, height = Double(rows.count) * (o.cell.height + title + gap) + gap
    guard let context = CGContext(data: nil, width: Int(width * k), height: Int(height * k), bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
    context.scaleBy(x: k, y: k)
    context.setFillColor(CGColor(srgbRed: o.dark ? 0.05 : 1, green: o.dark ? 0.05 : 1, blue: o.dark ? 0.06 : 1, alpha: 1))
    context.fill(CGRect(x: 0, y: 0, width: width, height: height))
    let graphics = NSGraphicsContext(cgContext: context, flipped: false)
    for (r, row) in rows.enumerated() {
        let (playback, frames) = row
        let top = height - gap - Double(r) * (o.cell.height + title + gap)
        NSGraphicsContext.current = graphics
        let ink = o.dark ? NSColor.white : NSColor.black
        "\(playback.info.id)  ·  \(playback.info.name)".draw(at: CGPoint(x: gap + 2, y: top - title + 5), withAttributes: [.font: NSFont.systemFont(ofSize: 12, weight: .medium), .foregroundColor: ink])
        for (c, keyframe) in frames.enumerated() {
            let cell = CGRect(x: gap + Double(c) * (o.cell.width + gap), y: top - title - o.cell.height, width: o.cell.width, height: o.cell.height)
            context.setFillColor(o.dark ? CGColor(srgbRed: 0.13, green: 0.13, blue: 0.15, alpha: 1) : CGColor(srgbRed: 0.945, green: 0.945, blue: 0.955, alpha: 1))
            context.addPath(CGPath(roundedRect: cell, cornerWidth: 12, cornerHeight: 12, transform: nil))
            context.fillPath()
            let inner = cell.insetBy(dx: 10, dy: 10)
            let image = RigToonRenderer.shared.image(playback.still(keyframe), playback: playback, frame: RigFraming.bounds(for: playback, keyframe: keyframe),
                                                     width: Int(inner.width * k), height: Int(inner.height * k), scheme: o.dark ? .dark : .light)
            if let image { context.draw(image, in: inner) }
            let shown = playback.stills.contains(keyframe)
            "\(keyframe)\(shown ? "  ●" : "")".draw(at: CGPoint(x: cell.minX + 10, y: cell.maxY - 20), withAttributes: [.font: NSFont.systemFont(ofSize: 10), .foregroundColor: ink.withAlphaComponent(0.5)])
        }
    }
    return context.makeImage()
}

MainActor.assumeIsolated { run() }
