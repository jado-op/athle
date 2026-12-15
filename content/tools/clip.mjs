// Dev-only: finds clipping in every pose pattern — a body part through the
// floor, through another body part, through a fixture (wall, bench, box,
// bar, hurdle, roller, ball) or an implement through the body. Sampled over
// the whole cycle with the drawn thicknesses (rigDraw.js capsules).
//   node --max-old-space-size=6000 tools/clip.mjs [minDepth=3] [slug,…]
// Prints: depth | slug | t | what
import { POSE_PATTERNS } from '../src/poses.js';
import { applyOverrides } from './_override.mjs';
import { BONES, add, apply, dot, frameAt, implementHead, keyframeAt, norm, placeFixture, placeKeyframes, rotY, scale, sub } from '../src/rig3d.js';

applyOverrides(POSE_PATTERNS);
const minDepth = Number(process.argv[2] ?? 3);
const only = process.argv[3] ? new Set(process.argv[3].split(',')) : null;
const N = Number(process.env.SAMPLES ?? 48);

function segDist(p1, q1, p2, q2) {
  const d1 = sub(q1, p1), d2 = sub(q2, p2), r = sub(p1, p2);
  const a = dot(d1, d1), e = dot(d2, d2), f = dot(d2, r);
  const c = dot(d1, r), b = dot(d1, d2), den = a * e - b * b;
  const cl = (x) => Math.max(0, Math.min(1, x));
  let s = den > 1e-9 ? cl((b * f - c * e) / den) : 0;
  let t = e > 1e-9 ? (b * s + f) / e : 0;
  if (t < 0) { t = 0; s = a > 1e-9 ? cl(-c / a) : 0; } else if (t > 1) { t = 1; s = a > 1e-9 ? cl((b - c) / a) : 0; }
  const c1 = add(p1, d1, s), c2 = add(p2, d2, t);
  return { d: Math.hypot(...sub(c1, c2)), s, t, c1, c2 };
}

// Capsules as drawn (radius at each end).
function capsules(s) {
  const out = [];
  for (const k of ['L', 'R']) {
    const l = s[k];
    out.push({ n: `${k}thigh`, a: l.hip, b: l.knee, ra: 8.2, rb: 5.4, side: k, part: 'thigh' });
    out.push({ n: `${k}shin`, a: l.knee, b: l.ankle, ra: 5.2, rb: 3.2, side: k, part: 'shin' });
    out.push({ n: `${k}foot`, a: l.heel, b: l.toe, ra: 2.6, rb: 2, side: k, part: 'foot' });
    out.push({ n: `${k}upper`, a: l.shoulder, b: l.elbow, ra: 5, rb: 3.9, side: k, part: 'upper' });
    out.push({ n: `${k}fore`, a: l.elbow, b: l.wrist, ra: 3.8, rb: 2.7, side: k, part: 'fore' });
    out.push({ n: `${k}hand`, a: l.wrist, b: l.handTip, ra: 2.8, rb: 2.6, side: k, part: 'hand' });
  }
  out.push({ n: 'head', a: s.head, b: s.head, ra: BONES.headR, rb: BONES.headR, part: 'head' });
  return out;
}
const rAt = (c, u) => c.ra + (c.rb - c.ra) * u;

// Which pairs may never overlap deeply (adjacent segments share a joint).
const SELF = [
  ['shin', 'shin', 'x'], ['thigh', 'thigh', 'x'], ['foot', 'shin', 'x'], ['foot', 'foot', 'x'], ['shin', 'thigh', 'x'],
  ['fore', 'fore', 'x'], ['hand', 'fore', 'x'], ['fore', 'upper', 'x'],
  ['head', 'thigh'], ['head', 'shin'], ['head', 'fore'], ['head', 'hand'], ['head', 'upper'], ['head', 'foot'],
  ['fore', 'thigh'], ['fore', 'shin'], ['hand', 'thigh'], ['hand', 'shin'], ['upper', 'thigh'], ['upper', 'shin'],
  ['foot', 'thigh'], ['foot', 'fore'], ['foot', 'upper'],
];

