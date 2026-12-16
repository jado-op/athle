/** Strength, power and gym patterns. */
import { BONES, add, apply, frameAt, keyframeAt, len, lerpPose, lowestY, placeKeyframes, scale, skeleton, sub } from '../rig3d.js';
import { ATHLETIC, P, STAND, plantFeet, both, clear, keepStance, keepWidth, mirror as mirrorKit, elbowsDown, flatHands, handsToFloor, kf, library, on, reach, reachBoth, reachLeg, side, solve, toeDown, levelFeet, tween } from './kit.js';

const lib = library();
const def = lib.def;

// Push-up --------------------------------------------------------------
const pushTop = handsToFloor(P(both({ shoulder: 88, elbow: 0, shoulderAbd: 10, ankle: 30, wrist: -85 }), { neck: -10 }));
const pushBottom = handsToFloor(P(both({ shoulder: 30, elbow: 72, shoulderAbd: 30, ankle: 30, wrist: -85 }), { neck: -10 }));
// Flattening the hands lifts the fingertips, so the body is re-tilted until the flat palms
// and the toes rest on the same floor (a second pass: otherwise the toes sink ~6 into it).
// Straight arms vertical under the shoulders (shoulder flexion = the trunk's lean).
const pushUpTop = flatHands(handsToFloor(flatHands(handsToFloor(flatHands(P(both({ shoulder: 72, elbow: 0, shoulderAbd: 10, ankle: 30, wrist: -85 }), { neck: -10 }))))));
// The body is one rigid plank pivoting on the toes while the hands stay put: the spine
// tilts down, the elbows fold back at about 30° over the hands, the chest ends just off the floor.
const pushHandReach = (() => { const sk = skeleton(pushUpTop); return sk.L.wrist[0] - sk.L.toe[0]; })();
const pushHandHeight = (() => { const sk = skeleton(pushUpTop); return sk.L.wrist[1] - Math.min(sk.L.toe[1], sk.L.heel[1]); })();
const pushUpAt = (t) => {
  if (t === 0) return pushUpTop;
  const mix = (a, b) => a + (b - a) * t;
  const arms = { shoulder: mix(72, 20), elbow: mix(0, 100), shoulderAbd: mix(10, 55) };
  const p = { ...pushUpTop, spine: mix(pushUpTop.spine, 83), shoulderL: arms.shoulder, shoulderR: arms.shoulder, elbowL: arms.elbow, elbowR: arms.elbow, shoulderAbdL: arms.shoulderAbd, shoulderAbdR: arms.shoulderAbd };
  const rots = []; for (let r = 55 * t - 20; r <= 55 * t + 20; r += 5) rots.push(r);
  const prefer = (sk, s) => {
    const e = sk[s].elbow, toe = sk[s].toe;
    return Math.hypot(e[0] - toe[0] - (pushHandReach - mix(0, 12)), e[1] - Math.min(toe[1], sk[s].heel[1]) - mix(27, 25), Math.abs(e[2]) - mix(20, 28)) * 3;
  };
  const hand = (side) => (sk) => [sk.L.toe[0] + pushHandReach, Math.min(sk.L.toe[1], sk.L.heel[1]) + pushHandHeight, side * 23.5];
  return flatHands(reach(reach(p, 'L', hand(1), { rot: rots, prefer }), 'R', hand(-1), { rot: rots, prefer }));
};
const pushFrames = (ts, hold, move) => ts.map((t, i) => kf(pushUpAt(t), 'hands', { hold: i === 0 ? hold : 0, move }));
def('push-up', 'Push-up', {
  keyframes: [
    ...pushFrames([0, 0.25, 0.5, 0.75], 0.3, 0.2),
    kf(pushUpAt(1), 'hands', { hold: 0.15, move: 0.175 }),
    ...pushFrames([0.75, 0.5, 0.25], 0, 0.175),
    kf(pushUpTop, 'hands', { hold: 0.1 }),
  ],
  thumb: 4,
});

// Pull-up --------------------------------------------------------------
const barHang = P(both({ shoulder: 172, shoulderAbd: 18, elbow: 4, hip: 8, knee: 30, ankle: -20 }));
const chinOver = P(both({ shoulder: 48, shoulderAbd: 30, elbow: 128, hip: 18, knee: 36, ankle: -20 }), { spine: -8, neck: -10 });
def('pull-up', 'Pull-up', {
  view: 'three-quarter',
  fixture: { kind: 'bar' },
  keyframes: [
    kf(barHang, 'grip', { hold: 0.3, move: 0.9, surface: 14 }),
    kf(chinOver, 'grip', { hold: 0.25, move: 1.0 }),
    kf(barHang, 'grip', { hold: 0.1 }),
  ],
});

// Lateral raise (front view) -------------------------------------------
def('lateral-raise', 'Lateral raise', {
  view: 'front',
  implement: { kind: 'dumbbells', at: 'hands' },
  keyframes: [
    kf(P(both({ shoulderAbd: 10, elbow: 10 })), 'feet', { hold: 0.3, move: 0.8 }),
    kf(P(both({ shoulderAbd: 88, elbow: 12, shoulder: 12 })), 'feet', { hold: 0.2, move: 1.0 }),
    kf(P(both({ shoulderAbd: 10, elbow: 10 })), 'feet', { hold: 0.1 }),
  ],
});

// Bench press ----------------------------------------------------------
const benchLegs = both({ hip: 8, knee: 96, ankle: 6, hipAbd: 14 });
const benchTop = P(benchLegs, both({ shoulder: 90, shoulderAbd: 14, elbow: 0 }), { spine: -90 });
// The bar touches the lower chest: forearms vertical under it, elbows about 50° from the trunk and below the bench top.
const benchBottom = (() => {
  const bar = (w) => (sk) => add(add(add(sk.neckBase, apply(sk.trunk, [0, 1, 0]), -17), apply(sk.trunk, [1, 0, 0]), 12.5), apply(sk.chest, [0, 0, 1]), w);
  const rot = []; for (let r = -90; r <= 90; r += 10) rot.push(r);
  return reachBoth(P(benchLegs, { spine: -90 }), bar(27), bar(-27), { rot, prefer: (sk, s) => Math.hypot(sk[s].elbow[0] - sk[s].wrist[0], sk[s].elbow[2] - sk[s].wrist[2]) });
})();
def('bench-press', 'Bench press', {
  view: 'three-quarter',
  fixture: { kind: 'bench', from: -56, to: 12, below: -10 },
  implement: { kind: 'barbell', at: 'hands' },
  keyframes: [
    kf(benchTop, 'feet', { hold: 0.3, move: 0.9 }),
    kf(benchBottom, 'feet', { hold: 0.15, move: 0.8 }),
    kf(benchTop, 'feet', { hold: 0.1 }),
  ],
});


// ── Shared helpers ─────────────────────────────────────────────────────

const up = (sk) => apply(sk.trunk, [0, 1, 0]);
const fwd = (sk) => apply(sk.trunk, [1, 0, 0]);
const lat = (sk) => apply(sk.chest, [0, 0, 1]);
const floorY = (sk) => Math.min(sk.L.ankle[1], sk.R.ankle[1]);
/** Arms hanging straight down (vertical), whatever the trunk lean. */
const hang = (p, extra = 0) => ({ ...p, shoulderL: p.spine + extra, shoulderR: p.spine + extra, elbowL: 2, elbowR: 2, shoulderAbdL: 8, shoulderAbdR: 8 });
/** A point in front of the chest (trunk frame): d forward of the sternum, h below the neck. */
const chestPoint = (d, h, w) => (sk) => add(add(add(sk.neckBase, up(sk), -h), fwd(sk), d), lat(sk), w);
const ROTS = [-60, -45, -30, -15, 0, 15, 30, 45, 60];
export const goblet = (p) => reachBoth(p, chestPoint(15, 14, 4.5), chestPoint(15, 14, -4.5), { rot: ROTS, prefer: elbowsDown });
/**
 * Front rack: wrists just under the bar on the front of the shoulders, hands outside them, elbows forward and out
 * (never meeting in front of the chest). Solved joint by joint from an elbows-forward start, so the IK can't swing
 * the elbows in to the middle.
 */
const dot3 = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
const rackWrist = (sk, w) => add(add(add(sk.neckBase, up(sk), -4), apply(sk.chest, [1, 0, 0]), 10), lat(sk), w);
const rack = (p) => {
  let q = { ...p, ...both({ shoulder: 75, shoulderAbd: 8, elbow: 150, shoulderRot: -30, wrist: -60 }) };
  for (let i = 0; i < 6; i++) for (const [s, w] of [['L', 19], ['R', -19]]) {
    q = solve(q, `elbow${s}`, (sk) => len(sub(sk[s].wrist, sk[s].shoulder)) - len(sub(rackWrist(sk, w), sk[s].shoulder)), 100, 160);
    q = solve(q, `shoulder${s}`, (sk) => dot3(sub(sk[s].wrist, rackWrist(sk, w)), up(sk)), 30, 120);
    q = solve(q, `shoulderRot${s}`, (sk) => dot3(sub(sk[s].wrist, rackWrist(sk, w)), lat(sk)) * (s === 'L' ? 1 : -1), -90, 30);
  }
  return q;
};
// Hands just outside the shoulders, elbows under the bar.
const backBar = (p) => reachBoth(p, ...on.backBar(25), { rot: [-90, -75, -60, -45, -30, -15, 0, 15, 30, 45, 60, 75, 90], prefer: (sk, s) => sk[s].elbow[1] + Math.abs(sk[s].elbow[2] - sk[s].wrist[2]) * 0.5 });
/** Hands on a floor bar over mid-foot (bar centre 12 up — plates resting on the floor). */
const barAtFloor = (dx = 4, h = 12, w = 21) => [
  (sk) => [ (sk.L.ankle[0] + sk.R.ankle[0]) / 2 + dx, floorY(sk) + h, w ], (sk) => [(sk.L.ankle[0] + sk.R.ankle[0]) / 2 + dx, floorY(sk) + h, -w]];
/** Wrist-to-shoulder distance for straight arms. */
const ARM = BONES.upperArm + BONES.forearm;
/** Lean the trunk (spine) until straight arms just reach the targets. */
const leanToReach = (p, target, lo = 0, hi = 90) => solve(p, 'spine', (sk) => {
  const t = target(sk);
  return Math.hypot(t[0] - sk.L.shoulder[0], t[1] - sk.L.shoulder[1], t[2] - sk.L.shoulder[2]) - (ARM - 1);
}, lo, hi);
const standBar = (p) => ({ ...p });
const W = (id, pose, contact = 'feet', o = {}) => kf(pose, contact, o);

// Squats ---------------------------------------------------------------
const squatStand = P(both({ hipAbd: 9, hipRot: -9, shoulder: 8 }));
const squatLow = (arms = {}) => P(both({ hip: 112, knee: 120, ankle: 36, hipAbd: 16, hipRot: -16, ...arms }), { spine: 42, neck: -32 });
const rep3 = (a, b, { down = 0.9, upT = 0.8, holdTop = 0.35, holdLow = 0.2, contact = 'feet' } = {}) => [
  kf(a, contact, { hold: holdTop, move: down }), kf(b, contact, { hold: holdLow, move: upT }), kf(a, contact, { hold: 0.1 }),
];

/** Push-up plus: arms stay straight; the chest sinks between the shoulder blades, then the floor is pushed away. */
const plusTop = (abd) => flatHands(handsToFloor(flatHands(P(both({ shoulder: 88, elbow: 0, shoulderAbd: abd, ankle: 30, wrist: -85 }), { neck: -10 }))));
def('push-up-plus', 'Push-up plus', {
  keyframes: rep3(plusTop(6), plusTop(26), { contact: 'hands', down: 0.7, upT: 0.7, holdLow: 0.3 }),
});
def('squat-bodyweight', 'Bodyweight squat', {
  view: 'three-quarter',
  keyframes: rep3(squatStand, keepStance(squatLow({ shoulder: 126, elbow: 4, shoulderAbd: 6 }), squatStand)),
});
/** Drop squat: tall on the balls of the feet, arms overhead → a fast drop into a quarter-squat landing, frozen. */
def('drop-squat', 'Drop squat', {
  view: 'three-quarter', thumb: 1,
  keyframes: [
    kf(P(both({ ankle: -26, hipAbd: 6, shoulder: 172, shoulderAbd: 12, elbow: 4 })), 'Ltoe+Rtoe', { hold: 0.4, move: 0.18 }),
    kf(P(both({ hip: 62, knee: 70, ankle: 28, hipAbd: 12, hipRot: -8, shoulder: -34, shoulderAbd: 10, elbow: 12 }), { spine: 30, neck: -18 }), 'feet', { hold: 0.8, move: 0.9 }),
    kf(P(both({ ankle: -26, hipAbd: 6, shoulder: 172, shoulderAbd: 12, elbow: 4 })), 'Ltoe+Rtoe', { hold: 0.1 }),
  ],
});
def('goblet-squat', 'Goblet squat', {
  view: 'three-quarter', implement: { kind: 'goblet', at: 'chest' },
  keyframes: rep3(goblet(squatStand), keepStance(goblet(P(both({ hip: 114, knee: 122, ankle: 36, hipAbd: 18 }), { spine: 34, neck: -26 })), squatStand)),
});
def('back-squat', 'Barbell back squat', {
  view: 'three-quarter', implement: { kind: 'barbell', at: 'back' },
  keyframes: rep3(backBar(squatStand), keepStance(backBar(P(both({ hip: 106, knee: 112, ankle: 32, hipAbd: 15 }), { spine: 44, neck: -34 })), squatStand), { down: 1.0 }),
});
def('front-squat', 'Barbell front squat', {
  view: 'three-quarter', implement: { kind: 'barbell', at: 'rack' },
  keyframes: rep3(rack(squatStand), keepStance(rack(P(both({ hip: 112, knee: 124, ankle: 38, hipAbd: 15 }), { spine: 26, neck: -18 })), squatStand), { down: 1.0 }),
});
const ohArms = both({ shoulder: 174, shoulderAbd: 30, elbow: 0 });
def('overhead-squat', 'Overhead squat', {
  view: 'three-quarter', implement: { kind: 'barbell', at: 'hands' },
  keyframes: rep3(P(ohArms, both({ hipAbd: 10, hipRot: -10 })), keepStance(P(both({ hip: 116, knee: 124, ankle: 38, hipAbd: 17, shoulder: 198, shoulderAbd: 28, elbow: 0 }), { spine: 22, neck: -10 }), P(ohArms, both({ hipAbd: 10, hipRot: -10 }))), { down: 1.1 }),
});
def('squat-hold', 'Deep squat hold', {
  view: 'three-quarter', loop: true, thumb: 0,
  keyframes: [
    kf(P(both({ hip: 118, knee: 132, ankle: 40, hipAbd: 20, hipRot: -20, shoulder: 70, elbow: 70, shoulderAbd: 10 }), { spine: 30, neck: -20 }), 'feet', { hold: 0.8, move: 1.4 }),
    kf(P(both({ hip: 116, knee: 131, ankle: 40, hipAbd: 21, hipRot: -21, shoulder: 72, elbow: 70, shoulderAbd: 10 }), { spine: 27, neck: -22 }), 'feet', { hold: 0.8, move: 1.4 }),
  ],
});
const wallSeat = P(both({ hip: 90, knee: 90, ankle: 0, hipAbd: 8, shoulder: 0, elbow: 6 }));
def('wall-sit', 'Wall sit', {
  loop: true, thumb: 0, fixture: { kind: 'wall', at: -15.5 },
  keyframes: [kf(wallSeat, 'feet', { hold: 1.2, move: 1.2 }), kf({ ...wallSeat, neck: -4, shoulderL: 3, shoulderR: 3 }, 'feet', { hold: 1.2, move: 1.2 })],
});

// Split stances --------------------------------------------------------
/** L (near) leg forward and planted flat, R (far) leg back on its toes. */
const split = (frontHip, frontKnee, backHip, backKnee, extra = {}) =>
  toeDown(P({ hipL: frontHip, kneeL: frontKnee, hipR: backHip, kneeR: backKnee, ankleL: Math.max(0, frontKnee - frontHip) * 0.5, ...extra }), 'R');
/** Solves the back knee so the back toe can reach the floor, then points it down. */
const splitFit = (frontHip, frontKnee, backHip, extra = {}) => {
  const p = solve(P({ hipL: frontHip, kneeL: frontKnee, hipR: backHip, ...extra }), 'kneeR',
    (sk) => (sk.R.ankle[1] - 11) - sk.L.ankle[1], 0, 150);
  return toeDown(p, 'R');
};
const splitArms = { shoulderL: -10, shoulderR: -10, elbowL: 10, elbowR: 10 };
def('split-squat', 'Split squat', {
  keyframes: rep3(splitFit(24, 8, -22, { spine: 2, ...splitArms }), splitFit(88, 92, -12, { spine: 6, ...splitArms }), { contact: 'L' }),
});
/** Rear foot laces-down on a bench `back` behind the front ankle, `height` up. */
const rearOnBench = (p, back = 66, height = 34) => ({
  ...reachLeg(p, 'R', (sk) => [sk.L.ankle[0] - back, sk.L.ankle[1] + height + 3, sk.R.hip[2]]),
  ankleR: -56,
});
def('bulgarian-split-squat', 'Bulgarian split squat', {
  fixture: { kind: 'bench', from: -88, to: -52, top: 28 },
  keyframes: rep3(
    rearOnBench(P({ hipL: 26, kneeL: 16, ankleL: 10, spine: 8, ...splitArms })),
    rearOnBench(P({ hipL: 100, kneeL: 104, ankleL: 24, spine: 20, ...splitArms })), { contact: 'L' }),
});
const lungeStand = P({ ...splitArms });
const reverseStep = splitFit(20, 6, -30, { spine: 4, ...splitArms });
const reverseLow = splitFit(86, 90, -12, { spine: 6, ...splitArms });
def('reverse-lunge', 'Reverse lunge', {
  thumb: 2,
  keyframes: [
    kf(lungeStand, 'feet', { hold: 0.3, move: 0.55 }),
    kf(reverseStep, 'L', { move: 0.6 }),
    kf(reverseLow, 'L', { hold: 0.2, move: 0.6 }),
    kf(reverseStep, 'L', { move: 0.55 }),
    kf(lungeStand, 'feet', { hold: 0.1 }),
  ],
});
def('walking-lunge', 'Walking lunge', {
  thumb: 3,
  keyframes: [
    kf(P(splitArms), 'feet', { hold: 0.2, move: 0.45 }),
    kf(P({ ...splitArms, hipL: 48, kneeL: 62, ankleL: 4, shoulderL: -20, shoulderR: 16 }), 'R', { move: 0.35 }),
    kf(levelFeet(P({ hipL: 28, kneeL: 4, ankleL: 10, hipR: -22, spine: 3, shoulderL: -22, shoulderR: 18, elbowL: 12, elbowR: 12 }), 'R', 'kneeR'), 'L+R', { move: 0.6 }),
    kf(splitFit(88, 92, -12, { spine: 6, ...splitArms }), 'L+Rtoe', { hold: 0.2, move: 0.4 }),
    kf(P({ ...splitArms, spine: 6, hipL: 46, kneeL: 44, ankleL: 20, hipR: -4, kneeR: 104, ankleR: -30 }), 'L', { move: 0.35 }),
    kf(P({ ...splitArms, hipL: 4, kneeL: 4, hipR: 42, kneeR: 72, ankleR: 4, shoulderL: 16, shoulderR: -20 }), 'L', { move: 0.35 }),
    kf(P(splitArms), 'feet', { hold: 0.15 }),
  ],
});
/** Left foot flat on the 30 cm box (its knee bend solved so the sole sits on the top). */
const stepUpLow = solve(solve(P({ hipL: 72, kneeL: 96, ankleL: 20, spine: 10, ...splitArms }), 'kneeL', (sk) => sk.L.ankle[1] - sk.R.ankle[1] - 30, 60, 130),
  'ankleL', (sk) => sk.L.heel[1] - sk.L.toe[1], -30, 60);
const stepUpTop = P({ hipL: 4, kneeL: 4, hipR: 60, kneeR: 90, ankleR: -10, ...splitArms });
const stepUpMid = P({ hipL: 36, kneeL: 46, ankleL: 14, spine: 8, hipR: -6, kneeR: 105, ankleR: -20, ...splitArms });
/** How far forward the hips travel to stand over the box foot. */
const stepUpShift = (() => { const a = skeleton(stepUpLow), b = skeleton(stepUpTop); return (a.L.ankle[0] - a.pelvis[0]) - (b.L.ankle[0] - b.pelvis[0]); })();
def('step-up', 'Step-up', {
  fixture: { kind: 'box', from: 4, to: 50, top: 30 },
  thumb: 1,
  keyframes: [
    kf(stepUpLow, 'R', { hold: 0.3, move: 0.12 }),
    // Weight onto the box foot, which then stays pinned where it is; the trailing foot lifts behind
    // before it drives up, so it clears the box edge instead of passing through it.
    kf(stepUpLow, 'L', { surface: 30, move: 0.45 }),
    kf(stepUpMid, 'L', { surface: 30, move: 0.45 }),
    kf(stepUpTop, 'L', { surface: 30, hold: 0.25, move: 0.45 }),
    kf(stepUpMid, 'L', { surface: 30, move: 0.45 }),
    kf(stepUpLow, 'L', { surface: 30, move: 0.12 }),
    kf(stepUpLow, 'R', { hold: 0.1 }),
  ],
});
/**
 * Eccentric step-down off a 20 cm step: standing on the left leg on the step, the straight right leg hangs off
 * the front edge; the left knee bends until the right heel lightly touches the floor in front of the step.
 * Authored as 'air' frames (lowest point on the floor, `lift` raising the top frame onto the step) because a
 * stance-foot contact with `surface` would keep the free heel from ever going below the step's top.
 */
const STEP_DOWN_BOX = 20;
const stepDownFoot = (p) => solve(p, 'ankleL', (sk) => sk.L.heel[1] - sk.L.toe[1], -20, 60);
const stepDownTop = P({ hipR: 24, kneeR: 4, ankleR: 4, shoulderL: 50, shoulderR: 50, elbowL: 10, elbowR: 10, lift: STEP_DOWN_BOX });
const stepDownLow = (() => {
  const sole = (sk) => Math.min(sk.L.heel[1], sk.L.toe[1]);
  const at = (k) => solve(stepDownFoot(P({ hipL: k * 0.8, kneeL: k, ankleL: k * 0.38, hipR: 30, kneeR: 2, ankleR: 10, spine: 22,
    shoulderL: 70, shoulderR: 70, elbowL: 10, elbowR: 10 })), 'hipR', (sk) => sk.R.heel[0] - (sk.L.toe[0] + 4), -20, 90);
  // Bend the standing knee until the free heel is a step's height below the standing sole.
  let lo = 20, hi = 120;
  const f = (k) => { const sk = skeleton(at(k)); return sk.R.heel[1] - (sole(sk) - STEP_DOWN_BOX); };
  for (let i = 0; i < 40; i++) { const m = (lo + hi) / 2; if (f(m) > 0) lo = m; else hi = m; }
  return at((lo + hi) / 2);
})();
/** Forward travel that keeps the standing foot where it was on the step. */
const stepDownShift = (() => { const a = skeleton(stepDownTop), b = skeleton(stepDownLow); return a.L.heel[0] - b.L.heel[0]; })();
/** Between the two: the standing sole stays on the step (`lift` = how high the lowest point is then). */
const stepDownAt = (t) => {
  const p = stepDownFoot({ ...lerpPose(stepDownTop, stepDownLow, t), lift: 0 });
  const sk = skeleton(p), sole = Math.min(sk.L.heel[1], sk.L.toe[1]);
  return { ...p, lift: Math.max(0, STEP_DOWN_BOX - (sole - lowestY(sk))) };
};
def('step-down', 'Eccentric step-down', {
  view: 'three-quarter', thumb: 5, stills: [0, 5], fixture: { kind: 'box', from: -24, to: 16, top: STEP_DOWN_BOX },
  keyframes: [
    kf(stepDownTop, 'air', { hold: 0.35, move: 0.24 }),
    ...[0.2, 0.4, 0.6, 0.8].map((t) => kf(stepDownAt(t), 'air', { move: 0.24 })),
    kf(stepDownLow, 'air', { hold: 0.2, move: 0.18 }),
    ...[0.8, 0.6, 0.4, 0.2].map((t) => kf(stepDownAt(t), 'air', { move: 0.18 })),
    kf(stepDownTop, 'air', { hold: 0.1 }),
  ],
});
const lungeSide = (() => {
  const p = P({ hipL: 98, kneeL: 104, ankleL: 32, hipAbdL: 26, hipRotL: -14, hipR: 24, kneeR: 2, spine: 40, neck: -28, ...both({ shoulder: 112, elbow: 10, shoulderAbd: 4 }) });
  return solve(p, 'hipAbdR', (sk) => sk.R.ankle[1] - sk.L.ankle[1], 0, 85);
})();
def('lateral-lunge', 'Lateral lunge', {
  view: 'front', stills: [0, 1, 2],
  // Feet together → a wide step (the other foot stays) → sit back into that hip with the other leg straight.
  keyframes: [
    kf(P(both({ hipAbd: 2, shoulder: 6 })), 'feet', { hold: 0.3, move: 0.4 }),
    kf(P({ hipL: 34, kneeL: 40, hipAbdL: 26, hipR: 10, kneeR: 12, ankleR: 8, spine: 12, ...both({ shoulder: 50, elbow: 20 }) }), 'R', { move: 0.45 }),
    kf(lungeSide, 'feet', { hold: 0.25, move: 0.45 }),
    kf(P({ hipL: 34, kneeL: 40, hipAbdL: 26, hipR: 10, kneeR: 12, ankleR: 8, spine: 12, ...both({ shoulder: 50, elbow: 20 }) }), 'R', { move: 0.4 }),
    kf(P(both({ hipAbd: 2, shoulder: 6 })), 'feet', { hold: 0.1 }),
  ],
});

