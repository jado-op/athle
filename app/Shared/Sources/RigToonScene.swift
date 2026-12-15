#if canImport(SceneKit) && !os(watchOS)
import Foundation
import SceneKit
import SwiftUI

/// The exercise figure as solid bodies: the same skeleton, measures and
/// equipment as RigShapes, built in 3D so the depth buffer decides what lies in
/// front — an arm can't be painted over the chest it is behind. Drawn flat
/// (two tones a part, an outline) by RigToonRenderer; the Watch keeps the
/// painted shapes.
struct RigToonScene {
    /// Water is a flat tint over the picture below its level, not a body.
    struct Water {
        var level: Double
        var colour: String
        var behind: Double
        var inFront: Double
        var line: Bool
    }

    let root: SCNNode
    var water: Water?
    /// The floor line's colour; nil in a pool.
    private(set) var ground: String?

    /// Part numbers: one block of ten a person (trunk, arms, legs, headwear), then the gear.
    private enum Part {
        static let trunk = 0, armL = 1, armR = 2, legL = 3, legR = 4, worn = 5, ear = 6
        static func of(_ person: Int, _ part: Int) -> Int { 1 + person * 10 + part }
        static let gear = 100, fixture = 160, ball = 220, shadow = 240
    }

    let material: SCNMaterial

    init(_ s: RigSkeleton, playback: RigPlayback, palette pal: RigPalette, scheme: ColorScheme, material: SCNMaterial, fixture showsFixture: Bool = true) {
        self.material = material
        root = SCNNode()
        ground = playback.info.fixture?.kind == "water" ? nil : pal.ground

        if showsFixture, let fixture = playback.fixture { addFixture(s, fixture, pal) }
        // No shadow on water.
        if water == nil { add("shadow") { Self.shadow(&$0, s, playback) } }
        addPerson(0, s, playback: playback, pal)
        for (i, member) in s.cast.enumerated() {
            addPerson(i + 1, member.s, playback: member.playback, pal.partner(scheme))
            if member.tether {
                let a = s.L.wrist, b = member.s.R.wrist, sag = (a + b) / 2 + V3(0, -6, 0)
                add("tether") { $0.tube([a, sag, b], 0.8, ToonPaint(pal.red, part: Part.gear + 50)) }
            }
            if water == nil { add("shadow \(i + 1)") { Self.shadow(&$0, member.s, member.playback) } }
        }
        if let ball = s.ball, let spec = playback.info.ball { addBall(ball, spec, s, pal) }
    }

    private func add(_ name: String, to parent: SCNNode? = nil, _ build: (inout ToonMesh) -> Void) {
        var mesh = ToonMesh()
        build(&mesh)
        if !mesh.isEmpty { (parent ?? root).addChildNode(mesh.node(named: name, material: material)) }
    }

    // MARK: The floor shadow

    private static func shadow(_ m: inout ToonMesh, _ s: RigSkeleton, _ playback: RigPlayback) {
        let feet = [s.L.toe, s.L.heel, s.R.toe, s.R.heel, s.pelvis, s.L.wrist, s.R.wrist]
        let lowest = (feet.map(\.y).min() ?? 0) - s.floor
        guard lowest < 30 else { return }
        let xs = feet.map(\.x), zs = feet.map(\.z)
        let minX = (xs.min() ?? 0) - 6, maxX = (xs.max() ?? 0) + 6
        let depth = max(15, ((zs.max() ?? 0) - (zs.min() ?? 0)) / 2 + 4) * max(0.35, 1 - lowest / 40)
        // Skis and boards lie under the feet, so their shadow lies under them.
        let kind = playback.info.implement?.kind
        let under: Double = kind == "skis" ? 1.8 : (kind == "skateboard" ? 8.4 : 0)
        let c = V3((minX + maxX) / 2, s.floor + 0.05 - under, ((zs.min() ?? 0) + (zs.max() ?? 0)) / 2)
        let ring = (0..<48).map { i -> V3 in
            let a = Double(i) / 48 * .pi * 2
            return c + V3(cos(a) * (maxX - minX) / 2, 0, sin(a) * depth)
        }
        m.face(ring, V3(0, 1, 0), ToonPaint("#000000", part: Part.shadow, kind: .shadow))
    }

    // MARK: The figure

    /// The torso's cross-sections (RigShapes.torso) with the ends rounded off.
    private static let torso: [(t: Double, w: Double, f: Double, b: Double)] =
        [(-0.2, 7, 4.5, 5), (-0.12, 11, 6.6, 8)] + RigShapes.torso + [(1.05, 5.4, 4.6, 4.6)]

    private static func torsoRow(_ t: Double) -> (w: Double, f: Double, b: Double) {
        let rows = torso
        guard let hi = rows.firstIndex(where: { $0.t >= t }), hi > 0 else { return t <= rows[0].t ? (rows[0].w, rows[0].f, rows[0].b) : (rows.last!.w, rows.last!.f, rows.last!.b) }
        let a = rows[hi - 1], b = rows[hi]
        // A smooth curve through the rows (Hermite, slopes from the neighbours), so the side has no steps.
        let before = rows[max(hi - 2, 0)], after = rows[min(hi + 1, rows.count - 1)]
        let span = b.t - a.t, u = (t - a.t) / span
        func curve(_ p0: Double, _ p1: Double, _ p2: Double, _ p3: Double) -> Double {
            let m1 = (p2 - p0) / (b.t - before.t) * span, m2 = (p3 - p1) / (after.t - a.t) * span
            let u2 = u * u, u3 = u2 * u
            return (2 * u3 - 3 * u2 + 1) * p1 + (u3 - 2 * u2 + u) * m1 + (3 * u2 - 2 * u3) * p2 + (u3 - u2) * m2
        }
        return (curve(before.w, a.w, b.w, after.w), curve(before.f, a.f, b.f, after.f), curve(before.b, a.b, b.b, after.b))
    }

