// Splits the gzipped planner into parts a browser loads side by side. Usage: node pack-engine.mjs <athle.wasm> <page/engine>
import fs from 'node:fs'; import zlib from 'node:zlib';
const [wasm, out] = process.argv.slice(2), z = zlib.gzipSync(fs.readFileSync(wasm), { level: 9 }), size = 4 << 20, parts = [];
fs.mkdirSync(out, { recursive: true });
for (let i = 0; i * size < z.length; i++) { const text = JSON.stringify(z.subarray(i * size, (i + 1) * size).toString('base64')); fs.writeFileSync(`${out}/${i}.json`, text); parts.push({ file: `${i}.json`, bytes: text.length }); }
fs.writeFileSync(out + '/parts.json', JSON.stringify(parts)); console.log(z.length, parts.length);
