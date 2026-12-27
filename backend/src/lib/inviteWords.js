/**
 * The team invitation in the reader's language (F258): two numbered steps, the code as the way out. The browser says which
 * language (Accept-Language); anything ATHLE doesn't speak reads English. The team's name stays the coach's own.
 */
const WORDS = {
  en: { join: 'Join {team}', what: 'ATHLE tells you what to train each day. Your coach can send you workouts.', get: 'Get ATHLE', app: 'Get the app', back: 'Come back here and tap Join', open: 'Join in ATHLE', code: 'Code', type: 'Or open ATHLE, tap “I have a team code” and type it in.' },
  de: { join: '{team} beitreten', what: 'ATHLE sagt dir jeden Tag, was du trainieren sollst. Dein Coach kann dir Workouts schicken.', get: 'Hol dir ATHLE', app: 'App laden', back: 'Komm hierher zurück und tippe auf Beitreten', open: 'In ATHLE beitreten', code: 'Code', type: 'Oder öffne ATHLE, tippe auf „Ich habe einen Teamcode“ und gib ihn ein.' },
  es: { join: 'Únete a {team}', what: 'ATHLE te dice qué entrenar cada día. Tu entrenador puede enviarte entrenamientos.', get: 'Consigue ATHLE', app: 'Descargar la app', back: 'Vuelve aquí y toca Unirme', open: 'Unirme en ATHLE', code: 'Código', type: 'O abre ATHLE, toca «Tengo un código de equipo» y escríbelo.' },
  fr: { join: 'Rejoins {team}', what: 'ATHLE te dit quoi travailler chaque jour. Ton coach peut t’envoyer des séances.', get: 'Télécharge ATHLE', app: 'Télécharger l’app', back: 'Reviens ici et touche Rejoindre', open: 'Rejoindre dans ATHLE', code: 'Code', type: 'Ou ouvre ATHLE, touche « J’ai un code d’équipe » et saisis-le.' },
  pt: { join: 'Entre em {team}', what: 'O ATHLE diz o que treinar a cada dia. Seu treinador pode enviar treinos para você.', get: 'Baixe o ATHLE', app: 'Baixar o app', back: 'Volte aqui e toque em Entrar', open: 'Entrar no ATHLE', code: 'Código', type: 'Ou abra o ATHLE, toque em “Tenho um código de equipe” e digite.' },
  it: { join: 'Unisciti a {team}', what: 'ATHLE ti dice cosa allenare ogni giorno. Il tuo coach può mandarti allenamenti.', get: 'Scarica ATHLE', app: 'Scarica l’app', back: 'Torna qui e tocca Unisciti', open: 'Unisciti in ATHLE', code: 'Codice', type: 'Oppure apri ATHLE, tocca “Ho un codice squadra” e scrivilo.' },
  ja: { join: '{team}に参加', what: 'ATHLEは毎日のトレーニングを教えてくれます。コーチからワークアウトが届くこともあります。', get: 'ATHLEを入手', app: 'アプリを入手', back: 'このページに戻って「参加」をタップ', open: 'ATHLEで参加', code: 'コード', type: 'またはATHLEを開き、「チームコードを持っています」をタップして入力してください。' },
};

/** The reader's language among the seven, from the Accept-Language header ("de-DE,de;q=0.9,en;q=0.8"). */
export function inviteLanguage(header) {
  const wanted = String(header ?? '').slice(0, 300).split(',').map((part) => {
    const [tag, ...options] = part.trim().split(';');
    const q = options.map((o) => /^\s*q=([\d.]+)\s*$/.exec(o)?.[1]).find(Boolean);
    return { language: tag.trim().toLowerCase().split('-')[0], q: q === undefined ? 1 : Number(q) || 0 };
  }).filter((w) => w.q > 0).sort((a, b) => b.q - a.q);
  return wanted.find((w) => Object.hasOwn(WORDS, w.language))?.language ?? 'en';
}

/** Title and body of the invitation. `team`, `code` and the links must already be escaped for HTML. */
export function invitePage({ language, team, code, storeLink, appLink }) {
  const w = WORDS[language] ?? WORDS.en;
  return {
    title: w.join.replace('{team}', () => team),
    body: `<p>${w.what}</p>
<section><h2>1&nbsp; ${w.get}</h2><p><a class="button" href="${storeLink}">${w.app}</a></p></section>
<section><h2>2&nbsp; ${w.back}</h2><p><a class="button secondary" href="${appLink}">${w.open}</a></p></section>
<section class="code"><p>${w.code}</p><div class="big">${code}</div><p>${w.type}</p></section>`,
  };
}
