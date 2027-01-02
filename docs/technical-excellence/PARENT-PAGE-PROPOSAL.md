# Parent confirmation page: proposed text

**A proposal, not live.** New wording needs approval first. Checked on 2 January 2027 by `backend/test/parentContents.test.js`, which reads what the real routes send. The tests marked `todo` turn green once the text is in.

## What is sent, shown and named

| Item | Weekly mail | Plain-text part of the mail | Parent page | Named on the confirmation page | Named in the confirmation mail | Named in the app |
|---|---|---|---|---|---|---|
| Number of workouts | yes | yes | yes | yes | yes | yes |
| Training minutes | yes | yes | yes | to align | to align | yes, in the example |
| Morning check-ins | yes | yes | yes | yes | to align | yes |
| Average sleep | yes | yes | yes | yes | yes | yes |
| Ready days, tired days | yes | yes | yes | to align | yes | yes |
| Low energy on 4 or more of 7 days, with a note | yes | to align | yes | to align | yes | yes |
| Next three games: day, kind, home or away | yes | to align | yes | yes | yes | yes |
| Campus lessons | yes | to align | yes | to align | yes | yes |
| Number of evening reflections | yes | to align | yes | to align | to align | yes |
| Latest test result: name and change | yes | to align | yes | to align | yes | yes |
| Weekly goals | never sent by today's app | no | no | no | no | to align: still named |
| Anything the athlete wrote | never | never | never | "never" | "never" | "never" |

Also to align:
- The confirmation page, the confirmation mail and the weekly mail are always in English. The pages before and after the confirmation follow the parent's browser.
- "Only numbers" doesn't quite fit: a game's kind, a test's name and the low-energy note are words. The proposal says only "Never anything they wrote".

## Proposed text

Same tone and form of address as `backend/src/lib/parentWords.js`. Machine translations, not read by native speakers.

### en
> Title: Weekly summary
> Text: Your athlete wants to send you a short summary every Sunday: workouts and training minutes, morning check-ins, average sleep, ready and tired days, upcoming games, Campus lessons, the number of evening reflections, and test results. If they are low on energy on four or more days of the week, you see that too, with a short note. Never anything they wrote. Every email has a link to stop it.
> Button: Yes, send it to me

### de
> Title: Wochenübersicht
> Text: Dein Kind möchte dir jeden Sonntag eine kurze Übersicht schicken: Workouts und Trainingsminuten, Check-ins am Morgen, Schlaf im Schnitt, bereite und müde Tage, kommende Spiele, Campus-Lektionen, die Zahl der Abendreflexionen und Testergebnisse. Hat dein Kind an vier oder mehr Tagen der Woche wenig Energie, siehst du auch das, mit einem kurzen Hinweis. Nie etwas, das dein Kind geschrieben hat. In jeder E-Mail steht ein Link zum Abbestellen.
> Button: Ja, schickt sie mir

### es
> Title: Resumen semanal
> Text: Tu hijo o hija quiere enviarte un breve resumen cada domingo: entrenamientos y minutos de entrenamiento, check-ins por la mañana, sueño medio, días a punto y días de cansancio, próximos partidos, lecciones de Campus, el número de reflexiones de la noche y resultados de pruebas. Si tiene poca energía cuatro o más días de la semana, también lo verás, con una breve nota. Nunca nada que haya escrito. Cada correo lleva un enlace para dejar de recibirlo.
> Button: Sí, quiero recibirlo

### fr
> Title: Résumé de la semaine
> Text: Votre enfant souhaite vous envoyer un court résumé chaque dimanche : séances et minutes d'entraînement, check-ins du matin, sommeil moyen, jours en forme et jours de fatigue, prochains matchs, leçons du Campus, nombre de bilans du soir et résultats de tests. S'il manque d'énergie quatre jours ou plus dans la semaine, vous le voyez aussi, avec une courte note. Jamais ce que votre enfant a écrit. Chaque e-mail contient un lien pour l'arrêter.
> Button: Oui, je veux le recevoir

### pt-BR
> Title: Resumo da semana
> Text: Seu filho ou sua filha quer enviar a você um breve resumo todo domingo: treinos e minutos de treino, check-ins da manhã, média de sono, dias de prontidão e dias de cansaço, próximos jogos, lições do Campus, o número de reflexões da noite e resultados de testes. Se a energia estiver baixa em quatro ou mais dias da semana, você também vê isso, com uma breve observação. Nunca algo que seu filho ou sua filha escreveu. Todo e-mail tem um link para parar.
> Button: Sim, quero receber

### it
> Title: Riepilogo della settimana
> Text: Tuo figlio o tua figlia vuole inviarti un breve riepilogo ogni domenica: allenamenti e minuti di allenamento, check-in del mattino, sonno medio, giorni in forma e giorni di stanchezza, prossime partite, lezioni del Campus, numero di riflessioni della sera e risultati dei test. Se ha poca energia in quattro o più giorni della settimana, vedi anche questo, con una breve nota. Mai ciò che tuo figlio o tua figlia ha scritto. Ogni e-mail contiene un link per interromperlo.
> Button: Sì, voglio riceverlo

### ja
> Title: 1週間のまとめ
> Text: お子さんが、毎週日曜日に短いまとめをお送りしたいと希望しています。内容は、ワークアウトの回数とトレーニング時間(分)、朝のチェックイン、平均睡眠、調子のよい日と疲れている日、これからの試合、Campusのレッスン、夜のふり返りの回数、テストの結果です。1週間のうち4日以上元気がない場合は、そのことも短い説明と一緒に表示されます。お子さんが書いた内容が表示されることはありません。どのメールにも停止用のリンクがあります。
> Button: はい、受け取ります

## Once approved

1. Put title, text and button into `WORDS` in `parentWords.js`; `GET /parent-email/confirm/:token` already has the language helper (`wordsFor`).
2. Use the same list in the confirmation mail (`parentMail.js`). A mail can only follow a language the server knows: the app would send its own with the address, as it does for parent consent.
3. Build the mail's plain-text part from the same summary as the HTML part.
4. Take "weekly goals" out of the app's example (`TeamViews.swift`, all seven languages).
5. Remove the `todo` marks.

Parents who already confirmed agreed to the earlier text. Whether they are told about the fuller list is a decision for Jacob, with legal advice.
