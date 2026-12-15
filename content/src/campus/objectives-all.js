/**
 * Every learning objective (Phase 3.1B D13–15), one file per subcategory in `objectives/`. A static index so the
 * reports and the build can read them synchronously; `objectives.js` validates them. A new file goes here.
 */
import { OBJECTIVES as body_signals } from './objectives/body-signals.js';
import { OBJECTIVES as digital } from './objectives/digital.js';
import { OBJECTIVES as injury_anatomy } from './objectives/injury-anatomy.js';
import { OBJECTIVES as long_term } from './objectives/long-term.js';
import { OBJECTIVES as nutrition } from './objectives/nutrition.js';
import { OBJECTIVES as psychology } from './objectives/psychology.js';
import { OBJECTIVES as sleep } from './objectives/sleep.js';
import { OBJECTIVES as substances } from './objectives/substances.js';
import { OBJECTIVES as supplements } from './objectives/supplements.js';
import { OBJECTIVES as tactics } from './objectives/tactics.js';
import { OBJECTIVES as training_science } from './objectives/training-science.js';

export const OBJECTIVES = [
  ...body_signals,
  ...digital,
  ...injury_anatomy,
  ...long_term,
  ...nutrition,
  ...psychology,
  ...sleep,
  ...substances,
  ...supplements,
  ...tactics,
  ...training_science,
];
