/**
 * Names for equipment variants (N021, N075, N080). A variant used to be called after its base plus the kit in brackets:
 * "Dumbbell Bench Press (push-up)" for a push-up, "Trap-Bar Deadlift (dumbbell)" with two tools in one name. The slug,
 * which logged sets and saved workouts point to, never changes; only the words the athlete reads do.
 *
 * Every equipment variant needs a line here (test/variant-names.test.js), so a new chain can't bring the brackets back.
 */
export const VARIANT_NAMES = {
  'trap-bar-deadlift-dumbbell': 'Dumbbell Deadlift',
  'trap-bar-deadlift-band': 'Band Deadlift',
  'trap-bar-deadlift-bodyweight': 'Squat, Arms at Your Sides',
  'goblet-squat-band': 'Band Squat',
  'goblet-squat-bodyweight': 'Squat, Hands at Your Chest',
  'bulgarian-split-squat-bodyweight': 'Bodyweight Bulgarian Split Squat',
  'bench-press-dumbbell': 'Dumbbell Bench Press',
  'bench-press-band': 'Band Chest Press',
  'bench-press-bodyweight': 'Push-Up',
  'single-leg-rdl-bodyweight': 'Bodyweight Single-Leg Romanian Deadlift',
  'band-woodchop-band': 'Band Woodchop',
  'barbell-front-squat-dumbbell': 'Dumbbell Front Squat',
  'barbell-front-squat-bodyweight': 'Squat, Arms in Front',
  'romanian-deadlift-dumbbell': 'Dumbbell Romanian Deadlift',
  'romanian-deadlift-band': 'Band Romanian Deadlift',
  'hip-thrust-band': 'Band Hip Thrust',
  'hip-thrust-bodyweight': 'Glute Bridge',
  'step-up-bodyweight': 'Bodyweight Step-Up',
  'reverse-lunge-bodyweight': 'Bodyweight Reverse Lunge',
  'dumbbell-bench-press-band': 'Band Chest Press',
  'dumbbell-bench-press-bodyweight': 'Push-Up',
  'overhead-press-dumbbell-band': 'Band Overhead Press',
  'dumbbell-row-band': 'Single-Arm Band Row',
  'lat-pulldown-band': 'Band Pulldown',
  'seated-cable-row-band': 'Seated Band Row',
  'face-pull-band': 'Band Face Pull',
  'dumbbell-curl-band': 'Band Curl',
  'triceps-extension-band-band': 'Band Triceps Pressdown',
  'suitcase-carry-dumbbell': 'Dumbbell Suitcase Carry',
  'half-kneeling-chop-band': 'Half-Kneeling Band Lift',
  'push-press-dumbbell': 'Dumbbell Push Press',
  'reverse-fly-dumbbell-band': 'Band Reverse Fly',
};
