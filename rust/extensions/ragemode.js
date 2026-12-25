/* koksha-extension
{
  "api": 1,
  "id": "ragemode",
  "icon": "🔥",
  "version": "1.1.0",
  "name": "RageMode",
  "description": {"en": "An old game console inside the chat: letters fly out in blocks, buttons shake, quick typing sets the window on fire.", "ru": "Старая игровая приставка внутри чата: буквы вылетают блоками, кнопки дрожат, от быстрой печати окно загорается.", "es": "Una vieja consola dentro del chat: las letras saltan en bloques, los botones tiemblan y al escribir rápido la ventana arde.", "pt": "Um console antigo dentro da conversa: letras saltam em blocos, botões tremem e digitar rápido põe fogo na janela.", "de": "Eine alte Spielkonsole im Chat: Buchstaben fliegen als Blöcke heraus, Knöpfe beben, schnelles Tippen setzt das Fenster in Brand.", "fr": "Une vieille console dans la discussion : les lettres jaillissent en blocs, les boutons tremblent, taper vite met le feu à la fenêtre.", "zh": "聊天中的老式游戏机：字母化作方块飞出，按钮震动，快速打字会让窗口燃烧。", "ja": "チャットの中に昔のゲーム機：文字がブロックで飛び出し、ボタンが震え、速く打つとウィンドウが燃えます。", "tr": "Sohbetin içinde eski bir oyun konsolu: harfler bloklar hâlinde fırlar, düğmeler titrer, hızlı yazınca pencere alev alır.", "uk": "Стара ігрова приставка в чаті: літери вилітають блоками, кнопки тремтять, від швидкого друку вікно спалахує."},
  "permissions": ["look"],
  "settings": [
    {"key": "switch", "type": "choice", "title": {"en": "The switch by the name", "ru": "Переключатель у названия", "es": "El interruptor junto al nombre", "pt": "O interruptor ao lado do nome", "de": "Der Schalter neben dem Namen", "fr": "L'interrupteur près du nom", "zh": "名称旁的开关", "ja": "名前の横のスイッチ", "tr": "Adın yanındaki anahtar", "uk": "Перемикач біля назви"}, "default": "emoji", "options": [{"value": "emoji", "title": {"en": "With an emoji", "ru": "С эмодзи", "es": "Con un emoji", "pt": "Com um emoji", "de": "Mit Emoji", "fr": "Avec un emoji", "zh": "表情", "ja": "絵文字", "tr": "Emojili", "uk": "З емодзі"}}, {"value": "words", "title": {"en": "Two words", "ru": "Два слова", "es": "Dos palabras", "pt": "Duas palavras", "de": "Zwei Wörter", "fr": "Deux mots", "zh": "两个词", "ja": "2つの言葉", "tr": "İki kelime", "uk": "Два слова"}}]},
    {"key": "style", "type": "choice", "title": {"en": "Style", "ru": "Стиль", "es": "Estilo", "pt": "Estilo", "de": "Stil", "fr": "Style", "zh": "风格", "ja": "スタイル", "tr": "Tarz", "uk": "Стиль"}, "default": "arcade", "options": [{"value": "cart", "title": {"en": "Cartridge", "ru": "Картридж", "es": "Cartucho", "pt": "Cartucho", "de": "Modul", "fr": "Cartouche", "zh": "卡带", "ja": "カートリッジ", "tr": "Kartuş", "uk": "Картридж"}}, {"value": "arcade", "title": {"en": "Arcade", "ru": "Аркада", "es": "Arcade", "pt": "Fliperama", "de": "Spielhalle", "fr": "Arcade", "zh": "街机", "ja": "アーケード", "tr": "Atari salonu", "uk": "Аркада"}}, {"value": "lcd", "title": {"en": "Pocket console", "ru": "Карманная", "es": "Consola portátil", "pt": "Portátil", "de": "Handheld", "fr": "Console de poche", "zh": "掌机", "ja": "携帯ゲーム機", "tr": "Cep konsolu", "uk": "Кишенькова"}}, {"value": "blast", "title": {"en": "Blast", "ru": "Взрыв", "es": "Explosión", "pt": "Explosão", "de": "Explosion", "fr": "Explosion", "zh": "爆炸", "ja": "ばくはつ", "tr": "Patlama", "uk": "Вибух"}}]},
    {"key": "shake", "type": "number", "title": {"en": "Shaking", "ru": "Дрожь интерфейса", "es": "Temblor", "pt": "Tremor", "de": "Beben", "fr": "Tremblement", "zh": "震动", "ja": "揺れ", "tr": "Sarsıntı", "uk": "Тремтіння інтерфейсу"}, "min": 0, "max": 100, "step": 1, "default": 50},
    {"key": "size", "type": "number", "title": {"en": "Size of letters", "ru": "Размер букв", "es": "Tamaño de las letras", "pt": "Tamanho das letras", "de": "Größe der Buchstaben", "fr": "Taille des lettres", "zh": "字母大小", "ja": "文字の大きさ", "tr": "Harf boyutu", "uk": "Розмір літер"}, "min": 0, "max": 100, "step": 1, "default": 50},
    {"key": "sound", "type": "choice", "title": {"en": "Sound of a key", "ru": "Звук удара", "es": "Sonido de tecla", "pt": "Som da tecla", "de": "Tastenklang", "fr": "Son des touches", "zh": "按键声音", "ja": "打鍵音", "tr": "Tuş sesi", "uk": "Звук удару"}, "default": "soft", "options": [{"value": "soft", "title": {"en": "Soft blow", "ru": "Мягкий удар", "es": "Golpe suave", "pt": "Batida suave", "de": "Weicher Schlag", "fr": "Coup doux", "zh": "柔和敲击", "ja": "やわらかい打撃", "tr": "Yumuşak vuruş", "uk": "М'який удар"}}, {"value": "wood", "title": {"en": "Wooden knock", "ru": "Деревянный стук", "es": "Golpe de madera", "pt": "Batida de madeira", "de": "Holzklopfen", "fr": "Coup sur bois", "zh": "木头敲击", "ja": "木の音", "tr": "Tahta tıkırtısı", "uk": "Дерев'яний стукіт"}}, {"value": "drop", "title": {"en": "Drop", "ru": "Капля", "es": "Gota", "pt": "Gota", "de": "Tropfen", "fr": "Goutte", "zh": "水滴", "ja": "しずく", "tr": "Damla", "uk": "Крапля"}}, {"value": "pad", "title": {"en": "Console, muted", "ru": "Приставка, приглушённо", "es": "Consola, apagado", "pt": "Console, abafado", "de": "Konsole, gedämpft", "fr": "Console, étouffé", "zh": "游戏机，低沉", "ja": "ゲーム機、こもった音", "tr": "Konsol, boğuk", "uk": "Приставка, приглушено"}}]},
    {"key": "bright", "type": "number", "title": {"en": "Brightness of the sound", "ru": "Яркость звука", "es": "Brillo del sonido", "pt": "Brilho do som", "de": "Helligkeit des Klangs", "fr": "Brillance du son", "zh": "声音明亮度", "ja": "音の明るさ", "tr": "Sesin parlaklığı", "uk": "Яскравість звуку"}, "min": 0, "max": 100, "step": 1, "default": 65},
    {"key": "volume", "type": "number", "title": {"en": "Volume", "ru": "Громкость", "es": "Volumen", "pt": "Volume", "de": "Lautstärke", "fr": "Volume", "zh": "音量", "ja": "音量", "tr": "Ses düzeyi", "uk": "Гучність"}, "min": 0, "max": 100, "step": 1, "default": 45},
    {"key": "combo", "type": "toggle", "title": {"en": "Combo counter", "ru": "Счётчик серии", "es": "Contador de combo", "pt": "Contador de combo", "de": "Combo-Zähler", "fr": "Compteur de combo", "zh": "连击计数", "ja": "コンボ表示", "tr": "Kombo sayacı", "uk": "Лічильник серії"}, "about": {"en": "Quick typing builds a combo, every letter sounds higher", "ru": "Быстрая печать копит комбо, звук с каждой буквой выше", "es": "Al escribir rápido crece el combo y cada letra suena más aguda", "pt": "Digitar rápido aumenta o combo, cada letra soa mais aguda", "de": "Schnelles Tippen baut eine Combo auf, jeder Buchstabe klingt höher", "fr": "Taper vite fait monter le combo, chaque lettre sonne plus haut", "zh": "快速打字会累积连击，每个字母音调更高", "ja": "速く打つとコンボがたまり、一文字ごとに音が高くなります", "tr": "Hızlı yazınca kombo birikir, her harf daha tiz duyulur", "uk": "Швидкий друк накопичує комбо, звук з кожною літерою вищий"}, "default": true},
    {"key": "rage", "type": "toggle", "title": {"en": "Rage mode from the 25th letter", "ru": "Режим ярости с 25-го удара", "es": "Modo furia desde la letra 25", "pt": "Modo fúria a partir da 25ª letra", "de": "Wutmodus ab dem 25. Buchstaben", "fr": "Mode rage dès la 25e lettre", "zh": "第 25 个字母起进入狂暴模式", "ja": "25文字目から激怒モード", "tr": "25. harften sonra öfke modu", "uk": "Режим люті з 25-го удару"}, "about": {"en": "The window catches fire: flames, sparks, crackling and more shaking. Stop typing and it dies down", "ru": "Окно загорается: языки пламени, искры и треск, дрожь сильнее. Остановитесь, и огонь погаснет сам", "es": "La ventana arde: llamas, chispas, crepitar y más temblor. Deja de escribir y se apaga", "pt": "A janela pega fogo: chamas, faíscas, estalos e mais tremor. Pare de digitar e ele se apaga", "de": "Das Fenster fängt Feuer: Flammen, Funken, Knistern, stärkeres Beben. Hör auf zu tippen, und es erlischt", "fr": "La fenêtre prend feu : flammes, étincelles, crépitement et secousses. Arrêtez de taper et tout s'éteint", "zh": "窗口会燃烧：火焰、火星、噼啪声和更强的震动。停止打字火就会熄灭", "ja": "ウィンドウが燃え上がります：炎、火花、はぜる音、強い揺れ。打つのをやめると消えます", "tr": "Pencere alev alır: alevler, kıvılcımlar, çıtırtı ve daha güçlü sarsıntı. Yazmayı bırakınca söner", "uk": "Вікно спалахує: язики полум'я, іскри й тріск, тремтіння сильніше. Зупиніться, і вогонь згасне"}, "default": true},
    {"key": "send", "type": "toggle", "title": {"en": "Boom on sending", "ru": "Отправка с «бууум»", "es": "Bum al enviar", "pt": "Bum ao enviar", "de": "Bumm beim Senden", "fr": "Boum à l'envoi", "zh": "发送时轰鸣", "ja": "送信でドーン", "tr": "Gönderirken güm", "uk": "Надсилання з «бууум»"}, "about": {"en": "The mightiest blow: a roll with an echo and a wave over the screen, the longer the message the stronger", "ru": "Самый мощный удар: раскат с эхом и волна по экрану, тем сильнее, чем длиннее сообщение", "es": "El golpe más fuerte: un estruendo con eco y una onda; cuanto más largo el mensaje, más fuerte", "pt": "A batida mais forte: um estrondo com eco e uma onda; quanto maior a mensagem, mais forte", "de": "Der stärkste Schlag: Donner mit Echo und eine Welle, je länger die Nachricht, desto stärker", "fr": "Le coup le plus fort : un grondement avec écho et une onde, plus le message est long, plus c'est fort", "zh": "最强一击：带回声的轰鸣和屏幕波纹，消息越长越强", "ja": "最強の一撃：残響のある轟音と画面を走る波。長いメッセージほど強くなります", "tr": "En güçlü vuruş: yankılı gümbürtü ve ekranda dalga; ileti uzadıkça güçlenir", "uk": "Найпотужніший удар: гуркіт з луною і хвиля екраном, що довше повідомлення, то сильніше"}, "default": true},
    {"key": "crumble", "type": "toggle", "title": {"en": "Erased letters crumble", "ru": "Стирание крошит буквы", "es": "Las letras borradas se desmoronan", "pt": "Letras apagadas se desfazem", "de": "Gelöschte Buchstaben zerbröseln", "fr": "Les lettres effacées s'effritent", "zh": "删除的字母会碎落", "ja": "消した文字が崩れる", "tr": "Silinen harfler ufalanır", "uk": "Стирання кришить літери"}, "about": {"en": "They fall down in pixels", "ru": "Удалённая буква осыпается пикселями вниз", "es": "Caen en píxeles", "pt": "Caem em pixels", "de": "Sie fallen als Pixel herunter", "fr": "Elles tombent en pixels", "zh": "化成像素落下", "ja": "ピクセルになって落ちます", "tr": "Piksel piksel dökülür", "uk": "Видалена літера осипається пікселями вниз"}, "default": true},
    {"key": "caps", "type": "toggle", "title": {"en": "Capitals and “!” hit harder", "ru": "Заглавные и «!» бьют сильнее", "es": "Mayúsculas y «!» golpean más", "pt": "Maiúsculas e “!” batem mais forte", "de": "Großbuchstaben und „!“ schlagen stärker", "fr": "Majuscules et « ! » frappent plus fort", "zh": "大写字母和“!”更有力", "ja": "大文字と「!」は強く打つ", "tr": "Büyük harfler ve “!” daha sert vurur", "uk": "Великі літери й «!» б'ють сильніше"}, "about": {"en": "The letter is bigger, the blow is lower", "ru": "Буква крупнее, удар ниже тоном", "es": "La letra es más grande y el golpe más grave", "pt": "A letra é maior e a batida mais grave", "de": "Der Buchstabe ist größer, der Schlag tiefer", "fr": "La lettre est plus grande, le coup plus grave", "zh": "字母更大，音调更低", "ja": "文字が大きく、音が低くなります", "tr": "Harf daha büyük, vuruş daha pes", "uk": "Літера більша, удар нижчий тоном"}, "default": true},
    {"key": "acts", "type": "toggle", "title": {"en": "Sounds and effects of actions", "ru": "Звуки и эффекты действий", "es": "Sonidos y efectos de acciones", "pt": "Sons e efeitos das ações", "de": "Klänge und Effekte für Aktionen", "fr": "Sons et effets des actions", "zh": "操作的声音和特效", "ja": "操作の音と効果", "tr": "Eylem sesleri ve efektleri", "uk": "Звуки й ефекти дій"}, "about": {"en": "Replies, deleting, stickers, reactions: every reaction sounds as it means", "ru": "Ответ, удаление, стикеры, реакции: у каждой реакции звук по смыслу", "es": "Respuestas, borrado, stickers, reacciones: cada una suena según su sentido", "pt": "Respostas, exclusão, figurinhas, reações: cada uma soa conforme o sentido", "de": "Antworten, Löschen, Sticker, Reaktionen: jede klingt nach ihrer Bedeutung", "fr": "Réponses, suppression, stickers, réactions : chacune sonne selon son sens", "zh": "回复、删除、贴纸、回应：每种回应都有对应的声音", "ja": "返信、削除、スタンプ、リアクション：意味に合った音が鳴ります", "tr": "Yanıt, silme, çıkartma, tepkiler: her tepkinin anlamına uygun sesi var", "uk": "Відповідь, видалення, стікери, реакції: у кожної реакції звук за змістом"}, "default": true},
    {"key": "calls", "type": "toggle", "title": {"en": "Calls and new messages", "ru": "Звонки и новые сообщения", "es": "Llamadas y mensajes nuevos", "pt": "Chamadas e mensagens novas", "de": "Anrufe und neue Nachrichten", "fr": "Appels et nouveaux messages", "zh": "通话和新消息", "ja": "通話と新着メッセージ", "tr": "Aramalar ve yeni iletiler", "uk": "Дзвінки й нові повідомлення"}, "about": {"en": "Own tune and shaking while a call rings; a new message hits the screen", "ru": "Своя мелодия и тряска, пока звонят или вы звоните; пришедшее сообщение бьёт по экрану", "es": "Melodía propia y temblor mientras suena la llamada; un mensaje nuevo golpea la pantalla", "pt": "Melodia própria e tremor enquanto a chamada toca; uma mensagem nova bate na tela", "de": "Eigene Melodie und Beben, während es klingelt; eine neue Nachricht schlägt ein", "fr": "Mélodie et secousses pendant la sonnerie ; un nouveau message frappe l'écran", "zh": "响铃时有专属旋律和震动；新消息会撞击屏幕", "ja": "呼び出し中は専用メロディーと揺れ。新着メッセージは画面を打ちます", "tr": "Arama çalarken kendi ezgisi ve sarsıntı; yeni ileti ekrana çarpar", "uk": "Своя мелодія і тряска, поки дзвонять; нове повідомлення б'є по екрану"}, "default": true},
    {"key": "lines", "type": "toggle", "title": {"en": "Lines of an old television", "ru": "Полосы старого телевизора", "es": "Líneas de un televisor antiguo", "pt": "Linhas de uma TV antiga", "de": "Zeilen eines alten Fernsehers", "fr": "Lignes d'un vieux téléviseur", "zh": "老电视的扫描线", "ja": "古いテレビの走査線", "tr": "Eski televizyon çizgileri", "uk": "Смуги старого телевізора"}, "about": {"en": "Thin lines over the window", "ru": "Тонкие строки поверх окна", "es": "Líneas finas sobre la ventana", "pt": "Linhas finas sobre a janela", "de": "Dünne Zeilen über dem Fenster", "fr": "De fines lignes sur la fenêtre", "zh": "窗口上的细线", "ja": "ウィンドウに細い線を重ねます", "tr": "Pencerenin üzerinde ince çizgiler", "uk": "Тонкі рядки поверх вікна"}, "default": false}
  ]
}
*/

