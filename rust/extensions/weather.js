/* koksha-extension
{
  "api": 1,
  "id": "weather",
  "icon": "⛅",
  "version": "1.0.0",
  "name": {"en": "Weather", "ru": "Погода", "es": "El tiempo", "pt": "Tempo", "de": "Wetter", "fr": "Météo", "zh": "天气", "ja": "天気", "tr": "Hava durumu", "uk": "Погода"},
  "description": {"en": "The weather in a window and the command /weather. Uses open-meteo.com.", "ru": "Погода в окне и команда /weather. Берёт данные у open-meteo.com.", "es": "El tiempo en una ventana y el comando /weather. Usa open-meteo.com.", "pt": "O tempo em uma janela e o comando /weather. Usa open-meteo.com.", "de": "Das Wetter in einem Fenster und der Befehl /weather. Nutzt open-meteo.com.", "fr": "La météo dans une fenêtre et la commande /weather. Utilise open-meteo.com.", "zh": "在窗口中查看天气，或使用命令 /weather。数据来自 open-meteo.com。", "ja": "ウィンドウと /weather コマンドで天気を表示。open-meteo.com を利用。", "tr": "Pencerede hava durumu ve /weather komutu. open-meteo.com kullanır.", "uk": "Погода у вікні та команда /weather. Бере дані з open-meteo.com."},
  "hosts": ["geocoding-api.open-meteo.com", "api.open-meteo.com"],
  "settings": [
    {"key": "city", "type": "text", "title": {"en": "City", "ru": "Город", "es": "Ciudad", "pt": "Cidade", "de": "Stadt", "fr": "Ville", "zh": "城市", "ja": "都市", "tr": "Şehir", "uk": "Місто"}, "default": ""}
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
  search: {"en": "City", "ru": "Город", "es": "Ciudad", "pt": "Cidade", "de": "Stadt", "fr": "Ville", "zh": "城市", "ja": "都市", "tr": "Şehir", "uk": "Місто"},
  none: {"en": "There is no such city", "ru": "Такого города нет", "es": "No existe esa ciudad", "pt": "Cidade não encontrada", "de": "Diese Stadt gibt es nicht", "fr": "Ville introuvable", "zh": "没有这个城市", "ja": "都市が見つかりません", "tr": "Böyle bir şehir yok", "uk": "Такого міста немає"},
  fail: {"en": "The weather service does not answer", "ru": "Сервис погоды не отвечает", "es": "El servicio no responde", "pt": "O serviço não responde", "de": "Der Wetterdienst antwortet nicht", "fr": "Le service météo ne répond pas", "zh": "天气服务没有响应", "ja": "天気サービスが応答しません", "tr": "Hava durumu servisi yanıt vermiyor", "uk": "Сервіс погоди не відповідає"},
  ask: {"en": "Write a city: /weather Riga", "ru": "Напишите город: /weather Рига", "es": "Escribe una ciudad: /weather Riga", "pt": "Escreva uma cidade: /weather Riga", "de": "Schreibe eine Stadt: /weather Riga", "fr": "Écrivez une ville : /weather Riga", "zh": "请写城市：/weather Riga", "ja": "都市を書いてください：/weather Riga", "tr": "Bir şehir yazın: /weather Riga", "uk": "Напишіть місто: /weather Рига"},
  days: {"en": "Sun Mon Tue Wed Thu Fri Sat", "ru": "вс пн вт ср чт пт сб", "es": "dom lun mar mié jue vie sáb", "pt": "dom seg ter qua qui sex sáb", "de": "So Mo Di Mi Do Fr Sa", "fr": "dim lun mar mer jeu ven sam", "zh": "周日 周一 周二 周三 周四 周五 周六", "ja": "日 月 火 水 木 金 土", "tr": "Paz Pzt Sal Çar Per Cum Cmt", "uk": "нд пн вт ср чт пт сб"},
  wind: {"en": "wind {n} m/s", "ru": "ветер {n} м/с", "es": "viento {n} m/s", "pt": "vento {n} m/s", "de": "Wind {n} m/s", "fr": "vent {n} m/s", "zh": "风速 {n} 米/秒", "ja": "風速 {n} m/s", "tr": "rüzgâr {n} m/s", "uk": "вітер {n} м/с"},
};
const say = (key, language) => TEXTS[key][language] ?? TEXTS[key].en;

// The codes of open-meteo.com.
const picture = (code) => {
  if (code === 0) return '☀️';
  if (code <= 2) return '🌤️';
  if (code === 3) return '☁️';
  if (code <= 48) return '🌫️';
  if (code <= 67) return '🌧️';
  if (code <= 77) return '🌨️';
  if (code <= 82) return '🌦️';
  if (code <= 86) return '🌨️';
  return '⛈️';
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
    daily: 'weather_code,temperature_2m_max,temperature_2m_min',
    wind_speed_unit: 'ms',
    timezone: 'auto',
    forecast_days: 6,
  });
  const { current, daily } = now;
  const line =
    `${picture(current.weather_code)} ${place.name}: ${degrees(current.temperature_2m)}, ` +
    say('wind', koksha.language).replace('{n}', Math.round(current.wind_speed_10m));
  const names = say('days', koksha.language).split(' ');
  const days = daily.time.map((date, i) => ({
    name: names[new Date(`${date}T12:00:00Z`).getUTCDay()],
    picture: picture(daily.weather_code[i]),
    range: `${degrees(daily.temperature_2m_min[i])} … ${degrees(daily.temperature_2m_max[i])}`,
  }));
  return { line, days };
};

koksha.app((app) => {
  let city = app.storage.get('city', app.settings.city);
  let body = [];
  let asked = 0;
  const draw = () =>
    app.window(say('search', app.language), [
      ui.input('', { value: city, hint: say('search', app.language), onSubmit: look }),
      ...body,
    ]);
  const look = async (name) => {
    city = String(name).trim();
    app.storage.set('city', city);
    asked += 1;
    const mine = asked;
    if (!city) return;
    body = [ui.text('…', { style: 'muted' })];
    draw();
    let next;
    try {
      const w = await weather(app, city);
      next = w
        ? [
            ui.text(w.line, { style: 'title' }),
            ...w.days.map((d) => ui.text(`${d.picture} ${d.name}  ${d.range}`)),
            ui.text('open-meteo.com', { style: 'small' }),
          ]
        : [ui.text(say('none', app.language))];
    } catch (e) {
      app.log(e);
      next = [ui.text(say('fail', app.language))];
    }
    // Another city was asked for meanwhile.
    if (mine !== asked) return;
    body = next;
    draw();
  };
  app.on('button', () => {
    draw();
    look(city);
  });
  app.on('settings', () => {
    if (app.settings.city) city = app.settings.city;
  });
  app.on('close', () => {
    asked += 1;
    body = [];
  });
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
