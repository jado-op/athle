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

- `[~]` Phase 1 security — 72 two-factor (TOTP, 10 recovery codes, secret sealed with AES-GCM), 76 sign-in log (90 days),
  77 automatic block (20 failures/h → 24 h) and blocks by hand, 78 allowed countries (CF-IPCountry; can't lock yourself out),
  74 sessions with device, place and sign-out / sign out everywhere else, 75 new-device alert (activity, push, mail),
  73 passkeys (WebAuthn without a library; a passkey counts as two factors). Owners can require two-factor for everyone and
  reset someone's second factors. `src/routes/adminSecurity.js`, `src/lib/totp.js`, `src/lib/webauthn.js`.
- `[~]` Phase 2 never miss — 5 warning at 20 h for an open report (once, push + mail), 2 web push (RFC 8291/8292 without a
  library, `src/lib/webPush.js`; installable panel with `manifest.webmanifest` + `sw.js`; iPhone via Home Screen),
  3 per person and kind push/mail, 7 quiet hours in their own time zone (mail still goes), 8 sound (chime + push sound),
  6 who is online and on which page. A watcher in the API (every minute, `src/routes/adminAlerts.js`) finds new things.
  Admin mail goes out through the existing parent-email cron (`AdminMail`).
- `[~]` Phase 3 inbox — 52 search (messages, emails, notes, workout and team names), 50 notes per item, 51 give an item to a
  person (with an alert), "Mine" filter, 48 replies by mail (quoted, sent by the host's sendmail, Reply-To the contact address)
  with shared, editable templates, 49 drafts by Claude Opus 5.5 (`@anthropic-ai/sdk`, refusal fallback on; only the message
  text goes out, never the address; off until `ANTHROPIC_API_KEY` is in the server's env), 56 statistics for 12 weeks,
  53 shared workouts to browse and stop (never who shared them), 54 word filter matches over team names, announcements and
  workout titles with a fix per match, 55 the team's own blocked words on top of the built-in list (`src/routes/adminInbox.js`).
- `[x]` Phases 1–3 and the phone version deployed 2026-12-16 from the local clone (GitHub push waits for the lock).
- `[~]` Phase 4 operations — 58 backups (newest five, offsite, weekly restore test), 57 uptime (30-day strip, answer time
  per hour), 68 last runs of every cron job, 69 parent and team mail per day + queue, 63 disks, 62 containers (state,
  memory, CPU, restarts), 64 certificates, 70 the outside check from GitHub (its URLs now the current addresses),
  71 running commit vs GitHub master, 59 server errors as codes only, 60 requests per hour and slowest routes,
  61 rate-limit hits per limiter, 65 Cloudflare 7 days (needs a read-only `CLOUDFLARE_API_TOKEN` + `CLOUDFLARE_ZONE_ID`),
  66 "Deploy the website" (owner; an `AdminJob` the host's uptime cron runs). Problems alert once ('ops'), finished jobs
  ('builds'). Host side: `deploy/ops-report.py` from `uptime.sh` → `src/scripts/opsIngest.js`; requests: `src/lib/metrics.js`.
- `[x]` Phase 4 deployed 2026-12-16.
- `[x]` Phase 5 money — 23 every App Store notification kept as a `BillingEvent` (plan, price, offer, store; the subscription
  only as a one-way hash, never an athlete), 24 monthly revenue per currency, the intro offer and how many stay after it,
  25 monthly vs yearly, 26 churn in 30 days, refunds, turned-off renewals and payment problems, month by month; sandbox apart.
  27 daily sales reports and 28 prices (read only) from App Store Connect once the server has a read-only key
  (`ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_PRIVATE_KEY`, `ASC_VENDOR_NUMBER`). Counts start with the first notification after deploy.
- `[x]` Phase 6 builds — 33 newest run of every workflow on master (failed jobs named), 35 next free build number (highest of
  App Store Connect, GitHub TestFlight runs, the handover's "Last verified upload", What's new, and "Mark N as used" for Mac
  uploads), 36 the Mac one-liner with Copy, 37 What's new as the next build shows it (read from GitHub), 34 "Build on GitHub"
  (owner; needs a `GITHUB_TOKEN` that may start workflows; only on a green check of master's newest commit, a failed Watch
  job alone doesn't hold it). With a read-only App Store Connect key: 29 TestFlight builds and their beta states, 30 the App
  Store version's state, 32 tester crashes (device, system, build, the log on tap; never who or their comment), 31 reviews
  (no nickname). New crashes, reviews and a red check on master become 'builds' alerts.

- `[x]` Sign in through Cloudflare Access (owner, 2026-12-16, #35): the same SAML sign-in as the team's Claude organisation.
  Cloudflare Access sits in front of the admin paths; the server verifies Cloudflare's token itself (`lib/cfAccess.js`: RS256,
  the team's published keys, issuer, audience tag, expiry, a person's email) and signs in the admin whose email matches. Counts
  as two factors; a pending one-time password doesn't hold it. Password and passkey stay as the way in when Cloudflare is down.
  Off until the server .env has `CF_ACCESS_TEAM_DOMAIN` and `CF_ACCESS_AUD`.
  Tightened the same day (owner: "force that users have to sign in via Cloudflare and the 2 factor thing, not auto signed in…
  as safe as even possible"): Cloudflare only names the person, the panel's code, a recovery code or a passkey is asked every
  time; with `CF_ACCESS_REQUIRED=1` password sign-in is off and every request must carry a valid Cloudflare token for the
  signed-in person (old alias paths around Cloudflare get nothing). Break-glass: remove the variable and restart the API.
