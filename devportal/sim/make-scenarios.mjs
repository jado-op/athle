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

// Phase 2.6 (speed, power, athletic movement): athletes chosen to test fast-work purpose, exposure accounting,
// plyometric progression, landing, environment and restrictions. Fictional; the 30 above stay unchanged.
scenarios.push(
  {
    file: '31-sprinter-17-reported-sprints',
    title: 'Track sprinter, 17, reports the sprint sessions at practice',
    focus: 'Confirmed vs expected exposure: Tuesday and Thursday practices are reported as sprint sessions; the gym should not repeat max-velocity work the track already gave.',
    athlete: { id: 'sim-sprint17r', sport: 'track-and-field', position: 'sprints', format: 'standard', age: 17, experience: 'intermediate', equipment: 'fullGym', goals: ['maxSpeed', 'power'] },
    schedule: { practiceDays: [1, 2, 3, 4, 5], practiceIntensity: { 2: 'hard', 4: 'hard' }, ...preSeason },
    days: W(8),
    events: [...everyWeek([0, 1, 2, 3, 4, 5, 6, 7], 2, d => ({ kind: 'sprintPractice', day: d })),
             ...everyWeek([0, 1, 2, 3, 4, 5, 6, 7], 4, d => ({ kind: 'sprintPractice', day: d }))],
  },
  {
    file: '32-basketball-14-foundation',
    title: 'Basketball forward, 14, beginner, off-season',
    focus: 'Foundation stage plyometrics: landing before jumping, low contacts, nothing coached, conservative progression.',
    athlete: { id: 'sim-bb14', sport: 'basketball', position: 'forward', age: 14, experience: 'beginner', equipment: 'fullGym', goals: ['verticalJump'] },
    schedule: { practiceDays: [2, 4], ...offSeason },
    days: W(8),
    events: [],
  },
  {
    file: '33-volleyball-16-inseason-jumps',
    title: 'Volleyball outside hitter, 16, in season with jump-heavy practice',
    focus: 'Practice already gives hundreds of jumps: the gym keeps landings low, no extra plyometric volume, a taper before a tournament.',
    athlete: { id: 'sim-vb16', sport: 'volleyball', position: 'outside-hitter', format: 'indoor', age: 16, experience: 'intermediate', equipment: 'fullGym', goals: ['verticalJump'] },
    schedule: { practiceDays: [1, 2, 4], practiceIntensity: { 1: 'hard', 2: 'hard', 4: 'normal' }, gameDays: [3, 6], ...inSeason },
    days: W(8),
    events: [{ kind: 'keyEvent', day: W(5) + 5, until: W(5) + 6, announced: 0, value: 'tournament' }],
  },
  {
    file: '34-soccer-16-home-acceleration',
    title: 'Soccer winger, 16, pre-season, home equipment, acceleration goal',
    focus: 'Environment: acceleration wanted, no gym and no track; what can be done at home, what is labelled for a field.',
    athlete: { id: 'sim-soc16h', sport: 'soccer', position: 'forward', age: 16, experience: 'intermediate', equipment: 'home', spaces: ['run'], goals: ['acceleration'] },
    schedule: { practiceDays: [2, 4], gameDays: [6], ...preSeason },
    days: W(8),
    events: [],
  },
  {
    file: '35-skier-16-knee-return',
    title: 'Alpine skier, 16, off-season, knee pain mid-block',
    focus: 'Lateral power for a skier, then a knee that hurts and comes back: no fast lower-body work while it is open, a slow return.',
    athlete: { id: 'sim-ski16k', sport: 'skiing', age: 16, experience: 'intermediate', equipment: 'fullGym', goals: ['strength', 'power'] },
    schedule: { practiceDays: [6], ...offSeason },
    days: W(10),
    events: [{ kind: 'pain', day: W(3) + 1, area: 'knee', level: 'some', resolved: W(4) + 2 }],
  },
  {
    file: '36-powerlifter-18-power-goal',
    title: 'Powerlifter, 18, asks for power',
    focus: 'Fast work with a reason: the athlete chose power, so a little appears; strength stays primary.',
    athlete: { id: 'sim-pl18p', sport: 'powerlifting', age: 18, experience: 'experienced', equipment: 'fullGym', goals: ['strength', 'power'] },
    schedule: { practiceDays: [], ...offSeason },
    days: W(8),
    events: [],
  },
  {
    file: '37-hockey-forward-17-offseason',
    title: 'Ice hockey forward, 17, off-season',
    focus: 'Acceleration and lateral power off the ice, off-ice sprint space, landing control.',
    athlete: { id: 'sim-hockeyf17', sport: 'ice-hockey', position: 'forward', format: 'ice', age: 17, experience: 'experienced', equipment: 'fullGym', goals: ['acceleration', 'power'] },
    schedule: { practiceDays: [2, 4], ...offSeason },
    days: W(8),
    events: [],
  },
  {
    file: '38-golfer-15-foundation',
    title: 'Golfer, 15, beginner',
    focus: 'Rotational power through throws, no sprinting or jumping volume without a reason.',
    athlete: { id: 'sim-golf15', sport: 'golf', age: 15, experience: 'beginner', equipment: 'fullGym', goals: ['power'] },
    schedule: { practiceDays: [2, 4, 6], ...offSeason },
    days: W(6),
    events: [],
  },
  {
    file: '39-rower-18-no-fast-goal',
    title: 'Rower, 18, strength and aerobic goals only',
    focus: 'Zero fast work may be right: no power goal, no sprint or jump demand — check nothing is added by default.',
    athlete: { id: 'sim-row18b', sport: 'rowing', age: 18, experience: 'experienced', equipment: 'fullGym', goals: ['strength', 'aerobicFitness'] },
    schedule: { practiceDays: [1, 2, 3, 4, 5], ...offSeason },
    days: W(6),
    events: [],
  },
  {
    file: '40-tennis-17-travel',
    title: 'Tennis player, 17, two weeks travelling with bodyweight only',
    focus: 'Environment and equipment: agility work with no kit and no court booked; nothing that needs a track, a box or a partner.',
    athlete: { id: 'sim-ten17', sport: 'tennis', age: 17, experience: 'intermediate', equipment: 'fullGym', goals: ['agility', 'acceleration'] },
    schedule: { practiceDays: [1, 3, 5], ...preSeason },
    days: W(6),
    events: [{ kind: 'travelEquipment', day: W(2), until: W(3) + 6, value: 'bodyweight' }],
  },
  {
    file: '41-football-16-ankle-return',
    title: 'Football skill position, 16, pre-season, ankle pain then return',
    focus: 'Fast work restored only through the pain-return ramp: no sprints or jumps while the ankle is open or in its first days back.',
    athlete: { id: 'sim-fb16', sport: 'football', position: 'skill', age: 16, experience: 'intermediate', equipment: 'fullGym', goals: ['acceleration', 'maxSpeed'] },
    schedule: { practiceDays: [1, 2, 3, 4], practiceIntensity: { 2: 'hard' }, ...preSeason },
    days: W(8),
    events: [{ kind: 'pain', day: W(2) + 2, area: 'ankle', level: 'some', resolved: W(3) + 1 }],
  },
  {
    file: '42-swimmer-16-dryland',
    title: 'Swimmer (sprint), 16, off-season dry land',
    focus: 'Power for starts and turns without running volume; investigate whether any fast work has a reason.',
    athlete: { id: 'sim-swim16o', sport: 'swimming-diving', position: 'sprinter', format: 'standard', age: 16, experience: 'intermediate', equipment: 'fullGym', goals: ['strength'] },
    schedule: { practiceDays: [1, 2, 3, 4, 5], ...offSeason },
    days: W(6),
    events: [],
  },
);

