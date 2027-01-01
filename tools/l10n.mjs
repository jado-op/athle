#!/usr/bin/env node
// The app's languages (owner, 2026-12-11). See app/Shared/Sources/Localization.swift for how lookup works.
//
//   node tools/l10n.mjs extract   collect every user-facing English sentence from the Swift sources → l10n/en.json
//                                 (and l10n/needs-tr.txt: interpolated sentences not yet written as tr("…"))
//   node tools/l10n.mjs check     fails when a tr() sentence is missing from l10n/en.json, or when a UI text uses a word the
//                                 word list (tools/l10n-words.json) forbids; the known offenders are in its baseline
//   node tools/l10n.mjs status    per language: how many keys are translated, how many words are still open
//   node tools/l10n.mjs build     l10n/<lang>.json → app/<Target>/Resources/<lang>.lproj/Localizable.strings
//   node tools/l10n.mjs todo <lang> [n]   the next n open keys for a language (JSON, for translating in batches)
//   node tools/l10n.mjs batches <lang> <ui|content> <dir> [words]   open texts as numbered batch files to translate
//   node tools/l10n.mjs merge <lang> <ui|content> <dir>             read the translated .out.json files back
// extract also writes l10n/content-en.json: every shown text in the content JSON (lessons, guides, sports, exercise
// packs), translated in l10n/<lang>.content.json and built into the app's <lang>.lproj/Content.strings.
//
// l10n/<lang>.json is { "English key": "translation" }. A missing key falls back to English in the app.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = path.resolve(path.dirname(new URL(import.meta.url).pathname), '..');
const DIR = path.join(ROOT, 'l10n');
const LANGS = ['de', 'es', 'fr', 'pt-BR', 'it', 'ja'];
const SOURCES = ['app/Shared/Sources', 'app/ATHLE/Sources', 'app/ATHLEWatch/Sources', 'app/ATHLEWidget/Sources', 'app/ATHLEWatchWidget/Sources'];
// Targets whose bundle gets the .strings (Shared/Sources is compiled into each).
const TARGETS = ['app/ATHLE/Resources', 'app/ATHLEWatch/Resources', 'app/ATHLEWidget/Resources', 'app/ATHLEWatchWidget/Resources'];
// Word lists the parsers read (never shown), and Siri phrases (App Intents localize those themselves).
const SKIP_FILES = /(TellParser|TellGuard|TellLasting|TellSpelling|TellWeekdays|TellLexicon|TellLexiconBundled|TellModelReader|WorkoutVoice|ScheduleClassifier|AppShortcuts|Localization)\.swift$/;
// Intent titles and descriptions are looked up by iOS in Localizable.strings: extract them, but never wrap the Siri
// phrases ("\(.applicationName)" stays; their translations live in <lang>.lproj/AppShortcuts.strings, written by hand).
const SKIP_EXTRACT = /(TellParser|TellGuard|TellLasting|TellSpelling|TellWeekdays|TellLexicon|TellLexiconBundled|TellModelReader|WorkoutVoice|ScheduleClassifier|SampleCalendars|Localization)\.swift$/;

function swiftFiles(dir) {
  const abs = path.join(ROOT, dir);
  if (!fs.existsSync(abs)) return [];
  const out = [];
  for (const entry of fs.readdirSync(abs, { withFileTypes: true })) {
    const p = path.join(abs, entry.name);
    if (entry.isDirectory()) out.push(...swiftFiles(path.relative(ROOT, p)));
    else if (entry.name.endsWith('.swift')) out.push(p);
  }
  return out;
}

// A small Swift lexer: yields every string literal with its parts (text and interpolations), skipping comments.
// A literal inside another one's \(…) comes with `inside` = the literal around it.
function* literals(src, from = 0, to = src.length, inside = null) {
  let i = from;
  const n = to;
  while (i < n) {
    const c = src[i];
    if (c === '/' && src[i + 1] === '/') { while (i < n && src[i] !== '\n') i++; continue; }
    if (c === '/' && src[i + 1] === '*') { const e = src.indexOf('*/', i + 2); i = e < 0 ? n : e + 2; continue; }
    if (c === '"') {
      const start = i;
      const multi = src.startsWith('"""', i);
      const res = readString(src, i, multi);
      i = res.end;
      const lit = { start, parts: res.parts, multi, inside };
      yield lit;
      for (const p of res.parts) if (p.expr !== undefined) yield* literals(src, p.at, p.at + p.expr.length, lit);
      continue;
    }
    i++;
  }
}

