// Run from the repository root. Read only. Check required UI strings and ATHLE's %@ placeholders.
import { readFileSync } from 'node:fs';
const available = ['de', 'es', 'fr', 'pt-BR', 'it', 'ja'];
const locales = process.argv.length > 2 ? process.argv.slice(2) : available;
function read(name) {
  const data = JSON.parse(readFileSync('l10n/' + name + '.json', 'utf8'));
  if (!data || typeof data !== 'object' || Array.isArray(data) || !Object.keys(data).length)
    throw Error('Expected a non-empty UI catalog for ' + name);
  return data;
}
function signature(s) {
  let index = 0, numbered = false;
  const args = Array.from(s.matchAll(/%%|%(?:(\d+)\$)?@/g), m => {
    if (m[0] === '%%') return 'percent';
    if (m[1]) { numbered = true; return m[1]; }
    return String(++index);
  });
  return numbered && index ? null : args.sort().join(',');
}
const keys = Object.keys(read('en'));
for (const lang of locales) {
  if (!available.includes(lang)) throw Error('Unsupported language');
  const data = read(lang);
  let errors = 0;
  for (const key of keys) {
    const value = data[key];
    const reason = !Object.hasOwn(data,key) || typeof value !== 'string' || !value.trim()
      ? 'empty or missing' : signature(value) === null || signature(value) !== signature(key)
      ? 'placeholder mismatch' : '';
    if (reason) { errors++; console.error(lang, reason, JSON.stringify(key.slice(0,100))); }
  }
  console.log(lang, keys.length, 'English keys checked,', errors, 'findings');
  if (errors) process.exitCode = 1;
}
