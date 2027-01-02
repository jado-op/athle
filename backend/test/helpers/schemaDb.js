import fs from 'node:fs';

/**
 * An in-memory database made from prisma/schema.prisma: every model, its keys and its cascades. A test that seeds it
 * asks the schema itself what hangs on what, so a model added later is covered without touching the test.
 */
const SCHEMA = new URL('../../prisma/schema.prisma', import.meta.url);

/** { Model: { fields: { name: { type, list, optional } }, relations: [{ field, to, from, references, cascade }], id: [fields] } } */
export function readSchema(text = fs.readFileSync(SCHEMA, 'utf8')) {
  const names = [...text.matchAll(/^model (\w+) \{/gm)].map((m) => m[1]);
  const models = {};
  for (const [, name, body] of text.matchAll(/^model (\w+) \{\n([\s\S]*?)^\}/gm)) {
    const model = { fields: {}, relations: [], id: [] };
    for (const raw of body.split('\n')) {
      const line = raw.trim();
      if (!line || line.startsWith('//')) continue;
      const compound = /^@@id\(\[([^\]]+)\]/.exec(line);
      if (compound) model.id = compound[1].split(',').map((s) => s.trim());
      if (line.startsWith('@@')) continue;
      const [, field, type, list, optional] = /^(\w+)\s+(\w+)(\[\])?(\?)?/.exec(line);
      if (names.includes(type)) {
        const from = /fields: \[([^\]]+)\]/.exec(line);
        if (!from) continue; // the other end of a relation
        const columns = (match) => match[1].split(',').map((s) => s.trim());
        model.relations.push({ field, to: type, from: columns(from), references: columns(/references: \[([^\]]+)\]/.exec(line)), cascade: /onDelete: Cascade/.test(line) });
        continue;
      }
      model.fields[field] = { type, list: Boolean(list), optional: Boolean(optional) };
      if (/\s@id\b/.test(line)) model.id = [field];
    }
    models[name] = model;
  }
  return models;
}

export const delegate = (model) => model[0].toLowerCase() + model.slice(1);

const plain = (v) => (v instanceof Date ? v.getTime() : v);

function holds(value, cond) {
  if (cond === null || typeof cond !== 'object' || cond instanceof Date) return plain(value ?? null) === plain(cond);
  return Object.entries(cond).every(([op, want]) => {
    if (op === 'in') return want.includes(value);
    if (op === 'not') return !holds(value, want);
    if (op === 'gt') return plain(value) > plain(want);
    if (op === 'gte') return plain(value) >= plain(want);
    if (op === 'lt') return plain(value) < plain(want);
    throw new Error(`schemaDb: operator ${op} isn't built`);
  });
}

function matches(row, where = {}) {
  return Object.entries(where).every(([key, cond]) => {
    if (cond === undefined) return true;
    if (key === 'NOT') return !matches(row, cond);
    if (key === 'OR') return cond.some((w) => matches(row, w));
    // A compound key: { teamId_athleteId: { teamId, athleteId } }
    if (!(key in row) && key.includes('_')) return matches(row, cond);
    return holds(row[key], cond);
  });
}

export function schemaDb(models = readSchema()) {
  const rows = Object.fromEntries(Object.keys(models).map((m) => [m, []]));

  function remove(model, gone) {
    if (gone.length === 0) return;
    rows[model] = rows[model].filter((r) => !gone.includes(r));
    for (const [child, { relations }] of Object.entries(models)) {
      for (const rel of relations.filter((r) => r.to === model && r.cascade)) {
        remove(child, rows[child].filter((c) => gone.some((g) => rel.from.every((f, i) => c[f] != null && c[f] === g[rel.references[i]]))));
      }
    }
  }

  // Like Prisma's own: nothing happens before it is awaited, so a list for $transaction runs in order.
  const lazy = (run) => ({ run, then: (ok, fail) => Promise.resolve().then(run).then(ok, fail) });

  const db = { rows, models };
  for (const model of Object.keys(models)) {
    const find = (where) => rows[model].filter((r) => matches(r, where));
    const insert = (data) => { const row = { ...data }; rows[model].push(row); return { ...row }; };
    const change = (found, data) => { for (const r of found) Object.assign(r, data); return found.length; };
    db[delegate(model)] = {
      findUnique: ({ where }) => lazy(() => { const [r] = find(where); return r ? { ...r } : null; }),
      findFirst: ({ where } = {}) => lazy(() => { const [r] = find(where); return r ? { ...r } : null; }),
      findMany: ({ where } = {}) => lazy(() => find(where).map((r) => ({ ...r }))),
      count: ({ where } = {}) => lazy(() => find(where).length),
      create: ({ data }) => lazy(() => insert(data)),
      update: ({ where, data }) => lazy(() => { const found = find(where); if (!found.length) throw new Error(`${model}: no row`); change(found, data); return { ...found[0] }; }),
      updateMany: ({ where, data }) => lazy(() => ({ count: change(find(where), data) })),
      upsert: ({ where, create, update }) => lazy(() => { const found = find(where); if (!found.length) return insert(create); change(found, update); return { ...found[0] }; }),
      delete: ({ where }) => lazy(() => { const found = find(where); if (!found.length) throw new Error(`${model}: no row`); remove(model, found); return { ...found[0] }; }),
      deleteMany: ({ where } = {}) => lazy(() => { const found = find(where); remove(model, found); return { count: found.length }; }),
    };
  }
  db.$queryRaw = () => lazy(() => []);
  db.$transaction = async (work) => {
    if (typeof work === 'function') return work(db);
    const out = [];
    for (const step of work) out.push(await step);
    return out;
  };
  return db;
}

/** One value for a column, recognisable per row. */
export function sample({ type, list }, tag) {
  if (list) return [];
  if (type === 'String') return tag;
  if (type === 'Int' || type === 'Float') return 1;
  if (type === 'Boolean') return true;
  if (type === 'DateTime') return new Date('2026-12-01T00:00:00Z');
  if (type === 'Json') return {};
  return type; // an enum: its name is enough here
}
