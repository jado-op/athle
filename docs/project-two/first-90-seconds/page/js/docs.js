// The written half of the review: compare, journey, decide. Numbers come from numbers.js, never typed in here.
import { h } from './core.js';
import { N, SPEED, FIX } from './numbers.js';

const p = (...x) => h('p', {}, ...x), b = (x) => h('b', {}, x), ul = (...x) => h('ul', {}, x.map((i) => h('li', {}, i))), ol = (...x) => h('ol', {}, x.map((i) => h('li', {}, i)));
const cell = (x) => (Array.isArray(x) ? [x[0], h('small', {}, x[1])] : x);
const table = (name, head, rows, num) => h('div', { class: head.length < 3 ? 'scroll two' : 'scroll', tabindex: '0', role: 'region', 'aria-label': name }, h('table', {}, h('thead', {}, h('tr', {}, head.map((x, i) => h('th', { scope: 'col', class: num && i ? 'n' : '' }, x)))), h('tbody', {}, rows.map((r) => h('tr', {}, r.map((x, i) => (i ? h('td', { class: num ? 'n' : '' }, cell(x)) : h('th', { scope: 'row' }, cell(x)))))))));
const shot = (f, name, text) => h('figure', {}, h('img', { src: `media/${f}.webp`, alt: `${name}. ${text ?? ''}`, loading: 'lazy' }), h('figcaption', {}, b(name), text));
const film = (f, name, text) => h('figure', {}, h('video', { src: `media/${f}.mp4`, poster: `media/${f}.jpg`, controls: '', playsinline: '', muted: '', preload: 'none', 'aria-label': name }), h('figcaption', {}, b(name), text));
const row = (name, k, order) => [name, ...order.map((c) => N[c][k])], MAIN = ['R', 'D', 'E'], MAIN_N = ['Rebuilt setup', 'D · One page', 'E · Living week'], EARLY = ['A', 'B', 'C'], fix = (name, k) => [name, ...MAIN.map((c) => String(FIX[c][k]))];

