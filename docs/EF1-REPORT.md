# Engineering Foundation 1 · [#7](https://github.com/jado-op/athle/issues/7)

2026-12-16 UTC. [Mandate](specifications/ENGINEERING-FOUNDATION-1.md) · [Start](START-HERE.md)
· [independent review requested](https://github.com/jado-op/athle/issues/10).

## Checkpoints and scope

Initial remote b0fa5e7 had the admin lock. Claude integrated ff44589 and 68a40fc, then released 37306b7.
EF1 waited for free master and took the existing lock at 74f3189. d55491d records the assignment, template,
[Campus evidence](CAMPUS-AUDIT-EF1.md) and proposed [3.2 specifications](specifications/README.md).
The second increment unifies both entry files, index, architecture, decision and release records,
read-only startup, handover draft, setup guard and the lock wrapper. The initial editor releases the legacy
grant using the previous helper. New sessions use the new procedure. See #7 for exact later checkpoints.
No athlete-facing code, generated content, backend, workflow, deployment or repository settings changed.

Issues #8–11 track existing streams, independent review and release decisions. #12–18 are proposed Campus
A–G. #19–31 are focused findings. No Campus authorization or competing exercise assignment. No claim that
an inactive reviewer has read a request. [Roadmap](ROADMAP.md) retains the engine freeze and review needs.

## Evidence

- Node 20.20.2 and 22.24.0: 19/19 coordination test results on each (including the enclosing test).
  Real temporary bare remotes, independent clones, a shared directory, detached worktree, simulated issue
  API. Exactly one concurrent acquisition succeeded. Renewal retained the grant and dirty file.
  Unauthorized release and changed issue ownership failed. Expiry did not transfer authority. Reassignment
  required a matching approval fixture. The old session failed after rebase. A competing push inside a
  pre-push hook won and the original push was rejected without losing local changes. Another clone
  recovered the prior checkpoint. No production concurrency testing.
- Cold-start policy fixtures: clean assigned → verify candidate. Stale → inspect before refresh.
  Interrupted dirty checkout → preserve. Foreign grant → wait. No assignment, ambiguity or pending approval →
  stop. Independent review → read-only even when busy. Real GitHub status at d55491d read 30 issues,
  found the 68a40fc functional base and stopped at the occupied lock.
- 35/35 Campus tests passed on each Node version. Inventory reproduced from source without generation.
  44 relative links checked in checkpoint one. Live Ed25519 and SHA-256 checked against public content.
  Python metrics: ten passed, one skipped without saved simulator output. Counted 111 synthetic files,
  60 sports and 37 fault files. Historical report says 39. Reconcile against generator before claiming coverage.
- No full simulation, backend, iOS, Watch, UI, paired-device, professional or production write tests for EF1.
  Existing CI filters exclude this scope. Ambient CI belongs to the named earlier revisions in [releases](RELEASES.md).

## Boundaries and next action

Client-side cooperation is required. No branch protection or PR enforcement activated. Legacy clients and
direct pushes can bypass the wrapper. GitHub issue updates are separate from the Git ref. Reassignment
requires a trusted numeric owner ID. Lost, unpushed changes cannot be reconstructed across machines.
The shell launcher needs Node and gh. Direct GitHub inspection remains available without either.
No scheduled upload gate was enabled. See [Jacob's decisions](DECISIONS.md) and [proposal](HYBRID-PROPOSAL.md).
Independent Claude review #10 comes first. Codex should address assigned findings, then consider #12 only
after scope approval and a real assignment. Continue admin and figure work exclusively through #8 and #9.
