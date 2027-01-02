// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'l10n.dart';

// ignore_for_file: type=lint

/// The translations for Ukrainian (`uk`).
class L10nUk extends L10n {
  L10nUk([String locale = 'uk']) : super(locale);

  @override
  String get appName => 'Koksha';

  @override
  String get navChats => 'Чати';

  @override
  String get navContacts => 'Контакти';

  @override
  String get navSettings => 'Налаштування';

  @override
  String get navShowcase => 'Вітрина компонентів';

  @override
  String get fieldShowPassword => 'Показати або сховати пароль';

  @override
  String get fieldClear => 'Очистити';

  @override
  String get back => 'Назад';

  @override
  String get close => 'Закрити';

  @override
  String get chatsTitle => 'Чати';

  @override
  String get chatsEmpty =>
      'Чатів поки немає. Знайдіть людину в контактах і напишіть їй або створіть групу.';

  @override
  String get chatPick => 'Виберіть чат ліворуч';

  @override
  String get chatSaved => 'Збережене';

  @override
  String get chatSavedHint => 'Нотатки та файли для себе';

  @override
  String get chatUntitled => 'Без назви';

  @override
  String get chatEmpty => 'Немає повідомлень';

  @override
  String get linkOffline =>
      'Немає зв\'язку із сервером. Повідомлення надійдуть, коли він з\'явиться';

  @override
  String get linkConnecting => 'Підключення…';

  @override
  String get timelineEmpty =>
      'Повідомлень ще немає. Усе, що ви пишете, шифрується на цьому пристрої.';

  @override
  String get timelineError => 'Не вдалося завантажити повідомлення';

