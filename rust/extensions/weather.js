/* koksha-extension
{
  "api": 1,
  "id": "weather",
  "icon": "⛅",
  "version": "1.1.0",
  "name": {"en": "Weather", "ru": "Погода", "es": "El tiempo", "pt": "Tempo", "de": "Wetter", "fr": "Météo", "zh": "天气", "ja": "天気", "tr": "Hava durumu", "uk": "Погода"},
  "description": {"en": "A small panel with the weather above the chats, the forecast in a window and the command /weather. Uses open-meteo.com.", "ru": "Погода небольшой плашкой над чатами, прогноз в окне и команда /weather. Берёт данные у open-meteo.com.", "es": "El tiempo en un pequeño panel sobre los chats, el pronóstico en una ventana y el comando /weather. Usa open-meteo.com.", "pt": "O tempo em um pequeno painel acima das conversas, a previsão em uma janela e o comando /weather. Usa open-meteo.com.", "de": "Das Wetter in einer kleinen Leiste über den Chats, die Vorhersage in einem Fenster und der Befehl /weather. Nutzt open-meteo.com.", "fr": "La météo dans un petit panneau au-dessus des discussions, les prévisions dans une fenêtre et la commande /weather. Utilise open-meteo.com.", "zh": "聊天列表上方的天气小面板、窗口中的天气预报，以及命令 /weather。数据来自 open-meteo.com。", "ja": "チャットの上の小さな天気パネル、ウィンドウの予報、/weather コマンド。open-meteo.com を使用します。", "tr": "Sohbetlerin üstünde küçük bir hava durumu paneli, pencerede tahmin ve /weather komutu. open-meteo.com kullanır.", "uk": "Погода невеликою плашкою над чатами, прогноз у вікні та команда /weather. Бере дані з open-meteo.com."},
  "hosts": ["geocoding-api.open-meteo.com", "api.open-meteo.com"],
  "settings": [
    {"key": "city", "type": "text", "title": {"en": "City", "ru": "Город", "es": "Ciudad", "pt": "Cidade", "de": "Stadt", "fr": "Ville", "zh": "城市", "ja": "都市", "tr": "Şehir", "uk": "Місто"}, "default": ""},
    {"key": "panel", "type": "choice", "title": {"en": "Above the chats", "ru": "Над чатами", "es": "Sobre los chats", "pt": "Acima das conversas", "de": "Über den Chats", "fr": "Au-dessus des discussions", "zh": "聊天上方", "ja": "チャットの上", "tr": "Sohbetlerin üstünde", "uk": "Над чатами"}, "default": "line", "options": [{"value": "line", "title": {"en": "A line", "ru": "Строка", "es": "Una línea", "pt": "Uma linha", "de": "Eine Zeile", "fr": "Une ligne", "zh": "一行", "ja": "1行", "tr": "Bir satır", "uk": "Рядок"}}, {"value": "card", "title": {"en": "A card with hours", "ru": "Карточка по часам", "es": "Una tarjeta por horas", "pt": "Um cartão por horas", "de": "Eine Karte mit Stunden", "fr": "Une carte par heures", "zh": "按小时的卡片", "ja": "時間ごとのカード", "tr": "Saatlik kart", "uk": "Картка за годинами"}}, {"value": "off", "title": {"en": "Nothing", "ru": "Ничего", "es": "Nada", "pt": "Nada", "de": "Nichts", "fr": "Rien", "zh": "不显示", "ja": "表示しない", "tr": "Hiçbir şey", "uk": "Нічого"}}]}
  ],
  "commands": [
    {"name": "weather", "about": {"en": "Weather in a city", "ru": "Погода в городе", "es": "El tiempo en una ciudad", "pt": "O tempo em uma cidade", "de": "Wetter in einer Stadt", "fr": "Météo d'une ville", "zh": "城市天气", "ja": "都市の天気", "tr": "Bir şehirde hava", "uk": "Погода в місті"}}
  ],
  "buttons": [
    {"id": "open", "place": "menu", "icon": "⛅", "title": {"en": "Weather", "ru": "Погода", "es": "El tiempo", "pt": "Tempo", "de": "Wetter", "fr": "Météo", "zh": "天气", "ja": "天気", "tr": "Hava durumu", "uk": "Погода"}}
  ]
}
*/

