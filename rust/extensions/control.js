/* koksha-extension
{
  "api": 1,
  "id": "control",
  "icon": "🖱️",
  "version": "1.0.0",
  "name": {"en": "Control tuning", "ru": "Настройка управления", "es": "Ajustes del control", "pt": "Ajustes do controlo", "de": "Steuerung einstellen", "fr": "Réglages du contrôle", "zh": "控制调节", "ja": "操作の調整", "tr": "Denetim ayarı", "uk": "Налаштування керування"},
  "description": {"en": "Remote control of a screen: which cursor is seen, the quality and smoothing of the picture for a shorter delay, and where every millisecond goes.", "ru": "Удалённое управление экраном: какой курсор видно, качество и сглаживание картинки, чтобы задержка была меньше, и куда уходит каждая миллисекунда.", "es": "Control remoto de una pantalla: qué cursor se ve, la calidad y el suavizado de la imagen para reducir el retardo, y adónde va cada milisegundo.", "pt": "Controlo remoto de um ecrã: que cursor se vê, a qualidade e a suavização da imagem para reduzir o atraso, e para onde vai cada milissegundo.", "de": "Fernsteuerung eines Bildschirms: welcher Mauszeiger zu sehen ist, Qualität und Glättung des Bildes für weniger Verzögerung und wohin jede Millisekunde geht.", "fr": "Contrôle à distance d’un écran : quel curseur est visible, la qualité et le lissage de l’image pour réduire le délai, et où passe chaque milliseconde.", "zh": "远程控制屏幕：显示哪个光标，调节画质和平滑度以降低延迟，并查看每一毫秒用在哪里。", "ja": "画面のリモート操作：どのカーソルを表示するか、遅延を減らすための画質となめらかさ、そして1ミリ秒ごとの内訳。", "tr": "Ekranın uzaktan denetimi: hangi imleç görünsün, gecikmeyi azaltmak için görüntü kalitesi ve yumuşatma, her milisaniyenin nereye gittiği.", "uk": "Віддалене керування екраном: який курсор видно, якість і згладжування картинки, щоб затримка була меншою, і куди йде кожна мілісекунда."},
  "permissions": ["control"],
  "buttons": [
    {"id": "menu", "place": "menu", "icon": "🖱️", "title": {"en": "Control tuning", "ru": "Настройка управления", "es": "Ajustes del control", "pt": "Ajustes do controlo", "de": "Steuerung einstellen", "fr": "Réglages du contrôle", "zh": "控制调节", "ja": "操作の調整", "tr": "Denetim ayarı", "uk": "Налаштування керування"}},
    {"id": "call", "place": "call", "icon": "🖱️", "title": {"en": "Control tuning", "ru": "Настройка управления", "es": "Ajustes del control", "pt": "Ajustes do controlo", "de": "Steuerung einstellen", "fr": "Réglages du contrôle", "zh": "控制调节", "ja": "操作の調整", "tr": "Denetim ayarı", "uk": "Налаштування керування"}}
  ]
}
*/

