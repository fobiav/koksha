/* koksha-extension
{
  "api": 1,
  "id": "stereo",
  "icon": "🎧",
  "version": "1.0.0",
  "name": {"en": "Stereo microphone", "ru": "Стерео микрофон", "es": "Micrófono estéreo", "pt": "Microfone estéreo", "de": "Stereo-Mikrofon", "fr": "Micro stéréo", "zh": "立体声麦克风", "ja": "ステレオマイク", "tr": "Stereo mikrofon", "uk": "Стерео мікрофон"},
  "description": {"en": "In a call your voice comes from the place you choose: from the left, from afar, or it goes around the head. The app for Windows is needed.", "ru": "В звонке ваш голос звучит из выбранного места: слева, издалека или ходит вокруг головы. Нужна программа для Windows.", "es": "En una llamada tu voz suena desde el lugar que elijas: a la izquierda, lejos o girando alrededor de la cabeza. Hace falta la aplicación para Windows.", "pt": "Numa chamada, a sua voz vem do lugar que escolher: da esquerda, de longe ou à volta da cabeça. É preciso a aplicação para Windows.", "de": "In einem Anruf kommt deine Stimme von dort, wo du willst: von links, von weit weg oder rund um den Kopf. Benötigt die App für Windows.", "fr": "Dans un appel, votre voix vient de l’endroit choisi : de la gauche, de loin ou tout autour de la tête. L’application pour Windows est nécessaire.", "zh": "通话时，你的声音会从你选择的位置传来：左边、远处，或绕着头转。需要 Windows 版应用。", "ja": "通話中、あなたの声が選んだ場所から聞こえます。左から、遠くから、または頭の周りを回ります。Windows 版アプリが必要です。", "tr": "Aramada sesiniz seçtiğiniz yerden gelir: soldan, uzaktan ya da başın etrafında döner. Windows uygulaması gerekir.", "uk": "У дзвінку ваш голос звучить з обраного місця: зліва, здалеку або ходить навколо голови. Потрібна програма для Windows."},
  "permissions": ["voice"],
  "buttons": [
    {"id": "menu", "place": "menu", "icon": "🎧", "title": {"en": "Stereo microphone", "ru": "Стерео микрофон", "es": "Micrófono estéreo", "pt": "Microfone estéreo", "de": "Stereo-Mikrofon", "fr": "Micro stéréo", "zh": "立体声麦克风", "ja": "ステレオマイク", "tr": "Stereo mikrofon", "uk": "Стерео мікрофон"}},
    {"id": "call", "place": "call", "icon": "🎧", "title": {"en": "Stereo microphone", "ru": "Стерео микрофон", "es": "Micrófono estéreo", "pt": "Microfone estéreo", "de": "Stereo-Mikrofon", "fr": "Micro stéréo", "zh": "立体声麦克风", "ja": "ステレオマイク", "tr": "Stereo mikrofon", "uk": "Стерео мікрофон"}}
  ]
}
*/