    private func addPerson(_ person: Int, _ s: RigSkeleton, playback: RigPlayback, _ pal: RigPalette) {
        let body = SCNNode()
        body.name = "person \(person)"
        root.addChildNode(body)
        func part(_ p: Int) -> Int { Part.of(person, p) }
        let up = s.trunk.apply(V3(0, 1, 0))

        add("trunk", to: body) { m in
            func ring(_ t: Double, _ grow: Double) -> [V3] {
                let row = Self.torsoRow(t)
                let centre = s.pelvis + up * (RigBones.torso * t) + s.trunk.apply(V3((row.f - row.b) / 2, 0, 0))
                let twisted = s.trunk * M3.rotY(s.twist * min(max(t, 0), 1))
                return (0..<36).map { i in
                    let a = Double(i) / 36 * .pi * 2
                    return centre + twisted.apply(V3(sin(a) * (row.f + row.b) / 2 * grow, 0, cos(a) * row.w * grow))
                }
            }
            let shirt = ToonPaint(pal.shirtNear, pal.shirtFar, part: part(Part.trunk))
            let shorts = ToonPaint(pal.shortsNear, pal.shortsFar, part: part(Part.trunk))
            m.loft(stride(from: -0.2, through: 0.16, by: 0.04).map { ring($0, 1) }, shorts, plain: true)
            m.loft(stride(from: 0.08, through: 1.051, by: 0.05).map { ring(min($0, 1.05), 1.03) }, shirt, plain: true)
            // The slope from the neck to each shoulder.
            let slope = ToonPaint(pal.shirtNear, pal.shirtNear, part: part(Part.trunk))
            for l in [s.L, s.R] { m.capsule(s.neckBase - up * 1.2, l.shoulder - up * 0.5, 4.2, 5, slope) }
            let skin = ToonPaint(pal.skinNear, pal.skinFar, part: part(Part.trunk))
            m.capsule(s.neckBase - up * 1.5, s.neckTop, 4.5, 4.1, skin)
            // The head is one tone: a shade across the face would read as a beard.
            self.head(&m, s, pal, ToonPaint(pal.skinNear, pal.skinNear, part: part(Part.trunk)))
        }
        addHeadwear(person, s, playback, pal, to: body)

        for (side, l) in [("L", s.L), ("R", s.R)] {
            add("leg \(side)", to: body) { m in
                self.leg(&m, l, blade: playback.info.prosthetic == side, pal, part: part(side == "L" ? Part.legL : Part.legR))
            }
            add("arm \(side)", to: body) { m in
                self.arm(&m, l, grips: Self.grips(side, playback), pal, part: part(side == "L" ? Part.armL : Part.armR))
            }
        }
        if let spec = playback.info.implement { addImplement(person, s, spec, pal, to: body) }
    }

    private func head(_ m: inout ToonMesh, _ s: RigSkeleton, _ pal: RigPalette, _ skin: ToonPaint) {
        let fw = s.headFrame.apply(V3(1, 0, 0)), up = s.headFrame.apply(V3(0, 1, 0)), lat = s.headFrame.apply(V3(0, 0, 1))
        let r = RigBones.headR
        let face = s.head - up * 0.8 + fw * 1.0
        m.ellipsoid(face, fw * (r - 0.8), up * (r - 0.3), lat * (r - 1.2), skin)
        // A small nose: which way the face looks, from any side.
        m.capsule(face + fw * (r - 2) + up * 0.9, face + fw * (r - 0.3) - up * 0.9, 1.0, 1.3, skin)
        let ear = ToonPaint(pal.skinNear, pal.skinFar, part: skin.part + Part.ear)
        for σ in [1.0, -1.0] { m.ellipsoid(face + lat * (σ * (r - 0.9)) - fw * 1.4 + up * 0.1, fw * 1.7, up * 2.4, lat * 1.6, ear) }
        // Hair: a cap over the top and back of the skull.
        let crown = normed(up * 0.66 - fw * 0.75), front = normed(fw * 0.66 + up * 0.75)
        let hair = ToonPaint(pal.hair, ToonPaint.mix(pal.hair, "#000000", 0.3), part: skin.part)
        let centre = s.head + up * 0.5 - fw * 0.6
        m.ellipsoid(centre, front * (r + 0.3), crown * (r + 0.4), lat * (r - 0.1), hair, from: -4, to: 90)
        // The rim, so the cap has a thickness.
        m.disc(centre - crown * 0.5, crown, r - 0.2, 0.1, hair)
    }