// Hinges ---------------------------------------------------------------
// +7.5: the bar brushes the front of the thighs on the way up instead of passing through them.
const midfootX = (sk) => (sk.L.ankle[0] + sk.R.ankle[0]) / 2 + 7.5;
/** Straight arms holding a bar that stays over mid-foot (a vertical bar path). */
const barOverMidfoot = (p, w = 21) => {
  const tgt = (sgn) => (sk) => {
    const sh = sk[sgn > 0 ? 'L' : 'R'].shoulder;
    const x = midfootX(sk), dz = sgn * w - sh[2];
    const reachLen = ARM - 0.8;
    const dx = sh[0] - x;
    const dy = Math.sqrt(Math.max(1, reachLen * reachLen - dx * dx - dz * dz));
    return [x, sh[1] - dy, sgn * w];
  };
  return reachBoth(p, tgt(1), tgt(-1));
};
const barAtFloorTargets = barAtFloor();
/** Deadlift start: trunk at `lean`, hips lowered until straight arms reach the bar on the floor. */
const dlStart = (lean) => {
  const base = (k) => keepStance(P(both({ knee: k, hip: lean + k * 0.62, ankle: k * 0.36, hipAbd: 8 }), { spine: lean, neck: -28 }), P(both({ hipAbd: 8 })));
  let k = solve(base(60), 'kneeL', (sk) => {
    const q = base(sk.L.knee ? 0 : 0);
    return 0;
  }, 0, 1).kneeL;
  // 1D search on knee bend: distance shoulder → floor bar = straight arm.
  let lo = 20, hi = 120;
  const gap = (kn) => {
    const sk = skeleton(base(kn));
    const t = barAtFloorTargets[0](sk);
    return Math.hypot(t[0] - sk.L.shoulder[0], t[1] - sk.L.shoulder[1], t[2] - sk.L.shoulder[2]) - (ARM - 0.8);
  };
  for (let i = 0; i < 40; i++) { const m = (lo + hi) / 2; if (gap(m) > 0) lo = m; else hi = m; }
  k = (lo + hi) / 2;
  return reachBoth(base(k), ...barAtFloorTargets);
};
const dlSetup = dlStart(58);
const dlTop = barOverMidfoot(P(both({ hipAbd: 8 }), { neck: 0 }));
const dlKnee = barOverMidfoot(keepStance(P(both({ hip: 52, knee: 22, ankle: 8, hipAbd: 8 }), { spine: 44, neck: -20 }), P(both({ hipAbd: 8 }))));
def('deadlift', 'Deadlift', {
  view: 'side', implement: { kind: 'barbell', at: 'hands' }, thumb: 0,
  keyframes: [
    ...tween(kf(dlSetup, 'feet', { hold: 0.45, move: 0.6 }), kf(dlKnee, 'feet'), 1, barOverMidfoot),
    ...tween(kf(dlKnee, 'feet', { move: 0.6 }), kf(dlTop, 'feet'), 1, barOverMidfoot),
    kf(dlTop, 'feet', { hold: 0.35, move: 1.0 }),
    kf(dlSetup, 'feet', { hold: 0.2 }),
  ],
});
const rdlTop = barOverMidfoot(P(both({ knee: 8, hipAbd: 6 })));
const rdlLow = barOverMidfoot(P(both({ hip: 82, knee: 20, ankle: 8, hipAbd: 6 }), { spine: 72, neck: -30 }));
def('rdl', 'Romanian deadlift', {
  implement: { kind: 'barbell', at: 'hands' },
  keyframes: [
    ...tween(kf(rdlTop, 'feet', { hold: 0.3, move: 1.1 }), kf(rdlLow, 'feet'), 2, barOverMidfoot),
    ...tween(kf(rdlLow, 'feet', { hold: 0.15, move: 0.9 }), kf(rdlTop, 'feet'), 2, barOverMidfoot),
    kf(rdlTop, 'feet', { hold: 0.1 }),
  ],
});
const rowHinge = { ...both({ hip: 78, knee: 22, ankle: 10, hipAbd: 6 }), spine: 64, neck: -26 };
const rowHang = barOverMidfoot(P(rowHinge));
const rowTop = reachBoth(P(rowHinge), (sk) => add(add(add(sk.pelvis, up(sk), 22), fwd(sk), 11), lat(sk), 22),
  (sk) => add(add(add(sk.pelvis, up(sk), 22), fwd(sk), 11), lat(sk), -22), { rot: ROTS, prefer: (sk, sd) => sk[sd].elbow[1] * -1 });
def('bent-over-row', 'Barbell bent-over row', {
  view: 'three-quarter', implement: { kind: 'barbell', at: 'hands' },
  keyframes: rep3(rowHang, rowTop, { down: 0.7, upT: 0.9, holdTop: 0.25 }),
});
const slHinge = (lean, backHip, knee = 14) => P({ spine: lean, neck: -lean * 0.35, hipL: lean + 6, kneeL: knee, ankleL: 8,
  hipR: -(90 - lean) * 0.2 + backHip, kneeR: 6, ankleR: 10, shoulderL: lean, shoulderR: lean, elbowL: 4, elbowR: 4 });
def('single-leg-rdl', 'Single-leg Romanian deadlift', {
  implement: { kind: 'dumbbell', at: 'R' },
  keyframes: rep3(slHinge(4, 10, 8), P({ spine: 82, neck: -30, hipL: 84, kneeL: 18, ankleL: 12, hipR: -4, kneeR: 4, ankleR: 10,
    shoulderL: 82, shoulderR: 82, elbowL: 4, elbowR: 4 }), { contact: 'L', down: 1.2, upT: 1.0 }),
});
const bell = { kind: 'kettlebell', at: 'hands' };
const swingHike = reachBoth(P(both({ hip: 88, knee: 34, ankle: 16, hipAbd: 16, hipRot: -10 }), { spine: 66, neck: -34 }),
  (sk) => add(add(sk.pelvis, [0, -18, 0]), [-8, 0, 3]), (sk) => add(add(sk.pelvis, [0, -18, 0]), [-8, 0, -3]));
const swingFloat = P(both({ hipAbd: 14, knee: 4, shoulder: 92, shoulderAbd: 4, elbow: 2 }), { spine: -4 });
def('kettlebell-swing', 'Kettlebell swing', {
  view: 'side', implement: bell, loop: true, thumb: 1,
  keyframes: [kf(swingHike, 'feet', { hold: 0.05, move: 0.55 }), kf(swingFloat, 'feet', { hold: 0.12, move: 0.55 })],
});
/** Solves the trunk so the upper back rests at `height` above the floor (bench or floor). */
const upperBack = (sk) => add(add(sk.pelvis, up(sk), 32), fwd(sk), -9.5);
const backAt = (p, height, lo = -100, hi = -20) => solve(p, 'spine', (sk) => upperBack(sk)[1] - floorY(sk) - height, lo, hi);
const BENCH = 34;
const hipsBar = [(sk) => add(add(sk.pelvis, fwd(sk), 12), lat(sk), 24), (sk) => add(add(sk.pelvis, fwd(sk), 12), lat(sk), -24)];
const thrustPose = (hip, knee) => reachBoth(backAt(P(both({ hip, knee, ankle: 4, hipAbd: 10 })), BENCH), ...hipsBar);
const thrustBottom = thrustPose(88, 72);
const thrustTop = thrustPose(0, 92);
def('hip-thrust', 'Barbell hip thrust', {
  view: 'three-quarter', implement: { kind: 'barbell', at: 'hips' },
  fixture: { kind: 'bench', from: -64, to: -28, top: BENCH },
  keyframes: [
    ...tween(kf(thrustBottom, 'feet', { hold: 0.3, move: 0.8 }), kf(thrustTop, 'feet'), 2, (q) => reachBoth(backAt(q, BENCH), ...hipsBar)),
    ...tween(kf(thrustTop, 'feet', { hold: 0.35, move: 0.8 }), kf(thrustBottom, 'feet'), 2, (q) => reachBoth(backAt(q, BENCH), ...hipsBar)),
    kf(thrustBottom, 'feet', { hold: 0.1 }),
  ],
  thumb: 3,
});
const bridgeArms = both({ shoulder: 12, shoulderAbd: 18, elbow: 2 });
/** Straight arms resting on the floor beside the hips, whatever the trunk's slope. */
const armsOnFloor = (p, floor = floorY) => ['L', 'R'].reduce((q, s) => solve(q, `shoulder${s}`, (sk) => Math.min(sk[s].wrist[1] - 2.7, sk[s].handTip[1] - 1.5) - floor(sk), -60, 60), { ...p, wristL: 0, wristR: 0 });
const pelvisBack = (sk) => add(sk.pelvis, fwd(sk), -9.5);
const lieFlat = (p) => {
  let q = { ...p };
  for (let i = 0; i < 6; i++) {
    q = backAt(q, 0, -100, -60);
    const knee = solve(q, 'kneeL', (sk) => pelvisBack(sk)[1] - floorY(sk), 60, 150).kneeL;
    q = { ...q, kneeL: knee, kneeR: q.hipR === q.hipL ? knee : q.kneeR };
  }
  return q;
};
const bridgeDown = armsOnFloor(lieFlat(P(both({ hip: 60, knee: 104, ankle: 10, hipAbd: 8 }), bridgeArms)));
const bridgeUp = armsOnFloor(backAt(P(both({ hip: 2, knee: 96, ankle: 10, hipAbd: 8 }), bridgeArms), 0));
def('glute-bridge', 'Glute bridge', {
  keyframes: [
    ...tween(kf(bridgeDown, 'feet', { hold: 0.3, move: 0.8 }), kf(bridgeUp, 'feet'), 2, (q) => armsOnFloor(backAt(q, 0))),
    ...tween(kf(bridgeUp, 'feet', { hold: 0.4, move: 0.8 }), kf(bridgeDown, 'feet'), 2, (q) => armsOnFloor(backAt(q, 0))),
    kf(bridgeDown, 'feet', { hold: 0.1 }),
  ],
  thumb: 3,
});
// The free leg stays long, thighs side by side.
const slbDown = armsOnFloor(lieFlat(P({ hipL: 60, kneeL: 104, ankleL: 10, hipR: 60, kneeR: 4, ankleR: 10, ...bridgeArms })));
const slbUp = armsOnFloor(backAt(P({ hipL: 2, kneeL: 96, ankleL: 10, hipR: 6, kneeR: 4, ankleR: 10, ...bridgeArms }), 0));
def('single-leg-glute-bridge', 'Single-leg glute bridge', {
  keyframes: [
    ...tween(kf(slbDown, 'L', { hold: 0.3, move: 0.8 }), kf(slbUp, 'L'), 2, (q) => armsOnFloor(backAt(q, 0))),
    ...tween(kf(slbUp, 'L', { hold: 0.4, move: 0.8 }), kf(slbDown, 'L'), 2, (q) => armsOnFloor(backAt(q, 0))),
    kf(slbDown, 'L', { hold: 0.1 }),
  ],
  thumb: 3,
});
/** Kneeling (shins flat behind), body straight from knee to head, leaning by `lean`. */
const kneelLean = (lean, arms) => P(both({ hip: 0, knee: 90 - lean, ankle: -88 }), { spine: lean, neck: lean > 30 ? -20 : 0 }, arms);
const crossArms = both({ shoulder: 40, shoulderAbd: -20, elbow: 130 });
def('nordic-curl', 'Nordic hamstring curl', {
  thumb: 1,
  keyframes: [
    kf(kneelLean(0, crossArms), 'knees', { hold: 0.35, move: 2.0 }),
    kf(reachBoth(kneelLean(60, both({ wrist: -40 })), (sk) => [sk.L.shoulder[0] + 12, Math.min(sk.L.knee[1], sk.R.knee[1]) + 10, 16],
      (sk) => [sk.L.shoulder[0] + 12, Math.min(sk.L.knee[1], sk.R.knee[1]) + 10, -16]), 'knees', { hold: 0.1, move: 0.5 }),
    kf(flatHands(reachBoth(kneelLean(74, {}), (sk) => [sk.L.shoulder[0] + 4, Math.min(sk.L.knee[1], sk.R.knee[1]) - 5.2 + 2.9, 16],
      (sk) => [sk.L.shoulder[0] + 4, Math.min(sk.L.knee[1], sk.R.knee[1]) - 5.2 + 2.9, -16])), 'knees+hands', { hold: 0.2, move: 0.5 }),
    kf(reachBoth(kneelLean(52, both({ wrist: -30 })), (sk) => [sk.L.shoulder[0] + 10, Math.min(sk.L.knee[1], sk.R.knee[1]) + 14, 16],
      (sk) => [sk.L.shoulder[0] + 10, Math.min(sk.L.knee[1], sk.R.knee[1]) + 14, -16]), 'knees', { move: 0.6 }),
    kf(kneelLean(0, crossArms), 'knees', { hold: 0.1 }),
  ],
});
def('reverse-nordic', 'Reverse Nordic', {
  keyframes: rep3(kneelLean(0, crossArms), kneelLean(-40, crossArms), { contact: 'knees', down: 1.4, upT: 1.1 }),
});
/** Lying face down on the machine pad, hands holding its front end. */
const proneLegs = (knee) => {
  // The pad top is 15 below the pelvis centre; the hands rest on its front end (they may not go below it).
  const grip = (sgn) => (sk) => [sk.pelvis[0] + 60, sk.pelvis[1] - 15 + 3.5, sgn * 24];
  return reachBoth(P(both({ knee, ankle: 0, shoulder: 150, shoulderAbd: 30, elbow: 90 }), { spine: 90, neck: -20 }), grip(1), grip(-1), { rot: [-90, -75, -60, -45, -30, -15, 0, 15, 30, 45, 60, 75, 90], prefer: (sk, s) => Math.max(0, sk.pelvis[1] - 10.5 - sk[s].elbow[1]) * 5 });
};
def('prone-leg-curl', 'Lying leg curl', {
  // The pad runs from the chest to just above the knees; the lower legs curl free.
  fixture: { kind: 'bench', from: -40, to: 62, top: 34 },
  keyframes: rep3(proneLegs(4), proneLegs(118), { contact: 'front', down: 0.9, upT: 1.1 }).map((k) => ({ ...k, surface: 34 })),
});
/** Supine bridge: heels and upper back on the floor, pelvis lifted to `lift`. */
const slider = (knee, lift) => {
  const base = (hip) => {
    let q = P(both({ hip, knee, ankle: 16, shoulder: 12, shoulderAbd: 20 }), { spine: -80, neck: 14 });
    return solve(q, 'spine', (sk) => upperBack(sk)[1] - sk.L.heel[1], -110, -30);
  };
  let lo = -40, hi = 80;
  const f = (h) => { const sk = skeleton(base(h)); return (sk.pelvis[1] - 9.5) - sk.L.heel[1] - lift; };
  // Pelvis height changes monotonically with hip flexion here; bisect.
  const flo = f(lo);
  for (let i = 0; i < 40; i++) { const m = (lo + hi) / 2; if (Math.sign(f(m)) === Math.sign(flo)) lo = m; else hi = m; }
  return armsOnFloor(P(base((lo + hi) / 2), both({ elbow: 2, shoulderAbd: 16 })), (sk) => sk.L.heel[1]);
};
def('hamstring-slider-curl', 'Hamstring slider curl', {
  thumb: 1,
  keyframes: [
    kf(slider(14, 16), 'Lheel+Rheel', { hold: 0.3, move: 1.1 }),
    kf(slider(100, 24), 'Lheel+Rheel', { hold: 0.2, move: 1.2 }),
    kf(slider(14, 16), 'Lheel+Rheel', { hold: 0.1 }),
  ],
});
def('back-extension', 'Back extension', {
  fixture: { kind: 'bench', from: -6, to: 18, below: -8 },
  keyframes: rep3(P(both({ ankle: 0, shoulder: 40, shoulderAbd: -20, elbow: 130 }), { spine: 45 }),
    P(both({ hip: 80, ankle: 0, shoulder: 40, shoulderAbd: -20, elbow: 130 }), { spine: 125, neck: 10 }), { down: 1.0, upT: 1.0 })
    .map((k) => ({ ...k, pose: { ...k.pose, hipL: k.pose.spine === 45 ? 0 : 80, hipR: k.pose.spine === 45 ? 0 : 80 } })),
});
const tipToes = P(both({ ankle: -36 }));
def('calf-raise', 'Standing calf raise', {
  view: 'side', thumb: 1,
  keyframes: [kf(P(), 'feet', { hold: 0.25, move: 0.6 }), kf(tipToes, 'Ltoe+Rtoe', { hold: 0.35, move: 0.8 }), kf(P(), 'feet', { hold: 0.1 })],
});
const seatedArms = both({ shoulder: 38, elbow: 52, shoulderAbd: 8 });
const seatFlat = P(both({ hip: 90, knee: 90 }), seatedArms, { spine: 8 });
/** Heels up with the seat unmoved: hips flex back until the toes stay where the soles were. */
const seatTiptoe = solve(P(both({ hip: 90, knee: 90, ankle: -34 }), seatedArms, { spine: 8 }), 'hipL',
  (sk) => sk.L.toe[1] - skeleton(seatFlat).L.ankle[1], 60, 100);
seatTiptoe.hipR = seatTiptoe.hipL;
def('seated-calf-raise', 'Seated calf raise', {
  fixture: { kind: 'bench', from: -16, to: 14, below: -10 },
  keyframes: [kf(seatFlat, 'seat', { hold: 0.25, move: 0.7 }), kf(seatTiptoe, 'seat', { hold: 0.3, move: 0.8 }), kf(seatFlat, 'seat', { hold: 0.1 })],
});
/** The same with a dumbbell resting on each knee, hands holding them in place. */
const onKnees = (p) => reachBoth(p, (sk) => add(sk.L.knee, [-4, 10, 0]), (sk) => add(sk.R.knee, [-4, 10, 0]));
def('seated-calf-raise-dumbbells', 'Seated calf raise with dumbbells', {
  fixture: { kind: 'bench', from: -16, to: 14, below: -10 }, implement: { kind: 'dumbbells', at: 'hands' },
  keyframes: [kf(onKnees(seatFlat), 'seat', { hold: 0.25, move: 0.7 }), kf(onKnees(seatTiptoe), 'seat', { hold: 0.3, move: 0.8 }), kf(onKnees(seatFlat), 'seat', { hold: 0.1 })],
});
const wallLean = (ankle) => P(both({ ankle, shoulder: 0, elbow: 6 }), { spine: -14 });
def('tibialis-raise', 'Tibialis wall raise', {
  fixture: { kind: 'wall', at: -30 }, thumb: 1,
  keyframes: [kf(wallLean(14), 'feet', { hold: 0.2, move: 0.6 }), kf(wallLean(40), 'Lheel+Rheel', { hold: 0.3, move: 0.7 }), kf(wallLean(14), 'feet', { hold: 0.1 })],
});

// Upper body: pressing -----------------------------------------------
/** Tilts the trunk so the hands are `h` above the toes (push-up family). */
const handsAbove = (p, h, lo = 20, hi = 160) => solve(p, 'spine', (sk) => Math.min(sk.L.wrist[1] - 2.7, sk.L.handTip[1] - 1.5) - sk.L.toe[1] - h, lo, hi);
const plankArms = (sh, el) => both({ shoulder: sh, elbow: el, shoulderAbd: 12 + el * 0.2, ankle: 30, wrist: -85 });
const inclineTop = handsAbove(P(plankArms(84, 0), { neck: -10 }), 34, 20, 90);
const inclineLow = handsAbove(P(plankArms(28, 88), { neck: -10 }), 34, 20, 90);
def('incline-push-up', 'Incline push-up', {
  fixture: { kind: 'box', under: 'hands', width: 30, top: 34 },
  keyframes: rep3(inclineTop, inclineLow, { contact: 'Ltoe+Rtoe', down: 0.8, upT: 0.7 }),
});
const plyoAir = handsAbove(P(plankArms(92, 0), { neck: -12 }), 10, 20, 95);
def('plyo-push-up', 'Plyometric push-up', {
  thumb: 6,
  keyframes: [
    ...[0, 0.25, 0.5, 0.75].map((t) => kf(pushUpAt(t), 'hands+Ltoe+Rtoe', { hold: t === 0 ? 0.2 : 0, move: 0.14 })),
    kf(pushUpAt(1), 'hands+Ltoe+Rtoe', { hold: 0.05, move: 0.1, chain: [0, 2] }),
    kf(flatHands(handsAbove(P(plankArms(60, 40), { neck: -12 }), 0.5, 20, 95)), 'Ltoe+Rtoe', { move: 0.12, chain: [1, 2] }),
    kf(plyoAir, 'Ltoe+Rtoe', { hold: 0.05, move: 0.12, chain: [0, 2] }),
    kf(flatHands(handsAbove(P(plankArms(80, 14), { neck: -12 }), 2, 20, 95)), 'Ltoe+Rtoe', { move: 0.13, chain: [1, 2] }),
    kf(pushUpTop, 'hands+Ltoe+Rtoe', { hold: 0.2 }),
  ],
});
const pikeTop = handsAbove(P(both({ shoulder: 168, elbow: 0, shoulderAbd: 12, hip: 96, ankle: 24, wrist: -85 }), { neck: 10 }), 0, 100, 175);
const pikeLow = handsAbove(P(both({ shoulder: 120, elbow: 96, shoulderAbd: 26, hip: 104, ankle: 24, wrist: -85 }), { neck: 14 }), 0, 100, 175);
def('pike-push-up', 'Pike push-up', {
  keyframes: rep3(pikeTop, pikeLow, { contact: 'hands+Ltoe+Rtoe', down: 0.9, upT: 0.8 }),
});
const dbBenchTop = P(benchLegs, both({ shoulder: 90, shoulderAbd: 16, elbow: 0 }), { spine: -90 });
const dbBenchLow = P(benchLegs, both({ shoulder: 14, shoulderAbd: 52, elbow: 90 }), { spine: -90 });
def('dumbbell-bench-press', 'Dumbbell bench press', {
  view: 'three-quarter', fixture: { kind: 'bench', from: -56, to: 12, below: -10 }, implement: { kind: 'dumbbells', at: 'hands' },
  keyframes: rep3(dbBenchTop, dbBenchLow, { down: 0.9, upT: 0.8 }),
});
const incLegs = both({ hip: 62, knee: 90, ankle: 6, hipAbd: 14 });
def('incline-dumbbell-press', 'Incline dumbbell press', {
  view: 'three-quarter', fixture: { kind: 'incline' }, implement: { kind: 'dumbbells', at: 'hands' },
  keyframes: rep3(P(incLegs, both({ shoulder: 128, shoulderAbd: 14, elbow: 0 }), { spine: -38 }),
    P(incLegs, both({ shoulder: 40, shoulderAbd: 56, elbow: 96 }), { spine: -38 }), { contact: 'seat', down: 0.9, upT: 0.8 }),
});
const floorLegs = both({ hip: 56, knee: 100, ankle: 8, hipAbd: 10 });
def('floor-press', 'Dumbbell floor press', {
  view: 'three-quarter', implement: { kind: 'dumbbells', at: 'hands' },
  keyframes: rep3(lieFlat(P(floorLegs, both({ shoulder: 90, shoulderAbd: 14, elbow: 0 }))),
    lieFlat(P(floorLegs, both({ shoulder: 8, shoulderAbd: 58, elbow: 92 }))), { down: 0.9, upT: 0.8 }),
});
const pressRack = rack(P(both({ hipAbd: 6 })));
const pressTop = P(both({ shoulder: 176, shoulderAbd: 18, elbow: 2, hipAbd: 6 }), { neck: -4 });
def('overhead-press', 'Overhead press', {
  view: 'three-quarter', implement: { kind: 'barbell', at: 'hands' },
  keyframes: rep3(pressRack, pressTop, { down: 0.8, upT: 0.8, holdTop: 0.3 }),
});
def('push-press', 'Push press', {
  view: 'three-quarter', implement: { kind: 'barbell', at: 'hands' }, thumb: 2,
  keyframes: [
    kf(pressRack, 'feet', { hold: 0.3, move: 0.35 }),
    kf(rack(P(both({ hip: 22, knee: 30, ankle: 16, hipAbd: 6 }), { spine: 2 })), 'feet', { move: 0.22 }),
    kf(P(both({ shoulder: 150, shoulderAbd: 18, elbow: 40, ankle: -20, hipAbd: 6 })), 'Ltoe+Rtoe', { move: 0.25 }),
    kf(pressTop, 'feet', { hold: 0.35, move: 0.7 }),
    kf(pressRack, 'feet', { hold: 0.1 }),
  ],
});
const halfKneel = solve(P({ hipL: 88, kneeL: 90, ankleL: 0, hipR: -10, kneeR: 100, ankleR: -88 }), 'hipL',
  (sk) => sk.L.ankle[1] - (sk.R.knee[1] - 5.2), 50, 110);
