# Hooks from group "tell" (branch fix/tell)

Each is one small change in a file another group owns.

1. **IntentRoute.swift** (B210, second half: Siri words that are days old). In `tell(_:)` and `prefillTell(_:)` add
   `UserDefaults.standard.set(Date.now, forKey: "intent.tellAt")`, and in `takeTellText()` return nil when
   `UserDefaults.standard.object(forKey: "intent.tellAt") as? Date` is older than 10 minutes (missing = still take it, older app version).
   Why: TellView already takes the words while it is open; only the age check is missing.
2. **AcademyHomeView.swift** about line 758 (F073, F195, K17). Row title `"Tell ATHLE"`, detail `"\u{201C}Practice was hard, my legs are heavy\u{201D}"`
   (the parser reads that sentence in all seven languages' own words). Group body.
3. **LiveSessionView.swift** about line 442 (F195). Menu item `"Talk to ATHLE"` becomes `"Use your voice"`. Group live.
4. **Home, sheet "Change today"** (F195, canon 3.1). "I already trained": `IntentRoute.prefillTell("I did a workout: ")` then open TellView
   (it opens the question "What did you train?" at once). "Something else": open TellView without text. Group foundation / home.
   The two existing calls in HomeView (989 "I did a workout: ", 992 "Extra practice on ") keep working unchanged.
5. **AppSearch.swift** (F195). New entry `function("Tell ATHLE", "Write what changed", "text.bubble", ["tell", "talk", "write", "change", "say"])`, route: TellView. Group me.
6. **BriefingReaderView.swift** about line 265 (B032). Same repair as in TellView: `dismiss()` first, then in the Task after 600 ms set
   `CampusLaunch.shared.pendingLessonID` and `AcademyNavigation.shared.showingLessons = true`. Group campus.
7. **Shared pain page** (CH10). When foundation's PainPage exists, replace `case .pain: pain` in `TellQuestionViews.swift` with it; the answer it must hand
   back is a `TellAnswer` (places, level, head, chest). Until then Tell has the same layout inline (head and chest first, "Somewhere else", how much).
8. **Guidance.swift** (F306 no. 24). The list of what Tell ATHLE understands belongs in Help: "Games, practice and how it was, tired muscles, workouts you did,
   equipment, time, season dates, pain, exams, being sick or away, goals."
9. **docs/project-zero/stage-2/tell/runner/main.swift**: three new `Proposal` cases need lines in its switch before `run.sh` compiles against this branch:
   `case .gameReport(let day, let q, let level): return "gameReport:\(d(day)):\(q.joined(separator: "+")):\(level)"`,
   `case .fatigueOver(let r): return "fatigueOver:\(r.joined(separator: "+"))"`, `case .practiceDays(let w): return "practiceDays:\(w)"`; and give `known` the type `[Date]`.
10. **WhatsNew.swift**: suggestion for the release: "Tell ATHLE: tap or write. It asks when something is missing and shows one page before it saves."
11. **Backend redeploy** after integration ships the word list version 4 to older apps (data only, older apps read it; it only adds words).
12. **tools/l10n.mjs**, `extract()`, the line `if (!looksHuman(english.replace(/%@/g, ''))) continue;` becomes
   `if (isTr ? !/\p{L}/u.test(english) : !looksHuman(english.replace(/%@/g, ''))) continue;`. Why: a `tr()` sentence with one small word
   ("%@ min", "%@ to %@", "%@ push-ups", "%@ minutes", "%@ result") is taken for code, never becomes a key and so stays English in every language.
   Do it before the next `extract` + `build`; the translations are in l10n-todo/tell.json. Owner of tools/l10n.mjs / integration.
   Effect measured in a copy: 7,905 → 8,001 keys; about 60 of them, in other groups' files ("%@ days", "%@ exercises", "%@ reps", "%@ of %@", "usual %@"…),
   have no translation anywhere yet and need one. Leave out the regular expression at TwinPage.swift:101 (it is wrapped in tr() by mistake or on purpose; check).
13. **After merging foundation + tell** (CH10, one page for all doors; both files are group tell's, foundation's types don't exist on this branch):
   in `TellView.apply`, `case .pain`: replace the PainStore/HealthShare lines by a `PainDraft` with those places and that level → `PainIntake.save(draft)`
   (chest → `PainIntake.saveChest()`), and `case .headKnock` → `PainIntake.pauseForHead()`; `case .wellAgain` stays. In `TellView.start(_:)`, `case .pain`
   opens `.painPage(isPresented:)` instead of the inline question. The inline question stays for pain without a place inside a longer message.