// Torso: elliptical slices in the trunk frame (rigDraw TORSO).
const TORSO = [[0, 13.5, 8, 9.5], [0.18, 12.8, 9, 8.6], [0.45, 12.2, 8, 7.6], [0.72, 15, 10.2, 9], [0.9, 16, 8.8, 9.4], [1, 9, 5, 5.5]];
function torsoDepth(s, p) {
  const v = sub(p, s.pelvis);
  const x = dot(v, apply(s.trunk, [1, 0, 0])), y = dot(v, apply(s.trunk, [0, 1, 0])), z = dot(v, apply(s.trunk, [0, 0, 1]));
  const t = y / BONES.torso;
  if (t < 0.02 || t > 0.95) return 0;
  let i = 0; while (i < TORSO.length - 2 && TORSO[i + 1][0] < t) i++;
  const [t0, w0, f0, b0] = TORSO[i], [t1, w1, f1, b1] = TORSO[i + 1];
  const u = (t - t0) / (t1 - t0);
  const w = w0 + (w1 - w0) * u, dep = x >= 0 ? f0 + (f1 - f0) * u : b0 + (b1 - b0) * u;
  const q = Math.hypot(x / dep, z / w);
  return q < 1 ? (1 - q) * Math.min(w, dep) : 0;
}

function toBodyFn(origin, view) {
  const back = rotY(-view);
  return (p) => add(origin, apply(back, sub(p, origin)));
}