def('landmine-press', 'Half-kneeling landmine press', {
  view: 'three-quarter', implement: { kind: 'landmine', at: 'R' },
  keyframes: rep3(P(halfKneel, { shoulderR: 40, shoulderAbdR: 10, elbowR: 125, shoulderL: 10, elbowL: 20 }),
    P(halfKneel, { shoulderR: 132, shoulderAbdR: 4, elbowR: 6, shoulderL: 10, elbowL: 20, twist: 6 }), { contact: 'L+Rknee', down: 0.8, upT: 0.8 }),
});
/** Bench dip: heels on the floor, hands on a bench behind at 34. */
/**
 * Bench dip, from where it touches: heels on the floor in front, hands on the
 * bench edge behind, hips just in front of the bench. The hips go straight
 * down as the elbows bend back; the hands never leave their spot.
 */
const DIP_HEEL = [76, 0], DIP_HAND = [-6, 34];
const dipArms = (p) => {
  let q = p;
  for (const [s, σ] of [['L', 1], ['R', -1]]) {
    q = reach(q, s, (sk) => [sk[s].heel[0] + DIP_HAND[0] - DIP_HEEL[0], sk[s].heel[1] + DIP_HAND[1], sk[s].heel[2] + σ * 8],
      { rot: [-30, -15, 0, 15, 30], prefer: (sk, side) => sk[side].elbow[0] - sk.pelvis[0] });
  }
  return q;
};
const dip = (px, py, spine) => {
  let q = P(both({ knee: 6, ankle: 0, shoulderAbd: 12, wrist: -75 }), { spine, neck: -6 });
  for (const [s, σ] of [['L', 1], ['R', -1]]) q = reachLeg(q, s, () => [DIP_HEEL[0] - px, 3.5 - py, σ * 9]);
  return dipArms(q);
};
const dipTop = dip(12, 32, -4), dipLow = dip(14, 20, 6); // down until the upper arms are about level, no deeper
def('bench-dip', 'Bench dip', {
  fixture: { kind: 'bench', from: -52, to: -12, top: 34 },
  keyframes: [
    ...tween(kf(dipTop, 'Lheel+Rheel', { hold: 0.35, move: 0.9 }), kf(dipLow, 'Lheel+Rheel'), 1, dipArms),
    ...tween(kf(dipLow, 'Lheel+Rheel', { hold: 0.2, move: 0.8 }), kf(dipTop, 'Lheel+Rheel'), 1, dipArms),
    kf(dipTop, 'Lheel+Rheel', { hold: 0.1 }),
  ],
});
const elbowsIn = { shoulderL: 8, shoulderR: 8, shoulderAbdL: 4, shoulderAbdR: 4 };
def('triceps-pressdown', 'Cable triceps pressdown', {
  view: 'three-quarter', implement: { kind: 'cable', at: 'hands', to: [26, 170, 0] },
  keyframes: rep3(P({ ...elbowsIn, elbowL: 100, elbowR: 100, spine: 8 }, both({ knee: 8 })), P({ ...elbowsIn, elbowL: 4, elbowR: 4, spine: 8 }, both({ knee: 8 })),
    { down: 0.7, upT: 0.8 }),
});

// Upper body: pulling -------------------------------------------------
const seatLegs = both({ hip: 90, knee: 90, hipAbd: 10 });
def('lat-pulldown', 'Lat pulldown', {
  view: 'three-quarter', fixture: { kind: 'bench', from: -16, to: 14, below: -10 }, implement: { kind: 'cable', at: 'hands', to: [4, 210, 0] },
  keyframes: rep3(P(seatLegs, both({ shoulder: 170, shoulderAbd: 34, elbow: 4 }), { spine: -8 }),
    P(seatLegs, both({ shoulder: 40, shoulderAbd: 62, elbow: 118 }), { spine: -14, neck: -6 }), { contact: 'seat', down: 0.8, upT: 1.0 }),
});
def('dead-hang', 'Dead hang', {
  view: 'three-quarter', fixture: { kind: 'bar' }, loop: true, thumb: 0,
  keyframes: [kf(barHang, 'grip', { hold: 1.0, move: 1.2, surface: 14 }), kf({ ...barHang, neck: -4, kneeL: 34, kneeR: 34 }, 'grip', { hold: 1.0, move: 1.2 })],
});
def('scapular-pull-up', 'Scapular pull-up', {
  view: 'three-quarter', fixture: { kind: 'bar' },
  keyframes: rep3(barHang, P(both({ shoulder: 160, shoulderAbd: 14, elbow: 2, hip: 8, knee: 30, ankle: -20 }), { spine: -6 }), { contact: 'grip', down: 0.6, upT: 0.7 })
    .map((k, i) => (i === 0 ? { ...k, surface: 14 } : k)),
});
def('hanging-knee-raise', 'Hanging knee raise', {
  view: 'side', fixture: { kind: 'bar' },
  keyframes: rep3(barHang, P(both({ shoulder: 172, shoulderAbd: 18, elbow: 4, hip: 104, knee: 100, ankle: -10 }), { spine: -8 }), { contact: 'grip', down: 0.8, upT: 0.9 })
    .map((k, i) => (i === 0 ? { ...k, surface: 14 } : k)),
});
/** Inverted row under a low bar (72 above the heels), 95 back from the heels towards the head. */
const rowBar = (sk, sgn) => [sk.L.heel[0] - 95, sk.L.heel[1] + 72, sgn * 24];
const invRow = (chestToBar) => {
  const base = (sp) => P(both({ ankle: 22, shoulder: 90, shoulderAbd: 20 }), { spine: sp, neck: 0 });
  // Bottom: straight arms reach the bar (body about 18° off the floor); top: the chest is at the bar.
  const gap = chestToBar
    ? (sk) => add(add(sk.pelvis, up(sk), 30), fwd(sk), 10)[1] - (rowBar(sk, 1)[1] - 5)
    : (sk) => { const bar = rowBar(sk, 1); return Math.hypot(bar[0] - sk.L.shoulder[0], bar[1] - sk.L.shoulder[1], bar[2] - sk.L.shoulder[2]) - (ARM - 1); };
  return reachBoth(solve(base(-60), 'spine', gap, -100, -30), (sk) => rowBar(sk, 1), (sk) => rowBar(sk, -1), { rot: ROTS, prefer: (sk, sd) => (chestToBar ? 1 : -1) * sk[sd].elbow[1] });
};
def('inverted-row', 'Inverted row', {
  view: 'side', fixture: { kind: 'bar' },
  keyframes: rep3(invRow(false), invRow(true), { contact: 'Lheel+Rheel', down: 0.8, upT: 0.9 }),
});
/** One-arm dumbbell row: left knee and hand on a bench, right foot on the floor. */
const dbRow = (pulled) => {
  let q = P({ spine: 84, neck: -30, hipR: 84, kneeR: 8, ankleR: 8, hipL: 90, kneeL: 90, ankleL: -88, hipAbdR: 8 });
  q = reach(q, 'L', (sk) => [sk.L.shoulder[0] + 2, sk.R.ankle[1] + 34 + 2.7, sk.L.shoulder[2]]);
  q = flatHands(q);
  const R = pulled
    ? reach(q, 'R', (sk) => add(add(sk.pelvis, up(sk), 15), lat(sk), -16), { rot: ROTS, prefer: (sk) => -sk.R.elbow[1] })
    : reach(q, 'R', (sk) => [sk.R.shoulder[0], sk.R.shoulder[1] - ARM + 1, sk.R.shoulder[2]]);
  return R;
};
def('dumbbell-row', 'One-arm dumbbell row', {
  view: 'rear-three-quarter', fixture: { kind: 'bench', from: -48, to: 34, top: 34 }, implement: { kind: 'dumbbell', at: 'R' },
  keyframes: rep3(dbRow(false), dbRow(true), { contact: 'R', down: 0.7, upT: 0.9 }),
});
const cableSeat = both({ hip: 96, knee: 24, ankle: 18, hipAbd: 8 });
def('seated-cable-row', 'Seated cable row', {
  view: 'side', fixture: { kind: 'bench', from: -20, to: 30, below: -10 }, implement: { kind: 'cable', at: 'hands', to: [70, 40, 0] },
  keyframes: rep3(P(cableSeat, both({ shoulder: 84, shoulderAbd: 6, elbow: 2 }), { spine: 12 }),
    // Sitting up tall (16° back) without the legs moving: the hips open by the same 16°.
    reachBoth(P(cableSeat, both({ hip: 80 }), { spine: -4 }), (sk) => add(add(sk.pelvis, up(sk), 20), fwd(sk), 11), (sk) => add(add(sk.pelvis, up(sk), 20), fwd(sk), 11),
      { rot: ROTS, prefer: (sk, sd) => sk[sd].elbow[0] }), { contact: 'seat', down: 0.8, upT: 1.0 }),
});
def('face-pull', 'Face pull', {
  view: 'three-quarter', implement: { kind: 'cable', at: 'hands', to: [90, 150, 0] },
  keyframes: rep3(P(both({ shoulder: 96, shoulderAbd: 6, elbow: 2, knee: 6 }), { spine: -4 }),
    P(both({ shoulder: 90, shoulderAbd: 84, shoulderRot: -70, elbow: 94, knee: 6 }), { spine: -6 }), { down: 0.7, upT: 0.9 }),
});
def('band-pull-apart', 'Band pull-apart', {
  view: 'front', implement: { kind: 'band', at: 'hands' },
  keyframes: rep3(P(both({ shoulder: 90, shoulderAbd: 4, elbow: 0 })), P(both({ shoulder: 90, shoulderAbd: 66, elbow: 0 })), { down: 0.7, upT: 0.8 }),
});
const flyHinge = { ...both({ hip: 72, knee: 22, ankle: 10, hipAbd: 6 }), spine: 62, neck: -26 };
def('reverse-fly', 'Bent-over reverse fly', {
  view: 'three-quarter', implement: { kind: 'dumbbells', at: 'hands' },
  keyframes: rep3(P(flyHinge, both({ shoulder: 62, shoulderAbd: 4, elbow: 14 })), P(flyHinge, both({ shoulder: 62, shoulderAbd: 84, elbow: 14 })), { down: 0.7, upT: 0.8 }),
});
def('band-external-rotation', 'Band external rotation', {
  view: 'front', implement: { kind: 'band', at: 'L', to: [10, 108, -40] },
  keyframes: rep3(P({ shoulderL: 4, shoulderAbdL: 8, elbowL: 90, shoulderRotL: 30 }), P({ shoulderL: 4, shoulderAbdL: 8, elbowL: 90, shoulderRotL: -70 }), { down: 0.7, upT: 0.8 }),
});
const proneBase = { spine: 90, neck: -14, ...both({ ankle: -80 }) };
const ROTW = 70;
def('prone-ytw', 'Prone Y-T-W raise', {
  view: 'front', thumb: 1, stills: [1, 2, 3],
  keyframes: [
    // Y: arms overhead in a Y, lifted off the floor (past 180 is above the body line).
    kf(P(proneBase, both({ shoulder: 188, shoulderAbd: 30, elbow: 0 })), 'front', { hold: 0.2, move: 0.6 }),
    kf(P(proneBase, both({ shoulder: 196, shoulderAbd: 40, elbow: 0 }), { neck: -24 }), 'front', { hold: 0.3, move: 0.7 }),
    // T: arms straight out to the sides, lifted just off the floor.
    kf(P(proneBase, both({ shoulder: -8, shoulderAbd: 90, elbow: 0 }), { neck: -24 }), 'front', { hold: 0.3, move: 0.7 }),
    // W: elbows bent and pulled back, forearms lifted.
    kf(P(proneBase, both({ shoulder: -14, shoulderAbd: 50, elbow: 92, shoulderRot: ROTW }), { neck: -24 }), 'front', { hold: 0.3, move: 0.7 }),
    kf(P(proneBase, both({ shoulder: 188, shoulderAbd: 30, elbow: 0 })), 'front', { hold: 0.1 }),
  ],
});
def('biceps-curl', 'Dumbbell curl', {
  view: 'three-quarter', implement: { kind: 'dumbbells', at: 'hands' },
  keyframes: rep3(P(both({ shoulder: 2, shoulderAbd: 8, elbow: 6, shoulderRot: -20 })), P(both({ shoulder: 16, shoulderAbd: 8, elbow: 138, shoulderRot: -20 })), { down: 0.8, upT: 0.9 }),
});
const rollerArms = both({ shoulder: 88, shoulderAbd: 12, elbow: 2 });
def('wrist-roller', 'Wrist roller', {
  view: 'three-quarter', implement: { kind: 'wristroller', at: 'hands' }, loop: true, thumb: 0,
  keyframes: [kf(P(rollerArms, { wristL: 40, wristR: -40 }), 'feet', { move: 0.45 }), kf(P(rollerArms, { wristL: -40, wristR: 40 }), 'feet', { move: 0.45 })],
});
const wcSeat = both({ hip: 90, knee: 90, hipAbd: 12 });
// Forearms along the thighs, the wrists just past the knees so the hands hang free.
const wcArms = (w) => reachBoth(P(wcSeat, { spine: 30, neck: -20 }), (sk) => add(sk.L.knee, [7, 7, -2]), (sk) => add(sk.R.knee, [7, 7, 2]));
def('wrist-curl', 'Seated wrist curl', {
  fixture: { kind: 'bench', from: -16, to: 14, below: -10 }, implement: { kind: 'dumbbells', at: 'hands' },
  keyframes: rep3({ ...wcArms(), wristL: -50, wristR: -50 }, { ...wcArms(), wristL: 60, wristR: 60 }, { contact: 'seat', down: 0.6, upT: 0.7 }),
});

// Gait ---------------------------------------------------------------
const mirror = (p) => {
  const out = {};
  for (const [k, v] of Object.entries(p)) {
    const o = k.endsWith('L') ? `${k.slice(0, -1)}R` : k.endsWith('R') ? `${k.slice(0, -1)}L` : k;
    out[o] = v;
  }
  return out;
};
/**
 * A treadmill-style gait loop: four phases for the left stride, mirrored for
 * the right. The pelvis stays put and the stance foot rolls back under it,
 * always on the floor ('air' contact → lowest point on the ground).
 */
const gait = (phases, { lean = 0, neck = 0, move = 0.1, extra = {} } = {}) => {
  const left = phases.map((ph) => P({ spine: lean, neck, ...extra, ...ph }));
  const frames = [...left, ...left.map(mirror)];
  return frames.map((p) => kf(p, 'air', { move }));
};
const armsSwing = (fwdL, backR, elbow) => ({ shoulderL: fwdL, shoulderR: backR, elbowL: elbow, elbowR: elbow, shoulderAbdL: 8, shoulderAbdR: 8 });

def('sprint', 'Sprinting', {
  path: { kind: 'line', length: 460 },
  loop: true, thumb: 0, stills: [0, 1, 2, 3],
  keyframes: gait([
    { hipL: 36, kneeL: 18, ankleL: 2, hipR: -12, kneeR: 96, ankleR: -24, ...armsSwing(-40, 60, 92), lift: 0 },
    { hipL: 8, kneeL: 40, ankleL: 22, hipR: 46, kneeR: 122, ankleR: 0, ...armsSwing(-10, 30, 92) },
    { hipL: -26, kneeL: 22, ankleL: -32, hipR: 84, kneeR: 96, ankleR: 8, ...armsSwing(45, -40, 88), lift: 4 },
    { hipL: -14, kneeL: 84, ankleL: -18, hipR: 58, kneeR: 40, ankleR: 4, ...armsSwing(30, -30, 90), lift: 9 },
  ], { lean: 12, neck: -6, move: 0.085 }),
});
def('jog', 'Easy run', {
  path: { kind: 'line', length: 380 },
  loop: true, thumb: 0, stills: [0, 1, 2, 3],
  keyframes: gait([
    { hipL: 26, kneeL: 14, ankleL: 4, hipR: -10, kneeR: 70, ankleR: -20, ...armsSwing(-26, 34, 86) },
    { hipL: 4, kneeL: 32, ankleL: 18, hipR: 30, kneeR: 88, ankleR: 0, ...armsSwing(-6, 16, 86) },
    { hipL: -20, kneeL: 16, ankleL: -26, hipR: 50, kneeR: 64, ankleR: 6, ...armsSwing(28, -24, 84), lift: 2 },
    { hipL: -10, kneeL: 56, ankleL: -14, hipR: 36, kneeR: 28, ankleR: 4, ...armsSwing(18, -16, 86), lift: 4 },
  ], { lean: 6, neck: -2, move: 0.13 }),
});
def('walk', 'Walking', {
  path: { kind: 'line', length: 300, speed: 110 },
  loop: true, thumb: 0,
  keyframes: gait([
    { hipL: 24, kneeL: 2, ankleL: 10, hipR: -14, kneeR: 14, ankleR: -22, ...armsSwing(-16, 18, 12) },
    { hipL: 4, kneeL: 8, ankleL: 4, hipR: 16, kneeR: 52, ankleR: 0, ...armsSwing(0, 2, 12) },
    { hipL: -16, kneeL: 4, ankleL: -8, hipR: 26, kneeR: 8, ankleR: 8, ...armsSwing(16, -14, 12) },
    { hipL: -12, kneeL: 30, ankleL: -24, hipR: 24, kneeR: 2, ankleR: 10, ...armsSwing(14, -14, 12) },
  ], { lean: 2, move: 0.17 }),
});
def('march', 'Marching', {
  path: { kind: 'line', length: 240, speed: 70 },
  loop: true, thumb: 1, stills: [0, 1, 3],
  keyframes: gait([
    { hipL: 0, kneeL: 2, hipR: 0, kneeR: 4, ...armsSwing(0, 0, 10) },
    { hipL: 0, kneeL: 2, hipR: 88, kneeR: 92, ankleR: 8, ...armsSwing(40, -30, 80) },
  ], { lean: 6, move: 0.28 }),
});
def('high-knees', 'High knees', {
  path: { kind: 'line', length: 220, speed: 60 },
  loop: true, thumb: 1,
  keyframes: gait([
    { hipL: 0, kneeL: 6, ankleL: -20, hipR: 40, kneeR: 60, ...armsSwing(-10, 20, 90) },
    { hipL: -4, kneeL: 4, ankleL: -30, hipR: 92, kneeR: 96, ankleR: -10, ...armsSwing(50, -40, 90), lift: 3 },
  ], { lean: 2, move: 0.12 }),
});
/** Agility-ladder quick feet: short, fast steps on the balls of the feet, two feet in each gap. */
def('ladder-quick-feet', 'Ladder quick feet', {
  path: { kind: 'line', length: 90, speed: 45 }, fixture: { kind: 'ladder', at: 6 },
  loop: true, thumb: 1,
  keyframes: gait([
    { hipL: 4, kneeL: 14, ankleL: -24, hipR: 30, kneeR: 50, ankleR: -10, ...armsSwing(-20, 30, 90) },
    { hipL: -6, kneeL: 20, ankleL: -30, hipR: 44, kneeR: 64, ankleR: -10, ...armsSwing(30, -24, 90), lift: 2 },
  ], { lean: 10, neck: -12, move: 0.09 }),
});
def('a-skip', 'A-skip', {
  path: { kind: 'line', length: 300, speed: 95 },
  loop: true, thumb: 1,
  keyframes: gait([
    { hipL: 0, kneeL: 8, ankleL: 0, hipR: 30, kneeR: 50, ...armsSwing(-10, 20, 90) },
    { hipL: -6, kneeL: 4, ankleL: -34, hipR: 90, kneeR: 100, ankleR: 10, ...armsSwing(55, -45, 90), lift: 5 },
    { hipL: 0, kneeL: 10, ankleL: 0, hipR: 20, kneeR: 30, ankleR: 0, ...armsSwing(10, -10, 90), lift: 1 },
  ], { lean: 3, move: 0.15 }),
});
def('b-skip', 'B-skip', {
  path: { kind: 'line', length: 300, speed: 95 },
  loop: true, thumb: 2, stills: [0, 1, 2, 5, 6],
  keyframes: gait([
    { hipL: 0, kneeL: 8, ankleL: 0, hipR: 30, kneeR: 50, ...armsSwing(-10, 20, 90) },
    { hipL: -6, kneeL: 4, ankleL: -34, hipR: 88, kneeR: 100, ankleR: 10, ...armsSwing(55, -45, 90), lift: 5 },
    { hipL: -6, kneeL: 4, ankleL: -34, hipR: 80, kneeR: 10, ankleR: 10, ...armsSwing(40, -35, 90), lift: 4 },
    { hipL: 0, kneeL: 10, ankleL: 0, hipR: 16, kneeR: 12, ankleR: 0, ...armsSwing(0, 0, 90), lift: 0 },
  ], { lean: 3, move: 0.14 }),
});
def('backpedal', 'Backpedal', {
  path: { kind: 'line', length: 300, dir: 'back', speed: 130 },
  loop: true, thumb: 0, stills: [0, 1, 2, 3],
  // Low, chest over the toes: the front foot pushes while the other reaches back to land on the ball of the foot.
  keyframes: gait([
    { hipL: 58, kneeL: 62, ankleL: 26, hipR: 34, kneeR: 96, ankleR: -12, ...armsSwing(-10, 20, 88) },
    { hipL: 66, kneeL: 34, ankleL: -10, hipR: 2, kneeR: 46, ankleR: -24, ...armsSwing(34, -24, 88), lift: 1 },
  ], { lean: 30, neck: -22, move: 0.14 }),
});