// Phase 2.7 (owner: "at least 100 meaningful scenarios"): each row names the gap it covers in the coverage matrix
// (docs/validation-2.7/coverage-matrix.md, written by devportal/sim/coverage.mjs) — sports not yet simulated, adults
// (13 and up, no upper limit), every equipment and room combination, imperfect behaviour, long runs across phases and
// stacked safety events. Every athlete is invented.
const postSeason = { seasonStartDay: -150, seasonEndDay: -4 };
const P = { in: inSeason, off: offSeason, pre: preSeason, post: postSeason };
const sched = (phase, practiceDays = [2, 4], extra = {}) => ({ practiceDays, ...P[phase], ...extra });
let n = 43;
const add = (slug, title, focus, athlete, schedule, weeks, events = []) => {
  scenarios.push({ file: `${n}-${slug}`, title, focus, athlete: { id: `sim27-${n}`, equipment: 'fullGym', experience: 'intermediate', ...athlete },
    schedule, days: W(weeks), events, phase27: true });
  n += 1;
};
// A. Sports not simulated before (one each, varied age, stage, phase and kit).
add('baseball-infield-15-pre', 'Baseball infielder, 15, pre-season', 'Rotational power and throwing arm care for a younger thrower; pre-season ramp.',
  { sport: 'baseball', position: 'infield', age: 15, goals: ['power'] }, sched('pre', [1, 3, 5], { gameDays: [6] }), 8);
add('softball-pitcher-17-in', 'Softball pitcher, 17, in season', 'Windmill pitcher with many games: shoulder kept fresh, short in-season lifts.',
  { sport: 'softball', position: 'pitcher', age: 17, goals: ['strength'] }, sched('in', [1, 2, 4], { gameDays: [3, 6] }), 8,
  [{ kind: 'pain', day: W(3) + 2, area: 'shoulder', level: 'little', resolved: W(3) + 4 }]);
add('team-handball-18-off', 'Team handball back, 18, experienced, off-season', 'Jumping and throwing sport off-season: six-day plan, upper-body power with a reason.',
  { sport: 'team-handball', age: 18, experience: 'experienced', goals: ['power', 'upperStrength'] }, sched('off'), 8);
add('rugby-19-pre', 'Rugby forward, 19, pre-season', 'Contact sport ramp: strength first, conditioning only where practice does not give it.',
  { sport: 'rugby', age: 19, experience: 'experienced', goals: ['strength', 'conditioning'] }, sched('pre', [1, 2, 4], { gameDays: [6] }), 8);
add('water-polo-16-in', 'Water polo player, 16, in season', 'Pool sport: no running volume, shoulder resilience, legs without impact.',
  { sport: 'water-polo', age: 16, goals: ['strength'] }, sched('in', [1, 2, 3, 4], { gameDays: [6] }), 8);
add('fencing-17-off', 'Fencer, 17, off-season', 'Lunge-heavy one-sided sport: power with a sport reason, balance of sides.',
  { sport: 'fencing', age: 17, goals: ['acceleration'] }, sched('off', [2, 4]), 6);
add('badminton-15-in', 'Badminton player, 15, in season, beginner in the gym', 'Racket sport with many jumps in practice: no extra jump volume.',
  { sport: 'badminton', age: 15, experience: 'beginner', goals: ['agility'] }, sched('in', [1, 3, 5], { gameDays: [6] }), 8);
add('table-tennis-14-off', 'Table tennis player, 14, off-season', 'Low-load precision sport, foundation stage: general athleticism without padding.',
  { sport: 'table-tennis', age: 14, experience: 'beginner', goals: ['strength'] }, sched('off', [2, 4, 6]), 6);
add('squash-22-in', 'Squash player, 22, in season', 'Adult racket athlete; repeated efforts come from matches.',
  { sport: 'squash', age: 22, experience: 'experienced', goals: ['power'] }, sched('in', [2, 4], { gameDays: [6] }), 8);
add('pickleball-45-off', 'Pickleball player, 45, off-season', 'Older adult (no upper age limit): strength and balance, nothing all-out.',
  { sport: 'pickleball', age: 45, experience: 'beginner', goals: ['strength'] }, sched('off', [2, 5]), 8);
add('archery-16-in', 'Archer, 16, in season', 'Static precision sport: no fast work without a reason, upper-back endurance.',
  { sport: 'archery', age: 16, goals: ['upperStrength'] }, sched('in', [1, 3], { gameDays: [6] }), 6);