    private func addHeadwear(_ person: Int, _ s: RigSkeleton, _ playback: RigPlayback, _ pal: RigPalette, to body: SCNNode) {
        let wear = playback.info.wear ?? []
        guard !wear.isEmpty else { return }
        let fw = s.headFrame.apply(V3(1, 0, 0)), up = s.headFrame.apply(V3(0, 1, 0)), lat = s.headFrame.apply(V3(0, 0, 1))
        let r = RigBones.headR, part = Part.of(person, Part.worn)
        add("headwear", to: body) { m in
            if wear.contains("helmet") {
                let crown = normed(up - fw * 0.15), front = normed(fw + up * 0.15)
                m.ellipsoid(s.head + up * 1.4 - fw * 0.4, front * (r + 2.6), crown * (r + 1.2), lat * (r + 1), ToonPaint(pal.red, part: part), from: 0, to: 90)
                m.disc(s.head + up * 1.6 - fw * 0.4, crown, r + 0.9, 0.2, ToonPaint(pal.red, part: part))
            }
            if wear.contains("eyeshade") {
                // A band round the eyes: goggles that let nothing through.
                let eye = s.head + up * 0.4 + fw * 0.9
                let arc = stride(from: -100.0, through: 100, by: 20).map { deg -> V3 in
                    let a = deg * .pi / 180
                    return eye + fw * (cos(a) * (r - 0.4)) + lat * (sin(a) * (r - 0.7))
                }
                for i in 0..<(arc.count - 1) { m.capsule(arc[i], arc[i + 1], 2.4, 2.4, ToonPaint("#1E1E22", part: part)) }
            }
        }
    }

    private func leg(_ m: inout ToonMesh, _ l: RigLimb, blade: Bool, _ pal: RigPalette, part: Int) {
        let skin = ToonPaint(pal.skinNear, pal.skinFar, part: part)
        let shorts = ToonPaint(pal.shortsNear, pal.shortsFar, part: part)
        m.capsule(l.hip, l.knee, 8.2, 5.4, skin)
        let hem = l.hip + l.thigh.apply(V3(0, -1, 0)) * (RigBones.thigh * 0.56)
        m.capsule(l.hip, hem, 9.2, 7.7, shorts, openEnd: true)
        if blade {
            // A below-knee running blade: socket, then a carbon C-curve to the toe.
            let down = normed(l.ankle - l.knee), back = normed(l.heel - l.toe)
            let socket = l.knee + down * 16, bend = l.ankle + back * 7 - down * 4
            m.capsule(l.knee, socket, 5.6, 4.3, ToonPaint(pal.steel, part: part))
            m.tube([socket, bend, l.ankle + V3(0, 2, 0), l.toe + V3(0, 1.4, 0)], 1.9, ToonPaint(pal.plate, part: part))
            return
        }
        // Knee to ankle in one piece, the calf behind; it ends inside the shoe, above the floor.
        m.ball(l.knee, 5.35, skin)
        let shinDown = l.shin.apply(V3(0, -1, 0)), ahead = l.shin.apply(V3(1, 0, 0)), across = l.shin.apply(V3(0, 0, 1))
        let reach = RigBones.shin - 4
        let rows: [(t: Double, front: Double, back: Double, w: Double)] = [
            (0, 5.2, 5.2, 5.3), (0.1, 5.0, 5.5, 5.2), (0.2, 4.7, 6.1, 5.1), (0.32, 4.4, 6.4, 5.0), (0.45, 4.1, 6.0, 4.6),
            (0.6, 3.7, 4.9, 4.0), (0.75, 3.4, 3.9, 3.5), (0.9, 3.2, 3.4, 3.2), (1, 3.2, 3.3, 3.2),
        ]
        m.loft(rows.map { row in
            (0..<28).map { i in
                let a = Double(i) / 28 * .pi * 2
                return l.knee + shinDown * (reach * row.t) + ahead * (cos(a) * (cos(a) > 0 ? row.front : row.back)) + across * (sin(a) * row.w)
            }
        }, skin, plain: true)
        shoe(&m, l, pal, part: part)
    }

    private func shoe(_ m: inout ToonMesh, _ l: RigLimb, _ pal: RigPalette, part: Int) {
        let fd = normed(l.footDir)
        let lateral = l.foot.apply(V3(0, 0, 1)), raised = l.foot.apply(V3(0, 1, 0))
        let fu = normed(raised - fd * raised.dot(fd))
        var fl = normed(lateral - fd * lateral.dot(fd) - fu * lateral.dot(fu))
        if fl.length < 0.5 { fl = normed(fd.cross(fu)) }
        // Along the foot: how far, how high, how wide.
        let rows: [(x: Double, h: Double, w: Double)] = [
            (-4.6, 3.4, 2.0), (-4.2, 5.2, 2.9), (-3, 6.6, 3.5), (0, 7.2, 3.8), (3, 6.6, 3.8), (6, 5.2, 3.8),
            (9, 4.1, 3.9), (12, 3.6, 3.8), (14.4, 3.1, 3.2), (15.8, 2.3, 2.0),
        ]
        func section(_ x: Double, _ low: Double, _ h: Double, _ w: Double) -> [V3] {
            (0..<24).map { i in
                let a = Double(i) / 24 * .pi * 2
                // A squared-off oval: flat underneath, round on top.
                let power = sin(a) < 0 ? 0.35 : 0.8
                let cx = (cos(a) < 0 ? -1 : 1) * pow(abs(cos(a)), power), cy = (sin(a) < 0 ? -1 : 1) * pow(abs(sin(a)), power)
                return l.ankle + fd * x + fl * (cx * w) + fu * (low + (cy + 1) / 2 * (h - low))
            }
        }
        m.loft(rows.map { section($0.x, 0.9, $0.h, $0.w) }, ToonPaint(pal.shoe, part: part))
        m.loft(rows.map { section($0.x * 1.02, 0, 1.7, $0.w + 0.25) }, ToonPaint(Self.sole(pal), part: part))
    }

    /// rigDraw.js PALETTE sole, which the painted shapes never drew.
    private static func sole(_ pal: RigPalette) -> String { pal.shoe == "#E8E8EC" ? "#9A9AA2" : "#F2F2F4" }

