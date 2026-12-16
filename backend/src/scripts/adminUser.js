/**
 * Admin panel logins, on the server only (the panel adds more people once an owner exists):
 *
 *   docker compose exec api node src/scripts/adminUser.js add <username> "<Name>" [owner|admin|viewer]
 *   docker compose exec api node src/scripts/adminUser.js reset <username>
 *   docker compose exec api node src/scripts/adminUser.js list
 *
 * add and reset print a one-time password; the first sign-in asks for a new one (12+ characters).
 */
import { hashPassword, oneTimePassword, ROLES } from '../lib/adminAuth.js';
import { disconnectPrisma, prisma } from '../lib/prisma.js';

const [command, rawName, displayName, role = 'owner'] = process.argv.slice(2);
const username = String(rawName ?? '').trim().toLowerCase();

try {
  if (command === 'list') {
    for (const u of await prisma.adminUser.findMany({ orderBy: { createdAt: 'asc' } })) {
      console.log(`${u.username.padEnd(16)} ${u.role.padEnd(7)} ${u.disabled ? 'off' : 'on '} ${u.name}`);
    }
  } else if (command === 'add' && /^[a-z0-9._-]{2,32}$/.test(username) && displayName && ROLES.includes(role)) {
    const password = oneTimePassword();
    await prisma.adminUser.create({ data: { username, name: displayName, role, passwordHash: hashPassword(password), mustChange: true } });
    console.log(`${username} (${role}) added. One-time password: ${password}`);
  } else if (command === 'reset' && username) {
    const password = oneTimePassword();
    const user = await prisma.adminUser.update({
      where: { username }, data: { passwordHash: hashPassword(password), mustChange: true, disabled: false },
    });
    await prisma.adminSession.deleteMany({ where: { userId: user.id } });
    console.log(`${username}: new one-time password: ${password}`);
  } else {
    console.error('usage: adminUser.js add <username> "<Name>" [owner|admin|viewer] | reset <username> | list');
    process.exitCode = 2;
  }
} catch (err) {
  console.error(err.code === 'P2002' ? 'that username is taken' : err.code === 'P2025' ? 'no such username' : err.message);
  process.exitCode = 1;
} finally {
  await disconnectPrisma();
}