// How letters, pixels and fire look.
const STYLES = {
  cart: {
    face: ['#ffffff', '#ffffff', '#ffd9d2', '#ff9f8f'], side: '#c8102e', line: '#000000',
    bits: ['#ffffff', '#c8102e', '#2038ec', '#fcbc3c'], depth: [0, 1], pixel: 3, life: 430,
    fire: ['#5c0a12', '#a01020', '#d8281c', '#f8581c', '#fc9838', '#fcd860', '#fffbe0'],
  },
  arcade: {
    face: ['#fffbd0', '#ffe14a', '#ffb01a', '#ff6a13'], side: '#8a0f2e', line: '#1a0008',
    bits: ['#ffe14a', '#ff6a13', '#ffffff', '#ff2d55'], depth: [1, 1], pixel: 4, life: 500, star: true,
    fire: ['#4a0716', '#9c1010', '#e03a08', '#ff7a10', '#ffb01a', '#ffe14a', '#fffde0'],
  },
  lcd: {
    face: ['#e0f0a8', '#c4d982', '#c4d982', '#8bac3c'], side: '#306230', line: '#0f2a10',
    bits: ['#c4d982', '#8bac3c', '#306230', '#e0f0a8'], depth: [-1, 1], pixel: 2, life: 460, trail: true,
    fire: ['#14300f', '#1f4a1a', '#306230', '#5b8a35', '#8bac3c', '#b6d060', '#e6f5b4'],
  },
  blast: {
    face: ['#ffd9a0', '#ffb066', '#ff8a3a', '#e0561a'], side: '#7a2a0c', line: '#1d0f07',
    bits: ['#ff8a3a', '#ffd15c', '#8a8078', '#4b423d'], depth: [1, -1], pixel: 5, life: 620, cubes: true,
    fire: ['#33100a', '#6e1c0a', '#b83a0c', '#ec6416', '#ff9430', '#ffc868', '#fff2d0'],
  },
};

