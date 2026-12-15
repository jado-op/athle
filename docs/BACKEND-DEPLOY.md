# Backend deploy — checklist

The backend runs with Docker Compose on the owner's server. Cloud sessions can't reach it, so a person runs every step
below on the server. This file has no credentials, hostnames of internal services or key ids; those stay on the server.

## Why a deploy is pending (2026-12-15)

The repo has server changes that are tested but **not live** until a redeploy:

| Change | Since | What happens until it's live |
|---|---|---|
| Plain copies of sealed backup groups are refused (`routes/state.js`, `SEALED_KEYS`) | Phase 3.0 | Builds up to 279 can still upload Campus progress in plain text |
| Signed Campus pack, release 3 (adds the knowledge graph), with `requires` + `minimumAppBuild` | Phase 3.0 / 3.1 | Apps keep the built-in pack (release 1 content in older builds) |
| Animations carry a `release` (`content/src/animations-release.json`) | Phase 3.1 | Builds from 280 on refuse the old unnumbered `animations.json` and use the built-in set |
| Academy: held nutrition briefing and food question removed from the generated content | Phase 3.1 | Ships inside the app, not the server — no effect from a deploy |

## Before

1. Note the revision that runs now: `git -C <repo> rev-parse HEAD` and `docker compose ps` in `backend/`.
2. Note the revision to deploy (the newest master commit with a green `check.yml`).
3. Take a fresh database dump: run `backend/deploy/backup.sh` by hand and check the new file exists and isn't empty.
   Backups keep 14 days on the server (30 days on the remote, once configured).
4. Build the content once outside Docker (`cd content && npm ci && npm run build`) and check:
   - `content/src/campus/release.json` → expected Campus release (today: **3**); the build must not change it
     (if it does, the committed content is stale — stop and commit first);
   - `content/build/campus/manifest.json` → `release`, `schemaVersion`, `requires` (the features the pack needs) and
     `minimumAppBuild` (today: **280** while `requires` is non-empty, see `FEATURE_FIRST_BUILD` and `docs/RELEASES.md`);
   - `content/src/animations-release.json` → animations release (today: **1**);
   - `npm test` in `content/` and `node --test test/*.test.js` in `backend/` pass.
5. The Campus signing key is on the server only (`backend/secrets/`, mounted read-only). Check it is there; without it the
   manifest isn't served and every app keeps its built-in pack.

## Deploy

```bash
cd backend && git pull --ff-only && docker compose up -d --build
```

Apache is not touched by a backend deploy. If its config changed: `systemctl restart apache2` (never reload).

## Verify

1. `GET /health` answers 200 (through the public API path).
2. `GET /packs/campus/manifest.json` answers with `release` = the expected Campus release, a `signature`, and
   `minimumAppBuild` / `requires` as in step 4.
3. `GET /packs/animations.json` carries `"release": 1`.
4. Plain text is refused: with a test account, `PUT /sync/state` with `settings.campus` set to a plain object must answer
   200 without storing it (the reply carries no `settings.campus`, or the stored sealed copy). The backend test
   "the plaintext → sealed migration, step by step" checks the same against the code.
5. Watch the logs for a few minutes: `docker compose logs -f api` — no start-up errors, no repeated 4xx/5xx on `/sync`.
6. The outside uptime check (`.github/workflows/uptime.yml`) stays green on its next run.

## Roll back

1. `git checkout <previous revision>` in the repo, then `docker compose up -d --build` in `backend/`.
2. The database needs no rollback for these changes (no migration). If a migration ever ran and must be undone, restore the
   dump from "Before" step 3 into a new database first and check it before switching.
3. Rolling back the Campus pack: apps never take a pack with a lower release than the one they hold, so a rollback only
   stops new downloads. To pull a lesson, revoke it instead (`REVOKED_LESSON_IDS`, new release, deploy).

## After

- Write the deployed revision and Campus release into `docs/RELEASES.md` (one line, date + commit + release).
- Only then may the docs say the plaintext refusal or the signed pack is live.
