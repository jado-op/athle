# Backend deploy — checklist

The backend runs with Docker Compose on the owner's server. Cloud sessions can't reach it, so a person runs every step
below on the server. This file has no credentials, hostnames of internal services or key ids; those stay on the server.

## Authority and evidence

Only the authorized server session deploys. Check [release evidence](RELEASES.md) and the actual target,
including schema and pending migrations. Record the exercise catalogue version and checksum alongside Campus
and animations. Public reads do not establish code SHA, database state or plaintext enforcement.
Admin migration 20261216120000_admin_panel exists. The earlier assumption of no migrations cannot be reused.

## Fill this in first (the deploy record)

Copy this block into the deploy notes before starting, fill each line, and keep it with the entry in `docs/RELEASES.md`.

```
Date (UTC):
Running revision (before):            git -C <repo> rev-parse HEAD
Target revision (green check):        <full sha>   check run: <url>
Target contains the plaintext refusal (d6be15c):  yes / no  (must be yes)
Database dump:                        <private record verified, never publish backup details>
Campus release running → target:      <n> → <n>  (target = content/src/campus/release.json at the target revision)
Animations release running → target:  <n> → <n>
Exercise catalogue version and pack hashes: <reference>
Database migration status and rollback target: <verified record>
Pack requires / minimumAppBuild:      <list> / <n>  (FEATURE_FIRST_BUILD in content/src/campus/index.js)
Oldest app build that takes the pack: <n>; builds below keep their built-in pack
```

## Before

1. Note the revision that runs now: `git -C <repo> rev-parse HEAD` and `docker compose ps` in `backend/`.
2. Pick the target: the newest master commit whose `check` run is **green** (all jobs, UI tests included; a cancelled job
   is not green). Write its full sha down. Everything below uses that sha, never "whatever master is now".
3. Take a fresh database dump: run `backend/deploy/backup.sh` by hand and check the new file exists and isn't empty.
   Backups keep 14 days on the server (30 days on the remote, once configured).
4. Check out exactly the target and validate it — no pull after this point:
   ```bash
   git fetch origin master && git checkout --detach <target sha>
   git merge-base --is-ancestor d6be15c HEAD && echo "plaintext refusal present"
   cd content && npm ci && npm run build && git status --short src/ && cd ..
   ```
   - `git status` must print nothing: a build that changes `content/src/campus/release.json` or
     `content/src/animations-release.json` means the committed content is stale — stop.
   - `content/build/campus/manifest.json`: `release` (the number in `content/src/campus/release.json`, which the content build raises — read it there, don't copy it here), `schemaVersion`, `requires`, `minimumAppBuild`
     (compare against the approved compatibility matrix and docs/RELEASES.md).
   - `content/src/animations-release.json`: read the target release.
   - `node --test test/*.test.js` passes in `content/` and in `backend/`.
5. The Campus signing key is on the server only (`backend/secrets/`, mounted read-only). Check it is there; without it the
   manifest isn't served and every app keeps its built-in pack. Never copy it, print it or put it in the deploy notes.

## Deploy

From the same checkout (still detached at the target sha — no `git pull` here, so what runs is what was validated):

```bash
cd backend && docker compose up -d --build
```

Apache is not touched by a backend deploy. If its config changed: `systemctl restart apache2` (never reload).

## Verify

1. `GET /ready` answers 200 (through the public API path): the process and its database. `/health` is the process alone.
2. `GET /packs/campus/manifest.json` answers with `release` = the target Campus release, a `signature`, and
   `minimumAppBuild` / `requires` as in step 4.
3. `GET /packs/animations.json` matches the target release and hash.
4. Plain text is refused: with a test account, `PUT /sync/state` with `settings.campus` set to a plain object must answer
   200 without storing it (the reply carries no `settings.campus`, or the stored sealed copy). The backend test
   "the plaintext → sealed migration, step by step" checks the same against the code.
5. Watch the logs for a few minutes: `docker compose logs -f api` — no start-up errors, no repeated 4xx/5xx on `/sync`.
6. The outside uptime check (`.github/workflows/uptime.yml`) stays green on its next run.

## Roll back

1. Pick the rollback revision and check it still refuses plain text **before** building:
   ```bash
   git merge-base --is-ancestor d6be15c <rollback sha> || echo "STOP: this revision accepts plaintext Campus uploads"
   ```
   Never roll back past d6be15c: that would let older builds store Campus progress in plain text again. If the only
   working revision is older, keep the current one running and fix forward.
2. `git checkout --detach <rollback sha>`, then `docker compose up -d --build` in `backend/`.
3. Check backward compatibility and the migration record first. If a migration must be undone with approval, restore the
   dump from "Before" step 3 into a new database first and check it before switching.
4. Rolling back the Campus pack: apps never take a pack with a lower release than the one they hold, so a rollback only
   stops new downloads. To pull a lesson, revoke it instead (`REVOKED_LESSON_IDS`, new release, deploy).

## Restore a backup

`sudo sh backend/deploy/restore-backup.sh` looks only, `… run [file]` restores. It loads the backup into a second database,
deletes again what was deleted since (accounts, logged-out devices) and only then switches; any failure before that leaves
the live database as it was. Never load a dump into the live database by hand: deleted accounts would come back.

- `deletion-list.sh` (root cron, every 5 minutes; the line is in the script) keeps that list outside the database and
  deletes sign-ins that ran out. The first deploy with it must add the cron line and run it once by hand. After losing the whole server, fetch the
  remote copy of the list before restoring.
- Everything written after the backup is only in the old database, which the script keeps and names. Drop it when it is
  no longer needed: it still holds the deleted accounts.
- The list covers whole accounts and sign-ins, not single documents ("Delete twin", one workout).
- Rolling back to a revision without the list (before migration `sign_ins_and_deletion_list`) works, but deletions made
  while it runs aren't noted. When the newer version is back, set `complete_since` in `deletions.list` to that moment, so
  the restore refuses older backups.
- The same holds for backups from before the list's first run: the script refuses them unless `ACCEPT_GAP=yes`.

## After

- Write the deploy record into `docs/RELEASES.md` ("Backend and content evidence": date, SHA, releases, migrations, verification and rollback).
- Only then may the docs say the plaintext refusal or the signed pack is live.
