// The written half of the review: compare, journey, decide. Numbers come from numbers.js, never typed in here.
import { h } from './core.js';
import { N, SPEED } from './numbers.js';

const p = (...x) => h('p', {}, ...x), b = (x) => h('b', {}, x), ul = (...x) => h('ul', {}, x.map((i) => h('li', {}, i))), ol = (...x) => h('ol', {}, x.map((i) => h('li', {}, i)));
const cell = (x) => (Array.isArray(x) ? [x[0], h('small', {}, x[1])] : x);
const table = (name, head, rows, num) => h('div', { class: head.length < 3 ? 'scroll two' : 'scroll', tabindex: '0', role: 'region', 'aria-label': name }, h('table', {}, h('thead', {}, h('tr', {}, head.map((x, i) => h('th', { scope: 'col', class: num && i ? 'n' : '' }, x)))), h('tbody', {}, rows.map((r) => h('tr', {}, r.map((x, i) => (i ? h('td', { class: num ? 'n' : '' }, cell(x)) : h('th', { scope: 'row' }, cell(x)))))))));
const shot = (f, name, text) => h('figure', {}, h('img', { src: `media/${f}.webp`, alt: `${name}. ${text ?? ''}`, loading: 'lazy' }), h('figcaption', {}, b(name), text));
const film = (f, name, text) => h('figure', {}, h('video', { src: `media/${f}.mp4`, poster: `media/${f}.jpg`, controls: '', playsinline: '', muted: '', preload: 'none', 'aria-label': name }), h('figcaption', {}, b(name), text));
const ORDER = ['R', 'A', 'B', 'C', 'D'], NAMES = ['Rebuilt setup', 'A · Fast', 'B · Problem first', 'C · Tell ATHLE', 'D · One page'];
const row = (name, k) => [name, ...ORDER.map((c) => N[c][k])];

