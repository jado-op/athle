/**
 * The server's own push sentences in the app's seven languages. What a coach typed (announcements, a workout's title,
 * the team's name) is never translated. A lock screen is public: no athlete's name, no body part, no health detail.
 */
export const PUSH_LANGUAGES = ['en', 'de', 'es', 'fr', 'pt', 'it', 'ja'];

const WORDS = {
  en: {
    assignment: (title) => `New workout from your coach: ${title}`,
    shoutout: 'Your coach left you a note.',
    rtp: 'Your return-to-play step was updated.',
    pain: 'A new pain report is on the health board.',
    paused: 'An athlete has paused training. Open the health board.',
  },
  de: {
    assignment: (title) => `Neues Workout von deinem Coach: ${title}`,
    shoutout: 'Dein Coach hat dir eine Nachricht geschrieben.',
    rtp: 'Dein Schritt bei der Rückkehr zum Sport wurde aktualisiert.',
    pain: 'In der Gesundheitsübersicht ist eine neue Schmerzmeldung.',
    paused: 'Jemand im Team hat das Training pausiert. Öffne die Gesundheitsübersicht.',
  },
  es: {
    assignment: (title) => `Nuevo entrenamiento de tu entrenador: ${title}`,
    shoutout: 'Tu entrenador te ha dejado una nota.',
    rtp: 'Se ha actualizado tu paso de vuelta al juego.',
    pain: 'Hay un nuevo aviso de dolor en el panel de salud.',
    paused: 'Alguien del equipo ha pausado el entrenamiento. Abre el panel de salud.',
  },
  fr: {
    assignment: (title) => `Nouvelle séance de ton coach : ${title}`,
    shoutout: 'Ton coach t’a laissé un mot.',
    rtp: 'Ton étape de retour au jeu a été mise à jour.',
    pain: 'Une nouvelle douleur est signalée dans le tableau santé.',
    paused: 'Quelqu’un de l’équipe a mis l’entraînement en pause. Ouvre le tableau santé.',
  },
  pt: {
    assignment: (title) => `Novo treino do seu treinador: ${title}`,
    shoutout: 'Seu treinador deixou um recado para você.',
    rtp: 'Sua etapa de retorno ao jogo foi atualizada.',
    pain: 'Há um novo relato de dor no painel de saúde.',
    paused: 'Alguém da equipe pausou os treinos. Abra o painel de saúde.',
  },
  it: {
    assignment: (title) => `Nuovo workout dal tuo allenatore: ${title}`,
    shoutout: 'Il tuo allenatore ti ha lasciato una nota.',
    rtp: 'Il tuo passo di ritorno in campo è stato aggiornato.',
    pain: 'C’è una nuova segnalazione di dolore nel pannello salute.',
    paused: 'Qualcuno della squadra ha messo in pausa gli allenamenti. Apri il pannello salute.',
  },
  ja: {
    assignment: (title) => `コーチからの新しいワークアウト：${title}`,
    shoutout: 'コーチからメッセージが届いています。',
    rtp: '競技復帰のステップが更新されました。',
    pain: 'ヘルスボードに新しい痛みの報告があります。',
    paused: 'チームの選手がトレーニングを一時停止しました。ヘルスボードを開いてください。',
  },
};

/** One of our sentences in the phone's language; English for a phone that never said. */
export function pushText(words, language, detail = '') {
  const own = Object.hasOwn(WORDS, language ?? '') ? WORDS[language] : WORDS.en;
  return typeof own[words] === 'function' ? own[words](detail) : own[words];
}

/** What the app says it speaks; else the first language of the request's own header that we have; else null (English). */
export function pushLanguage(said, header) {
  const code = (tag) => String(tag).trim().toLowerCase().split(/[-_;]/)[0];
  if (typeof said === 'string' && PUSH_LANGUAGES.includes(code(said.slice(0, 20)))) return code(said.slice(0, 20));
  // iOS lists them in order of preference, so the first one counts.
  return String(header ?? '').slice(0, 200).split(',').map(code).find((c) => PUSH_LANGUAGES.includes(c)) ?? null;
}
