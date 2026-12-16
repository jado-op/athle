# 3.2B — Privacy and synchronization

- Cross-device deletion.
- Stale-data resurrection prevention.
- Migration.
- Appropriate conflict handling.
- Encrypted backup.
- Existing Reset Campus behavior.

[Task #13](https://github.com/jado-op/athle/issues/13) · proposed 2026-12-16 UTC. Jacob decision pending. No implementation authorization.

Depends on A. Define encrypted records, migration, conflicts and durable reset semantics.

Scope includes CloudSync.swift, CloudSeal.swift, backend/src/routes/state.js. See [the evidence and corrections](../CAMPUS-AUDIT-EF1.md), [Project 3](../CAMPUS-PROJECT-3.md) and [the 3.2 proposal](../CAMPUS-PHASE-3.2-PROPOSAL.md).

First action: Model two offline devices with a reset between edits.

Acceptance: Test stale restore, deletion, missing keys, conflicts and plaintext refusal. Address #24–25. Enforce deletion across offline retries and key changes. Keep reading separate from twin interviews and plaintext summaries. Demonstrate reset, account deletion and downgrade behavior.

Preserve privacy, free safety access and voluntary learning. No mastery estimates, intelligence scores, rankings or access gates.