export const compare = () => [
  h('h1', {}, 'The four ways take about the same effort. What you see on the way is different.'),
  h('p', { class: 'lead-p' }, 'Jacob’s rebuilt setup already did most of the shortening. None of the new concepts beats it clearly on taps or words. A and D show the week filling up while you answer, and D makes a mistake cheaper to fix.'),
  h('h2', {}, 'Watch them'),
  p('Real runs with invented athletes. A light dot marks each tap.'),
  h('div', { class: 'shots films' }, film('A', 'A · Fast and personal', 'Ski racer, 17, trains in a gym.'), film('B', 'B · Solve my problem first', 'The same racer, 11 days before a race.'), film('C', 'C · Tell ATHLE', 'Basketball player, 15, dumbbells at home.'), film('D2', 'D · One page of sentences', 'The same basketball player.'), film('D', 'D for a beginner', 'Soccer player, 14, no equipment, practice today.'), film('home', 'Home through different days', 'Ordinary day, 20 minutes only, game, rest, evening, safety.')),
  h('h2', {}, 'Counted'),
  p(`Six invented athletes went through every concept by script, in English and in German. The ranges show the difference between athletes. Eight digits for the birthday come on top everywhere.`),
  table('Counted in the prototypes', ['', ...NAMES], [row('Taps to the first real answer from the planner', 'first'), row('Letters typed until then', 'typed'), row('Words on screen until then', 'firstWords'), row('Pages up to the plan', 'pages'), row('Questions answered', 'answers'), row('Taps to the plan page', 'plan'), row('Taps to the first saved set', 'set'), ['Taps to fix a wrong sport from the plan page', '9', '9', '9', '5', '5']], true),
  p('“First real answer” is the first time the planner says something about this athlete’s own week. In A, C and D that happens while the week is being filled in. In B it depends on the door; the column shows “Know what to train today”. The other doors need 9 to 11 taps.'),
  h('h2', {}, 'Estimated'),
  p(`Nobody has been timed yet. These seconds assume someone reads every word (${SPEED.word} s each), and needs ${SPEED.tap} s a tap, ${SPEED.digit} s a digit and ${SPEED.letter} s a typed letter.`),
  table('Estimated seconds', ['', ...NAMES], [row('Seconds to the first real answer', 'firstSec'), row('Seconds to having read the whole plan page', 'planSec')], true),
  p('So 90 seconds looks possible with every concept except typing in C. Speaking to the keyboard would shorten C, but that is untested. The plan page takes longer in A to D because it also shows the week and lets you try a change.'),
  h('h2', {}, 'My judgment'),
  table('Judgment', ['', ...NAMES], [
    ['Shows what ATHLE is for', 'On the plan page', 'While filling in the week', 'Strongest for a competition: the countdown', 'After the message is read', 'While filling in the week'],
    ['Where it feels slow', 'Seven pages before anything comes back', 'Still page after page', 'One extra decision before the sport', 'An empty text field', 'The page changes a lot under your eyes'],
    ['Going back to fix something', 'Page by page', 'Page by page', 'Page by page', 'Tap the sentence', 'Tap the sentence'],
    ['Work to build', 'Built', 'Small, on top of the rebuilt setup', 'Large: five paths to keep correct', 'Medium: the reader misses some sentences', 'Medium: one new page, same questions'],
    ['Biggest risk', 'Looks like a form', 'Hardly different from today', 'People pick a door that isn’t their real reason', 'It misreads and nobody notices', 'Too much on a small phone with large text'],
  ]),
  h('h3', {}, 'Did C understand the messages?'),
  p('I wrote twelve messages before looking at the reader, six in English and six in German. Sport, practice days and games were right in eleven. One German message was read wrong: practice days became tournament days. The confirmation page showed it, and fixing it took five extra taps. My own messages are friendlier than real ones, so expect worse.'),
  h('h3', {}, 'The same in all of them'),
  p('Birthday first of all sensitive things, the age limit, the terms, the medical sentence, and two questions about pain and illness before the first workout. No concept saves taps by leaving out safety.'),
  h('h2', {}, 'The same moment, five ways'),
  h('div', { class: 'shots' }, shot('R-days', 'Rebuilt setup', 'The week, last question.'), shot('A-week', 'A', 'Workouts appear under the week.'), shot('B-countdown', 'B', 'A race, counted down.'), shot('C-read', 'C', 'What was understood.'), shot('D-line-week', 'D', 'Everything on one page.')),
  h('h2', {}, 'The first plan'),
  h('div', { class: 'shots' }, shot('R-plan', 'Rebuilt setup'), shot('D-plan', 'A to D', 'Plan, reasons, week.'), shot('D-whatif', 'Trying a change', 'Nothing is kept until “Keep it”.'), shot('Blearn-learn', 'B, “Learn how training works”', 'An example, marked as one.')),
  h('h2', {}, 'Under real conditions'),
  h('div', { class: 'shots' }, shot('Dbig-line-week', 'Large text'), shot('Asmallbig-week', 'Small iPhone, large text, German'), shot('Ddark-line-week', 'Small iPhone, dark, German'), shot('Dlong-line-week', 'Longer words', 'Made longer on purpose, to find breaks.'), shot('Dreduced-plan', 'Dark, reduced motion'), shot('Cde-read', 'C in German')),
];