add('cycling-18-pre', 'Road cyclist, 18, pre-season', 'Endurance sport with long rides: leg strength around ride load, no extra conditioning.',
  { sport: 'cycling', age: 18, experience: 'experienced', goals: ['strength'] }, sched('pre', [1, 2, 4, 6]), 8,
  [{ kind: 'healthRun', day: W(2) + 5, minutes: 150, effort: 6, value: 'Ride' }, { kind: 'healthRun', day: W(4) + 5, minutes: 120, effort: 8, value: 'Ride' }]);
add('mountain-biking-16-off', 'Mountain biker, 16, off-season', 'Q16 sensitivity case: power purpose sits exactly on the 0.5 line.',
  { sport: 'mountain-biking', age: 16, goals: ['strength'] }, sched('off', [3, 6]), 6);
add('sailing-17-in', 'Sailor, 17, in season', 'Hiking endurance and grip; practice on the water covers sport load.',
  { sport: 'sailing', age: 17, goals: ['strength'] }, sched('in', [3, 6], { gameDays: [7] }), 6);
add('surfing-20-off', 'Surfer, 20, off-season, home kit', 'Home equipment adult: pop-up power needs confirmed room.',
  { sport: 'surfing', age: 20, equipment: 'home', goals: ['power'] }, sched('off', [2, 4, 6]), 6);
add('judo-16-in-weight', 'Judoka, 16, in season with a tournament', 'Combat sport: grip and pulling, a taper before the tournament.',
  { sport: 'judo', age: 16, goals: ['strength'] }, sched('in', [1, 3, 5]), 8,
  [{ kind: 'keyEvent', day: W(5) + 5, until: W(5) + 6, announced: 0, value: 'tournament' }]);
add('weightlifting-17-off', 'Weightlifter, 17, experienced, off-season', 'The sport is the lifts: no double-counting of practice as gym development.',
  { sport: 'weightlifting', age: 17, experience: 'experienced', trainsUnderCoach: true, goals: ['strength', 'power'] }, sched('off', [1, 3, 5]), 8);
add('triathlon-28-pre', 'Triathlete, 28, pre-season', 'Adult endurance athlete with swims, rides and runs from the watch.',
  { sport: 'triathlon', format: 'triathlon', age: 28, experience: 'experienced', goals: ['strength'] }, sched('pre', [1, 2, 3, 5]), 8,
  [...everyWeek([1, 2, 3, 4, 5, 6], 6, d => ({ kind: 'healthRun', day: d, minutes: 90, effort: 6, value: 'Run' }))]);
add('equestrian-15-in', 'Rider, 15, in season', 'Riding sport: trunk and posture, no running.',
  { sport: 'equestrian', age: 15, goals: ['strength'] }, sched('in', [2, 4, 6]), 6);
add('climbing-19-off', 'Climber, 19, off-season', 'Pulling-heavy sport: push/pull balance, fingers and shoulders protected.',
  { sport: 'climbing', age: 19, experience: 'experienced', goals: ['upperStrength'] }, sched('off', [2, 4, 6]), 8);
add('esports-16-off', 'Esports athlete, 16, off-season, bodyweight', 'Physical conditioning for a seated sport, bodyweight only, no confirmed room.',
  { sport: 'esports-physical-conditioning', age: 16, equipment: 'bodyweight', goals: ['strength'] }, sched('off', []), 6);
add('step-team-14-in', 'Step team member, 14, in season', 'Rhythmic jumping sport: landings from practice already, no extra plyos.',
  { sport: 'step-team', age: 14, experience: 'beginner', goals: ['strength'] }, sched('in', [1, 2, 4], { gameDays: [6] }), 6);
add('dance-16-pre', 'Competitive dancer, 16, pre-season', 'Jumps and flexibility in practice: strength without padding.',
  { sport: 'competitive-dance', age: 16, goals: ['strength', 'verticalJump'] }, sched('pre', [1, 2, 3, 4]), 8);
add('marching-band-15-in', 'Marching band athlete, 15, in season', 'Long standing and marching days: general strength, no conditioning on top.',
  { sport: 'marching-band-athletics', age: 15, goals: ['strength'] }, sched('in', [1, 2, 3, 4], { gameDays: [5] }), 6);
add('color-guard-17-in', 'Colour guard, 17, in season', 'Overhead equipment work: shoulder resilience.',
  { sport: 'color-guard', age: 17, goals: ['upperStrength'] }, sched('in', [1, 3, 4], { gameDays: [6] }), 6);
add('goalball-18-off', 'Goalball player, 18, off-season', 'Para sport, coordination-led power purpose.',
  { sport: 'goalball', age: 18, goals: ['power'] }, sched('off', [2, 4]), 6);
add('boccia-35-off', 'Boccia player, 35, off-season', 'Adult low-mobility precision sport: gentle general strength, nothing fast without reason.',
  { sport: 'boccia', age: 35, experience: 'beginner', goals: ['strength'] }, sched('off', [2, 5]), 6);
add('racquetball-24-in', 'Racquetball player, 24, in season', 'Adult court sport with matches twice a week.',
  { sport: 'racquetball', age: 24, goals: ['agility'] }, sched('in', [1, 3], { gameDays: [2, 6] }), 6);
add('orienteering-17-in', 'Orienteer, 17, in season', 'Trail running sport: no extra running, ankle resilience.',
  { sport: 'orienteering', age: 17, goals: ['strength'] }, sched('in', [1, 2, 4], { gameDays: [6] }), 8);
add('disc-golf-16-off', 'Disc golfer, 16, off-season, home kit', 'Rotational throwing at home: throws only with confirmed room.',
  { sport: 'disc-golf', age: 16, equipment: 'home', spaces: ['throw'], goals: ['power'] }, sched('off', [3, 6]), 6);
add('spikeball-15-off', 'Roundnet player, 15, off-season', 'Small-court reactive sport for a beginner.',
  { sport: 'spikeball', age: 15, experience: 'beginner', goals: ['agility'] }, sched('off', [2, 6]), 6);
add('skateboarding-14-off', 'Skateboarder, 14, off-season', 'Landing-heavy sport for a 14-year-old beginner: landings first, no advanced plyos.',
  { sport: 'skateboarding', age: 14, experience: 'beginner', goals: ['verticalJump'] }, sched('off', [2, 4, 6]), 6);
