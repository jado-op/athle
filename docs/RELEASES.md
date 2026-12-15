# Releases: build numbers and what each build holds

Owner decision, 2026-12-15 (Phase 3.1 §1, "Option A approved in principle"): one numbering process, so that no upload can
collide with an earlier one.

## The rule

- Marketing version stays **1.0** (owner). Only the build number (`CFBundleVersion`) changes.
- **Build number = one above the highest build App Store Connect knows for `com.studentathlete.app`**, counting processed
  builds and uploads that are still processing or were rejected, from any source. `testflight.yml` asks App Store Connect
  for it at the start of each run (`node tools/asc.mjs next-build-number`, pure helper `nextBuildNumber`, tested in
  `content/test/build-number.test.js`). If the API can't answer, the run stops; it never guesses.
- Why not "run number + 100": a fixed offset only moves the collision. Builds 276–279 were uploaded from a local Mac
  while the workflow's run counter was at 275–276, so any offset is right only until the next local upload. Reading App
  Store Connect is right whoever uploaded last.
- **Concurrency**: `concurrency: testflight` (no cancelling) runs one upload at a time. A queued run picks its number when
  it starts, after the run before it has uploaded, so delayed or queued runs can't reuse a number. The one gap left is a
  local upload *during* a run's ~60-minute archive. That upload or the run's upload is then refused by Apple (409). This
  fails safely: nothing is overwritten, and the next run skips past it.
- **Local uploads**: avoid them. All uploads should go through `testflight.yml`, so every build has a record. If one is
  needed anyway, the workflow picks up after it without anyone changing anything.
- Don't dispatch a run you know will be refused. Read the refusal (`asc-inspect.yml`, "Recent uploads") before retrying.

## The record of each build

Each successful upload writes onto the build itself in App Store Connect ("What to Test", job `record` in
`testflight.yml`): build number, commit, workflow run, Campus content release. The run summary repeats it. A build with no
record wasn't made by the workflow.

| Build | Source | Commit | Campus content release | Holds Phase 3.0 |
|---|---|---|---|---|
| 273 | workflow run 273 | e963b1c | 1 | no |
| 275 | workflow run 275 | 29d72fa | 1 | no |
| 276–279 | local uploads, 14 Dec 2026 23:03–02:06 UTC; App Store Connect recorded no commit | unknown | unknown | **no**: uploaded before the first Phase 3.0 commit (05:21 UTC, 15 Dec) |
| 277 (run) | workflow run 277 on b662846: built, refused by Apple (409, 279 already there) | — | — | never uploaded |
| — | workflow run on 3c8aa4a, 15 Dec 06:45 UTC (old rule): refused by Apple (409, 279 already there) | — | — | never uploaded |
| next | first run with this rule (rule landed 15 Dec 15:38 UTC; no run since, checked 17:40 UTC): expected 280 | see the record on the build | 4 | yes |

Builds 276–279 have been in TestFlight since 14 December (279 is in the external group, "ATHLE BETA"). Build 275 was the last
one the workflow made. So "TestFlight shows 275" and "App Store Connect has 279" were both true, from two sources.

## Content packs and builds

`content/src/campus/index.js` `FEATURE_FIRST_BUILD` names the first build that understands each pack feature. A pack that
requires a feature carries that build as its manifest's `minimumAppBuild`, and the app also refuses any required feature
it doesn't know (`CampusPackUpdater.accepts`), so the build number is never the only guard. After the first upload under
this rule, check its real number here and correct `FEATURE_FIRST_BUILD` if it isn't 280.

## Backend deploys

Verified from the server only (cloud sessions can't reach it). Fill from the deploy record in `docs/BACKEND-DEPLOY.md`.

| Date | Revision | Campus release | Animations release | Notes |
|---|---|---|---|---|
| — | none recorded since Phase 3.0 | live: unknown (pending) | live: unknown (pending) | the plaintext refusal and the signed pack are **not live** until this table has a row |
