/* koksha-extension
{
  "api": 1,
  "id": "looks",
  "icon": "🎨",
  "version": "1.0.0",
  "name": {"en": "New look", "ru": "Новый вид", "es": "Nuevo aspecto", "pt": "Novo visual", "de": "Neuer Look", "fr": "Nouveau look", "zh": "新外观", "ja": "新しい見た目", "tr": "Yeni görünüm", "uk": "Новий вигляд"},
  "description": {"en": "Repaints the whole app: colours, font, corners, background and effects.", "ru": "Перекрашивает всю программу: цвета, шрифт, скругления, фон и эффекты.", "es": "Cambia toda la aplicación: colores, fuente, esquinas, fondo y efectos.", "pt": "Muda todo o aplicativo: cores, fonte, cantos, fundo e efeitos.", "de": "Färbt die ganze App um: Farben, Schrift, Ecken, Hintergrund und Effekte.", "fr": "Repeint toute l'application : couleurs, police, coins, fond et effets.", "zh": "为整个应用换装：颜色、字体、圆角、背景和特效。", "ja": "アプリ全体を塗り替えます：色、フォント、角、背景、効果。", "tr": "Tüm uygulamayı yeniden boyar: renkler, yazı tipi, köşeler, arka plan ve efektler.", "uk": "Перефарбовує всю програму: кольори, шрифт, заокруглення, тло й ефекти."},
  "permissions": ["look"],
  "settings": [
    {"key": "look", "type": "choice", "title": {"en": "Look", "ru": "Вид", "es": "Aspecto", "pt": "Visual", "de": "Look", "fr": "Look", "zh": "外观", "ja": "見た目", "tr": "Görünüm", "uk": "Вигляд"}, "default": "neon", "options": [{"value": "neon", "title": {"en": "Neon city", "ru": "Неоновый город", "es": "Ciudad de neón", "pt": "Cidade neon", "de": "Neonstadt", "fr": "Ville néon", "zh": "霓虹城市", "ja": "ネオンの街", "tr": "Neon şehir", "uk": "Неонове місто"}}, {"value": "terminal", "title": {"en": "Terminal", "ru": "Терминал", "es": "Terminal", "pt": "Terminal", "de": "Terminal", "fr": "Terminal", "zh": "终端", "ja": "ターミナル", "tr": "Terminal", "uk": "Термінал"}}, {"value": "dawn", "title": {"en": "Dawn", "ru": "Рассвет", "es": "Amanecer", "pt": "Amanhecer", "de": "Morgenröte", "fr": "Aube", "zh": "黎明", "ja": "夜明け", "tr": "Şafak", "uk": "Світанок"}}, {"value": "winter", "title": {"en": "Winter night", "ru": "Зимняя ночь", "es": "Noche de invierno", "pt": "Noite de inverno", "de": "Winternacht", "fr": "Nuit d'hiver", "zh": "冬夜", "ja": "冬の夜", "tr": "Kış gecesi", "uk": "Зимова ніч"}}]},
    {"key": "effects", "type": "toggle", "title": {"en": "Flying effects", "ru": "Летящие эффекты", "es": "Efectos en movimiento", "pt": "Efeitos em movimento", "de": "Fliegende Effekte", "fr": "Effets volants", "zh": "飘动特效", "ja": "舞う効果", "tr": "Uçuşan efektler", "uk": "Летючі ефекти"}, "default": true}
  ]
}
*/

