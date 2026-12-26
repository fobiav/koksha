/* koksha-extension
{
  "api": 1,
  "id": "control",
  "icon": "🖱️",
  "version": "1.1.0",
  "name": {"en": "Advanced remote control settings", "ru": "Расширенные настройки удалённого управления", "es": "Ajustes avanzados del control remoto", "pt": "Definições avançadas do controlo remoto", "de": "Erweiterte Einstellungen der Fernsteuerung", "fr": "Réglages avancés du contrôle à distance", "zh": "远程控制高级设置", "ja": "リモート操作の詳細設定", "tr": "Gelişmiş uzaktan denetim ayarları", "uk": "Розширені налаштування віддаленого керування"},
  "description": {"en": "Remote control of a screen: which cursor is seen, the quality and smoothing of the picture for a shorter delay, and where every millisecond goes.", "ru": "Удалённое управление экраном: какой курсор видно, качество и сглаживание картинки, чтобы задержка была меньше, и куда уходит каждая миллисекунда.", "es": "Control remoto de una pantalla: qué cursor se ve, la calidad y el suavizado de la imagen para reducir el retardo, y adónde va cada milisegundo.", "pt": "Controlo remoto de um ecrã: que cursor se vê, a qualidade e a suavização da imagem para reduzir o atraso, e para onde vai cada milissegundo.", "de": "Fernsteuerung eines Bildschirms: welcher Mauszeiger zu sehen ist, Qualität und Glättung des Bildes für weniger Verzögerung und wohin jede Millisekunde geht.", "fr": "Contrôle à distance d’un écran : quel curseur est visible, la qualité et le lissage de l’image pour réduire le délai, et où passe chaque milliseconde.", "zh": "远程控制屏幕：显示哪个光标，调节画质和平滑度以降低延迟，并查看每一毫秒用在哪里。", "ja": "画面のリモート操作：どのカーソルを表示するか、遅延を減らすための画質となめらかさ、そして1ミリ秒ごとの内訳。", "tr": "Ekranın uzaktan denetimi: hangi imleç görünsün, gecikmeyi azaltmak için görüntü kalitesi ve yumuşatma, her milisaniyenin nereye gittiği.", "uk": "Віддалене керування екраном: який курсор видно, якість і згладжування картинки, щоб затримка була меншою, і куди йде кожна мілісекунда."},
  "permissions": ["control"],
  "buttons": [
    {"id": "menu", "place": "menu", "icon": "🖱️", "title": {"en": "Remote control", "ru": "Удалённое управление", "es": "Control remoto", "pt": "Controlo remoto", "de": "Fernsteuerung", "fr": "Contrôle à distance", "zh": "远程控制", "ja": "リモート操作", "tr": "Uzaktan denetim", "uk": "Віддалене керування"}},
    {"id": "call", "place": "call", "icon": "🖱️", "title": {"en": "Advanced remote control settings", "ru": "Расширенные настройки удалённого управления", "es": "Ajustes avanzados del control remoto", "pt": "Definições avançadas do controlo remoto", "de": "Erweiterte Einstellungen der Fernsteuerung", "fr": "Réglages avancés du contrôle à distance", "zh": "远程控制高级设置", "ja": "リモート操作の詳細設定", "tr": "Gelişmiş uzaktan denetim ayarları", "uk": "Розширені налаштування віддаленого керування"}}
  ]
}
*/

