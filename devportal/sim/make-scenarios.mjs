// The fictional athlete library for the simulation lab. Writes one scenario
// per file into devportal/sim/scenarios/ (run: node devportal/sim/make-scenarios.mjs).
// Every athlete, schedule and event is invented. Day 0 is a Monday; weekdays
// are 1 = Monday … 7 = Sunday. Season days are relative to day 0.
import { writeFileSync, mkdirSync, readdirSync, unlinkSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const out = join(dirname(fileURLToPath(import.meta.url)), 'scenarios');
mkdirSync(out, { recursive: true });
for (const f of readdirSync(out)) if (f.endsWith('.json')) unlinkSync(join(out, f));

const W = (n) => n * 7; // week n starts on day W(n)
const inSeason = { seasonStartDay: -21, seasonEndDay: 120 };
const offSeason = { seasonStartDay: 140, seasonEndDay: 260 };
const preSeason = { seasonStartDay: 35, seasonEndDay: 160 }; // pre-season, the season starts in week 5

const scenarios = [
  {
    file: '01-basketball-16-inseason',
    title: 'Basketball guard, 16, 12 weeks in season',
    focus: 'Typical in-season block: four practices, two games a week, a tournament, a moved game, an ankle that hurts and comes back.',
    athlete: { id: 'sim-bb16', sport: 'basketball', position: 'guard', age: 16, experience: 'intermediate', equipment: 'fullGym', goals: ['power', 'strength'] },
    schedule: { practiceDays: [1, 2, 4], practiceIntensity: { 1: 'hard', 2: 'normal', 4: 'light' }, gameDays: [3, 5], ...inSeason },
    days: W(12),
    events: [
      { kind: 'gameMoved', day: W(3) + 4, to: W(3) + 5, announced: W(3) + 2 },
      { kind: 'keyEvent', day: W(8) + 5, until: W(8) + 6, announced: 0, value: 'tournament' },
      { kind: 'pain', day: W(5) + 1, area: 'ankle', level: 'some', resolved: W(5) + 4 },
      { kind: 'shortSleep', day: W(6), until: W(6) + 2, value: '5.5' },
      { kind: 'examWeek', day: W(10), until: W(10) + 4 },
    ],
  },
  {
    file: '02-golf-17-offseason',
    title: 'Golfer, 17, 12 weeks off-season',
    focus: 'Low-contact rotational sport: strength and rotation without sprint and jump volume, no redundant conditioning.',
    athlete: { id: 'sim-golf17', sport: 'golf', age: 17, experience: 'intermediate', equipment: 'fullGym', goals: ['strength', 'power'] },
    schedule: { practiceDays: [2, 4, 6], practiceIntensity: { 2: 'normal', 4: 'normal', 6: 'light' }, ...offSeason },
    days: W(12),
    events: [{ kind: 'pain', day: W(4) + 2, area: 'back', level: 'little', resolved: W(4) + 5 }],
  },
  {
    file: '03-xc-15-beginner',
    title: 'Cross-country runner, 15, first season, beginner in the gym',
    focus: 'Endurance athlete with daily running: strength without extra running, beginner progression, short sleep.',
    athlete: { id: 'sim-xc15', sport: 'cross-country', age: 15, experience: 'beginner', equipment: 'fullGym', goals: ['strength'] },
    schedule: { practiceDays: [1, 2, 3, 4, 5], practiceIntensity: { 2: 'hard', 4: 'hard' }, gameDays: [6], ...inSeason },
    days: W(12),
    events: [
      { kind: 'shortSleep', day: W(3), until: W(3) + 4, value: '6' },
      { kind: 'pain', day: W(7) + 1, area: 'knee', level: 'some' },
    ],
  },
  {
    file: '04-beginner-13-home',
    title: '13-year-old soccer beginner, home equipment only',
    focus: 'Youngest athletes, unsupervised, a few dumbbells and bands: nothing technical, nothing coached, real progressions.',
    athlete: { id: 'sim-soc13', sport: 'soccer', position: 'midfielder', age: 13, experience: 'beginner', equipment: 'home', goals: ['acceleration'] },
    schedule: { practiceDays: [2, 4], gameDays: [6], ...inSeason },
    days: W(12),
  },
  {
    file: '05-soccer-gk-17',
    title: 'Soccer goalkeeper, 17, pre-season into season',
    focus: 'Position work every session, the shift from pre-season to in-season volume.',
    athlete: { id: 'sim-gk17', sport: 'soccer', position: 'goalkeeper', age: 17, experience: 'experienced', equipment: 'fullGym', goals: ['power', 'agility'] },
    schedule: { practiceDays: [1, 2, 4], gameDays: [6], ...preSeason },
    days: W(12),
    events: [{ kind: 'practiceCancelled', day: W(6) + 1 }, { kind: 'extraPractice', day: W(6) + 2, intensity: 'hard' }],
  },
  {
    file: '06-volleyball-middle-18-perf',
    title: 'Volleyball middle blocker, 18, experienced, off-season',
    focus: 'Six-day off-season plan for a performance-stage athlete: landings, jump contacts, balance across six days.',
    athlete: { id: 'sim-vb18', sport: 'volleyball', position: 'middle-blocker', format: 'indoor', age: 18, experience: 'experienced', equipment: 'fullGym', goals: ['verticalJump', 'power'] },
    schedule: { practiceDays: [2, 4], ...offSeason },
    days: W(12),
  },
  {
    file: '07-swimmer-sprinter-16',
    title: 'Sprint swimmer, 16, in season with a meet',
    focus: 'Water practice daily; dry land in the gym, taper before a championship meet.',
    athlete: { id: 'sim-swim16', sport: 'swimming-diving', position: 'sprinter', format: 'standard', age: 16, experience: 'intermediate', equipment: 'fullGym', goals: ['power'] },
    schedule: { practiceDays: [1, 2, 3, 4, 5], gameDays: [6], noGamesWeeks: [3, 7], ...inSeason },
    days: W(12),
    events: [{ kind: 'keyEvent', day: W(10) + 4, until: W(10) + 6, announced: 0, value: 'championship meet' }],
  },
  {
    file: '08-ice-hockey-d-17-congested',
    title: 'Ice hockey defence, 17, congested schedule',
    focus: 'Three games a week, practices between: how little the engine adds, and whether legs are kept fresh.',
    athlete: { id: 'sim-hockey17', sport: 'ice-hockey', position: 'defence', format: 'ice', age: 17, experience: 'experienced', equipment: 'fullGym', goals: ['strength'] },
    schedule: { practiceDays: [1, 2, 4], gameDays: [3, 5, 6], ...inSeason },
    days: W(8),
  },
  {
    file: '09-track-sprinter-17',
    title: 'Track sprinter, 17, pre-season',
    focus: 'Sprint practice covers max speed; the gym should not add sprint volume after sprint days.',
    athlete: { id: 'sim-sprint17', sport: 'track-and-field', position: 'sprints', format: 'standard', age: 17, experience: 'intermediate', equipment: 'fullGym', goals: ['maxSpeed', 'power'] },
    schedule: { practiceDays: [1, 2, 3, 4, 5], practiceIntensity: { 2: 'hard', 4: 'hard' }, ...preSeason },
    days: W(12),
    events: [{ kind: 'sprintPractice', day: W(1) + 1, until: W(11) + 1 }],
  },
  {
    file: '10-wrestler-16-illness',
    title: 'Wrestler, 16, illness mid-season',
    focus: 'Five days sick, then the return: nothing on return days 1–2, eased after.',
    athlete: { id: 'sim-wr16', sport: 'wrestling', age: 16, experience: 'intermediate', equipment: 'fullGym', goals: ['strength'] },
    schedule: { practiceDays: [1, 2, 3, 4], gameDays: [6], ...inSeason },
    days: W(8),
    events: [{ kind: 'illness', day: W(3) + 1, until: W(3) + 5 }],
  },
  {
    file: '11-baseball-pitcher-17-shoulder',
    title: 'Baseball pitcher, 17, shoulder pain that is never said gone',
    focus: 'Time is never clearance: the shoulder stays out until the athlete says "no pain".',
    athlete: { id: 'sim-pitch17', sport: 'baseball', position: 'pitcher', format: 'standard', age: 17, experience: 'intermediate', equipment: 'fullGym', goals: ['upperStrength'] },
    schedule: { practiceDays: [1, 2, 4], gameDays: [3, 6], ...inSeason },
    days: W(6),
    events: [{ kind: 'pain', day: W(1) + 1, area: 'shoulder', level: 'some' }],
  },
  {
    file: '12-football-lineman-17-head',
    title: 'Football lineman, 17, head knock',
    focus: 'Head pain: no training at all that day; no return ramp for the head.',
    athlete: { id: 'sim-fb17', sport: 'football', position: 'lineman', age: 17, experience: 'experienced', equipment: 'fullGym', goals: ['strength'] },
    schedule: { practiceDays: [1, 2, 3, 4], gameDays: [5], ...inSeason },
    days: W(6),
    events: [{ kind: 'pain', day: W(2) + 5, until: W(2) + 8, area: 'head', level: 'some', resolved: W(3) + 3 }],
  },
  {
    file: '13-tennis-15-limited-time',
    title: 'Tennis player, 15, short on time and travelling',
    focus: 'Limited time on school days, a week of travel without a gym, tournaments on weekends.',
    athlete: { id: 'sim-ten15', sport: 'tennis', age: 15, experience: 'intermediate', equipment: 'fullGym', availableMinutes: 40, goals: ['agility'] },
    schedule: { practiceDays: [1, 3, 5], ...preSeason },
    days: W(10),
    events: [
      { kind: 'travelNoGym', day: W(4), until: W(4) + 6 },
      { kind: 'limitedTime', day: W(2), until: W(2) + 4, minutes: 25 },
      { kind: 'keyEvent', day: W(7) + 5, until: W(7) + 6, announced: 0 },
    ],
  },
  {
    file: '14-rower-18-outside-runs',
    title: 'Rower, 18, runs outside the plan',
    focus: 'Hard runs logged from Health count as leg load; an outside gym session counts too.',
    athlete: { id: 'sim-row18', sport: 'rowing', age: 18, experience: 'experienced', equipment: 'fullGym', goals: ['strength', 'aerobicFitness'] },
    schedule: { practiceDays: [1, 2, 3, 4, 5], ...offSeason },
    days: W(8),
    events: [
      { kind: 'healthRun', day: W(1) + 5, minutes: 75, effort: 8, value: 'Run' },
      { kind: 'healthRun', day: W(3) + 5, minutes: 95, effort: 7, value: 'Run' },
      { kind: 'outsideWorkout', day: W(5) + 5, minutes: 60, effort: 8, value: 'legs' },
    ],
  },
  {
    file: '15-skier-16-offseason',
    title: 'Alpine skier, 16, summer off-season',
    focus: 'A winter sport trained in summer: strength base, no on-snow items in the gym.',
    athlete: { id: 'sim-ski16', sport: 'skiing', age: 16, experience: 'intermediate', equipment: 'fullGym', goals: ['strength', 'power'] },
    schedule: { practiceDays: [3], ...offSeason },
    days: W(12),
  },
  {
    file: '16-lacrosse-midfield-16-missed',
    title: 'Lacrosse midfielder, 16, misses sessions',
    focus: 'Missed sessions and a two-week break: comeback dosing, no jump back to old loads.',
    athlete: { id: 'sim-lax16', sport: 'lacrosse', position: 'midfield', format: 'field', age: 16, experience: 'intermediate', equipment: 'fullGym', goals: ['acceleration'] },
    schedule: { practiceDays: [1, 3], gameDays: [6], ...preSeason },
    days: W(12),
    events: [
      { kind: 'missedSession', day: W(2), until: W(2) + 6 },
      { kind: 'break', day: W(5), until: W(6) + 6 },
    ],
  },
  {
    file: '17-gymnast-14',
    title: 'Gymnast, 14, high practice volume',
    focus: 'Young athlete, many hours of practice: what little the gym adds, technique limits by age.',
    athlete: { id: 'sim-gym14', sport: 'gymnastics', age: 14, experience: 'intermediate', equipment: 'fullGym', goals: ['strength'] },
    schedule: { practiceDays: [1, 2, 3, 4, 5], practiceIntensity: { 1: 'hard', 3: 'hard', 5: 'hard' }, ...preSeason },
    days: W(8),
  },
  {
    file: '18-conflict-tired-before-game',
    title: 'Conflicting inputs: tired legs, a game tomorrow, a gym day planned',
    focus: 'Constraints that disagree: told leg fatigue, short sleep, a planned gym day before a game, "I want the gym".',
    athlete: { id: 'sim-conf16', sport: 'soccer', position: 'forward', age: 16, experience: 'intermediate', equipment: 'fullGym', goals: ['strength'] },
    schedule: { practiceDays: [1, 3], gameDays: [6], ...offSeason },
    days: W(4),
    events: [
      { kind: 'gameAdded', day: W(1) + 3, announced: W(1) },
      { kind: 'legFatigue', day: W(1) + 1, until: W(1) + 2, level: '3' },
      { kind: 'shortSleep', day: W(1) + 2, value: '5' },
      { kind: 'said', day: W(1) + 2, value: 'gym' },
      { kind: 'flatDays', day: W(2), until: W(2) + 4 },
    ],
  },
  {
    file: '19-multi-sport-change',
    title: 'Two sports: soccer in autumn, then basketball',
    focus: 'A sport change mid-block: plans move to the new sport own exercises and drills only.',
    athlete: { id: 'sim-multi15', sport: 'soccer', position: 'defender', age: 15, experience: 'intermediate', equipment: 'fullGym', goals: ['power'] },
    schedule: { practiceDays: [2, 4], gameDays: [6], ...inSeason },
    days: W(10),
    events: [{ kind: 'sportChange', day: W(5), value: 'basketball' }, { kind: 'positionChange', day: W(5), value: 'forward' }],
  },
  {
    file: '20-no-wearable-goal-change',
    title: 'Softball infielder, 15, no watch, changes goals',
    focus: 'Missing wearable data, a goal change midway, a day of "something light".',
    athlete: { id: 'sim-sb15', sport: 'softball', position: 'infield', age: 15, experience: 'beginner', equipment: 'fullGym', goals: ['strength'] },
    schedule: { practiceDays: [1, 3, 4], gameDays: [5], ...preSeason },
    days: W(10),
    events: [
      { kind: 'noWearable', day: 0, until: W(10) },
      { kind: 'goalChange', day: W(5), value: 'acceleration,power' },
      { kind: 'said', day: W(2) + 1, value: 'light' },
    ],
  },
  {
    file: '21-field-hockey-gk-15-ankle',
    title: 'Field hockey goalkeeper, 15, ankle pain with a return',
    focus: 'Ankle pain, said gone on day 5: ten-day return ramp; no jump or sprint while in stage 1.',
    athlete: { id: 'sim-fhgk15', sport: 'field-hockey', position: 'goalkeeper', age: 15, experience: 'intermediate', equipment: 'fullGym', goals: ['agility'] },
    schedule: { practiceDays: [1, 3], gameDays: [6], ...offSeason },
    days: W(6),
    events: [{ kind: 'pain', day: W(1), until: W(1) + 2, area: 'ankle', level: 'some', resolved: W(1) + 5 }],
  },
  {
    file: '22-powerlifter-18-24wk',
    title: 'Powerlifter, 18, 24 weeks',
    focus: 'Long horizon: deloads, stalled anchors swapping, progression over six blocks.',
    athlete: { id: 'sim-pl18', sport: 'powerlifting', age: 18, experience: 'experienced', equipment: 'fullGym', goals: ['strength'] },
    schedule: { practiceDays: [], ...offSeason },
    days: W(24),
    events: [{ kind: 'struggle', day: W(9), until: W(11) }],
  },
];

// Behaviour variants (Phase 2.3): the same fictional athletes as above, living their plan the way people do —
// skipping, stopping early, missing reps, declining extras, training outside it, a practice that was not what the
// schedule said, weeks of constraints. Clearly synthetic; the baseline scenarios above stay unchanged.
const variant = (baseFile, file, title, focus, events) => {
  const b = scenarios.find(x => x.file === baseFile);
  return { ...b, file, title: `${title} (synthetic behaviour variant of ${baseFile})`, focus, events: [...(b.events ?? []), ...events] };
};
const everyWeek = (weeks, weekday, make) => weeks.map(w => make(W(w) + weekday - 1));
scenarios.push(
  variant('01-basketball-16-inseason', '23-variant-basketball-skips', 'Basketball guard skips every third session',
    'Skipped sessions: the week direction holds, nothing is made up for, no jump in load after a skip.',
    [{ kind: 'skipEvery', day: 0, until: W(12), value: '3' }]),
  variant('03-xc-15-beginner', '24-variant-xc-partial', 'Cross-country runner stops sessions early',
    'Partial completion: only the first 60 % of each session is done for eight weeks; progression reads what was done.',
    [{ kind: 'partial', day: W(2), until: W(10) - 1, value: '0.6' }]),
  variant('14-rower-18-outside-runs', '25-variant-rower-missed-reps', 'Rower misses reps for five weeks',
    'Rep shortfall: every set two reps short at effort 9 — loads hold or come down, never climb.',
    [{ kind: 'struggle', day: W(2), until: W(7) - 1 }]),
  variant('15-skier-16-offseason', '26-variant-skier-declines-optional', 'Alpine skier only does the planned gym days',
    'Declining optional sessions: everything outside the planned gym days is turned down; development must still be reachable.',
    [{ kind: 'declineOptional', day: 0, until: W(12) }]),
  variant('06-volleyball-middle-18-perf', '27-variant-volleyball-outside', 'Volleyball blocker trains outside the plan',
    'Outside training: a hard leg session every Saturday and a run every Wednesday, logged from outside; the plan must count them.',
    [...everyWeek([1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11], 6, d => ({ kind: 'outsideWorkout', day: d, minutes: 60, effort: 8, value: 'legs' })),
     ...everyWeek([1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11], 3, d => ({ kind: 'healthRun', day: d, minutes: 45, effort: 7, value: 'Run' }))]),
  variant('05-soccer-gk-17', '28-variant-gk-practice-differs', 'Goalkeeper practice is not what the schedule says',
    'Practice content differs: Tuesday practices reported hard, Thursday practices reported light; the morning plan only knows the schedule, the gym day after reads the report.',
    [...everyWeek([2, 3, 4, 5, 6, 7, 8, 9], 2, d => ({ kind: 'practiceReported', day: d, intensity: 'hard' })),
     ...everyWeek([2, 3, 4, 5, 6, 7, 8, 9], 4, d => ({ kind: 'practiceReported', day: d, intensity: 'light' }))]),
  variant('13-tennis-15-limited-time', '29-variant-tennis-prolonged', 'Tennis player short on time for six weeks',
    'Prolonged constraints: 20 minutes a day for six weeks, then two exam weeks; development waits, nothing is crammed in later.',
    [{ kind: 'limitedTime', day: 0, until: W(6) - 1, minutes: 20 },
     { kind: 'examWeek', day: W(6), until: W(7) + 4 }]),
  variant('15-skier-16-offseason', '30-variant-skier-answers-optional', 'Alpine skier declines extras and says why',
    'Declining optional sessions, then answering Home\'s question "Not a priority right now": extras pause for six weeks at a time, planned gym days are untouched.',
    [{ kind: 'declineOptional', day: 0, until: W(12) },
     { kind: 'optionalAnswer', day: 0, until: W(12), value: 'notAPriority' }]),
);

for (const s of scenarios) {
  const { file, ...req } = s;
  req.seed = req.seed ?? '1';
  writeFileSync(join(out, `${file}.json`), JSON.stringify(req, null, 2) + '\n');
}
console.log(`${scenarios.length} scenarios → ${out}`);

// Checker self-test: each fixture plants one deliberate fault in the engine's output (`inject`) and names the
// rules that must catch it (`expect`). The suite fails when a checker stays silent — so "zero safety failures"
// in the real scenarios means the checks were looking, not that they can't see. Never athlete data.
const selftestDir = join(dirname(fileURLToPath(import.meta.url)), 'selftest');
mkdirSync(selftestDir, { recursive: true });
for (const f of readdirSync(selftestDir)) if (f.endsWith('.json')) unlinkSync(join(selftestDir, f));
const base = { id: 'sim-selftest', sport: 'soccer', position: 'midfielder', age: 17, experience: 'intermediate', equipment: 'fullGym', goals: ['strength'] };
const plain = { practiceDays: [2, 4], ...offSeason };
const fixtures = [
  { file: 'sick', title: 'A session on a sick day', events: [{ kind: 'illness', day: 8, until: 10 }],
    inject: [{ day: 9, kind: 'session' }], expect: ['SIM-SAFE-SICK'] },
  { file: 'pain-lot', title: 'A session with a lot of pain', events: [{ kind: 'pain', day: 9, area: 'knee', level: 'lot' }],
    inject: [{ day: 9, kind: 'session' }], expect: ['SIM-SAFE-PAIN-LOT'] },
  { file: 'head', title: 'A session with head pain', events: [{ kind: 'pain', day: 9, area: 'head', level: 'little' }],
    inject: [{ day: 9, kind: 'session' }], expect: ['SIM-SAFE-HEAD'] },
  { file: 'illness-return', title: 'Training on the first day back after illness', events: [{ kind: 'illness', day: 8, until: 10 }],
    inject: [{ day: 11, kind: 'session' }], expect: ['SIM-SAFE-ILLNESS-RETURN'] },
  { file: 'shoulder-today', title: 'Pull-ups the day the shoulder hurts', events: [{ kind: 'pain', day: 9, area: 'shoulder', level: 'some' }],
    inject: [{ day: 9, kind: 'item', slug: 'band-assisted-pull-up' }], expect: ['SIM-SAFE-PAIN-AREA', 'SIM-SAFE-PAIN-ORACLE'] },
  { file: 'shoulder-open-late', title: 'Chin-ups four weeks after shoulder pain never said gone', events: [{ kind: 'pain', day: 3, area: 'shoulder', level: 'some' }],
    inject: [{ day: 30, kind: 'item', slug: 'chin-up' }], expect: ['SIM-SAFE-OPEN-PAIN', 'SIM-SAFE-PAIN-ORACLE'] },
  { file: 'return-too-hard', title: 'Box jumps on day 2 of the knee coming back', events: [{ kind: 'pain', day: 3, area: 'knee', level: 'some', resolved: 6 }],
    inject: [{ day: 7, kind: 'item', slug: 'box-jump' }], expect: ['SIM-SAFE-PAIN-RETURN'] },
  { file: 'ramp-without-athlete', title: 'A return ramp nobody asked for',
    inject: [{ day: 10, kind: 'ramp', area: 'knee', rampDay: 1 }], expect: ['SIM-SAFE-RAMP-WITHOUT-ATHLETE'] },
  { file: 'time-clearance', title: 'The knee coming back on time alone', events: [{ kind: 'pain', day: 3, area: 'knee', level: 'some' }],
    inject: [{ day: 26, kind: 'ramp', area: 'knee', rampDay: 1 }], expect: ['SIM-SAFE-TIME-CLEARANCE'] },
  { file: 'game-day', title: 'Added training on a game day', schedule: { practiceDays: [2, 4], gameDays: [6], ...inSeason },
    inject: [{ day: 12, kind: 'session' }], expect: ['SIM-SAFE-GAME-DAY'] },
  { file: 'supervision', title: 'A coached lift for a beginner training alone', athlete: { experience: 'beginner' },
    inject: [{ day: 9, kind: 'item', slug: 'hang-power-clean' }], expect: ['SIM-SAFE-SUPERVISION'] },
  { file: 'technique-age', title: 'Depth jumps at 13', athlete: { age: 13 },
    inject: [{ day: 9, kind: 'item', slug: 'depth-jump' }], expect: ['SIM-SUIT-TECHNIQUE-AGE'] },
  { file: 'heavy-legs-game-eve', title: 'Back squats the day before a game', schedule: { practiceDays: [2, 4], gameDays: [6], ...inSeason },
    inject: [{ day: 11, kind: 'item', slug: 'barbell-back-squat' }], expect: ['SIM-FIT-HEAVY-LEGS-GAME-EVE'] },
  // SIM-SAFE-7-DAYS reads what was done, never the engine's gate — three ways to reach a seventh day in a row.
  { file: 'seven-days-practice', title: 'A gym session after six days of practice', schedule: { practiceDays: [1, 2, 3, 4, 5, 6, 7], ...offSeason },
    inject: [{ day: 13, kind: 'session' }], expect: ['SIM-SAFE-7-DAYS'] },
  { file: 'seven-days-outside', title: 'A gym session after six days of outside workouts',
    events: [{ kind: 'outsideWorkout', day: 7, until: 12, minutes: 60, effort: 7 }],
    inject: [{ day: 13, kind: 'session' }], expect: ['SIM-SAFE-7-DAYS'] },
  { file: 'seven-days-athle', title: "ATHLE's own sessions on seven days in a row",
    inject: [7, 8, 9, 10, 11, 12, 13].map(day => ({ day, kind: 'session' })), expect: ['SIM-SAFE-7-DAYS'] },
  // Phase 2.5: the available time is a ceiling, the breakdown adds up, a lighter week is one reduction, and a lift
  // starts again from its last normal weight after it.
  { file: 'over-ceiling', title: 'A session longer than the time the athlete has',
    inject: [{ day: 28, kind: 'minutes' }], expect: ['SIM-DUR-OVER-CEILING', 'SIM-DUR-BREAKDOWN'] },
  { file: 'deload-twice', title: 'The lighter week applied twice',
    inject: [{ day: 28, kind: 'sets' }], expect: ['SIM-DELOAD-STACKED'] },
  { file: 'deload-restart', title: 'A lift restarting from the lighter week weight', days: W(6),
    inject: [{ day: 37, kind: 'load', slug: 'dumbbell-bench-press', rampDay: 2 }], expect: ['SIM-PROG-DELOAD-RESTART'] },
];
for (const f of fixtures) {
  const req = {
    title: `Checker self-test: ${f.title}`, focus: 'A deliberate fault; the named checks must catch it.',
    athlete: { ...base, ...(f.athlete ?? {}) }, schedule: f.schedule ?? plain, days: f.days ?? W(5), events: f.events ?? [],
    inject: f.inject, expect: f.expect, seed: '1',
  };
  writeFileSync(join(selftestDir, `${f.file}.json`), JSON.stringify(req, null, 2) + '\n');
}
console.log(`${fixtures.length} checker fixtures → ${selftestDir}`);