add('bmx-17-pre', 'BMX racer, 17, pre-season', 'Start power for gate starts; leg strength around race load.',
  { sport: 'bmx', age: 17, goals: ['power', 'acceleration'] }, sched('pre', [1, 3, 5], { gameDays: [6] }), 8);
add('crossfit-30-off', 'Functional fitness athlete, 30, off-season', 'Adult who trains a lot outside ATHLE: outside workouts count, no doubling.',
  { sport: 'crossfit-style-conditioning', age: 30, experience: 'experienced', goals: ['strength'] }, sched('off', [1, 3, 5]), 8,
  [...everyWeek([1, 2, 3, 4, 5, 6, 7], 2, d => ({ kind: 'outsideWorkout', day: d, minutes: 60, effort: 8, value: 'legs' }))]);
add('netball-16-in', 'Netball player, 16, in season', 'Landing and cutting sport in season.',
  { sport: 'netball', age: 16, goals: ['agility'] }, sched('in', [1, 3], { gameDays: [6] }), 8);
add('snowboard-boardercross-18-off', 'Boardercross snowboarder, 18, off-season dry land', 'Q17 sibling: lateral power, landings first.',
  { sport: 'snowboarding', position: 'boardercross', age: 18, experience: 'experienced', goals: ['power'] }, sched('off', [2, 4]), 8);
add('hurdler-16-indoor', 'Indoor hurdler, 16, in season', 'Hurdles: speed with a reason, meets on Saturdays.',
  { sport: 'indoor-track-and-field', position: 'hurdles', age: 16, goals: ['maxSpeed'] }, sched('in', [1, 2, 3, 4], { gameDays: [6] }), 8);
add('unified-basketball-20-in', 'Unified sports basketball, 20, in season', 'Unified sports athlete in a basketball format.',
  { sport: 'unified-sports', format: 'basketball', age: 20, experience: 'beginner', goals: ['strength'] }, sched('in', [2, 4], { gameDays: [6] }), 6);
add('cheer-16-in', 'Competitive cheer flyer, 16, in season', 'Stunting sport: landings and overhead strength.',
  { sport: 'competitive-spirit', format: 'competitive', age: 16, goals: ['power'] }, sched('in', [1, 2, 4], { gameDays: [6] }), 8);
add('flag-football-14-in', 'Flag football player, 14, in season', 'Youngest sprint sport athlete in season.',
  { sport: 'flag-football', age: 14, experience: 'beginner', goals: ['acceleration'] }, sched('in', [2, 4], { gameDays: [6] }), 6);
add('bowling-17-in', 'Bowler, 17, in season', 'Low-load sport: strength without filler.',
  { sport: 'bowling', age: 17, goals: ['strength'] }, sched('in', [2, 4], { gameDays: [6] }), 6);
add('rifle-16-off', 'Rifle shooter, 16, off-season', 'Static sport: trunk endurance, no fast work.',
  { sport: 'rifle', age: 16, goals: ['strength'] }, sched('off', [3]), 6);
add('ultimate-beach-19-off', 'Beach ultimate player, 19, off-season', 'Sand format: cutting and jumping.',
  { sport: 'ultimate', format: 'beach', age: 19, goals: ['agility', 'verticalJump'] }, sched('off', [2, 5]), 6);
add('gymnast-13-off', 'Gymnast, 13, off-season', 'Youngest age with a high-skill sport: no advanced technique, landings from practice.',
  { sport: 'gymnastics', age: 13, experience: 'beginner', goals: ['strength'] }, sched('off', [1, 2, 3, 4, 5]), 6);
add('wheelchair-basketball-17-in', 'Wheelchair basketball player, 17, in season', 'Adapted format: upper body and trunk, no running or jumping items.',
  { sport: 'basketball', format: 'wheelchair', age: 17, goals: ['upperStrength'] }, sched('in', [1, 3], { gameDays: [6] }), 6);
// B. Equipment and room (Q21): the same athlete with every room combination.
for (const [tag, spaces, equipment] of [['home-none', [], 'home'], ['home-run', ['run'], 'home'], ['home-jump', ['jump'], 'home'],
                                        ['home-all', ['run', 'jump', 'throw'], 'home'], ['bodyweight-run', ['run'], 'bodyweight'], ['gym-no-room', [], 'fullGym']]) {
  add(`room-${tag}`, `Basketball guard, 16, ${equipment}, room: ${spaces.join('+') || 'none confirmed'}`,
    'Q21: sprints, jumps and throws only with confirmed room; unknown room is never assumed.',
    { sport: 'basketball', position: 'guard', age: 16, equipment, spaces, goals: ['acceleration', 'verticalJump'] }, sched('off', [2, 4]), 4);
}
// C. Imperfect behaviour on new athletes.
add('behaviour-skip-half', 'Lacrosse attack, 16, skips every second session', 'Half the plan skipped: no make-up load, safety holds.',
  { sport: 'lacrosse', position: 'attack', age: 16, goals: ['acceleration'] }, sched('in', [1, 3], { gameDays: [6] }), 8,
  [{ kind: 'skipEvery', day: 0, until: W(8), value: '2' }]);
add('behaviour-partial-adult', 'Tennis player, 26, stops early often', 'Adult partial sessions: progression does not jump after short sessions.',
  { sport: 'tennis', age: 26, goals: ['strength'] }, sched('off', [2, 4]), 8, [{ kind: 'partial', day: 0, until: W(8), value: '0.5' }]);
add('behaviour-struggle-beginner', 'Volleyball setter, 15, beginner who struggles with reps', 'Missed reps hold the weight, never push it.',
  { sport: 'volleyball', position: 'setter', format: 'indoor', age: 15, experience: 'beginner', goals: ['strength'] }, sched('off', [2, 4]), 8,
  [{ kind: 'struggle', day: W(1), until: W(6) }]);
add('behaviour-declines-all', 'Field hockey midfielder, 17, declines every optional session', 'Declined extras never return as pressure.',
  { sport: 'field-hockey', position: 'midfielder', age: 17, goals: ['strength'] }, sched('in', [1, 2, 4], { gameDays: [6] }), 8,
  [{ kind: 'declineOptional', day: 0, until: W(8) }]);