const TEXTS = {
  title: {"en": "Remote control", "ru": "Удалённое управление", "es": "Control remoto", "pt": "Controlo remoto", "de": "Fernsteuerung", "fr": "Contrôle à distance", "zh": "远程控制", "ja": "リモート操作", "tr": "Uzaktan denetim", "uk": "Віддалене керування"},
  tabStats: {"en": "Numbers", "ru": "Числа", "es": "Cifras", "pt": "Números", "de": "Zahlen", "fr": "Chiffres", "zh": "数据", "ja": "数値", "tr": "Sayılar", "uk": "Числа"},
  tabCursor: {"en": "Cursor", "ru": "Курсор", "es": "Cursor", "pt": "Cursor", "de": "Mauszeiger", "fr": "Curseur", "zh": "光标", "ja": "カーソル", "tr": "İmleç", "uk": "Курсор"},
  tabPicture: {"en": "Picture", "ru": "Картинка", "es": "Imagen", "pt": "Imagem", "de": "Bild", "fr": "Image", "zh": "画面", "ja": "映像", "tr": "Görüntü", "uk": "Картинка"},
  shape: {"en": "What mine is like", "ru": "Как выглядит мой", "es": "Cómo es el mío", "pt": "Como é o meu", "de": "Wie meiner aussieht", "fr": "Aspect du mien", "zh": "我的光标样式", "ja": "自分のカーソルの形", "tr": "Benimki nasıl görünür", "uk": "Який вигляд має мій"},
  system: {"en": "Ordinary", "ru": "Обычный", "es": "Normal", "pt": "Normal", "de": "Gewöhnlich", "fr": "Ordinaire", "zh": "普通", "ja": "通常", "tr": "Olağan", "uk": "Звичайний"},
  hidden: {"en": "Hidden", "ru": "Спрятан", "es": "Oculto", "pt": "Oculto", "de": "Verborgen", "fr": "Masqué", "zh": "隐藏", "ja": "非表示", "tr": "Gizli", "uk": "Схований"},
  arrow: {"en": "Drawn arrow", "ru": "Своя стрелка", "es": "Flecha dibujada", "pt": "Seta desenhada", "de": "Gezeichneter Pfeil", "fr": "Flèche dessinée", "zh": "绘制的箭头", "ja": "描いた矢印", "tr": "Çizilmiş ok", "uk": "Своя стрілка"},
  dot: {"en": "Dot", "ru": "Точка", "es": "Punto", "pt": "Ponto", "de": "Punkt", "fr": "Point", "zh": "圆点", "ja": "点", "tr": "Nokta", "uk": "Крапка"},
  cross: {"en": "Cross", "ru": "Крестик", "es": "Cruz", "pt": "Cruz", "de": "Kreuz", "fr": "Croix", "zh": "十字", "ja": "十字", "tr": "Artı", "uk": "Хрестик"},
  ring: {"en": "Ring", "ru": "Кольцо", "es": "Anillo", "pt": "Anel", "de": "Ring", "fr": "Anneau", "zh": "圆环", "ja": "輪", "tr": "Halka", "uk": "Кільце"},
  scale: {"en": "Its size", "ru": "Его размер", "es": "Su tamaño", "pt": "O seu tamanho", "de": "Seine Größe", "fr": "Sa taille", "zh": "大小", "ja": "大きさ", "tr": "Boyutu", "uk": "Його розмір"},
  color: {"en": "Its colour", "ru": "Его цвет", "es": "Su color", "pt": "A sua cor", "de": "Seine Farbe", "fr": "Sa couleur", "zh": "颜色", "ja": "色", "tr": "Rengi", "uk": "Його колір"},
  white: {"en": "White", "ru": "Белый", "es": "Blanco", "pt": "Branco", "de": "Weiß", "fr": "Blanc", "zh": "白色", "ja": "白", "tr": "Beyaz", "uk": "Білий"},
  red: {"en": "Red", "ru": "Красный", "es": "Rojo", "pt": "Vermelho", "de": "Rot", "fr": "Rouge", "zh": "红色", "ja": "赤", "tr": "Kırmızı", "uk": "Червоний"},
  yellow: {"en": "Yellow", "ru": "Жёлтый", "es": "Amarillo", "pt": "Amarelo", "de": "Gelb", "fr": "Jaune", "zh": "黄色", "ja": "黄", "tr": "Sarı", "uk": "Жовтий"},
  green: {"en": "Green", "ru": "Зелёный", "es": "Verde", "pt": "Verde", "de": "Grün", "fr": "Vert", "zh": "绿色", "ja": "緑", "tr": "Yeşil", "uk": "Зелений"},
  blue: {"en": "Blue", "ru": "Синий", "es": "Azul", "pt": "Azul", "de": "Blau", "fr": "Bleu", "zh": "蓝色", "ja": "青", "tr": "Mavi", "uk": "Синій"},
  presses: {"en": "Show where I press", "ru": "Показывать мои нажатия", "es": "Mostrar dónde hago clic", "pt": "Mostrar onde clico", "de": "Meine Klicks zeigen", "fr": "Montrer mes clics", "zh": "显示我的点击位置", "ja": "クリックした場所を表示", "tr": "Tıkladığım yeri göster", "uk": "Показувати мої натискання"},
  still: {"en": "Hide it when it is still", "ru": "Прятать, когда не двигается", "es": "Ocultarlo si no se mueve", "pt": "Ocultar quando está parado", "de": "Verbergen, wenn er ruht", "fr": "Le masquer s’il ne bouge pas", "zh": "静止时隐藏", "ja": "動かないときは隠す", "tr": "Hareketsizken gizle", "uk": "Ховати, коли не рухається"},
  never: {"en": "never", "ru": "никогда", "es": "nunca", "pt": "nunca", "de": "nie", "fr": "jamais", "zh": "从不", "ja": "しない", "tr": "asla", "uk": "ніколи"},
  after: {"en": "after {0} s", "ru": "через {0} с", "es": "tras {0} s", "pt": "após {0} s", "de": "nach {0} s", "fr": "après {0} s", "zh": "{0} 秒后", "ja": "{0} 秒後", "tr": "{0} sn sonra", "uk": "через {0} с"},
  wheel: {"en": "Speed of the wheel", "ru": "Скорость колеса", "es": "Velocidad de la rueda", "pt": "Velocidade da roda", "de": "Tempo des Mausrads", "fr": "Vitesse de la molette", "zh": "滚轮速度", "ja": "ホイールの速さ", "tr": "Tekerlek hızı", "uk": "Швидкість колеса"},
  back: {"en": "The wheel turns the other way round", "ru": "Крутить колесо в обратную сторону", "es": "La rueda gira al revés", "pt": "A roda gira ao contrário", "de": "Mausrad andersherum", "fr": "Molette inversée", "zh": "滚轮反向", "ja": "ホイールを逆向きに", "tr": "Tekerlek ters dönsün", "uk": "Крутити колесо у зворотний бік"},
  hereTitle: {"en": "When this computer is controlled", "ru": "Когда управляют этим компьютером", "es": "Cuando controlan este equipo", "pt": "Quando este computador é controlado", "de": "Wenn dieser Computer gesteuert wird", "fr": "Quand cet ordinateur est contrôlé", "zh": "当本机被控制时", "ja": "このパソコンが操作されるとき", "tr": "Bu bilgisayar denetlenirken", "uk": "Коли керують цим комп’ютером"},
  limit: {"en": "Keep the delay", "ru": "Держать задержку", "es": "Mantener el retardo", "pt": "Manter o atraso", "de": "Verzögerung halten", "fr": "Tenir le délai", "zh": "控制延迟", "ja": "遅延を保つ", "tr": "Gecikmeyi koru", "uk": "Тримати затримку"},
  off: {"en": "does not matter", "ru": "не важно", "es": "no importa", "pt": "não importa", "de": "egal", "fr": "peu importe", "zh": "不限", "ja": "気にしない", "tr": "önemli değil", "uk": "не важливо"},
  below: {"en": "up to {0} ms", "ru": "до {0} мс", "es": "hasta {0} ms", "pt": "até {0} ms", "de": "bis {0} ms", "fr": "jusqu’à {0} ms", "zh": "不超过 {0} 毫秒", "ja": "{0} ミリ秒まで", "tr": "en çok {0} ms", "uk": "до {0} мс"},
  limitNote: {"en": "When the delay is longer, the picture becomes simpler step by step, and better again when there is room. A long way through the network cannot be made shorter.", "ru": "Когда задержка больше, картинка понемногу упрощается, а когда есть запас, возвращается. Долгий путь по сети этим не укоротить.", "es": "Si el retardo es mayor, la imagen se simplifica poco a poco y vuelve cuando hay margen. Un camino largo por la red no se puede acortar.", "pt": "Se o atraso for maior, a imagem fica mais simples aos poucos e volta quando há margem. Um caminho longo na rede não se encurta assim.", "de": "Ist die Verzögerung länger, wird das Bild schrittweise einfacher und wieder besser, wenn Platz ist. Ein langer Weg durchs Netz wird davon nicht kürzer.", "fr": "Si le délai est plus long, l’image se simplifie peu à peu, puis revient quand il y a de la marge. Un long trajet réseau ne peut pas être raccourci.", "zh": "延迟过长时，画面会逐步简化，有余量时再恢复。网络路程过长无法因此缩短。", "ja": "遅延が長いと映像を少しずつ軽くし、余裕ができると戻します。ネットワークの長い経路は短くできません。", "tr": "Gecikme uzarsa görüntü adım adım sadeleşir, yer olunca geri döner. Uzun ağ yolu bununla kısalmaz.", "uk": "Коли затримка більша, картинка потроху спрощується, а коли є запас, повертається. Довгий шлях мережею цим не скоротити."},
  eased: {"en": "The picture is simpler now for the delay: step {0} of {1}", "ru": "Картинка сейчас проще ради задержки: ступень {0} из {1}", "es": "La imagen es más simple por el retardo: paso {0} de {1}", "pt": "A imagem está mais simples pelo atraso: passo {0} de {1}", "de": "Das Bild ist jetzt für die Verzögerung einfacher: Stufe {0} von {1}", "fr": "L’image est plus simple pour le délai : étape {0} sur {1}", "zh": "为降低延迟，画面已简化：第 {0} 级，共 {1} 级", "ja": "遅延のため映像を軽くしています：{1} 段階中 {0}", "tr": "Gecikme için görüntü sadeleşti: {1} adımdan {0}.", "uk": "Картинка зараз простіша заради затримки: щабель {0} із {1}"},
  useless: {"en": "A simpler picture did not shorten the delay, so it is as before.", "ru": "Картинка попроще задержку не уменьшила, поэтому она прежняя.", "es": "Una imagen más simple no redujo el retardo, así que sigue como antes.", "pt": "Uma imagem mais simples não reduziu o atraso, por isso está como antes.", "de": "Ein einfacheres Bild hat die Verzögerung nicht verkürzt, also ist es wie vorher.", "fr": "Une image plus simple n’a pas réduit le délai, elle est donc comme avant.", "zh": "简化画面没有降低延迟，因此已恢复。", "ja": "映像を軽くしても遅延が減らなかったため、元に戻しました。", "tr": "Daha sade görüntü gecikmeyi kısaltmadı, bu yüzden eskisi gibi.", "uk": "Простіша картинка затримку не зменшила, тому вона як була."},
  onChart: {"en": "On the chart", "ru": "На графике", "es": "En el gráfico", "pt": "No gráfico", "de": "Im Diagramm", "fr": "Sur le graphique", "zh": "图表显示", "ja": "グラフ", "tr": "Grafikte", "uk": "На графіку"},
  whole: {"en": "The whole delay", "ru": "Вся задержка", "es": "Todo el retardo", "pt": "Todo o atraso", "de": "Ganze Verzögerung", "fr": "Tout le délai", "zh": "全部延迟", "ja": "遅延全体", "tr": "Tüm gecikme", "uk": "Уся затримка"},
  period: {"en": "For", "ru": "За", "es": "Durante", "pt": "Durante", "de": "Für", "fr": "Sur", "zh": "时间", "ja": "期間", "tr": "Süre", "uk": "За"},
  minutes: {"en": "{0} min", "ru": "{0} мин", "es": "{0} min", "pt": "{0} min", "de": "{0} Min.", "fr": "{0} min", "zh": "{0} 分钟", "ja": "{0} 分", "tr": "{0} dk", "uk": "{0} хв"},
  cursor: {"en": "Which cursor is seen", "ru": "Какой курсор видно", "es": "Qué cursor se ve", "pt": "Que cursor se vê", "de": "Sichtbarer Mauszeiger", "fr": "Curseur visible", "zh": "显示哪个光标", "ja": "表示するカーソル", "tr": "Hangi imleç görünür", "uk": "Який курсор видно"},
  theirs: {"en": "Of that computer", "ru": "Того компьютера", "es": "Del otro equipo", "pt": "Do outro computador", "de": "Des anderen Computers", "fr": "De l’autre ordinateur", "zh": "对方电脑的", "ja": "相手のパソコン", "tr": "O bilgisayarınki", "uk": "Того комп’ютера"},
  mine: {"en": "Mine", "ru": "Мой", "es": "El mío", "pt": "O meu", "de": "Meiner", "fr": "Le mien", "zh": "我的", "ja": "自分の", "tr": "Benimki", "uk": "Мій"},
  both: {"en": "Both", "ru": "Оба", "es": "Los dos", "pt": "Ambos", "de": "Beide", "fr": "Les deux", "zh": "两个", "ja": "両方", "tr": "İkisi de", "uk": "Обидва"},
  theirsNote: {"en": "One cursor, right where the clicks go. It moves together with the picture.", "ru": "Один курсор, ровно там, куда попадают нажатия. Движется вместе с картинкой.", "es": "Un solo cursor, justo donde caen los clics. Se mueve con la imagen.", "pt": "Um só cursor, exatamente onde caem os cliques. Move-se com a imagem.", "de": "Ein Mauszeiger, genau dort, wo die Klicks landen. Er bewegt sich mit dem Bild.", "fr": "Un seul curseur, là où tombent les clics. Il bouge avec l’image.", "zh": "只有一个光标，就在点击的位置，随画面移动。", "ja": "カーソルは1つで、クリックされる位置にあります。画面と一緒に動きます。", "tr": "Tek imleç, tıklamaların tam yerinde. Görüntüyle birlikte hareket eder.", "uk": "Один курсор, саме там, куди потрапляють натискання. Рухається разом із картинкою."},
  mineNote: {"en": "Your cursor answers at once, theirs is taken out of the picture. If it is still there, turn on “Hide the cursor of the system” on that computer.", "ru": "Ваш курсор отвечает сразу, а тот убирается из картинки. Если он всё равно виден, включите на том компьютере «Прятать курсор системы».", "es": "Tu cursor responde al instante y el otro se quita de la imagen. Si sigue ahí, activa «Ocultar el cursor del sistema» en ese equipo.", "pt": "O seu cursor responde logo e o outro sai da imagem. Se ainda lá estiver, ligue «Ocultar o cursor do sistema» nesse computador.", "de": "Dein Mauszeiger reagiert sofort, der andere wird aus dem Bild genommen. Ist er noch da, schalte dort „Mauszeiger des Systems verbergen“ ein.", "fr": "Votre curseur répond tout de suite, l’autre est retiré de l’image. S’il reste, activez « Masquer le curseur du système » sur cet ordinateur.", "zh": "你的光标立即响应，对方光标会从画面中移除。如果仍然可见，请在那台电脑上打开“隐藏系统光标”。", "ja": "自分のカーソルはすぐ反応し、相手のカーソルは映像から消えます。まだ見える場合は、相手のパソコンで「システムのカーソルを隠す」をオンにしてください。", "tr": "İmleciniz hemen yanıt verir, diğeri görüntüden çıkarılır. Hâlâ görünüyorsa o bilgisayarda “Sistem imlecini gizle”yi açın.", "uk": "Ваш курсор відповідає одразу, а той прибирається з картинки. Якщо він усе одно видимий, увімкніть на тому комп’ютері «Ховати курсор системи»."},
  picture: {"en": "The picture while I control", "ru": "Картинка, пока я управляю", "es": "La imagen mientras controlo", "pt": "A imagem enquanto controlo", "de": "Das Bild, während ich steuere", "fr": "L’image pendant que je contrôle", "zh": "我控制时的画面", "ja": "操作中の映像", "tr": "Ben denetlerken görüntü", "uk": "Картинка, поки я керую"},
  preset: {"en": "What matters", "ru": "Что важнее", "es": "Qué importa", "pt": "O que importa", "de": "Was zählt", "fr": "Priorité", "zh": "优先", "ja": "優先すること", "tr": "Öncelik", "uk": "Що важливіше"},
  usual: {"en": "As usual", "ru": "Как обычно", "es": "Como siempre", "pt": "Como sempre", "de": "Wie üblich", "fr": "Comme d’habitude", "zh": "照常", "ja": "いつも通り", "tr": "Her zamanki gibi", "uk": "Як зазвичай"},
  fast: {"en": "Shorter delay", "ru": "Меньше задержка", "es": "Menos retardo", "pt": "Menos atraso", "de": "Weniger Verzögerung", "fr": "Moins de délai", "zh": "更低延迟", "ja": "遅延を減らす", "tr": "Daha az gecikme", "uk": "Менша затримка"},
  sharp: {"en": "Sharper picture", "ru": "Чётче картинка", "es": "Imagen más nítida", "pt": "Imagem mais nítida", "de": "Schärferes Bild", "fr": "Image plus nette", "zh": "更清晰", "ja": "より鮮明に", "tr": "Daha net görüntü", "uk": "Чіткіша картинка"},
  weak: {"en": "Slow network", "ru": "Слабая сеть", "es": "Red lenta", "pt": "Rede lenta", "de": "Langsames Netz", "fr": "Réseau lent", "zh": "网络较慢", "ja": "遅い回線", "tr": "Yavaş ağ", "uk": "Слабка мережа"},
  own: {"en": "My own", "ru": "Своё", "es": "Propio", "pt": "Próprio", "de": "Eigenes", "fr": "Personnalisé", "zh": "自定义", "ja": "カスタム", "tr": "Kendi ayarım", "uk": "Своє"},
  speed: {"en": "Speed", "ru": "Скорость", "es": "Velocidad", "pt": "Velocidade", "de": "Tempo", "fr": "Débit", "zh": "码率", "ja": "速度", "tr": "Hız", "uk": "Швидкість"},
  fps: {"en": "Frames per second", "ru": "Кадров в секунду", "es": "Fotogramas por segundo", "pt": "Imagens por segundo", "de": "Bilder pro Sekunde", "fr": "Images par seconde", "zh": "每秒帧数", "ja": "毎秒フレーム数", "tr": "Saniyede kare", "uk": "Кадрів за секунду"},
  size: {"en": "Size of the picture", "ru": "Размер картинки", "es": "Tamaño de la imagen", "pt": "Tamanho da imagem", "de": "Bildgröße", "fr": "Taille de l’image", "zh": "画面尺寸", "ja": "映像のサイズ", "tr": "Görüntü boyutu", "uk": "Розмір картинки"},
  asIs: {"en": "as shared", "ru": "как у показа", "es": "como se comparte", "pt": "como partilhado", "de": "wie geteilt", "fr": "comme partagé", "zh": "与共享相同", "ja": "共有のまま", "tr": "paylaşıldığı gibi", "uk": "як у показу"},
  keep: {"en": "If it does not keep up", "ru": "Если не успевает", "es": "Si no da abasto", "pt": "Se não acompanhar", "de": "Wenn es nicht reicht", "fr": "Si ça ne suit pas", "zh": "跟不上时", "ja": "追いつかないとき", "tr": "Yetişemezse", "uk": "Якщо не встигає"},
  keepSize: {"en": "Keep the size", "ru": "Держать размер", "es": "Mantener el tamaño", "pt": "Manter o tamanho", "de": "Größe halten", "fr": "Garder la taille", "zh": "保持尺寸", "ja": "サイズを保つ", "tr": "Boyutu koru", "uk": "Тримати розмір"},
  keepSpeed: {"en": "Keep it smooth", "ru": "Держать плавность", "es": "Mantener la fluidez", "pt": "Manter a fluidez", "de": "Flüssig bleiben", "fr": "Garder la fluidité", "zh": "保持流畅", "ja": "なめらかさを保つ", "tr": "Akıcılığı koru", "uk": "Тримати плавність"},
  even: {"en": "Smooth the frames out: more even, but later", "ru": "Сглаживать кадры: ровнее, но позже", "es": "Suavizar los fotogramas: más regular, pero más tarde", "pt": "Suavizar as imagens: mais regular, mas mais tarde", "de": "Bilder glätten: gleichmäßiger, aber später", "fr": "Lisser les images : plus régulier, mais plus tard", "zh": "平滑帧：更均匀，但更晚", "ja": "フレームをならす：均一だが遅くなる", "tr": "Kareleri yumuşat: daha düzgün ama daha geç", "uk": "Згладжувати кадри: рівніше, але пізніше"},
  others: {"en": "Others who watch this screen see the same picture. After control everything is as before.", "ru": "Остальные зрители этого экрана видят такую же картинку. После управления всё становится как было.", "es": "Los demás que ven esta pantalla ven la misma imagen. Después del control todo vuelve a ser como antes.", "pt": "Os outros que veem este ecrã veem a mesma imagem. Depois do controlo tudo volta ao que era.", "de": "Andere Zuschauer dieses Bildschirms sehen dasselbe Bild. Nach der Steuerung ist alles wie vorher.", "fr": "Les autres spectateurs de cet écran voient la même image. Après le contrôle, tout redevient comme avant.", "zh": "其他观看者看到的画面相同。控制结束后恢复原样。", "ja": "この画面を見ている他の人にも同じ映像が見えます。操作が終わると元に戻ります。", "tr": "Bu ekranı izleyen diğerleri de aynı görüntüyü görür. Denetim bitince her şey eskisi gibi olur.", "uk": "Інші глядачі цього екрана бачать таку саму картинку. Після керування все стає як було."},
  reset: {"en": "Put everything back", "ru": "Вернуть как было", "es": "Restablecer todo", "pt": "Repor tudo", "de": "Alles zurücksetzen", "fr": "Tout rétablir", "zh": "全部恢复", "ja": "すべて元に戻す", "tr": "Hepsini sıfırla", "uk": "Повернути як було"},
  hideHere: {"en": "Hide the cursor of the system", "ru": "Прятать курсор системы", "es": "Ocultar el cursor del sistema", "pt": "Ocultar o cursor do sistema", "de": "Mauszeiger des Systems verbergen", "fr": "Masquer le curseur du système", "zh": "隐藏系统光标", "ja": "システムのカーソルを隠す", "tr": "Sistem imlecini gizle", "uk": "Ховати курсор системи"},
  hideNote: {"en": "While someone controls this computer, Windows does not draw its cursor at all, and they see only their own. It comes back as soon as you touch the mouse, and when control ends.", "ru": "Пока этим компьютером управляют, Windows совсем не рисует его курсор, и управляющий видит только свой. Он вернётся, как только вы тронете мышь, и когда управление закончится.", "es": "Mientras alguien controla este equipo, Windows no dibuja su cursor y esa persona solo ve el suyo. Vuelve en cuanto tocas el ratón y cuando termina el control.", "pt": "Enquanto alguém controla este computador, o Windows não desenha o cursor e essa pessoa só vê o seu. Volta assim que tocar no rato e quando o controlo terminar.", "de": "Solange jemand diesen Computer steuert, zeichnet Windows seinen Mauszeiger gar nicht, und man sieht nur den eigenen. Er kommt zurück, sobald du die Maus berührst und wenn die Steuerung endet.", "fr": "Pendant que quelqu’un contrôle cet ordinateur, Windows ne dessine plus son curseur et cette personne ne voit que le sien. Il revient dès que vous touchez la souris et à la fin du contrôle.", "zh": "有人控制这台电脑时，Windows 完全不绘制光标，对方只看到自己的光标。你一动鼠标或控制结束，光标就会恢复。", "ja": "誰かがこのパソコンを操作している間、Windows はカーソルを描かず、相手には自分のカーソルだけが見えます。マウスに触れるか操作が終わると戻ります。", "tr": "Biri bu bilgisayarı denetlerken Windows imlecini hiç çizmez, denetleyen yalnızca kendininkini görür. Fareye dokunduğunuzda ve denetim bitince geri gelir.", "uk": "Поки цим комп’ютером керують, Windows зовсім не малює його курсор, і той, хто керує, бачить лише свій. Він повернеться, щойно ви торкнетеся миші, і коли керування закінчиться."},
  idle: {"en": "The numbers appear while you watch a stream, share your screen or somebody controls a screen.", "ru": "Числа появятся, когда вы смотрите трансляцию, показываете экран или кто-то управляет экраном.", "es": "Los números aparecen mientras ves una transmisión, compartes tu pantalla o alguien controla una pantalla.", "pt": "Os números aparecem enquanto vê uma transmissão, partilha o ecrã ou alguém controla um ecrã.", "de": "Die Zahlen erscheinen, während du eine Übertragung ansiehst, deinen Bildschirm teilst oder jemand einen Bildschirm steuert.", "fr": "Les chiffres apparaissent quand vous regardez une diffusion, partagez votre écran ou que quelqu’un contrôle un écran.", "zh": "观看直播、共享屏幕或有人控制屏幕时会显示数据。", "ja": "配信を見ているとき、画面を共有しているとき、または誰かが画面を操作しているときに数値が表示されます。", "tr": "Bir yayını izlerken, ekranını paylaşırken veya biri bir ekranı denetlerken sayılar görünür.", "uk": "Числа з’являться, коли ви дивитеся трансляцію, показуєте екран або хтось керує екраном."},
  reply: {"en": "From a movement to the picture", "ru": "От движения до картинки", "es": "Del movimiento a la imagen", "pt": "Do movimento à imagem", "de": "Von der Bewegung zum Bild", "fr": "Du geste à l’image", "zh": "从移动到画面", "ja": "動きから映像まで", "tr": "Hareketten görüntüye", "uk": "Від руху до картинки"},
  delay: {"en": "Delay of the picture", "ru": "Задержка картинки", "es": "Retardo de la imagen", "pt": "Atraso da imagem", "de": "Verzögerung des Bildes", "fr": "Délai de l’image", "zh": "画面延迟", "ja": "映像の遅延", "tr": "Görüntü gecikmesi", "uk": "Затримка картинки"},
  minute: {"en": "From {0} to {2}, usually {1} ms", "ru": "От {0} до {2}, обычно {1} мс", "es": "De {0} a {2}, normalmente {1} ms", "pt": "De {0} a {2}, normalmente {1} ms", "de": "Von {0} bis {2}, meist {1} ms", "fr": "De {0} à {2}, en général {1} ms", "zh": "{0} 到 {2}，通常 {1} 毫秒", "ja": "{0}～{2}、通常 {1} ミリ秒", "tr": "{0} ile {2} arası, genelde {1} ms", "uk": "Від {0} до {2}, зазвичай {1} мс"},
  input: {"en": "Input on its way", "ru": "Мышь в пути", "es": "Entrada en camino", "pt": "Entrada a caminho", "de": "Eingabe unterwegs", "fr": "Saisie en route", "zh": "输入传输", "ja": "入力の到達", "tr": "Girdi yolda", "uk": "Миша в дорозі"},
  doing: {"en": "Input is done", "ru": "Ввод выполняется", "es": "Se ejecuta", "pt": "A executar", "de": "Eingabe ausgeführt", "fr": "Exécution", "zh": "执行输入", "ja": "入力の実行", "tr": "Girdi uygulanıyor", "uk": "Ввід виконується"},
  encoding: {"en": "Compressing", "ru": "Сжатие", "es": "Compresión", "pt": "Compressão", "de": "Komprimieren", "fr": "Compression", "zh": "压缩", "ja": "圧縮", "tr": "Sıkıştırma", "uk": "Стиснення"},
  queue: {"en": "Waits to be sent", "ru": "Ждёт отправки", "es": "Espera de envío", "pt": "Espera de envio", "de": "Wartet auf Versand", "fr": "Attente d’envoi", "zh": "等待发送", "ja": "送信待ち", "tr": "Gönderim bekliyor", "uk": "Чекає відправки"},
  way: {"en": "Network", "ru": "Сеть", "es": "Red", "pt": "Rede", "de": "Netz", "fr": "Réseau", "zh": "网络", "ja": "回線", "tr": "Ağ", "uk": "Мережа"},
  buffer: {"en": "Smoothing here", "ru": "Сглаживание здесь", "es": "Suavizado aquí", "pt": "Suavização aqui", "de": "Glättung hier", "fr": "Lissage ici", "zh": "本机平滑", "ja": "こちらでの平滑化", "tr": "Burada yumuşatma", "uk": "Згладжування тут"},
  decoding: {"en": "Unpacking", "ru": "Распаковка", "es": "Descompresión", "pt": "Descompressão", "de": "Entpacken", "fr": "Décompression", "zh": "解压", "ja": "展開", "tr": "Açma", "uk": "Розпакування"},
  frames: {"en": "Picture", "ru": "Картинка", "es": "Imagen", "pt": "Imagem", "de": "Bild", "fr": "Image", "zh": "画面", "ja": "映像", "tr": "Görüntü", "uk": "Картинка"},
  codec: {"en": "Codec", "ru": "Кодек", "es": "Códec", "pt": "Codec", "de": "Codec", "fr": "Codec", "zh": "编码", "ja": "コーデック", "tr": "Kodek", "uk": "Кодек"},
  upTo: {"en": "up to {0}", "ru": "до {0}", "es": "hasta {0}", "pt": "até {0}", "de": "bis {0}", "fr": "jusqu’à {0}", "zh": "最高 {0}", "ja": "最大 {0}", "tr": "en çok {0}", "uk": "до {0}"},
  loss: {"en": "Lost", "ru": "Потери", "es": "Pérdidas", "pt": "Perdas", "de": "Verloren", "fr": "Pertes", "zh": "丢包", "ja": "損失", "tr": "Kayıp", "uk": "Втрати"},
  inputLost: {"en": "Lost movements", "ru": "Потеряно движений", "es": "Movimientos perdidos", "pt": "Movimentos perdidos", "de": "Verlorene Bewegungen", "fr": "Gestes perdus", "zh": "丢失的移动", "ja": "失われた動き", "tr": "Kaybolan hareket", "uk": "Втрачено рухів"},
  freezes: {"en": "Freezes", "ru": "Замирания", "es": "Congelaciones", "pt": "Paragens", "de": "Standbilder", "fr": "Blocages", "zh": "卡顿", "ja": "停止", "tr": "Donma", "uk": "Завмирання"},
  route: {"en": "Way", "ru": "Путь", "es": "Ruta", "pt": "Caminho", "de": "Weg", "fr": "Chemin", "zh": "线路", "ja": "経路", "tr": "Yol", "uk": "Шлях"},
  direct: {"en": "directly", "ru": "напрямую", "es": "directo", "pt": "direto", "de": "direkt", "fr": "direct", "zh": "直连", "ja": "直接", "tr": "doğrudan", "uk": "напряму"},
  server: {"en": "through the server", "ru": "через сервер", "es": "por el servidor", "pt": "pelo servidor", "de": "über den Server", "fr": "par le serveur", "zh": "经服务器", "ja": "サーバー経由", "tr": "sunucu üzerinden", "uk": "через сервер"},
  fastLine: {"en": "Own line for the mouse", "ru": "Своя линия для мыши", "es": "Línea propia del ratón", "pt": "Linha própria do rato", "de": "Eigene Leitung für die Maus", "fr": "Ligne à part pour la souris", "zh": "鼠标专线", "ja": "マウス専用回線", "tr": "Fare için ayrı hat", "uk": "Своя лінія для миші"},
  yes: {"en": "yes", "ru": "есть", "es": "sí", "pt": "sim", "de": "ja", "fr": "oui", "zh": "有", "ja": "あり", "tr": "var", "uk": "є"},
  no: {"en": "no", "ru": "нет", "es": "no", "pt": "não", "de": "nein", "fr": "non", "zh": "无", "ja": "なし", "tr": "yok", "uk": "немає"},
  part: {"en": "Not everything is known about the other side yet, the real delay is longer.", "ru": "О той стороне известно ещё не всё, на деле задержка больше.", "es": "Aún no se sabe todo del otro lado, el retardo real es mayor.", "pt": "Ainda não se sabe tudo do outro lado, o atraso real é maior.", "de": "Über die andere Seite ist noch nicht alles bekannt, die echte Verzögerung ist größer.", "fr": "On ne sait pas encore tout de l’autre côté, le délai réel est plus long.", "zh": "对方的信息尚不完整，实际延迟更长。", "ja": "相手側の情報がまだ揃っていません。実際の遅延はもっと長いです。", "tr": "Karşı taraf hakkında henüz her şey bilinmiyor, gerçek gecikme daha uzun.", "uk": "Про той бік відомо ще не все, насправді затримка більша."},
  overlay: {"en": "Show the delay over the stream", "ru": "Показывать задержку поверх трансляции", "es": "Mostrar el retardo sobre la transmisión", "pt": "Mostrar o atraso sobre a transmissão", "de": "Verzögerung über der Übertragung zeigen", "fr": "Afficher le délai sur la diffusion", "zh": "在共享画面上显示延迟", "ja": "配信の上に遅延を表示", "tr": "Gecikmeyi yayının üzerinde göster", "uk": "Показувати затримку поверх трансляції"},
  ms: {"en": "ms", "ru": "мс", "es": "ms", "pt": "ms", "de": "ms", "fr": "ms", "zh": "毫秒", "ja": "ミリ秒", "tr": "ms", "uk": "мс"},
  mbit: {"en": "Mbit/s", "ru": "Мбит/с", "es": "Mbit/s", "pt": "Mbit/s", "de": "Mbit/s", "fr": "Mbit/s", "zh": "Mbit/s", "ja": "Mbit/s", "tr": "Mbit/s", "uk": "Мбіт/с"},
};