function readString(src, i, multi) {
  const parts = [];
  let text = '';
  i += multi ? 3 : 1;
  const n = src.length;
  while (i < n) {
    const c = src[i];
    if (multi ? src.startsWith('"""', i) : c === '"') { i += multi ? 3 : 1; break; }
    if (!multi && c === '\n') break;
    if (c === '\\') {
      const d = src[i + 1];
      if (d === '(') {
        // interpolation: balance parentheses, skipping nested strings
        let depth = 1; let j = i + 2;
        while (j < n && depth > 0) {
          if (src[j] === '"') { j = readString(src, j, src.startsWith('"""', j)).end; continue; }
          if (src[j] === '(') depth++;
          else if (src[j] === ')') depth--;
          j++;
        }
        parts.push({ text }); text = '';
        parts.push({ expr: src.slice(i + 2, j - 1), at: i + 2 });
        i = j;
        continue;
      }
      const map = { n: '\n', t: '\t', '"': '"', '\\': '\\', "'": "'", '0': '\0' };
      if (d === 'u' && src[i + 2] === '{') {
        const e = src.indexOf('}', i);
        text += String.fromCodePoint(parseInt(src.slice(i + 3, e), 16));
        i = e + 1;
        continue;
      }
      text += map[d] ?? d;
      i += 2;
      continue;
    }
    text += c;
    i++;
  }
  parts.push({ text });
  return { parts: parts.filter((p) => p.expr !== undefined || p.text !== ''), end: i };
}