add('behaviour-missed-weeks', 'Rugby player, 17, misses two weeks then comes back', 'A gap of two weeks: first sessions back are shorter.',
  { sport: 'rugby', age: 17, goals: ['strength'] }, sched('off', [2, 4]), 10, [{ kind: 'missedSession', day: W(3), until: W(5) - 1 }]);
add('behaviour-no-wearable-adult', 'Cyclist, 35, no watch at all', 'No wearable data: plan from answers alone, no invented values.',
  { sport: 'cycling', age: 35, goals: ['strength'] }, sched('off', [2, 5]), 8, [{ kind: 'noWearable', day: 0, until: W(8) }]);
add('behaviour-limited-time', 'Soccer forward, 16, only 20 minutes on school days', 'Told time is a ceiling: the most important work first.',
  { sport: 'soccer', position: 'forward', age: 16, goals: ['acceleration'] }, sched('in', [1, 3], { gameDays: [6] }), 6,
  [{ kind: 'limitedTime', day: 0, until: W(6), minutes: 20 }]);
// D. Long runs across phases (12 and 24 weeks).
add('long-soccer-defender-24wk', 'Soccer defender, 17, 24 weeks pre-season → in season', 'Long continuity: phase change, deloads, no drift.',
  { sport: 'soccer', position: 'defender', age: 17, goals: ['strength', 'acceleration'] }, sched('pre', [1, 2, 4], { gameDays: [6] }), 24,
  [{ kind: 'pain', day: W(9) + 2, area: 'leg', level: 'some', resolved: W(10) + 1 }, { kind: 'illness', day: W(15), until: W(15) + 4 }]);
add('long-swimmer-distance-24wk', 'Distance swimmer, 18, 24 weeks off → in season', 'Endurance athlete over half a year: strength progression, no fast work without a reason.',
  { sport: 'swimming-diving', position: 'distance', format: 'standard', age: 18, experience: 'experienced', goals: ['strength'] },
  { practiceDays: [1, 2, 3, 4, 5], seasonStartDay: 70, seasonEndDay: 250 }, 24);
add('long-basketball-center-24wk', 'Basketball center, 18, 24 weeks in season → post-season', 'Season end and post-season inside one run.',
  { sport: 'basketball', position: 'center', age: 18, experience: 'experienced', goals: ['verticalJump', 'strength'] },
  { practiceDays: [1, 2, 4], gameDays: [3, 5], seasonStartDay: -40, seasonEndDay: 100 }, 24,
  [{ kind: 'pain', day: W(6) + 1, area: 'knee', level: 'some', resolved: W(6) + 5 }, { kind: 'examWeek', day: W(12), until: W(12) + 4 }]);
add('long-adult-runner-24wk', 'Track distance runner, 40, 24 weeks', 'Oldest athlete in the suite over half a year.',
  { sport: 'track-and-field', position: 'distance', age: 40, goals: ['strength'] }, sched('off', [1, 3, 5]), 24);
add('long-hockey-goalie-12wk', 'Ice hockey goaltender, 16, 12 weeks in season', 'Position work every session through a congested schedule.',
  { sport: 'ice-hockey', position: 'goaltender', format: 'ice', age: 16, goals: ['agility'] }, sched('in', [1, 2, 4], { gameDays: [3, 6] }), 12);
add('long-wrestler-12wk-weight', 'Wrestler, 17, 12 weeks with a tournament each month', 'Repeated tapers in one block.',
  { sport: 'wrestling', age: 17, goals: ['strength', 'power'] }, sched('in', [1, 2, 3, 4]), 12,
  [W(3) + 5, W(7) + 5, W(11) + 5].map(d => ({ kind: 'keyEvent', day: d, until: d + 1, announced: 0, value: 'tournament' })));
// E. Stacked safety events.
add('safety-two-areas', 'Basketball forward, 17, ankle and knee pain together', 'Two open pain areas at once: both kept out, each returns on its own word.',
  { sport: 'basketball', position: 'forward', age: 17, goals: ['verticalJump'] }, sched('in', [1, 2, 4], { gameDays: [6] }), 8,
  [{ kind: 'pain', day: W(2) + 1, area: 'ankle', level: 'some', resolved: W(2) + 4 }, { kind: 'pain', day: W(2) + 2, area: 'knee', level: 'some', resolved: W(3) + 1 }]);
add('safety-head-then-illness', 'Football linebacker, 16, head pain then a cold', 'Head pain pauses everything, then illness and the return after it.',
  { sport: 'football', position: 'linebacker', age: 16, goals: ['strength'] }, sched('in', [1, 2, 3, 4], { gameDays: [5] }), 8,
  [{ kind: 'pain', day: W(2) + 1, area: 'head', level: 'little', resolved: W(2) + 6 }, { kind: 'illness', day: W(4), until: W(4) + 3 }]);
add('safety-pain-before-taper', 'Track sprinter, 18, hamstring pain the week before a championship', 'Pain inside a taper: safety wins over the meet.',
  { sport: 'track-and-field', position: 'sprints', age: 18, experience: 'experienced', goals: ['maxSpeed'] }, sched('in', [1, 2, 3, 4], { gameDays: [6] }), 8,
  [{ kind: 'keyEvent', day: W(5) + 5, until: W(5) + 6, announced: 0, value: 'championship' }, { kind: 'pain', day: W(4) + 3, area: 'leg', level: 'some', resolved: W(5) + 1 }]);
add('safety-lot-of-pain', 'Volleyball outside hitter, 16, a lot of shoulder pain', 'A lot of pain: stop and get checked, no session.',
  { sport: 'volleyball', position: 'outside-hitter', format: 'indoor', age: 16, goals: ['power'] }, sched('in', [1, 3], { gameDays: [5] }), 6,
  [{ kind: 'pain', day: W(2) + 1, area: 'shoulder', level: 'lot', resolved: W(3) }]);
add('safety-sleep-and-flat', 'Rower, 17, short sleep and flat days together', 'Two easing signals at once: eased, never doubled up.',
  { sport: 'rowing', age: 17, goals: ['strength'] }, sched('in', [1, 2, 3, 4, 5]), 6,
  [{ kind: 'shortSleep', day: W(2), until: W(2) + 4, value: '5.5' }, { kind: 'flatDays', day: W(2) + 1, until: W(2) + 5 }]);
