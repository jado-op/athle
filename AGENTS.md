# AGENTS.md: start here (ChatGPT Codex and every other agent)

You are continuing work that other agents (mostly Claude) started. You have no memory of it, and that's fine. Everything
you need is in the repo:

1. **`docs/HANDOVER.md`**: read it first. It is the shared memory. It covers how to start, where you can compile, how to
   work with the owner and what is happening **now**, with the exact next step.
2. **`CLAUDE.md`**: the product rules and working rules. Despite its name, it applies to you exactly as it does to Claude.
   Where it says "Claude", read "the agent".
3. The task file that `docs/HANDOVER.md` links under "Now" (for example `docs/FIGURE-HANDOVER.md`).

Rules that matter before your first change:

- Two people and several agents share `master`. Before editing anything, run `tools/work-lock.sh take "<task>"`. If it
  says busy, wait (`tools/work-lock.sh wait "<task>"`) unless the owner tells you to take it over. Run
  `tools/work-lock.sh release` when you are done or pausing.
- Commit straight to `master` after `git pull --rebase origin master`. No feature branches, no PRs, never force-push.
- You can't compile the iOS app (only the owner's MacBook Pro session can). Push and read the GitHub Actions run of
  `check.yml` instead.
- The repo is public: no secrets, server addresses or private details in any file.
- Codex is used by **Dominik**, who works on ATHLE together with the owner, Jacob. Reply to Dominik in German.
  Decisions marked as the owner's in `CLAUDE.md` stay Jacob's. Don't change prices, App Store releases or
  owner decisions without Jacob. Dominik's machine is not the MacBook Pro session, so compile through GitHub Actions.
- **Before you push or stop, update "Now" in `docs/HANDOVER.md`**, so the next agent can continue from where you stopped.