function check(p) {
  const finds = [];
  const flag = (depth, t, what) => { if (depth >= minDepth) finds.push([depth, t, what]); };
  let placed;
  try { placed = placeKeyframes(p); } catch { return [[99, 0, 'CRASH']]; }
  const fx = p.fixture ? placeFixture(p, placed) : null;
  const toBody = toBodyFn(keyframeAt(p, p.fixture?.placeFrom ?? 0, placed).pelvis, placed.view);
  let side0 = null;
  for (let n = 0; n < N; n++) {
    const t = n / N;
    let s;
    try { s = frameAt(p, t, placed); } catch { return [[99, t, 'CRASH']]; }
    const caps = capsules(s);
    const tt = t.toFixed(2);
    // Floor (surface keyframes stand on a box: skip the floor check there).
    const onSurface = p.keyframes.some((k) => k.surface) || p.fixture?.kind === 'water' || p.fixture?.kind === 'boat';
    if (!onSurface) for (const c of caps) {
      for (const u of [0, 0.5, 1]) {
        const q = add(c.a, sub(c.b, c.a), u);
        const d = -(q[1] - rAt(c, u)) - 1.5;
        if (d > 0) flag(d, tt, `floor:${c.n}`);
      }
      const tp = torsoLow(s);
      if (tp > 1.5) flag(tp - 1.5, tt, 'floor:torso');
    }
    // Self.
    for (const [pa, pb] of SELF) {
      for (const A of caps) for (const B of caps) {
        if (A.part !== pa || B.part !== pb || A === B) continue;
        if (pa === pb && A.side > B.side) continue;
        if (A.side === B.side && adjacent(A.part, B.part)) continue;
        const r = segDist(A.a, A.b, B.a, B.b);
        const pen = rAt(A, r.s) + rAt(B, r.t) - r.d;
        // A real overlap goes past the two surfaces touching: deeper than half the thinner part.
        const lim = 0.5 * Math.min(rAt(A, r.s), rAt(B, r.t)) * 2;
        if (pen > lim) flag(pen - lim, tt, `self:${A.n}~${B.n}`);
      }
    }
    // Limbs inside the torso (skip the roots by the shoulder and hip).
    for (const c of caps) {
      if (c.part === 'head') continue;
      const from = c.part === 'upper' || c.part === 'thigh' ? 0.55 : 0;
      for (let u = from; u <= 1.001; u += 0.25) {
        const q = add(c.a, sub(c.b, c.a), u);
        const d = torsoDepth(s, q) - rAt(c, u) * 0.2;
        if (d > 2) flag(d - 2, tt, `torso:${c.n}`);
      }
    }
    // Head into the torso (neck folding through).
    { const d = torsoDepth(s, s.head); if (d > 2) flag(d, tt, 'torso:head'); }

    // Fixtures (body frame).
    if (fx) {
      const kind = p.fixture.kind;
      const bc = caps.map((c) => ({ ...c, a: toBody(c.a), b: toBody(c.b) }));
      const pel = toBody(s.pelvis);
      const pts = (fn) => { for (const c of bc) for (const u of [0, 0.25, 0.5, 0.75, 1]) fn(c, add(c.a, sub(c.b, c.a), u), rAt(c, u)); };
      const inBox = (x0, x1, y0, y1, z0, z1, name, allowTop) => pts((c, q, r) => {
        const d = Math.min(q[0] - x0 + r, x1 - q[0] + r, q[1] - y0 + r, y1 - q[1] + (allowTop ? 0 : r), q[2] - z0 + r, z1 - q[2] + r);
        if (d > 0) flag(d, tt, `${name}:${c.n}`);
      });
      if (kind === 'bench') { inBox(fx.x0, fx.x1, fx.top - 5, fx.top, fx.z - 12, fx.z + 12, 'bench', true); }
      if (kind === 'box') { inBox(fx.x0, fx.x1, 0, fx.top, fx.z - 20, fx.z + 20, 'box', true); }
      if (kind === 'wall' && !fx.side) {
        if (side0 === null) side0 = Math.sign(pel[0] - (fx.x + 3)) || -1;
        pts((c, q, r) => { const d = side0 < 0 ? q[0] + r - fx.x : fx.x + 6 - (q[0] - r); if (d > 0) flag(d, tt, `wall:${c.n}`); });
      }
      if (kind === 'wall' && fx.side) {
        if (side0 === null) side0 = Math.sign(pel[2] - fx.z) || 1;
        pts((c, q, r) => { const d = side0 > 0 ? fx.z + 3 - (q[2] - r) : q[2] + r - (fx.z - 3); if (d > 0) flag(d, tt, `wall:${c.n}`); });
      }
      if (kind === 'climbwall' || kind === 'net') {
        if (side0 === null) side0 = Math.sign(pel[0] - fx.x) || -1;
        pts((c, q, r) => { if (kind === 'net' && q[1] > fx.top) return; const d = side0 < 0 ? q[0] + r - fx.x : fx.x - (q[0] - r); if (d > 0) flag(d, tt, `${kind}:${c.n}`); });
      }
      if (kind === 'bar') {
        // The bar runs along z: nothing but the hands may cross it.
        for (const c of bc) {
          if (c.part === 'hand' || c.part === 'fore') continue;
          const r = segDist([c.a[0], c.a[1], 0], [c.b[0], c.b[1], 0], [fx.at[0], fx.at[1], 0], [fx.at[0], fx.at[1], 0]);
          const pen = rAt(c, r.s) + 1.6 - r.d - 1;
          if (pen > 0) flag(pen, tt, `bar:${c.n}`);
        }
        const r = segDist([pel[0], pel[1], 0], [toBody(s.neckBase)[0], toBody(s.neckBase)[1], 0], [fx.at[0], fx.at[1], 0], [fx.at[0], fx.at[1], 0]);
        if (r.d < 8) flag(8 - r.d, tt, 'bar:torso');
      }
      if (kind === 'roller' || kind === 'ball') {
        const R = kind === 'roller' ? 7 : fx.r, at = fx.at;
        pts((c, q, r) => {
          const d = kind === 'roller' ? Math.hypot(q[0] - at[0], q[1] - at[1]) : Math.hypot(q[0] - at[0], q[1] - at[1], q[2] - at[2]);
          const pen = R + r - d - 2;
          if (pen > 0) flag(pen, tt, `${kind}:${c.n}`);
        });
      }
      if (kind === 'hurdle') {
        for (let h = 0; h < fx.count; h++) {
          const hx = fx.x + h * fx.gap;
          for (const c of bc) {
            if (!['shin', 'foot', 'thigh'].includes(c.part)) continue;
            // The rail: a line along z at (hx, height), 30 wide.
            const r = segDist(c.a, c.b, [hx, fx.height, pel[2] - 30], [hx, fx.height, pel[2] + 30]);
            const pen = rAt(c, r.s) + 1.2 - r.d;
            if (pen > 1) flag(pen, tt, `hurdle:${c.n}`);
          }
        }
      }
    }


    // Arm wrapped round the body: elbow well behind the back, hand in front of the belly.
    {
      const fw = apply(s.trunk, [1, 0, 0]), up = apply(s.trunk, [0, 1, 0]);
      for (const k of ['L', 'R']) {
        const l = s[k];
        const ex = dot(sub(l.elbow, s.pelvis), fw), wx = dot(sub(l.wrist, s.pelvis), fw), wy = dot(sub(l.wrist, s.pelvis), up);
        const wz = Math.abs(dot(sub(l.wrist, s.pelvis), apply(s.trunk, [0, 0, 1])));
        // Only a hand in front of the belly (inside the body's width) — rows and running arms keep it at the side.
        if (ex < -10 && wx > 4 && wy < 34 && wz < 11) flag(Math.min(-ex, 20) + wx, tt, `arm-wrap:${k}`);
      }
    }
    // Implements.
    const im = p.implement;
    if (im) {
      const grip = (l) => add(l.wrist, apply(l.hand, [0, -1, 0]), 3.5);
      const bodyHit = (a, b, rad, name, skip = []) => {
        for (const c of caps) {
          if (c.part === 'hand' || c.part === 'fore' || skip.includes(c.part)) continue;
          const r = segDist(a, b, c.a, c.b);
          const pen = rad + rAt(c, r.t) - r.d;
          const lim = rAt(c, r.t) * 0.6;
          if (pen > lim) flag(pen - lim, tt, `${name}:${c.n}`);
        }
        const r = segDist(a, b, s.pelvis, s.neckBase);
        for (const u of [0, 0.25, 0.5, 0.75, 1]) {
          const q = add(a, sub(b, a), u);
          const d = torsoDepth(s, q);
          if (d > 3) { flag(d - 3, tt, `${name}:torso`); break; }
        }
      };
      if (im.kind === 'barbell' && !im.trap) {
        const at = im.at === 'back' || im.at === 'rack' || im.at === 'hips' || im.at === 'knees' ? null : scale(add(grip(s.L), grip(s.R)), 0.5);
        if (at) {
          const lat = apply(s.chest, [0, 0, 1]);
          const a = add(at, lat, 30), b = add(at, lat, -30);
          bodyHit(a, b, 1.1, 'barbell', ['upper']);
          if (!im.pvc) { const d = 12 - at[1] - 1.5; if (d > 0) flag(d, tt, 'barbell:plates-floor'); }
        }
      }
      if (im.kind === 'skis') {
        const ski = (l) => { const fd = norm(l.footDir), sole = add(l.ankle, [0, -6, 0]); return [add(sole, fd, -45), add(sole, fd, 95), fd]; };
        const a = ski(s.L), b = ski(s.R);
        const yaw = (v) => Math.atan2(v[2], v[0]) * 180 / Math.PI;
        let dy = Math.abs(yaw(a[2]) - yaw(b[2])); if (dy > 180) dy = 360 - dy;
        const level = Math.abs(s.L.ankle[1] - s.R.ankle[1]) < 8;
        if (level && dy > 10 && !/javelin/.test(p.slug)) flag(dy - 10 + 3, tt, 'skis:not-parallel');
        const r = segDist(a[0], a[1], b[0], b[1]);
        if (r.d < 3) flag(3 - r.d + 3, tt, 'skis:crossing');
        if (im.poles) for (const k of ['L', 'R']) {
          const g = grip(s[k]);
          const dir = norm(add([0, -1, 0], apply(s.root, [-1, 0, 0]), 0.35));
          const A = add(g, dir, 6), B = add(g, dir, 104);
          for (const c of caps) {
            if (!['thigh', 'shin', 'foot'].includes(c.part)) continue;
            const q = segDist(A, B, c.a, c.b);
            const pen = 0.9 + rAt(c, q.t) - q.d;
            if (pen > 1) flag(pen + 2, tt, `pole${k}:${c.n}`);
          }
          for (const sk of [a, b]) { const q = segDist(A, B, sk[0], sk[1]); if (q.d < 1.5 && q.t > 0.05 && q.t < 0.95 && B[1] < sk[0][1] + 4) flag(4, tt, `pole${k}:through-ski`); }
        }
      }
      if (im.kind === 'hockeystick') {
        const top = grip(im.leftTop ? s.L : s.R), lo = grip(im.leftTop ? s.R : s.L);
        const dir = norm(sub(lo, top));
        const L = im.length ?? 128;
        const toIce = dir[1] < -0.15 ? (top[1] - 1) / -dir[1] : Infinity;
        const heel = add(top, dir, Math.min(L - 10, toIce));
        bodyHit(add(top, dir, 12), heel, 1.3, 'stick', ['upper']);
      }
      if (['stick', 'club', 'bat'].includes(im.kind) || im.kind === 'bat2' || im.kind === 'lacrosse2') {
        const tip = implementHead(im, s, 0);
        const g = im.kind === 'bat2' || im.kind === 'lacrosse2' ? grip(s.L) : grip(s[im.at === 'L' ? 'L' : 'R']);
        if (tip[1] < -2) flag(-tip[1] - 2, tt, `${im.kind}:through-floor`);
        bodyHit(add(g, norm(sub(tip, g)), 14), tip, 1.4, im.kind, ['upper']);
      }
    }
  }
  // Keyframe checks: planted feet pointing oddly, joints past what a body does.
  const LIM = { hip: [-45, 150], shoulder: [-75, 200], knee: [-3, 155], elbow: [-3, 160], ankle: [-92, 42], hipRot: [-50, 50], hipAbd: [-25, 85], shoulderRot: [-95, 95], neck: [-50, 60], twist: [-60, 60], wrist: [-92, 92] };
  p.keyframes.forEach((k, i) => {
    for (const [j, [lo, hi]] of Object.entries(LIM)) for (const sd of ['L', 'R', '']) {
      const v = k.pose[j + sd]; if (v == null) continue;
      if (v < lo - 0.5) flag(lo - v, `k${i}`, `joint:${j + sd}=${v.toFixed(0)}`);
      if (v > hi + 0.5) flag(v - hi, `k${i}`, `joint:${j + sd}=${v.toFixed(0)}`);
    }
    const sk = keyframeAt(p, i, placed);
    const tok = new Set(String(k.contact).split('+'));
    // Heading from the pelvis's side axis: it stays level when the trunk pitches (crawls, lunges).
    const lt = apply(sk.root, [0, 0, 1]);
    const fyaw = Math.atan2(lt[2], lt[0]) - Math.PI / 2;
    for (const sd of ['L', 'R']) {
      const planted = tok.has('feet') || tok.has(sd) || tok.has(sd + 'toe') || tok.has(sd + 'heel');
      if (!planted || p.implement?.kind === 'skis' || p.fixture?.kind === 'bike') continue;
      const d = sk[sd].footDir;
      if (Math.hypot(d[0], d[2]) < 0.3) continue;
      let a = (Math.atan2(d[2], d[0]) - fyaw) * 180 / Math.PI;
      while (a > 180) a -= 360; while (a < -180) a += 360;
      // + = toes out for the left foot (towards +z); for the right foot out is −.
      const out = sd === 'L' ? a : -a;
      if (out > 60) flag(out - 60 + 3, `k${i}`, `foot:${sd}-turned-out ${out.toFixed(0)}°`);
      if (out < -22) flag(-out - 22 + 3, `k${i}`, `foot:${sd}-turned-in ${(-out).toFixed(0)}°`);
    }
  });
  return finds;
}