    private func arm(_ m: inout ToonMesh, _ l: RigLimb, grips: Bool, _ pal: RigPalette, part: Int) {
        let skin = ToonPaint(pal.skinNear, pal.skinFar, part: part)
        m.capsule(l.shoulder, l.elbow, 4.8, 3.9, skin)
        let hem = l.shoulder + l.arm.apply(V3(0, -1, 0)) * (RigBones.upperArm * 0.46)
        m.capsule(l.shoulder, hem, 5.4, 5.3, ToonPaint(pal.shirtNear, pal.shirtFar, part: part), openEnd: true)
        m.capsule(l.elbow, l.wrist, 3.8, 2.7, skin)
        let down = l.hand.apply(V3(0, -1, 0)), palm = l.hand.apply(V3(1, 0, 0)), across = l.hand.apply(V3(0, 0, 1))
        if grips {
            m.ellipsoid(l.wrist + down * 3.6, palm * 3.3, down * 3.8, across * 3.4, skin)
        } else {
            m.ellipsoid(l.wrist + down * 4.2, palm * 2.2, down * 5.4, across * 3.2, skin)
        }
    }

    /// Whether this hand is closed round something.
    private static func grips(_ side: String, _ playback: RigPlayback) -> Bool {
        if ["bar", "bike", "rower", "boat", "wheelchair", "racingchair", "sled"].contains(playback.info.fixture?.kind ?? "") { return true }
        guard let spec = playback.info.implement else { return false }
        if ["skis", "skateboard", "board", "puck"].contains(spec.kind) { return spec.kind == "skis" && spec.flags.contains("poles") }
        if spec.at == "L" || spec.at == "R" { return spec.at == side || ["hockeystick", "lacrosse2", "bat2", "dumbbells"].contains(spec.kind) }
        return !spec.at.hasPrefix("foot") && spec.at != "knees" && !spec.flags.contains("aroundKnees")
    }

    // MARK: Equipment in hand

    private func addImplement(_ person: Int, _ s: RigSkeleton, _ spec: RigImplementSpec, _ pal: RigPalette, to body: SCNNode) {
        let base = Part.gear + person * 6
        func paint(_ hex: String, _ n: Int = 0, _ kind: ToonPaint.Kind = .solid) -> ToonPaint { ToonPaint(hex, part: base + n, kind: kind) }
        add("implement", to: body) { m in self.implement(&m, s, spec, pal, paint) }
    }