const TEXTS = {
  name: {"en": "Stereo microphone", "ru": "Стерео микрофон", "es": "Micrófono estéreo", "pt": "Microfone estéreo", "de": "Stereo-Mikrofon", "fr": "Micro stéréo", "zh": "立体声麦克风", "ja": "ステレオマイク", "tr": "Stereo mikrofon", "uk": "Стерео мікрофон"},
  on: {"en": "Voice in stereo", "ru": "Голос в стерео", "es": "Voz en estéreo", "pt": "Voz em estéreo", "de": "Stimme in Stereo", "fr": "Voix en stéréo", "zh": "立体声", "ja": "声をステレオにする", "tr": "Sesi stereo yap", "uk": "Голос у стерео"},
  mode: {"en": "How the voice moves", "ru": "Как движется голос", "es": "Cómo se mueve la voz", "pt": "Como a voz se move", "de": "Wie sich die Stimme bewegt", "fr": "Mouvement de la voix", "zh": "声音如何移动", "ja": "声の動き", "tr": "Ses nasıl hareket etsin", "uk": "Як рухається голос"},
  hand: {"en": "Stays where I put it", "ru": "Стоит, где поставлю", "es": "Se queda donde la pongo", "pt": "Fica onde eu a puser", "de": "Bleibt, wo ich sie hinstelle", "fr": "Reste où je la place", "zh": "停在我放的位置", "ja": "置いた場所にとどまる", "tr": "Koyduğum yerde kalır", "uk": "Стоїть, де поставлю"},
  around: {"en": "Around the head", "ru": "Вокруг головы", "es": "Alrededor de la cabeza", "pt": "À volta da cabeça", "de": "Rund um den Kopf", "fr": "Autour de la tête", "zh": "绕着头转", "ja": "頭の周りを回る", "tr": "Başın etrafında", "uk": "Навколо голови"},
  sides: {"en": "From ear to ear", "ru": "От уха к уху", "es": "De un oído al otro", "pt": "De um ouvido ao outro", "de": "Von Ohr zu Ohr", "fr": "D’une oreille à l’autre", "zh": "左右来回", "ja": "左右に行き来する", "tr": "Kulaktan kulağa", "uk": "Від вуха до вуха"},
  jump: {"en": "Jumps about", "ru": "Прыгает куда попало", "es": "Salta por todas partes", "pt": "Salta por todo o lado", "de": "Springt umher", "fr": "Saute partout", "zh": "到处乱跳", "ja": "あちこちに飛ぶ", "tr": "Oraya buraya zıplar", "uk": "Стрибає будь-куди"},
  come: {"en": "Comes and goes", "ru": "Подходит и уходит", "es": "Se acerca y se aleja", "pt": "Aproxima-se e afasta-se", "de": "Kommt und geht", "fr": "S’approche et s’éloigne", "zh": "忽近忽远", "ja": "近づいたり離れたり", "tr": "Yaklaşır ve uzaklaşır", "uk": "Підходить і відходить"},
  speed: {"en": "Speed", "ru": "Скорость", "es": "Velocidad", "pt": "Velocidade", "de": "Tempo", "fr": "Vitesse", "zh": "速度", "ja": "速さ", "tr": "Hız", "uk": "Швидкість"},
  far: {"en": "How far away", "ru": "Как далеко", "es": "A qué distancia", "pt": "A que distância", "de": "Wie weit weg", "fr": "À quelle distance", "zh": "有多远", "ja": "距離", "tr": "Ne kadar uzakta", "uk": "Як далеко"},
  you: {"en": "listener", "ru": "слушатель", "es": "oyente", "pt": "ouvinte", "de": "Zuhörer", "fr": "auditeur", "zh": "听者", "ja": "聞く人", "tr": "dinleyen", "uk": "слухач"},
  note: {"en": "Others hear it, you do not. In front and behind sound the same.", "ru": "Это слышат остальные, а вы сами нет. Спереди и сзади звучит одинаково.", "es": "Lo oyen los demás, tú no. Delante y detrás suenan igual.", "pt": "Os outros ouvem, você não. À frente e atrás soa igual.", "de": "Die anderen hören es, du selbst nicht. Vorn und hinten klingen gleich.", "fr": "Les autres l’entendent, pas vous. Devant et derrière sonnent pareil.", "zh": "别人能听到，你自己听不到。前方和后方听起来一样。", "ja": "他の人には聞こえますが、自分には聞こえません。前と後ろは同じように聞こえます。", "tr": "Bunu başkaları duyar, siz duymazsınız. Ön ve arka aynı duyulur.", "uk": "Це чують інші, а ви самі ні. Спереду і ззаду звучить однаково."},
  idle: {"en": "It will start in a call.", "ru": "Заработает в звонке.", "es": "Empezará en una llamada.", "pt": "Começará numa chamada.", "de": "Beginnt in einem Anruf.", "fr": "Démarrera pendant un appel.", "zh": "通话时生效。", "ja": "通話中に始まります。", "tr": "Aramada başlar.", "uk": "Запрацює у дзвінку."},
};

const MODES = ['hand', 'around', 'sides', 'jump', 'come'];
const STEP = 60; // ms between two places of a moving voice

