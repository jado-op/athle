// The page around the phone: sections, settings, and what a run cost the person using it.
import { h, set, t, engine, wake, missing } from './core.js';
import { D, phone, count, begin, go, draw, mount, resume, here, resetCount } from './phone.js';
import { CONCEPTS } from './flows.js';
import { MOMENTS, PEOPLE } from './moments.js';
import { H, moment } from './home.js';
import { hookPainting } from './living.js';
import { compare, journey, decide } from './docs.js';

const VIEWS = { try: 'Try it', home: 'Home, 18 moments', compare: 'Compare', journey: 'Journey', decide: 'Decide' };
const state = { view: 'try', concept: 'E', who: 'tom', fill: false };
const main = document.getElementById('main'), device = h('div', { class: 'device', role: 'group', 'aria-label': 'Phone' });
phone.go = go; mount(device); hookPainting(); phone.restart = () => restart();
const dress = () => { device.className = `device ${set.size === 'small' ? 'small' : ''} ${set.text === 'big' ? 'big' : ''} ${set.theme === 'dark' ? 'dark' : ''} ${set.motion === 'reduced' ? 'still-motion' : ''}`; device.lang = set.lang === 'de' ? 'de' : 'en'; };

function restart() {
  if (state.view === 'home') { Object.assign(H, { extra: null, try: null, safe: {}, away: false }); phone.trail = ['home']; resetCount(); draw('none'); return side(); }
  begin(state.concept, state.who, CONCEPTS[state.concept].first);
  if (state.fill) prefill();
  side();
}
/** Fills in an example athlete's answers, so a page can be looked at without typing. */
function prefill() { const { say, birth } = PEOPLE[state.who]; Object.assign(D, { practice: [], games: [], extras: [] }, structuredClone(say), { birth: set.lang === 'de' ? birth.slice(2, 4) + birth.slice(0, 2) + birth.slice(4) : birth }); D.weekSure = true; if (state.concept === 'E') { D.days = {}; D.later = []; for (let n = 0; n < 7; n++) if (say.practice.includes(((2 + n) % 7) + 1)) D.days[n] = { practice: 'weekly' }; for (const g of say.games) if (g > 6) D.later.push(g); else D.days[g] = { ...D.days[g], game: say.weekly ? 'weekly' : 'once' }; } draw('none'); }