    private func implement(_ m: inout ToonMesh, _ s: RigSkeleton, _ spec: RigImplementSpec, _ pal: RigPalette,
                           _ paint: (String, Int, ToonPaint.Kind) -> ToonPaint) {
        func p(_ hex: String, _ n: Int = 0) -> ToonPaint { paint(hex, n, .solid) }
        let lateral = s.chest.apply(V3(0, 0, 1)), chestFwd = s.chest.apply(V3(1, 0, 0)), trunkUp = s.trunk.apply(V3(0, 1, 0))
        var at = RigShapes.implementPoint(s, spec.at)
        // A bar rests on the traps or the front shoulders, not inside them.
        if spec.at == "back" { at = at - chestFwd * 2.4 }
        if spec.at == "rack" { at += chestFwd * 1.6 }
        func grip(_ side: String) -> V3 { RigShapes.implementPoint(s, side) }
        func handDir(_ l: RigLimb) -> V3 { l.hand.apply(V3(0, -1, 0)) }
        let rootFwd = s.root.apply(V3(1, 0, 0)), rootLat = s.root.apply(V3(0, 0, 1))
        let fwFlat = normed(V3(rootFwd.x, 0, rootFwd.z)), azFlat = normed(V3(rootLat.x, 0, rootLat.z))
        let one = spec.at == "R" ? s.R : s.L
        let oneGrip = grip(spec.at == "R" ? "R" : "L")
        let steel = p(pal.steel), plate = p(pal.plate, 1), red = p(pal.red, 2), wood = p(pal.wood, 3)

        switch spec.kind {
        case "barbell" where spec.flags.contains("trap"):
            let gL = grip("L"), gR = grip("R"), mid = (gL + gR) * 0.5
            let side = normed(gL - gR), w = max(18, (gL - gR).length / 2)
            let hex: [V3] = [(-22.0, w + 6), (0, w + 12), (22, w + 6), (22, -(w + 6)), (0, -(w + 12)), (-22, -(w + 6))]
                .map { mid + fwFlat * $0.0 + side * $0.1 }
            m.tube(hex + [hex[0]], 1.2, steel)
            for g in [gL, gR] { m.capsule(g + fwFlat * 9, g - fwFlat * 9, 1.2, 1.2, steel) }
            for σ in [1.0, -1.0] {
                m.capsule(mid + side * (σ * (w + 12)), mid + side * (σ * (w + 30)), 1.2, 1.2, steel)
                m.disc(mid + side * (σ * (w + 22)), side, 12, 1.5, plate)
            }
        case "barbell":
            m.capsule(at + lateral * 52, at - lateral * 52, 1.1, 1.1, steel)
            if !spec.flags.contains("pvc") {
                for σ in [1.0, -1.0] {
                    m.capsule(at + lateral * (σ * 31), at + lateral * (σ * 50), 1.7, 1.7, steel)
                    m.disc(at + lateral * (σ * 34), lateral, 12, 1.5, plate)
                    m.disc(at + lateral * (σ * 38), lateral, 10, 1.4, plate)
                }
            }
        case "dumbbell", "dumbbells":
            for h in spec.kind == "dumbbells" ? ["L", "R"] : [spec.at == "R" ? "R" : "L"] {
                let g = grip(h), ax = s.limb(h).hand.apply(V3(0, 0, 1))
                m.capsule(g + ax * 7, g - ax * 7, 1.3, 1.3, steel)
                for σ in [1.0, -1.0] { m.disc(g + ax * (σ * 7), ax, 4.8, 2.3, plate) }
            }
        case "goblet":
            let c = at + trunkUp * 4
            m.capsule(c + trunkUp * 7, c - trunkUp * 7, 1.5, 1.5, steel)
            for σ in [1.0, -1.0] { m.disc(c + trunkUp * (σ * 7), trunkUp, 5.4, 2.3, plate) }
        case "kettlebell":
            m.ball(at + V3(0, -9.5, 0), 6.4, plate)
            // The handle: an arch over the bell.
            let across = normed(V3(lateral.x, 0, lateral.z))
            m.tube([at + V3(0, -6, 0) + across * 4.2, at + across * 3.6, at - across * 3.6, at + V3(0, -6, 0) - across * 4.2], 1.3, plate)
        case "medball":
            m.ball(at + chestFwd * 5, 7.5, red)
        case "plate":
            m.disc(at, chestFwd, 11, 1.5, plate)
            m.disc(at, chestFwd, 2.2, 1.8, steel)
        case "ball", "football":
            let c = spec.at.hasPrefix("foot") ? at : at + chestFwd * 4
            m.ball(c, spec.kind == "football" ? 5 : 5.6, red)
        case "puck":
            m.disc(s.L.toe + V3(10, 0.9, 0), V3(0, 1, 0), 3.4, 0.9, p(pal.shoe))
        case "bat", "club", "stick", "racket", "paddle", "javelin", "pole", "lacrosse", "bow", "oar":
            let lengths: [String: Double] = ["bat": 48, "club": 58, "stick": 56, "racket": 30, "paddle": 20, "javelin": 70, "pole": 62, "lacrosse": 50, "bow": 40, "oar": 60]
            let length = lengths[spec.kind] ?? 50
            let dir = spec.kind == "bow" ? s.chest.apply(V3(0, 1, 0)) : normed(handDir(one) + one.fore.apply(V3(0, -1, 0)) * 0.6)
            let start = spec.kind == "javelin" ? oneGrip - dir * 30 : oneGrip - dir * 4
            let tip = oneGrip + dir * length
            let across = one.hand.apply(V3(1, 0, 0))
            switch spec.kind {
            case "racket":
                // Grip, throat and an oval frame with strings.
                let faceN = normed(across - dir * across.dot(dir))
                let head = oneGrip + dir * (length + 9), throat = oneGrip + dir * (length - 12)
                let sideways = normed(dir.cross(faceN))
                m.capsule(start, oneGrip + dir * 6, 1.6, 1.6, p(pal.plate, 1))
                m.capsule(oneGrip + dir * 6, throat, 1.1, 1.1, red)
                for σ in [1.0, -1.0] { m.capsule(throat, head - dir * 7.5 + sideways * (σ * 6), 0.9, 0.9, red) }
                m.hoop(head, faceN, 9.2, 1.0, red, stretch: (dir, 1.2))
                let string = paint(pal.steel, 4, .thin)
                for k in stride(from: -6.0, through: 6, by: 3) {
                    let half = (1 - (k / 9.2) * (k / 9.2)).squareRoot()
                    m.capsule(head + sideways * k - dir * (11 * half), head + sideways * k + dir * (11 * half), 0.22, 0.22, string, around: 6)
                    m.capsule(head + dir * (k * 1.2) - sideways * (9.2 * half), head + dir * (k * 1.2) + sideways * (9.2 * half), 0.22, 0.22, string, around: 6)
                }
            case "paddle":
                let faceN = normed(across - dir * across.dot(dir))
                m.capsule(start, oneGrip + dir * (length - 1), 1.5, 1.2, wood)
                m.disc(oneGrip + dir * (length + 6), faceN, 7.4, 0.9, red)
            case "bat":
                m.capsule(start, tip, 1.4, 2.8, wood)
            case "stick", "club":
                m.capsule(start, tip, 1.2, 1.2, red)
                m.capsule(tip, tip + fwFlat * 9, 1.9, 1.7, red)
            default:
                m.capsule(start, tip, 1.1, 1.2, red)
            }
        case "disc":
            let n = one.hand.apply(V3(1, 0, 0))
            m.disc(oneGrip + n * 2 + handDir(one) * 6, n, 10.5, 0.9, red)
        case "shot":
            m.ball(grip(spec.at == "R" ? "R" : (spec.at == "L" ? "L" : "hands")) + handDir(one) * 2, 4.8, plate)
        case "rifle", "sword":
            let dir = spec.kind == "rifle" ? normed(one.fore.apply(V3(0, -1, 0))) : normed(handDir(one) + one.fore.apply(V3(0, -1, 0)))
            if spec.kind == "rifle" {
                m.capsule(oneGrip - dir * 22, oneGrip + dir * 38, 2.2, 1.2, plate)
            } else {
                m.capsule(oneGrip - dir * 4, oneGrip + dir * 2, 1.3, 1.3, plate)
                m.capsule(oneGrip + dir * 2, oneGrip + dir * 52, 0.8, 0.6, steel)
                m.disc(oneGrip + dir * 3, dir, 4.4, 0.6, steel)
            }
        case "glove":
            m.ellipsoid(oneGrip + handDir(one) * 1.5, one.hand.apply(V3(1, 0, 0)) * 4.2, handDir(one) * 6.4, one.hand.apply(V3(0, 0, 1)) * 5.6, wood)
        case "board":
            let mid = (s.L.ankle + s.R.ankle) / 2, along = normed(s.R.ankle - s.L.ankle)
            let side = normed(along.cross(V3(0, 1, 0)))
            m.ellipsoid(mid - V3(0, 1, 0), along * 40, V3(0, 1.3, 0), side * 8, red)
        case "band", "cable":
            let colour = spec.kind == "band" ? red : steel
            if spec.flags.contains("aroundKnees") {
                // A mini band looped round both legs just above the knees: a strap in front, one behind.
                let a = s.L.knee + (s.L.hip - s.L.knee) * 0.16, b = s.R.knee + (s.R.hip - s.R.knee) * 0.16
                let side = normed(a - b), front = normed(normed(s.L.knee - s.L.hip).cross(side))
                let ring = stride(from: 0.0, to: 360, by: 20).map { deg -> V3 in
                    let t = deg * .pi / 180
                    return (cos(t) >= 0 ? a : b) + side * (cos(t) * 6.6) + front * (sin(t) * 6.6)
                }
                m.tube(ring + [ring[0]], 1.3, colour)
            } else if spec.flags.contains("toFootL") || spec.flags.contains("toFootR") {
                let l = s.limb(spec.flags.contains("toFootL") ? "L" : "R"), sole = (l.ankle + l.toe) * 0.5
                m.tube([grip("L"), sole, grip("R")], 0.9, colour)
            } else if spec.flags.contains("loopFeet") {
                m.capsule(grip("hands"), (s.L.ankle + s.R.ankle) * 0.5, 1, 1, colour)
            } else if spec.flags.contains("underFeet") || spec.flags.contains("underHands") {
                let feet = (s.L.ankle + s.R.ankle) * 0.5
                for side in ["L", "R"] {
                    let g = grip(side), ankle = s.limb(side).ankle
                    let floor = spec.flags.contains("underFeet")
                        ? V3(feet.x + (ankle.x - feet.x) * 0.5, 0.8, feet.z + (ankle.z - feet.z) * 0.5) : V3(g.x, 0.8, g.z)
                    m.capsule(g, floor, 0.9, 0.9, colour)
                }
            } else if let to = spec.to {
                let feet = (s.L.ankle + s.R.ankle) / 2
                let target = V3(feet.x, 0, feet.z) + fwFlat * to[0] + V3(0, to[1], 0) + azFlat * (to.count > 2 ? to[2] : 0)
                m.capsule(at, target, 0.9, 0.9, colour)
                if spec.kind == "cable" { m.ball(target, 3, plate) }
            } else {
                m.capsule(grip("L"), grip("R"), 0.9, 0.9, colour)
            }
        case "landmine":
            let pivot = V3(oneGrip.x, 0, oneGrip.z) + fwFlat * 95
            let axis = normed(oneGrip - pivot)
            m.capsule(oneGrip + axis * 4, pivot, 1.3, 1.1, steel)
            m.disc(oneGrip - axis * 9, axis, 10, 1.5, plate)
        case "hockeystick":
            let leftTop = spec.flags.contains("leftTop")
            let top = grip(leftTop ? "L" : "R"), bottom = grip(leftTop ? "R" : "L")
            let dir = normed(bottom - top), length = spec.numbers["length"] ?? 128
            let toIce = dir.y < -0.15 ? (top.y - 1) / -dir.y : .infinity
            let heel = top + dir * min(length - 10, toIce)
            m.capsule(top - dir * 6, heel, 1.4, 1.2, plate)
            // The blade: a flat board standing on its edge at the end of the shaft.
            let blade = normed(fwFlat - dir * fwFlat.dot(dir)), edge = normed(dir - blade * dir.dot(blade)), thick = normed(blade.cross(edge))
            let low = heel + edge * 0.6
            m.sheet([low - blade * 1.5, low + blade * 15, low + blade * 16.5 - edge * 3, low + blade * 14.5 - edge * 5.2, low - blade * 1.5 - edge * 5.2], 0.8, plate)
            _ = thick
            if spec.flags.contains("puck") {
                let puck = heel + blade * 9 + fwFlat * 5
                if spec.flags.contains("ball") { m.ball(V3(puck.x, 3.6, puck.z), 3.6, red) }
                else { m.disc(V3(puck.x, 1, puck.z), V3(0, 1, 0), 3.4, 1, p(pal.shoe, 4)) }
            }
        case "lacrosse2":
            let lo = grip("L"), dir = normed(grip("R") - lo)
            let face = normed(fwFlat - dir * fwFlat.dot(dir))
            let reach = spec.numbers["head"] ?? RigBones.lacrosseHead
            m.capsule(lo + dir * (reach - 104), lo + dir * (reach - 7), 1.3, 1.3, plate)
            let head = lo + dir * reach
            m.hoop(head, face, 6.2, 1.1, steel, stretch: (dir, 1.35))
            let net = paint(pal.steel, 4, .thin), sideways = normed(dir.cross(face))
            for k in [-3.5, 0, 3.5] {
                m.tube([head + sideways * k - dir * 7, head + sideways * k - face * 2.5, head + sideways * k + dir * 7], 0.3, net)
                m.tube([head + dir * (k * 1.4) - sideways * 5.5, head + dir * (k * 1.4) - face * 2.5, head + dir * (k * 1.4) + sideways * 5.5], 0.3, net)
            }
        case "bat2":
            let lo = grip("L"), dir = normed(grip("R") - lo)
            m.capsule(lo - dir * 3, lo + dir * 22, 1.3, 1.5, wood)
            m.capsule(lo + dir * 22, lo + dir * 62, 1.5, 3.0, wood)
            m.disc(lo - dir * 4, dir, 2, 0.7, wood)
        case "wheel":
            let c = grip("hands") + V3(0, -3, 0)
            m.disc(c, lateral, 7, 1.8, plate)
            m.capsule(c + lateral * 13, c - lateral * 13, 1.3, 1.3, steel)
        case "oar2":
            let handle = (grip("L") + grip("R")) / 2
            let pin = s.pelvis + rootFwd * 8 + V3(0, 12, 0) - rootLat * 70
            let dir = normed(pin - handle), tip = handle + dir * 260
            m.capsule(handle - dir * 10, tip, 1.3, 1.3, steel)
            m.ellipsoid(tip - dir * 20, dir * 22, V3(0, 5, 0), normed(dir.cross(V3(0, 1, 0))) * 1.2, red)
        case "skateboard":
            let mid = (s.L.toe + s.R.heel) / 2, along = normed(s.L.toe - s.R.heel)
            let side = normed(along.cross(V3(0, 1, 0))), up = normed(side.cross(along))
            m.ellipsoid(mid - up * 1.4, along * 43, up * 1.4, side * 10, plate)
            for k in [28.0, -28.0] {
                m.capsule(mid + along * k - up * 4.5 + side * 7, mid + along * k - up * 4.5 - side * 7, 1, 1, steel)
                for σ in [1.0, -1.0] { m.disc(mid + along * k - up * 5.5 + side * (σ * 7.5), side, 2.8, 1.4, p(pal.red, 2)) }
            }
        case "skis":
            skis(&m, s, spec, pal, steel, red)
        case "bowlingballs":
            for side in ["L", "R"] { m.ball(grip(side) + V3(0, -10.5, 0), 10.8, p("#1E1E22")) }
        case "bow2":
            let g = grip("L"), hand = grip("R")
            let up = normed(s.chest.apply(V3(0, 1, 0))), toBack = normed(hand - g)
            let tipU = g + up * 64 + toBack * 10, tipD = g - up * 64 + toBack * 10
            m.tube([tipU, g + up * 50 - toBack * 1, g + up * 34 - toBack * 3, g, g - up * 34 - toBack * 3, g - up * 50 - toBack * 1, tipD], 1.4, plate)
            let reach = (hand - g).length, onString = reach < 86, drawn = onString && reach > 34
            let string = onString ? hand : g + toBack * 12
            m.tube([tipU, string, tipD], 0.35, paint(pal.steel, 4, .thin))
            if drawn { m.capsule(hand, g - toBack * 8, 0.6, 0.6, red) }
        case "rifle2":
            let butt = s.R.shoulder + chestFwd * 6 - s.chest.apply(V3(0, 1, 0)) * 2
            let rest = grip("L") + V3(0, 3, 0), dir = normed(rest - butt)
            let dowel = spec.flags.contains("dowel"), muzzle = rest + dir * (dowel ? 50 : 60)
            if dowel { m.capsule(butt, muzzle, 1.3, 1.3, wood) } else {
                m.capsule(butt, butt + dir * 34, 3.6, 2.4, wood)
                m.capsule(butt + dir * 30, muzzle, 1.6, 1.3, plate)
            }
        case "flag":
            let lo = grip("L"), dir = normed(grip("R") - lo), top = lo + dir * 150
            m.capsule(lo - dir * 24, top, 1.1, 1.1, steel)
            let across = normed(fwFlat - dir * fwFlat.dot(dir))
            m.sheet([top, top - dir * 56, top - dir * 56 + across * 44, top + across * 44], 0.5, red)
        case "horn":
            let hf = s.headFrame.apply(V3(1, 0, 0)), hu = s.headFrame.apply(V3(0, 1, 0))
            let mouth = s.head + hf * 9.5 - hu * 3, brass = p("#C9A227")
            m.capsule(mouth, mouth + hf * 34, 1.2, 1.6, brass)
            m.capsule(mouth + hf * 32, mouth + hf * 42, 1.6, 6.5, brass, openEnd: true)
            m.hoop(mouth + hf * 18 - hu * 4, normed(hf.cross(hu)), 4.5, 1, brass)
        case "towels":
            for side in ["L", "R"] { m.capsule(grip(side) + V3(0, -6, 0), grip(side) + V3(0, 24, 0), 2.4, 2.4, p("#E8E6DF")) }
        case "map":
            let g = grip("L"), fw = normed(chestFwd), up = normed(s.chest.apply(V3(0, 1, 0))), lat = normed(lateral)
            let c = g + up * 5 - lat * 5
            m.sheet([(-7.0, -9.0), (7, -9), (7, 9), (-7, 9)].map { c + lat * $0.0 + up * $0.1 }, 0.4, p("#F2EFE6"))
            for k in [0.6, -0.6] { m.tube([c + fw * k - lat * 5 - up * 2, c + fw * k + up * 1, c + fw * k + lat * 4 + up * 5], 0.5, paint(pal.red, 4, .thin)) }
        case "kickboard":
            let c = grip("hands") + fwFlat * 12
            m.slab(c, fwFlat * 14, V3(0, 1.5, 0), azFlat * 14, red)
        case "pad":
            let c = grip("hands") + fwFlat * 8
            m.slab(c - V3(0, 1, 0), fwFlat * 4, V3(0, 23, 0), azFlat * 16, red)
        case "jumprope":
            // Under the feet while they are off the floor, over the head while they stand on it.
            let a = grip("L"), b = grip("R"), toes = min(s.L.toe.y, s.R.toe.y)
            let low = toes > 2.5 ? 1 : max(s.L.shoulder.y, s.R.shoulder.y) + 40
            let points = (0...24).map { i -> V3 in
                let t = Double(i) / 24, along = a * (1 - t) + b * t, sag = sin(t * .pi)
                return V3(along.x, along.y + (low - along.y) * sag, along.z) + fwFlat * (6 * sag)
            }
            m.tube(points, 0.7, red)
        case "wristroller":
            let a = grip("L"), b = grip("R"), mid = (a + b) / 2, low = mid + V3(0, -(spec.numbers["drop"] ?? 30), 0)
            m.capsule(a + (a - b) * 0.2, b + (b - a) * 0.2, 1.5, 1.5, steel)
            m.capsule(mid, low, 0.5, 0.5, paint(pal.steel, 4, .thin))
            m.disc(low, V3(1, 0, 0), 6, 1.6, plate)
        case "rope":
            let points = (0...20).map { k -> V3 in
                let i = Double(k) / 2
                return at + fwFlat * (i * 8) + V3(0, -at.y * (i / 10) * 0.9 + sin(i * 1.3 + (spec.numbers["phase"] ?? 0)) * 4, 0)
            }
            m.tube(points, 1.4, red)
        default:
            break
        }
    }

