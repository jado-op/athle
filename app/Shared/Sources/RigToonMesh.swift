#if canImport(SceneKit) && !os(watchOS)
import Foundation
import SceneKit

/// The paint of one part: exactly two flat tones (light and shade), the part
/// it belongs to (outlines are drawn where one part lies in front of another),
/// and how the outline treats it.
struct ToonPaint {
    enum Kind: Float {
        case solid = 0
        /// The floor shadow: see-through, never outlined itself.
        case shadow = 1
        /// Never tinted by the water in front of it (the pool deck).
        case dry = 2
        /// Too thin to carry an outline (a bowstring, a cord).
        case thin = 3
    }

    var lit: UInt32
    var shade: UInt32
    var part: Int
    var kind: Kind = .solid

    init(_ lit: String, _ shade: String, part: Int, kind: Kind = .solid) {
        self.lit = Self.rgb(lit)
        self.shade = Self.rgb(shade)
        self.part = part
        self.kind = kind
    }

    /// One colour: its shade is the same colour a step darker.
    init(_ colour: String, part: Int, kind: Kind = .solid) {
        self.init(colour, Self.mix(colour, "#101218", 0.2), part: part, kind: kind)
    }

    static func rgb(_ hex: String) -> UInt32 { UInt32(hex.dropFirst(), radix: 16) ?? 0 }

    static func mix(_ a: String, _ b: String, _ t: Double) -> String {
        let x = rgb(a), y = rgb(b)
        func channel(_ shift: UInt32) -> UInt32 {
            let p = Double((x >> shift) & 255), q = Double((y >> shift) & 255)
            return UInt32((p + (q - p) * t).rounded()) << shift
        }
        return String(format: "#%06X", channel(16) | channel(8) | channel(0))
    }
}

/// Builds solid bodies straight from the rig's 3D points: rounded cones,
/// discs, rings, boxes, lofts. World space throughout, so the parts sit
/// exactly where the skeleton is.
struct ToonMesh {
    private(set) var positions: [SCNVector3] = []
    private(set) var normals: [SCNVector3] = []
    /// Per vertex: light colour, shade colour, part, kind (read by the shader).
    private(set) var paints: [Float] = []
    private(set) var indices: [Int32] = []

    var isEmpty: Bool { indices.isEmpty }

    private mutating func vertex(_ p: V3, _ n: V3, _ paint: ToonPaint) -> Int32 {
        positions.append(SCNVector3(p.x, p.y, p.z))
        normals.append(SCNVector3(n.x, n.y, n.z))
        paints += [Float(paint.lit), Float(paint.shade), Float(paint.part), paint.kind.rawValue]
        return Int32(positions.count - 1)
    }

    private mutating func triangle(_ a: Int32, _ b: Int32, _ c: Int32) { indices += [a, b, c] }

    /// Two axes at right angles to `axis`.
    static func frame(_ axis: V3) -> (u: V3, v: V3) {
        let n = normed(axis)
        let helper = abs(n.y) < 0.9 ? V3(0, 1, 0) : V3(1, 0, 0)
        let u = normed(n.cross(helper))
        return (u, n.cross(u))
    }

    /// A surface from rows of points, each row a closed ring of the same length.
    mutating func skin(_ rows: [[(p: V3, n: V3)]], _ paint: ToonPaint) {
        var ids: [[Int32]] = []
        for row in rows { ids.append(row.map { vertex($0.p, $0.n, paint) }) }
        for r in 0..<max(0, ids.count - 1) {
            let count = ids[r].count
            for i in 0..<count {
                let j = (i + 1) % count
                triangle(ids[r][i], ids[r + 1][i], ids[r + 1][j])
                triangle(ids[r][i], ids[r + 1][j], ids[r][j])
            }
        }
    }

    /// A flat face inside a ring of points.
    mutating func face(_ ring: [V3], _ normal: V3, _ paint: ToonPaint) {
        guard ring.count >= 3 else { return }
        let centre = ring.reduce(V3.zero, +) / Double(ring.count)
        let c = vertex(centre, normal, paint)
        let ids = ring.map { vertex($0, normal, paint) }
        for i in ids.indices { triangle(c, ids[i], ids[(i + 1) % ids.count]) }
    }

