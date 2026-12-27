# From group twin (branch fix/twin): lines other files need. Everything compiles without them.

## AcademyHomeView.swift (body)
1. `content.portrait = TwinPage.portrait(lines: visibleLines.filter(\.inList), …)`: the usual HRV stays on Recovery and in the health data, not in this list (F112).
2. Questions (F109): `questionsLeft` = `TwinKnowledgeStore.openQuestions(athlete, state: model.state).count` (keep it in the Model, set in `reload()`); three at first, later the others. `questionsAnswered` = `IntakeRounds.answers(model.state).count`. `questionsOpen` = `questionsLeft > 0`, so "Answer more" stays after the first three; `content.questionsLeft = questionsOpen ? questionsLeft : nil`. The page's one button keeps `intakeDoneAt == nil && questionsLeft > 0`.
3. `IntakeInterviewView(sportSlug: sportSlug, nights: TwinKnowledgeStore.nightsKnown(athlete))`; `sportSummary` isn't shown any more (default value, can go everywhere).
4. `learningAction`: `case "training.practice": ("Rate a practice", { openRoute("reflect") })` with the route that opens the evening reflection (N077: the row had no button). The row counts both entries now: evening 0 to 10 and the practice log's 1 to 5.
5. After `var input = ReadingsInput(now: now)` (709): `input.variabilityDays = HeartSignals.variabilityKnowledge(knowledge.variability, now: now, calendar: calendar).days` (B126: a watch that only gives HRV otherwise stays at 0 of 14 nights).

## KnowsPage.swift (body)
1. `TwinLetterCard(letter: letter, open: { actions.evidence($0.id) }) { actions.closeLetter(letter) }` (F119, B128).
2. `KnowledgeRow(line: line, effect: …, openEvidence: line.safety ? nil : { actions.evidence(line.id) }, fix: actions.fix(line), inPlan: effect != nil) { … }`: every line opens its page, also "training.rhythm" and "body.flat", which have a basis but no chart (`TwinEvidenceView` already handles that). Without it those two carry the "…" menu in the row.
3. Row of the questions once some are answered: `actionTitle: content.questionsAnswered > 0 ? "Answer more" : "Start"`.

## HomeView.swift (home): F316, K8
- `if let letter = TwinKnowledgeStore.homeWeekOneLetter(athlete) { FirstWeekCard(letter: letter) { AcademyNavigation.shared.openTwin("know") } }`, below the main card. Read it when the page loads, not per redraw. It notes itself as seen, stays for that day, then stands on "What ATHLE knows about you" until closed.
- "Meet your twin", "5 min" (701, 1239, 1291, 1642, 1897) go: the interview has three questions and opens on the first one.

## CampusPage.swift (campus2): B142, F109, K8
1. `fullScreenCover(item:)` with the tapped question's id instead of `showingInterview` + `interviewStart`: with two states the first tap still opens with the old value.
2. `questions` = `IntakeRounds.all(AcademyContent.intake(forSport: sportSlug), answers: IntakeRounds.answers(state), nights: TwinKnowledgeStore.nightsKnown(athlete))`, `answers` = `IntakeRounds.answers(state)`. The first three come first; the sleep question goes once 14 nights are known.
3. Under the question "injuries": "This is a note for you. If something hurts now, tell us in the check-in."
4. "They shape your twin and what Campus suggests." is not true for most answers: "No right or wrong. Only you see this."
5. From fix/campus only `.id(index)` was changed in IntakeInterviewView: it is in here already, take this file whole.

## TellView / TellUndo (tell): B209
- Done on fix/tell (`addTold`, "Add to your … workout"). Nothing here touches `logTold` except the note, now `WorkoutNote.told(…)` (English in store).

## Session notes, everyone
- `HealthWorkoutInbox.activity(of:)` always gives the English activity, also for notes older builds saved translated; show it with `Text(activity)`. Never `tr()` a note before saving it (a German "Lauf" was read as a sport, not as a run: no leg load).

## Pain sentences elsewhere (F294)
- `SafetyHelper(region: Locale.current.region?.identifier, age:)` picks athletic trainer or physio, and a parent first under 16. Still fixed to "athletic trainer": `BodyPage` 40, 55 (body), `NowCard` 105, 278 (foundation), `LiveSessionView` 260 (live), `KnowledgeSystem` 220 (engine), `PainPage` 128 (foundation). Add the sentence as a property there, whole, one per case.

## l10n pass
- `l10n-todo/twin.json`. "%@ check-ins", "%@ workouts", "%@ practices" and "%@ and %@" are asked for with `AppLanguage.t`.
- New stored keys (additive, inside the sealed `academyTwin.` group): `academyTwin.weekOneShown`, `academyTwin.weekOneClosed`.

## Review of fix/twin: built here, finished only when the hook above is in
- B126 (AcademyHomeView 5), B128 and F119 (KnowsPage 1), B142 (CampusPage 1), N077 (AcademyHomeView 4), F109 (AcademyHomeView 2, KnowsPage 3, CampusPage 2 to 4), F112 (AcademyHomeView 1, KnowsPage 2), F316 and K8 (HomeView, CampusPage). They are not in `done/twin.json`; add them once the hooks are applied.
- Evening page, MindsetViews (checkin): `let fromWatch = log?.isFromWatch == true` instead of the English prefix (B252, logs older builds saved translated).
- `WorkoutCheckSheet.swift` (workouttab), summary line "min of …": `AppLanguage.t(activity).lowercased()` instead of `activity.lowercased()`. The note is English now, so "strength training" would stay English in the other languages.