// Starts and changes of direction -------------------------------------------
def('acceleration-start', 'Acceleration start', {
  thumb: 1, stills: [0, 1, 3],
  keyframes: [
    kf(P({ spine: 30, neck: -14, hipL: 50, kneeL: 56, ankleL: 24, hipR: -4, kneeR: 40, ankleR: -30, ...armsSwing(-30, 40, 88) }), 'L+Rtoe', { hold: 0.35, move: 0.18 }),
    kf(P({ spine: 46, neck: -10, hipL: 8, kneeL: 10, ankleL: -32, hipR: 96, kneeR: 110, ankleR: 10, ...armsSwing(60, -50, 88) }), 'Ltoe', { move: 0.18 }),
    kf(P({ spine: 42, neck: -8, hipR: 20, kneeR: 30, ankleR: 20, hipL: 60, kneeL: 116, ankleL: -10, ...armsSwing(-40, 60, 88), lift: 3 }), 'air', { move: 0.18, travel: [34, 0] }),
    kf(P({ spine: 36, neck: -8, hipR: -8, kneeR: 12, ankleR: -30, hipL: 96, kneeL: 106, ankleL: 8, ...armsSwing(-50, 64, 88), lift: 2 }), 'Rtoe', { hold: 0.3, travel: [30, 0] }),
  ],
});
def('three-point-start', 'Three-point stance start', {
  thumb: 0,
  keyframes: [
    kf(flatHands(reach(toeDown(P({ spine: 76, neck: -18, hipL: 100, kneeL: 100, ankleL: 24, hipR: 64, kneeR: 104, shoulderL: -30, elbowL: 20 }), 'R'), 'R',
      (sk) => [sk.R.shoulder[0] + 4, sk.L.ankle[1] + 2.9, sk.R.shoulder[2]])), 'L+Rtoe', { hold: 0.5, move: 0.2 }),
    kf(P({ spine: 52, neck: -10, hipL: 12, kneeL: 12, ankleL: -30, hipR: 96, kneeR: 116, ankleR: 10, ...armsSwing(-40, 60, 88) }), 'Ltoe', { move: 0.2 }),
    kf(P({ spine: 44, neck: -8, hipR: -4, kneeR: 14, ankleR: -30, hipL: 94, kneeL: 104, ankleL: 8, ...armsSwing(60, -50, 88), lift: 2 }), 'Rtoe', { hold: 0.3, travel: [44, 0] }),
  ],
});
def('falling-start', 'Falling start', {
  thumb: 1, stills: [0, 1, 2, 3],
  keyframes: [
    kf(P(both({ ankle: -4 }), { spine: 2 }), 'feet', { hold: 0.3, move: 0.5 }),
    kf(P(both({ hip: 0, knee: 2, ankle: 22 }), { spine: 20, neck: -8, ...armsSwing(4, 4, 10) }), 'feet', { move: 0.2 }),
    kf(P({ spine: 40, neck: -10, hipL: 10, kneeL: 10, ankleL: -30, hipR: 94, kneeR: 110, ankleR: 10, ...armsSwing(60, -50, 88) }), 'Ltoe', { move: 0.2 }),
    kf(P({ spine: 40, neck: -8, hipR: -6, kneeR: 12, ankleR: -30, hipL: 94, kneeL: 104, ankleL: 8, ...armsSwing(-50, 64, 88), lift: 2 }), 'Rtoe', { hold: 0.3, travel: [42, 0] }),
  ],
});
// The stop: low and wide in a split stance, front shin near vertical, chest up, held.
const decelHold = toeDown(P({ spine: 30, neck: -18, hipL: 88, kneeL: 64, ankleL: 8, hipAbdL: 10, hipR: 26, kneeR: 54, hipAbdR: 12, shoulderL: 44, shoulderR: 44, elbowL: 72, elbowR: 72, shoulderAbdL: 14, shoulderAbdR: 14 }), 'R');
def('deceleration-stop', 'Deceleration to a stop', {
  thumb: 2, stills: [0, 1, 2],
  keyframes: [
    kf(P({ spine: 12, neck: -6, hipL: 60, kneeL: 30, ankleL: 10, hipR: -20, kneeR: 80, ankleR: -24, ...armsSwing(-30, 40, 88), lift: 3 }), 'air', { move: 0.18 }),
    kf(clear(P({ spine: 4, hipL: 50, kneeL: 30, ankleL: 12, hipR: -10, kneeR: 50, ankleR: -30, ...armsSwing(-20, 30, 80) }), 'L'), 'L', { move: 0.22, travel: [30, 0] }),
    kf(decelHold, 'L+Rtoe', { hold: 0.5 }),
  ],
});
def('cut-45', '45-degree cut', {
  view: 'three-quarter', thumb: 1, stills: [0, 1, 2],
  keyframes: [
    kf(P({ spine: 14, hipL: 40, kneeL: 30, ankleL: 10, hipR: -20, kneeR: 70, ankleR: -24, ...armsSwing(-30, 40, 88), lift: 3 }), 'air', { move: 0.16 }),
    // The outside (right) foot planted wide of the body, knee bent over it, the trunk already leaning the new way.
    kf(clear(P({ spine: 26, neck: -16, bend: 10, turn: 12, hipR: 44, kneeR: 34, ankleR: 14, hipAbdR: 34, hipRotR: -6, hipL: 52, kneeL: 84, ankleL: -6, hipAbdL: 4, ...armsSwing(30, -20, 80) }), 'R'), 'R', { hold: 0.12, move: 0.2, travel: [28, 0] }),
    kf(P({ spine: 34, neck: -12, turn: 45, hipR: -10, kneeR: 14, ankleR: -30, hipL: 94, kneeL: 104, ankleL: 8, ...armsSwing(-50, 60, 88), lift: 2 }), 'Rtoe', { hold: 0.3 }),
  ],
});
const stance = both({ hip: 56, knee: 66, ankle: 28, hipAbd: 20, hipRot: -4, shoulder: 30, elbow: 80, shoulderAbd: 14 });
// Low the whole way: the trail leg pushes, the lead foot reaches, then the feet close to hip width — never together.
const shuffleLow = { ...both({ hip: 66, knee: 72, ankle: 28, hipRot: -8, shoulder: 52, elbow: 70, shoulderAbd: 16 }), spine: 34, neck: -22 };
def('lateral-shuffle', 'Lateral shuffle', {
  path: { kind: 'line', length: 240, dir: 'left', speed: 140 },
  view: 'front', loop: true, thumb: 0, stills: [0, 1, 2],
  keyframes: [
    kf(P(shuffleLow, both({ hipAbd: 24 })), 'air', { move: 0.12, travel: [0, 0] }),
    kf(P(shuffleLow, { hipAbdL: 34, hipL: 60, kneeL: 62, hipAbdR: 30, hipR: 48, kneeR: 44, ankleR: 6, lift: 1.5 }), 'air', { move: 0.12 }),
    kf(P(shuffleLow, both({ hipAbd: 8 }), { lift: 1 }), 'air', { move: 0.12 }),
  ],
});
def('crossover-run', 'Crossover run', {
  path: { kind: 'line', length: 300, dir: 'left', speed: 170 },
  view: 'front', loop: true, thumb: 1, stills: [0, 1, 2, 3],
  keyframes: [
    kf(P(stance, { spine: 20, neck: -12, twist: 10 }), 'air', { move: 0.14 }),
    kf(P(stance, { spine: 20, neck: -12, hipR: 64, kneeR: 80, hipAbdR: -18, hipRotR: -20, twist: -24, turn: -20, lift: 3 }), 'air', { move: 0.14 }),
    kf(P(stance, { spine: 20, neck: -12, twist: 10 }), 'air', { move: 0.14 }),
    kf(P(stance, { spine: 20, neck: -12, hipL: 64, kneeL: 80, hipAbdL: -18, hipRotL: -20, twist: 24, turn: 20, lift: 3 }), 'air', { move: 0.14 }),
  ],
});
def('carioca', 'Carioca', {
  path: { kind: 'line', length: 260, dir: 'left', speed: 120 },
  view: 'front', loop: true, thumb: 1,
  keyframes: [
    kf(P(both({ hip: 16, knee: 20, ankle: 8, hipAbd: 14 }), { spine: 8, shoulderAbdL: 70, shoulderAbdR: 70, elbowL: 10, elbowR: 10 }), 'air', { move: 0.15 }),
    kf(P(both({ hip: 16, knee: 20, ankle: 8 }), { spine: 8, hipR: 40, kneeR: 50, hipAbdR: -20, hipRotR: -24, twist: -30, shoulderAbdL: 70, shoulderAbdR: 70, elbowL: 10, elbowR: 10, lift: 2 }), 'air', { move: 0.15 }),
    kf(P(both({ hip: 16, knee: 20, ankle: 8, hipAbd: 14 }), { spine: 8, shoulderAbdL: 70, shoulderAbdR: 70, elbowL: 10, elbowR: 10 }), 'air', { move: 0.15 }),
    kf(P(both({ hip: 16, knee: 20, ankle: 8 }), { spine: 8, hipR: -14, kneeR: 30, hipAbdR: -20, twist: 30, shoulderAbdL: 70, shoulderAbdR: 70, elbowL: 10, elbowR: 10, lift: 2 }), 'air', { move: 0.15 }),
  ],
});
def('lateral-band-walk', 'Lateral band walk', {
  path: { kind: 'line', length: 160, dir: 'left', speed: 32 },
  view: 'front', loop: true, thumb: 1, implement: { kind: 'band', at: 'hands', aroundKnees: true },
  keyframes: [
    kf(P(both({ hip: 36, knee: 42, ankle: 20, hipAbd: 12, shoulder: 30, elbow: 70 }), { spine: 22 }), 'feet', { hold: 0.1, move: 0.4 }),
    kf(P(both({ hip: 36, knee: 42, ankle: 20, shoulder: 30, elbow: 70 }), { spine: 22, hipAbdL: 26, hipAbdR: 12, kneeL: 36 }), 'R', { hold: 0.1, move: 0.4 }),
  ],
});

// Jumps and landings -----------------------------------------------------
const loadArms = both({ shoulder: -46, elbow: 14, shoulderAbd: 8 });
const reachArms = both({ shoulder: 170, elbow: 4, shoulderAbd: 14 });
const jumpLoad = P(both({ hip: 84, knee: 92, ankle: 32, hipAbd: 8 }), loadArms, { spine: 40, neck: -22 });
const takeoff = P(both({ ankle: -34, hipAbd: 6 }), reachArms, { spine: 2 });
const landSoft = P(both({ hip: 70, knee: 80, ankle: 30, hipAbd: 8, shoulder: 50, elbow: 30 }), { spine: 32, neck: -16 });
def('vertical-jump', 'Countermovement jump', {
  view: 'three-quarter', thumb: 3, stills: [0, 1, 3, 4],
  keyframes: [
    kf(P(both({ hipAbd: 6 })), 'feet', { hold: 0.3, move: 0.45 }),
    kf(jumpLoad, 'feet', { hold: 0.05, move: 0.18 }),
    kf(takeoff, 'Ltoe+Rtoe', { move: 0.2 }),
    kf(P(both({ ankle: -30, knee: 10, hipAbd: 6 }), reachArms, { lift: 30 }), 'air', { hold: 0.08, move: 0.26 }),
    kf(landSoft, 'feet', { hold: 0.35, move: 0.5 }),
    kf(P(both({ hipAbd: 6 })), 'feet', { hold: 0.1 }),
  ],
});
def('tuck-jump', 'Tuck jump', {
  view: 'side', thumb: 3, stills: [0, 2, 3, 4],
  keyframes: [
    kf(P(both({ hip: 40, knee: 46, ankle: 20, shoulder: -30, elbow: 20 }), { spine: 20 }), 'feet', { hold: 0.15, move: 0.18 }),
    kf(takeoff, 'Ltoe+Rtoe', { move: 0.15 }),
    kf(P(both({ ankle: -20, knee: 10 }), both({ shoulder: 60, elbow: 60 }), { lift: 18 }), 'air', { move: 0.13 }),
    kf(P(both({ hip: 120, knee: 130, ankle: -20, shoulder: 70, elbow: 70 }), { spine: 8, lift: 30 }), 'air', { move: 0.2 }),
    kf(landSoft, 'feet', { hold: 0.3, move: 0.3 }),
    kf(P(both({ hip: 40, knee: 46, ankle: 20, shoulder: -30, elbow: 20 }), { spine: 20 }), 'feet', { hold: 0.1 }),
  ],
});
def('broad-jump', 'Broad jump', {
  thumb: 3, stills: [1, 2, 3, 4],
  keyframes: [
    kf(P(both({ shoulder: 60, elbow: 10 })), 'feet', { hold: 0.3, move: 0.45 }),
    kf(P(both({ hip: 90, knee: 90, ankle: 30 }), loadArms, { spine: 52, neck: -18 }), 'feet', { hold: 0.05, move: 0.18 }),
    kf(P(both({ ankle: -30, hip: 0 }), both({ shoulder: 140, elbow: 10 }), { spine: 40 }), 'Ltoe+Rtoe', { move: 0.22 }),
    kf(P(both({ hip: 70, knee: 60, ankle: -10 }), both({ shoulder: 100, elbow: 20 }), { spine: 24, lift: 22 }), 'air', { move: 0.25, travel: [60, 0] }),
    kf(P(both({ hip: 94, knee: 96, ankle: 30, shoulder: 70, elbow: 30 }), { spine: 40, neck: -16 }), 'feet', { hold: 0.4, travel: [70, 0] }),
  ],
});
def('box-jump', 'Box jump', {
  thumb: 5, stills: [0, 1, 3, 5, 6], fixture: { kind: 'box', from: 58, to: 104, top: 50 },
  keyframes: [
    kf(P(both({ hipAbd: 6 })), 'feet', { hold: 0.3, move: 0.45 }),
    kf(jumpLoad, 'feet', { hold: 0.05, move: 0.18 }),
    kf(takeoff, 'Ltoe+Rtoe', { move: 0.2 }),
    kf(P(both({ hip: 100, knee: 110, ankle: -10 }), both({ shoulder: 100, elbow: 20 }), { spine: 20, lift: 72 }), 'air', { move: 0.24, travel: [22, 0] }),
    // Over the box before coming down onto it: the feet clear the front edge.
    kf(P(both({ hip: 100, knee: 104, ankle: 22 }), both({ shoulder: 90, elbow: 24 }), { spine: 22, lift: 18 }), 'air', { move: 0.14, surface: 50, travel: [50, 0] }),
    kf(P(both({ hip: 88, knee: 96, ankle: 32, shoulder: 70, elbow: 30 }), { spine: 34, neck: -16 }), 'feet', { hold: 0.2, move: 0.5, surface: 50, travel: [6, 0] }),
    kf(P(both({ hipAbd: 6 })), 'feet', { hold: 0.3, surface: 50 }),
  ],
});
def('depth-jump', 'Depth jump', {
  thumb: 3, stills: [0, 2, 4, 5], fixture: { kind: 'box', from: -26, to: 16, top: 40 },
  keyframes: [
    kf(P({ hipR: 30, kneeR: 30, ankleR: 0, shoulderL: 20, shoulderR: 20 }), 'L', { hold: 0.3, move: 0.3, surface: 40 }),
    kf(P(both({ ankle: -20, knee: 10, shoulder: 30 }), { lift: 2 }), 'air', { move: 0.3, surface: 40, travel: [36, 0] }),
    kf(P(both({ hip: 50, knee: 60, ankle: 28 }), loadArms, { spine: 32 }), 'feet', { move: 0.18, travel: [4, 0] }),
    kf(takeoff, 'Ltoe+Rtoe', { move: 0.2 }),
    kf(P(both({ ankle: -30, knee: 10 }), reachArms, { lift: 26 }), 'air', { move: 0.26 }),
    kf(landSoft, 'feet', { hold: 0.35 }),
  ],
});
def('drop-landing', 'Drop landing', {
  thumb: 2, fixture: { kind: 'box', from: -26, to: 16, top: 40 },
  keyframes: [
    kf(P({ hipR: 30, kneeR: 30, ankleR: 0, shoulderL: 20, shoulderR: 20 }), 'L', { hold: 0.35, move: 0.3, surface: 40 }),
    kf(P(both({ ankle: -20, knee: 10, shoulder: 40, elbow: 10 }), { lift: 2 }), 'air', { move: 0.3, surface: 40, travel: [36, 0] }),
    kf(P(both({ hip: 74, knee: 84, ankle: 32, shoulder: 70, elbow: 20, hipAbd: 8 }), { spine: 34, neck: -18 }), 'feet', { hold: 0.7, travel: [4, 0] }),
  ],
});
def('single-leg-hop-stick', 'Single-leg hop and stick', {
  thumb: 3, stills: [0, 1, 2, 3],
  keyframes: [
    kf(P({ hipL: 30, kneeL: 34, ankleL: 16, hipR: 40, kneeR: 80, spine: 20, shoulderL: -30, shoulderR: -30 }), 'L', { hold: 0.3, move: 0.2 }),
    kf(P({ ankleL: -30, hipR: 50, kneeR: 90, shoulderL: 90, shoulderR: 90, elbowL: 20, elbowR: 20 }), 'Ltoe', { move: 0.25 }),
    kf(P({ hipL: 20, kneeL: 30, ankleL: -20, hipR: 40, kneeR: 90, shoulderL: 70, shoulderR: 70, lift: 14 }), 'air', { move: 0.25, travel: [40, 0] }),
    kf(P({ hipL: 60, kneeL: 64, ankleL: 30, hipR: 40, kneeR: 100, spine: 28, shoulderL: 50, shoulderR: 50, elbowL: 20, elbowR: 20 }), 'L', { hold: 0.6, travel: [8, 0] }),
  ],
});
def('split-squat-jump', 'Split-squat jump', {
  thumb: 2, loop: true, stills: [0, 1, 2, 3],
  keyframes: [
    kf(splitFit(88, 92, -12, { spine: 6, ...armsSwing(-20, 30, 80) }), 'L+Rtoe', { hold: 0.05, move: 0.25 }),
    kf(P({ ankleL: -20, ankleR: -20, hipL: 20, hipR: -10, kneeR: 20, ...armsSwing(40, -30, 80), lift: 22 }), 'air', { move: 0.22 }),
    kf(mirror(splitFit(88, 92, -12, { spine: 6, ...armsSwing(-20, 30, 80) })), 'R+Ltoe', { hold: 0.05, move: 0.25 }),
    kf(P({ ankleL: -20, ankleR: -20, hipR: 20, hipL: -10, kneeL: 20, ...armsSwing(-30, 40, 80), lift: 22 }), 'air', { move: 0.22 }),
  ],
});
def('approach-jump', 'Approach jump', {
  view: 'side', thumb: 4,
  keyframes: [
    kf(P({ spine: 12, hipL: 40, kneeL: 30, ankleL: 10, hipR: -16, kneeR: 50, ankleR: -24, ...armsSwing(-20, 30, 80) }), 'L', { hold: 0.1, move: 0.26 }),
    kf(P({ spine: 20, hipR: 50, kneeR: 40, ankleR: 10, hipL: -20, kneeL: 40, ankleL: -30, ...armsSwing(30, -20, 60) }), 'R', { move: 0.24, travel: [50, 0] }),
    kf(P({ spine: 40, neck: -16, ...both({ hip: 80, knee: 84, ankle: 30 }), ...loadArms }), 'feet', { move: 0.18, travel: [40, 0] }),
    kf(takeoff, 'Ltoe+Rtoe', { move: 0.2 }),
    kf(P(both({ ankle: -30, knee: 10 }), { ...reachArms, shoulderR: 120, elbowR: 60, lift: 34 }), 'air', { hold: 0.1, move: 0.3 }),
    kf(landSoft, 'feet', { hold: 0.35 }),
  ],
});
def('pogo', 'Pogo hops', {
  view: 'three-quarter', loop: true, thumb: 1,
  keyframes: [
    kf(P(both({ knee: 10, ankle: 12, shoulder: 16, elbow: 80 })), 'feet', { move: 0.14 }),
    kf(P(both({ knee: 4, ankle: -34, shoulder: 16, elbow: 80 }), { lift: 8 }), 'air', { move: 0.14 }),
  ],
});
def('jump-rope', 'Jump rope', {
  view: 'three-quarter', loop: true, thumb: 1, implement: { kind: 'jumprope', at: 'hands' },
  keyframes: [
    kf(P(both({ knee: 8, ankle: 8, shoulder: 12, shoulderAbd: 22, elbow: 70 })), 'feet', { move: 0.15 }),
    kf(P(both({ knee: 4, ankle: -30, shoulder: 12, shoulderAbd: 22, elbow: 70 }), { lift: 6 }), 'air', { move: 0.15 }),
  ],
});
def('bound', 'Bounding', {
  path: { kind: 'line', length: 420 },
  loop: true, thumb: 1, stills: [0, 1, 2, 4],
  keyframes: gait([
    { hipL: 40, kneeL: 20, ankleL: 4, hipR: -20, kneeR: 50, ankleR: -24, ...armsSwing(-40, 50, 60) },
    { hipL: -30, kneeL: 10, ankleL: -30, hipR: 88, kneeR: 90, ankleR: 10, ...armsSwing(70, -50, 40), lift: 10 },
    { hipL: -20, kneeL: 60, ankleL: -20, hipR: 70, kneeR: 40, ankleR: 10, ...armsSwing(50, -40, 50), lift: 16 },
  ], { lean: 10, move: 0.16 }),
});
/** Landed on the left leg: knee over the foot, hips back, the free leg behind, the opposite arm across. */
const skaterLand = P({ spine: 36, neck: -20, hipL: 82, kneeL: 72, ankleL: 26, hipAbdL: 8, hipR: 18, kneeR: 74, ankleR: -16, hipAbdR: -10, bend: 6, twist: 12, shoulderL: -34, elbowL: 30, shoulderAbdL: 16, shoulderR: 62, elbowR: 46, shoulderAbdR: -6 });
def('skater-bound', 'Skater bound', {
  view: 'front', thumb: 1, loop: true, stills: [0, 1, 2],
  keyframes: [
    kf(clear(skaterLand, 'L'), 'L', { hold: 0.2, move: 0.3 }),
    kf(P({ spine: 16, hipL: 10, kneeL: 20, hipR: 30, kneeR: 50, hipAbdL: 14, hipAbdR: 4, lift: 14, shoulderAbdL: 40, shoulderAbdR: 30 }), 'air', { move: 0.3, travel: [0, -60] }),
    kf(clear(mirror(skaterLand), 'R'), 'R', { hold: 0.2, move: 0.3, travel: [0, -60] }),
    kf(P({ spine: 16, hipL: 30, kneeL: 50, hipR: 10, kneeR: 20, hipAbdL: 4, hipAbdR: 14, lift: 14, shoulderAbdL: 30, shoulderAbdR: 40 }), 'air', { move: 0.3, travel: [0, 60] }),
  ],
});

// Olympic-style lifts ------------------------------------------------------
const hangPos = barOverMidfoot(P(both({ hip: 40, knee: 22, ankle: 10, hipAbd: 8 }), { spine: 34, neck: -12 }));
const barAtHips = [(sk) => add(add(add(sk.pelvis, fwd(sk), 12), up(sk), 6), lat(sk), 21), (sk) => add(add(add(sk.pelvis, fwd(sk), 12), up(sk), 6), lat(sk), -21)];
const barAtChest = [(sk) => add(add(add(sk.pelvis, fwd(sk), 12), up(sk), 30), lat(sk), 21), (sk) => add(add(add(sk.pelvis, fwd(sk), 12), up(sk), 30), lat(sk), -21)];
const triple = reachBoth(P(both({ ankle: -30, hipAbd: 8 }), { spine: -6, neck: -4 }), ...barAtHips);
const catchRack = rack(P(both({ hip: 50, knee: 60, ankle: 26, hipAbd: 14, hipRot: -10 }), { spine: 14 }));
def('hang-clean', 'Hang power clean', {
  view: 'three-quarter', implement: { kind: 'barbell', at: 'hands' }, thumb: 3,
  keyframes: [
    kf(dlTop, 'feet', { hold: 0.3, move: 0.4 }),
    kf(hangPos, 'feet', { hold: 0.1, move: 0.2 }),
    kf(triple, 'Ltoe+Rtoe', { move: 0.16 }),
    kf(catchRack, 'feet', { hold: 0.2, move: 0.5 }),
    kf(pressRack, 'feet', { hold: 0.3 }),
  ],
});
def('high-pull', 'High pull', {
  view: 'three-quarter', implement: { kind: 'barbell', at: 'hands' }, thumb: 2,
  keyframes: [
    kf(hangPos, 'feet', { hold: 0.3, move: 0.22 }),
    kf(triple, 'Ltoe+Rtoe', { move: 0.2 }),
    kf(reachBoth(P(both({ ankle: -26, hipAbd: 8 }), { spine: -4 }), ...barAtChest, { rot: ROTS, prefer: (sk, sd) => -sk[sd].elbow[1] }), 'Ltoe+Rtoe', { hold: 0.1, move: 0.5 }),
    kf(hangPos, 'feet', { hold: 0.1 }),
  ],
});
def('dumbbell-snatch', 'Single-arm dumbbell snatch', {
  view: 'three-quarter', implement: { kind: 'dumbbell', at: 'R' }, thumb: 3, stills: [0, 3],
  keyframes: [
    kf(P(both({ hip: 70, knee: 50, ankle: 24, hipAbd: 14 }), { spine: 50, neck: -20, shoulderR: 50, elbowR: 4, shoulderL: 30, elbowL: 20 }), 'feet', { hold: 0.3, move: 0.2 }),
    kf(P(both({ ankle: -30, hipAbd: 10 }), { spine: -4, shoulderR: 60, shoulderAbdR: 40, elbowR: 100, shoulderL: -10 }), 'Ltoe+Rtoe', { move: 0.2 }),
    kf(P(both({ hip: 40, knee: 46, ankle: 20, hipAbd: 14 }), { spine: 12, shoulderR: 176, shoulderAbdR: 10, elbowR: 2, shoulderL: 30, elbowL: 30 }), 'feet', { hold: 0.15, move: 0.4 }),
    kf(P(both({ hipAbd: 10 }), { shoulderR: 178, shoulderAbdR: 10, elbowR: 2 }), 'feet', { hold: 0.3 }),
  ],
});
// Turkish get-up: lying → elbow → hand → bridge → kneel → stand (right arm up).
const tguArm = { shoulderR: 90, shoulderAbdR: 6, elbowR: 0 };
/** Leaning back until the supporting left hand is on the floor level with the planted right foot. */
const tguPropped = (p) => {
  const q = solve(p, 'spine', (sk) => (Math.min(sk.L.wrist[1] - 2.7, sk.L.handTip[1] - 1.5)) - sk.R.ankle[1], -85, 10);
  // The bell stays stacked straight above the shoulder whatever the lean.
  return { ...q, shoulderR: 180 + q.spine, shoulderAbdR: 6, elbowR: 0 };
};
/**
 * Turkish get-up, built from where things touch the floor: the left hand, the
 * right foot and the left heel (later the left knee) stay on the same spots
 * from lying down to the half-kneel, while the hips move between them. Spots
 * are on the floor (y 0) in the athlete's frame, the hips start at (0, 0).
 */
