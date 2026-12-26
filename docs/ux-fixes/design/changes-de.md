## 3. Die Änderungsliste

25 Änderungen, sortiert nach Wirkung für Leute, die ATHLE neu öffnen. Die Reihenfolge ist unser Urteil, keine Messung. Gebaut werden sie in einer anderen Reihenfolge. Die Spalte "Paket" nennt das Baupaket aus Abschnitt 8.

**Vorher kommen zwei Dinge.** Zuerst wird Dominiks Arbeitsstand geprüft (seine Änderungen vom 22. Dezember, noch nicht in der App) und übernommen, denn dort liegen Sicherheitskorrekturen, und er ändert viele der gleichen Dateien. Danach kommen die Sicherheitsreparaturen aus Paket 0, egal wo sie hier stehen.

**So liest du die Belege**

| Wort | Bedeutung |
|---|---|
| gesehen | auf einem aufgenommenen Bildschirm im Simulator |
| nur im Code gesehen | gelesen, nicht ausgeführt |
| geschätzt | unsere Annahme, nicht gemessen |
| Ziel | das wollen wir in einem Test erreichen, es ist kein Ergebnis. Zahlen wie "sechs von acht" gelten für spätere, größere Tests. Für den ersten Test mit fünf Leuten gelten die Grenzen in Abschnitt 9 |
| Probelauf | erfundene Sportler trainieren mehrere Wochen lang im Computer |

Die Nummern in Klammern (B001, F011, N018) führen zu den einzelnen Funden. "Entscheidung 3" meint Nummer 3 in der Liste deiner Entscheidungen.

**Wen es trifft:** Wir haben mit fünf ausgedachten Personen gearbeitet. 13 Jahre, Fußball, nie im Gym. 15, vom Coach eingeladen. 16, Basketball, will schneller werden. 17, Schwimmen, mit Uhr. 21, Laufen, sehr erfahren. Das sind Annahmen, keine Tests mit echten Menschen.

**Aufwand (geschätzt):** S = ein bis zwei Tage. M = etwa eine Woche. L = länger.

### Überblick

| Nr. | Änderung | Aufwand | Dein OK nötig? | Paket |
|---|---|---|---|---|
| 1 | Der tote Knopf "Check in" geht wieder | S | nein | 0e |
| 2 | Einrichtung mit 7 Seiten, Ende im ersten Workout | L | Entscheidung 2 | 8 |
| 3 | Ein erstes Workout, das passt | L | Entscheidung 5 | 7 |
| 4 | Home: eine Seite, eine Karte | L | Entscheidung 3 | 5 |
| 5 | Der erste Satz sagt, was zu tun ist | M bis L | Entscheidung 13 | 6 |
| 6 | Beim ersten Start geht nichts von selbst auf | S | Entscheidung 16 | 0e |
| 7 | Nach Krafterfahrung fragen, unter 14 vorsichtig | S bis M | Entscheidung 5 | 3 |
| 8 | Wörter unter den Symbolen der unteren Leiste | S | nur kurz abnicken | 0e |
| 9 | Zwei Sicherheitsfragen, Check-in mit 3 Seiten | M | Entscheidung 6 | 3 |
| 10 | "Something hurts" auf Home, Body und Workout | M | Entscheidung 8 | 4 |
| 11 | "Rücken" statt "Zurück", keine halb englischen Texte | S und M | nein | 0c, Rest 3 |
| 12 | Body am ersten Tag ohne Striche und Nullen | S | Entscheidung 4 | 3 |
| 13 | Wörter vor Zahlen, eine Seite für Recovery | M | Entscheidung 4 | 11 |
| 14 | Die 25 schwersten Texte neu | M | nein | 3 |
| 15 | Eine Vorschau, aus der du starten kannst | L | nur kurz abnicken | 9 |
| 16 | Ende: nichts vorgewählt, dann das Ergebnis | M | Entscheidung 13 | 6 |
| 17 | Hilfe beim ersten Gewicht | L | Entscheidung 14 | 9 |
| 18 | Tauschen oder auslassen mit zwei Tipps | L | Entscheidung 13 | 9 |
| 19 | "Change today" statt "Normal day" | M | Entscheidung 3 | 5, B150 schon 0c |
| 20 | Erstes Spiel und Trainingstage mit Uhrzeit | M | nein | 5 |
| 21 | Campus: eine Lektion zuerst, Antwort im ersten Satz | M, dann L | Entscheidung 15 | 10 |
| 22 | Workout-Seite: die ganze Woche sichtbar | M | nur kurz abnicken | 5 |
| 23 | Twin wird Body, ATHLE spricht | M | Entscheidung 10 | 11 |
| 24 | Der Abend fragt, was du gemacht hast | M | nur kurz abnicken | 10 |
| 25 | Eingeladene und unter 16: keine Sackgasse | M | Einwilligungsseite einmal ansehen | 8 |

---

### 1. Der tote Knopf "Check in" geht wieder

**Bildschirm und Datei:** Home, `HomeView.swift` Zeile 55 und 678

**Problem:** Du öffnest ATHLE am Morgen, tippst auf den großen schwarzen Knopf, und nichts passiert. Gesehen, in den Aufnahmen auf Englisch und Deutsch: Vor und nach dem Tippen ist der Bildschirm gleich (B001, F011, F013, F329). Man sieht Seite 1, aber der zweite Punkt leuchtet. Der Knopf soll nur zu Seite 2 blättern, und die App glaubt, dort schon zu sein. Warum sie das glaubt, wissen wir nicht sicher.

![Nach dem Tippen auf "Check in": nichts passiert, der zweite Punkt leuchtet](shots/fresh/first-en/057-checkin-first-tap.jpeg)

**Wen es trifft:** Alle, die morgens frisch öffnen und noch keinen Check-in gemacht haben. Neue Leute trifft es als Erstes nach der Einrichtung.

**Lösung:** Der Knopf öffnet den Check-in direkt. Er blättert nicht mehr. Die Punkte richten sich nach der Seite, die wirklich zu sehen ist. Mit Punkt 4 fällt die zweite Seite ganz weg, dann kann der Fehler nicht wiederkommen.

**Text:** bleibt "Check in".

**Aufwand:** S. **Risiko:** klein.

**Daran merken wir es:** Ein automatischer Test startet die App kalt, tippt einmal und landet im Check-in, auf Englisch und Deutsch.

**Dein OK:** nicht nötig.

---

### 2. Einrichtung mit 7 Seiten, die im ersten Workout endet

**Bildschirm und Datei:** Einrichtung, `SetupFlowView.swift`, `OnboardingView.swift`, `SetupComponents.swift`

**Problem:** Bis Home sind es 28 Seiten mit rund 1.400 Wörtern (gesehen und gezählt). 12 Seiten erklären nur. Die Seite zum Ziel sagt selbst: "This won't change your training plan." Die Frage nach dem Geschlecht wird nie gespeichert. Trainingstage und Krafterfahrung fragt niemand, obwohl der Plan sie braucht. Schließt du die App mittendrin, stehst du danach wieder vor der Frage nach der Sportart, und die Antworten sind weg (B006, B042, gesehen).

**Wen es trifft:** Alle Neuen. Am meisten die 13-Jährigen, die nichts lesen.