// The blow of a letter: a round low knock with a little air.
const HITS = {
  soft: { wave: 'sine', from: 215, to: 78, length: 0.21, air: 900, airGain: 0.5, airLength: 0.09 },
  wood: { wave: 'sine', from: 420, to: 300, length: 0.075, air: 1700, airGain: 0.35, airLength: 0.03, second: 2.7 },
  drop: { wave: 'sine', from: 300, to: 620, length: 0.1, air: 0, airGain: 0, airLength: 0.05 },
  pad: { wave: 'triangle', from: 190, to: 70, length: 0.13, air: 1300, airGain: 0.45, airLength: 0.12 },
};

// Tunes: [note, start, length, how loud, the note it slides to].
const square = (notes, more) => ({ wave: 'square', notes, ...more });
const triangle = (notes, more) => ({ wave: 'triangle', notes, ...more });
const saw = (notes, more) => ({ wave: 'saw', notes, ...more });
const air = (from, to, gain, length, at) => ({ kind: 'air', from, to, gain, length, at });
const thump = (from, to, gain, length, at) => ({ kind: 'knock', wave: 'sine', from, to, gain, length, at });

const TUNES = {
  // What the person does.
  reply: square([[76, 0, 0.07, 1], [83, 0.075, 0.13, 1]]),
  delete: square(
    [[72, 0, 0.08, 1], [67, 0.09, 0.08, 1], [63, 0.18, 0.08, 1], [60, 0.27, 0.08, 1], [54, 0.37, 0.34, 1, 42]],
    { extra: [air(900, 90, 0.55, 0.6, 0.36)] },
  ),
  sticker: square([[62, 0, 0.05, 0.8], [66, 0.05, 0.05, 0.9], [69, 0.1, 0.05, 1], [74, 0.15, 0.05, 1], [78, 0.2, 0.2, 1, 79]]),
  // What an emoji means.
  emoji: square([[74, 0, 0.06, 1], [78, 0.07, 0.12, 1]]),
  yes: square([[72, 0, 0.07, 1], [79, 0.08, 0.16, 1]]),
  no: square([[67, 0, 0.1, 1], [61, 0.11, 0.22, 1, 58]]),
  love: triangle(
    [[72, 0, 0.16, 1.5], [76, 0.1, 0.16, 1.5], [79, 0.2, 0.16, 1.5], [84, 0.3, 0.42, 1.5]],
    { extra: [thump(95, 48, 0.6, 0.16, 0), thump(95, 48, 0.6, 0.16, 0.17)] },
  ),
  laugh: square([
    [81, 0, 0.05, 1, 77], [79, 0.09, 0.05, 1, 75], [77, 0.18, 0.05, 1, 73],
    [81, 0.3, 0.05, 1, 77], [79, 0.39, 0.05, 1, 75], [77, 0.48, 0.09, 1, 70],
  ]),
  cry: triangle([[76, 0, 0.28, 1.5, 72], [74, 0.3, 0.28, 1.5, 69], [72, 0.6, 0.55, 1.5, 60]]),
  angry: saw(
    [[40, 0, 0.12, 1.3, 43], [39, 0.13, 0.12, 1.3, 42], [38, 0.26, 0.34, 1.4, 28]],
    { extra: [air(700, 120, 0.5, 0.5, 0.02)] },
  ),
  clown: square([[64, 0, 0.09, 1.1, 69], [57, 0.1, 0.13, 1.1, 52], [64, 0.28, 0.09, 1.1, 69], [57, 0.38, 0.18, 1.1, 50]]),
  poop: saw([[50, 0, 0.1, 1, 44], [46, 0.09, 0.07, 1, 49], [47, 0.15, 0.3, 1, 30]]),
  party: square(
    [[67, 0, 0.08, 1], [67, 0.1, 0.05, 1], [67, 0.16, 0.05, 1], [72, 0.22, 0.1, 1], [76, 0.33, 0.1, 1], [79, 0.44, 0.34, 1]],
    { extra: [0.44, 0.52, 0.63].map((at) => air(6000, 900, 0.35, 0.16, at)) },
  ),
  wow: square([[60, 0, 0.42, 0.9, 84], [84, 0.44, 0.12, 1]]),
  scare: square([
    [86, 0, 0.05, 1], [80, 0.06, 0.05, 1], [86, 0.12, 0.05, 1], [80, 0.18, 0.05, 1], [88, 0.24, 0.3, 1, 92],
  ]),
  cool: triangle([[55, 0, 0.09, 1.6], [58, 0.12, 0.09, 1.6], [60, 0.24, 0.24, 1.6]]),
  fire: { extra: [{ kind: 'air', from: 120, top: 1500, to: 140, gain: 0.9, length: 1.1, attack: 0.25 }, thump(150, 55, 0.5, 0.2, 0)] },
  // What comes from others and the sounds of calls.
  message: square([[79, 0, 0.06, 1.1], [86, 0.07, 0.06, 1.1], [91, 0.14, 0.2, 1.1]]),
  ring: square(
    [
      [69, 0, 0.08, 1.3], [76, 0.1, 0.08, 1.3], [81, 0.2, 0.08, 1.3], [76, 0.3, 0.08, 1.3], [84, 0.4, 0.14, 1.3],
      [81, 0.58, 0.08, 1.3], [76, 0.68, 0.08, 1.3], [72, 0.78, 0.08, 1.3], [74, 0.88, 0.08, 1.3], [76, 0.98, 0.26, 1.3],
    ],
    { beats: [0, 0.2, 0.4, 0.58, 0.78, 0.98], every: 1.65 },
  ),
  ringback: triangle([[57, 0, 0.16, 1.7], [64, 0.18, 0.3, 1.5]], { beats: [0, 0.18], every: 1.9 }),
  join: square([[72, 0, 0.07, 1], [79, 0.08, 0.16, 1]]),
  leave: square([[67, 0, 0.1, 1], [61, 0.11, 0.22, 1, 58]]),
  streamStart: square([[67, 0, 0.06, 1], [74, 0.07, 0.06, 1], [79, 0.14, 0.16, 1]]),
  streamStop: square([[79, 0, 0.06, 1], [74, 0.07, 0.06, 1], [67, 0.14, 0.16, 1]]),
  viewerJoin: triangle([[76, 0, 0.06, 1.3], [81, 0.07, 0.12, 1.3]]),
  viewerLeave: triangle([[81, 0, 0.06, 1.3], [76, 0.07, 0.12, 1.3]]),
  switchOn: square([[74, 0, 0.05, 0.9], [81, 0.06, 0.09, 0.9]]),
  switchOff: square([[81, 0, 0.05, 0.9], [74, 0.06, 0.09, 0.9]]),
};