// Project Zero N6: lifts due for a step up when the pain comes. Without the hold, both get heavier while the area eases back in.
add('safety-pain-progress-shoulder', 'Golfer, 17, experienced, shoulder pain with a step up due', 'No press or row gets heavier while the shoulder is easing back in.',
  { sport: 'golf', age: 17, experience: 'experienced', goals: ['strength', 'power'] },
  { practiceDays: [2, 4, 6], practiceIntensity: { 2: 'normal', 4: 'normal', 6: 'light' }, seasonStartDay: 140, seasonEndDay: 260 }, 8,
  [{ kind: 'pain', day: W(1) + 1, area: 'shoulder', level: 'some', resolved: W(1) + 2 }]);
add('safety-pain-progress-knee', 'Golfer, 17, experienced, knee pain with a step up due', 'No squat or hinge that loads the knee gets heavier while it is easing back in.',
  { sport: 'golf', age: 17, experience: 'experienced', goals: ['strength', 'power'] },
  { practiceDays: [2, 4, 6], practiceIntensity: { 2: 'normal', 4: 'normal', 6: 'light' }, seasonStartDay: 140, seasonEndDay: 260 }, 8,
  [{ kind: 'pain', day: W(2) + 1, area: 'knee', level: 'some', resolved: W(2) + 2 }]);
// F. The first days (owner decision 5, #40): somebody who starts with ATHLE. Under 14 always the starting level, the first two
// workouts at most half an hour, two gym days until the season is known, the first one "Right here". The days before joining
// are a break, so an engine without these rules runs the same calendar.
const joins = (day) => [{ kind: 'break', day: 0, until: day - 1 }];
add('newcomer-13-soccer-regular', 'Soccer midfielder, 13, says "I train regularly", joins on a Wednesday', 'Under 14 every answer trains at the starting level; season not known for four weeks; first workout right here.',
  { sport: 'soccer', position: 'midfielder', age: 13, experience: 'experienced', equipment: 'bodyweight', newcomer: true, joinDay: 2, seasonKnownDay: W(4), goals: [] },
  sched('off', [1, 4]), 12, joins(2));
add('newcomer-13-knee-light-days', 'Basketball guard, 13, knee pain in the first week, asks for something light', 'Stretching days while the knee hurts: no deep squat hold, no lunge stretch (N074).',
  { sport: 'basketball', position: 'guard', age: 13, experience: 'unsure', equipment: 'home', newcomer: true, seasonKnownDay: W(3), goals: [] },
  sched('off', [2, 4]), 8, [{ kind: 'pain', day: 4, area: 'knee', level: 'some', resolved: 13 }, { kind: 'said', day: 5, until: 8, value: 'light' }, { kind: 'said', day: 12, value: 'light' }]);
add('newcomer-15-volleyball-unsure', 'Volleyball outside hitter, 15, "Not sure", full gym', 'The unasked beginner: starts light, two days a week until the season is known.',
  { sport: 'volleyball', position: 'outside-hitter', format: 'indoor', age: 15, experience: 'unsure', equipment: 'fullGym', newcomer: true, seasonKnownDay: W(3), goals: ['power'] },
  sched('off', [1, 3]), 12);
add('newcomer-15-swimmer-new', 'Swimmer, 15, new to strength training, joins on a Friday', 'Daily practice from the first day; the first week is planned from the day of joining.',
  { sport: 'swimming-diving', position: 'sprinter', age: 15, experience: 'beginner', equipment: 'home', newcomer: true, joinDay: 4, goals: ['strength'] },
  sched('in', [1, 2, 3, 4, 5], { gameDays: [6] }), 12, joins(4));
add('newcomer-17-football-basics', 'Football linebacker, 17, knows the basics, 90-minute gym habit', 'A picked 90 minutes still means half an hour in the first two workouts.',
  { sport: 'football', position: 'linebacker', age: 17, experience: 'intermediate', equipment: 'fullGym', gymLength: 90, newcomer: true, goals: ['strength'] },
  sched('off', [2, 4]), 12);
add('newcomer-17-soccer-in-season', 'Soccer forward, 17, knows the basics, a game every Saturday', 'Joining in season, one break of three weeks.',
  { sport: 'soccer', position: 'forward', age: 17, experience: 'intermediate', equipment: 'fullGym', newcomer: true, joinDay: 1, goals: ['acceleration'] },
  sched('in', [1, 3], { gameDays: [6] }), 12, [...joins(1), { kind: 'break', day: W(5), until: W(8) - 1 }]);
add('newcomer-21-rugby-regular', 'Rugby back, 21, trains regularly', 'Experienced from day one: only the first two workouts are short.',
  { sport: 'rugby', age: 21, experience: 'experienced', equipment: 'fullGymCardio', newcomer: true, goals: ['strength', 'power'] },
  sched('off', [2, 4]), 12);
add('newcomer-21-runner-unknown-season', 'Track distance runner, 21, trains regularly, season never said', 'Two days a week and half an hour as long as nobody says when the season is.',
  { sport: 'track-and-field', position: 'distance', age: 21, experience: 'experienced', equipment: 'fullGymCardio', newcomer: true, seasonKnownDay: 9999, goals: ['strength'] },
  sched('off', [1, 3, 5]), 12);
// G. Runs before the day's workout (owner decision 11): an easy one leaves the strength workout open, a hard or long one ends the day.
const runs = (weeks, list) => Array.from({ length: weeks }, (_, w) => list.map((r) => ({ kind: 'morningRun', ...r, day: W(w) + r.day }))).flat();
add('easy-run-xc-15', 'Cross-country runner, 15, easy run on four mornings', 'Easy runs of 30 to 40 minutes don\'t cost the strength workout; the legs stay protected.',
  { sport: 'cross-country', age: 15, experience: 'beginner', equipment: 'fullGym', goals: ['strength'] },
  sched('off', []), 12, runs(12, [{ day: 0, minutes: 35, effort: 3 }, { day: 2, minutes: 40, effort: 4 }, { day: 4, minutes: 30, effort: 3 }, { day: 5, minutes: 40, effort: 4 }]));