**Lösung:** Sieben Seiten. Jede Antwort ändert den Plan oder ist gesetzlich nötig.

| Seite | Inhalt |
|---|---|
| 1 | Willkommen, eine ruhige Karte |
| 2 | Geburtstag |
| 3 | Sportart, danach Position |
| 4 | Erfahrung mit Krafttraining |
| 5 | Wo du trainierst |
| 6 | Trainingstage, Spiel heute oder morgen |
| 7 | "Your first workout" mit "Start" |

Ein Tipp wählt aus, der Knopf geht weiter. Nichts ist vorgewählt. Jede Antwort wird sofort gespeichert. Konto, Uhr, Erinnerung und Ziele kommen in den Tagen danach, höchstens eine Frage am Tag. Das Aussehen stellst du in den Einstellungen ein. Die Führung liegt in der Hilfe.

| Vorher | Nachher |
|---|---|
| "Pick a focus for your setup preview. This won't change your training plan." | Nach dem ersten Workout: "What do you want to get better at? Pick up to 3." |
| "Building your plan" bis 100 %, dann 6 Seiten Führung | "Your first workout / Full body · 15 min / Right here, no equipment. It starts light." |

**Aufwand:** L. **Risiko:** Weniger Konten, Uhren und Erinnerungen am ersten Tag. Wer ATHLE schon nutzt, darf nicht noch einmal in die Einrichtung geraten. Dafür braucht es einen eigenen Test.

**Daran merken wir es (Ziel):** Die mittlere Zeit bis zum Plan liegt unter 90 Sekunden. Wir schätzen 65 bis 110 Sekunden, das Ziel ist also nicht sicher.

**Braucht dein OK (Entscheidung 2):** Du hast am 15.12.2026 die Bildseiten, die Kontoseite, die Erinnerung, die Gerätefrage und die Führung in die Einrichtung geholt.

---

### 3. Ein erstes Workout, das passt

**Bildschirm und Datei:** Trainingslogik, `TodayEngine.swift`, `SessionBuilder.swift`, `ConditioningEngine.swift`

**Problem:** Wer keine Geräte angibt, bekommt als erstes Workout Intervalle auf dem Fahrrad (gesehen in drei Aufnahmen, N018, N044). Die Einrichtung hatte versprochen, nur die eigene Ausrüstung zu nutzen. Der Plan weiß außerdem nicht, an welchem Tag jemand angefangen hat (F311, nur im Code gesehen).

![Erstes Workout ohne Geräte: ein Fahrrad, dazu "Hold" beim Treten](shots/fresh/first-en/088-firstworkout-5.jpeg)

**Wen es trifft:** Alle ohne Fahrrad oder Rudergerät, also vor allem Leute, die ATHLE zu Hause auf dem Sofa installieren.

**Lösung:** Ein eigenes kurzes Workout "Right here". 15 Minuten, keine Geräte, höchstens zwei Sätze, keine Sprünge. Reihenfolge: Aufwärmen im Stehen, Kniebeuge, Liegestütz, Gesäß, Rumpf. Darunter steht "At the gym right now? 30 min". Wer regelmäßig trainiert, sieht zuerst 30 Minuten mit den eigenen Geräten. Fahrrad und Rudergerät gelten ab jetzt als Geräte. Die Auswahl trifft weiter nur eine Stelle, damit Home, Workout, Widget und Uhr das Gleiche zeigen.

| Vorher | Nachher |
|---|---|
| "Aerobic intervals / Builds aerobic fitness / 23 min" | "Full body · 15 min / Right here, no equipment. It starts light." |

**Aufwand:** L. **Risiko:** Im Gym fehlt in alten App-Versionen das Fahrrad, bis jemand aktualisiert.

**Stand bei Dominik:** Fahrrad und Rudergerät sind dort schon richtig markiert. Das kommt erst an, wenn der Server neu bereitgestellt ist.

**Daran merken wir es:** Im Probelauf mit 13, 15, 17 und 21 Jahren kommt nie ein Gerät vor, das niemand genannt hat.

**Braucht dein OK (Entscheidung 5):** Die ersten zwei Workouts dauern höchstens 30 Minuten. Das ändert deine Regeln zu Längen und Gym-Tagen vom 19. und 27.11.2026. Vorher muss der Probelauf sauber sein.

---

### 4. Home: eine Seite, eine Karte

**Bildschirm und Datei:** Home, `HomeView.swift`, neu `NowCard.swift`

**Problem:** Home hat zwei Seiten zum Wischen, drei bunte Türen und dazu eine Leiste mit den gleichen Zielen (gesehen, F014). Am ersten Tag sind es vier farbige Karten und 13 Dinge zum Antippen (gezählt). Der funktionierende Check-in liegt auf der Seite, die niemand sieht. Bist du krank oder verreist, führt "Check in" auf eine Seite ohne Knopf (B002, nur im Code gesehen).

**Wen es trifft:** Alle, jeden Tag. Am meisten die Jüngeren, die nur das Erste antippen.

**Lösung:** Eine Seite von oben nach unten.

1. Datum und Name.
2. Eine Karte mit dem, was jetzt dran ist, und einem dunklen Knopf.
3. Zwei ruhige Knöpfe: "Something hurts" und "Change today".
4. "Today": was erledigt ist und was noch kommt.
5. "Next": morgen und das nächste Spiel.
6. Höchstens eine Nachricht. Gesundheit geht immer vor.

Eine feste Rangfolge entscheidet, welche Karte gewinnt. Pause, Krankheit und Schmerz stehen ganz oben. Titel, Satz und Knopf gehören fest zusammen. So kann kein Knopf mehr ins Leere führen.

| Vorher | Nachher |
|---|---|
| "Your recovery is 11 %. Start with a 30-second check-in — today's plan is built from it." | "How are you today? / A few quick questions. Then your training fits you." |

**Aufwand:** L. **Risiko:** Zwei Zustände gleichzeitig zeigen die falsche Karte, zum Beispiel Spiel und Knieschmerz. Jedes solche Paar bekommt einen Test.

**Daran merken wir es (Ziel):** Nach drei Sekunden Hinschauen nennen alle Tester den richtigen Knopf.

**Braucht dein OK (Entscheidung 3):** Dein Notizbuch V10 vom 8.12.2026 legt zwei Seiten zum Wischen und drei Türen fest.

---

### 5. Der erste Satz sagt, was zu tun ist

**Bildschirm und Datei:** laufendes Workout, `LiveSessionView.swift`, `LiveSet.swift`, Übungstexte

**Problem:** Die erste Übung zeigt eine Figur, "World's Greatest Stretch", "5 reps" und "Complete set" (gesehen). Dass beide Seiten dran sind, steht nirgends (F098, F146). Unter der Figur steht ein Trainerhinweis, keine Anleitung. Der große Knopf heißt mal "Complete set", mal "Start", mal "Done". Auf dem Fahrrad steht "Hold" (N035).

![Die allererste Übung: "5 reps", kein Wort zur zweiten Seite](shots/fresh/first-en/083-firstworkout-0.jpeg)

**Wen es trifft:** Alle, die noch nie im Gym waren.

