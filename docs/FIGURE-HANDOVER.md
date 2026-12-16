# Übergabe: Übungsfigur, Teil C (jede Übung korrigieren)

Stand 16.12.2026. Für die Session, die auf dem Server weitermacht. Es gelten `CLAUDE.md` und die Regeln unten.
Antworten an den Nutzer auf Deutsch, in Befehlen `$HOME` statt `~`.

## Worum es geht

Die Figur in Bibliothek, Live-Workout und „How to do it“ sah in vielen Übungen falsch aus.

- **Teil A und B sind fertig:** neuer Renderer mit echter Tiefe im flachen Cartoon-Look, in der App eingebaut,
  TestFlight-Build 280 hochgeladen. Er enthält die Animationen Release 3, also noch keinen Block aus Teil C.
- **Teil C läuft:** alle 888 Muster in `content/src/poses/*.js` einzeln ansehen und korrigieren.

Entscheidungen des Nutzers, nicht neu verhandeln:

- Standbilder blenden über, die Bewegung dazwischen wird **nie** abgespielt. Jede Bewegung bekommt so viele Standbilder,
  wie sie braucht (2 bis 8): Gang- und Laufzyklen 4 und mehr, Sprünge mit Absprung, Flug und Landung.
- Höchstens zwei harte Farbtöne, dunkle Linie nur an der Silhouette und wo ein Teil vor dem anderen liegt. Kein rotes
  Muskelleuchten auf der Figur. Die Watch behält den alten Canvas-Renderer.
- Die Animationsdaten bleiben über das Backend aktualisierbar (`content/dist/animations.json`), Format kompatibel.

## Reihenfolge

1. Allgemeine Übungen ohne Sportart: `node tools/patterns.mjs order exercise` (168 Muster). **Hier sind wir.**
2. Ski alpin (`skiing`), dann Eishockey (`ice-hockey`).
3. Übrige Sportarten nach Beliebtheit in USA und Europa: Fußball, American Football, Basketball, Baseball/Softball,
   Volleyball, Tennis, Leichtathletik, Schwimmen, Golf, Ringen, Lacrosse, Rugby, Handball, Feldhockey, dann alle weiteren.

Noch offen sind 533 von 617 Grundmustern, bei etwa 40 je Block rund 14 Blöcke: allgemein 84 (2 Blöcke), Ski und Eishockey 33
(1), die genannten großen Sportarten 178 (5), alle weiteren 238 (6). Die übrigen 271 der 888 Muster sind Varianten und
Partner-Fassungen; sie folgen meist dem Grundmuster, müssen aber mit geprüft werden.

## Erledigt

Muster 1 bis 84 der allgemeinen Liste sind angesehen. Korrigiert sind (samt Varianten und Partner-Fassungen):

- Block 1: push-up, bench-press, back-squat, squat-bodyweight, pull-up-band, acceleration-wall-drill, march, sled-push, sprint,
  lateral-shuffle, shuttle-turn, skater-bound, deceleration-stop, vertical-jump, vertical-jump-wall, jump-squat-dumbbells,
  broad-jump, rotational-throw, rotational-throw-wall, burpee, wicket-runs.
- Block 2: inverted-row, band-pull-apart, plank-shoulder-tap, pallof-press, wall-slide, woodchop, sissy-squat, glute-bridge,
  single-leg-glute-bridge, hamstring-slider-curl, prone-leg-curl, single-leg-rdl, lateral-lunge, step-down, star-excursion,
  cut-45, crossover-run, backpedal, falling-start, hurdle-hops, box-jump, depth-jump, tuck-jump, jump-rope, medball-slam,
  rotational-scoop-wall, shot-put-throw, shot-put-throw-wall; mehr Standbilder für jog, b-skip, bound, farmers-carry,
  acceleration-start, single-leg-hop-stick, split-squat-jump, lateral-line-hops.

## Offen

**Zuletzt erledigt (Block 3, 0938bc3 und der Commit vom 16.12.):** bear-crawl, pigeon-stretch, curtsy-lunge, open-book,
dumbbell-row, tibialis-raise; Front Rack neu (Ellbogen nicht mehr in der Mitte vor der Brust: front-squat, push-press,
overhead-press-dumbbells, hang-clean u. a.), neck-isometric (Hand am Kopf, Ruhe-Keyframes zwischen den Richtungen),
knee-to-wall (Hände vor der Wand), seated-calf-raise-dumbbells, wrist-curl-band, bench-dip (weniger tief), neues Muster
`towel-toe-curls`, `ankle-alphabet` zeigt sein eigenes Muster.

