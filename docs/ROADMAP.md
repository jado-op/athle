# ATHLE roadmap

Where all of this is heading: [the vision](VISION.md). Lasting goal, in Dominik's words: **Understand me. Adapt with me. Develop me.**

## Seven projects

Set by Dominik on 2026-12-26 as his product direction ([P9](DECISIONS.md)), after [Project Zero](project-zero/MASTER-ROADMAP.md), whose evidence stays as it is.
Not dates, and not a joint decision with Jacob where his areas are touched. "Done when" is what an athlete can do, not what was written.

| Project | Athletes get | Done when | Waits for | Issues |
|---|---|---|---|---|
| **1 Athlete Intelligence Foundation** | Say it once, see what would change, then decide | The twenty journeys hold on every screen; changes can be tried, kept and taken back | Jacob's safety fixes first in master; his OK where stored data is shared | [#39](https://github.com/jado-op/athle/issues/39), [#24](https://github.com/jado-op/athle/issues/24) |
| **2 Adaptive Athlete Experience** (now) | A Home and a check-in that ask only what matters today | Athletes say without help what changed and why; a shorter check-in loses no unusual day | Project 1; [N24](project-one/sleep-and-pain/README.md) decided; five to eight athletes | [#40](https://github.com/jado-op/athle/issues/40), [#36](https://github.com/jado-op/athle/issues/36) |
| **3 Training Intelligence** | Workouts a coach would sign | A coach and a clinician have answered the [open questions](project-zero/stage-3b/README.md) and the rules follow | Professionals; Jacob (J0 to J6) | [#32](https://github.com/jado-op/athle/issues/32), [#9](https://github.com/jado-op/athle/issues/9) |
| **4 Competition and Season Intelligence** | Tournaments, camps, trips and moved games planned right | 13 invented calendars without a contradiction; amounts signed by a coach | Shared event format with Jacob ([prototype](project-zero/experiments/events/README.md)) | – |
| **5 Digital Twin Evolution** | An honest picture of how they develop | Every statement shows its count and still holds weeks later | Projects 1 and 4; a statistician | – |
| **6 Campus Intelligence** (may run beside the others) | Questions that need thinking, a lesson at the right moment | Outside reader agrees; answers alone give nothing away | Reader; storage only after deletion and sync | [#12](https://github.com/jado-op/athle/issues/12) to [#31](https://github.com/jado-op/athle/issues/31), [#34](https://github.com/jado-op/athle/issues/34), [#38](https://github.com/jado-op/athle/issues/38) |
| **7 Product Excellence** | It works on their phone, in their language, with VoiceOver | Real iPhone and Watch, large text, seven languages checked by people | Testers; releases stay with Jacob | [#40](https://github.com/jado-op/athle/issues/40), [#11](https://github.com/jado-op/athle/issues/11), [#33](https://github.com/jado-op/athle/issues/33) |

Safety, privacy, design quality and testing belong to every project, not to the last one. What Project 5 will need is decided in Project 1: what an athlete said, what was
measured and what ATHLE concluded stay apart ([what we already keep](project-one/README.md#for-the-twin-later)).

State of Project 1: [docs/project-one](project-one/README.md).

State of Project 2 (30 December 2026): 2A and [2B](project-two/living-week/README.md) finished as prototypes, the [foundation](FOUNDATION.md) approved,
**2C, [the living week in the app](project-two/native-living-week/README.md), under way.** After it, in order:

1. Home, then check-in and Tell, one screen at a time, each tried by athletes before it replaces the old one
2. Project 3 starts from [what goals change today](project-two/goal-intelligence/README.md)

Kept for later, found while asking the three questions ([P16](DECISIONS.md)):

- **A photo of the schedule becomes the week.** Many teams hand out a sheet, a PDF or a screenshot in the group chat. The iPhone can read text in a picture
  by itself, so nothing would leave the phone. Not built yet: a schedule is a table, and a time read into the wrong day is worse than typing it. First step:
  about twenty real, anonymous schedules from different sports, to see how often every day is right. The result is read back like a sentence, never just saved.
- **A teammate's week.** One athlete sets the team's days, the others get them with a link or a code. Needs Jacob: it shares data between people.
- **A team invite answers the first two questions.** Someone who opens a coach's invite is still asked for their sport, because a team has no sport on the
  server, only a name. With the sport (and later the team's days) on the team, the athlete would only confirm. Needs Jacob: a new field on the server.
- **ATHLE learns an athlete's own words.** When it can't read a sentence, it asks what the words change. The answer could be remembered on
  the phone, so "bus is late again" leads straight to "less time" next time. Only if athletes really repeat themselves; words about pain or the
  head never become a shortcut, and what was learned must be visible and removable.
- **ATHLE remembers a maybe.** "Practice might be cancelled today" is answered with the other day to look at, then forgotten. Kept for that day only, it could
  become one question at the right moment ("Is practice on?") with both plans ready. Setup already does this for days marked "not sure".
- **Practice is cancelled while the app is closed.** ATHLE reads the calendar when it is opened. Until then the Lock Screen still shows the old plan. iOS can
  wake an app now and then to read again, but decides itself when, so it can't be promised. First step: see on a real iPhone how often that happens before
  practice. Then the Lock Screen follows; a message only if practice or a game *today* changed, once, and only for athletes who want it. Needs Jacob: a background permission in the build.
- **"Less this week" has no honest answer yet.** An athlete can ask for a day or a week off, but not for a lighter week. The only lighter week ATHLE has is
  the exam week. What a lighter week takes out (sets, days, hard running) is a training rule, so it needs a source and professional review first.
- **ATHLE knows that Wednesdays are hard.** An athlete can now say "hard practice tomorrow", but the better answer is not having to. Every evening they rate
  how hard practice was; after enough rated Wednesdays ATHLE could plan the next one as they usually are, and say so ("your Wednesdays are usually hard").
  That decides how much is trained, so how many ratings are enough, and whether it may ever plan *more*, needs the coach review first.
- **Short on time, on the Watch.** The phone shortens the rest of a workout and says when practice comes first; a workout run from the Watch can't do either yet.
- **More than one sport in one week**, each with its own practice words and its own load. Today all practice counts as the main sport's.

Beside it, on its own: the safety corrections as a small package for testers (Jacob's OK, one review).

## Earlier working map · 2026-12-16 UTC (history)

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