**Lösung:** Beim ersten Mal stehen drei kurze Schritte unter dem Namen. Darunter groß "8 times" und ein Satz, was zu tun ist. Der große Knopf hat feste Namen: "Start", "Done", "Skip rest", "Finish". Er bleibt immer am gleichen Platz. "Something hurts?" ist immer zu sehen, auch nach dem letzten Satz. Dort fehlt es heute (N039, gesehen). Die Schritte verschwinden, wenn du die Übung kennst.

| Vorher | Nachher |
|---|---|
| "5 reps" | "8 times" |
| "Back leg long and strong" | Beispiel Kniebeuge: "1 Feet shoulder-width apart. 2 Squat down. Heels stay on the floor. 3 Stand back up." |
| "Complete set" | "Done", davor "Do it 8 times, then tap Done." |

**Aufwand:** M bis L, weil die kurzen Schritte in sieben Sprachen geschrieben werden müssen. **Risiko:** Die erste Übung hat mehr Wörter als heute, 45 statt 22. Das ist Absicht und nur einmal so.

**Daran merken wir es (Ziel):** Acht von zehn Testern machen die richtige Bewegung in der richtigen Anzahl.

**Braucht dein OK (Entscheidung 13):** Am 29.11.2026 war dir das Workout zu voll. Schau dir diese eine Seite deshalb genau an.

---

### 6. Beim ersten Start geht nichts von selbst auf

**Bildschirm und Datei:** erster Start, `WinterIcon.swift`, `WhatsNew.swift`, `MainTabView.swift`

**Problem:** Das Erste, was jemand von Dezember bis Februar sieht, ist eine Meldung von Apple: "You have changed the icon for ATHLE" (gesehen in drei Aufnahmen, F318, F320). Nach der Führung legt sich noch eine Seite zu Apple Health über Home. Nach Health wurde in der Einrichtung schon gefragt (gesehen, F272). "What's new" ist auch für Leute vorgesehen, für die alles neu ist (F027, nur im Code gesehen).

![Der erste Bildschirm der App im Dezember](shots/fresh/first-en/001-onb--T--ATHLE--143-174-114x31.jpeg)

**Wen es trifft:** Alle Neuen.

**Lösung:** Das Winter-Symbol kommt nur nach einem Ja. Nach der ersten Woche fragt Home einmal danach. Wer es schon hat, behält es. "What's new" erscheint nur nach einem Update. Die Health-Seite kommt nicht mehr von selbst. Am zweiten Tag steht bei der Schlaffrage "Fill in from Apple Health".

| Vorher | Nachher |
|---|---|
| "You have changed the icon for ATHLE" | nichts; später "Snow on your ATHLE icon?" mit "Use it" und "No thanks" |

**Aufwand:** S. **Risiko:** klein. Weniger Leute sehen den Schnee.

**Daran merken wir es:** In einem Test mit Datum im Dezember liegt nichts über der ersten Seite.

**Braucht dein OK (Entscheidung 16):** Das Winter-Symbol kommt seit dem 7.12.2026 von selbst. "What's new" erscheint seit dem 16.12.2026 auch beim ersten Start.

---

### 7. Nach Krafterfahrung fragen, unter 14 vorsichtig

**Bildschirm und Datei:** Einrichtung und Ende des Workouts, `TrainingExperience.swift`

**Problem:** Niemand fragt danach. "Me" zeigt "Not set", aber die Auswahl hat schon einen Haken bei "Some experience" (gesehen, F099). Genau so rechnet auch der Plan (nur im Code gesehen). In Dominiks Probelauf bekamen ungefragte Anfänger in vier Wochen 251 Arbeitssätze statt 107. Wer "New to lifting" wählt, bleibt das für immer (F300, nur im Code gesehen).

**Wen es trifft:** Anfänger, am meisten zwischen 13 und 16.

**Lösung:** Eine Frage in der Einrichtung mit drei Antworten und dem kleinen Link "Not sure". "Not sure" startet wie "I'm new to it". Unter 14 trainieren alle auf der Anfängerstufe, egal was sie antippen. Ab 14 wird neu gefragt. Nach 26 Wochen und 30 Workouts kommt nach einem fertigen Workout: "Ready for a bit more?"

| Vorher | Nachher |
|---|---|
| "Training experience · Not set" | "How long have you done strength training? / It sets how much you start with." |

**Aufwand:** S bis M. **Risiko:** Manche 13-Jährige, die ATHLE schon nutzen, bekommen leichtere Workouts als heute. Das ist gewollt.

**Stand bei Dominik:** Frage und Speicherung sind dort zum größten Teil gebaut. Es fehlt die Regel für unter 14. Seine Karte auf Home sollte an das Ende eines Workouts wandern.

**Daran merken wir es:** Mit 13 Jahren führt jede der drei Antworten zum gleichen Workout.

**Braucht dein OK (Entscheidung 5):** Heute zählt nur, was jemand selbst einstellt.

---

### 8. Wörter unter den Symbolen der unteren Leiste

**Bildschirm und Datei:** alle vier Hauptseiten, `DesignV8.swift` (PillTabBar)

**Problem:** Unten stehen vier Symbole ohne ein Wort. Twin hat zwei Figuren als Symbol, Campus ein Buch. Die Leiste ist durchsichtig und liegt auf dem Text (gesehen, F015, F321). Tippst du auf die Seite, auf der du schon bist, passiert nichts (B040, nur im Code gesehen).

**Wen es trifft:** Alle Neuen.

**Lösung:** Unter jedem Symbol steht das Wort. Die Leiste bekommt einen festen Hintergrund, nichts scheint mehr durch. Ein zweiter Tipp springt nach oben. Twin bekommt eine einzelne Figur.

| Vorher | Nachher |
|---|---|
| vier Symbole ohne Wort | "Home · Twin · Campus · Workout" |

"Twin" bleibt, bis der Namenstest entschieden hat (Punkt 23).

**Aufwand:** S. **Risiko:** Lange Wörter bei sehr großer Schrift.

**Daran merken wir es (Ziel):** Sechs von acht Testern finden ihren Schlaf mit dem ersten Tipp.

**Dein OK:** Nur kurz abnicken. Es steht bei den kleinen Entscheidungen.

---

### 9. Zwei Sicherheitsfragen vor dem Training, Check-in mit 3 Seiten

**Bildschirm und Datei:** Check-in, `CheckInCard.swift`, dazu die Uhr

**Problem:** Der Check-in hat 8 Seiten, Schmerz kommt erst als sechste (gesehen, F055). Du kannst ein Workout auch ohne Check-in starten. Dann fragt niemand nach Schmerzen. Nach "Moderate" beim Muskelkater und "Stressed" sagt ATHLE "You're feeling good — train as planned." (gesehen, N027). Das kann auch nach "krank" noch kommen (B067). Schließt du den Check-in zu früh, geht gemeldeter Schmerz verloren (B065). Die letzten zwei haben wir nur im Code gesehen.

**Wen es trifft:** Alle, die Schmerzen haben oder krank sind. Und alle, denen 8 Seiten vor 15 Minuten Training zu viel sind.

**Lösung:**

- **Ohne Check-in:** Vor jedem Start kommt eine Seite mit zwei Fragen. Sie lässt sich nicht überspringen, nichts ist vorgewählt. Das gilt für jeden Weg ins Workout, auch auf der Uhr.
- **Der Check-in:** drei Seiten. Erst diese zwei Fragen, dann Schlaf, dann Energie, Muskelkater und Stress.
- **Schmerz** wird gespeichert, sobald du weitergehst.
- **Das Ergebnis** nennt, was du gesagt hast, und zeigt dein Workout.

