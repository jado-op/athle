# Open: Team, parents, Pro (6)

Sorted by package (0 first). Line numbers are from master `a17ef04`; on this branch search for the name.
Also read [hooks/team.md](../hooks/team.md).

### F250 · Emergency card: who to call first, never lose input

- **Status:** open
- **Package:** 4, one pain page · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `86efacf`, `1a57b29`
- **Files:** `app/Shared/Sources/LifeFeatures.swift`, `app/Shared/Sources/AppSearch.swift`, `app/ATHLEWidget/Sources/AthleWidgetBundle.swift`
- **After:** N042, NP02

- **Screen:** Me > Emergency card
- **Problem:** Closing with X while editing throws everything away. Contact fields are hidden behind 'Add a contact', there is no phone keyboard, numbers cannot be tapped, a 47-word small-print block explains the widget, and the card is not in search.
- **Solution:** An empty card opens as the form: contact first with phone keypad, own name filled in. X with changes asks to save. On the finished card each number is a call button. Widget help becomes a row with three picture steps. Add the card to search.
- **Text before:** Emergency card / For someone helping you. Fill it in with a parent. / Nothing on it yet. [Fill it in] / Kept on this phone only — never uploaded or backed up. Add the Emergency widget to your Lock Screen so others can see it without unlocking. Also fill in Medical ID in Apple's Health app…
- **Text after:** Emergency card / Who should we call? Name, Relation, Phone / Allergies / Medicines / Anything a helper should know [Save] / Only on this phone. / Show it on your Lock Screen > / Also fill in Medical ID in Apple's Health app. Helpers can open it from a locked phone. / on X: Save your card? [Save] [Don't save]
- **Who it hits:** New users and parents filling it in; helpers reading it
- **Seen:** code:LifeFeatures.swift:56-165; code:AppSearch.swift:92-99; code:AthleWidgetBundle.swift:318-342
- **Effort:** medium
- **Effect:** medium
- **Risk:** Low; the storage format stays the same
- **Moves to:** Widget instructions: row 'Show it on your Lock Screen' on the card
- **Better if:** Most opened cards end with at least one phone number

### CH20 · Änderung 20: Erstes Spiel und Trainingstage mit Uhrzeit

- **Status:** open
- **Package:** 5, new Home and week · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `4ae022d`
- **Files:** `app/Shared/Sources/ScheduleViews.swift`, `app/Shared/Sources/CompetitionViews.swift`, `app/Shared/Sources/HomeView.swift`
- **After:** CH04, F209, F210, F212, B096, B154

Details: search this id or title in [design/changes-de.md](../design/changes-de.md) and [design/canon.md](../design/canon.md).

### CH25 · Änderung 25: Eingeladene und unter 16: keine Sackgasse

- **Status:** open
- **Package:** 8, setup in 7 pages · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `5ced3c1`
- **Files:** `app/Shared/Sources/TeamViews.swift`, `app/Shared/Sources/ParentConsentViews.swift`
- **After:** NP05, NP09, F005, F006, F254, F255, F257, F258, B049, B050
- **Note:** Consent page shown to Jacob once (NP09)

Details: search this id or title in [design/changes-de.md](../design/changes-de.md) and [design/canon.md](../design/canon.md).

### F255 · Joining signed out or under 16 is a dead end that loses the code

- **Status:** open
- **Package:** 8, setup in 7 pages · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `c5fa388`, `5ced3c1`
- **Files:** `app/Shared/Sources/TeamViews.swift`, `app/Shared/Sources/MainTabView.swift`
- **After:** CH03, CH05, CH09
- **Note:** part of CH25

