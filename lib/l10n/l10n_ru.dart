// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'l10n.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class L10nRu extends L10n {
  L10nRu([String locale = 'ru']) : super(locale);

  @override
  String get appName => 'Koksha';

  @override
  String get navChats => 'Чаты';

  @override
  String get navContacts => 'Контакты';

  @override
  String get navSettings => 'Настройки';

  @override
  String get navShowcase => 'Витрина компонентов';

  @override
  String get fieldShowPassword => 'Показать или скрыть пароль';

  @override
  String get fieldClear => 'Очистить';

  @override
  String get back => 'Назад';

  @override
  String get close => 'Закрыть';

  @override
  String get chatsTitle => 'Чаты';

  @override
  String get chatsEmpty =>
      'Чатов пока нет. Найдите человека в «Контактах» и напишите ему или создайте группу.';

  @override
  String get chatPick => 'Выберите чат слева';

  @override
  String get chatSaved => 'Избранное';

  @override
  String get chatSavedHint => 'Заметки и файлы для себя';

  @override
  String get chatUntitled => 'Без названия';

  @override
  String get chatEmpty => 'Нет сообщений';

  @override
  String get linkOffline =>
      'Нет связи с сервером. Сообщения уйдут, когда связь появится';

  @override
  String get linkConnecting => 'Подключение…';

  @override
  String get timelineEmpty =>
      'Сообщений пока нет. Всё, что вы напишете, шифруется на этом устройстве.';

  @override
  String get timelineError => 'Не удалось загрузить сообщения';

  @override
  String membersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count участников',
      few: '$count участника',
      one: '$count участник',
    );
    return '$_temp0';
  }

  @override
  String get typingDm => 'печатает…';

  @override
  String typingOne(String name) {
    return '$name печатает…';
  }

  @override
  String typingMany(int count) {
    return '$count человека печатают…';
  }

  @override
  String get msgWaiting => 'Ждём ключ для расшифровки…';

  @override
  String get msgUndecryptable => 'Не удалось расшифровать сообщение';

  @override
  String get msgRedacted => 'Сообщение удалено';

  @override
  String get msgMemberChange => 'Изменился состав';

  @override
  String get msgRoomRenamed => 'Группа переименована';

  @override
  String get msgUnsupported => 'Неподдерживаемое событие';

  @override
  String get msgFile => 'Файл';

  @override
  String get msgEdited => 'изменено';

  @override
  String get msgFailed => 'не отправлено';

  @override
  String get roomPin => 'Закрепить';

  @override
  String get roomUnpin => 'Открепить';

  @override
  String get roomMute => 'Без уведомлений';

  @override
  String get roomMuteHour => 'На час';

  @override
  String get roomMute8h => 'На 8 часов';

  @override
  String get roomMuteDay => 'На сутки';

  @override
  String get roomMuteForever => 'Навсегда';

  @override
  String get roomUnmute => 'Включить уведомления';

  @override
  String get roomMarkUnread => 'Пометить непрочитанным';

  @override
  String get roomMarkRead => 'Пометить прочитанным';

  @override
  String get personAliasNote => 'Псевдоним и заметка';

  @override
  String get personAlias => 'Псевдоним (видите только вы)';

  @override
  String get personNote => 'Заметка (видите только вы)';

  @override
  String get msgReply => 'Ответить';

  @override
  String get msgReplyQuote => 'Ответить с цитатой';

  @override
  String get msgForward => 'Переслать';

  @override
  String get msgSelect => 'Выбрать';

  @override
  String msgForwardedFrom(String name) {
    return 'Переслано от $name';
  }

  @override
  String get msgForwardTitle => 'Переслать в…';

  @override
  String get msgForwarded => 'Переслано';

  @override
  String msgSelectedCount(int count) {
    return 'Выбрано: $count';
  }

  @override
  String get msgDeleteSelected => 'Удалить выбранные сообщения?';

  @override
  String get msgCopied => 'Скопировано';

  @override
  String get fmtBold => 'Жирный';

  @override
  String get fmtItalic => 'Курсив';

  @override
  String get fmtUnderline => 'Подчёркнутый';

  @override
  String get fmtStrike => 'Зачёркнутый';

  @override
  String get fmtCode => 'Код';

  @override
  String get fmtSpoiler => 'Спойлер';

  @override
  String get msgEdit => 'Изменить';

  @override
  String get msgCopy => 'Копировать';

  @override
  String get msgCopySelected => 'Копировать выделенное';

  @override
  String get msgDelete => 'Удалить';

  @override
  String get msgDeleteForMe => 'Удалить у себя';

  @override
  String get msgDeleteForAll => 'Удалить у всех';

  @override
  String get msgRetry => 'Отправить ещё раз';

  @override
  String get msgDiscard => 'Удалить черновик';

  @override
  String memberJoined(String name) {
    return '$name в группе';
  }

  @override
  String memberInvited(String name) {
    return '$name приглашён(а)';
  }

  @override
  String memberLeft(String name) {
    return '$name вышел(а) из группы';
  }

  @override
  String memberKicked(String name) {
    return '$name исключён(а) из группы';
  }

  @override
  String roomRenamedTo(String who, String name) {
    return '$who переименовал(а) группу в «$name»';
  }

  @override
  String get composerHint => 'Сообщение';

  @override
  String get composerSend => 'Отправить';

  @override
  String get composerAttach => 'Прикрепить файл';

  @override
  String get composerEditing => 'Изменение сообщения';

  @override
  String composerReplyTo(String name, String text) {
    return 'Ответ $name: $text';
  }

  @override
  String get fileSave => 'Сохранить';

  @override
  String fileSaved(String path) {
    return 'Сохранено: $path';
  }

  @override
  String get fileUnavailable => 'Файл недоступен';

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
  String get groupNew => 'Новая группа';

  @override
  String get groupName => 'Название';

  @override
  String get groupPick => 'Кого добавить:';

  @override
  String get groupNoContacts =>
      'Контактов пока нет — участников можно будет добавить позже.';

  @override
  String get groupCreate => 'Создать';

  @override
  String get groupCantAdd =>
      'Добавлять можно только тех, кто у вас в контактах';

  @override
  String get groupLeave => 'Выйти из группы';

  @override
  String get membersTitle => 'Участники';

  @override
  String get membersAdd => 'Добавить';

  @override
  String membersYou(String name) {
    return '$name (вы)';
  }

  @override
  String get roleOwner => 'владелец';

  @override
  String get roleAdmin => 'админ';

  @override
  String get contactsTitle => 'Контакты';

  @override
  String get contactsSearchHint => 'Имя или имя@сервер';

  @override
  String get contactsNotFound => 'Никого не нашли';

  @override
  String get contactsAdd => 'В контакты';

  @override
  String get contactsWrite => 'Написать';

  @override
  String get contactsRequestSent => 'Запрос отправлен';

  @override
  String get contactsIncoming => 'Хотят добавить вас';

  @override
  String get contactsAccept => 'Принять';

  @override
  String get contactsDecline => 'Отклонить';

  @override
  String get contactsList => 'Контакты';

  @override
  String get contactsEmpty =>
      'Пока никого. Найдите человека по имени или адресу и отправьте запрос.';

  @override
  String get contactsOutgoing => 'Ваши запросы';

  @override
  String get contactsCancelRequest => 'Отозвать';

  @override
  String get contactsBlocked => 'Заблокированные';

  @override
  String get contactsUnblock => 'Разблокировать';

  @override
  String get contactsRemove => 'Удалить из контактов';

  @override
  String get contactsBlock => 'Заблокировать';

  @override
  String get contactsMore => 'Ещё';

  @override
  String get contactsForbidden => 'Действие недоступно';

  @override
  String get contactsNeedAccept =>
      'Написать можно после того, как человек примет ваш запрос';

  @override
  String get authRegister => 'Регистрация';

  @override
  String get authLogin => 'Вход';

  @override
  String get authCancel => 'Отмена';

  @override
  String get authServer => 'Сервер';

  @override
  String get authServerHint => 'example.org';

  @override
  String get authServerOrLinkHint => 'example.org или ссылка-приглашение';

  @override
  String get authServerApply => 'Готово';

  @override
  String get authServerSearching => 'Ищем сервер…';

  @override
  String authServerLine(String domain) {
    return 'Сервер: $domain';
  }

  @override
  String get authServerChange => 'Другой сервер';

  @override
  String get authUsername => 'Имя';

  @override
  String get authUsernameHint => 'латиница, цифры, точка, _ и -';

  @override
  String authAddressPreview(String address) {
    return 'Ваш адрес: $address';
  }

  @override
  String get authInvite => 'Код приглашения';

  @override
  String get authInviteHint => 'Его даёт владелец сервера';

  @override
  String get authPassword => 'Пароль';

  @override
  String get authPasswordWarning =>
      'Пароль шифрует ваш ключ и не уходит на сервер. Восстановить его нельзя — запомните.';

  @override
  String get authCreate => 'Создать аккаунт';

  @override
  String get authNameTaken => 'Это имя уже занято';

  @override
  String get authInviteWrong => 'Код приглашения неверный или уже использован';

  @override
  String get authBadInput => 'Проверьте имя и пароль';

  @override
  String get authLoginField => 'Имя или адрес';

  @override
  String authLoginHint(String server) {
    return 'имя или имя@$server';
  }

  @override
  String get authWrongPassword => 'Неверное имя или пароль';

  @override
  String get accountsTitle => 'Аккаунты';

  @override
  String accountsCurrent(String address) {
    return '$address · текущий';
  }

  @override
  String get accountsSwitch => 'Переключиться';

  @override
  String get accountsLogout => 'Выйти из аккаунта';

  @override
  String get accountsAdd => 'Добавить аккаунт';

  @override
  String get errorInvalidUrl => 'Это не похоже на адрес сервера';

  @override
  String get errorNetwork =>
      'Сервер не отвечает. Проверьте адрес и подключение к интернету';

  @override
  String get errorNotKoksha => 'По этому адресу работает не сервер Koksha';

  @override
  String errorApi(String code) {
    return 'Сервер вернул ошибку: $code';
  }

  @override
  String get errorInvalidAddress =>
      'Неверное имя. Можно латиницу, цифры, точку, _ и -';

  @override
  String get errorCrypto => 'Не удалось расшифровать ключ аккаунта';

  @override
  String get errorRegistrationClosed => 'Регистрация на этом сервере закрыта';

  @override
  String get errorNoServer =>
      'Ни один сервер не отвечает. Проверьте подключение к интернету';

  @override
  String get errorIncompatible =>
      'Версия сервера не подходит к этой версии программы';

  @override
  String get errorRateLimited => 'Слишком много попыток. Подождите немного';

  @override
  String get errorUnavailable =>
      'Другой сервер сейчас не отвечает. Попробуйте позже';

  @override
  String get errorUnauthorized => 'Сессия недействительна, войдите снова';

  @override
  String get errorGone => 'Этот аккаунт переехал на другой сервер';

  @override
  String errorMovedTo(String address) {
    return 'Этот аккаунт переехал. Новый адрес: $address';
  }

  @override
  String get errorStorage => 'Не удалось открыть данные на этом устройстве';

  @override
  String get errorIo => 'Не удалось прочитать или записать файл';

  @override
  String get errorSshAuth =>
      'VPS не принял логин, пароль или ключ. Нужен root или пользователь с sudo';

  @override
  String get errorHostKeyChanged =>
      'Ключ VPS изменился с прошлого входа. Если вы не переустанавливали систему, не продолжайте: возможна подмена';

  @override
  String errorInstall(String details) {
    return 'Установка остановилась: $details';
  }

  @override
  String get errorUnknown => 'Неизвестная ошибка';

  @override
  String get settingsTitle => 'Настройки';

  @override
  String get settingsSectionAppearance => 'Оформление';

  @override
  String get settingTheme => 'Тема';

  @override
  String get settingThemeDescription => 'Цвета всего приложения';

  @override
  String get themeDark => 'Тёмная';

  @override
  String get themeGray => 'Серая';

  @override
  String get themeNight => 'Ночная';

  @override
  String get themeLight => 'Светлая';

  @override
  String get showcaseTitle => 'Витрина компонентов';

  @override
  String get showcaseIntro =>
      'Все компоненты интерфейса во всех темах. Новый компонент сначала появляется здесь.';

  @override
  String get showcaseSample => 'Пример текста';

  @override
  String get showcasePrimary => 'Основная';

  @override
  String get showcaseSecondary => 'Обычная';

  @override
  String get showcaseDanger => 'Опасная';

  @override
  String get showcaseGhost => 'Без фона';

  @override
  String get showcaseBusy => 'Загрузка';

  @override
  String get showcaseDisabled => 'Неактивная';

  @override
  String get showcaseFieldError => 'Текст ошибки';

  @override
  String get settingsSectionNotifications => 'Уведомления';

  @override
  String get settingsSectionDesktop => 'Приложение';

  @override
  String get settingNotifyHide => 'Скрывать в уведомлениях';

  @override
  String get settingNotifyHideDescription =>
      'Скрытое заменяют частицы. Чтобы прочитать, наведите мышь на уведомление.';

  @override
  String get settingNotifyHideSystem =>
      'Система показывает уведомления без скрытого: «Новое сообщение» вместо текста и Koksha вместо имени.';

  @override
  String get notifyHideNothing => 'Ничего';

  @override
  String get notifyHideText => 'Сообщение';

  @override
  String get notifyHideAll => 'Всё';

  @override
  String get settingNotifyHideFromViewers => 'Скрывать от зрителей трансляции';

  @override
  String get settingNotifyHideFromViewersDescription =>
      'Вы читаете уведомления как обычно, а зрители видят только частицы.';

  @override
  String get settingNotifyHideFromViewersSystem =>
      'Пока вы показываете экран, в уведомлениях только «Новое сообщение».';

  @override
  String get notificationPicture => 'Фото';

  @override
  String get settingCloseToTray => 'Закрывать в трей';

  @override
  String get settingCloseToTrayDescription =>
      'Крестик прячет окно, программа остаётся в трее';

  @override
  String get settingAutostart => 'Запускать вместе с системой';

  @override
  String get settingAutostartDescription =>
      'Программа стартует свёрнутой в трей';

  @override
  String get settingScreenAwake => 'Не гасить экран во время звонка';

  @override
  String get settingScreenAwakeDescription =>
      'Компьютер и телефон не уснут, пока вы в звонке.';

  @override
  String get profileTitle => 'Профиль';

  @override
  String get profileSave => 'Сохранить';

  @override
  String get profileDiscoverable => 'Находить меня по имени';

  @override
  String get profileDiscoverableDescription =>
      'Люди с этого и других серверов найдут вас поиском. По полному адресу найти можно всегда';

  @override
  String get notificationNewMessage => 'Новое сообщение';

  @override
  String get trayOpen => 'Открыть';

  @override
  String get trayQuit => 'Выход';

  @override
  String get notificationChannel => 'Сообщения';

  @override
  String get callStart => 'Позвонить';

  @override
  String get callJoin => 'Войти в звонок';

  @override
  String get callIncoming => 'Входящий звонок';

  @override
  String callIncomingGroup(String name) {
    return 'Звонит $name';
  }

  @override
  String get callAccept => 'Принять';

  @override
  String get callDecline => 'Отклонить';

  @override
  String get callHangUp => 'Положить трубку';

  @override
  String get callMicOn => 'Включить микрофон';

  @override
  String get callMicOff => 'Выключить микрофон';

  @override
  String get callCameraOn => 'Включить камеру';

  @override
  String get callCameraOff => 'Выключить камеру';

  @override
  String get callConnecting => 'Подключение…';

  @override
  String get callWaitingKey => 'Получаем ключ шифрования…';

  @override
  String get callWaiting => 'Ждём собеседника';

  @override
  String get callEncrypted => 'Звонок зашифрован';

  @override
  String get callYou => 'Вы';

  @override
  String callDeclinedBy(String name) {
    return '$name не может ответить';
  }

  @override
  String get settingsSectionCalls => 'Голос и микрофон';

  @override
  String get settingsSectionSounds => 'Звуки';

  @override
  String get soundThemeTitle => 'Звуковая тема';

  @override
  String get soundThemeHint =>
      'Тема меняет все звуки, кроме ваших собственных файлов. Ниже каждый можно выбрать отдельно.';

  @override
  String get soundThemeCalm => 'Спокойная';

  @override
  String get soundThemeNewYear => 'Новый год';

  @override
  String get soundThemeAlien => 'Инопланетная';

  @override
  String get soundThemeRetro => '8 бит';

  @override
  String get soundThemeDrops => 'Капли и птицы';

  @override
  String get soundThemePiano => 'Пианино';

  @override
  String get soundVolume => 'Громкость звуков программы';

  @override
  String get soundMessage => 'Новое сообщение';

  @override
  String get soundRing => 'Входящий звонок';

  @override
  String get soundRingback => 'Гудки: ждём ответа';

  @override
  String get soundJoin => 'Кто-то вошёл в звонок';

  @override
  String get soundLeave => 'Кто-то вышел из звонка';

  @override
  String get soundStreamStart => 'Кто-то начал трансляцию';

  @override
  String get soundStreamStop => 'Трансляция закончилась';

  @override
  String get soundViewerJoin => 'Кто-то зашёл на трансляцию';

  @override
  String get soundViewerLeave => 'Кто-то вышел с трансляции';

  @override
  String get soundSwitchOn => 'Микрофон или звук включён';

  @override
  String get soundSwitchOff => 'Микрофон или звук выключен';

  @override
  String get soundUpdate => 'Готово обновление';

  @override
  String get soundAsTheme => 'Как в теме';

  @override
  String get soundNone => 'Без звука';

  @override
  String get soundPickFile => 'Выбрать свой файл…';

  @override
  String get soundListen => 'Прослушать';

  @override
  String get soundTooLarge => 'Файл слишком большой, можно до 10 МБ';

  @override
  String get settingNoiseSuppression => 'Шумоподавление';

  @override
  String get settingMicDenoise => 'Убирать записанный шум';

  @override
  String get settingMicDenoiseDescription =>
      'Запишите один раз постоянный шум комнаты (вентилятор, гул), и он будет вырезан из голоса. Не использует нейросеть и почти не нагружает компьютер.';

  @override
  String get micNoiseRecord => 'Записать шум';

  @override
  String get micNoiseRecordAgain => 'Записать шум заново';

  @override
  String get micNoiseRecording => 'Идёт запись, помолчите 4 секунды…';

  @override
  String get micNoiseFailed =>
      'Ничего не слышно. Проверьте, что выбран нужный микрофон, и попробуйте ещё раз.';

  @override
  String get micNoiseReady =>
      'Шум этого микрофона записан. Запишите заново, если шум или громкость микрофона изменились.';

  @override
  String get micNoiseMissing =>
      'Для этого микрофона шум ещё не записан. Нажмите кнопку и помолчите 4 секунды.';

  @override
  String get micCalTitle => 'Калибровка микрофона';

  @override
  String get micCalOpen => 'Откалибровать микрофон';

  @override
  String get micCalNote =>
      'Запишет шум комнаты и подстроит громкость под ваш обычный голос, шёпот и крик.';

  @override
  String micCalResult(String name, String level, String gain) {
    return '$name: $level, автоусиление $gain';
  }

  @override
  String micCalResultOff(String name, String level) {
    return '$name: $level';
  }

  @override
  String get micCalInCall => 'Во время звонка недоступно.';

  @override
  String get micCalIntro =>
      'Программа узнает, как звучит ваш микрофон: запишет шум комнаты, потом вы прочитаете короткий текст обычным голосом, шёпотом и громко. Это займёт около минуты. Пройти заново можно в любой момент в разделе «Голос и микрофон».';

  @override
  String get micCalStart => 'Начать';

  @override
  String get micCalLater => 'Не сейчас';

  @override
  String micCalStep(int step, int total) {
    return 'Шаг $step из $total';
  }

  @override
  String get micCalQuiet => 'Тишина';

  @override
  String get micCalQuietText =>
      'Помолчите 4 секунды: запишется шум комнаты. Убирать его из голоса можно потом включить в настройках микрофона.';

  @override
  String get micCalNormal => 'Обычный голос';

  @override
  String get micCalNormalText =>
      'Нажмите «Записать» и прочитайте текст так, как обычно говорите с друзьями.';

  @override
  String get micCalReadNormal =>
      'Утром в городе было тихо. Магазины только открывались, а по улице тянуло запахом свежего хлеба. Я взял кофе, сел у окна и подумал, что хороший день начинается с хорошего разговора.';

  @override
  String get micCalWhisper => 'Шёпот';

  @override
  String get micCalWhisperText =>
      'Теперь прочитайте это шёпотом, как будто рядом кто-то спит.';

  @override
  String get micCalReadWhisper =>
      'Тише, пожалуйста, дети уже спят. Давай говорить шёпотом и выключим свет в коридоре.';

  @override
  String get micCalShout => 'Крик';

  @override
  String get micCalShoutText => 'Скажите это громко, как в разгар игры.';

  @override
  String get micCalReadShout =>
      'Скорее сюда! Мы победили! Не могу поверить, мы правда победили!';

  @override
  String get micCalDone => 'Готово';

  @override
  String get micCalDoneText =>
      'Микрофон настроен, автоусиление включено. Послушайте себя, лучше в наушниках.';

  @override
  String get micCalFinish => 'Завершить';

  @override
  String get micCalSkip => 'Пропустить шаг';

  @override
  String get micCalRecord => 'Записать';

  @override
  String get micCalAgain => 'Попробовать ещё раз';

  @override
  String get micCalListening => 'Слушаю…';

  @override
  String get micCalNothing =>
      'Голос не слышен. Говорите ближе к микрофону или проверьте, что выбран нужный.';

  @override
  String get micCalTooLoud =>
      'Это почти так же громко, как обычный голос. Попробуйте шептать тише.';

  @override
  String get micCalTooQuiet =>
      'Это почти так же тихо, как обычный голос. Попробуйте громче.';

  @override
  String get settingEchoCancellation => 'Подавление эха';

  @override
  String get settingEchoCancellationDescription =>
      'Нужно, если собеседников слышно из колонок';

  @override
  String get settingEchoCancellationPhone =>
      'Нужно, если собеседников слышно из динамика';

  @override
  String get settingHighPass => 'Подавление низких частот';

  @override
  String get settingHighPassDescription => 'Убирает низкий гул и стук по столу';

  @override
  String get callScreenShare => 'Показать экран';

  @override
  String get callScreenStop => 'Остановить показ';

  @override
  String get callScreenPick => 'Что показать';

  @override
  String get callScreenScreens => 'Экраны';

  @override
  String get callScreenWindows => 'Окна';

  @override
  String get callScreenNone => 'Нечего показать';

  @override
  String get callScreenMinimized => 'Свёрнуто';

  @override
  String get callScreenWillOpen =>
      'Окно развернётся, когда начнётся трансляция.';

  @override
  String get callScreenStart => 'Показать';

  @override
  String get commonCancel => 'Отмена';

  @override
  String callScreenOf(String name) {
    return 'Трансляция ($name)';
  }

  @override
  String get callViewers => 'Смотрят';

  @override
  String zoomReset(int percent) {
    return '$percent % · Сбросить';
  }

  @override
  String get navServers => 'Хостинг Koksha';

  @override
  String get authOwnServer => 'Поставить свой сервер';

  @override
  String get serversTitle => 'Свой сервер';

  @override
  String get serversIntro =>
      'Свой сервер ставится на любой VPS с Debian или Ubuntu: нужны адрес, логин и пароль или ключ SSH. Пароль и ключ не сохраняются, программа спросит их снова перед обновлением или бэкапом.';

  @override
  String get serversInstall => 'Установить на свой сервер';

  @override
  String get serversRegister => 'Зарегистрироваться на нём';

  @override
  String get serversUpdate => 'Обновить';

  @override
  String get serversStatus => 'Проверить';

  @override
  String get serversBackup => 'Сделать бэкап';

  @override
  String get serversCopyInvite => 'Скопировать код';

  @override
  String get serversInviteCopied => 'Код скопирован';

  @override
  String get serversRemove => 'Убрать из списка';

  @override
  String get serversRemoveText =>
      'Сервер продолжит работать на VPS, программа просто забудет о нём.';

  @override
  String get serversMore => 'Ещё';

  @override
  String get serversHost => 'Адрес VPS';

  @override
  String get serversHostHint => 'IP или домен';

  @override
  String get serversPort => 'Порт SSH';

  @override
  String get serversUser => 'Пользователь';

  @override
  String get serversAuthPassword => 'Пароль';

  @override
  String get serversAuthKey => 'Ключ SSH';

  @override
  String get serversPassword => 'Пароль';

  @override
  String get serversSecretHelper =>
      'Не сохраняется, нужен только для этой задачи';

  @override
  String get serversKey => 'Закрытый ключ';

  @override
  String get serversKeyHint => 'Текст файла ключа, например id_ed25519';

  @override
  String get serversKeyPick => 'Взять из файла';

  @override
  String get serversKeyPassphrase => 'Пароль ключа, если есть';

  @override
  String get serversNeedHost => 'Укажите адрес VPS';

  @override
  String get serversNeedUser => 'Укажите пользователя';

  @override
  String get serversNeedPassword => 'Введите пароль';

  @override
  String get serversNeedKey => 'Вставьте ключ';

  @override
  String get serversNeedDomain => 'Укажите домен';

  @override
  String get serversBadPort => 'Порт — число от 1 до 65535';

  @override
  String get serversContinue => 'Продолжить';

  @override
  String get serversNext => 'Далее';

  @override
  String get serversBack => 'Назад';

  @override
  String get serversClose => 'Закрыть';

  @override
  String get serversHide => 'Свернуть';

  @override
  String get serversHideHint =>
      'Установка продолжится, ход виден в разделе «Свой сервер».';

  @override
  String get serversConfirmKeyTitle => 'Проверьте ключ сервера';

  @override
  String get serversConfirmKeyText =>
      'Это отпечаток ключа VPS. Его можно сверить в панели хостера или командой ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub на самом VPS. Программа запомнит его и предупредит, если он изменится.';

  @override
  String get serversConfirmKey => 'Ключ верный';

  @override
  String get serversDetailSimple => 'Просто';

  @override
  String get serversDetailAdvanced => 'Расширенно';

  @override
  String get serversDomain => 'Домен';

  @override
  String get serversDomainHelper =>
      'Для IP подставлен бесплатный домен sslip.io. Свой домен должен указывать на этот VPS.';

  @override
  String get serversAutoUpdate => 'Автообновление';

  @override
  String get serversAutoUpdateDescription =>
      'Каждую ночь проверяет новый выпуск и возвращает прежний, если новый не запустился';

  @override
  String get serversVoice => 'Звонки';

  @override
  String get serversVoiceDescription =>
      'Ставит LiveKit для голоса и видео на тот же домен';

  @override
  String get serversGeneral => 'Установка';

  @override
  String get serversName => 'Название сервера';

  @override
  String get serversRegistration => 'Регистрация';

  @override
  String get serversRegInvite => 'По коду';

  @override
  String get serversRegOpen => 'Открытая';

  @override
  String get serversRegClosed => 'Закрыта';

  @override
  String get serversRunMode => 'Как запускать';

  @override
  String get serversRunDocker => 'Docker';

  @override
  String get serversRunSystemd => 'Без Docker';

  @override
  String get serversCaddy => 'Свой веб-сервер с HTTPS';

  @override
  String get serversCaddyDescription =>
      'Caddy с сертификатом Let\'s Encrypt. Выключите, если на VPS уже есть веб-сервер: тогда сервер слушает порт ниже.';

  @override
  String get serversAppPort => 'Порт сервера';

  @override
  String get serversMemLimit => 'Лимит памяти';

  @override
  String get serversImage => 'Образ';

  @override
  String get serversBinaryUrl => 'Ссылка на программу сервера';

  @override
  String get serversBinaryUrlHelper =>
      'Файл koksha-server для Linux. Пусто — последняя версия';

  @override
  String get serversSettings => 'Настройки сервера';

  @override
  String get serversSettingsHelper => 'Пустое поле — значение по умолчанию.';

  @override
  String get serversStart => 'Установить';

  @override
  String get serversRunning => 'Задача на сервере уже идёт';

  @override
  String get serversStepCheck => 'Проверка VPS';

  @override
  String get serversStepDeps => 'Установка Docker и зависимостей';

  @override
  String get serversStepFiles => 'Настройки и файлы';

  @override
  String get serversStepBinary => 'Загрузка сервера';

  @override
  String get serversStepStart => 'Запуск';

  @override
  String get serversStepWait => 'Ждём ответа сервера';

  @override
  String get serversStepBackup => 'Бэкап';

  @override
  String get serversStepDone => 'Готово';

  @override
  String get serversJobInstall => 'Установка';

  @override
  String get serversJobUpdate => 'Обновление';

  @override
  String get serversJobStatus => 'Проверка';

  @override
  String get serversJobBackup => 'Бэкап';

  @override
  String get serversJobFailed => 'Задача остановилась';

  @override
  String get serversCallsOn => 'Звонки включены';

  @override
  String get serversCallsOff => 'Звонки выключены';

  @override
  String get serversLogShow => 'Показать журнал';

  @override
  String get serversLogHide => 'Скрыть журнал';

  @override
  String serversLoginTitle(String target) {
    return 'Вход на $target';
  }

  @override
  String serversRemoveTitle(String domain) {
    return 'Убрать $domain?';
  }

  @override
  String serversInstalled(String url) {
    return 'Сервер работает: $url';
  }

  @override
  String serversInvite(String code) {
    return 'Код для первого аккаунта: $code';
  }

  @override
  String serversBackupSaved(String path) {
    return 'Бэкап сохранён: $path';
  }

  @override
  String serversLine(String url, String login) {
    return '$url · вход $login';
  }

  @override
  String get authBack => 'Назад';

  @override
  String get authForgot => 'Забыли пароль?';

  @override
  String get authRestore => 'Домашний сервер пропал? Восстановить на запасном';

  @override
  String get authNewPassword => 'Новый пароль';

  @override
  String get recoverTitle => 'Новый пароль по фразе';

  @override
  String get recoverHelp =>
      'Введите адрес аккаунта и фразу восстановления из 12 слов. Другие устройства выйдут из аккаунта.';

  @override
  String get recoverSubmit => 'Сменить пароль и войти';

  @override
  String get recoverWrongPhrase => 'Фраза не подходит к этому аккаунту';

  @override
  String get restoreTitle => 'Восстановление на запасном сервере';

  @override
  String get restoreHelp =>
      'Если ваш сервер перестал работать, аккаунт можно поднять на запасном сервере, который вы выбрали заранее. Контакты получат ваш новый адрес.';

  @override
  String get restoreServer => 'Запасной сервер';

  @override
  String get restoreOldAddress => 'Прежний адрес';

  @override
  String get restoreOldAddressHint => 'имя@старый.сервер';

  @override
  String get restoreByPassword => 'Прежний пароль';

  @override
  String get restoreByPhrase => 'Фраза';

  @override
  String get restoreOldPassword => 'Пароль от прежнего аккаунта';

  @override
  String get restoreNameHelp => 'Имя на запасном сервере, можно прежнее';

  @override
  String get restoreSubmit => 'Восстановить';

  @override
  String get restoreWrongSecret => 'Пароль или фраза не подходят';

  @override
  String get restoreNoCopy => 'На этом сервере нет копии такого аккаунта';

  @override
  String get securityTitle => 'Безопасность';

  @override
  String get securityContinue => 'Продолжить';

  @override
  String get securityWrongPassword => 'Неверный пароль';

  @override
  String get recoveryTitle => 'Фраза восстановления';

  @override
  String get recoveryOn => 'Включена: по ней можно задать новый пароль';

  @override
  String get recoveryOff => 'Не включена: без пароля аккаунт не вернуть';

  @override
  String get recoveryEnable => 'Включить';

  @override
  String get recoveryReplace => 'Новая фраза';

  @override
  String get recoveryDisable => 'Выключить';

  @override
  String get recoveryEnableNote =>
      'Для новой фразы нужен текущий пароль. Прежняя фраза, если была, перестанет действовать.';

  @override
  String get recoveryDisableNote =>
      'Без фразы забытый пароль восстановить не получится.';

  @override
  String get recoveryDisabled => 'Фраза восстановления выключена';

  @override
  String get recoveryPhrase => 'Фраза восстановления';

  @override
  String get recoveryPhraseHint => '12 слов через пробел';

  @override
  String get recoveryPhraseOnce =>
      'Запишите эти слова и храните отдельно от устройства. Больше их нигде нет, показать ещё раз не получится.';

  @override
  String get recoveryCopy => 'Копировать';

  @override
  String get recoveryCopied => 'Фраза скопирована';

  @override
  String get recoverySaved => 'Я записал';

  @override
  String get backupServerTitle => 'Запасной сервер';

  @override
  String get backupServerNone => 'Не выбран, копия не хранится';

  @override
  String backupServerSynced(String server, String time) {
    return '$server, копия от $time';
  }

  @override
  String backupServerPending(String server) {
    return '$server, копия ещё не дошла';
  }

  @override
  String get backupServerChoose => 'Выбрать';

  @override
  String get backupServerChange => 'Изменить';

  @override
  String get backupServerHelp =>
      'На запасном сервере хранится зашифрованная копия аккаунта. Если ваш сервер пропадёт, по ней можно восстановиться с прежним паролем или фразой.';

  @override
  String get backupServerRemove => 'Отказаться';

  @override
  String get backupServerRemoved => 'Запасной сервер убран';

  @override
  String backupServerSet(String server) {
    return 'Копия отправлена на $server';
  }

  @override
  String get backupServerRefused => 'Этот сервер не принимает копии';

  @override
  String get moveTitle => 'Переезд на другой сервер';

  @override
  String get moveDescription =>
      'Новый адрес, контакты и группы переезжают с вами';

  @override
  String get moveOpen => 'Переехать';

  @override
  String get moveHelp =>
      'Аккаунт появится на новом сервере с тем же ключом. Старый сервер и контакты получат подписанную запись о переезде, переписка в группах продолжится с нового адреса.';

  @override
  String get moveServer => 'Новый сервер';

  @override
  String get moveInviteHint => 'Если сервер просит';

  @override
  String get movePasswordHelp =>
      'Текущий пароль, он же будет паролем на новом сервере';

  @override
  String get moveSubmit => 'Переехать';

  @override
  String moveDone(String address) {
    return 'Готово, новый адрес: $address';
  }

  @override
  String moveDoneOldOffline(String address) {
    return 'Готово, новый адрес: $address. Старый сервер не ответил, контактам запись разослал новый';
  }

  @override
  String errorHost(String reason) {
    return 'Сервер не запустился: $reason';
  }

  @override
  String get hostTitle => 'На этом компьютере';

  @override
  String get hostIntro =>
      'Сервер работает, пока открыта программа. Их может быть несколько.';

  @override
  String get hostCreate => 'Запустить локально';

  @override
  String get hostCreateHelp =>
      'Адрес сервера выбирается один раз: от него зависят адреса людей (имя@адрес).';

  @override
  String get hostName => 'Название';

  @override
  String get hostNameHint => 'Например, Дом';

  @override
  String get hostDomainField => 'Адрес сервера';

  @override
  String get hostPort => 'Порт';

  @override
  String get hostCreateSubmit => 'Запустить';

  @override
  String get hostBadDomain =>
      'Адрес — латиница и цифры с точкой, например home.lan';

  @override
  String get hostBadPort => 'Порт — число от 1024 до 65535';

  @override
  String get hostRunning => 'Работает';

  @override
  String get hostStopped => 'Остановлен';

  @override
  String get hostStart => 'Запустить';

  @override
  String get hostStop => 'Остановить';

  @override
  String get hostAccessRelay => 'Через интернет';

  @override
  String get hostAccessLocal => 'Только моя сеть';

  @override
  String get hostRelayHelp =>
      'Сервер будет доступен отовсюду через релей — публичный сервер Koksha, который передаёт запросы к вашему компьютеру. Белый IP и свой домен не нужны. Адрес получится вида pc-….домен-релея и потом не меняется.';

  @override
  String get hostRelay => 'Релей';

  @override
  String get hostRelayFieldHelp =>
      'Адрес публичного сервера с включённым релеем';

  @override
  String hostDirectOn(String url) {
    return 'Прямой доступ через роутер: $url';
  }

  @override
  String get hostDirectOff =>
      'Прямого доступа нет: роутер не пробросил порт 443, всё идёт через релей.';

  @override
  String get errorNotRelay => 'Этот сервер не работает релеем';

  @override
  String get presenceOnline => 'в сети';

  @override
  String get presenceOnlinePhone => 'в сети с телефона';

  @override
  String get presenceIdle => 'спит';

  @override
  String get presenceBusy => 'занят';

  @override
  String get presenceDnd => 'не беспокоить';

  @override
  String presenceLastSeen(String when) {
    return 'был(а) в сети $when';
  }

  @override
  String lastSeenYesterday(String time) {
    return 'вчера в $time';
  }

  @override
  String lastSeenDate(String date, String time) {
    return '$date в $time';
  }

  @override
  String get statusTitle => 'Статус';

  @override
  String get statusOnline => 'В сети';

  @override
  String get statusBusy => 'Занят';

  @override
  String get statusDnd => 'Не беспокоить';

  @override
  String get statusInvisible => 'Невидимка';

  @override
  String get statusBusyNote => 'Другие видят, что вы заняты';

  @override
  String get statusDndNote => 'Вы не получаете уведомления';

  @override
  String get statusInvisibleNote => 'Другие видят вас не в сети';

  @override
  String statusUntil(String time) {
    return 'До $time';
  }

  @override
  String get statusFor15Minutes => 'На 15 минут';

  @override
  String get statusFor1Hour => 'На 1 час';

  @override
  String get statusFor8Hours => 'На 8 часов';

  @override
  String get statusFor24Hours => 'На 24 часа';

  @override
  String get statusFor3Days => 'На 3 дня';

  @override
  String get statusForever => 'Навсегда';

  @override
  String get statusDescription =>
      '«Не беспокоить» выключает уведомления. Невидимку все видят не в сети, и отметки о прочтении не видны.';

  @override
  String get privacyTitle => 'Конфиденциальность';

  @override
  String get privacyShowOnline => 'Кто видит, что я в сети';

  @override
  String get privacyShowOnlineDescription =>
      'И когда вы заходили последний раз. Исключения — в меню контакта.';

  @override
  String get privacyShowAll => 'Все знакомые';

  @override
  String get privacyShowContacts => 'Контакты';

  @override
  String get privacyShowNobody => 'Никто';

  @override
  String get privacyReceipts => 'Отметки о прочтении';

  @override
  String get privacyReceiptsDescription =>
      'Собеседники видят, что вы прочитали их сообщения';

  @override
  String get personShowOnline => 'Всегда показывать, что я в сети';

  @override
  String get personHideOnline => 'Убрать из исключений «в сети»';

  @override
  String get msgRead => 'Прочитано';

  @override
  String get msgDelivered => 'Отправлено';

  @override
  String galleryCounter(int n, int total) {
    return '$n из $total';
  }

  @override
  String get fileOpen => 'Открыть';

  @override
  String get audioPlay => 'Играть';

  @override
  String get audioPause => 'Пауза';

  @override
  String get playbackPrevious => 'Предыдущее';

  @override
  String get playbackNext => 'Следующее';

  @override
  String get playbackSpeed => 'Скорость';

  @override
  String get playbackVoice => 'Голосовое';

  @override
  String get playbackOpen => 'К сообщению';

  @override
  String playbackTimes(double times) {
    final intl.NumberFormat timesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String timesString = timesNumberFormat.format(times);

    return '$timesString×';
  }

  @override
  String get attachTitle => 'Отправить файлы';

  @override
  String get attachCaption => 'Подпись';

  @override
  String get attachSend => 'Отправить';

  @override
  String get attachRemove => 'Убрать';

  @override
  String get sendSilent => 'Отправить без звука';

  @override
  String get sendSchedule => 'Отложить…';

  @override
  String get sendDisappearing => 'Исчезающее сообщение…';

  @override
  String get scheduleInHour => 'Через час';

  @override
  String get scheduleTonight => 'Сегодня в 20:00';

  @override
  String get scheduleTomorrow => 'Завтра в 9:00';

  @override
  String get schedulePick => 'Выбрать дату и время…';

  @override
  String get scheduleInPast => 'Это время уже прошло';

  @override
  String scheduleDone(String when) {
    return 'Отправится $when';
  }

  @override
  String get scheduledTitle => 'Отложенные сообщения';

  @override
  String scheduledCount(int count) {
    return 'Отложенные: $count';
  }

  @override
  String get scheduledCancel => 'Отменить отправку';

  @override
  String get scheduledUnreadable => 'Сообщение';

  @override
  String scheduleWhen(String date, String time) {
    return '$date в $time';
  }

  @override
  String durSeconds(int n) {
    return '$n с';
  }

  @override
  String durMinutes(int n) {
    return '$n мин';
  }

  @override
  String durHours(int n) {
    return '$n ч';
  }

  @override
  String get msgDisappearing => 'Исчезающее сообщение';

  @override
  String msgDisappearsAfter(String time) {
    return 'Исчезнет через $time после прочтения';
  }

  @override
  String msgDisappearsIn(String time) {
    return 'Исчезнет через $time';
  }

  @override
  String get msgDisappeared => 'Сообщение исчезло';

  @override
  String get msgSilent => 'Без звука';

  @override
  String get composerEmoji => 'Эмодзи и стикеры';

  @override
  String get emojiSearch => 'Найти эмодзи';

  @override
  String get panelEmoji => 'Эмодзи';

  @override
  String get panelStickers => 'Стикеры';

  @override
  String get stickerNewPack => 'Новый набор';

  @override
  String get stickerPackName => 'Название набора';

  @override
  String get stickerPickImages => 'Добавить картинки';

  @override
  String get stickerHint => 'PNG, WebP или GIF до 512 КБ, до 120 в наборе';

  @override
  String get stickerCreate => 'Создать';

  @override
  String get stickerSave => 'Сохранить';

  @override
  String get stickerEditPack => 'Изменить набор';

  @override
  String get stickerRemovePack => 'Убрать набор';

  @override
  String get stickerDeletePack => 'Удалить полностью';

  @override
  String stickerDeletePackTitle(String name) {
    return 'Удалить набор «$name» полностью?';
  }

  @override
  String get stickerDeletePackText =>
      'Набор и его файлы сотрутся с сервера. Уже отправленные из него стикеры перестанут показываться в чатах, и у тех, кто добавил набор себе, тоже.';

  @override
  String get stickerRemove => 'Убрать стикер';

  @override
  String stickerAddPack(String name) {
    return 'Добавить набор «$name»';
  }

  @override
  String get stickerImporting => 'Добавляю стикеры';

  @override
  String get stickerImportPaused =>
      'Сервер просит сделать перерыв. Повторите позже: загруженные стикеры не потеряются';

  @override
  String stickerImported(int done, int total) {
    return '$done из $total';
  }

  @override
  String stickerAdded(String name) {
    return 'Набор «$name» добавлен';
  }

  @override
  String get stickerHave => 'Набор уже у вас';

  @override
  String get stickerNoPacks =>
      'Наборов пока нет. Создайте свой или добавьте набор из полученного стикера.';

  @override
  String stickerCount(int count) {
    return 'Стикеров: $count';
  }

  @override
  String get msgSticker => 'Стикер';

  @override
  String get youtubeOpen => 'Открыть на YouTube';

  @override
  String get navSpaces => 'Серверы';

  @override
  String get spacesTitle => 'Серверы';

  @override
  String get spacesEmpty =>
      'Серверов пока нет. Создайте свой или войдите по ссылке-приглашению.';

  @override
  String get spaceNew => 'Новый сервер';

  @override
  String get spaceNewHint =>
      'Сразу появятся каналы «общий» и «Голосовой». Друзей зовите ссылкой-приглашением.';

  @override
  String get spaceName => 'Название';

  @override
  String get spaceCreate => 'Создать';

  @override
  String get spaceJoin => 'Войти по приглашению';

  @override
  String get spaceJoinLink => 'Ссылка-приглашение';

  @override
  String get spaceJoinAction => 'Войти';

  @override
  String spaceJoinAsk(String server) {
    return 'Вас пригласили на сервер $server. Войти?';
  }

  @override
  String get spaceJoinBadLink => 'Это не приглашение на сервер с каналами';

  @override
  String get spaceJoinBadCode => 'Приглашение устарело или неверно';

  @override
  String get spaceInvite => 'Пригласить';

  @override
  String get spaceInviteText =>
      'Отправьте ссылку друзьям: по ней можно войти на сервер, даже если вы не в контактах.';

  @override
  String get spaceInviteCopy => 'Скопировать';

  @override
  String get spaceInviteCopied => 'Ссылка скопирована';

  @override
  String get spaceInviteRenew => 'Новая ссылка';

  @override
  String get spaceInviteRenewed => 'Прежняя ссылка больше не действует';

  @override
  String get spaceRename => 'Переименовать сервер';

  @override
  String get spaceLeave => 'Покинуть сервер';

  @override
  String spaceLeaveAsk(String name) {
    return 'Покинуть сервер «$name»? Вернуться можно только по новому приглашению.';
  }

  @override
  String get spaceMembers => 'Участники сервера';

  @override
  String get spaceAdminOnly => 'Это может только админ сервера';

  @override
  String get spacePickChannel => 'Выберите канал';

  @override
  String get channelNew => 'Новый канал';

  @override
  String get channelName => 'Название канала';

  @override
  String get channelVoice => 'Голосовой канал';

  @override
  String get channelPrivate => 'Закрытый: только выбранные участники и админы';

  @override
  String get channelUp => 'Выше';

  @override
  String get channelDown => 'Ниже';

  @override
  String get channelRename => 'Переименовать канал';

  @override
  String get channelSave => 'Сохранить';

  @override
  String get channelVoiceHint =>
      'Голосовой канал: нажмите на звонок, чтобы войти';

  @override
  String get callWatch => 'Смотреть';

  @override
  String get callUnwatch => 'Не смотреть';

  @override
  String get callVolume => 'Громкость';

  @override
  String callVolumePercent(int value) {
    return '$value%';
  }

  @override
  String get callVolumeReset => 'Как было';

  @override
  String get callBoard => 'Доска';

  @override
  String get callBoardOpen => 'Открыть доску';

  @override
  String get callBoardClose => 'Закрыть доску';

  @override
  String get callDraw => 'Рисовать';

  @override
  String get callDrawStop => 'Перестать рисовать';

  @override
  String get callDrawUndo => 'Отменить моё последнее действие (Ctrl+Z)';

  @override
  String get callDrawClear => 'Очистить всё у всех';

  @override
  String get drawPen => 'Ручка — линия остаётся';

  @override
  String get drawMarker => 'Маркер — широкая полупрозрачная линия';

  @override
  String get drawLine => 'Линия';

  @override
  String get drawArrow => 'Стрелка';

  @override
  String get drawRect => 'Прямоугольник';

  @override
  String get drawEllipse => 'Овал';

  @override
  String get drawEraser =>
      'Ластик — стирает то, по чему проведёте (закреплённое не стирается)';

  @override
  String get callRecord => 'Запись';

  @override
  String get callRecordAsking => 'Спрашиваем участников…';

  @override
  String callRecordForbidden(String names) {
    return 'Запись запретил(а): $names';
  }

  @override
  String get callRecordUnsupported =>
      'Запись звонка пока работает только в программе для Windows';

  @override
  String get callRecording => 'Идёт запись';

  @override
  String callRecordingBy(String names) {
    return 'Записывает: $names';
  }

  @override
  String callRecordAsk(String name) {
    return '$name хочет записать звонок';
  }

  @override
  String callRecordAskVoice(String name) {
    return '$name записывает трансляцию. Разрешить записать и ваш голос?';
  }

  @override
  String get callRecordAllow => 'Разрешить';

  @override
  String get callRecordDeny => 'Запретить';

  @override
  String get callRecordSaved =>
      'Запись сохранена: Загрузки → KokshaDownloads → Recordings';

  @override
  String callRecordStoppedBy(String name) {
    return '$name запрещает запись — запись остановлена и сохранена';
  }

  @override
  String get callRecordDeclined => 'Не все участники разрешили запись';

  @override
  String get callRecordFailed => 'Не удалось записать звонок';

  @override
  String get privacyNoRec => 'Запрещать запись звонков со мной';

  @override
  String get privacyNoRecDescription =>
      'Пока вы в звонке, другие не смогут его записать';

  @override
  String get errorRecord => 'Запись звонка не удалась';

  @override
  String get callControl => 'Управлять';

  @override
  String get callControlStop => 'Перестать управлять';

  @override
  String get callControlWaiting => 'Ждём разрешения…';

  @override
  String callControlAsk(String name) {
    return '$name хочет управлять вашим экраном';
  }

  @override
  String get callControlAllow => 'Разрешить';

  @override
  String get callControlDeny => 'Запретить';

  @override
  String callControlledBy(String name) {
    return '$name управляет вашим экраном';
  }

  @override
  String callControllingHint(String name) {
    return 'Вы управляете экраном: $name';
  }

  @override
  String get callControlRevoke => 'Остановить';

  @override
  String callControlDenied(String name) {
    return '$name не разрешил(а) управлять';
  }

  @override
  String callControlUnsupported(String name) {
    return 'У $name управление недоступно (пока только в программе для Windows)';
  }

  @override
  String callControlTimeout(String name) {
    return '$name не ответил(а)';
  }

  @override
  String get callControlEnded => 'Управление закончилось';

  @override
  String get callMini => 'Маленькое окно поверх всех';

  @override
  String get callMiniExit => 'Вернуть окно';

  @override
  String get commonDone => 'Готово';

  @override
  String get themeEditor => 'Редактор темы';

  @override
  String get themeEditorDescription =>
      'Каждый цвет и скругление по отдельности';

  @override
  String get themeEditorChanged =>
      'Тема изменена — поправки лежат поверх выбранной темы';

  @override
  String get themeEditorOpen => 'Открыть';

  @override
  String get themeGroupSurfaces => 'Фон и панели';

  @override
  String get themeGroupText => 'Текст';

  @override
  String get themeGroupAccent => 'Кнопки, ссылки и выбранное';

  @override
  String get themeGroupStates => 'Статусы и сигналы';

  @override
  String get themeColorBackground => 'Фон окна';

  @override
  String get themeColorSurface => 'Панели и карточки';

  @override
  String get themeColorSurfaceRaised => 'Поля, меню, кнопки';

  @override
  String get themeColorHover => 'Наведение';

  @override
  String get themeColorActive => 'Выбранная строка';

  @override
  String get themeColorBorder => 'Рамки';

  @override
  String get themeColorBorderStrong => 'Заметные рамки';

  @override
  String get themeColorText => 'Текст';

  @override
  String get themeColorTextStrong => 'Заголовки';

  @override
  String get themeColorTextMuted => 'Подписи';

  @override
  String get themeColorTextFaint => 'Подсказки';

  @override
  String get themeColorLink => 'Ссылки';

  @override
  String get themeColorAccent => 'Акцент';

  @override
  String get themeColorAccentHover => 'Акцент при наведении';

  @override
  String get themeColorOnAccent => 'Текст на акценте';

  @override
  String get themeColorSuccess => 'Успех';

  @override
  String get themeColorDanger => 'Опасность';

  @override
  String get themeColorWarning => 'Предупреждение';

  @override
  String get themeColorReset => 'Вернуть цвет темы';

  @override
  String get themeRadius => 'Скругление углов';

  @override
  String get themeTextScale => 'Размер текста';

  @override
  String get themeCopy => 'Скопировать тему';

  @override
  String get themeCopied =>
      'Тема скопирована — её можно вставить на другом устройстве или отправить другу';

  @override
  String get themePaste => 'Вставить тему';

  @override
  String get themePasteInvalid => 'В буфере обмена нет темы';

  @override
  String get themeResetAll => 'Сбросить всё';

  @override
  String get colorHue => 'Оттенок';

  @override
  String get colorSaturation => 'Насыщенность';

  @override
  String get colorBrightness => 'Яркость';

  @override
  String get settingsSectionStorage => 'Память и кэш';

  @override
  String get settingCacheLimit => 'Кэш файлов на устройстве';

  @override
  String get settingCacheLimitDescription =>
      'Открытые картинки, звук и файлы хранятся расшифрованными, чтобы не скачивать их снова. Сверх предела стираются те, что давно не открывали';

  @override
  String get cacheLimitNone => 'Без предела';

  @override
  String get storageCache => 'Кэш на этом устройстве';

  @override
  String storageCacheSize(String size) {
    return 'Занято $size';
  }

  @override
  String get storageCounting => 'Считаю…';

  @override
  String get storageCacheClear => 'Очистить';

  @override
  String get storageCacheCleared => 'Кэш очищен';

  @override
  String get storageServer => 'Мои файлы на сервере';

  @override
  String storageServerUsed(String used) {
    return 'Загружено $used';
  }

  @override
  String storageServerUsedOf(String used, String quota) {
    return 'Загружено $used из $quota';
  }

  @override
  String get storageServerFailed => 'Не удалось узнать у сервера';

  @override
  String get storageServerFiles => 'Мои файлы';

  @override
  String get storageServerEmpty => 'Вы ещё ничего не загружали на этот сервер';

  @override
  String get storageServerHint =>
      'Здесь всё, что вы загрузили на свой сервер. Удалённый файл никто больше не сможет открыть, сообщения с ним останутся.';

  @override
  String get storageOrderNewest => 'Сначала новые';

  @override
  String get storageOrderLargest => 'Сначала большие';

  @override
  String storageKindSticker(String emoji) {
    return 'Стикер $emoji';
  }

  @override
  String storageKindPack(String name) {
    return 'Набор стикеров «$name»';
  }

  @override
  String get storageUnknownFile =>
      'Файл без имени (сообщение удалено или с другого устройства)';

  @override
  String storageFileLine(String name, String size, String date) {
    return '$name — $size, $date';
  }

  @override
  String get storageDeleteSelected => 'Удалить выбранные';

  @override
  String storageDeleteSelectedSize(int count, String size) {
    return 'Удалить выбранные ($count, $size)';
  }

  @override
  String get storageDeleteTitle => 'Удалить файлы с сервера?';

  @override
  String get storageDeleteWarning =>
      'Их больше нельзя будет открыть ни вам, ни собеседникам. Это не отменить.';

  @override
  String get monthsGenitive =>
      'января,февраля,марта,апреля,мая,июня,июля,августа,сентября,октября,ноября,декабря';

  @override
  String birthdayDate(int day, String month) {
    return '$day $month';
  }

  @override
  String birthdayToday(String name) {
    return '$name 🎂';
  }

  @override
  String get profileBirthday => 'День рождения';

  @override
  String get profileBirthdayDescription =>
      'Без года. Видят все, кто видит ваш профиль; в этот день рядом с именем будет тортик.';

  @override
  String get profileBirthdayNone => 'Не указан';

  @override
  String get profileBirthdaySet => 'Указать';

  @override
  String get profileBirthdayChange => 'Изменить';

  @override
  String get profileBirthdayRemove => 'Убрать';

  @override
  String get profileBirthdayInput => 'День и месяц';

  @override
  String get profileBirthdayHint => '17.04';

  @override
  String get profileBirthdayInvalid =>
      'Нет такой даты: напишите день и месяц, например 17.04';

  @override
  String get personCardTitle => 'Профиль';

  @override
  String get personBirthday => 'День рождения';

  @override
  String get personNoteLabel => 'Заметка';

  @override
  String get personCommonNone => 'Общих групп и серверов нет';

  @override
  String get personCommonFailed => 'Не удалось узнать';

  @override
  String get personCommonGroup => 'Группа';

  @override
  String get personCommonSpace => 'Сервер';

  @override
  String get secretStart => 'Секретный чат';

  @override
  String secretWith(String name) {
    return 'Секретный: $name';
  }

  @override
  String get secretWaiting => 'Ждём согласия';

  @override
  String secretWaitingLong(String name) {
    return 'Приглашение отправлено. Чат откроется, когда $name согласится.';
  }

  @override
  String get secretInvites => 'Зовёт в секретный чат';

  @override
  String secretInvite(String name) {
    return '$name зовёт вас в секретный чат.';
  }

  @override
  String get secretInviteShort => 'Зовёт в секретный чат';

  @override
  String get secretOpen => 'Сквозное шифрование, ничего не сохраняется';

  @override
  String get secretHint =>
      'Сообщения идут напрямую между двумя устройствами и нигде не сохраняются. Чат закроется, когда кто-то из вас его закроет или выйдет из сети.';

  @override
  String get secretClosed => 'Чат закрыт';

  @override
  String get secretClosedLong =>
      'Секретный чат закрыт, сообщения стёрты у обоих.';

  @override
  String get secretAccept => 'Открыть чат';

  @override
  String get secretDecline => 'Отказаться';

  @override
  String get secretCloseChat => 'Закрыть чат';

  @override
  String get secretCancel => 'Отозвать';

  @override
  String get secretDismiss => 'Убрать';

  @override
  String get secretComposerHint => 'Секретное сообщение';

  @override
  String get secretTtlOff => 'Не исчезают';

  @override
  String secretTtlAfter(String time) {
    return 'Исчезнет через $time';
  }

  @override
  String errorP2p(String reason) {
    return 'Не удалось передать файл напрямую: $reason';
  }

  @override
  String get p2pAttachDirect => 'Передать напрямую, без загрузки на сервер';

  @override
  String p2pAttachRow(String size) {
    return '$size · напрямую';
  }

  @override
  String get p2pAttachHint =>
      'Файл качают прямо с вашего устройства: программа должна быть запущена, а файл — оставаться на месте. Собеседники увидят ваш IP-адрес.';

  @override
  String p2pFile(String size) {
    return '$size · напрямую';
  }

  @override
  String p2pSearching(String size) {
    return '$size · ищем, у кого скачать';
  }

  @override
  String p2pConnecting(String size) {
    return '$size · соединяемся';
  }

  @override
  String p2pUnreachable(String size) {
    return '$size · соединиться напрямую не удаётся, пробуем ещё';
  }

  @override
  String p2pSpeed(String speed) {
    return '$speed/с';
  }

  @override
  String p2pProgress(String done, String size, int peers) {
    return '$done из $size · раздают: $peers';
  }

  @override
  String p2pSeeding(String size) {
    return '$size · раздаётся';
  }

  @override
  String p2pUploading(String size, int peers) {
    return '$size · скачивают: $peers';
  }

  @override
  String p2pFailed(String size) {
    return '$size · скачать не удалось';
  }

  @override
  String p2pLost(String size) {
    return '$size · файл перемещён или удалён';
  }

  @override
  String get p2pDownload => 'Скачать';

  @override
  String get p2pCancel => 'Остановить скачивание';

  @override
  String get p2pSeedStop => 'Не раздавать';

  @override
  String get p2pSeedStart => 'Раздавать';

  @override
  String get windowOpenChat => 'Открыть в отдельном окне';

  @override
  String get windowOpenStream => 'В отдельное окно';

  @override
  String get windowOnTop => 'Поверх всех окон';

  @override
  String get windowOnTopOff => 'Больше не держать поверх окон';

  @override
  String get windowReturn => 'Вернуть в главное окно';

  @override
  String get windowScreenAway => 'Трансляция в отдельном окне';

  @override
  String get windowCameraAway => 'Камера в отдельном окне';

  @override
  String get windowBack => 'Вернуть сюда';

  @override
  String get themeColorBubbleMine => 'Мои сообщения';

  @override
  String get themeColorBubbleTheirs => 'Чужие сообщения';

  @override
  String get themeColorBubbleText => 'Текст сообщений';

  @override
  String get themeColorBubbleMeta => 'Время в чужих сообщениях';

  @override
  String get themeColorBubbleMetaMine => 'Время в моих сообщениях';

  @override
  String get themeColorRead => 'Галочки «прочитано»';

  @override
  String get themeColorChatBackground => 'Фон переписки';

  @override
  String get themeColorOnline => 'Надпись «в сети»';

  @override
  String get themeColorSleeping => 'Точка «спит»';

  @override
  String get themeColorScroll => 'Полоса прокрутки';

  @override
  String get themeGroupChat => 'Окно чата';

  @override
  String get sideMenu => 'Меню';

  @override
  String get sideMenuClose => 'Закрыть меню';

  @override
  String get sideSearch => 'Поиск';

  @override
  String get sideCompose => 'Новый чат';

  @override
  String get sideNewDm => 'Новый личный чат';

  @override
  String get sideNewGroup => 'Новая группа';

  @override
  String get sideFindPerson => 'Найти человека';

  @override
  String get sideCreateGroup => 'Создать группу';

  @override
  String get sideCreateSpace => 'Создать сервер';

  @override
  String get sideJoinSpace => 'Вступить по приглашению';

  @override
  String get sideInviteFriend => 'Пригласить друга';

  @override
  String get sideNight => 'Ночной режим';

  @override
  String get sideSaved => 'Избранное';

  @override
  String get sideSearchChats => 'Чаты';

  @override
  String get sideSearchPeople => 'Люди';

  @override
  String get sideSearchMessages => 'Сообщения';

  @override
  String get sideSearchNothing => 'Ничего не нашлось';

  @override
  String get inviteFriendText =>
      'Отправьте ссылку другу: он зарегистрируется по ней и сразу окажется у вас в контактах. Если аккаунт у него уже есть, ссылка просто добавит вас друг к другу.';

  @override
  String inviteFriendMessage(String link) {
    return 'Напиши мне в Koksha: $link';
  }

  @override
  String get inviteFriendCopy => 'Скопировать приглашение';

  @override
  String get inviteFriendCopied => 'Приглашение скопировано';

  @override
  String previewMine(String text) {
    return 'Вы: $text';
  }

  @override
  String get dayToday => 'Сегодня';

  @override
  String get dayYesterday => 'Вчера';

  @override
  String dayDate(int day, String month) {
    return '$day $month';
  }

  @override
  String dayDateYear(int day, String month, int year) {
    return '$day $month $year';
  }

  @override
  String get timelineNew => 'Новые сообщения';

  @override
  String get timelineToBottom => 'К последнему сообщению';

  @override
  String channelWelcome(String name) {
    return 'Добро пожаловать в #$name';
  }

  @override
  String get channelWelcomeText => 'Это начало канала.';

  @override
  String composerHintTo(String name) {
    return 'Написать $name';
  }

  @override
  String composerHintChannel(String name) {
    return 'Написать в #$name';
  }

  @override
  String get composerStickers => 'Стикеры';

  @override
  String get msgReact => 'Поставить реакцию';

  @override
  String get msgReactMore => 'Другие реакции';

  @override
  String get chatMore => 'Ещё';

  @override
  String get roomInfo => 'О группе';

  @override
  String get personInfo => 'Профиль';

  @override
  String get channelsText => 'Текстовые каналы';

  @override
  String get channelsVoice => 'Голосовые каналы';

  @override
  String get spacesBack => 'Все серверы';

  @override
  String get userSettings => 'Настройки';

  @override
  String get spaceMenu => 'Меню сервера';

  @override
  String logoutAsk(String address) {
    return 'Выйти из $address на этом устройстве? Переписка на нём сотрётся, в другой раз понадобится пароль.';
  }

  @override
  String get settingsLogout => 'Выйти';

  @override
  String accountsLogoutConfirm(String address) {
    return 'Выйти из $address на этом устройстве? Переписка останется на сервере, понадобится пароль.';
  }

  @override
  String get authTagline => 'Мессенджер для своих';

  @override
  String get authLoginSubmit => 'Войти';

  @override
  String get contactsSearchLabel => 'Поиск людей';

  @override
  String get callSoundOff => 'Выключить звук показа';

  @override
  String get callSoundOn => 'Включить звук';

  @override
  String get callFullscreen => 'На весь экран';

  @override
  String get callFullscreenExit => 'Выйти из полного экрана';

  @override
  String get callNobody => 'Сейчас тут никого';

  @override
  String get callJoinAction => 'Присоединиться';

  @override
  String get voiceConnected => 'Голос подключён';

  @override
  String get voiceElsewhere => 'Вы в звонке с другого устройства';

  @override
  String get voiceMoveHere => 'Присоединиться отсюда';

  @override
  String voiceIn(String name) {
    return 'Звонок: $name';
  }

  @override
  String get voiceChatShow => 'Чат голосового канала';

  @override
  String get voiceChatHide => 'Скрыть чат';

  @override
  String get callExpand => 'Развернуть звонок';

  @override
  String get callCollapse => 'Вернуть сообщения вниз';

  @override
  String get callChatShow => 'Показать чат';

  @override
  String membersOnline(int count) {
    return 'В сети — $count';
  }

  @override
  String membersOffline(int count) {
    return 'Не в сети — $count';
  }

  @override
  String get membersExpand => 'Показать список с именами';

  @override
  String get membersCollapse => 'Свернуть до аватарок';

  @override
  String membersCountOnline(String members, int online) {
    return '$members, $online в сети';
  }

  @override
  String callYouNamed(String name) {
    return '$name (вы)';
  }

  @override
  String get avatarBadFile => 'Не получилось открыть картинку';

  @override
  String get avatarCrop => 'Кадрирование';

  @override
  String get avatarPreview => 'Так будет видно:';

  @override
  String get avatarCropHint =>
      'Перетаскивай картинку мышкой, приближай колесом или ползунком.';

  @override
  String get avatarDone => 'Готово';

  @override
  String get avatarPick => 'Загрузить картинку';

  @override
  String get avatarChange => 'Сменить картинку';

  @override
  String get avatarRemove => 'Убрать';

  @override
  String get profilePhotoSet => 'Загрузить фото';

  @override
  String get profilePhotoChange => 'Сменить фото';

  @override
  String get msgRoomAvatar => 'Новая картинка';

  @override
  String roomAvatarBy(String who) {
    return '$who меняет картинку';
  }

  @override
  String get groupEdit => 'Изменить группу';

  @override
  String get roomPeek => 'Прочитать незаметно';

  @override
  String get peekChip => 'Незаметно';

  @override
  String get peekHint =>
      'Собеседник не увидит, что его прочитали. Нажми, чтобы отметить прочитанным';

  @override
  String get msgPin => 'Закрепить';

  @override
  String get msgUnpin => 'Открепить';

  @override
  String get msgPinned => 'Закреплено';

  @override
  String get pinDone => 'Сообщение закреплено';

  @override
  String get pinRemoved => 'Сообщение откреплено';

  @override
  String get pinLimit =>
      'Закреплять здесь может админ, и не больше 50 сообщений';

  @override
  String get pinTitle => 'Закреплённое сообщение';

  @override
  String pinTitleOf(int n, int count) {
    return 'Закреплённое $n из $count';
  }

  @override
  String get pinsAll => 'Все закреплённые';

  @override
  String get pinsTitle => 'Закреплённые сообщения';

  @override
  String get pinsEmpty => 'Закреплённых сообщений нет.';

  @override
  String get jumpNotFound => 'Сообщение не нашлось';

  @override
  String get accentTitle => 'Акцентный цвет';

  @override
  String get accentDefault => 'По умолчанию';

  @override
  String get accentCustom => 'Свой цвет';

  @override
  String get backdropTitle => 'Фон чатов';

  @override
  String get callBackdropTitle => 'Фон звонка';

  @override
  String get backdropGradient => 'Градиент';

  @override
  String get backdropPlain => 'Однотон';

  @override
  String get backdropDots => 'Точки';

  @override
  String get backdropWaves => 'Полосы';

  @override
  String get backdropImage => 'Картинка';

  @override
  String get backdropPickOther => 'Выбрать другую картинку';

  @override
  String get backdropColor => 'Цвет фона';

  @override
  String get backdropLikeTheme => 'Как в теме';

  @override
  String get backdropDotsColor => 'Цвет точек';

  @override
  String get backdropWavesColor => 'Цвет полос';

  @override
  String get backdropMarkStrength => 'Заметность';

  @override
  String get gradAccent => 'Как акцент';

  @override
  String get gradSunset => 'Закат';

  @override
  String get gradSea => 'Море';

  @override
  String get gradFire => 'Огонь';

  @override
  String get gradNeon => 'Неон';

  @override
  String get gradSummer => 'Лето';

  @override
  String get gradGraphite => 'Графит';

  @override
  String get gradPeach => 'Персик';

  @override
  String get gradFirst => 'Цвет 1';

  @override
  String get gradSecond => 'Цвет 2';

  @override
  String get gradStrength => 'Яркость градиента';

  @override
  String get fontTitle => 'Шрифт';

  @override
  String get fontSystem => 'Системный';

  @override
  String get bubbleRadiusTitle => 'Скругление сообщений';

  @override
  String get compactTitle => 'Компактный список чатов';

  @override
  String get compactHint => 'Помещается больше чатов на экран';

  @override
  String get appearanceHint =>
      'Ширину списка чатов можно менять, потянув за край. Оформление хранится на этом устройстве.';

  @override
  String get appearanceReset => 'Сбросить оформление';

  @override
  String pixels(int n) {
    return '$n px';
  }

  @override
  String percent(int n) {
    return '$n%';
  }

  @override
  String get secretAttach => 'Прикрепить файл';

  @override
  String get settingMicrophone => 'Микрофон';

  @override
  String get settingSpeaker => 'Вывод звука';

  @override
  String get settingCamera => 'Камера';

  @override
  String get deviceDefault => 'По умолчанию';

  @override
  String get deviceMissing => 'Выбранное устройство отключено';

  @override
  String get stickersHint =>
      'Картинки PNG, WebP или GIF. Свои наборы можно менять, чужие добавляются нажатием на стикер в чате.';

  @override
  String get sharedMedia => 'Медиа';

  @override
  String get sharedFiles => 'Файлы';

  @override
  String get sharedAudio => 'Аудио';

  @override
  String get sharedLinks => 'Ссылки';

  @override
  String get sharedEmpty => 'Здесь пока ничего нет';

  @override
  String get sharedMore => 'Искать раньше';

  @override
  String get callSoundOnly => 'Только звук';

  @override
  String get spaceInviteWho => 'Кого позвать';

  @override
  String get settingCallVolume => 'Громкость звонка';

  @override
  String get settingMicGain => 'Усиление микрофона';

  @override
  String decibels(String value) {
    return '$value дБ';
  }

  @override
  String get micTestTitle => 'Громкость микрофона';

  @override
  String get micListen => 'Слышать себя';

  @override
  String get micListenStop => 'Хватит';

  @override
  String get screenModeTitle => 'Что передавать';

  @override
  String get screenModeBoth => 'Видео и звук';

  @override
  String get screenModeVideo => 'Только видео';

  @override
  String get screenModeSound => 'Только звук';

  @override
  String get screenSoundScreen =>
      'Звук — всё, что играет на компьютере, кроме звонка.';

  @override
  String get screenSoundWindow => 'Звук — только этой программы.';

  @override
  String get screenVideoOnlyNote => 'Зрители не услышат звук компьютера.';

  @override
  String get callScreenChoose => 'Выберите экран или окно';

  @override
  String get screenQualityTitle => 'Что важнее';

  @override
  String get screenQualitySharp => 'Чёткость';

  @override
  String get screenQualitySmooth => 'Плавность';

  @override
  String get screenQualityEconomy => 'Экономия';

  @override
  String get screenQualitySharpNote =>
      'Текст, код, браузер, рисование. До 1440p, до 30 кадров.';

  @override
  String get screenQualitySmoothNote => 'Игры и видео. 1080p, 60 кадров.';

  @override
  String get screenQualityEconomyNote =>
      'Слабый интернет у вас или у друзей. 720p, 30 кадров.';

  @override
  String get settingOwnPreview => 'Показывать мне мою трансляцию';

  @override
  String get settingOwnPreviewDescription =>
      'Зрители видят её в любом случае. Без неё компьютер меньше нагружен.';

  @override
  String get ownPreviewHide => 'Скрыть предпросмотр у меня';

  @override
  String get ownPreviewHidden => 'Предпросмотр скрыт';

  @override
  String get ownPreviewHiddenNote => 'Зрители видят трансляцию как обычно';

  @override
  String get ownPreviewShow => 'Показать';

  @override
  String get settingCardDecoding => 'Декодировать трансляции на видеокарте';

  @override
  String get settingCardDecodingDescription =>
      'Процессор меньше нагружен. Выключите, если картинка трансляций портится.';

  @override
  String get screenCodecTitle => 'Кодек';

  @override
  String screenCodecMissing(String name) {
    return '$name (не поддерживается)';
  }

  @override
  String get screenCodecAuto => 'Авто';

  @override
  String get screenCodecAutoNote =>
      'Кодирует видеокарта, а если не умеет, то VP9.';

  @override
  String get screenCodecVp9Note =>
      'Чётко при том же трафике, но нагружает процессор.';

  @override
  String get screenCodecAv1Note =>
      'Ещё чётче, но только при прямом соединении, остальные получают H.264 или VP9. Если видеокарта не кодирует AV1, сильно нагружает процессор.';

  @override
  String get screenCodecH264Note =>
      'Кодирует видеокарта, если умеет. Картинка чуть мыльнее.';

  @override
  String get screenCodecVp8Note => 'Самый совместимый, но и самый «мыльный».';

  @override
  String get screenVideoPause => 'Выключить картинку';

  @override
  String get screenVideoResume => 'Включить картинку';

  @override
  String get screenSoundPause => 'Выключить звук';

  @override
  String get screenSoundResume => 'Включить звук';

  @override
  String get screenOptions => 'Управление показом';

  @override
  String get screenChange => 'Изменить окно и настройки';

  @override
  String get screenChangeTitle => 'Изменить трансляцию';

  @override
  String get screenChangeApply => 'Применить';

  @override
  String get screenSoundOnlyOf => 'Транслирует только звук';

  @override
  String get screenSoundOnlyMine => 'Вы транслируете только звук';

  @override
  String get streamSlowMine => 'Вашего интернета не хватает для трансляции';

  @override
  String get streamSlowSharer => 'Плохая связь с показывающим';

  @override
  String get streamSlowComputer => 'Компьютер показывающего не успевает';

  @override
  String get streamSlowMyComputer => 'Ваш компьютер не успевает';

  @override
  String get streamSlowViewer =>
      'Качество снижено: у зрителя медленный интернет';

  @override
  String get streamSlowServer => 'Канал сервера занят другими трансляциями';

  @override
  String get settingDirectStreams => 'Трансляции напрямую';

  @override
  String get settingDirectStreamsDescription =>
      'В личных звонках и группах до 5 человек трансляция идёт от участника к участнику, мимо сервера. Участники видят IP-адреса друг друга.';

  @override
  String get settingDirectStreamsBig =>
      'Напрямую на серверах и в больших группах';

  @override
  String get settingDirectStreamsBigDescription =>
      'Другие, даже незнакомые, узнают ваш IP-адрес, а каждый зритель нагружает интернет показывающего.';

  @override
  String get directTitle => 'Путь';

  @override
  String get directWay => 'Напрямую';

  @override
  String get directServer => 'Через сервер';

  @override
  String get directWayNote => 'Мимо сервера, до 4 зрителей.';

  @override
  String get directServerNote => 'IP-адреса участников скрыты.';

  @override
  String get directShareTitle => 'Показывать напрямую?';

  @override
  String directShareText(int speed) {
    return 'Зрители узнают ваш IP-адрес, а вы их. Каждый зритель займёт до $speed Мбит/с вашей отдачи.';
  }

  @override
  String get directWatchTitle => 'Смотреть напрямую?';

  @override
  String directWatchText(String name) {
    return '$name показывает напрямую, мимо сервера. Вы узнаете IP-адреса друг друга.';
  }

  @override
  String get screenVideoOffByMe => 'Видео трансляции выключено вами';

  @override
  String get screenListen => 'Слушать трансляцию';

  @override
  String get screenUnlisten => 'Не слушать трансляцию';

  @override
  String get screenVolume => 'Громкость трансляции';

  @override
  String screenVolumeOf(String name) {
    return 'Трансляция: $name';
  }

  @override
  String get callConfirm => 'Позвонить?';

  @override
  String get callConfirmGroup => 'Начать групповой звонок?';

  @override
  String get callConfirmYes => 'Позвонить';

  @override
  String get cameraTitle => 'Камера';

  @override
  String get cameraQualityTitle => 'Качество';

  @override
  String get cameraQuality480 => '480p — слабый интернет';

  @override
  String get cameraQuality720 => '720p — обычно';

  @override
  String get cameraQuality1080 => '1080p — чётко';

  @override
  String get cameraMirror => 'Зеркально у себя';

  @override
  String get cameraMirrorNote => 'Другие видят вас как есть.';

  @override
  String get cameraTurnOn => 'Включить камеру';

  @override
  String get cameraFailed =>
      'Камера не открылась. Возможно, она занята другой программой.';

  @override
  String get cameraOpening => 'Открываю камеру…';

  @override
  String get cameraOptions => 'Настройки камеры';

  @override
  String get cameraPreviewAndOn => 'Предпросмотр и включить…';

  @override
  String get micOptions => 'Настройки микрофона';

  @override
  String get micAllSettings => 'Все настройки микрофона…';

  @override
  String get drawMove => 'Выбор — двигать, менять и удалять любой рисунок';

  @override
  String get drawLaser => 'Указка — светящийся след, сразу исчезает';

  @override
  String get drawCurve =>
      'Кривая — протяните линию, потом поведите мышью, чтобы изогнуть, и щёлкните';

  @override
  String get drawPoly =>
      'Ломаная — щёлкайте по точкам; закончить — правая кнопка, Esc или двойной щелчок';

  @override
  String get drawText => 'Текст — щёлкните, напишите и нажмите Enter';

  @override
  String get drawTextHint => 'Текст…';

  @override
  String get drawCurveHint => 'Поведите мышью, чтобы изогнуть, и щёлкните';

  @override
  String get drawImage => 'Картинка с компьютера';

  @override
  String get drawImageHint =>
      'Выделите мышью место для картинки или просто щёлкните. Esc — отмена';

  @override
  String get drawImageFailed => 'Не получилось открыть картинку';

  @override
  String get drawImageNoClipboard => 'В буфере обмена нет картинки';

  @override
  String get drawLock => 'Закрепить — нельзя случайно сдвинуть или стереть';

  @override
  String get drawUnlock => 'Открепить';

  @override
  String get drawResize => 'Потяните, чтобы изменить размер';

  @override
  String get drawWidth => 'Толщина';

  @override
  String get drawAlpha => 'Непрозрачность';

  @override
  String get drawTail => 'Хвост';

  @override
  String drawTailSeconds(String value) {
    return '$value с';
  }

  @override
  String get drawColor => 'Цвет';

  @override
  String get drawColorCustom => 'Свой цвет';

  @override
  String get drawTextEdit => 'Изменить текст';

  @override
  String get drawFontSans => 'Обычный';

  @override
  String get drawFontRound => 'Округлый';

  @override
  String get drawFontSerif => 'С засечками';

  @override
  String get drawFontMono => 'Моноширинный';

  @override
  String get drawFontHand => 'Рукописный';

  @override
  String get drawFontPoster => 'Плакатный';

  @override
  String get drawTextBold => 'Жирный';

  @override
  String get drawTextSize => 'Размер';

  @override
  String get drawPlateNone => 'Без фона';

  @override
  String get drawPlateDark => 'Тёмная плашка';

  @override
  String get drawPlateLight => 'Светлая плашка';

  @override
  String get drawPlateColor => 'Плашка цвета текста';

  @override
  String get drawBackground => 'Цвет и узор доски';

  @override
  String get drawPattern => 'Узор';

  @override
  String get drawPatternNone => 'Без узора';

  @override
  String get drawPatternDots => 'Точки';

  @override
  String get drawPatternGrid => 'Клетка';

  @override
  String get drawPatternLines => 'Линейка';

  @override
  String get drawLook => 'Цвет и толщина';

  @override
  String get drawImagePaste => 'Картинка из буфера обмена';

  @override
  String get drawSave => 'Сохранить рисунок';

  @override
  String get drawFade => 'Исчезает само';

  @override
  String get drawMoveHandle => 'Переместить';

  @override
  String get drawSaveSnapshot => 'Снимок трансляции с рисунком';

  @override
  String get drawSaveBoard => 'Доска с фоном';

  @override
  String get drawSaveOnly => 'Только рисунок';

  @override
  String drawSaveToChat(String what) {
    return '$what — в чат звонка';
  }

  @override
  String drawSaveToFile(String what) {
    return '$what — в файл';
  }

  @override
  String drawSaved(String path) {
    return 'Рисунок сохранён: $path';
  }

  @override
  String get drawSentToChat => 'Рисунок отправлен в чат';

  @override
  String get drawNothingToUndo => 'Отменять больше нечего';

  @override
  String get drawCleared => 'Очистка отменена';

  @override
  String get drawPerm => 'Кто может рисовать на моём экране';

  @override
  String get drawPermAll => 'Все';

  @override
  String get drawPermNone => 'Никто';

  @override
  String get drawPermSome => 'Только выбранные';

  @override
  String get drawForbidden => 'Показывающий выключил вам рисование';

  @override
  String get callRecordCall => 'Записать разговор — пришлём в чат';

  @override
  String get callRecordCallAsk => 'Записать разговор — спросим согласие у всех';

  @override
  String get callRecordCallStop => 'Остановить запись разговора';

  @override
  String callRecordStream(String name) {
    return 'Записать трансляцию: $name';
  }

  @override
  String get callRecordMine => 'Записать мой экран';

  @override
  String get callRecordStreamStop => 'Остановить запись трансляции';

  @override
  String get callRecordNoStreams => 'Экран сейчас никто не показывает';

  @override
  String get callRecordingStream => 'Идёт запись трансляции';

  @override
  String callRecordingStreamBy(String names) {
    return 'Записывает трансляцию: $names';
  }

  @override
  String get callRecordSent => 'Запись звонка отправлена в чат';

  @override
  String get windowMinimize => 'Свернуть';

  @override
  String get windowMaximize => 'Развернуть';

  @override
  String get settingMicCompress => 'Компрессор';

  @override
  String get settingMicCompressDescription =>
      'Тихое делает громче, громкое — тише: голос звучит ровно.';

  @override
  String get settingMicLimiter => 'Лимитер';

  @override
  String get settingMicLimiterDescription =>
      'Крик и удар по столу не оглушат собеседников.';

  @override
  String get settingCallSounds => 'Звуки звонка';

  @override
  String get settingCallSoundsDescription =>
      'Кто-то вошёл или вышел, щелчок при включении и выключении микрофона.';

  @override
  String get settingNotifyMode => 'О чём уведомлять';

  @override
  String get notifyAll => 'Обо всех сообщениях';

  @override
  String get notifyPersonal => 'Только о личных';

  @override
  String get notifyOff => 'Ни о чём';

  @override
  String get settingMessageSound => 'Звук сообщения';

  @override
  String get settingMessageSoundDescription =>
      'Мягкий сигнал, когда пришло новое сообщение.';

  @override
  String get settingNoticeCards => 'Карточки сообщений в программе';

  @override
  String get settingNoticeCardsDescription =>
      'Сообщение из другого чата показывается карточкой справа вверху.';

  @override
  String get penPanel => 'Рисование по экрану';

  @override
  String get penStart => 'Рисовать по экрану (Ctrl+Shift+D)';

  @override
  String get penStop => 'Закончить рисовать по экрану';

  @override
  String get penDone => 'Готово';

  @override
  String get callControlPanel => 'Управление экраном';

  @override
  String get controlMouse => 'Мышь';

  @override
  String get controlKeyboard => 'Клавиатура';

  @override
  String get controlSystem => 'Системные окна';

  @override
  String get controlSystemNote =>
      'Командная строка, PowerShell, редактор реестра, диспетчер задач и сочетания с клавишей Win останутся закрыты. Их можно открыть отдельно.';

  @override
  String controlSystemAsk(String name, String what) {
    return '$name просит открыть: $what';
  }

  @override
  String get controlSystemWarning =>
      'Через системные окна можно менять и удалять что угодно на вашем компьютере. Разрешайте, только если доверяете этому человеку и видите, что происходит.';

  @override
  String get controlSystemOne => 'Только это окно';

  @override
  String get controlSystemAll => 'Всё до конца управления';

  @override
  String get controlSystemIsClosed => 'Системные окна закрыты.';

  @override
  String get controlSystemIsOpen =>
      'Системные окна открыты до конца управления.';

  @override
  String controlSystemOneOpen(String what) {
    return 'Открыто одно окно: $what.';
  }

  @override
  String controlClosed(String what) {
    return 'Закрыто для управления: $what';
  }

  @override
  String get controlClosedAsk => 'Попросить доступ';

  @override
  String get controlClosedWaiting => 'Ждём ответа…';

  @override
  String controlClosedRefused(String what) {
    return 'Доступ не дали: $what';
  }

  @override
  String get systemCommandLine => 'Командная строка';

  @override
  String get systemPowerShell => 'PowerShell';

  @override
  String get systemTerminal => 'Терминал';

  @override
  String get systemRegistry => 'Редактор реестра';

  @override
  String get systemTaskManager => 'Диспетчер задач';

  @override
  String get systemManagement => 'Управление компьютером';

  @override
  String get systemRun => '«Выполнить»';

  @override
  String get systemWinKey => 'сочетания с клавишей Win';

  @override
  String get controlEmergency =>
      'Экстренно остановить: дважды Esc или Ctrl+Alt+Esc';

  @override
  String get settingsSectionConnection => 'Подключение';

  @override
  String get qualityExcellent => 'отличное';

  @override
  String get qualityGood => 'хорошее';

  @override
  String get qualityPoor => 'плохое';

  @override
  String get qualityLost => 'связь потеряна';

  @override
  String get qualityUnknown => 'пока не известно';

  @override
  String get statVoice => 'Голос';

  @override
  String get statNoCall =>
      'Вы не в звонке. Зайдите в голосовой канал — здесь появятся пинг и потери.';

  @override
  String get statPing => 'Пинг';

  @override
  String get statQuality => 'Качество связи';

  @override
  String get statLoss => 'Потери';

  @override
  String get statJitter => 'Джиттер';

  @override
  String get statCodec => 'Кодек';

  @override
  String get statTraffic => 'Отправка / приём';

  @override
  String get statVideoOut => 'Ваше видео';

  @override
  String get statVideoIn => 'Входящее видео';

  @override
  String get statChat => 'Чат';

  @override
  String get statState => 'Состояние';

  @override
  String get statConnected => 'Подключено';

  @override
  String get statReconnecting => 'Переподключение…';

  @override
  String get statServer => 'Адрес сервера';

  @override
  String get statServerSection => 'Сервер (видно только админу)';

  @override
  String get statLoading => 'Спрашиваю сервер…';

  @override
  String get statUptime => 'Работает без перезапуска';

  @override
  String get statCpu => 'Нагрузка процессора';

  @override
  String get statMemory => 'Память';

  @override
  String get statMemoryApp => 'Мессенджер занимает';

  @override
  String get statDisk => 'Диск свободно';

  @override
  String get statFiles => 'Файлы в чатах';

  @override
  String get statOnline => 'В сети / в звонках';

  @override
  String get statUsers => 'Пользователей / сообщений';

  @override
  String get statOpen => 'Статистика подключения';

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
    return '$v %';
  }

  @override
  String statKbps(int up, int down) {
    return '$up / $down кбит/с';
  }

  @override
  String statOf(String a, String b) {
    return '$a из $b';
  }

  @override
  String statUptimeValue(int d, int h, int m) {
    return '$d д $h ч $m мин';
  }

  @override
  String get codeTitle => 'Код шифрования';

  @override
  String get codeHintCall =>
      'Сравните эти эмодзи с собеседниками голосом. Совпали у всех — разговор слышите только вы.';

  @override
  String get codeHintSecret =>
      'Сравните эти эмодзи с собеседником другим способом. Совпали — переписку читаете только вы двое.';

  @override
  String get windowOpenMini => 'Мини-окно поверх всех программ';

  @override
  String get callMutedByAdmin => 'Заглушён админом';

  @override
  String get callMuteForAll => 'Заглушить для всех';

  @override
  String get callUnmuteForAll => 'Вернуть голос';

  @override
  String get leaveCallTitle => 'Вы в звонке';

  @override
  String get leaveCallText => 'Если сменить аккаунт, звонок прервётся.';

  @override
  String get leaveCallStay => 'Остаться';

  @override
  String get leaveCallGo => 'Выйти из звонка и сменить';

  @override
  String floatingSoundOnly(String name) {
    return '$name: только звук';
  }

  @override
  String get floatingShow => 'Показать картинку';

  @override
  String get floatingHide => 'Скрыть картинку — только звук';

  @override
  String get floatingOpen => 'Открыть звонок';

  @override
  String get callLogTitle => 'Звонок';

  @override
  String get callLogNoAnswer => 'Не ответили';

  @override
  String get callLogMissed => 'Пропущенный звонок';

  @override
  String get callLogOutgoing => 'Исходящий звонок';

  @override
  String get callLogIncoming => 'Входящий звонок';

  @override
  String get callLogWithoutMe => 'Звонок без вас';

  @override
  String get callLogAgain => 'Позвонить снова';

  @override
  String durationHours(int h, int m) {
    return '$h ч $m мин';
  }

  @override
  String durationMinutes(int m, int s) {
    return '$m мин $s с';
  }

  @override
  String durationSeconds(int s) {
    return '$s с';
  }

  @override
  String get spellNone => 'Вариантов нет';

  @override
  String get spellLearn => 'Добавить в словарь';

  @override
  String get fieldCut => 'Вырезать';

  @override
  String get fieldPaste => 'Вставить';

  @override
  String get fieldSelectAll => 'Выделить всё';

  @override
  String get sendSpoiler => 'Отправить под спойлером';

  @override
  String get ttlCustom => 'Своё время…';

  @override
  String get ttlTitle => 'Исчезающее сообщение';

  @override
  String get ttlHours => 'Часы';

  @override
  String get ttlMinutes => 'Минуты';

  @override
  String get ttlSeconds => 'Секунды';

  @override
  String ttlHint(String ttl) {
    return 'Исчезнет через $ttl после открытия';
  }

  @override
  String get ttlRange => 'От 1 секунды до 23:59:59';

  @override
  String get ttlDone => 'Готово';

  @override
  String get scheduledSendNow => 'Отправить сейчас';

  @override
  String scheduledMore(int count) {
    return 'ещё $count';
  }

  @override
  String get dropHint => 'Отпустите файлы, чтобы отправить';

  @override
  String get attachSpoiler => 'Скрыть под спойлер';

  @override
  String get attachSpoilerHint =>
      'Картинка или видео будут размыты, пока на них не нажмут';

  @override
  String get attachDisappearing => 'Исчезающее сообщение';

  @override
  String get attachDisappearingHint =>
      'Собеседник откроет его нажатием, затем начнётся отсчёт';

  @override
  String get imageCopied => 'Картинка скопирована';

  @override
  String get imageCopyFailed => 'Не удалось скопировать картинку';

  @override
  String get imageCopy => 'Копировать картинку';

  @override
  String get fileSaveAs => 'Сохранить в «Загрузки»';

  @override
  String get spoilerHint => 'Спойлер';

  @override
  String get videoSound => 'Звук';

  @override
  String get videoExpand => 'На весь экран';

  @override
  String get stickerMake => 'Сделать стикер';

  @override
  String get stickerCopy => 'Взять стикер себе';

  @override
  String get msgReaders => 'Прочитали';

  @override
  String msgReadAt(String when) {
    return 'Прочитано $when';
  }

  @override
  String get msgNotRead => 'Ещё не прочитано';

  @override
  String get msgReactions => 'Реакции';

  @override
  String whenToday(String time) {
    return 'сегодня в $time';
  }

  @override
  String get readersNone => 'Пока никто не прочитал';

  @override
  String msgOpenHidden(String ttl) {
    return 'Нажмите, чтобы открыть · исчезнет через $ttl';
  }

  @override
  String get msgForwardedHidden => 'Пересланное сообщение';

  @override
  String get draftLabel => 'Черновик:';

  @override
  String get msgForwardSearch => 'Поиск чата';

  @override
  String get msgForwardHide => 'Скрыть автора';

  @override
  String msgForwardSend(int count) {
    return 'Переслать в $count';
  }

  @override
  String get stickerToPack => 'Набор';

  @override
  String get stickerEmoji => 'Эмодзи';

  @override
  String get stickerMakeTitle => 'Новый стикер';

  @override
  String get stickerPickFirst => 'Выберите картинку';

  @override
  String get stickerBadImage => 'Картинка не читается';

  @override
  String get stickerPickImage => 'Выбрать картинку';

  @override
  String get stickerOutline => 'Белая обводка';

  @override
  String get stickerOutlineHint =>
      'Лучше всего на картинках с прозрачным фоном';

  @override
  String get stickerNamePack => 'Назовите новый набор';

  @override
  String get stickerTelegram => 'Набор из Telegram';

  @override
  String get stickerTelegramTitle => 'Стикеры из Telegram';

  @override
  String get stickerTelegramHint =>
      'Вставьте ссылку на набор. Все его стикеры, и анимированные тоже, станут вашим набором.';

  @override
  String get stickerTelegramLink => 'Ссылка на набор';

  @override
  String get stickerTelegramImport => 'Перенести';

  @override
  String get stickerRecent => 'Недавние';

  @override
  String get stickerRecentRemove => 'Убрать из недавних';

  @override
  String get stickerFavorites => 'Избранное';

  @override
  String get stickerFavoriteAdd => 'Добавить в избранное';

  @override
  String get stickerFavoriteRemove => 'Убрать из избранного';

  @override
  String get stickerFavoritesEmpty =>
      'Добавьте стикеры в избранное через их меню, и они появятся здесь.';

  @override
  String stickerFavoritesFull(int max) {
    return 'В избранное помещается $max стикеров. Уберите лишние, чтобы добавить новые.';
  }

  @override
  String get stickerTelegramUpdate => 'Обновить из Telegram';

  @override
  String get stickerTelegramUpdated => 'Набор обновлён';

  @override
  String get stickerTelegramSame => 'В Telegram набор не менялся';

  @override
  String get stickerAdd => 'Добавить стикеры';

  @override
  String get statusBusyFeminine => 'Занята';

  @override
  String contactRequestTitle(String name) {
    return 'Запрос контакта: $name';
  }

  @override
  String get contactRequestNote => 'Сообщение к запросу';

  @override
  String get contactRequestNoteHint => 'Например: привет, это Аня с работы';

  @override
  String contactRequestNoteLimit(int max) {
    return 'Необязательно, до $max символов';
  }

  @override
  String get contactRequestSend => 'Отправить запрос';

  @override
  String get contactAdded => 'Человек добавлен в контакты';

  @override
  String get contactWants => 'Хочет добавить вас в контакты';

  @override
  String contactsBlockAsk(String name) {
    return '$name не сможет писать и звонить вам. Разблокировать можно в контактах.';
  }

  @override
  String get friendInviteTitle => 'Приглашение в контакты';

  @override
  String friendInviteAsk(String address) {
    return 'Добавить $address в контакты?';
  }

  @override
  String get memberMakeAdmin => 'Сделать админом';

  @override
  String get memberRemoveAdmin => 'Снять с админов';

  @override
  String get memberAllowInvite => 'Разрешить приглашать';

  @override
  String get memberDenyInvite => 'Запретить приглашать';

  @override
  String get memberAllowChannels => 'Разрешить создавать каналы';

  @override
  String get memberDenyChannels => 'Запретить создавать каналы';

  @override
  String get memberKickSpace => 'Исключить с сервера';

  @override
  String get memberKickGroup => 'Исключить из группы';

  @override
  String get memberKickTitle => 'Исключить участника';

  @override
  String memberKickAsk(String name, String room) {
    return 'Исключить $name из «$room»?';
  }

  @override
  String get memberKick => 'Исключить';

  @override
  String get roleInviter => 'может приглашать';

  @override
  String get roleChannelMaker => 'может создавать каналы';

  @override
  String get deletePasswordNeeded => 'Введите пароль от аккаунта';

  @override
  String get deletePasswordWrong => 'Неверный пароль';

  @override
  String get deletePassword => 'Пароль от аккаунта';

  @override
  String get deleteForbidden => 'Удалить может только владелец';

  @override
  String get deleteGroup => 'Удалить группу';

  @override
  String get deleteSpace => 'Удалить сервер';

  @override
  String get deleteChannel => 'Удалить канал';

  @override
  String get deleteChat => 'Удалить чат';

  @override
  String get deleteAction => 'Удалить';

  @override
  String deleteGroupAsk(String name) {
    return 'Группа «$name» и вся переписка исчезнут у всех участников. Вернуть их нельзя.';
  }

  @override
  String deleteSpaceAsk(String name) {
    return 'Сервер «$name», все его каналы и переписка исчезнут у всех участников. Вернуть их нельзя.';
  }

  @override
  String deleteChannelAsk(String name) {
    return 'Канал «$name» и его переписка исчезнут у всех. Вернуть их нельзя.';
  }

  @override
  String deleteChatAsk(String name) {
    return 'Удалить переписку с $name? У вас она исчезнет на всех устройствах.';
  }

  @override
  String deleteForBoth(String name) {
    return 'Удалить и у собеседника ($name)';
  }

  @override
  String groupLeaveAsk(String name) {
    return 'Выйти из группы «$name»? Вернуться можно, только если вас снова добавят.';
  }

  @override
  String roomDeletedBy(String who, String title) {
    return '$who: чат «$title» удалён';
  }

  @override
  String birthdayTodayHint(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '🎂 Сегодня день рождения празднуют: $names!',
      one: '🎂 Сегодня день рождения празднует $names!',
    );
    return '$_temp0';
  }

  @override
  String get proposeTitle => 'Предложить участника';

  @override
  String get proposeText =>
      'У вас нет права приглашать на этот сервер. Выберите, кого предложить, — заявку рассмотрит владелец или админ сервера.';

  @override
  String get proposeNobody => 'Все ваши контакты уже на сервере';

  @override
  String get proposeAction => 'Предложить';

  @override
  String get proposeDone => 'Предложен';

  @override
  String get proposalsTitle => 'Предложенные участники';

  @override
  String proposalsCount(int count) {
    return 'Предложенные участники: $count';
  }

  @override
  String get proposalsNone => 'Заявок нет';

  @override
  String proposalBy(String name) {
    return 'Предлагает $name';
  }

  @override
  String spaceMenuProposals(int count) {
    return 'Меню сервера · заявок: $count';
  }

  @override
  String get channelAccess => 'Кто видит канал';

  @override
  String channelAccessOf(String name) {
    return 'Кто видит канал «$name»';
  }

  @override
  String get channelAccessHint =>
      'Канал видят только админы и те, кого вы отметите';

  @override
  String get channelAccessNobody =>
      'На сервере пока только админы, они видят всё';

  @override
  String get personCommonHidden => 'Человек скрыл общие группы и серверы';

  @override
  String get privacyHideCommon => 'Не показывать общие группы и серверы';

  @override
  String get privacyHideCommonDescription =>
      'В вашем профиле другие не увидят, где вы состоите вместе';

  @override
  String get profileRealName => 'Имя и фамилия';

  @override
  String get profileRealNameHint =>
      'По ним вас можно найти в поиске. В переписке они видны, только если включить это ниже.';

  @override
  String get profileFirstName => 'Имя';

  @override
  String get profileLastName => 'Фамилия';

  @override
  String get profileColor => 'Цвет имени';

  @override
  String get profileColorHint => 'Таким ваше имя видят в группах и на серверах';

  @override
  String get profileColorPick => 'Выбрать цвет';

  @override
  String get profileColorReset => 'Вернуть обычный цвет';

  @override
  String get profileGender => 'Пол';

  @override
  String get profileGenderHint =>
      'Видите только вы. От него зависят окончания слов: «Занят» или «Занята».';

  @override
  String get profileGenderNone => 'Не указан';

  @override
  String get profileGenderMale => 'Мужской';

  @override
  String get profileGenderFemale => 'Женский';

  @override
  String trayUnread(String app, int count) {
    return '$app — непрочитанных: $count';
  }

  @override
  String unreadCount(int count) {
    return 'Непрочитанных: $count';
  }

  @override
  String get fileReveal => 'Показать в папке';

  @override
  String p2pDone(String name) {
    return 'Файл «$name» скачан';
  }

  @override
  String get mutedTitle => 'Чаты без уведомлений';

  @override
  String get mutedEmpty => 'Уведомления включены во всех чатах.';

  @override
  String get mutedEnable => 'Включить';

  @override
  String mutedChannel(String space, String channel) {
    return '$space — $channel';
  }

  @override
  String get storageDownloads => 'Загрузки';

  @override
  String get storageDownloadsHint => 'Сюда сохраняются файлы и записи звонков';

  @override
  String get storageDownloadsOpen => 'Открыть загрузки';

  @override
  String get storageFull =>
      'Место на сервере кончилось: новые файлы не отправятся, пока вы не удалите старые.';

  @override
  String get storageAlmostFull =>
      'Место на сервере скоро кончится. Удалите ненужное в «Мои файлы».';

  @override
  String get storagePlaceAll => 'Отовсюду';

  @override
  String get storagePlaceOther => 'Стикеры, аватарки и прочее';

  @override
  String get storagePlaceGone => 'Чат, которого уже нет';

  @override
  String storagePlaceSize(String name, String size) {
    return '$name — $size';
  }

  @override
  String get storageFilterAll => 'Все';

  @override
  String get storageFilterMedia => 'Медиа';

  @override
  String get storageFilterFiles => 'Файлы';

  @override
  String get storageOrderOldest => 'Сначала старые';

  @override
  String get storageNothing => 'Под этот отбор ничего не подходит.';

  @override
  String storageSelectAll(int count) {
    return 'Выбрать все ($count)';
  }

  @override
  String get roomStorage => 'Мои файлы в чате';

  @override
  String get logTitle => 'Журнал программы';

  @override
  String get logHint =>
      'Запуск, связь, звонки, ошибки. Текста сообщений в нём нет, адреса скрыты. Уходит только вместе с вашим обращением.';

  @override
  String get logOpen => 'Показать журнал';

  @override
  String storageAge(String age) {
    String _temp0 = intl.Intl.selectLogic(age, {
      'week': 'Старше недели',
      'month': 'Старше месяца',
      'quarter': 'Старше трёх месяцев',
      'year': 'Старше года',
      'other': 'За всё время',
    });
    return '$_temp0';
  }

  @override
  String get themeGroupSidebar => 'Список чатов слева';

  @override
  String get themeGroupPanel => 'Нижняя панель: профиль и звонок';

  @override
  String get themeGroupBubbles => 'Пузыри сообщений';

  @override
  String get themeGroupComposer => 'Поле ввода сообщения';

  @override
  String get themeGroupMembers => 'Участники справа';

  @override
  String get themeGroupMenu => 'Меню';

  @override
  String get themeGroupWindow => 'Окна и настройки';

  @override
  String get themeGroupPalette => 'Общая палитра';

  @override
  String get themeGroupPaletteHint =>
      'Эти цвета меняют сразу много мест. Чтобы поменять что-то одно, ищите его в группах выше.';

  @override
  String get themeElSidebar => 'Фон списка чатов';

  @override
  String get themeElSearch => 'Поле поиска';

  @override
  String get themeElPanel => 'Фон панели';

  @override
  String get themeElComposer => 'Фон поля ввода';

  @override
  String get themeElMembers => 'Фон панели участников';

  @override
  String get themeElMenu => 'Фон меню';

  @override
  String get themeElWindow => 'Фон окна';

  @override
  String get themeElRowHover => 'Чат под курсором';

  @override
  String get themeElRowActive => 'Выбранный чат';

  @override
  String get themeEditorDone => 'Готово';

  @override
  String get themeEditorHint =>
      'Окошко можно двигать и сворачивать. Приложение рядом меняется сразу, а место, которое красит группа, обводится рамкой.';

  @override
  String get toolExpand => 'Развернуть';

  @override
  String get toolCollapse => 'Свернуть';

  @override
  String get toolCancel => 'Закрыть без сохранения';

  @override
  String get previewButton => 'Кнопка';

  @override
  String get previewLink => 'Ссылка';

  @override
  String get previewChatSelected => 'Выбранный чат';

  @override
  String get previewChatHover => 'Чат под курсором';

  @override
  String get previewChat => 'Обычный чат';

  @override
  String get previewHello => 'Привет!';

  @override
  String get previewMyName => 'Моё имя';

  @override
  String get previewName => 'Аня';

  @override
  String get previewMessage => 'Обычное сообщение';

  @override
  String get previewTheirs => 'Чужое сообщение';

  @override
  String get previewTyped => 'Вводимый текст';

  @override
  String get previewHint => 'Подсказка в пустом поле';

  @override
  String get previewSend => 'Отправить';

  @override
  String get previewMenuItem => 'Ответить';

  @override
  String get previewMenuHover => 'Копировать';

  @override
  String get previewWindowTitle => 'Заголовок окна';

  @override
  String get previewWindowText => 'Текст внутри окна';

  @override
  String get previewField => 'Поле ввода';

  @override
  String get previewMineBubble => 'Моё сообщение';

  @override
  String get msgUnselect => 'Снять выбор';

  @override
  String get msgSelectCancel => 'Отменить выбор';

  @override
  String get penMouse => 'Обычная мышь — не рисовать (Esc)';

  @override
  String get adminTitle => 'Управление сервером';

  @override
  String get adminOverview => 'Нагрузка';

  @override
  String get adminSettings => 'Настройки';

  @override
  String get adminUsers => 'Люди';

  @override
  String get adminServers => 'Серверы';

  @override
  String get adminSettingsHint =>
      'После сохранения сервер перезапустится, связь прервётся на несколько секунд. Домен, HTTPS и звонки меняются через установщик.';

  @override
  String get adminSave => 'Сохранить';

  @override
  String get adminSaved => 'Настройки сохранены';

  @override
  String adminRejected(String reason) {
    return 'Сервер не принял настройку: $reason';
  }

  @override
  String get adminSecretSet => 'Задано. Введите новое значение, чтобы заменить';

  @override
  String get adminUserSearch => 'Поиск по имени';

  @override
  String get adminIsAdmin => 'админ';

  @override
  String get adminBlocked => 'вход закрыт';

  @override
  String adminRegistered(String date) {
    return 'с $date';
  }

  @override
  String get adminGiveRights => 'Сделать админом сервера';

  @override
  String get adminRemoveRights => 'Снять права админа';

  @override
  String get adminBlock => 'Закрыть вход';

  @override
  String get adminUnblock => 'Открыть вход';

  @override
  String adminBlockTitle(String name) {
    return 'Закрыть вход для $name?';
  }

  @override
  String get adminBlockText =>
      'Человек выйдет на всех устройствах и не сможет войти, пока вы не откроете вход снова. Переписка останется.';

  @override
  String get adminServersHint =>
      'Серверы сами узнают друг о друге. Надёжным из них они отдают на хранение зашифрованные копии аккаунтов. Если у вас несколько серверов, отметьте их доверенными на каждом.';

  @override
  String get adminBackedUp => 'Людей с резервной копией';

  @override
  String get adminMirrorsHere => 'Чужих копий хранится здесь';

  @override
  String get adminServerDomain => 'Домен другого сервера';

  @override
  String get adminServerAdd => 'Познакомить';

  @override
  String adminServerAdded(String domain) {
    return 'Сервер $domain добавлен';
  }

  @override
  String get adminServersEmpty => 'Других серверов пока не известно';

  @override
  String get adminServerUp => 'на связи';

  @override
  String adminServerDown(String time) {
    return 'не отвечает с $time';
  }

  @override
  String get adminServerOpen => 'открытая регистрация';

  @override
  String get adminServerMirrors => 'хранит копии';

  @override
  String get adminServerTelegram => 'помогает со стикерами';

  @override
  String get adminServerTrusted => 'доверенный';

  @override
  String get adminServerTrust => 'Доверять';

  @override
  String get adminServerUntrust => 'Не доверять';

  @override
  String get adminServerTrustNew => 'Это мой сервер, доверять ему';

  @override
  String adminServerTrustDone(String domain) {
    return '$domain теперь доверенный. Отметьте и там этот сервер: доверие действует в одну сторону.';
  }

  @override
  String adminServerUntrustDone(String domain) {
    return '$domain больше не доверенный';
  }

  @override
  String get backupServerSearching =>
      'Подходящего сервера пока нет, копия не хранится';

  @override
  String get backupServerAuto => 'Выбирать автоматически';

  @override
  String get backupServerAutoOn => 'Запасной сервер выберется сам';

  @override
  String outageNoBackup(String since) {
    return 'Сервер не отвечает с $since. Запасного сервера у аккаунта нет. История доступна, новые сообщения уйдут, когда сервер вернётся.';
  }

  @override
  String outageReady(String since, String server) {
    return 'Сервер не отвечает с $since. Можно продолжить на запасном сервере $server.';
  }

  @override
  String outageBackupSilent(String since, String server) {
    return 'Сервер не отвечает с $since, запасной $server тоже. Проверьте свою сеть.';
  }

  @override
  String get outageMove => 'Переехать на резервный';

  @override
  String get outageMoveTitle => 'Переезд на резервный сервер';

  @override
  String outageMoveHelp(String server) {
    return 'Аккаунт продолжит работать на $server. Контакты сами узнают новый адрес, а прежняя переписка останется на этом устройстве для чтения. Введите нынешний пароль.';
  }

  @override
  String get outageNoCopy => 'На этом сервере нет копии аккаунта';

  @override
  String get chatArchived =>
      'Переписка с прежнего сервера. Её можно только читать.';

  @override
  String get setName => 'Название сервера';

  @override
  String get setNameHelp => 'Его видят пользователи.';

  @override
  String get setRegistration => 'Регистрация';

  @override
  String get setRegistrationHelp => 'Кто может создать аккаунт на сервере.';

  @override
  String get setInvite => 'Код сервера';

  @override
  String get setInviteHelp =>
      'По нему регистрируется первый аккаунт. Остальные приходят по одноразовым приглашениям.';

  @override
  String get setFileMax => 'Наибольший файл, МБ';

  @override
  String get setFileMaxHelp => 'Файлы больше передаются напрямую между людьми.';

  @override
  String get setFileQuota => 'Место на человека, МБ';

  @override
  String get setFileQuotaHelp =>
      'Сколько всего файлов может загрузить один человек. 0 — без ограничения.';

  @override
  String get setDiskReserve => 'Запас места на диске, МБ';

  @override
  String get setDiskReserveHelp =>
      'Когда свободного места остаётся меньше, новые файлы не принимаются, а сообщения продолжают работать. 0 — без запаса.';

  @override
  String get setStun => 'Серверы STUN';

  @override
  String get setStunHelp =>
      'Помогают передавать файлы напрямую, хост:порт через запятую. Пусто — только в локальной сети.';

  @override
  String get setAdmins => 'Админы сервера';

  @override
  String get setAdminsHelp =>
      'Имена через запятую. Пусто — первый зарегистрированный.';

  @override
  String get setTelegramToken => 'Токен бота Telegram';

  @override
  String get setTelegramTokenHelp =>
      'Позволяет переносить наборы стикеров по ссылке. Токен выдаёт @BotFather.';

  @override
  String get setTelegramProxy => 'Прокси для Telegram';

  @override
  String get setTelegramProxyHelp =>
      'Если Telegram недоступен с сервера: socks5h://хост:порт или http://хост:порт.';

  @override
  String get setTelegramShare => 'Стикеры для других серверов';

  @override
  String get setTelegramShareHelp =>
      'Доставать наборы Telegram для серверов, у которых нет к нему доступа.';

  @override
  String get setSeeds => 'Первые знакомые серверы';

  @override
  String get setSeedsHelp =>
      'Через них сервер узнаёт об остальных. Домены через запятую.';

  @override
  String get setFederation => 'Связь с другими серверами';

  @override
  String get setFederationHelp =>
      'Без неё люди переписываются только внутри этого сервера.';

  @override
  String get setFederationDeny => 'Запрещённые серверы';

  @override
  String get setFederationDenyHelp => 'Домены через запятую.';

  @override
  String get setFederationAllow => 'Только эти серверы';

  @override
  String get setFederationAllowHelp =>
      'Если не пусто, связь есть только с ними. Домены через запятую.';

  @override
  String get setTrusted => 'Доверенные серверы';

  @override
  String get setTrustedHelp =>
      'Другие ваши серверы. Между доверенными нет ограничений на число запросов, копии аккаунтов хранятся в первую очередь на них, и они делятся стикерами из Telegram. На них тоже укажите этот сервер. Домены через запятую.';

  @override
  String get setFederationPeers => 'Показывать знакомые серверы';

  @override
  String get setFederationPeersHelp =>
      'Помогает другим серверам и новым людям найти сеть.';

  @override
  String get setMirrors => 'Хранить копии чужих аккаунтов';

  @override
  String get setMirrorsHelp =>
      'Сервер станет запасным для людей с других серверов. Копии зашифрованы.';

  @override
  String get setRelay => 'Релей для домашних компьютеров';

  @override
  String get setRelayHelp =>
      'Открывает из интернета серверы, запущенные на домашних ПК.';

  @override
  String get setRelayDomain => 'Домен релея';

  @override
  String get setRelayDomainHelp => 'Пусто — домен сервера.';

  @override
  String get setRelayMax => 'Серверов через релей';

  @override
  String get setRelayMaxHelp =>
      'Сколько домашних серверов может работать одновременно.';

  @override
  String get setDirectory => 'Список открытых серверов';

  @override
  String get setDirectoryHelp =>
      'Публиковать подписанный список серверов с открытой регистрацией.';

  @override
  String get setReportsTo => 'Кому приходят обращения';

  @override
  String get setReportsToHelp =>
      'Имя на этом сервере или адрес имя@домен. Написать этому человеку сможет каждый, а прочитать обращения сможет только он. Пусто — обращение можно лишь сохранить в файл.';

  @override
  String get setCallMbit => 'Канал для звонков, Мбит/с';

  @override
  String get setCallMbitHelp =>
      'Трансляции через сервер делят его между собой и снижают качество раньше, чем он заполнится. 0 — без ограничения.';

  @override
  String get setExtensions => 'Каталог расширений';

  @override
  String get setExtensionsHelp =>
      'Люди публикуют здесь свои расширения для всех.';

  @override
  String get languageTitle => 'Язык';

  @override
  String get languageSystem => 'Как в системе';

  @override
  String get languagePick => 'Выберите язык';

  @override
  String get serversImageHelper =>
      'Оставьте пустым, чтобы поставить готовый сервер';

  @override
  String get languageName => 'Русский';

  @override
  String get languageContinue => 'Продолжить';

  @override
  String get decimalPoint => ',';

  @override
  String get monthsShort => 'янв,фев,мар,апр,мая,июн,июл,авг,сен,окт,ноя,дек';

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
      'Каждая ссылка — для одного человека: он зарегистрируется по ней и сразу окажется у вас в контактах. Приглашать других ваши гости не смогут.';

  @override
  String get inviteOnceAdminText =>
      'Каждая ссылка — для одного человека: он зарегистрируется по ней и сразу окажется у вас в контактах. Ваши гости тоже смогут приглашать одноразовыми ссылками, а их гости уже нет.';

  @override
  String get inviteOnceCreate => 'Создать одноразовую ссылку';

  @override
  String get inviteOnceUnused => 'Ещё не использованы';

  @override
  String get inviteOnceDelete => 'Отменить ссылку';

  @override
  String get inviteOnceLimit =>
      'Слишком много неиспользованных ссылок. Отмените лишние';

  @override
  String get inviteContactText =>
      'Ссылка добавит вас друг к другу, если у друга уже есть аккаунт. Новых людей на этот сервер приглашают только администратор и те, кого пригласил он сам.';

  @override
  String updateTitle(String version) {
    return 'Доступна версия $version';
  }

  @override
  String updateText(String version) {
    return 'Сейчас установлена $version. Обновление займёт меньше минуты, программа перезапустится сама.';
  }

  @override
  String get updateCall => 'Сейчас идёт звонок — он прервётся.';

  @override
  String get updateLater => 'Запустить эту версию';

  @override
  String get updateNow => 'Обновить';

  @override
  String updateDownloading(int percent) {
    return 'Загрузка: $percent %';
  }

  @override
  String updateBar(String version) {
    return 'Доступна новая версия $version';
  }

  @override
  String get updateCheck => 'Проверить обновления';

  @override
  String get updateChecking => 'Проверяем обновления…';

  @override
  String get updateLatest => 'У вас последняя версия';

  @override
  String updateVersion(String version) {
    return 'Версия $version';
  }

  @override
  String get updateFailed =>
      'Обновить не получилось. Попробуйте ещё раз или скачайте новую версию с сайта и распакуйте поверх этой.';

  @override
  String get updateOpenPage => 'Открыть сайт';

  @override
  String get pickTitle => 'Когда отправить';

  @override
  String get pickTime => 'Время';

  @override
  String get pickTimeWrong => 'Например, 18:30';

  @override
  String get settingHighPassSlope => 'Крутизна среза';

  @override
  String hertz(String value) {
    return '$value Гц';
  }

  @override
  String milliseconds(String value) {
    return '$value мс';
  }

  @override
  String get settingMicEq => 'Эквалайзер';

  @override
  String get settingMicEqDescription =>
      'Показывает, какие частоты сейчас ловит микрофон, и позволяет приглушить лишние.';

  @override
  String get micEqSound => 'Микрофон';

  @override
  String get micEqResult => 'Что слышат другие';

  @override
  String get micEqNoise => 'Постоянный шум';

  @override
  String get micEqHint =>
      'Нажмите на график, чтобы поставить точку, и тяните её: вниз — частота тише, вверх — громче. Колесо мыши над точкой меняет ширину, двойной щелчок убирает точку.';

  @override
  String get micEqWidth => 'Ширина';

  @override
  String get micEqRemove => 'Убрать точку';

  @override
  String get micEqClear => 'Убрать все точки';

  @override
  String get addressCopied => 'Адрес скопирован';

  @override
  String get profilePhoto => 'Фото профиля';

  @override
  String get profileNickname => 'Никнейм';

  @override
  String get profileNicknameEmoji => 'Добавить смайлик';

  @override
  String get profileShowRealName => 'Отображать имя и фамилию';

  @override
  String get profileShowRealNameHint =>
      'Их увидят все: в чатах, группах и поиске.';

  @override
  String get profileNameLook => 'Вид имени';

  @override
  String get profileNamePreview => 'Другие видят';

  @override
  String get settingsSectionHotkeys => 'Горячие клавиши';

  @override
  String get hotkeysNote =>
      'Обычная буква или цифра не срабатывает, пока вы печатаете.';

  @override
  String get hotkeysShareNote =>
      'Сочетания с Ctrl или Alt и клавиши F1–F12 работают и поверх других программ: голос и трансляция во время звонка, рисование, пока вы показываете экран, системные всегда.';

  @override
  String get hotkeyNone => 'Не назначено';

  @override
  String get hotkeyPress => 'Нажмите клавишу…';

  @override
  String get hotkeyRemove => 'Убрать клавишу';

  @override
  String get hotkeyHold => 'Пока зажата';

  @override
  String get hotkeyToggle => 'Переключение';

  @override
  String get hotkeysModeNote =>
      'Клавиша либо работает, пока вы её держите, либо переключает. Пока зажата клавиша микрофона, он работает наоборот: выключенный включён, пока вы не отпустите.';

  @override
  String get stickerSend => 'Отправить';

  @override
  String get peopleAdd => 'Добавить людей';

  @override
  String get peopleAdded => 'Добавлен';

  @override
  String get peopleAllInside => 'Все ваши контакты уже здесь';

  @override
  String get peopleNoContacts => 'У вас пока нет контактов';

  @override
  String get peopleFromContacts => 'Из контактов';

  @override
  String get peopleByLink => 'По ссылке';

  @override
  String get accountDeletedName => 'Удалённый аккаунт';

  @override
  String get chatPeerDeleted =>
      'Этот аккаунт удалён. Переписку можно только читать.';

  @override
  String get accountDelete => 'Удалить аккаунт';

  @override
  String get accountDeleteHint =>
      'Навсегда и на всех устройствах. Вернуть его будет нельзя.';

  @override
  String accountDeleteText(String address) {
    return 'Профиль, контакты, настройки, ключи и «Избранное» сотрутся, а имя $address больше никто не сможет занять.\n\nУ людей останутся чаты с вами, но писать туда будет нельзя. Ваши группы и серверы перейдут старшему админу, а если его нет, самому давнему участнику; те, где никого больше нет, удалятся.';
  }

  @override
  String get accountDeleteErase => 'Стереть и все мои сообщения и файлы у всех';

  @override
  String get accountDeleteEraseHint =>
      'Иначе они останутся с подписью «Удалённый аккаунт». Выключенные сейчас серверы сделают это, когда включатся. То, что люди сохранили себе на компьютер, останется.';

  @override
  String get accountDeleteOld =>
      'Сервер слишком старый и этого не умеет. Сначала обновите его.';

  @override
  String get callToGrid => 'Свернуть к остальным';

  @override
  String get callSideBySide => 'Показать рядом';

  @override
  String get callStripHide => 'Скрыть остальных';

  @override
  String get callStripShow => 'Показать остальных';

  @override
  String get spaceInviteTitle => 'Приглашение на сервер';

  @override
  String get spaceInviteOpen => 'Открыть сервер';

  @override
  String get spaceInviteSent => 'Приглашение отправлено';

  @override
  String proposalForward(String name) {
    return 'Вы не знакомы с этим человеком, поэтому приглашение получает $name и может его переслать';
  }

  @override
  String get msgSelectText => 'Выделить текст';

  @override
  String get attachMedia => 'Фото или видео';

  @override
  String get attachFile => 'Файл';

  @override
  String get callChannel => 'Текущий звонок';

  @override
  String get voiceRecord => 'Записать голосовое сообщение';

  @override
  String get voiceNoMicrophone =>
      'Микрофон не работает. Проверьте, что он подключён и что система разрешает программам его использовать.';

  @override
  String get voiceTextShow => 'В текст';

  @override
  String get voiceTextHide => 'Скрыть';

  @override
  String get voiceTextReading => 'Расшифровываю…';

  @override
  String get voiceTextNone => '(Речь не распознана)';

  @override
  String speechDownloading(String done, String size) {
    return 'Скачиваю распознавание речи, $done из $size';
  }

  @override
  String get speechDownloadFailed =>
      'Не удалось скачать распознавание речи. Проверьте интернет и попробуйте ещё раз.';

  @override
  String get settingsSectionVoiceMessages => 'Голосовые сообщения';

  @override
  String get settingShowVoiceText => 'Сразу показывать текст';

  @override
  String get settingShowVoiceTextDescription =>
      'Голосовые сообщения расшифровываются, когда вы открываете чат.';

  @override
  String get speechTitle => 'Распознавание речи';

  @override
  String speechHere(String size) {
    return 'Скачано, $size.';
  }

  @override
  String speechLater(String size) {
    return 'Ещё не скачано. Скачается само при первом «В текст», $size.';
  }

  @override
  String get speechNote =>
      'Текст получается прямо на вашем устройстве: запись никуда не отправляется, и собеседник не видит, что вы её расшифровали. Языки: русский, украинский и английский.';

  @override
  String get videoNote => 'Видеосообщение';

  @override
  String get videoNoteRecord => 'Записать видеосообщение';

  @override
  String get videoNoteStart => 'Начать запись';

  @override
  String get videoNoteStop => 'Остановить';

  @override
  String get videoNoteAgain => 'Записать заново';

  @override
  String videoNoteUpTo(String time) {
    return 'до $time';
  }

  @override
  String get videoNoteIdle => 'Запись ещё не идёт';

  @override
  String get videoNoteGoing => 'Идёт запись';

  @override
  String get videoNoteCheck => 'Посмотрите перед отправкой';

  @override
  String get videoNoteFailed =>
      'Не удалось записать видео. Проверьте камеру и микрофон.';

  @override
  String get sharedVoice => 'Голосовые';

  @override
  String get voiceMessage => 'Голосовое сообщение';

  @override
  String get voiceHold =>
      'Удерживайте, чтобы записать, потом прослушайте и отправьте';

  @override
  String get voiceSlide => 'Влево: отмена';

  @override
  String get voiceDenied => 'Разрешите микрофон в настройках телефона';

  @override
  String get attachCamera => 'Камера';

  @override
  String get settingStayConnected => 'Оставаться на связи, когда закрыта';

  @override
  String get settingStayConnectedDescription =>
      'Сообщения и звонки приходят, даже если Koksha закрыта. В шторке висит тихая строка об этом, батарея расходуется чуть быстрее.';

  @override
  String get connectionActive => 'Koksha на связи';

  @override
  String get connectionChannel => 'Связь';

  @override
  String get ringChannel => 'Входящие звонки';

  @override
  String get micCalWeak =>
      'Микрофон очень тихий. Koksha сделает его громче, но звук будет чище, если прибавить уровень в настройках системы или на звуковой карте.';

  @override
  String get micCalOverload =>
      'Микрофон слишком громкий, звук перегружается. Убавьте уровень в настройках системы или на звуковой карте и пройдите калибровку ещё раз.';

  @override
  String get chatSearch => 'Поиск в этом чате';

  @override
  String get chatSearchOlder => 'Более старое';

  @override
  String get chatSearchNewer => 'Более новое';

  @override
  String get chatSearchList => 'Все результаты';

  @override
  String get chatSearchFromAnyone => 'От кого угодно';

  @override
  String chatSearchFrom(String name) {
    return 'От: $name';
  }

  @override
  String get chatSearchSender => 'Чьи сообщения искать';

  @override
  String get chatSearchAnyone => 'Кто угодно';

  @override
  String get chatSearchAnyDate => 'Любая дата';

  @override
  String get chatSearchDates => 'За какие дни искать';

  @override
  String get chatSearchDatesHint => 'Нажмите один день или первый и последний.';

  @override
  String get chatSearchFailed =>
      'Не удалось просмотреть более старые сообщения.';

  @override
  String chatSearchCount(int index, String count) {
    return '$index из $count';
  }

  @override
  String get chatMedia => 'Медиа и файлы';

  @override
  String get chatMediaTitle => 'Медиа, файлы и ссылки';

  @override
  String updateTextPhone(String version, String size) {
    return 'Сейчас установлена $version. Скачается $size, потом Android предложит установить.';
  }

  @override
  String get updateFailedPhone =>
      'Обновить не получилось. Попробуйте ещё раз или скачайте новую версию с сайта.';

  @override
  String get settingsAdvanced => 'Расширенные настройки';

  @override
  String get settingMicDeessDescription =>
      'Приглушает свистящие, которые режут слух, остальной голос не трогает.';

  @override
  String get micSampleRecord => 'Записать образец';

  @override
  String get micSampleAgain => 'Записать образец заново';

  @override
  String get micSampleRecording =>
      'Говорите 10 секунд, как в звонке: сначала обычным голосом, потом фразу шёпотом и фразу громко.';

  @override
  String get micSampleBroken =>
      'Образец не удалось воспроизвести. Запишите его заново.';

  @override
  String get micPresetStop => 'Остановить';

  @override
  String get micPresetNatural => 'Естественный';

  @override
  String get micPresetEven => 'Ровный';

  @override
  String get micPresetStudio => 'Как у ведущего';

  @override
  String get micPresetNoisy => 'Шумная комната';

  @override
  String get startFailed => 'Koksha не смогла запуститься';

  @override
  String startFailedText(String file) {
    return 'Поставьте последнюю версию поверх этой: аккаунт и переписка останутся. Если не поможет, причина записана в журнале: $file';
  }

  @override
  String get rackModuleOn => 'Включить';

  @override
  String get rackModuleOff => 'Выключить';

  @override
  String get rackPreset => 'Пресет';

  @override
  String get rackPresetChanged => 'Изменено вручную';

  @override
  String get rackPresetClean => 'С чистого листа';

  @override
  String get rackPresetSave => 'Сохранить как пресет';

  @override
  String get rackPresetName => 'Название пресета';

  @override
  String get rackPresetDelete => 'Удалить пресет';

  @override
  String get rackSave => 'Сохранить';

  @override
  String get rackCompare => 'Сравнить два варианта';

  @override
  String get rackSamplePlay => 'Проиграть мой образец';

  @override
  String get rackSampleNote =>
      'Образец звучит с нынешней обработкой, поэтому любое изменение слышно сразу. Хранится только на этом компьютере.';

  @override
  String get rackInput => 'Вход';

  @override
  String get rackOutput => 'Выход';

  @override
  String rackDelay(String value) {
    return 'Обработка добавляет задержку $value.';
  }

  @override
  String get rackGate => 'Гейт';

  @override
  String get rackGateNote =>
      'Тише порога (метка на полоске громкости выше) микрофон приглушается.';

  @override
  String get rackDeesser => 'Де-эссер';

  @override
  String get rackThreshold => 'Порог';

  @override
  String get rackReduce => 'Ослабление';

  @override
  String get rackSilence => 'тишина';

  @override
  String get rackHold => 'Удержание';

  @override
  String get rackAttack => 'Атака';

  @override
  String get rackRelease => 'Спад';

  @override
  String get rackRatio => 'Степень';

  @override
  String get rackKnee => 'Колено';

  @override
  String get rackMakeup => 'Подъём';

  @override
  String get rackCeiling => 'Потолок';

  @override
  String get rackFrequency => 'Частота';

  @override
  String get extTitle => 'Расширения';

  @override
  String get extHint =>
      'Небольшие программы, которые меняют вид и поведение Koksha. Каждая работает отдельно от других и может только то, что вы ей разрешили.';

  @override
  String get extOfficial => 'Официальные';

  @override
  String get extOwn => 'Свои';

  @override
  String get extPublic => 'Пользовательские';

  @override
  String get extOwnEmpty =>
      'Здесь появятся расширения из ваших файлов. Их видите только вы.';

  @override
  String get extFromFile => 'Установить из файла';

  @override
  String get extGuide => 'Инструкция, как сделать своё';

  @override
  String get extHeld =>
      'Прошлый запуск программы не удался, поэтому расширения остановлены.';

  @override
  String get extHeldRelease => 'Включить снова';

  @override
  String extAsk(String name) {
    return 'Разрешить «$name»?';
  }

  @override
  String get extAllow => 'Разрешить';

  @override
  String get extPermLook =>
      'Менять цвета, шрифт и фон, показывать эффекты поверх программы';

  @override
  String get extPermVoice =>
      'Менять, откуда слышен ваш голос в звонках. Сам звук расширение не получает';

  @override
  String get extPermControl =>
      'Менять вид и качество удалённого управления и получать его числа: задержку, размер, скорость. Начать управление, нажимать что-то и видеть картинку оно не может';

  @override
  String get extPermAction =>
      'Получать сообщение, в меню которого вы нажали его пункт';

  @override
  String get extPermRead =>
      'Читать новые сообщения в чатах, которые вы выберете';

  @override
  String get extPermReact =>
      'Ставить реакции от вашего имени в выбранных чатах';

  @override
  String get extPermSend =>
      'Отправлять сообщения от вашего имени в выбранных чатах';

  @override
  String extPermHosts(String hosts) {
    return 'Обращаться к сайтам: $hosts';
  }

  @override
  String get extPermNone => 'Ничего особенного: только свои окна и настройки';

  @override
  String get extPermLeak =>
      'Оно читает чаты и ходит в интернет, поэтому текст выбранных чатов может уйти на эти сайты. Выбирайте чаты осторожно.';

  @override
  String get extPermNever =>
      'Пароли, ключи, файлы, список чатов и секретные чаты расширения не получают никогда.';

  @override
  String extProblem(String text) {
    return 'Выключилось само: $text';
  }

  @override
  String get extWantsMore =>
      'Новой версии нужны другие права. Включите её, чтобы увидеть какие.';

  @override
  String get extNoChats => 'Выберите чаты, в которых оно работает';

  @override
  String get extOptions => 'Подробнее';

  @override
  String get extBack => 'Все расширения';

  @override
  String get extChats => 'В каких чатах работает';

  @override
  String get extAllChats => 'Во всех чатах';

  @override
  String get extChooseChats => 'Выбрать чаты';

  @override
  String extChatsCount(int count) {
    return 'Выбрано: $count';
  }

  @override
  String get extRights => 'Права';

  @override
  String get extJournal => 'Что делало расширение';

  @override
  String get extJournalEmpty => 'Пока ничего';

  @override
  String extJournalFetch(String text) {
    return 'Запрос к $text';
  }

  @override
  String extJournalSend(String text) {
    return 'Сообщение в чат: $text';
  }

  @override
  String extJournalReact(String text) {
    return 'Реакция $text';
  }

  @override
  String extJournalError(String text) {
    return 'Ошибка: $text';
  }

  @override
  String get extRemove => 'Удалить';

  @override
  String extRemoveAsk(String name) {
    return 'Удалить «$name» вместе со всем, что оно сохранило?';
  }

  @override
  String extVersion(String version) {
    return 'Версия $version';
  }

  @override
  String extWindowOf(String name) {
    return 'Окно расширения «$name».';
  }

  @override
  String get extWindowSecrets => 'Не вводите сюда пароли.';

  @override
  String extVia(String name) {
    return 'через «$name»';
  }

  @override
  String get extActionRefused => 'Это сообщение расширениям не передаётся';

  @override
  String get extAnyone => 'Любой';

  @override
  String get extNoteClose => 'Скрыть';

  @override
  String errorExtension(String message) {
    return 'Расширение не сработало: $message';
  }

  @override
  String get extGuideSaved =>
      'Инструкция сохранена. Передайте файл Claude и напишите, какое расширение хотите.';

  @override
  String get extCatalogue => 'Каталог';

  @override
  String get extCatalogueHint =>
      'Их сделали другие люди. Koksha проверяет, что файл выложил именно автор, но сам код никто не проверял: смотрите, какие права оно просит.';

  @override
  String get extCatalogueNone => 'На вашем сервере нет каталога расширений.';

  @override
  String get extCatalogueEmpty =>
      'Здесь пока пусто. Установите своё из файла и опубликуйте на его странице.';

  @override
  String get extCatalogueSearch => 'Найти расширение';

  @override
  String get extPublicEmpty =>
      'Здесь появятся расширения других людей, которые вы установите.';

  @override
  String get extNothingFound => 'Ничего не найдено';

  @override
  String get extInstall => 'Установить';

  @override
  String get extInstalled => 'Установлено';

  @override
  String extUpdateTo(String version) {
    return 'Обновить до $version';
  }

  @override
  String get extWithdrawn =>
      'Администратор сервера снял его как вредное. Оно больше не запускается.';

  @override
  String get extPublish => 'Опубликовать для всех';

  @override
  String get extPublishText =>
      'Файл и ваш адрес увидят люди вашего сервера и связанных с ним серверов. Новые версии сможете публиковать вы и помощники, которых вы назначите.';

  @override
  String get extPublishAs => 'Как';

  @override
  String get extPublishMine => 'Моё расширение';

  @override
  String extPublishFor(String name) {
    return 'Новая версия для $name';
  }

  @override
  String get extPublishDone => 'Опубликовано';

  @override
  String get extPublishOld =>
      'Такая или более новая версия уже опубликована. Увеличьте version в файле.';

  @override
  String extPublishRefused(String text) {
    return 'Сервер не принял его: $text';
  }

  @override
  String get extHelpers => 'Помощники';

  @override
  String extHelpersText(String name) {
    return 'Могут публиковать новые версии «$name». Убрать его из каталога и менять помощников можете только вы.';
  }

  @override
  String get extHelpersSearch => 'Имя или адрес';

  @override
  String get extUnpublish => 'Убрать из каталога';

  @override
  String extUnpublishAsk(String name) {
    return 'Убрать «$name» из каталога? У тех, кто уже установил, оно останется.';
  }

  @override
  String get extWithdraw => 'Снять как вредное';

  @override
  String extWithdrawAsk(String name) {
    return 'Снять «$name»? Оно выключится у всех на этом сервере, и опубликовать его здесь снова будет нельзя.';
  }

  @override
  String get cameraFlip => 'Передняя или задняя камера';

  @override
  String get themeGroupCall => 'Звонок';

  @override
  String get themeElStage => 'Область звонка';

  @override
  String get themeElStageTile => 'Плитка участника';

  @override
  String get themeElHeader => 'Шапка чата';

  @override
  String get themeElTitleBar => 'Заголовок окна';

  @override
  String get themeElOnTitleBar => 'Текст в заголовке окна';

  @override
  String get themeElBubbleTextMine => 'Текст своих сообщений';

  @override
  String get micMonitor => 'Мониторинг';

  @override
  String get micListenAlone =>
      'Сейчас собеседники вас не слышат: для них ваш микрофон выключен.';

  @override
  String get micMonitorOn =>
      'Вы слышите себя, и собеседники слышат вас как обычно.';

  @override
  String get rackModuleIsOff => 'Выкл.';

  @override
  String get lagTitle => 'Задержка трансляции';

  @override
  String get lagMine => 'Моя трансляция';

  @override
  String get lagEncoding => 'Сжатие';

  @override
  String get lagQueue => 'Ожидание отправки';

  @override
  String get lagWay => 'Дорога через сервер';

  @override
  String get lagWayDirect => 'Дорога напрямую';

  @override
  String get lagBuffer => 'Буфер';

  @override
  String get lagDecoding => 'Распаковка';

  @override
  String get lagControl => 'Управление: от руки до картинки';

  @override
  String get lagInput => 'Команда: сеть';

  @override
  String get lagApps => 'Команда: обе программы';

  @override
  String get lagDoing => 'Выполнение там';

  @override
  String get lagBack => 'Картинка обратно';

  @override
  String get lagInputLost => 'Потеряно движений';

  @override
  String get lagPicture => 'Картинка';

  @override
  String get lagSize => 'Размер';

  @override
  String get lagSpeed => 'Скорость';

  @override
  String lagMbps(String speed) {
    return '$speed Мбит/с';
  }

  @override
  String get lagFreezes => 'Замирания';

  @override
  String get lagUnknown => 'У собеседника старая версия: его часть не видна.';

  @override
  String get peopleHistory => 'Показывать новичкам прошлые сообщения';

  @override
  String get timelineClosed =>
      'Более ранние сообщения откроются, когда в сети будет кто-то, у кого они есть.';

  @override
  String get msgEarlier => 'Более раннее сообщение';

  @override
  String get settingsSectionStream => 'Трансляция';

  @override
  String get settingsVideo => 'Камера и трансляция';

  @override
  String get settingsPersonal => 'Персонализация';

  @override
  String get settingsGeneral => 'Общие';

  @override
  String get settingsProtection => 'Безопасность и конфиденциальность';

  @override
  String get hotkeysVoice => 'Голос';

  @override
  String get hotkeysDrawing => 'Рисование';

  @override
  String get hotkeysSystem => 'Система и уведомления';

  @override
  String get hotkeyMic => 'Микрофон';

  @override
  String get hotkeyDeafen => 'Микрофон и наушники';

  @override
  String get hotkeyStream => 'Начать или закончить трансляцию';

  @override
  String get hotkeyStreamPicture => 'Картинка трансляции';

  @override
  String get hotkeyStreamSound => 'Звук трансляции';

  @override
  String get hotkeyWindow => 'Показать или скрыть окно';

  @override
  String fileSavedSize(String size) {
    return '$size · сохранено';
  }

  @override
  String get fileGone => 'Файла там больше нет';

  @override
  String get voiceVersion => 'Версия обработки';

  @override
  String get voiceNew => 'New';

  @override
  String get settingMicClicks => 'Убирать щелчки мыши и клавиатуры';

  @override
  String get settingMicClicksDescription =>
      'Распознаёт голос и глушит всё остальное. Между словами щелчков не слышно совсем, во время речи они становятся тише. Голос может звучать чуть менее естественно.';

  @override
  String get settingAutoGain => 'Автоусиление микрофона';

  @override
  String get settingAutoGainMemory =>
      'Держит голос на одной громкости и запоминает подходящее усиление для каждого микрофона';

  @override
  String get settingNoiseSuppressionDescription =>
      'Убирает фоновый шум: вентилятор, клавиатуру, улицу';

  @override
  String get voiceLegacy => 'Legacy';

  @override
  String get voiceLevel => 'Обработка голоса';

  @override
  String get voiceLevelNone => 'Нет';

  @override
  String get voiceLevelUsual => 'Стандартно';

  @override
  String get voiceLevelMost => 'Максимум';

  @override
  String get voiceLevelNoneNote =>
      'Звук идёт как есть. Для тех, у кого уже хороший микрофон и тихая комната.';

  @override
  String get voiceLevelUsualNote =>
      'Убирает шум и выравнивает громкость. Голос звучит естественно. Подойдёт большинству.';

  @override
  String get voiceLevelMostNote =>
      'Сильнее убирает шум и выравнивает громкость. Для шумной комнаты.';

  @override
  String get voiceStrengthOff => 'Откл';

  @override
  String get voiceStrengthOn => 'Вкл';

  @override
  String get voiceStrengthMost => 'Макс';

  @override
  String get voiceVolume => 'Громкость голоса';

  @override
  String get voiceVolumeNote => 'Работает вместе с автогромкостью.';

  @override
  String get voiceNoise => 'Шумодав';

  @override
  String get voiceNoiseNote =>
      'Убирает шум комнаты, вентиляторы и чужие звуки. Сильнее всего нагружает компьютер.';

  @override
  String get voiceEven => 'Компрессия';

  @override
  String get voiceEvenNote =>
      'Делает громкие слова тише, чтобы речь звучала ровнее.';

  @override
  String get voiceClicks => 'Щелчки клавиатуры и мыши';

  @override
  String get voiceClicksNote => 'Убирает стук клавиш и клики.';

  @override
  String get voiceWithNoise => 'Работает вместе с шумодавом.';

  @override
  String get voiceDeclip => 'Исправление перегруза';

  @override
  String get voiceDeclipNote =>
      'Восстанавливает срезанные верхушки волны, если микрофон слишком громкий.';

  @override
  String get voiceGain => 'Автогромкость';

  @override
  String get voiceGainNote =>
      'Вас слышно одинаково громко с любым микрофоном. Громкость в системе не меняется.';

  @override
  String get voiceSilence => 'Тишина между словами';

  @override
  String get voiceSilenceNote => 'Глушит остатки фона, пока вы молчите.';

  @override
  String get voiceReset => 'Вернуть как было';

  @override
  String get voiceListenNote =>
      'Лучше в наушниках. «Слышать себя» выключает микрофон для собеседников, «Мониторинг» оставляет его включённым. Вы слышите себя уже с обработкой, поэтому с небольшой задержкой.';

  @override
  String get voiceFormerOpen => 'Открыть';

  @override
  String get voiceExtOff =>
      'Включите расширение, и здесь появятся его настройки.';

  @override
  String get voiceBroken =>
      'Нейросеть не запустилась, поэтому работает обычное шумоподавление. Переустановите программу.';

  @override
  String get voiceSlow =>
      'Компьютер сейчас не успевает, поэтому работает обычное шумоподавление. Нейросеть вернётся сама.';

  @override
  String get voiceSectionVolume => 'Громкость';

  @override
  String get phoneNoiseUsual => 'Обычное';

  @override
  String get phoneNoiseNetwork => 'Нейросеть';

  @override
  String get phoneNoiseOffNote => 'Слышно всё, что вокруг вас.';

  @override
  String get phoneNoiseUsualNote =>
      'Как раньше: убирает ровный шум, например вентилятор.';

  @override
  String get phoneNoiseNetworkNote =>
      'То же, что в программе для компьютера: убирает шум комнаты и чужие звуки. Тратит больше батареи. Если телефон не успевает, само переключается на обычное.';

  @override
  String get phoneNoiseSlow =>
      'Телефон не успевает, поэтому сейчас работает обычное шумоподавление.';

  @override
  String get phoneNoiseBroken =>
      'Нейросеть не запустилась, поэтому сейчас работает обычное шумоподавление.';

  @override
  String get devicesTitle => 'Устройства';

  @override
  String devicesHint(String address) {
    return 'Где открыт $address. Если устройство незнакомое, выйдите на нём и смените пароль.';
  }

  @override
  String get devicesThis => 'это устройство';

  @override
  String deviceLastSeen(String when) {
    return 'было в сети $when';
  }

  @override
  String get devicesAlone => 'Больше нигде не открыт.';

  @override
  String get devicesEndAll => 'Выйти со всех, кроме этого';

  @override
  String get devicesEndTitle => 'Выйти на этом устройстве?';

  @override
  String devicesEndText(String name) {
    return 'На устройстве «$name» нужно будет войти заново. Переписка останется на сервере.';
  }

  @override
  String get devicesEndAllTitle => 'Выйти на всех остальных?';

  @override
  String get devicesEndAllText =>
      'Останется только это устройство. На других нужно будет войти заново.';

  @override
  String get signInTitle => 'Вход';

  @override
  String get passwordRowHint =>
      'После смены на других устройствах нужно будет войти заново.';

  @override
  String get passwordChange => 'Сменить пароль';

  @override
  String get passwordSubmit => 'Сменить';

  @override
  String get passwordCurrent => 'Текущий пароль';

  @override
  String get passwordAgain => 'Новый пароль ещё раз';

  @override
  String get passwordDiffers => 'Новые пароли не совпадают.';

  @override
  String get passwordChangeNote =>
      'Фраза восстановления продолжит работать. На других устройствах нужно будет войти заново.';

  @override
  String get passwordChanged => 'Пароль изменён';

  @override
  String get helpTitle => 'Помощь';

  @override
  String get reportTitle => 'Сообщить об ошибке или идее';

  @override
  String get reportRowHint => 'Можно приложить журнал за последние минуты.';

  @override
  String get reportOpen => 'Сообщить';

  @override
  String get reportBug => 'Ошибка';

  @override
  String get reportIdea => 'Предложение';

  @override
  String get reportWhen => 'Когда случилось';

  @override
  String get reportFiveMinutes => 'За 5 минут';

  @override
  String get reportHalfHour => 'За 30 минут';

  @override
  String get reportHour => 'За час';

  @override
  String get reportWhatBug => 'Что случилось';

  @override
  String get reportWhatIdea => 'Что улучшить';

  @override
  String get reportHintBug => 'Что вы делали и что пошло не так';

  @override
  String get reportHintIdea => 'Чего не хватает или что неудобно';

  @override
  String get reportShow => 'Что будет отправлено';

  @override
  String get reportHide => 'Скрыть журнал';

  @override
  String get reportNoteBug =>
      'Уйдут описание, версия программы и системы и журнал. Текста сообщений и паролей в журнале нет, адреса заменены на *.';

  @override
  String get reportNoteIdea =>
      'Уйдут только описание и версия программы и системы. Журнал не прикладывается.';

  @override
  String get reportNobody =>
      'На этом сервере обращения никто не получает. Его можно сохранить в файл и передать самому.';

  @override
  String get reportSave => 'Сохранить в файл';

  @override
  String get reportSend => 'Отправить';

  @override
  String get reportSent => 'Отправлено, спасибо';

  @override
  String get reportSentHint =>
      'Если понадобятся подробности, вам напишут в личные сообщения.';

  @override
  String get reportAgain => 'Написать ещё';

  @override
  String get reportsTitle => 'Обращения';

  @override
  String get reportsReceived => 'Полученные обращения';

  @override
  String get reportsReceivedHint =>
      'Эту строку видите только вы: обращения с этого сервера приходят вам.';

  @override
  String get reportsOpen => 'Открыть';

  @override
  String get reportsAll => 'Все';

  @override
  String get reportsBugs => 'Ошибки';

  @override
  String get reportsIdeas => 'Предложения';

  @override
  String get reportsEmpty => 'Пока ничего нет';

  @override
  String get reportsPick => 'Выбрать';

  @override
  String reportsPickAll(int n) {
    return 'Выбрать все ($n)';
  }

  @override
  String reportsPicked(int n) {
    return 'Выбрано: $n';
  }

  @override
  String get reportsExportAll => 'Выгрузить все';

  @override
  String reportsExportPicked(int n) {
    return 'Выгрузить выбранные ($n)';
  }

  @override
  String get reportExport => 'Выгрузить';

  @override
  String get reportWrite => 'Написать';

  @override
  String get reportJournal => 'Журнал';

  @override
  String reportJournalFor(int n) {
    return 'Журнал за $n мин';
  }

  @override
  String get reportDelete => 'Удалить';

  @override
  String get reportDeleteTitle => 'Удалить обращение?';

  @override
  String get reportDeleteText =>
      'Оно исчезнет только у вас, в том числе из переписки с этим человеком.';

  @override
  String get serversOnVps => 'На VPS';

  @override
  String get hostFailed => 'Не запустился';

  @override
  String hostLineRelay(String domain) {
    return '$domain, через интернет';
  }

  @override
  String hostLineLocal(String domain) {
    return '$domain, только моя сеть';
  }

  @override
  String hostPortTaken(String port) {
    return 'Порт $port занят другой программой. Koksha может взять свободный.';
  }

  @override
  String get hostTakeFreePort => 'Взять свободный порт';

  @override
  String get hostPortHint => 'Подобрать свободный';

  @override
  String errorPortTaken(String port) {
    return 'Порт $port занят другой программой. Введите другой или оставьте поле пустым.';
  }

  @override
  String get hostDelete => 'Удалить';

  @override
  String get hostDeleteTitle => 'Удалить сервер?';

  @override
  String hostDeleteText(String name) {
    return '«$name» и всё, что на нём есть: аккаунты, переписка и файлы, удалятся с этого компьютера. Вернуть их будет нельзя.';
  }

  @override
  String extSwitchOn(String name) {
    return '$name: работает';
  }

  @override
  String extSwitchPaused(String name) {
    return '$name: на паузе';
  }

  @override
  String get extWorks => 'Работает';

  @override
  String get extPaused => 'На паузе';

  @override
  String get extSwitchMore => 'Ещё расширения';

  @override
  String get extShowSwitch => 'Показывать переключатель вверху';

  @override
  String get extShowSwitchPhone => 'Показывать переключатель в боковом меню';

  @override
  String get extShowSwitchHint =>
      'Он ставит расширение на паузу и включает снова.';

  @override
  String get rackOrder => 'Порядок обработки';

  @override
  String get rackOrderReset => 'Вернуть порядок';

  @override
  String get rackOrderNote =>
      'Модули с точками слева можно перетаскивать. Исправление перегруза всегда первое, лимитер всегда последний.';

  @override
  String get rackMove => 'Перетащите, чтобы изменить порядок';

  @override
  String get rackOwn =>
      'Работает только ваша настройка. Выключите 🎚️ вверху, и вернётся обычная обработка. Настройка сохранится.';

  @override
  String get rackCleaning => 'Очистка и громкость';

  @override
  String get rackCleaningNote => 'Шум, щелчки и громкость голоса.';

  @override
  String get rackNetwork => 'Нейросеть';

  @override
  String get rackWayFresh => 'Новый';

  @override
  String get rackWayFormer => 'Прежний';

  @override
  String get rackClean => 'Сила шумодава';

  @override
  String get rackEven => 'Ровность';

  @override
  String get rackTwoNoises =>
      'Включены сразу два шумодава: нейросеть и по образцу. Голос может звучать глухо.';

  @override
  String get rackClicksNeedNetwork =>
      'Новый способ работает через нейросеть. Без неё действует только прежний.';

  @override
  String get rackExport => 'Выгрузить в файл';

  @override
  String get rackImport => 'Загрузить из файла';

  @override
  String rackImported(String name) {
    return 'Загружен пресет «$name»';
  }

  @override
  String get rackImportBroken => 'Это не пресет микрофона Koksha';

  @override
  String get rackIsThere => 'Настройка находится в разделе «Голос и микрофон».';

  @override
  String get reportMenu => 'Сообщить об ошибке';

  @override
  String get compactMode => 'Компактный режим';

  @override
  String get compactExit => 'Развернуть программу';

  @override
  String get callOpen => 'Открыть звонок';

  @override
  String get clipToCorner => 'В угол';

  @override
  String get clipBack => 'Вернуть в чат';

  @override
  String get clipInCorner => 'Играет в углу';

  @override
  String get voiceStop => 'Остановить и прослушать';

  @override
  String get voiceDelete => 'Удалить запись';

  @override
  String get personTileCommon => 'Общие группы';

  @override
  String get personTileCommonShort => 'Общие';

  @override
  String get personTileSound => 'Звук';

  @override
  String get personNoteMine => 'Моя заметка';

  @override
  String personCommonWith(String name) {
    return 'Общие с $name';
  }

  @override
  String get searchScope => 'Где и от кого искать';

  @override
  String get searchWhere => 'Где';

  @override
  String get searchWho => 'От кого';

  @override
  String get searchInAll => 'Везде';

  @override
  String get searchInDirect => 'Личные чаты';

  @override
  String get searchInGroups => 'Группы';

  @override
  String get searchInServers => 'Серверы';

  @override
  String get searchInList => 'Чаты и серверы';

  @override
  String get searchPlaceHint => 'Чат или сервер';

  @override
  String get searchFromMe => 'Я';

  @override
  String get reportsAnyState => 'Любые';

  @override
  String get reportsState => 'Состояние';

  @override
  String get reportWaiting => 'Ожидает';

  @override
  String get reportWorking => 'В работе';

  @override
  String get reportChecking => 'На проверке';

  @override
  String get reportPostponed => 'Отложено';

  @override
  String get reportSolved => 'Решено';

  @override
  String get mentionedYou => 'Вас упомянули';

  @override
  String get mentionOnline => 'все, кто сейчас в сети';

  @override
  String get mentionHere => 'все, у кого есть доступ к каналу';

  @override
  String get mentionEveryone => 'все участники';

  @override
  String get settingAway => 'Когда Koksha свёрнута';

  @override
  String get awayPopups => 'Всплывающие уведомления';

  @override
  String get awayPopupsNote =>
      'Показывает сама Koksha в углу экрана, даже если уведомления Windows выключены';

  @override
  String get awaySystem => 'Уведомления Windows';

  @override
  String get awaySystemNote =>
      'Показывает система и хранит в своём центре уведомлений';

  @override
  String get awayShow => 'Показывать';

  @override
  String get awayShowNote => 'Уведомления системы';

  @override
  String get awayShowPhoneNote => 'Уведомления телефона';

  @override
  String get awayNone => 'Не показывать';

  @override
  String get awayNoneNote =>
      'Остаются звук, число непрочитанных и мигание на панели задач';

  @override
  String get awayNonePhoneNote => 'Остаются звук и число непрочитанных';

  @override
  String get settingMentions => 'Упоминания';

  @override
  String get settingMentionsMe => 'Меня упомянули';

  @override
  String get settingMentionsMeDescription =>
      'Уведомлять, даже если чат без звука.';

  @override
  String get settingMentionsAll => 'Общие: @online, @here, @everyone';

  @override
  String get settingMentionsAllDescription => 'Когда зовут сразу всех.';

  @override
  String get roomMentionsMe => 'Упоминания меня';

  @override
  String get roomMentionsAll => 'Общие упоминания';

  @override
  String settingHideConnection(String title) {
    return 'Скрыть уведомление «$title»';
  }

  @override
  String settingHideConnectionDescription(String channel) {
    return 'Откроются настройки Android: выключите там «$channel». Сообщения и звонки продолжат приходить.';
  }

  @override
  String get settingHideConnectionOpen => 'Открыть';

  @override
  String get emojiCredit =>
      'Смайлики: Noto Emoji от Google, лицензии OFL 1.1 и CC BY 4.0';

  @override
  String get extPermDrawings =>
      'Показывать рисунки трансляции другим программам на этом компьютере';

  @override
  String get obsOff => 'Расширение выключено, ссылка не работает.';

  @override
  String get obsLink => 'Ссылка для OBS';

  @override
  String get obsCopy => 'Скопировать';

  @override
  String get obsCopied => 'Скопировано';

  @override
  String get obsChange => 'Сменить ссылку';

  @override
  String get obsLinkHint =>
      'Ссылка работает только на этом компьютере и не меняется сама. Смените её, если случайно показали зрителям.';

  @override
  String get obsBusy =>
      'Адрес этой ссылки занят другой программой. Смените ссылку и вставьте новую в OBS.';

  @override
  String get obsHow => 'Как подключить';

  @override
  String get obsStep1 => 'В OBS добавьте источник «Браузер».';

  @override
  String get obsStep2 => 'Вставьте ссылку, размер поставьте как у трансляции.';

  @override
  String get obsStep3 => 'Поместите источник над захватом экрана.';

  @override
  String get obsConnected => 'OBS подключён';

  @override
  String get obsWaiting => 'OBS пока не подключён';
}
