// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'l10n.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class L10nDe extends L10n {
  L10nDe([String locale = 'de']) : super(locale);

  @override
  String get appName => 'Koksha';

  @override
  String get navChats => 'Chats';

  @override
  String get navContacts => 'Kontakte';

  @override
  String get navSettings => 'Einstellungen';

  @override
  String get navShowcase => 'Komponentenübersicht';

  @override
  String get fieldShowPassword => 'Passwort anzeigen oder verbergen';

  @override
  String get fieldClear => 'Leeren';

  @override
  String get back => 'Zurück';

  @override
  String get close => 'Schließen';

  @override
  String get chatsTitle => 'Chats';

  @override
  String get chatsEmpty =>
      'Noch keine Chats. Finde jemanden in den Kontakten und schreib ihm, oder erstelle eine Gruppe.';

  @override
  String get chatPick => 'Wähle links einen Chat';

  @override
  String get chatSaved => 'Gespeichertes';

  @override
  String get chatSavedHint => 'Notizen und Dateien für dich';

  @override
  String get chatUntitled => 'Ohne Namen';

  @override
  String get chatEmpty => 'Keine Nachrichten';

  @override
  String get linkOffline =>
      'Keine Verbindung zum Server. Nachrichten werden gesendet, sobald sie wieder da ist';

  @override
  String get linkConnecting => 'Verbinden…';

  @override
  String get timelineEmpty =>
      'Noch keine Nachrichten. Alles, was du schreibst, wird auf diesem Gerät verschlüsselt.';

  @override
  String get timelineError => 'Nachrichten konnten nicht geladen werden';

  @override
  String membersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Mitglieder',
      one: '$count Mitglied',
    );
    return '$_temp0';
  }

  @override
  String get typingDm => 'schreibt…';

  @override
  String typingOne(String name) {
    return '$name schreibt…';
  }

  @override
  String typingMany(int count) {
    return '$count Personen schreiben…';
  }

  @override
  String get msgWaiting => 'Warten auf den Schlüssel…';

  @override
  String get msgUndecryptable =>
      'Die Nachricht konnte nicht entschlüsselt werden';

  @override
  String get msgRedacted => 'Nachricht gelöscht';

  @override
  String get msgMemberChange => 'Mitglieder geändert';

  @override
  String get msgRoomRenamed => 'Gruppe umbenannt';

  @override
  String get msgUnsupported => 'Nicht unterstütztes Ereignis';

  @override
  String get msgFile => 'Datei';

  @override
  String get msgEdited => 'bearbeitet';

  @override
  String get msgFailed => 'nicht gesendet';

  @override
  String get roomPin => 'Anheften';

  @override
  String get roomUnpin => 'Lösen';

  @override
  String get roomMute => 'Stummschalten';

  @override
  String get roomMuteHour => 'Für eine Stunde';

  @override
  String get roomMute8h => 'Für 8 Stunden';

  @override
  String get roomMuteDay => 'Für einen Tag';

  @override
  String get roomMuteForever => 'Für immer';

  @override
  String get roomUnmute => 'Benachrichtigungen einschalten';

  @override
  String get roomMarkUnread => 'Als ungelesen markieren';

  @override
  String get roomMarkRead => 'Als gelesen markieren';

  @override
  String get personAliasNote => 'Spitzname und Notiz';

  @override
  String get personAlias => 'Spitzname (nur du siehst ihn)';

  @override
  String get personNote => 'Notiz (nur du siehst sie)';

  @override
  String get msgReply => 'Antworten';

  @override
  String get msgReplyQuote => 'Mit Zitat antworten';

  @override
  String get msgForward => 'Weiterleiten';

  @override
  String get msgSelect => 'Auswählen';

  @override
  String msgForwardedFrom(String name) {
    return 'Weitergeleitet von $name';
  }

  @override
  String get msgForwardTitle => 'Weiterleiten an…';

  @override
  String get msgForwarded => 'Weitergeleitet';

  @override
  String msgSelectedCount(int count) {
    return 'Ausgewählt: $count';
  }

  @override
  String get msgDeleteSelected => 'Ausgewählte Nachrichten löschen?';

  @override
  String get msgCopied => 'Kopiert';

  @override
  String get fmtBold => 'Fett';

  @override
  String get fmtItalic => 'Kursiv';

  @override
  String get fmtUnderline => 'Unterstrichen';

  @override
  String get fmtStrike => 'Durchgestrichen';

  @override
  String get fmtCode => 'Code';

  @override
  String get fmtSpoiler => 'Spoiler';

  @override
  String get msgEdit => 'Bearbeiten';

  @override
  String get msgCopy => 'Kopieren';

  @override
  String get msgCopySelected => 'Auswahl kopieren';

  @override
  String get msgDelete => 'Löschen';

  @override
  String get msgDeleteForMe => 'Für mich löschen';

  @override
  String get msgDeleteForAll => 'Für alle löschen';

  @override
  String get msgRetry => 'Erneut senden';

  @override
  String get msgDiscard => 'Entwurf löschen';

  @override
  String memberJoined(String name) {
    return '$name ist der Gruppe beigetreten';
  }

  @override
  String memberInvited(String name) {
    return '$name wurde eingeladen';
  }

  @override
  String memberLeft(String name) {
    return '$name hat die Gruppe verlassen';
  }

  @override
  String memberKicked(String name) {
    return '$name wurde aus der Gruppe entfernt';
  }

  @override
  String roomRenamedTo(String who, String name) {
    return '$who hat die Gruppe in „$name“ umbenannt';
  }

  @override
  String get composerHint => 'Nachricht';

  @override
  String get composerSend => 'Senden';

  @override
  String get composerAttach => 'Datei anhängen';

  @override
  String get composerEditing => 'Nachricht wird bearbeitet';

  @override
  String composerReplyTo(String name, String text) {
    return 'Antwort an $name: $text';
  }

  @override
  String get fileSave => 'Speichern';

  @override
  String fileSaved(String path) {
    return 'Gespeichert: $path';
  }

  @override
  String get fileUnavailable => 'Datei nicht verfügbar';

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
  String get groupNew => 'Neue Gruppe';

  @override
  String get groupName => 'Name';

  @override
  String get groupPick => 'Wen hinzufügen:';

  @override
  String get groupNoContacts =>
      'Noch keine Kontakte. Du kannst Mitglieder später hinzufügen.';

  @override
  String get groupCreate => 'Erstellen';

  @override
  String get groupCantAdd =>
      'Du kannst nur Personen aus deinen Kontakten hinzufügen';

  @override
  String get groupLeave => 'Gruppe verlassen';

  @override
  String get membersTitle => 'Mitglieder';

  @override
  String get membersAdd => 'Hinzufügen';

  @override
  String membersYou(String name) {
    return '$name (du)';
  }

  @override
  String get roleOwner => 'Besitzer';

  @override
  String get roleAdmin => 'Admin';

  @override
  String get contactsTitle => 'Kontakte';

  @override
  String get contactsSearchHint => 'Name oder Name@Server';

  @override
  String get contactsNotFound => 'Niemand gefunden';

  @override
  String get contactsAdd => 'Kontakt hinzufügen';

  @override
  String get contactsWrite => 'Schreiben';

  @override
  String get contactsRequestSent => 'Anfrage gesendet';

  @override
  String get contactsIncoming => 'Möchten dich hinzufügen';

  @override
  String get contactsAccept => 'Annehmen';

  @override
  String get contactsDecline => 'Ablehnen';

  @override
  String get contactsList => 'Kontakte';

  @override
  String get contactsEmpty =>
      'Noch niemand hier. Finde jemanden über Name oder Adresse und sende eine Anfrage.';

  @override
  String get contactsOutgoing => 'Deine Anfragen';

  @override
  String get contactsCancelRequest => 'Zurückziehen';

  @override
  String get contactsBlocked => 'Blockiert';

  @override
  String get contactsUnblock => 'Blockierung aufheben';

  @override
  String get contactsRemove => 'Aus Kontakten entfernen';

  @override
  String get contactsBlock => 'Blockieren';

  @override
  String get contactsMore => 'Mehr';

  @override
  String get contactsForbidden => 'Diese Aktion ist nicht verfügbar';

  @override
  String get contactsNeedAccept =>
      'Du kannst schreiben, sobald deine Anfrage angenommen wurde';

  @override
  String get authRegister => 'Registrieren';

  @override
  String get authLogin => 'Anmelden';

  @override
  String get authCancel => 'Abbrechen';

  @override
  String get authServer => 'Server';

  @override
  String get authServerHint => 'example.org';

  @override
  String get authServerOrLinkHint => 'example.org oder ein Einladungslink';

  @override
  String get authServerApply => 'Fertig';

  @override
  String get authServerSearching => 'Server wird gesucht…';

  @override
  String authServerLine(String domain) {
    return 'Server: $domain';
  }

  @override
  String get authServerChange => 'Anderer Server';

  @override
  String get authUsername => 'Name';

  @override
  String get authUsernameHint =>
      'Lateinische Buchstaben, Ziffern, Punkt, _ und -';

  @override
  String authAddressPreview(String address) {
    return 'Deine Adresse: $address';
  }

  @override
  String get authInvite => 'Einladungscode';

  @override
  String get authInviteHint => 'Du bekommst ihn vom Besitzer des Servers';

  @override
  String get authPassword => 'Passwort';

  @override
  String get authPasswordWarning =>
      'Das Passwort verschlüsselt deinen Schlüssel und verlässt dieses Gerät nie. Es kann nicht wiederhergestellt werden, also merke es dir gut.';

  @override
  String get authCreate => 'Konto erstellen';

  @override
  String get authNameTaken => 'Dieser Name ist vergeben';

  @override
  String get authInviteWrong =>
      'Der Einladungscode ist falsch oder schon benutzt';

  @override
  String get authBadInput => 'Prüfe Name und Passwort';

  @override
  String get authLoginField => 'Name oder Adresse';

  @override
  String authLoginHint(String server) {
    return 'Name oder Name@$server';
  }

  @override
  String get authWrongPassword => 'Name oder Passwort falsch';

  @override
  String get accountsTitle => 'Konten';

  @override
  String accountsCurrent(String address) {
    return '$address · aktuell';
  }

  @override
  String get accountsSwitch => 'Wechseln';

  @override
  String get accountsLogout => 'Abmelden';

  @override
  String get accountsAdd => 'Konto hinzufügen';

  @override
  String get errorInvalidUrl => 'Das sieht nicht wie eine Serveradresse aus';

  @override
  String get errorNetwork =>
      'Der Server antwortet nicht. Prüfe die Adresse und deine Internetverbindung';

  @override
  String get errorNotKoksha =>
      'Unter dieser Adresse gibt es keinen Koksha-Server';

  @override
  String errorApi(String code) {
    return 'Der Server hat einen Fehler gemeldet: $code';
  }

  @override
  String get errorInvalidAddress =>
      'Ungültiger Name. Verwende lateinische Buchstaben, Ziffern, Punkt, _ und -';

  @override
  String get errorCrypto =>
      'Der Kontoschlüssel konnte nicht entschlüsselt werden';

  @override
  String get errorRegistrationClosed =>
      'Die Registrierung auf diesem Server ist geschlossen';

  @override
  String get errorNoServer =>
      'Kein Server antwortet. Prüfe deine Internetverbindung';

  @override
  String get errorIncompatible =>
      'Die Serverversion passt nicht zu dieser Version der App';

  @override
  String get errorRateLimited => 'Zu viele Versuche. Warte ein wenig';

  @override
  String get errorUnavailable =>
      'Der andere Server antwortet gerade nicht. Versuche es später noch einmal';

  @override
  String get errorUnauthorized =>
      'Die Sitzung ist nicht mehr gültig, melde dich neu an';

  @override
  String get errorGone => 'Dieses Konto ist auf einen anderen Server umgezogen';

  @override
  String errorMovedTo(String address) {
    return 'Dieses Konto ist umgezogen. Neue Adresse: $address';
  }

  @override
  String get errorStorage =>
      'Die Daten auf diesem Gerät konnten nicht geöffnet werden';

  @override
  String get errorIo =>
      'Die Datei konnte nicht gelesen oder geschrieben werden';

  @override
  String get errorSshAuth =>
      'Der VPS hat Login, Passwort oder Schlüssel abgelehnt. Nötig ist root oder ein Benutzer mit sudo';

  @override
  String get errorHostKeyChanged =>
      'Der Schlüssel des VPS hat sich seit der letzten Anmeldung geändert. Wenn du das System nicht neu installiert hast, brich hier ab: Jemand könnte sich als er ausgeben';

  @override
  String errorInstall(String details) {
    return 'Die Installation wurde abgebrochen: $details';
  }

  @override
  String get errorUnknown => 'Unbekannter Fehler';

  @override
  String get settingsTitle => 'Einstellungen';

  @override
  String get settingsSectionAppearance => 'Darstellung';

  @override
  String get settingTheme => 'Design';

  @override
  String get settingThemeDescription => 'Farben der ganzen App';

  @override
  String get themeDark => 'Dunkel';

  @override
  String get themeGray => 'Grau';

  @override
  String get themeNight => 'Nacht';

  @override
  String get themeLight => 'Hell';

  @override
  String get showcaseTitle => 'Komponentenübersicht';

  @override
  String get showcaseIntro =>
      'Alle Elemente der Oberfläche in allen Designs. Ein neues Element erscheint zuerst hier.';

  @override
  String get showcaseSample => 'Beispieltext';

  @override
  String get showcasePrimary => 'Primär';

  @override
  String get showcaseSecondary => 'Sekundär';

  @override
  String get showcaseDanger => 'Gefahr';

  @override
  String get showcaseGhost => 'Transparent';

  @override
  String get showcaseBusy => 'Lädt';

  @override
  String get showcaseDisabled => 'Deaktiviert';

  @override
  String get showcaseFieldError => 'Fehlertext';

  @override
  String get settingsSectionNotifications => 'Benachrichtigungen';

  @override
  String get settingsSectionDesktop => 'App';

  @override
  String get settingNotifyHide => 'In Mitteilungen verbergen';

  @override
  String get settingNotifyHideDescription =>
      'Verborgenes wird zu Punkten. Zum Lesen die Maus auf die Mitteilung bewegen.';

  @override
  String get settingNotifyHideSystem =>
      'Das System zeigt Mitteilungen ohne das Verborgene: „Neue Nachricht“ statt des Textes und Koksha statt des Namens.';

  @override
  String get notifyHideNothing => 'Nichts';

  @override
  String get notifyHideText => 'Nachricht';

  @override
  String get notifyHideAll => 'Alles';

  @override
  String get settingNotifyHideFromViewers => 'Vor Zuschauern verbergen';

  @override
  String get settingNotifyHideFromViewersDescription =>
      'Du liest Mitteilungen wie gewohnt, Zuschauer sehen nur Punkte.';

  @override
  String get settingNotifyHideFromViewersSystem =>
      'Während du den Bildschirm teilst, steht in Mitteilungen nur „Neue Nachricht“.';

  @override
  String get notificationPicture => 'Foto';

  @override
  String get settingCloseToTray => 'In den Infobereich schließen';

  @override
  String get settingCloseToTrayDescription =>
      'Die Schließen-Taste blendet das Fenster aus, die App bleibt im Infobereich';

  @override
  String get settingAutostart => 'Mit dem System starten';

  @override
  String get settingAutostartDescription =>
      'Die App startet ausgeblendet im Infobereich';

  @override
  String get settingScreenAwake => 'Bildschirm im Anruf nicht ausschalten';

  @override
  String get settingScreenAwakeDescription =>
      'Computer und Handy schlafen nicht ein, solange du im Anruf bist.';

  @override
  String get profileTitle => 'Profil';

  @override
  String get profileSave => 'Speichern';

  @override
  String get profileDiscoverable => 'Über den Namen auffindbar';

  @override
  String get profileDiscoverableDescription =>
      'Personen auf diesem und anderen Servern finden dich in der Suche. Über deine volle Adresse bist du immer erreichbar';

  @override
  String get notificationNewMessage => 'Neue Nachricht';

  @override
  String get trayOpen => 'Öffnen';

  @override
  String get trayQuit => 'Beenden';

  @override
  String get notificationChannel => 'Nachrichten';

  @override
  String get callStart => 'Anrufen';

  @override
  String get callJoin => 'Am Anruf teilnehmen';

  @override
  String get callIncoming => 'Eingehender Anruf';

  @override
  String callIncomingGroup(String name) {
    return '$name ruft an';
  }

  @override
  String get callAccept => 'Annehmen';

  @override
  String get callDecline => 'Ablehnen';

  @override
  String get callHangUp => 'Auflegen';

  @override
  String get callMicOn => 'Mikrofon einschalten';

  @override
  String get callMicOff => 'Mikrofon ausschalten';

  @override
  String get callCameraOn => 'Kamera einschalten';

  @override
  String get callCameraOff => 'Kamera ausschalten';

  @override
  String get callConnecting => 'Verbinden…';

  @override
  String get callWaitingKey => 'Schlüssel wird abgerufen…';

  @override
  String get callWaiting => 'Warten auf Antwort';

  @override
  String get callEncrypted => 'Der Anruf ist verschlüsselt';

  @override
  String get callYou => 'Du';

  @override
  String callDeclinedBy(String name) {
    return '$name kann nicht antworten';
  }

  @override
  String get settingsSectionCalls => 'Stimme und Mikrofon';

  @override
  String get settingsSectionSounds => 'Töne';

  @override
  String get soundThemeTitle => 'Tonschema';

  @override
  String get soundThemeHint =>
      'Das Schema ändert alle Töne außer deinen eigenen Dateien. Unten lässt sich jeder einzeln wählen.';

  @override
  String get soundThemeCalm => 'Ruhig';

  @override
  String get soundThemeNewYear => 'Neujahr';

  @override
  String get soundThemeAlien => 'Außerirdisch';

  @override
  String get soundThemeRetro => '8 Bit';

  @override
  String get soundThemeDrops => 'Tropfen und Vögel';

  @override
  String get soundThemePiano => 'Klavier';

  @override
  String get soundVolume => 'Lautstärke der App-Töne';

  @override
  String get soundMessage => 'Neue Nachricht';

  @override
  String get soundRing => 'Eingehender Anruf';

  @override
  String get soundRingback => 'Warten auf Antwort';

  @override
  String get soundJoin => 'Jemand ist dem Anruf beigetreten';

  @override
  String get soundLeave => 'Jemand hat den Anruf verlassen';

  @override
  String get soundStreamStart => 'Jemand hat einen Stream gestartet';

  @override
  String get soundStreamStop => 'Ein Stream ist zu Ende';

  @override
  String get soundViewerJoin => 'Jemand sieht einem Stream zu';

  @override
  String get soundViewerLeave => 'Jemand hat einen Stream verlassen';

  @override
  String get soundSwitchOn => 'Mikrofon oder Ton an';

  @override
  String get soundSwitchOff => 'Mikrofon oder Ton aus';

  @override
  String get soundUpdate => 'Update ist bereit';

  @override
  String get soundAsTheme => 'Wie im Schema';

  @override
  String get soundNone => 'Kein Ton';

  @override
  String get soundPickFile => 'Datei auswählen…';

  @override
  String get soundListen => 'Anhören';

  @override
  String get soundTooLarge =>
      'Die Datei ist zu groß, möglich sind bis zu 10 MB';

  @override
  String get settingNoiseSuppression => 'Rauschunterdrückung';

  @override
  String get settingMicDenoise => 'Aufgenommenes Rauschen entfernen';

  @override
  String get settingMicDenoiseDescription =>
      'Nehmen Sie das ständige Geräusch des Raums (Lüfter, Brummen) einmal auf, und es wird aus der Stimme herausgerechnet. Braucht kein neuronales Netz und belastet den Computer kaum.';

  @override
  String get micNoiseRecord => 'Rauschen aufnehmen';

  @override
  String get micNoiseRecordAgain => 'Rauschen neu aufnehmen';

  @override
  String get micNoiseRecording =>
      'Aufnahme läuft, bitte 4 Sekunden still sein…';

  @override
  String get micNoiseFailed =>
      'Es war nichts zu hören. Prüfe, ob das richtige Mikrofon gewählt ist, und versuche es erneut.';

  @override
  String get micNoiseReady =>
      'Das Rauschen dieses Mikrofons ist aufgenommen. Nimm es neu auf, wenn sich das Rauschen oder die Mikrofonlautstärke geändert hat.';

  @override
  String get micNoiseMissing =>
      'Für dieses Mikrofon ist noch kein Rauschen aufgenommen. Drücke die Taste und sei 4 Sekunden still.';

  @override
  String get micCalTitle => 'Mikrofonkalibrierung';

  @override
  String get micCalOpen => 'Mikrofon kalibrieren';

  @override
  String get micCalNote =>
      'Nimmt das Raumgeräusch auf und passt die Lautstärke an deine normale Stimme, dein Flüstern und dein Rufen an.';

  @override
  String micCalResult(String name, String level, String gain) {
    return '$name: $level, automatische Verstärkung $gain';
  }

  @override
  String micCalResultOff(String name, String level) {
    return '$name: $level';
  }

  @override
  String get micCalInCall => 'Während eines Anrufs nicht verfügbar.';

  @override
  String get micCalIntro =>
      'Die App lernt, wie dein Mikrofon klingt: Sie nimmt das Raumgeräusch auf, danach liest du einen kurzen Text mit normaler Stimme, flüsternd und laut. Das dauert etwa eine Minute. Du kannst es jederzeit unter „Sprache und Mikrofon“ wiederholen.';

  @override
  String get micCalStart => 'Starten';

  @override
  String get micCalLater => 'Nicht jetzt';

  @override
  String micCalStep(int step, int total) {
    return 'Schritt $step von $total';
  }

  @override
  String get micCalQuiet => 'Stille';

  @override
  String get micCalQuietText =>
      'Sei 4 Sekunden still: Das Geräusch des Raums wird aufgenommen. In den Mikrofoneinstellungen kannst du es später aus der Stimme entfernen.';

  @override
  String get micCalNormal => 'Normale Stimme';

  @override
  String get micCalNormalText =>
      'Drücke „Aufnehmen“ und lies den Text so, wie du sonst mit Freunden sprichst.';

  @override
  String get micCalReadNormal =>
      'An diesem Morgen war es still in der Stadt. Die Läden öffneten gerade, und der Duft von frischem Brot zog durch die Straße. Ich nahm meinen Kaffee, setzte mich ans Fenster und dachte: Ein guter Tag beginnt mit einem guten Gespräch.';

  @override
  String get micCalWhisper => 'Flüstern';

  @override
  String get micCalWhisperText =>
      'Lies das jetzt flüsternd, als würde nebenan jemand schlafen.';

  @override
  String get micCalReadWhisper =>
      'Leise bitte, die Kinder schlafen schon. Lass uns flüstern und das Licht im Flur ausmachen.';

  @override
  String get micCalShout => 'Rufen';

  @override
  String get micCalShoutText =>
      'Sag das laut, wie mitten in einem spannenden Spiel.';

  @override
  String get micCalReadShout =>
      'Komm schnell her! Wir haben gewonnen! Ich fasse es nicht, wir haben wirklich gewonnen!';

  @override
  String get micCalDone => 'Fertig';

  @override
  String get micCalDoneText =>
      'Das Mikrofon ist eingestellt, die automatische Verstärkung ist an. Hör dich selbst an, am besten mit Kopfhörern.';

  @override
  String get micCalFinish => 'Fertigstellen';

  @override
  String get micCalSkip => 'Schritt überspringen';

  @override
  String get micCalRecord => 'Aufnehmen';

  @override
  String get micCalAgain => 'Noch einmal';

  @override
  String get micCalListening => 'Ich höre zu…';

  @override
  String get micCalNothing =>
      'Es war keine Stimme zu hören. Sprich näher am Mikrofon oder prüfe, ob das richtige gewählt ist.';

  @override
  String get micCalTooLoud =>
      'Das war fast so laut wie deine normale Stimme. Flüstere leiser.';

  @override
  String get micCalTooQuiet =>
      'Das war fast so leise wie deine normale Stimme. Versuche es lauter.';

  @override
  String get settingEchoCancellation => 'Echounterdrückung';

  @override
  String get settingEchoCancellationDescription =>
      'Nötig, wenn man die anderen über Lautsprecher hört';

  @override
  String get settingEchoCancellationPhone =>
      'Nötig, wenn die anderen aus dem Lautsprecher zu hören sind';

  @override
  String get settingHighPass => 'Tiefenunterdrückung';

  @override
  String get settingHighPassDescription =>
      'Entfernt tiefes Brummen und Klopfen am Tisch';

  @override
  String get callScreenShare => 'Bildschirm teilen';

  @override
  String get callScreenStop => 'Teilen beenden';

  @override
  String get callScreenPick => 'Was teilen';

  @override
  String get callScreenScreens => 'Bildschirme';

  @override
  String get callScreenWindows => 'Fenster';

  @override
  String get callScreenNone => 'Nichts zum Teilen';

  @override
  String get callScreenMinimized => 'Minimiert';

  @override
  String get callScreenWillOpen =>
      'Das Fenster wird geöffnet, wenn die Übertragung beginnt.';

  @override
  String get callScreenStart => 'Teilen';

  @override
  String get commonCancel => 'Abbrechen';

  @override
  String callScreenOf(String name) {
    return 'Stream ($name)';
  }

  @override
  String get callViewers => 'Zuschauer';

  @override
  String zoomReset(int percent) {
    return '$percent % · Zurücksetzen';
  }

  @override
  String get navServers => 'Koksha hosten';

  @override
  String get authOwnServer => 'Eigenen Server einrichten';

  @override
  String get serversTitle => 'Eigener Server';

  @override
  String get serversIntro =>
      'Dein eigener Server läuft auf jedem VPS mit Debian oder Ubuntu. Du brauchst seine Adresse, den Benutzer und ein Passwort oder einen SSH-Schlüssel. Passwort und Schlüssel werden nie gespeichert, die App fragt vor einem Update oder einer Sicherung erneut danach.';

  @override
  String get serversInstall => 'Auf eigenem Server installieren';

  @override
  String get serversRegister => 'Darauf registrieren';

  @override
  String get serversUpdate => 'Aktualisieren';

  @override
  String get serversStatus => 'Prüfen';

  @override
  String get serversBackup => 'Sichern';

  @override
  String get serversCopyInvite => 'Code kopieren';

  @override
  String get serversInviteCopied => 'Code kopiert';

  @override
  String get serversRemove => 'Aus der Liste entfernen';

  @override
  String get serversRemoveText =>
      'Der Server läuft auf dem VPS weiter, die App vergisst ihn nur.';

  @override
  String get serversMore => 'Mehr';

  @override
  String get serversHost => 'VPS-Adresse';

  @override
  String get serversHostHint => 'IP oder Domain';

  @override
  String get serversPort => 'SSH-Port';

  @override
  String get serversUser => 'Benutzer';

  @override
  String get serversAuthPassword => 'Passwort';

  @override
  String get serversAuthKey => 'SSH-Schlüssel';

  @override
  String get serversPassword => 'Passwort';

  @override
  String get serversSecretHelper =>
      'Wird nicht gespeichert, nur für diese Aufgabe nötig';

  @override
  String get serversKey => 'Privater Schlüssel';

  @override
  String get serversKeyHint =>
      'Inhalt der Schlüsseldatei, zum Beispiel id_ed25519';

  @override
  String get serversKeyPick => 'Aus Datei laden';

  @override
  String get serversKeyPassphrase => 'Passwort des Schlüssels, falls vorhanden';

  @override
  String get serversNeedHost => 'Gib die VPS-Adresse ein';

  @override
  String get serversNeedUser => 'Gib den Benutzer ein';

  @override
  String get serversNeedPassword => 'Gib das Passwort ein';

  @override
  String get serversNeedKey => 'Füge den Schlüssel ein';

  @override
  String get serversNeedDomain => 'Gib die Domain ein';

  @override
  String get serversBadPort => 'Der Port ist eine Zahl von 1 bis 65535';

  @override
  String get serversContinue => 'Weiter';

  @override
  String get serversNext => 'Weiter';

  @override
  String get serversBack => 'Zurück';

  @override
  String get serversClose => 'Schließen';

  @override
  String get serversHide => 'Ausblenden';

  @override
  String get serversHideHint =>
      'Die Installation läuft weiter, du kannst sie unter „Eigener Server“ verfolgen.';

  @override
  String get serversConfirmKeyTitle => 'Prüfe den Serverschlüssel';

  @override
  String get serversConfirmKeyText =>
      'Das ist der Fingerabdruck des VPS-Schlüssels. Du kannst ihn im Hosting-Panel oder mit ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub auf dem VPS vergleichen. Die App merkt ihn sich und warnt dich, wenn er sich ändert.';

  @override
  String get serversConfirmKey => 'Der Schlüssel stimmt';

  @override
  String get serversDetailSimple => 'Einfach';

  @override
  String get serversDetailAdvanced => 'Erweitert';

  @override
  String get serversDomain => 'Domain';

  @override
  String get serversDomainHelper =>
      'Für eine IP-Adresse wird eine kostenlose sslip.io-Domain eingetragen. Deine eigene Domain muss auf diesen VPS zeigen.';

  @override
  String get serversAutoUpdate => 'Automatische Updates';

  @override
  String get serversAutoUpdateDescription =>
      'Sucht jede Nacht nach einer neuen Version und kehrt zur vorherigen zurück, wenn sie nicht startet';

  @override
  String get serversVoice => 'Anrufe';

  @override
  String get serversVoiceDescription =>
      'Installiert LiveKit für Sprache und Video auf derselben Domain';

  @override
  String get serversGeneral => 'Installation';

  @override
  String get serversName => 'Servername';

  @override
  String get serversRegistration => 'Registrierung';

  @override
  String get serversRegInvite => 'Mit Code';

  @override
  String get serversRegOpen => 'Offen';

  @override
  String get serversRegClosed => 'Geschlossen';

  @override
  String get serversRunMode => 'Ausführung';

  @override
  String get serversRunDocker => 'Docker';

  @override
  String get serversRunSystemd => 'Ohne Docker';

  @override
  String get serversCaddy => 'Eigener Webserver mit HTTPS';

  @override
  String get serversCaddyDescription =>
      'Caddy mit einem Zertifikat von Let\'s Encrypt. Schalte es aus, wenn auf dem VPS schon ein Webserver läuft: Der Server lauscht dann auf dem Port unten.';

  @override
  String get serversAppPort => 'Serverport';

  @override
  String get serversMemLimit => 'Speicherlimit';

  @override
  String get serversImage => 'Eigenes Docker-Image';

  @override
  String get serversBinaryUrl => 'Link zum Serverprogramm';

  @override
  String get serversBinaryUrlHelper =>
      'Die Datei koksha-server für Linux. Leer: die neueste Version';

  @override
  String get serversSettings => 'Servereinstellungen';

  @override
  String get serversSettingsHelper =>
      'Ein leeres Feld bedeutet den Standardwert.';

  @override
  String get serversStart => 'Installieren';

  @override
  String get serversRunning => 'Auf dem Server läuft bereits eine Aufgabe';

  @override
  String get serversStepCheck => 'VPS wird geprüft';

  @override
  String get serversStepDeps => 'Docker und Abhängigkeiten werden installiert';

  @override
  String get serversStepFiles => 'Einstellungen und Dateien';

  @override
  String get serversStepBinary => 'Server wird heruntergeladen';

  @override
  String get serversStepStart => 'Start';

  @override
  String get serversStepWait => 'Warten auf die Antwort des Servers';

  @override
  String get serversStepBackup => 'Sicherung';

  @override
  String get serversStepDone => 'Fertig';

  @override
  String get serversJobInstall => 'Installation';

  @override
  String get serversJobUpdate => 'Update';

  @override
  String get serversJobStatus => 'Prüfung';

  @override
  String get serversJobBackup => 'Sicherung';

  @override
  String get serversJobFailed => 'Die Aufgabe wurde abgebrochen';

  @override
  String get serversCallsOn => 'Anrufe sind eingeschaltet';

  @override
  String get serversCallsOff => 'Anrufe sind ausgeschaltet';

  @override
  String get serversLogShow => 'Protokoll anzeigen';

  @override
  String get serversLogHide => 'Protokoll ausblenden';

  @override
  String serversLoginTitle(String target) {
    return 'Anmeldung bei $target';
  }

  @override
  String serversRemoveTitle(String domain) {
    return '$domain entfernen?';
  }

  @override
  String serversInstalled(String url) {
    return 'Der Server läuft: $url';
  }

  @override
  String serversInvite(String code) {
    return 'Code für das erste Konto: $code';
  }

  @override
  String serversBackupSaved(String path) {
    return 'Sicherung gespeichert: $path';
  }

  @override
  String serversLine(String url, String login) {
    return '$url · Benutzer $login';
  }

  @override
  String get authBack => 'Zurück';

  @override
  String get authForgot => 'Passwort vergessen?';

  @override
  String get authRestore =>
      'Heimatserver verschwunden? Auf dem Reserveserver wiederherstellen';

  @override
  String get authNewPassword => 'Neues Passwort';

  @override
  String get recoverTitle => 'Neues Passwort mit der Phrase';

  @override
  String get recoverHelp =>
      'Gib die Kontoadresse und die Wiederherstellungsphrase aus 12 Wörtern ein. Andere Geräte werden abgemeldet.';

  @override
  String get recoverSubmit => 'Passwort ändern und anmelden';

  @override
  String get recoverWrongPhrase => 'Die Phrase passt nicht zu diesem Konto';

  @override
  String get restoreTitle => 'Auf dem Reserveserver wiederherstellen';

  @override
  String get restoreHelp =>
      'Wenn dein Server nicht mehr funktioniert, lässt sich das Konto auf dem Reserveserver zurückholen. Deine Kontakte erhalten die neue Adresse.';

  @override
  String get restoreServer => 'Reserveserver';

  @override
  String get restoreOldAddress => 'Bisherige Adresse';

  @override
  String get restoreOldAddressHint => 'name@alter.server';

  @override
  String get restoreByPassword => 'Altes Passwort';

  @override
  String get restoreByPhrase => 'Phrase';

  @override
  String get restoreOldPassword => 'Passwort des alten Kontos';

  @override
  String get restoreNameHelp =>
      'Name auf dem Reserveserver, darf gleich bleiben';

  @override
  String get restoreSubmit => 'Wiederherstellen';

  @override
  String get restoreWrongSecret => 'Passwort oder Phrase passt nicht';

  @override
  String get restoreNoCopy => 'Dieser Server hat keine Kopie dieses Kontos';

  @override
  String get securityTitle => 'Sicherheit';

  @override
  String get securityContinue => 'Weiter';

  @override
  String get securityWrongPassword => 'Falsches Passwort';

  @override
  String get recoveryTitle => 'Wiederherstellungsphrase';

  @override
  String get recoveryOn => 'Ein: Damit kannst du ein neues Passwort festlegen';

  @override
  String get recoveryOff => 'Aus: Ohne das Passwort ist das Konto verloren';

  @override
  String get recoveryEnable => 'Einschalten';

  @override
  String get recoveryReplace => 'Neue Phrase';

  @override
  String get recoveryDisable => 'Ausschalten';

  @override
  String get recoveryEnableNote =>
      'Für eine neue Phrase wird dein aktuelles Passwort benötigt. Die bisherige Phrase, falls vorhanden, gilt dann nicht mehr.';

  @override
  String get recoveryDisableNote =>
      'Ohne die Phrase lässt sich ein vergessenes Passwort nicht wiederherstellen.';

  @override
  String get recoveryDisabled => 'Wiederherstellungsphrase ausgeschaltet';

  @override
  String get recoveryPhrase => 'Wiederherstellungsphrase';

  @override
  String get recoveryPhraseHint => '12 Wörter, durch Leerzeichen getrennt';

  @override
  String get recoveryPhraseOnce =>
      'Schreib diese Wörter auf und bewahre sie getrennt vom Gerät auf. Sie existieren nirgendwo sonst und können nicht noch einmal angezeigt werden.';

  @override
  String get recoveryCopy => 'Kopieren';

  @override
  String get recoveryCopied => 'Phrase kopiert';

  @override
  String get recoverySaved => 'Ich habe sie notiert';

  @override
  String get backupServerTitle => 'Reserveserver';

  @override
  String get backupServerNone => 'Nicht gewählt, es gibt keine Kopie';

  @override
  String backupServerSynced(String server, String time) {
    return '$server, Kopie von $time';
  }

  @override
  String backupServerPending(String server) {
    return '$server, die Kopie ist noch nicht angekommen';
  }

  @override
  String get backupServerChoose => 'Wählen';

  @override
  String get backupServerChange => 'Ändern';

  @override
  String get backupServerHelp =>
      'Der Reserveserver bewahrt eine verschlüsselte Kopie deines Kontos auf. Wenn dein Server verschwindet, kannst du es mit Passwort oder Phrase wiederherstellen.';

  @override
  String get backupServerRemove => 'Nicht mehr verwenden';

  @override
  String get backupServerRemoved => 'Reserveserver entfernt';

  @override
  String backupServerSet(String server) {
    return 'Kopie an $server gesendet';
  }

  @override
  String get backupServerRefused => 'Dieser Server nimmt keine Kopien an';

  @override
  String get moveTitle => 'Auf einen anderen Server umziehen';

  @override
  String get moveDescription => 'Neue Adresse, Kontakte und Gruppen ziehen mit';

  @override
  String get moveOpen => 'Umziehen';

  @override
  String get moveHelp =>
      'Das Konto erscheint auf dem neuen Server mit demselben Schlüssel. Der alte Server und deine Kontakte erhalten einen signierten Eintrag über den Umzug, Gruppenchats gehen unter der neuen Adresse weiter.';

  @override
  String get moveServer => 'Neuer Server';

  @override
  String get moveInviteHint => 'Falls der Server ihn verlangt';

  @override
  String get movePasswordHelp =>
      'Dein aktuelles Passwort, es bleibt auf dem neuen Server gleich';

  @override
  String get moveSubmit => 'Umziehen';

  @override
  String moveDone(String address) {
    return 'Fertig, deine neue Adresse: $address';
  }

  @override
  String moveDoneOldOffline(String address) {
    return 'Fertig, deine neue Adresse: $address. Der alte Server hat nicht geantwortet, der neue hat deine Kontakte informiert';
  }

  @override
  String errorHost(String reason) {
    return 'Der Server ist nicht gestartet: $reason';
  }

  @override
  String get hostTitle => 'Auf diesem Computer';

  @override
  String get hostIntro =>
      'Ein Server läuft, solange die App geöffnet ist. Es können mehrere sein.';

  @override
  String get hostCreate => 'Lokal starten';

  @override
  String get hostCreateHelp =>
      'Die Serveradresse wird einmalig gewählt: Von ihr hängen die Adressen der Personen ab (Name@Adresse).';

  @override
  String get hostName => 'Name';

  @override
  String get hostNameHint => 'Zum Beispiel Zuhause';

  @override
  String get hostDomainField => 'Serveradresse';

  @override
  String get hostPort => 'Port';

  @override
  String get hostCreateSubmit => 'Starten';

  @override
  String get hostBadDomain =>
      'Die Adresse besteht aus lateinischen Buchstaben und Ziffern mit einem Punkt, zum Beispiel home.lan';

  @override
  String get hostBadPort => 'Der Port ist eine Zahl von 1024 bis 65535';

  @override
  String get hostRunning => 'Läuft';

  @override
  String get hostStopped => 'Gestoppt';

  @override
  String get hostStart => 'Starten';

  @override
  String get hostStop => 'Stoppen';

  @override
  String get hostAccessRelay => 'Über das Internet';

  @override
  String get hostAccessLocal => 'Nur mein Netzwerk';

  @override
  String get hostRelayHelp =>
      'Der Server ist von überall über ein Relay erreichbar, einen öffentlichen Koksha-Server, der Anfragen an deinen Computer weitergibt. Öffentliche IP und Domain sind nicht nötig. Die Adresse sieht aus wie pc-….Relay-Domain und ändert sich nie.';

  @override
  String get hostRelay => 'Relay';

  @override
  String get hostRelayFieldHelp =>
      'Adresse eines öffentlichen Servers mit eingeschaltetem Relay';

  @override
  String hostDirectOn(String url) {
    return 'Direkter Zugang über den Router: $url';
  }

  @override
  String get hostDirectOff =>
      'Kein direkter Zugang: Der Router hat Port 443 nicht geöffnet, alles läuft über das Relay.';

  @override
  String get errorNotRelay => 'Dieser Server arbeitet nicht als Relay';

  @override
  String get presenceOnline => 'online';

  @override
  String get presenceOnlinePhone => 'online am Handy';

  @override
  String get presenceIdle => 'schläft';

  @override
  String get presenceBusy => 'beschäftigt';

  @override
  String get presenceDnd => 'nicht stören';

  @override
  String presenceLastSeen(String when) {
    return 'zuletzt online $when';
  }

  @override
  String lastSeenYesterday(String time) {
    return 'gestern um $time';
  }

  @override
  String lastSeenDate(String date, String time) {
    return '$date um $time';
  }

  @override
  String get statusTitle => 'Status';

  @override
  String get statusOnline => 'Online';

  @override
  String get statusBusy => 'Beschäftigt';

  @override
  String get statusDnd => 'Nicht stören';

  @override
  String get statusInvisible => 'Unsichtbar';

  @override
  String get statusBusyNote => 'Andere sehen, dass du beschäftigt bist';

  @override
  String get statusDndNote => 'Du bekommst keine Benachrichtigungen';

  @override
  String get statusInvisibleNote => 'Andere sehen dich offline';

  @override
  String statusUntil(String time) {
    return 'Bis $time';
  }

  @override
  String get statusFor15Minutes => 'Für 15 Minuten';

  @override
  String get statusFor1Hour => 'Für 1 Stunde';

  @override
  String get statusFor8Hours => 'Für 8 Stunden';

  @override
  String get statusFor24Hours => 'Für 24 Stunden';

  @override
  String get statusFor3Days => 'Für 3 Tage';

  @override
  String get statusForever => 'Für immer';

  @override
  String get statusDescription =>
      '„Nicht stören“ schaltet Benachrichtigungen aus. Unsichtbar sehen dich alle offline, und Lesebestätigungen sind verborgen.';

  @override
  String get privacyTitle => 'Privatsphäre';

  @override
  String get privacyShowOnline => 'Wer sieht, dass ich online bin';

  @override
  String get privacyShowOnlineDescription =>
      'Und wann du zuletzt hier warst. Ausnahmen stehen im Kontaktmenü.';

  @override
  String get privacyShowAll => 'Alle, die ich kenne';

  @override
  String get privacyShowContacts => 'Kontakte';

  @override
  String get privacyShowNobody => 'Niemand';

  @override
  String get privacyReceipts => 'Lesebestätigungen';

  @override
  String get privacyReceiptsDescription =>
      'Andere sehen, dass du ihre Nachrichten gelesen hast';

  @override
  String get personShowOnline => 'Immer zeigen, dass ich online bin';

  @override
  String get personHideOnline => 'Aus den Ausnahmen für „online“ entfernen';

  @override
  String get msgRead => 'Gelesen';

  @override
  String get msgDelivered => 'Gesendet';

  @override
  String galleryCounter(int n, int total) {
    return '$n von $total';
  }

  @override
  String get fileOpen => 'Öffnen';

  @override
  String get audioPlay => 'Abspielen';

  @override
  String get audioPause => 'Pause';

  @override
  String get playbackPrevious => 'Zurück';

  @override
  String get playbackNext => 'Weiter';

  @override
  String get playbackSpeed => 'Geschwindigkeit';

  @override
  String get playbackVoice => 'Sprache';

  @override
  String get playbackOpen => 'Zur Nachricht';

  @override
  String playbackTimes(double times) {
    final intl.NumberFormat timesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String timesString = timesNumberFormat.format(times);

    return '$timesString×';
  }

  @override
  String get attachTitle => 'Dateien senden';

  @override
  String get attachCaption => 'Beschriftung';

  @override
  String get attachSend => 'Senden';

  @override
  String get attachRemove => 'Entfernen';

  @override
  String get sendSilent => 'Ohne Ton senden';

  @override
  String get sendSchedule => 'Planen…';

  @override
  String get sendDisappearing => 'Selbstlöschende Nachricht…';

  @override
  String get scheduleInHour => 'In einer Stunde';

  @override
  String get scheduleTonight => 'Heute um 20:00';

  @override
  String get scheduleTomorrow => 'Morgen um 9:00';

  @override
  String get schedulePick => 'Datum und Uhrzeit wählen…';

  @override
  String get scheduleInPast => 'Diese Zeit ist schon vorbei';

  @override
  String scheduleDone(String when) {
    return 'Wird gesendet: $when';
  }

  @override
  String get scheduledTitle => 'Geplante Nachrichten';

  @override
  String scheduledCount(int count) {
    return 'Geplant: $count';
  }

  @override
  String get scheduledCancel => 'Senden abbrechen';

  @override
  String get scheduledUnreadable => 'Nachricht';

  @override
  String scheduleWhen(String date, String time) {
    return '$date um $time';
  }

  @override
  String durSeconds(int n) {
    return '$n s';
  }

  @override
  String durMinutes(int n) {
    return '$n Min.';
  }

  @override
  String durHours(int n) {
    return '$n Std.';
  }

  @override
  String get msgDisappearing => 'Selbstlöschende Nachricht';

  @override
  String msgDisappearsAfter(String time) {
    return 'Verschwindet $time nach dem Lesen';
  }

  @override
  String msgDisappearsIn(String time) {
    return 'Verschwindet in $time';
  }

  @override
  String get msgDisappeared => 'Die Nachricht ist verschwunden';

  @override
  String get msgSilent => 'Ohne Ton';

  @override
  String get composerEmoji => 'Emojis und Sticker';

  @override
  String get emojiSearch => 'Emoji suchen';

  @override
  String get panelEmoji => 'Emojis';

  @override
  String get panelStickers => 'Sticker';

  @override
  String get stickerNewPack => 'Neues Paket';

  @override
  String get stickerPackName => 'Name des Pakets';

  @override
  String get stickerPickImages => 'Bilder hinzufügen';

  @override
  String get stickerHint =>
      'PNG, WebP oder GIF bis 512 KB, bis zu 120 pro Paket';

  @override
  String get stickerCreate => 'Erstellen';

  @override
  String get stickerSave => 'Speichern';

  @override
  String get stickerEditPack => 'Paket bearbeiten';

  @override
  String get stickerRemovePack => 'Paket entfernen';

  @override
  String get stickerDeletePack => 'Vollständig löschen';

  @override
  String stickerDeletePackTitle(String name) {
    return 'Paket „$name“ vollständig löschen?';
  }

  @override
  String get stickerDeletePackText =>
      'Das Paket und seine Dateien werden vom Server gelöscht. Bereits gesendete Sticker daraus werden in Chats nicht mehr angezeigt, auch nicht bei Personen, die das Paket hinzugefügt haben.';

  @override
  String get stickerRemove => 'Sticker entfernen';

  @override
  String stickerAddPack(String name) {
    return 'Paket „$name“ hinzufügen';
  }

  @override
  String get stickerImporting => 'Sticker werden hinzugefügt';

  @override
  String get stickerImportPaused =>
      'Der Server bittet um eine Pause. Versuche es später: Hochgeladene Sticker bleiben erhalten';

  @override
  String stickerImported(int done, int total) {
    return '$done von $total';
  }

  @override
  String stickerAdded(String name) {
    return 'Paket „$name“ hinzugefügt';
  }

  @override
  String get stickerHave => 'Dieses Paket hast du schon';

  @override
  String get stickerNoPacks =>
      'Noch keine Pakete. Erstelle ein eigenes oder füge eines über einen erhaltenen Sticker hinzu.';

  @override
  String stickerCount(int count) {
    return 'Sticker: $count';
  }

  @override
  String get msgSticker => 'Sticker';

  @override
  String get youtubeOpen => 'Auf YouTube öffnen';

  @override
  String get navSpaces => 'Server';

  @override
  String get spacesTitle => 'Server';

  @override
  String get spacesEmpty =>
      'Noch keine Server. Erstelle einen eigenen oder tritt über einen Einladungslink bei.';

  @override
  String get spaceNew => 'Neuer Server';

  @override
  String get spaceNewHint =>
      'Er beginnt mit den Kanälen „general“ und „Voice“. Lade Freunde mit einem Link ein.';

  @override
  String get spaceName => 'Name';

  @override
  String get spaceCreate => 'Erstellen';

  @override
  String get spaceJoin => 'Per Einladung beitreten';

  @override
  String get spaceJoinLink => 'Einladungslink';

  @override
  String get spaceJoinAction => 'Beitreten';

  @override
  String spaceJoinAsk(String server) {
    return 'Du wurdest auf den Server $server eingeladen. Beitreten?';
  }

  @override
  String get spaceJoinBadLink =>
      'Das ist keine Einladung zu einem Server mit Kanälen';

  @override
  String get spaceJoinBadCode => 'Die Einladung ist abgelaufen oder falsch';

  @override
  String get spaceInvite => 'Einladen';

  @override
  String get spaceInviteText =>
      'Sende den Link an Freunde: Damit können sie dem Server beitreten, auch wenn ihr keine Kontakte seid.';

  @override
  String get spaceInviteCopy => 'Kopieren';

  @override
  String get spaceInviteCopied => 'Link kopiert';

  @override
  String get spaceInviteRenew => 'Neuer Link';

  @override
  String get spaceInviteRenewed => 'Der bisherige Link funktioniert nicht mehr';

  @override
  String get spaceRename => 'Server umbenennen';

  @override
  String get spaceLeave => 'Server verlassen';

  @override
  String spaceLeaveAsk(String name) {
    return 'Den Server „$name“ verlassen? Zurückkehren kannst du nur mit einer neuen Einladung.';
  }

  @override
  String get spaceMembers => 'Mitglieder des Servers';

  @override
  String get spaceAdminOnly => 'Das kann nur ein Admin des Servers';

  @override
  String get spacePickChannel => 'Wähle einen Kanal';

  @override
  String get channelNew => 'Neuer Kanal';

  @override
  String get channelName => 'Kanalname';

  @override
  String get channelVoice => 'Sprachkanal';

  @override
  String get channelPrivate => 'Privat: nur ausgewählte Mitglieder und Admins';

  @override
  String get channelUp => 'Nach oben';

  @override
  String get channelDown => 'Nach unten';

  @override
  String get channelRename => 'Kanal umbenennen';

  @override
  String get channelSave => 'Speichern';

  @override
  String get channelVoiceHint =>
      'Sprachkanal: Drücke die Anruftaste, um beizutreten';

  @override
  String get callWatch => 'Ansehen';

  @override
  String get callUnwatch => 'Nicht mehr ansehen';

  @override
  String get callVolume => 'Lautstärke';

  @override
  String callVolumePercent(int value) {
    return '$value %';
  }

  @override
  String get callVolumeReset => 'Zurücksetzen';

  @override
  String get callBoard => 'Whiteboard';

  @override
  String get callBoardOpen => 'Whiteboard öffnen';

  @override
  String get callBoardClose => 'Whiteboard schließen';

  @override
  String get callDraw => 'Zeichnen';

  @override
  String get callDrawStop => 'Zeichnen beenden';

  @override
  String get callDrawUndo => 'Meine letzte Aktion rückgängig machen (Strg+Z)';

  @override
  String get callDrawClear => 'Alles für alle löschen';

  @override
  String get drawPen => 'Stift: Die Linie bleibt';

  @override
  String get drawMarker => 'Marker: eine breite, durchscheinende Linie';

  @override
  String get drawLine => 'Linie';

  @override
  String get drawArrow => 'Pfeil';

  @override
  String get drawRect => 'Rechteck';

  @override
  String get drawEllipse => 'Ellipse';

  @override
  String get drawEraser =>
      'Radierer: löscht, worüber du ziehst (Gesperrtes bleibt)';

  @override
  String get callRecord => 'Aufnehmen';

  @override
  String get callRecordAsking => 'Teilnehmer werden gefragt…';

  @override
  String callRecordForbidden(String names) {
    return 'Aufnahme untersagt von: $names';
  }

  @override
  String get callRecordUnsupported =>
      'Anrufe lassen sich vorerst nur in der Windows-App aufnehmen';

  @override
  String get callRecording => 'Aufnahme läuft';

  @override
  String callRecordingBy(String names) {
    return 'Nehmen auf: $names';
  }

  @override
  String callRecordAsk(String name) {
    return '$name möchte den Anruf aufnehmen';
  }

  @override
  String callRecordAskVoice(String name) {
    return '$name nimmt eine Übertragung auf. Darf deine Stimme dabei sein?';
  }

  @override
  String get callRecordAllow => 'Erlauben';

  @override
  String get callRecordDeny => 'Verbieten';

  @override
  String get callRecordSaved =>
      'Aufnahme gespeichert: Downloads → KokshaDownloads → Recordings';

  @override
  String callRecordStoppedBy(String name) {
    return '$name verbietet Aufnahmen, daher wurde sie beendet und gespeichert';
  }

  @override
  String get callRecordDeclined => 'Nicht alle haben der Aufnahme zugestimmt';

  @override
  String get callRecordFailed => 'Der Anruf konnte nicht aufgenommen werden';

  @override
  String get privacyNoRec => 'Aufnahmen von Anrufen mit mir verbieten';

  @override
  String get privacyNoRecDescription =>
      'Solange du in einem Anruf bist, können andere ihn nicht aufnehmen';

  @override
  String get errorRecord => 'Die Anrufaufnahme ist fehlgeschlagen';

  @override
  String get callControl => 'Steuern';

  @override
  String get callControlStop => 'Steuerung beenden';

  @override
  String get callControlWaiting => 'Warten auf Erlaubnis…';

  @override
  String callControlAsk(String name) {
    return '$name möchte deinen Bildschirm steuern';
  }

  @override
  String get callControlAllow => 'Erlauben';

  @override
  String get callControlDeny => 'Verbieten';

  @override
  String callControlledBy(String name) {
    return '$name steuert deinen Bildschirm';
  }

  @override
  String callControllingHint(String name) {
    return 'Du steuerst den Bildschirm: $name';
  }

  @override
  String get callControlRevoke => 'Stopp';

  @override
  String callControlDenied(String name) {
    return '$name hat die Steuerung nicht erlaubt';
  }

  @override
  String callControlUnsupported(String name) {
    return 'Steuerung ist für $name nicht verfügbar (vorerst nur in der Windows-App)';
  }

  @override
  String callControlTimeout(String name) {
    return '$name hat nicht geantwortet';
  }

  @override
  String get callControlEnded => 'Die Steuerung ist beendet';

  @override
  String get callMini => 'Kleines Fenster über allem';

  @override
  String get callMiniExit => 'Fenster wiederherstellen';

  @override
  String get commonDone => 'Fertig';

  @override
  String get themeEditor => 'Design-Editor';

  @override
  String get themeEditorDescription => 'Jede Farbe und Ecke einzeln';

  @override
  String get themeEditorChanged =>
      'Das Design ist geändert: Deine Anpassungen liegen über dem gewählten Design';

  @override
  String get themeEditorOpen => 'Öffnen';

  @override
  String get themeGroupSurfaces => 'Hintergrund und Flächen';

  @override
  String get themeGroupText => 'Text';

  @override
  String get themeGroupAccent => 'Tasten, Links und Auswahl';

  @override
  String get themeGroupStates => 'Status und Signale';

  @override
  String get themeColorBackground => 'Fensterhintergrund';

  @override
  String get themeColorSurface => 'Flächen und Karten';

  @override
  String get themeColorSurfaceRaised => 'Felder, Menüs, Tasten';

  @override
  String get themeColorHover => 'Unter dem Mauszeiger';

  @override
  String get themeColorActive => 'Ausgewählte Zeile';

  @override
  String get themeColorBorder => 'Rahmen';

  @override
  String get themeColorBorderStrong => 'Kräftige Rahmen';

  @override
  String get themeColorText => 'Text';

  @override
  String get themeColorTextStrong => 'Überschriften';

  @override
  String get themeColorTextMuted => 'Beschriftungen';

  @override
  String get themeColorTextFaint => 'Hinweise';

  @override
  String get themeColorLink => 'Links';

  @override
  String get themeColorAccent => 'Akzent';

  @override
  String get themeColorAccentHover => 'Akzent unter dem Mauszeiger';

  @override
  String get themeColorOnAccent => 'Text auf Akzent';

  @override
  String get themeColorSuccess => 'Erfolg';

  @override
  String get themeColorDanger => 'Gefahr';

  @override
  String get themeColorWarning => 'Warnung';

  @override
  String get themeColorReset => 'Farbe des Designs wiederherstellen';

  @override
  String get themeRadius => 'Eckenradius';

  @override
  String get themeTextScale => 'Textgröße';

  @override
  String get themeCopy => 'Design kopieren';

  @override
  String get themeCopied =>
      'Design kopiert. Füge es auf einem anderen Gerät ein oder sende es einem Freund';

  @override
  String get themePaste => 'Design einfügen';

  @override
  String get themePasteInvalid => 'In der Zwischenablage ist kein Design';

  @override
  String get themeResetAll => 'Alles zurücksetzen';

  @override
  String get colorHue => 'Farbton';

  @override
  String get colorSaturation => 'Sättigung';

  @override
  String get colorBrightness => 'Helligkeit';

  @override
  String get settingsSectionStorage => 'Speicher und Cache';

  @override
  String get settingCacheLimit => 'Dateicache auf diesem Gerät';

  @override
  String get settingCacheLimitDescription =>
      'Geöffnete Bilder, Audio und Dateien bleiben entschlüsselt gespeichert, damit sie nicht erneut geladen werden. Über dem Limit werden die am längsten nicht geöffneten gelöscht';

  @override
  String get cacheLimitNone => 'Kein Limit';

  @override
  String get storageCache => 'Cache auf diesem Gerät';

  @override
  String storageCacheSize(String size) {
    return 'Belegt: $size';
  }

  @override
  String get storageCounting => 'Wird berechnet…';

  @override
  String get storageCacheClear => 'Leeren';

  @override
  String get storageCacheCleared => 'Cache geleert';

  @override
  String get storageServer => 'Meine Dateien auf dem Server';

  @override
  String storageServerUsed(String used) {
    return 'Hochgeladen: $used';
  }

  @override
  String storageServerUsedOf(String used, String quota) {
    return 'Hochgeladen: $used von $quota';
  }

  @override
  String get storageServerFailed => 'Der Server konnte nicht gefragt werden';

  @override
  String get storageServerFiles => 'Meine Dateien';

  @override
  String get storageServerEmpty =>
      'Du hast auf diesen Server noch nichts hochgeladen';

  @override
  String get storageServerHint =>
      'Hier ist alles, was du auf deinen Server hochgeladen hast. Eine gelöschte Datei kann niemand mehr öffnen, die Nachrichten damit bleiben.';

  @override
  String get storageOrderNewest => 'Neueste zuerst';

  @override
  String get storageOrderLargest => 'Größte zuerst';

  @override
  String storageKindSticker(String emoji) {
    return 'Sticker $emoji';
  }

  @override
  String storageKindPack(String name) {
    return 'Stickerpaket „$name“';
  }

  @override
  String get storageUnknownFile =>
      'Datei ohne Namen (die Nachricht wurde gelöscht oder von einem anderen Gerät gesendet)';

  @override
  String storageFileLine(String name, String size, String date) {
    return '$name — $size, $date';
  }

  @override
  String get storageDeleteSelected => 'Ausgewählte löschen';

  @override
  String storageDeleteSelectedSize(int count, String size) {
    return 'Ausgewählte löschen ($count, $size)';
  }

  @override
  String get storageDeleteTitle => 'Dateien vom Server löschen?';

  @override
  String get storageDeleteWarning =>
      'Weder du noch andere können sie dann öffnen. Das lässt sich nicht rückgängig machen.';

  @override
  String get monthsGenitive =>
      'Januar,Februar,März,April,Mai,Juni,Juli,August,September,Oktober,November,Dezember';

  @override
  String birthdayDate(int day, String month) {
    return '$day. $month';
  }

  @override
  String birthdayToday(String name) {
    return '$name 🎂';
  }

  @override
  String get profileBirthday => 'Geburtstag';

  @override
  String get profileBirthdayDescription =>
      'Ohne Jahr. Alle, die dein Profil sehen, sehen ihn; an dem Tag erscheint eine Torte neben deinem Namen.';

  @override
  String get profileBirthdayNone => 'Nicht angegeben';

  @override
  String get profileBirthdaySet => 'Angeben';

  @override
  String get profileBirthdayChange => 'Ändern';

  @override
  String get profileBirthdayRemove => 'Entfernen';

  @override
  String get profileBirthdayInput => 'Tag und Monat';

  @override
  String get profileBirthdayHint => '17.04';

  @override
  String get profileBirthdayInvalid =>
      'Dieses Datum gibt es nicht: Gib Tag und Monat ein, zum Beispiel 17.04';

  @override
  String get personCardTitle => 'Profil';

  @override
  String get personBirthday => 'Geburtstag';

  @override
  String get personNoteLabel => 'Notiz';

  @override
  String get personCommonNone => 'Keine gemeinsamen Gruppen oder Server';

  @override
  String get personCommonFailed => 'Konnte nicht ermittelt werden';

  @override
  String get personCommonGroup => 'Gruppe';

  @override
  String get personCommonSpace => 'Server';

  @override
  String get secretStart => 'Geheimer Chat';

  @override
  String secretWith(String name) {
    return 'Geheim: $name';
  }

  @override
  String get secretWaiting => 'Warten auf Zustimmung';

  @override
  String secretWaitingLong(String name) {
    return 'Einladung gesendet. Der Chat öffnet sich, wenn $name zustimmt.';
  }

  @override
  String get secretInvites => 'Lädt dich zu einem geheimen Chat ein';

  @override
  String secretInvite(String name) {
    return '$name lädt dich zu einem geheimen Chat ein.';
  }

  @override
  String get secretInviteShort => 'Lädt dich zu einem geheimen Chat ein';

  @override
  String get secretOpen =>
      'Ende-zu-Ende-verschlüsselt, nichts wird gespeichert';

  @override
  String get secretHint =>
      'Nachrichten gehen direkt zwischen zwei Geräten hin und her und werden nirgends gespeichert. Der Chat endet, wenn einer von euch ihn schließt oder offline geht.';

  @override
  String get secretClosed => 'Chat beendet';

  @override
  String get secretClosedLong =>
      'Der geheime Chat ist beendet, die Nachrichten sind bei euch beiden gelöscht.';

  @override
  String get secretAccept => 'Chat öffnen';

  @override
  String get secretDecline => 'Ablehnen';

  @override
  String get secretCloseChat => 'Chat beenden';

  @override
  String get secretCancel => 'Zurückziehen';

  @override
  String get secretDismiss => 'Entfernen';

  @override
  String get secretComposerHint => 'Geheime Nachricht';

  @override
  String get secretTtlOff => 'Nicht verschwinden';

  @override
  String secretTtlAfter(String time) {
    return 'Verschwindet in $time';
  }

  @override
  String errorP2p(String reason) {
    return 'Die Datei konnte nicht direkt übertragen werden: $reason';
  }

  @override
  String get p2pAttachDirect => 'Direkt senden, ohne Hochladen auf den Server';

  @override
  String p2pAttachRow(String size) {
    return '$size · direkt';
  }

  @override
  String get p2pAttachHint =>
      'Die Datei wird direkt von deinem Gerät geladen: Die App muss laufen und die Datei an ihrem Platz bleiben. Andere sehen deine IP-Adresse.';

  @override
  String p2pFile(String size) {
    return '$size · direkt';
  }

  @override
  String p2pSearching(String size) {
    return '$size · Quelle wird gesucht';
  }

  @override
  String p2pConnecting(String size) {
    return '$size · Verbindung wird aufgebaut';
  }

  @override
  String p2pUnreachable(String size) {
    return '$size · noch keine direkte Verbindung, neuer Versuch';
  }

  @override
  String p2pSpeed(String speed) {
    return '$speed/s';
  }

  @override
  String p2pProgress(String done, String size, int peers) {
    return '$done von $size · Quellen: $peers';
  }

  @override
  String p2pSeeding(String size) {
    return '$size · wird geteilt';
  }

  @override
  String p2pUploading(String size, int peers) {
    return '$size · laden gerade: $peers';
  }

  @override
  String p2pFailed(String size) {
    return '$size · Download fehlgeschlagen';
  }

  @override
  String p2pLost(String size) {
    return '$size · Datei verschoben oder gelöscht';
  }

  @override
  String get p2pDownload => 'Herunterladen';

  @override
  String get p2pCancel => 'Download stoppen';

  @override
  String get p2pSeedStop => 'Teilen beenden';

  @override
  String get p2pSeedStart => 'Teilen';

  @override
  String get windowOpenChat => 'In eigenem Fenster öffnen';

  @override
  String get windowOpenStream => 'Eigenes Fenster';

  @override
  String get windowOnTop => 'Immer im Vordergrund';

  @override
  String get windowOnTopOff => 'Nicht mehr im Vordergrund halten';

  @override
  String get windowReturn => 'Zurück ins Hauptfenster';

  @override
  String get windowScreenAway => 'Die Übertragung ist in einem eigenen Fenster';

  @override
  String get windowCameraAway => 'Die Kamera ist in einem eigenen Fenster';

  @override
  String get windowBack => 'Hierher zurückholen';

  @override
  String get themeColorBubbleMine => 'Meine Nachrichten';

  @override
  String get themeColorBubbleTheirs => 'Nachrichten der anderen';

  @override
  String get themeColorBubbleText => 'Nachrichtentext';

  @override
  String get themeColorBubbleMeta => 'Uhrzeit in Nachrichten der anderen';

  @override
  String get themeColorBubbleMetaMine => 'Uhrzeit in meinen Nachrichten';

  @override
  String get themeColorRead => '„Gelesen“-Häkchen';

  @override
  String get themeColorChatBackground => 'Chathintergrund';

  @override
  String get themeColorOnline => 'Text „online“';

  @override
  String get themeColorSleeping => 'Punkt „schläft“';

  @override
  String get themeColorScroll => 'Bildlaufleiste';

  @override
  String get themeGroupChat => 'Chatfenster';

  @override
  String get sideMenu => 'Menü';

  @override
  String get sideMenuClose => 'Menü schließen';

  @override
  String get sideSearch => 'Suchen';

  @override
  String get sideCompose => 'Neuer Chat';

  @override
  String get sideNewDm => 'Neuer Direktchat';

  @override
  String get sideNewGroup => 'Neue Gruppe';

  @override
  String get sideFindPerson => 'Person suchen';

  @override
  String get sideCreateGroup => 'Gruppe erstellen';

  @override
  String get sideCreateSpace => 'Server erstellen';

  @override
  String get sideJoinSpace => 'Per Einladung beitreten';

  @override
  String get sideInviteFriend => 'Freund einladen';

  @override
  String get sideNight => 'Nachtmodus';

  @override
  String get sideSaved => 'Gespeichertes';

  @override
  String get sideSearchChats => 'Chats';

  @override
  String get sideSearchPeople => 'Personen';

  @override
  String get sideSearchMessages => 'Nachrichten';

  @override
  String get sideSearchNothing => 'Nichts gefunden';

  @override
  String get inviteFriendText =>
      'Sende den Link an einen Freund: Er registriert sich damit und erscheint sofort in deinen Kontakten. Hat er schon ein Konto, fügt der Link euch einfach gegenseitig hinzu.';

  @override
  String inviteFriendMessage(String link) {
    return 'Schreib mir in Koksha: $link';
  }

  @override
  String get inviteFriendCopy => 'Einladung kopieren';

  @override
  String get inviteFriendCopied => 'Einladung kopiert';

  @override
  String previewMine(String text) {
    return 'Du: $text';
  }

  @override
  String get dayToday => 'Heute';

  @override
  String get dayYesterday => 'Gestern';

  @override
  String dayDate(int day, String month) {
    return '$day. $month';
  }

  @override
  String dayDateYear(int day, String month, int year) {
    return '$day. $month $year';
  }

  @override
  String get timelineNew => 'Neue Nachrichten';

  @override
  String get timelineToBottom => 'Zur letzten Nachricht';

  @override
  String channelWelcome(String name) {
    return 'Willkommen in #$name';
  }

  @override
  String get channelWelcomeText => 'Hier beginnt der Kanal.';

  @override
  String composerHintTo(String name) {
    return 'An $name schreiben';
  }

  @override
  String composerHintChannel(String name) {
    return 'In #$name schreiben';
  }

  @override
  String get composerStickers => 'Sticker';

  @override
  String get msgReact => 'Reagieren';

  @override
  String get msgReactMore => 'Andere Reaktionen';

  @override
  String get chatMore => 'Mehr';

  @override
  String get roomInfo => 'Über die Gruppe';

  @override
  String get personInfo => 'Profil';

  @override
  String get channelsText => 'Textkanäle';

  @override
  String get channelsVoice => 'Sprachkanäle';

  @override
  String get spacesBack => 'Alle Server';

  @override
  String get userSettings => 'Einstellungen';

  @override
  String get spaceMenu => 'Servermenü';

  @override
  String logoutAsk(String address) {
    return '$address auf diesem Gerät abmelden? Die Chats darauf werden gelöscht, beim nächsten Mal brauchst du das Passwort.';
  }

  @override
  String get settingsLogout => 'Abmelden';

  @override
  String accountsLogoutConfirm(String address) {
    return '$address auf diesem Gerät abmelden? Die Chats bleiben auf dem Server, du brauchst das Passwort.';
  }

  @override
  String get authTagline => 'Ein Messenger für Freunde';

  @override
  String get authLoginSubmit => 'Anmelden';

  @override
  String get contactsSearchLabel => 'Personen finden';

  @override
  String get callSoundOff => 'Übertragung stummschalten';

  @override
  String get callSoundOn => 'Ton einschalten';

  @override
  String get callFullscreen => 'Vollbild';

  @override
  String get callFullscreenExit => 'Vollbild beenden';

  @override
  String get callNobody => 'Gerade ist niemand hier';

  @override
  String get callJoinAction => 'Beitreten';

  @override
  String get voiceConnected => 'Sprache verbunden';

  @override
  String get voiceElsewhere => 'Du bist mit einem anderen Gerät im Anruf';

  @override
  String get voiceMoveHere => 'Hier beitreten';

  @override
  String voiceIn(String name) {
    return 'Anruf: $name';
  }

  @override
  String get voiceChatShow => 'Chat des Sprachkanals';

  @override
  String get voiceChatHide => 'Chat ausblenden';

  @override
  String get callExpand => 'Anruf vergrößern';

  @override
  String get callCollapse => 'Nachrichten darunter anzeigen';

  @override
  String get callChatShow => 'Chat anzeigen';

  @override
  String membersOnline(int count) {
    return 'Online — $count';
  }

  @override
  String membersOffline(int count) {
    return 'Offline — $count';
  }

  @override
  String get membersExpand => 'Liste mit Namen anzeigen';

  @override
  String get membersCollapse => 'Auf Avatare verkleinern';

  @override
  String membersCountOnline(String members, int online) {
    return '$members, $online online';
  }

  @override
  String callYouNamed(String name) {
    return '$name (du)';
  }

  @override
  String get avatarBadFile => 'Das Bild konnte nicht geöffnet werden';

  @override
  String get avatarCrop => 'Zuschneiden';

  @override
  String get avatarPreview => 'So wird es aussehen:';

  @override
  String get avatarCropHint =>
      'Ziehe das Bild mit der Maus, zoome mit dem Mausrad oder dem Regler.';

  @override
  String get avatarDone => 'Fertig';

  @override
  String get avatarPick => 'Bild hochladen';

  @override
  String get avatarChange => 'Bild ändern';

  @override
  String get avatarRemove => 'Entfernen';

  @override
  String get profilePhotoSet => 'Foto hochladen';

  @override
  String get profilePhotoChange => 'Foto ändern';

  @override
  String get msgRoomAvatar => 'Neues Bild';

  @override
  String roomAvatarBy(String who) {
    return '$who hat das Bild geändert';
  }

  @override
  String get groupEdit => 'Gruppe bearbeiten';

  @override
  String get roomPeek => 'Unbemerkt lesen';

  @override
  String get peekChip => 'Unbemerkt';

  @override
  String get peekHint =>
      'Die Person sieht nicht, dass du es gelesen hast. Drücke, um es als gelesen zu markieren';

  @override
  String get msgPin => 'Anheften';

  @override
  String get msgUnpin => 'Lösen';

  @override
  String get msgPinned => 'Angeheftet';

  @override
  String get pinDone => 'Nachricht angeheftet';

  @override
  String get pinRemoved => 'Nachricht gelöst';

  @override
  String get pinLimit =>
      'Hier kann nur ein Admin anheften, bis zu 50 Nachrichten';

  @override
  String get pinTitle => 'Angeheftete Nachricht';

  @override
  String pinTitleOf(int n, int count) {
    return 'Angeheftet $n von $count';
  }

  @override
  String get pinsAll => 'Alle angehefteten';

  @override
  String get pinsTitle => 'Angeheftete Nachrichten';

  @override
  String get pinsEmpty => 'Keine angehefteten Nachrichten.';

  @override
  String get jumpNotFound => 'Nachricht nicht gefunden';

  @override
  String get accentTitle => 'Akzentfarbe';

  @override
  String get accentDefault => 'Standard';

  @override
  String get accentCustom => 'Eigene Farbe';

  @override
  String get backdropTitle => 'Chathintergrund';

  @override
  String get callBackdropTitle => 'Hintergrund des Anrufs';

  @override
  String get backdropGradient => 'Farbverlauf';

  @override
  String get backdropPlain => 'Einfarbig';

  @override
  String get backdropDots => 'Punkte';

  @override
  String get backdropWaves => 'Streifen';

  @override
  String get backdropImage => 'Bild';

  @override
  String get backdropPickOther => 'Anderes Bild wählen';

  @override
  String get backdropColor => 'Hintergrundfarbe';

  @override
  String get backdropLikeTheme => 'Wie im Design';

  @override
  String get backdropDotsColor => 'Farbe der Punkte';

  @override
  String get backdropWavesColor => 'Farbe der Streifen';

  @override
  String get backdropMarkStrength => 'Sichtbarkeit';

  @override
  String get gradAccent => 'Wie der Akzent';

  @override
  String get gradSunset => 'Sonnenuntergang';

  @override
  String get gradSea => 'Meer';

  @override
  String get gradFire => 'Feuer';

  @override
  String get gradNeon => 'Neon';

  @override
  String get gradSummer => 'Sommer';

  @override
  String get gradGraphite => 'Graphit';

  @override
  String get gradPeach => 'Pfirsich';

  @override
  String get gradFirst => 'Farbe 1';

  @override
  String get gradSecond => 'Farbe 2';

  @override
  String get gradStrength => 'Stärke des Verlaufs';

  @override
  String get fontTitle => 'Schriftart';

  @override
  String get fontSystem => 'System';

  @override
  String get bubbleRadiusTitle => 'Eckenradius der Nachrichten';

  @override
  String get compactTitle => 'Kompakte Chatliste';

  @override
  String get compactHint => 'Mehr Chats passen auf den Bildschirm';

  @override
  String get appearanceHint =>
      'Ziehe am Rand der Chatliste, um ihre Breite zu ändern. Die Darstellung wird auf diesem Gerät gespeichert.';

  @override
  String get appearanceReset => 'Darstellung zurücksetzen';

  @override
  String pixels(int n) {
    return '$n px';
  }

  @override
  String percent(int n) {
    return '$n %';
  }

  @override
  String get secretAttach => 'Datei anhängen';

  @override
  String get settingMicrophone => 'Mikrofon';

  @override
  String get settingSpeaker => 'Tonausgabe';

  @override
  String get settingCamera => 'Kamera';

  @override
  String get deviceDefault => 'Standard';

  @override
  String get deviceMissing => 'Das gewählte Gerät ist getrennt';

  @override
  String get stickersHint =>
      'Bilder in PNG, WebP oder GIF. Eigene Pakete kannst du bearbeiten; fremde fügst du hinzu, indem du im Chat auf einen Sticker drückst.';

  @override
  String get sharedMedia => 'Medien';

  @override
  String get sharedFiles => 'Dateien';

  @override
  String get sharedAudio => 'Audio';

  @override
  String get sharedLinks => 'Links';

  @override
  String get sharedEmpty => 'Noch nichts hier';

  @override
  String get sharedMore => 'Weiter zurück suchen';

  @override
  String get callSoundOnly => 'Nur Ton';

  @override
  String get spaceInviteWho => 'Wen einladen';

  @override
  String get settingCallVolume => 'Anruflautstärke';

  @override
  String get settingMicGain => 'Mikrofonverstärkung';

  @override
  String decibels(String value) {
    return '$value dB';
  }

  @override
  String get micTestTitle => 'Mikrofonpegel';

  @override
  String get micListen => 'Mich selbst hören';

  @override
  String get micListenStop => 'Stopp';

  @override
  String get screenModeTitle => 'Was teilen';

  @override
  String get screenModeBoth => 'Video und Ton';

  @override
  String get screenModeVideo => 'Nur Video';

  @override
  String get screenModeSound => 'Nur Ton';

  @override
  String get screenSoundScreen =>
      'Ton: alles, was auf dem Computer läuft, außer dem Anruf.';

  @override
  String get screenSoundWindow => 'Ton: nur von diesem Programm.';

  @override
  String get screenVideoOnlyNote => 'Zuschauer hören den Computer nicht.';

  @override
  String get callScreenChoose => 'Wähle einen Bildschirm oder ein Fenster';

  @override
  String get screenQualityTitle => 'Was wichtiger ist';

  @override
  String get screenQualitySharp => 'Schärfe';

  @override
  String get screenQualitySmooth => 'Flüssigkeit';

  @override
  String get screenQualityEconomy => 'Sparsamkeit';

  @override
  String get screenQualitySharpNote =>
      'Text, Code, Browser, Zeichnen. Bis 1440p und 30 fps.';

  @override
  String get screenQualitySmoothNote => 'Spiele und Video. 1080p, 60 fps.';

  @override
  String get screenQualityEconomyNote =>
      'Langsames Internet bei dir oder deinen Freunden. 720p, 30 fps.';

  @override
  String get settingOwnPreview => 'Meinen Stream auch mir zeigen';

  @override
  String get settingOwnPreviewDescription =>
      'Zuschauer sehen ihn in jedem Fall. Ausgeschaltet arbeitet der Computer weniger.';

  @override
  String get ownPreviewHide => 'Vorschau bei mir ausblenden';

  @override
  String get ownPreviewHidden => 'Vorschau ausgeblendet';

  @override
  String get ownPreviewHiddenNote => 'Zuschauer sehen den Stream wie gewohnt';

  @override
  String get ownPreviewShow => 'Anzeigen';

  @override
  String get settingCardDecoding => 'Streams auf der Grafikkarte dekodieren';

  @override
  String get settingCardDecodingDescription =>
      'Der Prozessor arbeitet weniger. Ausschalten, wenn das Bild der Streams fehlerhaft ist.';

  @override
  String get screenCodecTitle => 'Codec';

  @override
  String screenCodecMissing(String name) {
    return '$name (nicht unterstützt)';
  }

  @override
  String get screenCodecAuto => 'Automatisch';

  @override
  String get screenCodecAutoNote =>
      'Die Grafikkarte kodiert, wenn sie es kann, sonst VP9.';

  @override
  String get screenCodecVp9Note =>
      'Scharf bei gleicher Bandbreite, belastet aber den Prozessor.';

  @override
  String get screenCodecAv1Note =>
      'Noch schärfer, aber nur bei direkter Verbindung, die übrigen erhalten H.264 oder VP9. Ohne AV1 auf der Grafikkarte belastet es den Prozessor stark.';

  @override
  String get screenCodecH264Note =>
      'Die Grafikkarte kodiert, wenn sie es kann. Etwas weicheres Bild.';

  @override
  String get screenCodecVp8Note =>
      'Am kompatibelsten, aber am wenigsten scharf.';

  @override
  String get screenVideoPause => 'Bild ausschalten';

  @override
  String get screenVideoResume => 'Bild einschalten';

  @override
  String get screenSoundPause => 'Ton ausschalten';

  @override
  String get screenSoundResume => 'Ton einschalten';

  @override
  String get screenOptions => 'Steuerung der Übertragung';

  @override
  String get screenChange => 'Fenster und Einstellungen ändern';

  @override
  String get screenChangeTitle => 'Übertragung ändern';

  @override
  String get screenChangeApply => 'Anwenden';

  @override
  String get screenSoundOnlyOf => 'Teilt nur Ton';

  @override
  String get screenSoundOnlyMine => 'Du teilst nur Ton';

  @override
  String get streamSlowMine =>
      'Dein Internet ist zu langsam für diese Übertragung';

  @override
  String get streamSlowSharer => 'Schlechte Verbindung zur teilenden Person';

  @override
  String get streamSlowComputer =>
      'Der Computer der teilenden Person kommt nicht mit';

  @override
  String get streamSlowMyComputer => 'Dein Computer kommt nicht mit';

  @override
  String get streamSlowViewer =>
      'Geringere Qualität: Ein Zuschauer hat langsames Internet';

  @override
  String get streamSlowServer =>
      'Der Anrufserver ist mit anderen Streams belegt';

  @override
  String get settingDirectStreams => 'Direkte Streams';

  @override
  String get settingDirectStreamsDescription =>
      'In persönlichen Anrufen und Gruppen bis 5 Personen gehen Streams direkt von Person zu Person, am Server vorbei. Teilnehmer sehen die IP-Adressen der anderen.';

  @override
  String get settingDirectStreamsBig =>
      'Direkt auch auf Servern und in großen Gruppen';

  @override
  String get settingDirectStreamsBigDescription =>
      'Andere, auch Unbekannte, erfahren deine IP-Adresse, und jeder Zuschauer belastet den Upload des Zeigenden.';

  @override
  String get directTitle => 'Weg';

  @override
  String get directWay => 'Direkt';

  @override
  String get directServer => 'Über den Server';

  @override
  String get directWayNote => 'Am Server vorbei, bis zu 4 Zuschauer.';

  @override
  String get directServerNote => 'IP-Adressen bleiben verborgen.';

  @override
  String get directShareTitle => 'Direkt übertragen?';

  @override
  String directShareText(int speed) {
    return 'Zuschauer erfahren deine IP-Adresse und du ihre. Jeder Zuschauer braucht bis zu $speed Mbit/s deines Uploads.';
  }

  @override
  String get directWatchTitle => 'Direkt ansehen?';

  @override
  String directWatchText(String name) {
    return '$name überträgt direkt, am Server vorbei. Ihr erfahrt gegenseitig eure IP-Adressen.';
  }

  @override
  String get screenVideoOffByMe =>
      'Du hast das Bild der Übertragung ausgeschaltet';

  @override
  String get screenListen => 'Übertragung anhören';

  @override
  String get screenUnlisten => 'Übertragung nicht mehr anhören';

  @override
  String get screenVolume => 'Lautstärke der Übertragung';

  @override
  String screenVolumeOf(String name) {
    return 'Übertragung: $name';
  }

  @override
  String get callConfirm => 'Anrufen?';

  @override
  String get callConfirmGroup => 'Gruppenanruf starten?';

  @override
  String get callConfirmYes => 'Anrufen';

  @override
  String get cameraTitle => 'Kamera';

  @override
  String get cameraQualityTitle => 'Qualität';

  @override
  String get cameraQuality480 => '480p: langsames Internet';

  @override
  String get cameraQuality720 => '720p: normal';

  @override
  String get cameraQuality1080 => '1080p: scharf';

  @override
  String get cameraMirror => 'Mein Bild spiegeln';

  @override
  String get cameraMirrorNote => 'Andere sehen dich ungespiegelt.';

  @override
  String get cameraTurnOn => 'Kamera einschalten';

  @override
  String get cameraFailed =>
      'Die Kamera ließ sich nicht öffnen. Vielleicht nutzt sie ein anderes Programm.';

  @override
  String get cameraOpening => 'Kamera wird geöffnet…';

  @override
  String get cameraOptions => 'Kameraeinstellungen';

  @override
  String get cameraPreviewAndOn => 'Vorschau und einschalten…';

  @override
  String get micOptions => 'Mikrofoneinstellungen';

  @override
  String get micAllSettings => 'Alle Mikrofoneinstellungen…';

  @override
  String get drawMove =>
      'Auswählen: jede Zeichnung verschieben, ändern oder löschen';

  @override
  String get drawLaser => 'Zeiger: eine leuchtende Spur, die sofort verblasst';

  @override
  String get drawCurve =>
      'Kurve: Ziehe eine Linie, biege sie mit der Maus und klicke';

  @override
  String get drawPoly =>
      'Linienzug: Klicke Punkt für Punkt; beende mit rechter Taste, Esc oder Doppelklick';

  @override
  String get drawText => 'Text: klicken, tippen und Enter drücken';

  @override
  String get drawTextHint => 'Text…';

  @override
  String get drawCurveHint => 'Mit der Maus biegen und klicken';

  @override
  String get drawImage => 'Bild vom Computer';

  @override
  String get drawImageHint =>
      'Ziehe, um den Platz für das Bild zu markieren, oder klicke einfach. Esc zum Abbrechen';

  @override
  String get drawImageFailed => 'Das Bild konnte nicht geöffnet werden';

  @override
  String get drawImageNoClipboard => 'In der Zwischenablage ist kein Bild';

  @override
  String get drawLock =>
      'Sperren: kann nicht versehentlich verschoben oder gelöscht werden';

  @override
  String get drawUnlock => 'Entsperren';

  @override
  String get drawResize => 'Zum Ändern der Größe ziehen';

  @override
  String get drawWidth => 'Dicke';

  @override
  String get drawAlpha => 'Deckkraft';

  @override
  String get drawTail => 'Spur';

  @override
  String drawTailSeconds(String value) {
    return '$value s';
  }

  @override
  String get drawColor => 'Farbe';

  @override
  String get drawColorCustom => 'Eigene Farbe';

  @override
  String get drawTextEdit => 'Text bearbeiten';

  @override
  String get drawFontSans => 'Normal';

  @override
  String get drawFontRound => 'Rund';

  @override
  String get drawFontSerif => 'Mit Serifen';

  @override
  String get drawFontMono => 'Festbreite';

  @override
  String get drawFontHand => 'Handschrift';

  @override
  String get drawFontPoster => 'Plakat';

  @override
  String get drawTextBold => 'Fett';

  @override
  String get drawTextSize => 'Größe';

  @override
  String get drawPlateNone => 'Ohne Hintergrund';

  @override
  String get drawPlateDark => 'Dunkler Hintergrund';

  @override
  String get drawPlateLight => 'Heller Hintergrund';

  @override
  String get drawPlateColor => 'Hintergrund in Textfarbe';

  @override
  String get drawBackground => 'Farbe und Muster des Whiteboards';

  @override
  String get drawPattern => 'Muster';

  @override
  String get drawPatternNone => 'Kein Muster';

  @override
  String get drawPatternDots => 'Punkte';

  @override
  String get drawPatternGrid => 'Raster';

  @override
  String get drawPatternLines => 'Linien';

  @override
  String get drawLook => 'Farbe und Stärke';

  @override
  String get drawImagePaste => 'Bild aus der Zwischenablage';

  @override
  String get drawSave => 'Zeichnung speichern';

  @override
  String get drawFade => 'Verschwindet von selbst';

  @override
  String get drawMoveHandle => 'Verschieben';

  @override
  String get drawSaveSnapshot => 'Bild mit der Zeichnung';

  @override
  String get drawSaveBoard => 'Tafel mit Hintergrund';

  @override
  String get drawSaveOnly => 'Nur die Zeichnung';

  @override
  String drawSaveToChat(String what) {
    return '$what: in den Anruf-Chat';
  }

  @override
  String drawSaveToFile(String what) {
    return '$what: in eine Datei';
  }

  @override
  String drawSaved(String path) {
    return 'Zeichnung gespeichert: $path';
  }

  @override
  String get drawSentToChat => 'Zeichnung in den Chat gesendet';

  @override
  String get drawNothingToUndo => 'Es gibt nichts mehr rückgängig zu machen';

  @override
  String get drawCleared => 'Gelöschtes wiederhergestellt';

  @override
  String get drawPerm => 'Wer auf meinem Bildschirm zeichnen darf';

  @override
  String get drawPermAll => 'Alle';

  @override
  String get drawPermNone => 'Niemand';

  @override
  String get drawPermSome => 'Nur ausgewählte Personen';

  @override
  String get drawForbidden =>
      'Wer teilt, hat das Zeichnen für dich ausgeschaltet';

  @override
  String get callRecordCall => 'Anruf aufnehmen, er wird in den Chat gesendet';

  @override
  String get callRecordCallAsk =>
      'Anruf aufnehmen, alle werden um Zustimmung gebeten';

  @override
  String get callRecordCallStop => 'Anrufaufnahme beenden';

  @override
  String callRecordStream(String name) {
    return 'Übertragung aufnehmen: $name';
  }

  @override
  String get callRecordMine => 'Meinen Bildschirm aufnehmen';

  @override
  String get callRecordStreamStop => 'Aufnahme der Übertragung beenden';

  @override
  String get callRecordNoStreams => 'Gerade teilt niemand den Bildschirm';

  @override
  String get callRecordingStream => 'Übertragung wird aufgenommen';

  @override
  String callRecordingStreamBy(String names) {
    return 'Nehmen die Übertragung auf: $names';
  }

  @override
  String get callRecordSent => 'Die Anrufaufnahme wurde in den Chat gesendet';

  @override
  String get windowMinimize => 'Minimieren';

  @override
  String get windowMaximize => 'Maximieren';

  @override
  String get settingMicCompress => 'Kompressor';

  @override
  String get settingMicCompressDescription =>
      'Macht Leises lauter und Lautes leiser: Die Stimme klingt gleichmäßig.';

  @override
  String get settingMicLimiter => 'Limiter';

  @override
  String get settingMicLimiterDescription =>
      'Ein Schrei oder ein Schlag auf den Tisch betäubt die anderen nicht.';

  @override
  String get settingCallSounds => 'Anruftöne';

  @override
  String get settingCallSoundsDescription =>
      'Jemand kommt oder geht, ein Klick beim Ein- und Ausschalten des Mikrofons.';

  @override
  String get settingNotifyMode => 'Worüber benachrichtigen';

  @override
  String get notifyAll => 'Alle Nachrichten';

  @override
  String get notifyPersonal => 'Nur Direktnachrichten';

  @override
  String get notifyOff => 'Nichts';

  @override
  String get settingMessageSound => 'Nachrichtenton';

  @override
  String get settingMessageSoundDescription =>
      'Ein leises Signal bei einer neuen Nachricht.';

  @override
  String get settingNoticeCards => 'Nachrichtenkarten in der App';

  @override
  String get settingNoticeCardsDescription =>
      'Eine Nachricht aus einem anderen Chat erscheint als Karte oben rechts.';

  @override
  String get penPanel => 'Zeichnen auf dem Bildschirm';

  @override
  String get penStart => 'Auf dem Bildschirm zeichnen (Strg+Umschalt+D)';

  @override
  String get penStop => 'Zeichnen auf dem Bildschirm beenden';

  @override
  String get penDone => 'Fertig';

  @override
  String get callControlPanel => 'Bildschirmsteuerung';

  @override
  String get controlMouse => 'Maus';

  @override
  String get controlKeyboard => 'Tastatur';

  @override
  String get controlSystem => 'Systemfenster';

  @override
  String get controlSystemNote =>
      'Eingabeaufforderung, PowerShell, Registrierungs-Editor, Task-Manager und Tastenkombinationen mit Win bleiben gesperrt. Sie lassen sich einzeln freigeben.';

  @override
  String controlSystemAsk(String name, String what) {
    return '$name bittet um Zugriff: $what';
  }

  @override
  String get controlSystemWarning =>
      'Über Systemfenster lässt sich alles auf deinem Computer ändern oder löschen. Erlaube es nur, wenn du dieser Person vertraust und siehst, was passiert.';

  @override
  String get controlSystemOne => 'Nur dieses Fenster';

  @override
  String get controlSystemAll => 'Alles bis zum Ende';

  @override
  String get controlSystemIsClosed => 'Systemfenster sind gesperrt.';

  @override
  String get controlSystemIsOpen =>
      'Systemfenster sind bis zum Ende der Steuerung frei.';

  @override
  String controlSystemOneOpen(String what) {
    return 'Ein Fenster ist frei: $what.';
  }

  @override
  String controlClosed(String what) {
    return 'Für die Steuerung gesperrt: $what';
  }

  @override
  String get controlClosedAsk => 'Um Zugriff bitten';

  @override
  String get controlClosedWaiting => 'Warten auf Antwort…';

  @override
  String controlClosedRefused(String what) {
    return 'Zugriff nicht erlaubt: $what';
  }

  @override
  String get systemCommandLine => 'Eingabeaufforderung';

  @override
  String get systemPowerShell => 'PowerShell';

  @override
  String get systemTerminal => 'Terminal';

  @override
  String get systemRegistry => 'Registrierungs-Editor';

  @override
  String get systemTaskManager => 'Task-Manager';

  @override
  String get systemManagement => 'Computerverwaltung';

  @override
  String get systemRun => 'Ausführen';

  @override
  String get systemWinKey => 'Tastenkombinationen mit Win';

  @override
  String get controlEmergency => 'Notstopp: zweimal Esc oder Strg+Alt+Esc';

  @override
  String get settingsSectionConnection => 'Verbindung';

  @override
  String get qualityExcellent => 'ausgezeichnet';

  @override
  String get qualityGood => 'gut';

  @override
  String get qualityPoor => 'schlecht';

  @override
  String get qualityLost => 'Verbindung verloren';

  @override
  String get qualityUnknown => 'noch unbekannt';

  @override
  String get statVoice => 'Sprache';

  @override
  String get statNoCall =>
      'Du bist in keinem Anruf. Tritt einem Sprachkanal bei, um hier Ping und Verluste zu sehen.';

  @override
  String get statPing => 'Ping';

  @override
  String get statQuality => 'Verbindungsqualität';

  @override
  String get statLoss => 'Verlust';

  @override
  String get statJitter => 'Jitter';

  @override
  String get statCodec => 'Codec';

  @override
  String get statTraffic => 'Upload / Download';

  @override
  String get statVideoOut => 'Dein Video';

  @override
  String get statVideoIn => 'Eingehendes Video';

  @override
  String get statChat => 'Chat';

  @override
  String get statState => 'Zustand';

  @override
  String get statConnected => 'Verbunden';

  @override
  String get statReconnecting => 'Neu verbinden…';

  @override
  String get statServer => 'Serveradresse';

  @override
  String get statServerSection => 'Server (nur Admins sehen das)';

  @override
  String get statLoading => 'Server wird gefragt…';

  @override
  String get statUptime => 'Laufzeit';

  @override
  String get statCpu => 'Prozessorlast';

  @override
  String get statMemory => 'Arbeitsspeicher';

  @override
  String get statMemoryApp => 'Vom Messenger belegt';

  @override
  String get statDisk => 'Freier Speicherplatz';

  @override
  String get statFiles => 'Dateien in Chats';

  @override
  String get statOnline => 'Online / in Anrufen';

  @override
  String get statUsers => 'Benutzer / Nachrichten';

  @override
  String get statOpen => 'Verbindungsstatistik';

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
    return '$v %';
  }

  @override
  String statKbps(int up, int down) {
    return '$up / $down kbit/s';
  }

  @override
  String statOf(String a, String b) {
    return '$a von $b';
  }

  @override
  String statUptimeValue(int d, int h, int m) {
    return '$d T $h Std. $m Min.';
  }

  @override
  String get codeTitle => 'Verschlüsselungscode';

  @override
  String get codeHintCall =>
      'Vergleiche diese Emojis mündlich mit den anderen. Sind sie bei allen gleich, hört nur ihr das Gespräch.';

  @override
  String get codeHintSecret =>
      'Vergleiche diese Emojis mit der anderen Person auf anderem Weg. Sind sie gleich, könnt nur ihr beide den Chat lesen.';

  @override
  String get windowOpenMini => 'Minifenster über allen Programmen';

  @override
  String get callMutedByAdmin => 'Von einem Admin stummgeschaltet';

  @override
  String get callMuteForAll => 'Für alle stummschalten';

  @override
  String get callUnmuteForAll => 'Stummschaltung aufheben';

  @override
  String get leaveCallTitle => 'Du bist in einem Anruf';

  @override
  String get leaveCallText => 'Ein Kontowechsel beendet den Anruf.';

  @override
  String get leaveCallStay => 'Bleiben';

  @override
  String get leaveCallGo => 'Anruf verlassen und wechseln';

  @override
  String floatingSoundOnly(String name) {
    return '$name: nur Ton';
  }

  @override
  String get floatingShow => 'Bild anzeigen';

  @override
  String get floatingHide => 'Bild ausblenden, nur Ton';

  @override
  String get floatingOpen => 'Anruf öffnen';

  @override
  String get callLogTitle => 'Anruf';

  @override
  String get callLogNoAnswer => 'Keine Antwort';

  @override
  String get callLogMissed => 'Verpasster Anruf';

  @override
  String get callLogOutgoing => 'Ausgehender Anruf';

  @override
  String get callLogIncoming => 'Eingehender Anruf';

  @override
  String get callLogWithoutMe => 'Ein Anruf ohne dich';

  @override
  String get callLogAgain => 'Erneut anrufen';

  @override
  String durationHours(int h, int m) {
    return '$h Std. $m Min.';
  }

  @override
  String durationMinutes(int m, int s) {
    return '$m Min. $s s';
  }

  @override
  String durationSeconds(int s) {
    return '$s s';
  }

  @override
  String get spellNone => 'Keine Vorschläge';

  @override
  String get spellLearn => 'Zum Wörterbuch hinzufügen';

  @override
  String get fieldCut => 'Ausschneiden';

  @override
  String get fieldPaste => 'Einfügen';

  @override
  String get fieldSelectAll => 'Alles auswählen';

  @override
  String get sendSpoiler => 'Als Spoiler senden';

  @override
  String get ttlCustom => 'Eigene Zeit…';

  @override
  String get ttlTitle => 'Selbstlöschende Nachricht';

  @override
  String get ttlHours => 'Stunden';

  @override
  String get ttlMinutes => 'Minuten';

  @override
  String get ttlSeconds => 'Sekunden';

  @override
  String ttlHint(String ttl) {
    return 'Verschwindet $ttl nach dem Öffnen';
  }

  @override
  String get ttlRange => 'Von 1 Sekunde bis 23:59:59';

  @override
  String get ttlDone => 'Fertig';

  @override
  String get scheduledSendNow => 'Jetzt senden';

  @override
  String scheduledMore(int count) {
    return 'Noch $count';
  }

  @override
  String get dropHint => 'Lass die Dateien los, um sie zu senden';

  @override
  String get attachSpoiler => 'Unter einem Spoiler verbergen';

  @override
  String get attachSpoilerHint =>
      'Das Bild oder Video bleibt unscharf, bis man darauf drückt';

  @override
  String get attachDisappearing => 'Selbstlöschende Nachricht';

  @override
  String get attachDisappearingHint =>
      'Die andere Person öffnet sie per Druck, dann beginnt der Countdown';

  @override
  String get imageCopied => 'Bild kopiert';

  @override
  String get imageCopyFailed => 'Das Bild konnte nicht kopiert werden';

  @override
  String get imageCopy => 'Bild kopieren';

  @override
  String get fileSaveAs => 'In Downloads speichern';

  @override
  String get spoilerHint => 'Spoiler';

  @override
  String get videoSound => 'Ton';

  @override
  String get videoExpand => 'Vollbild';

  @override
  String get stickerMake => 'Sticker daraus machen';

  @override
  String get stickerCopy => 'Sticker in mein Paket kopieren';

  @override
  String get msgReaders => 'Gelesen von';

  @override
  String msgReadAt(String when) {
    return 'Gelesen $when';
  }

  @override
  String get msgNotRead => 'Noch nicht gelesen';

  @override
  String get msgReactions => 'Reaktionen';

  @override
  String whenToday(String time) {
    return 'heute um $time';
  }

  @override
  String get readersNone => 'Noch hat es niemand gelesen';

  @override
  String msgOpenHidden(String ttl) {
    return 'Zum Öffnen drücken · verschwindet in $ttl';
  }

  @override
  String get msgForwardedHidden => 'Weitergeleitete Nachricht';

  @override
  String get draftLabel => 'Entwurf:';

  @override
  String get msgForwardSearch => 'Chat suchen';

  @override
  String get msgForwardHide => 'Autor verbergen';

  @override
  String msgForwardSend(int count) {
    return 'Weiterleiten an $count';
  }

  @override
  String get stickerToPack => 'Paket';

  @override
  String get stickerEmoji => 'Emoji';

  @override
  String get stickerMakeTitle => 'Neuer Sticker';

  @override
  String get stickerPickFirst => 'Wähle ein Bild';

  @override
  String get stickerBadImage => 'Das Bild ist nicht lesbar';

  @override
  String get stickerPickImage => 'Bild wählen';

  @override
  String get stickerOutline => 'Weiße Umrandung';

  @override
  String get stickerOutlineHint =>
      'Am besten für Bilder mit transparentem Hintergrund';

  @override
  String get stickerNamePack => 'Gib dem neuen Paket einen Namen';

  @override
  String get stickerTelegram => 'Paket aus Telegram';

  @override
  String get stickerTelegramTitle => 'Sticker aus Telegram';

  @override
  String get stickerTelegramHint =>
      'Füge den Link zu einem Paket ein. Alle seine Sticker, auch animierte, werden zu deinem Paket.';

  @override
  String get stickerTelegramLink => 'Link zum Paket';

  @override
  String get stickerTelegramImport => 'Importieren';

  @override
  String get stickerRecent => 'Zuletzt verwendet';

  @override
  String get stickerRecentRemove => 'Aus „Zuletzt verwendet“ entfernen';

  @override
  String get stickerFavorites => 'Favoriten';

  @override
  String get stickerFavoriteAdd => 'Zu Favoriten hinzufügen';

  @override
  String get stickerFavoriteRemove => 'Aus Favoriten entfernen';

  @override
  String get stickerFavoritesEmpty =>
      'Füge Sticker über ihr Menü zu den Favoriten hinzu, und sie erscheinen hier.';

  @override
  String stickerFavoritesFull(int max) {
    return 'Es passen $max Lieblingssticker hinein. Entferne einige, um neue hinzuzufügen.';
  }

  @override
  String get stickerTelegramUpdate => 'Aus Telegram aktualisieren';

  @override
  String get stickerTelegramUpdated => 'Paket aktualisiert';

  @override
  String get stickerTelegramSame =>
      'Das Paket hat sich in Telegram nicht geändert';

  @override
  String get stickerAdd => 'Sticker hinzufügen';

  @override
  String get statusBusyFeminine => 'Beschäftigt';

  @override
  String contactRequestTitle(String name) {
    return 'Kontaktanfrage: $name';
  }

  @override
  String get contactRequestNote => 'Nachricht zur Anfrage';

  @override
  String get contactRequestNoteHint =>
      'Zum Beispiel: Hallo, hier ist Anna von der Arbeit';

  @override
  String contactRequestNoteLimit(int max) {
    return 'Optional, bis zu $max Zeichen';
  }

  @override
  String get contactRequestSend => 'Anfrage senden';

  @override
  String get contactAdded => 'Zu Kontakten hinzugefügt';

  @override
  String get contactWants => 'Möchte dich zu den Kontakten hinzufügen';

  @override
  String contactsBlockAsk(String name) {
    return '$name kann dir nicht mehr schreiben und dich nicht anrufen. In den Kontakten lässt sich die Blockierung aufheben.';
  }

  @override
  String get friendInviteTitle => 'Kontakteinladung';

  @override
  String friendInviteAsk(String address) {
    return '$address zu den Kontakten hinzufügen?';
  }

  @override
  String get memberMakeAdmin => 'Zum Admin machen';

  @override
  String get memberRemoveAdmin => 'Adminrechte entziehen';

  @override
  String get memberAllowInvite => 'Einladen erlauben';

  @override
  String get memberDenyInvite => 'Einladen verbieten';

  @override
  String get memberAllowChannels => 'Kanäle erstellen erlauben';

  @override
  String get memberDenyChannels => 'Kanäle erstellen verbieten';

  @override
  String get memberKickSpace => 'Vom Server entfernen';

  @override
  String get memberKickGroup => 'Aus der Gruppe entfernen';

  @override
  String get memberKickTitle => 'Mitglied entfernen';

  @override
  String memberKickAsk(String name, String room) {
    return '$name aus „$room“ entfernen?';
  }

  @override
  String get memberKick => 'Entfernen';

  @override
  String get roleInviter => 'darf einladen';

  @override
  String get roleChannelMaker => 'darf Kanäle erstellen';

  @override
  String get deletePasswordNeeded => 'Gib dein Kontopasswort ein';

  @override
  String get deletePasswordWrong => 'Falsches Passwort';

  @override
  String get deletePassword => 'Kontopasswort';

  @override
  String get deleteForbidden => 'Löschen kann nur der Besitzer';

  @override
  String get deleteGroup => 'Gruppe löschen';

  @override
  String get deleteSpace => 'Server löschen';

  @override
  String get deleteChannel => 'Kanal löschen';

  @override
  String get deleteChat => 'Chat löschen';

  @override
  String get deleteAction => 'Löschen';

  @override
  String deleteGroupAsk(String name) {
    return 'Die Gruppe „$name“ und alle ihre Nachrichten verschwinden für alle Mitglieder. Das lässt sich nicht rückgängig machen.';
  }

  @override
  String deleteSpaceAsk(String name) {
    return 'Der Server „$name“, alle seine Kanäle und Nachrichten verschwinden für alle Mitglieder. Das lässt sich nicht rückgängig machen.';
  }

  @override
  String deleteChannelAsk(String name) {
    return 'Der Kanal „$name“ und seine Nachrichten verschwinden für alle. Das lässt sich nicht rückgängig machen.';
  }

  @override
  String deleteChatAsk(String name) {
    return 'Den Chat mit $name löschen? Er verschwindet von allen deinen Geräten.';
  }

  @override
  String deleteForBoth(String name) {
    return 'Auch für $name löschen';
  }

  @override
  String groupLeaveAsk(String name) {
    return 'Die Gruppe „$name“ verlassen? Zurückkehren kannst du nur, wenn man dich wieder hinzufügt.';
  }

  @override
  String roomDeletedBy(String who, String title) {
    return '$who: Chat „$title“ gelöscht';
  }

  @override
  String birthdayTodayHint(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '🎂 Heute haben Geburtstag: $names!',
      one: '🎂 Heute hat $names Geburtstag!',
    );
    return '$_temp0';
  }

  @override
  String get proposeTitle => 'Mitglied vorschlagen';

  @override
  String get proposeText =>
      'Du darfst auf diesen Server nicht einladen. Wähle, wen du vorschlägst, der Besitzer oder ein Admin entscheidet.';

  @override
  String get proposeNobody => 'Alle deine Kontakte sind schon auf dem Server';

  @override
  String get proposeAction => 'Vorschlagen';

  @override
  String get proposeDone => 'Vorgeschlagen';

  @override
  String get proposalsTitle => 'Vorgeschlagene Mitglieder';

  @override
  String proposalsCount(int count) {
    return 'Vorgeschlagene Mitglieder: $count';
  }

  @override
  String get proposalsNone => 'Keine Vorschläge';

  @override
  String proposalBy(String name) {
    return 'Vorgeschlagen von $name';
  }

  @override
  String spaceMenuProposals(int count) {
    return 'Servermenü · Vorschläge: $count';
  }

  @override
  String get channelAccess => 'Wer den Kanal sieht';

  @override
  String channelAccessOf(String name) {
    return 'Wer den Kanal „$name“ sieht';
  }

  @override
  String get channelAccessHint =>
      'Nur Admins und die Personen, die du ankreuzt, sehen den Kanal';

  @override
  String get channelAccessNobody =>
      'Auf dem Server gibt es bisher nur Admins, sie sehen alles';

  @override
  String get personCommonHidden =>
      'Diese Person verbirgt gemeinsame Gruppen und Server';

  @override
  String get privacyHideCommon => 'Gemeinsame Gruppen und Server verbergen';

  @override
  String get privacyHideCommonDescription =>
      'Andere sehen in deinem Profil nicht, welche Gruppen ihr teilt';

  @override
  String get profileRealName => 'Vor- und Nachname';

  @override
  String get profileRealNameHint =>
      'Darüber findet man dich in der Suche. In Chats erscheinen sie nur, wenn du es unten erlaubst.';

  @override
  String get profileFirstName => 'Vorname';

  @override
  String get profileLastName => 'Nachname';

  @override
  String get profileColor => 'Namensfarbe';

  @override
  String get profileColorHint =>
      'In Gruppen und auf Servern hat dein Name diese Farbe';

  @override
  String get profileColorPick => 'Farbe wählen';

  @override
  String get profileColorReset => 'Übliche Farbe wiederherstellen';

  @override
  String get profileGender => 'Geschlecht';

  @override
  String get profileGenderHint =>
      'Nur du siehst es. Manche Sprachen wählen danach die Wortendungen.';

  @override
  String get profileGenderNone => 'Nicht angegeben';

  @override
  String get profileGenderMale => 'Männlich';

  @override
  String get profileGenderFemale => 'Weiblich';

  @override
  String trayUnread(String app, int count) {
    return '$app — ungelesen: $count';
  }

  @override
  String unreadCount(int count) {
    return 'Ungelesen: $count';
  }

  @override
  String get fileReveal => 'Im Ordner anzeigen';

  @override
  String p2pDone(String name) {
    return 'Datei „$name“ heruntergeladen';
  }

  @override
  String get mutedTitle => 'Stummgeschaltete Chats';

  @override
  String get mutedEmpty =>
      'Benachrichtigungen sind in allen Chats eingeschaltet.';

  @override
  String get mutedEnable => 'Einschalten';

  @override
  String mutedChannel(String space, String channel) {
    return '$space — $channel';
  }

  @override
  String get storageDownloads => 'Downloads';

  @override
  String get storageDownloadsHint =>
      'Hier werden Dateien und Anrufaufnahmen gespeichert';

  @override
  String get storageDownloadsOpen => 'Downloads öffnen';

  @override
  String get storageFull =>
      'Dein Platz auf dem Server ist aufgebraucht: Neue Dateien werden erst gesendet, wenn du alte löschst.';

  @override
  String get storageAlmostFull =>
      'Dein Platz auf dem Server ist fast voll. Lösche Überflüssiges unter „Meine Dateien“.';

  @override
  String get storagePlaceAll => 'Überall';

  @override
  String get storagePlaceOther => 'Sticker, Avatare und anderes';

  @override
  String get storagePlaceGone => 'Ein Chat, den es nicht mehr gibt';

  @override
  String storagePlaceSize(String name, String size) {
    return '$name — $size';
  }

  @override
  String get storageFilterAll => 'Alle';

  @override
  String get storageFilterMedia => 'Medien';

  @override
  String get storageFilterFiles => 'Dateien';

  @override
  String get storageOrderOldest => 'Älteste zuerst';

  @override
  String get storageNothing => 'Zu diesem Filter passt nichts.';

  @override
  String storageSelectAll(int count) {
    return 'Alle auswählen ($count)';
  }

  @override
  String get roomStorage => 'Meine Dateien in diesem Chat';

  @override
  String get logTitle => 'App-Protokoll';

  @override
  String get logHint =>
      'Start, Verbindung, Anrufe, Fehler. Ohne Nachrichtentexte, Adressen sind verborgen. Wird nur mit deiner Meldung gesendet.';

  @override
  String get logOpen => 'Protokoll anzeigen';

  @override
  String storageAge(String age) {
    String _temp0 = intl.Intl.selectLogic(age, {
      'week': 'Älter als eine Woche',
      'month': 'Älter als ein Monat',
      'quarter': 'Älter als drei Monate',
      'year': 'Älter als ein Jahr',
      'other': 'Gesamte Zeit',
    });
    return '$_temp0';
  }

  @override
  String get themeGroupSidebar => 'Chatliste links';

  @override
  String get themeGroupPanel => 'Untere Leiste: Profil und Anruf';

  @override
  String get themeGroupBubbles => 'Nachrichtenblasen';

  @override
  String get themeGroupComposer => 'Nachrichtenfeld';

  @override
  String get themeGroupMembers => 'Mitglieder rechts';

  @override
  String get themeGroupMenu => 'Menü';

  @override
  String get themeGroupWindow => 'Fenster und Einstellungen';

  @override
  String get themeGroupPalette => 'Gemeinsame Palette';

  @override
  String get themeGroupPaletteHint =>
      'Diese Farben ändern viele Stellen auf einmal. Willst du nur eine Sache ändern, suche sie in den Gruppen oben.';

  @override
  String get themeElSidebar => 'Hintergrund der Chatliste';

  @override
  String get themeElSearch => 'Suchfeld';

  @override
  String get themeElPanel => 'Hintergrund der Flächen';

  @override
  String get themeElComposer => 'Hintergrund des Nachrichtenfelds';

  @override
  String get themeElMembers => 'Hintergrund der Mitgliederliste';

  @override
  String get themeElMenu => 'Hintergrund des Menüs';

  @override
  String get themeElWindow => 'Hintergrund der Fenster';

  @override
  String get themeElRowHover => 'Chat unter dem Mauszeiger';

  @override
  String get themeElRowActive => 'Ausgewählter Chat';

  @override
  String get themeEditorDone => 'Fertig';

  @override
  String get themeEditorHint =>
      'Dieses Fenster kannst du verschieben und einklappen. Die App daneben ändert sich sofort, und die Stelle, die eine Gruppe färbt, bekommt eine Umrandung.';

  @override
  String get toolExpand => 'Ausklappen';

  @override
  String get toolCollapse => 'Einklappen';

  @override
  String get toolCancel => 'Schließen ohne zu speichern';

  @override
  String get previewButton => 'Taste';

  @override
  String get previewLink => 'Link';

  @override
  String get previewChatSelected => 'Ausgewählter Chat';

  @override
  String get previewChatHover => 'Chat unter dem Mauszeiger';

  @override
  String get previewChat => 'Gewöhnlicher Chat';

  @override
  String get previewHello => 'Hallo!';

  @override
  String get previewMyName => 'Mein Name';

  @override
  String get previewName => 'Anna';

  @override
  String get previewMessage => 'Gewöhnliche Nachricht';

  @override
  String get previewTheirs => 'Nachricht der anderen Person';

  @override
  String get previewTyped => 'Eingegebener Text';

  @override
  String get previewHint => 'Hinweis im leeren Feld';

  @override
  String get previewSend => 'Senden';

  @override
  String get previewMenuItem => 'Antworten';

  @override
  String get previewMenuHover => 'Kopieren';

  @override
  String get previewWindowTitle => 'Fenstertitel';

  @override
  String get previewWindowText => 'Text im Fenster';

  @override
  String get previewField => 'Eingabefeld';

  @override
  String get previewMineBubble => 'Meine Nachricht';

  @override
  String get msgUnselect => 'Auswahl aufheben';

  @override
  String get msgSelectCancel => 'Auswahl abbrechen';

  @override
  String get penMouse => 'Normale Maus, ohne Zeichnen (Esc)';

  @override
  String get adminTitle => 'Serververwaltung';

  @override
  String get adminOverview => 'Auslastung';

  @override
  String get adminSettings => 'Einstellungen';

  @override
  String get adminUsers => 'Personen';

  @override
  String get adminServers => 'Server';

  @override
  String get adminSettingsHint =>
      'Nach dem Speichern startet der Server neu, die Verbindung ist einige Sekunden weg. Domain, HTTPS und Anrufe ändert man über die Installation.';

  @override
  String get adminSave => 'Speichern';

  @override
  String get adminSaved => 'Einstellungen gespeichert';

  @override
  String adminRejected(String reason) {
    return 'Der Server hat die Einstellung abgelehnt: $reason';
  }

  @override
  String get adminSecretSet =>
      'Gesetzt. Gib einen neuen Wert ein, um ihn zu ersetzen';

  @override
  String get adminUserSearch => 'Nach Namen suchen';

  @override
  String get adminIsAdmin => 'Admin';

  @override
  String get adminBlocked => 'Anmeldung gesperrt';

  @override
  String adminRegistered(String date) {
    return 'seit $date';
  }

  @override
  String get adminGiveRights => 'Zum Server-Admin machen';

  @override
  String get adminRemoveRights => 'Adminrechte entziehen';

  @override
  String get adminBlock => 'Anmeldung sperren';

  @override
  String get adminUnblock => 'Anmeldung freigeben';

  @override
  String adminBlockTitle(String name) {
    return 'Anmeldung für $name sperren?';
  }

  @override
  String get adminBlockText =>
      'Die Person wird auf allen Geräten abgemeldet und kann sich erst wieder anmelden, wenn du es freigibst. Ihre Chats bleiben.';

  @override
  String get adminServersHint =>
      'Server lernen einander von selbst kennen. Zuverlässigen geben sie verschlüsselte Kontokopien zur Aufbewahrung. Wenn du mehrere Server hast, markiere sie auf jedem als vertrauenswürdig.';

  @override
  String get adminBackedUp => 'Personen mit Reservekopie';

  @override
  String get adminMirrorsHere => 'Hier aufbewahrte Kopien für andere';

  @override
  String get adminServerDomain => 'Domain eines anderen Servers';

  @override
  String get adminServerAdd => 'Bekannt machen';

  @override
  String adminServerAdded(String domain) {
    return 'Server $domain hinzugefügt';
  }

  @override
  String get adminServersEmpty => 'Noch keine anderen Server bekannt';

  @override
  String get adminServerUp => 'online';

  @override
  String adminServerDown(String time) {
    return 'antwortet nicht seit $time';
  }

  @override
  String get adminServerOpen => 'offene Registrierung';

  @override
  String get adminServerMirrors => 'bewahrt Kopien auf';

  @override
  String get adminServerTelegram => 'hilft mit Stickern';

  @override
  String get adminServerTrusted => 'vertrauenswürdig';

  @override
  String get adminServerTrust => 'Vertrauen';

  @override
  String get adminServerUntrust => 'Nicht mehr vertrauen';

  @override
  String get adminServerTrustNew => 'Das ist mein Server, ihm vertrauen';

  @override
  String adminServerTrustDone(String domain) {
    return '$domain ist jetzt vertrauenswürdig. Markiere dort auch diesen Server: Vertrauen gilt nur in eine Richtung.';
  }

  @override
  String adminServerUntrustDone(String domain) {
    return '$domain ist nicht mehr vertrauenswürdig';
  }

  @override
  String get backupServerSearching =>
      'Noch kein passender Server, es gibt keine Kopie';

  @override
  String get backupServerAuto => 'Automatisch wählen';

  @override
  String get backupServerAutoOn => 'Der Reserveserver wird automatisch gewählt';

  @override
  String outageNoBackup(String since) {
    return 'Der Server antwortet nicht seit $since. Das Konto hat keinen Reserveserver. Der Verlauf ist verfügbar, neue Nachrichten werden gesendet, sobald der Server zurück ist.';
  }

  @override
  String outageReady(String since, String server) {
    return 'Der Server antwortet nicht seit $since. Du kannst auf dem Reserveserver $server weitermachen.';
  }

  @override
  String outageBackupSilent(String since, String server) {
    return 'Der Server antwortet nicht seit $since, der Reserveserver $server auch nicht. Prüfe dein Netzwerk.';
  }

  @override
  String get outageMove => 'Zum Reserveserver wechseln';

  @override
  String get outageMoveTitle => 'Wechsel zum Reserveserver';

  @override
  String outageMoveHelp(String server) {
    return 'Das Konto geht auf $server weiter. Deine Kontakte erfahren die neue Adresse von selbst, und die früheren Chats bleiben auf diesem Gerät lesbar. Gib dein aktuelles Passwort ein.';
  }

  @override
  String get outageNoCopy => 'Dieser Server hat keine Kopie des Kontos';

  @override
  String get chatArchived =>
      'Chats vom bisherigen Server. Sie sind schreibgeschützt.';

  @override
  String get setName => 'Servername';

  @override
  String get setNameHelp => 'Die Benutzer sehen ihn.';

  @override
  String get setRegistration => 'Registrierung';

  @override
  String get setRegistrationHelp =>
      'Wer auf dem Server ein Konto erstellen darf.';

  @override
  String get setInvite => 'Servercode';

  @override
  String get setInviteHelp =>
      'Damit registriert sich das erste Konto. Alle anderen kommen mit Einmal-Einladungen.';

  @override
  String get setFileMax => 'Größte Datei, MB';

  @override
  String get setFileMaxHelp =>
      'Größere Dateien werden direkt zwischen Personen gesendet.';

  @override
  String get setFileQuota => 'Platz pro Person, MB';

  @override
  String get setFileQuotaHelp =>
      'Wie viele Dateien eine Person insgesamt hochladen darf. 0 bedeutet kein Limit.';

  @override
  String get setDiskReserve => 'Freizuhaltender Speicherplatz, MB';

  @override
  String get setDiskReserveHelp =>
      'Bleibt weniger frei, werden neue Dateien abgelehnt, Nachrichten funktionieren weiter. 0 bedeutet keine Reserve.';

  @override
  String get setStun => 'STUN-Server';

  @override
  String get setStunHelp =>
      'Helfen beim direkten Senden von Dateien, host:port durch Kommas getrennt. Leer: nur das lokale Netzwerk.';

  @override
  String get setAdmins => 'Server-Admins';

  @override
  String get setAdminsHelp =>
      'Namen durch Kommas getrennt. Leer: der zuerst registrierte Benutzer.';

  @override
  String get setTelegramToken => 'Token des Telegram-Bots';

  @override
  String get setTelegramTokenHelp =>
      'Erlaubt den Import von Stickerpaketen per Link. Das Token gibt es bei @BotFather.';

  @override
  String get setTelegramProxy => 'Proxy für Telegram';

  @override
  String get setTelegramProxyHelp =>
      'Falls Telegram vom Server aus nicht erreichbar ist: socks5h://host:port oder http://host:port.';

  @override
  String get setTelegramShare => 'Sticker für andere Server';

  @override
  String get setTelegramShareHelp =>
      'Telegram-Pakete für Server laden, die Telegram nicht erreichen.';

  @override
  String get setSeeds => 'Erste bekannte Server';

  @override
  String get setSeedsHelp =>
      'Über sie lernt der Server die anderen kennen. Domains durch Kommas getrennt.';

  @override
  String get setFederation => 'Verbindung zu anderen Servern';

  @override
  String get setFederationHelp =>
      'Ohne sie kann man nur innerhalb dieses Servers schreiben.';

  @override
  String get setFederationDeny => 'Verbotene Server';

  @override
  String get setFederationDenyHelp => 'Domains durch Kommas getrennt.';

  @override
  String get setFederationAllow => 'Nur diese Server';

  @override
  String get setFederationAllowHelp =>
      'Wenn nicht leer, gibt es nur mit ihnen eine Verbindung. Domains durch Kommas getrennt.';

  @override
  String get setTrusted => 'Vertrauenswürdige Server';

  @override
  String get setTrustedHelp =>
      'Deine anderen Server. Zwischen ihnen gibt es keine Anfragelimits, sie sind die erste Wahl für Sicherungskopien und teilen Sticker aus Telegram. Trage dort auch diesen Server ein. Domains durch Kommas getrennt.';

  @override
  String get setFederationPeers => 'Bekannte Server zeigen';

  @override
  String get setFederationPeersHelp =>
      'Hilft anderen Servern und neuen Personen, das Netz zu finden.';

  @override
  String get setMirrors => 'Kopien fremder Konten aufbewahren';

  @override
  String get setMirrorsHelp =>
      'Der Server wird zur Reserve für Personen von anderen Servern. Die Kopien sind verschlüsselt.';

  @override
  String get setRelay => 'Relay für Heimcomputer';

  @override
  String get setRelayHelp =>
      'Macht Server auf Heim-PCs aus dem Internet erreichbar.';

  @override
  String get setRelayDomain => 'Relay-Domain';

  @override
  String get setRelayDomainHelp => 'Leer: die Domain des Servers.';

  @override
  String get setRelayMax => 'Server über das Relay';

  @override
  String get setRelayMaxHelp =>
      'Wie viele Heimserver gleichzeitig arbeiten können.';

  @override
  String get setDirectory => 'Liste offener Server';

  @override
  String get setDirectoryHelp =>
      'Eine signierte Liste von Servern mit offener Registrierung veröffentlichen.';

  @override
  String get setReportsTo => 'Wer Meldungen bekommt';

  @override
  String get setReportsToHelp =>
      'Ein Name auf diesem Server oder eine Adresse name@domain. Jeder hier darf dieser Person schreiben, und nur sie kann die Meldungen lesen. Leer: Eine Meldung lässt sich nur als Datei speichern.';

  @override
  String get setCallMbit => 'Leitung für Anrufe, Mbit/s';

  @override
  String get setCallMbitHelp =>
      'Übertragungen über den Server teilen sie sich und senken die Qualität, bevor sie voll ist. 0: keine Grenze.';

  @override
  String get setExtensions => 'Katalog der Erweiterungen';

  @override
  String get setExtensionsHelp =>
      'Hier veröffentlichen Leute ihre Erweiterungen für alle.';

  @override
  String get languageTitle => 'Sprache';

  @override
  String get languageSystem => 'Wie im System';

  @override
  String get languagePick => 'Wähle deine Sprache';

  @override
  String get serversImageHelper =>
      'Leer lassen, um den fertigen Server zu verwenden';

  @override
  String get languageName => 'Deutsch';

  @override
  String get languageContinue => 'Weiter';

  @override
  String get decimalPoint => ',';

  @override
  String get monthsShort =>
      'Jan.,Feb.,März,Apr.,Mai,Juni,Juli,Aug.,Sept.,Okt.,Nov.,Dez.';

  @override
  String dateShort(int day, int month, String dd, String mm, String name) {
    return '$dd.$mm.';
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
    return '„$text“';
  }

  @override
  String get inviteOnceText =>
      'Jeder Link gilt für eine Person: Sie registriert sich damit und erscheint sofort in deinen Kontakten. Deine Gäste können niemanden einladen.';

  @override
  String get inviteOnceAdminText =>
      'Jeder Link gilt für eine Person: Sie registriert sich damit und erscheint sofort in deinen Kontakten. Deine Gäste können genauso andere einladen, deren Gäste aber nicht.';

  @override
  String get inviteOnceCreate => 'Einmal-Link erstellen';

  @override
  String get inviteOnceUnused => 'Noch nicht benutzt';

  @override
  String get inviteOnceDelete => 'Link zurückziehen';

  @override
  String get inviteOnceLimit =>
      'Zu viele unbenutzte Links. Ziehe nicht benötigte zurück';

  @override
  String get inviteContactText =>
      'Der Link fügt euch gegenseitig hinzu, wenn dein Freund schon ein Konto hat. Neue Leute einladen können auf diesem Server nur der Administrator und die von ihm Eingeladenen.';

  @override
  String updateTitle(String version) {
    return 'Version $version ist verfügbar';
  }

  @override
  String updateText(String version) {
    return 'Installiert ist $version. Das Update dauert weniger als eine Minute, die App startet von selbst neu.';
  }

  @override
  String get updateCall => 'Du bist in einem Anruf: Er wird unterbrochen.';

  @override
  String get updateLater => 'Diese Version starten';

  @override
  String get updateNow => 'Aktualisieren';

  @override
  String updateDownloading(int percent) {
    return 'Wird geladen: $percent %';
  }

  @override
  String updateBar(String version) {
    return 'Neue Version $version verfügbar';
  }

  @override
  String get updateCheck => 'Nach Updates suchen';

  @override
  String get updateChecking => 'Suche nach Updates…';

  @override
  String get updateLatest => 'Du hast die neueste Version';

  @override
  String updateVersion(String version) {
    return 'Version $version';
  }

  @override
  String get updateFailed =>
      'Das Update ist fehlgeschlagen. Versuche es erneut oder lade die neue Version von der Website und entpacke sie über diese.';

  @override
  String get updateOpenPage => 'Website öffnen';

  @override
  String get pickTitle => 'Wann senden';

  @override
  String get pickTime => 'Uhrzeit';

  @override
  String get pickTimeWrong => 'Zum Beispiel 18:30';

  @override
  String get settingHighPassSlope => 'Steilheit';

  @override
  String hertz(String value) {
    return '$value Hz';
  }

  @override
  String milliseconds(String value) {
    return '$value ms';
  }

  @override
  String get settingMicEq => 'Equalizer';

  @override
  String get settingMicEqDescription =>
      'Zeigt, welche Frequenzen das Mikrofon gerade aufnimmt, und dämpft die unerwünschten.';

  @override
  String get micEqSound => 'Mikrofon';

  @override
  String get micEqResult => 'Was andere hören';

  @override
  String get micEqNoise => 'Dauerrauschen';

  @override
  String get micEqHint =>
      'Klicke in das Diagramm, um einen Punkt zu setzen, und ziehe ihn: nach unten wird die Frequenz leiser, nach oben lauter. Das Mausrad über einem Punkt ändert die Breite, ein Doppelklick entfernt ihn.';

  @override
  String get micEqWidth => 'Breite';

  @override
  String get micEqRemove => 'Punkt entfernen';

  @override
  String get micEqClear => 'Alle Punkte entfernen';

  @override
  String get addressCopied => 'Adresse kopiert';

  @override
  String get profilePhoto => 'Profilfoto';

  @override
  String get profileNickname => 'Spitzname';

  @override
  String get profileNicknameEmoji => 'Emoji hinzufügen';

  @override
  String get profileShowRealName => 'Vor- und Nachnamen anzeigen';

  @override
  String get profileShowRealNameHint =>
      'Alle sehen sie: in Chats, Gruppen und in der Suche.';

  @override
  String get profileNameLook => 'So sieht der Name aus';

  @override
  String get profileNamePreview => 'Andere sehen';

  @override
  String get settingsSectionHotkeys => 'Tastenkürzel';

  @override
  String get hotkeysNote =>
      'Ein einfacher Buchstabe oder eine Ziffer wirkt nicht, während du tippst.';

  @override
  String get hotkeysShareNote =>
      'Kombinationen mit Strg oder Alt und F1–F12 wirken auch über anderen Programmen: Stimme und Übertragung während eines Anrufs, Zeichnen, solange du deinen Bildschirm teilst, die des Systems immer.';

  @override
  String get hotkeyNone => 'Nicht belegt';

  @override
  String get hotkeyPress => 'Taste drücken…';

  @override
  String get hotkeyRemove => 'Taste entfernen';

  @override
  String get hotkeyHold => 'Solange gedrückt';

  @override
  String get hotkeyToggle => 'Ein und aus';

  @override
  String get hotkeysModeNote =>
      'Eine Taste wirkt, solange du sie hältst, oder sie schaltet um. Solange die Mikrofontaste gehalten wird, ist es umgekehrt: Ein ausgeschaltetes Mikrofon ist an, bis du loslässt.';

  @override
  String get stickerSend => 'Senden';

  @override
  String get peopleAdd => 'Personen hinzufügen';

  @override
  String get peopleAdded => 'Hinzugefügt';

  @override
  String get peopleAllInside => 'Alle deine Kontakte sind bereits hier';

  @override
  String get peopleNoContacts => 'Du hast noch keine Kontakte';

  @override
  String get peopleFromContacts => 'Aus Kontakten';

  @override
  String get peopleByLink => 'Per Link';

  @override
  String get accountDeletedName => 'Gelöschtes Konto';

  @override
  String get chatPeerDeleted =>
      'Dieses Konto wurde gelöscht. Der Chat ist schreibgeschützt.';

  @override
  String get accountDelete => 'Konto löschen';

  @override
  String get accountDeleteHint =>
      'Endgültig und auf allen Geräten. Es kann nicht wiederhergestellt werden.';

  @override
  String accountDeleteText(String address) {
    return 'Profil, Kontakte, Einstellungen, Schlüssel und „Gespeichertes“ werden gelöscht, und niemand kann den Namen $address wieder verwenden.\n\nAndere behalten die Chats mit dir, können dort aber nicht mehr schreiben. Deine Gruppen und Server gehen an den ranghöchsten Admin oder sonst an das dienstälteste Mitglied; solche ohne andere Personen werden gelöscht.';
  }

  @override
  String get accountDeleteErase =>
      'Auch alle meine Nachrichten und Dateien bei allen löschen';

  @override
  String get accountDeleteEraseHint =>
      'Sonst bleiben sie mit „Gelöschtes Konto“ gekennzeichnet. Gerade ausgeschaltete Server holen es nach. Was andere auf ihrem Computer gespeichert haben, bleibt.';

  @override
  String get accountDeleteOld =>
      'Der Server ist dafür zu alt. Aktualisiere ihn zuerst.';

  @override
  String get callToGrid => 'Zu den anderen verkleinern';

  @override
  String get callSideBySide => 'Nebeneinander';

  @override
  String get callStripHide => 'Andere ausblenden';

  @override
  String get callStripShow => 'Andere anzeigen';

  @override
  String get spaceInviteTitle => 'Einladung auf einen Server';

  @override
  String get spaceInviteOpen => 'Server öffnen';

  @override
  String get spaceInviteSent => 'Einladung gesendet';

  @override
  String proposalForward(String name) {
    return 'Du kennst diese Person nicht, daher ging die Einladung an $name zum Weiterleiten';
  }

  @override
  String get msgSelectText => 'Text auswählen';

  @override
  String get attachMedia => 'Foto oder Video';

  @override
  String get attachFile => 'Datei';

  @override
  String get callChannel => 'Laufender Anruf';

  @override
  String get voiceRecord => 'Sprachnachricht aufnehmen';

  @override
  String get voiceNoMicrophone =>
      'Das Mikrofon funktioniert nicht. Prüfen Sie, ob es angeschlossen ist und Apps es verwenden dürfen.';

  @override
  String get voiceTextShow => 'Als Text';

  @override
  String get voiceTextHide => 'Ausblenden';

  @override
  String get voiceTextReading => 'Wird in Text umgewandelt…';

  @override
  String get voiceTextNone => '(Keine Sprache erkannt)';

  @override
  String speechDownloading(String done, String size) {
    return 'Spracherkennung wird geladen, $done von $size';
  }

  @override
  String get speechDownloadFailed =>
      'Die Spracherkennung wurde nicht geladen. Prüfen Sie das Internet und versuchen Sie es erneut.';

  @override
  String get settingsSectionVoiceMessages => 'Sprachnachrichten';

  @override
  String get settingShowVoiceText => 'Text sofort anzeigen';

  @override
  String get settingShowVoiceTextDescription =>
      'Sprachnachrichten werden zu Text, wenn Sie einen Chat öffnen.';

  @override
  String get speechTitle => 'Spracherkennung';

  @override
  String speechHere(String size) {
    return 'Geladen, $size.';
  }

  @override
  String speechLater(String size) {
    return 'Nicht geladen. Kommt von selbst mit dem ersten Text, $size.';
  }

  @override
  String get speechNote =>
      'Der Text entsteht auf Ihrem Gerät: Die Aufnahme wird nirgendwohin gesendet, und die andere Person sieht es nicht. Sprachen: Russisch, Ukrainisch und Englisch.';

  @override
  String get videoNote => 'Videonachricht';

  @override
  String get videoNoteRecord => 'Videonachricht aufnehmen';

  @override
  String get videoNoteStart => 'Aufnahme starten';

  @override
  String get videoNoteStop => 'Stoppen';

  @override
  String get videoNoteAgain => 'Neu aufnehmen';

  @override
  String videoNoteUpTo(String time) {
    return 'bis $time';
  }

  @override
  String get videoNoteIdle => 'Die Aufnahme läuft noch nicht';

  @override
  String get videoNoteGoing => 'Aufnahme läuft';

  @override
  String get videoNoteCheck => 'Vor dem Senden ansehen';

  @override
  String get videoNoteFailed =>
      'Das Video konnte nicht aufgenommen werden. Prüfe Kamera und Mikrofon.';

  @override
  String get sharedVoice => 'Sprache';

  @override
  String get voiceMessage => 'Sprachnachricht';

  @override
  String get voiceHold =>
      'Zum Aufnehmen gedrückt halten, danach anhören und senden';

  @override
  String get voiceSlide => 'Nach links: abbrechen';

  @override
  String get voiceDenied => 'Erlaube das Mikrofon in den Telefoneinstellungen';

  @override
  String get attachCamera => 'Kamera';

  @override
  String get settingStayConnected => 'Auch geschlossen verbunden bleiben';

  @override
  String get settingStayConnectedDescription =>
      'Nachrichten und Anrufe kommen auch an, wenn Koksha geschlossen ist. Das System zeigt dazu eine stille Zeile, der Akku hält etwas kürzer.';

  @override
  String get connectionActive => 'Koksha ist verbunden';

  @override
  String get connectionChannel => 'Verbindung';

  @override
  String get ringChannel => 'Eingehende Anrufe';

  @override
  String get micCalWeak =>
      'Das Mikrofon ist sehr leise. Koksha verstärkt es, aber der Klang wird sauberer, wenn du den Pegel in den Systemeinstellungen oder an der Soundkarte erhöhst.';

  @override
  String get micCalOverload =>
      'Das Mikrofon ist zu laut, der Klang übersteuert. Senke den Pegel in den Systemeinstellungen oder an der Soundkarte und kalibriere erneut.';

  @override
  String get chatSearch => 'In diesem Chat suchen';

  @override
  String get chatSearchOlder => 'Älteres Ergebnis';

  @override
  String get chatSearchNewer => 'Neueres Ergebnis';

  @override
  String get chatSearchList => 'Alle Ergebnisse';

  @override
  String get chatSearchFromAnyone => 'Von: allen';

  @override
  String chatSearchFrom(String name) {
    return 'Von: $name';
  }

  @override
  String get chatSearchSender => 'Wessen Nachrichten';

  @override
  String get chatSearchAnyone => 'Alle';

  @override
  String get chatSearchAnyDate => 'Beliebiges Datum';

  @override
  String get chatSearchDates => 'Nachrichten welcher Tage';

  @override
  String get chatSearchDatesHint =>
      'Einen Tag wählen oder den ersten und den letzten.';

  @override
  String get chatSearchFailed =>
      'Ältere Nachrichten konnten nicht durchsucht werden.';

  @override
  String chatSearchCount(int index, String count) {
    return '$index von $count';
  }

  @override
  String get chatMedia => 'Medien und Dateien';

  @override
  String get chatMediaTitle => 'Medien, Dateien und Links';

  @override
  String updateTextPhone(String version, String size) {
    return 'Installiert ist $version. $size werden geladen, dann fragt Android nach der Installation.';
  }

  @override
  String get updateFailedPhone =>
      'Aktualisierung fehlgeschlagen. Versuche es erneut oder lade die neue Version von der Website.';

  @override
  String get settingsAdvanced => 'Erweiterte Einstellungen';

  @override
  String get settingMicDeessDescription =>
      'Dämpft scharfe Zischlaute, der Rest der Stimme bleibt unverändert.';

  @override
  String get micSampleRecord => 'Probe aufnehmen';

  @override
  String get micSampleAgain => 'Probe neu aufnehmen';

  @override
  String get micSampleRecording =>
      'Sprich 10 Sekunden wie im Anruf: erst mit normaler Stimme, dann einen Satz flüsternd und einen laut.';

  @override
  String get micSampleBroken =>
      'Die Probe konnte nicht abgespielt werden. Nimm sie neu auf.';

  @override
  String get micPresetStop => 'Stopp';

  @override
  String get micPresetNatural => 'Natürlich';

  @override
  String get micPresetEven => 'Gleichmäßig';

  @override
  String get micPresetStudio => 'Radiomoderator';

  @override
  String get micPresetNoisy => 'Lautes Zimmer';

  @override
  String get startFailed => 'Koksha konnte nicht starten';

  @override
  String startFailedText(String file) {
    return 'Installiere die neueste Version über diese: Konto und Chats bleiben erhalten. Hilft das nicht, steht der Grund im Protokoll: $file';
  }

  @override
  String get rackModuleOn => 'Einschalten';

  @override
  String get rackModuleOff => 'Ausschalten';

  @override
  String get rackPreset => 'Preset';

  @override
  String get rackPresetChanged => 'Von Hand geändert';

  @override
  String get rackPresetClean => 'Leerer Anfang';

  @override
  String get rackPresetSave => 'Als Preset speichern';

  @override
  String get rackPresetName => 'Name des Presets';

  @override
  String get rackPresetDelete => 'Preset löschen';

  @override
  String get rackSave => 'Speichern';

  @override
  String get rackCompare => 'Zwei Versionen vergleichen';

  @override
  String get rackSamplePlay => 'Meine Aufnahme abspielen';

  @override
  String get rackSampleNote =>
      'Die Aufnahme läuft mit der aktuellen Bearbeitung, jede Änderung ist sofort zu hören. Sie bleibt auf diesem Computer.';

  @override
  String get rackInput => 'Eingang';

  @override
  String get rackOutput => 'Ausgang';

  @override
  String rackDelay(String value) {
    return 'Die Bearbeitung verzögert um $value.';
  }

  @override
  String get rackGate => 'Gate';

  @override
  String get rackGateNote =>
      'Unter der Schwelle (Markierung auf dem Pegel oben) wird das Mikrofon leiser.';

  @override
  String get rackDeesser => 'De-Esser';

  @override
  String get rackThreshold => 'Schwelle';

  @override
  String get rackReduce => 'Absenkung';

  @override
  String get rackSilence => 'Stille';

  @override
  String get rackHold => 'Halten';

  @override
  String get rackAttack => 'Attack';

  @override
  String get rackRelease => 'Release';

  @override
  String get rackRatio => 'Ratio';

  @override
  String get rackKnee => 'Knie';

  @override
  String get rackMakeup => 'Makeup';

  @override
  String get rackCeiling => 'Obergrenze';

  @override
  String get rackFrequency => 'Frequenz';

  @override
  String get extTitle => 'Erweiterungen';

  @override
  String get extHint =>
      'Kleine Programme, die Aussehen und Verhalten von Koksha ändern. Jedes läuft für sich und darf nur, was du erlaubt hast.';

  @override
  String get extOfficial => 'Offiziell';

  @override
  String get extOwn => 'Eigene';

  @override
  String get extPublic => 'Von Nutzern';

  @override
  String get extOwnEmpty =>
      'Hier erscheinen Erweiterungen aus deinen Dateien. Nur du siehst sie.';

  @override
  String get extFromFile => 'Aus Datei installieren';

  @override
  String get extGuide => 'Anleitung für eigene';

  @override
  String get extHeld =>
      'Der letzte Start ist fehlgeschlagen, daher sind Erweiterungen angehalten.';

  @override
  String get extHeldRelease => 'Wieder einschalten';

  @override
  String extAsk(String name) {
    return '„$name“ erlauben?';
  }

  @override
  String get extAllow => 'Erlauben';

  @override
  String get extPermLook =>
      'Farben, Schrift und Hintergrund ändern, Effekte über der App zeigen';

  @override
  String get extPermVoice =>
      'Ändern, woher deine Stimme in Anrufen zu hören ist. Den Ton selbst bekommt sie nicht';

  @override
  String get extPermControl =>
      'Aussehen und Qualität der Fernsteuerung ändern und ihre Zahlen erhalten: Verzögerung, Größe, Geschwindigkeit. Sie kann die Steuerung nicht starten, nichts drücken und das Bild nicht sehen';

  @override
  String get extPermAction =>
      'Eine Nachricht erhalten, wenn du ihren Punkt im Menü dieser Nachricht wählst';

  @override
  String get extPermRead =>
      'Neue Nachrichten in den von dir gewählten Chats lesen';

  @override
  String get extPermReact => 'In deinem Namen in gewählten Chats reagieren';

  @override
  String get extPermSend => 'In deinem Namen in gewählten Chats schreiben';

  @override
  String extPermHosts(String hosts) {
    return 'Diese Seiten aufrufen: $hosts';
  }

  @override
  String get extPermNone =>
      'Nichts Besonderes: nur eigene Fenster und Einstellungen';

  @override
  String get extPermLeak =>
      'Sie liest Chats und geht ins Internet, der Text gewählter Chats kann also zu diesen Seiten gelangen. Wähle mit Bedacht.';

  @override
  String get extPermNever =>
      'Passwörter, Schlüssel, Dateien, die Chatliste und geheime Chats bekommen Erweiterungen nie.';

  @override
  String extProblem(String text) {
    return 'Hat sich abgeschaltet: $text';
  }

  @override
  String get extWantsMore =>
      'Die neue Version braucht andere Rechte. Schalte sie ein, um sie zu sehen.';

  @override
  String get extNoChats => 'Wähle die Chats, in denen sie arbeitet';

  @override
  String get extOptions => 'Optionen';

  @override
  String get extBack => 'Alle Erweiterungen';

  @override
  String get extChats => 'Wo sie arbeitet';

  @override
  String get extAllChats => 'In allen Chats';

  @override
  String get extChooseChats => 'Chats wählen';

  @override
  String extChatsCount(int count) {
    return 'Gewählt: $count';
  }

  @override
  String get extRights => 'Rechte';

  @override
  String get extJournal => 'Was sie getan hat';

  @override
  String get extJournalEmpty => 'Noch nichts';

  @override
  String extJournalFetch(String text) {
    return 'Anfrage an $text';
  }

  @override
  String extJournalSend(String text) {
    return 'Nachricht in: $text';
  }

  @override
  String extJournalReact(String text) {
    return 'Reaktion $text';
  }

  @override
  String extJournalError(String text) {
    return 'Fehler: $text';
  }

  @override
  String get extRemove => 'Löschen';

  @override
  String extRemoveAsk(String name) {
    return '„$name“ mit allem Gespeicherten löschen?';
  }

  @override
  String extVersion(String version) {
    return 'Version $version';
  }

  @override
  String extWindowOf(String name) {
    return 'Fenster der Erweiterung „$name“.';
  }

  @override
  String get extWindowSecrets => 'Hier keine Passwörter eingeben.';

  @override
  String extVia(String name) {
    return 'über „$name“';
  }

  @override
  String get extActionRefused =>
      'Diese Nachricht wird nicht an Erweiterungen gegeben';

  @override
  String get extAnyone => 'Alle';

  @override
  String get extNoteClose => 'Ausblenden';

  @override
  String errorExtension(String message) {
    return 'Die Erweiterung ist fehlgeschlagen: $message';
  }

  @override
  String get extGuideSaved =>
      'Die Anleitung ist gespeichert. Gib die Datei Claude und sage, welche Erweiterung du willst.';

  @override
  String get extCatalogue => 'Katalog';

  @override
  String get extCatalogueHint =>
      'Von anderen Leuten gemacht. Koksha prüft, dass die Datei wirklich vom Autor stammt, aber den Code hat niemand geprüft: Achte auf die verlangten Rechte.';

  @override
  String get extCatalogueNone =>
      'Dein Server hat keinen Katalog für Erweiterungen.';

  @override
  String get extCatalogueEmpty =>
      'Noch leer. Installiere deine eigene aus einer Datei und veröffentliche sie auf ihrer Seite.';

  @override
  String get extCatalogueSearch => 'Erweiterung suchen';

  @override
  String get extPublicEmpty =>
      'Hier erscheinen installierte Erweiterungen anderer Leute.';

  @override
  String get extNothingFound => 'Nichts gefunden';

  @override
  String get extInstall => 'Installieren';

  @override
  String get extInstalled => 'Installiert';

  @override
  String extUpdateTo(String version) {
    return 'Auf $version aktualisieren';
  }

  @override
  String get extWithdrawn =>
      'Der Administrator des Servers hat sie als schädlich zurückgezogen. Sie läuft nicht mehr.';

  @override
  String get extPublish => 'Für alle veröffentlichen';

  @override
  String get extPublishText =>
      'Die Datei und deine Adresse sehen Leute auf deinem Server und auf verbundenen Servern. Neue Versionen können du und von dir gewählte Helfer veröffentlichen.';

  @override
  String get extPublishAs => 'Als';

  @override
  String get extPublishMine => 'Meine Erweiterung';

  @override
  String extPublishFor(String name) {
    return 'Neue Version für $name';
  }

  @override
  String get extPublishDone => 'Veröffentlicht';

  @override
  String get extPublishOld =>
      'Diese oder eine neuere Version ist schon veröffentlicht. Erhöhe „version“ in der Datei.';

  @override
  String extPublishRefused(String text) {
    return 'Der Server hat sie nicht angenommen: $text';
  }

  @override
  String get extHelpers => 'Helfer';

  @override
  String extHelpersText(String name) {
    return 'Sie können neue Versionen von „$name“ veröffentlichen. Nur du kannst sie aus dem Katalog nehmen und Helfer ändern.';
  }

  @override
  String get extHelpersSearch => 'Name oder Adresse';

  @override
  String get extUnpublish => 'Aus dem Katalog nehmen';

  @override
  String extUnpublishAsk(String name) {
    return '„$name“ aus dem Katalog nehmen? Wer sie installiert hat, behält sie.';
  }

  @override
  String get extWithdraw => 'Als schädlich zurückziehen';

  @override
  String extWithdrawAsk(String name) {
    return '„$name“ zurückziehen? Sie wird für alle auf diesem Server abgeschaltet und kann hier nicht erneut veröffentlicht werden.';
  }

  @override
  String get cameraFlip => 'Front- oder Rückkamera';

  @override
  String get themeGroupCall => 'Anruf';

  @override
  String get themeElStage => 'Anrufbereich';

  @override
  String get themeElStageTile => 'Kachel des Teilnehmers';

  @override
  String get themeElHeader => 'Kopfzeile des Chats';

  @override
  String get themeElTitleBar => 'Titelleiste des Fensters';

  @override
  String get themeElOnTitleBar => 'Text in der Titelleiste';

  @override
  String get themeElBubbleTextMine => 'Text eigener Nachrichten';

  @override
  String get micMonitor => 'Mithören';

  @override
  String get micListenAlone =>
      'Andere im Anruf hören dich jetzt nicht: Für sie ist dein Mikrofon aus.';

  @override
  String get micMonitorOn =>
      'Du hörst dich, und andere im Anruf hören dich wie gewohnt.';

  @override
  String get rackModuleIsOff => 'Aus';

  @override
  String get lagTitle => 'Verzögerung der Übertragung';

  @override
  String get lagMine => 'Meine Übertragung';

  @override
  String get lagEncoding => 'Komprimieren';

  @override
  String get lagQueue => 'Warten auf das Senden';

  @override
  String get lagWay => 'Weg über den Server';

  @override
  String get lagWayDirect => 'Direkter Weg';

  @override
  String get lagBuffer => 'Puffer';

  @override
  String get lagDecoding => 'Entpacken';

  @override
  String get lagControl => 'Steuerung: von der Hand zum Bild';

  @override
  String get lagInput => 'Befehl: Netzwerk';

  @override
  String get lagApps => 'Befehl: beide Programme';

  @override
  String get lagDoing => 'Ausführung dort';

  @override
  String get lagBack => 'Bild zurück';

  @override
  String get lagInputLost => 'Verlorene Bewegungen';

  @override
  String get lagPicture => 'Bild';

  @override
  String get lagSize => 'Größe';

  @override
  String get lagSpeed => 'Tempo';

  @override
  String lagMbps(String speed) {
    return '$speed Mbit/s';
  }

  @override
  String get lagFreezes => 'Aussetzer';

  @override
  String get lagUnknown =>
      'Die andere Seite hat eine ältere Version: Ihr Teil ist unbekannt.';

  @override
  String get peopleHistory => 'Neuen Mitgliedern frühere Nachrichten zeigen';

  @override
  String get timelineClosed =>
      'Frühere Nachrichten werden lesbar, sobald jemand online ist, der sie hat.';

  @override
  String get msgEarlier => 'Frühere Nachricht';

  @override
  String get settingsSectionStream => 'Übertragung';

  @override
  String get settingsVideo => 'Kamera und Übertragung';

  @override
  String get settingsPersonal => 'Personalisierung';

  @override
  String get settingsGeneral => 'Allgemein';

  @override
  String get settingsProtection => 'Sicherheit und Privatsphäre';

  @override
  String get hotkeysVoice => 'Stimme';

  @override
  String get hotkeysDrawing => 'Zeichnen';

  @override
  String get hotkeysSystem => 'System und Benachrichtigungen';

  @override
  String get hotkeyMic => 'Mikrofon';

  @override
  String get hotkeyDeafen => 'Mikrofon und Kopfhörer';

  @override
  String get hotkeyStream => 'Übertragung starten oder beenden';

  @override
  String get hotkeyStreamPicture => 'Bild der Übertragung';

  @override
  String get hotkeyStreamSound => 'Ton der Übertragung';

  @override
  String get hotkeyWindow => 'Fenster zeigen oder verbergen';

  @override
  String fileSavedSize(String size) {
    return '$size · gespeichert';
  }

  @override
  String get fileGone => 'Die Datei ist nicht mehr dort';

  @override
  String get voiceVersion => 'Version der Verarbeitung';

  @override
  String get voiceNew => 'New';

  @override
  String get settingMicClicks => 'Maus- und Tastaturklicks entfernen';

  @override
  String get settingMicClicksDescription =>
      'Erkennt die Stimme und dämpft alles andere. Zwischen Wörtern ist nichts zu hören, beim Sprechen werden Klicks leiser. Die Stimme kann etwas weniger natürlich klingen.';

  @override
  String get settingAutoGain => 'Automatische Verstärkung';

  @override
  String get settingAutoGainMemory =>
      'Hält die Stimme gleich laut und merkt sich die passende Verstärkung für jedes Mikrofon';

  @override
  String get settingNoiseSuppressionDescription =>
      'Entfernt Hintergrundgeräusche: Lüfter, Tastatur, Straße';

  @override
  String get voiceLegacy => 'Legacy';

  @override
  String get voiceLevel => 'Stimmverarbeitung';

  @override
  String get voiceLevelNone => 'Keine';

  @override
  String get voiceLevelUsual => 'Standard';

  @override
  String get voiceLevelMost => 'Maximum';

  @override
  String get voiceLevelNoneNote =>
      'Der Ton bleibt, wie er ist. Für alle, die schon ein gutes Mikrofon und einen ruhigen Raum haben.';

  @override
  String get voiceLevelUsualNote =>
      'Entfernt Geräusche und gleicht die Lautstärke aus. Die Stimme klingt natürlich. Passt für die meisten.';

  @override
  String get voiceLevelMostNote =>
      'Entfernt Geräusche und gleicht die Lautstärke stärker aus. Für einen lauten Raum.';

  @override
  String get voiceStrengthOff => 'Aus';

  @override
  String get voiceStrengthOn => 'An';

  @override
  String get voiceStrengthMost => 'Max';

  @override
  String get voiceVolume => 'Lautstärke der Stimme';

  @override
  String get voiceVolumeNote =>
      'Funktioniert zusammen mit der automatischen Lautstärke.';

  @override
  String get voiceNoise => 'Rauschunterdrückung';

  @override
  String get voiceNoiseNote =>
      'Entfernt Raumgeräusche, Lüfter und fremde Töne. Belastet den Computer am meisten.';

  @override
  String get voiceEven => 'Kompression';

  @override
  String get voiceEvenNote =>
      'Macht laute Wörter leiser, damit die Sprache gleichmäßiger klingt.';

  @override
  String get voiceClicks => 'Klicks von Tastatur und Maus';

  @override
  String get voiceClicksNote => 'Entfernt Tippgeräusche und Klicks.';

  @override
  String get voiceWithNoise =>
      'Funktioniert zusammen mit der Rauschunterdrückung.';

  @override
  String get voiceDeclip => 'Übersteuerung ausbessern';

  @override
  String get voiceDeclipNote =>
      'Stellt abgeschnittene Spitzen der Welle wieder her, wenn das Mikrofon zu laut ist.';

  @override
  String get voiceGain => 'Automatische Lautstärke';

  @override
  String get voiceGainNote =>
      'Du bist mit jedem Mikrofon gleich laut zu hören. Die Lautstärke in den Systemeinstellungen ändert sich nicht.';

  @override
  String get voiceSilence => 'Stille zwischen den Wörtern';

  @override
  String get voiceSilenceNote =>
      'Dämpft den restlichen Hintergrund, solange du schweigst.';

  @override
  String get voiceReset => 'Wie vorher herstellen';

  @override
  String get voiceListenNote =>
      'Besser mit Kopfhörern. „Mich selbst hören“ schaltet dein Mikrofon für andere im Anruf aus, „Mithören“ lässt es an. Du hörst dich schon verarbeitet, daher etwas später.';

  @override
  String get voiceFormerOpen => 'Öffnen';

  @override
  String get voiceExtOff =>
      'Schalte die Erweiterung ein, dann erscheinen hier ihre Einstellungen.';

  @override
  String get voiceBroken =>
      'Die neuronale Rauschunterdrückung ist nicht gestartet, daher arbeitet die normale. Installiere die App neu.';

  @override
  String get voiceSlow =>
      'Der Computer kommt gerade nicht mit, daher arbeitet die normale Rauschunterdrückung. Die neuronale kommt von selbst zurück.';

  @override
  String get voiceSectionVolume => 'Lautstärke';

  @override
  String get phoneNoiseUsual => 'Normal';

  @override
  String get phoneNoiseNetwork => 'Neuronal';

  @override
  String get phoneNoiseOffNote => 'Alles um Sie herum ist zu hören.';

  @override
  String get phoneNoiseUsualNote =>
      'Wie bisher: entfernt gleichmäßiges Rauschen, etwa von einem Lüfter.';

  @override
  String get phoneNoiseNetworkNote =>
      'Wie in der App für Computer: entfernt Raumgeräusche und fremde Töne. Braucht mehr Akku. Kommt das Telefon nicht mit, schaltet es selbst auf die normale um.';

  @override
  String get phoneNoiseSlow =>
      'Das Telefon kommt nicht mit, daher arbeitet jetzt die normale Rauschunterdrückung.';

  @override
  String get phoneNoiseBroken =>
      'Die neuronale ist nicht gestartet, daher arbeitet jetzt die normale Rauschunterdrückung.';

  @override
  String get devicesTitle => 'Geräte';

  @override
  String devicesHint(String address) {
    return 'Wo $address geöffnet ist. Kennst du ein Gerät nicht, melde es ab und ändere das Passwort.';
  }

  @override
  String get devicesThis => 'dieses Gerät';

  @override
  String deviceLastSeen(String when) {
    return 'zuletzt online $when';
  }

  @override
  String get devicesAlone => 'Sonst nirgends geöffnet.';

  @override
  String get devicesEndAll => 'Auf allen anderen abmelden';

  @override
  String get devicesEndTitle => 'Auf diesem Gerät abmelden?';

  @override
  String devicesEndText(String name) {
    return 'Auf „$name“ musst du dich neu anmelden. Die Chats bleiben auf dem Server.';
  }

  @override
  String get devicesEndAllTitle => 'Auf allen anderen abmelden?';

  @override
  String get devicesEndAllText =>
      'Nur dieses Gerät bleibt. Auf den anderen musst du dich neu anmelden.';

  @override
  String get signInTitle => 'Anmeldung';

  @override
  String get passwordRowHint =>
      'Nach der Änderung musst du dich auf anderen Geräten neu anmelden.';

  @override
  String get passwordChange => 'Passwort ändern';

  @override
  String get passwordSubmit => 'Ändern';

  @override
  String get passwordCurrent => 'Aktuelles Passwort';

  @override
  String get passwordAgain => 'Neues Passwort noch einmal';

  @override
  String get passwordDiffers => 'Die neuen Passwörter stimmen nicht überein.';

  @override
  String get passwordChangeNote =>
      'Die Wiederherstellungsphrase funktioniert weiter. Auf anderen Geräten musst du dich neu anmelden.';

  @override
  String get passwordChanged => 'Passwort geändert';

  @override
  String get helpTitle => 'Hilfe';

  @override
  String get reportTitle => 'Fehler oder Idee melden';

  @override
  String get reportRowHint =>
      'Das Protokoll der letzten Minuten lässt sich anhängen.';

  @override
  String get reportOpen => 'Melden';

  @override
  String get reportBug => 'Fehler';

  @override
  String get reportIdea => 'Vorschlag';

  @override
  String get reportWhen => 'Wann es passiert ist';

  @override
  String get reportFiveMinutes => '5 Minuten';

  @override
  String get reportHalfHour => '30 Minuten';

  @override
  String get reportHour => '1 Stunde';

  @override
  String get reportWhatBug => 'Was ist passiert';

  @override
  String get reportWhatIdea => 'Was verbessern';

  @override
  String get reportHintBug => 'Was du getan hast und was schiefging';

  @override
  String get reportHintIdea => 'Was fehlt oder unpraktisch ist';

  @override
  String get reportShow => 'Zeigen, was gesendet wird';

  @override
  String get reportHide => 'Protokoll ausblenden';

  @override
  String get reportNoteBug =>
      'Gesendet werden die Beschreibung, die Versionen von App und System und das Protokoll. Es enthält keine Nachrichtentexte und Passwörter, Adressen sind durch * ersetzt.';

  @override
  String get reportNoteIdea =>
      'Gesendet werden nur die Beschreibung und die Versionen von App und System, ohne Protokoll.';

  @override
  String get reportNobody =>
      'Auf diesem Server erhält niemand Meldungen. Du kannst sie in eine Datei speichern und selbst weitergeben.';

  @override
  String get reportSave => 'In Datei speichern';

  @override
  String get reportSend => 'Senden';

  @override
  String get reportSent => 'Gesendet, danke';

  @override
  String get reportSentHint =>
      'Falls Details nötig sind, bekommst du eine Direktnachricht.';

  @override
  String get reportAgain => 'Noch eine';

  @override
  String get reportsTitle => 'Meldungen';

  @override
  String get reportsReceived => 'Erhaltene Meldungen';

  @override
  String get reportsReceivedHint =>
      'Nur du siehst diese Zeile: Meldungen dieses Servers kommen zu dir.';

  @override
  String get reportsOpen => 'Öffnen';

  @override
  String get reportsAll => 'Alle';

  @override
  String get reportsBugs => 'Fehler';

  @override
  String get reportsIdeas => 'Vorschläge';

  @override
  String get reportsEmpty => 'Noch nichts da';

  @override
  String get reportsPick => 'Auswählen';

  @override
  String reportsPickAll(int n) {
    return 'Alle auswählen ($n)';
  }

  @override
  String reportsPicked(int n) {
    return 'Ausgewählt: $n';
  }

  @override
  String get reportsExportAll => 'Alle exportieren';

  @override
  String reportsExportPicked(int n) {
    return 'Auswahl exportieren ($n)';
  }

  @override
  String get reportExport => 'Exportieren';

  @override
  String get reportWrite => 'Schreiben';

  @override
  String get reportJournal => 'Protokoll';

  @override
  String reportJournalFor(int n) {
    return 'Protokoll von $n Min.';
  }

  @override
  String get reportDelete => 'Löschen';

  @override
  String get reportDeleteTitle => 'Meldung löschen?';

  @override
  String get reportDeleteText =>
      'Sie verschwindet nur bei dir, auch aus dem Chat mit dieser Person.';

  @override
  String get serversOnVps => 'Auf einem VPS';

  @override
  String get hostFailed => 'Nicht gestartet';

  @override
  String hostLineRelay(String domain) {
    return '$domain, über das Internet';
  }

  @override
  String hostLineLocal(String domain) {
    return '$domain, nur mein Netzwerk';
  }

  @override
  String hostPortTaken(String port) {
    return 'Port $port ist von einem anderen Programm belegt. Koksha kann einen freien nehmen.';
  }

  @override
  String get hostTakeFreePort => 'Freien Port nehmen';

  @override
  String get hostPortHint => 'Einen freien wählen';

  @override
  String errorPortTaken(String port) {
    return 'Port $port ist von einem anderen Programm belegt. Gib einen anderen ein oder lass das Feld leer.';
  }

  @override
  String get hostDelete => 'Löschen';

  @override
  String get hostDeleteTitle => 'Server löschen?';

  @override
  String hostDeleteText(String name) {
    return '„$name“ und alles darauf (Konten, Nachrichten und Dateien) wird von diesem Computer gelöscht. Das lässt sich nicht rückgängig machen.';
  }

  @override
  String extSwitchOn(String name) {
    return '$name: aktiv';
  }

  @override
  String extSwitchPaused(String name) {
    return '$name: pausiert';
  }

  @override
  String get extWorks => 'Aktiv';

  @override
  String get extPaused => 'Pausiert';

  @override
  String get extSwitchMore => 'Weitere Erweiterungen';

  @override
  String get extShowSwitch => 'Schalter oben anzeigen';

  @override
  String get extShowSwitchPhone => 'Schalter im Seitenmenü anzeigen';

  @override
  String get extShowSwitchHint =>
      'Er pausiert die Erweiterung und setzt sie wieder fort.';

  @override
  String get rackOrder => 'Reihenfolge der Bearbeitung';

  @override
  String get rackOrderReset => 'Reihenfolge wiederherstellen';

  @override
  String get rackOrderNote =>
      'Module mit Punkten links lassen sich ziehen. Die Reparatur der Übersteuerung ist immer zuerst, der Limiter immer zuletzt.';

  @override
  String get rackMove => 'Ziehen, um die Reihenfolge zu ändern';

  @override
  String get rackOwn =>
      'Nur Ihre eigene Einstellung wirkt. Schalten Sie 🎚️ oben aus, und die übliche Bearbeitung kehrt zurück. Ihre Einstellung bleibt erhalten.';

  @override
  String get rackCleaning => 'Reinigung und Lautstärke';

  @override
  String get rackCleaningNote =>
      'Rauschen, Klicks und die Lautstärke der Stimme.';

  @override
  String get rackNetwork => 'Neuronales Netz';

  @override
  String get rackWayFresh => 'Neu';

  @override
  String get rackWayFormer => 'Früher';

  @override
  String get rackClean => 'Stärke';

  @override
  String get rackEven => 'Gleichmäßigkeit';

  @override
  String get rackTwoNoises =>
      'Zwei Rauschunterdrückungen sind an: das neuronale Netz und die nach Probe. Die Stimme kann dumpf klingen.';

  @override
  String get rackClicksNeedNetwork =>
      'Neue Klicks entfernt das neuronale Netz. Ohne es wirkt nur der frühere Weg.';

  @override
  String get rackExport => 'In eine Datei speichern';

  @override
  String get rackImport => 'Aus einer Datei laden';

  @override
  String rackImported(String name) {
    return 'Preset „$name“ geladen';
  }

  @override
  String get rackImportBroken => 'Das ist kein Mikrofon-Preset von Koksha';

  @override
  String get rackIsThere =>
      'Die Einstellungen sind im Bereich „Sprache und Mikrofon“.';

  @override
  String get reportMenu => 'Fehler melden';

  @override
  String get compactMode => 'Kompaktmodus';

  @override
  String get compactExit => 'App vergrößern';

  @override
  String get callOpen => 'Anruf öffnen';

  @override
  String get clipToCorner => 'In die Ecke';

  @override
  String get clipBack => 'Zurück in den Chat';

  @override
  String get clipInCorner => 'Läuft in der Ecke';

  @override
  String get voiceStop => 'Stoppen und anhören';

  @override
  String get voiceDelete => 'Aufnahme löschen';

  @override
  String get personTileCommon => 'Gemeinsame Gruppen';

  @override
  String get personTileCommonShort => 'Gemeinsam';

  @override
  String get personTileSound => 'Ton';

  @override
  String get personNoteMine => 'Meine Notiz';

  @override
  String personCommonWith(String name) {
    return 'Gemeinsam mit $name';
  }

  @override
  String get searchScope => 'Wo und von wem suchen';

  @override
  String get searchWhere => 'Wo';

  @override
  String get searchWho => 'Von wem';

  @override
  String get searchInAll => 'Überall';

  @override
  String get searchInDirect => 'Direktchats';

  @override
  String get searchInGroups => 'Gruppen';

  @override
  String get searchInServers => 'Server';

  @override
  String get searchInList => 'Chats und Server';

  @override
  String get searchPlaceHint => 'Chat oder Server';

  @override
  String get searchFromMe => 'Ich';

  @override
  String get reportsAnyState => 'Alle';

  @override
  String get reportsState => 'Status';

  @override
  String get reportWaiting => 'Wartet';

  @override
  String get reportWorking => 'In Arbeit';

  @override
  String get reportChecking => 'In Prüfung';

  @override
  String get reportPostponed => 'Verschoben';

  @override
  String get reportSolved => 'Gelöst';

  @override
  String get mentionedYou => 'Du wurdest erwähnt';

  @override
  String get mentionOnline => 'alle, die gerade online sind';

  @override
  String get mentionHere => 'alle mit Zugang zu diesem Kanal';

  @override
  String get mentionEveryone => 'alle Mitglieder';

  @override
  String get settingAway => 'Wenn Koksha minimiert ist';

  @override
  String get awayPopups => 'Pop-up-Benachrichtigungen';

  @override
  String get awayPopupsNote =>
      'Koksha zeigt sie selbst in der Bildschirmecke, auch wenn die Windows-Benachrichtigungen aus sind';

  @override
  String get awaySystem => 'Windows-Benachrichtigungen';

  @override
  String get awaySystemNote =>
      'Das System zeigt sie und bewahrt sie in seinem Info-Center auf';

  @override
  String get awayShow => 'Anzeigen';

  @override
  String get awayShowNote => 'Benachrichtigungen des Systems';

  @override
  String get awayShowPhoneNote => 'Benachrichtigungen des Telefons';

  @override
  String get awayNone => 'Nicht anzeigen';

  @override
  String get awayNoneNote =>
      'Ton, Zahl der ungelesenen Nachrichten und Blinken in der Taskleiste bleiben';

  @override
  String get awayNonePhoneNote =>
      'Ton und Zahl der ungelesenen Nachrichten bleiben';

  @override
  String get settingMentions => 'Erwähnungen';

  @override
  String get settingMentionsMe => 'Ich wurde erwähnt';

  @override
  String get settingMentionsMeDescription =>
      'Benachrichtigen, auch wenn der Chat stumm ist.';

  @override
  String get settingMentionsAll => 'An alle: @online, @here, @everyone';

  @override
  String get settingMentionsAllDescription =>
      'Wenn alle auf einmal gerufen werden.';

  @override
  String get roomMentionsMe => 'Erwähnungen von mir';

  @override
  String get roomMentionsAll => 'Erwähnungen aller';

  @override
  String settingHideConnection(String title) {
    return 'Benachrichtigung „$title“ ausblenden';
  }

  @override
  String settingHideConnectionDescription(String channel) {
    return 'Die Android-Einstellungen öffnen sich: Schalte dort „$channel“ aus. Nachrichten und Anrufe kommen weiterhin an.';
  }

  @override
  String get settingHideConnectionOpen => 'Öffnen';

  @override
  String get emojiCredit =>
      'Emojis: Noto Emoji von Google, Lizenzen OFL 1.1 und CC BY 4.0';

  @override
  String get extPermDrawings =>
      'Die Zeichnungen auf deiner Übertragung anderen Programmen auf diesem Computer zeigen';

  @override
  String get obsOff => 'Die Erweiterung ist aus, der Link funktioniert nicht.';

  @override
  String get obsLink => 'Link für OBS';

  @override
  String get obsCopy => 'Kopieren';

  @override
  String get obsCopied => 'Kopiert';

  @override
  String get obsChange => 'Link ändern';

  @override
  String get obsLinkHint =>
      'Der Link funktioniert nur auf diesem Computer und ändert sich nicht von selbst. Ändere ihn, falls Zuschauer ihn versehentlich gesehen haben.';

  @override
  String get obsBusy =>
      'Ein anderes Programm belegt die Adresse dieses Links. Ändere den Link und füge den neuen in OBS ein.';

  @override
  String get obsHow => 'So verbindest du';

  @override
  String get obsStep1 => 'Füge in OBS eine Quelle „Browser“ hinzu.';

  @override
  String get obsStep2 =>
      'Füge den Link ein und wähle dieselbe Größe wie beim Stream.';

  @override
  String get obsStep3 => 'Lege die Quelle über die Bildschirmaufnahme.';

  @override
  String get obsConnected => 'OBS ist verbunden';

  @override
  String get obsWaiting => 'OBS ist noch nicht verbunden';
}