const TGU = { hand: [-24, 34], foot: [36, -14], heel: [74, 30], knee: [-26, 22] };
/** Local IK: nudges `joints` from where they are until err(skeleton) is smallest (no jumps to another solution). */
const refine = (p, joints, err) => {
  let q = { ...p }, e = err(skeleton(q), q);
  for (const step of [8, 4, 2, 1, 0.5, 0.25, 0.1]) {
    for (let improved = true, n = 0; improved && n < 200; n++) {
      improved = false;
      for (const j of joints) for (const d of [step, -step]) {
        const v = q[j] + d;
        if (/^(elbow|knee)/.test(j) && (v < 0 || v > 155)) continue; // hinges only bend one way
        if (/^hipAbd/.test(j) && (v < -30 || v > 90)) continue;
        if (/^hip[LR]$/.test(j) && (v < -95 || v > 170)) continue;
        const c = { ...q, [j]: v }, ce = err(skeleton(c), c);
        if (ce < e - 1e-9) { q = c; e = ce; improved = true; }
      }
    }
  }
  return q;
};
const dist = (a, b) => Math.hypot(a[0] - b[0], a[1] - b[1], a[2] - b[2]);
/**
 * leg: 'heel' (straight on the floor), 'knee' (kneeling on its spot) or 'free'
 * (as given). With `local`, every limb is nudged from the given pose (for the
 * in-betweens) instead of solved from scratch.
 */
const tguPose = ([px, py, pz], base, { hand = true, leg = 'heel', lean = false, local = false, localArms = local } = {}) => {
  const spot = ([x, z], up) => [x - px, up - py, z - pz];
  let q = P(base);
  // Lean sideways onto the hand until the straight arm can reach its spot.
  if (lean) q = solve(q, 'bend', (sk) => BONES.upperArm + BONES.forearm - 4 - dist(spot(TGU.hand, 2.7), sk.L.shoulder), 0, 80);
  const legTo = (side, target) => (local ? refine(q, [`hip${side}`, `hipAbd${side}`, `knee${side}`], (sk) => dist(sk[side].ankle, target)) : reachLeg(q, side, () => target));
  q = legTo('R', spot(TGU.foot, 0));
  if (q.hipAbdR < -30) q = refine({ ...q, hipAbdR: -30 }, ['hipR', 'kneeR'], (sk) => dist(sk.R.ankle, spot(TGU.foot, 0)));
  if (leg === 'knee') {
    // Left knee down on its spot (hip flexion + abduction), shin and foot back along the floor.
    const target = spot(TGU.knee, 5.2);
    // The knee's height must be exact (it sets the floor); where along the floor, as close as it gets.
    const kneeErr = (k) => 10 * Math.abs(k[1] - target[1]) + Math.hypot(k[0] - target[0], k[2] - target[2]);
    // A keyframe searches for the thigh reaching back and down to the spot;
    // an in-between only nudges the blended leg (so it never flips).
    if (!local) {
      let best = null;
      for (let h = -95; h <= 120; h += 1) for (let a = -30; a <= 80; a += 1) {
        const e = kneeErr(skeleton({ ...q, hipL: h, hipAbdL: a }).L.knee) + 0.1 * Math.abs(h + 60);
        if (!best || e < best.e) best = { e, h, a };
      }
      q = { ...q, hipL: best.h, hipAbdL: best.a };
    }
    q = refine(q, ['hipL', 'hipAbdL'], (sk) => kneeErr(sk.L.knee));
    q = solve(q, 'kneeL', (sk) => sk.L.ankle[1] - (target[1] - 5.2 + 4), 40, 140);
    q = solve(q, 'ankleL', (sk) => sk.L.toe[1] - (target[1] - 5.2 + 1), -130, 0);
  } else if (leg === 'free') {
    // The sweeping leg stays as close to its blended path as it can while the
    // knee and foot pass over the floor, not through it.
    const ref = { ...q }, floor = -py;
    const above = (y, min) => Math.max(0, floor + min - y) * 40;
    q = refine(q, ['hipL', 'hipAbdL', 'kneeL'], (sk, c) => Math.abs(c.hipL - ref.hipL) + Math.abs(c.hipAbdL - ref.hipAbdL) + Math.abs(c.kneeL - ref.kneeL)
      + above(sk.L.knee[1], 6) + above(Math.min(sk.L.ankle[1], sk.L.toe[1], sk.L.heel[1]), 2));
  } else if (leg === 'heel') {
    q = { ...q, ankleL: 0 };
    q = legTo('L', spot(TGU.heel, 3.5));
    q = solve(q, 'ankleL', (sk) => sk.L.heel[1] - (0 - py), -30, 40);
  }
  if (hand) {
    const target = spot(TGU.hand, 2.7);
    const armTo = (p) => (localArms ? refine(p, ['shoulderL', 'shoulderAbdL', 'elbowL'], (sk) => dist(sk.L.wrist, target)) : reach(p, 'L', () => target));
    const wR = q.wristR;
    q = armTo({ ...flatHands(armTo(q)), wristR: wR });
  }
  // The bell stacked straight above the right shoulder, arm locked.
  const bell = (sk) => add(sk.R.shoulder, [0, BONES.upperArm + BONES.forearm - 0.3, 0]);
  return localArms ? refine(q, ['shoulderR', 'shoulderAbdR', 'elbowR'], (sk) => dist(sk.R.wrist, bell(sk))) : reach(q, 'R', bell);
};
/**
 * The get-up's keyframes, with solved in-betweens where the hand, foot and
 * heel or knee stay planted (`mid`: what the in-betweens keep on the floor).
 */
const tguSequence = (frames) => {
  // Each keyframe after the first sitting-up one starts from the one before, so the
  // limbs keep the same solution (an elbow never flips) from frame to frame.
  const poses = [];
  frames.forEach((f, i) => poses.push(i < 2 ? tguPose(f.pel, f.base, f.opts) : tguPose(f.pel, { ...poses[i - 1], ...f.base }, { ...f.opts, local: f.opts?.leg !== 'knee', localArms: true })));
  const out = [];
  frames.forEach((f, i) => {
    const steps = f.steps ?? 0, move = f.move ?? 0.6;
    out.push(kf(poses[i], f.contact, { hold: f.hold ?? 0, move: move / (steps + 1), ...(steps ? { chain: [0, steps + 1] } : {}) }));
    for (let k = 1; k <= steps; k++) {
      const t = k / (steps + 1), g = frames[i + 1];
      const pel = f.pel.map((v, j) => v + (g.pel[j] - v) * t + (j === 1 ? (f.mid.lift ?? 0) * Math.sin(Math.PI * t) : 0));
      out.push(kf(tguPose(pel, lerpPose(poses[i], poses[i + 1], t), { ...f.mid.opts, local: true }), f.mid.contact, { move: move / (steps + 1), chain: [k, steps + 1] }));
    }
  });
  return out;
};
def('turkish-get-up', 'Turkish get-up', {
  view: 'three-quarter', implement: { kind: 'kettlebell', at: 'R' }, thumb: 4,
  keyframes: [
    ...tguSequence([
      { pel: [0, 9.5, 0], base: { spine: -90, neck: 10 }, contact: 'back', hold: 0.4, move: 0.8 },
      // Up onto the left forearm and then the hand: the chest turns toward the bell.
      { pel: [0, 9.5, 0], base: { spine: -42, twist: 22, bend: 12, neck: -6 }, contact: 'Lhand+R+Lheel', move: 0.8, steps: 2, mid: { contact: 'Lhand+R+Lheel', opts: {} } },
      // Hips bridge up between the hand, the right foot and the left heel…
      { pel: [16, 40, 4], base: { spine: -66, twist: 22, bend: 10, neck: -10 }, contact: 'Lhand+R+Lheel', hold: 0.2, move: 0.7, steps: 4, mid: { contact: 'Lhand+R', opts: { leg: 'free' } } },
      // …and the straight leg sweeps back under the body onto the knee.
      { pel: [2, 28, 12], base: { spine: -14, twist: 12, neck: -6 }, opts: { leg: 'knee', lean: true }, contact: 'Lhand+R+Lknee', move: 0.7, steps: 2, mid: { contact: 'R+Lknee', opts: { hand: false, leg: 'knee' } } },
      // Torso up off the hand to the half-kneel.
      { pel: [-16, 44, 10], base: { spine: 0, bend: 0, twist: 0, neck: 0, shoulderL: 10, shoulderAbdL: 12, elbowL: 10 }, opts: { hand: false, leg: 'knee' }, contact: 'R+Lknee', hold: 0.3, move: 0.9 },
    ]),
    kf(reach(P(), 'R', (sk) => add(sk.R.shoulder, [0, BONES.upperArm + BONES.forearm - 0.3, 0])), 'feet', { hold: 0.4 }),
  ],
});
// Burpee: stand → squat, hands down → kick back to plank → push-up → jump in → jump.
const burpSquat = flatHands(reachBoth(keepStance(P(both({ hip: 120, knee: 124, ankle: 36, hipAbd: 14 }), { spine: 54, neck: -20 }), P()),
  (sk) => [sk.L.ankle[0] + 26, sk.L.ankle[1] + 2.8, 23.5], (sk) => [sk.L.ankle[0] + 26, sk.L.ankle[1] + 2.8, -23.5]));
/**
 * Halfway through the jump back: hands planted, feet off the floor. Chosen
 * from a small grid so neither half of the jump (squat → hop → plank)
 * swings a knee or foot through the floor.
 */
const burpHop = (() => {
  let best = null;
  for (const spine of [40, 50, 60, 70, 80, 90, 100]) for (const hip of [70, 90, 110, 130]) for (const knee of [40, 70, 100]) {
    const pose = flatHands(P(pushUpTop, both({ hip, knee, ankle: 20 }), { spine }));
    const probe = { slug: 'probe', keyframes: [kf(burpSquat, 'feet+hands', { move: 0.3 }), kf(pose, 'hands', { move: 0.3 }), kf(pushUpTop, 'hands')] };
    const placed = placeKeyframes(probe);
    let low = Infinity;
    for (let t = 0; t <= 1; t += 0.02) low = Math.min(low, lowestY(frameAt(probe, t, placed)));
    const hands = keyframeAt(probe, 1, placed);
    const lift = Math.min(hands.L.ankle[1], hands.R.ankle[1]);
    const score = Math.min(low, 0) * 10 + Math.min(lift, 12);
    if (!best || score > best.score) best = { score, pose };
  }
  return best.pose;
})();
/** On the way into the hop: hips already up, legs still long (between the plank and the hop). */
const burpPike = flatHands({ ...lerpPose(pushUpTop, burpHop, 0.5), spine: burpHop.spine + 8, kneeL: burpHop.kneeL * 0.6, kneeR: burpHop.kneeR * 0.6 });
def('burpee', 'Burpee', {
  thumb: 3, stills: [0, 1, 3, 7, 14, 17],
  keyframes: [
    kf(P(), 'feet', { hold: 0.15, move: 0.35 }),
    // The feet jump back and forward with the hands planted: mid-jump only the hands touch.
    kf(burpSquat, 'feet+hands', { move: 0.14 }),
    kf(burpHop, 'hands', { move: 0.14 }),
    // The push-up: hands and toes stay put (the same plank as the push-up pattern).
    ...pushFrames([0, 0.25, 0.5, 0.75], 0, 0.09),
    kf(pushUpAt(1), 'hands', { move: 0.08 }),
    ...pushFrames([0.75, 0.5, 0.25], 0, 0.08),
    kf(pushUpTop, 'hands', { move: 0.07 }),
    kf(burpPike, 'hands', { move: 0.07 }),
    kf(burpHop, 'hands', { move: 0.13 }),
    kf(burpSquat, 'feet+hands', { move: 0.15 }),
    // Hands come off the floor as the hips rise, then the jump.
    kf(keepStance(P(both({ hip: 84, knee: 96, ankle: 32, hipAbd: 14, shoulder: 40, elbow: 20 }), { spine: 42, neck: -16 }), burpSquat), 'feet', { move: 0.16 }),
    kf(takeoff, 'Ltoe+Rtoe', { move: 0.2 }),
    kf(P(both({ ankle: -30, knee: 8 }), reachArms, { lift: 20 }), 'air', { move: 0.3 }),
    kf(P(), 'feet', { hold: 0.1 }),
  ],
});
/** Plank on the right toes (the straight leg) with the left knee driven in: hands and right toes share the floor. */
const mcPlank = (hipL, kneeL) => {
  const level = (p) => solve(p, 'spine', (sk) => Math.min(sk.L.wrist[1] - 2.7, sk.L.handTip[1] - 1.5) - sk.R.toe[1], 30, 120);
  return flatHands(level(flatHands(level(P(both({ shoulder: 82, elbow: 0, shoulderAbd: 10, wrist: -85, ankle: 30 }), { hipL, kneeL, ankleL: -30, neck: -10 })))));
};
/** Mid-switch: a small hop, hips up, both feet off the floor as the legs pass. */
const mcSwitch = flatHands(P(both({ shoulder: 82, elbow: 0, shoulderAbd: 10, wrist: -85, hip: 50, knee: 60, ankle: -30 }), { spine: 85, neck: -10 }));
def('mountain-climber', 'Mountain climbers', {
  loop: true, thumb: 0, stills: [0, 2],
  keyframes: [
    kf(mcPlank(118, 150), 'hands+Rtoe', { move: 0.1 }),
    kf(mcSwitch, 'hands', { move: 0.1 }),
    kf(mirror(mcPlank(118, 150)), 'hands+Ltoe', { move: 0.1 }),
    kf(mcSwitch, 'hands', { move: 0.1 }),
  ],
});
const crawl = (a) => handsAbove(P(both({ hip: 90, knee: 90, ankle: 30, shoulder: 88, elbow: 0, shoulderAbd: 8, wrist: -85 }), { neck: -14 },
  { hipL: 90 + a, kneeL: 90 + a * 0.4, hipR: 90 - a, kneeR: 90 - a * 0.4, shoulderL: 88 - a * 0.6, shoulderR: 88 + a * 0.6 }), 0, 40, 110);
/** Both feet tucked on the balls of the feet, toes pointing forward: the back leg's knee (not its ankle) brings its toes down. */
const crawlTucked = (a) => { const p = crawl(a), s = a > 0 ? 'R' : 'L', o = a > 0 ? 'L' : 'R'; return solve(p, `knee${s}`, (sk) => sk[s].toe[1] - sk[o].toe[1], 40, 140); };
def('bear-crawl', 'Bear crawl', {
  path: { kind: 'line', length: 200, speed: 50 },
  loop: true, thumb: 0,
  keyframes: [kf(crawlTucked(16), 'hands+Ltoe+Rtoe', { move: 0.35 }), kf(crawlTucked(-16), 'hands+Ltoe+Rtoe', { move: 0.35 })],
});
const sledArms = both({ shoulder: 110, elbow: 30, shoulderAbd: 10 });
/** Hands on top of the sled's uprights (40 high, `SLED_AT` + 8…12 ahead of the pelvis). */
const SLED_AT = 58;
const sledLow = (sk) => Math.min(sk.L.toe[1], sk.L.heel[1], sk.R.toe[1], sk.R.heel[1]);
const sledGrip = (w) => (sk) => [sk.pelvis[0] + SLED_AT + 10, sledLow(sk) + 38, w];
const sledPhase = (ph) => reachBoth(P({ spine: 65, neck: -24, ...ph }), sledGrip(12), sledGrip(-12));
def('sled-push', 'Sled push', {
  loop: true, thumb: 0, stills: [0, 1, 2, 3], fixture: { kind: 'sled', at: SLED_AT }, path: { kind: 'line', length: 260 },
  keyframes: (() => {
    // Drive phase: front foot planted under the hips, back leg fully extended onto its toes; then the swing.
    const drive = solve(P({ spine: 65, hipL: 75, kneeL: 75, ankleL: 22, hipR: 0, kneeR: 8, ankleR: -30 }), 'hipR',
      (sk) => sk.R.toe[1] - Math.min(sk.L.heel[1], sk.L.toe[1]), -40, 40);
    const left = [sledPhase({ hipL: 75, kneeL: 75, ankleL: 22, hipR: drive.hipR, kneeR: 8, ankleR: -30 }),
      sledPhase({ hipL: 45, kneeL: 45, ankleL: 30, hipR: 40, kneeR: 95, ankleR: -10 })];
    return [...left, ...left.map(mirrorKit)].map((p) => kf(p, 'air', { move: 0.3 }));
  })(),
});
def('sled-drag', 'Backward sled drag', {
  loop: true, thumb: 0, implement: { kind: 'band', at: 'hands', to: [90, 20, 0] }, fixture: { kind: 'sled', at: 88 }, path: { kind: 'line', length: 220, dir: 'back' },
  keyframes: gait([
    { hipL: 50, kneeL: 70, ankleL: 30, hipR: 70, kneeR: 90, ankleR: -10, ...both({ shoulder: 60, elbow: 10 }) },
    { hipL: 60, kneeL: 60, ankleL: 20, hipR: 30, kneeR: 70, ankleR: -10, ...both({ shoulder: 60, elbow: 10 }) },
  ], { lean: 10, neck: -4, move: 0.3 }),
});
const carryArms = both({ shoulder: 0, shoulderAbd: 10, elbow: 0 });
const walkPhases = (arms, extra = {}) => [
  { hipL: 22, kneeL: 2, ankleL: 10, hipR: -12, kneeR: 14, ankleR: -20, ...arms, ...extra },
  { hipL: 4, kneeL: 8, ankleL: 4, hipR: 14, kneeR: 48, ankleR: 0, ...arms, ...extra },
  { hipL: -14, kneeL: 4, ankleL: -8, hipR: 24, kneeR: 8, ankleR: 8, ...arms, ...extra },
  { hipL: -10, kneeL: 28, ankleL: -22, hipR: 22, kneeR: 2, ankleR: 10, ...arms, ...extra },
];
def('farmers-carry', "Farmer's carry", {
  path: { kind: 'line', length: 280, speed: 100 }, view: 'three-quarter', loop: true, thumb: 0, stills: [0, 1, 2, 3], implement: { kind: 'dumbbells', at: 'hands' }, keyframes: gait(walkPhases(carryArms), { move: 0.2 }) });
def('suitcase-carry', 'Suitcase carry', {
  path: { kind: 'line', length: 280, dir: 'left', speed: 100 }, view: 'front', loop: true, thumb: 0, implement: { kind: 'dumbbell', at: 'R' }, keyframes: gait(walkPhases({ ...carryArms, shoulderAbdL: 20 }, { bend: 3 }), { move: 0.2 }) });
def('overhead-carry', 'Overhead carry', {
  path: { kind: 'line', length: 280, speed: 100 }, view: 'three-quarter', loop: true, thumb: 0, implement: { kind: 'dumbbells', at: 'hands' }, keyframes: gait(walkPhases(both({ shoulder: 176, shoulderAbd: 14, elbow: 2 })), { move: 0.2 }) });
const ropeStance = both({ hip: 50, knee: 50, ankle: 22, hipAbd: 14 });
def('battle-ropes', 'Battle rope waves', {
  view: 'three-quarter', loop: true, thumb: 0, implement: { kind: 'rope', at: 'hands' },
  keyframes: [
    kf(P(ropeStance, { spine: 26, shoulderL: 70, elbowL: 30, shoulderR: 30, elbowR: 30 }), 'feet', { move: 0.16 }),
    kf(P(ropeStance, { spine: 26, shoulderL: 30, elbowL: 30, shoulderR: 70, elbowR: 30 }), 'feet', { move: 0.16 }),
  ],
});

// Medicine-ball throws -----------------------------------------------------
// The ball leaves the hands: it flies away (a throw for distance), or hits
// the wall and comes back to the hands (wall throws, `wall` = its distance).
const mb = { kind: 'medball', at: 'chest' };
const MEDBALL = { r: 7.5 };
/**
 * load → release → follow-through, the ball in `hand` until the release.
 * `to` is where it goes, [forward, up, left] from the pelvis; `wall` also
 * draws a wall there and brings the ball back while the athlete resets.
 */