  @override
  String membersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count учасника',
      many: '$count учасників',
      few: '$count учасники',
      one: '$count учасник',
    );
    return '$_temp0';
  }

  @override
  String get typingDm => 'друкує…';

  @override
  String typingOne(String name) {
    return '$name друкує…';
  }

  @override
  String typingMany(int count) {
    return 'Друкують: $count…';
  }

  @override
  String get msgWaiting => 'Очікуємо ключ розшифрування…';

  @override
  String get msgUndecryptable => 'Не вдалося розшифрувати повідомлення';

  @override
  String get msgRedacted => 'Повідомлення видалено';

  @override
  String get msgMemberChange => 'Склад учасників змінився';

  @override
  String get msgRoomRenamed => 'Групу перейменовано';

  @override
  String get msgUnsupported => 'Невідома подія';

  @override
  String get msgFile => 'Файл';

  @override
  String get msgEdited => 'змінено';

  @override
  String get msgFailed => 'не надіслано';

  @override
  String get roomPin => 'Закріпити';

  @override
  String get roomUnpin => 'Відкріпити';

  @override
  String get roomMute => 'Без сповіщень';

  @override
  String get roomMuteHour => 'На годину';

  @override
  String get roomMute8h => 'На 8 годин';

  @override
  String get roomMuteDay => 'На день';

  @override
  String get roomMuteForever => 'Назавжди';

  @override
  String get roomUnmute => 'Увімкнути сповіщення';

  @override
  String get roomMarkUnread => 'Позначити непрочитаним';

  @override
  String get roomMarkRead => 'Позначити прочитаним';

  @override
  String get personAliasNote => 'Псевдонім і нотатка';

  @override
  String get personAlias => 'Псевдонім (бачите лише ви)';

  @override
  String get personNote => 'Нотатка (бачите лише ви)';

  @override
  String get msgReply => 'Відповісти';

  @override
  String get msgReplyQuote => 'Відповісти з цитатою';

  @override
  String get msgForward => 'Переслати';

  @override
  String get msgSelect => 'Вибрати';

  @override
  String msgForwardedFrom(String name) {
    return 'Переслано від $name';
  }

  @override
  String get msgForwardTitle => 'Переслати до…';

  @override
  String get msgForwarded => 'Переслано';

  @override
  String msgSelectedCount(int count) {
    return 'Вибрано: $count';
  }

  @override
  String get msgDeleteSelected => 'Видалити вибрані повідомлення?';

  @override
  String get msgCopied => 'Скопійовано';

  @override
  String get fmtBold => 'Жирний';

  @override
  String get fmtItalic => 'Курсив';

  @override
  String get fmtUnderline => 'Підкреслений';

  @override
  String get fmtStrike => 'Закреслений';

  @override
  String get fmtCode => 'Код';

  @override
  String get fmtSpoiler => 'Спойлер';

  @override
  String get msgEdit => 'Змінити';

  @override
  String get msgCopy => 'Копіювати';

  @override
  String get msgCopySelected => 'Копіювати виділене';

  @override
  String get msgDelete => 'Видалити';

  @override
  String get msgDeleteForMe => 'Видалити в себе';

  @override
  String get msgDeleteForAll => 'Видалити в усіх';

  @override
  String get msgRetry => 'Надіслати ще раз';

  @override
  String get msgDiscard => 'Видалити чернетку';

  @override
  String memberJoined(String name) {
    return '$name приєднується до групи';
  }

  @override
  String memberInvited(String name) {
    return '$name отримує запрошення';
  }

  @override
  String memberLeft(String name) {
    return '$name виходить із групи';
  }

  @override
  String memberKicked(String name) {
    return '$name вилучено з групи';
  }

  @override
  String roomRenamedTo(String who, String name) {
    return '$who змінює назву групи на «$name»';
  }

  @override
  String get composerHint => 'Повідомлення';

  @override
  String get composerSend => 'Надіслати';

  @override
  String get composerAttach => 'Прикріпити файл';

  @override
  String get composerEditing => 'Редагування повідомлення';

  @override
  String composerReplyTo(String name, String text) {
    return 'Відповідь $name: $text';
  }

  @override
  String get fileSave => 'Зберегти';

  @override
  String fileSaved(String path) {
    return 'Збережено: $path';
  }

  @override
  String get fileUnavailable => 'Файл недоступний';

  @override
  String sizeBytes(int n) {
    return '$n Б';
  }

  @override
  String sizeKb(String n) {
    return '$n КБ';
  }

  @override
  String sizeMb(String n) {
    return '$n МБ';
  }

  @override
  String sizeGb(String n) {
    return '$n ГБ';
  }

  @override
  String get groupNew => 'Нова група';

  @override
  String get groupName => 'Назва';

  @override
  String get groupPick => 'Кого додати:';

  @override
  String get groupNoContacts =>
      'Контактів ще немає. Учасників можна додати пізніше.';

  @override
  String get groupCreate => 'Створити';

  @override
  String get groupCantAdd => 'Додавати можна лише людей із контактів';

  @override
  String get groupLeave => 'Вийти з групи';

  @override
  String get membersTitle => 'Учасники';

  @override
  String get membersAdd => 'Додати';

  @override
  String membersYou(String name) {
    return '$name (ви)';
  }

  @override
  String get roleOwner => 'власник';

  @override
  String get roleAdmin => 'адмін';

  @override
  String get contactsTitle => 'Контакти';

  @override
  String get contactsSearchHint => 'Ім\'я або ім\'я@сервер';

  @override
  String get contactsNotFound => 'Нікого не знайдено';

  @override
  String get contactsAdd => 'Додати в контакти';

  @override
  String get contactsWrite => 'Написати';

  @override
  String get contactsRequestSent => 'Запит надіслано';

  @override
  String get contactsIncoming => 'Хочуть додати вас';

  @override
  String get contactsAccept => 'Прийняти';

  @override
  String get contactsDecline => 'Відхилити';

  @override
  String get contactsList => 'Контакти';

  @override
  String get contactsEmpty =>
      'Тут поки порожньо. Знайдіть людину за іменем або адресою та надішліть запит.';

  @override
  String get contactsOutgoing => 'Ваші запити';

  @override
  String get contactsCancelRequest => 'Відкликати';

  @override
  String get contactsBlocked => 'Заблоковані';

  @override
  String get contactsUnblock => 'Розблокувати';

  @override
  String get contactsRemove => 'Видалити з контактів';

  @override
  String get contactsBlock => 'Заблокувати';

  @override
  String get contactsMore => 'Ще';

  @override
  String get contactsForbidden => 'Ця дія недоступна';

  @override
  String get contactsNeedAccept =>
      'Написати можна буде, коли людина прийме запит';

  @override
  String get authRegister => 'Реєстрація';

  @override
  String get authLogin => 'Вхід';

  @override
  String get authCancel => 'Скасувати';

  @override
  String get authServer => 'Сервер';

  @override
  String get authServerHint => 'example.org';

  @override
  String get authServerOrLinkHint => 'example.org або посилання-запрошення';

  @override
  String get authServerApply => 'Готово';

  @override
  String get authServerSearching => 'Шукаємо сервер…';

  @override
  String authServerLine(String domain) {
    return 'Сервер: $domain';
  }

  @override
  String get authServerChange => 'Інший сервер';

  @override
  String get authUsername => 'Ім\'я';

  @override
  String get authUsernameHint => 'Латинські літери, цифри, крапка, _ і -';

  @override
  String authAddressPreview(String address) {
    return 'Ваша адреса: $address';
  }

  @override
  String get authInvite => 'Код запрошення';

  @override
  String get authInviteHint => 'Його дає власник сервера';

  @override
  String get authPassword => 'Пароль';

  @override
  String get authPasswordWarning =>
      'Паролем шифрується ваш ключ, і він не залишає цей пристрій. Відновити його неможливо, тож запам\'ятайте його.';

  @override
  String get authCreate => 'Створити акаунт';

  @override
  String get authNameTaken => 'Це ім\'я зайняте';

  @override
  String get authInviteWrong =>
      'Код запрошення неправильний або вже використаний';

  @override
  String get authBadInput => 'Перевірте ім\'я та пароль';

  @override
  String get authLoginField => 'Ім\'я або адреса';

  @override
  String authLoginHint(String server) {
    return 'ім\'я або ім\'я@$server';
  }

  @override
  String get authWrongPassword => 'Неправильне ім\'я або пароль';

  @override
  String get accountsTitle => 'Акаунти';

  @override
  String accountsCurrent(String address) {
    return '$address · поточний';
  }

  @override
  String get accountsSwitch => 'Перейти';

  @override
  String get accountsLogout => 'Вийти';

  @override
  String get accountsAdd => 'Додати акаунт';

  @override
  String get errorInvalidUrl => 'Це не схоже на адресу сервера';

  @override
  String get errorNetwork =>
      'Сервер не відповідає. Перевірте адресу та інтернет';

  @override
  String get errorNotKoksha => 'За цією адресою немає сервера Koksha';

  @override
  String errorApi(String code) {
    return 'Сервер повернув помилку: $code';
  }

  @override
  String get errorInvalidAddress =>
      'Неправильне ім\'я. Використовуйте латинські літери, цифри, крапку, _ і -';

  @override
  String get errorCrypto => 'Не вдалося розшифрувати ключ акаунта';

  @override
  String get errorRegistrationClosed => 'Реєстрацію на цьому сервері закрито';

  @override
  String get errorNoServer => 'Жоден сервер не відповідає. Перевірте інтернет';

  @override
  String get errorIncompatible =>
      'Версія сервера не підходить до цієї версії програми';

  @override
  String get errorRateLimited => 'Забагато спроб. Зачекайте трохи';

  @override
  String get errorUnavailable =>
      'Інший сервер зараз не відповідає. Спробуйте пізніше';

  @override
  String get errorUnauthorized => 'Сеанс більше не дійсний, увійдіть знову';

  @override
  String get errorGone => 'Цей акаунт переїхав на інший сервер';

  @override
  String errorMovedTo(String address) {
    return 'Цей акаунт переїхав. Нова адреса: $address';
  }

  @override
  String get errorStorage => 'Не вдалося відкрити дані на цьому пристрої';

  @override
  String get errorIo => 'Не вдалося прочитати або записати файл';

  @override
  String get errorSshAuth =>
      'VPS не прийняв логін, пароль або ключ. Потрібен root або користувач із sudo';

  @override
  String get errorHostKeyChanged =>
      'Ключ VPS змінився з минулого входу. Якщо ви не перевстановлювали систему, зупиніться: хтось може видавати себе за нього';

  @override
  String errorInstall(String details) {
    return 'Встановлення зупинилося: $details';
  }

  @override
  String get errorUnknown => 'Невідома помилка';

  @override
  String get settingsTitle => 'Налаштування';

  @override
  String get settingsSectionAppearance => 'Оформлення';

  @override
  String get settingTheme => 'Тема';

  @override
  String get settingThemeDescription => 'Кольори всієї програми';

  @override
  String get themeDark => 'Темна';

  @override
  String get themeGray => 'Сіра';

  @override
  String get themeNight => 'Нічна';

  @override
  String get themeLight => 'Світла';

  @override
  String get showcaseTitle => 'Вітрина компонентів';

  @override
  String get showcaseIntro =>
      'Усі елементи інтерфейсу в усіх темах. Новий елемент спершу з\'являється тут.';

  @override
  String get showcaseSample => 'Приклад тексту';

  @override
  String get showcasePrimary => 'Основна';

  @override
  String get showcaseSecondary => 'Другорядна';

  @override
  String get showcaseDanger => 'Небезпечна';

  @override
  String get showcaseGhost => 'Прозора';

  @override
  String get showcaseBusy => 'Завантаження';

  @override
  String get showcaseDisabled => 'Вимкнена';

  @override
  String get showcaseFieldError => 'Текст помилки';

  @override
  String get settingsSectionNotifications => 'Сповіщення';

  @override
  String get settingsSectionDesktop => 'Програма';

  @override
  String get settingNotifyHide => 'Приховувати в сповіщеннях';

  @override
  String get settingNotifyHideDescription =>
      'Приховане замінюють частинки. Щоб прочитати, наведіть мишу на сповіщення.';

  @override
  String get settingNotifyHideSystem =>
      'Система показує сповіщення без прихованого: «Нове повідомлення» замість тексту й Koksha замість імені.';

  @override
  String get notifyHideNothing => 'Нічого';

  @override
  String get notifyHideText => 'Повідомлення';

  @override
  String get notifyHideAll => 'Усе';

  @override
  String get settingNotifyHideFromViewers =>
      'Приховувати від глядачів трансляції';

  @override
  String get settingNotifyHideFromViewersDescription =>
      'Ви читаєте сповіщення як завжди, а глядачі бачать лише частинки.';

  @override
  String get settingNotifyHideFromViewersSystem =>
      'Поки ви показуєте екран, у сповіщеннях лише «Нове повідомлення».';

  @override
  String get notificationPicture => 'Фото';

  @override
  String get settingCloseToTray => 'Закривати в трей';

  @override
  String get settingCloseToTrayDescription =>
      'Хрестик ховає вікно, програма залишається в треї';

  @override
  String get settingAutostart => 'Запускати разом із системою';

  @override
  String get settingAutostartDescription =>
      'Програма стартує прихованою в треї';

  @override
  String get settingScreenAwake => 'Не гасити екран під час дзвінка';

  @override
  String get settingScreenAwakeDescription =>
      'Комп’ютер і телефон не заснуть, поки ви в дзвінку.';

  @override
  String get profileTitle => 'Профіль';

  @override
  String get profileSave => 'Зберегти';

  @override
  String get profileDiscoverable => 'Знаходити мене за іменем';

  @override
  String get profileDiscoverableDescription =>
      'Люди на цьому та інших серверах побачать вас у пошуку. За повною адресою вас знайдуть завжди';

  @override
  String get notificationNewMessage => 'Нове повідомлення';

  @override
  String get trayOpen => 'Відкрити';

  @override
  String get trayQuit => 'Вийти';

  @override
  String get notificationChannel => 'Повідомлення';

  @override
  String get callStart => 'Подзвонити';

  @override
  String get callJoin => 'Приєднатися до дзвінка';

  @override
  String get callIncoming => 'Вхідний дзвінок';

  @override
  String callIncomingGroup(String name) {
    return 'Дзвонить $name';
  }

  @override
  String get callAccept => 'Відповісти';

  @override
  String get callDecline => 'Відхилити';

  @override
  String get callHangUp => 'Покласти слухавку';

  @override
  String get callMicOn => 'Увімкнути мікрофон';

  @override
  String get callMicOff => 'Вимкнути мікрофон';

  @override
  String get callCameraOn => 'Увімкнути камеру';

  @override
  String get callCameraOff => 'Вимкнути камеру';

  @override
  String get callConnecting => 'Підключення…';

  @override
  String get callWaitingKey => 'Отримуємо ключ шифрування…';

  @override
  String get callWaiting => 'Чекаємо на відповідь';

  @override
  String get callEncrypted => 'Дзвінок зашифровано';

  @override
  String get callYou => 'Ви';

  @override
  String callDeclinedBy(String name) {
    return '$name не може відповісти';
  }

  @override
  String get settingsSectionCalls => 'Голос і мікрофон';

  @override
  String get settingsSectionSounds => 'Звуки';

  @override
  String get soundThemeTitle => 'Звукова тема';

  @override
  String get soundThemeHint =>
      'Тема змінює всі звуки, крім ваших власних файлів. Нижче кожен можна вибрати окремо.';

  @override
  String get soundThemeCalm => 'Спокійна';

  @override
  String get soundThemeNewYear => 'Новий рік';

  @override
  String get soundThemeAlien => 'Інопланетна';

  @override
  String get soundThemeRetro => '8 біт';

  @override
  String get soundThemeDrops => 'Краплі й птахи';

  @override
  String get soundThemePiano => 'Піаніно';

  @override
  String get soundVolume => 'Гучність звуків програми';

  @override
  String get soundMessage => 'Нове повідомлення';

  @override
  String get soundRing => 'Вхідний дзвінок';

  @override
  String get soundRingback => 'Гудки: чекаємо на відповідь';

  @override
  String get soundJoin => 'Хтось увійшов у дзвінок';

  @override
  String get soundLeave => 'Хтось вийшов із дзвінка';

  @override
  String get soundStreamStart => 'Хтось почав трансляцію';

  @override
  String get soundStreamStop => 'Трансляція закінчилася';

  @override
  String get soundViewerJoin => 'Хтось зайшов на трансляцію';

  @override
  String get soundViewerLeave => 'Хтось вийшов із трансляції';

  @override
  String get soundSwitchOn => 'Мікрофон або звук увімкнено';

  @override
  String get soundSwitchOff => 'Мікрофон або звук вимкнено';

  @override
  String get soundUpdate => 'Оновлення готове';

  @override
  String get soundAsTheme => 'Як у темі';

  @override
  String get soundNone => 'Без звуку';

  @override
  String get soundPickFile => 'Вибрати свій файл…';

  @override
  String get soundListen => 'Прослухати';

  @override
  String get soundTooLarge => 'Файл завеликий, можна до 10 МБ';

  @override
  String get settingNoiseSuppression => 'Шумозаглушення';

  @override
  String get settingMicDenoise => 'Прибирати записаний шум';

  @override
  String get settingMicDenoiseDescription =>
      'Запишіть один раз постійний шум кімнати (вентилятор, гул), і його буде вирізано з голосу. Не використовує нейромережу і майже не навантажує комп’ютер.';

  @override
  String get micNoiseRecord => 'Записати шум';

  @override
  String get micNoiseRecordAgain => 'Записати шум знову';

  @override
  String get micNoiseRecording => 'Триває запис, помовчіть 4 секунди…';

  @override
  String get micNoiseFailed =>
      'Нічого не чути. Перевірте, чи вибрано потрібний мікрофон, і спробуйте ще раз.';

  @override
  String get micNoiseReady =>
      'Шум цього мікрофона записано. Запишіть знову, якщо шум або гучність мікрофона змінилися.';

  @override
  String get micNoiseMissing =>
      'Для цього мікрофона шум ще не записано. Натисніть кнопку й помовчіть 4 секунди.';

  @override
  String get micCalTitle => 'Калібрування мікрофона';

  @override
  String get micCalOpen => 'Відкалібрувати мікрофон';

  @override
  String get micCalNote =>
      'Запише шум кімнати й підлаштує гучність під ваш звичайний голос, шепіт і крик.';

  @override
  String micCalResult(String name, String level, String gain) {
    return '$name: $level, автопідсилення $gain';
  }

  @override
  String micCalResultOff(String name, String level) {
    return '$name: $level';
  }

  @override
  String get micCalInCall => 'Під час дзвінка недоступно.';

  @override
  String get micCalIntro =>
      'Програма дізнається, як звучить ваш мікрофон: запише шум кімнати, потім ви прочитаєте короткий текст звичайним голосом, пошепки та голосно. Це займе близько хвилини. Пройти знову можна будь-коли в розділі «Голос і мікрофон».';

  @override
  String get micCalStart => 'Почати';

  @override
  String get micCalLater => 'Не зараз';

  @override
  String micCalStep(int step, int total) {
    return 'Крок $step з $total';
  }

  @override
  String get micCalQuiet => 'Тиша';

  @override
  String get micCalQuietText =>
      'Помовчіть 4 секунди: запишеться шум кімнати. Прибирати його з голосу можна потім увімкнути в налаштуваннях мікрофона.';

  @override
  String get micCalNormal => 'Звичайний голос';

  @override
  String get micCalNormalText =>
      'Натисніть «Записати» і прочитайте текст так, як зазвичай говорите з друзями.';

  @override
  String get micCalReadNormal =>
      'Того ранку в місті було тихо. Крамниці щойно відчинялися, а вулицею линув запах свіжого хліба. Я взяв каву, сів біля вікна й подумав, що гарний день починається з гарної розмови.';

  @override
  String get micCalWhisper => 'Шепіт';

  @override
  String get micCalWhisperText =>
      'Тепер прочитайте це пошепки, ніби поруч хтось спить.';

  @override
  String get micCalReadWhisper =>
      'Тихіше, будь ласка, діти вже сплять. Говорімо пошепки й вимкнімо світло в коридорі.';

  @override
  String get micCalShout => 'Крик';

  @override
  String get micCalShoutText => 'Скажіть це голосно, як у розпал гри.';

  @override
  String get micCalReadShout =>
      'Швидше сюди! Ми перемогли! Не можу повірити, ми справді перемогли!';

  @override
  String get micCalDone => 'Готово';

  @override
  String get micCalDoneText =>
      'Мікрофон налаштовано, автопідсилення ввімкнено. Послухайте себе, краще в навушниках.';

  @override
  String get micCalFinish => 'Завершити';

  @override
  String get micCalSkip => 'Пропустити крок';

  @override
  String get micCalRecord => 'Записати';

  @override
  String get micCalAgain => 'Спробувати ще раз';

  @override
  String get micCalListening => 'Слухаю…';

  @override
  String get micCalNothing =>
      'Голосу не чути. Говоріть ближче до мікрофона або перевірте, чи вибрано потрібний.';

  @override
  String get micCalTooLoud =>
      'Це майже так само голосно, як звичайний голос. Спробуйте шепотіти тихіше.';

  @override
  String get micCalTooQuiet =>
      'Це майже так само тихо, як звичайний голос. Спробуйте голосніше.';

  @override
  String get settingEchoCancellation => 'Приглушення луни';

  @override
  String get settingEchoCancellationDescription =>
      'Потрібне, коли інших чути з колонок';

  @override
  String get settingEchoCancellationPhone =>
      'Потрібно, якщо співрозмовників чути з динаміка';

  @override
  String get settingHighPass => 'Приглушення низьких частот';

  @override
  String get settingHighPassDescription =>
      'Прибирає низький гул і стукіт по столу';

  @override
  String get callScreenShare => 'Показати екран';

  @override
  String get callScreenStop => 'Зупинити показ';

  @override
  String get callScreenPick => 'Що показати';

  @override
  String get callScreenScreens => 'Екрани';

  @override
  String get callScreenWindows => 'Вікна';

  @override
  String get callScreenNone => 'Немає що показувати';

  @override
  String get callScreenMinimized => 'Згорнуто';

  @override
  String get callScreenWillOpen =>
      'Вікно розгорнеться, коли почнеться трансляція.';

  @override
  String get callScreenStart => 'Показати';

  @override
  String get commonCancel => 'Скасувати';

  @override
  String callScreenOf(String name) {
    return 'Трансляція ($name)';
  }

  @override
  String get callViewers => 'Дивляться';

  @override
  String zoomReset(int percent) {
    return '$percent % · Скинути';
  }

  @override
  String get navServers => 'Хостинг Koksha';

  @override
  String get authOwnServer => 'Встановити свій сервер';

  @override
  String get serversTitle => 'Власний сервер';

  @override
  String get serversIntro =>
      'Свій сервер працює на будь-якому VPS із Debian або Ubuntu. Потрібні його адреса, логін і пароль або ключ SSH. Пароль і ключ ніколи не зберігаються, програма запитає їх знову перед оновленням або резервною копією.';

  @override
  String get serversInstall => 'Встановити на свій сервер';

  @override
  String get serversRegister => 'Зареєструватися на ньому';

  @override
  String get serversUpdate => 'Оновити';

  @override
  String get serversStatus => 'Перевірити';

  @override
  String get serversBackup => 'Зробити копію';

  @override
  String get serversCopyInvite => 'Скопіювати код';

  @override
  String get serversInviteCopied => 'Код скопійовано';

  @override
  String get serversRemove => 'Прибрати зі списку';

  @override
  String get serversRemoveText =>
      'Сервер далі працюватиме на VPS, програма просто забуде про нього.';

  @override
  String get serversMore => 'Ще';

  @override
  String get serversHost => 'Адреса VPS';

  @override
  String get serversHostHint => 'IP або домен';

  @override
  String get serversPort => 'Порт SSH';

  @override
  String get serversUser => 'Користувач';

  @override
  String get serversAuthPassword => 'Пароль';

  @override
  String get serversAuthKey => 'Ключ SSH';

  @override
  String get serversPassword => 'Пароль';

  @override
  String get serversSecretHelper =>
      'Не зберігається, потрібен лише для цього завдання';

  @override
  String get serversKey => 'Приватний ключ';

  @override
  String get serversKeyHint => 'Вміст файлу ключа, наприклад id_ed25519';

  @override
  String get serversKeyPick => 'Завантажити з файлу';

  @override
  String get serversKeyPassphrase => 'Пароль ключа, якщо є';

  @override
  String get serversNeedHost => 'Введіть адресу VPS';

  @override
  String get serversNeedUser => 'Введіть користувача';

  @override
  String get serversNeedPassword => 'Введіть пароль';

  @override
  String get serversNeedKey => 'Вставте ключ';

  @override
  String get serversNeedDomain => 'Введіть домен';

  @override
  String get serversBadPort => 'Порт — число від 1 до 65535';

  @override
  String get serversContinue => 'Продовжити';

  @override
  String get serversNext => 'Далі';

  @override
  String get serversBack => 'Назад';

  @override
  String get serversClose => 'Закрити';

  @override
  String get serversHide => 'Сховати';

  @override
  String get serversHideHint =>
      'Встановлення триває, за ним можна стежити в розділі «Власний сервер».';

  @override
  String get serversConfirmKeyTitle => 'Перевірте ключ сервера';

  @override
  String get serversConfirmKeyText =>
      'Це відбиток ключа VPS. Його можна звірити в панелі хостингу або командою ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub на VPS. Програма запам\'ятає його й попередить, якщо він зміниться.';

  @override
  String get serversConfirmKey => 'Ключ правильний';

  @override
  String get serversDetailSimple => 'Просто';

  @override
  String get serversDetailAdvanced => 'Розширено';

  @override
  String get serversDomain => 'Домен';

  @override
  String get serversDomainHelper =>
      'Для IP-адреси підставлено безкоштовний домен sslip.io. Власний домен має вказувати на цей VPS.';

  @override
  String get serversAutoUpdate => 'Автооновлення';

  @override
  String get serversAutoUpdateDescription =>
      'Щоночі перевіряє новий випуск і повертає попередній, якщо новий не запустився';

  @override
  String get serversVoice => 'Дзвінки';

  @override
  String get serversVoiceDescription =>
      'Встановлює LiveKit для голосу та відео на тому самому домені';

  @override
  String get serversGeneral => 'Встановлення';

  @override
  String get serversName => 'Назва сервера';

  @override
  String get serversRegistration => 'Реєстрація';

  @override
  String get serversRegInvite => 'За кодом';

  @override
  String get serversRegOpen => 'Відкрита';

  @override
  String get serversRegClosed => 'Закрита';

  @override
  String get serversRunMode => 'Як запускати';

  @override
  String get serversRunDocker => 'Docker';

  @override
  String get serversRunSystemd => 'Без Docker';

  @override
  String get serversCaddy => 'Власний вебсервер із HTTPS';

  @override
  String get serversCaddyDescription =>
      'Caddy із сертифікатом Let\'s Encrypt. Вимкніть, якщо на VPS уже є вебсервер: тоді сервер слухатиме порт нижче.';

  @override
  String get serversAppPort => 'Порт сервера';

  @override
  String get serversMemLimit => 'Ліміт пам\'яті';

  @override
  String get serversImage => 'Власний образ Docker';

  @override
  String get serversBinaryUrl => 'Посилання на програму сервера';

  @override
  String get serversBinaryUrlHelper =>
      'Файл koksha-server для Linux. Порожньо — остання версія';

  @override
  String get serversSettings => 'Налаштування сервера';

  @override
  String get serversSettingsHelper =>
      'Порожнє поле означає стандартне значення.';

  @override
  String get serversStart => 'Встановити';

  @override
  String get serversRunning => 'На сервері вже виконується завдання';

  @override
  String get serversStepCheck => 'Перевірка VPS';

  @override
  String get serversStepDeps => 'Встановлення Docker і залежностей';

  @override
  String get serversStepFiles => 'Налаштування та файли';

  @override
  String get serversStepBinary => 'Завантаження сервера';

  @override
  String get serversStepStart => 'Запуск';

  @override
  String get serversStepWait => 'Чекаємо на відповідь сервера';

  @override
  String get serversStepBackup => 'Резервна копія';

  @override
  String get serversStepDone => 'Готово';

  @override
  String get serversJobInstall => 'Встановлення';

  @override
  String get serversJobUpdate => 'Оновлення';

  @override
  String get serversJobStatus => 'Перевірка';

  @override
  String get serversJobBackup => 'Резервна копія';

  @override
  String get serversJobFailed => 'Завдання зупинилося';

  @override
  String get serversCallsOn => 'Дзвінки ввімкнено';

  @override
  String get serversCallsOff => 'Дзвінки вимкнено';

  @override
  String get serversLogShow => 'Показати журнал';

  @override
  String get serversLogHide => 'Сховати журнал';

  @override
  String serversLoginTitle(String target) {
    return 'Вхід на $target';
  }

  @override
  String serversRemoveTitle(String domain) {
    return 'Прибрати $domain?';
  }

  @override
  String serversInstalled(String url) {
    return 'Сервер працює: $url';
  }

  @override
  String serversInvite(String code) {
    return 'Код для першого акаунта: $code';
  }

  @override
  String serversBackupSaved(String path) {
    return 'Копію збережено: $path';
  }

  @override
  String serversLine(String url, String login) {
    return '$url · вхід $login';
  }

  @override
  String get authBack => 'Назад';

  @override
  String get authForgot => 'Забули пароль?';

  @override
  String get authRestore =>
      'Домашній сервер зник? Відновіть акаунт на резервному';

  @override
  String get authNewPassword => 'Новий пароль';

  @override
  String get recoverTitle => 'Новий пароль за фразою';

  @override
  String get recoverHelp =>
      'Введіть адресу акаунта та фразу відновлення з 12 слів. На інших пристроях відбудеться вихід.';

  @override
  String get recoverSubmit => 'Змінити пароль і увійти';

  @override
  String get recoverWrongPhrase => 'Фраза не підходить до цього акаунта';

  @override
  String get restoreTitle => 'Відновлення на резервному сервері';

  @override
  String get restoreHelp =>
      'Якщо ваш сервер перестав працювати, акаунт можна повернути на резервному. Ваші контакти отримають нову адресу.';

  @override
  String get restoreServer => 'Резервний сервер';

  @override
  String get restoreOldAddress => 'Попередня адреса';

  @override
  String get restoreOldAddressHint => 'ім\'я@старий.сервер';

  @override
  String get restoreByPassword => 'Старий пароль';

  @override
  String get restoreByPhrase => 'Фраза';

  @override
  String get restoreOldPassword => 'Пароль старого акаунта';

  @override
  String get restoreNameHelp =>
      'Ім\'я на резервному сервері, може бути тим самим';

  @override
  String get restoreSubmit => 'Відновити';

  @override
  String get restoreWrongSecret => 'Пароль або фраза не підходять';

  @override
  String get restoreNoCopy => 'На цьому сервері немає копії того акаунта';

  @override
  String get securityTitle => 'Безпека';

  @override
  String get securityContinue => 'Продовжити';

  @override
  String get securityWrongPassword => 'Неправильний пароль';

  @override
  String get recoveryTitle => 'Фраза відновлення';

  @override
  String get recoveryOn => 'Увімкнено: з нею можна задати новий пароль';

  @override
  String get recoveryOff => 'Вимкнено: без пароля акаунт втрачено';

  @override
  String get recoveryEnable => 'Увімкнути';

  @override
  String get recoveryReplace => 'Нова фраза';

  @override
  String get recoveryDisable => 'Вимкнути';

  @override
  String get recoveryEnableNote =>
      'Для нової фрази потрібен поточний пароль. Попередня фраза, якщо була, перестане діяти.';

  @override
  String get recoveryDisableNote => 'Без фрази забутий пароль не відновити.';

  @override
  String get recoveryDisabled => 'Фразу відновлення вимкнено';

  @override
  String get recoveryPhrase => 'Фраза відновлення';

  @override
  String get recoveryPhraseHint => '12 слів через пробіл';

  @override
  String get recoveryPhraseOnce =>
      'Запишіть ці слова й зберігайте їх окремо від пристрою. Більше їх ніде немає, і показати їх знову неможливо.';

  @override
  String get recoveryCopy => 'Копіювати';

  @override
  String get recoveryCopied => 'Фразу скопійовано';

  @override
  String get recoverySaved => 'Записано';

  @override
  String get backupServerTitle => 'Резервний сервер';

  @override
  String get backupServerNone => 'Не вибрано, копія не зберігається';

  @override
  String backupServerSynced(String server, String time) {
    return '$server, копія від $time';
  }

  @override
  String backupServerPending(String server) {
    return '$server, копія ще не надійшла';
  }

  @override
  String get backupServerChoose => 'Вибрати';

  @override
  String get backupServerChange => 'Змінити';

  @override
  String get backupServerHelp =>
      'Резервний сервер зберігає зашифровану копію акаунта. Якщо ваш сервер зникне, акаунт можна відновити за паролем або фразою.';

  @override
  String get backupServerRemove => 'Більше не використовувати';

  @override
  String get backupServerRemoved => 'Резервний сервер прибрано';

  @override
  String backupServerSet(String server) {
    return 'Копію надіслано на $server';
  }

  @override
  String get backupServerRefused => 'Цей сервер не приймає копії';

  @override
  String get moveTitle => 'Переїхати на інший сервер';

  @override
  String get moveDescription =>
      'Нова адреса, контакти й групи переїдуть із вами';

  @override
  String get moveOpen => 'Переїхати';

  @override
  String get moveHelp =>
      'Акаунт з\'явиться на новому сервері з тим самим ключем. Старий сервер і контакти отримають підписаний запис про переїзд, групові чати продовжаться з нової адреси.';

  @override
  String get moveServer => 'Новий сервер';

  @override
  String get moveInviteHint => 'Якщо сервер його вимагає';

  @override
  String get movePasswordHelp =>
      'Ваш поточний пароль, на новому сервері він буде той самий';

  @override
  String get moveSubmit => 'Переїхати';

  @override
  String moveDone(String address) {
    return 'Готово, ваша нова адреса: $address';
  }

  @override
  String moveDoneOldOffline(String address) {
    return 'Готово, ваша нова адреса: $address. Старий сервер не відповів, контактам повідомив новий';
  }

  @override
  String errorHost(String reason) {
    return 'Сервер не запустився: $reason';
  }

  @override
  String get hostTitle => 'На цьому комп\'ютері';

  @override
  String get hostIntro =>
      'Сервер працює, поки відкрита програма. Їх може бути кілька.';

  @override
  String get hostCreate => 'Запустити локально';

  @override
  String get hostCreateHelp =>
      'Адреса сервера вибирається один раз: від неї залежать адреси людей (ім\'я@адреса).';

  @override
  String get hostName => 'Назва';

  @override
  String get hostNameHint => 'Наприклад, Дім';

  @override
  String get hostDomainField => 'Адреса сервера';

  @override
  String get hostPort => 'Порт';

  @override
  String get hostCreateSubmit => 'Запустити';

  @override
  String get hostBadDomain =>
      'Адреса — латинські літери та цифри з крапкою, наприклад home.lan';

  @override
  String get hostBadPort => 'Порт — число від 1024 до 65535';

  @override
  String get hostRunning => 'Працює';

  @override
  String get hostStopped => 'Зупинено';

  @override
  String get hostStart => 'Запустити';

  @override
  String get hostStop => 'Зупинити';

  @override
  String get hostAccessRelay => 'Через інтернет';

  @override
  String get hostAccessLocal => 'Лише моя мережа';

  @override
  String get hostRelayHelp =>
      'Сервер буде доступний звідусіль через релей — публічний сервер Koksha, який передає запити на ваш комп\'ютер. Публічна IP-адреса та домен не потрібні. Адреса матиме вигляд pc-….домен-релея і не зміниться.';

  @override
  String get hostRelay => 'Релей';

  @override
  String get hostRelayFieldHelp =>
      'Адреса публічного сервера з увімкненим релеєм';

  @override
  String hostDirectOn(String url) {
    return 'Прямий доступ через роутер: $url';
  }

  @override
  String get hostDirectOff =>
      'Прямого доступу немає: роутер не відкрив порт 443, усе йде через релей.';

  @override
  String get errorNotRelay => 'Цей сервер не працює як релей';

  @override
  String get presenceOnline => 'у мережі';

  @override
  String get presenceOnlinePhone => 'у мережі з телефона';

  @override
  String get presenceIdle => 'спить';

  @override
  String get presenceBusy => 'зайнято';

  @override
  String get presenceDnd => 'не турбувати';

  @override
  String presenceLastSeen(String when) {
    return 'востаннє в мережі $when';
  }

  @override
  String lastSeenYesterday(String time) {
    return 'учора о $time';
  }

  @override
  String lastSeenDate(String date, String time) {
    return '$date о $time';
  }

  @override
  String get statusTitle => 'Статус';

  @override
  String get statusOnline => 'У мережі';

  @override
  String get statusBusy => 'Зайнято';

  @override
  String get statusDnd => 'Не турбувати';

  @override
  String get statusInvisible => 'Невидимка';

  @override
  String get statusBusyNote => 'Інші бачать, що ви зайняті';

  @override
  String get statusDndNote => 'Ви не отримуєте сповіщень';

  @override
  String get statusInvisibleNote => 'Інші бачать вас не в мережі';

  @override
  String statusUntil(String time) {
    return 'До $time';
  }

  @override
  String get statusFor15Minutes => 'На 15 хвилин';

  @override
  String get statusFor1Hour => 'На 1 годину';

  @override
  String get statusFor8Hours => 'На 8 годин';

  @override
  String get statusFor24Hours => 'На 24 години';

  @override
  String get statusFor3Days => 'На 3 дні';

  @override
  String get statusForever => 'Назавжди';

  @override
  String get statusDescription =>
      '«Не турбувати» вимикає сповіщення. Невидимку всі бачать не в мережі, а позначки прочитання приховано.';

  @override
  String get privacyTitle => 'Приватність';

  @override
  String get privacyShowOnline => 'Хто бачить, що я в мережі';

  @override
  String get privacyShowOnlineDescription =>
      'І коли ви були востаннє. Винятки — у меню контакту.';

  @override
  String get privacyShowAll => 'Усі знайомі';

  @override
  String get privacyShowContacts => 'Контакти';

  @override
  String get privacyShowNobody => 'Ніхто';

  @override
  String get privacyReceipts => 'Позначки прочитання';

  @override
  String get privacyReceiptsDescription =>
      'Інші бачать, що ви прочитали їхні повідомлення';

  @override
  String get personShowOnline => 'Завжди показувати, що я в мережі';

  @override
  String get personHideOnline => 'Прибрати з винятків «у мережі»';

  @override
  String get msgRead => 'Прочитано';

  @override
  String get msgDelivered => 'Надіслано';

  @override
  String galleryCounter(int n, int total) {
    return '$n з $total';
  }

  @override
  String get fileOpen => 'Відкрити';

  @override
  String get audioPlay => 'Відтворити';

  @override
  String get audioPause => 'Пауза';

  @override
  String get playbackPrevious => 'Попереднє';

  @override
  String get playbackNext => 'Наступне';

  @override
  String get playbackSpeed => 'Швидкість';

  @override
  String get playbackVoice => 'Голосове';

  @override
  String get playbackOpen => 'До повідомлення';

  @override
  String playbackTimes(double times) {
    final intl.NumberFormat timesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String timesString = timesNumberFormat.format(times);

    return '$timesString×';
  }

  @override
  String get attachTitle => 'Надіслати файли';

  @override
  String get attachCaption => 'Підпис';

  @override
  String get attachSend => 'Надіслати';

  @override
  String get attachRemove => 'Прибрати';

  @override
  String get sendSilent => 'Надіслати без звуку';

  @override
  String get sendSchedule => 'Відкласти…';

  @override
  String get sendDisappearing => 'Зникне після прочитання…';

  @override
  String get scheduleInHour => 'Через годину';

  @override
  String get scheduleTonight => 'Сьогодні о 20:00';

  @override
  String get scheduleTomorrow => 'Завтра о 9:00';

  @override
  String get schedulePick => 'Вибрати дату й час…';

  @override
  String get scheduleInPast => 'Цей час уже минув';

  @override
  String scheduleDone(String when) {
    return 'Надійде $when';
  }

  @override
  String get scheduledTitle => 'Відкладені повідомлення';

  @override
  String scheduledCount(int count) {
    return 'Відкладено: $count';
  }

  @override
  String get scheduledCancel => 'Скасувати надсилання';

  @override
  String get scheduledUnreadable => 'Повідомлення';

  @override
  String scheduleWhen(String date, String time) {
    return '$date о $time';
  }

  @override
  String durSeconds(int n) {
    return '$n с';
  }

  @override
  String durMinutes(int n) {
    return '$n хв';
  }

  @override
  String durHours(int n) {
    return '$n год';
  }

  @override
  String get msgDisappearing => 'Зникоме повідомлення';

  @override
  String msgDisappearsAfter(String time) {
    return 'Зникне через $time після прочитання';
  }

  @override
  String msgDisappearsIn(String time) {
    return 'Зникне через $time';
  }

  @override
  String get msgDisappeared => 'Повідомлення зникло';

  @override
  String get msgSilent => 'Без звуку';

  @override
  String get composerEmoji => 'Емодзі та стікери';

  @override
  String get emojiSearch => 'Знайти емодзі';

  @override
  String get panelEmoji => 'Емодзі';

  @override
  String get panelStickers => 'Стікери';

  @override
  String get stickerNewPack => 'Новий набір';

  @override
  String get stickerPackName => 'Назва набору';

  @override
  String get stickerPickImages => 'Додати картинки';

  @override
  String get stickerHint => 'PNG, WebP або GIF до 512 КБ, до 120 у наборі';

  @override
  String get stickerCreate => 'Створити';

  @override
  String get stickerSave => 'Зберегти';

  @override
  String get stickerEditPack => 'Змінити набір';

  @override
  String get stickerRemovePack => 'Прибрати набір';

  @override
  String get stickerDeletePack => 'Видалити повністю';

  @override
  String stickerDeletePackTitle(String name) {
    return 'Видалити набір «$name» повністю?';
  }

  @override
  String get stickerDeletePackText =>
      'Набір і його файли зітруться із сервера. Уже надіслані з нього стікери перестануть показуватися в чатах, і в тих, хто додав набір собі, також.';

  @override
  String get stickerRemove => 'Прибрати стікер';

  @override
  String stickerAddPack(String name) {
    return 'Додати набір «$name»';
  }

  @override
  String get stickerImporting => 'Додаю стікери';

  @override
  String get stickerImportPaused =>
      'Сервер просить зробити перерву. Повторіть пізніше: завантажені стікери не загубляться';

  @override
  String stickerImported(int done, int total) {
    return '$done з $total';
  }

  @override
  String stickerAdded(String name) {
    return 'Набір «$name» додано';
  }

  @override
  String get stickerHave => 'Цей набір у вас уже є';

  @override
  String get stickerNoPacks =>
      'Наборів ще немає. Створіть свій або додайте з отриманого стікера.';

  @override
  String stickerCount(int count) {
    return 'Стікерів: $count';
  }

  @override
  String get msgSticker => 'Стікер';

  @override
  String get youtubeOpen => 'Відкрити на YouTube';

  @override
  String get navSpaces => 'Сервери';

  @override
  String get spacesTitle => 'Сервери';

  @override
  String get spacesEmpty =>
      'Серверів ще немає. Створіть свій або приєднайтеся за запрошенням.';

  @override
  String get spaceNew => 'Новий сервер';

  @override
  String get spaceNewHint =>
      'На ньому одразу будуть канали «general» і «Voice». Запрошуйте друзів посиланням.';

  @override
  String get spaceName => 'Назва';

  @override
  String get spaceCreate => 'Створити';

  @override
  String get spaceJoin => 'Увійти за запрошенням';

  @override
  String get spaceJoinLink => 'Посилання-запрошення';

  @override
  String get spaceJoinAction => 'Увійти';

  @override
  String spaceJoinAsk(String server) {
    return 'Вас запрошують на сервер $server. Увійти?';
  }

  @override
  String get spaceJoinBadLink => 'Це не запрошення на сервер із каналами';

  @override
  String get spaceJoinBadCode => 'Запрошення застаріло або неправильне';

  @override
  String get spaceInvite => 'Запросити';

  @override
  String get spaceInviteText =>
      'Надішліть посилання друзям: за ним можна увійти на сервер, навіть якщо ви не в контактах.';

  @override
  String get spaceInviteCopy => 'Копіювати';

  @override
  String get spaceInviteCopied => 'Посилання скопійовано';

  @override
  String get spaceInviteRenew => 'Нове посилання';

  @override
  String get spaceInviteRenewed => 'Попереднє посилання більше не діє';

  @override
  String get spaceRename => 'Перейменувати сервер';

  @override
  String get spaceLeave => 'Вийти із сервера';

  @override
  String spaceLeaveAsk(String name) {
    return 'Вийти із сервера «$name»? Повернутися можна лише за новим запрошенням.';
  }

  @override
  String get spaceMembers => 'Учасники сервера';

  @override
  String get spaceAdminOnly => 'Це може лише адмін сервера';

  @override
  String get spacePickChannel => 'Виберіть канал';

  @override
  String get channelNew => 'Новий канал';

  @override
  String get channelName => 'Назва каналу';

  @override
  String get channelVoice => 'Голосовий канал';

  @override
  String get channelPrivate => 'Закритий: лише вибрані учасники й адміни';

  @override
  String get channelUp => 'Вище';

  @override
  String get channelDown => 'Нижче';

  @override
  String get channelRename => 'Перейменувати канал';

  @override
  String get channelSave => 'Зберегти';

  @override
  String get channelVoiceHint =>
      'Голосовий канал: натисніть кнопку дзвінка, щоб увійти';

  @override
  String get callWatch => 'Дивитися';

  @override
  String get callUnwatch => 'Не дивитися';

  @override
  String get callVolume => 'Гучність';

  @override
  String callVolumePercent(int value) {
    return '$value%';
  }

  @override
  String get callVolumeReset => 'Скинути';

  @override
  String get callBoard => 'Дошка';

  @override
  String get callBoardOpen => 'Відкрити дошку';

  @override
  String get callBoardClose => 'Закрити дошку';

  @override
  String get callDraw => 'Малювати';

  @override
  String get callDrawStop => 'Не малювати';

  @override
  String get callDrawUndo => 'Скасувати мою останню дію (Ctrl+Z)';

  @override
  String get callDrawClear => 'Стерти все для всіх';

  @override
  String get drawPen => 'Ручка: лінія залишається';

  @override
  String get drawMarker => 'Маркер: широка прозора лінія';

  @override
  String get drawLine => 'Лінія';

  @override
  String get drawArrow => 'Стрілка';

  @override
  String get drawRect => 'Прямокутник';

  @override
  String get drawEllipse => 'Овал';

  @override
  String get drawEraser =>
      'Гумка: стирає те, по чому проводите (закріплене залишається)';

  @override
  String get callRecord => 'Записати';

  @override
  String get callRecordAsking => 'Питаємо учасників…';

  @override
  String callRecordForbidden(String names) {
    return 'Запис заборонили: $names';
  }

  @override
  String get callRecordUnsupported =>
      'Запис дзвінка поки працює лише в програмі для Windows';

  @override
  String get callRecording => 'Іде запис';

  @override
  String callRecordingBy(String names) {
    return 'Записують: $names';
  }

  @override
  String callRecordAsk(String name) {
    return '$name хоче записати дзвінок';
  }

  @override
  String callRecordAskVoice(String name) {
    return '$name записує трансляцію. Дозволити записати й ваш голос?';
  }

  @override
  String get callRecordAllow => 'Дозволити';

  @override
  String get callRecordDeny => 'Заборонити';

  @override
  String get callRecordSaved =>
      'Запис збережено: Завантаження → KokshaDownloads → Recordings';

  @override
  String callRecordStoppedBy(String name) {
    return '$name забороняє запис, тож його зупинено й збережено';
  }

  @override
  String get callRecordDeclined => 'Не всі погодилися на запис';

  @override
  String get callRecordFailed => 'Не вдалося записати дзвінок';

  @override
  String get privacyNoRec => 'Заборонити записувати дзвінки зі мною';

  @override
  String get privacyNoRecDescription =>
      'Поки ви в дзвінку, інші не можуть його записувати';

  @override
  String get errorRecord => 'Не вдалося записати дзвінок';

  @override
  String get callControl => 'Керувати';

  @override
  String get callControlStop => 'Припинити керування';

  @override
  String get callControlWaiting => 'Чекаємо на дозвіл…';

  @override
  String callControlAsk(String name) {
    return '$name хоче керувати вашим екраном';
  }

  @override
  String get callControlAllow => 'Дозволити';

  @override
  String get callControlDeny => 'Заборонити';

  @override
  String callControlledBy(String name) {
    return '$name керує вашим екраном';
  }

  @override
  String callControllingHint(String name) {
    return 'Ви керуєте екраном: $name';
  }

  @override
  String get callControlRevoke => 'Зупинити';

  @override
  String callControlDenied(String name) {
    return '$name не дозволяє керування';
  }

  @override
  String callControlUnsupported(String name) {
    return 'Керування недоступне для $name (поки лише в програмі для Windows)';
  }

  @override
  String callControlTimeout(String name) {
    return '$name не відповідає';
  }

  @override
  String get callControlEnded => 'Керування завершено';

  @override
  String get callMini => 'Маленьке вікно поверх усіх';

  @override
  String get callMiniExit => 'Повернути вікно';

  @override
  String get commonDone => 'Готово';

  @override
  String get themeEditor => 'Редактор теми';

  @override
  String get themeEditorDescription => 'Кожен колір і скруглення окремо';

  @override
  String get themeEditorChanged =>
      'Тему змінено: ваші правки лежать поверх вибраної теми';

  @override
  String get themeEditorOpen => 'Відкрити';

  @override
  String get themeGroupSurfaces => 'Фон і панелі';

  @override
  String get themeGroupText => 'Текст';

  @override
  String get themeGroupAccent => 'Кнопки, посилання та виділення';

  @override
  String get themeGroupStates => 'Статуси й сигнали';

  @override
  String get themeColorBackground => 'Фон вікна';

  @override
  String get themeColorSurface => 'Панелі та картки';

  @override
  String get themeColorSurfaceRaised => 'Поля, меню, кнопки';

  @override
  String get themeColorHover => 'Наведення';

  @override
  String get themeColorActive => 'Вибраний рядок';

  @override
  String get themeColorBorder => 'Межі';

  @override
  String get themeColorBorderStrong => 'Помітні межі';

  @override
  String get themeColorText => 'Текст';

  @override
  String get themeColorTextStrong => 'Заголовки';

  @override
  String get themeColorTextMuted => 'Підписи';

  @override
  String get themeColorTextFaint => 'Підказки';

  @override
  String get themeColorLink => 'Посилання';

  @override
  String get themeColorAccent => 'Акцент';

  @override
  String get themeColorAccentHover => 'Акцент при наведенні';

  @override
  String get themeColorOnAccent => 'Текст на акценті';

  @override
  String get themeColorSuccess => 'Успіх';

  @override
  String get themeColorDanger => 'Небезпека';

  @override
  String get themeColorWarning => 'Попередження';

  @override
  String get themeColorReset => 'Повернути колір теми';

  @override
  String get themeRadius => 'Скруглення';

  @override
  String get themeTextScale => 'Розмір тексту';

  @override
  String get themeCopy => 'Скопіювати тему';

  @override
  String get themeCopied =>
      'Тему скопійовано. Вставте її на іншому пристрої або надішліть другові';

  @override
  String get themePaste => 'Вставити тему';

  @override
  String get themePasteInvalid => 'У буфері обміну немає теми';

  @override
  String get themeResetAll => 'Скинути все';

  @override
  String get colorHue => 'Відтінок';

  @override
  String get colorSaturation => 'Насиченість';

  @override
  String get colorBrightness => 'Яскравість';

  @override
  String get settingsSectionStorage => 'Пам\'ять і кеш';

  @override
  String get settingCacheLimit => 'Кеш файлів на цьому пристрої';

  @override
  String get settingCacheLimitDescription =>
      'Відкриті картинки, звук і файли зберігаються розшифрованими, щоб не завантажувати їх знову. Понад ліміт стираються ті, що найдовше не відкривалися';

  @override
  String get cacheLimitNone => 'Без ліміту';

  @override
  String get storageCache => 'Кеш на цьому пристрої';

  @override
  String storageCacheSize(String size) {
    return 'Зайнято: $size';
  }

  @override
  String get storageCounting => 'Рахуємо…';

  @override
  String get storageCacheClear => 'Очистити';

  @override
  String get storageCacheCleared => 'Кеш очищено';

  @override
  String get storageServer => 'Мої файли на сервері';

  @override
  String storageServerUsed(String used) {
    return 'Завантажено: $used';
  }

  @override
  String storageServerUsedOf(String used, String quota) {
    return 'Завантажено: $used з $quota';
  }

  @override
  String get storageServerFailed => 'Не вдалося запитати сервер';

  @override
  String get storageServerFiles => 'Мої файли';

  @override
  String get storageServerEmpty =>
      'Ви ще нічого не завантажували на цей сервер';

  @override
  String get storageServerHint =>
      'Тут усе, що ви завантажили на свій сервер. Видалений файл більше ніхто не відкриє, але повідомлення з ним залишаться.';

  @override
  String get storageOrderNewest => 'Спочатку нові';

  @override
  String get storageOrderLargest => 'Спочатку великі';

  @override
  String storageKindSticker(String emoji) {
    return 'Стікер $emoji';
  }

  @override
  String storageKindPack(String name) {
    return 'Набір стікерів «$name»';
  }

  @override
  String get storageUnknownFile =>
      'Файл без назви (повідомлення видалено або надіслано з іншого пристрою)';

  @override
  String storageFileLine(String name, String size, String date) {
    return '$name — $size, $date';
  }

  @override
  String get storageDeleteSelected => 'Видалити вибрані';

  @override
  String storageDeleteSelectedSize(int count, String size) {
    return 'Видалити вибрані ($count, $size)';
  }

  @override
  String get storageDeleteTitle => 'Видалити файли із сервера?';

  @override
  String get storageDeleteWarning =>
      'Ні ви, ні інші більше не зможуть їх відкрити. Це не можна скасувати.';

  @override
  String get monthsGenitive =>
      'січня,лютого,березня,квітня,травня,червня,липня,серпня,вересня,жовтня,листопада,грудня';

  @override
  String birthdayDate(int day, String month) {
    return '$day $month';
  }

  @override
  String birthdayToday(String name) {
    return '$name 🎂';
  }

  @override
  String get profileBirthday => 'День народження';

  @override
  String get profileBirthdayDescription =>
      'Без року. Його бачать усі, хто бачить ваш профіль; цього дня біля імені з\'явиться тортик.';

  @override
  String get profileBirthdayNone => 'Не вказано';

  @override
  String get profileBirthdaySet => 'Вказати';

  @override
  String get profileBirthdayChange => 'Змінити';

  @override
  String get profileBirthdayRemove => 'Прибрати';

  @override
  String get profileBirthdayInput => 'День і місяць';

  @override
  String get profileBirthdayHint => '17.04';

  @override
  String get profileBirthdayInvalid =>
      'Немає такої дати: напишіть день і місяць, наприклад 17.04';

  @override
  String get personCardTitle => 'Профіль';

  @override
  String get personBirthday => 'День народження';

  @override
  String get personNoteLabel => 'Нотатка';

  @override
  String get personCommonNone => 'Спільних груп і серверів немає';

  @override
  String get personCommonFailed => 'Не вдалося дізнатися';

  @override
  String get personCommonGroup => 'Група';

  @override
  String get personCommonSpace => 'Сервер';

  @override
  String get secretStart => 'Секретний чат';

  @override
  String secretWith(String name) {
    return 'Секретний: $name';
  }

  @override
  String get secretWaiting => 'Чекаємо на згоду';

  @override
  String secretWaitingLong(String name) {
    return 'Запрошення надіслано. Чат відкриється, коли $name погодиться.';
  }

  @override
  String get secretInvites => 'Запрошує вас до секретного чату';

  @override
  String secretInvite(String name) {
    return '$name запрошує вас до секретного чату.';
  }

  @override
  String get secretInviteShort => 'Запрошує вас до секретного чату';

  @override
  String get secretOpen => 'Наскрізне шифрування, нічого не зберігається';

  @override
  String get secretHint =>
      'Повідомлення йдуть напряму між двома пристроями й ніде не зберігаються. Чат закриється, коли хтось із вас його закриє або вийде з мережі.';

  @override
  String get secretClosed => 'Чат закрито';

  @override
  String get secretClosedLong =>
      'Секретний чат закрито, повідомлення стерто в обох.';

  @override
  String get secretAccept => 'Відкрити чат';

  @override
  String get secretDecline => 'Відхилити';

  @override
  String get secretCloseChat => 'Закрити чат';

  @override
  String get secretCancel => 'Відкликати';

  @override
  String get secretDismiss => 'Прибрати';

  @override
  String get secretComposerHint => 'Секретне повідомлення';

  @override
  String get secretTtlOff => 'Не зникають';

  @override
  String secretTtlAfter(String time) {
    return 'Зникає через $time';
  }

  @override
  String errorP2p(String reason) {
    return 'Не вдалося передати файл напряму: $reason';
  }

  @override
  String get p2pAttachDirect => 'Передати напряму, без завантаження на сервер';

  @override
  String p2pAttachRow(String size) {
    return '$size · напряму';
  }

  @override
  String get p2pAttachHint =>
      'Файл завантажується просто з вашого пристрою: програма має працювати, а файл — лежати на місці. Інші побачать вашу IP-адресу.';

  @override
  String p2pFile(String size) {
    return '$size · напряму';
  }

  @override
  String p2pSearching(String size) {
    return '$size · шукаємо джерело';
  }

  @override
  String p2pConnecting(String size) {
    return '$size · з’єднуємося';
  }

  @override
  String p2pUnreachable(String size) {
    return '$size · з’єднатися напряму не вдається, пробуємо ще';
  }

  @override
  String p2pSpeed(String speed) {
    return '$speed/с';
  }

  @override
  String p2pProgress(String done, String size, int peers) {
    return '$done з $size · джерел: $peers';
  }

  @override
  String p2pSeeding(String size) {
    return '$size · роздається';
  }

  @override
  String p2pUploading(String size, int peers) {
    return '$size · завантажують: $peers';
  }

  @override
  String p2pFailed(String size) {
    return '$size · не завантажилося';
  }

  @override
  String p2pLost(String size) {
    return '$size · файл переміщено або видалено';
  }

  @override
  String get p2pDownload => 'Завантажити';

  @override
  String get p2pCancel => 'Зупинити завантаження';

  @override
  String get p2pSeedStop => 'Припинити роздачу';

  @override
  String get p2pSeedStart => 'Роздавати';

  @override
  String get windowOpenChat => 'Відкрити в окремому вікні';

  @override
  String get windowOpenStream => 'Окреме вікно';

  @override
  String get windowOnTop => 'Поверх усіх вікон';

  @override
  String get windowOnTopOff => 'Не тримати поверх усіх';

  @override
  String get windowReturn => 'Повернути в головне вікно';

  @override
  String get windowScreenAway => 'Трансляція в окремому вікні';

  @override
  String get windowCameraAway => 'Камера в окремому вікні';

  @override
  String get windowBack => 'Повернути сюди';

  @override
  String get themeColorBubbleMine => 'Мої повідомлення';

  @override
  String get themeColorBubbleTheirs => 'Чужі повідомлення';

  @override
  String get themeColorBubbleText => 'Текст повідомлень';

  @override
  String get themeColorBubbleMeta => 'Час у чужих повідомленнях';

  @override
  String get themeColorBubbleMetaMine => 'Час у моїх повідомленнях';

  @override
  String get themeColorRead => 'Позначки «Прочитано»';

  @override
  String get themeColorChatBackground => 'Фон чату';

  @override
  String get themeColorOnline => 'Напис «у мережі»';

  @override
  String get themeColorSleeping => 'Точка «спить»';

  @override
  String get themeColorScroll => 'Смуга прокрутки';

  @override
  String get themeGroupChat => 'Вікно чату';

  @override
  String get sideMenu => 'Меню';

  @override
  String get sideMenuClose => 'Закрити меню';

  @override
  String get sideSearch => 'Пошук';

  @override
  String get sideCompose => 'Новий чат';

  @override
  String get sideNewDm => 'Новий особистий чат';

  @override
  String get sideNewGroup => 'Нова група';

  @override
  String get sideFindPerson => 'Знайти людину';

  @override
  String get sideCreateGroup => 'Створити групу';

  @override
  String get sideCreateSpace => 'Створити сервер';

  @override
  String get sideJoinSpace => 'Увійти за запрошенням';

  @override
  String get sideInviteFriend => 'Запросити друга';

  @override
  String get sideNight => 'Нічний режим';

  @override
  String get sideSaved => 'Збережене';

  @override
  String get sideSearchChats => 'Чати';

  @override
  String get sideSearchPeople => 'Люди';

  @override
  String get sideSearchMessages => 'Повідомлення';

  @override
  String get sideSearchNothing => 'Нічого не знайдено';

  @override
  String get inviteFriendText =>
      'Надішліть посилання другові: за ним можна зареєструватися, і людина одразу з\'явиться у ваших контактах. Якщо акаунт уже є, посилання просто додасть вас одне до одного.';

  @override
  String inviteFriendMessage(String link) {
    return 'Напиши мені в Koksha: $link';
  }

  @override
  String get inviteFriendCopy => 'Скопіювати запрошення';

  @override
  String get inviteFriendCopied => 'Запрошення скопійовано';

  @override
  String previewMine(String text) {
    return 'Ви: $text';
  }

  @override
  String get dayToday => 'Сьогодні';

  @override
  String get dayYesterday => 'Учора';

  @override
  String dayDate(int day, String month) {
    return '$day $month';
  }

  @override
  String dayDateYear(int day, String month, int year) {
    return '$day $month $year';
  }

  @override
  String get timelineNew => 'Нові повідомлення';

  @override
  String get timelineToBottom => 'До останнього повідомлення';

  @override
  String channelWelcome(String name) {
    return 'Ласкаво просимо до #$name';
  }

  @override
  String get channelWelcomeText => 'Це початок каналу.';

  @override
  String composerHintTo(String name) {
    return 'Написати $name';
  }

  @override
  String composerHintChannel(String name) {
    return 'Написати в #$name';
  }

  @override
  String get composerStickers => 'Стікери';

  @override
  String get msgReact => 'Реакція';

  @override
  String get msgReactMore => 'Інші реакції';

  @override
  String get chatMore => 'Ще';

  @override
  String get roomInfo => 'Про групу';

  @override
  String get personInfo => 'Профіль';

  @override
  String get channelsText => 'Текстові канали';

  @override
  String get channelsVoice => 'Голосові канали';

  @override
  String get spacesBack => 'Усі сервери';

  @override
  String get userSettings => 'Налаштування';

  @override
  String get spaceMenu => 'Меню сервера';

  @override
  String logoutAsk(String address) {
    return 'Вийти з $address на цьому пристрої? Чати на ньому буде стерто, наступного разу знадобиться пароль.';
  }

  @override
  String get settingsLogout => 'Вийти';

  @override
  String accountsLogoutConfirm(String address) {
    return 'Вийти з $address на цьому пристрої? Чати залишаться на сервері, знадобиться пароль.';
  }

  @override
  String get authTagline => 'Месенджер для друзів';

  @override
  String get authLoginSubmit => 'Увійти';

  @override
  String get contactsSearchLabel => 'Знайти людей';

  @override
  String get callSoundOff => 'Вимкнути звук трансляції';

  @override
  String get callSoundOn => 'Увімкнути звук';

  @override
  String get callFullscreen => 'На весь екран';

  @override
  String get callFullscreenExit => 'Вийти з повноекранного режиму';

  @override
  String get callNobody => 'Зараз тут нікого немає';

  @override
  String get callJoinAction => 'Приєднатися';

  @override
  String get voiceConnected => 'Голос підключено';

  @override
  String get voiceElsewhere => 'Ви в дзвінку з іншого пристрою';

  @override
  String get voiceMoveHere => 'Приєднатися звідси';

  @override
  String voiceIn(String name) {
    return 'Дзвінок: $name';
  }

  @override
  String get voiceChatShow => 'Чат голосового каналу';

  @override
  String get voiceChatHide => 'Сховати чат';

  @override
  String get callExpand => 'Розгорнути дзвінок';

  @override
  String get callCollapse => 'Повернути повідомлення вниз';

  @override
  String get callChatShow => 'Показати чат';

  @override
  String membersOnline(int count) {
    return 'У мережі — $count';
  }

  @override
  String membersOffline(int count) {
    return 'Не в мережі — $count';
  }

  @override
  String get membersExpand => 'Показати список з іменами';

  @override
  String get membersCollapse => 'Згорнути до аватарок';

  @override
  String membersCountOnline(String members, int online) {
    return '$members, $online у мережі';
  }

  @override
  String callYouNamed(String name) {
    return '$name (ви)';
  }

  @override
  String get avatarBadFile => 'Не вдалося відкрити картинку';

  @override
  String get avatarCrop => 'Кадрування';

  @override
  String get avatarPreview => 'Як це виглядатиме:';

  @override
  String get avatarCropHint =>
      'Перетягуйте картинку мишею, масштаб — коліщатком або повзунком.';

  @override
  String get avatarDone => 'Готово';

  @override
  String get avatarPick => 'Завантажити картинку';

  @override
  String get avatarChange => 'Змінити картинку';

  @override
  String get avatarRemove => 'Прибрати';

  @override
  String get profilePhotoSet => 'Завантажити фото';

  @override
  String get profilePhotoChange => 'Змінити фото';

  @override
  String get msgRoomAvatar => 'Нова картинка';

  @override
  String roomAvatarBy(String who) {
    return '$who змінює картинку';
  }

  @override
  String get groupEdit => 'Змінити групу';

  @override
  String get roomPeek => 'Прочитати непомітно';

  @override
  String get peekChip => 'Непомітно';

  @override
  String get peekHint =>
      'Людина не побачить, що ви прочитали. Натисніть, щоб позначити прочитаним';

  @override
  String get msgPin => 'Закріпити';

  @override
  String get msgUnpin => 'Відкріпити';

  @override
  String get msgPinned => 'Закріплено';

  @override
  String get pinDone => 'Повідомлення закріплено';

  @override
  String get pinRemoved => 'Повідомлення відкріплено';

  @override
  String get pinLimit => 'Закріплювати тут може лише адмін, до 50 повідомлень';

  @override
  String get pinTitle => 'Закріплене повідомлення';

  @override
  String pinTitleOf(int n, int count) {
    return 'Закріплене $n з $count';
  }

  @override
  String get pinsAll => 'Усі закріплені';

  @override
  String get pinsTitle => 'Закріплені повідомлення';

  @override
  String get pinsEmpty => 'Закріплених повідомлень немає.';

  @override
  String get jumpNotFound => 'Повідомлення не знайдено';

  @override
  String get accentTitle => 'Колір акценту';

  @override
  String get accentDefault => 'Стандартний';

  @override
  String get accentCustom => 'Свій колір';

  @override
  String get backdropTitle => 'Фон чатів';

  @override
  String get callBackdropTitle => 'Фон дзвінка';

  @override
  String get backdropGradient => 'Градієнт';

  @override
  String get backdropPlain => 'Рівний';

  @override
  String get backdropDots => 'Крапки';

  @override
  String get backdropWaves => 'Смуги';

  @override
  String get backdropImage => 'Картинка';

  @override
  String get backdropPickOther => 'Вибрати іншу картинку';

  @override
  String get backdropColor => 'Колір тла';

  @override
  String get backdropLikeTheme => 'Як у темі';

  @override
  String get backdropDotsColor => 'Колір крапок';

  @override
  String get backdropWavesColor => 'Колір смуг';

  @override
  String get backdropMarkStrength => 'Помітність';

  @override
  String get gradAccent => 'Як акцент';

  @override
  String get gradSunset => 'Захід сонця';

  @override
  String get gradSea => 'Море';

  @override
  String get gradFire => 'Вогонь';

  @override
  String get gradNeon => 'Неон';

  @override
  String get gradSummer => 'Літо';

  @override
  String get gradGraphite => 'Графіт';

  @override
  String get gradPeach => 'Персик';

  @override
  String get gradFirst => 'Колір 1';

  @override
  String get gradSecond => 'Колір 2';

  @override
  String get gradStrength => 'Сила градієнта';

  @override
  String get fontTitle => 'Шрифт';

  @override
  String get fontSystem => 'Системний';

  @override
  String get bubbleRadiusTitle => 'Скруглення повідомлень';

  @override
  String get compactTitle => 'Компактний список чатів';

  @override
  String get compactHint => 'На екрані вміщується більше чатів';

  @override
  String get appearanceHint =>
      'Ширину списку чатів можна змінити, потягнувши за його край. Оформлення зберігається на цьому пристрої.';

  @override
  String get appearanceReset => 'Скинути оформлення';

  @override
  String pixels(int n) {
    return '$n px';
  }

  @override
  String percent(int n) {
    return '$n%';
  }

  @override
  String get secretAttach => 'Прикріпити файл';

  @override
  String get settingMicrophone => 'Мікрофон';

  @override
  String get settingSpeaker => 'Виведення звуку';

  @override
  String get settingCamera => 'Камера';

  @override
  String get deviceDefault => 'Стандартний';

  @override
  String get deviceMissing => 'Вибраний пристрій від\'єднано';

  @override
  String get stickersHint =>
      'Картинки PNG, WebP або GIF. Свої набори можна змінювати; чужі додаються натисканням на стікер у чаті.';

  @override
  String get sharedMedia => 'Медіа';

  @override
  String get sharedFiles => 'Файли';

  @override
  String get sharedAudio => 'Аудіо';

  @override
  String get sharedLinks => 'Посилання';

  @override
  String get sharedEmpty => 'Тут поки нічого немає';

  @override
  String get sharedMore => 'Шукати раніше';

  @override
  String get callSoundOnly => 'Лише звук';

  @override
  String get spaceInviteWho => 'Кого запросити';

  @override
  String get settingCallVolume => 'Гучність дзвінка';

  @override
  String get settingMicGain => 'Підсилення мікрофона';

  @override
  String decibels(String value) {
    return '$value дБ';
  }

  @override
  String get micTestTitle => 'Рівень мікрофона';

  @override
  String get micListen => 'Чути себе';

  @override
  String get micListenStop => 'Зупинити';

  @override
  String get screenModeTitle => 'Що передавати';

  @override
  String get screenModeBoth => 'Відео та звук';

  @override
  String get screenModeVideo => 'Лише відео';

  @override
  String get screenModeSound => 'Лише звук';

  @override
  String get screenSoundScreen =>
      'Звук: усе, що грає на комп\'ютері, крім дзвінка.';

  @override
  String get screenSoundWindow => 'Звук: лише цієї програми.';

  @override
  String get screenVideoOnlyNote => 'Глядачі не чутимуть звук комп\'ютера.';

  @override
  String get callScreenChoose => 'Виберіть екран або вікно';

  @override
  String get screenQualityTitle => 'Що важливіше';

  @override
  String get screenQualitySharp => 'Чіткість';

  @override
  String get screenQualitySmooth => 'Плавність';

  @override
  String get screenQualityEconomy => 'Економія';

  @override
  String get screenQualitySharpNote =>
      'Текст, код, браузер, малювання. До 1440p, до 30 кадрів.';

  @override
  String get screenQualitySmoothNote => 'Ігри та відео. 1080p, 60 кадрів.';

  @override
  String get screenQualityEconomyNote =>
      'Повільний інтернет у вас або в друзів. 720p, 30 кадрів.';

  @override
  String get settingOwnPreview => 'Показувати мені мою трансляцію';

  @override
  String get settingOwnPreviewDescription =>
      'Глядачі бачать її в будь-якому разі. Без неї комп’ютер менше навантажений.';

  @override
  String get ownPreviewHide => 'Сховати перегляд у мене';

  @override
  String get ownPreviewHidden => 'Перегляд сховано';

  @override
  String get ownPreviewHiddenNote => 'Глядачі бачать трансляцію як завжди';

  @override
  String get ownPreviewShow => 'Показати';

  @override
  String get settingCardDecoding => 'Декодувати трансляції на відеокарті';

  @override
  String get settingCardDecodingDescription =>
      'Процесор менше навантажений. Вимкніть, якщо картинка трансляцій псується.';

  @override
  String get screenCodecTitle => 'Кодек';

  @override
  String screenCodecMissing(String name) {
    return '$name (не підтримується)';
  }

  @override
  String get screenCodecAuto => 'Авто';

  @override
  String get screenCodecAutoNote => 'Кодує відеокарта, а якщо не вміє, то VP9.';

  @override
  String get screenCodecVp9Note =>
      'Чітко за тієї самої швидкості, але навантажує процесор.';

  @override
  String get screenCodecAv1Note =>
      'Ще чіткіше, але тільки за прямого з\'єднання, решта отримує H.264 або VP9. Якщо відеокарта не кодує AV1, сильно навантажує процесор.';

  @override
  String get screenCodecH264Note =>
      'Кодує відеокарта, якщо вміє. Картинка трохи м\'якша.';

  @override
  String get screenCodecVp8Note => 'Найсумісніший, але найменш чіткий.';

  @override
  String get screenVideoPause => 'Вимкнути картинку';

  @override
  String get screenVideoResume => 'Увімкнути картинку';

  @override
  String get screenSoundPause => 'Вимкнути звук';

  @override
  String get screenSoundResume => 'Увімкнути звук';

  @override
  String get screenOptions => 'Керування показом';

  @override
  String get screenChange => 'Змінити вікно й налаштування';

  @override
  String get screenChangeTitle => 'Змінити трансляцію';

  @override
  String get screenChangeApply => 'Застосувати';

  @override
  String get screenSoundOnlyOf => 'Передає лише звук';

  @override
  String get screenSoundOnlyMine => 'Ви передаєте лише звук';

  @override
  String get streamSlowMine => 'Вашого інтернету не вистачає для трансляції';

  @override
  String get streamSlowSharer => 'Поганий зв’язок із тим, хто показує';

  @override
  String get streamSlowComputer => 'Комп\'ютер того, хто показує, не встигає';

  @override
  String get streamSlowMyComputer => 'Ваш комп\'ютер не встигає';

  @override
  String get streamSlowViewer => 'Якість знижено: у глядача повільний інтернет';

  @override
  String get streamSlowServer => 'Канал сервера зайнятий іншими трансляціями';

  @override
  String get settingDirectStreams => 'Трансляції напряму';

  @override
  String get settingDirectStreamsDescription =>
      'В особистих дзвінках і групах до 5 людей трансляція йде від учасника до учасника, повз сервер. Учасники бачать IP-адреси одне одного.';

  @override
  String get settingDirectStreamsBig =>
      'Напряму на серверах і у великих групах';

  @override
  String get settingDirectStreamsBigDescription =>
      'Інші, навіть незнайомі, дізнаються вашу IP-адресу, а кожен глядач навантажує інтернет того, хто показує.';

  @override
  String get directTitle => 'Шлях';

  @override
  String get directWay => 'Напряму';

  @override
  String get directServer => 'Через сервер';

  @override
  String get directWayNote => 'Повз сервер, до 4 глядачів.';

  @override
  String get directServerNote => 'IP-адреси учасників приховані.';

  @override
  String get directShareTitle => 'Показувати напряму?';

  @override
  String directShareText(int speed) {
    return 'Глядачі дізнаються вашу IP-адресу, а ви їхні. Кожен глядач займе до $speed Мбіт/с вашої віддачі.';
  }

  @override
  String get directWatchTitle => 'Дивитися напряму?';

  @override
  String directWatchText(String name) {
    return '$name показує напряму, повз сервер. Ви дізнаєтеся IP-адреси одне одного.';
  }

  @override
  String get screenVideoOffByMe => 'Ви вимкнули картинку трансляції';

  @override
  String get screenListen => 'Слухати трансляцію';

  @override
  String get screenUnlisten => 'Не слухати трансляцію';

  @override
  String get screenVolume => 'Гучність трансляції';

  @override
  String screenVolumeOf(String name) {
    return 'Трансляція: $name';
  }

  @override
  String get callConfirm => 'Подзвонити?';

  @override
  String get callConfirmGroup => 'Почати дзвінок у групі?';

  @override
  String get callConfirmYes => 'Подзвонити';

  @override
  String get cameraTitle => 'Камера';

  @override
  String get cameraQualityTitle => 'Якість';

  @override
  String get cameraQuality480 => '480p: повільний інтернет';

  @override
  String get cameraQuality720 => '720p: звичайна';

  @override
  String get cameraQuality1080 => '1080p: чітка';

  @override
  String get cameraMirror => 'Дзеркалити моє зображення';

  @override
  String get cameraMirrorNote => 'Інші бачать вас без дзеркала.';

  @override
  String get cameraTurnOn => 'Увімкнути камеру';

  @override
  String get cameraFailed =>
      'Камера не відкрилася. Можливо, її використовує інша програма.';

  @override
  String get cameraOpening => 'Відкриваємо камеру…';

  @override
  String get cameraOptions => 'Налаштування камери';

  @override
  String get cameraPreviewAndOn => 'Переглянути та ввімкнути…';

  @override
  String get micOptions => 'Налаштування мікрофона';

  @override
  String get micAllSettings => 'Усі налаштування мікрофона…';

  @override
  String get drawMove =>
      'Вибір — рухати, змінювати й видаляти будь-який малюнок';

  @override
  String get drawLaser => 'Указка: сяйливий слід, що одразу тане';

  @override
  String get drawCurve =>
      'Крива: проведіть лінію, потім зігніть її мишею та клацніть';

  @override
  String get drawPoly =>
      'Ламана: клацайте точку за точкою; завершити — права кнопка, Esc або подвійне клацання';

  @override
  String get drawText => 'Текст: клацніть, напишіть і натисніть Enter';

  @override
  String get drawTextHint => 'Текст…';

  @override
  String get drawCurveHint => 'Зігніть мишею та клацніть';

  @override
  String get drawImage => 'Картинка з комп\'ютера';

  @override
  String get drawImageHint =>
      'Проведіть, щоб позначити місце для картинки, або просто клацніть. Esc — скасувати';

  @override
  String get drawImageFailed => 'Не вдалося відкрити картинку';

  @override
  String get drawImageNoClipboard => 'У буфері обміну немає картинки';

  @override
  String get drawLock => 'Закріпити: не можна випадково зсунути або стерти';

  @override
  String get drawUnlock => 'Відкріпити';

  @override
  String get drawResize => 'Потягніть, щоб змінити розмір';

  @override
  String get drawWidth => 'Товщина';

  @override
  String get drawAlpha => 'Непрозорість';

  @override
  String get drawTail => 'Слід';

  @override
  String drawTailSeconds(String value) {
    return '$value с';
  }

  @override
  String get drawColor => 'Колір';

  @override
  String get drawColorCustom => 'Свій колір';

  @override
  String get drawTextEdit => 'Змінити текст';

  @override
  String get drawFontSans => 'Звичайний';

  @override
  String get drawFontRound => 'Округлий';

  @override
  String get drawFontSerif => 'Із зарубками';

  @override
  String get drawFontMono => 'Моноширинний';

  @override
  String get drawFontHand => 'Рукописний';

  @override
  String get drawFontPoster => 'Плакатний';

  @override
  String get drawTextBold => 'Жирний';

  @override
  String get drawTextSize => 'Розмір';

  @override
  String get drawPlateNone => 'Без підкладки';

  @override
  String get drawPlateDark => 'Темна підкладка';

  @override
  String get drawPlateLight => 'Світла підкладка';

  @override
  String get drawPlateColor => 'Підкладка кольору тексту';

  @override
  String get drawBackground => 'Колір і візерунок дошки';

  @override
  String get drawPattern => 'Візерунок';

  @override
  String get drawPatternNone => 'Без візерунка';

  @override
  String get drawPatternDots => 'Крапки';

  @override
  String get drawPatternGrid => 'Клітинка';

  @override
  String get drawPatternLines => 'Лінії';

  @override
  String get drawLook => 'Колір і товщина';

  @override
  String get drawImagePaste => 'Зображення з буфера обміну';

  @override
  String get drawSave => 'Зберегти малюнок';

  @override
  String get drawFade => 'Зникає саме';

  @override
  String get drawMoveHandle => 'Перемістити';

  @override
  String get drawSaveSnapshot => 'Знімок трансляції з малюнком';

  @override
  String get drawSaveBoard => 'Дошка з тлом';

  @override
  String get drawSaveOnly => 'Лише малюнок';

  @override
  String drawSaveToChat(String what) {
    return '$what — у чат дзвінка';
  }

  @override
  String drawSaveToFile(String what) {
    return '$what — у файл';
  }

  @override
  String drawSaved(String path) {
    return 'Малюнок збережено: $path';
  }

  @override
  String get drawSentToChat => 'Малюнок надіслано в чат';

  @override
  String get drawNothingToUndo => 'Більше немає чого скасовувати';

  @override
  String get drawCleared => 'Стерте повернуто';

  @override
  String get drawPerm => 'Хто може малювати на моєму екрані';

  @override
  String get drawPermAll => 'Усі';

  @override
  String get drawPermNone => 'Ніхто';

  @override
  String get drawPermSome => 'Лише вибрані';

  @override
  String get drawForbidden => 'Той, хто показує, вимкнув для вас малювання';

  @override
  String get callRecordCall => 'Записати дзвінок, запис надійде в чат';

  @override
  String get callRecordCallAsk => 'Записати дзвінок, усіх запитають про згоду';

  @override
  String get callRecordCallStop => 'Зупинити запис дзвінка';

  @override
  String callRecordStream(String name) {
    return 'Записати трансляцію: $name';
  }

  @override
  String get callRecordMine => 'Записати мій екран';

  @override
  String get callRecordStreamStop => 'Зупинити запис трансляції';

  @override
  String get callRecordNoStreams => 'Зараз ніхто не показує екран';

  @override
  String get callRecordingStream => 'Іде запис трансляції';

  @override
  String callRecordingStreamBy(String names) {
    return 'Записують трансляцію: $names';
  }

  @override
  String get callRecordSent => 'Запис дзвінка надіслано в чат';

  @override
  String get windowMinimize => 'Згорнути';

  @override
  String get windowMaximize => 'Розгорнути';

  @override
  String get settingMicCompress => 'Компресор';

  @override
  String get settingMicCompressDescription =>
      'Тихе робить гучнішим, а гучне тихішим: голос звучить рівно.';

  @override
  String get settingMicLimiter => 'Лімітер';

  @override
  String get settingMicLimiterDescription =>
      'Крик або удар по столу не оглушить інших.';

  @override
  String get settingCallSounds => 'Звуки дзвінка';

  @override
  String get settingCallSoundsDescription =>
      'Хтось увійшов або вийшов, клацання при вмиканні та вимиканні мікрофона.';

  @override
  String get settingNotifyMode => 'Про що сповіщати';

  @override
  String get notifyAll => 'Усі повідомлення';

  @override
  String get notifyPersonal => 'Лише особисті';

  @override
  String get notifyOff => 'Нічого';

  @override
  String get settingMessageSound => 'Звук повідомлення';

  @override
  String get settingMessageSoundDescription =>
      'М\'який сигнал, коли надходить нове повідомлення.';

  @override
  String get settingNoticeCards => 'Картки повідомлень у програмі';

  @override
  String get settingNoticeCardsDescription =>
      'Повідомлення з іншого чату з\'являється карткою вгорі праворуч.';

  @override
  String get penPanel => 'Малювання на екрані';

  @override
  String get penStart => 'Малювати на екрані (Ctrl+Shift+D)';

  @override
  String get penStop => 'Припинити малювання на екрані';

  @override
  String get penDone => 'Готово';

  @override
  String get callControlPanel => 'Керування екраном';

  @override
  String get controlMouse => 'Миша';

  @override
  String get controlKeyboard => 'Клавіатура';

  @override
  String get controlSystem => 'Системні вікна';

  @override
  String get controlSystemNote =>
      'Командний рядок, PowerShell, редактор реєстру, диспетчер завдань і сполучення з клавішею Win залишаться закритими. Їх можна відкрити окремо.';

  @override
  String controlSystemAsk(String name, String what) {
    return '$name просить відкрити: $what';
  }

  @override
  String get controlSystemWarning =>
      'Через системні вікна можна змінити чи видалити будь-що на вашому комп\'ютері. Дозволяйте, лише якщо довіряєте цій людині й бачите, що відбувається.';

  @override
  String get controlSystemOne => 'Лише це вікно';

  @override
  String get controlSystemAll => 'Усе до кінця керування';

  @override
  String get controlSystemIsClosed => 'Системні вікна закриті.';

  @override
  String get controlSystemIsOpen =>
      'Системні вікна відкриті до кінця керування.';

  @override
  String controlSystemOneOpen(String what) {
    return 'Відкрито одне вікно: $what.';
  }

  @override
  String controlClosed(String what) {
    return 'Закрито для керування: $what';
  }

  @override
  String get controlClosedAsk => 'Попросити доступ';

  @override
  String get controlClosedWaiting => 'Чекаємо на відповідь…';

  @override
  String controlClosedRefused(String what) {
    return 'Доступ не надано: $what';
  }

  @override
  String get systemCommandLine => 'Командний рядок';

  @override
  String get systemPowerShell => 'PowerShell';

  @override
  String get systemTerminal => 'Термінал';

  @override
  String get systemRegistry => 'Редактор реєстру';

  @override
  String get systemTaskManager => 'Диспетчер завдань';

  @override
  String get systemManagement => 'Керування комп\'ютером';

  @override
  String get systemRun => '«Виконати»';

  @override
  String get systemWinKey => 'сполучення з клавішею Win';

  @override
  String get controlEmergency => 'Екстрена зупинка: двічі Esc або Ctrl+Alt+Esc';

  @override
  String get settingsSectionConnection => 'З\'єднання';

  @override
  String get qualityExcellent => 'відмінне';

  @override
  String get qualityGood => 'добре';

  @override
  String get qualityPoor => 'погане';

  @override
  String get qualityLost => 'зв\'язок втрачено';

  @override
  String get qualityUnknown => 'поки невідомо';

  @override
  String get statVoice => 'Голос';

  @override
  String get statNoCall =>
      'Ви не в дзвінку. Увійдіть у голосовий канал, щоб побачити тут пінг і втрати.';

  @override
  String get statPing => 'Пінг';

  @override
  String get statQuality => 'Якість зв\'язку';

  @override
  String get statLoss => 'Втрати';

  @override
  String get statJitter => 'Джитер';

  @override
  String get statCodec => 'Кодек';

  @override
  String get statTraffic => 'Віддача / завантаження';

  @override
  String get statVideoOut => 'Ваше відео';

  @override
  String get statVideoIn => 'Вхідне відео';

  @override
  String get statChat => 'Чат';

  @override
  String get statState => 'Стан';

  @override
  String get statConnected => 'Підключено';

  @override
  String get statReconnecting => 'Повторне підключення…';

  @override
  String get statServer => 'Адреса сервера';

  @override
  String get statServerSection => 'Сервер (бачать лише адміни)';

  @override
  String get statLoading => 'Запитуємо сервер…';

  @override
  String get statUptime => 'Працює без перерви';

  @override
  String get statCpu => 'Навантаження процесора';

  @override
  String get statMemory => 'Пам\'ять';

  @override
  String get statMemoryApp => 'Займає месенджер';

  @override
  String get statDisk => 'Вільно на диску';

  @override
  String get statFiles => 'Файли в чатах';

  @override
  String get statOnline => 'У мережі / у дзвінках';

  @override
  String get statUsers => 'Користувачі / повідомлення';

  @override
  String get statOpen => 'Статистика з\'єднання';

  @override
  String statMs(int ms) {
    return '$ms мс';
  }

  @override
  String statFps(int n) {
    return '$n к/с';
  }

  @override
  String statPercent(String v) {
    return '$v%';
  }

  @override
  String statKbps(int up, int down) {
    return '$up / $down кбіт/с';
  }

  @override
  String statOf(String a, String b) {
    return '$a з $b';
  }

  @override
  String statUptimeValue(int d, int h, int m) {
    return '$d дн $h год $m хв';
  }

  @override
  String get codeTitle => 'Код шифрування';

  @override
  String get codeHintCall =>
      'Звірте ці емодзі з іншими голосом. Якщо в усіх однакові, розмову чуєте лише ви.';

  @override
  String get codeHintSecret =>
      'Звірте ці емодзі зі співрозмовником іншим способом. Якщо збігаються, чат читаєте лише ви двоє.';

  @override
  String get windowOpenMini => 'Мінівікно поверх усіх програм';

  @override
  String get callMutedByAdmin => 'Мікрофон вимкнув адмін';

  @override
  String get callMuteForAll => 'Вимкнути мікрофон для всіх';

  @override
  String get callUnmuteForAll => 'Увімкнути мікрофон';

  @override
  String get leaveCallTitle => 'Ви в дзвінку';

  @override
  String get leaveCallText => 'Зміна акаунта завершить дзвінок.';

  @override
  String get leaveCallStay => 'Залишитися';

  @override
  String get leaveCallGo => 'Вийти з дзвінка та змінити';

  @override
  String floatingSoundOnly(String name) {
    return '$name: лише звук';
  }

  @override
  String get floatingShow => 'Показати картинку';

  @override
  String get floatingHide => 'Сховати картинку, лише звук';

  @override
  String get floatingOpen => 'Відкрити дзвінок';

  @override
  String get callLogTitle => 'Дзвінок';

  @override
  String get callLogNoAnswer => 'Без відповіді';

  @override
  String get callLogMissed => 'Пропущений дзвінок';

  @override
  String get callLogOutgoing => 'Вихідний дзвінок';

  @override
  String get callLogIncoming => 'Вхідний дзвінок';

  @override
  String get callLogWithoutMe => 'Дзвінок без вас';

  @override
  String get callLogAgain => 'Подзвонити ще раз';

  @override
  String durationHours(int h, int m) {
    return '$h год $m хв';
  }

  @override
  String durationMinutes(int m, int s) {
    return '$m хв $s с';
  }

  @override
  String durationSeconds(int s) {
    return '$s с';
  }

  @override
  String get spellNone => 'Немає варіантів';

  @override
  String get spellLearn => 'Додати до словника';

  @override
  String get fieldCut => 'Вирізати';

  @override
  String get fieldPaste => 'Вставити';

  @override
  String get fieldSelectAll => 'Виділити все';

  @override
  String get sendSpoiler => 'Надіслати під спойлером';

  @override
  String get ttlCustom => 'Свій час…';

  @override
  String get ttlTitle => 'Зникоме повідомлення';

  @override
  String get ttlHours => 'Години';

  @override
  String get ttlMinutes => 'Хвилини';

  @override
  String get ttlSeconds => 'Секунди';

  @override
  String ttlHint(String ttl) {
    return 'Зникне через $ttl після відкриття';
  }

  @override
  String get ttlRange => 'Від 1 секунди до 23:59:59';

  @override
  String get ttlDone => 'Готово';

  @override
  String get scheduledSendNow => 'Надіслати зараз';

  @override
  String scheduledMore(int count) {
    return 'Ще $count';
  }

  @override
  String get dropHint => 'Відпустіть файли, щоб надіслати їх';

  @override
  String get attachSpoiler => 'Сховати під спойлер';

  @override
  String get attachSpoilerHint =>
      'Картинка або відео розмиті, доки на них не натиснуть';

  @override
  String get attachDisappearing => 'Зникоме повідомлення';

  @override
  String get attachDisappearingHint =>
      'Людина відкриває його натисканням, далі починається відлік';

  @override
  String get imageCopied => 'Картинку скопійовано';

  @override
  String get imageCopyFailed => 'Не вдалося скопіювати картинку';

  @override
  String get imageCopy => 'Скопіювати картинку';

  @override
  String get fileSaveAs => 'Зберегти в Завантаження';

  @override
  String get spoilerHint => 'Спойлер';

  @override
  String get videoSound => 'Звук';

  @override
  String get videoExpand => 'На весь екран';

  @override
  String get stickerMake => 'Зробити стікер';

  @override
  String get stickerCopy => 'Скопіювати стікер у свій набір';

  @override
  String get msgReaders => 'Прочитали';

  @override
  String msgReadAt(String when) {
    return 'Прочитано $when';
  }

  @override
  String get msgNotRead => 'Ще не прочитано';

  @override
  String get msgReactions => 'Реакції';

  @override
  String whenToday(String time) {
    return 'сьогодні о $time';
  }

  @override
  String get readersNone => 'Ще ніхто не прочитав';

  @override
  String msgOpenHidden(String ttl) {
    return 'Натисніть, щоб відкрити · зникне через $ttl';
  }

  @override
  String get msgForwardedHidden => 'Переслане повідомлення';

  @override
  String get draftLabel => 'Чернетка:';

  @override
  String get msgForwardSearch => 'Знайти чат';

  @override
  String get msgForwardHide => 'Приховати автора';

  @override
  String msgForwardSend(int count) {
    return 'Переслати: $count';
  }

  @override
  String get stickerToPack => 'Набір';

  @override
  String get stickerEmoji => 'Емодзі';

  @override
  String get stickerMakeTitle => 'Новий стікер';

  @override
  String get stickerPickFirst => 'Виберіть картинку';

  @override
  String get stickerBadImage => 'Картинку не вдалося прочитати';

  @override
  String get stickerPickImage => 'Вибрати картинку';

  @override
  String get stickerOutline => 'Білий контур';

  @override
  String get stickerOutlineHint => 'Найкраще для картинок із прозорим фоном';

  @override
  String get stickerNamePack => 'Назвіть новий набір';

  @override
  String get stickerTelegram => 'Набір із Telegram';

  @override
  String get stickerTelegramTitle => 'Стікери з Telegram';

  @override
  String get stickerTelegramHint =>
      'Вставте посилання на набір. Усі його стікери, і анімовані теж, стануть вашим набором.';

  @override
  String get stickerTelegramLink => 'Посилання на набір';

  @override
  String get stickerTelegramImport => 'Імпортувати';

  @override
  String get stickerRecent => 'Недавні';

  @override
  String get stickerRecentRemove => 'Прибрати з недавніх';

  @override
  String get stickerFavorites => 'Вибране';

  @override
  String get stickerFavoriteAdd => 'Додати до вибраного';

  @override
  String get stickerFavoriteRemove => 'Прибрати з вибраного';

  @override
  String get stickerFavoritesEmpty =>
      'Додайте стікери до вибраного через їхнє меню, і вони з’являться тут.';

  @override
  String stickerFavoritesFull(int max) {
    return 'У вибране вміщається $max стікерів. Приберіть зайві, щоб додати нові.';
  }

  @override
  String get stickerTelegramUpdate => 'Оновити з Telegram';

  @override
  String get stickerTelegramUpdated => 'Набір оновлено';

  @override
  String get stickerTelegramSame => 'У Telegram набір не змінювався';

  @override
  String get stickerAdd => 'Додати стікери';

  @override
  String get statusBusyFeminine => 'Зайнято';

  @override
  String contactRequestTitle(String name) {
    return 'Запит у контакти: $name';
  }

  @override
  String get contactRequestNote => 'Повідомлення до запиту';

  @override
  String get contactRequestNoteHint => 'Наприклад: привіт, це Анна з роботи';

  @override
  String contactRequestNoteLimit(int max) {
    return 'Необов\'язково, до $max символів';
  }

  @override
  String get contactRequestSend => 'Надіслати запит';

  @override
  String get contactAdded => 'Додано в контакти';

  @override
  String get contactWants => 'Хоче додати вас у контакти';

  @override
  String contactsBlockAsk(String name) {
    return '$name не зможе писати вам і дзвонити. Розблокувати можна в контактах.';
  }

  @override
  String get friendInviteTitle => 'Запрошення в контакти';

  @override
  String friendInviteAsk(String address) {
    return 'Додати $address у контакти?';
  }

  @override
  String get memberMakeAdmin => 'Зробити адміном';

  @override
  String get memberRemoveAdmin => 'Зняти права адміна';

  @override
  String get memberAllowInvite => 'Дозволити запрошувати';

  @override
  String get memberDenyInvite => 'Заборонити запрошувати';

  @override
  String get memberAllowChannels => 'Дозволити створювати канали';

  @override
  String get memberDenyChannels => 'Заборонити створювати канали';

  @override
  String get memberKickSpace => 'Вилучити із сервера';

  @override
  String get memberKickGroup => 'Вилучити з групи';

  @override
  String get memberKickTitle => 'Вилучити учасника';

  @override
  String memberKickAsk(String name, String room) {
    return 'Вилучити $name з «$room»?';
  }

  @override
  String get memberKick => 'Вилучити';

  @override
  String get roleInviter => 'може запрошувати';

  @override
  String get roleChannelMaker => 'може створювати канали';

  @override
  String get deletePasswordNeeded => 'Введіть пароль акаунта';

  @override
  String get deletePasswordWrong => 'Неправильний пароль';

  @override
  String get deletePassword => 'Пароль акаунта';

  @override
  String get deleteForbidden => 'Видалити може лише власник';

  @override
  String get deleteGroup => 'Видалити групу';

  @override
  String get deleteSpace => 'Видалити сервер';

  @override
  String get deleteChannel => 'Видалити канал';

  @override
  String get deleteChat => 'Видалити чат';

  @override
  String get deleteAction => 'Видалити';

  @override
  String deleteGroupAsk(String name) {
    return 'Група «$name» і всі її повідомлення зникнуть у всіх учасників. Це не можна скасувати.';
  }

  @override
  String deleteSpaceAsk(String name) {
    return 'Сервер «$name», усі його канали та повідомлення зникнуть у всіх учасників. Це не можна скасувати.';
  }

  @override
  String deleteChannelAsk(String name) {
    return 'Канал «$name» і його повідомлення зникнуть у всіх. Це не можна скасувати.';
  }

  @override
  String deleteChatAsk(String name) {
    return 'Видалити чат із $name? Він зникне з усіх ваших пристроїв.';
  }

  @override
  String deleteForBoth(String name) {
    return 'Також видалити для $name';
  }

  @override
  String groupLeaveAsk(String name) {
    return 'Вийти з групи «$name»? Повернутися можна, лише якщо вас додадуть знову.';
  }

  @override
  String roomDeletedBy(String who, String title) {
    return '$who: чат «$title» видалено';
  }

  @override
  String birthdayTodayHint(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '🎂 Сьогодні день народження святкують: $names!',
      one: '🎂 Сьогодні день народження святкує $names!',
    );
    return '$_temp0';
  }

  @override
  String get proposeTitle => 'Запропонувати учасника';

  @override
  String get proposeText =>
      'Ви не можете запрошувати на цей сервер. Виберіть, кого запропонувати, а власник або адмін вирішить.';

  @override
  String get proposeNobody => 'Усі ваші контакти вже на сервері';

  @override
  String get proposeAction => 'Запропонувати';

  @override
  String get proposeDone => 'Запропоновано';

  @override
  String get proposalsTitle => 'Запропоновані учасники';

  @override
  String proposalsCount(int count) {
    return 'Запропонованих учасників: $count';
  }

  @override
  String get proposalsNone => 'Пропозицій немає';

  @override
  String proposalBy(String name) {
    return 'Пропонує $name';
  }

  @override
  String spaceMenuProposals(int count) {
    return 'Меню сервера · пропозицій: $count';
  }

  @override
  String get channelAccess => 'Хто бачить канал';

  @override
  String channelAccessOf(String name) {
    return 'Хто бачить канал «$name»';
  }

  @override
  String get channelAccessHint =>
      'Канал бачать лише адміни й ті, кого ви позначите';

  @override
  String get channelAccessNobody =>
      'На сервері поки лише адміни, вони бачать усе';

  @override
  String get personCommonHidden =>
      'Ця людина приховує спільні групи та сервери';

  @override
  String get privacyHideCommon => 'Приховати спільні групи та сервери';

  @override
  String get privacyHideCommonDescription =>
      'Інші не побачать у вашому профілі, які у вас спільні групи';

  @override
  String get profileRealName => 'Ім\'я та прізвище';

  @override
  String get profileRealNameHint =>
      'За ними вас можна знайти в пошуку. У листуванні вони видні, лише якщо ввімкнути це нижче.';

  @override
  String get profileFirstName => 'Ім\'я';

  @override
  String get profileLastName => 'Прізвище';

  @override
  String get profileColor => 'Колір імені';

  @override
  String get profileColorHint =>
      'Цим кольором ваше ім\'я показується в групах і на серверах';

  @override
  String get profileColorPick => 'Вибрати колір';

  @override
  String get profileColorReset => 'Повернути звичайний колір';

  @override
  String get profileGender => 'Стать';

  @override
  String get profileGenderHint =>
      'Бачите лише ви. Деякі мови за нею вибирають закінчення слів.';

  @override
  String get profileGenderNone => 'Не вказано';

  @override
  String get profileGenderMale => 'Чоловіча';

  @override
  String get profileGenderFemale => 'Жіноча';

  @override
  String trayUnread(String app, int count) {
    return '$app — непрочитаних: $count';
  }

  @override
  String unreadCount(int count) {
    return 'Непрочитаних: $count';
  }

  @override
  String get fileReveal => 'Показати в папці';

  @override
  String p2pDone(String name) {
    return 'Файл «$name» завантажено';
  }

  @override
  String get mutedTitle => 'Чати без сповіщень';

  @override
  String get mutedEmpty => 'Сповіщення ввімкнено в усіх чатах.';

  @override
  String get mutedEnable => 'Увімкнути';

  @override
  String mutedChannel(String space, String channel) {
    return '$space — $channel';
  }

  @override
  String get storageDownloads => 'Завантаження';

  @override
  String get storageDownloadsHint =>
      'Сюди зберігаються файли та записи дзвінків';

  @override
  String get storageDownloadsOpen => 'Відкрити завантаження';

  @override
  String get storageFull =>
      'Місце на сервері скінчилося: нові файли не надсилатимуться, доки ви не видалите старі.';

  @override
  String get storageAlmostFull =>
      'Місце на сервері майже скінчилося. Видаліть непотрібне в «Моїх файлах».';

  @override
  String get storagePlaceAll => 'Усюди';

  @override
  String get storagePlaceOther => 'Стікери, аватарки та інше';

  @override
  String get storagePlaceGone => 'Чат, якого більше немає';

  @override
  String storagePlaceSize(String name, String size) {
    return '$name — $size';
  }

  @override
  String get storageFilterAll => 'Усі';

  @override
  String get storageFilterMedia => 'Медіа';

  @override
  String get storageFilterFiles => 'Файли';

  @override
  String get storageOrderOldest => 'Спочатку старі';

  @override
  String get storageNothing => 'За цим відбором нічого немає.';

  @override
  String storageSelectAll(int count) {
    return 'Вибрати всі ($count)';
  }

  @override
  String get roomStorage => 'Мої файли в цьому чаті';

  @override
  String get logTitle => 'Журнал програми';

  @override
  String get logHint =>
      'Запуск, зв’язок, дзвінки, помилки. Тексту повідомлень у ньому немає, адреси приховано. Надсилається лише разом із вашим зверненням.';

  @override
  String get logOpen => 'Показати журнал';

  @override
  String storageAge(String age) {
    String _temp0 = intl.Intl.selectLogic(age, {
      'week': 'Старші за тиждень',
      'month': 'Старші за місяць',
      'quarter': 'Старші за три місяці',
      'year': 'Старші за рік',
      'other': 'За весь час',
    });
    return '$_temp0';
  }

  @override
  String get themeGroupSidebar => 'Список чатів ліворуч';

  @override
  String get themeGroupPanel => 'Нижня панель: профіль і дзвінок';

  @override
  String get themeGroupBubbles => 'Бульбашки повідомлень';

  @override
  String get themeGroupComposer => 'Поле введення';

  @override
  String get themeGroupMembers => 'Учасники праворуч';

  @override
  String get themeGroupMenu => 'Меню';

  @override
  String get themeGroupWindow => 'Вікна й налаштування';

  @override
  String get themeGroupPalette => 'Спільна палітра';

  @override
  String get themeGroupPaletteHint =>
      'Ці кольори змінюють багато місць одразу. Щоб змінити щось одне, шукайте його в групах вище.';

  @override
  String get themeElSidebar => 'Фон списку чатів';

  @override
  String get themeElSearch => 'Поле пошуку';

  @override
  String get themeElPanel => 'Фон панелей';

  @override
  String get themeElComposer => 'Фон поля введення';

  @override
  String get themeElMembers => 'Фон панелі учасників';

  @override
  String get themeElMenu => 'Фон меню';

  @override
  String get themeElWindow => 'Фон вікон';

  @override
  String get themeElRowHover => 'Чат під курсором';

  @override
  String get themeElRowActive => 'Вибраний чат';

  @override
  String get themeEditorDone => 'Готово';

  @override
  String get themeEditorHint =>
      'Це вікно можна пересувати й згортати. Програма поруч змінюється одразу, а місце, яке фарбує група, обводиться.';

  @override
  String get toolExpand => 'Розгорнути';

  @override
  String get toolCollapse => 'Згорнути';

  @override
  String get toolCancel => 'Закрити без збереження';

  @override
  String get previewButton => 'Кнопка';

  @override
  String get previewLink => 'Посилання';

  @override
  String get previewChatSelected => 'Вибраний чат';

  @override
  String get previewChatHover => 'Чат під курсором';

  @override
  String get previewChat => 'Звичайний чат';

  @override
  String get previewHello => 'Привіт!';

  @override
  String get previewMyName => 'Моє ім\'я';

  @override
  String get previewName => 'Анна';

  @override
  String get previewMessage => 'Звичайне повідомлення';

  @override
  String get previewTheirs => 'Чуже повідомлення';

  @override
  String get previewTyped => 'Набраний текст';

  @override
  String get previewHint => 'Підказка в порожньому полі';

  @override
  String get previewSend => 'Надіслати';

  @override
  String get previewMenuItem => 'Відповісти';

  @override
  String get previewMenuHover => 'Копіювати';

  @override
  String get previewWindowTitle => 'Заголовок вікна';

  @override
  String get previewWindowText => 'Текст у вікні';

  @override
  String get previewField => 'Поле введення';

  @override
  String get previewMineBubble => 'Моє повідомлення';

  @override
  String get msgUnselect => 'Зняти вибір';

  @override
  String get msgSelectCancel => 'Скасувати вибір';

  @override
  String get penMouse => 'Звичайна миша, без малювання (Esc)';

  @override
  String get adminTitle => 'Керування сервером';

  @override
  String get adminOverview => 'Навантаження';

  @override
  String get adminSettings => 'Налаштування';

  @override
  String get adminUsers => 'Люди';

  @override
  String get adminServers => 'Сервери';

  @override
  String get adminSettingsHint =>
      'Після збереження сервер перезапуститься, зв\'язок зникне на кілька секунд. Домен, HTTPS і дзвінки змінюються через встановлення.';

  @override
  String get adminSave => 'Зберегти';

  @override
  String get adminSaved => 'Налаштування збережено';

  @override
  String adminRejected(String reason) {
    return 'Сервер не прийняв налаштування: $reason';
  }

  @override
  String get adminSecretSet => 'Задано. Введіть нове значення, щоб замінити';

  @override
  String get adminUserSearch => 'Пошук за іменем';

  @override
  String get adminIsAdmin => 'адмін';

  @override
  String get adminBlocked => 'вхід закрито';

  @override
  String adminRegistered(String date) {
    return 'з $date';
  }

  @override
  String get adminGiveRights => 'Зробити адміном сервера';

  @override
  String get adminRemoveRights => 'Зняти права адміна';

  @override
  String get adminBlock => 'Закрити вхід';

  @override
  String get adminUnblock => 'Відкрити вхід';

  @override
  String adminBlockTitle(String name) {
    return 'Закрити вхід для $name?';
  }

  @override
  String get adminBlockText =>
      'На всіх пристроях цієї людини відбудеться вихід, увійти не вийде, доки ви не відкриєте вхід знову. Чати залишаться.';

  @override
  String get adminServersHint =>
      'Сервери дізнаються один про одного самі. Надійним вони віддають на зберігання зашифровані копії акаунтів. Якщо у вас кілька серверів, позначте їх довіреними на кожному.';

  @override
  String get adminBackedUp => 'Людей із резервною копією';

  @override
  String get adminMirrorsHere => 'Копій, що зберігаються тут для інших';

  @override
  String get adminServerDomain => 'Домен іншого сервера';

  @override
  String get adminServerAdd => 'Познайомити';

  @override
  String adminServerAdded(String domain) {
    return 'Сервер $domain додано';
  }

  @override
  String get adminServersEmpty => 'Інших серверів поки не знаємо';

  @override
  String get adminServerUp => 'у мережі';

  @override
  String adminServerDown(String time) {
    return 'мовчить з $time';
  }

  @override
  String get adminServerOpen => 'відкрита реєстрація';

  @override
  String get adminServerMirrors => 'зберігає копії';

  @override
  String get adminServerTelegram => 'допомагає зі стікерами';

  @override
  String get adminServerTrusted => 'довірений';

  @override
  String get adminServerTrust => 'Довіряти';

  @override
  String get adminServerUntrust => 'Не довіряти';

  @override
  String get adminServerTrustNew => 'Це мій сервер, довіряти йому';

  @override
  String adminServerTrustDone(String domain) {
    return '$domain тепер довірений. Позначте й там цей сервер: довіра діє в один бік.';
  }

  @override
  String adminServerUntrustDone(String domain) {
    return '$domain більше не довірений';
  }

  @override
  String get backupServerSearching =>
      'Підхожого сервера ще немає, копія не зберігається';

  @override
  String get backupServerAuto => 'Вибирати автоматично';

  @override
  String get backupServerAutoOn => 'Резервний сервер буде вибрано автоматично';

  @override
  String outageNoBackup(String since) {
    return 'Сервер мовчить з $since. Резервного сервера в акаунта немає. Історія доступна, нові повідомлення надійдуть, коли сервер повернеться.';
  }

  @override
  String outageReady(String since, String server) {
    return 'Сервер мовчить з $since. Можна продовжити на резервному сервері $server.';
  }

  @override
  String outageBackupSilent(String since, String server) {
    return 'Сервер мовчить з $since, і резервний $server теж. Перевірте свою мережу.';
  }

  @override
  String get outageMove => 'Переїхати на резервний';

  @override
  String get outageMoveTitle => 'Переїзд на резервний сервер';

  @override
  String outageMoveHelp(String server) {
    return 'Акаунт продовжиться на $server. Контакти самі дізнаються нову адресу, а попередні чати залишаться на цьому пристрої для читання. Введіть поточний пароль.';
  }

  @override
  String get outageNoCopy => 'На цьому сервері немає копії акаунта';

  @override
  String get chatArchived =>
      'Чати з попереднього сервера. Їх можна лише читати.';

  @override
  String get setName => 'Назва сервера';

  @override
  String get setNameHelp => 'Її бачать користувачі.';

  @override
  String get setRegistration => 'Реєстрація';

  @override
  String get setRegistrationHelp => 'Хто може створити акаунт на сервері.';

  @override
  String get setInvite => 'Код сервера';

  @override
  String get setInviteHelp =>
      'За ним реєструється перший акаунт. Решта приходять за одноразовими запрошеннями.';

  @override
  String get setFileMax => 'Найбільший файл, МБ';

  @override
  String get setFileMaxHelp => 'Більші файли передаються напряму між людьми.';

  @override
  String get setFileQuota => 'Місце на людину, МБ';

  @override
  String get setFileQuotaHelp =>
      'Скільки файлів загалом може завантажити одна людина. 0 — без ліміту.';

  @override
  String get setDiskReserve => 'Запас місця на диску, МБ';

  @override
  String get setDiskReserveHelp =>
      'Коли вільного місця лишається менше, нові файли не приймаються, а повідомлення працюють далі. 0 — без запасу.';

  @override
  String get setStun => 'Сервери STUN';

  @override
  String get setStunHelp =>
      'Допомагають передавати файли напряму, host:port через кому. Порожньо — лише локальна мережа.';

  @override
  String get setAdmins => 'Адміни сервера';

  @override
  String get setAdminsHelp =>
      'Імена через кому. Порожньо — перший зареєстрований.';

  @override
  String get setTelegramToken => 'Токен бота Telegram';

  @override
  String get setTelegramTokenHelp =>
      'Дозволяє імпортувати набори стікерів за посиланням. Токен дає @BotFather.';

  @override
  String get setTelegramProxy => 'Проксі для Telegram';

  @override
  String get setTelegramProxyHelp =>
      'Якщо Telegram недоступний із сервера: socks5h://host:port або http://host:port.';

  @override
  String get setTelegramShare => 'Стікери для інших серверів';

  @override
  String get setTelegramShareHelp =>
      'Завантажувати набори Telegram для серверів, які не мають до нього доступу.';

  @override
  String get setSeeds => 'Перші відомі сервери';

  @override
  String get setSeedsHelp =>
      'Через них сервер дізнається про решту. Домени через кому.';

  @override
  String get setFederation => 'Зв\'язок з іншими серверами';

  @override
  String get setFederationHelp =>
      'Без нього люди спілкуються лише всередині цього сервера.';

  @override
  String get setFederationDeny => 'Заборонені сервери';

  @override
  String get setFederationDenyHelp => 'Домени через кому.';

  @override
  String get setFederationAllow => 'Лише ці сервери';

  @override
  String get setFederationAllowHelp =>
      'Якщо не порожньо, зв\'язок є лише з ними. Домени через кому.';

  @override
  String get setTrusted => 'Довірені сервери';

  @override
  String get setTrustedHelp =>
      'Інші ваші сервери. Між довіреними немає обмежень на кількість запитів, копії акаунтів зберігаються насамперед на них, і вони діляться стікерами з Telegram. На них теж вкажіть цей сервер. Домени через кому.';

  @override
  String get setFederationPeers => 'Показувати відомі сервери';

  @override
  String get setFederationPeersHelp =>
      'Допомагає іншим серверам і новим людям знайти мережу.';

  @override
  String get setMirrors => 'Зберігати копії чужих акаунтів';

  @override
  String get setMirrorsHelp =>
      'Сервер стає резервним для людей з інших серверів. Копії зашифровані.';

  @override
  String get setRelay => 'Релей для домашніх комп\'ютерів';

  @override
  String get setRelayHelp =>
      'Відкриває в інтернет сервери, що працюють на домашніх ПК.';

  @override
  String get setRelayDomain => 'Домен релея';

  @override
  String get setRelayDomainHelp => 'Порожньо — домен сервера.';

  @override
  String get setRelayMax => 'Серверів через релей';

  @override
  String get setRelayMaxHelp =>
      'Скільки домашніх серверів можуть працювати одночасно.';

  @override
  String get setDirectory => 'Список відкритих серверів';

  @override
  String get setDirectoryHelp =>
      'Публікувати підписаний список серверів із відкритою реєстрацією.';

  @override
  String get setReportsTo => 'Кому надходять звернення';

  @override
  String get setReportsToHelp =>
      'Ім\'я на цьому сервері або адреса ім\'я@домен. Написати цій людині зможе кожен, а прочитати звернення зможе лише вона. Порожньо — звернення можна тільки зберегти у файл.';

  @override
  String get setCallMbit => 'Канал для дзвінків, Мбіт/с';

  @override
  String get setCallMbitHelp =>
      'Трансляції через сервер ділять його між собою і знижують якість раніше, ніж він заповниться. 0 — без обмеження.';

  @override
  String get setExtensions => 'Каталог розширень';

  @override
  String get setExtensionsHelp =>
      'Люди публікують тут свої розширення для всіх.';

  @override
  String get languageTitle => 'Мова';

  @override
  String get languageSystem => 'Як у системі';

  @override
  String get languagePick => 'Виберіть мову';

  @override
  String get serversImageHelper =>
      'Залиште порожнім, щоб запустити готовий сервер';

  @override
  String get languageName => 'Українська';

  @override
  String get languageContinue => 'Продовжити';

  @override
  String get decimalPoint => ',';

  @override
  String get monthsShort => 'січ,лют,бер,кві,тра,чер,лип,сер,вер,жов,лис,гру';

  @override
  String dateShort(int day, int month, String dd, String mm, String name) {
    return '$dd.$mm';
  }

  @override
  String dateShortYear(
    int day,
    int month,
    String dd,
    String mm,
    String name,
    int year,
  ) {
    return '$dd.$mm.$year';
  }

  @override
  String quoted(String text) {
    return '«$text»';
  }

  @override
  String get inviteOnceText =>
      'Кожне посилання — для однієї людини: вона зареєструється за ним і одразу з\'явиться у ваших контактах. Запрошувати інших ваші гості не зможуть.';

  @override
  String get inviteOnceAdminText =>
      'Кожне посилання — для однієї людини: вона зареєструється за ним і одразу з\'явиться у ваших контактах. Ваші гості теж зможуть запрошувати одноразовими посиланнями, а їхні гості вже ні.';

  @override
  String get inviteOnceCreate => 'Створити одноразове посилання';

  @override
  String get inviteOnceUnused => 'Ще не використані';

  @override
  String get inviteOnceDelete => 'Скасувати посилання';

  @override
  String get inviteOnceLimit =>
      'Забагато невикористаних посилань. Скасуйте зайві';

  @override
  String get inviteContactText =>
      'Посилання додасть вас одне до одного, якщо у друга вже є акаунт. Нових людей на цей сервер запрошують лише адміністратор і ті, кого запросив він сам.';

  @override
  String updateTitle(String version) {
    return 'Доступна версія $version';
  }

  @override
  String updateText(String version) {
    return 'Зараз встановлено $version. Оновлення триватиме менше хвилини, програма перезапуститься сама.';
  }

  @override
  String get updateCall => 'Зараз триває дзвінок — він перерветься.';

  @override
  String get updateLater => 'Запустити цю версію';

  @override
  String get updateNow => 'Оновити';

  @override
  String updateDownloading(int percent) {
    return 'Завантаження: $percent %';
  }

  @override
  String updateBar(String version) {
    return 'Доступна нова версія $version';
  }

  @override
  String get updateCheck => 'Перевірити оновлення';

  @override
  String get updateChecking => 'Перевіряємо оновлення…';

  @override
  String get updateLatest => 'У вас остання версія';

  @override
  String updateVersion(String version) {
    return 'Версія $version';
  }

  @override
  String get updateFailed =>
      'Не вдалося оновити. Спробуйте ще раз або завантажте нову версію із сайту й розпакуйте поверх цієї.';

  @override
  String get updateOpenPage => 'Відкрити сайт';

  @override
  String get pickTitle => 'Коли надіслати';

  @override
  String get pickTime => 'Час';

  @override
  String get pickTimeWrong => 'Наприклад, 18:30';

  @override
  String get settingHighPassSlope => 'Крутизна зрізу';

  @override
  String hertz(String value) {
    return '$value Гц';
  }

  @override
  String milliseconds(String value) {
    return '$value мс';
  }

  @override
  String get settingMicEq => 'Еквалайзер';

  @override
  String get settingMicEqDescription =>
      'Показує, які частоти зараз ловить мікрофон, і дає змогу приглушити зайві.';

  @override
  String get micEqSound => 'Мікрофон';

  @override
  String get micEqResult => 'Що чують інші';

  @override
  String get micEqNoise => 'Постійний шум';

  @override
  String get micEqHint =>
      'Натисніть на графік, щоб поставити точку, і тягніть її: вниз — частота тихіша, вгору — гучніша. Коліщатко миші над точкою змінює ширину, подвійне клацання прибирає точку.';

  @override
  String get micEqWidth => 'Ширина';

  @override
  String get micEqRemove => 'Прибрати точку';

  @override
  String get micEqClear => 'Прибрати всі точки';

  @override
  String get addressCopied => 'Адресу скопійовано';

  @override
  String get profilePhoto => 'Фото профілю';

  @override
  String get profileNickname => 'Нікнейм';

  @override
  String get profileNicknameEmoji => 'Додати смайлик';

  @override
  String get profileShowRealName => 'Показувати ім\'я та прізвище';

  @override
  String get profileShowRealNameHint =>
      'Їх побачать усі: у чатах, групах і пошуку.';

  @override
  String get profileNameLook => 'Вигляд імені';

  @override
  String get profileNamePreview => 'Інші бачать';

  @override
  String get settingsSectionHotkeys => 'Гарячі клавіші';

  @override
  String get hotkeysNote =>
      'Звичайна літера чи цифра не спрацьовує, поки ви друкуєте.';

  @override
  String get hotkeysShareNote =>
      'Сполучення з Ctrl або Alt і клавіші F1–F12 працюють і поверх інших програм: голос і трансляція під час дзвінка, малювання, поки ви показуєте екран, системні завжди.';

  @override
  String get hotkeyNone => 'Не призначено';

  @override
  String get hotkeyPress => 'Натисніть клавішу…';

  @override
  String get hotkeyRemove => 'Прибрати клавішу';

  @override
  String get hotkeyHold => 'Поки затиснута';

  @override
  String get hotkeyToggle => 'Перемикання';

  @override
  String get hotkeysModeNote =>
      'Клавіша або працює, поки ви її тримаєте, або перемикає. Поки затиснуто клавішу мікрофона, він працює навпаки: вимкнений увімкнено, доки ви не відпустите.';

  @override
  String get stickerSend => 'Надіслати';

  @override
  String get peopleAdd => 'Додати людей';

  @override
  String get peopleAdded => 'Додано';

  @override
  String get peopleAllInside => 'Усі ваші контакти вже тут';

  @override
  String get peopleNoContacts => 'У вас поки немає контактів';

  @override
  String get peopleFromContacts => 'З контактів';

  @override
  String get peopleByLink => 'За посиланням';

  @override
  String get accountDeletedName => 'Видалений акаунт';

  @override
  String get chatPeerDeleted =>
      'Цей акаунт видалено. Листування можна лише читати.';

  @override
  String get accountDelete => 'Видалити акаунт';

  @override
  String get accountDeleteHint =>
      'Назавжди та на всіх пристроях. Повернути його буде неможливо.';

  @override
  String accountDeleteText(String address) {
    return 'Профіль, контакти, налаштування, ключі та «Збережене» зітруться, а ім’я $address більше ніхто не зможе зайняти.\n\nУ людей залишаться чати з вами, але писати туди буде не можна. Ваші групи та сервери перейдуть старшому адміну, а якщо його немає, найдавнішому учаснику; ті, де більше нікого немає, видаляться.';
  }

  @override
  String get accountDeleteErase =>
      'Стерти також усі мої повідомлення та файли в усіх';

  @override
  String get accountDeleteEraseHint =>
      'Інакше вони залишаться з підписом «Видалений акаунт». Вимкнені зараз сервери зроблять це, коли увімкнуться. Те, що люди зберегли собі на комп’ютер, залишиться.';

  @override
  String get accountDeleteOld =>
      'Сервер застарий і цього не вміє. Спочатку оновіть його.';

  @override
  String get callToGrid => 'Згорнути до інших';

  @override
  String get callSideBySide => 'Показати поруч';

  @override
  String get callStripHide => 'Сховати інших';

  @override
  String get callStripShow => 'Показати інших';

  @override
  String get spaceInviteTitle => 'Запрошення на сервер';

  @override
  String get spaceInviteOpen => 'Відкрити сервер';

  @override
  String get spaceInviteSent => 'Запрошення надіслано';

  @override
  String proposalForward(String name) {
    return 'Ви не знайомі з цією людиною, тому запрошення отримує $name і може його переслати';
  }

  @override
  String get msgSelectText => 'Виділити текст';

  @override
  String get attachMedia => 'Фото або відео';

  @override
  String get attachFile => 'Файл';

  @override
  String get callChannel => 'Поточний дзвінок';

  @override
  String get voiceRecord => 'Записати голосове повідомлення';

  @override
  String get voiceNoMicrophone =>
      'Мікрофон не працює. Перевірте, що він підключений і що система дозволяє програмам ним користуватися.';

  @override
  String get voiceTextShow => 'У текст';

  @override
  String get voiceTextHide => 'Сховати';

  @override
  String get voiceTextReading => 'Розшифровую…';

  @override
  String get voiceTextNone => '(Мовлення не розпізнано)';

  @override
  String speechDownloading(String done, String size) {
    return 'Завантажую розпізнавання мовлення, $done із $size';
  }

  @override
  String get speechDownloadFailed =>
      'Не вдалося завантажити розпізнавання мовлення. Перевірте інтернет і спробуйте ще раз.';

  @override
  String get settingsSectionVoiceMessages => 'Голосові повідомлення';

  @override
  String get settingShowVoiceText => 'Одразу показувати текст';

  @override
  String get settingShowVoiceTextDescription =>
      'Голосові повідомлення розшифровуються, коли ви відкриваєте чат.';

  @override
  String get speechTitle => 'Розпізнавання мовлення';

  @override
  String speechHere(String size) {
    return 'Завантажено, $size.';
  }

  @override
  String speechLater(String size) {
    return 'Ще не завантажено. Завантажиться само при першому «У текст», $size.';
  }

  @override
  String get speechNote =>
      'Текст створюється просто на вашому пристрої: запис нікуди не надсилається, і співрозмовник не бачить, що ви його розшифрували. Мови: російська, українська й англійська.';

  @override
  String get videoNote => 'Відеоповідомлення';

  @override
  String get videoNoteRecord => 'Записати відеоповідомлення';

  @override
  String get videoNoteStart => 'Почати запис';

  @override
  String get videoNoteStop => 'Зупинити';

  @override
  String get videoNoteAgain => 'Записати знову';

  @override
  String videoNoteUpTo(String time) {
    return 'до $time';
  }

  @override
  String get videoNoteIdle => 'Запис ще не йде';

  @override
  String get videoNoteGoing => 'Йде запис';

  @override
  String get videoNoteCheck => 'Перегляньте перед надсиланням';

  @override
  String get videoNoteFailed =>
      'Не вдалося записати відео. Перевірте камеру та мікрофон.';

  @override
  String get sharedVoice => 'Голосові';

  @override
  String get voiceMessage => 'Голосове повідомлення';

  @override
  String get voiceHold =>
      'Утримуйте, щоб записати, потім прослухайте й надішліть';

  @override
  String get voiceSlide => 'Ліворуч: скасувати';

  @override
  String get voiceDenied => 'Дозвольте мікрофон у налаштуваннях телефона';

  @override
  String get attachCamera => 'Камера';

  @override
  String get settingStayConnected => 'Залишатися на зв\'язку, коли закрито';

  @override
  String get settingStayConnectedDescription =>
      'Повідомлення та дзвінки надходять, навіть якщо Koksha закрита. У шторці висить тихий рядок про це, батарея витрачається трохи швидше.';

  @override
  String get connectionActive => 'Koksha на зв\'язку';

  @override
  String get connectionChannel => 'Зв\'язок';

  @override
  String get ringChannel => 'Вхідні дзвінки';

  @override
  String get micCalWeak =>
      'Мікрофон дуже тихий. Koksha зробить його гучнішим, але звук буде чистішим, якщо збільшити рівень у налаштуваннях системи або на звуковій карті.';

  @override
  String get micCalOverload =>
      'Мікрофон занадто гучний, звук перевантажується. Зменште рівень у налаштуваннях системи або на звуковій карті й пройдіть калібрування ще раз.';

  @override
  String get chatSearch => 'Пошук у цьому чаті';

  @override
  String get chatSearchOlder => 'Старіше';

  @override
  String get chatSearchNewer => 'Новіше';

  @override
  String get chatSearchList => 'Усі результати';

  @override
  String get chatSearchFromAnyone => 'Від будь-кого';

  @override
  String chatSearchFrom(String name) {
    return 'Від: $name';
  }

  @override
  String get chatSearchSender => 'Чиї повідомлення шукати';

  @override
  String get chatSearchAnyone => 'Будь-хто';

  @override
  String get chatSearchAnyDate => 'Будь-яка дата';

  @override
  String get chatSearchDates => 'За які дні шукати';

  @override
  String get chatSearchDatesHint =>
      'Натисніть один день або перший і останній.';

  @override
  String get chatSearchFailed => 'Не вдалося переглянути старіші повідомлення.';

  @override
  String chatSearchCount(int index, String count) {
    return '$index з $count';
  }

  @override
  String get chatMedia => 'Медіа та файли';

  @override
  String get chatMediaTitle => 'Медіа, файли та посилання';

  @override
  String updateTextPhone(String version, String size) {
    return 'Зараз встановлено $version. Завантажиться $size, потім Android запропонує встановити.';
  }

  @override
  String get updateFailedPhone =>
      'Не вдалося оновити. Спробуйте ще раз або завантажте нову версію із сайту.';

  @override
  String get settingsAdvanced => 'Розширені налаштування';

  @override
  String get settingMicDeessDescription =>
      'Приглушує свистячі, що ріжуть слух, решту голосу не змінює.';

  @override
  String get micSampleRecord => 'Записати зразок';

  @override
  String get micSampleAgain => 'Записати зразок знову';

  @override
  String get micSampleRecording =>
      'Говоріть 10 секунд, як у дзвінку: спочатку звичайним голосом, потім фразу пошепки й фразу голосно.';

  @override
  String get micSampleBroken =>
      'Зразок не вдалося відтворити. Запишіть його знову.';

  @override
  String get micPresetStop => 'Зупинити';

  @override
  String get micPresetNatural => 'Природний';

  @override
  String get micPresetEven => 'Рівний';

  @override
  String get micPresetStudio => 'Як у ведучого';

  @override
  String get micPresetNoisy => 'Гучна кімната';

  @override
  String get startFailed => 'Koksha не змогла запуститися';

  @override
  String startFailedText(String file) {
    return 'Встановіть останню версію поверх цієї: акаунт і листування залишаться. Якщо не допоможе, причину записано в журналі: $file';
  }

  @override
  String get rackModuleOn => 'Увімкнути';

  @override
  String get rackModuleOff => 'Вимкнути';

  @override
  String get rackPreset => 'Пресет';

  @override
  String get rackPresetChanged => 'Змінено вручну';

  @override
  String get rackPresetClean => 'З чистого аркуша';

  @override
  String get rackPresetSave => 'Зберегти як пресет';

  @override
  String get rackPresetName => 'Назва пресета';

  @override
  String get rackPresetDelete => 'Видалити пресет';

  @override
  String get rackSave => 'Зберегти';

  @override
  String get rackCompare => 'Порівняти два варіанти';

  @override
  String get rackSamplePlay => 'Відтворити мій зразок';

  @override
  String get rackSampleNote =>
      'Зразок звучить із поточною обробкою, тож кожну зміну чути одразу. Зберігається лише на цьому комп’ютері.';

  @override
  String get rackInput => 'Вхід';

  @override
  String get rackOutput => 'Вихід';

  @override
  String rackDelay(String value) {
    return 'Обробка додає затримку $value.';
  }

  @override
  String get rackGate => 'Гейт';

  @override
  String get rackGateNote =>
      'Тихіше за поріг (позначка на смужці гучності вище) мікрофон приглушується.';

  @override
  String get rackDeesser => 'Де-есер';

  @override
  String get rackThreshold => 'Поріг';

  @override
  String get rackReduce => 'Послаблення';

  @override
  String get rackSilence => 'тиша';

  @override
  String get rackHold => 'Утримання';

  @override
  String get rackAttack => 'Атака';

  @override
  String get rackRelease => 'Спад';

  @override
  String get rackRatio => 'Ступінь';

  @override
  String get rackKnee => 'Коліно';

  @override
  String get rackMakeup => 'Підйом';

  @override
  String get rackCeiling => 'Стеля';

  @override
  String get rackFrequency => 'Частота';

  @override
  String get extTitle => 'Розширення';

  @override
  String get extHint =>
      'Невеликі програми, що змінюють вигляд і поведінку Koksha. Кожна працює окремо й може лише те, що ви їй дозволили.';

  @override
  String get extOfficial => 'Офіційні';

  @override
  String get extOwn => 'Власні';

  @override
  String get extPublic => 'Користувацькі';

  @override
  String get extOwnEmpty =>
      'Тут з\'являться розширення з ваших файлів. Їх бачите лише ви.';

  @override
  String get extFromFile => 'Встановити з файлу';

  @override
  String get extGuide => 'Інструкція, як зробити своє';

  @override
  String get extHeld =>
      'Минулий запуск програми не вдався, тому розширення зупинено.';

  @override
  String get extHeldRelease => 'Увімкнути знову';

  @override
  String extAsk(String name) {
    return 'Дозволити «$name»?';
  }

  @override
  String get extAllow => 'Дозволити';

  @override
  String get extPermLook =>
      'Змінювати кольори, шрифт і тло, показувати ефекти поверх програми';

  @override
  String get extPermVoice =>
      'Змінювати, звідки чути ваш голос у дзвінках. Сам звук розширення не отримує';

  @override
  String get extPermControl =>
      'Змінювати вигляд і якість віддаленого керування та отримувати його числа: затримку, розмір, швидкість. Почати керування, натискати щось і бачити картинку воно не може';

  @override
  String get extPermAction =>
      'Отримувати повідомлення, у меню якого ви натиснули його пункт';

  @override
  String get extPermRead => 'Читати нові повідомлення в чатах, які ви оберете';

  @override
  String get extPermReact => 'Ставити реакції від вашого імені в обраних чатах';

  @override
  String get extPermSend =>
      'Надсилати повідомлення від вашого імені в обраних чатах';

  @override
  String extPermHosts(String hosts) {
    return 'Звертатися до сайтів: $hosts';
  }

  @override
  String get extPermNone =>
      'Нічого особливого: лише власні вікна й налаштування';

  @override
  String get extPermLeak =>
      'Воно читає чати й ходить в інтернет, тому текст обраних чатів може потрапити на ці сайти. Обирайте чати обережно.';

  @override
  String get extPermNever =>
      'Паролі, ключі, файли, список чатів і секретні чати розширення не отримують ніколи.';

  @override
  String extProblem(String text) {
    return 'Вимкнулося саме: $text';
  }

  @override
  String get extWantsMore =>
      'Новій версії потрібні інші права. Увімкніть її, щоб побачити які.';

  @override
  String get extNoChats => 'Оберіть чати, у яких воно працює';

  @override
  String get extOptions => 'Докладніше';

  @override
  String get extBack => 'Усі розширення';

  @override
  String get extChats => 'У яких чатах працює';

  @override
  String get extAllChats => 'В усіх чатах';

  @override
  String get extChooseChats => 'Обрати чати';

  @override
  String extChatsCount(int count) {
    return 'Обрано: $count';
  }

  @override
  String get extRights => 'Права';

  @override
  String get extJournal => 'Що робило розширення';

  @override
  String get extJournalEmpty => 'Поки нічого';

  @override
  String extJournalFetch(String text) {
    return 'Запит до $text';
  }

  @override
  String extJournalSend(String text) {
    return 'Повідомлення в чат: $text';
  }

  @override
  String extJournalReact(String text) {
    return 'Реакція $text';
  }

  @override
  String extJournalError(String text) {
    return 'Помилка: $text';
  }

  @override
  String get extRemove => 'Видалити';

  @override
  String extRemoveAsk(String name) {
    return 'Видалити «$name» разом з усім, що воно зберегло?';
  }

  @override
  String extVersion(String version) {
    return 'Версія $version';
  }

  @override
  String extWindowOf(String name) {
    return 'Вікно розширення «$name».';
  }

  @override
  String get extWindowSecrets => 'Не вводьте сюди паролі.';

  @override
  String extVia(String name) {
    return 'через «$name»';
  }

  @override
  String get extActionRefused => 'Це повідомлення розширенням не передається';

  @override
  String get extAnyone => 'Будь-хто';

  @override
  String get extNoteClose => 'Сховати';

  @override
  String errorExtension(String message) {
    return 'Розширення не спрацювало: $message';
  }

  @override
  String get extGuideSaved =>
      'Інструкцію збережено. Передайте файл Claude й напишіть, яке розширення хочете.';

  @override
  String get extCatalogue => 'Каталог';

  @override
  String get extCatalogueHint =>
      'Їх зробили інші люди. Koksha перевіряє, що файл виклав саме автор, але сам код ніхто не перевіряв: дивіться, які права воно просить.';

  @override
  String get extCatalogueNone => 'На вашому сервері немає каталогу розширень.';

  @override
  String get extCatalogueEmpty =>
      'Тут поки порожньо. Встановіть своє з файлу й опублікуйте на його сторінці.';

  @override
  String get extCatalogueSearch => 'Знайти розширення';

  @override
  String get extPublicEmpty =>
      'Тут з\'являться розширення інших людей, які ви встановите.';

  @override
  String get extNothingFound => 'Нічого не знайдено';

  @override
  String get extInstall => 'Встановити';

  @override
  String get extInstalled => 'Встановлено';

  @override
  String extUpdateTo(String version) {
    return 'Оновити до $version';
  }

  @override
  String get extWithdrawn =>
      'Адміністратор сервера зняв його як шкідливе. Воно більше не запускається.';

  @override
  String get extPublish => 'Опублікувати для всіх';

  @override
  String get extPublishText =>
      'Файл і вашу адресу побачать люди вашого сервера та пов\'язаних із ним серверів. Нові версії зможете публікувати ви й помічники, яких ви призначите.';

  @override
  String get extPublishAs => 'Як';

  @override
  String get extPublishMine => 'Моє розширення';

  @override
  String extPublishFor(String name) {
    return 'Нова версія для $name';
  }

  @override
  String get extPublishDone => 'Опубліковано';

  @override
  String get extPublishOld =>
      'Така або новіша версія вже опублікована. Збільште version у файлі.';

  @override
  String extPublishRefused(String text) {
    return 'Сервер не прийняв його: $text';
  }

  @override
  String get extHelpers => 'Помічники';

  @override
  String extHelpersText(String name) {
    return 'Можуть публікувати нові версії «$name». Прибрати його з каталогу й змінювати помічників можете лише ви.';
  }

  @override
  String get extHelpersSearch => 'Ім\'я або адреса';

  @override
  String get extUnpublish => 'Прибрати з каталогу';

  @override
  String extUnpublishAsk(String name) {
    return 'Прибрати «$name» з каталогу? У тих, хто вже встановив, воно залишиться.';
  }

  @override
  String get extWithdraw => 'Зняти як шкідливе';

  @override
  String extWithdrawAsk(String name) {
    return 'Зняти «$name»? Воно вимкнеться в усіх на цьому сервері, і опублікувати його тут знову буде неможливо.';
  }

  @override
  String get cameraFlip => 'Передня чи задня камера';

  @override
  String get themeGroupCall => 'Дзвінок';

  @override
  String get themeElStage => 'Область дзвінка';

  @override
  String get themeElStageTile => 'Плитка учасника';

  @override
  String get themeElHeader => 'Шапка чату';

  @override
  String get themeElTitleBar => 'Заголовок вікна';

  @override
  String get themeElOnTitleBar => 'Текст у заголовку вікна';

  @override
  String get themeElBubbleTextMine => 'Текст своїх повідомлень';

  @override
  String get micMonitor => 'Моніторинг';

  @override
  String get micListenAlone =>
      'Зараз співрозмовники вас не чують: для них ваш мікрофон вимкнено.';

  @override
  String get micMonitorOn =>
      'Ви чуєте себе, і співрозмовники чують вас як зазвичай.';

  @override
  String get rackModuleIsOff => 'Вимк.';

  @override
  String get lagTitle => 'Затримка трансляції';

  @override
  String get lagMine => 'Моя трансляція';

  @override
  String get lagEncoding => 'Стиснення';

  @override
  String get lagQueue => 'Очікування надсилання';

  @override
  String get lagWay => 'Шлях через сервер';

  @override
  String get lagWayDirect => 'Шлях напряму';

  @override
  String get lagBuffer => 'Буфер';

  @override
  String get lagDecoding => 'Розпакування';

  @override
  String get lagControl => 'Керування: від руки до картинки';

  @override
  String get lagInput => 'Команда: мережа';

  @override
  String get lagApps => 'Команда: обидві програми';

  @override
  String get lagDoing => 'Виконання там';

  @override
  String get lagBack => 'Картинка назад';

  @override
  String get lagInputLost => 'Втрачено рухів';

  @override
  String get lagPicture => 'Картинка';

  @override
  String get lagSize => 'Розмір';

  @override
  String get lagSpeed => 'Швидкість';

  @override
  String lagMbps(String speed) {
    return '$speed Мбіт/с';
  }

  @override
  String get lagFreezes => 'Завмирання';

  @override
  String get lagUnknown =>
      'У співрозмовника стара версія: його частину не видно.';

  @override
  String get peopleHistory => 'Показувати новачкам попередні повідомлення';

  @override
  String get timelineClosed =>
      'Попередні повідомлення відкриються, коли в мережі буде хтось, у кого вони є.';

  @override
  String get msgEarlier => 'Попереднє повідомлення';

  @override
  String get settingsSectionStream => 'Трансляція';

  @override
  String get settingsVideo => 'Камера і трансляція';

  @override
  String get settingsPersonal => 'Персоналізація';

  @override
  String get settingsGeneral => 'Загальні';

  @override
  String get settingsProtection => 'Безпека і приватність';

  @override
  String get hotkeysVoice => 'Голос';

  @override
  String get hotkeysDrawing => 'Малювання';

  @override
  String get hotkeysSystem => 'Система і сповіщення';

  @override
  String get hotkeyMic => 'Мікрофон';

  @override
  String get hotkeyDeafen => 'Мікрофон і навушники';

  @override
  String get hotkeyStream => 'Почати або закінчити трансляцію';

  @override
  String get hotkeyStreamPicture => 'Картинка трансляції';

  @override
  String get hotkeyStreamSound => 'Звук трансляції';

  @override
  String get hotkeyWindow => 'Показати або сховати вікно';

  @override
  String fileSavedSize(String size) {
    return '$size · збережено';
  }

  @override
  String get fileGone => 'Файлу там більше немає';

  @override
  String get voiceVersion => 'Версія обробки';

  @override
  String get voiceNew => 'New';

  @override
  String get settingMicClicks => 'Прибирати клацання миші та клавіатури';

  @override
  String get settingMicClicksDescription =>
      'Розпізнає голос і глушить усе інше. Між словами клацань зовсім не чути, під час мовлення вони стають тихішими. Голос може звучати трохи менш природно.';

  @override
  String get settingAutoGain => 'Автопідсилення';

  @override
  String get settingAutoGainMemory =>
      'Тримає голос на одній гучності й запам\'ятовує потрібне підсилення для кожного мікрофона';

  @override
  String get settingNoiseSuppressionDescription =>
      'Прибирає фоновий шум: вентилятори, клавіатуру, вулицю';

  @override
  String get voiceLegacy => 'Legacy';

  @override
  String get voiceLevel => 'Обробка голосу';

  @override
  String get voiceLevelNone => 'Немає';

  @override
  String get voiceLevelUsual => 'Стандартно';

  @override
  String get voiceLevelMost => 'Максимум';

  @override
  String get voiceLevelNoneNote =>
      'Звук іде як є. Для тих, у кого вже хороший мікрофон і тиха кімната.';

  @override
  String get voiceLevelUsualNote =>
      'Прибирає шум і вирівнює гучність. Голос звучить природно. Підійде більшості.';

  @override
  String get voiceLevelMostNote =>
      'Сильніше прибирає шум і вирівнює гучність. Для шумної кімнати.';

  @override
  String get voiceStrengthOff => 'Вимк';

  @override
  String get voiceStrengthOn => 'Увімк';

  @override
  String get voiceStrengthMost => 'Макс';

  @override
  String get voiceVolume => 'Гучність голосу';

  @override
  String get voiceVolumeNote => 'Працює разом з автогучністю.';

  @override
  String get voiceNoise => 'Шумодав';

  @override
  String get voiceNoiseNote =>
      'Прибирає шум кімнати, вентилятори та сторонні звуки. Найбільше навантажує комп’ютер.';

  @override
  String get voiceEven => 'Компресія';

  @override
  String get voiceEvenNote =>
      'Робить гучні слова тихішими, щоб мова звучала рівніше.';

  @override
  String get voiceClicks => 'Клацання клавіатури й миші';

  @override
  String get voiceClicksNote => 'Прибирає стукіт клавіш і кліки.';

  @override
  String get voiceWithNoise => 'Працює разом із шумодавом.';

  @override
  String get voiceDeclip => 'Виправлення перевантаження';

  @override
  String get voiceDeclipNote =>
      'Відновлює зрізані верхівки хвилі, якщо мікрофон надто гучний.';

  @override
  String get voiceGain => 'Автогучність';

  @override
  String get voiceGainNote =>
      'Вас чути однаково гучно з будь-яким мікрофоном. Гучність у системі не змінюється.';

  @override
  String get voiceSilence => 'Тиша між словами';

  @override
  String get voiceSilenceNote => 'Глушить залишки фону, поки ви мовчите.';

  @override
  String get voiceReset => 'Повернути як було';

  @override
  String get voiceListenNote =>
      'Краще в навушниках. «Чути себе» вимикає мікрофон для співрозмовників, «Моніторинг» залишає його ввімкненим. Ви чуєте себе вже з обробкою, тому з невеликою затримкою.';

  @override
  String get voiceFormerOpen => 'Відкрити';

  @override
  String get voiceExtOff =>
      'Увімкніть розширення, і тут з’являться його налаштування.';

  @override
  String get voiceBroken =>
      'Нейромережа не запустилася, тому працює звичайне шумозаглушення. Перевстановіть програму.';

  @override
  String get voiceSlow =>
      'Комп’ютер зараз не встигає, тому працює звичайне шумозаглушення. Нейромережа повернеться сама.';

  @override
  String get voiceSectionVolume => 'Гучність';

  @override
  String get phoneNoiseUsual => 'Звичайне';

  @override
  String get phoneNoiseNetwork => 'Нейромережа';

  @override
  String get phoneNoiseOffNote => 'Чути все, що навколо вас.';

  @override
  String get phoneNoiseUsualNote =>
      'Як раніше: прибирає рівний шум, наприклад вентилятор.';

  @override
  String get phoneNoiseNetworkNote =>
      'Те саме, що в програмі для комп’ютера: прибирає шум кімнати та сторонні звуки. Витрачає більше батареї. Якщо телефон не встигає, саме перемикається на звичайне.';

  @override
  String get phoneNoiseSlow =>
      'Телефон не встигає, тому зараз працює звичайне шумозаглушення.';

  @override
  String get phoneNoiseBroken =>
      'Нейромережа не запустилася, тому зараз працює звичайне шумозаглушення.';

  @override
  String get devicesTitle => 'Пристрої';

  @override
  String devicesHint(String address) {
    return 'Де відкрито $address. Якщо пристрій незнайомий, вийдіть на ньому та змініть пароль.';
  }

  @override
  String get devicesThis => 'цей пристрій';

  @override
  String deviceLastSeen(String when) {
    return 'було в мережі $when';
  }

  @override
  String get devicesAlone => 'Більше ніде не відкрито.';

  @override
  String get devicesEndAll => 'Вийти з усіх, крім цього';

  @override
  String get devicesEndTitle => 'Вийти на цьому пристрої?';

  @override
  String devicesEndText(String name) {
    return 'На пристрої «$name» потрібно буде увійти знову. Листування залишиться на сервері.';
  }

  @override
  String get devicesEndAllTitle => 'Вийти на всіх інших?';

  @override
  String get devicesEndAllText =>
      'Залишиться лише цей пристрій. На інших потрібно буде увійти знову.';

  @override
  String get signInTitle => 'Вхід';

  @override
  String get passwordRowHint =>
      'Після зміни на інших пристроях потрібно буде увійти знову.';

  @override
  String get passwordChange => 'Змінити пароль';

  @override
  String get passwordSubmit => 'Змінити';

  @override
  String get passwordCurrent => 'Поточний пароль';

  @override
  String get passwordAgain => 'Новий пароль ще раз';

  @override
  String get passwordDiffers => 'Нові паролі не збігаються.';

  @override
  String get passwordChangeNote =>
      'Фраза відновлення працюватиме й далі. На інших пристроях потрібно буде увійти знову.';

  @override
  String get passwordChanged => 'Пароль змінено';

  @override
  String get helpTitle => 'Допомога';

  @override
  String get reportTitle => 'Повідомити про помилку чи ідею';

  @override
  String get reportRowHint => 'Можна додати журнал за останні хвилини.';

  @override
  String get reportOpen => 'Повідомити';

  @override
  String get reportBug => 'Помилка';

  @override
  String get reportIdea => 'Пропозиція';

  @override
  String get reportWhen => 'Коли сталося';

  @override
  String get reportFiveMinutes => 'За 5 хвилин';

  @override
  String get reportHalfHour => 'За 30 хвилин';

  @override
  String get reportHour => 'За годину';

  @override
  String get reportWhatBug => 'Що сталося';

  @override
  String get reportWhatIdea => 'Що покращити';

  @override
  String get reportHintBug => 'Що ви робили й що пішло не так';

  @override
  String get reportHintIdea => 'Чого бракує або що незручно';

  @override
  String get reportShow => 'Що буде надіслано';

  @override
  String get reportHide => 'Сховати журнал';

  @override
  String get reportNoteBug =>
      'Буде надіслано опис, версії програми й системи та журнал. Тексту повідомлень і паролів у журналі немає, адреси замінено на *.';

  @override
  String get reportNoteIdea =>
      'Буде надіслано лише опис і версії програми й системи. Журнал не додається.';

  @override
  String get reportNobody =>
      'На цьому сервері звернення ніхто не отримує. Його можна зберегти у файл і передати самостійно.';

  @override
  String get reportSave => 'Зберегти у файл';

  @override
  String get reportSend => 'Надіслати';

  @override
  String get reportSent => 'Надіслано, дякуємо';

  @override
  String get reportSentHint =>
      'Якщо знадобляться подробиці, вам напишуть в особисті повідомлення.';

  @override
  String get reportAgain => 'Написати ще';

  @override
  String get reportsTitle => 'Звернення';

  @override
  String get reportsReceived => 'Отримані звернення';

  @override
  String get reportsReceivedHint =>
      'Цей рядок бачите лише ви: звернення з цього сервера надходять вам.';

  @override
  String get reportsOpen => 'Відкрити';

  @override
  String get reportsAll => 'Усі';

  @override
  String get reportsBugs => 'Помилки';

  @override
  String get reportsIdeas => 'Пропозиції';

  @override
  String get reportsEmpty => 'Поки нічого немає';

  @override
  String get reportsPick => 'Вибрати';

  @override
  String reportsPickAll(int n) {
    return 'Вибрати всі ($n)';
  }

  @override
  String reportsPicked(int n) {
    return 'Вибрано: $n';
  }

  @override
  String get reportsExportAll => 'Вивантажити всі';

  @override
  String reportsExportPicked(int n) {
    return 'Вивантажити вибрані ($n)';
  }

  @override
  String get reportExport => 'Вивантажити';

  @override
  String get reportWrite => 'Написати';

  @override
  String get reportJournal => 'Журнал';

  @override
  String reportJournalFor(int n) {
    return 'Журнал за $n хв';
  }

  @override
  String get reportDelete => 'Видалити';

  @override
  String get reportDeleteTitle => 'Видалити звернення?';

  @override
  String get reportDeleteText =>
      'Воно зникне лише у вас, зокрема з листування з цією людиною.';

  @override
  String get serversOnVps => 'На VPS';

  @override
  String get hostFailed => 'Не запустився';

  @override
  String hostLineRelay(String domain) {
    return '$domain, через інтернет';
  }

  @override
  String hostLineLocal(String domain) {
    return '$domain, лише моя мережа';
  }

  @override
  String hostPortTaken(String port) {
    return 'Порт $port зайнятий іншою програмою. Koksha може взяти вільний.';
  }

  @override
  String get hostTakeFreePort => 'Взяти вільний порт';

  @override
  String get hostPortHint => 'Підібрати вільний';

  @override
  String errorPortTaken(String port) {
    return 'Порт $port зайнятий іншою програмою. Введіть інший або залиште поле порожнім.';
  }

  @override
  String get hostDelete => 'Видалити';

  @override
  String get hostDeleteTitle => 'Видалити сервер?';

  @override
  String hostDeleteText(String name) {
    return '«$name» і все, що на ньому є: акаунти, листування й файли, буде видалено з цього комп\'ютера. Повернути їх не вийде.';
  }

  @override
  String extSwitchOn(String name) {
    return '$name: працює';
  }

  @override
  String extSwitchPaused(String name) {
    return '$name: на паузі';
  }

  @override
  String get extWorks => 'Працює';

  @override
  String get extPaused => 'На паузі';

  @override
  String get extSwitchMore => 'Ще розширення';

  @override
  String get extShowSwitch => 'Показувати перемикач угорі';

  @override
  String get extShowSwitchPhone => 'Показувати перемикач у бічному меню';

  @override
  String get extShowSwitchHint =>
      'Він ставить розширення на паузу і вмикає знову.';

  @override
  String get rackOrder => 'Порядок обробки';

  @override
  String get rackOrderReset => 'Повернути порядок';

  @override
  String get rackOrderNote =>
      'Модулі з крапками ліворуч можна перетягувати. Виправлення перевантаження завжди перше, лімітер завжди останній.';

  @override
  String get rackMove => 'Перетягніть, щоб змінити порядок';

  @override
  String get rackOwn =>
      'Працює лише ваше налаштування. Вимкніть 🎚️ угорі, і повернеться звичайна обробка. Налаштування збережеться.';

  @override
  String get rackCleaning => 'Очищення і гучність';

  @override
  String get rackCleaningNote => 'Шум, клацання і гучність голосу.';

  @override
  String get rackNetwork => 'Нейромережа';

  @override
  String get rackWayFresh => 'Новий';

  @override
  String get rackWayFormer => 'Попередній';

  @override
  String get rackClean => 'Сила шумодава';

  @override
  String get rackEven => 'Рівність';

  @override
  String get rackTwoNoises =>
      'Увімкнено одразу два шумодави: нейромережа і за зразком. Голос може звучати глухо.';

  @override
  String get rackClicksNeedNetwork =>
      'Новий спосіб працює через нейромережу. Без неї діє лише попередній.';

  @override
  String get rackExport => 'Вивантажити у файл';

  @override
  String get rackImport => 'Завантажити з файлу';

  @override
  String rackImported(String name) {
    return 'Завантажено пресет «$name»';
  }

  @override
  String get rackImportBroken => 'Це не пресет мікрофона Koksha';

  @override
  String get rackIsThere => 'Налаштування в розділі «Голос і мікрофон».';

  @override
  String get reportMenu => 'Повідомити про помилку';

  @override
  String get compactMode => 'Компактний режим';

  @override
  String get compactExit => 'Розгорнути програму';

  @override
  String get callOpen => 'Відкрити дзвінок';

  @override
  String get clipToCorner => 'У куток';

  @override
  String get clipBack => 'Повернути в чат';

  @override
  String get clipInCorner => 'Грає в кутку';

  @override
  String get voiceStop => 'Зупинити й прослухати';

  @override
  String get voiceDelete => 'Видалити запис';

  @override
  String get personTileCommon => 'Спільні групи';

  @override
  String get personTileCommonShort => 'Спільні';

  @override
  String get personTileSound => 'Звук';

  @override
  String get personNoteMine => 'Моя нотатка';

  @override
  String personCommonWith(String name) {
    return 'Спільні з $name';
  }

  @override
  String get searchScope => 'Де й від кого шукати';

  @override
  String get searchWhere => 'Де';

  @override
  String get searchWho => 'Від кого';

  @override
  String get searchInAll => 'Усюди';

  @override
  String get searchInDirect => 'Особисті чати';

  @override
  String get searchInGroups => 'Групи';

  @override
  String get searchInServers => 'Сервери';

  @override
  String get searchInList => 'Чати й сервери';

  @override
  String get searchPlaceHint => 'Чат або сервер';

  @override
  String get searchFromMe => 'Я';

  @override
  String get reportsAnyState => 'Будь-які';

  @override
  String get reportsState => 'Стан';

  @override
  String get reportWaiting => 'Очікує';

  @override
  String get reportWorking => 'У роботі';

  @override
  String get reportChecking => 'На перевірці';

  @override
  String get reportPostponed => 'Відкладено';

  @override
  String get reportSolved => 'Вирішено';

  @override
  String get mentionedYou => 'Вас згадали';

  @override
  String get mentionOnline => 'усі, хто зараз у мережі';

  @override
  String get mentionHere => 'усі, хто має доступ до каналу';

  @override
  String get mentionEveryone => 'усі учасники';

  @override
  String get settingAway => 'Коли Koksha згорнута';

  @override
  String get awayPopups => 'Спливні сповіщення';

  @override
  String get awayPopupsNote =>
      'Показує сама Koksha в кутку екрана, навіть якщо сповіщення Windows вимкнені';

  @override
  String get awaySystem => 'Сповіщення Windows';

  @override
  String get awaySystemNote =>
      'Показує система і зберігає у своєму центрі сповіщень';

  @override
  String get awayShow => 'Показувати';

  @override
  String get awayShowNote => 'Сповіщення системи';

  @override
  String get awayShowPhoneNote => 'Сповіщення телефону';

  @override
  String get awayNone => 'Не показувати';

  @override
  String get awayNoneNote =>
      'Залишаються звук, кількість непрочитаних і блимання на панелі завдань';

  @override
  String get awayNonePhoneNote => 'Залишаються звук і кількість непрочитаних';

  @override
  String get settingMentions => 'Згадки';

  @override
  String get settingMentionsMe => 'Мене згадали';

  @override
  String get settingMentionsMeDescription =>
      'Сповіщати, навіть якщо чат без звуку.';

  @override
  String get settingMentionsAll => 'Загальні: @online, @here, @everyone';

  @override
  String get settingMentionsAllDescription => 'Коли кличуть одразу всіх.';

  @override
  String get roomMentionsMe => 'Згадки мене';

  @override
  String get roomMentionsAll => 'Загальні згадки';

  @override
  String settingHideConnection(String title) {
    return 'Приховати сповіщення «$title»';
  }

  @override
  String settingHideConnectionDescription(String channel) {
    return 'Відкриються налаштування Android: вимкніть там «$channel». Повідомлення й дзвінки надходитимуть далі.';
  }

  @override
  String get settingHideConnectionOpen => 'Відкрити';

  @override
  String get emojiCredit =>
      'Емодзі: Noto Emoji від Google, ліцензії OFL 1.1 та CC BY 4.0';

  @override
  String get extPermDrawings =>
      'Показувати малюнки трансляції іншим програмам на цьому комп\'ютері';

  @override
  String get obsOff => 'Розширення вимкнено, посилання не працює.';

  @override
  String get obsLink => 'Посилання для OBS';

  @override
  String get obsCopy => 'Скопіювати';

  @override
  String get obsCopied => 'Скопійовано';

  @override
  String get obsChange => 'Змінити посилання';

  @override
  String get obsLinkHint =>
      'Посилання працює лише на цьому комп\'ютері й не змінюється саме. Змініть його, якщо випадково показали глядачам.';

  @override
  String get obsBusy =>
      'Адресу цього посилання зайняла інша програма. Змініть посилання і вставте нове в OBS.';

  @override
  String get obsHow => 'Як під\'єднати';

  @override
  String get obsStep1 => 'В OBS додайте джерело «Браузер».';

  @override
  String get obsStep2 => 'Вставте посилання, розмір поставте як у трансляції.';

  @override
  String get obsStep3 => 'Розмістіть джерело над захопленням екрана.';

  @override
  String get obsConnected => 'OBS під\'єднано';

  @override
  String get obsWaiting => 'OBS ще не під\'єднано';
}