const LOOKS = {
  neon: {
    look: {
      base: 'night',
      colors: {
        background: '#0d0221', surface: '#150734', surfaceRaised: '#24104f', sidebar: '#12052e',
        panel: '#0f0428', composer: '#150734', members: '#12052e', menu: '#1d0b45', window: '#150734',
        search: '#24104f', hover: '#2a1460', active: '#3d1d86', rowHover: '#200c4a', rowActive: '#3d1d86',
        border: '#2c1466', borderStrong: '#4b23a8', text: '#e8dcff', textStrong: '#ffffff',
        textMuted: '#a78bda', textFaint: '#7a62ad', accent: '#ff2a8a', accentHover: '#ff5aa5',
        onAccent: '#ffffff', link: '#29e7ff', bubbleMine: '#5a1a8c', bubbleTheirs: '#1f0d4a',
        bubbleText: '#f3eaff', bubbleMeta: '#a78bda', bubbleMetaMine: '#d3aef2', read: '#29e7ff',
        chatBackground: '#0d0221', online: '#29ffb0',
      },
      radius: 14,
      bubble_radius: 18,
      font: 'Montserrat',
      backdrop: { kind: 'gradient', first: '#1b0548', second: '#3a0a4e', strength: 1 },
    },
    effect: { way: 'rise', emoji: ['✦', '✧'], count: 18, speed: 0.6, size: 12, opacity: 0.35 },
  },
  terminal: {
    look: {
      base: 'night',
      colors: {
        background: '#020602', surface: '#061006', surfaceRaised: '#0c1e0c', sidebar: '#040b04',
        panel: '#030903', composer: '#061006', members: '#040b04', menu: '#081508', window: '#061006',
        search: '#0c1e0c', hover: '#0f280f', active: '#154015', rowHover: '#0a1c0a', rowActive: '#154015',
        border: '#0f2a0f', borderStrong: '#1c521c', text: '#7dff8a', textStrong: '#c4ffc9',
        textMuted: '#4db35a', textFaint: '#35803f', accent: '#1f9d3a', accentHover: '#27bd47',
        onAccent: '#eafff0', link: '#b6ff5c', bubbleMine: '#0d3314', bubbleTheirs: '#091a09',
        bubbleText: '#8dff98', bubbleMeta: '#4db35a', bubbleMetaMine: '#66cc74', read: '#b6ff5c',
        chatBackground: '#020602', online: '#7dff8a',
      },
      radius: 0,
      bubble_radius: 0,
      font: 'PT Sans',
      backdrop: { kind: 'dots', first: '#0b200b', second: '#020602', strength: 0.6 },
      compact: true,
    },
    effect: { way: 'fall', emoji: ['0', '1'], count: 26, speed: 1.4, size: 12, opacity: 0.18 },
  },
  dawn: {
    look: {
      base: 'light',
      colors: {
        background: '#fff4ec', surface: '#fffaf6', surfaceRaised: '#ffeadc', sidebar: '#fff0e5',
        panel: '#ffe6d6', composer: '#fffaf6', members: '#fff0e5', menu: '#fffaf6', window: '#fffaf6',
        search: '#ffe6d6', hover: '#ffe3d1', active: '#ffcdb0', rowHover: '#ffe9db', rowActive: '#ffcdb0',
        border: '#f6d8c4', borderStrong: '#e9b99b', text: '#4a2c2a', textStrong: '#2f1715',
        textMuted: '#8f6660', textFaint: '#ad8880', accent: '#e4572e', accentHover: '#cf4a23',
        onAccent: '#ffffff', link: '#b83280', bubbleMine: '#ffd9c2', bubbleTheirs: '#ffffff',
        bubbleText: '#43241f', bubbleMeta: '#a0766d', bubbleMetaMine: '#a0644c', read: '#e4572e',
        chatBackground: '#ffe9dc',
      },
      radius: 16,
      bubble_radius: 20,
      font: 'Nunito',
      backdrop: { kind: 'waves', first: '#ffd3ba', second: '#ffe9f0', strength: 0.8 },
    },
    effect: { way: 'fall', emoji: ['🌸'], count: 10, speed: 0.4, size: 16, opacity: 0.7 },
  },
  winter: {
    look: {
      base: 'dark',
      colors: {
        background: '#0b1a2b', surface: '#10253b', surfaceRaised: '#19354f', sidebar: '#0d2034',
        panel: '#0a1828', composer: '#10253b', members: '#0d2034', menu: '#142c45', window: '#10253b',
        search: '#19354f', hover: '#1b3a57', active: '#23577f', rowHover: '#153049', rowActive: '#23577f',
        border: '#17324b', borderStrong: '#2b5577', text: '#e6f3ff', textStrong: '#ffffff',
        textMuted: '#92b4d0', textFaint: '#6a8ba6', accent: '#c8323c', accentHover: '#de4650',
        onAccent: '#ffffff', link: '#8fd6ff', bubbleMine: '#1f5a7d', bubbleTheirs: '#17324b',
        bubbleText: '#f0f8ff', bubbleMeta: '#92b4d0', bubbleMetaMine: '#b5d8f0', read: '#a8e6ff',
        chatBackground: '#0b1a2b',
      },
      radius: 12,
      bubble_radius: 16,
      font: 'Comfortaa',
      backdrop: { kind: 'gradient', first: '#123a5a', second: '#0b1a2b', strength: 1 },
    },
    effect: { way: 'fall', emoji: ['❄️', '❅', '❆'], count: 36, speed: 0.7, size: 15, opacity: 0.8 },
  },
};

koksha.app((app) => {
  const show = () => {
    const chosen = LOOKS[app.settings.look] ?? LOOKS.neon;
    app.look(chosen.look);
    app.effect(app.settings.effects ? chosen.effect : null);
  };
  app.on('settings', show);
  show();
});
