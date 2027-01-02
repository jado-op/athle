// node content/pilot/campus/render.mjs   writes docs/project-zero/campus-pilot/activities.md from the data.
import fs from 'node:fs'; import { fileURLToPath } from 'node:url';
import { CLOSING, PILOT, UNSURE_LABEL, scored } from './activities.mjs'; import { present } from './checks.mjs';
import { MISCONCEPTIONS } from '../../src/campus/misconceptions.js';
export const OUT = fileURLToPath(new URL('../../../docs/project-zero/campus-pilot/activities.md', import.meta.url));
const item = (id, job) => scored().find((x) => x.id === `${id}#${job}`);
/** Order of the options as shown: the best option is number 0 in `item`. */
const NAME = { recognize: 'Recognize', apply: 'Apply', limits: 'Limits' };
export function markdown() {
  const o = ['# Campus pilot · the 40 activities', '', '*Written from `content/pilot/campus/activities.mjs`, don’t edit here. Drafts: not reviewed by a teacher or sport psychologist, not tried with athletes, not in the app. All people and situations are invented.*', '',
    `✓ marks the answer we think is best. In use, the order changes each time, and every question also offers **${UNSURE_LABEL}**, which is never wrong. “Explain” is voluntary and never scored.`, '', 'The three scored activities of an idea share the same three answers. Each is the best one exactly once, so only the situation decides. They are meant for different days.', '', `After the last question, instead of a grade: *${CLOSING}*`];
  PILOT.forEach((c, i) => { const m = MISCONCEPTIONS.find((x) => x.id === c.misconception);
    o.push('', `## ${i + 1} · ${c.title}`, '', `Many believe: *${m.belief}*`);
    for (const job of ['recognize', 'apply', 'limits']) { const a = item(c.concept, job); o.push('', `**${NAME[job]} · ${a.sport}**`, '', a.prompt); for (const [t, d] of Object.entries(a.terms)) o.push('', `*${t}: ${d}*`); o.push('');
      for (const j of present(a.options, `${c.concept}#${job}`, 0)) o.push(`- ${j === 0 ? '✓ ' : ''}${a.options[j][0]}<br>*${a.options[j][1]}*`); }
    o.push('', '**Explain**', '', c.explain.prompt, '', `*Compare: ${c.explain.compare.join(' ')}${c.explain.note ? ` ${c.explain.note}` : ''}*`, '', `*${UNSURE_LABEL} → ${c.unsure}*`); });
  return o.join('\n') + '\n';
}

const ANSWER = '**Your answer:**';
const by = (id) => PILOT.find((c) => c.concept === id);
/** The outside review: ten questions without the key first, then three ideas in full, then six questions about the whole. */
export function reviewer() {
  const o = ['# Campus questions · outside review', '', '*For a teacher or a sport psychologist. 30 to 45 minutes. You don’t need the app or any knowledge of it.*', '',
    'ATHLE is a training app for athletes aged 13 and up. Its learning part, Campus, has short lessons. After a lesson, an athlete may answer a few questions. **They are for learning: there is no grade, no score and no percentage**, and “I’m not sure” is always allowed.', '',
    'These questions are drafts. Nobody outside the project has read them yet, and no athlete has tried them. We’re looking for mistakes, not for praise. All people in them are invented. Please don’t write anything about real students or athletes in this document.', '',
    '| Part | What you do | Time |', '|---|---|---|', '| 1 | Answer ten questions yourself, before you see our answers | 10 min |', '| 2 | Read three ideas in full, with our answers and explanations | 15 min |', '| 3 | Six questions about the whole | 10 min |', '',
    '## Part 1 · Answer first', '', 'Choose the best answer. If two answers are defensible, write both and say why. That is the most useful thing you can tell us. Our answers are on the last page.'];
  const key = [];
  PILOT.forEach((c, i) => { const p = present(c.options, `${c.concept}#limits`, 3); o.push('', `**${i + 1}.** ${c.limits.prompt}`, ''); p.forEach((j, n) => o.push(`- ${'ABC'[n]}: ${item(c.concept, 'limits').options[j][0]}`)); o.push('', ANSWER); key.push(`${i + 1} ${'ABC'[p.indexOf(0)]}`); });
  o.push('', '## Part 2 · Three ideas in full', '', 'The three questions of an idea use the same three answers; you saw the third question in Part 1. ✓ marks our answer. The line under each answer is what the athlete reads after choosing it.');
  for (const id of ['tactics.anticipation-is-not-guessing', 'psychology.acting-with-nerves', 'training-science.stimulus-recovery-adaptation']) { const c = by(id); const m = MISCONCEPTIONS.find((x) => x.id === c.misconception);
    o.push('', `### ${c.title}`, '', `The mistaken belief behind it: *${m.belief}*`);
    for (const job of ['recognize', 'apply']) { o.push('', `**${NAME[job]}.** ${c[job].prompt}`); for (const [t, d] of Object.entries(c[job].terms)) o.push('', `*${t}: ${d}*`); o.push(''); for (const j of present(c.options, `${id}#${job}`, 3)) o.push(`- ${j === 0 ? '✓ ' : ''}${item(id, job).options[j][0]} *${item(id, job).options[j][1]}*`); }
    o.push('', `**Explain (voluntary, never scored).** ${c.explain.prompt}`, '', `*Shown for comparison: ${c.explain.compare.join(' ')}${c.explain.note ? ` ${c.explain.note}` : ''}*`, '', `**After “${UNSURE_LABEL}”:** *${c.unsure}*`, '', 'Is anything here wrong, unclear or unkind to a 13-year-old?', '', ANSWER); }
  o.push('', '## Part 3 · The whole', '');
  ['Can these questions be answered without understanding the idea? Which ones, and how?', 'Where does a second answer fit just as well as ours?', 'Is the language right for a 13-year-old? Does it talk down to a 19-year-old?', 'Do any questions depend on a sport, a school system or a culture that some athletes don’t know?', 'Is anything about nerves, tiredness or rest wrong, or could it do harm?', 'What must change before athletes try these questions?'].forEach((x, i) => o.push(`**${i + 1}.** ${x}`, '', ANSWER, ''));
  o.push('## Your verdict', '', '- ☐ Ready to try with a few athletes', '- ☐ Ready after the changes above', '- ☐ Not ready', '', 'Your role and field (your name only if you want it recorded):', '', ANSWER, '', '## Our answers for Part 1', '', key.join(' · '), '');
  return o.join('\n');
}
export const REVIEW = OUT.replace('activities.md', 'reviewer-package.md');
if (process.argv[1] === fileURLToPath(import.meta.url)) { fs.writeFileSync(OUT, markdown()); fs.writeFileSync(REVIEW, reviewer()); }