export const journey = () => [
  h('h1', {}, 'Ask when the answer changes something'),
  h('p', { class: 'lead-p' }, 'Each question has to earn its place. I changed one answer at a time for 48 invented athletes and let the real planner decide again.'),
  h('h2', {}, 'What setup asks'),
  table('Questions in setup', ['Question', 'What uses it', 'Changed the first workout', 'Changed the week', 'If it is skipped', 'How it feels'], [
    ['Practice days', 'The week, today’s workout', '48 of 48', '48 of 48', '“No fixed days”: ATHLE asks each day', 'Easy, you see your own week'],
    ['Games', 'The week, easier days before a game', '48 of 48', '48 of 48', 'None is assumed. It can be added later', 'Easy'],
    ['Strength experience', 'How much and how hard', '21 of 48', '34 of 48', 'Can’t be skipped: a guess could be too hard', 'Can feel like a test. “New to it” comes first'],
    ['Sport', 'Exercises, words, what practice already trains', '16 of 48', '48 of 48', 'Can’t be skipped', 'The nicest question'],
    ['Birthday', 'Safe amount of training, age limit, consent', '13 of 48', '34 of 48', 'Can’t be skipped', 'Personal, so the reason stands next to it'],
    ['Place and equipment', 'Which exercises are possible', '11 of 48', '48 of 48', 'Someone new to it isn’t asked: “no equipment” fits the first workouts', 'Easy'],
    ['Does anything hurt? Are you sick?', 'The safety path', 'Always asked', '–', 'Can’t be skipped before a workout', 'Serious, short'],
    ['Terms and medical sentence', 'Consent', '–', '–', 'Can’t be skipped', 'One paragraph under the birthday'],
  ]),
  p('No existing source can answer these for a new athlete. A team calendar could fill in practice and games later.'),
  h('h2', {}, 'What can wait'),
  table('Questions that can wait', ['Question', 'What I found', 'Better moment'], [
    ['Part of the season', 'First workout changed for 6 of 48, but the week for 38 of 48', 'Day 2. This is the first thing worth asking after setup'],
    ['Position', 'First workout 3 of 26, week 10 of 26', 'Under the sport, optional'],
    ['Goals', 'First workout 4 of 48, week 9 of 48', 'After the first workout'],
    ['Watch and Apple Health', 'Nothing to read on day one', 'When someone opens Sleep or Recovery'],
    ['Reminder', 'Doesn’t touch the plan', 'When they tap “Remind me on Wednesday”'],
    ['Account', 'Doesn’t touch the plan', 'Once there is something to save'],
    ['Look, gender', 'Doesn’t touch the plan', 'Look: in settings. Gender: nowhere'],
  ]),
  h('h2', {}, 'From the first opening to the first season'),
  table('Progressive personalization', ['When', 'What the athlete gets', 'The one thing ATHLE may ask', 'Why then'], [
    ['First opening', 'Their week with workouts that fit around it', 'The setup questions above', 'Without them there is no plan'],
    ['First plan', 'Why this workout, and a change to try', 'Nothing', 'They just answered enough'],
    ['First workout', 'One exercise at a time', 'Pain and illness', 'Safety, every time'],
    ['After it', '“Saved”, and when the next one is', 'How hard was it?', 'It sets the next workout. The goal question can follow'],
    ['First seven days', 'A plan that follows practice and games', 'Day 2: which part of the season?', 'It changed the week for 38 of 48'],
    ['First competition', 'A lighter day before, warm-up on the day', 'When it’s added: how important is it?', 'Only now does it matter'],
    ['First month', 'First lines about themselves, with the count behind each', 'Equipment, when they pick a workout that needs it', 'The answer is used at once'],
    ['A practice that keeps moving', 'The same week, already corrected', '“You’ve had practice on three of the last four Thursdays. Add it?”', 'Asked from their own entries, never changed silently'],
    ['First hundred days', 'What changed since the start', 'Those who said “new to it”: is that still right?', 'An old answer would keep the plan too light'],
    ['First season', 'A look back at the season', 'When does the next one start?', 'The old dates have run out'],
  ]),
  h('h2', {}, 'Rules for every later question'),
  ul('One at a time, and never on two days in a row unless it’s about safety.', 'It says what the answer changes.', '“Not now” costs nothing. After a second “not now” it moves to Me and stays there.', 'No list of open questions, no percentage, no “complete your profile”.', 'Nothing sensitive is guessed from other behavior. Someone who stops training isn’t asked whether they’re injured or sad.'),
  p('These are my proposals. The rebuilt app already has some of them, such as the season question on day 2 and the effort question after the first workout.'),
];

