# Handover: memory and where we are (for every agent)

This file is the shared memory for ATHLE. Every agent that works on this repo (Claude Code in any form, ChatGPT Codex,
any other) starts here and keeps it current, so a brand-new session that has never seen this project continues exactly
where the last one stopped. Claude loads it through `CLAUDE.md`, Codex through `AGENTS.md`.
`CLAUDE.md` holds the product rules and applies to **every** agent, not only Claude. This file holds how we work with the
owner and what is happening right now.
The repo is public. Nothing private goes here: no secrets, no server address or ports, no private paths, no phone details.

## Keep it current (every session, every agent, no exceptions)

- **Learned something lasting?** An owner decision or correction, a working habit, a trap → write it here under "Working
  with the owner" or "Project state", or as a rule in `CLAUDE.md`. A session's own local memory doesn't count, because no
  other session and no other agent can see it. A local memory may only repeat what is written here.
- **Before every push and before every pause** (when the work lock goes free): update "Now" below. Write down what is
  done, what is half done (uncommitted work too, and on which machine it sits) and the exact next step. Commit it with
  your work.
- Long task notes get their own file in `docs/` (for example `FIGURE-HANDOVER.md`). Link it from "Now".
- Write dates as dates (2026-12-16), never "today" or "yesterday".

## Starting a session

1. Read `CLAUDE.md` (rules), then "Now" below, then the task file it links.
2. `git pull --rebase origin master`. Before any edit run `tools/work-lock.sh take "<task>"`. If it says busy, run
   `tools/work-lock.sh wait "<task>"` in the background and tell the owner who holds it. Only the owner can tell you to take
   over a lock early (for example when the holding session ran out of usage). Then run
   `WORK_LOCK_STALE_HOURS=0 tools/work-lock.sh take "<task>"`.
3. Find out where you run. Each place can do different things:
   - **The MacBook Pro session**: one Claude session runs on Jacob's MacBook Pro (repo in `$HOME/athle`). It is the
     **only** place that compiles the app locally: Xcode, `sh tools/local-check.sh`, local TestFlight
     (`tools/local-testflight.sh`), the app renderer `tools/rig-render-mac`.
   - **Every other session** (the production server session, Claude cloud sessions, ChatGPT Codex, …) has no Xcode. It
     compiles and tests the app through **GitHub Actions**: push to master and read `check.yml` (the real job and step
     results, never a summary). Foundation-only Swift files can also be tested with `sh tools/engine-harness.sh` where Docker
     exists. Node parts (`content/`, `backend/`, `website/`) run anywhere with Node 22.
   - **Production server session** (Linux, tmux session `claude`, repo in `/root/athleteos-claude`): it can also redeploy the
     backend and the website, and it has the phone line to the owner.
   - **Cloud sessions and Codex**: no server access. Say "SERVER: please redeploy the backend (commit …)" instead of
     deploying. Claude cloud has no `gh` (use the GitHub MCP tools).
4. Reply to the owner in **German**. In commands, write `$HOME`, never `~` (his phone keyboard drops the tilde).
5. Commit straight to `master` (`git pull --rebase origin master` first, never force-push). When done or pausing, run
   `tools/work-lock.sh release`.

## Working with the owner