// What the code around a literal says it is for.
const CODE_CONTEXT = /(forKey|forResource|named|systemName|systemImageName|systemImage|imageName|identifier|\bkind|\bkey|\bid|\bslug|suiteName|withExtension|ofType|keyPath|entityName|accessibilityIdentifier|scheme|\bpath|\burl|URL|\broute|\bhost|queryItem|Logger|subsystem|category|\bprint|fatalError|precondition|assert|assertionFailure|NSLog|debugPrint|os_log|\blog|Notification\.Name|UTType|forHTTPHeaderField|httpMethod|\bformat|dateFormat|regex|Regex|\bpattern|range\(of|hasPrefix|hasSuffix|contains|replacingOccurrences|components|split|lowercased\(\) ==|== |!= |case )\s*[:(]?\s*$/;

// Never on screen: words the app only searches or compares with, and names of settings.
const NOT_SHOWN = new Set(['.backupDictionaries', 'LivingWeekEnabled', 'ATHLE', 'AppleLanguages', 'MdY', 'ui.laterAsk.', 'Search words: ', 'coach mode', 'dark mode',
  'development goals', 'did a workout today:', 'exercise library', 'fit my day', 'lifting experience', 'my data', 'parent summary',
  'practice days', 'practice schedule', 'safety center', 'smart timing', 'start over', 'stop sharing', 'training experience',
  'weight units', 'winter icon', 'your week', 'course à pied', 'ランニング', '走る',
  'From your ', 'Aus deinem ', 'De tu ', 'De ton ', 'Do seu ', 'Dal tuo ']);

/** Line of a position, without counting from the top for every text. */
function lineCounter(src) {
  let at = 0; let line = 1;
  return (pos) => {
    if (pos < at) { at = 0; line = 1; }
    for (let e = src.indexOf('\n', at); e >= 0 && e < pos; e = src.indexOf('\n', at)) { line++; at = e + 1; }
    return line;
  };
}

function looksHuman(s) {
  const t = s.trim();
  if (t.length < 2) return false;
  if (!/\p{L}/u.test(t)) return false;
  if (/^https?:|^mailto:|^tel:|^athle:|^athleteos:|^aos:|^[a-z]+:\/\//.test(t)) return false;
  if (/^[a-z0-9_.\-\/:+#]+$/.test(t)) return false;            // keys, slugs, symbols, paths
  if (/^[A-Z0-9_]+$/.test(t) && t.includes('_')) return false;   // REASON_CODES
  if (/^[a-z]+[A-Z][A-Za-z0-9]*$/.test(t)) return false;         // camelCase
  if (/^[A-Za-z0-9]+(\.[A-Za-z0-9]+)+$/.test(t)) return false;   // dotted names
  if (/^%[@dlfs.0-9]+$/.test(t)) return false;
  if (/^#[0-9A-F]{3,8}$/i.test(t) || /^(?=.*\d)[0-9A-F]{3,8}$/i.test(t)) return false; // colours: a leading # or a digit
  if (/^[\p{Ll}\s'-]+$/u.test(t) && /[äöüß]/.test(t)) return false;   // German parser words
  if (/^\s*[{[<]/.test(t)) return false;                         // JSON, HTML
  if (/^[MLCQZHVmlcqzhv0-9 .,\-]+$/.test(t) && /\d/.test(t)) return false;  // SVG path data
  if (/\\[bdswBDSW]|\(\?[:=!<]|\[[^\]]*-[^\]]*\]|\|.*\|/.test(t)) return false; // regular expressions
  if (/^[dMyHhmsaEL .:,'\/-]+$/.test(t) && /[dMyHhm]/.test(t) && !/\s[a-z]{3,}/.test(t) && !/^[A-Z][a-z]/.test(t)) return false; // date formats (a capitalised word is a word)
  if (/^[A-Z0-9]{1,12}$/.test(t) && t.length <= 12 && !/^(OK|ACL|MCL|HRV|BPM|RPE|PR|PRS)$/.test(t)) return false; // codes, enums
  return true;
}

// B248: the plain words a ternary or `??` inside an interpolation chooses between: `cond ? "day" : "days"`. Format
// strings, code arguments and anything with a symbol stay out.
function branchWords(expr) {
  const out = [];
  for (const lit of literals(expr)) {
    if (lit.parts.some((p) => p.expr !== undefined)) continue;
    const text = lit.parts.map((p) => p.text).join('');
    const before = expr.slice(Math.max(0, lit.start - 4), lit.start);
    if (!/[?:]\s*$|\?\?\s*$/.test(before)) continue;
    if (!/^[A-Za-z][A-Za-z' -]{1,40}$/.test(text)) continue;
    if (CODE_CONTEXT.test(expr.slice(0, lit.start).replace(/[?:]\s*$/, ''))) continue;
    out.push(text);
  }
  return out;
}

// Where a literal is always shown, however short it is (also as one side of `x ? "a" : "b"`).
const SHOWN = /(\bText\(|\bButton\(|\bChip\(|\bunit:|\blabel:|\bcaption:|\btrailing:|\.soft\(|\.strong\(|\baccessibilityLabel\(|\baccessibilityHint\()\s*([^"\n]{0,30}\?\s*("[^"\n]*"\s*:\s*)?)?$/;
// Words the engine hands into sentences as values: qualities, body parts, days, units.
const SAID_WORDS = new Set(['power', 'strength', 'balance', 'acceleration', 'mobility', 'gym', 'rest', 'legs', 'core', 'chest', 'back',
  'shoulders', 'arms', 'glutes', 'quads', 'hamstrings', 'calves', 'today', 'yesterday', 'tomorrow', 'reps', 'seconds', 'contacts',
  'steps', 'floors', 'knee', 'ankle', 'hip', 'shoulder', 'elbow', 'wrist', 'neck', 'sprinting', 'conditioning', 'jumping',
  'games', 'sleep', 'recovery', 'workout', 'workouts', 'min', 'sec', 'day', 'days', 'week', 'weeks', 'month', 'months', 'year', 'years', 'night', 'nights', 'practice', 'practices']);

// Every text the app shows, with where it first stands. `needsTr` collects sentences not written as tr("…") yet,
// `pieces` words put into a sentence from inside its \(…) that no translator ever sees (a whole sentence each way is right).
export function uiKeys(needsTr = new Map(), pieces = new Map()) {
  const keys = new Map();      // key -> first file:line
  for (const dir of SOURCES) {
    for (const file of swiftFiles(dir)) {
      if (SKIP_EXTRACT.test(file)) continue;
      const src = fs.readFileSync(file, 'utf8');
      const rel = path.relative(ROOT, file);
      const lineOf = lineCounter(src);
      // A sport's competition words are said four ways: "race", "races", "Race day", "Races" (`SportLanguage.events`, `Event`).
      if (file.endsWith('SportLanguage.swift')) {
        for (const m of src.matchAll(/\bevent: "([a-z]+)"(?:, events: "([a-z]+)")?/g)) {
          for (const word of [m[1], m[2] ?? `${m[1]}s`]) {
            for (const said of [word, word[0].toUpperCase() + word.slice(1)]) {
              if (!keys.has(said)) keys.set(said, `${rel}:${src.slice(0, m.index).split('\n').length}`);
            }
          }
        }
      }
      for (const lit of literals(src)) {
        const before = src.slice(Math.max(0, lit.start - 90), lit.start);
        const lineNo = lineOf(lit.start);
        const isTr = /\btr\(\s*$/.test(before);
        const hasExpr = lit.parts.some((p) => p.expr !== undefined);
        if (lit.inside && !isTr && !/AppLanguage\.t\([^)]*$/.test(before)) {
          const words = lit.parts.map((p) => (p.expr !== undefined ? '%@' : p.text)).join('');
          const around = src.slice(Math.max(0, lit.inside.start - 90), lit.inside.start);
          // "…\(done ? " · done" : "")" or "\(name ?? "your sport")", in a sentence that is shown.
          if (/\p{L}{2}/u.test(words.replace(/%@/g, '')) && /(\?|:|\{)\s*$/.test(before) && (/\btr\(\s*$/.test(around) || SHOWN.test(around))
            && !/(of|with|separator|key|forKey|format):\s*$/.test(before)) pieces.set(words, `${rel}:${lineNo}`);
          continue;
        }
        if (isTr || hasExpr) {
          const key = lit.parts.map((p) => (p.expr !== undefined ? '%@' : p.text.replace(/%/g, '%%'))).join('');
          const english = lit.parts.map((p) => p.text ?? '').join('');
          // B247: inside tr() any text with a letter is a key ("3 days"); only a bare interpolation is checked.
          if (isTr ? !/\p{L}/u.test(english.replace(/%@/g, '')) : !looksHuman(english.replace(/%@/g, ''))) continue;
          // B248: words chosen inside a sentence ("\(n == 1 ? "day" : "days")") are keys of their own.
          for (const p of lit.parts) if (p.expr !== undefined) for (const inner of branchWords(p.expr)) if (!keys.has(inner)) keys.set(inner, `${rel}:${lineNo}`);
          if (isTr) { if (!keys.has(key)) keys.set(key, `${rel}:${lineNo}`); }
          else if (!CODE_CONTEXT.test(before)) needsTr.set(key, `${rel}:${lineNo}`);
          // The literal parts of an interpolation can be shown alone too ("Ready " + day): not keys.
          continue;
        }
        const text = lit.parts.map((p) => p.text).join('');
        if (NOT_SHOWN.has(text)) continue;
        const asked = /AppLanguage\.t\([^)]*$/.test(before) && !/[=!]=\s*$/.test(before);   // looked up on purpose: always a key
        // A sport's own words ("race", "raced", "training") go into sentences as values: they need keys too.
        const sportWord = /(SportLanguage|MuscleTraining)\.swift$/.test(file) && /^[A-Za-z][A-Za-z &'’]*$/.test(text)
          && !/^\s*:/.test(src.slice(readString(src, lit.start, false).end, readString(src, lit.start, false).end + 3));
        // One lowercase word ("load", "min", "knee") looks like code, unless it stands where the app shows it.
        const shownWord = /^[a-z][a-z' -]*$/.test(text) && (SHOWN.test(before) || SAID_WORDS.has(text));
        // B255: a literal handed straight to Text(, Button(, Label(, title:, label: or unit: is on screen ("Add", "Easy").
        const direct = /\b(?:Text|Button|Label|Toggle|navigationTitle|accessibilityLabel)\(\s*$|\b(?:title|label|unit)\s*:\s*$/.test(before) && /\p{L}/u.test(text) && !/^[a-z0-9_.\-\/:+#]+$/.test(text.trim());
        if (!asked && !sportWord && !shownWord && !direct && (!looksHuman(text) || CODE_CONTEXT.test(before))) continue;
        if (!keys.has(text)) keys.set(text, `${rel}:${lineNo}`);
      }
    }
  }
  return keys;
}

function extract() {
  const needsTr = new Map();
  const keys = uiKeys(needsTr);
  fs.mkdirSync(DIR, { recursive: true });
  const sorted = Object.fromEntries([...keys.keys()].sort().map((k) => [k, keys.get(k)]));
  fs.writeFileSync(path.join(DIR, 'en.json'), JSON.stringify(sorted, null, 1) + '\n');
  fs.writeFileSync(path.join(DIR, 'needs-tr.txt'), [...needsTr.entries()].sort((a, b) => a[1].localeCompare(b[1])).map(([k, w]) => `${w}\t${k}`).join('\n') + '\n');
  const words = [...keys.keys()].reduce((s, k) => s + k.split(/\s+/).length, 0);
  console.log(`${keys.size} keys, ${words} words → l10n/en.json; ${needsTr.size} interpolated sentences to convert → l10n/needs-tr.txt`);
  extractContent(new Set(keys.keys()));
}

// ---- Content (Campus, briefings, guides, sports, exercise packs): JSON in English, translated by ContentL10n.swift ----

// Same lists and rule as ContentL10n in app/Shared/Sources/ContentLocalization.swift — keep both alike.
const CODE_KEYS = new Set([
  'id', 'slug', 'slugs', 'baseSlug', 'startPose', 'endPose', 'url', 'tags', 'group', 'sourceIDs', 'sourceLocator', 'doi',
  'visualID', 'exercises', 'pmid', 'related', 'equipment', 'secondary', 'primary', 'progressions', 'regressions',
  'substitutes', 'commonLoadAreas', 'pattern', 'quality', 'qualities', 'kind', 'type', 'role', 'prop', 'metric',
  'forbiddenInterpretations', 'insight', 'key', 'stage', 'season', 'modality', 'editorialStatus', 'verdict', 'topic',
  'contactLevel', 'unilateralPosePattern', 'unilateralStabilityQuality', 'evidenceClass', 'class', 'regions', 'energy',
  'constraintAxes', 'axis', 'totalParticipantsMissing', 'route', 'personalRoute', 'sensitivity', 'next', 'scale', 'side', 'chartType',
  'surface', 'subcategory', 'legacyID', 'governing', 'reviewState', 'intervalMissing', 'supervisionLevel', 'sport',
  'position', 'positions_slugs', 'authors', 'journal', 'event', 'events', 'defaultFamily', 'sportFamilies', 'merged',
  'changeSummary', 'contentVersion', 'checked', 'claimIDs', 'claimID', 'lessonID', 'lessonIDs', 'replaces', 'venue',
  'variant', 'muscles', 'qualityProfile', 'format', 'formats', 'icon', 'symbol', 'color', 'tone', 'answerKey', 'restricted', 'revoked', 'heldConcepts', 'requires',
]);
const SKIPPED_SUBTREES = new Set(['sources', 'graph', 'learningEvidence']);

function translatable(key, value) {
  if (key != null && CODE_KEYS.has(key)) return false;
  const t = value.trim();
  if ([...t].length < 2 || !/\p{L}/u.test(t)) return false;
  if (/^https?:\/\//.test(t) || t.startsWith('10.')) return false;
  if (/^\d{4}-\d{2}-\d{2}T[\d:.]+Z?$/.test(t)) return false; // build timestamps
  if (/^[a-z0-9]+([-_./][a-z0-9]+)*$/.test(t) && /[-_./]/.test(t)) return false;
  if (/^[A-Z0-9_]{1,12}$/.test(t) && /[0-9_]/.test(t)) return false;
  return true;
}

// Every content JSON the app decodes: the generated Swift payloads and the exercise packs the server serves.
const CONTENT_SWIFT = ['CampusPackContent', 'AcademyContent', 'SportGuides', 'AllSports'];
const PACK_DIR = 'content/dist';
const PACK_SKIP = new Set(['manifest.json', 'animations.json', 'tell-lexicon.json']);

export function contentSources(root = ROOT) {
  const out = [];
  for (const name of CONTENT_SWIFT) {
    const src = fs.readFileSync(path.join(root, 'app/Shared/Sources/Generated', `${name}.swift`), 'utf8');
    const m = name === 'CampusPackContent'
      ? src.match(/\bcampusPackJSON\s*=\s*#"""\r?\n([\s\S]*?)\r?\n"""#/)
      : src.match(/#"""\n([\s\S]*?)\n"""#/);
    const payload = m && JSON.parse(m[1]);
    if (name === 'CampusPackContent' && !payload?.lessons?.length) {
      throw new Error('Campus lesson payload missing. Refusing to overwrite translations.');
    }
    if (payload) out.push([name, payload]);
  }
  const dir = path.join(root, PACK_DIR);
  for (const f of fs.readdirSync(dir).sort()) {
    if (!f.endsWith('.json') || PACK_SKIP.has(f)) continue;
    try { out.push([f, JSON.parse(fs.readFileSync(path.join(dir, f), 'utf8'))]); } catch { /* not a pack */ }
  }
  return out;
}

function extractContent(uiKeys) {
  const found = new Map();
  const walk = (v, key, where) => {
    if (typeof v === 'string') { if (translatable(key, v) && !found.has(v)) found.set(v, where); }
    else if (Array.isArray(v)) v.forEach((x) => walk(x, key, where));
    else if (v && typeof v === 'object') for (const [k, x] of Object.entries(v)) if (!SKIPPED_SUBTREES.has(k)) walk(x, k, where);
  };
  for (const [name, json] of contentSources()) walk(json, null, name);
  const sorted = Object.fromEntries([...found.keys()].sort().map((k) => [k, found.get(k)]));
  fs.writeFileSync(path.join(DIR, 'content-en.json'), JSON.stringify(sorted, null, 1) + '\n');
  const words = [...found.keys()].filter((k) => !uiKeys.has(k)).reduce((s, k) => s + k.split(/\s+/).length, 0);
  console.log(`${found.size} content texts (${words} words not already UI keys) → l10n/content-en.json`);
}

// {event}, {sleepGap} … must survive translation.
const tokens = (s) => (s.match(/\{[A-Za-z]+\}/g) || []).sort().join(',');

// Wrap every interpolated user-facing sentence in tr(…) so its key keeps %@ for each value. Skips literals whose
// values aren't plain (an Image, a format: or specifier: label) — those stay as they are for a hand look.
function wrap() {
  let total = 0;
  for (const dir of SOURCES) {
    for (const file of swiftFiles(dir)) {
      if (SKIP_FILES.test(file)) continue;
      const src = fs.readFileSync(file, 'utf8');
      const edits = [];
      for (const lit of literals(src)) {
        if (lit.multi) continue;
        const before = src.slice(Math.max(0, lit.start - 90), lit.start);
        if (/\btr\(\s*$/.test(before) || CODE_CONTEXT.test(before)) continue;
        if (/(#Preview|@available|\.init\(|Image\(\s*$)/.test(before)) continue;
        const exprs = lit.parts.filter((p) => p.expr !== undefined).map((p) => p.expr);
        if (!exprs.length) continue;
        if (exprs.some((e) => /Image\(|Text\(|format:|specifier:|style:|^\s*\w+\s*:[^:]/.test(e))) continue;
        const english = lit.parts.map((p) => p.text ?? '').join('');
        if (/^Bearer\b/.test(english)) continue;
        if (!looksHuman(english) && !(/^[a-z]{2,}$/.test(english.trim()) && /\s/.test(english))) continue;
        const end = readString(src, lit.start, false).end;
        edits.push([lit.start, end]);
      }
      if (!edits.length) continue;
      let out = src;
      for (const [a, b] of edits.reverse()) out = out.slice(0, a) + 'tr(' + out.slice(a, b) + ')' + out.slice(b);
      fs.writeFileSync(file, out);
      total += edits.length;
    }
  }
  console.log(`wrapped ${total} sentences in tr(…)`);
}

function load(lang) {
  const p = path.join(DIR, `${lang}.json`);
  return fs.existsSync(p) ? JSON.parse(fs.readFileSync(p, 'utf8')) : {};
}

function status() {
  const en = load('en');
  const all = Object.keys(en);
  for (const lang of LANGS) {
    const t = load(lang);
    const open = all.filter((k) => !(k in t));
    const words = open.reduce((s, k) => s + k.split(/\s+/).length, 0);
    const content = Object.keys(load('content-en'));
    const tc = load(`${lang}.content`);
    const copen = content.filter((k) => !(k in tc) && !(k in t));
    const cwords = copen.reduce((s, k) => s + k.split(/\s+/).length, 0);
    console.log(`${lang.padEnd(6)} UI ${all.length - open.length}/${all.length} (${words} words open) · content ${content.length - copen.length}/${content.length} (${cwords} words open)`);
  }
}

function placeholders(s) { return (s.match(/%(\d\$)?@/g) || []).length; }

function escapeStrings(s) {
  return s.replace(/\\/g, '\\\\').replace(/"/g, '\\"').replace(/\n/g, '\\n');
}

function build() {
  const en = load('en');
  let bad = 0;
  // English needs its own .lproj: without one iOS can only pick among the translations, so an English
  // phone got German from SwiftUI's own lookups (accessibility labels, Text("…")). The keys are the
  // English, so an empty table is enough.
  for (const target of TARGETS) {
    const dir = path.join(ROOT, target, 'en.lproj');
    fs.mkdirSync(dir, { recursive: true });
    fs.writeFileSync(path.join(dir, 'Localizable.strings'), '/* Generated by tools/l10n.mjs build — the English sentence is the key, so English needs no entries. */\n');
  }
  for (const lang of LANGS) {
    const t = load(lang);
    const lines = [];
    for (const key of Object.keys(en)) {
      const value = t[key];
      if (typeof value !== 'string' || value === '') continue;
      if (placeholders(value) !== placeholders(key)) { console.error(`${lang}: placeholder count differs: ${JSON.stringify(key)}`); bad++; continue; }
      lines.push(`"${escapeStrings(key)}" = "${escapeStrings(value)}";`);
    }
    for (const target of TARGETS) {
      const dir = path.join(ROOT, target, `${lang}.lproj`);
      if (!lines.length) { fs.rmSync(dir, { recursive: true, force: true }); continue; }
      fs.mkdirSync(dir, { recursive: true });
      fs.writeFileSync(path.join(dir, 'Localizable.strings'), `/* Generated by tools/l10n.mjs build — edit l10n/${lang}.json */\n` + lines.join('\n') + '\n');
    }
    // Content.strings: only the app shows lessons, guides and exercises (the Watch gets them from the phone).
    const content = load('content-en');
    const tc = load(`${lang}.content`);
    const clines = [];
    // Texts this content no longer has stay in: the server can still send an older pack, and an exercise it calls by its
    // old name would turn English.
    for (const key of [...new Set([...Object.keys(content), ...Object.keys(tc)])].sort()) {
      const value = tc[key] ?? t[key];
      if (typeof value !== 'string' || value === '' || value === key && !(key in tc)) continue;
      if (tokens(value) !== tokens(key) || placeholders(value) !== placeholders(key)) { console.error(`${lang} content: tokens differ: ${JSON.stringify(key).slice(0, 80)}`); bad++; continue; }
      clines.push(`"${escapeStrings(key)}" = "${escapeStrings(value)}";`);
    }
    const cfile = path.join(ROOT, 'app/ATHLE/Resources', `${lang}.lproj`, 'Content.strings');
    if (clines.length && lines.length) fs.writeFileSync(cfile, `/* Generated by tools/l10n.mjs build — edit l10n/${lang}.content.json */\n` + clines.join('\n') + '\n');
    else fs.rmSync(cfile, { force: true });
    // What iOS shows itself: permission prompts and Siri phrases (l10n/system.json).
    const system = load('system')[lang] ?? {};
    const writeTable = (target, name, table) => {
      if (!table || !lines.length) return;
      const dir = path.join(ROOT, target, `${lang}.lproj`);
      fs.mkdirSync(dir, { recursive: true });
      const body = Object.entries(table).map(([k, v]) => `"${escapeStrings(k)}" = "${escapeStrings(v)}";`).join('\n');
      fs.writeFileSync(path.join(dir, name), `/* Generated by tools/l10n.mjs build — edit l10n/system.json */\n${body}\n`);
    };
    writeTable('app/ATHLE/Resources', 'InfoPlist.strings', system.InfoPlist);
    writeTable('app/ATHLEWatch/Resources', 'InfoPlist.strings', system.WatchInfoPlist);
    writeTable('app/ATHLE/Resources', 'AppShortcuts.strings', system.AppShortcuts);
    console.log(`${lang}: ${lines.length} strings, ${clines.length} content texts${system.InfoPlist ? ', system texts' : ''}`);
  }
  if (bad) process.exit(1);
}

// Batches for translating: <dir>/<lang>.<ui|content>.NNN.in.json = { "1": "English", … } (~words each); a translator
// writes NNN.out.json = { "1": "translation", … }; merge reads every .out.json back into l10n/<lang>[.content].json.
function batches(lang, kind, dir, words = 6000) {
  const en = Object.keys(load(kind === 'content' ? 'content-en' : 'en'));
  const t = load(kind === 'content' ? `${lang}.content` : lang);
  const ui = kind === 'content' ? load(lang) : {};
  const open = en.filter((k) => !(k in t) && !(k in ui));
  fs.mkdirSync(dir, { recursive: true });
  let n = 0, batch = {}, count = 0, id = 0;
  const flush = () => { if (!Object.keys(batch).length) return; n++; fs.writeFileSync(path.join(dir, `${lang}.${kind}.${String(n).padStart(3, '0')}.in.json`), JSON.stringify(batch, null, 1)); batch = {}; count = 0; };
  for (const k of open) { batch[++id] = k; count += k.split(/\s+/).length; if (count >= Number(words)) flush(); }
  flush();
  console.log(`${lang} ${kind}: ${open.length} texts in ${n} batches → ${dir}`);
}

function merge(lang, kind, dir) {
  const file = kind === 'content' ? `${lang}.content` : lang;
  const t = load(file);
  let added = 0, missing = 0;
  for (const f of fs.readdirSync(dir).filter((f) => f.startsWith(`${lang}.${kind}.`) && f.endsWith('.in.json')).sort()) {
    const out = path.join(dir, f.replace('.in.json', '.out.json'));
    if (!fs.existsSync(out)) { console.error(`no ${path.basename(out)}`); continue; }
    const src = JSON.parse(fs.readFileSync(path.join(dir, f), 'utf8'));
    const tr = JSON.parse(fs.readFileSync(out, 'utf8'));
    for (const [id, english] of Object.entries(src)) {
      const v = tr[id];
      if (typeof v !== 'string' || !v.trim()) { missing++; continue; }
      if (placeholders(v) !== placeholders(english) || tokens(v) !== tokens(english)) { missing++; continue; }
      t[english] = v; added++;
    }
  }
  const sorted = Object.fromEntries(Object.keys(t).sort().map((k) => [k, t[k]]));
  fs.writeFileSync(path.join(DIR, `${file}.json`), JSON.stringify(sorted, null, 1) + '\n');
  console.log(`${lang} ${kind}: ${added} merged, ${missing} missing or with broken placeholders`);
}

function todo(lang, n = 300) {
  const en = load('en');
  const t = load(lang);
  const open = Object.keys(en).filter((k) => !(k in t)).slice(0, Number(n));
  console.log(JSON.stringify(open, null, 1));
}


// F293 + B247: the word list that keeps the jargon from coming back. tools/l10n-words.json = { forbidden: { word: "say this
// instead" }, baseline: [keys that already use one, to be cleaned up], exempt: [regex for key text that may keep a word] }.
// Lessons, sources and exercise names live in the content JSON, not in en.json, so they are never checked.
function check() {
  const keys = uiKeys();
  const en = load('en');
  let bad = 0;
  const missing = [...keys.keys()].filter((k) => !(k in en));
  if (missing.length) {
    bad++;
    console.error(`${missing.length} sentence(s) in the code are not in l10n/en.json (run: node tools/l10n.mjs extract, commit it):`);
    for (const k of missing.slice(0, 40)) console.error(`  ${keys.get(k)}  ${JSON.stringify(k)}`);
  }
  const wordsFile = path.join(ROOT, 'tools', 'l10n-words.json');
  const words = JSON.parse(fs.readFileSync(wordsFile, 'utf8'));
  const baseline = new Set(words.baseline ?? []);
  const exempt = (words.exempt ?? []).map((r) => new RegExp(r, 'i'));
  const forbidden = Object.entries(words.forbidden).map(([w, say]) => [new RegExp(`(?<![A-Za-z])${w}s?(?![A-Za-z])`, 'i'), w, say]);
  const offenders = [];
  for (const k of Object.keys(en)) {
    if (baseline.has(k) || exempt.some((r) => r.test(k))) continue;
    for (const [re, w, say] of forbidden) if (re.test(k)) { offenders.push({ k, w, say }); break; }
  }
  if (offenders.length) {
    bad++;
    console.error(`${offenders.length} UI text(s) use a forbidden word (tools/l10n-words.json):`);
    for (const o of offenders.slice(0, 40)) console.error(`  "${o.w}" -> ${o.say}: ${JSON.stringify(o.k)}`);
  }
  if (process.argv.includes('--write-baseline')) {
    const all = Object.keys(en).filter((k) => forbidden.some(([re]) => re.test(k)) && !exempt.some((r) => r.test(k)));
    words.baseline = all.sort();
    fs.writeFileSync(wordsFile, JSON.stringify(words, null, 1) + '\n');
    console.log(`baseline: ${all.length} keys`);
    return;
  }
  if (bad) process.exit(1);
  console.log(`check ok: ${keys.size} sentences, ${baseline.size} known offenders still to clean up`);
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const [cmd, ...args] = process.argv.slice(2);
  const commands = { extract: () => extract(), check, status, build, wrap, todo: () => todo(...args), batches: () => batches(...args), merge: () => merge(...args) };
  if (commands[cmd]) commands[cmd]();
  else console.log('usage: node tools/l10n.mjs extract|status|build|todo <lang> [n]');
}