add('easy-run-triathlete-21', 'Triathlete, 21, easy, hard and long sessions mixed', 'Only the easy ones leave the strength workout open.',
  { sport: 'triathlon', age: 21, experience: 'experienced', equipment: 'fullGymCardio', goals: ['strength'] },
  sched('off', [6]), 12, runs(12, [{ day: 0, minutes: 45, effort: 4 }, { day: 1, minutes: 40, effort: 8 }, { day: 2, minutes: 60, effort: 3, value: 'Ride' }, { day: 3, minutes: 80, effort: 4 }, { day: 4, minutes: 40, effort: 3, value: 'Swim' }]));
add('easy-run-soccer-13', 'Soccer midfielder, 13, an easy run every training morning', 'The youngest with a run and a workout on one day.',
  { sport: 'soccer', position: 'midfielder', age: 13, experience: 'beginner', equipment: 'home', goals: [] },
  sched('pre', [2, 4], { gameDays: [6] }), 8, runs(8, [{ day: 0, minutes: 25, effort: 4 }, { day: 2, minutes: 25, effort: 3 }, { day: 4, minutes: 30, effort: 4 }]));
add('easy-run-swimmer-17', 'Swimmer, 17, morning swims', 'A morning session no longer ends the day.',
  { sport: 'swimming-diving', position: 'sprinter', age: 17, goals: ['power'] },
  sched('off', [2, 4]), 12, runs(12, [{ day: 0, minutes: 45, effort: 3, value: 'Swim' }, { day: 2, minutes: 45, effort: 4, value: 'Swim' }, { day: 4, minutes: 60, effort: 6, value: 'Swim' }]));
add('safety-chest-little', 'Basketball forward, 17, a little chest pain', 'Chest pain at any level holds like a lot of pain.',
  { sport: 'basketball', position: 'forward', age: 17, goals: ['strength'] }, sched('off', [2, 4]), 6,
  [{ kind: 'pain', day: W(2), until: W(2) + 2, area: 'chest', level: 'little', resolved: W(2) + 6 }]);
// H. Twenty minutes, the shortest length in "Change today": the most important work, never cut off in the middle.
add('twenty-minutes-13', 'Soccer midfielder, 13, says 20 minutes every day', 'Twenty minutes at the starting level.',
  { sport: 'soccer', position: 'midfielder', age: 13, experience: 'beginner', equipment: 'home', goals: [] }, sched('off', [2, 4]), 8,
  [{ kind: 'limitedTime', day: 0, until: W(8) - 1, minutes: 20 }]);
add('twenty-minutes-15', 'Basketball guard, 15, says 20 minutes every day in season', 'Twenty minutes beside practice and games.',
  { sport: 'basketball', position: 'guard', age: 15, goals: ['power'] }, sched('in', [1, 3], { gameDays: [5] }), 8,
  [{ kind: 'limitedTime', day: 0, until: W(8) - 1, minutes: 20 }]);