**Als Nächstes, in dieser Reihenfolge**

- **Front Rack, Ellbogenhöhe:** Die Ellbogen hängen noch fast senkrecht (Ellbogen etwa 26 cm unter dem Halsansatz). Ziel:
  hohe Ellbogen, Oberarm fast waagerecht nach vorn. Eine Suche im Brustrahmen fand ungefähr shoulder 70–75, shoulderAbd 0,
  shoulderRot −40, elbow 160 (Ellbogen vorn 25, oben −10, seitlich 15; Handgelenk vorn 6, seitlich 20). `rack()` in
  `strength.js` entsprechend umstellen und mit `node tools/poseProbe.mjs arms front-squat` prüfen.
- **deadlift:** Hantelscheiben stecken am Start halb im Boden, Startposition zu kniebetont. `barAtFloor` (h 12 = Scheibenradius)
  gegen die echte Handgelenkhöhe in k0/k5 prüfen.
- **seated-cable-row:** Kabel endet frei in der Luft (`to: [70, 40, 0]`), es gehört an einen tiefen Zug auf Fußhöhe;
  Unterarm 4,9 im Rumpf.
- **overhead-throw-medball:** hipR −52, hinteres Bein zu weit gestreckt.
- **turkish-get-up:** Fuß in k1 um 109° ausgedreht, hipL −91 in k8/k9, shoulderL etwa −99.
- **worlds-greatest-stretch:** hipL 158, Fuß um 180° gedreht.
- `acceleration-start-band`: das Band läuft durch den Partner, es gehört in seine Hände.
- Akzeptiert, so lassen: bench-dip Schulter −85 (echte Anatomie in der Tiefe), hang-clean Stange 3,4 an den Oberschenkeln,
  neck-isometric 4,8 nur zwischen zwei Standbildern (wird nie abgespielt).
- Danach den Rest der Muster 85 bis 168 ansehen (`node tools/patterns.mjs order exercise`).

**Später, schon aufgefallen**

- `settle()` in `kit.js` löst bei Zehenkontakt zuerst das Sprunggelenk und kann dabei einen Fuß nach hinten klappen. Eine
  globale Grenze (|Δankle| ≤ 35) änderte etwa 30 noch nicht geprüfte Sport-Drills (Bowling, Baseball, Tennis, Handball) und
  wurde zurückgenommen. Beim Durchgehen dieser Sportarten die Füße darauf prüfen.
- `ice-hockey-slap-shot-weight-transfer`: obere Hand hinter der Hüfte. `ruck-drive`: das Schlagpolster geht durch den Kopf.
- Reiten: Pferdebeine zu lang. Skateboard: Brett unter der Bodenlinie. hip-thrust mit Band: Bandenden.
  battle-ropes: Seil beginnt neben der Hand.

**Werkzeuge ohne Bild** (in `content/`): `node --max-old-space-size=6000 tools/poseProbe.mjs joints <slug>` (Gelenkwinkel und
Positionen je Keyframe), `… poseProbe.mjs arms <slug>` (Arme im Brustrahmen). Eine Pose von Hand probieren, ohne das langsame
`poses.js` zu laden: in einer Scratch-Datei `import { show, K } from './tools/poseProbe.mjs'`.
Vergleich mit dem letzten Stand: vor den Änderungen `cp dist/animations.json /tmp/old.json`.

## So läuft ein Muster

1. **Erst denken:** Wie sieht die Bewegung wirklich aus? `node tools/patterns.mjs text <slug>` zeigt, was die Übungen dazu
   sagen. Schlüsselpositionen festlegen: Gelenkwinkel, Gewicht, Hände, Füße, Gerät, Händigkeit, Zahl der Standbilder.
2. **Bauen** mit den Helfern aus `kit.js`. Nichts geht durch Boden, Wand, Bank, Stange, Netz, Ball, Partner oder den eigenen
   Körper, auch nicht zwischen den Standbildern. Füße natürlich (nicht nach innen, höchstens 45–60° nach außen, unter Last
   flach), Ski parallel außer wo die Übung es anders will (Javelin Turn: Innenski angehoben über den Außenski), Stöcke außen
   neben den Beinen. Gelenke im natürlichen Bereich (Hüftrotation bis etwa 50°, keine Überstreckung, Arme nicht um den Körper
   gewickelt). Gerät richtig gehalten. Technik richtig (neutraler Rücken, Knie über den Füßen, Ausschwung zum Ziel).