    private func skis(_ m: inout ToonMesh, _ s: RigSkeleton, _ spec: RigImplementSpec, _ pal: RigPalette, _ steel: ToonPaint, _ red: ToonPaint) {
        for (n, l) in [s.L, s.R].enumerated() {
            let fd = normed(l.footDir), raised = l.foot.apply(V3(0, 1, 0))
            let fu = normed(raised - fd * raised.dot(fd)), fl = normed(fd.cross(fu))
            let sole = l.ankle - fu * 0.2
            // Right under the boot, long in front, the tip turned up.
            let ski: [(x: Double, lift: Double, w: Double)] = [(-45, 0.6, 2.6), (-40, 0, 3.4), (0, 0, 3), (60, 0, 3.4), (78, 0.6, 3.6), (88, 3, 2.9), (94, 6.2, 1.2)]
            m.loft(ski.map { row in
                [(-1.0, 0.0), (1, 0), (1, -1.5), (-1, -1.5)].map { sole + fd * row.x + fl * ($0.0 * row.w) + fu * (row.lift + $0.1) }
            }, ToonPaint(pal.red, part: red.part + n * 2))
        }
        guard spec.flags.contains("poles") else { return }
        for (side, σ) in [("L", 1.0), ("R", -1.0)] {
            let g = RigShapes.implementPoint(s, side)
            // Beside the legs, pointing back; the tip never goes into the snow.
            let dir = normed(V3(0, -1, 0) + s.root.apply(V3(-1, 0, 0)) * 0.35 + s.root.apply(V3(0, 0, 1)) * (σ * 0.12))
            let length = min(104, max(40, (g.y - s.floor - 0.5) / -dir.y))
            let tip = g + dir * length
            m.capsule(g - dir * 6, g + dir * 3, 1.5, 1.5, ToonPaint(pal.plate, part: steel.part))
            m.capsule(g, tip, 0.9, 0.6, steel)
            m.disc(tip - dir * 5, dir, 3, 0.5, ToonPaint(pal.plate, part: steel.part))
        }
    }

