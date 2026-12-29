// Adds the shards of worth.mjs up. Usage: node worth-sum.mjs shard0.json … > ../page/data/worth.json
import fs from 'node:fs';
const sum = {};
for (const f of process.argv.slice(2)) for (const [q, r] of Object.entries(JSON.parse(fs.readFileSync(f)))) { const o = (sum[q] ??= { athletes: 0, first: 0, week: 0 }); for (const k in o) o[k] += r[k]; }
console.log(JSON.stringify(sum));