function throwPattern(slug, name, { view = 'side', hand = 'hands', load, loadC = 'feet', release, releaseC, windup = 0.3, to, arc = 30, wall, sideWall, fixture }) {
  def(slug, name, {
    view, thumb: 1, ball: MEDBALL,
    ...(wall ? { fixture: { kind: 'wall', at: wall } } : sideWall ? { fixture: { kind: 'wall', side: 1, at: sideWall } } : fixture ? { fixture } : {}),
    keyframes: [
      kf(load, loadC, { hold: 0.3, move: windup, ball: hand }),
      kf(release, releaseC, { move: 0.2, ball: hand, ballArc: wall || sideWall ? 6 : arc }),
      kf(release, releaseC, { hold: 0.3, move: 0.6, ball: { at: to } }),
      kf(load, loadC, { hold: 0.1, ball: wall || sideWall ? hand : 'none' }),
    ],
  });
}
const chestLoad = P(both({ hip: 30, knee: 34, ankle: 16, hipAbd: 10, shoulder: 30, elbow: 130, shoulderAbd: 20 }), { spine: 16 });
const chestRelease = P({ hipL: 30, kneeL: 20, ankleL: 10, hipR: -10, kneeR: 20, ankleR: -30, ...both({ shoulder: 88, elbow: 2, shoulderAbd: 8 }), spine: 20 });
throwPattern('chest-pass', 'Medicine-ball chest pass', { load: chestLoad, release: chestRelease, releaseC: 'L+Rtoe', windup: 0.2, to: [260, 40, 0], arc: 10 });
throwPattern('chest-pass-wall', 'Medicine-ball chest pass to a wall', { load: chestLoad, release: chestRelease, releaseC: 'L+Rtoe', windup: 0.2, to: [104, 40, 0], wall: 110 });
const ohLoad = P({ hipL: 20, kneeL: 10, hipR: -14, kneeR: 16, ankleR: -20, ...both({ shoulder: 196, elbow: 70 }), spine: -14 });
const ohRelease = P({ hipL: 34, kneeL: 22, ankleL: 12, hipR: -8, kneeR: 12, ankleR: -32, ...both({ shoulder: 110, elbow: 4 }), spine: 24 });
throwPattern('overhead-throw-medball', 'Overhead medicine-ball throw', { load: ohLoad, loadC: 'L+Rtoe', release: ohRelease, releaseC: 'L+Rtoe', windup: 0.25, to: [280, 40, 0], arc: 40 });
throwPattern('overhead-throw-wall', 'Overhead medicine-ball throw to a wall', { load: ohLoad, loadC: 'L+Rtoe', release: ohRelease, releaseC: 'L+Rtoe', windup: 0.25, to: [104, 60, 0], wall: 110 });
/** Both hands on a ball straight above / in front of the body, `half` apart. */
const onBall = (p, f, h) => reachBoth(p, (sk) => add(sk.pelvis, [f, h, 6.5]), (sk) => add(sk.pelvis, [f, h, -6.5]), { rot: [-30, -15, 0, 15, 30], prefer: (sk, s) => Math.abs(sk[s].elbow[2]) });
const slamTop = onBall(P(both({ ankle: -26, hipAbd: 10 }), { spine: -8 }), 4, 88);
const slamLow = onBall(P(both({ hip: 96, knee: 70, ankle: 26, hipAbd: 12 }), { spine: 66, neck: -26 }), 46, -28);
// Slam: driven into the floor in front of the feet, one bounce back up to the hands.
def('medball-slam', 'Medicine-ball slam', {
  view: 'three-quarter', thumb: 1, ball: MEDBALL,
  keyframes: [
    kf(slamTop, 'Ltoe+Rtoe', { hold: 0.2, move: 0.22, ball: 'hands' }),
    kf(slamLow, 'feet', { hold: 0.2, move: 0.3, ball: { floor: 'hands', dx: 6 } }),
    kf(slamLow, 'feet', { hold: 0.15, move: 0.6, ball: 'hands' }),
    kf(slamTop, 'Ltoe+Rtoe', { hold: 0.1, ball: 'hands' }),
  ],
});
// Side-on throws to the athlete's right. Both hands stay on the ball; the hips turn first, the back (left) heel comes up.
const ROT = [-60, -45, -30, -15, 0, 15, 30, 45, 60];
/** Both hands on a ball `f` forward, `h` up, `l` left of the pelvis, in the axes of a body turned by `turn`. */
const ballAt = (p, turn, f, h, l, half = 6.5) => {
  const c = Math.cos((turn * Math.PI) / 180), n = Math.sin((turn * Math.PI) / 180);
  const at = (w) => (sk) => {
    const z = apply(sk.chest, [0, 0, 1]);
    return add(add(sk.pelvis, [f * c - l * n, h, f * n + l * c]), z, w);
  };
  return reachBoth(p, at(half), at(-half), { rot: ROT, prefer: elbowsDown });
};
const rotStance = { ...both({ hip: 40, knee: 46, ankle: 20, hipAbd: 18 }), spine: 20, neck: -10 };
const rotLoad = ballAt(P(rotStance, { twist: 42, neckTurn: -40, hipL: 46, kneeL: 54 }), 0, 12, 12, 25);
const rotHips = ballAt(plantFeet(P(rotStance, { turn: -34, twist: 34, neckTurn: -36, spine: 16 }), P(rotStance)), 0, 23, 14, 8);
/** Hips turned to the target; the back (left) foot turns on its ball: heel up, the ankle over the toes. */
const rotThrough = (pose) => {
  const feet = plantFeet(P(rotStance, { turn: -64, twist: -22, spine: 12, neck: -4, hipRotR: 30 }, pose), P(rotStance));
  const L = skeleton(feet).L.ankle;
  return toeDown(reachLeg(feet, 'L', () => add(L, [0, 9, -7])), 'L');
};
const rotRelease = ballAt(rotThrough({}), -90, 53, 31, 0);
const SIDE_WALL = { fixture: { kind: 'wall', side: 1, at: -128 } };
const rotThrow = (slug, name, [load, hips, release], { to, hand = 'hands', arc = 6, back = hand, ...extra }) => def(slug, name, {
  view: 'front', thumb: 1, ball: MEDBALL, stills: [0, 1, 2], ...extra,
  keyframes: [
    kf(load, 'feet', { hold: 0.3, move: 0.18, ball: hand }),
    kf(hips, 'R+Ltoe', { move: 0.14, ball: hand }),
    kf(release, 'R+Ltoe', { move: 0.2, ball: hand, ballArc: arc }),
    kf(release, 'R+Ltoe', { hold: 0.3, move: 0.6, ball: { at: to } }),
    kf(load, 'feet', { hold: 0.1, ball: back }),
  ],
});
rotThrow('rotational-throw-wall', 'Rotational medicine-ball throw to a wall', [rotLoad, rotHips, rotRelease], { to: [20, 40, -118], ...SIDE_WALL });
// The step-through: the back (left) foot swings through and lands ahead, the chest ends square to the target.
const stepThroughMid = ballAt(P({ turn: -48, twist: 26, neckTurn: -26, spine: 12, hipR: 24, kneeR: 30, ankleR: 14, hipL: 34, kneeL: 62, ankleL: 0, hipAbdL: 8 }), 0, 25, 13, 5);
const stepThroughEnd = ballAt(P({ turn: -90, twist: -8, spine: 14, neck: -6, hipL: 46, kneeL: 34, ankleL: 8, hipR: -12, kneeR: 18, ankleR: -30 }), -90, 47, 32, 0);
def('rotational-throw', 'Rotational medicine-ball throw', {
  view: 'front', thumb: 1, ball: MEDBALL, stills: [0, 1, 2],
  keyframes: [
    kf(rotLoad, 'feet', { hold: 0.3, move: 0.22, ball: 'hands' }),
    kf(stepThroughMid, 'R', { move: 0.18, ball: 'hands' }),
    kf(toeDown(stepThroughEnd, 'R'), 'L+Rtoe', { move: 0.2, ball: 'hands', ballArc: 20 }),
    kf(toeDown(stepThroughEnd, 'R'), 'L+Rtoe', { hold: 0.3, move: 0.6, ball: { at: [20, 40, -280] } }),
    kf({ ...stepThroughMid, shoulderAbdL: (stepThroughMid.shoulderAbdL ?? 0) + 16, elbowL: 50 }, 'R', { move: 0.3, ball: 'none' }),
    kf(rotLoad, 'feet', { hold: 0.1, ball: 'none' }),
  ],
});
// Side-on scoop: from the back hip, low, into a wall beside you.
const scoopStance = { ...both({ hip: 56, knee: 58, ankle: 24, hipAbd: 18 }), spine: 32, neck: -20 };
rotThrow('rotational-scoop-wall', 'Side-on medicine-ball scoop toss to a wall', [
  ballAt(P(scoopStance, { twist: 34, neckTurn: -30, hipL: 62, kneeL: 66 }), 0, 16, -8, 30),
  ballAt(plantFeet(P(scoopStance, { turn: -30, twist: 24, neckTurn: -26, spine: 26 }), P(scoopStance)), 0, 34, -8, 4),
  ballAt(rotThrough({ spine: 8 }), -90, 48, 16, 0),
], { to: [20, 24, -118], ...SIDE_WALL });
const scoopLoad = P(both({ hip: 92, knee: 80, ankle: 30, hipAbd: 14, shoulder: 60, elbow: 4 }), { spine: 66, neck: -20 });
const scoopRelease = P(both({ ankle: -30, hipAbd: 10, shoulder: 170, elbow: 4 }), { spine: -10 });
throwPattern('scoop-toss', 'Medicine-ball scoop toss', { load: scoopLoad, release: scoopRelease, releaseC: 'Ltoe+Rtoe', to: [300, 120, 0], arc: 60 });
throwPattern('scoop-toss-wall', 'Medicine-ball scoop toss to a wall', { load: scoopLoad, release: scoopRelease, releaseC: 'Ltoe+Rtoe', to: [104, 110, 0], wall: 110 });
// Shot-put throw, side-on: the ball at the neck on the side away from the target, weight on the back leg; legs and
// hips turn first, then the arm punches through up and out.
const atNeck = (sk) => add(add(add(sk.L.shoulder, apply(sk.chest, [1, 0, 0]), 9), apply(sk.chest, [0, 1, 0]), 3), apply(sk.chest, [0, 0, 1]), -3);
const HIGH = { rot: [-90, -75, ...ROT, 75, 90], prefer: (sk, s) => -sk[s].elbow[1] };
const shotLoad = reach(reach(P(rotStance, { twist: 34, neckTurn: -30, bend: 8, hipL: 54, kneeL: 62, hipR: 30, kneeR: 26 }), 'L', atNeck, HIGH),
  'R', (sk) => add(sk.pelvis, [22, 46, -46]), { rot: ROT, prefer: elbowsDown });
const shotHips = reach(reach(plantFeet(P(rotStance, { turn: -34, twist: 22, neckTurn: -30, spine: 12 }), P(rotStance)), 'L', atNeck, HIGH),
  'R', (sk) => add(sk.pelvis, [26, 30, -34]), { rot: ROT, prefer: elbowsDown });
const shotRelease = reach({ ...rotThrough({ spine: 2, twist: -34 }), shoulderR: 10, shoulderAbdR: 16, elbowR: 90 }, 'L', (sk) => add(sk.L.shoulder, [2, 30, -40]));
rotThrow('shot-put-throw', 'Medicine-ball shot-put throw', [shotLoad, shotHips, shotRelease], { hand: 'L', to: [20, 60, -300], arc: 30, back: 'none' });
rotThrow('shot-put-throw-wall', 'Medicine-ball shot-put throw to a wall', [shotLoad, shotHips, shotRelease], { hand: 'L', to: [20, 64, -118], ...SIDE_WALL });

// Core ----------------------------------------------------------------------
const breathe = (p, contact, d = {}) => [
  kf(p, contact, { hold: 0.9, move: 1.3 }),
  kf({ ...p, ...Object.fromEntries(Object.entries(d).map(([k, v]) => [k, p[k] + v])) }, contact, { hold: 0.9, move: 1.3 }),
];
/** Forearm plank: elbows under the shoulders, forearms flat, toes down. */
const forearmPlank = solve(P(both({ shoulder: 88, elbow: 90, shoulderAbd: 10, ankle: 30, wrist: 0 }), { neck: -8 }), 'spine',
  (sk) => (sk.L.elbow[1] - 3.8) - sk.L.toe[1], 50, 100);
def('plank', 'Plank', { loop: true, thumb: 0, keyframes: breathe(forearmPlank, 'Ltoe+Rtoe', { neck: -3 }) });
/** Side plank on the left forearm: the whole body tilted onto its left side. */
const sidePlank = { ...P(both({ ankle: 0 }), { shoulderL: 0, shoulderAbdL: 84, elbowL: 90, shoulderRotL: 90, shoulderR: 0, shoulderAbdR: 150, elbowR: 4, bend: 68 }) };
def('side-plank', 'Side plank', { view: 'front', loop: true, thumb: 0, keyframes: breathe(sidePlank, 'air', { bend: 1 }) });
def('copenhagen-plank', 'Copenhagen plank', {
  view: 'front', loop: true, thumb: 0, fixture: { kind: 'bench', under: 'Rfoot', width: 34, top: 30 },
  // Top (right) leg resting on a bench 30 up; the bottom leg hangs underneath.
  keyframes: breathe(solve({ ...sidePlank, hipAbdL: 8, kneeL: 10, hipL: 0 }, 'bend', (sk) => sk.R.ankle[1] - (sk.L.elbow[1] - 3.8) - 30, 20, 88), 'air', { hipAbdR: 1 }),
});
const hollow = P(both({ hip: 42, knee: 0, ankle: -30, shoulder: 176, shoulderAbd: 6, elbow: 0 }), { spine: -72, neck: 20 });
def('hollow-hold', 'Hollow body hold', { loop: true, thumb: 0, keyframes: breathe(hollow, 'back', { spine: -2 }) });
const bugBase = P(both({ hip: 90, knee: 90, ankle: 0, shoulder: 90, shoulderAbd: 6, elbow: 0 }), { spine: -90, neck: 12 });
def('dead-bug', 'Dead bug', {
  view: 'three-quarter', loop: true, thumb: 1,
  keyframes: [
    kf(bugBase, 'back', { hold: 0.2, move: 0.9 }),
    kf({ ...bugBase, shoulderL: 176, hipR: 18, kneeR: 8 }, 'back', { hold: 0.3, move: 0.9 }),
    kf(bugBase, 'back', { hold: 0.2, move: 0.9 }),
    kf({ ...bugBase, shoulderR: 176, hipL: 18, kneeL: 8 }, 'back', { hold: 0.3, move: 0.9 }),
  ],
});
/** Quadruped: hands under shoulders, knees under hips, shins flat. */
const quad = (extra = {}) => solve(P(both({ hip: 90, knee: 90, ankle: -88, shoulder: 90, elbow: 0, shoulderAbd: 4, wrist: -85 }), { neck: -10 }, extra), 'spine',
  (sk) => Math.min(sk.L.wrist[1] - 2.7, sk.L.handTip[1] - 1.5) - (sk.L.knee[1] - 5.2), 60, 120);
def('bird-dog', 'Bird dog', {
  view: 'three-quarter', loop: true, thumb: 1,
  keyframes: [
    kf(quad(), 'hands+knees', { hold: 0.2, move: 0.9 }),
    kf({ ...quad(), shoulderL: 176, elbowL: 0, wristL: 0, hipR: 0, kneeR: 0, ankleR: -40 }, 'Rhand+Lknee', { hold: 0.5, move: 0.9 }),
    kf(quad(), 'hands+knees', { hold: 0.2, move: 0.9 }),
    kf({ ...quad(), shoulderR: 176, elbowR: 0, wristR: 0, hipL: 0, kneeL: 0, ankleL: -40 }, 'Lhand+Rknee', { hold: 0.5, move: 0.9 }),
  ],
});
def('superman', 'Superman hold', {
  loop: true, thumb: 1,
  keyframes: [
    kf(P(both({ shoulder: 170, elbow: 0, ankle: -80 }), { spine: 90, neck: -10 }), 'front', { hold: 0.3, move: 0.8 }),
    kf(P(both({ shoulder: 184, elbow: 0, ankle: -80, hip: -16 }), { spine: 84, neck: -24 }), 'front', { hold: 1.0, move: 0.8 }),
  ],
});
const situpLegs = both({ hip: 60, knee: 100, ankle: 10, hipAbd: 8 });
def('sit-up', 'Sit-up', {
  keyframes: rep3(lieFlat(P(situpLegs, both({ shoulder: 40, shoulderAbd: -30, elbow: 130 }), { neck: 14 })),
    P(situpLegs, both({ shoulder: 40, shoulderAbd: -30, elbow: 130 }), { spine: lieFlat(P(situpLegs)).spine + 60, neck: 10, hipL: lieFlat(P(situpLegs)).hipL + 60, hipR: lieFlat(P(situpLegs)).hipR + 60, kneeL: lieFlat(P(situpLegs)).kneeL, kneeR: lieFlat(P(situpLegs)).kneeR }),
    { contact: 'feet', down: 0.8, upT: 0.8 }),
});
const pallofStance = both({ hip: 18, knee: 22, ankle: 10, hipAbd: 14 });
const pallofIn = reachBoth(P(pallofStance), chestPoint(12, 16, 2), chestPoint(12, 16, -2), { rot: ROTS, prefer: elbowsDown });
const pallofOut = reachBoth(P(pallofStance), chestPoint(46, 14, 2), chestPoint(46, 14, -2));
def('pallof-press', 'Pallof press', {
  view: 'front', implement: { kind: 'band', at: 'hands', to: [20, 110, 90] },
  keyframes: rep3(pallofIn, pallofOut, { down: 0.7, upT: 0.8, holdLow: 0.8 }),
});
// Both hands together on the handle, arms long: from high on the left, across the body, down to outside the right knee.
const chopHands = (p, turn, f, h, l) => ballAt(p, turn, f, h, l, 2.5);
const chopStance = both({ hip: 18, knee: 24, ankle: 10, hipAbd: 18 });
def('woodchop', 'Band woodchop', {
  view: 'three-quarter', implement: { kind: 'cable', at: 'hands', to: [10, 190, 70] }, stills: [0, 1, 2],
  keyframes: [
    kf(chopHands(P(chopStance, { twist: 34, neckTurn: 16 }), 0, 22, 70, 26), 'feet', { hold: 0.35, move: 0.4 }),
    kf(chopHands(plantFeet(P(chopStance, { turn: -6, twist: 4, spine: 10 }), P(chopStance)), 0, 46, 34, 2), 'feet', { move: 0.35 }),
    kf(chopHands(plantFeet(P(both({ hip: 40, knee: 46, ankle: 18, hipAbd: 18 }), { turn: -26, twist: -24, neckTurn: -4, spine: 24, neck: -8 }), P(chopStance)), 0, 30, 2, -34), 'R+Ltoe', { hold: 0.2, move: 0.45 }),
    kf(chopHands(plantFeet(P(chopStance, { turn: -6, twist: 4, spine: 10 }), P(chopStance)), 0, 46, 34, 2), 'feet', { move: 0.4 }),
    kf(chopHands(P(chopStance, { twist: 34, neckTurn: 16 }), 0, 22, 70, 26), 'feet', { hold: 0.1 }),
  ],
});
def('landmine-rotation', 'Landmine rotation', {
  view: 'three-quarter', implement: { kind: 'landmine', at: 'L' }, loop: true, thumb: 0,
  keyframes: [
    kf(P(both({ hip: 16, knee: 20, ankle: 10, hipAbd: 18 }), { twist: 0, shoulderL: 110, shoulderR: 110, shoulderAbdL: -20, shoulderAbdR: -20, elbowL: 4, elbowR: 4 }), 'feet', { hold: 0.1, move: 0.7 }),
    kf(P(both({ hip: 16, knee: 20, ankle: 10, hipAbd: 18 }), { twist: 40, bend: 0, shoulderL: 80, shoulderR: 80, shoulderAbdL: -30, shoulderAbdR: 10, elbowL: 4, elbowR: 4 }), 'feet', { hold: 0.2, move: 0.7 }),
    kf(P(both({ hip: 16, knee: 20, ankle: 10, hipAbd: 18 }), { twist: 0, shoulderL: 110, shoulderR: 110, shoulderAbdL: -20, shoulderAbdR: -20, elbowL: 4, elbowR: 4 }), 'feet', { hold: 0.1, move: 0.7 }),
    kf(P(both({ hip: 16, knee: 20, ankle: 10, hipAbd: 18 }), { twist: -40, bend: 0, shoulderL: 80, shoulderR: 80, shoulderAbdL: 10, shoulderAbdR: -30, elbowL: 4, elbowR: 4 }), 'feet', { hold: 0.2, move: 0.7 }),
  ],
});
const tapPlank = plantPlankWide();
/** The plank with the feet a little wider than the hips (steadier), hands under the shoulders. */
function plantPlankWide() { return flatHands(handsToFloor(flatHands(P(pushUpTop, both({ hipAbd: 10 }))))); }
const tap = (s) => {
  const o = s === 'L' ? 'R' : 'L';
  return reach({ ...tapPlank, [`wrist${s}`]: 0 }, s, (sk) => add(add(sk[o].shoulder, apply(sk.chest, [1, 0, 0]), 8), apply(sk.chest, [0, 0, 1]), s === 'L' ? 5 : -5),
    { rot: [0, 15, 30, 45, 60, 75, 90], prefer: (sk) => sk[s].elbow[1] });
};
def('plank-shoulder-tap', 'Plank shoulder tap', {
  view: 'three-quarter', loop: true, thumb: 1, stills: [0, 1, 3],
  keyframes: [
    kf(tapPlank, 'hands', { hold: 0.1, move: 0.35 }),
    kf(tap('L'), 'Rhand', { hold: 0.2, move: 0.35 }),
    kf(tapPlank, 'hands', { hold: 0.1, move: 0.35 }),
    kf(tap('R'), 'Lhand', { hold: 0.2, move: 0.35 }),
  ],
});
/** Kneeling ab-wheel rollout: knees down, straight arms on the wheel on the floor. */
const rollout = (lean) => {
  const q = P(both({ hip: 0 - (90 - lean) * 0.2, knee: 90 - lean + (90 - lean) * 0.2, ankle: -88 }), { spine: lean, neck: -14 });
  return reachBoth(q, (sk) => [sk.L.shoulder[0] + (lean > 60 ? 18 : 6), sk.L.knee[1] - 5.2 + 7 + 3.5, 6], (sk) => [sk.L.shoulder[0] + (lean > 60 ? 18 : 6), sk.L.knee[1] - 5.2 + 7 + 3.5, -6]);
};
def('ab-rollout', 'Ab-wheel rollout', {
  implement: { kind: 'wheel', at: 'hands' },
  keyframes: rep3(rollout(40), rollout(74), { contact: 'knees', down: 1.2, upT: 1.0 }),
});

// Mobility -------------------------------------------------------------------
def('cat-camel', 'Cat-camel', {
  view: 'three-quarter', loop: true, thumb: 0,
  keyframes: [kf(quad({ neck: 30, hipL: 100, hipR: 100 }), 'hands+knees', { hold: 0.5, move: 1.2 }), kf(quad({ neck: -40, hipL: 80, hipR: 80 }), 'hands+knees', { hold: 0.5, move: 1.2 })],
});
const sideLie = P(both({ hip: 70, knee: 90, ankle: 0 }), { bend: 88, neck: 0, shoulderL: 90, shoulderAbdL: 0, elbowL: 0, shoulderR: 90, elbowR: 0 });
def('open-book', 'Open book', {
  view: 'three-quarter', loop: true, thumb: 1,
  keyframes: [kf(sideLie, 'air', { hold: 0.3, move: 1.2 }), kf((() => {
    // The chest turns open (negative twist rolls the top shoulder back); the top hand reaches over to the
    // floor behind, the bottom arm stays long in front, the knees stay stacked.
    const floor = lowestY(skeleton(sideLie));
    return reach({ ...sideLie, twist: -58, neckTurn: -50 }, 'L', (sk) => [sk.L.shoulder[0] + 46, floor + 3, sk.L.shoulder[2]]);
  })(), 'air', { hold: 0.8, move: 1.2 })],
});
/**
 * Sleeper stretch, lying on the left side: the bottom arm out in front at shoulder height, elbow 90°. It starts
 * with the forearm pointing at the ceiling (shoulderRot 90 here) and the top hand on the wrist gently presses it
 * down toward the floor on the feet side (internal rotation, 140).
 */
def('sleeper-stretch', 'Sleeper stretch', {
  view: 'front', loop: true, thumb: 1,
  keyframes: [
    kf({ ...sideLie, shoulderL: 90, elbowL: 90, shoulderRotL: -20, shoulderR: 60, elbowR: 60 }, 'air', { hold: 0.5, move: 1.2 }),
    kf({ ...sideLie, shoulderL: 90, elbowL: 90, shoulderRotL: 50, shoulderR: 70, elbowR: 40 }, 'air', { hold: 1.0, move: 1.2 }),
  ],
});
def('clamshell', 'Clamshell', {
  view: 'front', thumb: 1, implement: { kind: 'band', at: 'hands', aroundKnees: true },
  keyframes: rep3({ ...sideLie, hipL: 45, hipR: 45, shoulderR: 0, elbowR: 0 }, { ...sideLie, hipL: 45, hipR: 45, hipAbdR: 38, hipRotR: -30, shoulderR: 0, elbowR: 0 }, { contact: 'air', down: 0.7, upT: 0.8 }),
});
/** Deep lunge, left foot forward, back knee just off the floor, chest low over the front thigh. */
const wgsLunge = splitFit(158, 115, 20, { spine: 70, neck: -24 });
/** Right hand flat on the floor inside the front foot (the ankle is the floor level of a flat foot). */
const wgsRightHand = (sk) => [sk.L.ankle[0] + 4, sk.L.ankle[1] + 2.8, -6];
/** Left elbow dropped toward the front instep: the left hand down on the floor just behind the front foot. */
const wgsElbowDown = flatHands(reach(reach(wgsLunge, 'R', wgsRightHand), 'L', (sk) => [sk.L.ankle[0] - 6, sk.L.ankle[1] + 2.8, 0]));
def('worlds-greatest-stretch', "World's greatest stretch", {
  view: 'three-quarter', thumb: 1,
  keyframes: [
    kf(wgsElbowDown, 'L+Rtoe', { hold: 0.6, move: 0.9 }),
    // Rotate open and reach the left arm to the sky, eyes following it; the right hand stays planted.
    kf(flatHands(reach({ ...wgsLunge, twist: 50, neckTurn: 40, shoulderL: 90, shoulderAbdL: 120, elbowL: 0 }, 'R', wgsRightHand)), 'L+Rtoe', { hold: 0.8, move: 0.9 }),
    kf(wgsElbowDown, 'L+Rtoe', { hold: 0.3 }),
  ],
});
/**
 * Pigeon, left leg in front: the front shin lies across the floor (hip turned out, the pelvis tipped onto the front
 * side so the knee rests on the floor), the back
 * leg long behind with its knee and the top of the foot down, the pelvis low between them. `lean` tips the chest
 * forward over the front shin; the hips follow so the legs stay put. Hands on the floor beside the knee, then forward.
 */
const PIGEON_LEGS = { bend: 25, hipL: 84, hipAbdL: 30, hipRotL: -60, kneeL: 110, ankleL: 10, hipR: -50, hipAbdR: -25, kneeR: 28, ankleR: -88 };
const pigeon = (lean) => {
  const p = P({ ...PIGEON_LEGS, spine: lean, neck: lean > 40 ? -24 : -4, hipL: PIGEON_LEGS.hipL + lean - 10, hipR: PIGEON_LEGS.hipR + lean - 10 });
  const floor = lowestY(skeleton(p)), ahead = lean > 40 ? 58 : 22;
  return flatHands(reachBoth(p, (sk) => [sk.pelvis[0] + ahead, floor + 2.8, 22], (sk) => [sk.pelvis[0] + ahead, floor + 2.8, -22]));
};
def('pigeon-stretch', 'Pigeon stretch', {
  view: 'three-quarter', loop: true, thumb: 1,
  keyframes: [kf(pigeon(14), 'air', { hold: 0.8, move: 1.4 }), kf(pigeon(60), 'air', { hold: 1.2, move: 1.4 })],
});
def('couch-stretch', 'Couch stretch', {
  view: 'side', loop: true, thumb: 0, fixture: { kind: 'wall', at: -40 },
  keyframes: [
    kf(P({ spine: 4, hipL: 90, kneeL: 90, ankleL: 0, hipR: -14, kneeR: 150, ankleR: -80, shoulderL: 30, elbowL: 60, shoulderR: 30, elbowR: 60 }), 'L+Rknee', { hold: 1.0, move: 1.4 }),
    kf(P({ spine: -2, hipL: 90, kneeL: 90, ankleL: 0, hipR: -22, kneeR: 150, ankleR: -80, shoulderL: 30, elbowL: 60, shoulderR: 30, elbowR: 60 }), 'L+Rknee', { hold: 1.0, move: 1.4 }),
  ],
});
/** Sitting on the floor, chest tall, weight a little onto the front hip: left shin across the front, right thigh out to the side with its shin pointing back. */
const seated9090 = P({ spine: 0, bend: 20, neck: -4, hipL: 110, hipAbdL: 30, hipRotL: -60, kneeL: 110, ankleL: -20, hipR: 20, hipAbdR: 60, hipRotR: 20, kneeR: 100, ankleR: -30,
  ...both({ shoulder: 50, elbow: 70, shoulderAbd: 10 }) });