// How the picture is sent while I control; what is not here stays as shared.
const USUAL = { kbps: null, fps: null, size: 1, keep: 'size', even: false };
const PRESETS = {
  usual: USUAL,
  fast: { ...USUAL, size: 0.75, keep: 'speed' },
  sharp: { ...USUAL, kbps: 20000 },
  weak: { ...USUAL, kbps: 1500, size: 0.5, keep: 'speed' },
};
const CURSOR = {
  cursor: 'theirs',
  shape: 'system',
  scale: 1,
  color: 'white',
  presses: false,
  still: 0,
  wheel: 1,
  back: false,
};
const COLORS = { white: '#ffffff', red: '#ff3b30', yellow: '#ffd60a', green: '#30d158', blue: '#3390ec' };

// The picture becomes simpler by these steps when the delay is longer than was asked.
const LADDER = [
  { kbps: 8000, size: 1 },
  { kbps: 6000, size: 0.75 },
  { kbps: 4000, size: 0.75 },
  { kbps: 2000, size: 0.5 },
];

const STEPS = ['encoding', 'queue', 'way', 'buffer', 'decoding'];
const MINUTE = 60;
const PERIODS = [1, 5, 15];
// So many points of the chart are enough for its width.
const POINTS = 160;
const WIDTH = 320;
const BLUE = '#3390ec';
const AMBER = '#e0922f';
const GRID = '#8a94a6';