| Vorher | Nachher |
|---|---|
| 8 Seiten | "Anything wrong today? / Does anything hurt? / Are you sick, or told to rest?" |
| "You're feeling good — train as planned." | "Go lighter today / You said you feel low. / Upper body · 20 min (was 30 min)" |

**Aufwand:** M. **Risiko:** Jemand tippt zweimal "No", ohne zu lesen. Darum bleibt der Schmerzknopf im Workout.

**Daran merken wir es:** Jeder Weg ins Workout zeigt im Test die zwei Fragen. Schließen verliert nie eine Schmerzmeldung.

**Braucht dein OK (Entscheidung 6):** Am 28.11.2026 hast du eine Frage pro Seite festgelegt. Ehrlich dazu: Die Zahl der Antworten sinkt kaum. Wir schätzen 11 statt 16 Tipps.

---

### 10. "Something hurts" auf Home, Body und Workout

**Bildschirm und Datei:** neue Schmerzseite, dazu `DailyLoop.swift`, `TellView.swift`, `LiveSessionView.swift`

**Problem:** Außerhalb eines Workouts gibt es keinen Knopf für Schmerz. Der Weg führt durch den Check-in und braucht etwa 16 Tipps (geschätzt). Schreibst du bei Tell ATHLE "It hurts" ohne Körperteil, kommt kein Sicherheitshinweis (F189, der Satz wurde ausgeführt). Bei Brustschmerz im Workout kommt derselbe Hinweis wie beim Knie, mit "Alles gut, weitermachen" (gesehen, F244).

**Wen es trifft:** Alle mit Schmerzen, am stärksten die ernsten Fälle.

**Lösung:** Eine einzige Schmerzseite, überall gleich.

- Knöpfe auf Home, Body und Workout. Auch Suche und Tell ATHLE führen dorthin.
- Kopf und Brust stehen oben. Dann kommen die anderen Stellen und die Stärke in drei Stufen.
- Die Seite sagt, ob dein Team das sehen kann.
- Eine zweite Meldung kommt dazu und löscht die erste nicht.
- Kopf pausiert das Training. Für Versehen gibt es "Tapped by mistake".
- Brustschmerz beendet das Workout und öffnet die Hilfeseite mit dem Notrufknopf.

| Vorher | Nachher |
|---|---|
| kein Knopf | "Something hurts" |
| "Pain reported" | "Still hurts: Knee" |
| bei Brustschmerz "It's fine, keep going" | "Chest pain needs checking. Tell an adult now." |

**Aufwand:** M. **Risiko:** Mehr Meldungen wegen Muskelkater. Dagegen steht "Not normal sore muscles." Zu viele Meldungen sind der harmlosere Fehler.

**Stand bei Dominik:** Seine Startsperre liegt dahinter. Die Knöpfe fehlen dort.

**Daran merken wir es (Ziel):** Alle Tester mit der Aufgabe "Dein Knie tut weh" finden den Knopf.

**Braucht dein OK (Entscheidung 8):** Schmerz- und Notfalltexte sind bei dir festgeschrieben. Vor dem Einbau liest eine Fachperson aus der Medizin jede Zeile.

---

### 11. "Rücken" statt "Zurück", keine halb englischen Texte

**Bildschirm und Datei:** Schmerzliste und alle Sprachen, `DailyLoop.swift`, Ordner `l10n/`, `tools/l10n.mjs`

**Problem:** In der deutschen Schmerzliste steht zwischen Arm und Bauch das Wort "Zurück" (gesehen, N042, N052). Gemeint ist der Rücken. Im Italienischen ist es genauso falsch. In vier anderen Sprachen ist es umgekehrt: Dort heißt der Zurück-Knopf wie das Körperteil (in den Dateien geprüft). Dazu bleiben Texte halb englisch: "Good morning" auf Home, "6 reps" als größter Text im Workout, und bei jeder Übung "2 sets of 6 reps" (gesehen). In der Wochenansicht heißt der Donnerstag "Machen", weil "Do" als englisches Wort übersetzt wurde (gesehen). Auch die Schmerzwarnung mischt die Sprachen, etwa "Dein knee tut wieder weh" (B120).

![Deutsche Schmerzliste: "Zurück" statt "Rücken"](shots/fresh/fresh-de-u16-small/092-firstworkout-13.jpeg)

**Wen es trifft:** Alle, die ATHLE nicht auf Englisch nutzen. Am schlimmsten ist es für jemanden mit Rückenschmerzen.

**Lösung:** Drei englische Texte statt einem: "Back" für das Körperteil, "Go back" für den Knopf, "From behind" für die Ansicht der Figur. Schmerzsätze werden als ganze Sätze übersetzt und nie aus Teilen gebaut. Ein Test vergleicht alle sieben Sprachen.

| Vorher | Nachher |
|---|---|
| "Zurück" | "Rücken" |
| "Dein knee tut wieder weh" | "Tut noch weh: Knie" |
| "22. Dez. · Good morning" | "22. Dez. · Guten Morgen" |
| "2 sets of 6 reps" | "2 Sätze mit 6 Wiederholungen" |
| "Machen 24" in der Woche | "Do 24" |

**Aufwand:** S für "Rücken", M für den Rest. **Risiko:** klein. Erst nach Dominiks Arbeitsstand anfangen, weil dort dieselben Sprachdateien neu gebaut werden.

**Daran merken wir es:** Der Test findet in keiner Sprache dasselbe Wort für Körperteil und Knopf.

**Dein OK:** nicht nötig. Die neuen Schmerzsätze gehören zu Punkt 10.

---

### 12. Body am ersten Tag ohne Striche und Nullen

**Bildschirm und Datei:** Twin, künftig Body, `AcademyHomeView.swift`, `TwinStageViews.swift`

**Problem:** Minuten nach der Einrichtung steht dort "1 week of your data", "Learning", ein Strich, "0.0" und dreimal eine 1 (gesehen, F066, F072, B118). Niemand erklärt die 1. Sie bedeutet "bereit", obwohl nichts eingetragen ist. Zwei Texte stoßen aneinander. Auf dem kleinen iPhone liegen sie auf Deutsch ganz übereinander (gesehen, N012, N043).

![Twin am ersten Tag, ohne einen einzigen Eintrag](shots/fresh/first-en/040-day1-academy.jpeg)

**Wen es trifft:** Alle Neuen ohne Daten.

**Lösung:** Jede Zeile zeigt einen echten Wert oder sagt, wann er kommt. Leere Kacheln erscheinen nicht. "Something hurts" steht direkt unter der Figur.

| Vorher | Nachher |
|---|---|
| "Sleep · learning / Learning" | "Sleep · After your first check-in" |
| "Recovery –" | "Recovery · After a week of full check-ins" |
| "Legs 1, Core 1, Upper body 1" | "Muscles · After your first workout" |

**Aufwand:** S. **Risiko:** Die Seite wirkt kurz. Das ist gewollt.

**Stand bei Dominik:** Die drei Einsen und "1 week of your data" sind dort schon weg.

**Daran merken wir es:** Kein Zustand zeigt einen Strich, eine Null oder "Learning".

