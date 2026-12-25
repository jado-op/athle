# Master protection · background and administrator checklist (E3)

Task branches are in use since 2026-12-25 ([working agreement](WORKING-AGREEMENT.md)). Still open: the pilot and protection
of master, which Jacob switches on. The original proposal follows. Its first sentence was “Keep direct
master and the exclusive lock now.” Compare alternatives: serialized work keeps generation simple
but idles writers. Fully parallel branches complicate translation and release-number conflicts. A hybrid allows
independent source work with a single integration owner for models, safety, migrations, signed content and releases.

After explicit approval: assign an issue and base SHA, isolate a clone or task worktree and branch, push marked
non-release checkpoints, run local tests, open a PR, get a different agent's evidence and a distinct authorized
human approval where required. Recheck current master. Serialize integration for shared inputs. Run required CI
on the integrated candidate and use the approved release procedure. No direct production writes by task agents.

Combine authored changes on the updated base. Resolve source conflicts with both owners. Rebuild from that
tree with one generator, extract translations once, merge language sources, rebuild localizations and packs,
inspect release counters against master and verify hashes and build compatibility. Reject hand-picked generated
outputs. Confirm a second build is stable. Never ship a schema before a compatible verified app is available.

## Administrator migration checklist

Observed 2026-12-16: master reported unprotected, no visible repository rulesets. Audit identity has push and
triage, no admin or maintain. Recheck inherited rules and plan availability. No settings changed.

1. Inventory lock commits, bots, generated content writes, docs-only records and workflow triggers.
   Move the lock off protected master to an approved separate coordination ref or narrowly permissioned
   integration service first. Direct lock commits and skipped CI cannot satisfy blanket required PR checks.
2. Add PR checks and a stable always-reported aggregate gate covering path-filtered jobs. Verify genuine
   docs-only changes explicitly. Test on a disposable repo, including release records, bot changes, conflict
   updates, branch deletion and restoration. Protect release dispatch and secrets separately.
3. After approval an admin opens Settings → Rules → Rulesets → New branch ruleset, targets default master,
   requires PR review by an independent authorized account and passing up-to-date checks, blocks deletion
   and force pushes, restricts updates to the approved integration path. Avoid broad bypasses. Verify actual
   check names and token permissions before activation. Agents sharing a user cannot satisfy distinct-user review.
4. Pilot, verify raw writes fail, check authorized integration and recovery, record evidence in #7. If lock or
   release automation would break, keep the rule disabled until corrected. Only Jacob authorizes cutover.
   [GitHub ruleset reference](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/creating-rulesets-for-a-repository).