export const decide = (show) => [
  h('h1', {}, 'Keep the rebuilt setup. Make it answer while people fill it in.'),
  h('p', { class: 'lead-p' }, 'I expected one of the new concepts to win clearly. It didn’t. Replacing the setup now would cost weeks for a gain nobody has seen in an athlete.'),
  h('h2', {}, 'What I recommend, in this order'),
  ol([b('Show the workouts under the week while the week is being filled in. '), 'This is the moment ATHLE explains itself. It fits on the existing page and works in every concept.'], [b('Let people try a change on the first plan. '), '“What if the game is a day earlier?” The planner can already answer that. Nothing is kept until they say so.'], [b('Test the one page of sentences (D) against the rebuilt setup. '), 'If athletes do better with D, it becomes the setup, with “Or say it in one go” for those who like to write. If not, we keep what we have.']),
  p('From B, only the countdown should survive, for the moment someone adds a competition. Its first question delays everyone and four of its five doors then ask the same things.'),
  h('h2', {}, 'What to take out'),
  h('h3', {}, 'From the app people have today'),
  p('28 pages and about 1,400 words come before the plan, by Jacob’s count. These should leave setup:'),
  ul('Gender. The answer is never used.', 'The turning pictures, the picture pages and the counter to 100 %. They describe an app nobody has seen yet.', 'The tutorial before the first look at Home.', 'Account, watch, Apple Health, reminder and look. Each gets its own moment later.', 'Goals and season dates. Both come within the first two days.'),
  p('The rebuilt setup already does all of this.'),
  h('h3', {}, 'From the rebuilt Home'),
  ul('The day before a game: “Practice today” without a word about the game.', 'The day after a game: “Easy movement” twice, once as the main card. Rest should be allowed to be the plan.', 'Before the optional check-in: a card that stands in front of the workout. This one is a real trade. Without the check-in the planner doesn’t hear about a bad night, so it is Jacob’s decision.'),
  h('div', { class: 'shots' }, shot('home-tomorrow-now', 'Rule today', 'The day before a game.'), shot('home-tomorrow', 'Proposal'), shot('home-rest-now', 'Rule today', 'The day after a game.'), shot('home-rest', 'Proposal')),
  h('h2', {}, 'Try it with athletes'),
  p('Eight athletes, about 20 minutes each. Everyone uses the rebuilt setup and D with their own sport and week. Half start with one, half with the other. Each link opens the phone alone, without names or numbers:'),
  h('div', { class: 'set-row' }, [['r', 'First version'], ['d', 'Second version']].map(([k, n]) => h('button', { type: 'button', on: { click: () => { location.hash = `test-${k}`; location.reload(); } } }, n))),
  ol('Say: “Two versions of the same thing. Neither is finished, and I’d like to know where they get in your way. Use your own sport and week.” Don’t say which one is new or which one we like.', 'Don’t help for two minutes. Write down where they stop, go back or ask.', 'When they reach the plan, turn the phone over and ask: “What are you doing today, and why?”', 'Then: “Your coach moves the game. Show me.”', 'After both: “What is this app for? Tell me like you’d tell a teammate.” Ask last which one they’d keep, and why.', 'The numbers for each run are below the phone, under “For the person running the test”.'),
  p('Under 18, a parent says yes in writing first. Nothing typed into the prototype leaves the page.'),
  h('h3', {}, 'When we drop a concept'),
  p('Please fix these before the first athlete. Eight people can show a problem. They can’t prove a winner.'),
  table('Rejection criteria', ['Concept', 'We drop it if'], [
    ['D · One page', 'Three of eight don’t find how to change an answer, or fewer explain today’s plan than with the rebuilt setup'],
    ['A · Workouts under the week', 'Three of eight don’t notice them, or think they have to tap them'],
    ['Trying a change', 'Three of eight believe the change is already saved'],
    ['B · Problem first', 'Not tested as a setup. Ask before you show anything: “What would you want help with?” If most answers fit no door, the doors are wrong too'],
    ['C · Tell ATHLE', 'Anyone starts a workout from a misread week without noticing. One is enough'],
  ]),
  h('h2', {}, 'What nobody has checked yet'),
  ul('No athlete has used any of this. “90 seconds” is still a guess.', 'It ran in a browser at iPhone size, not on an iPhone. VoiceOver, one-handed use and haptics are untested.', 'German was checked by me, not by a native reader. The other five languages aren’t in the prototype.', 'The workouts come from the planner on Jacob’s combined branch, which still has open test failures.', 'Only one round of messages for C, all written by me.'),
  h('h2', {}, 'What is real in here'),
  ul('Real: every workout, length, reason and week, and what C understood about days, games and equipment. It is the app’s own Swift code, running in this page.', 'Rebuilt by hand: the look of the screens, and how C finds the sport and the experience in a message.', 'Proposal: concepts A to D and three of the Home moments. They are marked there.', 'Invented: all six athletes.'),
  h('h2', {}, 'Next step'),
  p('Build steps 1 and 2 in the app as soon as Jacob’s branch is settled, since they touch the same setup files. The test with athletes doesn’t have to wait for that.'),
  h('button', { type: 'button', class: 'link', on: { click: () => show('try') } }, 'Back to the prototypes'),
];