**Braucht dein OK (Entscheidung 4):** V10 vom 8.12.2026 zeigt immer alle vier Werte und alle Kacheln.

---

### 13. Wörter vor Zahlen, eine Seite für Recovery

**Bildschirm und Datei:** Body, `BodyScores.swift`, `BodyScoresViews.swift`, `TwinReadings.swift`

**Problem:** Auf einem Bild stehen Stunden, Prozent, eine Skala bis 10 und eine bis 4 (gesehen). Bei den Muskeln ist 1 gut und 4 müde, also umgekehrt, als viele es erwarten. Für Recovery gibt es zwei Seiten, und sie können sich widersprechen: "Low" außen, "Recovered" einen Tipp tiefer (B222, nur im Code gesehen). In Dominiks Probelauf kam bei 3 Stunden weniger Schlaf und einem miesen Gefühl trotzdem 68 % "Recovered" heraus.

**Wen es trifft:** Alle, die mit den Zahlen nichts anfangen können. Erfahrene sollen ihre Zahlen behalten.

**Lösung:**

- Body zeigt Wörter: "Good", "OK" oder "Low". Die Grenzen bleiben gleich.
- Am Ende der Seite steht "Detail" mit "Short" und "Full". Mit "Full" steht jede Zahl neben ihrem Wort.
- Es gibt nur noch eine Seite für Recovery. Dort steht der Prozentwert immer.
- Fühlst du dich deutlich schlechter als sonst, steht nie "Good" da.
- Die Zeile "up 40 %" zum Vier-Wochen-Schnitt fällt weg.

| Vorher | Nachher |
|---|---|
| "Recovery 11 %" | "Recovery · Low", mit "Full": "Low · 11 %" |
| "Legs 3, Core 1, Upper body 1" | "Muscles · Legs tired" |
| "Strain" mit Zahl von 0 bis 10 | "Trained today · A lot" (Name erst nach dem Test) |
| 50 Wörter Erklärung | "How rested you are this morning, compared with your normal." |

**Aufwand:** M. **Risiko:** Viele ändern nie eine Einstellung. Darum muss "Short" allein gut genug sein.

**Daran merken wir es (Ziel):** Sieben von acht Testern lesen "Legs tired" und sagen, dass sie heute keine Kniebeugen machen würden.

**Braucht dein OK (Entscheidung 4):** Du hast am 8.12.2026 die Zahlen auf dem Körper gewollt. Sie bleiben, aber einen Tipp entfernt oder mit "Full". Ob diese Werte für Jugendliche geprüft sind, wissen wir nicht. Wir haben keine Quelle dafür gefunden.

---

### 14. Die 25 schwersten Texte neu

**Bildschirm und Datei:** vor allem Gründe und Erklärungen, `PlanExplanation.swift`, `SessionBuilder.swift`, `BodyScoresViews.swift`

**Problem:** Der längste Satz hat 45 Wörter (nur im Code gesehen). Dazu kommen Trainerwörter wie "anchor lifts", "programmed" und "Anaerobic" (gesehen). Ein Satz widerspricht sich sogar: "upper body not trained in two weeks" steht neben "34 pushing sets this week" (gesehen, N083).

**Wen es trifft:** Am meisten 13- bis 15-Jährige und alle, die Übersetzungen lesen.

**Lösung:** Eine kurze Aussage vorn. Der genaue Grund liegt unter "How this works". Die 25 Texte schrumpfen zusammen von 735 auf 290 Wörter (gezählt).

| Vorher | Nachher |
|---|---|
| "Your sport isn't giving you enough aerobic intervals right now, so this is a programmed conditioning session." | "This builds your endurance. Your other training has too little of it right now." |
| "Light enough for perfect form — stop with 3–4 reps left." | "Go light and move well. Stop when you could still do 3 or 4 more." |
| "From your own data: your last nights were short for you, so it's a bit shorter with nothing all-out." | "Easier today, you slept less than usual." |

**Aufwand:** M, in sieben Sprachen. **Risiko:** Ein kurzer Satz sagt weniger als die Regel dahinter. Der Rest ist einen Tipp entfernt.

**Daran merken wir es (Ziel):** Fünf von sechs Testern sagen in eigenen Worten, was gemeint ist.

**Dein OK:** nicht nötig.

---

### 15. Eine Vorschau, aus der du starten kannst

**Bildschirm und Datei:** Vorschau, `HomeView.swift`, `PlanViews.swift`, `WorkoutCustomizeViews.swift`

**Problem:** "Start" steht unter allen Übungen. Bei einem Workout musste man dreimal weiterscrollen (gesehen, F086). "Why this plan?" kann bis zu 17 Gründe hintereinander zeigen (nur im Code gesehen). "Edit exercises" öffnet bei manchen Workouts eine andere Liste als die gezeigte (B092, nur im Code gesehen). "Train as planned instead" ändert auf dem aufgenommenen Bildschirm fast nichts (gesehen, N076).

**Wen es trifft:** Alle, die vorher wissen wollen, was kommt.

**Lösung:** "Start" bleibt unten fest stehen. Oben stehen Minuten, Zahl der Übungen und was du brauchst. "Why this one?" gibt drei oder vier Antworten, Schmerz immer zuerst und ungekürzt. Bearbeiten beginnt immer mit genau diesem Workout und gilt für heute. Danach steht dort "Undo" und "Keep this workout".

| Vorher | Nachher |
|---|---|
| "Gym development day" | "Upper body / 30 min · 5 exercises" |
| "Preview" | "See exercises" |
| "Movement prep", "Main strength" | "Warm-up", "Workout" |

**Aufwand:** L. **Risiko:** Wer ATHLE schon nutzt, übersieht, dass eine Änderung nur für heute gilt. Der Hinweis steht direkt an der Übung.

**Daran merken wir es:** Vorschau und Workout zeigen in jedem Test die gleichen Übungen.

**Dein OK:** Nur kurz abnicken. Es betrifft deine Regel vom 8.12.2026 zum Bearbeiten.

---

### 16. Ende: nichts vorgewählt, dann das Ergebnis

**Bildschirm und Datei:** Ende des Workouts, `LiveSessionView.swift`, `GymStore.swift` Zeile 226

**Problem:** Bei "How hard was that?" ist die 6 schon gewählt (gesehen, F103, F149). Wer nur auf Speichern tippt, meldet eine Anstrengung, die niemand genannt hat. Dein Ergebnis steht darunter auf derselben Seite. Ein Workout, das nur geöffnet wurde und keinen sichtbaren Satz hat, zählt außerdem mit und startet eine Serie (gesehen, N010, N078).

**Wen es trifft:** Alle, denn die Antwort steuert die nächsten Tage.

**Lösung:** Seite 1 fragt mit fünf Sätzen, nichts ist gewählt, "Skip" ist erlaubt. Wer lieber eine Zahl nimmt, tippt auf "Pick a number instead". Seite 2 zeigt, was du geschafft hast und was als Nächstes kommt. Ohne Antwort gelten schwere Beinübungen vorsichtshalber als hart. Ein Workout ohne einen einzigen Satz zählt nicht.

| Vorher | Nachher |
|---|---|
| "6 of 10", vorgewählt | "Very easy · Easy · Medium · Hard · As hard as I can" |
| Ergebnis klein unter der Frage | "First workout done. / 15 min · 5 exercises / Next: Thursday, 30 min." |