const TEXTS = {
  title: {"en": "Weather", "ru": "Погода", "es": "El tiempo", "pt": "Tempo", "de": "Wetter", "fr": "Météo", "zh": "天气", "ja": "天気", "tr": "Hava durumu", "uk": "Погода"},
  choose: {"en": "Choose a city for the weather", "ru": "Выбрать город для погоды", "es": "Elegir la ciudad del tiempo", "pt": "Escolher a cidade do tempo", "de": "Stadt für das Wetter wählen", "fr": "Choisir une ville pour la météo", "zh": "选择天气城市", "ja": "天気の都市を選ぶ", "tr": "Hava durumu için şehir seç", "uk": "Обрати місто для погоди"},
  range: {"en": "from {a} to {b}", "ru": "от {a} до {b}", "es": "de {a} a {b}", "pt": "de {a} a {b}", "de": "von {a} bis {b}", "fr": "de {a} à {b}", "zh": "{a} 至 {b}", "ja": "{a}〜{b}", "tr": "{a} – {b}", "uk": "від {a} до {b}"},
  search: {"en": "City", "ru": "Город", "es": "Ciudad", "pt": "Cidade", "de": "Stadt", "fr": "Ville", "zh": "城市", "ja": "都市", "tr": "Şehir", "uk": "Місто"},
  none: {"en": "There is no such city", "ru": "Такого города нет", "es": "No existe esa ciudad", "pt": "Cidade não encontrada", "de": "Diese Stadt gibt es nicht", "fr": "Ville introuvable", "zh": "没有这个城市", "ja": "都市が見つかりません", "tr": "Böyle bir şehir yok", "uk": "Такого міста немає"},
  fail: {"en": "The weather service does not answer", "ru": "Сервис погоды не отвечает", "es": "El servicio no responde", "pt": "O serviço não responde", "de": "Der Wetterdienst antwortet nicht", "fr": "Le service météo ne répond pas", "zh": "天气服务没有响应", "ja": "天気サービスが応答しません", "tr": "Hava durumu servisi yanıt vermiyor", "uk": "Сервіс погоди не відповідає"},
  ask: {"en": "Write a city: /weather Riga", "ru": "Напишите город: /weather Рига", "es": "Escribe una ciudad: /weather Riga", "pt": "Escreva uma cidade: /weather Riga", "de": "Schreibe eine Stadt: /weather Riga", "fr": "Écrivez une ville : /weather Riga", "zh": "请写城市：/weather Riga", "ja": "都市を書いてください：/weather Riga", "tr": "Bir şehir yazın: /weather Riga", "uk": "Напишіть місто: /weather Рига"},
  days: {"en": "Sun Mon Tue Wed Thu Fri Sat", "ru": "вс пн вт ср чт пт сб", "es": "dom lun mar mié jue vie sáb", "pt": "dom seg ter qua qui sex sáb", "de": "So Mo Di Mi Do Fr Sa", "fr": "dim lun mar mer jeu ven sam", "zh": "周日 周一 周二 周三 周四 周五 周六", "ja": "日 月 火 水 木 金 土", "tr": "Paz Pzt Sal Çar Per Cum Cmt", "uk": "нд пн вт ср чт пт сб"},
  wind: {"en": "wind {n} m/s", "ru": "ветер {n} м/с", "es": "viento {n} m/s", "pt": "vento {n} m/s", "de": "Wind {n} m/s", "fr": "vent {n} m/s", "zh": "风速 {n} 米/秒", "ja": "風速 {n} m/s", "tr": "rüzgâr {n} m/s", "uk": "вітер {n} м/с"},
};
const say = (key, language) => TEXTS[key][language] ?? TEXTS[key].en;