    /// A cone with round ends (the solid hull of two balls) — the 3D form of
    /// RigShapes.capsule. `openEnd` cuts it straight at `b` (a sleeve's hem).
    mutating func capsule(_ a: V3, _ b: V3, _ ra: Double, _ rb: Double, _ paint: ToonPaint, openEnd: Bool = false, around: Int = 24) {
        let length = (b - a).length
        guard length > 1e-6 else { return ball(a, max(ra, rb), paint) }
        let axis = (b - a) / length
        let (u, v) = Self.frame(axis)
        // Where both balls share a tangent.
        let tilt = asin(min(max((ra - rb) / length, -0.999), 0.999))
        func ring(_ centre: V3, _ r: Double, _ angle: Double) -> [(p: V3, n: V3)] {
            (0..<around).map { i in
                let t = Double(i) / Double(around) * .pi * 2
                let n = (u * cos(t) + v * sin(t)) * cos(angle) + axis * sin(angle)
                return (centre + n * r, n)
            }
        }
        let steps = 8
        var rows: [[(p: V3, n: V3)]] = []
        for i in 0...steps { rows.append(ring(a, ra, -.pi / 2 + (tilt + .pi / 2) * Double(i) / Double(steps))) }
        if openEnd {
            let hem = ring(b, rb, tilt)
            rows.append(hem)
            skin(rows, paint)
            face(hem.map(\.p), axis, paint)
        } else {
            for i in 0...steps { rows.append(ring(b, rb, tilt + (.pi / 2 - tilt) * Double(i) / Double(steps))) }
            skin(rows, paint)
        }
    }

    mutating func ball(_ c: V3, _ r: Double, _ paint: ToonPaint) { ellipsoid(c, V3(r, 0, 0), V3(0, r, 0), V3(0, 0, r), paint) }

    /// A ball stretched along three axes (each as long as its radius).
    mutating func ellipsoid(_ c: V3, _ x: V3, _ y: V3, _ z: V3, _ paint: ToonPaint, from: Double = -90, to: Double = 90) {
        let rx = x.length, ry = y.length, rz = z.length
        let nx = x / rx, ny = y / ry, nz = z / rz
        var rows: [[(p: V3, n: V3)]] = []
        let steps = 16, around = 28
        for i in 0...steps {
            let lat = (from + (to - from) * Double(i) / Double(steps)) * .pi / 180
            rows.append((0..<around).map { k in
                let t = Double(k) / Double(around) * .pi * 2
                let a = cos(lat) * cos(t), b = sin(lat), d = cos(lat) * sin(t)
                return (c + x * a + y * b + z * d, normed(nx * (a / rx) + ny * (b / ry) + nz * (d / rz)))
            })
        }
        skin(rows, paint)
    }

    /// A round plate: centre, axis, radius and half its thickness.
    mutating func disc(_ c: V3, _ axis: V3, _ r: Double, _ half: Double, _ paint: ToonPaint, around: Int = 36) {
        let n = normed(axis)
        let (u, v) = Self.frame(n)
        let dirs = (0..<around).map { i -> V3 in
            let t = Double(i) / Double(around) * .pi * 2
            return u * cos(t) + v * sin(t)
        }
        skin([dirs.map { (c - n * half + $0 * r, $0) }, dirs.map { (c + n * half + $0 * r, $0) }], paint)
        face(dirs.map { c + n * half + $0 * r }, n, paint)
        face(dirs.map { c - n * half + $0 * r }, -n, paint)
    }

    /// A hoop: a wheel's tyre, a racket's frame. `stretch` makes it an oval along an axis.
    mutating func hoop(_ c: V3, _ axis: V3, _ r: Double, _ tube: Double, _ paint: ToonPaint, stretch: (along: V3, by: Double)? = nil, around: Int = 44) {
        let n = normed(axis)
        var (u, v) = Self.frame(n)
        var ku = 1.0
        if let stretch { u = normed(stretch.along - n * stretch.along.dot(n)); v = n.cross(u); ku = stretch.by }
        var rows: [[(p: V3, n: V3)]] = []
        for k in 0...10 {
            let a = Double(k) / 10 * .pi * 2
            rows.append((0..<around).map { i in
                let t = Double(i) / Double(around) * .pi * 2
                let out = normed(u * (cos(t) / ku) + v * sin(t))
                let centre = c + u * (cos(t) * r * ku) + v * (sin(t) * r)
                let normal = out * cos(a) + n * sin(a)
                return (centre + normal * tube, normal)
            })
        }
        skin(rows, paint)
    }

