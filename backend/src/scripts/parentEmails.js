// Parent emails, run by the host's cron (backend/deploy/parent-emails.sh):
//   docker exec student-athlete-api-1 node src/scripts/parentEmails.js due
//     → one JSON message per line (to, subject, text, html)
//   docker exec student-athlete-api-1 node src/scripts/parentEmails.js sent <kind> <athleteId>
//     (kind consent: the consent request's id; kind admin: an AdminMail id — also `failed admin <id>`)
// The host sends with its own sendmail (DKIM-signed), then marks it sent.
import { dueParentEmails, markParentEmailSent, sweepConsentRequests } from '../lib/parentMail.js';
import { disconnectPrisma, prisma } from '../lib/prisma.js';

const [command, kind, athleteId] = process.argv.slice(2);
if (command === 'due') {
  await sweepConsentRequests(prisma);
  for (const message of await dueParentEmails(prisma)) console.log(JSON.stringify(message));
  // The admin panel's mail (alerts, replies to support messages) rides the same cron.
  const admin = await prisma.adminMail.findMany({ where: { sentAt: null, error: null }, orderBy: { createdAt: 'asc' }, take: 50 });
  for (const m of admin) {
    console.log(JSON.stringify({
      kind: 'admin', ref: m.id, athleteId: 'admin', to: m.to, subject: m.subject, text: m.text,
      ...(m.replyTo ? { replyTo: m.replyTo } : {}), ...(m.kind === 'reply' ? { from: 'ATHLE Support <noreply@lejacob.dev>' } : {}),
    }));
  }
} else if (command === 'sent' && kind === 'admin' && athleteId) {
  await prisma.adminMail.update({ where: { id: athleteId }, data: { sentAt: new Date() } });
} else if (command === 'failed' && kind === 'admin' && athleteId) {
  await prisma.adminMail.update({ where: { id: athleteId }, data: { error: 'sendmail failed' } });
} else if (command === 'sent' && ['confirm', 'weekly', 'consent'].includes(kind) && athleteId) {
  await markParentEmailSent(prisma, kind, athleteId);
} else {
  console.error('usage: parentEmails.js due | sent <confirm|weekly|consent> <athleteId|requestId>');
  process.exitCode = 2;
}
await disconnectPrisma();