// The sky: the icon of the app, the emoji for messages, the words.
const SKY = {
  "sun": ["☀️", {"en": "clear", "ru": "ясно", "es": "despejado", "pt": "céu limpo", "de": "klar", "fr": "dégagé", "zh": "晴", "ja": "快晴", "tr": "açık", "uk": "ясно"}],
  "cloud-sun": ["🌤️", {"en": "partly cloudy", "ru": "малооблачно", "es": "poco nuboso", "pt": "pouco nublado", "de": "leicht bewölkt", "fr": "peu nuageux", "zh": "少云", "ja": "晴れ時々曇り", "tr": "az bulutlu", "uk": "мінлива хмарність"}],
  "cloud": ["☁️", {"en": "cloudy", "ru": "пасмурно", "es": "nublado", "pt": "nublado", "de": "bedeckt", "fr": "couvert", "zh": "阴", "ja": "曇り", "tr": "kapalı", "uk": "хмарно"}],
  "fog": ["🌫️", {"en": "fog", "ru": "туман", "es": "niebla", "pt": "nevoeiro", "de": "Nebel", "fr": "brouillard", "zh": "雾", "ja": "霧", "tr": "sis", "uk": "туман"}],
  "rain": ["🌧️", {"en": "rain", "ru": "дождь", "es": "lluvia", "pt": "chuva", "de": "Regen", "fr": "pluie", "zh": "雨", "ja": "雨", "tr": "yağmur", "uk": "дощ"}],
  "snow": ["🌨️", {"en": "snow", "ru": "снег", "es": "nieve", "pt": "neve", "de": "Schnee", "fr": "neige", "zh": "雪", "ja": "雪", "tr": "kar", "uk": "сніг"}],
  "storm": ["⛈️", {"en": "thunderstorm", "ru": "гроза", "es": "tormenta", "pt": "trovoada", "de": "Gewitter", "fr": "orage", "zh": "雷雨", "ja": "雷雨", "tr": "fırtına", "uk": "гроза"}],
};

// The codes of open-meteo.com.
const sky = (code) => {
  if (code === 0) return 'sun';
  if (code <= 2) return 'cloud-sun';
  if (code === 3) return 'cloud';
  if (code <= 48) return 'fog';
  if (code <= 67) return 'rain';
  if (code <= 77) return 'snow';
  if (code <= 82) return 'rain';
  if (code <= 86) return 'snow';
  return 'storm';
};
const degrees = (n) => `${n > 0 ? '+' : ''}${Math.round(n)}°`;
const query = (values) =>
  Object.entries(values).map(([k, v]) => `${k}=${encodeURIComponent(v)}`).join('&');

/** `null`: there is no such city. */
const weather = async (koksha, city) => {
  const get = async (url, values) => {
    const answer = await koksha.fetch(`${url}?${query(values)}`);
    if (!answer.ok) throw new Error(`${answer.status}`);
    return answer.json();
  };
  const found = await get('https://geocoding-api.open-meteo.com/v1/search', {
    name: city, count: 1, language: koksha.language,
  });
  const place = found.results?.[0];
  if (!place) return null;
  const now = await get('https://api.open-meteo.com/v1/forecast', {
    latitude: place.latitude,
    longitude: place.longitude,
    current: 'temperature_2m,weather_code,wind_speed_10m',
    hourly: 'temperature_2m,weather_code',
    forecast_hours: 14,
    daily: 'weather_code,temperature_2m_max,temperature_2m_min',
    wind_speed_unit: 'ms',
    timezone: 'auto',
    forecast_days: 6,
  });
  const { current, hourly, daily } = now;
  const language = koksha.language;
  const icon = sky(current.weather_code);
  const wind = say('wind', language).replace('{n}', Math.round(current.wind_speed_10m));
  const range = (i) => [degrees(daily.temperature_2m_min[i]), degrees(daily.temperature_2m_max[i])];
  const names = say('days', language).split(' ');
  return {
    line: `${SKY[icon][0]} ${place.name}: ${degrees(current.temperature_2m)}, ${wind}`,
    place: place.name,
    icon,
    now: degrees(current.temperature_2m),
    words: SKY[icon][1][language] ?? SKY[icon][1].en,
    wind,
    range: range(0),
    // Every third hour from the next one.
    hours: [1, 4, 7, 10, 13].filter((i) => i < hourly.time.length).map((i) => ({
      top: hourly.time[i].slice(11, 16),
      icon: sky(hourly.weather_code[i]),
      bottom: degrees(hourly.temperature_2m[i]),
    })),
    days: daily.time.map((date, i) => {
      const [name, min, max] = [names[new Date(`${date}T12:00:00Z`).getUTCDay()], ...range(i)];
      return `${SKY[sky(daily.weather_code[i])][0]} ${name}  ${min} … ${max}`;
    }),
  };
};