const TEXTS = {
  name: {"en": "Control tuning", "ru": "Настройка управления", "es": "Ajustes del control", "pt": "Ajustes do controlo", "de": "Steuerung einstellen", "fr": "Réglages du contrôle", "zh": "控制调节", "ja": "操作の調整", "tr": "Denetim ayarı", "uk": "Налаштування керування"},
  tabMine: {"en": "I control", "ru": "Управляю", "es": "Controlo", "pt": "Controlo", "de": "Ich steuere", "fr": "Je contrôle", "zh": "我控制", "ja": "操作する", "tr": "Denetliyorum", "uk": "Керую"},
  tabHere: {"en": "This PC", "ru": "Этот ПК", "es": "Este PC", "pt": "Este PC", "de": "Dieser PC", "fr": "Ce PC", "zh": "本机", "ja": "この PC", "tr": "Bu PC", "uk": "Цей ПК"},
  tabStats: {"en": "Numbers", "ru": "Числа", "es": "Cifras", "pt": "Números", "de": "Zahlen", "fr": "Chiffres", "zh": "数据", "ja": "数値", "tr": "Sayılar", "uk": "Числа"},
  cursor: {"en": "Which cursor is seen", "ru": "Какой курсор видно", "es": "Qué cursor se ve", "pt": "Que cursor se vê", "de": "Sichtbarer Mauszeiger", "fr": "Curseur visible", "zh": "显示哪个光标", "ja": "表示するカーソル", "tr": "Hangi imleç görünür", "uk": "Який курсор видно"},
  theirs: {"en": "Of that computer", "ru": "Того компьютера", "es": "Del otro equipo", "pt": "Do outro computador", "de": "Des anderen Computers", "fr": "De l’autre ordinateur", "zh": "对方电脑的", "ja": "相手のパソコン", "tr": "O bilgisayarınki", "uk": "Того комп’ютера"},
  mine: {"en": "Mine", "ru": "Мой", "es": "El mío", "pt": "O meu", "de": "Meiner", "fr": "Le mien", "zh": "我的", "ja": "自分の", "tr": "Benimki", "uk": "Мій"},
  both: {"en": "Both", "ru": "Оба", "es": "Los dos", "pt": "Ambos", "de": "Beide", "fr": "Les deux", "zh": "两个", "ja": "両方", "tr": "İkisi de", "uk": "Обидва"},
  dot: {"en": "A dot in place of my cursor", "ru": "Точка вместо моего курсора", "es": "Un punto en lugar de mi cursor", "pt": "Um ponto em vez do meu cursor", "de": "Ein Punkt statt meines Mauszeigers", "fr": "Un point à la place de mon curseur", "zh": "用圆点代替我的光标", "ja": "自分のカーソルの代わりに点", "tr": "İmlecim yerine nokta", "uk": "Крапка замість мого курсора"},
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
  idle: {"en": "The numbers appear while someone controls a screen: you or somebody else yours.", "ru": "Числа появятся, когда вы управляете чьим-то экраном или управляют вашим.", "es": "Los números aparecen mientras controlas una pantalla o alguien controla la tuya.", "pt": "Os números aparecem enquanto controla um ecrã ou alguém controla o seu.", "de": "Die Zahlen erscheinen, solange du einen Bildschirm steuerst oder deiner gesteuert wird.", "fr": "Les chiffres apparaissent quand vous contrôlez un écran ou qu’on contrôle le vôtre.", "zh": "当你控制屏幕或你的屏幕被控制时，会显示数据。", "ja": "画面を操作している間、または操作されている間に数値が表示されます。", "tr": "Bir ekranı denetlerken ya da sizinki denetlenirken sayılar görünür.", "uk": "Числа з’являться, коли ви керуєте чиїмось екраном або керують вашим."},
  reply: {"en": "From a movement to the picture", "ru": "От движения до картинки", "es": "Del movimiento a la imagen", "pt": "Do movimento à imagem", "de": "Von der Bewegung zum Bild", "fr": "Du geste à l’image", "zh": "从移动到画面", "ja": "動きから映像まで", "tr": "Hareketten görüntüye", "uk": "Від руху до картинки"},
  delay: {"en": "Delay of the picture", "ru": "Задержка картинки", "es": "Retardo de la imagen", "pt": "Atraso da imagem", "de": "Verzögerung des Bildes", "fr": "Délai de l’image", "zh": "画面延迟", "ja": "映像の遅延", "tr": "Görüntü gecikmesi", "uk": "Затримка картинки"},
  minute: {"en": "For a minute: from {0} to {2}, usually {1} ms", "ru": "За минуту: от {0} до {2}, обычно {1} мс", "es": "En un minuto: de {0} a {2}, normalmente {1} ms", "pt": "Num minuto: de {0} a {2}, normalmente {1} ms", "de": "In einer Minute: {0} bis {2}, meist {1} ms", "fr": "Sur une minute : de {0} à {2}, en général {1} ms", "zh": "一分钟内：{0} 到 {2}，通常 {1} 毫秒", "ja": "1分間：{0}～{2}、通常 {1} ミリ秒", "tr": "Bir dakikada: {0} ile {2} arası, genelde {1} ms", "uk": "За хвилину: від {0} до {2}, зазвичай {1} мс"},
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
const CURSOR = { cursor: 'theirs', dot: false, hideHere: false };

const STEPS = ['encoding', 'queue', 'way', 'buffer', 'decoding'];
const MINUTE = 60;
const WIDTH = 320;
const BLUE = '#3390ec';
const AMBER = '#e0922f';
const GRID = '#8a94a6';

koksha.app((app) => {
  const say = (key, ...values) =>
    values.reduce((text, v, i) => text.replace(`{${i}}`, v), TEXTS[key][app.language] ?? TEXTS[key].en);
  const chosen = { ...USUAL, ...CURSOR, ...app.storage.get('chosen', {}) };
  let page = 'mine';
  let open = false;
  let now = { role: null, overlay: false, stats: null };
  // The delay of every second of the last minute.
  let past = [];

  const apply = () => app.control(chosen);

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
  const set = (key) => (value) => change({ [key]: value });

  const preset = () =>
    Object.keys(PRESETS).find((name) => Object.keys(USUAL).every((key) => PRESETS[name][key] === chosen[key])) ?? 'own';

  const choice = (key, value, options, onChange) =>
    ui.choice(say(key), options.map(([v, title]) => ({ value: v, title })), value, onChange);

  const mine = () => [
    choice('cursor', chosen.cursor, ['theirs', 'mine', 'both'].map((c) => [c, say(c)]), set('cursor')),
    chosen.cursor === 'theirs' && ui.toggle(say('dot'), chosen.dot, set('dot')),
    chosen.cursor !== 'both' && ui.text(say(`${chosen.cursor}Note`), { style: 'muted' }),
    ui.divider(),
    ui.text(say('picture'), { style: 'title' }),
    choice(
      'preset',
      preset(),
      [...Object.keys(PRESETS), ...(preset() === 'own' ? ['own'] : [])].map((p) => [p, say(p)]),
      (p) => change(PRESETS[p] ?? {}),
    ),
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
    ui.button(say('reset'), () => change({ ...USUAL, ...CURSOR, hideHere: chosen.hideHere })),
  ];

  const here = () => [
    ui.toggle(say('hideHere'), chosen.hideHere, set('hideHere')),
    ui.text(say('hideNote'), { style: 'muted' }),
  ];

  const time = (v) => `${v < 10 ? v.toFixed(1) : Math.round(v)} ${say('ms')}`;
  const percent = (v) => `${v.toFixed(1)} %`;

  const chart = () => {
    const height = 90;
    const top = Math.max(20, ...past) * 1.15;
    const x = (i) => WIDTH - ((past.length - 1 - i) * WIDTH) / (MINUTE - 1);
    const y = (v) => height - 2 - (v / top) * (height - 4);
    const round = [10, 20, 50, 100, 200, 500, 1000, 2000].find((v) => top / v <= 3) ?? 5000;
    const grid = [];
    for (let v = round; v < top; v += round) {
      grid.push({ kind: 'line', points: [[0, y(v)], [WIDTH, y(v)]], color: GRID, line: 0.5 });
      grid.push({ kind: 'text', x: 2, y: y(v) - 13, text: String(v), size: 10 });
    }
    const line = { kind: 'line', points: past.map((v, i) => [x(i), y(v)]), color: BLUE, line: 2 };
    return ui.canvas({ width: WIDTH, height, shapes: [...grid, past.length > 1 && line].filter(Boolean) });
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

  const known = (v) => v !== null && v !== undefined;

  const stats = () => {
    const s = now.stats;
    const overlay = ui.toggle(say('overlay'), now.overlay, (on) => app.control({ ...chosen, overlay: on }));
    if (!s) return [ui.text(say('idle'), { style: 'muted' }), overlay];
    const whole = s.control ?? s.total;
    const sorted = [...past].sort((a, b) => a - b);
    const usual = sorted[sorted.length >> 1];
    const step = (key, title = key) => known(s[key]) && [say(title), time(s[key]), whole > 0 ? s[key] / whole : 0];
    const row = (title, value, print = String) => known(value) && [say(title), print(value)];
    return [
      ui.text(`${say(known(s.control) ? 'reply' : 'delay')}: ≈ ${time(whole)}`, { style: 'title' }),
      past.length > 1 && chart(),
      past.length > 1 &&
        ui.text(say('minute', Math.round(sorted[0]), Math.round(usual), Math.round(sorted[sorted.length - 1])), {
          style: 'small',
        }),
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
          now.role === 'controlling' && row('route', say(s.direct ? 'direct' : 'server')),
          now.role === 'controlling' && row('fastLine', say(s.line ? 'yes' : 'no')),
        ].filter(Boolean),
      ),
      now.role === 'controlling' && !s.whole && ui.text(say('part'), { style: 'muted' }),
      overlay,
    ];
  };

  const tab = (name, title) =>
    ui.button(
      say(title),
      () => {
        page = name;
        draw();
      },
      { style: page === name ? 'main' : undefined },
    );

  function draw() {
    if (!open) return;
    app.window(say('name'), [
      ui.row(tab('mine', 'tabMine'), tab('here', 'tabHere'), tab('stats', 'tabStats')),
      ui.divider(),
      ...{ mine, here, stats }[page](),
    ]);
  }

  app.on('control', (value) => {
    if (value.role !== now.role) past = [];
    now = value;
    const delay = value.stats && (value.stats.control ?? value.stats.total);
    if (known(delay)) past = [...past, delay].slice(-MINUTE);
    if (page === 'stats') draw();
  });
  app.on('button', () => {
    open = true;
    if (now.role) page = 'stats';
    draw();
  });
  app.on('close', () => {
    open = false;
  });
  apply();
});
