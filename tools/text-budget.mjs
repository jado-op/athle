#!/usr/bin/env node
// Text budget (#40, F309): nothing stops the app's texts from growing, so this check counts the texts that are over the
// limit, per file, and fails only when a file gets WORSE than tools/text-budget-baseline.json (today's numbers).
//   node tools/text-budget.mjs            check (exit 1 on a file that got worse; names the file, text and limit)
//   node tools/text-budget.mjs --update   write today's numbers as the new baseline (only when texts got better)
// Limits (canon): title 5 words; button 3 words or 18 characters; row/screen subtitle 15 words and one sentence;
// any text 25 words before a tap. English file: US spelling.
import fs from 'node:fs'
import path from 'node:path'
import { fileURLToPath } from 'node:url'

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..')
const srcDirs = ['app/Shared/Sources', 'app/ATHLE/Sources', 'app/ATHLEWatch/Sources']
const baselinePath = path.join(root, 'tools/text-budget-baseline.json')

const words = (t) => t.replace(/%(@|lld|d)/g, 'x').split(/\s+/).filter(Boolean).length
const sentences = (t) => t.split(/(?<=[.!?])\s+(?=[A-Z"“])/).filter((s) => s.trim()).length
const british = /\b(programme|programmes|colour|colours|favourite|favourites|behaviour|centre|centres|metre|metres|litre|litres|neighbour|organis(e|ed|ing|ation)|recognis(e|ed|ing)|analys(e|ed|ing)|travell(ed|ing)|cancell(ed|ing)|grey)\b/i

// String literal without interpolation holes kept as %@; escapes simplified.
const lit = String.raw`"((?:[^"\\\n]|\\.)*)"`
const kinds = [
  { rule: 'title', limit: '5 words', re: new RegExp(String.raw`(?:ScreenTitle|navigationTitle|StepScaffold\(\s*title:)\(?\s*${lit}`, 'g'), over: (t) => words(t) > 5 },
  { rule: 'button', limit: '3 words or 18 characters', re: new RegExp(String.raw`\bButton\(\s*${lit}`, 'g'), over: (t) => words(t) > 3 && t.length > 18 || words(t) > 5 },
  { rule: 'subtitle', limit: '1 sentence of 15 words', re: new RegExp(String.raw`(?:subtitle|detail|caption):\s*(?:tr\()?${lit}`, 'g'), over: (t) => words(t) > 15 || sentences(t) > 1 },
  { rule: 'text', limit: '25 words', re: new RegExp(String.raw`\b(?:Text|tr)\(\s*${lit}`, 'g'), over: (t) => words(t) > 25 },
  { rule: 'spelling', limit: 'US English', re: new RegExp(String.raw`\b(?:Text|tr|Button|ScreenTitle|subtitle:|title:|detail:)\(?\s*${lit}`, 'g'), over: (t) => british.test(t) },
]

function swiftFiles(dir) {
  const full = path.join(root, dir)
  if (!fs.existsSync(full)) return []
  return fs.readdirSync(full, { recursive: true }).filter((f) => f.endsWith('.swift') && !f.split(path.sep).includes('Generated'))
    .map((f) => path.join(dir, f))
}

function measure() {
  const out = {}
  for (const dir of srcDirs) for (const file of swiftFiles(dir)) {
    const source = fs.readFileSync(path.join(root, file), 'utf8')
    for (const k of kinds) {
      for (const m of source.matchAll(k.re)) {
        const text = m[1].replace(/\\\((?:[^()]|\([^()]*\))*\)/g, '%@').replace(/\\n/g, ' ')
        if (!k.over(text)) continue
        ;((out[file] ??= {})[k.rule] ??= []).push(text)
      }
    }
  }
  return out
}

const now = measure()
if (process.argv.includes('--update')) {
  const counts = {}
  for (const [f, rules] of Object.entries(now)) for (const [r, list] of Object.entries(rules)) (counts[f] ??= {})[r] = list.length
  fs.writeFileSync(baselinePath, JSON.stringify(counts, null, 1) + '\n')
  console.log(`baseline written: ${Object.values(counts).reduce((n, r) => n + Object.values(r).reduce((a, b) => a + b, 0), 0)} texts over a limit in ${Object.keys(counts).length} files`)
  process.exit(0)
}

const base = JSON.parse(fs.readFileSync(baselinePath, 'utf8'))
const limitOf = Object.fromEntries(kinds.map((k) => [k.rule, k.limit]))
const problems = []
for (const [file, rules] of Object.entries(now)) {
  for (const [rule, list] of Object.entries(rules)) {
    const allowed = base[file]?.[rule] ?? 0
    if (list.length <= allowed) continue
    // Name the newest ones: the texts beyond what the baseline allowed (the last in the file).
    for (const text of list.slice(allowed)) {
      const w = words(text)
      const label = { title: 'Title', button: 'Button', subtitle: 'Row subtitle', text: 'Text', spelling: 'Spelling' }[rule]
      problems.push(`${file}: ${label} "${text.slice(0, 70)}": ${w} words, limit ${limitOf[rule]}`)
    }
  }
}
if (problems.length) {
  console.error('Text budget: a file got worse than today\'s numbers (tools/text-budget-baseline.json).\n' + problems.join('\n'))
  process.exit(1)
}
console.log('Text budget: no file got worse.')