const MINUTE = 60000;

koksha.app((app) => {
  let city = app.storage.get('city', app.settings.city);
  // `undefined`: not known yet, `null`: there is no such city, a text: what went wrong.
  let now;
  let asked = 0;
  let open = false;
  let timer = 0;

  const drawWindow = () => {
    if (!open) return;
    const input = ui.input('', { value: city, hint: say('search', app.language), onSubmit: choose });
    const body = () => {
      if (!city) return [];
      if (now === undefined) return [ui.text('…', { style: 'muted' })];
      if (now === null) return [ui.text(say('none', app.language))];
      if (typeof now === 'string') return [ui.text(now)];
      return [
        ui.text(now.line, { style: 'title' }),
        ...now.days.map((d) => ui.text(d)),
        ui.text('open-meteo.com', { style: 'small' }),
      ];
    };
    app.window(say('title', app.language), [input, ...body()]);
  };

  const drawPanel = () => {
    const look = app.settings.panel;
    const onPress = show;
    if (look === 'off') return app.panel(null);
    if (!city) return app.panel({ icon: 'pin', text: say('choose', app.language), onPress });
    if (now === undefined) return app.panel({ icon: 'cloud', text: city, side: '…', onPress });
    if (now === null) return app.panel({ icon: 'pin', text: say('none', app.language), onPress });
    if (typeof now === 'string') return app.panel({ icon: 'cloud', text: city, side: '—', onPress });
    if (look !== 'card') {
      return app.panel({ icon: now.icon, title: now.now, text: now.place, side: now.wind, onPress });
    }
    const range = say('range', app.language).replace('{a}', now.range[0]).replace('{b}', now.range[1]);
    app.panel({
      icon: now.icon,
      title: now.now,
      text: `${now.place}, ${now.words}`,
      side: `${now.wind}, ${range}`,
      cells: now.hours,
      onPress,
    });
  };

  const load = async () => {
    clearTimeout(timer);
    asked += 1;
    const mine = asked;
    if (!city) return;
    let next;
    try {
      next = await weather(app, city);
    } catch (e) {
      app.log(e);
      next = say('fail', app.language);
    }
    // Another city was asked for meanwhile.
    if (mine !== asked) return;
    const failed = typeof next === 'string';
    timer = setTimeout(load, failed ? 5 * MINUTE : 30 * MINUTE);
    // While the site does not answer, the last weather is better than nothing.
    if (!failed || !now || typeof now === 'string') now = next;
    drawPanel();
    drawWindow();
  };

  const choose = (name) => {
    city = String(name).trim();
    app.storage.set('city', city);
    now = undefined;
    drawPanel();
    drawWindow();
    load();
  };

  const show = () => {
    open = true;
    drawWindow();
    load();
  };

  let chosen = app.settings.city;
  app.on('button', show);
  app.on('settings', () => {
    if (app.settings.city !== chosen) {
      chosen = app.settings.city;
      return choose(chosen);
    }
    drawPanel();
  });
  app.on('close', () => {
    open = false;
  });
  drawPanel();
  load();
});

koksha.chat((chat) => {
  // What the handler returns gets into the message field: the person sends it or not.
  chat.on('command', async (name, args) => {
    const city = args.trim() || chat.settings.city;
    if (!city) return chat.toast(say('ask', chat.language));
    try {
      const w = await weather(chat, city);
      return w ? w.line : chat.toast(say('none', chat.language));
    } catch (e) {
      chat.log(e);
      return chat.toast(say('fail', chat.language));
    }
  });
});