/** Halfway through the switch: both knees up together, feet wide on the floor. */
const knees9090 = P({ spine: 2, neck: -4, ...both({ hip: 135, hipRot: 45, knee: 120, ankle: -10, shoulder: 50, elbow: 70, shoulderAbd: 10 }) });
def('hip-90-90', '90/90 hip switch', {
  view: 'front', loop: true, thumb: 0, stills: [0, 2],
  keyframes: [kf(seated9090, 'air', { hold: 0.6, move: 0.6 }), kf(knees9090, 'air', { move: 0.6 }), kf({ ...mirrorKit(seated9090), bend: -seated9090.bend }, 'air', { hold: 0.6, move: 0.6 }), kf(knees9090, 'air', { move: 0.6 })],
});
def('hamstring-floss', 'Supine hamstring floss', {
  loop: true, thumb: 1,
  keyframes: [
    kf(lieFlat(P({ hipL: 90, kneeL: 90, ankleL: 0, hipR: 60, kneeR: 104, ankleR: 10, shoulderL: 90, elbowL: 80, shoulderR: 90, elbowR: 80 })), 'back', { hold: 0.2, move: 0.9 }),
    kf(lieFlat(P({ hipL: 90, kneeL: 4, ankleL: 20, hipR: 60, kneeR: 104, ankleR: 10, shoulderL: 90, elbowL: 80, shoulderR: 90, elbowR: 80 })), 'back', { hold: 0.5, move: 0.9 }),
  ],
});
/** Half-kneeling (right knee down) facing a wall 27 ahead of the front ankle, hands on the wall; the front knee drives toward it. */
const KNEE_WALL_GAP = 27;
/** Back knee on the floor (5.2 is the knee's radius), `dx` behind the front ankle: solves the back hip, then the front hip. */
const kneeDown = (sk) => sk.R.knee[1] - 5.2 - sk.L.ankle[1];
const kneeWall = (shin, knee, spine, dx = null) => {
  // `shin`: how far the front shin leans forward (degrees); the front hip follows from the knee bend.
  const legs = (k) => solve(P({ spine, neck: -6, hipL: k + spine - shin, kneeL: k, ankleL: 10, hipR: -10, kneeR: 90, ankleR: -40, wristL: -70, wristR: -70 }), 'hipR', kneeDown, -60, 60);
  const p = dx == null ? legs(knee) : (() => {
    // The back knee stays where it was: the front knee bends until it is the same distance behind the front ankle.
    let lo = 40, hi = 150;
    const err = (k) => { const sk = skeleton(legs(k)); return (sk.L.ankle[0] - sk.R.knee[0]) - dx; };
    const sign = Math.sign(err(hi) - err(lo));
    for (let i = 0; i < 40; i++) { const m = (lo + hi) / 2; if (err(m) * sign > 0) hi = m; else lo = m; }
    return legs((lo + hi) / 2);
  })();
  const hand = (l) => (sk) => [sk.L.ankle[0] + KNEE_WALL_GAP - 10, sk.pelvis[1] + 36, l]; // palm flat on the wall, fingers up
  return reachBoth(p, hand(12), hand(-12));
};
const kneeWallStart = kneeWall(8, 90, 4);
const kneeWallGap = (() => { const sk = skeleton(kneeWallStart); return sk.L.ankle[0] - sk.R.knee[0]; })();
const kneeWallAt = skeleton(kneeWallStart).L.ankle[0] + KNEE_WALL_GAP;
def('knee-to-wall', 'Knee-to-wall ankle mobility', {
  view: 'side', thumb: 1, fixture: { kind: 'wall', at: kneeWallAt },
  keyframes: rep3(kneeWallStart, kneeWall(34, 100, 8, kneeWallGap), { contact: 'L+Rknee', down: 0.8, upT: 0.8, holdLow: 0.5 }),
});
def('foam-roll', 'Foam rolling', {
  loop: true, thumb: 0, fixture: { kind: 'roller', under: 'calves' },
  keyframes: [
    kf(flatHands(reachBoth(P(both({ hip: 54, knee: 6, ankle: 10 }), { spine: -40, neck: 10 }), (sk) => add(sk.pelvis, [-18, -12, 12]), (sk) => add(sk.pelvis, [-18, -12, -12]))), 'hands', { move: 1.1 }),
    kf(flatHands(reachBoth(P(both({ hip: 54, knee: 6, ankle: 10 }), { spine: -46, neck: 10 }), (sk) => add(sk.pelvis, [-22, -12, 12]), (sk) => add(sk.pelvis, [-22, -12, -12]))), 'hands', { move: 1.1, travel: [-16, 0] }),
  ],
});
/** Four-way neck isometric: a hand on the forehead, the back of the head, then each side; the head pushes into it and doesn't move. */
const neckRest = kf(P(both({ shoulder: 6, shoulderAbd: 8, elbow: 10 })), 'feet', { move: 0.5 });
const neckPush = (s, at) => kf(reach(P({ neck: 2, [`wrist${s}`]: -45 }), s, (sk) => add(sk.head, at)), 'feet', { hold: 1.0, move: 0.6 });
def('neck-isometric', 'Neck isometric', {
  view: 'three-quarter', loop: true, thumb: 0, stills: [0, 2, 4, 6],
  // The hand comes down to the side between the four pushes, so it never sweeps through the head.
  keyframes: [neckPush('R', [14, -4, 0]), neckRest, neckPush('R', [-14, -4, 0]), neckRest, neckPush('L', [0, -4, 14]), neckRest, neckPush('R', [0, -4, -14]), neckRest],
});
/** Band neck extension: band round the back of the head, its ends held in front of the chin; the head nods back a little. */
const bandNeck = (neck) => reachBoth(P({ neck }), (sk) => add(sk.head, [15, -9, 6]), (sk) => add(sk.head, [15, -9, -6]));
def('band-neck-extension', 'Band neck extension', {
  view: 'side', implement: { kind: 'band', at: 'hands', to: [-5, 138, 0] },
  keyframes: rep3(bandNeck(6), bandNeck(-16), { down: 1.0, upT: 1.2, holdLow: 0.4 }),
});
// Standing with the back against a wall; the rig's neck only nods, so the tuck is a small nod with the head kept back.
def('chin-tuck', 'Chin tuck', { fixture: { kind: 'wall', at: -15.5 }, keyframes: rep3(P({ neck: -4 }), P({ neck: 10 }), { down: 0.7, upT: 0.7, holdLow: 0.8 }) });
const goal = (up) => P(both({ shoulder: 0, shoulderAbd: up ? 160 : 86, shoulderRot: -90, elbow: up ? 20 : 90, knee: 12, hip: 10 }), { spine: -4 });
def('wall-angel', 'Wall angel', {
  view: 'front', fixture: { kind: 'wall', at: -18.5 },
  keyframes: rep3(goal(false), goal(true), { down: 1.0, upT: 1.0 }),
});
/** Facing a wall 30 ahead of the pelvis, forearms on it: the hands slide from forehead height up to nearly straight arms. */
const wallSlideAt = (up, spine) => reachBoth(P({ spine, neck: -4, ...both({ shoulder: 120, elbow: 60, shoulderAbd: 14 }) }),
  (sk) => [30 - 3, sk.L.shoulder[1] + up, 13], (sk) => [30 - 3, sk.R.shoulder[1] + up, -13], { rot: [-40, -20, 0, 20, 40], prefer: (sk, sd) => sk[sd].elbow[1] });
def('wall-slide', 'Serratus wall slide', {
  view: 'side', fixture: { kind: 'wall', at: 38, height: 190 },
  keyframes: rep3(wallSlideAt(20, 2), wallSlideAt(44, 6), { down: 0.9, upT: 0.9 }),
});
def('tendon-glides', 'Tendon glides', {
  view: 'three-quarter', loop: true, thumb: 1,
  keyframes: [
    kf(P(both({ shoulder: 20, elbow: 100, wrist: 0 })), 'feet', { hold: 0.4, move: 0.6 }),
    kf(P(both({ shoulder: 20, elbow: 100, wrist: 50 })), 'feet', { hold: 0.4, move: 0.6 }),
    kf(P(both({ shoulder: 20, elbow: 100, wrist: -50 })), 'feet', { hold: 0.4, move: 0.6 }),
  ],
});
/** Standing tall, both hands on the belly. */
const handsOnBelly = reachBoth(P({ neck: 2 }), (sk) => add(sk.pelvis, [12, 12, 6]), (sk) => add(sk.pelvis, [12, 12, -6]), { rot: [0, 20, 40], prefer: (sk, sd) => -Math.abs(sk[sd].elbow[2]) });
def('stand-breathe', 'Standing breathing', { view: 'three-quarter', loop: true, thumb: 0, keyframes: breathe(handsOnBelly, 'feet', { spine: -1.5 }) });
def('breathing-seated', 'Seated breathing', {
  loop: true, thumb: 0, fixture: { kind: 'bench', from: -16, to: 14, below: -10 },
  keyframes: breathe(reachBoth(P(both({ hip: 90, knee: 90, shoulderAbd: 6 }), { neck: 4 }), (sk) => add(scale(add(sk.L.hip, sk.L.knee), 0.5), [6, 7, 0]),
    (sk) => add(scale(add(sk.R.hip, sk.R.knee), 0.5), [6, 7, 0])), 'seat', { spine: -2 }),
});
/** Ankle alphabet: seated on a bench, the left leg lifted straight out; only the ankle moves, tracing letters with the big toe. */
const ankleLetters = (ankleL) => reachBoth(P({ hipL: 70, kneeL: 8, ankleL, hipR: 90, kneeR: 90, spine: -6, neck: 6, shoulderAbdL: 10, shoulderAbdR: 10 }),
  (sk) => add(sk.pelvis, [-12, -6, 20]), (sk) => add(sk.pelvis, [-12, -6, -20]));
def('ankle-alphabet', 'Ankle alphabet', {
  loop: true, thumb: 0, fixture: { kind: 'bench', from: -16, to: 14, below: -10 },
  keyframes: [kf(ankleLetters(20), 'seat', { hold: 0.15, move: 0.5 }), kf(ankleLetters(-10), 'seat', { move: 0.4 }), kf(ankleLetters(-40), 'seat', { hold: 0.15, move: 0.5 }), kf(ankleLetters(0), 'seat', { move: 0.4 })],
});
/**
 * Towel toe curls: seated tall on a bench, both feet flat on a towel, hands on the thighs, eyes on the feet. The heels
 * stay down; the forefoot lifts a touch to spread the toes, then grips and pulls the towel in (the toes themselves
 * aren't jointed in the rig, so the foot's small rock carries it).
 */
const toeCurlSeat = (ankle) => reachBoth(P(both({ hip: 90, knee: 82, ankle }), { spine: 14, neck: -26 }),
  (sk) => add(scale(add(sk.L.hip, sk.L.knee), 0.5), [8, 7, 0]), (sk) => add(scale(add(sk.R.hip, sk.R.knee), 0.5), [8, 7, 0]));
def('towel-toe-curls', 'Towel toe curls', {
  view: 'three-quarter', loop: true, thumb: 0, fixture: { kind: 'bench', from: -16, to: 14, below: -10 },
  keyframes: [kf(toeCurlSeat(4), 'seat', { hold: 0.3, move: 0.5 }), kf(toeCurlSeat(10), 'seat', { hold: 0.2, move: 0.4 })],
});
def('breathing-supine', 'Supine breathing', {
  loop: true, thumb: 0,
  keyframes: breathe(lieFlat(P(both({ hip: 60, knee: 104, ankle: 10, shoulder: 10, shoulderAbd: 20 }))), 'feet', { shoulderAbdL: 2, shoulderAbdR: 2 }),
});
def('hip-circles', 'Standing hip circles', {
  view: 'front', loop: true, thumb: 1,
  keyframes: [
    kf(P({ hipR: 80, kneeR: 90, shoulderAbdL: 40, shoulderAbdR: 40 }), 'L', { move: 0.5 }),
    kf(P({ hipR: 70, hipAbdR: 50, hipRotR: -30, kneeR: 90, shoulderAbdL: 40, shoulderAbdR: 40 }), 'L', { move: 0.5 }),
    kf(P({ hipR: 10, hipAbdR: 40, kneeR: 90, shoulderAbdL: 40, shoulderAbdR: 40 }), 'L', { move: 0.5 }),
    kf(P({ hipR: 20, hipAbdR: 5, kneeR: 90, shoulderAbdL: 40, shoulderAbdR: 40 }), 'L', { move: 0.5 }),
  ],
});
// Right hand on the wall behind them (the far side), the near leg swings.
def('leg-swings', 'Leg swings', {
  loop: true, thumb: 0, fixture: { kind: 'wall', side: 1, at: -72 },
  keyframes: [
    kf(P({ hipL: 70, kneeL: 4, ankleL: 10, shoulderR: 10, shoulderAbdR: 62, elbowR: 10, shoulderL: -24, elbowL: 20 }), 'R', { move: 0.5 }),
    kf(P({ hipL: -30, kneeL: 14, ankleL: -20, shoulderR: 10, shoulderAbdR: 62, elbowR: 10, shoulderL: 34, elbowL: 20 }), 'R', { move: 0.5 }),
  ],
});
def('hurdle-walkover', 'Hurdle walkover', {
  view: 'front', loop: false, thumb: 1, fixture: { kind: 'hurdle', at: 0 },
  keyframes: [
    kf(P({ shoulderAbdL: 30, shoulderAbdR: 30 }), 'feet', { hold: 0.2, move: 0.6 }),
    kf(P({ hipR: 118, kneeR: 118, hipAbdR: 30, hipRotR: -30, shoulderAbdL: 40, shoulderAbdR: 40 }), 'L', { move: 0.6 }),
    kf(P(both({ hipAbd: 14 }), { shoulderAbdL: 30, shoulderAbdR: 30 }), 'L+R', { hold: 0.2, move: 0.6, travel: [0, -30] }),
    kf(P({ hipAbdR: 14, hipL: 118, kneeL: 118, hipAbdL: 30, hipRotL: -30, shoulderAbdL: 40, shoulderAbdR: 40 }), 'R', { move: 0.6 }),
    kf(P({ shoulderAbdL: 30, shoulderAbdR: 30 }), 'feet', { hold: 0.2, travel: [0, -30] }),
  ],
});

// Balance and adductors ------------------------------------------------------
def('single-leg-balance', 'Single-leg balance', {
  view: 'three-quarter', loop: true, thumb: 0,
  keyframes: [
    kf(P({ hipL: 8, kneeL: 10, ankleL: 4, hipR: 60, kneeR: 80, shoulderAbdL: 20, shoulderAbdR: 20 }), 'L', { hold: 0.6, move: 1.2 }),
    kf(P({ hipL: 10, kneeL: 12, ankleL: 6, hipR: 64, kneeR: 82, bend: 2, shoulderAbdL: 24, shoulderAbdR: 18 }), 'L', { hold: 0.6, move: 1.2 }),
  ],
});
/** Hinged on the left leg, trunk and right leg level, arms out: d = −1 opens the hips and chest toward the ceiling, +1 closes them toward the floor. */
const airplane = (d) => P({ spine: 80, neck: -10, hipL: 84, kneeL: 20, ankleL: 12, hipR: 0, kneeR: 4, twist: d < 0 ? -40 : d > 0 ? 30 : 0, hipRotR: d < 0 ? -30 : d > 0 ? 20 : 0,
  hipRotL: d < 0 ? -12 : d > 0 ? 10 : 0, shoulderAbdL: 80, shoulderAbdR: 80, shoulderL: 80, shoulderR: 80 });
def('hip-airplane', 'Hip airplane', {
  view: 'three-quarter', thumb: 1,
  stills: [1, 3],
  keyframes: [
    kf(airplane(0), 'L', { hold: 0.3, move: 1.0 }),
    kf(airplane(-1), 'L', { hold: 0.5, move: 1.0 }),
    kf(airplane(0), 'L', { hold: 0.1, move: 1.0 }),
    kf(airplane(1), 'L', { hold: 0.5, move: 1.0 }),
    kf(airplane(0), 'L', { hold: 0.1 }),
  ],
});
const slSquat = (extra) => P({ hipL: 70, kneeL: 80, ankleL: 30, spine: 30, shoulderL: 70, shoulderR: 70, elbowL: 10, elbowR: 10, ...extra });
// The free foot taps ahead, out to the side and behind; the standing knee stays over the foot.
def('star-excursion', 'Star excursion reach', {
  view: 'three-quarter', thumb: 1, stills: [1, 3, 5],
  keyframes: [
    kf(P({ hipR: 30, kneeR: 50 }), 'L', { hold: 0.2, move: 0.8 }),
    kf(slSquat({ hipR: 76, hipAbdR: 22, kneeR: 4, ankleR: -6 }), 'L', { hold: 0.3, move: 0.8 }),
    kf(P({ hipR: 30, kneeR: 50 }), 'L', { hold: 0.1, move: 0.8 }),
    kf(slSquat({ hipR: 26, hipAbdR: 46, kneeR: 6, ankleR: 0 }), 'L', { hold: 0.3, move: 0.8 }),
    kf(P({ hipR: 30, kneeR: 50 }), 'L', { hold: 0.1, move: 0.8 }),
    kf(slSquat({ hipR: -2, hipAbdR: 8, kneeR: 16, ankleR: -20, spine: 44 }), 'L', { hold: 0.3, move: 0.8 }),
    kf(P({ hipR: 30, kneeR: 50 }), 'L', { hold: 0.1 }),
  ],
});
const cossackWide = P(both({ hipAbd: 30, hipRot: -20, shoulder: 60, elbow: 30 }));
/** Deep on the left leg, heel down; the right leg straight out to the side, toes up. */
// Every keyframe keeps the feet where the wide stance put them: the pelvis moves (`shift` toward the left foot, `h` above
// the ankles) and the legs are solved to reach the same two spots.
const cossackFeet = (() => { const sk = skeleton(cossackWide); return [sk.L.ankle[2], sk.R.ankle[2]]; })();
const cossackAt = (shift, h, extra) => reachLeg(reachLeg(P(extra), 'L', () => [0, -h, cossackFeet[0] - shift]), 'R', () => [0, -h, cossackFeet[1] - shift]);
const cossackLow = cossackAt(34, 30, { spine: 24, hipRotL: -20, hipRotR: -40, ankleL: 36, ankleR: 30, shoulderL: 90, shoulderR: 90, elbowL: 60, elbowR: 60 });
/** Moving across low, without standing up: a wide half squat in the middle. */
const cossackMid = cossackAt(0, 55, { spine: 22, ...both({ hipRot: -24, ankle: 20 }), shoulderL: 90, shoulderR: 90, elbowL: 60, elbowR: 60 });
def('cossack-squat', 'Cossack squat', {
  view: 'front',
  stills: [1, 3],
  keyframes: [
    kf(cossackWide, 'feet', { hold: 0.3, move: 0.9 }),
    kf(cossackLow, 'L+Rheel', { hold: 0.4, move: 1.0 }),
    kf(cossackMid, 'feet', { move: 1.0 }),
    kf(mirrorKit(cossackLow), 'R+Lheel', { hold: 0.4, move: 0.9 }),
    kf(cossackWide, 'feet', { hold: 0.1 }),
  ],
});
/**
 * Curtsy bottom: the left foot flat in front, the right foot crossed behind it (50 back, 20 over to the left) on the
 * ball of the foot with the toes pointing forward, the back knee just off the floor under the hips, chest tall.
 */
const curtsyLow = (() => {
  let p = P({ spine: 12, neck: -6, hipL: 82, kneeL: 95, ankleL: 26, hipRotR: -30, ankleR: 15, shoulderL: 40, shoulderR: 40, elbowL: 70, elbowR: 70 });
  p = reachLeg(p, 'R', (sk) => [sk.L.ankle[0] - 50, sk.L.ankle[1] + 12, sk.L.ankle[2] + 20]);
  return solve(p, 'ankleR', (sk) => sk.R.toe[1] - sk.L.heel[1], -5, 40);
})();
def('curtsy-lunge', 'Curtsy lunge', {
  view: 'front',
  keyframes: rep3(P(both({ shoulder: 20, elbow: 60 })), curtsyLow, { contact: 'L+Rtoe' }),
});
def('adductor-squeeze', 'Adductor squeeze', {
  loop: true, thumb: 0, implement: { kind: 'medball', at: 'knees' },
  keyframes: breathe(lieFlat(P(both({ hip: 60, knee: 104, ankle: 10, hipAbd: 2, shoulder: 10, shoulderAbd: 20 }))), 'feet', { hipAbdL: -1, hipAbdR: -1 }),
});
def('athletic-stance-hold', 'Athletic stance', {
  view: 'three-quarter', loop: true, thumb: 0,
  keyframes: breathe(P(both({ hip: 44, knee: 52, ankle: 24, hipAbd: 18, shoulder: 30, elbow: 70 }), { spine: 30, neck: -18 }), 'feet', { spine: -1 }),
});

// Sprint drills and conditioning extras -------------------------------------
/** Leaning into a wall at ~45°, hands on it, driving one knee up at a time. */
// Body one straight line from head to the back ankle (back hip straight, on the ball of the foot); the drive thigh up
// near hip height with the shin angled forward and the foot dorsiflexed; hands on the wall at shoulder height.
const WALL_LEAN = 76; // arms long, not locked
const wallLeanBase = (up) => {
  const legs = up === 'L' ? { hipL: 112, kneeL: 104, ankleL: 16, hipR: 0, kneeR: 0, ankleR: 8 } : { hipR: 112, kneeR: 104, ankleR: 16, hipL: 0, kneeL: 0, ankleL: 8 };
  const q = P({ spine: 44, neck: -10, ...both({ shoulderAbd: 8, wrist: 68 }), ...legs });
  return reachBoth(q, (sk) => [WALL_LEAN, sk.L.shoulder[1], 14], (sk) => [WALL_LEAN, sk.R.shoulder[1], -14]);
};
def('acceleration-wall-drill', 'Acceleration wall drill', {
  thumb: 0, loop: true, fixture: { kind: 'wall', at: WALL_LEAN + 10.5 },
  keyframes: [kf(wallLeanBase('L'), 'Rtoe', { hold: 0.35, move: 0.16 }), kf(wallLeanBase('R'), 'Ltoe', { hold: 0.35, move: 0.16 })],
});
def('jump-squat-dumbbells', 'Dumbbell jump squat', {
  view: 'three-quarter', thumb: 2, stills: [0, 1, 2, 3], implement: { kind: 'dumbbells', at: 'hands' },
  keyframes: [
    kf(P(both({ hipAbd: 8, shoulder: 0, shoulderAbd: 10, elbow: 2 })), 'feet', { hold: 0.3, move: 0.4 }),
    kf(P(both({ hip: 52, knee: 60, ankle: 24, hipAbd: 10, shoulder: 0, shoulderAbd: 10, elbow: 2 }), { spine: 26, neck: -14 }), 'feet', { hold: 0.05, move: 0.2 }),
    kf(P(both({ ankle: -32, knee: 6, hipAbd: 8, shoulder: 0, shoulderAbd: 10, elbow: 2 }), { lift: 20 }), 'air', { hold: 0.05, move: 0.24 }),
    kf(P(both({ hip: 50, knee: 58, ankle: 22, hipAbd: 10, shoulder: 0, shoulderAbd: 10, elbow: 2 }), { spine: 24, neck: -14 }), 'feet', { hold: 0.3, move: 0.5 }),
    kf(P(both({ hipAbd: 8, shoulder: 0, shoulderAbd: 10, elbow: 2 })), 'feet', { hold: 0.1 }),
  ],
});
/** Bear hold: hands and toes down, knees hovering just off the floor. */
const bearHold = handsAbove(P(both({ hip: 94, knee: 94, ankle: 34, shoulder: 88, elbow: 0, shoulderAbd: 8, wrist: -85 }), { neck: -14 }), 0, 40, 110);
def('bear-hold', 'Bear crawl hold', { view: 'three-quarter', loop: true, thumb: 0, keyframes: breathe(bearHold, 'hands+Ltoe+Rtoe', { neck: -2 }) });
def('single-leg-pogo', 'Single-leg ankle hops', {
  view: 'three-quarter', loop: true, thumb: 1,
  keyframes: [
    kf(P({ kneeL: 10, ankleL: 12, hipR: 40, kneeR: 80, shoulderL: 16, shoulderR: 16, elbowL: 80, elbowR: 80 }), 'L', { move: 0.15 }),
    kf(P({ kneeL: 4, ankleL: -34, hipR: 40, kneeR: 80, shoulderL: 16, shoulderR: 16, elbowL: 80, elbowR: 80, lift: 6 }), 'air', { move: 0.15 }),
  ],
});
/** Shuttle turn: sprint in, drop low and touch the line, turn and sprint back. */
// Plant side-on to the line: low, the outside (right) foot down last and furthest out, the outside hand touches
// the line in front of it; then drive off that same leg into the new direction.
const shuttlePlant = (() => {
  const p = P({ turn: 74, spine: 74, neck: -46, bend: -10, twist: -8, hipL: 112, kneeL: 92, ankleL: 26, hipAbdL: 24, hipRotL: -20, hipR: 104, kneeR: 62, ankleR: 10, hipAbdR: 38, hipRotR: -16, shoulderL: 40, elbowL: 80, shoulderAbdL: 24 });
  const level = solve(p, 'hipAbdR', (sk) => sk.R.ankle[1] - sk.L.ankle[1], 10, 80);
  return flatHands(reach(level, 'R', (sk) => [sk.R.ankle[0] - 14, sk.R.ankle[1] + 1, sk.R.ankle[2] + 22], { prefer: (sk) => -sk.R.elbow[0] * 0.2 }));
})();
def('shuttle-turn', 'Shuttle turn', {
  view: 'three-quarter', thumb: 2, stills: [0, 2, 4],
  keyframes: [
    kf(P({ spine: 20, hipL: 60, kneeL: 40, ankleL: 10, hipR: -16, kneeR: 90, ankleR: -24, ...armsSwing(-40, 50, 88), lift: 4 }), 'air', { move: 0.2 }),
    kf(P({ spine: 12, hipL: 50, kneeL: 40, ankleL: 20, hipR: -10, kneeR: 60, ankleR: -24, ...armsSwing(20, -10, 70) }), 'L', { move: 0.22, travel: [30, 0] }),
    kf(shuttlePlant, 'feet', { hold: 0.12, move: 0.26 }),
    kf(P({ turn: 180, spine: 40, neck: -10, hipR: 10, kneeR: 12, ankleR: -30, hipL: 94, kneeL: 108, ankleL: 10, ...armsSwing(-50, 60, 88) }), 'Rtoe', { move: 0.2 }),
    kf(P({ turn: 180, spine: 30, neck: -8, hipL: -8, kneeL: 12, ankleL: -30, hipR: 94, kneeR: 104, ankleR: 8, ...armsSwing(64, -50, 88), lift: 2 }), 'Ltoe', { hold: 0.3, travel: [36, 0] }),
  ],
});

