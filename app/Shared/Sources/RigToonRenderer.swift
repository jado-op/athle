#if canImport(SceneKit) && !os(watchOS)
import CoreGraphics
import Foundation
import Metal
import SceneKit
import SwiftUI

/// Draws a still of the rig as a flat picture: SceneKit places the solid parts
/// with a real depth buffer, then one full-screen step turns that into two
/// flat tones a part with a dark line round the figure and wherever one part
/// lies in front of another (a jump in depth, so never across a joint).
final class RigToonRenderer: @unchecked Sendable {
    static let shared = RigToonRenderer()

    /// The outline's look, in one place.
    private enum Look {
        /// Line width in rig units (the head is 18 wide), and its limits in pixels at 3x.
        static let line = 0.75
        static let thinnest = 1.5, thickest = 5.0
        /// Samples a pixel, each way (2 → 4 samples, 3 → 9).
        static let samples = 3
        static let inkLight = "#0E0F13", inkDark = "#08090B"
    }

    private let device: MTLDevice?
    private let queue: MTLCommandQueue?
    private let renderer: SCNRenderer?
    private let compose: MTLRenderPipelineState?
    private let program = SCNProgram()
    private let lock = NSLock()

    private init() {
        guard let device = MTLCreateSystemDefaultDevice(), let queue = device.makeCommandQueue(),
              let library = try? device.makeLibrary(source: Self.shaders, options: nil) else {
            self.device = nil; queue = nil; renderer = nil; compose = nil
            return
        }
        self.device = device
        self.queue = queue
        renderer = SCNRenderer(device: device, options: nil)
        program.library = library
        program.vertexFunctionName = "rig_part_vertex"
        program.fragmentFunctionName = "rig_part_fragment"
        program.isOpaque = true
        let d = MTLRenderPipelineDescriptor()
        d.vertexFunction = library.makeFunction(name: "rig_quad_vertex")
        d.fragmentFunction = library.makeFunction(name: "rig_toon_fragment")
        d.colorAttachments[0].pixelFormat = .rgba8Unorm
        compose = try? device.makeRenderPipelineState(descriptor: d)
    }

    /// False on a device without Metal: the painted shapes stand in.
    var works: Bool { compose != nil }