const group = (name, options, get, put) => [h('h2', {}, name), h('div', { class: 'set-row', role: 'group', 'aria-label': name }, options.map(([k, n]) => h('button', { type: 'button', 'aria-pressed': String(get() === k), 'data-set': k, on: { click: () => { put(k); dress(); draw('none'); side(); } } }, n)))];
const left = h('div', { class: 'side', id: 'left' }), right = h('div', { class: 'side', id: 'right' });
const ABOUT = {
  E: 'One week from the first page into Home. Tap or draw your days, see where training fits, try a change before it counts.',
  R: 'For comparison: the seven pages of the rebuilt setup, recreated here with its own wording.',
  A: 'One question a page, only what the first plan needs. The plan appears under the week while the week is being filled in.',
  B: 'Starts with the reason someone opened the app. Each of the five doors asks only what it needs.',
  C: 'One message in their own words. ATHLE shows what it understood and asks for what is missing.',
  D: 'One page of plain sentences. Tap any of them to change it. The answer stays within reach of the thumb.',
};
/** On a narrow screen the list of concepts or moments sits below the phone, so this menu stands above it. */
const quick = h('select', { class: 'quick', 'aria-label': 'Choose what the phone shows', on: { change: () => { if (state.view === 'home') { H.key = quick.value; H.idea = true; } else state.concept = quick.value; restart(); } } });
function side() {
  const home = state.view === 'home'; quick.replaceChildren(...(home ? MOMENTS.map((x) => [x[0], x[1]]) : ['E', 'D', 'A', 'B', 'C', 'R'].map((k) => [k, `${k} · ${CONCEPTS[k].name}`])).map(([v, n]) => h('option', { value: v }, n))); quick.value = home ? H.key : state.concept;
  const settings = [group('Phone', [['normal', 'iPhone'], ['small', 'Small iPhone']], () => set.size, (v) => (set.size = v)), group('Text', [['normal', 'Standard'], ['big', 'Large']], () => set.text, (v) => (set.text = v)),
    group('Look', [['light', 'Light'], ['dark', 'Dark']], () => set.theme, (v) => (set.theme = v)), group('Language', [['en', 'English'], ['de', 'Deutsch'], ['long', 'Longer words (test)']], () => set.lang, (v) => { set.lang = v; if (D.birth) prefillBirth(); }),
    group('Motion', [['full', 'Full'], ['reduced', 'Reduced']], () => set.motion, (v) => (set.motion = v))];
  if (state.view === 'try') {
    left.replaceChildren(...[h('h1', {}, 'Five ways into ATHLE'), h('p', { class: 'quiet' }, 'Every workout, week and reason comes from the app’s own planner, running in this page. The athletes are invented.'),
      h('div', { class: 'pick' }, ['E', 'D', 'A', 'B', 'C', 'R'].map((k) => h('button', { type: 'button', 'aria-pressed': String(state.concept === k), 'data-concept': k, on: { click: () => { state.concept = k; restart(); } } }, `${k} · ${CONCEPTS[k].name}`, h('small', {}, ABOUT[k])))),
      h('h2', {}, 'Start with'), h('div', { class: 'set-row' }, [[false, 'Empty, answer it yourself'], [true, 'An example athlete']].map(([v, n]) => h('button', { type: 'button', 'aria-pressed': String(state.fill === v), 'data-fill': String(v), on: { click: () => { state.fill = v; restart(); } } }, n))),
      state.fill && h('div', { class: 'pick' }, Object.entries(PEOPLE).filter(([, p]) => p.tell).map(([k, p]) => h('button', { type: 'button', 'aria-pressed': String(state.who === k), 'data-who': k, on: { click: () => { state.who = k; restart(); } } }, p.name, h('small', {}, p.about))))].flat().filter(Boolean));
    right.replaceChildren(...[h('h2', {}, 'This run'), h('dl', { class: 'facts', id: 'facts' }), h('p', { class: 'quiet', id: 'engine', role: 'status' }), h('button', { type: 'button', class: 'link', on: { click: restart } }, 'Start over'), settings].flat(9)); facts();
  } else {
    const m = moment();
    left.replaceChildren(h('h1', {}, 'Home in 18 moments'), h('p', { class: 'quiet' }, 'Card, list and change rows are what the rebuilt app’s rules answer. Proposals are marked.'), h('div', { class: 'pick moments' }, MOMENTS.map((x) => h('button', { type: 'button', 'aria-pressed': String(H.key === x[0]), 'data-moment': x[0], on: { click: () => { H.key = x[0]; H.day = null; H.idea = true; restart(); } } }, x[1], h('small', {}, PEOPLE[x[2]].name)))));
    const note = ['Most important', 'Main action', 'Visible at once', 'One tap away', 'Gone', 'New since last time'];
    right.replaceChildren(...[h('h2', {}, m[1]), h('span', { class: 'tag ' + (H.idea ? 'idea' : 'real') }, H.idea ? 'Proposal' : 'Rebuilt app’s own rule'),
      h('div', { class: 'set-row' }, [[true, 'Proposal'], [false, 'Rule today']].map(([v, n]) => h('button', { type: 'button', 'aria-pressed': String(H.idea === v), 'data-idea': String(v), on: { click: () => { H.idea = v; restart(); } } }, n))), h('p', { class: 'quiet' }, WHY[m[0]] ?? WHY.week),
      h('dl', { class: 'facts' }, m[4].map((x, i) => [h('dt', {}, note[i]), h('dd', {}, x)])), h('p', { class: 'quiet', id: 'engine', role: 'status' }), settings].flat(9).filter(Boolean)); facts();
  }
}
const prefillBirth = () => { D.birth = D.birth.slice(2, 4) + D.birth.slice(0, 2) + D.birth.slice(4); };
const WHY = { week: 'The card and the list are the rebuilt app’s rules. The proposal adds the week: it stands on Home every day, and a change is tried on it before it counts.', before: 'Today the check-in card stands in front of the workout. Here the workout stays, and only a difference is asked for. Pain and illness are still asked before Start. The cost: on a silent day the planner does not know about a bad night. That trade is an open decision (N24).', tomorrow: 'On a practice day the rebuilt Home’s card says “Practice today”; the game stands further down under “Next”. Here the card says it, because it is the reason why today is easy.', rest: 'The day after a game the rebuilt Home offered “Easy movement” twice, with different lengths. That is corrected in the app. The proposal goes one step further: rest is the plan, and easy movement stays one tap away.' };
/** The phone alone, for trying it with athletes: no names of concepts, no numbers in sight. Opened with #test-a … #test-r. */
function test(c) {
  document.body.classList.add('testing'); state.concept = c; state.fill = false;
  right.replaceChildren(h('details', {}, h('summary', {}, 'For the person running the test'), h('p', { class: 'quiet' }, 'Nothing leaves this page. “Start over” clears everything.'), h('dl', { class: 'facts', id: 'facts' }), h('p', { class: 'quiet', id: 'engine', role: 'status' }),
    h('div', { class: 'set-row' }, h('button', { type: 'button', on: { click: () => { begin(c, null, CONCEPTS[c].first); facts(); scrollTo(0, 0); } } }, 'Start over'), ...[['en', 'English'], ['de', 'Deutsch']].map(([k, n]) => h('button', { type: 'button', on: { click: () => { set.lang = k; dress(); begin(c, null, CONCEPTS[c].first); facts(); } } }, n)), h('button', { type: 'button', on: { click: () => { location.hash = ''; location.reload(); } } }, 'Leave the test'))));
  main.replaceChildren(h('div', { class: 'stage' }, device, right)); dress(); begin(c, null, CONCEPTS[c].first); facts(); wake().catch(() => {});
}
function facts() {
  const el = document.getElementById('facts'), e = document.getElementById('engine'), sec = (a) => (a == null ? '–' : `${Math.round((a - count.startedAt) / 1000)} s`);
  if (el) el.replaceChildren(...[['First real result', count.valueAt != null ? `${sec(count.valueAt)}, page ${count.valuePage}` : 'not yet'], ['Pages', count.pages], ['Taps', count.taps], ['Digits typed', count.keys], ['Answers given', count.answers], ['Words shown', count.words], ['First set', count.setAt != null ? sec(count.setAt) : 'not yet']].flatMap(([a, b]) => [h('dt', {}, a), h('dd', {}, String(b))]));
  if (e) e.textContent = 'Experimental, invented athletes only. ' + (engine.release ? `Withdrawals checked ${engine.releaseReadAt?.slice(0, 10)}: ${engine.release.quarantinedItems.length || 'none'}. ` : 'Withdrawals not checked. ') + (engine.state === 'loading' ? `Planner loading: ${(engine.got / 1e6).toFixed(1)} of ${(engine.size / 1e6).toFixed(1)} MB. Recorded answers already work.` : engine.state === 'ready' ? 'Planner running in this page. Any answer works.' : engine.state === 'failed' ? `Planner not loaded (${engine.error}). Recorded answers still work, only for exactly the same answers.` : '');
}
phone.hooks.add(() => requestAnimationFrame(facts)); engine.watchers.add(facts); setInterval(() => count.startedAt && !count.setAt && facts(), 1000);

