/* koksha-extension
{
  "api": 1,
  "id": "translator",
  "icon": "🌍",
  "version": "1.1.0",
  "name": {"en": "Translator", "ru": "Переводчик", "es": "Traductor", "pt": "Tradutor", "de": "Übersetzer", "fr": "Traducteur", "zh": "翻译", "ja": "翻訳", "tr": "Çevirmen", "uk": "Перекладач"},
  "description": {"en": "Translates a message from its menu and your own text by the command /translate. The text goes to Google Translate; if it does not answer, to mymemory.translated.net.", "ru": "Переводит сообщение из его меню и ваш текст командой /translate. Текст уходит в Google Переводчик, а если он не ответил — на mymemory.translated.net.", "es": "Traduce un mensaje desde su menú y tu texto con /translate. El texto va a Google Translate y, si no responde, a mymemory.translated.net.", "pt": "Traduz uma mensagem pelo menu e seu texto com /translate. O texto vai para o Google Tradutor e, se ele não responder, para mymemory.translated.net.", "de": "Übersetzt eine Nachricht aus ihrem Menü und deinen Text mit /translate. Der Text geht an Google Übersetzer, und wenn er nicht antwortet, an mymemory.translated.net.", "fr": "Traduit un message depuis son menu et votre texte avec /translate. Le texte part vers Google Traduction et, s'il ne répond pas, vers mymemory.translated.net.", "zh": "从消息菜单翻译消息，或用 /translate 翻译自己的文字。文字会发送到 Google 翻译；如无响应，则发送到 mymemory.translated.net。", "ja": "メッセージのメニューから、または /translate で自分の文章を翻訳します。文章は Google 翻訳に送られ、応答がない場合は mymemory.translated.net に送られます。", "tr": "Bir iletiyi menüsünden, kendi metninizi /translate ile çevirir. Metin Google Çeviri'ye, yanıt vermezse mymemory.translated.net'e gider.", "uk": "Перекладає повідомлення з його меню та ваш текст командою /translate. Текст іде в Google Перекладач, а якщо він не відповів — на mymemory.translated.net."},
  "permissions": ["chat.action"],
  "hosts": ["translate.googleapis.com", "api.mymemory.translated.net"],
  "settings": [
    {"key": "to", "type": "choice", "title": {"en": "Translate into", "ru": "Переводить на", "es": "Traducir al", "pt": "Traduzir para", "de": "Übersetzen in", "fr": "Traduire en", "zh": "翻译成", "ja": "翻訳先", "tr": "Şu dile çevir", "uk": "Перекладати на"}, "default": "auto", "options": [{"value": "auto", "title": {"en": "Of the app", "ru": "Язык программы", "es": "De la aplicación", "pt": "Do aplicativo", "de": "Der App", "fr": "De l'application", "zh": "应用语言", "ja": "アプリの言語", "tr": "Uygulama dili", "uk": "Мова програми"}}, {"value": "en", "title": "English"}, {"value": "ru", "title": "Русский"}, {"value": "es", "title": "Español"}, {"value": "pt", "title": "Português"}, {"value": "de", "title": "Deutsch"}, {"value": "fr", "title": "Français"}, {"value": "zh", "title": "中文"}, {"value": "ja", "title": "日本語"}, {"value": "tr", "title": "Türkçe"}, {"value": "uk", "title": "Українська"}]}
  ],
  "actions": [
    {"id": "translate", "title": {"en": "Translate", "ru": "Перевести", "es": "Traducir", "pt": "Traduzir", "de": "Übersetzen", "fr": "Traduire", "zh": "翻译", "ja": "翻訳", "tr": "Çevir", "uk": "Перекласти"}}
  ],
  "commands": [
    {"name": "translate", "about": {"en": "Translate my text: /translate de good morning", "ru": "Перевести мой текст: /translate de доброе утро", "es": "Traducir mi texto: /translate de buenos días", "pt": "Traduzir meu texto: /translate de bom dia", "de": "Meinen Text übersetzen: /translate en guten Morgen", "fr": "Traduire mon texte : /translate de bonjour", "zh": "翻译我的文字：/translate de 早上好", "ja": "自分の文章を翻訳：/translate de おはよう", "tr": "Metnimi çevir: /translate de günaydın", "uk": "Перекласти мій текст: /translate de добрий ранок"}}
  ]
}
*/

const TEXTS = {
  same: {"en": "It is already in this language", "ru": "Это уже на нужном языке", "es": "Ya está en este idioma", "pt": "Já está neste idioma", "de": "Ist schon in dieser Sprache", "fr": "Déjà dans cette langue", "zh": "已经是该语言", "ja": "すでにこの言語です", "tr": "Zaten bu dilde", "uk": "Це вже потрібною мовою"},
  fail: {"en": "The translation service did not answer: {text}", "ru": "Сервис перевода не ответил: {text}", "es": "El servicio no respondió: {text}", "pt": "O serviço não respondeu: {text}", "de": "Der Übersetzungsdienst antwortete nicht: {text}", "fr": "Le service n'a pas répondu : {text}", "zh": "翻译服务没有响应：{text}", "ja": "翻訳サービスが応答しません：{text}", "tr": "Çeviri servisi yanıt vermedi: {text}", "uk": "Сервіс перекладу не відповів: {text}"},
  ask: {"en": "Write like this: /translate de good morning", "ru": "Напишите так: /translate de доброе утро", "es": "Escribe así: /translate de buenos días", "pt": "Escreva assim: /translate de bom dia", "de": "Schreibe so: /translate en guten Morgen", "fr": "Écrivez ainsi : /translate de bonjour", "zh": "请这样写：/translate de 早上好", "ja": "このように：/translate de おはよう", "tr": "Şöyle yazın: /translate de günaydın", "uk": "Напишіть так: /translate de добрий ранок"},
};
const say = (key, language) => TEXTS[key][language] ?? TEXTS[key].en;

