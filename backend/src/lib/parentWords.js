/**
 * The parent pages in the app's seven languages (F259). The parent's own browser decides: nothing is stored about it.
 * The weekly email stays English, because nobody told the server which language the parent reads.
 */
export const LANGS = ['en', 'de', 'es', 'fr', 'pt', 'it', 'ja'];

/** The best language for an Accept-Language header; English when none fits. */
export function langOf(header) {
  const wanted = String(header ?? '').slice(0, 200).split(',')
    .map((part) => {
      const [tag, ...rest] = part.trim().toLowerCase().split(';');
      const q = rest.map((r) => /^\s*q=([\d.]+)/.exec(r)?.[1]).find(Boolean);
      return { code: tag.split('-')[0], q: q === undefined ? 1 : Number(q) || 0 };
    })
    .filter((w) => w.q > 0 && LANGS.includes(w.code))
    .sort((a, b) => b.q - a.q);
  return wanted[0]?.code ?? 'en';
}

const WORDS = {
  en: {
    locale: 'en-US',
    thisWeek: 'This week', training: 'Training', workouts: 'workouts', minutes: 'minutes', checkIns: 'morning check-ins',
    sleepTitle: 'Sleep & recovery', averageSleep: 'average sleep', readyDays: 'ready days', tiredDays: 'tired days',
    sleepNote: 'The American Academy of Sleep Medicine recommends 8–10 hours of sleep for teenagers. On tired days the app makes training lighter by itself.',
    lowTitle: (n) => `Low energy on ${n} of 7 days`,
    lowNote: 'Feeling drained most days while training hard can mean not eating enough for the training, too little sleep, or illness. Worth a relaxed conversation — and a doctor or sports dietitian if it keeps going.',
    comingUp: 'Coming up', home: 'home', away: 'away',
    kinds: { GAME: 'game', TOURNAMENT: 'tournament', MEET: 'meet', RACE: 'race' },
    learning: 'Learning & mindset', lessons: 'Campus lessons', reflections: 'evening reflections', goals: 'weekly goals done', tests: 'Latest tests',
    foot: 'Shared from the ATHLE app. Only numbers are shown — never anything your athlete wrote. They can switch this link off at any time.',
    notFound: 'Link not found',
    linkGone: 'This summary link was switched off or never existed. Ask your athlete to send a new one from the ATHLE app (Me → For parents).',
    mailGone: 'This link has expired or was switched off.',
    confirmed: 'Confirmed', confirmedText: "Thanks — you'll get your athlete's weekly summary every Sunday. Every email has a link to stop it.", stop: 'Stop the emails',
    stopped: 'Stopped', stoppedText: 'Done — no more emails. Your athlete can add your address again in the app if you change your mind.',
  },
  de: {
    locale: 'de-DE',
    thisWeek: 'Diese Woche', training: 'Training', workouts: 'Workouts', minutes: 'Minuten', checkIns: 'Check-ins am Morgen',
    sleepTitle: 'Schlaf & Erholung', averageSleep: 'Schlaf im Schnitt', readyDays: 'Tage bereit', tiredDays: 'müde Tage',
    sleepNote: 'Die American Academy of Sleep Medicine empfiehlt Jugendlichen 8–10 Stunden Schlaf. An müden Tagen macht die App das Training von selbst leichter.',
    lowTitle: (n) => `Wenig Energie an ${n} von 7 Tagen`,
    lowNote: 'Sich an den meisten Tagen ausgelaugt zu fühlen und dabei hart zu trainieren, kann heißen: zu wenig gegessen für das Training, zu wenig Schlaf oder eine Krankheit. Ein ruhiges Gespräch lohnt sich – und eine Ärztin, ein Arzt oder eine Sporternährungsberatung, wenn es anhält.',
    comingUp: 'Demnächst', home: 'zu Hause', away: 'auswärts',
    kinds: { GAME: 'Spiel', TOURNAMENT: 'Turnier', MEET: 'Wettkampf', RACE: 'Rennen' },
    learning: 'Lernen & Kopf', lessons: 'Campus-Lektionen', reflections: 'Abendreflexionen', goals: 'Wochenziele geschafft', tests: 'Letzte Tests',
    foot: 'Geteilt aus der App ATHLE. Zu sehen sind nur Zahlen – nie etwas, das dein Kind geschrieben hat. Es kann diesen Link jederzeit ausschalten.',
    notFound: 'Link nicht gefunden',
    linkGone: 'Dieser Link wurde ausgeschaltet oder es gab ihn nie. Bitte dein Kind, dir aus der App ATHLE einen neuen zu schicken (Profil → Für Eltern).',
    mailGone: 'Dieser Link ist abgelaufen oder wurde ausgeschaltet.',
    confirmed: 'Bestätigt', confirmedText: 'Danke – du bekommst jeden Sonntag die Wochenübersicht deines Kindes. In jeder E-Mail steht ein Link zum Abbestellen.', stop: 'E-Mails abbestellen',
    stopped: 'Abbestellt', stoppedText: 'Erledigt – es kommen keine E-Mails mehr. Dein Kind kann deine Adresse in der App wieder eintragen, falls du es dir anders überlegst.',
  },
  es: {
    locale: 'es-ES',
    thisWeek: 'Esta semana', training: 'Entrenamiento', workouts: 'entrenamientos', minutes: 'minutos', checkIns: 'check-ins por la mañana',
    sleepTitle: 'Sueño y recuperación', averageSleep: 'sueño medio', readyDays: 'días a punto', tiredDays: 'días de cansancio',
    sleepNote: 'La American Academy of Sleep Medicine recomienda entre 8 y 10 horas de sueño para adolescentes. En los días de cansancio, la app aligera el entrenamiento por sí sola.',
    lowTitle: (n) => `Poca energía ${n} de 7 días`,
    lowNote: 'Sentirse sin fuerzas casi todos los días mientras se entrena duro puede significar comer poco para lo que se entrena, dormir poco o una enfermedad. Merece una charla tranquila, y un médico o dietista deportivo si continúa.',
    comingUp: 'Próximamente', home: 'en casa', away: 'fuera',
    kinds: { GAME: 'partido', TOURNAMENT: 'torneo', MEET: 'competición', RACE: 'carrera' },
    learning: 'Aprendizaje y mentalidad', lessons: 'lecciones de Campus', reflections: 'reflexiones de la noche', goals: 'objetivos semanales cumplidos', tests: 'Últimas pruebas',
    foot: 'Compartido desde la app ATHLE. Solo se ven números, nunca nada que tu hijo o hija haya escrito. Puede desactivar este enlace cuando quiera.',
    notFound: 'Enlace no encontrado',
    linkGone: 'Este enlace se desactivó o nunca existió. Pide a tu hijo o hija que te envíe uno nuevo desde la app ATHLE (Perfil → Para padres).',
    mailGone: 'Este enlace ha caducado o se desactivó.',
    confirmed: 'Confirmado', confirmedText: 'Gracias. Recibirás el resumen semanal de tu hijo o hija cada domingo. Cada correo lleva un enlace para dejar de recibirlo.', stop: 'Dejar de recibir correos',
    stopped: 'Cancelado', stoppedText: 'Listo, no recibirás más correos. Tu hijo o hija puede volver a añadir tu dirección en la app si cambias de idea.',
  },
  fr: {
    locale: 'fr-FR',
    thisWeek: 'Cette semaine', training: 'Entraînement', workouts: 'séances', minutes: 'minutes', checkIns: 'check-ins du matin',
    sleepTitle: 'Sommeil et récupération', averageSleep: 'sommeil moyen', readyDays: 'jours en forme', tiredDays: 'jours de fatigue',
    sleepNote: "L'American Academy of Sleep Medicine recommande 8 à 10 heures de sommeil aux adolescents. Les jours de fatigue, l'app allège l'entraînement d'elle-même.",
    lowTitle: (n) => `Peu d'énergie ${n} jours sur 7`,
    lowNote: "Se sentir vidé presque tous les jours en s'entraînant dur peut vouloir dire ne pas manger assez pour l'entraînement, trop peu dormir ou être malade. Cela mérite une discussion tranquille, et un médecin ou un diététicien du sport si cela dure.",
    comingUp: 'À venir', home: 'à domicile', away: "à l'extérieur",
    kinds: { GAME: 'match', TOURNAMENT: 'tournoi', MEET: 'compétition', RACE: 'course' },
    learning: 'Apprentissage et mental', lessons: 'leçons du Campus', reflections: 'bilans du soir', goals: 'objectifs de la semaine atteints', tests: 'Derniers tests',
    foot: "Partagé depuis l'app ATHLE. Seuls des chiffres sont affichés, jamais ce que votre enfant a écrit. Il peut désactiver ce lien à tout moment.",
    notFound: 'Lien introuvable',
    linkGone: "Ce lien a été désactivé ou n'a jamais existé. Demandez à votre enfant de vous en envoyer un nouveau depuis l'app ATHLE (Profil → Pour les parents).",
    mailGone: 'Ce lien a expiré ou a été désactivé.',
    confirmed: 'Confirmé', confirmedText: "Merci. Vous recevrez le résumé de la semaine de votre enfant chaque dimanche. Chaque e-mail contient un lien pour l'arrêter.", stop: 'Arrêter les e-mails',
    stopped: 'Arrêté', stoppedText: "C'est fait, plus aucun e-mail. Votre enfant peut rajouter votre adresse dans l'app si vous changez d'avis.",
  },
  pt: {
    locale: 'pt-BR',
    thisWeek: 'Esta semana', training: 'Treino', workouts: 'treinos', minutes: 'minutos', checkIns: 'check-ins da manhã',
    sleepTitle: 'Sono e recuperação', averageSleep: 'média de sono', readyDays: 'dias de prontidão', tiredDays: 'dias de cansaço',
    sleepNote: 'A American Academy of Sleep Medicine recomenda de 8 a 10 horas de sono para adolescentes. Nos dias de cansaço, o app deixa o treino mais leve sozinho.',
    lowTitle: (n) => `Pouca energia em ${n} de 7 dias`,
    lowNote: 'Sentir-se sem energia na maioria dos dias enquanto treina pesado pode significar comer pouco para o treino, dormir pouco ou estar doente. Vale uma conversa tranquila, e um médico ou nutricionista esportivo se continuar.',
    comingUp: 'Em breve', home: 'em casa', away: 'fora de casa',
    kinds: { GAME: 'jogo', TOURNAMENT: 'torneio', MEET: 'competição', RACE: 'corrida' },
    learning: 'Aprendizado e mente', lessons: 'lições do Campus', reflections: 'reflexões da noite', goals: 'metas da semana cumpridas', tests: 'Últimos testes',
    foot: 'Compartilhado pelo app ATHLE. Aparecem só números, nunca algo que seu filho ou sua filha escreveu. Este link pode ser desligado a qualquer momento.',
    notFound: 'Link não encontrado',
    linkGone: 'Este link foi desligado ou nunca existiu. Peça ao seu filho ou à sua filha para enviar um novo pelo app ATHLE (Perfil → Para os pais).',
    mailGone: 'Este link expirou ou foi desligado.',
    confirmed: 'Confirmado', confirmedText: 'Obrigado. Você vai receber o resumo da semana todo domingo. Todo e-mail tem um link para parar.', stop: 'Parar os e-mails',
    stopped: 'Cancelado', stoppedText: 'Pronto, sem mais e-mails. Seu filho ou sua filha pode adicionar seu endereço de novo no app se você mudar de ideia.',
  },
  it: {
    locale: 'it-IT',
    thisWeek: 'Questa settimana', training: 'Allenamento', workouts: 'allenamenti', minutes: 'minuti', checkIns: 'check-in del mattino',
    sleepTitle: 'Sonno e recupero', averageSleep: 'sonno medio', readyDays: 'giorni in forma', tiredDays: 'giorni di stanchezza',
    sleepNote: "L'American Academy of Sleep Medicine consiglia agli adolescenti 8–10 ore di sonno. Nei giorni di stanchezza l'app alleggerisce l'allenamento da sola.",
    lowTitle: (n) => `Poca energia in ${n} giorni su 7`,
    lowNote: "Sentirsi senza forze quasi ogni giorno mentre ci si allena molto può voler dire mangiare troppo poco per l'allenamento, dormire poco o essere malati. Vale la pena parlarne con calma, e sentire un medico o un dietista sportivo se continua.",
    comingUp: 'In arrivo', home: 'in casa', away: 'in trasferta',
    kinds: { GAME: 'partita', TOURNAMENT: 'torneo', MEET: 'gara', RACE: 'corsa' },
    learning: 'Apprendimento e mente', lessons: 'lezioni del Campus', reflections: 'riflessioni della sera', goals: 'obiettivi della settimana raggiunti', tests: 'Ultimi test',
    foot: "Condiviso dall'app ATHLE. Si vedono solo numeri, mai ciò che tuo figlio o tua figlia ha scritto. Questo link si può disattivare in qualsiasi momento.",
    notFound: 'Link non trovato',
    linkGone: "Questo link è stato disattivato o non è mai esistito. Chiedi a tuo figlio o tua figlia di mandartene uno nuovo dall'app ATHLE (Profilo → Per i genitori).",
    mailGone: 'Questo link è scaduto o è stato disattivato.',
    confirmed: 'Confermato', confirmedText: "Grazie. Riceverai il riepilogo della settimana ogni domenica. Ogni e-mail contiene un link per interromperlo.", stop: 'Interrompi le e-mail',
    stopped: 'Interrotto', stoppedText: "Fatto, niente più e-mail. Tuo figlio o tua figlia può aggiungere di nuovo il tuo indirizzo nell'app se cambi idea.",
  },
  ja: {
    locale: 'ja-JP',
    thisWeek: '今週', training: 'トレーニング', workouts: 'ワークアウト', minutes: '分', checkIns: '朝のチェックイン',
    sleepTitle: '睡眠と回復', averageSleep: '平均睡眠', readyDays: '調子のよい日', tiredDays: '疲れている日',
    sleepNote: '米国睡眠医学会(AASM)は、10代に8〜10時間の睡眠をすすめています。疲れている日は、アプリが自動でトレーニングを軽くします。',
    lowTitle: (n) => `7日のうち${n}日、元気がありません`,
    lowNote: 'ハードに練習しながらほとんどの日に疲れきっている場合、練習量に対して食事が足りない、睡眠不足、または病気の可能性があります。落ち着いて話してみてください。続くようなら、医師やスポーツ栄養士に相談してください。',
    comingUp: 'これからの予定', home: 'ホーム', away: 'アウェー',
    kinds: { GAME: '試合', TOURNAMENT: '大会', MEET: '競技会', RACE: 'レース' },
    learning: '学びとメンタル', lessons: 'Campusのレッスン', reflections: '夜のふり返り', goals: '達成した今週の目標', tests: '最新のテスト',
    foot: 'アプリATHLEから共有されています。表示されるのは数字だけで、お子さんが書いた内容は表示されません。このリンクはいつでもオフにできます。',
    notFound: 'リンクが見つかりません',
    linkGone: 'このリンクはオフにされたか、存在しません。お子さんに、ATHLEアプリから新しいリンクを送ってもらってください(プロフィール → 保護者向け)。',
    mailGone: 'このリンクは期限切れか、オフにされています。',
    confirmed: '確認しました', confirmedText: 'ありがとうございます。毎週日曜日に、お子さんの1週間のまとめが届きます。どのメールにも停止用のリンクがあります。', stop: 'メールを停止する',
    stopped: '停止しました', stoppedText: '完了しました。今後メールは届きません。気が変わったら、お子さんがアプリであなたのアドレスをもう一度追加できます。',
  },
};

export const parentWords = (lang) => WORDS[lang] ?? WORDS.en;