// Machines and water ----------------------------------------------------------
/** Seated pedalling: each ankle traces the crank circle; hands on the bars. */
export const CRANK = { f: 20, down: 58, r: 17 };
export const pedal = (deg, { lean = 36, stand = false } = {}) => {
  let q = P({ spine: lean, neck: -24 });
  const at = (a) => (sk) => {
    const c = add(add(sk.pelvis, apply(sk.root, [1, 0, 0]), CRANK.f + (stand ? 6 : 0)), [0, -CRANK.down - (stand ? 10 : 0), 0]);
    return add(c, [Math.cos((a * Math.PI) / 180) * CRANK.r, Math.sin((a * Math.PI) / 180) * CRANK.r, 0]);
  };
  q = reachLeg(q, 'L', (sk) => { const t = at(deg)(sk); return [t[0], t[1], sk.L.hip[2]]; });
  q = reachLeg(q, 'R', (sk) => { const t = at(deg + 180)(sk); return [t[0], t[1], sk.R.hip[2]]; });
  q.ankleL = 4 - Math.sin((deg * Math.PI) / 180) * 12;
  q.ankleR = 4 - Math.sin(((deg + 180) * Math.PI) / 180) * 12;
  return reachBoth(q, (sk) => add(add(sk.pelvis, apply(sk.root, [1, 0, 0]), 52), [0, stand ? 30 : 22, 10]), (sk) => add(add(sk.pelvis, apply(sk.root, [1, 0, 0]), 52), [0, stand ? 30 : 22, -10]));
};
def('cycling', 'Cycling', {
  loop: true, thumb: 0, fixture: { kind: 'bike' },
  keyframes: [0, 45, 90, 135, 180, 225, 270, 315].map((d, i) => kf(pedal(-d), 'seat', { move: 0.08, ...(i === 0 ? { surface: 28 } : {}) })),
});
def('cycling-standing', 'Cycling out of the saddle', {
  loop: true, thumb: 0, fixture: { kind: 'bike', seatDrop: 24, seatBack: 12 },
  keyframes: [0, 45, 90, 135, 180, 225, 270, 315].map((d, i) => kf({ ...pedal(-d, { lean: 30, stand: true }), bend: Math.sin((d * Math.PI) / 180) * 6 }, 'seat', { move: 0.1, ...(i === 0 ? { surface: 28 } : {}) })),
});
/** Rowing erg: catch → legs → body swing → arms → recover. Feet stay on the foot plate. */
export const rowAt = (knee, lean, handleIn) => {
  // Seat and foot plate at the same height: solve the hips so the ankles
  // stay level with the seat through the whole stroke.
  let q = P({ spine: lean, neck: -6, ...both({ knee, hip: 60, ankle: knee * 0.36, hipAbd: 8 }) });
  let best = null;
  for (let h = 0; h <= 170; h += 0.5) {
    const sk = skeleton({ ...q, hipL: h, hipR: h });
    if (sk.L.knee[1] < sk.pelvis[1]) continue; // knees stay up, as on a real rower
    const e = Math.abs(sk.L.ankle[1] - sk.pelvis[1] + 2);
    if (!best || e < best.e) best = { h, e };
  }
  q.hipL = best.h; q.hipR = best.h;
  const handle = handleIn
    ? (s2) => (sk) => add(add(add(sk.pelvis, apply(sk.trunk, [0, 1, 0]), 24), apply(sk.trunk, [1, 0, 0]), 11), apply(sk.root, [0, 0, 1]), s2 * 6)
    : (s2) => (sk) => add([sk.L.ankle[0] + 14 - (knee < 30 ? 0 : 6), sk.pelvis[1] + 16, 0], apply(sk.root, [0, 0, 1]), s2 * 6);
  return reachBoth(q, handle(1), handle(-1), { rot: ROTS, prefer: (sk, sd) => -sk[sd].elbow[1] });
};
def('rowing-erg', 'Rowing machine', {
  loop: true, thumb: 0, fixture: { kind: 'rower' }, implement: { kind: 'cable', at: 'hands', to: [22, 18, 0] },
  keyframes: [
    kf(rowAt(104, 22, false), 'seat+feet', { hold: 0.05, move: 0.3 }),
    kf(rowAt(50, 20, false), 'seat+feet', { move: 0.22 }),
    kf(rowAt(4, -14, false), 'seat+feet', { move: 0.2 }),
    kf(rowAt(4, -18, true), 'seat+feet', { hold: 0.1, move: 0.25 }),
    kf(rowAt(4, 20, false), 'seat+feet', { move: 0.45 }),
  ].map((k) => ({ ...k, surface: 30 })),
});
/** Freestyle: prone in the water, one arm reaching, the other pulling; body rolls. */
const swimBase = { spine: 92, neck: -8, ...both({ ankle: -80, hip: 0 }) };
const stroke = [
  P(swimBase, { shoulderL: 178, elbowL: 4, shoulderR: 20, shoulderAbdR: 10, elbowR: 30, twist: 25, neckTurn: 0, hipL: 6, hipR: -6 }),
  P(swimBase, { shoulderL: 120, elbowL: 50, shoulderR: -20, shoulderAbdR: 40, elbowR: 90, twist: 30, neckTurn: -50, hipL: -6, hipR: 6 }),
  P(swimBase, { shoulderL: 60, elbowL: 70, shoulderR: 110, shoulderAbdR: 30, elbowR: 100, twist: 10, neckTurn: -20, hipL: 6, hipR: -6 }),
  P(swimBase, { shoulderL: 20, shoulderAbdL: 10, elbowL: 30, shoulderR: 178, elbowR: 4, twist: -25, hipL: -6, hipR: 6 }),
];
def('swim-freestyle', 'Freestyle swimming', {
  path: { kind: 'line', length: 220, speed: 90 },
  loop: true, thumb: 0, fixture: { kind: 'water', level: 12 },
  keyframes: [...stroke, ...stroke.map(mirrorKit)].map((p) => kf(p, 'water', { move: 0.22 })),
});
const kickBase = { spine: 90, neck: -20, ...both({ shoulder: 176, elbow: 4, shoulderAbd: 10, ankle: -80 }) };
def('swim-kick-board', 'Kicking with a board', {
  loop: true, thumb: 0, fixture: { kind: 'water', level: 12 }, implement: { kind: 'kickboard', at: 'hands' },
  keyframes: [kf(P(kickBase, { hipL: 14, kneeL: 20, hipR: -12, kneeR: 4 }), 'water', { move: 0.2 }), kf(P(kickBase, { hipR: 14, kneeR: 20, hipL: -12, kneeL: 4 }), 'water', { move: 0.2 })],
});
/** Treading water: upright, eggbeater legs, sculling hands. */
const tread = (a) => P({ spine: 8, neck: -6, hipL: 70, kneeL: 90, hipAbdL: 40, hipRotL: -30 * a, hipR: 70, kneeR: 90, hipAbdR: 40, hipRotR: 30 * a,
  shoulderL: 30, shoulderAbdL: 50, elbowL: 40, shoulderR: 30, shoulderAbdR: 50, elbowR: 40, wristL: 20 * a, wristR: -20 * a });
def('treading-water', 'Treading water', {
  view: 'front', loop: true, thumb: 0, fixture: { kind: 'water', level: 58 },
  keyframes: [kf(tread(1), 'water', { move: 0.3 }), kf(tread(-1), 'water', { move: 0.3 })],
});

// A few more exact moves ------------------------------------------------------
def('shoulder-pass-through', 'Band shoulder pass-through', {
  view: 'three-quarter', implement: { kind: 'band', at: 'hands' }, thumb: 1,
  keyframes: [
    kf(P(both({ shoulder: 20, shoulderAbd: 40, elbow: 0 })), 'feet', { hold: 0.2, move: 0.8 }),
    kf(P(both({ shoulder: 180, shoulderAbd: 50, elbow: 0 })), 'feet', { move: 0.8 }),
    kf(P(both({ shoulder: -30, shoulderAbd: 60, elbow: 0 })), 'feet', { hold: 0.2, move: 0.8 }),
    kf(P(both({ shoulder: 180, shoulderAbd: 50, elbow: 0 })), 'feet', { move: 0.8 }),
    kf(P(both({ shoulder: 20, shoulderAbd: 40, elbow: 0 })), 'feet', { hold: 0.1 }),
  ],
});
// Both hands stay on a fixed bar for balance; the line from the knees to the head stays straight.
const sissyHold = (p) => reachBoth(p, (sk) => [sk.L.toe[0] + 30, sk.L.toe[1] + 84, 15], (sk) => [sk.R.toe[0] + 30, sk.R.toe[1] + 84, -15], { rot: ROTS, prefer: elbowsDown });
def('sissy-squat', 'Assisted sissy squat', {
  fixture: { kind: 'bar' }, stills: [0, 1, 2],
  keyframes: [
    kf(sissyHold(P(both({ ankle: -24 }))), 'Ltoe+Rtoe', { hold: 0.35, move: 0.6 }),
    kf(sissyHold(P(both({ hip: -6, knee: 60, ankle: -26 }), { spine: -18, neck: 8 })), 'Ltoe+Rtoe', { move: 0.6 }),
    kf(sissyHold(P(both({ hip: -8, knee: 100, ankle: -30 }), { spine: -28, neck: 12 })), 'Ltoe+Rtoe', { hold: 0.2, move: 1.0 }),
    kf(sissyHold(P(both({ ankle: -24 }))), 'Ltoe+Rtoe', { hold: 0.1 }),
  ],
});
def('spanish-squat', 'Spanish squat', {
  // The band runs from behind the knees forward to the post it is looped round.
  view: 'side', implement: { kind: 'band', at: 'knees', to: [62, 46, 0] },
  keyframes: rep3(P(both({ shoulder: 60, elbow: 10, hipAbd: 8 })), P(both({ hip: 94, knee: 100, ankle: 6, hipAbd: 10, shoulder: 80, elbow: 10 }), { spine: 8 }), { holdLow: 0.8 }),
});
def('seated-arm-swing', 'Seated sprint arm drill', {
  loop: true, thumb: 0,
  keyframes: [
    kf(P(both({ hip: 90, knee: 0, ankle: 10 }), armsSwing(-40, 60, 88), { spine: 4 }), 'air', { move: 0.22 }),
    kf(P(both({ hip: 90, knee: 0, ankle: 10 }), armsSwing(60, -40, 88), { spine: 4 }), 'air', { move: 0.22 }),
  ],
});
def('lateral-line-hops', 'Lateral line hops', {
  view: 'three-quarter', loop: true, thumb: 1, stills: [0, 1, 2], fixture: { kind: 'line', at: -18 },
  keyframes: [
    kf(P(both({ knee: 16, ankle: 16, shoulder: 20, elbow: 80 }), { spine: 10 }), 'feet', { move: 0.14 }),
    kf(P(both({ knee: 8, ankle: -30, shoulder: 20, elbow: 80 }), { spine: 10, lift: 12 }), 'air', { move: 0.14, travel: [0, -18] }),
    kf(P(both({ knee: 16, ankle: 16, shoulder: 20, elbow: 80 }), { spine: 10 }), 'feet', { move: 0.14, travel: [0, -18] }),
    kf(P(both({ knee: 8, ankle: -30, shoulder: 20, elbow: 80 }), { spine: 10, lift: 12 }), 'air', { move: 0.14, travel: [0, 18] }),
  ],
});
def('backward-overhead-toss', 'Backward overhead toss', {
  implement: mb, thumb: 1,
  keyframes: [
    kf(P(both({ hip: 68, knee: 62, ankle: 24, hipAbd: 12, shoulder: 40, elbow: 4 }), { spine: 46, neck: -16 }), 'feet', { hold: 0.3, move: 0.3 }),
    kf(P(both({ ankle: -30, hipAbd: 10, shoulder: 200, elbow: 4 }), { spine: -26, neck: 20 }), 'Ltoe+Rtoe', { hold: 0.3, move: 0.6 }),
    kf(P(both({ hip: 68, knee: 62, ankle: 24, hipAbd: 12, shoulder: 40, elbow: 4 }), { spine: 46, neck: -16 }), 'feet', { hold: 0.1 }),
  ],
});
def('plate-pinch-hold', 'Plate pinch hold', { view: 'three-quarter', loop: true, thumb: 0, implement: { kind: 'plate', at: 'R' }, keyframes: breathe(P(both({ shoulderAbd: 12, elbow: 2 })), 'feet', { spine: -1 }) });

// Weightlifting technique, powerlifting and conditioning circuits ------------
const PVC = { kind: 'barbell', at: 'hands', pvc: true };
/** Snatch grip: hands wide, the bar over mid-foot. */
const wide = (p) => barOverMidfoot(p, 36);
const snatchHang = wide(P(both({ hip: 40, knee: 22, ankle: 10, hipAbd: 8 }), { spine: 34, neck: -12 }));
const snatchBelowKnee = wide(P(both({ hip: 70, knee: 50, ankle: 20, hipAbd: 8 }), { spine: 50, neck: -20 }));
const snatchTriple = wide(P(both({ ankle: -30, hipAbd: 8 }), { spine: -6, neck: -4 }));
const ohsBottom = P(both({ hip: 116, knee: 124, ankle: 38, hipAbd: 17, hipRot: -17, shoulder: 198, shoulderAbd: 30, elbow: 0 }), { spine: 22, neck: -10 });
const ohsTop = P(both({ hipAbd: 10, hipRot: -10, shoulder: 176, shoulderAbd: 32, elbow: 0 }));
/** Snatch-balance start: the stick resting on the back of the shoulders in a wide grip, a slight dip. */
const stickOnBack = reachBoth(P(both({ hip: 10, knee: 16, ankle: 6, hipAbd: 10, shoulderAbd: 70, elbow: 90 })),
  (sk) => add(add(sk.neckBase, apply(sk.chest, [1, 0, 0]), -9), [0, -3, 34]), (sk) => add(add(sk.neckBase, apply(sk.chest, [1, 0, 0]), -9), [0, -3, -34]),
  { rot: [-60, -30, 0, 30], prefer: (sk, sd) => sk[sd].elbow[1] });
/** PVC progression: overhead squat, snatch balance, hang snatch, then from mid-shin. */
def('pvc-snatch-progression', 'PVC snatch progression', {
  view: 'three-quarter', implement: PVC, thumb: 6, stills: [1, 3, 6],
  keyframes: [
    kf(ohsTop, 'feet', { hold: 0.2, move: 0.9 }), kf(ohsBottom, 'feet', { hold: 0.3, move: 0.8 }), kf(ohsTop, 'feet', { hold: 0.2, move: 0.5 }),
    // Snatch balance: from the stick resting on the back of the shoulders, dip and punch under into the overhead squat.
    kf(stickOnBack, 'feet', { hold: 0.2, move: 0.3 }),
    kf(ohsBottom, 'feet', { hold: 0.3, move: 0.7 }), kf(ohsTop, 'feet', { hold: 0.2, move: 0.5 }),
    kf(snatchHang, 'feet', { hold: 0.2, move: 0.16 }), kf(snatchTriple, 'Ltoe+Rtoe', { move: 0.2 }), kf(ohsBottom, 'feet', { hold: 0.3, move: 0.7 }), kf(ohsTop, 'feet', { hold: 0.2, move: 0.5 }),
    kf(snatchBelowKnee, 'feet', { hold: 0.2, move: 0.3 }), kf(snatchHang, 'feet', { move: 0.14 }), kf(snatchTriple, 'Ltoe+Rtoe', { move: 0.2 }), kf(ohsBottom, 'feet', { hold: 0.3, move: 0.7 }), kf(ohsTop, 'feet', { hold: 0.3 }),
  ],
});
/** Snatch-grip pull: push the floor away, bar close past the knees, finish tall with a shrug — no pull under. */
/** Bar on the floor in a snatch grip: chest up, shoulders over the bar, hips lowered until straight arms reach it. */
const snatchFloor = (() => {
  const bar = barAtFloor(4, 12, 36);
  const base = (k) => keepStance(P(both({ knee: k, hip: 48 + k * 0.62, ankle: Math.min(40, k * 0.36), hipAbd: 8 }), { spine: 48, neck: -24 }), P(both({ hipAbd: 8 })));
  const gap = (k) => { const sk = skeleton(base(k)); const t = bar[0](sk); return Math.hypot(t[0] - sk.L.shoulder[0], t[1] - sk.L.shoulder[1], t[2] - sk.L.shoulder[2]) - (ARM - 0.8); };
  let lo = 20, hi = 140;
  for (let i = 0; i < 40; i++) { const m = (lo + hi) / 2; if (gap(m) > 0) lo = m; else hi = m; }
  return reachBoth(base((lo + hi) / 2), ...bar);
})();
def('snatch-grip-pull', 'Snatch-grip pull', {
  view: 'side', implement: { kind: 'barbell', at: 'hands' }, thumb: 3, stills: [0, 3],
  keyframes: [
    kf(snatchFloor, 'feet', { hold: 0.4, move: 0.4 }),
    kf(snatchBelowKnee, 'feet', { move: 0.3 }),
    kf(snatchHang, 'feet', { move: 0.2 }),
    kf(P(snatchTriple, { spine: -8 }), 'Ltoe+Rtoe', { hold: 0.3, move: 0.6 }),
    kf(snatchHang, 'feet', { move: 0.5 }),
    kf(snatchBelowKnee, 'feet', { move: 0.6 }),
    kf(snatchFloor, 'feet', { hold: 0.2 }),
  ],
});
/** Stick mobility: deep squat hold, pass-throughs, ankle rocks, then a paused overhead squat. */
def('stick-mobility-complex', 'Stick mobility complex', {
  view: 'three-quarter', implement: PVC, thumb: 1,
  keyframes: [
    kf(P(both({ shoulder: 20, shoulderAbd: 30, elbow: 0 })), 'feet', { hold: 0.2, move: 0.8 }),
    kf(P(both({ hip: 118, knee: 132, ankle: 40, hipAbd: 20, hipRot: -20, shoulder: 60, shoulderAbd: 30, elbow: 10 }), { spine: 30, neck: -20 }), 'feet', { hold: 1.2, move: 0.8 }),
    kf(P(both({ shoulder: 20, shoulderAbd: 40, elbow: 0 })), 'feet', { move: 0.8 }),
    kf(P(both({ shoulder: 180, shoulderAbd: 50, elbow: 0 })), 'feet', { move: 0.8 }),
    kf(P(both({ shoulder: -30, shoulderAbd: 60, elbow: 0 })), 'feet', { hold: 0.2, move: 0.8 }),
    kf(P(both({ shoulder: 180, shoulderAbd: 50, elbow: 0 })), 'feet', { move: 0.8 }),
    kf(P({ hipL: 60, kneeL: 90, ankleL: 40, hipR: -10, kneeR: 90, ankleR: -40, shoulderL: 30, shoulderR: 30, shoulderAbdL: 30, shoulderAbdR: 30 }), 'L+Rknee', { hold: 0.5, move: 0.8 }),
    kf(ohsTop, 'feet', { move: 0.8 }),
    kf(ohsBottom, 'feet', { hold: 2, move: 1 }),
    kf(ohsTop, 'feet', { hold: 0.3 }),
  ],
});
def('goblet-squat-pause', 'Paused goblet squat', {
  view: 'three-quarter', implement: { kind: 'goblet', at: 'chest' },
  keyframes: rep3(goblet(squatStand), keepStance(goblet(P(both({ hip: 114, knee: 122, ankle: 36, hipAbd: 18 }), { spine: 34, neck: -26 })), squatStand), { holdLow: 2 }),
});
def('rdl-dumbbells', 'Dumbbell Romanian deadlift', {
  implement: { kind: 'dumbbells', at: 'hands' },
  keyframes: [
    ...tween(kf(rdlTop, 'feet', { hold: 0.3, move: 1.1 }), kf(rdlLow, 'feet'), 2, barOverMidfoot),
    ...tween(kf(rdlLow, 'feet', { hold: 0.15, move: 0.9 }), kf(rdlTop, 'feet'), 2, barOverMidfoot),
    kf(rdlTop, 'feet', { hold: 0.1 }),
  ],
});
/** Inchworm: fold, walk the hands out to a plank, walk the feet in, stand. */
// Getting down to the floor and back up between exercises (circuits): squat,
// hands down, jump the feet back to a plank; and the same in reverse.
export const downToPlank = [kf(burpSquat, 'feet+hands', { move: 0.3 }), kf(burpHop, 'hands', { move: 0.25 })];
export const upFromPlank = [kf(burpHop, 'hands', { move: 0.25 }), kf(burpSquat, 'feet+hands', { move: 0.35 })];
/** From a plank onto the knees, then round to sitting (the start of a sit-up). */
const kneelHands = handsToFloor(P(both({ hip: 90, knee: 96, ankle: -40, shoulder: 88, elbow: 0 }), { spine: 90, neck: -10 }));
export const plankToSeat = [kf(kneelHands, 'hands+knees', { move: 0.5 })];

/** Inchworm: fold, walk the hands out to a plank, walk the feet in, stand. */
/** Standing forward fold, legs vertical (hips flex as far as the trunk tips), palms on the floor. */
const worm = (() => {
  const fold = (t) => P(both({ hip: t - 8, knee: 16, ankle: 4, shoulder: t, elbow: 0 }), { spine: t, neck: -14 });
  const gap = (t) => { const sk = skeleton(fold(t)); return Math.min(sk.L.wrist[1] - 2.7, sk.L.handTip[1] - 1.5) - Math.min(sk.L.toe[1], sk.L.heel[1]); };
  let lo = 80, hi = 175;
  for (let i = 0; i < 30; i++) { const mid = (lo + hi) / 2; if (gap(mid) > 0) lo = mid; else hi = mid; }
  return fold((lo + hi) / 2);
})();
const wormPlank = handsToFloor(P(both({ shoulder: 90, elbow: 0, ankle: -30 }), { spine: 90, neck: -10 }));
const inchworm = [
  kf(P(), 'feet', { hold: 0.2, move: 0.8 }),
  kf(worm, 'hands+Ltoe+Rtoe', { move: 0.4 }),
  kf(lerpPose(worm, wormPlank, 0.5), 'Ltoe+Rtoe', { move: 0.4 }),
  kf(wormPlank, 'hands+Ltoe+Rtoe', { hold: 0.3, move: 0.45 }),
  kf(flatHands(lerpPose(wormPlank, worm, 0.5)), 'hands', { move: 0.45 }),
  kf(worm, 'hands+Ltoe+Rtoe', { move: 0.8 }),
  kf(P(), 'feet', { hold: 0.2 }),
];
def('movement-screen', 'Movement quality circuit', {
  view: 'three-quarter', thumb: 1,
  keyframes: [
    ...lib.get('squat-bodyweight').keyframes,
    ...inchworm,
    ...lib.get('walking-lunge').keyframes.slice(0, 4),
    ...downToPlank,
    ...lib.get('bear-crawl').keyframes,
  ],
});
def('emom-squat-pushup-situp', 'Squats, push-ups, sit-ups', {
  view: 'three-quarter', thumb: 1,
  keyframes: [...lib.get('squat-bodyweight').keyframes, ...downToPlank, ...lib.get('push-up').keyframes, ...plankToSeat,
    lib.get('sit-up').keyframes[1], ...lib.get('sit-up').keyframes],
});

export const STRENGTH = lib.patterns;