**Aufwand:** M. **Risiko:** Mehr Leute überspringen die Frage. Eine fehlende Antwort ist besser als eine erfundene.

**Stand bei Dominik:** Die Vorauswahl ist dort weg, Überspringen geht.

**Daran merken wir es:** Es gibt keine gespeicherte Anstrengung mehr, die niemand angetippt hat.

**Braucht dein OK (Entscheidung 13):** Der Bauplan sagt in Abschnitt 15, dass ein Workout nur mit der einen Frage endet. Die Reihe von 0 bis 10 ist vom 1.12.2026.

---

### 17. Hilfe beim ersten Gewicht

**Bildschirm und Datei:** laufendes Workout, `LiveSessionView.swift`, `ProgressionEngine.swift`

**Problem:** Beim ersten Mal steht bei Gewicht "None". Niemand sagt, womit du anfängst oder ob die Zahl eine oder zwei Hanteln meint. Für 60 kg brauchst du 24 Tipps (F102, F147, alles nur im Code gesehen).

**Wen es trifft:** Anfänger. Und Erfahrene, die ein hohes Gewicht eintragen wollen.

**Lösung:** Die erste Karte heißt "Find your weight" und lässt dich leicht beginnen. Du kannst das Gewicht eintippen. In der Pause fragt ATHLE, wie das Gewicht war. Bei "Too light" schlägt die App einmal pro Workout einen kleinen Schritt mehr vor. In den zehn Tagen nach Schmerzen gibt es das nicht.

| Vorher | Nachher |
|---|---|
| "Weight: None" | "Find your weight / Take the lightest dumbbell. It should feel easy." |
| nichts in der Pause | "How was the weight? Too light · Just right · Too heavy" |

**Aufwand:** L. **Risiko:** Jemand tippt "Too light", um stark zu wirken. Darum nur ein Schritt pro Übung. Vor dem Bauen kommt ein Test auf Papier.

**Daran merken wir es (Ziel):** Alle Anfänger im Test beginnen leicht und speichern ein wahres Gewicht.

**Braucht dein OK (Entscheidung 14):** Heute steigt das Gewicht erst nach zwei gleichmäßigen Workouts. Eine Fachkraft für Krafttraining soll die neue Regel vorher lesen.

---

### 18. Tauschen oder auslassen mit zwei Tipps

**Bildschirm und Datei:** laufendes Workout, `LiveSessionView.swift`, `SessionLogger.swift`

**Problem:** Tauschen und Auslassen stecken hinter den drei Punkten. Nach dem ersten Satz geht Tauschen gar nicht mehr. Eine ausgelassene Übung kannst du nicht nachholen. Dort steht dann "Every set done." (B073, B075, B076, B082, alles nur im Code gesehen.)

**Wen es trifft:** Alle in einem vollen Gym.

**Lösung:** Links unten steht immer "Swap or skip", rechts "Something hurts?". Ein Tipp öffnet fünf klare Gründe. Es geht auch nach dem ersten Satz, und fertige Sätze bleiben erhalten.

| Vorher | Nachher |
|---|---|
| drei Punkte ohne Wort | "Swap or skip" |
| Tauschen nur vor dem ersten Satz | "It's taken. Do it later · Swap for something else · It's too hard · Skip it today · Something hurts" |

**Aufwand:** L. Die App merkt sich Sätze heute nach ihrem Platz in der Liste. Das muss zuerst umgebaut werden. **Risiko:** Häkchen landen an der falschen Übung. Darum kommen die Tests vor dem Bildschirm.

**Stand bei Dominik:** Getauschte und ausgelassene Übungen überstehen dort einen Neustart der App.

**Daran merken wir es (Ziel):** Acht von zehn Testern lösen "Die Bank ist besetzt" ohne Hilfe.

**Braucht dein OK (Entscheidung 13):** Am 29.11.2026 hast du diese Funktionen hinter die drei Punkte gelegt.

---

### 19. "Change today" statt "Normal day"

**Bildschirm und Datei:** Home und Workout, `HomeView.swift`, `DayStatus.swift`

**Problem:** Oben steht "Normal day" mit einer Sonne (gesehen). Das sieht nach Wetter aus, nicht nach einem Knopf. Dahinter steckt ein Sicherheitsproblem: Nach einer Kopfverletzung hebt einmal Speichern die Trainingspause auf, ohne Frage nach dem Arzt (B150, nur im Code gesehen, auch bei Dominik noch offen).

**Wen es trifft:** Alle, bei denen heute etwas anders ist. Am schwersten jemanden mit einer Kopfverletzung.

**Lösung:** Ein Knopf "Change today" unter der Karte. Er öffnet eine kurze Liste. Oben erscheint nur noch etwas, wenn der Tag nicht normal ist, zum Beispiel "Sick" oder "Paused". "Paused" öffnet nur die Seite zur Kopfverletzung. Dort endet die Pause erst, wenn ein Arzt sein OK gegeben hat.

| Vorher | Nachher |
|---|---|
| "Normal day" | "Change today" |
| "What kind of day is it?" | "What's different today? / Can't train today · Less time today · Practice or game is different · I already trained · I'm sick · Travel or holiday · Something else · Another day" |

**Aufwand:** M. **Risiko:** Zwei ruhige Knöpfe nebeneinander können verwechselt werden. Ein kurzer Blicktest entscheidet.

**Daran merken wir es (Ziel):** Sechs von acht Testern lösen "Du kannst heute nicht trainieren" mit dem ersten Tipp.

**Braucht dein OK (Entscheidung 3):** Der Knopf oben gehört zur Leiste vom 9.12.2026. Die Reparatur von B150 braucht kein OK und sollte nicht darauf warten.

---

### 20. Erstes Spiel und Trainingstage mit Uhrzeit

**Bildschirm und Datei:** Home, Trainingstage und Spiele, `ScheduleViews.swift`, `CompetitionViews.swift`

**Problem:** Am ersten Tag bietet Home keinen Weg, ein Spiel einzutragen (gesehen, F210). Eine Uhrzeit für das Teamtraining lässt sich nirgends von Hand eingeben. Ein Spiel ohne Uhrzeit heißt "12:00 AM" (B154). Vor der Saison fehlen eingetragene Trainingstage im Kalender (B096, B155). Die letzten drei haben wir nur im Code gesehen.

**Wen es trifft:** Alle mit einem Team, aber ohne verbundenen Kalender.

**Lösung:** Auf Home steht immer eine Zeile für das nächste Spiel. Die Seite "Practice days" fragt zuerst nach den Tagen, dann nach Uhrzeit und Länge. Der Kalender kommt danach. Ein Spiel ohne Uhrzeit zeigt nur den Tag. Eingetragenes Training steht überall, auch vor der Saison.

| Vorher | Nachher |
|---|---|
| nichts | "Next game · Add" |
| "Match · 12:00 AM · home" | nur der Tag, ohne Uhrzeit |
| "Pick your team calendar on this phone and games, practices and cancellations come in by themselves." | "When do you practice?", danach "Practice · Add time" |

**Aufwand:** M. **Risiko:** Wer allein trainiert, fühlt sich nicht gemeint. Dafür gibt es "I train on my own". Zwei Trainings an einem Tag bleiben vorerst unmöglich, das trifft vor allem Schwimmer.

