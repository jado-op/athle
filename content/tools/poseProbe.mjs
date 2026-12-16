// Quick numbers for one pattern's keyframes, without rendering a picture.
// Run from content/:
//   node --max-old-space-size=6000 tools/poseProbe.mjs joints <slug,slug>   joint angles + world positions per keyframe
//   node --max-old-space-size=6000 tools/poseProbe.mjs arms <slug,slug>     shoulders/elbows/wrists in the chest frame (fwd, up, left)
// For trying a pose by hand without the slow poses.js import, import { show, K } from './poseProbe.mjs' in a scratch file:
//   show('name', K.P({ ...K.both({ knee: 90 }) }))  prints pelvis, knees, feet and hands above the lowest point.
import * as K from '../src/poses/kit.js';
import { skeleton, keyframeAt, placeKeyframes, apply, sub } from '../src/rig3d.js';

const r = (v) => v.map((x) => x.toFixed(1)).join(',');
const dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];

export function show(name, p) {
  const s = skeleton(p);
  const lo = Math.min(s.L.toe[1], s.R.toe[1], s.L.heel[1], s.R.heel[1], s.L.knee[1], s.R.knee[1]);
  const y = (v) => [v[0], v[1] - lo, v[2]];
  console.log(name, 'pelvis', r(y(s.pelvis)), '| shL', r(y(s.L.shoulder)), '| head', r(y(s.head ?? s.neck)));
  for (const sd of ['L', 'R']) {
    const l = s[sd];
    console.log('  ', sd, 'knee', r(y(l.knee)), 'ankle', r(y(l.ankle)), 'heel', r(y(l.heel)), 'toe', r(y(l.toe)), 'wrist', r(y(l.wrist)), 'elbow', r(y(l.elbow)));
  }
}
export { K };

async function main() {
  const [mode, slugs] = process.argv.slice(2);
  if (!['joints', 'arms'].includes(mode) || !slugs) {
    console.log('usage: poseProbe.mjs joints|arms <slug,slug>');
    process.exit(1);
  }
  const { POSE_PATTERNS } = await import('../src/poses.js');
  for (const slug of slugs.split(',')) {
    const p = POSE_PATTERNS.find((q) => q.slug === slug);
    if (!p) { console.log(slug, 'not found'); continue; }
    const placed = placeKeyframes(p);
    p.keyframes.forEach((k, i) => {
      const s = keyframeAt(p, i, placed);
      if (mode === 'joints') {
        const angles = Object.fromEntries(Object.entries(k.pose).filter(([, v]) => Math.abs(v) > 0.5).map(([j, v]) => [j, Math.round(v)]));
        console.log(slug, 'k' + i, k.contact, JSON.stringify(angles));
        console.log('   pelvis', r(s.pelvis), 'head', r(s.head ?? [0, 0, 0]));
        for (const sd of ['L', 'R']) {
          const l = s[sd];
          console.log('   ', sd, 'knee', r(l.knee), 'ankle', r(l.ankle), 'heel', r(l.heel), 'toe', r(l.toe), 'footDir', r(l.footDir), 'wrist', r(l.wrist), 'hand', r(l.handTip));
        }
      } else {
        const f = apply(s.chest, [1, 0, 0]), u = apply(s.chest, [0, 1, 0]), lt = apply(s.chest, [0, 0, 1]);
        const loc = (v) => { const d = sub(v, s.neckBase); return [dot(d, f), dot(d, u), dot(d, lt)].map((x) => x.toFixed(1)).join(','); };
        console.log(slug, 'k' + i, 'Lsh', loc(s.L.shoulder), 'Lelb', loc(s.L.elbow), 'Lwr', loc(s.L.wrist), '| Rsh', loc(s.R.shoulder), 'Relb', loc(s.R.elbow), 'Rwr', loc(s.R.wrist));
      }
    });
  }
}

if (import.meta.url === `file://${process.argv[1]}`) main();