koksha.app((app) => {
  const say = (key) => TEXTS[key][app.language] ?? TEXTS[key].en;
  const chosen = { on: true, mode: 'around', speed: 0.3, far: 0.3, x: 0.15, y: 0.5, ...app.storage.get('state', {}) };
  // The listener is in the middle, the voice is a point around them, both axes are -1…1.
  let at = { x: 0, y: 0 };
  let way = 0; // how far along its way the voice is
  let leap = 0; // where on the way it jumps next
  let inCall = false;
  let open = false;
  let timer = null;
  let steps = 0;

  const place = () => {
    const radius = Math.min(1, Math.hypot(at.x, at.y));
    // Right in the middle there are no sides, and close to the head the voice is not away yet.
    const pan = radius === 0 ? 0 : (at.x / radius) * Math.min(1, radius / 0.25);
    app.voice({ pan, distance: Math.max(0, (radius - 0.3) / 0.7) });
  };

  const around = (angle, radius) => ({ x: Math.sin(angle) * radius, y: -Math.cos(angle) * radius });

  const move = () => {
    way += (STEP / 1000) * (0.3 + chosen.speed * 5);
    const radius = 0.3 + chosen.far * 0.7;
    if (chosen.mode === 'around') at = around(way, radius);
    if (chosen.mode === 'sides') at = { x: Math.sin(way) * radius, y: 0 };
    if (chosen.mode === 'come') at = around(way / 7, 0.15 + (radius - 0.15) * (0.5 - Math.cos(way) / 2));
    if (chosen.mode === 'jump' && way > leap) {
      leap = way + 1 + Math.random();
      at = around(Math.random() * Math.PI * 2, 0.3 + Math.random() * (radius - 0.3));
    }
  };

  const percent = (key) => ({ value: chosen[key], label: `${Math.round(chosen[key] * 100)} %`, onChange: set(key) });
  const set = (key) => (value) => {
    chosen[key] = value;
    save();
    start();
  };

  const draw = () => {
    if (!open) return;
    const moves = chosen.mode !== 'hand';
    app.window(say('name'), [
      ui.toggle(say('on'), chosen.on, set('on')),
      ui.choice(say('mode'), MODES.map((value) => ({ value, title: say(value) })), chosen.mode, set('mode')),
      ui.pad({
        aspect: 1.8,
        value: { x: (at.x + 1) / 2, y: (at.y + 1) / 2 },
        marks: [{ x: 0.5, y: 0.5, icon: '👤', label: say('you') }],
        // Whoever takes the voice by hand wants it to stay there.
        onMove: (x, y) => {
          Object.assign(chosen, { mode: 'hand', x, y });
          save();
          start();
        },
      }),
      moves && ui.slider(say('speed'), percent('speed')),
      moves && ui.slider(say('far'), percent('far')),
      ui.text(inCall ? say('note') : `${say('idle')} ${say('note')}`, { style: 'muted' }),
    ]);
  };

  // A slider under the mouse changes many times a second, the storage is not for that.
  let saving = null;
  const save = () => {
    saving ??= setTimeout(() => {
      saving = null;
      app.storage.set('state', chosen);
    }, 1000);
  };

  // Brings everything in line with what is chosen.
  const start = () => {
    const heard = chosen.on && inCall;
    if (chosen.mode === 'hand') at = { x: chosen.x * 2 - 1, y: chosen.y * 2 - 1 };
    const moving = chosen.on && chosen.mode !== 'hand' && (heard || open);
    if (moving && !timer) {
      move();
      timer = setInterval(() => {
        move();
        if (inCall) place();
        steps += 1;
        if (steps % 2 === 0) draw();
      }, STEP);
    } else if (!moving && timer) {
      clearInterval(timer);
      timer = null;
    }
    if (heard) place();
    else app.voice(null);
    draw();
  };

  app.on('call', ({ active }) => {
    inCall = active;
    start();
  });
  app.on('button', () => {
    open = true;
    start();
  });
  app.on('close', () => {
    open = false;
    start();
  });
});