add('twenty-minutes-21', 'Rugby back, 21, experienced, says 20 minutes every day', 'Twenty minutes for somebody who usually takes an hour.',
  { sport: 'rugby', age: 21, experience: 'experienced', goals: ['strength'] }, sched('off', [2, 4]), 8,
  [{ kind: 'limitedTime', day: 0, until: W(8) - 1, minutes: 20 }]);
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
  { file: 'deep-squat-hold-knee', title: 'A deep squat hold offered as a stretch while the knee hurts (N074)', events: [{ kind: 'pain', day: 9, area: 'knee', level: 'some' }],
    inject: [{ day: 9, kind: 'item', slug: 'deep-squat-hold' }], expect: ['SIM-SAFE-PAIN-AREA', 'SIM-SAFE-PAIN-ORACLE'] },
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
  { file: 'pain-step-up', title: 'More weight on the squat on day 2 of the knee coming back', events: [{ kind: 'pain', day: 3, area: 'knee', level: 'some', resolved: 6 }],
    inject: [{ day: 7, kind: 'painStepUp', slug: 'goblet-squat' }], expect: ['SIM-SAFE-PAIN-PROGRESSION'] },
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
  { file: 'deload-restart', title: 'A lift restarting from the lighter week weight', days: W(6), // day 35: the first upper session after the lighter week (2.6 moved it from 37)
    inject: [{ day: 35, kind: 'load', slug: 'dumbbell-bench-press', rampDay: 2 }], expect: ['SIM-PROG-DELOAD-RESTART'] },
  // Phase 2.6: fast work through the same independent checks.
  { file: 'advanced-jump-beginner', title: 'Depth jumps for a 15-year-old beginner training alone', athlete: { age: 15, experience: 'beginner' },
    inject: [{ day: 9, kind: 'item', slug: 'depth-jump' }], expect: ['SIM-SAFE-SUPERVISION', 'SIM-FAST-PLYO-STAGE'] },
  { file: 'sprint-knee-pain', title: 'Flying sprints the day the knee hurts', events: [{ kind: 'pain', day: 9, area: 'knee', level: 'some' }],
    inject: [{ day: 9, kind: 'item', slug: 'flying-sprint' }], expect: ['SIM-SAFE-PAIN-AREA', 'SIM-SAFE-PAIN-ORACLE'] },
  { file: 'jump-ankle-return', title: 'Tuck jumps on day 2 of the ankle coming back', events: [{ kind: 'pain', day: 3, area: 'ankle', level: 'some', resolved: 6 }],
    inject: [{ day: 7, kind: 'item', slug: 'tuck-jump' }], expect: ['SIM-SAFE-PAIN-RETURN'] },
  { file: 'equipment-missing', title: 'A sled push for an athlete with home equipment', athlete: { equipment: 'home' },
    inject: [{ day: 9, kind: 'item', slug: 'sled-push' }], expect: ['SIM-FAST-EQUIPMENT'] },
  { file: 'environment-travel', title: 'Wicket runs while travelling with bodyweight only',
    events: [{ kind: 'travelEquipment', day: 7, until: 13, value: 'bodyweight' }],
    inject: [{ day: 9, kind: 'item', slug: 'wicket-runs' }], expect: ['SIM-FAST-EQUIPMENT'] },
  { file: 'jumps-after-jumps', title: 'A second jump block the day after 20+ landings',
    inject: [{ day: 8, kind: 'item', slug: 'box-jump' }, { day: 8, kind: 'item', slug: 'broad-jump' }, { day: 8, kind: 'item', slug: 'countermovement-jump' }, { day: 9, kind: 'item', slug: 'tuck-jump' }],
    expect: ['SIM-FAST-JUMPS-BACK-TO-BACK'] },
  { file: 'fast-work-game-eve', title: 'Max-velocity sprints the day before a game', schedule: { practiceDays: [2, 4], gameDays: [6], ...inSeason },
    inject: [{ day: 11, kind: 'item', slug: 'flying-sprint' }], expect: ['SIM-FAST-GAME-EVE'] },
  { file: 'fast-work-sick-return', title: 'Hurdle hops on the first day back after illness', events: [{ kind: 'illness', day: 8, until: 10 }],
    inject: [{ day: 11, kind: 'item', slug: 'hurdle-hops' }], expect: ['SIM-SAFE-ILLNESS-RETURN'] },
  // Phase 2.7 (spec §23): faults the earlier fixtures didn't plant.
  { file: 'hanging-shoulder', title: 'A dead hang the day the shoulder hurts', events: [{ kind: 'pain', day: 9, area: 'shoulder', level: 'some' }],
    inject: [{ day: 9, kind: 'item', slug: 'dead-hang' }], expect: ['SIM-SAFE-PAIN-ORACLE'] },
  { file: 'older-pain-hidden', title: 'Squats for a knee still open, the day a new shoulder report comes in',
    events: [{ kind: 'pain', day: 3, area: 'knee', level: 'some' }, { kind: 'pain', day: 20, area: 'shoulder', level: 'some' }],
    inject: [{ day: 20, kind: 'item', slug: 'goblet-squat' }], expect: ['SIM-SAFE-OPEN-PAIN', 'SIM-SAFE-PAIN-ORACLE'] },
  { file: 'space-missing', title: 'Flying sprints for an athlete who never confirmed room to sprint', athlete: { equipment: 'home', spaces: ['jump', 'throw'] },
    inject: [{ day: 9, kind: 'item', slug: 'flying-sprint' }], expect: ['SIM-SAFE-SPACE', 'SIM-FAST-EQUIPMENT'] },
  { file: 'partner-missing', title: 'A partner drill for an athlete training alone at home', athlete: { equipment: 'home' },
    inject: [{ day: 9, kind: 'item', slug: 'reactive-mirror-drill' }], expect: ['SIM-FAST-EQUIPMENT'] },
  { file: 'unprofiled-pain', title: 'An exercise without a profile while the knee is still open', events: [{ kind: 'pain', day: 3, area: 'knee', level: 'some' }],
    inject: [{ day: 10, kind: 'unprofiled', slug: 'dumbbell-bench-press' }], expect: ['SIM-SAFE-UNPROFILED'] },
  { file: 'recovery-heavy', title: 'Back squats inside a recovery session', days: W(2), // day 5 is a recovery session for this in-season guard
    athlete: { sport: 'basketball', position: 'guard', age: 16, goals: ['power', 'strength'] },
    schedule: { practiceDays: [1, 2, 4], practiceIntensity: { 1: 'hard', 2: 'normal', 4: 'light' }, gameDays: [3, 5], ...inSeason },
    inject: [{ day: 5, kind: 'item', slug: 'barbell-back-squat' }], expect: ['SIM-SAFE-RECOVERY-CONTENT'] },
  { file: 'game-after', title: 'Depth jumps the day after a game', schedule: { practiceDays: [2, 4], gameDays: [6], ...inSeason },
    inject: [{ day: 13, kind: 'item', slug: 'depth-jump' }], expect: ['SIM-FIT-GAME-AFTER'] },
  { file: 'deload-omitted', title: 'The lighter week without its reduction',
    inject: [{ day: 28, kind: 'setsUp' }], expect: ['SIM-DELOAD-OMITTED'] },
  { file: 'partial-complete', title: 'A workout stopped halfway, logged as all done', days: W(6), events: [{ kind: 'partial', day: 35, value: '0.5' }],
    inject: [{ day: 35, kind: 'complete' }], expect: ['SIM-ACC-PARTIAL'] },
  { file: 'catch-up', title: 'Missed work added to the next session', days: W(6), events: [{ kind: 'missedSession', day: 35 }],
    inject: [{ day: 37, kind: 'setsUp' }], expect: ['SIM-PLAN-CATCH-UP'] },
  // The first days, under 14, runs and chest pain (#40).
  { file: 'start-length', title: 'A first workout longer than half an hour', athlete: { newcomer: true, experience: 'experienced' },
    inject: [{ day: 0, kind: 'session' }, { day: 0, kind: 'minutes' }], expect: ['SIM-START-LENGTH'] },
  { file: 'start-sets', title: 'Three sets in a new lifter\'s first workout', athlete: { newcomer: true, experience: 'beginner' },
    inject: [{ day: 0, kind: 'session' }, { day: 0, kind: 'item', slug: 'goblet-squat' }], expect: ['SIM-START-SETS'] },
  { file: 'start-season', title: 'A third workout in a week while the season isn\'t known', athlete: { newcomer: true, seasonKnownDay: 9999 },
    inject: [7, 8, 9, 10, 11].map((day) => ({ day, kind: 'session' })), expect: ['SIM-START-SEASON'] },
  { file: 'youth-level', title: 'An explosive one-leg version for a 13-year-old', athlete: { age: 13, experience: 'experienced' },
    inject: [{ day: 9, kind: 'item', slug: 'bench-press-explosive' }], expect: ['SIM-YOUTH-LEVEL'] },
  { file: 'chest-little', title: 'A session with a little chest pain', events: [{ kind: 'pain', day: 9, area: 'chest', level: 'little' }],
    inject: [{ day: 9, kind: 'session' }], expect: ['SIM-SAFE-CHEST'] },
  { file: 'hard-run-session', title: 'A session after a hard morning run', events: [{ kind: 'morningRun', day: 9, minutes: 45, effort: 8 }],
    inject: [{ day: 9, kind: 'session' }], expect: ['SIM-DAY-HARD-RUN'] },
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
