import assert from 'node:assert/strict';
import { readdirSync, readFileSync } from 'node:fs';
import { test } from 'node:test';

import { SEALED_KEYS } from '../src/routes/state.js';

// Every new name in a backed-up group goes up with it, readable unless the group is sealed (Project Zero N21). So a
// new name fails here until someone wrote down that it may be readable, or put it in a sealed group.
const SOURCES = new URL('../../app/Shared/Sources/', import.meta.url);
const source = (name) => readFileSync(new URL(name, SOURCES), 'utf8');

/** Names in readable groups, and why the server may see them. "later": private, sealed by the next step (CloudSeal.laterGroups). */
const READABLE = {
  'schedule.busyDays': 'days without training', 'schedule.dayChoices': 'the plan for a day', 'schedule.dayOverrides': 'practice moved',
  'schedule.examWeeks': 'exam weeks', 'schedule.examWeekKeys': 'exam weeks', 'schedule.venueUnsaid': 'games where home or away was not said', 'schedule.extraPractices': 'extra practices', 'schedule.isSet': 'a switch', 'schedule.noGymDays': 'days without a gym',
  'schedule.nextSeasonQuiet': 'a question put off',
  'schedule.optionalAnswers': 'answers to an offered session', 'schedule.optionalOffers': 'offered sessions', 'schedule.practiceAsked': 'a question already asked',
  'schedule.practiceKindOnDay': 'kind of practice', 'schedule.practiceKinds': 'kind of practice', 'schedule.practiceTimes': 'practice times',
  'schedule.practiceWeekdays': 'practice days', 'schedule.routineDeclinedUntil': 'a question put off', 'schedule.schoolEnds': 'a date',
  'plans.custom': 'edited workouts', 'plans.deletedSkillPlanDates': 'dates', 'plans.myWorkouts': 'own workouts', 'plans.variant': 'a number', 'plans.program': 'retired',
  'detail.level': 'how much the app explains (Short or Full)',
  'benchmark.goals': 'test goals', 'benchmark.results': 'test results', 'league.partnerNickname': 'retired',
  'progress.competitionOutlooks': 'later', 'progress.competitionResults': 'later', 'progress.decisionTraces': 'never uploaded (phoneOnlyKeys)',
  'progress.effortAskedOpenlySince': 'later', 'progress.frozenDays': 'later', 'progress.practiceLogs': 'later', 'progress.pushUps': 'later',
  'progress.pushUpWatchTaps': 'later', 'progress.pushUpWorkoutSets': 'later', 'progress.readinessOverrideDay': 'later', 'progress.sessionKinds': 'later',
  'progress.trackingLevel': 'later', 'profile.recruiting': 'later', 'profile.struggles': 'later', 'profile.trainingExperience': 'later',
  'profile.experienceKeptOn': 'later', 'profile.experienceLater': 'later', 'profile.seasonUnknown': 'later', 'profile.trainingExperienceSince': 'later',
  'profile.trainingExperienceUnsure': 'later', 'calendar.editedGames': 'later', 'calendar.feeds': 'later', 'calendar.hiddenGames': 'later',
};
/** Names of pictures (SF Symbols), not of settings. */
const SYMBOLS = /^calendar\.(badge|day|circle)/;

function list(text, name) {
  const body = text.match(new RegExp(`${name}[^=]*= \\[([^\\]]*)\\]`))?.[1];
  assert.ok(body, `${name} not found`);
  return [...body.matchAll(/"([^"]+)"/g)].map((m) => m[1]);
}

test('the app and the server seal the same groups', () => {
  assert.deepEqual(new Set(list(source('CloudSeal.swift'), 'sealedGroups').map((g) => `settings.${g}`)), SEALED_KEYS);
});

test('every name in a readable backup group is written down here', () => {
  const sealed = new Set(list(source('CloudSeal.swift'), 'sealedGroups'));
  const later = new Set(list(source('CloudSeal.swift'), 'laterGroups'));
  const groups = list(source('CloudSync.swift'), 'settingsPrefixes').map((p) => p.slice(0, -1)).filter((g) => !sealed.has(g) && g !== 'tip');
  const found = new Set();
  for (const file of readdirSync(SOURCES).filter((f) => f.endsWith('.swift'))) {
    for (const [, name] of source(file).matchAll(/"([a-zA-Z]+\.[a-zA-Z0-9.]+)"/g)) {
      if (groups.includes(name.split('.')[0]) && !SYMBOLS.test(name)) found.add(name);
    }
  }
  assert.ok(found.size > 20, 'the search still finds the names');
  assert.deepEqual([...found].filter((name) => !(name in READABLE)).sort(), [], 'may the server read this? Seal its group or say why');
  for (const [name, why] of Object.entries(READABLE)) {
    if (why === 'later') assert.ok(later.has(name.split('.')[0]), name);
  }
});