    // MARK: The ball

    private func addBall(_ c: V3, _ spec: RigBallSpec, _ s: RigSkeleton, _ pal: RigPalette) {
        let fw = normed(V3(s.root.apply(V3(1, 0, 0)).x, 0, s.root.apply(V3(1, 0, 0)).z)), side = s.root.apply(V3(0, 0, 1))
        let colour = RigShapes.ballColors[spec.color] ?? pal.red
        let paint = ToonPaint(colour, part: Part.ball)
        add("ball") { m in
            switch spec.shape {
            case "arrow": m.capsule(c - fw * 30, c + fw * 30, 0.7, 0.7, ToonPaint(pal.red, part: Part.ball))
            case "shuttle":
                m.capsule(c, c + V3(0, spec.r * 3.8, 0), spec.r * 0.8, spec.r * 2.2, ToonPaint("#E9E9EE", part: Part.ball), openEnd: true)
                m.ball(c, spec.r, ToonPaint(pal.red, part: Part.ball))
            case "puck": m.disc(c + V3(0, 1 - spec.r, 0), V3(0, 1, 0), spec.r, 1, ToonPaint(pal.shoe, part: Part.ball))
            case "disc": m.disc(c, V3(0, 1, 0) + side * 0.2, 10.5, 0.9, paint)
            case "flag":
                let up = normed(V3(0, 1, 0) + fw * 0.25), across = normed(fw + side), top = c + up * 150
                m.capsule(c - up * 20, top, 1.1, 1.1, ToonPaint(pal.steel, part: Part.ball))
                m.sheet([top, top - up * 56, top - up * 56 + across * 44, top + across * 44], 0.5, ToonPaint(pal.red, part: Part.ball + 1))
            case "baton":
                let up = normed(V3(0, 1, 0) + fw * 0.35)
                m.capsule(c - up * 14, c + up * 14, 1.9, 1.9, paint)
            default: m.ball(c, spec.r, paint)
            }
        }
    }
}
#endif
