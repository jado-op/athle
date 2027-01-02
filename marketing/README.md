# ATHLE marketing capture (ATHLE-Films)

Native-resolution screenshots and screen recordings of the real app, with one consistent demo
athlete — **Alex**, 17, varsity basketball guard, experienced lifter, home game tomorrow, four
months of history. English, light mode, status bar 9:41.

This folder is not part of the app. `capture.sh` builds a throwaway copy of `origin/master` in a
temp folder (a git worktree), adds the Alex seed (`alex/DemoAlex.swift`, launched with
`-demoData -demoAthlete alex`) and the recording flows (`alex/MarketingFlowsUITests.swift`) to that
copy only, captures, and removes the copy. Your checkout, master and the shipped app are untouched;
nothing is committed, uploaded or released.

## Run it on a Mac

```bash
brew install xcodegen ffmpeg
```

```bash
marketing/capture.sh
```

Output: `./ATHLE-Marketing-Assets/` (set `OUT=…` for another folder). `ONLY=screens` or
`ONLY=recordings` runs one half; `VERSION=v02` names the next round; `SOURCE_REF=<commit>` captures
another app version.

Needs Xcode with an **iPhone 17 Pro Max** or **iPhone 16 Pro Max** simulator (both 1320 × 2868).
About 15 minutes for the build, 10 for the captures.

The same script runs on a GitHub Mac runner (`.github/workflows/marketing-assets.yml`) when this
folder changes on a `claude/*` branch; the result is the run's `ATHLE-Marketing-Assets` artifact.

## What it makes

| File | Screen |
|---|---|
| `screenshots/SCR-HOME_alex_v01.png` | Home: the day's message (sleep, recovery, the plan), Twin · Campus · Workout doors, next game |
| `screenshots/SCR-WORKOUT_alex_v01.png` | Workout tab: the engine's game-eve session on the lemon card |
| `screenshots/SCR-TWIN_alex_v01.png` | Twin: body with Sleep, Recovery %, Strain, muscle readiness |
| `screenshots/SCR-CAMPUS_alex_v01.png` | Campus: Keep growing, Read recommended, the four areas |
| `screenshots/SCR-CHECKIN_alex_v01.png` | Morning check-in, before today's answers |
| `screenshots/SCR-WHY_alex_v01.png` | Home with "Why this plan?" open |
| `recordings/REC-WHY_alex_v01.mov` | Home → Why this plan → the explanation |
| `recordings/REC-TWIN_alex_v01.mov` | Home → the Twin door → the twin's stage building (heat, lines, readings) |
| `recordings/REC-HOWTO_alex_v01.mov` | Countermovement jump: Start · Middle · Middle · End of the rep |
| `recordings/REC-CAMPUS_alex_v01.mov` | Campus → recommended lesson → what the research says → its sources |

Screenshots are lossless PNG straight from `simctl io screenshot` — no frame, no resizing.
Recordings: `*.raw.mov` is the simulator's own H.264 capture (it writes a frame when the screen
changes); `*.mov` is that cut to the flow and written as ProRes 422 HQ at a constant 60 fps, at the
native size (unchanged frames are repeated, nothing is interpolated or scaled).
`_source/MANIFEST.txt` records the app commit, simulator, time zone and sizes.

## Honest limits

- The app reads the real clock; the script runs it in a time zone where it is morning, so the
  greeting and the status bar's 9:41 agree. The date shown is the capture day.
- Everything on screen is the real app's decision on Alex's history (the plan, the why, the
  recovery %); the seed only supplies the history.
