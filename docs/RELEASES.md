# Release procedure and record

## Current authority

Jacob controls product release, App Store submission, pricing and exceptions. The documented default is
one uploader, the assigned session responsible for the newest code on master after green check.yml.
Check latest code again, compare head SHAs and inspect queued, running and successful uploads before dispatch.
If someone else pushed newer code, defer to that session. Do not start a duplicate or cancel another agent's run.
Follow your assigned upload through the actual result and processing status. No upload for a coordination-only change.
When Jacob takes the release himself, do not dispatch. Previous local Mac instructions conflict with the
central workflow. Confirm the specific exception with Jacob, coordinate all other uploaders and the schedule,
and record equivalent evidence first. No hardcoded next build. See [decision #11](https://github.com/jado-op/athle/issues/11).

- Marketing version 1.0. tools/asc.mjs next-build-number reads paginated builds and buildUploads including
  processing and rejected uploads. Use one above the highest full integer at actual run start. API failure stops
  allocation. nextBuildNumber excludes dotted versions. The legacy local script defaults to a dotted scheme.
  Do not derive a number from workflow counters, offsets, documentation or old local commands.
- [.github/workflows/testflight.yml](../.github/workflows/testflight.yml) passes the build via CURRENT_PROJECT_VERSION
  to the archive. Check the actual iPhone, extensions and Watch bundle versions and marketing versions before upload.
  Job record writes What to Test. A missing record may also mean recording failed. Inspect Apple before retrying
  any failure, delayed archive or cancellation. Do not assume a cancelled job failed before upload.
- GitHub concurrency group testflight limits simultaneous workflow runs. Pending runs can replace each other.
  There is no guaranteed FIFO or exclusion of independent local uploads. Check [concurrency semantics](https://docs.github.com/en/actions/concepts/workflows-and-actions/concurrency).
- The 06:00 UTC schedule still exists without an enforced candidate gate. The owner's 2026-12-02 exception
  permits Watch-only failed/cancelled when iPhone build, unit and UI tests pass. Keep this explicit.
  The [proposed gate below](#proposed-gate) requires approval. EF1 does not change the workflow or delegate releases.

## Evidence ledger

Snapshot 2026-12-16 UTC. Verify [live runs](https://github.com/jado-op/athle/actions/workflows/testflight.yml).
Workflow numbers and Apple build numbers are independent. Separate implemented, integrated, CI passed,
archived, uploaded, processing, internal, external, installed and real-device verified. Unknown stays unknown.

| Apple build | Workflow and source | Campus / animations from source | Evidence |
|---|---|---|---|
| 273, 275 | e963b1c, 29d72fa | Campus 1 | Historical uploads before Phase 3.0 |
| 276–279 | Local, SHA unknown | Unknown | Pre-3.0 per previous ledger. Workflow [277](https://github.com/jado-op/athle/actions/runs/49481959707) on 3c8aa4a failed upload. See 09604ff for old numbering context. |
| 280 | Unproven local source | Unknown | [Inspection](https://github.com/jado-op/athle/actions/runs/49669745910) recorded VALID and internal/external beta at inspection. |
| 281 | [278](https://github.com/jado-op/athle/actions/runs/49662127309) c72fd44919f4 | 6 / 8 | Upload and record succeeded. VALID, internal beta and ready for external submission at inspection. |
| 282 | [279](https://github.com/jado-op/athle/actions/runs/49694789813) f7a6aebc1b5e | 6 / 10 | Scheduled upload and record succeeded. Subsequent availability unverified. |

No installation or device verification inferred. Record logs reconfirmed builds 281–282. Source release files
are distinct from later over-the-air updates. [Check 541](https://github.com/jado-op/athle/actions/runs/49703243950)
passed all four jobs on 8901919. [542](https://github.com/jado-op/athle/actions/runs/49708021854) cancelled.
[543](https://github.com/jado-op/athle/actions/runs/49708318862) for 68a40fc was running at 03:19 UTC.
Check the current state, including changes to release inputs, before considering any candidate.

## Backend and content evidence

Deployed 2027-01-02 16:01 UTC by the server session with Jacob's OK ([#45](https://github.com/jado-op/athle/issues/45)):
2ced55e3, before it 2b642504. Migration `20270102100000_sign_ins_and_deletion_list` applied (23 in total, none pending), additive only.
Campus pack and manifest files identical to the previous image. Public `/ready` 200 on all three paths, no errors in the log.
`deletion-list.sh` run once by hand and added to root cron; the list is complete since 16:01:57 UTC, so older backups need
`ACCEPT_GAP=yes`. Website published with the privacy policy of 2 January 2027. [Check run](https://github.com/jado-op/athle/actions/runs/53321458635)
was still queued when this was written. Rollback target 2b642504 (previous image kept, dump taken before). Not tested: the iPhone app against this
backend, and the new endpoints with a live account (covered by the backend tests and a throwaway Postgres).

Deployed 2026-12-31 09:51 UTC by the server session with Jacob's OK ([#43](https://github.com/jado-op/athle/issues/43)):
2b642504, before it cb3ac52. Node 24, Express 4.22.3. 22 migrations, none pending. Campus 6 with the same SHA-256 as below,
signed; animations 11. Public `/ready` 200, no errors in the log. [Check run](https://github.com/jado-op/athle/actions/runs/52942707926)
green on all four jobs, but it finished after the deployment; backend tests had passed on Node 24 before it.
Rollback target cb3ac52 (contains d6be15c), dump taken before. Not tested: the iPhone app against this backend, and the
plaintext refusal with a live test account (covered by the backend tests only).

Public reads 2026-12-16 UTC confirmed Campus 6, schema 1, content 1.0.0, 816807 bytes, valid Ed25519 manifest
and SHA-256 07711253470e27b84c5f5894201e30b418d72dbe4eec034b779609b9c15dc328 matching the source payload.
requires=[] and minimumAppBuild=0. FEATURE_FIRST_BUILD=280 is an assumption under investigation (#19–21).
The public manifest listed 61 packs version 2, Tell lexicon 3 and animations 11 (7e484b9fc5b5).
Claude reported the admin deployment. Exact deployed backend SHA, migrations, production plaintext refusal
and rollback readiness are unverified. No EF1 server writes. Record server evidence using [the checklist](BACKEND-DEPLOY.md),
including deployed SHA, pack versions and hashes, migration status, privacy test, time, operator and rollback target.
Never roll back past plaintext refusal d6be15c. Use a higher signed release for revocation.

## Proposed gate

Jacob approval required. One coordinator authorizes an immutable candidate and build settings. Treat cron as a
request to evaluate it. Fail closed on missing authorization, known blockers, incompatible pack features,
unknown inputs or missing/failed/skipped/cancelled required checks except the exact Watch exception above.
Check the real jobs for that SHA. For lock/docs-only changes independently compare the full trees and
prove all build, generated content, dependency, signing, flags and workflow inputs unchanged. Otherwise rerun.
Check duplicates and latest eligible master again inside the serialized job immediately before archive and upload.
Record actual allocation, SHA, workflow, pack versions, archive checks, upload, processing and later evidence.