- **Screen:** My team (no account / parent's yes missing)
- **Problem:** Without an account, Join can be tapped and silently does nothing. The only hint is a red line at the top that names Apple only, although Google sign-in exists. The athlete must close the page, find Me → Account and open the link again. Under 16 in the EU, the code isn't kept while the parent decides. Also likely but not tested: on first launch the invite sheet can collide with the Apple Health question and vanish, because the link is cleared before it is shown.
- **Solution:** Put the Apple and Google buttons on page 2 in place of Join and keep code and name. Under 16: show the team name, say why, and store the code. After the yes, Home shows one notice. Clear a pending link only once its sheet has appeared, and wait for other sheets to close.
- **Text before:** "Teams need an account — sign in with Apple in Me → Account." / "You're under 16, so a parent agrees before anything leaves this phone — backup, teams and sharing. Your training works the same."
- **Text after:** Signed out: "Join Varsity Soccer? Teams need an account." [Continue with Apple] [Continue with Google]. Under 16: "You're under 16, so a parent has to say yes first. We'll keep the code." [Ask a parent]. Later on Home: "Your parent said yes. Join Varsity Soccer?" [Join]
- **Who it hits:** Guests, and athletes under 16 in the EU
- **Seen:** code:TeamViews.swift:259-264, 300-301; code:MainTabView.swift:304, 377-383
- **Effort:** medium
- **Effect:** high
- **Risk:** Nothing may be sent before the parent's yes; only the code stays on the phone. The team may have been deleted by then, so keep the existing error line.
- **Better if:** No join attempt ends without a next step on the same page

### F260 · Coaches get their own start and a team page that begins with people

- **Status:** open
- **Package:** 12, the rest · **Kind:** redesign
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `c5fa388`, `1dd3dde`
- **Files:** `app/Shared/Sources/TeamViews.swift`, `app/Shared/Sources/MeView.swift`
- **After:** CH04

- **Screen:** Coach mode, team page
- **Problem:** A coach has to answer the athlete's setup and then find 'Coach mode' far down in Me. The new team page shows a sideline button, announcements, workouts and a trainer code before a single athlete is in. On the phone the list is alphabetical, so the tired athlete can be last; the iPad grid sorts by who needs a look.
- **Solution:** Welcome page, small link: 'I'm a coach' → age gate → sign-in → name the team → invite opens by itself. Empty team: only the invite. With athletes: one summary line, the iPad sort order, one-line rows (tap for 14 days, week, note), then two buttons, Message and Workout.
- **Text before:** "Coach mode / Create a team and share the code. See check-ins and training, and send workouts." … "Today / From morning check-ins. Green: ready. Amber: a bit tired. Red: go easy." / "Sideline mode — full screen, refreshes itself"
- **Text after:** "Name your team" [Create team] → "Invite your athletes" [Send the link] + QR. Later: "Varsity Soccer" / "5 checked in · 1 to look at" / "Quinn · Take it easy" first / [Message] [Workout]
- **Who it hits:** Coach who sets up the team for the persona
- **Seen:** screenshot:screenshot all/iPhone109ProMax-me-coach.png; code:TeamViews.swift:452-640; no coach choice found in onboarding
- **Effort:** large
- **Effect:** medium
- **Risk:** A coach without athlete setup needs an account state without a sport. First step without it: put 'My teams' at the top of Me once someone coaches, and fix the empty team and the sort order.
- **Moves to:** Invite, trainer code, sideline screen, computer dashboard and Delete team → ⋯ at the top of the team page (sideline keeps its button on iPad); coach mode also stays in Me → Team & family
- **Better if:** A coach goes from install to a sent invite in under two minutes

### F265 · After buying, open the feature and close every upsell

- **Status:** open
- **Package:** 12, the rest · **Kind:** bugfix
- **Partly built:** a commit on this branch names it, but it was not confirmed as finished. Look first: `c5fa388`, `9858abb`
- **Files:** `app/Shared/Sources/PaywallView.swift`, `app/Shared/Sources/Guidance.swift`

- **Screen:** Paywall after purchase
- **Problem:** The paywall closes, but the sheet under it still says 'Available with ATHLE Pro. Upgrade'. It looks as if the purchase failed. The thanks message disappears with the paywall.
- **Solution:** When isPro turns true, close all Pro sheets, run the action that was tapped and show one short line. ProLockCard should disappear the same way. If a parent approves later, show the line on the next app open.
- **Text before:** 'Season trends … Available with ATHLE Pro. [Upgrade]' still showing after payment
- **Text after:** The season view opens with the line 'You're Pro. This is open now.'
- **Who it hits:** Every new Pro buyer
- **Seen:** code:PaywallView.swift:79-81 (dismisses itself on isPro); code:Guidance.swift:465-501 (no isPro handling). Not reproduced.
- **Effort:** small
- **Effect:** high
- **Risk:** Each gate needs a 'continue' action; without one, just close.
- **Better if:** No 'I paid and nothing happened' support messages