**Daran merken wir es (Ziel):** Sechs von acht Testern tragen das Spiel am Samstag ohne Hilfe ein.

**Dein OK:** nicht nötig.

---

### 21. Campus: eine Lektion zuerst, Antwort im ersten Satz

**Bildschirm und Datei:** Campus, `CampusPage.swift`, `CampusReader.swift`, Lektionstexte

**Problem:** Am ersten Tag füllt eine persönliche Frage den Bildschirm. Die erste Lektion liegt halb unter der Leiste (gesehen, F219). Die Nutrition-Kachel steht vorn, aber keine Lektion darin lässt sich öffnen (gesehen, F218). Eine aufgenommene Lektion hat 599 Wörter (gezählt). Der Titel in der Liste passt nicht zu dem, was aufgeht: "How training makes you better · 3 min" öffnet "You get fitter after training, not during it · 6 min" (gesehen, B131). Beim Scrollen läuft Text unter die Uhr (gesehen, N011, N062).

**Wen es trifft:** Alle Neuen, am meisten die Jüngeren.

**Lösung:** Oben steht genau eine Lektion. Darunter vier Kacheln, der Rest liegt unter "More". Jede Lektion hat eine Frage als Titel, und der erste Satz ist die Antwort. Dann kommen ein kurzer Text, ein Bild und eine Frage. Alles Weitere öffnet "Read the rest". Sicherheitstexte bleiben immer ganz sichtbar. Nutrition wird wieder eine Kachel, sobald sich dort eine Lektion öffnen lässt. Gelöscht wird nichts.

| Vorher | Nachher |
|---|---|
| "Keep growing. 0 of 116 lessons learned." | "Short lessons" |
| "How training makes you better" | "When do you actually get fitter? / Not while you train." |

**Aufwand:** M für die Seite. L für 91 Lektionen in sieben Sprachen. **Risiko:** Ein kurzer Satz verspricht mehr als die Lektion. Unsere Sätze sind Entwürfe. Etwa 60 von 91 wurden noch nicht mit ihrer Lektion verglichen. Das muss ein Mensch tun.

**Daran merken wir es (Ziel):** Sechs von acht Testern öffnen die Lektion in 10 Sekunden und sagen danach ihren Kern.

**Braucht dein OK (Entscheidung 15):** Es ändert die vier Bereiche vom 8.12.2026 und den Aufbau aus deiner Campus-Vorgabe vom 9.12.2026. Es ändert auch "quality over quick" vom 18.11.2026.

---

### 22. Workout-Seite: die ganze Woche sichtbar

**Bildschirm und Datei:** Workout, `WorkoutTabView.swift`, `PushUpViews.swift`

**Problem:** Unter dem heutigen Workout kommt erst die große Karte für Liegestütze. Die Woche beginnt am ersten Tag unter der Leiste, bei der Demo-Person erst unterhalb des Bildschirms (gesehen, F123). Von sieben Tagen passen nur etwa zwei ins Bild. Darunter liegen fünf Abschnitte.

**Wen es trifft:** Alle, die wissen wollen, was am Donnerstag kommt.

**Lösung:** Oben die gleiche Karte wie auf Home. Direkt darunter alle sieben Tage in einer Zeile. Dann ein paar einfache Zeilen. Liegestütze werden eine Zeile mit "+10". Das Diagramm ist einen Tipp entfernt.

| Vorher | Nachher |
|---|---|
| "Edit week" | "Change your week" |
| "Other workouts" | "Train something else" |
| "Training calendar" | "Calendar" |

**Aufwand:** M. **Risiko:** Wer die Liegestütze mag, scrollt ein Stück. "+10" bleibt mit einem Tipp erreichbar.

**Daran merken wir es (Ziel):** Tester beantworten "Was trainierst du am Donnerstag?", ohne zu suchen.

**Dein OK:** Nur kurz abnicken. Die Karte für Liegestütze ist vom 29.11.2026, die sieben Kacheln vom 27.11.2026.

---

### 23. Twin wird Body, ATHLE spricht

**Bildschirm und Datei:** ganze App, Ordner `l10n/`, `AcademyHomeView.swift`, dazu die Uhr

**Problem:** 58 Texte enthalten "twin". In etwa 24 davon handelt er wie eine zweite Person neben ATHLE (gezählt). Das Symbol zeigt zwei Figuren (gesehen). "Talk to ATHLE" öffnet eine Seite mit dem Namen "Tell ATHLE". Die letzte Zeile heißt "Extra information" und verrät nicht, was drin ist (gesehen, F069, F073).

**Wen es trifft:** Neue, die unter "Twin" ihren Schlaf nicht vermuten. Das ist eine Annahme, darum testen wir zuerst.

**Lösung:** Erst testen, dann einmal umbenennen. 16 Leute zwischen 13 und 20, die Hälfte auf Deutsch, probieren die Namen aus. Fällt "Body" durch, bleibt "Twin" mit einer Figur als Symbol. Alte Namen bleiben für immer Suchwörter. Rechtstexte behalten den alten Namen, bis jemand mit Rechtskenntnis sie gelesen hat.

| Vorher | Nachher |
|---|---|
| "Twin" | "Body / How you're doing today" |
| "Your twin needs to get to know you. Start with the five-minute interview." | "3 questions about you" |
| "Extra information" | "What ATHLE knows about you" |
| "Talk to ATHLE" | "Tell ATHLE" |

**Aufwand:** M. **Risiko:** "Körper" klingt im Deutschen eher nach Gewicht als "Body" im Englischen. Genau das prüft der Test.

**Daran merken wir es (Ziel):** Höchstens eine von acht Personen denkt bei "Body" an Gewicht, Aussehen oder Diät.

**Braucht dein OK (Entscheidung 10):** Der Name steht seit dem 18.11.2026 fest und wurde am 27.11. und 8.12.2026 bestätigt. Dominik will ihn behalten. "Tell ATHLE" können wir sofort überall gleich schreiben.

---

### 24. Der Abend fragt, was du gemacht hast

**Bildschirm und Datei:** Abendfragen, `MindsetViews.swift`, `Mindset.swift`

**Problem:** Ohne eingetragene Trainingstage fragt der Abend nur nach deinem Körper. Dass du beim Training warst, kannst du dort nicht sagen (F032, F131). Mit Training sind es fünf Seiten. Am ersten Abend kann stehen, das Training sei härter als sonst gewesen, obwohl es kein "sonst" gibt (F036). Alles nur im Code gesehen.

**Wen es trifft:** Neue in den ersten Tagen und alle mit wechselndem Plan.

**Lösung:** Weiß ATHLE nichts über den Tag, kommt zuerst "What did you do today?". Zum Training gibt es eine Seite: wie es war und wie hart. Danach eine Frage zum Körper. Am Ende steht, was morgen kommt. Eine Notiz ist freiwillig.

| Vorher | Nachher |
|---|---|
| "How did your body feel?" als einzige Frage | "What did you do today? / Practice · Game · My own workout · Rest day" |
| "Practice felt harder than usual today." am ersten Abend | "Done for today. / Tomorrow: Legs, 25 min." |

**Aufwand:** M. **Risiko:** Weniger Leute schreiben Notizen. Sie sind einen Tipp entfernt.