const as = (tune, fly, emoji) => Object.fromEntries(emoji.map((e) => [e, { tune, fly }]));

const EMOJI = {
  ...as('yes', 'up', ['👍', '👌', '✅', '💪', '🙏', '👏']),
  ...as('love', 'hearts', ['❤️', '😍', '🥰', '😘', '💋', '💖']),
  ...as('laugh', 'jump', ['😂', '🤣', '😆', '😁']),
  ...as('fire', 'flame', ['🔥', '💥', '🚀']),
  ...as('cry', 'tears', ['😢', '😭', '🥺', '💔']),
  ...as('angry', 'rage', ['😡', '😠', '🤬', '👿']),
  ...as('clown', 'confetti', ['🤡', '🤪']),
  ...as('poop', 'splat', ['💩', '🤮', '🤢']),
  ...as('party', 'confetti', ['🎉', '🥳', '🏆', '🎂']),
  ...as('scare', 'jump', ['😱', '😨', '👻', '💀']),
  ...as('wow', 'up', ['😮', '🤯', '😲', '🤔']),
  ...as('no', 'splat', ['👎', '❌', '🙄']),
  ...as('cool', 'up', ['😎', '😏', '🗿']),
};

const USUAL = {"en": "Usual", "ru": "Обычный", "es": "Normal", "pt": "Normal", "de": "Normal", "fr": "Normal", "zh": "普通", "ja": "通常", "tr": "Normal", "uk": "Звичайний"};
const RAGE = {"en": "RAGE", "ru": "ЯРОСТЬ", "es": "FURIA", "pt": "FÚRIA", "de": "WUT", "fr": "RAGE", "zh": "狂暴", "ja": "激怒", "tr": "ÖFKE", "uk": "ЛЮТЬ"};

koksha.app((app) => {
  let on = app.storage.get('on', true);
  const apply = () => {
    app.mode({
      title: 'RageMode',
      icon: on ? '🤬' : '🙂',
      color: '#e5352b',
      caps: true,
      words: app.settings.switch === 'words' ? [USUAL[app.language] ?? USUAL.en, 'RAGE'] : null,
      on,
      onChange: (value) => {
        on = value;
        app.storage.set('on', on);
        apply();
      },
    });
    if (!on) return app.feel(null);
    const s = app.settings;
    app.feel({
      style: STYLES[s.style],
      shake: s.shake / 100,
      size: s.size / 100,
      hit: HITS[s.sound],
      bright: s.bright / 100,
      volume: s.volume / 100,
      combo: s.combo,
      rage: s.rage ? 25 : 0,
      title: RAGE[app.language] ?? RAGE.en,
      send: s.send,
      crumble: s.crumble,
      heavy: s.caps,
      acts: s.acts,
      calls: s.calls,
      lines: s.lines,
      tunes: TUNES,
      emoji: EMOJI,
    });
  };
  app.on('settings', apply);
  apply();
});
