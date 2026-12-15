# Backend deploy — checklist

The backend runs with Docker Compose on the owner's server. Cloud sessions can't reach it, so a person runs every step
below on the server. This file has no credentials, hostnames of internal services or key ids; those stay on the server.

## Why a deploy is pending (2026-12-15)

The repo has server changes that are tested but **not live** until a redeploy:

| Change | Since | What happens until it's live |
|---|---|---|
| Plain copies of sealed backup groups are refused (`routes/state.js`, `SEALED_KEYS`) | Phase 3.0 | Builds up to 279 can still upload Campus progress in plain text |
| Signed Campus pack, release 4 (knowledge graph; pathways say how many held steps wait), with `requires` + `minimumAppBuild` | Phase 3.0 / 3.1 / 3.1B | Apps keep the built-in pack (release 1 content in older builds) |
| Animations carry a `release` (`content/src/animations-release.json`, now 2 after the clipping pass) | Phase 3.1 | Builds from 280 on refuse the old unnumbered `animations.json` and use the built-in set |
| Academy: held nutrition briefing and food question removed from the generated content | Phase 3.1 | Ships inside the app, not the server — no effect from a deploy |

## Fill this in first (the deploy record)

Copy this block into the deploy notes before starting, fill each line, and keep it with the entry in `docs/RELEASES.md`.

```
Date (UTC):
Running revision (before):            git -C <repo> rev-parse HEAD
Target revision (green check):        <full sha>   check run: <url>
Target contains the plaintext refusal (d6be15c):  yes / no  (must be yes)
Database dump:                        <file name>, <size>
Campus release running → target:      <n> → <n>  (target = content/src/campus/release.json at the target revision)
Animations release running → target:  <n> → <n>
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
     (today **280** while `requires` is non-empty; see `docs/RELEASES.md`).
   - `content/src/animations-release.json`: today **2**.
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

1. `GET /health` answers 200 (through the public API path).
2. `GET /packs/campus/manifest.json` answers with `release` = the target Campus release, a `signature`, and
   `minimumAppBuild` / `requires` as in step 4.
3. `GET /packs/animations.json` carries `"release": 2`.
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
3. The database needs no rollback for these changes (no migration). If a migration ever ran and must be undone, restore the
   dump from "Before" step 3 into a new database first and check it before switching.
4. Rolling back the Campus pack: apps never take a pack with a lower release than the one they hold, so a rollback only
   stops new downloads. To pull a lesson, revoke it instead (`REVOKED_LESSON_IDS`, new release, deploy).

## After

- Write the deploy record into `docs/RELEASES.md` ("Backend deploys": date, sha, Campus and animations release).
- Only then may the docs say the plaintext refusal or the signed pack is live.
