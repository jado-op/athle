/**
 * Replays the deletion list on a restored database, before it goes live (deploy/restore-backup.sh):
 *
 *   node src/scripts/replayDeletions.js < deletions.list
 *
 * Deletes again what was deleted after the backup was taken. Something made later than its entry stays (a guest keeps
 * the same id when signing up again). Safe to run twice. Any damaged line stops it before anything changes.
 */
import fs from 'node:fs';

import { deleteAccount } from '../lib/accountDeletion.js';
import { idHash, parseList } from '../lib/deletionList.js';
import { disconnectPrisma, prisma } from '../lib/prisma.js';
import { replayResets } from '../lib/stateResets.js';

export async function replay(db, entries) {
  const byKind = (kind) => new Map(entries.filter((e) => e.kind === kind).map((e) => [e.idHash, e.at]));
  const done = { accounts: 0, signIns: 0, olderSignIns: 0, resets: 0 };

  const accounts = byKind('account');
  const older = byKind('older_sign_ins');
  const resets = { reset_campus: byKind('reset_campus'), reset_twin: byKind('reset_twin') };
  for (const { id, createdAt, signInsValidFrom } of await db.athlete.findMany({ select: { id: true, createdAt: true, signInsValidFrom: true } })) {
    const deletedAt = accounts.get(idHash(id));
    if (deletedAt && createdAt <= deletedAt) {
      await deleteAccount(db, id, { at: deletedAt });
      done.accounts += 1;
      continue;
    }
    done.resets += await replayResets(db, { id, createdAt }, resets);
    const validFrom = older.get(idHash(id));
    if (validFrom && createdAt <= validFrom && !(signInsValidFrom >= validFrom)) {
      await db.athlete.update({ where: { id }, data: { signInsValidFrom: validFrom } });
      done.olderSignIns += 1;
    }
  }

  const signIns = byKind('sign_in');
  const ended = (await db.signIn.findMany({ select: { id: true } })).map((s) => s.id).filter((id) => signIns.has(idHash(id)));
  if (ended.length) {
    await db.signIn.deleteMany({ where: { id: { in: ended } } });
    done.signIns = ended.length;
  }

  // The list itself goes back in, so the next restore still knows about them.
  for (const { kind, idHash: hash, at } of entries) {
    await db.deletionRecord.upsert({ where: { kind_idHash: { kind, idHash: hash } }, create: { kind, idHash: hash, at }, update: { at } });
  }
  return done;
}

if (process.argv[1] && import.meta.url === new URL(`file://${process.argv[1]}`).href) {
  try {
    const entries = parseList(fs.readFileSync(0, 'utf8'));
    const done = await replay(prisma, entries);
    console.log(`deletion list: ${entries.length} entries; removed again: ${done.accounts} accounts, ${done.signIns} sign-ins, ${done.olderSignIns} sets of older sign-ins, ${done.resets} resets`);
  } catch (err) {
    console.error('[replay]', err?.code ?? '', err?.message ?? err);
    process.exitCode = 1;
  } finally {
    await disconnectPrisma();
  }
}