function torsoLow(s) {
  // The torso's lowest surface: slice ellipses sampled round.
  let low = Infinity;
  const fw = apply(s.trunk, [1, 0, 0]), up = apply(s.trunk, [0, 1, 0]), lat = apply(s.trunk, [0, 0, 1]);
  for (const [t, w, f, b] of TORSO.slice(0, 5)) {
    const c = add(s.pelvis, up, t * BONES.torso);
    for (let k = 0; k < 12; k++) {
      const a = (k / 12) * Math.PI * 2, x = Math.cos(a), z = Math.sin(a);
      const q = add(add(c, fw, x * (x > 0 ? f : b)), lat, z * w);
      low = Math.min(low, q[1]);
    }
  }
  return -low;
}

function adjacent(a, b) {
  const pairs = new Set(['thigh-shin', 'shin-foot', 'upper-fore', 'fore-hand']);
  return pairs.has(`${a}-${b}`) || pairs.has(`${b}-${a}`);
}

const rows = [];
for (const p of POSE_PATTERNS) {
  if (only && !only.has(p.slug)) continue;
  const f = check(p);
  if (!f.length) continue;
  // Worst per kind of finding.
  const by = new Map();
  for (const [d, t, w] of f) { const k = w; if (!by.has(k) || by.get(k)[0] < d) by.set(k, [d, t, w]); }
  for (const [d, t, w] of by.values()) rows.push([d, p.slug, t, w]);
}
rows.sort((a, b) => b[0] - a[0]);
for (const [d, s, t, w] of rows) console.log(`${d.toFixed(1).padStart(5)} | ${s} | ${t} | ${w}`);
console.error(`${new Set(rows.map((r) => r[1])).size} patterns with clipping ≥ ${minDepth}`);
