# How Dominik and Jacob work together

**Since 2026-12-25.** This page wins over older workflow text that says otherwise. Each founder and their
AI sessions develop ATHLE on their own, inside their area. GitHub shows both what the other is doing.
Nobody waits for the other's yes on routine work.

## Who decides

| Area | Decides |
|---|---|
| Product direction, athlete experience, features, UI/UX, Campus, research, prototypes, corrections to these | Dominik |
| Backend, server, infrastructure, technical foundations, security, data storage, sign-in, privacy and consent boundaries, database migrations. His OK is needed for safety content | Jacob |
| Prices, distribution, TestFlight, App Store, deployment, signing, credentials | Jacob |

Since 2026-12-29 Jacob works on the technical side only and his redesign is stopped: communicated by Dominik, and
[posted by Jacob's session](https://github.com/jado-op/athle/issues/40#issuecomment-8193578027) from his account ([E5](DECISIONS.md)). `claude/ux-fixes`
stays as it is; what we reuse from it is decided [change by change](project-two/realignment/README.md).

## Tell or ask

**Tell** (the default): commit to a task branch and note milestones on the task's issue. Don't wait for a reply,
and don't ask one founder to pass on what GitHub already shows.

**Coordinate first** only for these four. Work on a branch goes on meanwhile. What waits is putting it on master,
into a build or on a server: that needs **Jacob's explicit OK, recorded on the issue**. Silence is not an OK.

1. **Safety**: the free safety paths; pain, illness, head injury, emergency and return to training; rules that change how much or how
   hard athletes train; text on nutrition, supplements and substances.
2. **Sensitive data**: privacy, consent, sign-in, deletion, what is stored or sent.
3. **Shared infrastructure**: server, database, build and release workflows, stored formats both sides use.
4. **Releases**, prices and distribution.

Also talk first when a change overlaps the other's current task or reverses a decision in [DECISIONS](DECISIONS.md).

## Review

- A session that didn't write the change reviews it before it reaches master. Either founder's account may run
  that session. Nobody approves their own work, and a missing review is never reported as done.
- A waiting review holds up that change only, never other work.
- An AI review isn't medical, nutritional, coaching or educational sign-off. Held lessons stay held until a real
  professional has reviewed them.

## Branches

- One task, one branch (`claude/…` or `codex/…`), one working copy. No lock is needed on a branch.
- Never write to the other's branch, force-push it or delete it.
- Before starting, look at open issues and the other's active branches. Overlap: say so on the issue, take
  something else, or agree who does it.
- Master: one at a time, with the [lock and the steps in the workflow](ENGINEERING-WORKFLOW.md), because
  translations, generated content and version numbers collide otherwise. That is a technical reason, not an approval.
- **Whatever is on master goes to our testers:** a daily job uploads it to TestFlight ([#11](https://github.com/jado-op/athle/issues/11)).
  So integrate only what is ready for them. Being allowed to integrate is not permission to release.
- Work ends with a handover on the issue: branch and commit, what was tested, what wasn't, next step.

## Where this comes from

- Jacob's recorded [decision of 2026-12-17](https://github.com/jado-op/athle/issues/33#issuecomment-7794172533),
  posted by his Claude session from his account: Dominik decides product, Campus, UI/UX and features without a
  sign-off per task; infrastructure, privacy, releases and prices stay with Jacob; reviews are independent.
- In writing he set three conditions for task branches: two fixes to the lock tools, a pilot, and protection of master that he
  switches on. Until then the old rule (one lock, no branches) was to stay in force. On 2026-12-23 he
  [allowed one branch as an exception](https://github.com/jado-op/athle/issues/40#issuecomment-7974418589) and said that it
  activated nothing else. None of the three conditions is met on master yet.
- Using task branches before that rests on what **Dominik communicated on 2026-12-25**: Jacob has explicitly agreed to this
  independent workflow. Jacob hasn't confirmed branches on GitHub; the split of areas was posted from his account on 2026-12-29. If he corrects anything here, his correction counts.