**Daran merken wir es:** Ein Abend mit Training hat drei Seiten statt fünf. Kein Vergleich mit "sonst" erscheint ohne frühere Abende.

**Dein OK:** Nur kurz abnicken. Die eine Frage pro Seite ist vom 28.11.2026.

---

### 25. Eingeladene und unter 16: keine Sackgasse

**Bildschirm und Datei:** My team und Elternfrage, `TeamViews.swift`, `ParentConsentViews.swift`, `CoachAssignments`, dazu die Einladungsseite im Netz

**Problem:** Wer ohne Konto beitreten will, sieht einen roten Satz und einen grauen Knopf. Einen Knopf zum Anmelden gibt es dort nicht (gesehen, F255). Nach dem Anmelden muss der Code neu eingegeben werden. Schickst du deinen Eltern die Mail, ändert sich auf der Seite nichts (B049). Auf einem neuen Handy gilt das Ja der Eltern nicht mehr (B050). Das Workout vom Coach ist eine kleine Zeile ohne seine Nachricht (F257). Die letzten vier haben wir nur im Code gesehen.

**Wen es trifft:** Die eingeladene Person mit 15 und alle unter 16 in der EU, im EWR und in der Schweiz.

**Lösung:**

- "I have a team code" steht schon auf der ersten Seite. Der Code bleibt gespeichert, bis alles erledigt ist.
- Vor dem Beitritt zeigt eine Seite mit Beispiel genau, was der Coach sieht. Alle heutigen Fakten bleiben.
- Nach der Mail an die Eltern steht dort, dass ATHLE auf die Antwort wartet.
- Ein Ja der Eltern gilt auch auf dem neuen Handy.
- Das Workout vom Coach führt an seinem Tag, nach der Schmerzfrage.

| Vorher | Nachher |
|---|---|
| "Teams need an account — sign in with Apple in Me → Account." | "Join Varsity Soccer / Teams need an account." mit Knöpfen zum Anmelden |
| "Your team name (not your real name)" | "Your team name, not your real name", dazu "Example / Maya · Ready · 3 workouts, 140 min" |
| kleine Zeile mit Titel und "Start" | "From your coach, Eagles U16. 5 exercises, about 15 min." |

Google steht nur dort, wo es für alle geht. Bis Googles Prüfung fertig ist, können sich nur Testpersonen damit anmelden.

**Aufwand:** M, mit Server und Website. **Risiko:** Die Einwilligung wird überflogen. Darum bleiben Beispiel und Schalter, und der Schalter ist aus.

**Daran merken wir es (Ziel):** Alle acht Tester können sagen, was der Coach nicht sieht.

**Braucht dein OK:** Schau dir die fertige Einwilligungsseite einmal an. Dass das Workout vom Coach führt, ist Entscheidung 12. Seit dem 26.11.2026 zeigt Home nur, was ATHLE auswählt.

---

### Kleinigkeiten

Alles S und ohne Entscheidung. Am besten nimmt man sie mit, wenn die Seite ohnehin geändert wird.

| Wo | Heute | Besser | Beleg |
|---|---|---|---|
| Workout, letzte Übung | "Then: rest 15 s", aber keine Pause kommt | "Last set." | gesehen, N036 |
| Workout, Figur | Die Karte ändert bei jedem Schritt ihre Größe | feste Höhe | gesehen, N040 |
| Workout, Figur | Beim Pigeon Stretch liegt ein loses schwarzes Stück unter dem Fuß | Bild neu zeichnen | gesehen, N041 |
| Workout, Figur | Antippen tut nichts | öffnet "How to do it" | im Code, B005 |
| Workout, Ende | Pausenuhr und Mikrofon laufen hinter der letzten Frage weiter | beides stoppt | im Code, B081 |
| Vorschau | Ein Liegestütz heißt "Dumbbell Bench Press (push-up)" | "Push-up" | gesehen, N021 |
| Vorschau | "Throws train power" steht über einem Liegestütz | Satz passend zur Übung | gesehen, N019 |
| Liegestütze | Ein einziger Tag ergibt einen riesigen Balken | Diagramm ab dem zweiten Tag | gesehen, N025 |
| Check-in | "Not sure" beim Schlaf hat das vollste Balken-Symbol | kein Symbol | gesehen, N001 |
| Einrichtung | Beim Fußball stehen Schläger, Puck und Schlittschuhe zur Wahl | nur, was zum Sport passt | gesehen, N006 |
| Reise-Workout | "Kraft ohne Ausrüstung", die erste Hauptübung heißt aber "Kurzhantel-Bankdrücken (Bandpress)" | nur Übungen ohne Geräte, richtiger Name | gesehen, N075 |
| Workout, Deutsch | ATHLEs eigener Vorschlag heißt "Du wählst" | "ATHLEs Vorschlag" | gesehen |
| Einrichtung | Zwei Datumsformen auf einer Karte | eine Form | gesehen, N002 |
| Einrichtung, Deutsch | Der Stürmer heißt "Vorwärts" | "Stürmer" | gesehen, N045 |
| Home | "Tomorrow" öffnet das Workout von heute | öffnet morgen | gesehen, N054 |
| Kalender | Vergangene Spiele zeigen kein Ergebnis | Ergebnis in der Zeile | gesehen, N055 |
| Kalender | "effort 3/5 · went 4/5" | "medium effort, went well" | gesehen, N065 |
| Kalender | "1 games", "1 practices" | Einzahl | im Code, B168 |
| Spiele | "Game · Away · Away at Westfield" | "Away" nur einmal | gesehen, N059 |
| Spiele, Deutsch | "Aufnehmen 2–0–1" für die Bilanz | "Bilanz" | gesehen, N087 |
| Twin | Gewichte wie "22.05 lb" | gerundet | gesehen, N079 |
| Twin | Dieselbe Übung einmal "+8 kg", einmal "+6 kg" | eine Rechnung | gesehen, N086 |
| Twin | HRV 60 auf der Kachel, 52 einen Tipp tiefer | gleicher Wert oder Tage dazuschreiben | gesehen, N069 |
| Campus | Zu Ende gelesen und mit X geschlossen zählt nicht als gelernt | zählt | im Code, B135 |
| Me | "Shared workouts" zeigt "Stop sharing", obwohl nichts geteilt ist | "None" | gesehen, N015 |
| Me | "Coach mode" hat kein Symbol | Symbol ergänzen | gesehen, N016 |
| Erinnerungen | "Smart timing" ist an, obwohl alle Erinnerungen aus sind | erst zeigen, wenn eine an ist | gesehen, N072 |

### Was danach kommt

Diese Punkte haben es knapp nicht in die 25 geschafft: eine kürzere Seite "Me", eine Suche, die in jeder Sprache findet, eine einzige Seite für Pro, Spiele mit dem, was gerade fällig ist, und "What changed" als eine Seite. Dazu zwei mit größerer Wirkung für Erfahrene:

- **Ein lockerer Lauf beendet nicht mehr den Trainingstag** (Entscheidung 11). Heute verlieren Läufer und Schwimmer dadurch ihr Krafttraining. Das ist nur im Code gesehen und braucht vorher Probeläufe.
- **Ein neues Handy macht niemanden zum Anfänger** (F295). Heute geht das Datum verloren, an dem jemand angefangen hat. Auch das ist nur im Code gesehen.

END