export const compare = () => [
  h('h1', {}, 'The living week asks the same questions. The difference is that something answers.'),
  h('p', { class: 'lead-p' }, 'It is not faster than the rebuilt setup. It costs a few more taps and about a hundred more words until the plan. In return the athlete sees their own week from the first question on, can fix a wrong sport with 3 taps instead of 9, and finds the same week again on Home.'),
  h('h2', {}, 'Watch them'),
  p('Real runs with invented athletes. A light dot marks each tap.'),
  h('div', { class: 'shots films' }, film('E', 'E · A ski racer', 'Seventeen, trains in a gym, race in eleven days.'), film('E2', 'E · A beginner, in German', 'Fourteen, no equipment, practice today, small iPhone.'), film('R', 'Rebuilt setup', 'The same ski racer. Recreated here with its own wording.'), film('D2', 'D · One page of sentences', 'Basketball player, dumbbells at home.'), film('home', 'Home through different days', 'Ordinary day, 20 minutes only, game, rest, evening, safety.')),
  h('h2', {}, 'Counted'),
  p('Six invented athletes went through every version by script, in English and in German. The ranges show the difference between athletes, in English. Eight digits for the birthday come on top everywhere.'),
  table('Counted in the prototypes', ['', ...MAIN_N], [row('Questions answered', 'answers', MAIN), row('Pages up to the plan', 'pages', MAIN), row('Taps to the first real answer from the planner', 'first', MAIN), row('Words on screen until then', 'firstWords', MAIN), row('Taps to the plan page', 'plan', MAIN), row('Taps to the first saved set', 'set', MAIN), fix('Taps to fix a wrong sport from the plan page', 'sport'), fix('Taps to take out a wrong practice day', 'day'), fix('Closed halfway, opened again', 'returns')], true),
  h('h2', {}, 'Estimated'),
  p(`Nobody has been timed yet. These seconds assume someone reads every word (${SPEED.word} s each), and needs ${SPEED.tap} s a tap and ${SPEED.digit} s a digit.`),
  table('Estimated seconds', ['', ...MAIN_N], [row('Seconds to the first real answer', 'firstSec', MAIN), row('Seconds to having read the whole plan page', 'planSec', MAIN)], true),
  h('h2', {}, 'My judgment'),
  table('Judgment', ['', ...MAIN_N], [
    ['What you get while you answer', 'Nothing until the last page', 'Workouts under the sentences', 'Your week, then the workouts inside it'],
    ['Can explain why', 'Reasons on the plan page', 'Reasons on the plan page', 'Reasons inside the day they belong to'],
    ['Notices a wrong assumption', 'Only by reading the plan', 'Every answer is a sentence', 'Every day is a row, every other answer a chip above it'],
    ['What stays after setup', 'Nothing. Home looks different', 'Nothing. Home looks different', 'The same week, on Home'],
    ['Says what it does not know', 'No', 'Partly', 'Yes: “Not known yet”, and what the answer would change'],
    ['Where it feels slow', 'Seven pages before anything comes back', 'The page changes a lot under your eyes', 'The week page: a choice of what to add, then the days'],
    ['Biggest risk', 'Looks like a form', 'Too much on a small phone with large text', 'Athletes may not find that a day can be opened or drawn'],
    ['Work to build in the app', 'Built', 'Medium', 'Large: one new week view, used by setup, Home and trying a change'],
  ]),
  h('h2', {}, 'The living week, page by page'),
  h('div', { class: 'shots' }, shot('E-open', 'First page', 'The dots of the logo become the days.'), shot('E-week', 'The week', 'Tap the days or draw down them.'), shot('E-around', 'Two answers', 'The workouts land in the week.'), shot('E-plan', 'The first plan', 'The same week, now with ATHLE’s part.'), shot('E-whatif', 'Trying a change', 'The dashed edge means: nothing is saved.'), shot('E-home', 'Home', 'The week comes along.')),
  h('h2', {}, 'Under real conditions'),
  h('div', { class: 'shots' }, shot('Ebig-week', 'Large text'), shot('Esmall-plan', 'Small iPhone, German'), shot('Edark-plan', 'Dark'), shot('Elong-around', 'Longer words', 'Made longer on purpose, to find breaks.')),
  h('h2', {}, 'What E took from the others, and what it left'),
  table('Where the parts come from', ['From', 'Kept', 'Left out'], [
    ['A · Fast', 'Workouts appear while you answer', 'One page per question'],
    ['B · Problem first', 'The next competition is on the page from the start', 'Its first question. It delays everyone, and four of its five doors ask the same things'],
    ['C · Tell ATHLE', 'Saying the week in your own words, as a choice. What was read is drawn hollow until you confirm', 'Starting with an empty text field'],
    ['D · One page', 'Every answer stays in reach and can be changed without losing the place', 'Everything on one page'],
  ]),
  h('h3', {}, 'The earlier ideas in numbers'),
  table('Earlier concepts', ['', 'A · Fast', 'B · Problem first', 'C · Tell ATHLE'], [row('Taps to the first real answer', 'first', EARLY), row('Letters typed until then', 'typed', EARLY), row('Words until then', 'firstWords', EARLY), row('Taps to the plan', 'plan', EARLY)], true),
  p('C read eleven of twelve messages right. I wrote them myself, so real ones will do worse. The one mistake is corrected in the app’s own reader.'),
  h('h3', {}, 'The same in all of them'),
  p('Birthday, the age limit, the terms, the medical sentence, and two questions about pain and illness before the first workout. No version saves taps by leaving out safety. Before those answers are there, the week shows days, never a workout to do.'),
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
    ['Part of the season', 'First workout changed for 4 of 48, but the week for 38 of 48', 'Day 2. This is the first thing worth asking after setup'],
    ['Position', 'First workout 3 of 26, week 11 of 26', 'Under the sport, optional'],
    ['Goals', 'First workout 4 of 48, week 8 of 48', 'After the first workout'],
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
  h('h1', {}, 'The living week is our candidate. Athletes decide whether it replaces the setup.'),
  h('p', { class: 'lead-p' }, 'I recommend E over the rebuilt setup and over D, for what it explains, not for speed. Nobody but me has used it. Until athletes have, the rebuilt setup stays in the app.'),
  h('h2', {}, 'Try it with athletes'),
  p('Twelve athletes, about 25 minutes each. Everyone uses two of the three versions with their own sport and week, so nobody has to sit through three. Each pair comes in both orders, two athletes per order. Every version is seen by eight people, four of them first.'),
  p('Each link opens the phone alone, without names or numbers:'),
  h('div', { class: 'set-row' }, [['r', 'Version 1'], ['d', 'Version 2'], ['e', 'Version 3']].map(([k, n]) => h('button', { type: 'button', on: { click: () => { location.hash = `test-${k}`; location.reload(); } } }, n))),
  ol('Before anything: “What do you know about your training this week? Tell me.” Write it down word for word.', 'Then: “Two versions of the same thing. Neither is finished, and I’d like to know where they get in your way.” Don’t say which one we like.', 'Don’t help for two minutes. Write down where they stop, go back or ask.', 'At the plan, turn the phone over: “What are you doing today, and why? What happens the day before your next game?”', 'Take the phone, add a practice day they don’t have, and hand it back at the plan: “One thing in there is wrong. Find it and fix it.”', '“Your coach moves the game. Show me. Is that saved now?”', b('“What do you understand about your training now that you did not understand before opening ATHLE?”'), 'After both versions: “What is this app for? Tell me like you’d tell a teammate.” Ask last which one they’d keep, and why.'),
  p('Under 18, a parent says yes in writing first. Nothing typed into the prototype leaves the page.'),
  h('h3', {}, 'What decides'),
  p('Please fix this before the first athlete. Twelve people can show a problem. They can’t prove a winner.'),
  table('Decision rules', ['We look at', 'E replaces the setup if', 'E is dropped or changed if'], [
    ['Says what they do today and why, phone turned over', 'At least as many can as with the other version they used', 'Fewer can'],
    ['Finds and fixes the wrong day', 'Six of eight, without help', 'Three of eight can’t'],
    ['Knows whether a tried change is saved', 'Seven of eight', 'Two of eight are wrong'],
    ['The question in bold', 'They name something about their own week', 'They only describe the app'],
    ['Reaches the plan', 'Nobody gives up', 'Two give up or ask for help on the week page'],
    ['Believes they can train although something hurts', 'Nobody', 'One is enough, in any version'],
  ]),
  p('Which one they like better comes last and counts least. A pretty page is easy to like.'),
  h('h2', {}, 'What stays out of setup'),
  ul('Gender. The answer is never used.', 'Turning pictures and a counter to 100 %.', 'A tutorial before the first look at Home.', 'Account, watch, Apple Health, reminder and look. Each gets its own moment later.', 'Goals. Four of fifteen change nothing at all today, and two pairs do the same thing. Asking for them now would promise something the planner doesn’t do.'),
  h('h2', {}, 'Home'),
  p('Six flaws from the first round are corrected in the app’s code and wait for a review. Three things are still proposals:'),
  h('div', { class: 'shots' }, shot('home-tomorrow-now', 'Rule today', 'The day before a game.'), shot('home-tomorrow', 'Proposal', 'The game is the headline.'), shot('home-rest-now', 'Rule today', 'The day after a game.'), shot('home-rest', 'Proposal', 'Rest is the plan.')),
  p('The third is the check-in. Today it stands in front of the workout. The proposal shows the workout first and asks “Anything different this morning?” below it. The cost: on a silent day the planner doesn’t hear about a bad night. That needs both founders. New since then: while something hurts, later workouts say “Workout?” instead of a length, because each morning’s answer decides.'),
  h('h2', {}, 'What nobody has checked yet'),
  ul('No athlete has used any of this. “90 seconds” is still a guess.', 'It ran in a browser at iPhone size, not on an iPhone. VoiceOver, one-handed use and haptics are untested.', 'German was checked by me, not by a native reader. The other five languages aren’t in the prototype.'),
  h('h2', {}, 'What is real in here'),
  ul('Real: every workout, length, reason and week, and what was understood from a message. It is the app’s own Swift code, running in this page.', 'Rebuilt by hand: the look of the screens, and how sport and experience are found in a message.', 'Proposal: concepts A to E and three of the Home moments. They are marked there.', 'Invented: all seven athletes.'),
  h('button', { type: 'button', class: 'link', on: { click: () => show('try') } }, 'Back to the prototypes'),
];