const CODES = ['en', 'ru', 'es', 'pt', 'de', 'fr', 'zh', 'ja', 'tr', 'uk'];

// The second service has to be told the language of the text, and it is guessed here: by letters,
// and in Latin texts by the most usual short words.
const WORDS = {
  en: 'the and is are you to of in it that was for not what this with have my me do',
  es: 'el la los las que de en y es por una un con no para está pero como qué más muy',
  pt: 'o os as que de em e é por uma um com não para está mas como você muito eu isso',
  de: 'der die das und ist nicht ich du sie wir ein eine mit zu auf für es was den im',
  fr: 'le la les et est que je tu il nous vous un une des pas pour dans ce qui avec',
  tr: 'bir ve bu da de için ne çok mi ben sen var yok gibi ama daha nasıl değil iyi o',
};
const guess = (text) => {
  if (/[\u3040-\u30ff]/.test(text)) return 'ja';
  if (/[\u4e00-\u9fff]/.test(text)) return 'zh';
  if (/[іїєґ]/i.test(text)) return 'uk';
  if (/[а-яё]/i.test(text)) return 'ru';
  const words = text.toLowerCase().split(/[^\p{L}]+/u);
  let best = 'en';
  let most = 0;
  for (const [code, list] of Object.entries(WORDS)) {
    const known = new Set(list.split(' '));
    const count = words.filter((w) => known.has(w)).length;
    if (count > most) [best, most] = [code, count];
  }
  if (most > 0) return best;
  if (/[ğşı]/i.test(text)) return 'tr';
  if (/[ßäöü]/i.test(text)) return 'de';
  if (/[ñ¿¡]/i.test(text)) return 'es';
  if (/[ãõ]/i.test(text)) return 'pt';
  if (/[èêçàœ]/i.test(text)) return 'fr';
  return 'en';
};

const size = (text) => encodeURIComponent(text).replace(/%../g, 'x').length;

const parts = (text, max, measure) => {
  const all = [];
  let part = '';
  for (const word of text.split(/(?<=\s)/)) {
    if (part && measure(part + word) > max) {
      all.push(part);
      part = '';
    }
    part += word;
  }
  return [...all, part];
};

// Finds the language itself. `null`: the text is already in the needed one.
const google = async (koksha, text, to) => {
  const done = [];
  let same = true;
  for (const part of parts(text, 1500, (t) => t.length)) {
    const answer = await koksha.fetch(
      'https://translate.googleapis.com/translate_a/single?client=gtx&dt=t&ie=UTF-8&oe=UTF-8&sl=auto' +
        `&tl=${to === 'zh' ? 'zh-CN' : to}&q=${encodeURIComponent(part)}`,
    );
    if (!answer.ok) throw new Error(`Google: ${answer.status}`);
    const [lines, , from] = answer.json();
    same = same && String(from).split('-')[0] === to;
    done.push((lines ?? []).map((line) => line[0] ?? '').join(''));
  }
  return same ? null : done.join('');
};

// At most 500 bytes at once. The first answer is somebody's old translation of a text that looks
// alike, often of another one, so the translation by a machine is looked for.
const memory = async (koksha, text, to) => {
  const from = guess(text);
  if (from === to) return null;
  const done = [];
  for (const part of parts(text, 480, size)) {
    const answer = (
      await koksha.fetch(
        'https://api.mymemory.translated.net/get?mt=1' +
          `&q=${encodeURIComponent(part.trim())}&langpair=${encodeURIComponent(`${from}|${to}`)}`,
      )
    ).json();
    if (Number(answer.responseStatus) !== 200) throw new Error(answer.responseDetails);
    const machine = (answer.matches ?? []).find((m) => String(m['created-by']).startsWith('MT'));
    done.push(machine?.translation ?? answer.responseData.translatedText);
  }
  return done.join(' ');
};

const translate = async (koksha, text, to) => {
  try {
    return await google(koksha, text, to);
  } catch (e) {
    koksha.log(e);
    return memory(koksha, text, to);
  }
};

koksha.chat((chat) => {
  const target = () => {
    const to = chat.settings.to === 'auto' ? chat.language : chat.settings.to;
    return CODES.includes(to) ? to : 'en';
  };
  const failed = (e) => say('fail', chat.language).replace('{text}', e.message);

  chat.on('action', async (id, message) => {
    if (!message.text) return;
    chat.note(message, '…');
    try {
      chat.note(message, (await translate(chat, message.text, target())) ?? say('same', chat.language));
    } catch (e) {
      chat.note(message, failed(e));
    }
  });

  chat.on('command', async (name, args) => {
    const [, to, text] = args.match(/^([a-z]{2})\s+([\s\S]+)$/) ?? [];
    if (!CODES.includes(to)) return chat.toast(say('ask', chat.language));
    try {
      return (await translate(chat, text, to)) ?? text;
    } catch (e) {
      chat.toast(failed(e));
      return text;
    }
  });
});