    /// Draws one still. `frame` is the camera box RigFraming gives (rig units, y down).
    /// `fixture: false` leaves the wall, bench or net out (tools/rig-render-mac measures what it hides).
    func image(_ s: RigSkeleton, playback: RigPlayback, frame: CGRect, width: Int, height: Int, scheme: ColorScheme, fixture: Bool = true) -> CGImage? {
        guard let device, let queue, let renderer, let compose, width > 0, height > 0, frame.width > 0, frame.height > 0 else { return nil }
        lock.lock()
        defer { lock.unlock() }

        let palette = RigPalette.forScheme(scheme)
        let material = SCNMaterial()
        material.program = program
        material.isDoubleSided = true
        material.blendMode = .replace
        let toon = RigToonScene(s, playback: playback, palette: palette, scheme: scheme, material: material, fixture: fixture)
        let scene = SCNScene()
        scene.rootNode.addChildNode(toon.root)

        // The same projection as RigProjection: straight on, tipped 8° down, no perspective.
        let scale = min(Double(width) / frame.width, Double(height) / frame.height)
        let c = RigProjection.c, sn = RigProjection.s
        let up = V3(0, c, -sn), back = V3(0, sn, c)
        let eye = V3(frame.midX, 0, 0) - up * frame.midY + back * 2000
        let camera = SCNNode()
        camera.camera = SCNCamera()
        camera.camera?.usesOrthographicProjection = true
        camera.camera?.orthographicScale = Double(height) / scale / 2
        camera.camera?.zNear = 200
        camera.camera?.zFar = 3800
        camera.simdPosition = SIMD3(Float(eye.x), Float(eye.y), Float(eye.z))
        camera.simdEulerAngles = SIMD3(Float(-RigViews.pitch * .pi / 180), 0, 0)
        scene.rootNode.addChildNode(camera)
        renderer.scene = scene
        renderer.pointOfView = camera
        defer { renderer.scene = nil; renderer.pointOfView = nil }

        let samples = Look.samples
        let w = width * samples, h = height * samples
        let parts = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba32Float, width: w, height: h, mipmapped: false)
        parts.usage = [.renderTarget, .shaderRead]
        parts.storageMode = .private
        let depth = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .depth32Float, width: w, height: h, mipmapped: false)
        depth.usage = .renderTarget
        depth.storageMode = .private
        let out = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba8Unorm, width: width, height: height, mipmapped: false)
        out.usage = .renderTarget
        #if os(macOS)
        out.storageMode = .managed
        #else
        out.storageMode = .shared
        #endif
        guard let partsTexture = device.makeTexture(descriptor: parts), let depthTexture = device.makeTexture(descriptor: depth),
              let outTexture = device.makeTexture(descriptor: out), let commands = queue.makeCommandBuffer() else { return nil }

        let first = MTLRenderPassDescriptor()
        first.colorAttachments[0].texture = partsTexture
        first.colorAttachments[0].loadAction = .clear
        first.colorAttachments[0].clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)
        first.colorAttachments[0].storeAction = .store
        first.depthAttachment.texture = depthTexture
        first.depthAttachment.loadAction = .clear
        first.depthAttachment.storeAction = .dontCare
        renderer.render(atTime: 0, viewport: CGRect(x: 0, y: 0, width: w, height: h), commandBuffer: commands, passDescriptor: first)

        let second = MTLRenderPassDescriptor()
        second.colorAttachments[0].texture = outTexture
        second.colorAttachments[0].loadAction = .clear
        second.colorAttachments[0].clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)
        second.colorAttachments[0].storeAction = .store
        guard let encoder = commands.makeRenderCommandEncoder(descriptor: second) else { return nil }
        encoder.setRenderPipelineState(compose)
        encoder.setFragmentTexture(partsTexture, index: 0)
        func rgba(_ hex: String, _ a: Double) -> SIMD4<Float> {
            let v = ToonPaint.rgb(hex)
            return SIMD4(Float((v >> 16) & 255) / 255, Float((v >> 8) & 255) / 255, Float(v & 255) / 255, Float(a))
        }
        func row(_ y: Double) -> Float { Float(Double(height) / 2 + (y - frame.midY) * scale) }
        func column(_ x: Double) -> Float { Float(Double(width) / 2 + (x - frame.midX) * scale) }
        let line = min(max(Look.line * scale, Look.thinnest), Look.thickest)
        var look = ToonUniforms(
            ink: rgba(scheme == .dark ? Look.inkDark : Look.inkLight, 1),
            shadow: SIMD4(0, 0, 0, scheme == .dark ? 0.35 : 0.12),
            ground: toon.ground.map { rgba($0, 1) } ?? SIMD4(repeating: 0),
            water: toon.water.map { rgba($0.colour, $0.behind) } ?? SIMD4(repeating: 0),
            groundSpan: SIMD4(column(frame.minX), column(frame.maxX), row(0), 1.8),
            waterLine: SIMD4(toon.water.map { row(-$0.level) } ?? .greatestFiniteMagnitude, Float(toon.water?.inFront ?? 0),
                             toon.water?.line == true ? 0.9 : 0, Float(0.6 * scale)),
            line: Float(line * Double(samples)), unitsPerSample: Float(1 / (scale * Double(samples))), samples: Int32(samples), pad: 0
        )
        encoder.setFragmentBytes(&look, length: MemoryLayout<ToonUniforms>.stride, index: 0)
        encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4)
        encoder.endEncoding()
        #if os(macOS)
        if let blit = commands.makeBlitCommandEncoder() { blit.synchronize(resource: outTexture); blit.endEncoding() }
        #endif
        commands.commit()
        commands.waitUntilCompleted()
        guard commands.status == .completed else { return nil }

        let stride = width * 4
        var bytes = [UInt8](repeating: 0, count: stride * height)
        outTexture.getBytes(&bytes, bytesPerRow: stride, from: MTLRegionMake2D(0, 0, width, height), mipmapLevel: 0)
        guard let provider = CGDataProvider(data: Data(bytes) as CFData), let space = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        return CGImage(width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: stride, space: space,
                       bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue), provider: provider,
                       decode: nil, shouldInterpolate: true, intent: .defaultIntent)
    }

    /// Mirrors `Look` in the shader below, field for field.
    private struct ToonUniforms {
        var ink, shadow, ground, water, groundSpan, waterLine: SIMD4<Float>
        var line: Float
        var unitsPerSample: Float
        var samples: Int32
        var pad: Int32
    }

    // MARK: Shaders

    /// Compiled on first use, so the app, its tests and the Mac tool share one source.
    private static let shaders = """
    #include <metal_stdlib>
    using namespace metal;

    struct Node { float4x4 modelViewTransform; float4x4 modelViewProjectionTransform; float4x4 normalTransform; };
    struct PartIn { float3 position [[attribute(0)]]; float3 normal [[attribute(1)]]; float4 paint [[attribute(3)]]; };
    struct PartOut { float4 position [[position]]; float3 normal; float depth; float4 paint [[flat]]; };

    vertex PartOut rig_part_vertex(PartIn in [[stage_in]], constant Node& scn_node [[buffer(1)]]) {
        PartOut o;
        o.position = scn_node.modelViewProjectionTransform * float4(in.position, 1);
        o.normal = (scn_node.normalTransform * float4(in.normal, 0)).xyz;
        o.depth = (scn_node.modelViewTransform * float4(in.position, 1)).z;
        o.paint = in.paint;
        return o;
    }

    // colour of the tone, depth (bigger = nearer), part + 1, kind + how far the surface faces the camera.
    fragment float4 rig_part_fragment(PartOut in [[stage_in]]) {
        float3 n = normalize(in.normal);
        if (n.z < 0) n = -n;
        const float3 light = normalize(float3(-0.5, 0.72, 0.62));
        bool lit = dot(n, light) > 0.16;
        return float4(lit ? in.paint.x : in.paint.y, in.depth, in.paint.z + 1, in.paint.w + clamp(n.z, 0.0, 0.99));
    }

    struct Quad { float4 position [[position]]; };
    vertex Quad rig_quad_vertex(uint i [[vertex_id]]) {
        const float2 p[4] = { float2(-1, -1), float2(1, -1), float2(-1, 1), float2(1, 1) };
        Quad o; o.position = float4(p[i], 0, 1); return o;
    }

    struct Look {
        float4 ink, shadow, ground, water, groundSpan, waterLine;
        float line; float unitsPerSample; int samples; int pad;
    };

    static float4 over(float4 top, float4 under) { return top + under * (1 - top.a); }
    static float4 pre(float4 c) { return float4(c.rgb * c.a, c.a); }

    static bool outlined(texture2d<float, access::read> parts, int2 at, float4 here, constant Look& u) {
        int2 size = int2(parts.get_width(), parts.get_height());
        bool empty = here.z < 0.5;
        int kind = empty ? -1 : int(here.w);
        // How steeply the surface under this point falls away.
        float nz = max(fract(here.w), 0.05);
        float slope = empty ? 0 : sqrt(1 - nz * nz) / nz;
        for (int ring = 1; ring <= 2; ring++) {
            float r = u.line * ring / 2;
            for (int k = 0; k < 16; k++) {
                float a = k * M_PI_F / 8;
                int2 q = at + int2(round(float2(cos(a), sin(a)) * r));
                if (any(q < 0) || any(q >= size)) continue;
                float4 there = parts.read(uint2(q));
                if (there.z < 0.5) continue;
                int other = int(there.w);
                if (other == 1 || other == 3) continue;
                if (empty || kind == 1) return true;
                float reach = r * u.unitsPerSample;
                bool same = abs(there.z - here.z) < 0.5;
                float step = same ? 3.2 + min(slope, 6.0) * reach : 1.1 + min(slope, 2.0) * reach;
                if (there.y - here.y > step) return true;
            }
        }
        return false;
    }

    fragment float4 rig_toon_fragment(Quad in [[stage_in]], texture2d<float, access::read> parts [[texture(0)]], constant Look& u [[buffer(0)]]) {
        float4 sum = 0;
        int n = u.samples;
        int2 base = int2(in.position.xy) * n;
        for (int j = 0; j < n; j++) for (int i = 0; i < n; i++) {
            int2 at = base + int2(i, j);
            float2 px = (float2(at) + 0.5) / n;
            float4 here = parts.read(uint2(at));
            int kind = here.z < 0.5 ? -1 : int(here.w);
            float4 c = 0;
            if (u.ground.a > 0 && px.x >= u.groundSpan.x && px.x <= u.groundSpan.y && abs(px.y - u.groundSpan.z) < u.groundSpan.w / 2) c = u.ground;
            bool under = px.y > u.waterLine.x;
            if (under) c = over(pre(u.water), c);
            if (kind == 1) c = over(pre(u.shadow), c);
            bool ink = outlined(parts, at, here, u);
            if (ink) c = float4(u.ink.rgb, 1);
            else if (kind >= 0 && kind != 1) {
                uint v = uint(here.x + 0.5);
                c = float4(float3((v >> 16) & 255, (v >> 8) & 255, v & 255) / 255.0, 1);
            }
            if (kind != 2) {
                if (under) c = over(pre(float4(u.water.rgb, u.waterLine.y)), c);
                if (abs(px.y - u.waterLine.x) < u.waterLine.w) c = over(pre(float4(u.water.rgb, u.waterLine.z)), c);
            }
            sum += c;
        }
        return sum / float(n * n);
    }
    """
}
#endif
