#if canImport(SceneKit) && !os(watchOS)
import Foundation
import SceneKit

/// What the athlete stands on, hangs from, sits in or runs at — every fixture
/// of RigShapes.fixtureShapes as a solid body.
extension RigToonScene {
    mutating func addFixture(_ s: RigSkeleton, _ fx: RigPlayback.Fixture, _ pal: RigPalette) {
        if fx.kind == "water" || fx.kind == "boat" {
            water = Water(level: fx.numbers["level"] ?? 0, colour: pal.water, behind: 0.35, inFront: fx.kind == "boat" ? 0.25 : 0.3, line: fx.kind == "water")
        } else if fx.kind == "surfboard", (fx.numbers["water"] ?? 0) > 0 {
            water = Water(level: (fx.numbers["y"] ?? 0) + 1, colour: pal.water, behind: 0.35, inFront: 0.3, line: false)
        }
        var mesh = ToonMesh()
        Self.build(&mesh, s, fx, pal)
        if !mesh.isEmpty { root.addChildNode(mesh.node(named: "fixture \(fx.kind)", material: material)) }
    }

    private static func build(_ m: inout ToonMesh, _ s: RigSkeleton, _ fx: RigPlayback.Fixture, _ pal: RigPalette) {
        func p(_ hex: String, _ n: Int = 0, _ kind: ToonPaint.Kind = .solid) -> ToonPaint { ToonPaint(hex, part: 160 + n, kind: kind) }
        let ax = M3.rotY(fx.view).apply(V3(1, 0, 0)), az = M3.rotY(fx.view).apply(V3(0, 0, 1))
        let o = fx.origin
        // A bike pitches about its rear wheel's contact, lifts and rolls (as RigShapes).
        let pitch = s.fxPitch * .pi / 180, lift = s.fxLift, shift = s.fxShift
        let pivot = fx.kind == "bike" ? (fx.points["crank"]?.x ?? o.x) - 38 : o.x
        let move = ["hurdle", "cone", "ladder", "climbwall", "wall", "stairs", "line"].contains(fx.kind) ? nil : s.fxMove
        func W(_ x: Double, _ y: Double, _ z: Double? = nil) -> V3 {
            let dx = x - pivot
            let bx = pitch == 0 ? x : pivot + dx * cos(pitch) - y * sin(pitch)
            let by = pitch == 0 ? y : dx * sin(pitch) + y * cos(pitch)
            let q = V3(o.x, 0, o.z) + ax * (bx + shift - o.x) + V3(0, by + lift, 0) + az * ((z ?? o.z) - o.z)
            guard let move else { return q }
            return M3.rotY(move.heading).apply(q) + move.offset
        }
        func W(_ q: V3) -> V3 { W(q.x, q.y, q.z) }
        func box(_ x0: Double, _ x1: Double, _ y0: Double, _ y1: Double, _ z0: Double, _ z1: Double, _ paint: ToonPaint) {
            m.box({ i, j, k in W(i == 0 ? x0 : x1, j == 0 ? y0 : y1, k == 0 ? z0 : z1) }, paint)
        }
        func wheel(_ c: V3, _ r: Double, _ tube: Double, _ paint: ToonPaint, spokes: Int) {
            m.hoop(c, az, r - tube, tube, paint)
            for i in 0..<spokes {
                let a = Double(i) / Double(spokes) * .pi * 2
                m.capsule(c, c + ax * (cos(a) * (r - tube)) + V3(0, sin(a) * (r - tube), 0), 0.3, 0.3, p(pal.steel, 9, .thin), around: 6)
            }
        }
        let n = fx.numbers, pt = fx.points
        let steel = p(pal.steel), pad = p(pal.pad, 1), red = p(pal.red, 2), wood = p(pal.wood, 3), plate = p(pal.plate, 4), grey = p(pal.ground, 5)

        switch fx.kind {
        case "bench":
            let x0 = n["x0"] ?? 0, x1 = n["x1"] ?? 0, top = n["top"] ?? 34, z = n["z"] ?? 0
            box(x0, x1, top - 5, top, z - 12, z + 12, pad)
            for x in [x0 + 6, x1 - 6] {
                for dz in [-8.0, 8] { box(x - 1.5, x + 1.5, 0, top - 5, z + dz - 1.5, z + dz + 1.5, steel) }
                box(x - 1.5, x + 1.5, 0, 2.5, z - 11, z + 11, steel)
            }
        case "box":
            let z = n["z"] ?? 0
            box(n["x0"] ?? 0, n["x1"] ?? 0, 0, n["top"] ?? 34, z - 20, z + 20, (n["foam"] ?? 0) != 0 ? pad : wood)
        case "wall":
            let x = n["x"] ?? 0
            if n["side"] != nil {
                let z = n["z"] ?? 0
                box(x - 160, x + 160, 0, n["height"] ?? 150, z - 3, z + 3, grey)
            } else {
                box(x, x + 6, 0, n["height"] ?? 150, -40, 40, grey)
            }
        case "bar":
            let at = W(pt["at"] ?? .zero)
            m.capsule(at + az * 45, at - az * 45, 1.6, 1.6, steel)
            for σ in [1.0, -1.0] {
                let top = at + az * (σ * 45), foot = V3(top.x, 0, top.z)
                m.capsule(foot, top, 1.7, 1.7, steel)
                m.capsule(foot + ax * 14 + V3(0, 1.5, 0), foot - ax * 14 + V3(0, 1.5, 0), 1.5, 1.5, steel)
            }
        case "water":
            // The pool deck at the edge, to climb out onto or dive from.
            if let deckX = n["deckX"], let top = n["deckTop"] {
                let far: Double = n["deckBehind"] != nil ? deckX - 900 : deckX + 900
                m.box({ i, j, k in V3(i == 0 ? deckX : far, j == 0 ? -600 : top, k == 0 ? -26 : 26) }, p(pal.ground, 5, .dry))
            }
        case "bike":
            let c = pt["crank"] ?? .zero, r = n["r"] ?? 17
            let crank = W(c), seat = W(pt["seat"] ?? .zero), bars = W(pt["bars"] ?? .zero)
            let rear = W(c.x - 38, 22, c.z), front = W(c.x + 40, 22, c.z)
            for hub in [rear, front] { wheel(hub, 22, 1.6, plate, spokes: 12) }
            // Frame: seat tube, top and down tube to the head, stays, fork.
            let seatTop = seat - V3(0, 2, 0), head = W(c.x + 30, 22 + (pt["bars"]?.y ?? 70) * 0.52, c.z)
            m.tube([crank, seatTop], 1.4, red)
            m.tube([crank, head, crank + (seatTop - crank) * 0.72], 1.4, red)
            for σ in [1.0, -1.0] {
                m.tube([crank + az * (σ * 2.2), rear + az * (σ * 2.2), crank + (seatTop - crank) * 0.72], 0.9, red)
                m.tube([head, front + az * (σ * 2.2)], 1.1, steel)
            }
            let stem = V3(bars.x, bars.y, crank.z)
            m.tube([head, stem], 1.2, steel)
            m.capsule(stem + az * 15, stem - az * 15, 1.2, 1.2, plate)
            m.ellipsoid(seat, ax * 10, V3(0, 1.8, 0), az * 4.5, plate)
            // Crank arms out to each foot, and the pedals.
            m.disc(crank, az, 6, 0.7, steel)
            for (l, σ) in [(s.L, 1.0), (s.R, -1.0)] {
                let foot = l.ankle + l.footDir * 5
                let from = crank + az * (σ * 4)
                var arm = foot - from
                arm = arm - az * arm.dot(az)
                let end = from + normed(arm) * min(arm.length, r)
                m.capsule(from, end, 1.1, 0.9, steel)
                m.capsule(end, end + az * (σ * 7), 1, 1, plate)
            }
        case "rower":
            let rail0 = n["rail0"] ?? 0, rail1 = n["rail1"] ?? 0, top = n["seatTop"] ?? 30
            let foot = pt["foot"] ?? .zero, fly = pt["fly"] ?? .zero
            box(rail0, rail1, top - 8, top - 4, o.z - 3, o.z + 3, steel)
            for x in [rail0 + 3, rail1 - 3] {
                box(x - 1.5, x + 1.5, 0, top - 8, o.z - 2, o.z + 2, steel)
                box(x - 1.5, x + 1.5, 0, 2.5, o.z - 14, o.z + 14, steel)
            }
            let seatX = o.x + (s.pelvis - o).dot(ax)
            box(seatX - 8, seatX + 8, top - 4, top, o.z - 9, o.z + 9, pad)
            m.disc(W(fly.x + 6, fly.y, o.z), az, 16, 4, plate)
            box(foot.x - 2, foot.x + 0.5, foot.y - 4, foot.y + 14, o.z - 13, o.z + 13, steel)
            // The handle and its chain to the flywheel.
            let l = RigShapes.implementPoint(s, "L"), r = RigShapes.implementPoint(s, "R")
            m.capsule(l + (l - r) * 0.15, r + (r - l) * 0.15, 1.2, 1.2, plate)
            m.capsule((l + r) / 2, W(fly.x, fly.y + 8, o.z), 0.4, 0.4, p(pal.steel, 9, .thin))
        case "incline":
            let seatX = n["seatX"] ?? 0, seatTop = n["seatTop"] ?? 30
            let from = pt["padFrom"] ?? .zero, to = pt["padTo"] ?? .zero
            box(seatX - 14, seatX + 12, seatTop - 5, seatTop, o.z - 12, o.z + 12, pad)
            let a = W(from.x, from.y, o.z), b = W(to.x, to.y, o.z), along = normed(b - a), across = normed(along.cross(az))
            m.slab((a + b) / 2, along * ((b - a).length / 2 + 4), across * 2.5, az * 12, pad)
            box(seatX - 2, seatX + 2, 0, seatTop - 5, o.z - 9, o.z + 9, steel)
        case "mat":
            box(n["x0"] ?? 0, n["x1"] ?? 0, 0, 1, o.z - 25, o.z + 25, grey)
        case "net":
            let x = n["x"] ?? 30, top = n["top"] ?? 150
            let cord = p(pal.steel, 9, .thin)
            for z in [-60.0, 60] { m.capsule(W(x, 0, o.z + z), W(x, top, o.z + z), 1.4, 1.4, steel) }
            for z in stride(from: -60.0, through: 60, by: 8) { m.capsule(W(x, top - 40, o.z + z), W(x, top, o.z + z), 0.25, 0.25, cord, around: 6) }
            for y in stride(from: top - 40, through: top - 4, by: 8) { m.capsule(W(x, y, o.z - 60), W(x, y, o.z + 60), 0.25, 0.25, cord, around: 6) }
            box(x - 0.6, x + 0.6, top - 3, top, o.z - 60, o.z + 60, p("#F4F4F2", 6))
        case "wheelchair":
            chair(pt["seat"] ?? .zero)
        case "blocks":
            let l = pt["L"] ?? .zero, r = pt["R"] ?? .zero
            for q in [l, r] {
                // A wedge the ball of the foot pushes against.
                m.box({ i, j, k in W(i == 0 ? q.x - 12 : (j == 0 ? q.x - 1 : q.x - 8), j == 0 ? 1 : 10, q.z + (k == 0 ? -5 : 5)) }, plate)
            }
            box(min(l.x, r.x) - 16, max(l.x, r.x), 0, 1.5, o.z - 2, o.z + 2, steel)
        case "racingchair":
            let seat = pt["seat"] ?? .zero
            for side in [-1.0, 1] {
                wheel(W(seat.x + 2, 33, o.z + side * 19), 33, 1.6, plate, spokes: 14)
                m.hoop(W(seat.x + 2, 33, o.z + side * 22), az, 22, 0.9, steel)
            }
            box(seat.x - 16, seat.x + 16, seat.y - 8, seat.y, o.z - 12, o.z + 12, pad)
            m.capsule(W(seat.x + 10, seat.y - 4), W(seat.x + 118, 14), 1.8, 1.5, red)
            wheel(W(seat.x + 120, 9), 9, 1.2, plate, spokes: 8)
        case "sled":
            let x = n["x"] ?? 50
            for z in [-12.0, 12] {
                box(x - 4, x + 30, 0, 3, o.z + z - 2, o.z + z + 2, steel)
                m.capsule(W(x + 4, 3, o.z + z), W(x + 4, 42, o.z + z), 1.6, 1.6, steel)
            }
            box(x, x + 28, 3, 6, o.z - 14, o.z + 14, steel)
            m.capsule(W(x + 18, 5), W(x + 18, 26), 1.4, 1.4, steel)
            for y in [8.0, 12] { m.disc(W(x + 18, y), V3(0, 1, 0), 10, 1.6, plate) }
        case "roller":
            let at = W(pt["at"] ?? .zero)
            m.disc(at, az, 7, 17, red)
        case "kickball":
            m.ball(W(pt["ball"] ?? .zero), 5.8, red)
        case "ball":
            m.ball(W(pt["at"] ?? .zero), n["r"] ?? 30, red)
        case "surfboard":
            let x0 = n["x0"] ?? -110, x1 = n["x1"] ?? 90, y = n["y"] ?? 0
            let rings = (0...16).map { i -> [V3] in
                let t = Double(i) / 16, x = x0 + (x1 - x0) * t
                let w = 24 * sin(.pi * min(1, 0.06 + t * 1.02)) + 1.5, nose = pow(max(0, t - 0.7) / 0.3, 2) * 5
                return (0..<16).map { k in
                    let a = Double(k) / 16 * .pi * 2
                    return W(x, y + 1.5 + nose + sin(a) * 1.5, o.z + cos(a) * w)
                }
            }
            m.loft(rings, p("#F2B134", 6))
            m.tube([W(x0 + 10, y + 3), W(x1 - 34, y + 3)], 0.5, p(pal.red, 7, .thin))
        case "horse":
            horse(pt["seat"] ?? .zero)
        case "climbwall":
            let x = n["x"] ?? 30
            box(x, x + 6, 0, 320, o.z - 160, o.z + 160, grey)
            let colours = ["#E5383B", "#2F6FE0", "#D8E83A", "#F28C28", "#2BB673"]
            var k = 0
            for hy in stride(from: 20.0, to: 300, by: 34) {
                for hz in stride(from: -140.0, through: 140, by: 40) {
                    let aside = min(hz + (hy / 34).truncatingRemainder(dividingBy: 2) * 16, 154)
                    let c = W(x - 0.5, hy + (hz / 40).truncatingRemainder(dividingBy: 2) * 10, o.z + aside)
                    m.ball(c, 3.4, p(colours[k % colours.count], 6))
                    k += 1
                }
            }
        case "boat":
            let level = n["level"] ?? 0
            let rings = [(-175.0, 0.6), (-150, 5), (-90, 10), (0, 12), (90, 10), (150, 5), (175, 0.6)].map { x, w -> [V3] in
                (0..<16).map { k in
                    let a = Double(k) / 16 * .pi * 2
                    return W(o.x + x, level - 2 + sin(a) * (sin(a) > 0 ? 4 : 7), o.z + cos(a) * w)
                }
            }
            m.loft(rings, p("#F4F4F2", 6))
            m.tube([W(o.x - 4, level + 3, o.z - 8), W(o.x + 8, level + 22, o.z - 70), W(o.x + 20, level + 3, o.z - 8)], 1, steel)
        case "ramp":
            let x0 = n["x0"] ?? 20, x1 = n["x1"] ?? 110, top = n["top"] ?? 60
            chair(pt["seat"] ?? .zero)
            m.box({ i, j, k in W(i == 0 ? x0 : x1, (i == 0 ? top : 2) - (j == 0 ? 2 : 0), o.z + (k == 0 ? -6 : 6)) }, wood)
            for z in [-7.0, 7] { m.capsule(W(x0, top + 2, o.z + z), W(x1, 4, o.z + z), 1, 1, wood) }
            box(x0 + 2, x0 + 5, 0, top - 3, o.z - 5, o.z + 5, steel)
        case "control":
            let x = n["x"] ?? 30
            m.capsule(W(x, 0), W(x, 88), 1, 1, steel)
            m.sheet([W(x - 7, 84, o.z + 2), W(x + 7, 84, o.z + 2), W(x + 7, 70, o.z + 2)], 0.4, p("#E8762B", 6))
            m.sheet([W(x - 7, 84, o.z + 2), W(x - 7, 70, o.z + 2), W(x + 7, 70, o.z + 2)], 0.4, p("#F4F4F2", 6))
        case "line":
            let x = n["x"] ?? 0, z = n["z"] ?? 0
            box(x - 40, x + 40, 0, 0.4, z - 1.6, z + 1.6, red)
        case "stairs":
            let x = n["x"] ?? 0, run = n["run"] ?? 30, rise = n["rise"] ?? 17, count = Int(n["count"] ?? 6)
            for i in 0..<count {
                box(x + Double(i) * run, x + Double(count) * run + 30, Double(i) * rise, Double(i + 1) * rise, o.z - 30, o.z + 30, pad)
            }
        case "cone":
            let x = n["x"] ?? 30
            m.capsule(V3(x, 1, 0), V3(x, 13, 0), 5, 1.2, red)
            m.disc(V3(x, 0.6, 0), V3(0, 1, 0), 7, 0.6, red)
        case "hurdle":
            let x = n["x"] ?? 30, h = n["height"] ?? 26
            for i in 0..<Int(n["count"] ?? 1) {
                let hx = x + Double(i) * (n["gap"] ?? 0)
                for z in [-19.0, 19] {
                    box(hx - 1, hx + 1, 0, h, o.z + z - 1, o.z + z + 1, steel)
                    box(hx - 9, hx + 1, 0, 1.6, o.z + z - 1, o.z + z + 1, steel)
                }
                box(hx - 1.2, hx + 1.2, h - 3, h + 1, o.z - 20, o.z + 20, red)
            }
        case "ladder":
            let x = n["x"] ?? 30
            for i in 0..<4 { box(x + Double(i) * 18, x + Double(i) * 18 + 1.5, 0, 0.5, o.z - 18, o.z + 18, red) }
            for z in [-18.0, 18] { box(x - 2, x + 56, 0, 0.4, o.z + z - 0.8, o.z + z + 0.8, red) }
        default:
            break
        }

        /// A wheelchair: two big wheels with push rims, a seat with a low back, footrest and casters.
        func chair(_ seat: V3) {
            for side in [-1.0, 1] {
                wheel(W(seat.x - 2, 26, o.z + side * 15), 26, 1.5, plate, spokes: 14)
                m.hoop(W(seat.x - 2, 26, o.z + side * 17.5), az, 21.5, 0.7, steel)
                m.disc(W(seat.x + 24, 5, o.z + side * 9), az, 5, 1.2, plate)
                m.tube([W(seat.x + 8, seat.y - 4, o.z + side * 11), W(seat.x + 22, seat.y - 6, o.z + side * 11), W(seat.x + 30, 8, o.z + side * 9)], 1.1, steel)
                m.capsule(W(seat.x - 14, seat.y - 2, o.z + side * 11), W(seat.x - 17, seat.y + 24, o.z + side * 11), 1.1, 1.1, steel)
            }
            box(seat.x - 14, seat.x + 10, seat.y - 4, seat.y, o.z - 12, o.z + 12, pad)
            box(seat.x - 18, seat.x - 16, seat.y + 4, seat.y + 22, o.z - 11, o.z + 11, pad)
            box(seat.x + 26, seat.x + 38, 5, 6.5, o.z - 10, o.z + 10, steel)
        }

        /// A horse under the rider: barrel, neck and head forward, four legs, mane and tail.
        func horse(_ seat: V3) {
            let x = seat.x, top = seat.y - 6
            let coat = p("#8B5A3C", 6), dark = p("#3A2A20", 7)
            let along = W(x + 1, 0) - W(x, 0)
            m.ellipsoid(W(x + 4, top - 24), along * 62, V3(0, 24, 0), az * 17, coat)
            m.capsule(W(x + 48, top - 18), W(x + 94, top + 28), 17, 9, coat)
            m.capsule(W(x + 94, top + 28), W(x + 128, top + 4), 9.5, 5, coat)
            for z in [-4.0, 4] { m.capsule(W(x + 92, top + 34, o.z + z), W(x + 91, top + 45, o.z + z), 2.6, 0.8, coat) }
            for (dx, dz) in [(46.0, 10.0), (46, -10), (-42, 10), (-42, -10)] {
                m.capsule(W(x + dx, top - 34, o.z + dz), W(x + dx + 1, top - 66, o.z + dz), 8, 4.4, coat)
                m.capsule(W(x + dx + 1, top - 66, o.z + dz), W(x + dx + 2, 5, o.z + dz), 4.2, 3, coat)
                m.capsule(W(x + dx + 2, 4, o.z + dz), W(x + dx + 4, 2.5, o.z + dz), 3.8, 3.6, dark)
            }
            m.capsule(W(x - 56, top - 14), W(x - 72, top - 66), 4, 2.4, dark)
            m.tube([W(x + 52, top + 2), W(x + 72, top + 24), W(x + 88, top + 40)], 3, dark)
            m.ellipsoid(W(x, top - 1), along * 17, V3(0, 5, 0), az * 13, plate)
        }
    }
}
#endif