function show(v) {
  state.view = v; document.querySelector('.nav').replaceChildren(...Object.entries(VIEWS).map(([k, n]) => h('button', { type: 'button', 'aria-current': k === v ? 'page' : null, 'data-view': k, on: { click: () => { show(k); scrollTo(0, 0); } } }, n)));
  if (v === 'try' || v === 'home') { main.replaceChildren(h('div', { class: 'stage' }, left, quick, device, right)); dress(); restart(); wake().catch(() => {}); }
  else main.replaceChildren(h('article', { class: 'doc' }, { compare, journey, decide }[v]((k) => { show(k); scrollTo(0, 0); })));
}
Object.assign(window, { athle: { state, set, show, restart, side, dress, D, H, count, engine, missing, phone, draw } });
const only = /^#test-([a-er])$/.exec(location.hash)?.[1]?.toUpperCase();
if (only) test(only); else show(['try', 'home', 'compare', 'journey', 'decide'].includes(location.hash.slice(1)) ? location.hash.slice(1) : 'try');
if (!only && state.view === 'try' && !location.hash && resume()) { state.concept = D.concept ?? state.concept; side(); }
// On a computer the birthday can be typed, too: a digit presses the matching key on the phone.
addEventListener('keydown', (e) => {
  if (e.metaKey || e.ctrlKey || e.altKey || e.target.closest?.('input, textarea, select')) return;
  const key = /^\d$/.test(e.key) ? `key${e.key}` : e.key === 'Backspace' ? 'keydel' : null, button = key && device.querySelector(`.page:not(.leaving) .keys [data-k="${key}"]`);
  if (button) { e.preventDefault(); button.click(); }
});
