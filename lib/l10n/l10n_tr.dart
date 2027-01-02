// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'l10n.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class L10nTr extends L10n {
  L10nTr([String locale = 'tr']) : super(locale);

  @override
  String get appName => 'Koksha';

  @override
  String get navChats => 'Sohbetler';

  @override
  String get navContacts => 'Kişiler';

  @override
  String get navSettings => 'Ayarlar';

  @override
  String get navShowcase => 'Bileşen vitrini';

  @override
  String get fieldShowPassword => 'Parolayı göster veya gizle';

  @override
  String get fieldClear => 'Temizle';

  @override
  String get back => 'Geri';

  @override
  String get close => 'Kapat';

  @override
  String get chatsTitle => 'Sohbetler';

  @override
  String get chatsEmpty =>
      'Henüz sohbet yok. Kişiler\'de birini bulup ona yaz ya da bir grup oluştur.';

  @override
  String get chatPick => 'Soldan bir sohbet seç';

  @override
  String get chatSaved => 'Kayıtlı mesajlar';

  @override
  String get chatSavedHint => 'Kendin için notlar ve dosyalar';

  @override
  String get chatUntitled => 'Adsız';

  @override
  String get chatEmpty => 'Mesaj yok';

  @override
  String get linkOffline =>
      'Sunucuya bağlantı yok. Bağlantı gelince mesajlar gönderilecek';

  @override
  String get linkConnecting => 'Bağlanıyor…';

  @override
  String get timelineEmpty =>
      'Henüz mesaj yok. Yazdığın her şey bu cihazda şifrelenir.';

  @override
  String get timelineError => 'Mesajlar yüklenemedi';

  @override
  String membersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count üye',
      one: '$count üye',
    );
    return '$_temp0';
  }

  @override
  String get typingDm => 'yazıyor…';

  @override
  String typingOne(String name) {
    return '$name yazıyor…';
  }

  @override
  String typingMany(int count) {
    return '$count kişi yazıyor…';
  }

  @override
  String get msgWaiting => 'Şifre çözme anahtarı bekleniyor…';

  @override
  String get msgUndecryptable => 'Mesajın şifresi çözülemedi';

  @override
  String get msgRedacted => 'Mesaj silindi';

  @override
  String get msgMemberChange => 'Üyeler değişti';

  @override
  String get msgRoomRenamed => 'Grubun adı değişti';

  @override
  String get msgUnsupported => 'Desteklenmeyen olay';

  @override
  String get msgFile => 'Dosya';

  @override
  String get msgEdited => 'düzenlendi';

  @override
  String get msgFailed => 'gönderilmedi';

  @override
  String get roomPin => 'Sabitle';

  @override
  String get roomUnpin => 'Sabitlemeyi kaldır';

  @override
  String get roomMute => 'Sessize al';

  @override
  String get roomMuteHour => '1 saat';

  @override
  String get roomMute8h => '8 saat';

  @override
  String get roomMuteDay => '1 gün';

  @override
  String get roomMuteForever => 'Her zaman';

  @override
  String get roomUnmute => 'Bildirimleri aç';

  @override
  String get roomMarkUnread => 'Okunmadı olarak işaretle';

  @override
  String get roomMarkRead => 'Okundu olarak işaretle';

  @override
  String get personAliasNote => 'Takma ad ve not';

  @override
  String get personAlias => 'Takma ad (yalnızca sen görürsün)';

  @override
  String get personNote => 'Not (yalnızca sen görürsün)';

  @override
  String get msgReply => 'Yanıtla';

  @override
  String get msgReplyQuote => 'Alıntıyla yanıtla';

  @override
  String get msgForward => 'İlet';

  @override
  String get msgSelect => 'Seç';

  @override
  String msgForwardedFrom(String name) {
    return 'İletildi: $name';
  }

  @override
  String get msgForwardTitle => 'Şuraya ilet…';

  @override
  String get msgForwarded => 'İletildi';

  @override
  String msgSelectedCount(int count) {
    return 'Seçilen: $count';
  }

  @override
  String get msgDeleteSelected => 'Seçilen mesajlar silinsin mi?';

  @override
  String get msgCopied => 'Kopyalandı';

  @override
  String get fmtBold => 'Kalın';

  @override
  String get fmtItalic => 'İtalik';

  @override
  String get fmtUnderline => 'Altı çizili';

  @override
  String get fmtStrike => 'Üstü çizili';

  @override
  String get fmtCode => 'Kod';

  @override
  String get fmtSpoiler => 'Spoiler';

  @override
  String get msgEdit => 'Düzenle';

  @override
  String get msgCopy => 'Kopyala';

  @override
  String get msgCopySelected => 'Seçileni kopyala';

  @override
  String get msgDelete => 'Sil';

  @override
  String get msgDeleteForMe => 'Benden sil';

  @override
  String get msgDeleteForAll => 'Herkesten sil';

  @override
  String get msgRetry => 'Yeniden gönder';

  @override
  String get msgDiscard => 'Taslağı sil';

  @override
  String memberJoined(String name) {
    return '$name gruba katıldı';
  }

  @override
  String memberInvited(String name) {
    return '$name davet edildi';
  }

  @override
  String memberLeft(String name) {
    return '$name gruptan ayrıldı';
  }

  @override
  String memberKicked(String name) {
    return '$name gruptan çıkarıldı';
  }

  @override
  String roomRenamedTo(String who, String name) {
    return '$who grubun adını “$name” yaptı';
  }

  @override
  String get composerHint => 'Mesaj';

  @override
  String get composerSend => 'Gönder';

  @override
  String get composerAttach => 'Dosya ekle';

  @override
  String get composerEditing => 'Mesaj düzenleniyor';

  @override
  String composerReplyTo(String name, String text) {
    return '$name için yanıt: $text';
  }

  @override
  String get fileSave => 'Kaydet';

  @override
  String fileSaved(String path) {
    return 'Kaydedildi: $path';
  }

  @override
  String get fileUnavailable => 'Dosya kullanılamıyor';

  @override
  String sizeBytes(int n) {
    return '$n B';
  }

  @override
  String sizeKb(String n) {
    return '$n KB';
  }

  @override
  String sizeMb(String n) {
    return '$n MB';
  }

  @override
  String sizeGb(String n) {
    return '$n GB';
  }

  @override
  String get groupNew => 'Yeni grup';

  @override
  String get groupName => 'Ad';

  @override
  String get groupPick => 'Kimler eklensin:';

  @override
  String get groupNoContacts => 'Henüz kişi yok. Üyeleri sonra ekleyebilirsin.';

  @override
  String get groupCreate => 'Oluştur';

  @override
  String get groupCantAdd => 'Yalnızca kişilerindeki insanları ekleyebilirsin';

  @override
  String get groupLeave => 'Gruptan ayrıl';

  @override
  String get membersTitle => 'Üyeler';

  @override
  String get membersAdd => 'Ekle';

  @override
  String membersYou(String name) {
    return '$name (sen)';
  }

  @override
  String get roleOwner => 'sahip';

  @override
  String get roleAdmin => 'yönetici';

  @override
  String get contactsTitle => 'Kişiler';

  @override
  String get contactsSearchHint => 'Ad ya da ad@sunucu';

  @override
  String get contactsNotFound => 'Kimse bulunamadı';

  @override
  String get contactsAdd => 'Kişi ekle';

  @override
  String get contactsWrite => 'Yaz';

  @override
  String get contactsRequestSent => 'İstek gönderildi';

  @override
  String get contactsIncoming => 'Seni eklemek isteyenler';

  @override
  String get contactsAccept => 'Kabul et';

  @override
  String get contactsDecline => 'Reddet';

  @override
  String get contactsList => 'Kişiler';

  @override
  String get contactsEmpty =>
      'Burada henüz kimse yok. Birini adıyla veya adresiyle bulup istek gönder.';

  @override
  String get contactsOutgoing => 'İsteklerin';

  @override
  String get contactsCancelRequest => 'Geri çek';

  @override
  String get contactsBlocked => 'Engellenenler';

  @override
  String get contactsUnblock => 'Engeli kaldır';

  @override
  String get contactsRemove => 'Kişilerden çıkar';

  @override
  String get contactsBlock => 'Engelle';

  @override
  String get contactsMore => 'Diğer';

  @override
  String get contactsForbidden => 'Bu işlem yapılamıyor';

  @override
  String get contactsNeedAccept => 'İsteğin kabul edilince yazabilirsin';

  @override
  String get authRegister => 'Kaydol';

  @override
  String get authLogin => 'Giriş yap';

  @override
  String get authCancel => 'İptal';

  @override
  String get authServer => 'Sunucu';

  @override
  String get authServerHint => 'example.org';

  @override
  String get authServerOrLinkHint => 'example.org ya da davet bağlantısı';

  @override
  String get authServerApply => 'Tamam';

  @override
  String get authServerSearching => 'Sunucu aranıyor…';

  @override
  String authServerLine(String domain) {
    return 'Sunucu: $domain';
  }

  @override
  String get authServerChange => 'Başka sunucu';

  @override
  String get authUsername => 'Ad';

  @override
  String get authUsernameHint => 'Latin harfleri, rakamlar, nokta, _ ve -';

  @override
  String authAddressPreview(String address) {
    return 'Adresin: $address';
  }

  @override
  String get authInvite => 'Davet kodu';

  @override
  String get authInviteHint => 'Sunucunun sahibi verir';

  @override
  String get authPassword => 'Parola';

  @override
  String get authPasswordWarning =>
      'Parola, anahtarını şifreler ve bu cihazdan asla çıkmaz. Kurtarılamaz, bu yüzden iyi hatırla.';

  @override
  String get authCreate => 'Hesap oluştur';

  @override
  String get authNameTaken => 'Bu ad alınmış';

  @override
  String get authInviteWrong => 'Davet kodu yanlış ya da zaten kullanılmış';

  @override
  String get authBadInput => 'Adı ve parolayı kontrol et';

  @override
  String get authLoginField => 'Ad ya da adres';

  @override
  String authLoginHint(String server) {
    return 'ad ya da ad@$server';
  }

  @override
  String get authWrongPassword => 'Ad veya parola yanlış';

  @override
  String get accountsTitle => 'Hesaplar';

  @override
  String accountsCurrent(String address) {
    return '$address · şu anki';
  }

  @override
  String get accountsSwitch => 'Geç';

  @override
  String get accountsLogout => 'Çıkış yap';

  @override
  String get accountsAdd => 'Hesap ekle';

  @override
  String get errorInvalidUrl => 'Bu bir sunucu adresine benzemiyor';

  @override
  String get errorNetwork =>
      'Sunucu yanıt vermiyor. Adresi ve internet bağlantını kontrol et';

  @override
  String get errorNotKoksha => 'Bu adreste Koksha sunucusu yok';

  @override
  String errorApi(String code) {
    return 'Sunucu hata döndürdü: $code';
  }

  @override
  String get errorInvalidAddress =>
      'Geçersiz ad. Latin harfleri, rakamlar, nokta, _ ve - kullan';

  @override
  String get errorCrypto => 'Hesap anahtarının şifresi çözülemedi';

  @override
  String get errorRegistrationClosed => 'Bu sunucuda kayıt kapalı';

  @override
  String get errorNoServer =>
      'Hiçbir sunucu yanıt vermiyor. İnternet bağlantını kontrol et';

  @override
  String get errorIncompatible =>
      'Sunucunun sürümü uygulamanın bu sürümüne uymuyor';

  @override
  String get errorRateLimited => 'Çok fazla deneme. Biraz bekle';

  @override
  String get errorUnavailable =>
      'Diğer sunucu şu anda yanıt vermiyor. Daha sonra yeniden dene';

  @override
  String get errorUnauthorized =>
      'Oturum artık geçerli değil, yeniden giriş yap';

  @override
  String get errorGone => 'Bu hesap başka bir sunucuya taşındı';

  @override
  String errorMovedTo(String address) {
    return 'Bu hesap taşındı. Yeni adres: $address';
  }

  @override
  String get errorStorage => 'Bu cihazdaki veriler açılamadı';

  @override
  String get errorIo => 'Dosya okunamadı veya yazılamadı';

  @override
  String get errorSshAuth =>
      'VPS kullanıcı adını, parolayı veya anahtarı reddetti. root ya da sudo yetkili bir kullanıcı gerekli';

  @override
  String get errorHostKeyChanged =>
      'VPS anahtarı son girişten beri değişti. Sistemi yeniden kurmadıysan dur: biri onun yerine geçiyor olabilir';

  @override
  String errorInstall(String details) {
    return 'Kurulum durdu: $details';
  }

  @override
  String get errorUnknown => 'Bilinmeyen hata';

  @override
  String get settingsTitle => 'Ayarlar';

  @override
  String get settingsSectionAppearance => 'Görünüm';

  @override
  String get settingTheme => 'Tema';

  @override
  String get settingThemeDescription => 'Tüm uygulamanın renkleri';

  @override
  String get themeDark => 'Koyu';

  @override
  String get themeGray => 'Gri';

  @override
  String get themeNight => 'Gece';

  @override
  String get themeLight => 'Açık';

  @override
  String get showcaseTitle => 'Bileşen vitrini';

  @override
  String get showcaseIntro =>
      'Arayüzün tüm öğeleri, tüm temalarda. Yeni bir öğe önce burada görünür.';

  @override
  String get showcaseSample => 'Örnek metin';

  @override
  String get showcasePrimary => 'Birincil';

  @override
  String get showcaseSecondary => 'İkincil';

  @override
  String get showcaseDanger => 'Tehlike';

  @override
  String get showcaseGhost => 'Saydam';

  @override
  String get showcaseBusy => 'Yükleniyor';

  @override
  String get showcaseDisabled => 'Devre dışı';

  @override
  String get showcaseFieldError => 'Hata metni';

  @override
  String get settingsSectionNotifications => 'Bildirimler';

  @override
  String get settingsSectionDesktop => 'Uygulama';

  @override
  String get settingNotifyHide => 'Bildirimlerde gizle';

  @override
  String get settingNotifyHideDescription =>
      'Gizlenenlerin yerine noktalar görünür. Okumak için fareyi bildirimin üzerine getirin.';

  @override
  String get settingNotifyHideSystem =>
      'Sistem bildirimleri gizlenenler olmadan gösterir: metin yerine “Yeni mesaj”, ad yerine Koksha.';

  @override
  String get notifyHideNothing => 'Hiçbir şey';

  @override
  String get notifyHideText => 'Mesaj';

  @override
  String get notifyHideAll => 'Her şey';

  @override
  String get settingNotifyHideFromViewers => 'Yayın izleyicilerinden gizle';

  @override
  String get settingNotifyHideFromViewersDescription =>
      'Siz bildirimleri her zamanki gibi okursunuz, izleyiciler yalnızca noktalar görür.';

  @override
  String get settingNotifyHideFromViewersSystem =>
      'Ekranı paylaşırken bildirimlerde yalnızca “Yeni mesaj” yazar.';

  @override
  String get notificationPicture => 'Fotoğraf';

  @override
  String get settingCloseToTray => 'Bildirim alanına kapat';

  @override
  String get settingCloseToTrayDescription =>
      'Kapatma düğmesi pencereyi gizler, uygulama bildirim alanında kalır';

  @override
  String get settingAutostart => 'Sistemle birlikte başlat';

  @override
  String get settingAutostartDescription =>
      'Uygulama bildirim alanında gizli olarak başlar';

  @override
  String get settingScreenAwake => 'Arama sırasında ekranı açık tut';

  @override
  String get settingScreenAwakeDescription =>
      'Aramadayken bilgisayar ve telefon uyku moduna geçmez.';

  @override
  String get profileTitle => 'Profil';

  @override
  String get profileSave => 'Kaydet';

  @override
  String get profileDiscoverable => 'Beni adımla bulabilsinler';

  @override
  String get profileDiscoverableDescription =>
      'Bu ve diğer sunuculardaki insanlar seni aramada bulur. Tam adresinle her zaman bulunabilirsin';

  @override
  String get notificationNewMessage => 'Yeni mesaj';

  @override
  String get trayOpen => 'Aç';

  @override
  String get trayQuit => 'Çık';

  @override
  String get notificationChannel => 'Mesajlar';

  @override
  String get callStart => 'Ara';

  @override
  String get callJoin => 'Aramaya katıl';

  @override
  String get callIncoming => 'Gelen arama';

  @override
  String callIncomingGroup(String name) {
    return '$name arıyor';
  }

  @override
  String get callAccept => 'Yanıtla';

  @override
  String get callDecline => 'Reddet';

  @override
  String get callHangUp => 'Kapat';

  @override
  String get callMicOn => 'Mikrofonu aç';

  @override
  String get callMicOff => 'Mikrofonu kapat';

  @override
  String get callCameraOn => 'Kamerayı aç';

  @override
  String get callCameraOff => 'Kamerayı kapat';

  @override
  String get callConnecting => 'Bağlanıyor…';

  @override
  String get callWaitingKey => 'Şifreleme anahtarı alınıyor…';

  @override
  String get callWaiting => 'Yanıt bekleniyor';

  @override
  String get callEncrypted => 'Arama şifreli';

  @override
  String get callYou => 'Sen';

  @override
  String callDeclinedBy(String name) {
    return '$name yanıt veremiyor';
  }

  @override
  String get settingsSectionCalls => 'Ses ve mikrofon';

  @override
  String get settingsSectionSounds => 'Sesler';

  @override
  String get soundThemeTitle => 'Ses teması';

  @override
  String get soundThemeHint =>
      'Tema, kendi dosyalarınız dışındaki tüm sesleri değiştirir. Aşağıda her biri ayrı ayrı seçilebilir.';

  @override
  String get soundThemeCalm => 'Sakin';

  @override
  String get soundThemeNewYear => 'Yılbaşı';

  @override
  String get soundThemeAlien => 'Uzaylı';

  @override
  String get soundThemeRetro => '8 bit';

  @override
  String get soundThemeDrops => 'Damlalar ve kuşlar';

  @override
  String get soundThemePiano => 'Piyano';

  @override
  String get soundVolume => 'Uygulama seslerinin düzeyi';

  @override
  String get soundMessage => 'Yeni mesaj';

  @override
  String get soundRing => 'Gelen arama';

  @override
  String get soundRingback => 'Yanıt bekleniyor';

  @override
  String get soundJoin => 'Biri aramaya katıldı';

  @override
  String get soundLeave => 'Biri aramadan ayrıldı';

  @override
  String get soundStreamStart => 'Biri yayın başlattı';

  @override
  String get soundStreamStop => 'Yayın sona erdi';

  @override
  String get soundViewerJoin => 'Biri yayına katıldı';

  @override
  String get soundViewerLeave => 'Biri yayından ayrıldı';

  @override
  String get soundSwitchOn => 'Mikrofon veya ses açık';

  @override
  String get soundSwitchOff => 'Mikrofon veya ses kapalı';

  @override
  String get soundUpdate => 'Güncelleme hazır';

  @override
  String get soundAsTheme => 'Temadaki gibi';

  @override
  String get soundNone => 'Ses yok';

  @override
  String get soundPickFile => 'Dosya seç…';

  @override
  String get soundListen => 'Dinle';

  @override
  String get soundTooLarge => 'Dosya çok büyük, en fazla 10 MB olabilir';

  @override
  String get settingNoiseSuppression => 'Gürültü engelleme';

  @override
  String get settingMicDenoise => 'Kaydedilen gürültüyü kaldır';

  @override
  String get settingMicDenoiseDescription =>
      'Odanın sürekli gürültüsünü (fan, uğultu) bir kez kaydedin, sesten çıkarılır. Sinir ağı kullanmaz ve bilgisayarı neredeyse hiç yormaz.';

  @override
  String get micNoiseRecord => 'Gürültüyü kaydet';

  @override
  String get micNoiseRecordAgain => 'Gürültüyü yeniden kaydet';

  @override
  String get micNoiseRecording => 'Kaydediliyor, 4 saniye sessiz olun…';

  @override
  String get micNoiseFailed =>
      'Hiçbir şey duyulmadı. Doğru mikrofonun seçildiğini kontrol edip yeniden deneyin.';

  @override
  String get micNoiseReady =>
      'Bu mikrofonun gürültüsü kaydedildi. Gürültü veya mikrofon seviyesi değiştiyse yeniden kaydedin.';

  @override
  String get micNoiseMissing =>
      'Bu mikrofon için henüz gürültü kaydedilmedi. Düğmeye basın ve 4 saniye sessiz olun.';

  @override
  String get micCalTitle => 'Mikrofon kalibrasyonu';

  @override
  String get micCalOpen => 'Mikrofonu kalibre et';

  @override
  String get micCalNote =>
      'Odanın gürültüsünü kaydeder ve sesi normal konuşmanıza, fısıltınıza ve bağırmanıza göre ayarlar.';

  @override
  String micCalResult(String name, String level, String gain) {
    return '$name: $level, otomatik kazanç $gain';
  }

  @override
  String micCalResultOff(String name, String level) {
    return '$name: $level';
  }

  @override
  String get micCalInCall => 'Arama sırasında kullanılamaz.';

  @override
  String get micCalIntro =>
      'Uygulama mikrofonunuzun nasıl ses verdiğini öğrenecek: odanın gürültüsünü kaydedecek, ardından kısa bir metni normal sesle, fısıldayarak ve bağırarak okuyacaksınız. Yaklaşık bir dakika sürer. “Ses ve mikrofon” bölümünden istediğiniz zaman yeniden yapabilirsiniz.';

  @override
  String get micCalStart => 'Başla';

  @override
  String get micCalLater => 'Şimdi değil';

  @override
  String micCalStep(int step, int total) {
    return 'Adım $step/$total';
  }

  @override
  String get micCalQuiet => 'Sessizlik';

  @override
  String get micCalQuietText =>
      '4 saniye sessiz kalın: odanın gürültüsü kaydedilecek. Daha sonra mikrofon ayarlarından sesinizden kaldırabilirsiniz.';

  @override
  String get micCalNormal => 'Normal ses';

  @override
  String get micCalNormalText =>
      '“Kaydet”e basın ve metni arkadaşlarınızla konuştuğunuz gibi okuyun.';

  @override
  String get micCalReadNormal =>
      'O sabah şehir sessizdi. Dükkânlar yeni açılıyor, sokağa taze ekmek kokusu yayılıyordu. Kahvemi aldım, pencerenin yanına oturdum ve güzel bir günün güzel bir sohbetle başladığını düşündüm.';

  @override
  String get micCalWhisper => 'Fısıltı';

  @override
  String get micCalWhisperText =>
      'Şimdi bunu yakında biri uyuyormuş gibi fısıldayarak okuyun.';

  @override
  String get micCalReadWhisper =>
      'Sessiz ol lütfen, çocuklar uyudu. Fısıltıyla konuşalım ve koridorun ışığını kapatalım.';

  @override
  String get micCalShout => 'Bağırma';

  @override
  String get micCalShoutText =>
      'Bunu oyunun en heyecanlı anındaki gibi yüksek sesle söyleyin.';

  @override
  String get micCalReadShout =>
      'Çabuk buraya gel! Kazandık! İnanamıyorum, gerçekten kazandık!';

  @override
  String get micCalDone => 'Hazır';

  @override
  String get micCalDoneText =>
      'Mikrofon ayarlandı, otomatik kazanç açık. Kendinizi dinleyin, tercihen kulaklıkla.';

  @override
  String get micCalFinish => 'Bitir';

  @override
  String get micCalSkip => 'Adımı atla';

  @override
  String get micCalRecord => 'Kaydet';

  @override
  String get micCalAgain => 'Yeniden dene';

  @override
  String get micCalListening => 'Dinleniyor…';

  @override
  String get micCalNothing =>
      'Ses duyulmadı. Mikrofona daha yakın konuşun veya doğru mikrofonun seçildiğini kontrol edin.';

  @override
  String get micCalTooLoud =>
      'Neredeyse normal sesiniz kadar yüksekti. Daha alçak fısıldayın.';

  @override
  String get micCalTooQuiet =>
      'Neredeyse normal sesiniz kadar alçaktı. Daha yüksek deneyin.';

  @override
  String get settingEchoCancellation => 'Yankı engelleme';

  @override
  String get settingEchoCancellationDescription =>
      'Diğerleri hoparlörden dinlenirken gerekir';

  @override
  String get settingEchoCancellationPhone =>
      'Diğerleri hoparlörden duyuluyorsa gerekir';

  @override
  String get settingHighPass => 'Alçak frekans bastırma';

  @override
  String get settingHighPassDescription =>
      'Kalın uğultuyu ve masaya vurma sesini giderir';

  @override
  String get callScreenShare => 'Ekranı paylaş';

  @override
  String get callScreenStop => 'Paylaşımı durdur';

  @override
  String get callScreenPick => 'Ne paylaşılsın';

  @override
  String get callScreenScreens => 'Ekranlar';

  @override
  String get callScreenWindows => 'Pencereler';

  @override
  String get callScreenNone => 'Paylaşılacak bir şey yok';

  @override
  String get callScreenMinimized => 'Simge durumunda';

  @override
  String get callScreenWillOpen => 'Yayın başlayınca pencere açılacak.';

  @override
  String get callScreenStart => 'Paylaş';

  @override
  String get commonCancel => 'İptal';

  @override
  String callScreenOf(String name) {
    return 'Yayın ($name)';
  }

  @override
  String get callViewers => 'İzleyenler';

  @override
  String zoomReset(int percent) {
    return '%$percent · Sıfırla';
  }

  @override
  String get navServers => 'Koksha barındırma';

  @override
  String get authOwnServer => 'Kendi sunucunu kur';

  @override
  String get serversTitle => 'Kendi sunucun';

  @override
  String get serversIntro =>
      'Kendi sunucun, Debian veya Ubuntu yüklü herhangi bir VPS\'te çalışır. Adresi, kullanıcı adı ve parola ya da SSH anahtarı gerekir. Parola ve anahtar asla kaydedilmez: uygulama güncelleme veya yedek öncesinde yeniden sorar.';

  @override
  String get serversInstall => 'Kendi sunucuna kur';

  @override
  String get serversRegister => 'Orada kaydol';

  @override
  String get serversUpdate => 'Güncelle';

  @override
  String get serversStatus => 'Denetle';

  @override
  String get serversBackup => 'Yedekle';

  @override
  String get serversCopyInvite => 'Kodu kopyala';

  @override
  String get serversInviteCopied => 'Kod kopyalandı';

  @override
  String get serversRemove => 'Listeden çıkar';

  @override
  String get serversRemoveText =>
      'Sunucu VPS\'te çalışmaya devam eder, uygulama yalnızca onu unutur.';

  @override
  String get serversMore => 'Diğer';

  @override
  String get serversHost => 'VPS adresi';

  @override
  String get serversHostHint => 'IP ya da alan adı';

  @override
  String get serversPort => 'SSH bağlantı noktası';

  @override
  String get serversUser => 'Kullanıcı';

  @override
  String get serversAuthPassword => 'Parola';

  @override
  String get serversAuthKey => 'SSH anahtarı';

  @override
  String get serversPassword => 'Parola';

  @override
  String get serversSecretHelper => 'Kaydedilmez, yalnızca bu iş için gerekir';

  @override
  String get serversKey => 'Özel anahtar';

  @override
  String get serversKeyHint => 'Anahtar dosyasının içeriği, örneğin id_ed25519';

  @override
  String get serversKeyPick => 'Dosyadan yükle';

  @override
  String get serversKeyPassphrase => 'Varsa anahtarın parolası';

  @override
  String get serversNeedHost => 'VPS adresini gir';

  @override
  String get serversNeedUser => 'Kullanıcıyı gir';

  @override
  String get serversNeedPassword => 'Parolayı gir';

  @override
  String get serversNeedKey => 'Anahtarı yapıştır';

  @override
  String get serversNeedDomain => 'Alan adını gir';

  @override
  String get serversBadPort =>
      'Bağlantı noktası 1 ile 65535 arasında bir sayıdır';

  @override
  String get serversContinue => 'Devam';

  @override
  String get serversNext => 'İleri';

  @override
  String get serversBack => 'Geri';

  @override
  String get serversClose => 'Kapat';

  @override
  String get serversHide => 'Gizle';

  @override
  String get serversHideHint =>
      'Kurulum sürüyor, “Kendi sunucun” bölümünden izleyebilirsin.';

  @override
  String get serversConfirmKeyTitle => 'Sunucunun anahtarını kontrol et';

  @override
  String get serversConfirmKeyText =>
      'Bu, VPS anahtarının parmak izi. Barındırma panelinden ya da VPS\'te ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub çalıştırarak karşılaştırabilirsin. Uygulama onu hatırlar ve değişirse seni uyarır.';

  @override
  String get serversConfirmKey => 'Anahtar doğru';

  @override
  String get serversDetailSimple => 'Basit';

  @override
  String get serversDetailAdvanced => 'Gelişmiş';

  @override
  String get serversDomain => 'Alan adı';

  @override
  String get serversDomainHelper =>
      'IP adresi için ücretsiz bir sslip.io alan adı yazılır. Kendi alan adın bu VPS\'i göstermelidir.';

  @override
  String get serversAutoUpdate => 'Otomatik güncelleme';

  @override
  String get serversAutoUpdateDescription =>
      'Her gece yeni sürümü denetler, yeni sürüm başlamazsa öncekine döner';

  @override
  String get serversVoice => 'Aramalar';

  @override
  String get serversVoiceDescription =>
      'Ses ve görüntü için aynı alan adına LiveKit kurar';

  @override
  String get serversGeneral => 'Kurulum';

  @override
  String get serversName => 'Sunucu adı';

  @override
  String get serversRegistration => 'Kayıt';

  @override
  String get serversRegInvite => 'Kodla';

  @override
  String get serversRegOpen => 'Açık';

  @override
  String get serversRegClosed => 'Kapalı';

  @override
  String get serversRunMode => 'Çalıştırma biçimi';

  @override
  String get serversRunDocker => 'Docker';

  @override
  String get serversRunSystemd => 'Docker\'sız';

  @override
  String get serversCaddy => 'HTTPS\'li yerleşik web sunucusu';

  @override
  String get serversCaddyDescription =>
      'Let\'s Encrypt sertifikalı Caddy. VPS\'te zaten bir web sunucusu varsa kapat: sunucu o zaman aşağıdaki bağlantı noktasını dinler.';

  @override
  String get serversAppPort => 'Sunucu bağlantı noktası';

  @override
  String get serversMemLimit => 'Bellek sınırı';

  @override
  String get serversImage => 'Kendi Docker imajı';

  @override
  String get serversBinaryUrl => 'Sunucu programının bağlantısı';

  @override
  String get serversBinaryUrlHelper =>
      'Linux için koksha-server dosyası. Boş: en yeni sürüm';

  @override
  String get serversSettings => 'Sunucu ayarları';

  @override
  String get serversSettingsHelper => 'Boş alan varsayılan değer demektir.';

  @override
  String get serversStart => 'Kur';

  @override
  String get serversRunning => 'Sunucuda zaten bir iş çalışıyor';

  @override
  String get serversStepCheck => 'VPS denetleniyor';

  @override
  String get serversStepDeps => 'Docker ve bağımlılıklar kuruluyor';

  @override
  String get serversStepFiles => 'Ayarlar ve dosyalar';

  @override
  String get serversStepBinary => 'Sunucu indiriliyor';

  @override
  String get serversStepStart => 'Başlatma';

  @override
  String get serversStepWait => 'Sunucunun yanıtı bekleniyor';

  @override
  String get serversStepBackup => 'Yedek';

  @override
  String get serversStepDone => 'Tamam';

  @override
  String get serversJobInstall => 'Kurulum';

  @override
  String get serversJobUpdate => 'Güncelleme';

  @override
  String get serversJobStatus => 'Denetim';

  @override
  String get serversJobBackup => 'Yedekleme';

  @override
  String get serversJobFailed => 'İş durdu';

  @override
  String get serversCallsOn => 'Aramalar açık';

  @override
  String get serversCallsOff => 'Aramalar kapalı';

  @override
  String get serversLogShow => 'Günlüğü göster';

  @override
  String get serversLogHide => 'Günlüğü gizle';

  @override
  String serversLoginTitle(String target) {
    return '$target girişi';
  }

  @override
  String serversRemoveTitle(String domain) {
    return '$domain çıkarılsın mı?';
  }

  @override
  String serversInstalled(String url) {
    return 'Sunucu çalışıyor: $url';
  }

  @override
  String serversInvite(String code) {
    return 'İlk hesap için kod: $code';
  }

  @override
  String serversBackupSaved(String path) {
    return 'Yedek kaydedildi: $path';
  }

  @override
  String serversLine(String url, String login) {
    return '$url · kullanıcı $login';
  }

  @override
  String get authBack => 'Geri';

  @override
  String get authForgot => 'Parolanı mı unuttun?';

  @override
  String get authRestore =>
      'Ana sunucun yok mu oldu? Yedek sunucuda geri yükle';

  @override
  String get authNewPassword => 'Yeni parola';

  @override
  String get recoverTitle => 'Kelimelerle yeni parola';

  @override
  String get recoverHelp =>
      'Hesap adresini ve 12 kelimelik kurtarma ifadesini gir. Diğer cihazlardan çıkış yapılacak.';

  @override
  String get recoverSubmit => 'Parolayı değiştir ve giriş yap';

  @override
  String get recoverWrongPhrase => 'İfade bu hesaba uymuyor';

  @override
  String get restoreTitle => 'Yedek sunucuda geri yükle';

  @override
  String get restoreHelp =>
      'Sunucun artık çalışmıyorsa hesap yedek sunucuda geri getirilebilir. Kişilerin yeni adresi alır.';

  @override
  String get restoreServer => 'Yedek sunucu';

  @override
  String get restoreOldAddress => 'Önceki adres';

  @override
  String get restoreOldAddressHint => 'ad@eski.sunucu';

  @override
  String get restoreByPassword => 'Eski parola';

  @override
  String get restoreByPhrase => 'İfade';

  @override
  String get restoreOldPassword => 'Eski hesabın parolası';

  @override
  String get restoreNameHelp => 'Yedek sunucudaki ad, aynı kalabilir';

  @override
  String get restoreSubmit => 'Geri yükle';

  @override
  String get restoreWrongSecret => 'Parola veya ifade uymuyor';

  @override
  String get restoreNoCopy => 'Bu sunucuda bu hesabın kopyası yok';

  @override
  String get securityTitle => 'Güvenlik';

  @override
  String get securityContinue => 'Devam';

  @override
  String get securityWrongPassword => 'Parola yanlış';

  @override
  String get recoveryTitle => 'Kurtarma ifadesi';

  @override
  String get recoveryOn => 'Açık: yeni parola belirlemeni sağlar';

  @override
  String get recoveryOff => 'Kapalı: parola olmadan hesap kaybolur';

  @override
  String get recoveryEnable => 'Aç';

  @override
  String get recoveryReplace => 'Yeni ifade';

  @override
  String get recoveryDisable => 'Kapat';

  @override
  String get recoveryEnableNote =>
      'Yeni ifade için şu anki parolan gerekir. Varsa önceki ifade artık çalışmaz.';

  @override
  String get recoveryDisableNote =>
      'İfade olmadan unutulan parola kurtarılamaz.';

  @override
  String get recoveryDisabled => 'Kurtarma ifadesi kapatıldı';

  @override
  String get recoveryPhrase => 'Kurtarma ifadesi';

  @override
  String get recoveryPhraseHint => 'Boşlukla ayrılmış 12 kelime';

  @override
  String get recoveryPhraseOnce =>
      'Bu kelimeleri yaz ve cihazdan ayrı bir yerde sakla. Başka hiçbir yerde yoklar ve yeniden gösterilemezler.';

  @override
  String get recoveryCopy => 'Kopyala';

  @override
  String get recoveryCopied => 'İfade kopyalandı';

  @override
  String get recoverySaved => 'Yazdım';

  @override
  String get backupServerTitle => 'Yedek sunucu';

  @override
  String get backupServerNone => 'Seçilmedi, kopya tutulmuyor';

  @override
  String backupServerSynced(String server, String time) {
    return '$server, kopya zamanı $time';
  }

  @override
  String backupServerPending(String server) {
    return '$server, kopya henüz ulaşmadı';
  }

  @override
  String get backupServerChoose => 'Seç';

  @override
  String get backupServerChange => 'Değiştir';

  @override
  String get backupServerHelp =>
      'Yedek sunucu hesabının şifreli bir kopyasını tutar. Sunucun yok olursa hesabı parola veya ifadeyle geri yükleyebilirsin.';

  @override
  String get backupServerRemove => 'Kullanmayı bırak';

  @override
  String get backupServerRemoved => 'Yedek sunucu kaldırıldı';

  @override
  String backupServerSet(String server) {
    return 'Kopya $server sunucusuna gönderildi';
  }

  @override
  String get backupServerRefused => 'Bu sunucu kopya kabul etmiyor';

  @override
  String get moveTitle => 'Başka bir sunucuya taşın';

  @override
  String get moveDescription => 'Yeni adres, kişiler ve gruplar seninle gelir';

  @override
  String get moveOpen => 'Taşın';

  @override
  String get moveHelp =>
      'Hesap yeni sunucuda aynı anahtarla açılır. Eski sunucu ve kişilerin imzalı bir taşınma kaydı alır, grup sohbetleri yeni adresten sürer.';

  @override
  String get moveServer => 'Yeni sunucu';

  @override
  String get moveInviteHint => 'Sunucu isterse';

  @override
  String get movePasswordHelp => 'Şu anki parolan, yeni sunucuda da aynı kalır';

  @override
  String get moveSubmit => 'Taşın';

  @override
  String moveDone(String address) {
    return 'Tamam, yeni adresin: $address';
  }

  @override
  String moveDoneOldOffline(String address) {
    return 'Tamam, yeni adresin: $address. Eski sunucu yanıt vermedi, yenisi kişilerine haber verdi';
  }

  @override
  String errorHost(String reason) {
    return 'Sunucu başlamadı: $reason';
  }

  @override
  String get hostTitle => 'Bu bilgisayarda';

  @override
  String get hostIntro =>
      'Sunucu, uygulama açık olduğu sürece çalışır. Birden fazla olabilir.';

  @override
  String get hostCreate => 'Yerelde çalıştır';

  @override
  String get hostCreateHelp =>
      'Sunucunun adresi yalnızca bir kez seçilir: insanların adresleri ona bağlıdır (ad@adres).';

  @override
  String get hostName => 'Ad';

  @override
  String get hostNameHint => 'Örneğin, Ev';

  @override
  String get hostDomainField => 'Sunucu adresi';

  @override
  String get hostPort => 'Bağlantı noktası';

  @override
  String get hostCreateSubmit => 'Çalıştır';

  @override
  String get hostBadDomain =>
      'Adres, noktalı Latin harfleri ve rakamlardan oluşur, örneğin home.lan';

  @override
  String get hostBadPort =>
      'Bağlantı noktası 1024 ile 65535 arasında bir sayıdır';

  @override
  String get hostRunning => 'Çalışıyor';

  @override
  String get hostStopped => 'Durduruldu';

  @override
  String get hostStart => 'Başlat';

  @override
  String get hostStop => 'Durdur';

  @override
  String get hostAccessRelay => 'İnternet üzerinden';

  @override
  String get hostAccessLocal => 'Yalnızca kendi ağım';

  @override
  String get hostRelayHelp =>
      'Sunucuya her yerden bir aktarıcı üzerinden ulaşılır: istekleri bilgisayarına ileten herkese açık bir Koksha sunucusu. Genel IP ve alan adı gerekmez. Adres pc-….aktarıcı-alan-adı biçimindedir ve hiç değişmez.';

  @override
  String get hostRelay => 'Aktarıcı';

  @override
  String get hostRelayFieldHelp =>
      'Aktarıcısı açık olan herkese açık bir sunucunun adresi';

  @override
  String hostDirectOn(String url) {
    return 'Yönlendirici üzerinden doğrudan erişim: $url';
  }

  @override
  String get hostDirectOff =>
      'Doğrudan erişim yok: yönlendirici 443 numaralı bağlantı noktasını açmadı, her şey aktarıcıdan geçiyor.';

  @override
  String get errorNotRelay => 'Bu sunucu aktarıcı olarak çalışmıyor';

  @override
  String get presenceOnline => 'çevrimiçi';

  @override
  String get presenceOnlinePhone => 'telefondan çevrimiçi';

  @override
  String get presenceIdle => 'uykuda';

  @override
  String get presenceBusy => 'meşgul';

  @override
  String get presenceDnd => 'rahatsız etmeyin';

  @override
  String presenceLastSeen(String when) {
    return 'son görülme: $when';
  }

  @override
  String lastSeenYesterday(String time) {
    return 'dün $time';
  }

  @override
  String lastSeenDate(String date, String time) {
    return '$date $time';
  }

  @override
  String get statusTitle => 'Durum';

  @override
  String get statusOnline => 'Çevrimiçi';

  @override
  String get statusBusy => 'Meşgul';

  @override
  String get statusDnd => 'Rahatsız etmeyin';

  @override
  String get statusInvisible => 'Görünmez';

  @override
  String get statusBusyNote => 'Başkaları meşgul olduğunuzu görür';

  @override
  String get statusDndNote => 'Bildirim almazsınız';

  @override
  String get statusInvisibleNote => 'Başkaları sizi çevrimdışı görür';

  @override
  String statusUntil(String time) {
    return '$time tarihine kadar';
  }

  @override
  String get statusFor15Minutes => '15 dakika';

  @override
  String get statusFor1Hour => '1 saat';

  @override
  String get statusFor8Hours => '8 saat';

  @override
  String get statusFor24Hours => '24 saat';

  @override
  String get statusFor3Days => '3 gün';

  @override
  String get statusForever => 'Süresiz';

  @override
  String get statusDescription =>
      '“Rahatsız etmeyin” bildirimleri kapatır. Görünmezken herkes seni çevrimdışı görür ve okundu bilgisi gizlenir.';

  @override
  String get privacyTitle => 'Gizlilik';

  @override
  String get privacyShowOnline => 'Çevrimiçi olduğumu kimler görür';

  @override
  String get privacyShowOnlineDescription =>
      'Son görülme zamanını da. İstisnalar kişinin menüsündedir.';

  @override
  String get privacyShowAll => 'Tanıdığım herkes';

  @override
  String get privacyShowContacts => 'Kişiler';

  @override
  String get privacyShowNobody => 'Hiç kimse';

  @override
  String get privacyReceipts => 'Okundu bilgisi';

  @override
  String get privacyReceiptsDescription =>
      'Diğerleri mesajlarını okuduğunu görür';

  @override
  String get personShowOnline => 'Çevrimiçi olduğumu her zaman göster';

  @override
  String get personHideOnline => 'Çevrimiçi istisnalarından çıkar';

  @override
  String get msgRead => 'Okundu';

  @override
  String get msgDelivered => 'Gönderildi';

  @override
  String galleryCounter(int n, int total) {
    return '$n / $total';
  }

  @override
  String get fileOpen => 'Aç';

  @override
  String get audioPlay => 'Oynat';

  @override
  String get audioPause => 'Duraklat';

  @override
  String get playbackPrevious => 'Önceki';

  @override
  String get playbackNext => 'Sonraki';

  @override
  String get playbackSpeed => 'Hız';

  @override
  String get playbackVoice => 'Sesli';

  @override
  String get playbackOpen => 'Mesaja git';

  @override
  String playbackTimes(double times) {
    final intl.NumberFormat timesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String timesString = timesNumberFormat.format(times);

    return '$timesString×';
  }

  @override
  String get attachTitle => 'Dosya gönder';

  @override
  String get attachCaption => 'Açıklama';

  @override
  String get attachSend => 'Gönder';

  @override
  String get attachRemove => 'Çıkar';

  @override
  String get sendSilent => 'Sessiz gönder';

  @override
  String get sendSchedule => 'Zamanla…';

  @override
  String get sendDisappearing => 'Kaybolan mesaj…';

  @override
  String get scheduleInHour => '1 saat sonra';

  @override
  String get scheduleTonight => 'Bugün 20:00';

  @override
  String get scheduleTomorrow => 'Yarın 9:00';

  @override
  String get schedulePick => 'Tarih ve saat seç…';

  @override
  String get scheduleInPast => 'Bu saat çoktan geçti';

  @override
  String scheduleDone(String when) {
    return 'Gönderilecek: $when';
  }

  @override
  String get scheduledTitle => 'Zamanlanmış mesajlar';

  @override
  String scheduledCount(int count) {
    return 'Zamanlanan: $count';
  }

  @override
  String get scheduledCancel => 'Göndermeyi iptal et';

  @override
  String get scheduledUnreadable => 'Mesaj';

  @override
  String scheduleWhen(String date, String time) {
    return '$date $time';
  }

  @override
  String durSeconds(int n) {
    return '$n sn';
  }

  @override
  String durMinutes(int n) {
    return '$n dk';
  }

  @override
  String durHours(int n) {
    return '$n sa';
  }

  @override
  String get msgDisappearing => 'Kaybolan mesaj';

  @override
  String msgDisappearsAfter(String time) {
    return 'Okunduktan $time sonra kaybolur';
  }

  @override
  String msgDisappearsIn(String time) {
    return '$time içinde kaybolur';
  }

  @override
  String get msgDisappeared => 'Mesaj kayboldu';

  @override
  String get msgSilent => 'Sessiz';

  @override
  String get composerEmoji => 'Emojiler ve çıkartmalar';

  @override
  String get emojiSearch => 'Emoji ara';

  @override
  String get panelEmoji => 'Emojiler';

  @override
  String get panelStickers => 'Çıkartmalar';

  @override
  String get stickerNewPack => 'Yeni paket';

  @override
  String get stickerPackName => 'Paketin adı';

  @override
  String get stickerPickImages => 'Resim ekle';

  @override
  String get stickerHint =>
      '512 KB\'a kadar PNG, WebP veya GIF, pakette en fazla 120';

  @override
  String get stickerCreate => 'Oluştur';

  @override
  String get stickerSave => 'Kaydet';

  @override
  String get stickerEditPack => 'Paketi düzenle';

  @override
  String get stickerRemovePack => 'Paketi çıkar';

  @override
  String get stickerDeletePack => 'Tamamen sil';

  @override
  String stickerDeletePackTitle(String name) {
    return '“$name” paketi tamamen silinsin mi?';
  }

  @override
  String get stickerDeletePackText =>
      'Paket ve dosyaları sunucudan silinir. Daha önce gönderilen çıkartmalar, paketi ekleyenler dahil artık sohbetlerde görünmez.';

  @override
  String get stickerRemove => 'Çıkartmayı çıkar';

  @override
  String stickerAddPack(String name) {
    return '“$name” paketini ekle';
  }

  @override
  String get stickerImporting => 'Çıkartmalar ekleniyor';

  @override
  String get stickerImportPaused =>
      'Sunucu ara verilmesini istiyor. Sonra yeniden deneyin: yüklenen çıkartmalar korunur';

  @override
  String stickerImported(int done, int total) {
    return '$done / $total';
  }

  @override
  String stickerAdded(String name) {
    return '“$name” paketi eklendi';
  }

  @override
  String get stickerHave => 'Bu paket sende zaten var';

  @override
  String get stickerNoPacks =>
      'Henüz paket yok. Kendin oluştur ya da sana gönderilen bir çıkartmadan ekle.';

  @override
  String stickerCount(int count) {
    return 'Çıkartmalar: $count';
  }

  @override
  String get msgSticker => 'Çıkartma';

  @override
  String get youtubeOpen => 'YouTube\'da aç';

  @override
  String get navSpaces => 'Sunucular';

  @override
  String get spacesTitle => 'Sunucular';

  @override
  String get spacesEmpty =>
      'Henüz sunucu yok. Kendin oluştur ya da davet bağlantısıyla birine katıl.';

  @override
  String get spaceNew => 'Yeni sunucu';

  @override
  String get spaceNewHint =>
      '“general” ve “Voice” kanallarıyla başlar. Arkadaşlarını bağlantıyla davet et.';

  @override
  String get spaceName => 'Ad';

  @override
  String get spaceCreate => 'Oluştur';

  @override
  String get spaceJoin => 'Davetle katıl';

  @override
  String get spaceJoinLink => 'Davet bağlantısı';

  @override
  String get spaceJoinAction => 'Katıl';

  @override
  String spaceJoinAsk(String server) {
    return '$server sunucusuna davet edildin. Katılmak ister misin?';
  }

  @override
  String get spaceJoinBadLink => 'Bu, kanallı bir sunucunun daveti değil';

  @override
  String get spaceJoinBadCode => 'Davetin süresi dolmuş ya da davet yanlış';

  @override
  String get spaceInvite => 'Davet et';

  @override
  String get spaceInviteText =>
      'Bağlantıyı arkadaşlarına gönder: kişilerinde olmasalar bile sunucuya katılabilirler.';

  @override
  String get spaceInviteCopy => 'Kopyala';

  @override
  String get spaceInviteCopied => 'Bağlantı kopyalandı';

  @override
  String get spaceInviteRenew => 'Yeni bağlantı';

  @override
  String get spaceInviteRenewed => 'Önceki bağlantı artık çalışmıyor';

  @override
  String get spaceRename => 'Sunucunun adını değiştir';

  @override
  String get spaceLeave => 'Sunucudan ayrıl';

  @override
  String spaceLeaveAsk(String name) {
    return '“$name” sunucusundan ayrılmak istiyor musun? Yalnızca yeni bir davetle dönebilirsin.';
  }

  @override
  String get spaceMembers => 'Sunucunun üyeleri';

  @override
  String get spaceAdminOnly => 'Bunu yalnızca sunucu yöneticisi yapabilir';

  @override
  String get spacePickChannel => 'Bir kanal seç';

  @override
  String get channelNew => 'Yeni kanal';

  @override
  String get channelName => 'Kanalın adı';

  @override
  String get channelVoice => 'Ses kanalı';

  @override
  String get channelPrivate => 'Özel: yalnızca seçilen üyeler ve yöneticiler';

  @override
  String get channelUp => 'Yukarı taşı';

  @override
  String get channelDown => 'Aşağı taşı';

  @override
  String get channelRename => 'Kanalın adını değiştir';

  @override
  String get channelSave => 'Kaydet';

  @override
  String get channelVoiceHint =>
      'Ses kanalı: katılmak için arama düğmesine bas';

  @override
  String get callWatch => 'İzle';

  @override
  String get callUnwatch => 'İzlemeyi bırak';

  @override
  String get callVolume => 'Ses düzeyi';

  @override
  String callVolumePercent(int value) {
    return '%$value';
  }

  @override
  String get callVolumeReset => 'Sıfırla';

  @override
  String get callBoard => 'Beyaz tahta';

  @override
  String get callBoardOpen => 'Beyaz tahtayı aç';

  @override
  String get callBoardClose => 'Beyaz tahtayı kapat';

  @override
  String get callDraw => 'Çiz';

  @override
  String get callDrawStop => 'Çizmeyi bırak';

  @override
  String get callDrawUndo => 'Son işlemimi geri al (Ctrl+Z)';

  @override
  String get callDrawClear => 'Herkes için her şeyi sil';

  @override
  String get drawPen => 'Kalem: çizgi kalır';

  @override
  String get drawMarker => 'İşaretleyici: geniş, yarı saydam çizgi';

  @override
  String get drawLine => 'Çizgi';

  @override
  String get drawArrow => 'Ok';

  @override
  String get drawRect => 'Dikdörtgen';

  @override
  String get drawEllipse => 'Elips';

  @override
  String get drawEraser =>
      'Silgi: üzerinden geçtiğini siler (kilitliler kalır)';

  @override
  String get callRecord => 'Kaydet';

  @override
  String get callRecordAsking => 'Katılımcılara soruluyor…';

  @override
  String callRecordForbidden(String names) {
    return 'Kaydı yasaklayanlar: $names';
  }

  @override
  String get callRecordUnsupported =>
      'Arama kaydı şimdilik yalnızca Windows uygulamasında çalışıyor';

  @override
  String get callRecording => 'Kaydediliyor';

  @override
  String callRecordingBy(String names) {
    return 'Kaydedenler: $names';
  }

  @override
  String callRecordAsk(String name) {
    return '$name aramayı kaydetmek istiyor';
  }

  @override
  String callRecordAskVoice(String name) {
    return '$name bir yayını kaydediyor. Sesiniz de kaydedilsin mi?';
  }

  @override
  String get callRecordAllow => 'İzin ver';

  @override
  String get callRecordDeny => 'Yasakla';

  @override
  String get callRecordSaved =>
      'Kayıt saklandı: İndirilenler → KokshaDownloads → Recordings';

  @override
  String callRecordStoppedBy(String name) {
    return '$name kaydı yasaklıyor, bu yüzden kayıt durduruldu ve saklandı';
  }

  @override
  String get callRecordDeclined => 'Herkes kaydı kabul etmedi';

  @override
  String get callRecordFailed => 'Arama kaydedilemedi';

  @override
  String get privacyNoRec => 'Benimle yapılan aramaların kaydını yasakla';

  @override
  String get privacyNoRecDescription =>
      'Sen aramadayken başkaları onu kaydedemez';

  @override
  String get errorRecord => 'Arama kaydı başarısız oldu';

  @override
  String get callControl => 'Denetle';

  @override
  String get callControlStop => 'Denetimi bırak';

  @override
  String get callControlWaiting => 'İzin bekleniyor…';

  @override
  String callControlAsk(String name) {
    return '$name ekranını denetlemek istiyor';
  }

  @override
  String get callControlAllow => 'İzin ver';

  @override
  String get callControlDeny => 'Yasakla';

  @override
  String callControlledBy(String name) {
    return '$name ekranını denetliyor';
  }

  @override
  String callControllingHint(String name) {
    return 'Denetlediğin ekran: $name';
  }

  @override
  String get callControlRevoke => 'Durdur';

  @override
  String callControlDenied(String name) {
    return '$name denetime izin vermedi';
  }

  @override
  String callControlUnsupported(String name) {
    return '$name için denetim kullanılamıyor (şimdilik yalnızca Windows uygulamasında)';
  }

  @override
  String callControlTimeout(String name) {
    return '$name yanıt vermedi';
  }

  @override
  String get callControlEnded => 'Denetim sona erdi';

  @override
  String get callMini => 'Her şeyin üstünde küçük pencere';

  @override
  String get callMiniExit => 'Pencereyi geri getir';

  @override
  String get commonDone => 'Tamam';

  @override
  String get themeEditor => 'Tema düzenleyici';

  @override
  String get themeEditorDescription => 'Her renk ve köşe ayrı ayrı';

  @override
  String get themeEditorChanged =>
      'Tema değiştirildi: değişikliklerin seçilen temanın üzerine eklenir';

  @override
  String get themeEditorOpen => 'Aç';

  @override
  String get themeGroupSurfaces => 'Arka plan ve paneller';

  @override
  String get themeGroupText => 'Metin';

  @override
  String get themeGroupAccent => 'Düğmeler, bağlantılar ve seçim';

  @override
  String get themeGroupStates => 'Durumlar ve işaretler';

  @override
  String get themeColorBackground => 'Pencere arka planı';

  @override
  String get themeColorSurface => 'Paneller ve kartlar';

  @override
  String get themeColorSurfaceRaised => 'Alanlar, menüler, düğmeler';

  @override
  String get themeColorHover => 'Fare üzerindeyken';

  @override
  String get themeColorActive => 'Seçili satır';

  @override
  String get themeColorBorder => 'Kenarlıklar';

  @override
  String get themeColorBorderStrong => 'Belirgin kenarlıklar';

  @override
  String get themeColorText => 'Metin';

  @override
  String get themeColorTextStrong => 'Başlıklar';

  @override
  String get themeColorTextMuted => 'Açıklamalar';

  @override
  String get themeColorTextFaint => 'İpuçları';

  @override
  String get themeColorLink => 'Bağlantılar';

  @override
  String get themeColorAccent => 'Vurgu';

  @override
  String get themeColorAccentHover => 'Fare üzerindeyken vurgu';

  @override
  String get themeColorOnAccent => 'Vurgu üzerindeki metin';

  @override
  String get themeColorSuccess => 'Başarı';

  @override
  String get themeColorDanger => 'Tehlike';

  @override
  String get themeColorWarning => 'Uyarı';

  @override
  String get themeColorReset => 'Temanın rengine dön';

  @override
  String get themeRadius => 'Köşe yuvarlaklığı';

  @override
  String get themeTextScale => 'Metin boyutu';

  @override
  String get themeCopy => 'Temayı kopyala';

  @override
  String get themeCopied =>
      'Tema kopyalandı. Başka bir cihaza yapıştır ya da bir arkadaşına gönder';

  @override
  String get themePaste => 'Tema yapıştır';

  @override
  String get themePasteInvalid => 'Panoda tema yok';

  @override
  String get themeResetAll => 'Her şeyi sıfırla';

  @override
  String get colorHue => 'Ton';

  @override
  String get colorSaturation => 'Doygunluk';

  @override
  String get colorBrightness => 'Parlaklık';

  @override
  String get settingsSectionStorage => 'Depolama ve önbellek';

  @override
  String get settingCacheLimit => 'Bu cihazdaki dosya önbelleği';

  @override
  String get settingCacheLimitDescription =>
      'Açılan resimler, sesler ve dosyalar yeniden indirilmesin diye şifresi çözülmüş olarak saklanır. Sınır aşılınca en uzun süredir açılmayanlar silinir';

  @override
  String get cacheLimitNone => 'Sınırsız';

  @override
  String get storageCache => 'Bu cihazdaki önbellek';

  @override
  String storageCacheSize(String size) {
    return 'Kullanılan: $size';
  }

  @override
  String get storageCounting => 'Hesaplanıyor…';

  @override
  String get storageCacheClear => 'Temizle';

  @override
  String get storageCacheCleared => 'Önbellek temizlendi';

  @override
  String get storageServer => 'Sunucudaki dosyalarım';

  @override
  String storageServerUsed(String used) {
    return 'Yüklenen: $used';
  }

  @override
  String storageServerUsedOf(String used, String quota) {
    return 'Yüklenen: $used / $quota';
  }

  @override
  String get storageServerFailed => 'Sunucuya sorulamadı';

  @override
  String get storageServerFiles => 'Dosyalarım';

  @override
  String get storageServerEmpty => 'Bu sunucuya henüz bir şey yüklemedin';

  @override
  String get storageServerHint =>
      'Sunucuna yüklediğin her şey burada. Silinen dosyayı kimse açamaz, ama onu içeren mesajlar kalır.';

  @override
  String get storageOrderNewest => 'Önce en yeni';

  @override
  String get storageOrderLargest => 'Önce en büyük';

  @override
  String storageKindSticker(String emoji) {
    return 'Çıkartma $emoji';
  }

  @override
  String storageKindPack(String name) {
    return 'Çıkartma paketi “$name”';
  }

  @override
  String get storageUnknownFile =>
      'Adsız dosya (mesaj silindi ya da başka bir cihazdan gönderildi)';

  @override
  String storageFileLine(String name, String size, String date) {
    return '$name — $size, $date';
  }

  @override
  String get storageDeleteSelected => 'Seçilenleri sil';

  @override
  String storageDeleteSelectedSize(int count, String size) {
    return 'Seçilenleri sil ($count, $size)';
  }

  @override
  String get storageDeleteTitle => 'Dosyalar sunucudan silinsin mi?';

  @override
  String get storageDeleteWarning =>
      'Onları ne sen ne de başkaları açabilir. Bu işlem geri alınamaz.';

  @override
  String get monthsGenitive =>
      'Ocak,Şubat,Mart,Nisan,Mayıs,Haziran,Temmuz,Ağustos,Eylül,Ekim,Kasım,Aralık';

  @override
  String birthdayDate(int day, String month) {
    return '$day $month';
  }

  @override
  String birthdayToday(String name) {
    return '$name 🎂';
  }

  @override
  String get profileBirthday => 'Doğum günü';

  @override
  String get profileBirthdayDescription =>
      'Yıl olmadan. Profilini gören herkes görür; o gün adının yanında bir pasta belirir.';

  @override
  String get profileBirthdayNone => 'Belirtilmedi';

  @override
  String get profileBirthdaySet => 'Belirt';

  @override
  String get profileBirthdayChange => 'Değiştir';

  @override
  String get profileBirthdayRemove => 'Kaldır';

  @override
  String get profileBirthdayInput => 'Gün ve ay';

  @override
  String get profileBirthdayHint => '17.04';

  @override
  String get profileBirthdayInvalid =>
      'Böyle bir tarih yok: gün ve ayı yaz, örneğin 17.04';

  @override
  String get personCardTitle => 'Profil';

  @override
  String get personBirthday => 'Doğum günü';

  @override
  String get personNoteLabel => 'Not';

  @override
  String get personCommonNone => 'Ortak grup veya sunucu yok';

  @override
  String get personCommonFailed => 'Öğrenilemedi';

  @override
  String get personCommonGroup => 'Grup';

  @override
  String get personCommonSpace => 'Sunucu';

  @override
  String get secretStart => 'Gizli sohbet';

  @override
  String secretWith(String name) {
    return 'Gizli: $name';
  }

  @override
  String get secretWaiting => 'Onay bekleniyor';

  @override
  String secretWaitingLong(String name) {
    return 'Davet gönderildi. $name kabul edince sohbet açılacak.';
  }

  @override
  String get secretInvites => 'Seni gizli sohbete davet ediyor';

  @override
  String secretInvite(String name) {
    return '$name seni gizli sohbete davet ediyor.';
  }

  @override
  String get secretInviteShort => 'Seni gizli sohbete davet ediyor';

  @override
  String get secretOpen => 'Uçtan uca şifreli, hiçbir şey kaydedilmez';

  @override
  String get secretHint =>
      'Mesajlar iki cihaz arasında doğrudan gider ve hiçbir yere kaydedilmez. Biriniz kapatınca ya da çevrimdışı olunca sohbet kapanır.';

  @override
  String get secretClosed => 'Sohbet kapandı';

  @override
  String get secretClosedLong =>
      'Gizli sohbet kapandı, mesajlar ikinizde de silindi.';

  @override
  String get secretAccept => 'Sohbeti aç';

  @override
  String get secretDecline => 'Reddet';

  @override
  String get secretCloseChat => 'Sohbeti kapat';

  @override
  String get secretCancel => 'Geri çek';

  @override
  String get secretDismiss => 'Kaldır';

  @override
  String get secretComposerHint => 'Gizli mesaj';

  @override
  String get secretTtlOff => 'Kaybolmasın';

  @override
  String secretTtlAfter(String time) {
    return '$time içinde kaybolur';
  }

  @override
  String errorP2p(String reason) {
    return 'Dosya doğrudan aktarılamadı: $reason';
  }

  @override
  String get p2pAttachDirect => 'Sunucuya yüklemeden doğrudan gönder';

  @override
  String p2pAttachRow(String size) {
    return '$size · doğrudan';
  }

  @override
  String get p2pAttachHint =>
      'Dosya doğrudan cihazından indirilir: uygulamayı açık tut ve dosyayı yerinden oynatma. Diğerleri IP adresini görür.';

  @override
  String p2pFile(String size) {
    return '$size · doğrudan';
  }

  @override
  String p2pSearching(String size) {
    return '$size · kaynak aranıyor';
  }

  @override
  String p2pConnecting(String size) {
    return '$size · bağlanılıyor';
  }

  @override
  String p2pUnreachable(String size) {
    return '$size · doğrudan bağlantı kurulamadı, yeniden deneniyor';
  }

  @override
  String p2pSpeed(String speed) {
    return '$speed/sn';
  }

  @override
  String p2pProgress(String done, String size, int peers) {
    return '$done / $size · kaynaklar: $peers';
  }

  @override
  String p2pSeeding(String size) {
    return '$size · paylaşılıyor';
  }

  @override
  String p2pUploading(String size, int peers) {
    return '$size · şu an indirenler: $peers';
  }

  @override
  String p2pFailed(String size) {
    return '$size · indirme başarısız';
  }

  @override
  String p2pLost(String size) {
    return '$size · dosya taşınmış ya da silinmiş';
  }

  @override
  String get p2pDownload => 'İndir';

  @override
  String get p2pCancel => 'İndirmeyi durdur';

  @override
  String get p2pSeedStop => 'Paylaşmayı bırak';

  @override
  String get p2pSeedStart => 'Paylaş';

  @override
  String get windowOpenChat => 'Ayrı pencerede aç';

  @override
  String get windowOpenStream => 'Ayrı pencere';

  @override
  String get windowOnTop => 'Her zaman üstte tut';

  @override
  String get windowOnTopOff => 'Üstte tutmayı bırak';

  @override
  String get windowReturn => 'Ana pencereye dön';

  @override
  String get windowScreenAway => 'Paylaşım ayrı bir pencerede';

  @override
  String get windowCameraAway => 'Kamera ayrı bir pencerede';

  @override
  String get windowBack => 'Buraya geri getir';

  @override
  String get themeColorBubbleMine => 'Mesajlarım';

  @override
  String get themeColorBubbleTheirs => 'Diğerlerinin mesajları';

  @override
  String get themeColorBubbleText => 'Mesaj metni';

  @override
  String get themeColorBubbleMeta => 'Diğerlerinin mesajlarındaki saat';

  @override
  String get themeColorBubbleMetaMine => 'Mesajlarımdaki saat';

  @override
  String get themeColorRead => '“Okundu” işaretleri';

  @override
  String get themeColorChatBackground => 'Sohbet arka planı';

  @override
  String get themeColorOnline => '“Çevrimiçi” metni';

  @override
  String get themeColorSleeping => '“Uykuda” noktası';

  @override
  String get themeColorScroll => 'Kaydırma çubuğu';

  @override
  String get themeGroupChat => 'Sohbet penceresi';

  @override
  String get sideMenu => 'Menü';

  @override
  String get sideMenuClose => 'Menüyü kapat';

  @override
  String get sideSearch => 'Ara';

  @override
  String get sideCompose => 'Yeni sohbet';

  @override
  String get sideNewDm => 'Yeni özel sohbet';

  @override
  String get sideNewGroup => 'Yeni grup';

  @override
  String get sideFindPerson => 'Birini bul';

  @override
  String get sideCreateGroup => 'Grup oluştur';

  @override
  String get sideCreateSpace => 'Sunucu oluştur';

  @override
  String get sideJoinSpace => 'Davetle katıl';

  @override
  String get sideInviteFriend => 'Arkadaşını davet et';

  @override
  String get sideNight => 'Gece modu';

  @override
  String get sideSaved => 'Kayıtlı mesajlar';

  @override
  String get sideSearchChats => 'Sohbetler';

  @override
  String get sideSearchPeople => 'Kişiler';

  @override
  String get sideSearchMessages => 'Mesajlar';

  @override
  String get sideSearchNothing => 'Hiçbir şey bulunamadı';

  @override
  String get inviteFriendText =>
      'Bağlantıyı arkadaşına gönder: onunla kaydolur ve hemen kişilerinde görünür. Zaten hesabı varsa bağlantı sizi birbirinize ekler.';

  @override
  String inviteFriendMessage(String link) {
    return 'Koksha\'da bana yaz: $link';
  }

  @override
  String get inviteFriendCopy => 'Daveti kopyala';

  @override
  String get inviteFriendCopied => 'Davet kopyalandı';

  @override
  String previewMine(String text) {
    return 'Sen: $text';
  }

  @override
  String get dayToday => 'Bugün';

  @override
  String get dayYesterday => 'Dün';

  @override
  String dayDate(int day, String month) {
    return '$day $month';
  }

  @override
  String dayDateYear(int day, String month, int year) {
    return '$day $month $year';
  }

  @override
  String get timelineNew => 'Yeni mesajlar';

  @override
  String get timelineToBottom => 'Son mesaja git';

  @override
  String channelWelcome(String name) {
    return '#$name kanalına hoş geldin';
  }

  @override
  String get channelWelcomeText => 'Kanal burada başlıyor.';

  @override
  String composerHintTo(String name) {
    return '$name için mesaj yaz';
  }

  @override
  String composerHintChannel(String name) {
    return '#$name kanalına yaz';
  }

  @override
  String get composerStickers => 'Çıkartmalar';

  @override
  String get msgReact => 'Tepki ver';

  @override
  String get msgReactMore => 'Diğer tepkiler';

  @override
  String get chatMore => 'Diğer';

  @override
  String get roomInfo => 'Grup hakkında';

  @override
  String get personInfo => 'Profil';

  @override
  String get channelsText => 'Metin kanalları';

  @override
  String get channelsVoice => 'Ses kanalları';

  @override
  String get spacesBack => 'Tüm sunucular';

  @override
  String get userSettings => 'Ayarlar';

  @override
  String get spaceMenu => 'Sunucu menüsü';

  @override
  String logoutAsk(String address) {
    return 'Bu cihazda $address hesabından çıkılsın mı? Sohbetleri cihazdan silinir, sonraki girişte parola gerekir.';
  }

  @override
  String get settingsLogout => 'Çıkış yap';

  @override
  String accountsLogoutConfirm(String address) {
    return 'Bu cihazda $address hesabından çıkılsın mı? Sohbetler sunucuda kalır, giriş için parola gerekir.';
  }

  @override
  String get authTagline => 'Arkadaşlar için bir mesajlaşma uygulaması';

  @override
  String get authLoginSubmit => 'Giriş yap';

  @override
  String get contactsSearchLabel => 'Birilerini bul';

  @override
  String get callSoundOff => 'Paylaşımın sesini kapat';

  @override
  String get callSoundOn => 'Sesi aç';

  @override
  String get callFullscreen => 'Tam ekran';

  @override
  String get callFullscreenExit => 'Tam ekrandan çık';

  @override
  String get callNobody => 'Şu anda burada kimse yok';

  @override
  String get callJoinAction => 'Katıl';

  @override
  String get voiceConnected => 'Ses bağlandı';

  @override
  String get voiceElsewhere => 'Başka bir cihazda aramadasınız';

  @override
  String get voiceMoveHere => 'Bu cihazdan katıl';

  @override
  String voiceIn(String name) {
    return 'Arama: $name';
  }

  @override
  String get voiceChatShow => 'Ses kanalının sohbeti';

  @override
  String get voiceChatHide => 'Sohbeti gizle';

  @override
  String get callExpand => 'Aramayı genişlet';

  @override
  String get callCollapse => 'Mesajları altta göster';

  @override
  String get callChatShow => 'Sohbeti göster';

  @override
  String membersOnline(int count) {
    return 'Çevrimiçi — $count';
  }

  @override
  String membersOffline(int count) {
    return 'Çevrimdışı — $count';
  }

  @override
  String get membersExpand => 'Adlı listeyi göster';

  @override
  String get membersCollapse => 'Avatarlara daralt';

  @override
  String membersCountOnline(String members, int online) {
    return '$members, $online çevrimiçi';
  }

  @override
  String callYouNamed(String name) {
    return '$name (sen)';
  }

  @override
  String get avatarBadFile => 'Resim açılamadı';

  @override
  String get avatarCrop => 'Kırp';

  @override
  String get avatarPreview => 'Böyle görünecek:';

  @override
  String get avatarCropHint =>
      'Resmi fareyle taşı, tekerlek ya da kaydırıcıyla yakınlaştır.';

  @override
  String get avatarDone => 'Tamam';

  @override
  String get avatarPick => 'Resim yükle';

  @override
  String get avatarChange => 'Resmi değiştir';

  @override
  String get avatarRemove => 'Kaldır';

  @override
  String get profilePhotoSet => 'Fotoğraf yükle';

  @override
  String get profilePhotoChange => 'Fotoğrafı değiştir';

  @override
  String get msgRoomAvatar => 'Yeni resim';

  @override
  String roomAvatarBy(String who) {
    return '$who resmi değiştirdi';
  }

  @override
  String get groupEdit => 'Grubu düzenle';

  @override
  String get roomPeek => 'Fark ettirmeden oku';

  @override
  String get peekChip => 'Fark ettirmeden';

  @override
  String get peekHint =>
      'Okuduğunu karşıdaki görmez. Okundu olarak işaretlemek için bas';

  @override
  String get msgPin => 'Sabitle';

  @override
  String get msgUnpin => 'Sabitlemeyi kaldır';

  @override
  String get msgPinned => 'Sabitlendi';

  @override
  String get pinDone => 'Mesaj sabitlendi';

  @override
  String get pinRemoved => 'Mesajın sabitlemesi kaldırıldı';

  @override
  String get pinLimit =>
      'Burada yalnızca yönetici sabitleyebilir, en fazla 50 mesaj';

  @override
  String get pinTitle => 'Sabitlenmiş mesaj';

  @override
  String pinTitleOf(int n, int count) {
    return 'Sabitlenen $n / $count';
  }

  @override
  String get pinsAll => 'Tüm sabitlenenler';

  @override
  String get pinsTitle => 'Sabitlenmiş mesajlar';

  @override
  String get pinsEmpty => 'Sabitlenmiş mesaj yok.';

  @override
  String get jumpNotFound => 'Mesaj bulunamadı';

  @override
  String get accentTitle => 'Vurgu rengi';

  @override
  String get accentDefault => 'Varsayılan';

  @override
  String get accentCustom => 'Özel renk';

  @override
  String get backdropTitle => 'Sohbet arka planı';

  @override
  String get callBackdropTitle => 'Arama arka planı';

  @override
  String get backdropGradient => 'Renk geçişi';

  @override
  String get backdropPlain => 'Düz';

  @override
  String get backdropDots => 'Noktalar';

  @override
  String get backdropWaves => 'Şeritler';

  @override
  String get backdropImage => 'Resim';

  @override
  String get backdropPickOther => 'Başka resim seç';

  @override
  String get backdropColor => 'Arka plan rengi';

  @override
  String get backdropLikeTheme => 'Temadaki gibi';

  @override
  String get backdropDotsColor => 'Nokta rengi';

  @override
  String get backdropWavesColor => 'Çizgi rengi';

  @override
  String get backdropMarkStrength => 'Görünürlük';

  @override
  String get gradAccent => 'Vurgu gibi';

  @override
  String get gradSunset => 'Gün batımı';

  @override
  String get gradSea => 'Deniz';

  @override
  String get gradFire => 'Ateş';

  @override
  String get gradNeon => 'Neon';

  @override
  String get gradSummer => 'Yaz';

  @override
  String get gradGraphite => 'Grafit';

  @override
  String get gradPeach => 'Şeftali';

  @override
  String get gradFirst => 'Renk 1';

  @override
  String get gradSecond => 'Renk 2';

  @override
  String get gradStrength => 'Geçişin gücü';

  @override
  String get fontTitle => 'Yazı tipi';

  @override
  String get fontSystem => 'Sistem';

  @override
  String get bubbleRadiusTitle => 'Mesaj köşelerinin yuvarlaklığı';

  @override
  String get compactTitle => 'Sıkı sohbet listesi';

  @override
  String get compactHint => 'Ekrana daha çok sohbet sığar';

  @override
  String get appearanceHint =>
      'Genişliği değiştirmek için sohbet listesinin kenarını sürükle. Görünüm bu cihazda saklanır.';

  @override
  String get appearanceReset => 'Görünümü sıfırla';

  @override
  String pixels(int n) {
    return '$n px';
  }

  @override
  String percent(int n) {
    return '%$n';
  }

  @override
  String get secretAttach => 'Dosya ekle';

  @override
  String get settingMicrophone => 'Mikrofon';

  @override
  String get settingSpeaker => 'Ses çıkışı';

  @override
  String get settingCamera => 'Kamera';

  @override
  String get deviceDefault => 'Varsayılan';

  @override
  String get deviceMissing => 'Seçilen aygıt bağlı değil';

  @override
  String get stickersHint =>
      'PNG, WebP veya GIF resimler. Kendi paketlerini düzenleyebilirsin; başkalarınınkini sohbette bir çıkartmaya basarak ekle.';

  @override
  String get sharedMedia => 'Medya';

  @override
  String get sharedFiles => 'Dosyalar';

  @override
  String get sharedAudio => 'Ses';

  @override
  String get sharedLinks => 'Bağlantılar';

  @override
  String get sharedEmpty => 'Burada henüz bir şey yok';

  @override
  String get sharedMore => 'Daha geriye bak';

  @override
  String get callSoundOnly => 'Yalnızca ses';

  @override
  String get spaceInviteWho => 'Kim davet edilsin';

  @override
  String get settingCallVolume => 'Arama ses düzeyi';

  @override
  String get settingMicGain => 'Mikrofon kazancı';

  @override
  String decibels(String value) {
    return '$value dB';
  }

  @override
  String get micTestTitle => 'Mikrofon düzeyi';

  @override
  String get micListen => 'Kendimi duy';

  @override
  String get micListenStop => 'Durdur';

  @override
  String get screenModeTitle => 'Ne paylaşılsın';

  @override
  String get screenModeBoth => 'Görüntü ve ses';

  @override
  String get screenModeVideo => 'Yalnızca görüntü';

  @override
  String get screenModeSound => 'Yalnızca ses';

  @override
  String get screenSoundScreen =>
      'Ses: arama dışında bilgisayarda çalan her şey.';

  @override
  String get screenSoundWindow => 'Ses: yalnızca bu program.';

  @override
  String get screenVideoOnlyNote => 'İzleyenler bilgisayarın sesini duymaz.';

  @override
  String get callScreenChoose => 'Bir ekran ya da pencere seç';

  @override
  String get screenQualityTitle => 'Ne daha önemli';

  @override
  String get screenQualitySharp => 'Netlik';

  @override
  String get screenQualitySmooth => 'Akıcılık';

  @override
  String get screenQualityEconomy => 'Tasarruf';

  @override
  String get screenQualitySharpNote =>
      'Metin, kod, tarayıcı, çizim. 1440p ve 30 fps\'ye kadar.';

  @override
  String get screenQualitySmoothNote => 'Oyunlar ve video. 1080p, 60 fps.';

  @override
  String get screenQualityEconomyNote =>
      'Sende ya da arkadaşlarında internet yavaşsa. 720p, 30 fps.';

  @override
  String get settingOwnPreview => 'Kendi yayınımı bana göster';

  @override
  String get settingOwnPreviewDescription =>
      'İzleyiciler onu her durumda görür. Kapalıyken bilgisayar daha az çalışır.';

  @override
  String get ownPreviewHide => 'Önizlemeyi bende gizle';

  @override
  String get ownPreviewHidden => 'Önizleme gizli';

  @override
  String get ownPreviewHiddenNote =>
      'İzleyiciler yayını her zamanki gibi görür';

  @override
  String get ownPreviewShow => 'Göster';

  @override
  String get settingCardDecoding => 'Yayınları ekran kartında çöz';

  @override
  String get settingCardDecodingDescription =>
      'İşlemci daha az çalışır. Yayın görüntüsü bozulursa kapatın.';

  @override
  String get screenCodecTitle => 'Kodek';

  @override
  String screenCodecMissing(String name) {
    return '$name (desteklenmiyor)';
  }

  @override
  String get screenCodecAuto => 'Otomatik';

  @override
  String get screenCodecAutoNote =>
      'Yapabiliyorsa ekran kartı kodlar, yoksa VP9.';

  @override
  String get screenCodecVp9Note =>
      'Aynı veri hızında net, ama işlemciyi yorar.';

  @override
  String get screenCodecAv1Note =>
      'Daha da net, ama yalnızca doğrudan bağlantıda; diğerleri H.264 veya VP9 alır. Ekran kartı AV1 kodlamıyorsa işlemciyi çok yorar.';

  @override
  String get screenCodecH264Note =>
      'Yapabiliyorsa ekran kartı kodlar. Görüntü biraz daha yumuşak.';

  @override
  String get screenCodecVp8Note => 'En uyumlusu, ama en az net olanı.';

  @override
  String get screenVideoPause => 'Görüntüyü kapat';

  @override
  String get screenVideoResume => 'Görüntüyü aç';

  @override
  String get screenSoundPause => 'Sesi kapat';

  @override
  String get screenSoundResume => 'Sesi aç';

  @override
  String get screenOptions => 'Paylaşım denetimleri';

  @override
  String get screenChange => 'Pencereyi ve ayarları değiştir';

  @override
  String get screenChangeTitle => 'Yayını değiştir';

  @override
  String get screenChangeApply => 'Uygula';

  @override
  String get screenSoundOnlyOf => 'Yalnızca ses paylaşıyor';

  @override
  String get screenSoundOnlyMine => 'Yalnızca ses paylaşıyorsun';

  @override
  String get streamSlowMine => 'İnternetin bu paylaşım için yavaş';

  @override
  String get streamSlowSharer => 'Paylaşan kişiyle bağlantı kötü';

  @override
  String get streamSlowComputer => 'Paylaşan kişinin bilgisayarı yetişemiyor';

  @override
  String get streamSlowMyComputer => 'Bilgisayarın yetişemiyor';

  @override
  String get streamSlowViewer =>
      'Kalite düşürüldü: bir izleyicinin interneti yavaş';

  @override
  String get streamSlowServer => 'Arama sunucusu diğer yayınlarla meşgul';

  @override
  String get settingDirectStreams => 'Doğrudan yayınlar';

  @override
  String get settingDirectStreamsDescription =>
      'Kişisel aramalarda ve en fazla 5 kişilik gruplarda yayın sunucuya uğramadan kişiden kişiye gider. Katılımcılar birbirinin IP adresini görür.';

  @override
  String get settingDirectStreamsBig =>
      'Sunucularda ve büyük gruplarda da doğrudan';

  @override
  String get settingDirectStreamsBigDescription =>
      'Tanımadıklarınız dahil diğerleri IP adresinizi öğrenir ve her izleyici paylaşanın yükleme hızını kullanır.';

  @override
  String get directTitle => 'Yol';

  @override
  String get directWay => 'Doğrudan';

  @override
  String get directServer => 'Sunucu üzerinden';

  @override
  String get directWayNote => 'Sunucuya uğramadan, en fazla 4 izleyici.';

  @override
  String get directServerNote => 'IP adresleri gizli kalır.';

  @override
  String get directShareTitle => 'Doğrudan yayınlansın mı?';

  @override
  String directShareText(int speed) {
    return 'İzleyiciler IP adresinizi, siz de onlarınkini öğrenirsiniz. Her izleyici yükleme hızınızın $speed Mbit/s kadarını kullanır.';
  }

  @override
  String get directWatchTitle => 'Doğrudan izlensin mi?';

  @override
  String directWatchText(String name) {
    return '$name sunucuya uğramadan doğrudan yayın yapıyor. Birbirinizin IP adresini öğreneceksiniz.';
  }

  @override
  String get screenVideoOffByMe => 'Paylaşımın görüntüsünü kapattın';

  @override
  String get screenListen => 'Paylaşımı dinle';

  @override
  String get screenUnlisten => 'Paylaşımı dinlemeyi bırak';

  @override
  String get screenVolume => 'Paylaşımın ses düzeyi';

  @override
  String screenVolumeOf(String name) {
    return 'Paylaşım: $name';
  }

  @override
  String get callConfirm => 'Aransın mı?';

  @override
  String get callConfirmGroup => 'Grup araması başlatılsın mı?';

  @override
  String get callConfirmYes => 'Ara';

  @override
  String get cameraTitle => 'Kamera';

  @override
  String get cameraQualityTitle => 'Kalite';

  @override
  String get cameraQuality480 => '480p: yavaş internet';

  @override
  String get cameraQuality720 => '720p: normal';

  @override
  String get cameraQuality1080 => '1080p: net';

  @override
  String get cameraMirror => 'Görüntümü aynala';

  @override
  String get cameraMirrorNote => 'Diğerleri seni aynalanmamış görür.';

  @override
  String get cameraTurnOn => 'Kamerayı aç';

  @override
  String get cameraFailed =>
      'Kamera açılmadı. Başka bir program kullanıyor olabilir.';

  @override
  String get cameraOpening => 'Kamera açılıyor…';

  @override
  String get cameraOptions => 'Kamera ayarları';

  @override
  String get cameraPreviewAndOn => 'Önizle ve aç…';

  @override
  String get micOptions => 'Mikrofon ayarları';

  @override
  String get micAllSettings => 'Tüm mikrofon ayarları…';

  @override
  String get drawMove => 'Seçim: herhangi bir çizimi taşı, değiştir veya sil';

  @override
  String get drawLaser => 'İşaretçi: hemen solan parlak iz';

  @override
  String get drawCurve => 'Eğri: çizgiyi çek, fareyle bük ve tıkla';

  @override
  String get drawPoly =>
      'Kırık çizgi: nokta nokta tıkla; sağ düğme, Esc ya da çift tıklamayla bitir';

  @override
  String get drawText => 'Metin: tıkla, yaz ve Enter\'a bas';

  @override
  String get drawTextHint => 'Metin…';

  @override
  String get drawCurveHint => 'Fareyle bük ve tıkla';

  @override
  String get drawImage => 'Bilgisayardan resim';

  @override
  String get drawImageHint =>
      'Resmin yerini sürükleyerek belirle ya da yalnızca tıkla. İptal için Esc';

  @override
  String get drawImageFailed => 'Resim açılamadı';

  @override
  String get drawImageNoClipboard => 'Panoda resim yok';

  @override
  String get drawLock => 'Kilitle: yanlışlıkla taşınamaz ve silinemez';

  @override
  String get drawUnlock => 'Kilidi aç';

  @override
  String get drawResize => 'Boyutlandırmak için sürükle';

  @override
  String get drawWidth => 'Kalınlık';

  @override
  String get drawAlpha => 'Opaklık';

  @override
  String get drawTail => 'İz';

  @override
  String drawTailSeconds(String value) {
    return '$value sn';
  }

  @override
  String get drawColor => 'Renk';

  @override
  String get drawColorCustom => 'Özel renk';

  @override
  String get drawTextEdit => 'Metni düzenle';

  @override
  String get drawFontSans => 'Normal';

  @override
  String get drawFontRound => 'Yuvarlak';

  @override
  String get drawFontSerif => 'Tırnaklı';

  @override
  String get drawFontMono => 'Eş aralıklı';

  @override
  String get drawFontHand => 'El yazısı';

  @override
  String get drawFontPoster => 'Afiş';

  @override
  String get drawTextBold => 'Kalın';

  @override
  String get drawTextSize => 'Boyut';

  @override
  String get drawPlateNone => 'Arka plansız';

  @override
  String get drawPlateDark => 'Koyu arka plan';

  @override
  String get drawPlateLight => 'Açık arka plan';

  @override
  String get drawPlateColor => 'Metin renginde arka plan';

  @override
  String get drawBackground => 'Tahtanın rengi ve deseni';

  @override
  String get drawPattern => 'Desen';

  @override
  String get drawPatternNone => 'Desensiz';

  @override
  String get drawPatternDots => 'Noktalar';

  @override
  String get drawPatternGrid => 'Kareler';

  @override
  String get drawPatternLines => 'Çizgiler';

  @override
  String get drawLook => 'Renk ve kalınlık';

  @override
  String get drawImagePaste => 'Panodaki resim';

  @override
  String get drawSave => 'Çizimi kaydet';

  @override
  String get drawFade => 'Kendiliğinden kaybolur';

  @override
  String get drawMoveHandle => 'Taşı';

  @override
  String get drawSaveSnapshot => 'Çizimle birlikte görüntü';

  @override
  String get drawSaveBoard => 'Arka planlı tahta';

  @override
  String get drawSaveOnly => 'Yalnızca çizim';

  @override
  String drawSaveToChat(String what) {
    return '$what: arama sohbetine';
  }

  @override
  String drawSaveToFile(String what) {
    return '$what: dosyaya';
  }

  @override
  String drawSaved(String path) {
    return 'Çizim kaydedildi: $path';
  }

  @override
  String get drawSentToChat => 'Çizim sohbete gönderildi';

  @override
  String get drawNothingToUndo => 'Geri alınacak bir şey kalmadı';

  @override
  String get drawCleared => 'Silinenler geri geldi';

  @override
  String get drawPerm => 'Ekranımda kimler çizebilir';

  @override
  String get drawPermAll => 'Herkes';

  @override
  String get drawPermNone => 'Hiç kimse';

  @override
  String get drawPermSome => 'Yalnızca seçilen kişiler';

  @override
  String get drawForbidden => 'Paylaşan kişi senin için çizimi kapattı';

  @override
  String get callRecordCall => 'Aramayı kaydet, sohbete gönderilecek';

  @override
  String get callRecordCallAsk => 'Aramayı kaydet, herkesten onay istenecek';

  @override
  String get callRecordCallStop => 'Arama kaydını durdur';

  @override
  String callRecordStream(String name) {
    return 'Paylaşımı kaydet: $name';
  }

  @override
  String get callRecordMine => 'Ekranımı kaydet';

  @override
  String get callRecordStreamStop => 'Paylaşım kaydını durdur';

  @override
  String get callRecordNoStreams => 'Şu anda kimse ekranını paylaşmıyor';

  @override
  String get callRecordingStream => 'Paylaşım kaydediliyor';

  @override
  String callRecordingStreamBy(String names) {
    return 'Paylaşımı kaydedenler: $names';
  }

  @override
  String get callRecordSent => 'Arama kaydı sohbete gönderildi';

  @override
  String get windowMinimize => 'Küçült';

  @override
  String get windowMaximize => 'Büyüt';

  @override
  String get settingMicCompress => 'Kompresör';

  @override
  String get settingMicCompressDescription =>
      'Kısık sesi yükseltir, yüksek sesi kısar: konuşma dengeli duyulur.';

  @override
  String get settingMicLimiter => 'Sınırlayıcı';

  @override
  String get settingMicLimiterDescription =>
      'Bir bağırış ya da masaya vuruş kimsenin kulağını ağrıtmaz.';

  @override
  String get settingCallSounds => 'Arama sesleri';

  @override
  String get settingCallSoundsDescription =>
      'Biri gelince ya da gidince, mikrofon açılıp kapanınca ses çıkar.';

  @override
  String get settingNotifyMode => 'Neler bildirilsin';

  @override
  String get notifyAll => 'Tüm mesajlar';

  @override
  String get notifyPersonal => 'Yalnızca özel mesajlar';

  @override
  String get notifyOff => 'Hiçbir şey';

  @override
  String get settingMessageSound => 'Mesaj sesi';

  @override
  String get settingMessageSoundDescription =>
      'Yeni mesaj geldiğinde yumuşak bir ses.';

  @override
  String get settingNoticeCards => 'Uygulama içinde mesaj kartları';

  @override
  String get settingNoticeCardsDescription =>
      'Başka bir sohbetten gelen mesaj sağ üstte kart olarak görünür.';

  @override
  String get penPanel => 'Ekranda çizim';

  @override
  String get penStart => 'Ekranda çiz (Ctrl+Shift+D)';

  @override
  String get penStop => 'Ekranda çizmeyi bırak';

  @override
  String get penDone => 'Tamam';

  @override
  String get callControlPanel => 'Ekran denetimi';

  @override
  String get controlMouse => 'Fare';

  @override
  String get controlKeyboard => 'Klavye';

  @override
  String get controlSystem => 'Sistem pencereleri';

  @override
  String get controlSystemNote =>
      'Komut istemi, PowerShell, kayıt defteri düzenleyicisi, görev yöneticisi ve Win tuşlu kısayollar kapalı kalır. Ayrıca açılabilirler.';

  @override
  String controlSystemAsk(String name, String what) {
    return '$name açmak istiyor: $what';
  }

  @override
  String get controlSystemWarning =>
      'Sistem pencerelerinden bilgisayarınızdaki her şey değiştirilebilir veya silinebilir. Yalnızca bu kişiye güveniyorsanız ve olanları görüyorsanız izin verin.';

  @override
  String get controlSystemOne => 'Yalnızca bu pencere';

  @override
  String get controlSystemAll => 'Denetim bitene dek hepsi';

  @override
  String get controlSystemIsClosed => 'Sistem pencereleri kapalı.';

  @override
  String get controlSystemIsOpen =>
      'Sistem pencereleri denetim bitene dek açık.';

  @override
  String controlSystemOneOpen(String what) {
    return 'Bir pencere açık: $what.';
  }

  @override
  String controlClosed(String what) {
    return 'Denetime kapalı: $what';
  }

  @override
  String get controlClosedAsk => 'Erişim iste';

  @override
  String get controlClosedWaiting => 'Yanıt bekleniyor…';

  @override
  String controlClosedRefused(String what) {
    return 'Erişim verilmedi: $what';
  }

  @override
  String get systemCommandLine => 'Komut istemi';

  @override
  String get systemPowerShell => 'PowerShell';

  @override
  String get systemTerminal => 'Terminal';

  @override
  String get systemRegistry => 'Kayıt defteri düzenleyicisi';

  @override
  String get systemTaskManager => 'Görev yöneticisi';

  @override
  String get systemManagement => 'Bilgisayar yönetimi';

  @override
  String get systemRun => 'Çalıştır';

  @override
  String get systemWinKey => 'Win tuşlu kısayollar';

  @override
  String get controlEmergency =>
      'Acil durdurma: iki kez Esc ya da Ctrl+Alt+Esc';

  @override
  String get settingsSectionConnection => 'Bağlantı';

  @override
  String get qualityExcellent => 'mükemmel';

  @override
  String get qualityGood => 'iyi';

  @override
  String get qualityPoor => 'kötü';

  @override
  String get qualityLost => 'bağlantı koptu';

  @override
  String get qualityUnknown => 'henüz bilinmiyor';

  @override
  String get statVoice => 'Ses';

  @override
  String get statNoCall =>
      'Bir aramada değilsin. Gecikmeyi ve kayıpları burada görmek için bir ses kanalına katıl.';

  @override
  String get statPing => 'Gecikme';

  @override
  String get statQuality => 'Bağlantı kalitesi';

  @override
  String get statLoss => 'Kayıp';

  @override
  String get statJitter => 'Titreşim';

  @override
  String get statCodec => 'Kodek';

  @override
  String get statTraffic => 'Gönderme / alma';

  @override
  String get statVideoOut => 'Senin görüntün';

  @override
  String get statVideoIn => 'Gelen görüntü';

  @override
  String get statChat => 'Sohbet';

  @override
  String get statState => 'Durum';

  @override
  String get statConnected => 'Bağlı';

  @override
  String get statReconnecting => 'Yeniden bağlanıyor…';

  @override
  String get statServer => 'Sunucu adresi';

  @override
  String get statServerSection => 'Sunucu (yalnızca yöneticiler görür)';

  @override
  String get statLoading => 'Sunucuya soruluyor…';

  @override
  String get statUptime => 'Çalışma süresi';

  @override
  String get statCpu => 'İşlemci yükü';

  @override
  String get statMemory => 'Bellek';

  @override
  String get statMemoryApp => 'Uygulamanın kullandığı';

  @override
  String get statDisk => 'Boş disk alanı';

  @override
  String get statFiles => 'Sohbetlerdeki dosyalar';

  @override
  String get statOnline => 'Çevrimiçi / aramada';

  @override
  String get statUsers => 'Kullanıcılar / mesajlar';

  @override
  String get statOpen => 'Bağlantı istatistikleri';

  @override
  String statMs(int ms) {
    return '$ms ms';
  }

  @override
  String statFps(int n) {
    return '$n fps';
  }

  @override
  String statPercent(String v) {
    return '%$v';
  }

  @override
  String statKbps(int up, int down) {
    return '$up / $down kbit/sn';
  }

  @override
  String statOf(String a, String b) {
    return '$a / $b';
  }

  @override
  String statUptimeValue(int d, int h, int m) {
    return '$d g $h sa $m dk';
  }

  @override
  String get codeTitle => 'Şifreleme kodu';

  @override
  String get codeHintCall =>
      'Bu emojileri diğerleriyle sözlü olarak karşılaştır. Herkeste aynıysa konuşmayı yalnızca siz duyuyorsunuz.';

  @override
  String get codeHintSecret =>
      'Bu emojileri karşıdaki kişiyle başka bir yoldan karşılaştır. Aynıysa sohbeti yalnızca ikiniz okuyabilirsiniz.';

  @override
  String get windowOpenMini => 'Tüm programların üstünde mini pencere';

  @override
  String get callMutedByAdmin => 'Bir yönetici sesini kapattı';

  @override
  String get callMuteForAll => 'Herkes için sesini kapat';

  @override
  String get callUnmuteForAll => 'Sesini aç';

  @override
  String get leaveCallTitle => 'Bir aramadasın';

  @override
  String get leaveCallText => 'Hesap değiştirmek aramayı bitirir.';

  @override
  String get leaveCallStay => 'Kal';

  @override
  String get leaveCallGo => 'Aramadan ayrıl ve geç';

  @override
  String floatingSoundOnly(String name) {
    return '$name: yalnızca ses';
  }

  @override
  String get floatingShow => 'Görüntüyü göster';

  @override
  String get floatingHide => 'Görüntüyü gizle, yalnızca ses';

  @override
  String get floatingOpen => 'Aramayı aç';

  @override
  String get callLogTitle => 'Arama';

  @override
  String get callLogNoAnswer => 'Yanıt yok';

  @override
  String get callLogMissed => 'Cevapsız arama';

  @override
  String get callLogOutgoing => 'Giden arama';

  @override
  String get callLogIncoming => 'Gelen arama';

  @override
  String get callLogWithoutMe => 'Sensiz bir arama';

  @override
  String get callLogAgain => 'Geri ara';

  @override
  String durationHours(int h, int m) {
    return '$h sa $m dk';
  }

  @override
  String durationMinutes(int m, int s) {
    return '$m dk $s sn';
  }

  @override
  String durationSeconds(int s) {
    return '$s sn';
  }

  @override
  String get spellNone => 'Öneri yok';

  @override
  String get spellLearn => 'Sözlüğe ekle';

  @override
  String get fieldCut => 'Kes';

  @override
  String get fieldPaste => 'Yapıştır';

  @override
  String get fieldSelectAll => 'Tümünü seç';

  @override
  String get sendSpoiler => 'Spoiler olarak gönder';

  @override
  String get ttlCustom => 'Özel süre…';

  @override
  String get ttlTitle => 'Kaybolan mesaj';

  @override
  String get ttlHours => 'Saat';

  @override
  String get ttlMinutes => 'Dakika';

  @override
  String get ttlSeconds => 'Saniye';

  @override
  String ttlHint(String ttl) {
    return 'Açıldıktan $ttl sonra kaybolur';
  }

  @override
  String get ttlRange => '1 saniyeden 23:59:59\'a kadar';

  @override
  String get ttlDone => 'Tamam';

  @override
  String get scheduledSendNow => 'Şimdi gönder';

  @override
  String scheduledMore(int count) {
    return '$count tane daha';
  }

  @override
  String get dropHint => 'Göndermek için dosyaları bırak';

  @override
  String get attachSpoiler => 'Spoiler altında gizle';

  @override
  String get attachSpoilerHint =>
      'Resim ya da video, üzerine basılana kadar bulanık kalır';

  @override
  String get attachDisappearing => 'Kaybolan mesaj';

  @override
  String get attachDisappearingHint =>
      'Karşıdaki kişi basarak açar, sonra geri sayım başlar';

  @override
  String get imageCopied => 'Resim kopyalandı';

  @override
  String get imageCopyFailed => 'Resim kopyalanamadı';

  @override
  String get imageCopy => 'Resmi kopyala';

  @override
  String get fileSaveAs => 'İndirilenlere kaydet';

  @override
  String get spoilerHint => 'Spoiler';

  @override
  String get videoSound => 'Ses';

  @override
  String get videoExpand => 'Tam ekran';

  @override
  String get stickerMake => 'Çıkartma yap';

  @override
  String get stickerCopy => 'Çıkartmayı paketime kopyala';

  @override
  String get msgReaders => 'Okuyanlar';

  @override
  String msgReadAt(String when) {
    return 'Okundu: $when';
  }

  @override
  String get msgNotRead => 'Henüz okunmadı';

  @override
  String get msgReactions => 'Tepkiler';

  @override
  String whenToday(String time) {
    return 'bugün $time';
  }

  @override
  String get readersNone => 'Henüz kimse okumadı';

  @override
  String msgOpenHidden(String ttl) {
    return 'Açmak için bas · $ttl içinde kaybolur';
  }

  @override
  String get msgForwardedHidden => 'İletilen mesaj';

  @override
  String get draftLabel => 'Taslak:';

  @override
  String get msgForwardSearch => 'Sohbet ara';

  @override
  String get msgForwardHide => 'Yazarı gizle';

  @override
  String msgForwardSend(int count) {
    return '$count sohbete ilet';
  }

  @override
  String get stickerToPack => 'Paket';

  @override
  String get stickerEmoji => 'Emoji';

  @override
  String get stickerMakeTitle => 'Yeni çıkartma';

  @override
  String get stickerPickFirst => 'Bir resim seç';

  @override
  String get stickerBadImage => 'Resim okunamıyor';

  @override
  String get stickerPickImage => 'Resim seç';

  @override
  String get stickerOutline => 'Beyaz kenar';

  @override
  String get stickerOutlineHint =>
      'En çok saydam arka planlı resimlere yakışır';

  @override
  String get stickerNamePack => 'Yeni pakete ad ver';

  @override
  String get stickerTelegram => 'Telegram\'dan paket';

  @override
  String get stickerTelegramTitle => 'Telegram\'dan çıkartmalar';

  @override
  String get stickerTelegramHint =>
      'Bir paketin bağlantısını yapıştır. Hareketliler dahil tüm çıkartmaları senin paketin olur.';

  @override
  String get stickerTelegramLink => 'Paketin bağlantısı';

  @override
  String get stickerTelegramImport => 'İçe aktar';

  @override
  String get stickerRecent => 'Son kullanılanlar';

  @override
  String get stickerRecentRemove => 'Son kullanılanlardan çıkar';

  @override
  String get stickerFavorites => 'Favoriler';

  @override
  String get stickerFavoriteAdd => 'Favorilere ekle';

  @override
  String get stickerFavoriteRemove => 'Favorilerden çıkar';

  @override
  String get stickerFavoritesEmpty =>
      'Çıkartmaları menülerinden favorilere ekleyin; burada görünürler.';

  @override
  String stickerFavoritesFull(int max) {
    return 'En fazla $max favori çıkartma sığar. Yenilerini eklemek için bazılarını çıkarın.';
  }

  @override
  String get stickerTelegramUpdate => 'Telegram\'dan güncelle';

  @override
  String get stickerTelegramUpdated => 'Paket güncellendi';

  @override
  String get stickerTelegramSame => 'Paket Telegram\'da değişmemiş';

  @override
  String get stickerAdd => 'Çıkartma ekle';

  @override
  String get statusBusyFeminine => 'Meşgul';

  @override
  String contactRequestTitle(String name) {
    return 'Kişi isteği: $name';
  }

  @override
  String get contactRequestNote => 'İstekle gidecek mesaj';

  @override
  String get contactRequestNoteHint => 'Örneğin: merhaba, ben iş yerinden Anna';

  @override
  String contactRequestNoteLimit(int max) {
    return 'İsteğe bağlı, en fazla $max karakter';
  }

  @override
  String get contactRequestSend => 'İstek gönder';

  @override
  String get contactAdded => 'Kişilere eklendi';

  @override
  String get contactWants => 'Seni kişilerine eklemek istiyor';

  @override
  String contactsBlockAsk(String name) {
    return '$name artık sana yazamaz ve seni arayamaz. Engeli kişilerden kaldırabilirsin.';
  }

  @override
  String get friendInviteTitle => 'Kişi daveti';

  @override
  String friendInviteAsk(String address) {
    return '$address kişilere eklensin mi?';
  }

  @override
  String get memberMakeAdmin => 'Yönetici yap';

  @override
  String get memberRemoveAdmin => 'Yöneticiliği al';

  @override
  String get memberAllowInvite => 'Davet etmeye izin ver';

  @override
  String get memberDenyInvite => 'Davet etmeyi yasakla';

  @override
  String get memberAllowChannels => 'Kanal oluşturmaya izin ver';

  @override
  String get memberDenyChannels => 'Kanal oluşturmayı yasakla';

  @override
  String get memberKickSpace => 'Sunucudan çıkar';

  @override
  String get memberKickGroup => 'Gruptan çıkar';

  @override
  String get memberKickTitle => 'Üyeyi çıkar';

  @override
  String memberKickAsk(String name, String room) {
    return '$name, “$room” içinden çıkarılsın mı?';
  }

  @override
  String get memberKick => 'Çıkar';

  @override
  String get roleInviter => 'davet edebilir';

  @override
  String get roleChannelMaker => 'kanal oluşturabilir';

  @override
  String get deletePasswordNeeded => 'Hesap parolanı gir';

  @override
  String get deletePasswordWrong => 'Parola yanlış';

  @override
  String get deletePassword => 'Hesap parolası';

  @override
  String get deleteForbidden => 'Yalnızca sahibi silebilir';

  @override
  String get deleteGroup => 'Grubu sil';

  @override
  String get deleteSpace => 'Sunucuyu sil';

  @override
  String get deleteChannel => 'Kanalı sil';

  @override
  String get deleteChat => 'Sohbeti sil';

  @override
  String get deleteAction => 'Sil';

  @override
  String deleteGroupAsk(String name) {
    return '“$name” grubu ve tüm mesajları bütün üyeler için yok olacak. Bu işlem geri alınamaz.';
  }

  @override
  String deleteSpaceAsk(String name) {
    return '“$name” sunucusu, tüm kanalları ve mesajları bütün üyeler için yok olacak. Bu işlem geri alınamaz.';
  }

  @override
  String deleteChannelAsk(String name) {
    return '“$name” kanalı ve mesajları herkes için yok olacak. Bu işlem geri alınamaz.';
  }

  @override
  String deleteChatAsk(String name) {
    return '$name ile sohbet silinsin mi? Tüm cihazlarından kaybolacak.';
  }

  @override
  String deleteForBoth(String name) {
    return '$name için de sil';
  }

  @override
  String groupLeaveAsk(String name) {
    return '“$name” grubundan ayrılmak istiyor musun? Yalnızca yeniden eklenirsen dönebilirsin.';
  }

  @override
  String roomDeletedBy(String who, String title) {
    return '$who: “$title” sohbetini sildi';
  }

  @override
  String birthdayTodayHint(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '🎂 Bugün doğum günü olanlar: $names!',
      one: '🎂 Bugün $names doğum gününü kutluyor!',
    );
    return '$_temp0';
  }

  @override
  String get proposeTitle => 'Üye öner';

  @override
  String get proposeText =>
      'Bu sunucuya davet edemezsin. Kimi önereceğini seç, sahibi ya da bir yönetici karar verir.';

  @override
  String get proposeNobody => 'Tüm kişilerin zaten sunucuda';

  @override
  String get proposeAction => 'Öner';

  @override
  String get proposeDone => 'Önerildi';

  @override
  String get proposalsTitle => 'Önerilen üyeler';

  @override
  String proposalsCount(int count) {
    return 'Önerilen üyeler: $count';
  }

  @override
  String get proposalsNone => 'Öneri yok';

  @override
  String proposalBy(String name) {
    return 'Öneren: $name';
  }

  @override
  String spaceMenuProposals(int count) {
    return 'Sunucu menüsü · öneriler: $count';
  }

  @override
  String get channelAccess => 'Kanalı kimler görür';

  @override
  String channelAccessOf(String name) {
    return '“$name” kanalını kimler görür';
  }

  @override
  String get channelAccessHint =>
      'Kanalı yalnızca yöneticiler ve işaretlediğin kişiler görür';

  @override
  String get channelAccessNobody =>
      'Sunucuda şimdilik yalnızca yöneticiler var, onlar her şeyi görür';

  @override
  String get personCommonHidden =>
      'Bu kişi ortak grupları ve sunucuları gizliyor';

  @override
  String get privacyHideCommon => 'Ortak grupları ve sunucuları gizle';

  @override
  String get privacyHideCommonDescription =>
      'Diğerleri profilinde hangi gruplarda ortak olduğunuzu görmez';

  @override
  String get profileRealName => 'Ad ve soyad';

  @override
  String get profileRealNameHint =>
      'Aramada bunlarla bulunabilirsiniz. Sohbetlerde yalnızca aşağıda izin verirseniz görünür.';

  @override
  String get profileFirstName => 'Ad';

  @override
  String get profileLastName => 'Soyad';

  @override
  String get profileColor => 'Adın rengi';

  @override
  String get profileColorHint => 'Gruplarda ve sunucularda adın bu renkte olur';

  @override
  String get profileColorPick => 'Renk seç';

  @override
  String get profileColorReset => 'Olağan renge dön';

  @override
  String get profileGender => 'Cinsiyet';

  @override
  String get profileGenderHint =>
      'Yalnızca sen görürsün. Bazı diller kelime biçimini buna göre seçer.';

  @override
  String get profileGenderNone => 'Belirtilmedi';

  @override
  String get profileGenderMale => 'Erkek';

  @override
  String get profileGenderFemale => 'Kadın';

  @override
  String trayUnread(String app, int count) {
    return '$app — okunmamış: $count';
  }

  @override
  String unreadCount(int count) {
    return 'Okunmamış: $count';
  }

  @override
  String get fileReveal => 'Klasörde göster';

  @override
  String p2pDone(String name) {
    return '“$name” dosyası indirildi';
  }

  @override
  String get mutedTitle => 'Sessize alınan sohbetler';

  @override
  String get mutedEmpty => 'Bildirimler tüm sohbetlerde açık.';

  @override
  String get mutedEnable => 'Aç';

  @override
  String mutedChannel(String space, String channel) {
    return '$space — $channel';
  }

  @override
  String get storageDownloads => 'İndirilenler';

  @override
  String get storageDownloadsHint =>
      'Dosyalar ve arama kayıtları buraya kaydedilir';

  @override
  String get storageDownloadsOpen => 'İndirilenleri aç';

  @override
  String get storageFull =>
      'Sunucudaki yerin doldu: eskileri silmeden yeni dosyalar gönderilemez.';

  @override
  String get storageAlmostFull =>
      'Sunucudaki yerin neredeyse doldu. Gereksizleri “Dosyalarım” bölümünden sil.';

  @override
  String get storagePlaceAll => 'Her yer';

  @override
  String get storagePlaceOther => 'Çıkartmalar, avatarlar ve diğerleri';

  @override
  String get storagePlaceGone => 'Artık var olmayan bir sohbet';

  @override
  String storagePlaceSize(String name, String size) {
    return '$name — $size';
  }

  @override
  String get storageFilterAll => 'Tümü';

  @override
  String get storageFilterMedia => 'Medya';

  @override
  String get storageFilterFiles => 'Dosyalar';

  @override
  String get storageOrderOldest => 'Önce en eski';

  @override
  String get storageNothing => 'Bu filtreye uyan bir şey yok.';

  @override
  String storageSelectAll(int count) {
    return 'Tümünü seç ($count)';
  }

  @override
  String get roomStorage => 'Bu sohbetteki dosyalarım';

  @override
  String get logTitle => 'Uygulama günlüğü';

  @override
  String get logHint =>
      'Başlatma, bağlantı, aramalar, hatalar. Mesaj metni yoktur, adresler gizlidir. Yalnızca senin bildiriminle gönderilir.';

  @override
  String get logOpen => 'Günlüğü göster';

  @override
  String storageAge(String age) {
    String _temp0 = intl.Intl.selectLogic(age, {
      'week': 'Bir haftadan eski',
      'month': 'Bir aydan eski',
      'quarter': 'Üç aydan eski',
      'year': 'Bir yıldan eski',
      'other': 'Tüm zamanlar',
    });
    return '$_temp0';
  }

  @override
  String get themeGroupSidebar => 'Soldaki sohbet listesi';

  @override
  String get themeGroupPanel => 'Alt panel: profil ve arama';

  @override
  String get themeGroupBubbles => 'Mesaj balonları';

  @override
  String get themeGroupComposer => 'Mesaj alanı';

  @override
  String get themeGroupMembers => 'Sağdaki üyeler';

  @override
  String get themeGroupMenu => 'Menü';

  @override
  String get themeGroupWindow => 'Pencereler ve ayarlar';

  @override
  String get themeGroupPalette => 'Ortak palet';

  @override
  String get themeGroupPaletteHint =>
      'Bu renkler birçok yeri aynı anda değiştirir. Tek bir şeyi değiştirmek istiyorsan yukarıdaki gruplarda ara.';

  @override
  String get themeElSidebar => 'Sohbet listesinin arka planı';

  @override
  String get themeElSearch => 'Arama alanı';

  @override
  String get themeElPanel => 'Panellerin arka planı';

  @override
  String get themeElComposer => 'Mesaj alanının arka planı';

  @override
  String get themeElMembers => 'Üye panelinin arka planı';

  @override
  String get themeElMenu => 'Menünün arka planı';

  @override
  String get themeElWindow => 'Pencerelerin arka planı';

  @override
  String get themeElRowHover => 'Fare altındaki sohbet';

  @override
  String get themeElRowActive => 'Seçili sohbet';

  @override
  String get themeEditorDone => 'Tamam';

  @override
  String get themeEditorHint =>
      'Bu pencereyi taşıyabilir ve daraltabilirsin. Yandaki uygulama hemen değişir, grubun renklendirdiği yer çerçeve içine alınır.';

  @override
  String get toolExpand => 'Genişlet';

  @override
  String get toolCollapse => 'Daralt';

  @override
  String get toolCancel => 'Kaydetmeden kapat';

  @override
  String get previewButton => 'Düğme';

  @override
  String get previewLink => 'Bağlantı';

  @override
  String get previewChatSelected => 'Seçili sohbet';

  @override
  String get previewChatHover => 'Fare altındaki sohbet';

  @override
  String get previewChat => 'Sıradan sohbet';

  @override
  String get previewHello => 'Selam!';

  @override
  String get previewMyName => 'Adım';

  @override
  String get previewName => 'Anna';

  @override
  String get previewMessage => 'Sıradan mesaj';

  @override
  String get previewTheirs => 'Başkasının mesajı';

  @override
  String get previewTyped => 'Yazılan metin';

  @override
  String get previewHint => 'Boş alandaki ipucu';

  @override
  String get previewSend => 'Gönder';

  @override
  String get previewMenuItem => 'Yanıtla';

  @override
  String get previewMenuHover => 'Kopyala';

  @override
  String get previewWindowTitle => 'Pencere başlığı';

  @override
  String get previewWindowText => 'Penceredeki metin';

  @override
  String get previewField => 'Giriş alanı';

  @override
  String get previewMineBubble => 'Mesajım';

  @override
  String get msgUnselect => 'Seçimi kaldır';

  @override
  String get msgSelectCancel => 'Seçimi iptal et';

  @override
  String get penMouse => 'Normal fare, çizimsiz (Esc)';

  @override
  String get adminTitle => 'Sunucu yönetimi';

  @override
  String get adminOverview => 'Yük';

  @override
  String get adminSettings => 'Ayarlar';

  @override
  String get adminUsers => 'Kişiler';

  @override
  String get adminServers => 'Sunucular';

  @override
  String get adminSettingsHint =>
      'Kaydettikten sonra sunucu yeniden başlar, bağlantı birkaç saniye kesilir. Alan adı, HTTPS ve aramalar kurulum üzerinden değiştirilir.';

  @override
  String get adminSave => 'Kaydet';

  @override
  String get adminSaved => 'Ayarlar kaydedildi';

  @override
  String adminRejected(String reason) {
    return 'Sunucu ayarı reddetti: $reason';
  }

  @override
  String get adminSecretSet => 'Ayarlı. Değiştirmek için yeni değer gir';

  @override
  String get adminUserSearch => 'Ada göre ara';

  @override
  String get adminIsAdmin => 'yönetici';

  @override
  String get adminBlocked => 'giriş kapalı';

  @override
  String adminRegistered(String date) {
    return '$date tarihinden beri';
  }

  @override
  String get adminGiveRights => 'Sunucu yöneticisi yap';

  @override
  String get adminRemoveRights => 'Yöneticiliği al';

  @override
  String get adminBlock => 'Girişi kapat';

  @override
  String get adminUnblock => 'Girişi aç';

  @override
  String adminBlockTitle(String name) {
    return '$name için giriş kapatılsın mı?';
  }

  @override
  String get adminBlockText =>
      'Bu kişinin tüm cihazlardaki oturumu kapanır ve sen açana kadar giriş yapamaz. Sohbetleri kalır.';

  @override
  String get adminServersHint =>
      'Sunucular birbirini kendiliğinden tanır. Kararlı olanlara hesapların şifreli kopyalarını emanet ederler. Birden fazla sunucunuz varsa her birinde diğerlerini güvenilen olarak işaretleyin.';

  @override
  String get adminBackedUp => 'Yedek kopyası olan kişiler';

  @override
  String get adminMirrorsHere => 'Başkaları için burada tutulan kopyalar';

  @override
  String get adminServerDomain => 'Başka bir sunucunun alan adı';

  @override
  String get adminServerAdd => 'Tanıştır';

  @override
  String adminServerAdded(String domain) {
    return '$domain sunucusu eklendi';
  }

  @override
  String get adminServersEmpty => 'Henüz bilinen başka sunucu yok';

  @override
  String get adminServerUp => 'çevrimiçi';

  @override
  String adminServerDown(String time) {
    return '$time süredir yanıt yok';
  }

  @override
  String get adminServerOpen => 'kayıt açık';

  @override
  String get adminServerMirrors => 'kopya tutuyor';

  @override
  String get adminServerTelegram => 'çıkartmalarda yardım ediyor';

  @override
  String get adminServerTrusted => 'güvenilen';

  @override
  String get adminServerTrust => 'Güven';

  @override
  String get adminServerUntrust => 'Güvenmeyi bırak';

  @override
  String get adminServerTrustNew => 'Bu benim sunucum, ona güven';

  @override
  String adminServerTrustDone(String domain) {
    return '$domain artık güvenilen bir sunucu. Orada da bu sunucuyu işaretleyin: güven tek yönlüdür.';
  }

  @override
  String adminServerUntrustDone(String domain) {
    return '$domain artık güvenilen sunucu değil';
  }

  @override
  String get backupServerSearching =>
      'Henüz uygun sunucu yok, kopya tutulmuyor';

  @override
  String get backupServerAuto => 'Otomatik seç';

  @override
  String get backupServerAutoOn => 'Yedek sunucu otomatik seçilecek';

  @override
  String outageNoBackup(String since) {
    return 'Sunucu $since süredir yanıt vermiyor. Hesabın yedek sunucusu yok. Geçmiş kullanılabilir, yeni mesajlar sunucu dönünce gönderilir.';
  }

  @override
  String outageReady(String since, String server) {
    return 'Sunucu $since süredir yanıt vermiyor. Yedek sunucu $server üzerinde devam edebilirsin.';
  }

  @override
  String outageBackupSilent(String since, String server) {
    return 'Sunucu $since süredir yanıt vermiyor, yedek sunucu $server da öyle. Ağını kontrol et.';
  }

  @override
  String get outageMove => 'Yedeğe taşın';

  @override
  String get outageMoveTitle => 'Yedek sunucuya taşınma';

  @override
  String outageMoveHelp(String server) {
    return 'Hesap $server üzerinde devam edecek. Kişilerin yeni adresi kendiliğinden öğrenir, önceki sohbetler bu cihazda okunabilir kalır. Şu anki parolanı gir.';
  }

  @override
  String get outageNoCopy => 'Bu sunucuda hesabın kopyası yok';

  @override
  String get chatArchived => 'Önceki sunucudan sohbetler. Yalnızca okunabilir.';

  @override
  String get setName => 'Sunucu adı';

  @override
  String get setNameHelp => 'Kullanıcılar görür.';

  @override
  String get setRegistration => 'Kayıt';

  @override
  String get setRegistrationHelp => 'Sunucuda kimler hesap oluşturabilir.';

  @override
  String get setInvite => 'Sunucu kodu';

  @override
  String get setInviteHelp =>
      'İlk hesap onunla kaydolur. Diğerleri tek kullanımlık davetlerle gelir.';

  @override
  String get setFileMax => 'En büyük dosya, MB';

  @override
  String get setFileMaxHelp =>
      'Daha büyük dosyalar kişiler arasında doğrudan gider.';

  @override
  String get setFileQuota => 'Kişi başına yer, MB';

  @override
  String get setFileQuotaHelp =>
      'Bir kişinin toplam ne kadar dosya yükleyebileceği. 0: sınırsız.';

  @override
  String get setDiskReserve => 'Boş tutulacak disk alanı, MB';

  @override
  String get setDiskReserveHelp =>
      'Bundan az yer kaldığında yeni dosyalar kabul edilmez, mesajlar çalışmaya devam eder. 0: ayrılan yer yok.';

  @override
  String get setStun => 'STUN sunucuları';

  @override
  String get setStunHelp =>
      'Dosyaların doğrudan gönderilmesine yardım eder, virgülle ayrılmış host:port. Boş: yalnızca yerel ağ.';

  @override
  String get setAdmins => 'Sunucu yöneticileri';

  @override
  String get setAdminsHelp =>
      'Virgülle ayrılmış adlar. Boş: ilk kaydolan kullanıcı.';

  @override
  String get setTelegramToken => 'Telegram bot belirteci';

  @override
  String get setTelegramTokenHelp =>
      'Çıkartma paketlerini bağlantıyla içe aktarmayı sağlar. Belirteç @BotFather\'dan alınır.';

  @override
  String get setTelegramProxy => 'Telegram için vekil sunucu';

  @override
  String get setTelegramProxyHelp =>
      'Telegram sunucudan erişilemiyorsa: socks5h://host:port ya da http://host:port.';

  @override
  String get setTelegramShare => 'Diğer sunucular için çıkartmalar';

  @override
  String get setTelegramShareHelp =>
      'Telegram\'a ulaşamayan sunucular için paketleri indir.';

  @override
  String get setSeeds => 'İlk bilinen sunucular';

  @override
  String get setSeedsHelp =>
      'Sunucu diğerlerini onlar aracılığıyla tanır. Virgülle ayrılmış alan adları.';

  @override
  String get setFederation => 'Diğer sunucularla bağlantı';

  @override
  String get setFederationHelp =>
      'Bu olmadan yalnızca bu sunucunun içinde yazışılabilir.';

  @override
  String get setFederationDeny => 'Yasaklı sunucular';

  @override
  String get setFederationDenyHelp => 'Virgülle ayrılmış alan adları.';

  @override
  String get setFederationAllow => 'Yalnızca bu sunucular';

  @override
  String get setFederationAllowHelp =>
      'Boş değilse yalnızca onlarla bağlantı kurulur. Virgülle ayrılmış alan adları.';

  @override
  String get setTrusted => 'Güvenilen sunucular';

  @override
  String get setTrustedHelp =>
      'Diğer sunucularınız. Güvenilen sunucular arasında istek sınırı yoktur, yedek kopyalar için ilk tercihtirler ve Telegram çıkartmalarını paylaşırlar. Bu sunucuyu onlara da ekleyin. Virgülle ayrılmış alan adları.';

  @override
  String get setFederationPeers => 'Bilinen sunucuları göster';

  @override
  String get setFederationPeersHelp =>
      'Diğer sunucuların ve yeni kişilerin ağı bulmasına yardım eder.';

  @override
  String get setMirrors => 'Başka hesapların kopyalarını tut';

  @override
  String get setMirrorsHelp =>
      'Sunucu, başka sunuculardaki kişiler için yedek olur. Kopyalar şifrelidir.';

  @override
  String get setRelay => 'Ev bilgisayarları için aktarıcı';

  @override
  String get setRelayHelp =>
      'Evdeki bilgisayarlarda çalışan sunucuları internete açar.';

  @override
  String get setRelayDomain => 'Aktarıcının alan adı';

  @override
  String get setRelayDomainHelp => 'Boş: sunucunun alan adı.';

  @override
  String get setRelayMax => 'Aktarıcıdaki sunucu sayısı';

  @override
  String get setRelayMaxHelp => 'Aynı anda kaç ev sunucusu çalışabilir.';

  @override
  String get setDirectory => 'Açık sunucular listesi';

  @override
  String get setDirectoryHelp =>
      'Kaydı açık sunucuların imzalı listesini yayımla.';

  @override
  String get setReportsTo => 'Bildirimleri kim alır';

  @override
  String get setReportsToHelp =>
      'Bu sunucudaki bir ad veya ad@alan adresi. Buradaki herkes bu kişiye yazabilir, bildirimleri yalnızca o okuyabilir. Boş: bildirim yalnızca dosyaya kaydedilebilir.';

  @override
  String get setCallMbit => 'Aramalar için bant, Mbit/sn';

  @override
  String get setCallMbitHelp =>
      'Sunucudan geçen yayınlar bunu paylaşır ve dolmadan önce kaliteyi düşürür. 0: sınır yok.';

  @override
  String get setExtensions => 'Uzantı kataloğu';

  @override
  String get setExtensionsHelp =>
      'İnsanlar uzantılarını burada herkes için yayımlar.';

  @override
  String get languageTitle => 'Dil';

  @override
  String get languageSystem => 'Sistemdeki gibi';

  @override
  String get languagePick => 'Dilini seç';

  @override
  String get serversImageHelper => 'Hazır sunucuyu kullanmak için boş bırak';

  @override
  String get languageName => 'Türkçe';

  @override
  String get languageContinue => 'Devam';

  @override
  String get decimalPoint => ',';

  @override
  String get monthsShort => 'Oca,Şub,Mar,Nis,May,Haz,Tem,Ağu,Eyl,Eki,Kas,Ara';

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
    return '“$text”';
  }

  @override
  String get inviteOnceText =>
      'Her bağlantı bir kişi içindir: onunla kaydolur ve hemen kişilerinde görünür. Davet ettiklerin başkalarını davet edemez.';

  @override
  String get inviteOnceAdminText =>
      'Her bağlantı bir kişi içindir: onunla kaydolur ve hemen kişilerinde görünür. Davet ettiklerin de aynı şekilde davet edebilir, ama onların misafirleri edemez.';

  @override
  String get inviteOnceCreate => 'Tek kullanımlık bağlantı oluştur';

  @override
  String get inviteOnceUnused => 'Henüz kullanılmadı';

  @override
  String get inviteOnceDelete => 'Bağlantıyı iptal et';

  @override
  String get inviteOnceLimit =>
      'Çok fazla kullanılmamış bağlantı var. Gereksizleri iptal et';

  @override
  String get inviteContactText =>
      'Arkadaşının zaten hesabı varsa bağlantı sizi birbirinize ekler. Bu sunucuya yeni kişileri yalnızca yönetici ve onun davet ettikleri getirebilir.';

  @override
  String updateTitle(String version) {
    return '$version sürümü hazır';
  }

  @override
  String updateText(String version) {
    return 'Yüklü sürüm $version. Güncelleme bir dakikadan kısa sürer, uygulama kendiliğinden yeniden başlar.';
  }

  @override
  String get updateCall => 'Bir aramadasın: arama kesilecek.';

  @override
  String get updateLater => 'Bu sürümü çalıştır';

  @override
  String get updateNow => 'Güncelle';

  @override
  String updateDownloading(int percent) {
    return 'İndiriliyor: %$percent';
  }

  @override
  String updateBar(String version) {
    return 'Yeni sürüm var: $version';
  }

  @override
  String get updateCheck => 'Güncellemeleri denetle';

  @override
  String get updateChecking => 'Güncellemeler denetleniyor…';

  @override
  String get updateLatest => 'En son sürümü kullanıyorsun';

  @override
  String updateVersion(String version) {
    return 'Sürüm $version';
  }

  @override
  String get updateFailed =>
      'Güncellenemedi. Yeniden dene veya yeni sürümü siteden indirip bunun üzerine aç.';

  @override
  String get updateOpenPage => 'Siteyi aç';

  @override
  String get pickTitle => 'Ne zaman gönderilsin';

  @override
  String get pickTime => 'Saat';

  @override
  String get pickTimeWrong => 'Örneğin 18:30';

  @override
  String get settingHighPassSlope => 'Kesme dikliği';

  @override
  String hertz(String value) {
    return '$value Hz';
  }

  @override
  String milliseconds(String value) {
    return '$value ms';
  }

  @override
  String get settingMicEq => 'Ekolayzer';

  @override
  String get settingMicEqDescription =>
      'Mikrofonun şu an hangi frekansları aldığını gösterir ve istenmeyenleri kısmanızı sağlar.';

  @override
  String get micEqSound => 'Mikrofon';

  @override
  String get micEqResult => 'Diğerlerinin duyduğu';

  @override
  String get micEqNoise => 'Sürekli gürültü';

  @override
  String get micEqHint =>
      'Nokta eklemek için grafiğe tıklayın ve sürükleyin: aşağı çekince frekans kısılır, yukarı çekince yükselir. Nokta üzerinde fare tekerleği genişliği değiştirir, çift tıklama noktayı kaldırır.';

  @override
  String get micEqWidth => 'Genişlik';

  @override
  String get micEqRemove => 'Noktayı kaldır';

  @override
  String get micEqClear => 'Tüm noktaları kaldır';

  @override
  String get addressCopied => 'Adres kopyalandı';

  @override
  String get profilePhoto => 'Profil fotoğrafı';

  @override
  String get profileNickname => 'Takma ad';

  @override
  String get profileNicknameEmoji => 'Emoji ekle';

  @override
  String get profileShowRealName => 'Adı ve soyadı göster';

  @override
  String get profileShowRealNameHint =>
      'Herkes görür: sohbetlerde, gruplarda ve aramada.';

  @override
  String get profileNameLook => 'Adın görünümü';

  @override
  String get profileNamePreview => 'Diğerleri şunu görür';

  @override
  String get settingsSectionHotkeys => 'Kısayol tuşları';

  @override
  String get hotkeysNote => 'Yazarken tek başına bir harf veya rakam çalışmaz.';

  @override
  String get hotkeysShareNote =>
      'Ctrl veya Alt içeren kısayollar ve F1–F12 başka programların üzerinde de çalışır: ses ve yayın görüşme sırasında, çizim ekranınızı paylaşırken, sistem kısayolları her zaman.';

  @override
  String get hotkeyNone => 'Atanmadı';

  @override
  String get hotkeyPress => 'Bir tuşa basın…';

  @override
  String get hotkeyRemove => 'Tuşu kaldır';

  @override
  String get hotkeyHold => 'Basılı tutarken';

  @override
  String get hotkeyToggle => 'Aç ve kapat';

  @override
  String get hotkeysModeNote =>
      'Tuş ya basılı tutarken çalışır ya da açıp kapatır. Mikrofon tuşu basılıyken tersine çalışır: kapalı mikrofon, siz bırakana kadar açıktır.';

  @override
  String get stickerSend => 'Gönder';

  @override
  String get peopleAdd => 'Kişi ekle';

  @override
  String get peopleAdded => 'Eklendi';

  @override
  String get peopleAllInside => 'Tüm kişilerin zaten burada';

  @override
  String get peopleNoContacts => 'Henüz kişin yok';

  @override
  String get peopleFromContacts => 'Kişilerden';

  @override
  String get peopleByLink => 'Bağlantıyla';

  @override
  String get accountDeletedName => 'Silinmiş hesap';

  @override
  String get chatPeerDeleted => 'Bu hesap silindi. Sohbet salt okunur.';

  @override
  String get accountDelete => 'Hesabı sil';

  @override
  String get accountDeleteHint =>
      'Kalıcı olarak ve tüm cihazlarda. Geri getirilemez.';

  @override
  String accountDeleteText(String address) {
    return 'Profilin, kişilerin, ayarların, anahtarların ve Kayıtlı mesajların silinir; $address adını bir daha kimse alamaz.\n\nİnsanlarda seninle olan sohbetler kalır ama oraya yazılamaz. Grupların ve sunucuların kıdemli yöneticiye, yoksa en eski üyeye geçer; başka kimsenin olmadıkları silinir.';
  }

  @override
  String get accountDeleteErase =>
      'Tüm mesajlarımı ve dosyalarımı herkesten sil';

  @override
  String get accountDeleteEraseHint =>
      'Aksi halde “Silinmiş hesap” imzasıyla kalırlar. Şu an kapalı sunucular açılınca bunu yapar. İnsanların bilgisayarına kaydettikleri kalır.';

  @override
  String get accountDeleteOld =>
      'Sunucu bunun için çok eski. Önce onu güncelle.';

  @override
  String get callToGrid => 'Diğerlerinin yanına küçült';

  @override
  String get callSideBySide => 'Yan yana';

  @override
  String get callStripHide => 'Diğerlerini gizle';

  @override
  String get callStripShow => 'Diğerlerini göster';

  @override
  String get spaceInviteTitle => 'Sunucu daveti';

  @override
  String get spaceInviteOpen => 'Sunucuyu aç';

  @override
  String get spaceInviteSent => 'Davet gönderildi';

  @override
  String proposalForward(String name) {
    return 'Bu kişiyi tanımıyorsunuz; davet, iletmesi için $name kişisine gönderildi';
  }

  @override
  String get msgSelectText => 'Metin seç';

  @override
  String get attachMedia => 'Fotoğraf veya video';

  @override
  String get attachFile => 'Dosya';

  @override
  String get callChannel => 'Süren arama';

  @override
  String get voiceRecord => 'Sesli mesaj kaydet';

  @override
  String get voiceNoMicrophone =>
      'Mikrofon çalışmıyor. Bağlı olduğunu ve uygulamaların kullanmasına izin verildiğini kontrol edin.';

  @override
  String get voiceTextShow => 'Metne çevir';

  @override
  String get voiceTextHide => 'Gizle';

  @override
  String get voiceTextReading => 'Metne çevriliyor…';

  @override
  String get voiceTextNone => '(Konuşma algılanmadı)';

  @override
  String speechDownloading(String done, String size) {
    return 'Konuşma tanıma indiriliyor, $done / $size';
  }

  @override
  String get speechDownloadFailed =>
      'Konuşma tanıma indirilemedi. İnterneti kontrol edip yeniden deneyin.';

  @override
  String get settingsSectionVoiceMessages => 'Sesli mesajlar';

  @override
  String get settingShowVoiceText => 'Metni hemen göster';

  @override
  String get settingShowVoiceTextDescription =>
      'Bir sohbeti açtığınızda sesli mesajlar metne çevrilir.';

  @override
  String get speechTitle => 'Konuşma tanıma';

  @override
  String speechHere(String size) {
    return 'İndirildi, $size.';
  }

  @override
  String speechLater(String size) {
    return 'İndirilmedi. İlk metinle birlikte kendisi iner, $size.';
  }

  @override
  String get speechNote =>
      'Metin cihazınızda oluşturulur: kayıt hiçbir yere gönderilmez ve karşıdaki kişi bunu görmez. Diller: Rusça, Ukraynaca ve İngilizce.';

  @override
  String get videoNote => 'Görüntülü mesaj';

  @override
  String get videoNoteRecord => 'Görüntülü mesaj kaydet';

  @override
  String get videoNoteStart => 'Kaydı başlat';

  @override
  String get videoNoteStop => 'Durdur';

  @override
  String get videoNoteAgain => 'Yeniden kaydet';

  @override
  String videoNoteUpTo(String time) {
    return 'en fazla $time';
  }

  @override
  String get videoNoteIdle => 'Henüz kayıt yapılmıyor';

  @override
  String get videoNoteGoing => 'Kaydediliyor';

  @override
  String get videoNoteCheck => 'Göndermeden önce izleyin';

  @override
  String get videoNoteFailed =>
      'Video kaydedilemedi. Kamerayı ve mikrofonu kontrol edin.';

  @override
  String get sharedVoice => 'Sesli';

  @override
  String get voiceMessage => 'Sesli mesaj';

  @override
  String get voiceHold => 'Kaydetmek için basılı tut, sonra dinle ve gönder';

  @override
  String get voiceSlide => 'Sola: iptal';

  @override
  String get voiceDenied => 'Telefon ayarlarından mikrofona izin ver';

  @override
  String get attachCamera => 'Kamera';

  @override
  String get settingStayConnected => 'Kapalıyken bağlı kal';

  @override
  String get settingStayConnectedDescription =>
      'Koksha kapalıyken bile mesajlar ve aramalar gelir. Sistem bununla ilgili sessiz bir satır gösterir, pil biraz daha hızlı tükenir.';

  @override
  String get connectionActive => 'Koksha bağlı';

  @override
  String get connectionChannel => 'Bağlantı';

  @override
  String get ringChannel => 'Gelen aramalar';

  @override
  String get micCalWeak =>
      'Mikrofon çok sessiz. Koksha sesi yükseltir, ancak düzeyi sistem ayarlarında veya ses kartında artırırsanız ses daha temiz olur.';

  @override
  String get micCalOverload =>
      'Mikrofon çok yüksek, ses bozuluyor. Düzeyi sistem ayarlarında veya ses kartında azaltın ve yeniden kalibre edin.';

  @override
  String get chatSearch => 'Bu sohbette ara';

  @override
  String get chatSearchOlder => 'Daha eski sonuç';

  @override
  String get chatSearchNewer => 'Daha yeni sonuç';

  @override
  String get chatSearchList => 'Tüm sonuçlar';

  @override
  String get chatSearchFromAnyone => 'Kimden: herkes';

  @override
  String chatSearchFrom(String name) {
    return 'Kimden: $name';
  }

  @override
  String get chatSearchSender => 'Kimin mesajları';

  @override
  String get chatSearchAnyone => 'Herkes';

  @override
  String get chatSearchAnyDate => 'Herhangi bir tarih';

  @override
  String get chatSearchDates => 'Hangi günlerin mesajları';

  @override
  String get chatSearchDatesHint => 'Bir güne ya da ilk ve son güne basın.';

  @override
  String get chatSearchFailed => 'Eski mesajlara bakılamadı.';

  @override
  String chatSearchCount(int index, String count) {
    return '$index / $count';
  }

  @override
  String get chatMedia => 'Medya ve dosyalar';

  @override
  String get chatMediaTitle => 'Medya, dosyalar ve bağlantılar';

  @override
  String updateTextPhone(String version, String size) {
    return 'Yüklü sürüm $version. $size indirilecek, ardından Android yüklemeyi soracak.';
  }

  @override
  String get updateFailedPhone =>
      'Güncellenemedi. Yeniden deneyin ya da yeni sürümü siteden indirin.';

  @override
  String get settingsAdvanced => 'Gelişmiş ayarlar';

  @override
  String get settingMicDeessDescription =>
      'Kulağı tırmalayan ıslıklı sesleri kısar, sesin geri kalanı değişmez.';

  @override
  String get micSampleRecord => 'Örnek kaydet';

  @override
  String get micSampleAgain => 'Örneği yeniden kaydet';

  @override
  String get micSampleRecording =>
      '10 saniye boyunca aramadaki gibi konuşun: önce normal sesinizle, sonra bir cümle fısıltıyla ve bir cümle yüksek sesle.';

  @override
  String get micSampleBroken => 'Örnek çalınamadı. Yeniden kaydedin.';

  @override
  String get micPresetStop => 'Durdur';

  @override
  String get micPresetNatural => 'Doğal';

  @override
  String get micPresetEven => 'Dengeli';

  @override
  String get micPresetStudio => 'Radyo sunucusu';

  @override
  String get micPresetNoisy => 'Gürültülü oda';

  @override
  String get startFailed => 'Koksha başlatılamadı';

  @override
  String startFailedText(String file) {
    return 'En son sürümü bunun üzerine kurun: hesabınız ve sohbetleriniz kalır. İşe yaramazsa nedeni günlükte yazar: $file';
  }

  @override
  String get rackModuleOn => 'Aç';

  @override
  String get rackModuleOff => 'Kapat';

  @override
  String get rackPreset => 'Hazır ayar';

  @override
  String get rackPresetChanged => 'Elle değiştirildi';

  @override
  String get rackPresetClean => 'Boş başlangıç';

  @override
  String get rackPresetSave => 'Hazır ayar olarak kaydet';

  @override
  String get rackPresetName => 'Hazır ayarın adı';

  @override
  String get rackPresetDelete => 'Hazır ayarı sil';

  @override
  String get rackSave => 'Kaydet';

  @override
  String get rackCompare => 'İki sürümü karşılaştır';

  @override
  String get rackSamplePlay => 'Örneğimi çal';

  @override
  String get rackSampleNote =>
      'Örnek geçerli işlemeyle çalar, her değişiklik anında duyulur. Yalnızca bu bilgisayarda kalır.';

  @override
  String get rackInput => 'Giriş';

  @override
  String get rackOutput => 'Çıkış';

  @override
  String rackDelay(String value) {
    return 'İşleme $value gecikme ekler.';
  }

  @override
  String get rackGate => 'Kapı';

  @override
  String get rackGateNote =>
      'Eşiğin altında (yukarıdaki seviye çubuğundaki işaret) mikrofon kısılır.';

  @override
  String get rackDeesser => 'De-esser';

  @override
  String get rackThreshold => 'Eşik';

  @override
  String get rackReduce => 'Azaltma';

  @override
  String get rackSilence => 'sessizlik';

  @override
  String get rackHold => 'Tutma';

  @override
  String get rackAttack => 'Atak';

  @override
  String get rackRelease => 'Bırakma';

  @override
  String get rackRatio => 'Oran';

  @override
  String get rackKnee => 'Diz';

  @override
  String get rackMakeup => 'Telafi';

  @override
  String get rackCeiling => 'Tavan';

  @override
  String get rackFrequency => 'Frekans';

  @override
  String get extTitle => 'Uzantılar';

  @override
  String get extHint =>
      'Koksha\'nın görünümünü ve davranışını değiştiren küçük programlar. Her biri ayrı çalışır ve yalnızca izin verdiğiniz şeyi yapabilir.';

  @override
  String get extOfficial => 'Resmî';

  @override
  String get extOwn => 'Kendi';

  @override
  String get extPublic => 'Kullanıcılardan';

  @override
  String get extOwnEmpty =>
      'Dosyalarınızdaki uzantılar burada görünür. Onları yalnızca siz görürsünüz.';

  @override
  String get extFromFile => 'Dosyadan yükle';

  @override
  String get extGuide => 'Kendin yap kılavuzu';

  @override
  String get extHeld =>
      'Önceki başlatma başarısız oldu, bu yüzden uzantılar durduruldu.';

  @override
  String get extHeldRelease => 'Yeniden aç';

  @override
  String extAsk(String name) {
    return '“$name” için izin verilsin mi?';
  }

  @override
  String get extAllow => 'İzin ver';

  @override
  String get extPermLook =>
      'Renkleri, yazı tipini ve arka planı değiştirmek, uygulamanın üzerinde efekt göstermek';

  @override
  String get extPermVoice =>
      'Aramalarda sesinizin nereden duyulduğunu değiştirmek. Sesin kendisini almaz';

  @override
  String get extPermControl =>
      'Uzaktan denetimin görünümünü ve kalitesini değiştirmek, sayılarını almak: gecikme, boyut, hız. Denetimi başlatamaz, hiçbir şeye basamaz ve görüntüyü göremez';

  @override
  String get extPermAction =>
      'Bir iletinin menüsünde ögesine bastığınızda o iletiyi almak';

  @override
  String get extPermRead => 'Seçtiğiniz sohbetlerdeki yeni iletileri okumak';

  @override
  String get extPermReact =>
      'Seçtiğiniz sohbetlerde sizin adınıza tepki vermek';

  @override
  String get extPermSend =>
      'Seçtiğiniz sohbetlerde sizin adınıza ileti göndermek';

  @override
  String extPermHosts(String hosts) {
    return 'Şu sitelere erişmek: $hosts';
  }

  @override
  String get extPermNone =>
      'Özel bir şey yok: yalnızca kendi pencereleri ve ayarları';

  @override
  String get extPermLeak =>
      'Sohbetleri okur ve internete bağlanır; seçilen sohbetlerin metni bu sitelere gidebilir. Dikkatle seçin.';

  @override
  String get extPermNever =>
      'Uzantılar parolaları, anahtarları, dosyaları, sohbet listesini ve gizli sohbetleri asla almaz.';

  @override
  String extProblem(String text) {
    return 'Kendiliğinden kapandı: $text';
  }

  @override
  String get extWantsMore =>
      'Yeni sürüm başka izinler istiyor. Görmek için açın.';

  @override
  String get extNoChats => 'Çalışacağı sohbetleri seçin';

  @override
  String get extOptions => 'Seçenekler';

  @override
  String get extBack => 'Tüm uzantılar';

  @override
  String get extChats => 'Nerede çalışır';

  @override
  String get extAllChats => 'Tüm sohbetlerde';

  @override
  String get extChooseChats => 'Sohbet seç';

  @override
  String extChatsCount(int count) {
    return 'Seçilen: $count';
  }

  @override
  String get extRights => 'İzinler';

  @override
  String get extJournal => 'Neler yaptı';

  @override
  String get extJournalEmpty => 'Henüz bir şey yok';

  @override
  String extJournalFetch(String text) {
    return '$text isteği';
  }

  @override
  String extJournalSend(String text) {
    return 'İleti: $text';
  }

  @override
  String extJournalReact(String text) {
    return 'Tepki $text';
  }

  @override
  String extJournalError(String text) {
    return 'Hata: $text';
  }

  @override
  String get extRemove => 'Sil';

  @override
  String extRemoveAsk(String name) {
    return '“$name” kaydettiği her şeyle birlikte silinsin mi?';
  }

  @override
  String extVersion(String version) {
    return 'Sürüm $version';
  }

  @override
  String extWindowOf(String name) {
    return '“$name” uzantısının penceresi.';
  }

  @override
  String get extWindowSecrets => 'Buraya parola yazmayın.';

  @override
  String extVia(String name) {
    return '“$name” ile';
  }

  @override
  String get extActionRefused => 'Bu ileti uzantılara verilmez';

  @override
  String get extAnyone => 'Herkes';

  @override
  String get extNoteClose => 'Gizle';

  @override
  String errorExtension(String message) {
    return 'Uzantı çalışmadı: $message';
  }

  @override
  String get extGuideSaved =>
      'Kılavuz kaydedildi. Dosyayı Claude\'a verin ve istediğiniz uzantıyı yazın.';

  @override
  String get extCatalogue => 'Katalog';

  @override
  String get extCatalogueHint =>
      'Başka kişiler yaptı. Koksha dosyayı gerçekten yazarının yayımladığını denetler, ancak kodu kimse incelemedi: istediği izinlere bakın.';

  @override
  String get extCatalogueNone => 'Sunucunuzda uzantı kataloğu yok.';

  @override
  String get extCatalogueEmpty =>
      'Henüz bir şey yok. Kendi uzantınızı dosyadan yükleyip sayfasından yayımlayın.';

  @override
  String get extCatalogueSearch => 'Uzantı ara';

  @override
  String get extPublicEmpty =>
      'Yüklediğiniz başka kişilerin uzantıları burada görünür.';

  @override
  String get extNothingFound => 'Bir şey bulunamadı';

  @override
  String get extInstall => 'Yükle';

  @override
  String get extInstalled => 'Yüklü';

  @override
  String extUpdateTo(String version) {
    return '$version sürümüne güncelle';
  }

  @override
  String get extWithdrawn =>
      'Sunucu yöneticisi zararlı olduğu için geri çekti. Artık çalışmıyor.';

  @override
  String get extPublish => 'Herkes için yayımla';

  @override
  String get extPublishText =>
      'Dosyayı ve adresinizi sunucunuzdaki ve bağlı sunuculardaki kişiler görür. Yeni sürümleri siz ve seçtiğiniz yardımcılar yayımlayabilir.';

  @override
  String get extPublishAs => 'Şu olarak';

  @override
  String get extPublishMine => 'Benim uzantım';

  @override
  String extPublishFor(String name) {
    return '$name için yeni sürüm';
  }

  @override
  String get extPublishDone => 'Yayımlandı';

  @override
  String get extPublishOld =>
      'Bu sürüm ya da daha yenisi zaten yayımlandı. Dosyadaki “version” değerini artırın.';

  @override
  String extPublishRefused(String text) {
    return 'Sunucu kabul etmedi: $text';
  }

  @override
  String get extHelpers => 'Yardımcılar';

  @override
  String extHelpersText(String name) {
    return '“$name” için yeni sürüm yayımlayabilirler. Katalogdan kaldırmayı ve yardımcıları değiştirmeyi yalnızca siz yapabilirsiniz.';
  }

  @override
  String get extHelpersSearch => 'Ad veya adres';

  @override
  String get extUnpublish => 'Katalogdan kaldır';

  @override
  String extUnpublishAsk(String name) {
    return '“$name” katalogdan kaldırılsın mı? Yükleyenlerde kalır.';
  }

  @override
  String get extWithdraw => 'Zararlı olarak geri çek';

  @override
  String extWithdrawAsk(String name) {
    return '“$name” geri çekilsin mi? Bu sunucudaki herkeste kapanır ve burada yeniden yayımlanamaz.';
  }

  @override
  String get cameraFlip => 'Ön veya arka kamera';

  @override
  String get themeGroupCall => 'Arama';

  @override
  String get themeElStage => 'Arama alanı';

  @override
  String get themeElStageTile => 'Katılımcı kutucuğu';

  @override
  String get themeElHeader => 'Sohbet başlığı';

  @override
  String get themeElTitleBar => 'Pencere başlık çubuğu';

  @override
  String get themeElOnTitleBar => 'Başlık çubuğundaki metin';

  @override
  String get themeElBubbleTextMine => 'Kendi mesajlarının metni';

  @override
  String get micMonitor => 'İzleme';

  @override
  String get micListenAlone =>
      'Aramadakiler şu anda seni duymuyor: onlar için mikrofonun kapalı.';

  @override
  String get micMonitorOn =>
      'Kendini duyuyorsun, aramadakiler de seni her zamanki gibi duyuyor.';

  @override
  String get rackModuleIsOff => 'Kapalı';

  @override
  String get lagTitle => 'Yayın gecikmesi';

  @override
  String get lagMine => 'Yayınım';

  @override
  String get lagEncoding => 'Sıkıştırma';

  @override
  String get lagQueue => 'Gönderme beklemesi';

  @override
  String get lagWay => 'Sunucu üzerinden yol';

  @override
  String get lagWayDirect => 'Doğrudan yol';

  @override
  String get lagBuffer => 'Arabellek';

  @override
  String get lagDecoding => 'Açma';

  @override
  String get lagControl => 'Kontrol: elden görüntüye';

  @override
  String get lagInput => 'Komut: ağ';

  @override
  String get lagApps => 'Komut: iki uygulama';

  @override
  String get lagDoing => 'Orada uygulama';

  @override
  String get lagBack => 'Görüntü dönüşü';

  @override
  String get lagInputLost => 'Kaybolan hareketler';

  @override
  String get lagPicture => 'Görüntü';

  @override
  String get lagSize => 'Boyut';

  @override
  String get lagSpeed => 'Hız';

  @override
  String lagMbps(String speed) {
    return '$speed Mbit/sn';
  }

  @override
  String get lagFreezes => 'Donmalar';

  @override
  String get lagUnknown =>
      'Karşı tarafta eski sürüm var: onun kısmı bilinmiyor.';

  @override
  String get peopleHistory => 'Yeni üyelere önceki mesajları göster';

  @override
  String get timelineClosed =>
      'Önceki mesajlar, onlara sahip biri çevrimiçi olduğunda açılacak.';

  @override
  String get msgEarlier => 'Önceki mesaj';

  @override
  String get settingsSectionStream => 'Yayın';

  @override
  String get settingsVideo => 'Kamera ve yayın';

  @override
  String get settingsPersonal => 'Kişiselleştirme';

  @override
  String get settingsGeneral => 'Genel';

  @override
  String get settingsProtection => 'Güvenlik ve gizlilik';

  @override
  String get hotkeysVoice => 'Ses';

  @override
  String get hotkeysDrawing => 'Çizim';

  @override
  String get hotkeysSystem => 'Sistem ve bildirimler';

  @override
  String get hotkeyMic => 'Mikrofon';

  @override
  String get hotkeyDeafen => 'Mikrofon ve kulaklık';

  @override
  String get hotkeyStream => 'Yayını başlat veya bitir';

  @override
  String get hotkeyStreamPicture => 'Yayının görüntüsü';

  @override
  String get hotkeyStreamSound => 'Yayının sesi';

  @override
  String get hotkeyWindow => 'Pencereyi göster veya gizle';

  @override
  String fileSavedSize(String size) {
    return '$size · kaydedildi';
  }

  @override
  String get fileGone => 'Dosya artık orada değil';

  @override
  String get voiceVersion => 'İşleme sürümü';

  @override
  String get voiceNew => 'New';

  @override
  String get settingMicClicks => 'Fare ve klavye tıklamalarını kaldır';

  @override
  String get settingMicClicksDescription =>
      'Sesi tanır ve geri kalan her şeyi kısar. Kelimeler arasında hiçbir şey duyulmaz, konuşurken tıklamalar azalır. Ses biraz daha az doğal gelebilir.';

  @override
  String get settingAutoGain => 'Otomatik kazanç';

  @override
  String get settingAutoGainMemory =>
      'Sesi aynı düzeyde tutar ve her mikrofon için uygun kazancı hatırlar';

  @override
  String get settingNoiseSuppressionDescription =>
      'Arka plan gürültüsünü giderir: fan, klavye, sokak';

  @override
  String get voiceLegacy => 'Legacy';

  @override
  String get voiceLevel => 'Ses işleme';

  @override
  String get voiceLevelNone => 'Yok';

  @override
  String get voiceLevelUsual => 'Standart';

  @override
  String get voiceLevelMost => 'En yüksek';

  @override
  String get voiceLevelNoneNote =>
      'Ses olduğu gibi gider. İyi mikrofonu ve sessiz odası olanlar için.';

  @override
  String get voiceLevelUsualNote =>
      'Gürültüyü giderir ve ses düzeyini dengeler. Ses doğal kalır. Çoğu kişiye uygundur.';

  @override
  String get voiceLevelMostNote =>
      'Gürültüyü daha güçlü giderir ve ses düzeyini daha çok dengeler. Gürültülü oda için.';

  @override
  String get voiceStrengthOff => 'Kapalı';

  @override
  String get voiceStrengthOn => 'Açık';

  @override
  String get voiceStrengthMost => 'En çok';

  @override
  String get voiceVolume => 'Sesin düzeyi';

  @override
  String get voiceVolumeNote => 'Otomatik ses düzeyiyle birlikte çalışır.';

  @override
  String get voiceNoise => 'Gürültü giderme';

  @override
  String get voiceNoiseNote =>
      'Odanın gürültüsünü, fanları ve diğer sesleri giderir. Bilgisayarı en çok yoran budur.';

  @override
  String get voiceEven => 'Sıkıştırma';

  @override
  String get voiceEvenNote =>
      'Yüksek sesli sözcükleri kısar, konuşma daha düzgün duyulur.';

  @override
  String get voiceClicks => 'Klavye ve fare tıklamaları';

  @override
  String get voiceClicksNote => 'Tuş ve tıklama seslerini giderir.';

  @override
  String get voiceWithNoise => 'Gürültü gidermeyle birlikte çalışır.';

  @override
  String get voiceDeclip => 'Patlamayı düzeltme';

  @override
  String get voiceDeclipNote =>
      'Mikrofon çok yüksekse dalganın kesilen tepelerini onarır.';

  @override
  String get voiceGain => 'Otomatik ses düzeyi';

  @override
  String get voiceGainNote =>
      'Her mikrofonla aynı düzeyde duyulursun. Sistemdeki ses düzeyi değişmez.';

  @override
  String get voiceSilence => 'Sözcükler arasında sessizlik';

  @override
  String get voiceSilenceNote => 'Sen susarken arka plandan kalanları keser.';

  @override
  String get voiceReset => 'Eski haline getir';

  @override
  String get voiceListenNote =>
      'Kulaklıkla daha iyi olur. “Kendimi duy” aramadakiler için mikrofonunu kapatır, “İzleme” açık bırakır. Kendini işlenmiş olarak, bu yüzden biraz gecikmeli duyarsın.';

  @override
  String get voiceFormerOpen => 'Aç';

  @override
  String get voiceExtOff => 'Uzantıyı aç, ayarları burada görünür.';

  @override
  String get voiceBroken =>
      'Sinir ağı başlamadı, bu yüzden normal gürültü engelleme çalışıyor. Uygulamayı yeniden yükle.';

  @override
  String get voiceSlow =>
      'Bilgisayar şu anda yetişemiyor, bu yüzden normal gürültü engelleme çalışıyor. Sinir ağı kendiliğinden geri döner.';

  @override
  String get voiceSectionVolume => 'Ses düzeyi';

  @override
  String get phoneNoiseUsual => 'Normal';

  @override
  String get phoneNoiseNetwork => 'Sinir ağı';

  @override
  String get phoneNoiseOffNote => 'Çevrenizdeki her şey duyulur.';

  @override
  String get phoneNoiseUsualNote =>
      'Eskisi gibi: vantilatör gibi sabit gürültüyü giderir.';

  @override
  String get phoneNoiseNetworkNote =>
      'Bilgisayar uygulamasındaki gibi: oda gürültüsünü ve yabancı sesleri giderir. Daha çok pil harcar. Telefon yetişemezse kendiliğinden normale geçer.';

  @override
  String get phoneNoiseSlow =>
      'Telefon yetişemiyor, bu yüzden şimdi normal gürültü engelleme çalışıyor.';

  @override
  String get phoneNoiseBroken =>
      'Sinir ağı başlamadı, bu yüzden şimdi normal gürültü engelleme çalışıyor.';

  @override
  String get devicesTitle => 'Cihazlar';

  @override
  String devicesHint(String address) {
    return '$address hesabının açık olduğu yerler. Tanımadığın bir cihaz varsa orada çıkış yap ve parolayı değiştir.';
  }

  @override
  String get devicesThis => 'bu cihaz';

  @override
  String deviceLastSeen(String when) {
    return 'son çevrimiçi: $when';
  }

  @override
  String get devicesAlone => 'Başka hiçbir yerde açık değil.';

  @override
  String get devicesEndAll => 'Bunun dışında hepsinden çık';

  @override
  String get devicesEndTitle => 'Bu cihazdan çıkılsın mı?';

  @override
  String devicesEndText(String name) {
    return '“$name” cihazında yeniden giriş yapmak gerekecek. Sohbetler sunucuda kalır.';
  }

  @override
  String get devicesEndAllTitle => 'Diğerlerinin hepsinden çıkılsın mı?';

  @override
  String get devicesEndAllText =>
      'Yalnızca bu cihaz kalır. Diğerlerinde yeniden giriş yapmak gerekecek.';

  @override
  String get signInTitle => 'Giriş';

  @override
  String get passwordRowHint =>
      'Değişiklikten sonra diğer cihazlarda yeniden giriş yapmak gerekir.';

  @override
  String get passwordChange => 'Parolayı değiştir';

  @override
  String get passwordSubmit => 'Değiştir';

  @override
  String get passwordCurrent => 'Mevcut parola';

  @override
  String get passwordAgain => 'Yeni parola, bir kez daha';

  @override
  String get passwordDiffers => 'Yeni parolalar eşleşmiyor.';

  @override
  String get passwordChangeNote =>
      'Kurtarma ifadesi çalışmaya devam eder. Diğer cihazlarda yeniden giriş yapmak gerekir.';

  @override
  String get passwordChanged => 'Parola değiştirildi';

  @override
  String get helpTitle => 'Yardım';

  @override
  String get reportTitle => 'Hata veya fikir bildir';

  @override
  String get reportRowHint => 'Son dakikaların günlüğü eklenebilir.';

  @override
  String get reportOpen => 'Bildir';

  @override
  String get reportBug => 'Hata';

  @override
  String get reportIdea => 'Öneri';

  @override
  String get reportWhen => 'Ne zaman oldu';

  @override
  String get reportFiveMinutes => 'Son 5 dakika';

  @override
  String get reportHalfHour => 'Son 30 dakika';

  @override
  String get reportHour => 'Son 1 saat';

  @override
  String get reportWhatBug => 'Ne oldu';

  @override
  String get reportWhatIdea => 'Ne geliştirilsin';

  @override
  String get reportHintBug => 'Ne yapıyordun ve ne ters gitti';

  @override
  String get reportHintIdea => 'Ne eksik ya da kullanışsız';

  @override
  String get reportShow => 'Ne gönderileceğini göster';

  @override
  String get reportHide => 'Günlüğü gizle';

  @override
  String get reportNoteBug =>
      'Açıklama, uygulama ve sistem sürümü ile günlük gönderilir. Günlükte mesaj metni ve parola yoktur, adresler * ile değiştirilir.';

  @override
  String get reportNoteIdea =>
      'Yalnızca açıklama ile uygulama ve sistem sürümü gönderilir, günlük eklenmez.';

  @override
  String get reportNobody =>
      'Bu sunucuda bildirimleri kimse almıyor. Dosyaya kaydedip kendin iletebilirsin.';

  @override
  String get reportSave => 'Dosyaya kaydet';

  @override
  String get reportSend => 'Gönder';

  @override
  String get reportSent => 'Gönderildi, teşekkürler';

  @override
  String get reportSentHint => 'Ayrıntı gerekirse sana özel mesaj yazılacak.';

  @override
  String get reportAgain => 'Bir tane daha';

  @override
  String get reportsTitle => 'Bildirimler';

  @override
  String get reportsReceived => 'Gelen bildirimler';

  @override
  String get reportsReceivedHint =>
      'Bu satırı yalnızca sen görürsün: bu sunucunun bildirimleri sana gelir.';

  @override
  String get reportsOpen => 'Aç';

  @override
  String get reportsAll => 'Tümü';

  @override
  String get reportsBugs => 'Hatalar';

  @override
  String get reportsIdeas => 'Öneriler';

  @override
  String get reportsEmpty => 'Henüz bir şey yok';

  @override
  String get reportsPick => 'Seç';

  @override
  String reportsPickAll(int n) {
    return 'Tümünü seç ($n)';
  }

  @override
  String reportsPicked(int n) {
    return 'Seçilen: $n';
  }

  @override
  String get reportsExportAll => 'Tümünü dışa aktar';

  @override
  String reportsExportPicked(int n) {
    return 'Seçilenleri dışa aktar ($n)';
  }

  @override
  String get reportExport => 'Dışa aktar';

  @override
  String get reportWrite => 'Yaz';

  @override
  String get reportJournal => 'Günlük';

  @override
  String reportJournalFor(int n) {
    return '$n dakikalık günlük';
  }

  @override
  String get reportDelete => 'Sil';

  @override
  String get reportDeleteTitle => 'Bildirim silinsin mi?';

  @override
  String get reportDeleteText =>
      'Yalnızca sende kaybolur, bu kişiyle olan sohbetten de.';

  @override
  String get serversOnVps => 'VPS\'te';

  @override
  String get hostFailed => 'Başlamadı';

  @override
  String hostLineRelay(String domain) {
    return '$domain, internet üzerinden';
  }

  @override
  String hostLineLocal(String domain) {
    return '$domain, yalnızca ağım';
  }

  @override
  String hostPortTaken(String port) {
    return '$port numaralı bağlantı noktasını başka bir program kullanıyor. Koksha boş olanı alabilir.';
  }

  @override
  String get hostTakeFreePort => 'Boş olanı al';

  @override
  String get hostPortHint => 'Boş olanı seç';

  @override
  String errorPortTaken(String port) {
    return '$port numaralı bağlantı noktasını başka bir program kullanıyor. Başka bir sayı girin veya alanı boş bırakın.';
  }

  @override
  String get hostDelete => 'Sil';

  @override
  String get hostDeleteTitle => 'Sunucu silinsin mi?';

  @override
  String hostDeleteText(String name) {
    return '“$name” ve içindeki her şey (hesaplar, mesajlar ve dosyalar) bu bilgisayardan silinecek. Bu geri alınamaz.';
  }

  @override
  String extSwitchOn(String name) {
    return '$name: çalışıyor';
  }

  @override
  String extSwitchPaused(String name) {
    return '$name: duraklatıldı';
  }

  @override
  String get extWorks => 'Çalışıyor';

  @override
  String get extPaused => 'Duraklatıldı';

  @override
  String get extSwitchMore => 'Diğer uzantılar';

  @override
  String get extShowSwitch => 'Anahtarı üstte göster';

  @override
  String get extShowSwitchPhone => 'Anahtarı yan menüde göster';

  @override
  String get extShowSwitchHint => 'Uzantıyı duraklatır ve yeniden başlatır.';

  @override
  String get rackOrder => 'İşlem sırası';

  @override
  String get rackOrderReset => 'Sırayı geri al';

  @override
  String get rackOrderNote =>
      'Solunda noktalar olan modüller sürüklenebilir. Aşırı yük onarımı her zaman ilk, sınırlayıcı her zaman sondur.';

  @override
  String get rackMove => 'Sırayı değiştirmek için sürükleyin';

  @override
  String get rackOwn =>
      'Yalnızca sizin ayarınız çalışıyor. Üstteki 🎚️ kapatılınca olağan işleme geri döner. Ayarınız saklanır.';

  @override
  String get rackCleaning => 'Temizleme ve ses düzeyi';

  @override
  String get rackCleaningNote => 'Gürültü, tıklamalar ve sesin yüksekliği.';

  @override
  String get rackNetwork => 'Sinir ağı';

  @override
  String get rackWayFresh => 'Yeni';

  @override
  String get rackWayFormer => 'Önceki';

  @override
  String get rackClean => 'Güç';

  @override
  String get rackEven => 'Denge';

  @override
  String get rackTwoNoises =>
      'İki gürültü giderme açık: sinir ağı ve örnekle çalışan. Ses boğuk çıkabilir.';

  @override
  String get rackClicksNeedNetwork =>
      'Yeni yöntem sinir ağına ihtiyaç duyar. O olmadan yalnızca önceki çalışır.';

  @override
  String get rackExport => 'Dosyaya kaydet';

  @override
  String get rackImport => 'Dosyadan yükle';

  @override
  String rackImported(String name) {
    return '“$name” ön ayarı yüklendi';
  }

  @override
  String get rackImportBroken => 'Bu bir Koksha mikrofon ön ayarı değil';

  @override
  String get rackIsThere => 'Ayarlar “Ses ve mikrofon” bölümünde.';

  @override
  String get reportMenu => 'Sorun bildir';

  @override
  String get compactMode => 'Kompakt mod';

  @override
  String get compactExit => 'Uygulamayı genişlet';

  @override
  String get callOpen => 'Aramayı aç';

  @override
  String get clipToCorner => 'Köşeye al';

  @override
  String get clipBack => 'Sohbete geri dön';

  @override
  String get clipInCorner => 'Köşede oynuyor';

  @override
  String get voiceStop => 'Durdur ve dinle';

  @override
  String get voiceDelete => 'Kaydı sil';

  @override
  String get personTileCommon => 'Ortak gruplar';

  @override
  String get personTileCommonShort => 'Ortak';

  @override
  String get personTileSound => 'Ses';

  @override
  String get personNoteMine => 'Notum';

  @override
  String personCommonWith(String name) {
    return '$name ile ortak';
  }

  @override
  String get searchScope => 'Nerede ve kimden aransın';

  @override
  String get searchWhere => 'Nerede';

  @override
  String get searchWho => 'Kimden';

  @override
  String get searchInAll => 'Her yerde';

  @override
  String get searchInDirect => 'Özel sohbetler';

  @override
  String get searchInGroups => 'Gruplar';

  @override
  String get searchInServers => 'Sunucular';

  @override
  String get searchInList => 'Sohbetler ve sunucular';

  @override
  String get searchPlaceHint => 'Sohbet veya sunucu';

  @override
  String get searchFromMe => 'Ben';

  @override
  String get reportsAnyState => 'Tümü';

  @override
  String get reportsState => 'Durum';

  @override
  String get reportWaiting => 'Bekliyor';

  @override
  String get reportWorking => 'Sürüyor';

  @override
  String get reportChecking => 'Kontrol ediliyor';

  @override
  String get reportPostponed => 'Ertelendi';

  @override
  String get reportSolved => 'Çözüldü';

  @override
  String get mentionedYou => 'Senden bahsedildi';

  @override
  String get mentionOnline => 'şu anda çevrimiçi olan herkes';

  @override
  String get mentionHere => 'bu kanala erişimi olan herkes';

  @override
  String get mentionEveryone => 'tüm üyeler';

  @override
  String get settingAway => 'Koksha küçültülmüşken';

  @override
  String get awayPopups => 'Açılır bildirimler';

  @override
  String get awayPopupsNote =>
      'Windows bildirimleri kapalı olsa bile Koksha ekranın köşesinde kendisi gösterir';

  @override
  String get awaySystem => 'Windows bildirimleri';

  @override
  String get awaySystemNote => 'Sistem gösterir ve bildirim merkezinde saklar';

  @override
  String get awayShow => 'Göster';

  @override
  String get awayShowNote => 'Sistem bildirimleri';

  @override
  String get awayShowPhoneNote => 'Telefon bildirimleri';

  @override
  String get awayNone => 'Gösterme';

  @override
  String get awayNoneNote =>
      'Ses, okunmamış sayısı ve görev çubuğundaki yanıp sönme kalır';

  @override
  String get awayNonePhoneNote => 'Ses ve okunmamış sayısı kalır';

  @override
  String get settingMentions => 'Bahsetmeler';

  @override
  String get settingMentionsMe => 'Benden bahsedildi';

  @override
  String get settingMentionsMeDescription =>
      'Sohbet sessizde olsa bile bildir.';

  @override
  String get settingMentionsAll => 'Herkese: @online, @here, @everyone';

  @override
  String get settingMentionsAllDescription => 'Herkes birden çağrıldığında.';

  @override
  String get roomMentionsMe => 'Benden bahsetmeler';

  @override
  String get roomMentionsAll => 'Herkesten bahsetmeler';

  @override
  String settingHideConnection(String title) {
    return '“$title” bildirimini gizle';
  }

  @override
  String settingHideConnectionDescription(String channel) {
    return 'Android ayarları açılır: orada “$channel” seçeneğini kapatın. Mesajlar ve aramalar gelmeye devam eder.';
  }

  @override
  String get settingHideConnectionOpen => 'Aç';

  @override
  String get emojiCredit =>
      'Emojiler: Google Noto Emoji, OFL 1.1 ve CC BY 4.0 lisansları';

  @override
  String get extPermDrawings =>
      'Yayınınızdaki çizimleri bu bilgisayardaki diğer programlara göstermek';

  @override
  String get obsOff => 'Uzantı kapalı, bağlantı çalışmıyor.';

  @override
  String get obsLink => 'OBS bağlantısı';

  @override
  String get obsCopy => 'Kopyala';

  @override
  String get obsCopied => 'Kopyalandı';

  @override
  String get obsChange => 'Bağlantıyı değiştir';

  @override
  String get obsLinkHint =>
      'Bağlantı yalnızca bu bilgisayarda çalışır ve kendiliğinden değişmez. İzleyiciler yanlışlıkla gördüyse değiştirin.';

  @override
  String get obsBusy =>
      'Bu bağlantının adresini başka bir program kullanıyor. Bağlantıyı değiştirip yenisini OBS\'ye yapıştırın.';

  @override
  String get obsHow => 'Nasıl bağlanır';

  @override
  String get obsStep1 => 'OBS\'de bir “Tarayıcı” kaynağı ekleyin.';

  @override
  String get obsStep2 => 'Bağlantıyı yapıştırın, boyutu yayınla aynı yapın.';

  @override
  String get obsStep3 => 'Kaynağı ekran yakalamanın üstüne koyun.';

  @override
  String get obsConnected => 'OBS bağlı';

  @override
  String get obsWaiting => 'OBS henüz bağlı değil';
}