    /// A flat-sided solid from its eight corners, as (x0|x1, y0|y1, z0|z1):
    /// the top in the light tone, the sides in the shade.
    mutating func box(_ corner: (Int, Int, Int) -> V3, _ paint: ToonPaint) {
        let centre = (0..<8).map { corner($0 & 1, ($0 >> 1) & 1, ($0 >> 2) & 1) }.reduce(V3.zero, +) / 8
        for side in 0..<2 {
            let faces = [
                [corner(side, 0, 0), corner(side, 1, 0), corner(side, 1, 1), corner(side, 0, 1)],
                [corner(0, side, 0), corner(1, side, 0), corner(1, side, 1), corner(0, side, 1)],
                [corner(0, 0, side), corner(1, 0, side), corner(1, 1, side), corner(0, 1, side)],
            ]
            for ring in faces {
                var n = normed((ring[1] - ring[0]).cross(ring[2] - ring[0]))
                let mid = ring.reduce(V3.zero, +) / 4
                if n.dot(mid - centre) < 0 { n = -n }
                var tone = paint
                if n.y > 0.5 { tone.shade = tone.lit } else { tone.lit = tone.shade }
                face(ring, n, tone)
            }
        }
    }

    /// A box around `c` with three half-axes.
    mutating func slab(_ c: V3, _ x: V3, _ y: V3, _ z: V3, _ paint: ToonPaint) {
        box({ i, j, k in c + x * Double(i * 2 - 1) + y * Double(j * 2 - 1) + z * Double(k * 2 - 1) }, paint)
    }

    /// A flat outline given a little thickness (a flag's silk, a map, a board).
    mutating func sheet(_ ring: [V3], _ half: Double, _ paint: ToonPaint) {
        guard ring.count >= 3 else { return }
        let centre = ring.reduce(V3.zero, +) / Double(ring.count)
        let n = normed((ring[1] - ring[0]).cross(ring[2] - ring[0]))
        face(ring.map { $0 + n * half }, n, paint)
        face(ring.map { $0 - n * half }, -n, paint)
        for i in ring.indices {
            let a = ring[i], b = ring[(i + 1) % ring.count]
            var out = normed((b - a).cross(n))
            if out.dot((a + b) / 2 - centre) < 0 { out = -out }
            face([a + n * half, b + n * half, b - n * half, a - n * half], out, paint)
        }
    }

    /// A bent round bar through points (a rope, a frame, a racket's shaft).
    mutating func tube(_ points: [V3], _ r: Double, _ paint: ToonPaint) {
        for i in 0..<max(0, points.count - 1) { capsule(points[i], points[i + 1], r, r, paint, around: 12) }
    }

    /// A shape drawn through cross-sections: each row a ring of points (the
    /// torso, a shoe). Normals follow the surface; both ends are closed.
    /// `plain` ignores the swell along the way, so the shade falls in one clean strip.
    mutating func loft(_ rings: [[V3]], _ paint: ToonPaint, plain: Bool = false) {
        guard rings.count >= 2, let count = rings.first?.count, count >= 3 else { return }
        let centres = rings.map { $0.reduce(V3.zero, +) / Double(count) }
        let axis = normed(centres[centres.count - 1] - centres[0])
        var rows: [[(p: V3, n: V3)]] = []
        for r in rings.indices {
            let below = rings[max(r - 1, 0)], above = rings[min(r + 1, rings.count - 1)]
            rows.append((0..<count).map { i in
                let along = above[i] - below[i]
                let around = rings[r][(i + 1) % count] - rings[r][(i + count - 1) % count]
                var n = normed(along.cross(around))
                if n.dot(rings[r][i] - centres[r]) < 0 { n = -n }
                if plain { n = normed(n - axis * n.dot(axis)) }
                return (rings[r][i], n)
            })
        }
        skin(rows, paint)
        face(rings[0], normed(centres[0] - centres[1]), paint)
        face(rings[rings.count - 1], normed(centres[centres.count - 1] - centres[centres.count - 2]), paint)
    }

    func node(named name: String, material: SCNMaterial) -> SCNNode {
        let sources = [
            SCNGeometrySource(vertices: positions),
            SCNGeometrySource(normals: normals),
            SCNGeometrySource(data: paints.withUnsafeBytes { Data($0) }, semantic: .color, vectorCount: positions.count,
                              usesFloatComponents: true, componentsPerVector: 4, bytesPerComponent: 4, dataOffset: 0, dataStride: 16),
        ]
        let geometry = SCNGeometry(sources: sources, elements: [SCNGeometryElement(indices: indices, primitiveType: .triangles)])
        geometry.materials = [material]
        let node = SCNNode(geometry: geometry)
        node.name = name
        return node
    }
}
#endif
