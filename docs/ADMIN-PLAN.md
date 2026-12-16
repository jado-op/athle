# Admin panel: build plan (owner, 2026-12-16)

Jacob picked these items from the idea list (numbers as in that list) and asked for them **fully built, most important
first**. Live at `https://athle.lejacob.dev/admin` (`backend/src/routes/admin*`, `backend/web/admin`). Rules for the panel are in
`CLAUDE.md` (Backend → Admin panel): athletes only as numbers, Pro and the knowledge release stay server scripts.

Status: `[x]` done and deployed, `[~]` built locally, not pushed yet, `[ ]` open. Update this file with every step.

## Order and why

1. **Security first** (a panel that can stop sharing workouts and see support emails must be hard to break into):
   72 two-factor (TOTP + recovery codes), 76 failed sign-ins logged, 77 address block after repeated failures and by hand,
   78 sign-in only from chosen countries, 74 active sessions and "sign out everywhere", 75 alert on a new device, 73 passkeys.
2. **Never miss something:** 5 alarm before the 24-hour report deadline, 2 web push to the phone (installable panel, works
   with the tab closed), 3 per-person choice of what pushes, 7 quiet hours, 8 sound, 6 who is online now.
3. **Inbox work:** 52 search, 50 notes, 51 assign to a person, 48 reply by email with templates, 49 reply drafts by Claude
   (sent only by a click; needs `ANTHROPIC_API_KEY` in the server's env), 56 report statistics, 53 browse shared workouts,
   54 word filter on team names and announcements, 55 list of blocked words.
4. **Operations:** 58 backups, 57 uptime history, 68 cron runs, 69 parent email delivery, 63 disk, 62 containers,
   64 certificates, 70 the outside check, 71 is the newest commit deployed, 59 error log (codes only), 60 requests and slow
   routes, 61 rate-limit hits, 65 Cloudflare, 66 website deploy button.
5. **Money:** 23 subscription events, 24 MRR, trials and conversion, 25 monthly vs yearly, 26 churn, 28 prices (read only),
   27 App Store Connect sales.
6. **Builds and CI:** 33 GitHub Actions status, 29 TestFlight builds, 30 submission status, 35 next free build number,
   36 Mac one-liners, 34 "Build TestFlight" button, 32 crashes, 31 App Store reviews, 37 What's new preview.
7. **Numbers:** 11 daily/weekly/monthly active, 21 change vs the month before, 87 time range per chart, 9 cohorts,
   10 funnel, 15 app builds in use, 16 Watch use, 12 sports, 13 app languages, 14 countries, 17 Campus reading,
   19 push delivery, 20 goals with progress, 22 CSV export, 79 deletions and data requests, 80 consent details,
   91–94 teams by sport, team sizes, coach dashboard use, Pro coaches.
8. **Content:** 47 knowledge history, 40 animation release history, 41 Campus reader, 44 Tell words + proposals,
   45 exercise catalogue, 42/43 translation status and gaps, 46 sport guides and sources, 38 figure preview, 39 contact sheet.
9. **Comfort:** 84 ⌘K, 85 shortcuts, 82 dark mode, 83 German, 86 saved filters, 88 printable monthly report,
   90 tour for new admins, 89 changelog. (1 live toasts: done.)

## How things the container can't see get in

- **Host facts** (backups, disk, containers, certificates, cron, uptime, the newest commit): `deploy/uptime.sh` (root cron,
  every 5 min, already installed) collects them and pipes JSON into `src/scripts/opsIngest.js` in the API container.
- **Mail** (replies, alarms, new-device alerts): rows in `AdminMail`; `deploy/parent-emails.py` (root cron, every 10 min,
  already installed) sends them with the host's sendmail, like the parent emails.
- **Jobs** (TestFlight dispatch, website deploy): rows in `AdminJob`; `uptime.sh` runs only the allowed kinds with `gh` / the deploy
  script and writes the result back.
- **GitHub and App Store Connect:** the repo is public, so Actions runs come from GitHub's API. App Store data comes from a
  scheduled workflow with the existing ASC secrets that uploads JSON as an artifact; `uptime.sh` fetches the newest one.

## Progress

(Updated as each item lands.)