koksha.app((app) => {
  const say = (key, ...values) =>
    values.reduce((text, v, i) => text.replace(`{${i}}`, v), TEXTS[key][app.language] ?? TEXTS[key].en);
  const chosen = { ...USUAL, ...CURSOR, limit: 0, hideHere: false, overlay: false, ...app.storage.get('chosen', {}) };
  // Version 1.0 had one more: as in the settings of the app.
  if (chosen.cursor === 'app') chosen.cursor = CURSOR.cursor;
  const view = { period: 1, step: 'whole', ...app.storage.get('view', {}) };
  let page = 'cursor';
  let open = false;
  let now = { role: null, stats: null };
  // The numbers of every second.
  let past = [];

  const known = (v) => v !== null && v !== undefined;
  const wholeOf = (s) => s.control ?? s.total;
  const middle = (all) => [...all].sort((a, b) => a - b)[all.length >> 1];

  // The delay that was asked for: the step of the ladder, seconds to wait, seconds of quiet, the
  // delay before the first step.
  const fresh = () => ({ level: 0, wait: 0, quiet: 0, before: 0, useless: false, last: [] });
  let guard = fresh();

  const apply = () => {
    const { color, back, wheel, limit, ...rest } = chosen;
    const step = LADDER[guard.level - 1];
    app.control({
      ...rest,
      color: color === 'white' ? undefined : COLORS[color],
      wheel: back ? -wheel : wheel,
      ...(step && { kbps: Math.min(rest.kbps ?? step.kbps, step.kbps), size: Math.min(rest.size, step.size), keep: 'speed' }),
      // The numbers of a stream that is only watched are gathered while they are looked at.
      streams: open && page === 'stats',
    });
  };

  const climb = (level, change) => {
    guard = { ...guard, quiet: 0, useless: false, last: [], wait: 8, level, ...change };
    apply();
  };

  const watch = (delay) => {
    if (guard.wait > 0) {
      guard.wait -= 1;
      return;
    }
    guard.last = [...guard.last, delay].slice(-5);
    if (guard.last.length < 5) return;
    const usual = middle(guard.last);
    if (usual > chosen.limit) {
      guard.quiet = 0;
      if (guard.level < LADDER.length) climb(guard.level + 1, guard.level === 0 ? { before: usual } : {});
      // It is not about the picture: no sense in a bad one.
      else if (usual > guard.before * 0.9) climb(0, { wait: 120, useless: true });
    } else if (usual < chosen.limit * 0.7 && guard.level > 0) {
      guard.quiet += 1;
      if (guard.quiet >= 30) climb(guard.level - 1);
    } else {
      guard.quiet = 0;
    }
  };

  // A slider under the mouse changes many times a second, the storage is not for that.
  let saving = null;
  const change = (values) => {
    Object.assign(chosen, values);
    apply();
    saving ??= setTimeout(() => {
      saving = null;
      app.storage.set('chosen', chosen);
    }, 1000);
    draw();
  };
  const look = (values) => {
    Object.assign(view, values);
    app.storage.set('view', view);
    draw();
  };
  const set = (key) => (value) => change({ [key]: value });

  const preset = () =>
    Object.keys(PRESETS).find((name) => Object.keys(USUAL).every((key) => PRESETS[name][key] === chosen[key])) ?? 'own';

  const choice = (key, value, options, onChange) =>
    ui.choice(say(key), options.map(([v, title]) => ({ value: v, title })), value, onChange);

  const cursor = () => [
    choice('cursor', chosen.cursor, ['theirs', 'mine', 'both'].map((c) => [c, say(c)]), set('cursor')),
    chosen.cursor !== 'both' && ui.text(say(`${chosen.cursor}Note`), { style: 'muted' }),
    choice(
      'shape',
      chosen.shape,
      [
        ['system', say(chosen.cursor === 'theirs' ? 'hidden' : 'system')],
        ...['arrow', 'dot', 'cross', 'ring'].map((v) => [v, say(v)]),
      ],
      set('shape'),
    ),
    chosen.shape !== 'system' &&
      ui.slider(say('scale'), {
        value: chosen.scale,
        min: 1,
        max: 4,
        step: 0.5,
        label: `×${chosen.scale}`,
        onChange: set('scale'),
      }),
    chosen.shape !== 'system' && choice('color', chosen.color, Object.keys(COLORS).map((v) => [v, say(v)]), set('color')),
    choice('still', chosen.still, [[0, say('never')], ...[1, 3, 10].map((v) => [v, say('after', v)])], set('still')),
    ui.toggle(say('presses'), chosen.presses, set('presses')),
    ui.divider(),
    ui.slider(say('wheel'), {
      value: chosen.wheel,
      min: 0.5,
      max: 4,
      step: 0.5,
      label: `×${chosen.wheel}`,
      onChange: set('wheel'),
    }),
    ui.toggle(say('back'), chosen.back, set('back')),
    ui.button(say('reset'), () => change(CURSOR)),
    ui.divider(),
    ui.text(say('hereTitle'), { style: 'title' }),
    ui.toggle(say('hideHere'), chosen.hideHere, set('hideHere')),
    ui.text(say('hideNote'), { style: 'muted' }),
  ];

  const picture = () => [
    choice(
      'preset',
      preset(),
      [...Object.keys(PRESETS), ...(preset() === 'own' ? ['own'] : [])].map((p) => [p, say(p)]),
      (p) => change(PRESETS[p] ?? {}),
    ),
    choice('limit', chosen.limit, [[0, say('off')], ...[40, 60, 80, 120].map((v) => [v, say('below', v)])], (v) => {
      guard = fresh();
      change({ limit: v });
    }),
    chosen.limit > 0 && ui.text(say('limitNote'), { style: 'muted' }),
    ui.divider(),
    ui.slider(`${say('speed')}: ${chosen.kbps ? say('upTo', `${chosen.kbps / 1000} ${say('mbit')}`) : say('asIs')}`, {
      value: (chosen.kbps ?? 0) / 1000,
      min: 0,
      max: 30,
      step: 1,
      label: chosen.kbps ? `${chosen.kbps / 1000} ${say('mbit')}` : say('asIs'),
      onChange: (v) => change({ kbps: v < 0.5 ? null : Math.round(v) * 1000 }),
    }),
    choice('fps', chosen.fps ?? 0, [[0, say('asIs')], ...[60, 30, 20].map((v) => [v, say('upTo', v)])], (v) => change({ fps: v || null })),
    choice('size', chosen.size, [1, 0.75, 0.5].map((v) => [v, `${v * 100} %`]), set('size')),
    choice('keep', chosen.keep, [['size', say('keepSize')], ['speed', say('keepSpeed')]], set('keep')),
    ui.toggle(say('even'), chosen.even, set('even')),
    ui.text(say('others'), { style: 'muted' }),
    ui.button(say('reset'), () => {
      guard = fresh();
      change({ ...USUAL, limit: 0 });
    }),
  ];

  const time = (v) => `${v < 10 ? v.toFixed(1) : Math.round(v)} ${say('ms')}`;
  const percent = (v) => `${v.toFixed(1)} %`;

  // The longest of every few seconds, when there are too many of them.
  const chart = (all) => {
    const seconds = view.period * MINUTE;
    const few = Math.ceil(seconds / POINTS);
    const shown = [];
    for (let end = all.length; end > 0; end -= few) shown.unshift(Math.max(...all.slice(Math.max(0, end - few), end)));
    const limit = view.step === 'whole' ? chosen.limit : 0;
    const height = 90;
    const top = Math.max(20, limit, ...shown) * 1.15;
    const x = (i) => WIDTH - ((shown.length - 1 - i) * few * WIDTH) / (seconds - few);
    const y = (v) => height - 2 - (v / top) * (height - 4);
    const round = [10, 20, 50, 100, 200, 500, 1000, 2000].find((v) => top / v <= 3) ?? 5000;
    const grid = [];
    for (let v = round; v < top; v += round) {
      grid.push({ kind: 'line', points: [[0, y(v)], [WIDTH, y(v)]], color: GRID, line: 0.5 });
      grid.push({ kind: 'text', x: 2, y: y(v) - 13, text: String(v), size: 10 });
    }
    if (limit) grid.push({ kind: 'line', points: [[0, y(limit)], [WIDTH, y(limit)]], color: AMBER, line: 1 });
    const line = { kind: 'line', points: shown.map((v, i) => [x(i), y(v)]), color: BLUE, line: 2 };
    return ui.canvas({ width: WIDTH, height, shapes: [...grid, line] });
  };

  // Name, what it is like, its part of the whole.
  const table = (rows) => {
    const each = 20;
    const shapes = rows.flatMap(([title, value, part], i) => [
      { kind: 'text', x: 0, y: i * each + 2, text: title, size: 12 },
      { kind: 'text', x: 240, y: i * each + 2, text: value, size: 12 },
      part !== undefined && {
        kind: 'rect',
        x: 165,
        y: i * each + 7,
        width: Math.max(2, part * 70),
        height: 6,
        radius: 3,
        color: part > 0.5 ? AMBER : BLUE,
      },
    ]);
    return ui.canvas({ width: WIDTH, height: rows.length * each, shapes: shapes.filter(Boolean) });
  };

  const stats = () => {
    const s = now.stats;
    const overlay = ui.toggle(say('overlay'), chosen.overlay, set('overlay'));
    if (!s) return [ui.text(say('idle'), { style: 'muted' }), overlay];
    const there = ['controlling', 'watching'].includes(now.role);
    const whole = wholeOf(s);
    const all = past
      .slice(-view.period * MINUTE)
      .map((p) => (view.step === 'whole' ? wholeOf(p) : p[view.step]))
      .filter(known);
    const many = all.length > 1;
    const step = (key, title = key) => known(s[key]) && [say(title), time(s[key]), whole > 0 ? s[key] / whole : 0];
    const row = (title, value, print = String) => known(value) && [say(title), print(value)];
    return [
      ui.text(`${say(known(s.control) ? 'reply' : 'delay')}: ≈ ${time(whole)}`, { style: 'title' }),
      guard.level > 0 && ui.text(say('eased', guard.level, LADDER.length), { style: 'muted' }),
      guard.useless && ui.text(say('useless'), { style: 'muted' }),
      many && chart(all),
      many &&
        ui.text(say('minute', ...[Math.min(...all), middle(all), Math.max(...all)].map(Math.round)), { style: 'small' }),
      choice(
        'onChart',
        view.step,
        ['whole', ...['input', ...STEPS].filter((key) => known(s[key]))].map((key) => [key, say(key)]),
        (v) => look({ step: v }),
      ),
      choice('period', view.period, PERIODS.map((v) => [v, say('minutes', v)]), (v) => look({ period: v })),
      table([step('input'), step('doing'), ...STEPS.map((key) => step(key))].filter(Boolean)),
      ui.divider(),
      table(
        [
          s.width && row('frames', `${s.width}×${s.height}`),
          row('fps', s.fps, Math.round),
          s.codec && row('codec', s.codec),
          row('speed', s.kbps, (v) => `${(v / 1000).toFixed(1)} ${say('mbit')}`),
          row('loss', s.loss, percent),
          row('inputLost', s.inputLost, percent),
          row('freezes', s.freezes),
          there && row('route', say(s.direct ? 'direct' : 'server')),
          now.role === 'controlling' && row('fastLine', say(s.line ? 'yes' : 'no')),
        ].filter(Boolean),
      ),
      there && !s.whole && ui.text(say('part'), { style: 'muted' }),
      overlay,
    ];
  };

  const tab = (name, title) =>
    ui.button(
      say(title),
      () => {
        page = name;
        apply();
        draw();
      },
      { style: page === name ? 'main' : undefined },
    );

  function draw() {
    if (!open) return;
    app.window(say('title'), [
      ui.row(tab('cursor', 'tabCursor'), tab('picture', 'tabPicture'), tab('stats', 'tabStats')),
      ui.divider(),
      ...{ cursor, picture, stats }[page](),
    ]);
  }

  app.on('control', (value) => {
    if (value.role !== now.role) {
      past = [];
      const eased = guard.level > 0;
      guard = fresh();
      if (eased) apply();
    }
    now = value;
    if (known(value.stats?.total)) past = [...past, value.stats].slice(-PERIODS[PERIODS.length - 1] * MINUTE);
    if (value.role === 'controlling' && chosen.limit > 0 && known(value.stats?.control)) watch(value.stats.control);
    if (page === 'stats') draw();
  });
  app.on('button', () => {
    open = true;
    if (now.role) page = 'stats';
    apply();
    draw();
  });
  app.on('close', () => {
    open = false;
    apply();
  });
  apply();
});
