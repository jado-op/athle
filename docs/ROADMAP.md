# ATHLE roadmap

Where all of this is heading: [the vision](VISION.md).

## Working map · 2026-12-16 UTC

See [current owners and next actions](HANDOVER.md), [release evidence](RELEASES.md) and
[the architecture](ARCHITECTURE.md). These stages do not grant assignments.

1. Core ecosystem built: Home, Workout, Campus, Twin, Reflection, Tell, Watch, athlete context,
   backend and content generation. Maintain existing privacy and consent. Verify admin integration #8.
2. Workout Intelligence through [2.7](ENGINE-VALIDATION-2.7.md): safety and pain, weekly programming,
   strength and conditioning, exercise selection and substitution, session construction, deloads, speed
   and power. Expansion frozen. Recount of devportal/sim JSON at 68a40fc: 111 scenarios covering 60 sports,
   **37** selftest files versus 39 reported. Reconcile before citing the old result as current.
   Next: simulator fidelity, targeted corrections, [professional review](EXPERT-REVIEW-MASTER.md),
   [real athletes](REAL-ATHLETE-VALIDATION.md), device checks and measured workout duration.
3. [Campus](CAMPUS-PROJECT-3.md): 3.0 integrity and 3.1/3.1B knowledge implemented.
   [3.2 Learning Intelligence](specifications/README.md) proposed, starting with #12. Future: 3.3 Contextual
   Intelligence, 3.4 exceptional educational content, 3.5 interactive science, 3.6 applied learning,
   3.7 knowledge discovery and 3.8 comprehensive validation.
4. Advanced Digital Twin: proposed deeper evidence-backed understanding within existing privacy boundaries.
5. Reflection and long-term development: proposed links between experience, learning and judgment over seasons.

Parallel streams: [exercise](FIGURE-HANDOVER.md), privacy/reliability #19–25, professional review #31,
accessibility, [launch preparation](LAUNCH-ROADMAP.md), real-world validation and release engineering #11.
The historical list below reflects owner choices and pending verification. Recheck provider status before acting.

## Still open

**Waiting on Apple**
- Version 1.0 submitted 2026-12-08. The 2026-12-14 handover reports PREPARE_FOR_SUBMISSION.
  Recheck App Store Connect before assuming review or metadata status.
- #52 team codes: Apple only issues offer codes once the app is live and the subscription is approved
  (then `asc-team-codes.yml`). Creator codes (10 %, `asc-creator-code.yml`) the same; the wording of the
  renewal price for creators is still to be written.
- #54 product page A/B tests: only on a live app.

**Waiting on an outside review**
- [Campus release 6](CAMPUS-AUDIT-EF1.md): 31 held modern lessons, 37 held concepts and 44 restricted legacy IDs.
  Outside review pending. Keep safety available.

**Waiting on the owner**
- Fitbit / Pixel Watch: the Google Health connection is built but hidden until the build has an iOS OAuth
  client (`GOOGLE_HEALTH_CLIENT_ID` in `app/project.yml`); more than 100 test users need Google's review.
- #61 off-machine backups: nightly encrypted backups and uptime checks run; the Blomp login for the
  off-machine copy is still missing.
- App privacy labels: entered by hand in the App Store Connect web UI (no API).

**Not checked lately** (built in parts, no full pass since V9)
- #48 a full VoiceOver and Dynamic Type pass on every screen.
- #50 iPad layout.
- #53 onboarding that shows value before sign-in.

## On hold or not doing (owner's decisions)
- Apple Watch app (#14 and everything else on the Watch): on hold, it only has to keep compiling.
- #22 filmed or AI technique videos: could teach wrong form.
- #47 shipped seven languages per CLAUDE. Native review remains open.
- #30, #31 meal logging and hydration reminders: no nutrition tracking; nutrition stays learning only.
- #51 latest handover records a yearly one-week trial and monthly intro offer. Verify in App Store Connect before any pricing decision.
- Garmin direct: no usable API; Garmin Connect writes to Apple Health.

## Built

| Area | Items |
|---|---|
| Version 3 | 1 first name · 2 training experience changes the plan · 3 movement prep · 4–5 Campus rewritten (full lessons, calm reader) · 6–7 text cuts, no PRO badges · 8–9 store texts and screenshots |
| Wearables and Health | 10 Health workouts as training load · 11 practice from the watch · 12 heart rate and effort · 13 bedtime from sleep and schedule · 15 Live Activity for a running workout · Google Health for Fitbit/Pixel |
| Training quality | 16 progressive overload · 17 deloads · 18 warm-up in every workout · 19 plan from the free time · 20 season phases · 21 back after pain · 23 1,020 catalogue items |
| Daily loop | 24 quiet reminders · 25 week review · 26 rest and frozen days never break the streak · 27 test goals · 28 new bests · 29 widgets and the Lock Screen morning card |
| Recovery | 32 game-day fuel briefing · 33 tournament and travel mode |
| Team, coach, parents | 34 coach dashboard (with consent) · 35 coach workouts · 36 one-way announcements · 37 parent email · 38 athletic trainers |
| Campus | 39 lessons recommended from the day and the twin · 40 read aloud · 41 your-position lessons · 42 review questions in the evening |
| Progress and data | 43 test progress · 44 season review · 45 printable report · 46 recruiting profile |
| Reach and business | 49 kg/lb everywhere · 55 rating prompt after a good moment · 56 on-phone counts only |
| Reliability | 57 MetricKit crash reports · 58 offline daily loop test · 59 CI keeps building after errors · 60 snapshot tests · 61 uptime monitoring |