- The owner is **Jacob** (with c, never "Jakob"), he/him. **Dominik** also works on the repo, with Claude (the same team
  account) and with **ChatGPT Codex** (Codex is Dominik's; reply to him in German). Hence the work lock. Owner decisions
  (prices, App Store, product rules) stay Jacob's.
- **Mac one-liners after every push meant for TestFlight.** Jacob builds on his Mac. Always end with both lines and the
  next free full build number. That is one above the highest in App Store Connect and in GitHub `testflight.yml` runs;
  check both, don't guess.
  - `cd "$HOME/athle" && git pull --rebase origin master && sh tools/local-check.sh`
  - `cd "$HOME/athle" && git pull --rebase origin master && BUILD=<n> sh tools/local-testflight.sh`

  A full number N makes GitHub run #N fail its upload; mention that once. When he says he deploys himself, don't
  dispatch `testflight.yml`.
- **Phone.** On the production server there is a phone line to Jacob (`aos-call "<opening>" "<context>"`; its setup is
  documented on the server only). Call him when you are blocked and need a decision, when something is down or failing,
  and when a task he gave by phone is done. Don't call for plain success. Calls are in English, chat stays German. A
  message that starts with "[Phone prompt from Jakob, verified …]" is his own order, passed on by the call assistant. Ask
  back when it is risky.
- **Website**: deploy right after every website edit (`sh website/deploy.sh` on the server). The site uses the V9 app look.
  The pixel world is only a side feature and is switched off (`WORLD_ENABLED`); never delete it.
- **Design work** (UI, website, motion): use the installed design skills that fit (impeccable, pro-design, emil-design-eng,
  apple-design, animate, choreograph, review-animations, break-ui, fix-layout-shift, write-swift for Swift…). Don't skip one
  because the task looks small. Agents without these skills follow `docs/DESIGN-V9.md`.
- **Animations**: think through the real technique first, then build, then check with the tools. "Render it and hope" is
  not accepted. Report each block in German with a contact sheet.
- Routine backend redeploys are allowed. Announce Apache, Docker setup, systemd and firewall changes first and get an OK.
- Other projects on the server are not ours. Never touch Hunting Game (it owns `/` of api.lejacob.dev). Don't read private
  files in `/root` (keys, password files, backups). Never print `.env`.
- Health data never goes to the server.

## Project state (things not written elsewhere)

- **App Store**: version 1.0, submitted 2026-12-08 (build 255.1), back in PREPARE_FOR_SUBMISSION on 2026-12-14; metadata is
  editable. Subscriptions: Pro Yearly (1-week free trial) and Pro Monthly ($0.99 for 3 months). Builds are listed in
  `docs/RELEASES.md`: 280 is the figure renderer build, and a session was recording 281 on 2026-12-15.
- **What's new sheet** (owner, 2026-12-16): shows on the first launch and on the first launch after an update, never
  otherwise (`WhatsNew.swift`, `WhatsNewView.swift`; it opens after the first-run Health ask). **Every build with
  something the athlete should know adds a `WhatsNewRelease`** at the top of `WhatsNew.releases`, keyed by the first build
  number that has it. The lines are plain English, so run `node tools/l10n.mjs extract`, translate the new keys in
  `l10n/<lang>.json`, then `node tools/l10n.mjs build`. Only claim what really shipped to everyone: Google sign-in and Google
  Health are limited to test users while the Google project is in Testing mode.
- **Food logging**: parked. The code stays behind its switch, which stays **off** (see `CLAUDE.md`). Turn it on only when
  Jacob decides.
- **Languages**: 7 languages, everything translated (see `CLAUDE.md`). `node tools/l10n.mjs status` shows what's open.
  Translate with about 5 parallel agents at a time; 12 at once hit the account limit within an hour.
- **Exercise figure**: real 3D toon renderer in the app (build 280). Patterns are fixed one by one (part C, see "Now").
  Pose changes ship through the backend (`/packs/animations.json`; release number in `content/src/animations-release.json`,
  which goes into the commit).

## Now

- [Engineering Foundation #7](https://github.com/jado-op/athle/issues/7) in progress, Dominik and Codex. [Specifications](specifications/README.md) and [audit](CAMPUS-AUDIT-EF1.md) recorded. Next checkpoint covers onboarding and tested lock tooling. Campus proposals await approval.

_Last updated 2026-12-16 by the production server session (Claude)._

- **Admin panel (2026-12-16):** live at `https://athle.lejacob.dev/admin` (see `CLAUDE.md`, Backend). Jacob has the first owner
  login (one-time password given in chat); he adds Dominik and others under People.
- **Figure, part C:** Front rack and deadlift corrected by Codex in animations release 11 (21 patterns). Release 11 is
  deployed and live (`/packs/animations.json` says 11). Paused at `seated-cable-row`, nothing edited yet. Plan: only one
  fixture per pattern (the bench), so put the cable's pulley low in front of the feet (`to` ≈ [10, 12, 0], measured from
  the ankles' midpoint; ankles sit at x 72, the hands reach x 64 at height 50) so it runs between the legs to the handle,
  then fix the forearm in the torso at the pulled position (k1: hands at x 17.5, raise the forward offset in `reachBoth`).

- **Done 2026-12-16:** the What's new sheet (release entry for build 282, all 7 languages), this handover, `AGENTS.md` and
  `tools/agent-setup.sh`. `check.yml` is green on 18b8032. Animations release 10 was deployed.
  **Next step for the app:** the MacBook Pro session runs `local-check`, then TestFlight with `BUILD=282` (the last upload was
  281; check App Store Connect first).
- **New agent machine** (for example Dominik with Codex): one Terminal command installs everything, signs in to GitHub and
  Codex, clones the repo and starts Codex with the handover prompt:
  `/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/jado-op/athle/master/tools/agent-setup.sh)" _ <email> "<name>"`
- **Task: exercise figure, part C.** Check and fix every drill and exercise until it looks like real life. Details, order,
  method, tools and traps are in [`docs/FIGURE-HANDOVER.md`](FIGURE-HANDOVER.md). The open list is there under "Offen".
- After each figure block: commit and push, redeploy the backend (server), check
  `https://api.lejacob.dev/athle/packs/animations.json` and send Jacob a short German report with a contact sheet.