3. **Prüfen** (in `content/`): `node --max-old-space-size=6000 tools/clip.mjs 2 <slug,slug>` muss leer sein. Dann das Bild
   wirklich wie ein Trainer ansehen. Weiter erst, wenn nichts mehr stört.
4. **Mitgezogene Muster:** vorher `cp dist/animations.json /tmp/old.json`, nach dem Build
   `node tools/patterns.mjs changed /tmp/old.json`. Alle genannten ebenfalls prüfen.
5. Verschobene Keyframe-Nummern nachziehen: `stills`, `thumb`, `tempoSpec.js`, `partners.js`, `variants.js`.
6. `npm run build` und `node --test test/*.test.js` grün. Alle 30–50 Muster Commit und Push.

## Bilder ohne Mac

Der App-Renderer (`tools/rig-render-mac`) braucht macOS und Metal. Auf Linux, in `content/`:

```bash
node --max-old-space-size=6000 tools/renderStills.mjs /tmp/stills.png <slug,slug> 2
```

Das braucht `rsvg-convert` (Paket `librsvg2-bin`) und zeigt genau die Standbilder der App, aber mit dem **alten Maler**.
Haltung, Geräte und Ausschnitt lassen sich damit beurteilen. Liegt nur die Reihenfolge der Teile falsch (Arm vor statt hinter
dem Rumpf), kann das am Maler liegen und in der App stimmen; die Pose dann nicht verbiegen, sondern `clip.mjs` glauben.
Alle Keyframes: `KEYFRAMES=1 node --max-old-space-size=6000 tools/renderRig.mjs out.png <slug>`.
Am Ende einer Etappe die Muster einmal auf dem Mac mit `rig-render` ansehen.

## Fallen

- Die Konventionen stehen oben in `content/src/rig3d.js`. Schulter- und Hüftwinkel gelten **zum Rumpf**: Arm in der Welt =
  Schulter − Rumpfneigung.
- Das Bild ist gespiegelt: Schaut die Figur nach rechts, liegt ihr `L` zur Kamera. Was im Code `R` heißt, sieht im Bild wie
  links aus. Bei Wurf-, Schlag- und Schlägersportarten die Händigkeit deshalb am Bild prüfen, nicht am Namen.
- Mit Kontakt `L` oder `R` hebt die Engine den freien Fuß an, sobald er unter die Standfläche käme, und knickt dabei das Knie.
  Soll er tiefer hängen (Absteigen von der Box), Kontakt `air` mit `lift` nehmen, siehe `step-down`.
- Muster in `STEPPED` (`poses.js`) bekommen automatisch einen Zwischen-Keyframe. Er verschiebt `thumb`, aber **nicht** `stills`.
- Eine Wand links (`side: 1`, `at` positiv) verdeckt die Figur, ein Swift-Test prüft das. Höhere Wand: `height`.
- Neue Gerätearten, neue Gelenke oder Zeichenänderungen brauchen Swift und damit einen App-Build. `rigDraw.js` und
  `RigShapes.swift` bleiben dabei gleich. Reine Posen brauchen nur das Backend.

## Regeln beim Arbeiten

- Vor jeder Änderung `tools/work-lock.sh take "<Aufgabe>"`, bei „busy“ `wait` im Hintergrund, beim Pausieren `release`.
- Direkt auf `master`, vorher `git pull --rebase origin master`, nie force-push. Nur Dateien zur Figur committen.
- `content/src/animations-release.json` zählt beim Build hoch und gehört mit in den Commit.
- App-Code (Swift): Nur die Sitzung auf Jacobs MacBook Pro kompiliert lokal (`sh tools/local-check.sh`). Alle anderen
  Sitzungen und Agenten pushen und lesen das Ergebnis von `check.yml` in GitHub Actions. Ist der Lauf rot, sofort beheben.
- Nach jedem Push dem Nutzer sagen: „SERVER: bitte Backend deployen (Commit …)“, oder es dort nach seinem Okay selbst tun.
- TestFlight nur, wenn der Nutzer es sagt oder eine Etappe fertig ist. Das geht nur auf dem Mac oder über `testflight.yml`.
- Am Ende jeder Etappe: kurzer Bericht (was korrigiert, was offen), Kontaktbogen der geänderten Muster.
