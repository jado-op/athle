// The host's facts for the admin panel's Server page, sent by deploy/ops-report.py (root cron via uptime.sh):
//   docker exec -i student-athlete-api-1 node src/scripts/opsIngest.js ingest   < JSON { uptime, host? }
//   docker exec student-athlete-api-1 node src/scripts/opsIngest.js jobs       → queued jobs, one JSON per line (now running)
//   docker exec -i student-athlete-api-1 node src/scripts/opsIngest.js job-done <id> <done|failed>   < output
import { disconnectPrisma, prisma } from '../lib/prisma.js';

export const JOB_KINDS = ['website-deploy'];

const readStdin = async () => {
  const chunks = [];
  for await (const c of process.stdin) chunks.push(c);
  return Buffer.concat(chunks).toString('utf8');
};

const [command, id, status] = process.argv.slice(2);
if (command === 'ingest') {
  const body = JSON.parse(await readStdin());
  if (body.uptime) await prisma.opsSample.create({ data: { kind: 'uptime', data: body.uptime } });
  if (body.host) await prisma.opsSample.create({ data: { kind: 'host', data: body.host } });
  await prisma.opsSample.deleteMany({ where: { at: { lt: new Date(Date.now() - 90 * 86_400_000) } } });
} else if (command === 'jobs') {
  const jobs = await prisma.adminJob.findMany({ where: { status: 'queued', kind: { in: JOB_KINDS } }, orderBy: { createdAt: 'asc' }, take: 3 });
  for (const j of jobs) {
    await prisma.adminJob.update({ where: { id: j.id }, data: { status: 'running', startedAt: new Date() } });
    console.log(JSON.stringify({ id: j.id, kind: j.kind }));
  }
  // A job stuck "running" for an hour failed.
  await prisma.adminJob.updateMany({ where: { status: 'running', startedAt: { lt: new Date(Date.now() - 3_600_000) } }, data: { status: 'failed', finishedAt: new Date(), output: 'No result after an hour.' } });
} else if (command === 'job-done' && id && ['done', 'failed'].includes(status)) {
  const output = (await readStdin()).slice(-6000);
  await prisma.adminJob.update({ where: { id }, data: { status, finishedAt: new Date(), output } });
} else {
  console.error('usage: opsIngest.js ingest | jobs | job-done <id> <done|failed>');
  process.exitCode = 2;
}
await disconnectPrisma();
