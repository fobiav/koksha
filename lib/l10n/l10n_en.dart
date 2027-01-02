// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'l10n.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class L10nEn extends L10n {
  L10nEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Koksha';

  @override
  String get navChats => 'Chats';

  @override
  String get navContacts => 'Contacts';

  @override
  String get navSettings => 'Settings';

  @override
  String get navShowcase => 'Component showcase';

  @override
  String get fieldShowPassword => 'Show or hide password';

  @override
  String get fieldClear => 'Clear';

  @override
  String get back => 'Back';

  @override
  String get close => 'Close';

  @override
  String get chatsTitle => 'Chats';

  @override
  String get chatsEmpty =>
      'No chats yet. Find someone in Contacts and write to them, or create a group.';

  @override
  String get chatPick => 'Pick a chat on the left';

  @override
  String get chatSaved => 'Saved messages';

  @override
  String get chatSavedHint => 'Notes and files for yourself';

  @override
  String get chatUntitled => 'Untitled';

  @override
  String get chatEmpty => 'No messages';

  @override
  String get linkOffline =>
      'No connection to the server. Messages will be sent once it is back';

  @override
  String get linkConnecting => 'Connecting…';

  @override
  String get timelineEmpty =>
      'No messages yet. Everything you write is encrypted on this device.';

  @override
  String get timelineError => 'Could not load messages';

  @override
  String membersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count members',
      one: '$count member',
    );
    return '$_temp0';
  }

  @override
  String get typingDm => 'typing…';

  @override
  String typingOne(String name) {
    return '$name is typing…';
  }

  @override
  String typingMany(int count) {
    return '$count people are typing…';
  }

  @override
  String get msgWaiting => 'Waiting for the decryption key…';

  @override
  String get msgUndecryptable => 'Could not decrypt the message';

  @override
  String get msgRedacted => 'Message deleted';

  @override
  String get msgMemberChange => 'Members changed';

  @override
  String get msgRoomRenamed => 'Group renamed';

  @override
  String get msgUnsupported => 'Unsupported event';

  @override
  String get msgFile => 'File';

  @override
  String get msgEdited => 'edited';

  @override
  String get msgFailed => 'not sent';

  @override
  String get roomPin => 'Pin';

  @override
  String get roomUnpin => 'Unpin';

  @override
  String get roomMute => 'Mute';

  @override
  String get roomMuteHour => 'For an hour';

  @override
  String get roomMute8h => 'For 8 hours';

  @override
  String get roomMuteDay => 'For a day';

  @override
  String get roomMuteForever => 'Forever';

  @override
  String get roomUnmute => 'Unmute';

  @override
  String get roomMarkUnread => 'Mark as unread';

  @override
  String get roomMarkRead => 'Mark as read';

  @override
  String get personAliasNote => 'Nickname and note';

  @override
  String get personAlias => 'Nickname (only you see it)';

  @override
  String get personNote => 'Note (only you see it)';

  @override
  String get msgReply => 'Reply';

  @override
  String get msgReplyQuote => 'Reply with quote';

  @override
  String get msgForward => 'Forward';

  @override
  String get msgSelect => 'Select';

  @override
  String msgForwardedFrom(String name) {
    return 'Forwarded from $name';
  }

  @override
  String get msgForwardTitle => 'Forward to…';

  @override
  String get msgForwarded => 'Forwarded';

  @override
  String msgSelectedCount(int count) {
    return 'Selected: $count';
  }

  @override
  String get msgDeleteSelected => 'Delete the selected messages?';

  @override
  String get msgCopied => 'Copied';

  @override
  String get fmtBold => 'Bold';

  @override
  String get fmtItalic => 'Italic';

  @override
  String get fmtUnderline => 'Underline';

  @override
  String get fmtStrike => 'Strikethrough';

  @override
  String get fmtCode => 'Code';

  @override
  String get fmtSpoiler => 'Spoiler';

  @override
  String get msgEdit => 'Edit';

  @override
  String get msgCopy => 'Copy';

  @override
  String get msgCopySelected => 'Copy selected text';

  @override
  String get msgDelete => 'Delete';

  @override
  String get msgDeleteForMe => 'Delete for me';

  @override
  String get msgDeleteForAll => 'Delete for everyone';

  @override
  String get msgRetry => 'Send again';

  @override
  String get msgDiscard => 'Delete draft';

  @override
  String memberJoined(String name) {
    return '$name joined the group';
  }

  @override
  String memberInvited(String name) {
    return '$name was invited';
  }

  @override
  String memberLeft(String name) {
    return '$name left the group';
  }

  @override
  String memberKicked(String name) {
    return '$name was removed from the group';
  }

  @override
  String roomRenamedTo(String who, String name) {
    return '$who renamed the group to “$name”';
  }

  @override
  String get composerHint => 'Message';

  @override
  String get composerSend => 'Send';

  @override
  String get composerAttach => 'Attach a file';

  @override
  String get composerEditing => 'Editing message';

  @override
  String composerReplyTo(String name, String text) {
    return 'Reply to $name: $text';
  }

  @override
  String get fileSave => 'Save';

  @override
  String fileSaved(String path) {
    return 'Saved: $path';
  }

  @override
  String get fileUnavailable => 'File unavailable';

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
  String get groupNew => 'New group';

  @override
  String get groupName => 'Name';

  @override
  String get groupPick => 'Who to add:';

  @override
  String get groupNoContacts => 'No contacts yet. You can add members later.';

  @override
  String get groupCreate => 'Create';

  @override
  String get groupCantAdd => 'You can only add people from your contacts';

  @override
  String get groupLeave => 'Leave group';

  @override
  String get membersTitle => 'Members';

  @override
  String get membersAdd => 'Add';

  @override
  String membersYou(String name) {
    return '$name (you)';
  }

  @override
  String get roleOwner => 'owner';

  @override
  String get roleAdmin => 'admin';

  @override
  String get contactsTitle => 'Contacts';

  @override
  String get contactsSearchHint => 'Name or name@server';

  @override
  String get contactsNotFound => 'Nobody found';

  @override
  String get contactsAdd => 'Add contact';

  @override
  String get contactsWrite => 'Message';

  @override
  String get contactsRequestSent => 'Request sent';

  @override
  String get contactsIncoming => 'Want to add you';

  @override
  String get contactsAccept => 'Accept';

  @override
  String get contactsDecline => 'Decline';

  @override
  String get contactsList => 'Contacts';

  @override
  String get contactsEmpty =>
      'Nobody here yet. Find someone by name or address and send a request.';

  @override
  String get contactsOutgoing => 'Your requests';

  @override
  String get contactsCancelRequest => 'Withdraw';

  @override
  String get contactsBlocked => 'Blocked';

  @override
  String get contactsUnblock => 'Unblock';

  @override
  String get contactsRemove => 'Remove from contacts';

  @override
  String get contactsBlock => 'Block';

  @override
  String get contactsMore => 'More';

  @override
  String get contactsForbidden => 'This action is not available';

  @override
  String get contactsNeedAccept =>
      'You can write after they accept your request';

  @override
  String get authRegister => 'Sign up';

  @override
  String get authLogin => 'Log in';

  @override
  String get authCancel => 'Cancel';

  @override
  String get authServer => 'Server';

  @override
  String get authServerHint => 'example.org';

  @override
  String get authServerOrLinkHint => 'example.org or an invite link';

  @override
  String get authServerApply => 'Done';

  @override
  String get authServerSearching => 'Looking for a server…';

  @override
  String authServerLine(String domain) {
    return 'Server: $domain';
  }

  @override
  String get authServerChange => 'Another server';

  @override
  String get authUsername => 'Name';

  @override
  String get authUsernameHint => 'Latin letters, digits, dot, _ and -';

  @override
  String authAddressPreview(String address) {
    return 'Your address: $address';
  }

  @override
  String get authInvite => 'Invite code';

  @override
  String get authInviteHint => 'The server owner gives it to you';

  @override
  String get authPassword => 'Password';

  @override
  String get authPasswordWarning =>
      'The password encrypts your key and never leaves this device. It cannot be recovered, so remember it.';

  @override
  String get authCreate => 'Create account';

  @override
  String get authNameTaken => 'This name is taken';

  @override
  String get authInviteWrong => 'The invite code is wrong or already used';

  @override
  String get authBadInput => 'Check the name and password';

  @override
  String get authLoginField => 'Name or address';

  @override
  String authLoginHint(String server) {
    return 'name or name@$server';
  }

  @override
  String get authWrongPassword => 'Wrong name or password';

  @override
  String get accountsTitle => 'Accounts';

  @override
  String accountsCurrent(String address) {
    return '$address · current';
  }

  @override
  String get accountsSwitch => 'Switch';

  @override
  String get accountsLogout => 'Log out';

  @override
  String get accountsAdd => 'Add account';

  @override
  String get errorInvalidUrl => 'This does not look like a server address';

  @override
  String get errorNetwork =>
      'The server is not responding. Check the address and your internet connection';

  @override
  String get errorNotKoksha => 'There is no Koksha server at this address';

  @override
  String errorApi(String code) {
    return 'The server returned an error: $code';
  }

  @override
  String get errorInvalidAddress =>
      'Invalid name. Use Latin letters, digits, dot, _ and -';

  @override
  String get errorCrypto => 'Could not decrypt the account key';

  @override
  String get errorRegistrationClosed => 'Sign-up is closed on this server';

  @override
  String get errorNoServer =>
      'No server is responding. Check your internet connection';

  @override
  String get errorIncompatible =>
      'The server version does not match this version of the app';

  @override
  String get errorRateLimited => 'Too many attempts. Wait a little';

  @override
  String get errorUnavailable =>
      'The other server is not responding right now. Try again later';

  @override
  String get errorUnauthorized =>
      'The session is no longer valid, log in again';

  @override
  String get errorGone => 'This account has moved to another server';

  @override
  String errorMovedTo(String address) {
    return 'This account has moved. New address: $address';
  }

  @override
  String get errorStorage => 'Could not open the data on this device';

  @override
  String get errorIo => 'Could not read or write the file';

  @override
  String get errorSshAuth =>
      'The VPS rejected the login, password or key. It must be root or a user with sudo';

  @override
  String get errorHostKeyChanged =>
      'The VPS key has changed since the last login. If you did not reinstall the system, stop here: someone may be impersonating it';

  @override
  String errorInstall(String details) {
    return 'Installation stopped: $details';
  }

  @override
  String get errorUnknown => 'Unknown error';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsSectionAppearance => 'Appearance';

  @override
  String get settingTheme => 'Theme';

  @override
  String get settingThemeDescription => 'Colours of the whole app';

  @override
  String get themeDark => 'Dark';

  @override
  String get themeGray => 'Gray';

  @override
  String get themeNight => 'Night';

  @override
  String get themeLight => 'Light';

  @override
  String get showcaseTitle => 'Component showcase';

  @override
  String get showcaseIntro =>
      'Every interface component in every theme. A new component appears here first.';

  @override
  String get showcaseSample => 'Sample text';

  @override
  String get showcasePrimary => 'Primary';

  @override
  String get showcaseSecondary => 'Secondary';

  @override
  String get showcaseDanger => 'Danger';

  @override
  String get showcaseGhost => 'Ghost';

  @override
  String get showcaseBusy => 'Loading';

  @override
  String get showcaseDisabled => 'Disabled';

  @override
  String get showcaseFieldError => 'Error text';

  @override
  String get settingsSectionNotifications => 'Notifications';

  @override
  String get settingsSectionDesktop => 'App';

  @override
  String get settingNotifyHide => 'Hide in notifications';

  @override
  String get settingNotifyHideDescription =>
      'Hidden things become dots. Put the mouse on a notification to read it.';

  @override
  String get settingNotifyHideSystem =>
      'The system shows notifications without the hidden things: “New message” instead of the text, Koksha instead of the name.';

  @override
  String get notifyHideNothing => 'Nothing';

  @override
  String get notifyHideText => 'Message';

  @override
  String get notifyHideAll => 'Everything';

  @override
  String get settingNotifyHideFromViewers => 'Hide from stream viewers';

  @override
  String get settingNotifyHideFromViewersDescription =>
      'You read notifications as usual, and viewers see only dots.';

  @override
  String get settingNotifyHideFromViewersSystem =>
      'While you share the screen, notifications say only “New message”.';

  @override
  String get notificationPicture => 'Photo';

  @override
  String get settingCloseToTray => 'Close to tray';

  @override
  String get settingCloseToTrayDescription =>
      'The close button hides the window, the app stays in the tray';

  @override
  String get settingAutostart => 'Start with the system';

  @override
  String get settingAutostartDescription => 'The app starts hidden in the tray';

  @override
  String get settingScreenAwake => 'Keep the screen on during a call';

  @override
  String get settingScreenAwakeDescription =>
      'The computer or the phone does not fall asleep while you are in a call.';

  @override
  String get profileTitle => 'Profile';

  @override
  String get profileSave => 'Save';

  @override
  String get profileDiscoverable => 'Let people find me by name';

  @override
  String get profileDiscoverableDescription =>
      'People on this and other servers will find you in search. Your full address always works';

  @override
  String get notificationNewMessage => 'New message';

  @override
  String get trayOpen => 'Open';

  @override
  String get trayQuit => 'Quit';

  @override
  String get notificationChannel => 'Messages';

  @override
  String get callStart => 'Call';

  @override
  String get callJoin => 'Join call';

  @override
  String get callIncoming => 'Incoming call';

  @override
  String callIncomingGroup(String name) {
    return '$name is calling';
  }

  @override
  String get callAccept => 'Accept';

  @override
  String get callDecline => 'Decline';

  @override
  String get callHangUp => 'Hang up';

  @override
  String get callMicOn => 'Turn microphone on';

  @override
  String get callMicOff => 'Turn microphone off';

  @override
  String get callCameraOn => 'Turn camera on';

  @override
  String get callCameraOff => 'Turn camera off';

  @override
  String get callConnecting => 'Connecting…';

  @override
  String get callWaitingKey => 'Getting the encryption key…';

  @override
  String get callWaiting => 'Waiting for an answer';

  @override
  String get callEncrypted => 'The call is encrypted';

  @override
  String get callYou => 'You';

  @override
  String callDeclinedBy(String name) {
    return '$name cannot answer';
  }

  @override
  String get settingsSectionCalls => 'Voice and microphone';

  @override
  String get settingsSectionSounds => 'Sounds';

  @override
  String get soundThemeTitle => 'Sound theme';

  @override
  String get soundThemeHint =>
      'A theme changes all sounds except your own files. Below, each one can be chosen separately.';

  @override
  String get soundThemeCalm => 'Calm';

  @override
  String get soundThemeNewYear => 'New Year';

  @override
  String get soundThemeAlien => 'Alien';

  @override
  String get soundThemeRetro => '8-bit';

  @override
  String get soundThemeDrops => 'Drops and birds';

  @override
  String get soundThemePiano => 'Piano';

  @override
  String get soundVolume => 'Volume of the app sounds';

  @override
  String get soundMessage => 'New message';

  @override
  String get soundRing => 'Incoming call';

  @override
  String get soundRingback => 'Waiting for an answer';

  @override
  String get soundJoin => 'Someone joined a call';

  @override
  String get soundLeave => 'Someone left a call';

  @override
  String get soundStreamStart => 'Someone started a stream';

  @override
  String get soundStreamStop => 'A stream ended';

  @override
  String get soundViewerJoin => 'Someone joined a stream';

  @override
  String get soundViewerLeave => 'Someone left a stream';

  @override
  String get soundSwitchOn => 'Microphone or sound on';

  @override
  String get soundSwitchOff => 'Microphone or sound off';

  @override
  String get soundUpdate => 'An update is ready';

  @override
  String get soundAsTheme => 'As in the theme';

  @override
  String get soundNone => 'No sound';

  @override
  String get soundPickFile => 'Choose a file…';

  @override
  String get soundListen => 'Listen';

  @override
  String get soundTooLarge => 'The file is too large, up to 10 MB is possible';

  @override
  String get settingNoiseSuppression => 'Noise suppression';

  @override
  String get settingMicDenoise => 'Remove recorded noise';

  @override
  String get settingMicDenoiseDescription =>
      'Record the constant noise of your room (a fan, hum) once, and it is cut out of the voice. Needs no neural network and hardly loads the computer.';

  @override
  String get micNoiseRecord => 'Record noise';

  @override
  String get micNoiseRecordAgain => 'Record noise again';

  @override
  String get micNoiseRecording => 'Recording, keep quiet for 4 seconds…';

  @override
  String get micNoiseFailed =>
      'Nothing was heard. Check that the right microphone is chosen and try again.';

  @override
  String get micNoiseReady =>
      'The noise of this microphone is recorded. Record it again if the noise or the microphone volume has changed.';

  @override
  String get micNoiseMissing =>
      'No noise recorded for this microphone yet. Press the button and keep quiet for 4 seconds.';

  @override
  String get micCalTitle => 'Microphone calibration';

  @override
  String get micCalOpen => 'Calibrate microphone';

  @override
  String get micCalNote =>
      'Records the noise of the room and tunes the volume to your usual voice, whisper and shout.';

  @override
  String micCalResult(String name, String level, String gain) {
    return '$name: $level, automatic gain $gain';
  }

  @override
  String micCalResultOff(String name, String level) {
    return '$name: $level';
  }

  @override
  String get micCalInCall => 'Not available during a call.';

  @override
  String get micCalIntro =>
      'The app will learn how your microphone sounds: it will record the noise of the room, then you will read a short text in your usual voice, whisper and shout. It takes about a minute. You can do it again at any time in “Voice and microphone”.';

  @override
  String get micCalStart => 'Start';

  @override
  String get micCalLater => 'Not now';

  @override
  String micCalStep(int step, int total) {
    return 'Step $step of $total';
  }

  @override
  String get micCalQuiet => 'Silence';

  @override
  String get micCalQuietText =>
      'Keep quiet for 4 seconds: the noise of the room will be recorded. You can remove it from your voice later in the microphone settings.';

  @override
  String get micCalNormal => 'Usual voice';

  @override
  String get micCalNormalText =>
      'Press “Record” and read the text the way you usually talk to friends.';

  @override
  String get micCalReadNormal =>
      'It was quiet in the city that morning. Shops were just opening, and the smell of fresh bread drifted down the street. I took my coffee, sat by the window and thought that a good day starts with a good talk.';

  @override
  String get micCalWhisper => 'Whisper';

  @override
  String get micCalWhisperText =>
      'Now read this in a whisper, as if someone is asleep nearby.';

  @override
  String get micCalReadWhisper =>
      'Quiet, please, the children are asleep. Let us talk softly and switch off the light in the hall.';

  @override
  String get micCalShout => 'Shout';

  @override
  String get micCalShoutText =>
      'Say this loudly, the way you do when a game gets heated.';

  @override
  String get micCalReadShout =>
      'Come here, quick! We won! I can\'t believe it, we really won!';

  @override
  String get micCalDone => 'Done';

  @override
  String get micCalDoneText =>
      'The microphone is tuned, automatic gain is on. Listen to yourself, preferably in headphones.';

  @override
  String get micCalFinish => 'Finish';

  @override
  String get micCalSkip => 'Skip step';

  @override
  String get micCalRecord => 'Record';

  @override
  String get micCalAgain => 'Try again';

  @override
  String get micCalListening => 'Listening…';

  @override
  String get micCalNothing =>
      'No voice was heard. Speak closer to the microphone or check that the right one is chosen.';

  @override
  String get micCalTooLoud =>
      'That was almost as loud as your usual voice. Try a quieter whisper.';

  @override
  String get micCalTooQuiet =>
      'That was almost as quiet as your usual voice. Try louder.';

  @override
  String get settingEchoCancellation => 'Echo cancellation';

  @override
  String get settingEchoCancellationDescription =>
      'Needed when others are heard through speakers';

  @override
  String get settingEchoCancellationPhone =>
      'Needed when the others are heard from the loudspeaker';

  @override
  String get settingHighPass => 'Low-frequency suppression';

  @override
  String get settingHighPassDescription => 'Removes low hum and desk knocks';

  @override
  String get callScreenShare => 'Share screen';

  @override
  String get callScreenStop => 'Stop sharing';

  @override
  String get callScreenPick => 'What to share';

  @override
  String get callScreenScreens => 'Screens';

  @override
  String get callScreenWindows => 'Windows';

  @override
  String get callScreenNone => 'Nothing to share';

  @override
  String get callScreenMinimized => 'Minimized';

  @override
  String get callScreenWillOpen =>
      'The window will open when the stream starts.';

  @override
  String get callScreenStart => 'Share';

  @override
  String get commonCancel => 'Cancel';

  @override
  String callScreenOf(String name) {
    return 'Stream ($name)';
  }

  @override
  String get callViewers => 'Watching';

  @override
  String zoomReset(int percent) {
    return '$percent% · Reset';
  }

  @override
  String get navServers => 'Koksha hosting';

  @override
  String get authOwnServer => 'Set up your own server';

  @override
  String get serversTitle => 'Own server';

  @override
  String get serversIntro =>
      'Your own server can run on any VPS with Debian or Ubuntu. You need its address, login and a password or SSH key. The password and key are never saved, the app asks for them again before an update or a backup.';

  @override
  String get serversInstall => 'Install on your server';

  @override
  String get serversRegister => 'Sign up on it';

  @override
  String get serversUpdate => 'Update';

  @override
  String get serversStatus => 'Check';

  @override
  String get serversBackup => 'Back up';

  @override
  String get serversCopyInvite => 'Copy code';

  @override
  String get serversInviteCopied => 'Code copied';

  @override
  String get serversRemove => 'Remove from the list';

  @override
  String get serversRemoveText =>
      'The server keeps running on the VPS, the app will simply forget about it.';

  @override
  String get serversMore => 'More';

  @override
  String get serversHost => 'VPS address';

  @override
  String get serversHostHint => 'IP or domain';

  @override
  String get serversPort => 'SSH port';

  @override
  String get serversUser => 'User';

  @override
  String get serversAuthPassword => 'Password';

  @override
  String get serversAuthKey => 'SSH key';

  @override
  String get serversPassword => 'Password';

  @override
  String get serversSecretHelper => 'Not saved, only needed for this task';

  @override
  String get serversKey => 'Private key';

  @override
  String get serversKeyHint =>
      'Contents of the key file, for example id_ed25519';

  @override
  String get serversKeyPick => 'Load from file';

  @override
  String get serversKeyPassphrase => 'Key passphrase, if any';

  @override
  String get serversNeedHost => 'Enter the VPS address';

  @override
  String get serversNeedUser => 'Enter the user';

  @override
  String get serversNeedPassword => 'Enter the password';

  @override
  String get serversNeedKey => 'Paste the key';

  @override
  String get serversNeedDomain => 'Enter the domain';

  @override
  String get serversBadPort => 'The port is a number from 1 to 65535';

  @override
  String get serversContinue => 'Continue';

  @override
  String get serversNext => 'Next';

  @override
  String get serversBack => 'Back';

  @override
  String get serversClose => 'Close';

  @override
  String get serversHide => 'Hide';

  @override
  String get serversHideHint =>
      'The installation continues, you can follow it in “Own server”.';

  @override
  String get serversConfirmKeyTitle => 'Check the server key';

  @override
  String get serversConfirmKeyText =>
      'This is the fingerprint of the VPS key. You can compare it in the hosting panel or by running ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub on the VPS. The app will remember it and warn you if it changes.';

  @override
  String get serversConfirmKey => 'The key is right';

  @override
  String get serversDetailSimple => 'Simple';

  @override
  String get serversDetailAdvanced => 'Advanced';

  @override
  String get serversDomain => 'Domain';

  @override
  String get serversDomainHelper =>
      'For an IP address a free sslip.io domain is filled in. Your own domain must point to this VPS.';

  @override
  String get serversAutoUpdate => 'Automatic updates';

  @override
  String get serversAutoUpdateDescription =>
      'Checks for a new release every night and returns to the previous one if it does not start';

  @override
  String get serversVoice => 'Calls';

  @override
  String get serversVoiceDescription =>
      'Installs LiveKit for voice and video on the same domain';

  @override
  String get serversGeneral => 'Installation';

  @override
  String get serversName => 'Server name';

  @override
  String get serversRegistration => 'Sign-up';

  @override
  String get serversRegInvite => 'By code';

  @override
  String get serversRegOpen => 'Open';

  @override
  String get serversRegClosed => 'Closed';

  @override
  String get serversRunMode => 'How to run it';

  @override
  String get serversRunDocker => 'Docker';

  @override
  String get serversRunSystemd => 'Without Docker';

  @override
  String get serversCaddy => 'Own web server with HTTPS';

  @override
  String get serversCaddyDescription =>
      'Caddy with a Let\'s Encrypt certificate. Turn it off if the VPS already has a web server: the server will then listen on the port below.';

  @override
  String get serversAppPort => 'Server port';

  @override
  String get serversMemLimit => 'Memory limit';

  @override
  String get serversImage => 'Own Docker image';

  @override
  String get serversBinaryUrl => 'Link to the server binary';

  @override
  String get serversBinaryUrlHelper =>
      'The koksha-server file for Linux. Leave empty for the latest release';

  @override
  String get serversSettings => 'Server settings';

  @override
  String get serversSettingsHelper => 'An empty field means the default value.';

  @override
  String get serversStart => 'Install';

  @override
  String get serversRunning => 'A task is already running on the server';

  @override
  String get serversStepCheck => 'Checking the VPS';

  @override
  String get serversStepDeps => 'Installing Docker and dependencies';

  @override
  String get serversStepFiles => 'Settings and files';

  @override
  String get serversStepBinary => 'Downloading the server';

  @override
  String get serversStepStart => 'Starting';

  @override
  String get serversStepWait => 'Waiting for the server to respond';

  @override
  String get serversStepBackup => 'Backup';

  @override
  String get serversStepDone => 'Done';

  @override
  String get serversJobInstall => 'Installation';

  @override
  String get serversJobUpdate => 'Update';

  @override
  String get serversJobStatus => 'Check';

  @override
  String get serversJobBackup => 'Backup';

  @override
  String get serversJobFailed => 'The task has stopped';

  @override
  String get serversCallsOn => 'Calls are on';

  @override
  String get serversCallsOff => 'Calls are off';

  @override
  String get serversLogShow => 'Show log';

  @override
  String get serversLogHide => 'Hide log';

  @override
  String serversLoginTitle(String target) {
    return 'Log in to $target';
  }

  @override
  String serversRemoveTitle(String domain) {
    return 'Remove $domain?';
  }

  @override
  String serversInstalled(String url) {
    return 'The server is running: $url';
  }

  @override
  String serversInvite(String code) {
    return 'Code for the first account: $code';
  }

  @override
  String serversBackupSaved(String path) {
    return 'Backup saved: $path';
  }

  @override
  String serversLine(String url, String login) {
    return '$url · login $login';
  }

  @override
  String get authBack => 'Back';

  @override
  String get authForgot => 'Forgot password?';

  @override
  String get authRestore => 'Home server gone? Restore on the backup one';

  @override
  String get authNewPassword => 'New password';

  @override
  String get recoverTitle => 'New password with the phrase';

  @override
  String get recoverHelp =>
      'Enter the account address and the 12-word recovery phrase. Other devices will be logged out.';

  @override
  String get recoverSubmit => 'Change password and log in';

  @override
  String get recoverWrongPhrase => 'The phrase does not match this account';

  @override
  String get restoreTitle => 'Restore on the backup server';

  @override
  String get restoreHelp =>
      'If your server has stopped working, the account can be brought back on the backup server. Your contacts will get the new address.';

  @override
  String get restoreServer => 'Backup server';

  @override
  String get restoreOldAddress => 'Previous address';

  @override
  String get restoreOldAddressHint => 'name@old.server';

  @override
  String get restoreByPassword => 'Old password';

  @override
  String get restoreByPhrase => 'Phrase';

  @override
  String get restoreOldPassword => 'Password of the old account';

  @override
  String get restoreNameHelp => 'Name on the backup server, may stay the same';

  @override
  String get restoreSubmit => 'Restore';

  @override
  String get restoreWrongSecret => 'The password or phrase does not match';

  @override
  String get restoreNoCopy => 'This server has no copy of that account';

  @override
  String get securityTitle => 'Security';

  @override
  String get securityContinue => 'Continue';

  @override
  String get securityWrongPassword => 'Wrong password';

  @override
  String get recoveryTitle => 'Recovery phrase';

  @override
  String get recoveryOn => 'On: you can set a new password with it';

  @override
  String get recoveryOff => 'Off: without the password the account is lost';

  @override
  String get recoveryEnable => 'Turn on';

  @override
  String get recoveryReplace => 'New phrase';

  @override
  String get recoveryDisable => 'Turn off';

  @override
  String get recoveryEnableNote =>
      'A new phrase needs your current password. The previous phrase, if any, will stop working.';

  @override
  String get recoveryDisableNote =>
      'Without the phrase a forgotten password cannot be recovered.';

  @override
  String get recoveryDisabled => 'Recovery phrase turned off';

  @override
  String get recoveryPhrase => 'Recovery phrase';

  @override
  String get recoveryPhraseHint => '12 words separated by spaces';

  @override
  String get recoveryPhraseOnce =>
      'Write these words down and keep them away from the device. They exist nowhere else and cannot be shown again.';

  @override
  String get recoveryCopy => 'Copy';

  @override
  String get recoveryCopied => 'Phrase copied';

  @override
  String get recoverySaved => 'I wrote it down';

  @override
  String get backupServerTitle => 'Backup server';

  @override
  String get backupServerNone => 'Not chosen, no copy is kept';

  @override
  String backupServerSynced(String server, String time) {
    return '$server, copy from $time';
  }

  @override
  String backupServerPending(String server) {
    return '$server, the copy has not arrived yet';
  }

  @override
  String get backupServerChoose => 'Choose';

  @override
  String get backupServerChange => 'Change';

  @override
  String get backupServerHelp =>
      'The backup server keeps an encrypted copy of your account. If your server disappears, you can restore it with your password or phrase.';

  @override
  String get backupServerRemove => 'Stop using';

  @override
  String get backupServerRemoved => 'Backup server removed';

  @override
  String backupServerSet(String server) {
    return 'Copy sent to $server';
  }

  @override
  String get backupServerRefused => 'This server does not accept copies';

  @override
  String get moveTitle => 'Move to another server';

  @override
  String get moveDescription =>
      'New address, contacts and groups move with you';

  @override
  String get moveOpen => 'Move';

  @override
  String get moveHelp =>
      'The account will appear on the new server with the same key. The old server and your contacts get a signed record of the move, group chats continue from the new address.';

  @override
  String get moveServer => 'New server';

  @override
  String get moveInviteHint => 'If the server asks for it';

  @override
  String get movePasswordHelp =>
      'Your current password, it stays the same on the new server';

  @override
  String get moveSubmit => 'Move';

  @override
  String moveDone(String address) {
    return 'Done, your new address: $address';
  }

  @override
  String moveDoneOldOffline(String address) {
    return 'Done, your new address: $address. The old server did not respond, the new one told your contacts';
  }

  @override
  String errorHost(String reason) {
    return 'The server did not start: $reason';
  }

  @override
  String get hostTitle => 'On this computer';

  @override
  String get hostIntro =>
      'A server works while the app is open. There can be several.';

  @override
  String get hostCreate => 'Run locally';

  @override
  String get hostCreateHelp =>
      'The server address is chosen once: people\'s addresses depend on it (name@address).';

  @override
  String get hostName => 'Name';

  @override
  String get hostNameHint => 'For example, Home';

  @override
  String get hostDomainField => 'Server address';

  @override
  String get hostPort => 'Port';

  @override
  String get hostCreateSubmit => 'Run';

  @override
  String get hostBadDomain =>
      'The address is Latin letters and digits with a dot, for example home.lan';

  @override
  String get hostBadPort => 'The port is a number from 1024 to 65535';

  @override
  String get hostRunning => 'Running';

  @override
  String get hostStopped => 'Stopped';

  @override
  String get hostStart => 'Start';

  @override
  String get hostStop => 'Stop';

  @override
  String get hostAccessRelay => 'Over the internet';

  @override
  String get hostAccessLocal => 'My network only';

  @override
  String get hostRelayHelp =>
      'The server will be reachable from anywhere through a relay, a public Koksha server that passes requests to your computer. No public IP or domain needed. The address looks like pc-….relay-domain and never changes.';

  @override
  String get hostRelay => 'Relay';

  @override
  String get hostRelayFieldHelp =>
      'Address of a public server with the relay turned on';

  @override
  String hostDirectOn(String url) {
    return 'Direct access through the router: $url';
  }

  @override
  String get hostDirectOff =>
      'No direct access: the router did not open port 443, everything goes through the relay.';

  @override
  String get errorNotRelay => 'This server does not work as a relay';

  @override
  String get presenceOnline => 'online';

  @override
  String get presenceOnlinePhone => 'online from a phone';

  @override
  String get presenceIdle => 'sleeping';

  @override
  String get presenceBusy => 'busy';

  @override
  String get presenceDnd => 'do not disturb';

  @override
  String presenceLastSeen(String when) {
    return 'last seen $when';
  }

  @override
  String lastSeenYesterday(String time) {
    return 'yesterday at $time';
  }

  @override
  String lastSeenDate(String date, String time) {
    return '$date at $time';
  }

  @override
  String get statusTitle => 'Status';

  @override
  String get statusOnline => 'Online';

  @override
  String get statusBusy => 'Busy';

  @override
  String get statusDnd => 'Do not disturb';

  @override
  String get statusInvisible => 'Invisible';

  @override
  String get statusBusyNote => 'Others see that you are busy';

  @override
  String get statusDndNote => 'You get no notifications';

  @override
  String get statusInvisibleNote => 'Others see you offline';

  @override
  String statusUntil(String time) {
    return 'Until $time';
  }

  @override
  String get statusFor15Minutes => 'For 15 minutes';

  @override
  String get statusFor1Hour => 'For 1 hour';

  @override
  String get statusFor8Hours => 'For 8 hours';

  @override
  String get statusFor24Hours => 'For 24 hours';

  @override
  String get statusFor3Days => 'For 3 days';

  @override
  String get statusForever => 'Forever';

  @override
  String get statusDescription =>
      '“Do not disturb” turns notifications off. When invisible, everyone sees you offline and read receipts are hidden.';

  @override
  String get privacyTitle => 'Privacy';

  @override
  String get privacyShowOnline => 'Who can see that I am online';

  @override
  String get privacyShowOnlineDescription =>
      'And when you were last here. Exceptions are in the contact menu.';

  @override
  String get privacyShowAll => 'Everyone I know';

  @override
  String get privacyShowContacts => 'Contacts';

  @override
  String get privacyShowNobody => 'Nobody';

  @override
  String get privacyReceipts => 'Read receipts';

  @override
  String get privacyReceiptsDescription =>
      'Others see that you have read their messages';

  @override
  String get personShowOnline => 'Always show that I am online';

  @override
  String get personHideOnline => 'Remove from the “online” exceptions';

  @override
  String get msgRead => 'Read';

  @override
  String get msgDelivered => 'Sent';

  @override
  String galleryCounter(int n, int total) {
    return '$n of $total';
  }

  @override
  String get fileOpen => 'Open';

  @override
  String get audioPlay => 'Play';

  @override
  String get audioPause => 'Pause';

  @override
  String get playbackPrevious => 'Previous';

  @override
  String get playbackNext => 'Next';

  @override
  String get playbackSpeed => 'Speed';

  @override
  String get playbackVoice => 'Voice';

  @override
  String get playbackOpen => 'To the message';

  @override
  String playbackTimes(double times) {
    final intl.NumberFormat timesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String timesString = timesNumberFormat.format(times);

    return '$timesString×';
  }

  @override
  String get attachTitle => 'Send files';

  @override
  String get attachCaption => 'Caption';

  @override
  String get attachSend => 'Send';

  @override
  String get attachRemove => 'Remove';

  @override
  String get sendSilent => 'Send without sound';

  @override
  String get sendSchedule => 'Schedule…';

  @override
  String get sendDisappearing => 'Disappearing message…';

  @override
  String get scheduleInHour => 'In an hour';

  @override
  String get scheduleTonight => 'Today at 20:00';

  @override
  String get scheduleTomorrow => 'Tomorrow at 9:00';

  @override
  String get schedulePick => 'Pick date and time…';

  @override
  String get scheduleInPast => 'This time has already passed';

  @override
  String scheduleDone(String when) {
    return 'Will be sent $when';
  }

  @override
  String get scheduledTitle => 'Scheduled messages';

  @override
  String scheduledCount(int count) {
    return 'Scheduled: $count';
  }

  @override
  String get scheduledCancel => 'Cancel sending';

  @override
  String get scheduledUnreadable => 'Message';

  @override
  String scheduleWhen(String date, String time) {
    return '$date at $time';
  }

  @override
  String durSeconds(int n) {
    return '$n s';
  }

  @override
  String durMinutes(int n) {
    return '$n min';
  }

  @override
  String durHours(int n) {
    return '$n h';
  }

  @override
  String get msgDisappearing => 'Disappearing message';

  @override
  String msgDisappearsAfter(String time) {
    return 'Disappears $time after being read';
  }

  @override
  String msgDisappearsIn(String time) {
    return 'Disappears in $time';
  }

  @override
  String get msgDisappeared => 'The message has disappeared';

  @override
  String get msgSilent => 'Without sound';

  @override
  String get composerEmoji => 'Emoji and stickers';

  @override
  String get emojiSearch => 'Find emoji';

  @override
  String get panelEmoji => 'Emoji';

  @override
  String get panelStickers => 'Stickers';

  @override
  String get stickerNewPack => 'New pack';

  @override
  String get stickerPackName => 'Pack name';

  @override
  String get stickerPickImages => 'Add pictures';

  @override
  String get stickerHint => 'PNG, WebP or GIF up to 512 KB, up to 120 per pack';

  @override
  String get stickerCreate => 'Create';

  @override
  String get stickerSave => 'Save';

  @override
  String get stickerEditPack => 'Edit pack';

  @override
  String get stickerRemovePack => 'Remove pack';

  @override
  String get stickerDeletePack => 'Delete completely';

  @override
  String stickerDeletePackTitle(String name) {
    return 'Delete the pack “$name” completely?';
  }

  @override
  String get stickerDeletePackText =>
      'The pack and its files are erased from the server. Stickers from it already sent to chats will no longer be shown, also for people who added the pack.';

  @override
  String get stickerRemove => 'Remove sticker';

  @override
  String stickerAddPack(String name) {
    return 'Add pack “$name”';
  }

  @override
  String get stickerImporting => 'Adding stickers';

  @override
  String get stickerImportPaused =>
      'The server asks for a break. Try again later: the stickers already uploaded are kept';

  @override
  String stickerImported(int done, int total) {
    return '$done of $total';
  }

  @override
  String stickerAdded(String name) {
    return 'Pack “$name” added';
  }

  @override
  String get stickerHave => 'You already have this pack';

  @override
  String get stickerNoPacks =>
      'No packs yet. Create your own or add one from a sticker you received.';

  @override
  String stickerCount(int count) {
    return 'Stickers: $count';
  }

  @override
  String get msgSticker => 'Sticker';

  @override
  String get youtubeOpen => 'Open on YouTube';

  @override
  String get navSpaces => 'Servers';

  @override
  String get spacesTitle => 'Servers';

  @override
  String get spacesEmpty =>
      'No servers yet. Create your own or join with an invite link.';

  @override
  String get spaceNew => 'New server';

  @override
  String get spaceNewHint =>
      'It starts with the channels “general” and “Voice”. Invite friends with a link.';

  @override
  String get spaceName => 'Name';

  @override
  String get spaceCreate => 'Create';

  @override
  String get spaceJoin => 'Join by invite';

  @override
  String get spaceJoinLink => 'Invite link';

  @override
  String get spaceJoinAction => 'Join';

  @override
  String spaceJoinAsk(String server) {
    return 'You were invited to the server $server. Join?';
  }

  @override
  String get spaceJoinBadLink =>
      'This is not an invite to a server with channels';

  @override
  String get spaceJoinBadCode => 'The invite is outdated or wrong';

  @override
  String get spaceInvite => 'Invite';

  @override
  String get spaceInviteText =>
      'Send the link to friends: it lets them join the server even if you are not contacts.';

  @override
  String get spaceInviteCopy => 'Copy';

  @override
  String get spaceInviteCopied => 'Link copied';

  @override
  String get spaceInviteRenew => 'New link';

  @override
  String get spaceInviteRenewed => 'The previous link no longer works';

  @override
  String get spaceRename => 'Rename server';

  @override
  String get spaceLeave => 'Leave server';

  @override
  String spaceLeaveAsk(String name) {
    return 'Leave the server “$name”? You can return only with a new invite.';
  }

  @override
  String get spaceMembers => 'Server members';

  @override
  String get spaceAdminOnly => 'Only a server admin can do this';

  @override
  String get spacePickChannel => 'Pick a channel';

  @override
  String get channelNew => 'New channel';

  @override
  String get channelName => 'Channel name';

  @override
  String get channelVoice => 'Voice channel';

  @override
  String get channelPrivate => 'Private: only chosen members and admins';

  @override
  String get channelUp => 'Move up';

  @override
  String get channelDown => 'Move down';

  @override
  String get channelRename => 'Rename channel';

  @override
  String get channelSave => 'Save';

  @override
  String get channelVoiceHint => 'Voice channel: press the call button to join';

  @override
  String get callWatch => 'Watch';

  @override
  String get callUnwatch => 'Stop watching';

  @override
  String get callVolume => 'Volume';

  @override
  String callVolumePercent(int value) {
    return '$value%';
  }

  @override
  String get callVolumeReset => 'Reset';

  @override
  String get callBoard => 'Whiteboard';

  @override
  String get callBoardOpen => 'Open the whiteboard';

  @override
  String get callBoardClose => 'Close the whiteboard';

  @override
  String get callDraw => 'Draw';

  @override
  String get callDrawStop => 'Stop drawing';

  @override
  String get callDrawUndo => 'Undo my last action (Ctrl+Z)';

  @override
  String get callDrawClear => 'Clear everything for everyone';

  @override
  String get drawPen => 'Pen: the line stays';

  @override
  String get drawMarker => 'Marker: a wide translucent line';

  @override
  String get drawLine => 'Line';

  @override
  String get drawArrow => 'Arrow';

  @override
  String get drawRect => 'Rectangle';

  @override
  String get drawEllipse => 'Ellipse';

  @override
  String get drawEraser =>
      'Eraser: erases what you drag over (locked items stay)';

  @override
  String get callRecord => 'Record';

  @override
  String get callRecordAsking => 'Asking the participants…';

  @override
  String callRecordForbidden(String names) {
    return 'Recording is forbidden by: $names';
  }

  @override
  String get callRecordUnsupported =>
      'Call recording works only in the Windows app for now';

  @override
  String get callRecording => 'Recording';

  @override
  String callRecordingBy(String names) {
    return 'Recording: $names';
  }

  @override
  String callRecordAsk(String name) {
    return '$name wants to record the call';
  }

  @override
  String callRecordAskVoice(String name) {
    return '$name is recording a stream. May your voice be in it?';
  }

  @override
  String get callRecordAllow => 'Allow';

  @override
  String get callRecordDeny => 'Forbid';

  @override
  String get callRecordSaved =>
      'Recording saved: Downloads → KokshaDownloads → Recordings';

  @override
  String callRecordStoppedBy(String name) {
    return '$name forbids recording, so it was stopped and saved';
  }

  @override
  String get callRecordDeclined => 'Not everyone agreed to the recording';

  @override
  String get callRecordFailed => 'Could not record the call';

  @override
  String get privacyNoRec => 'Forbid recording calls with me';

  @override
  String get privacyNoRecDescription =>
      'While you are in a call, others cannot record it';

  @override
  String get errorRecord => 'Call recording failed';

  @override
  String get callControl => 'Control';

  @override
  String get callControlStop => 'Stop controlling';

  @override
  String get callControlWaiting => 'Waiting for permission…';

  @override
  String callControlAsk(String name) {
    return '$name wants to control your screen';
  }

  @override
  String get callControlAllow => 'Allow';

  @override
  String get callControlDeny => 'Forbid';

  @override
  String callControlledBy(String name) {
    return '$name is controlling your screen';
  }

  @override
  String callControllingHint(String name) {
    return 'You are controlling the screen: $name';
  }

  @override
  String get callControlRevoke => 'Stop';

  @override
  String callControlDenied(String name) {
    return '$name did not allow control';
  }

  @override
  String callControlUnsupported(String name) {
    return 'Control is not available for $name (only in the Windows app for now)';
  }

  @override
  String callControlTimeout(String name) {
    return '$name did not answer';
  }

  @override
  String get callControlEnded => 'Control has ended';

  @override
  String get callMini => 'Small window on top of everything';

  @override
  String get callMiniExit => 'Restore the window';

  @override
  String get commonDone => 'Done';

  @override
  String get themeEditor => 'Theme editor';

  @override
  String get themeEditorDescription => 'Every colour and corner separately';

  @override
  String get themeEditorChanged =>
      'The theme is changed: your edits lie on top of the chosen theme';

  @override
  String get themeEditorOpen => 'Open';

  @override
  String get themeGroupSurfaces => 'Background and panels';

  @override
  String get themeGroupText => 'Text';

  @override
  String get themeGroupAccent => 'Buttons, links and selection';

  @override
  String get themeGroupStates => 'Statuses and signals';

  @override
  String get themeColorBackground => 'Window background';

  @override
  String get themeColorSurface => 'Panels and cards';

  @override
  String get themeColorSurfaceRaised => 'Fields, menus, buttons';

  @override
  String get themeColorHover => 'Hover';

  @override
  String get themeColorActive => 'Selected row';

  @override
  String get themeColorBorder => 'Borders';

  @override
  String get themeColorBorderStrong => 'Strong borders';

  @override
  String get themeColorText => 'Text';

  @override
  String get themeColorTextStrong => 'Headings';

  @override
  String get themeColorTextMuted => 'Captions';

  @override
  String get themeColorTextFaint => 'Hints';

  @override
  String get themeColorLink => 'Links';

  @override
  String get themeColorAccent => 'Accent';

  @override
  String get themeColorAccentHover => 'Accent on hover';

  @override
  String get themeColorOnAccent => 'Text on accent';

  @override
  String get themeColorSuccess => 'Success';

  @override
  String get themeColorDanger => 'Danger';

  @override
  String get themeColorWarning => 'Warning';

  @override
  String get themeColorReset => 'Restore the theme colour';

  @override
  String get themeRadius => 'Corner radius';

  @override
  String get themeTextScale => 'Text size';

  @override
  String get themeCopy => 'Copy theme';

  @override
  String get themeCopied =>
      'Theme copied. Paste it on another device or send it to a friend';

  @override
  String get themePaste => 'Paste theme';

  @override
  String get themePasteInvalid => 'There is no theme in the clipboard';

  @override
  String get themeResetAll => 'Reset everything';

  @override
  String get colorHue => 'Hue';

  @override
  String get colorSaturation => 'Saturation';

  @override
  String get colorBrightness => 'Brightness';

  @override
  String get settingsSectionStorage => 'Storage and cache';

  @override
  String get settingCacheLimit => 'File cache on this device';

  @override
  String get settingCacheLimitDescription =>
      'Opened pictures, audio and files are kept decrypted so they are not downloaded again. Above the limit, those not opened for the longest time are erased';

  @override
  String get cacheLimitNone => 'No limit';

  @override
  String get storageCache => 'Cache on this device';

  @override
  String storageCacheSize(String size) {
    return 'Used: $size';
  }

  @override
  String get storageCounting => 'Counting…';

  @override
  String get storageCacheClear => 'Clear';

  @override
  String get storageCacheCleared => 'Cache cleared';

  @override
  String get storageServer => 'My files on the server';

  @override
  String storageServerUsed(String used) {
    return 'Uploaded: $used';
  }

  @override
  String storageServerUsedOf(String used, String quota) {
    return 'Uploaded: $used of $quota';
  }

  @override
  String get storageServerFailed => 'Could not ask the server';

  @override
  String get storageServerFiles => 'My files';

  @override
  String get storageServerEmpty =>
      'You have not uploaded anything to this server yet';

  @override
  String get storageServerHint =>
      'Everything you uploaded to your server is here. Nobody can open a deleted file any more, but the messages with it stay.';

  @override
  String get storageOrderNewest => 'Newest first';

  @override
  String get storageOrderLargest => 'Largest first';

  @override
  String storageKindSticker(String emoji) {
    return 'Sticker $emoji';
  }

  @override
  String storageKindPack(String name) {
    return 'Sticker pack “$name”';
  }

  @override
  String get storageUnknownFile =>
      'Unnamed file (the message was deleted or sent from another device)';

  @override
  String storageFileLine(String name, String size, String date) {
    return '$name — $size, $date';
  }

  @override
  String get storageDeleteSelected => 'Delete selected';

  @override
  String storageDeleteSelectedSize(int count, String size) {
    return 'Delete selected ($count, $size)';
  }

  @override
  String get storageDeleteTitle => 'Delete files from the server?';

  @override
  String get storageDeleteWarning =>
      'Neither you nor anyone else will be able to open them. This cannot be undone.';

  @override
  String get monthsGenitive =>
      'January,February,March,April,May,June,July,August,September,October,November,December';

  @override
  String birthdayDate(int day, String month) {
    return '$day $month';
  }

  @override
  String birthdayToday(String name) {
    return '$name 🎂';
  }

  @override
  String get profileBirthday => 'Birthday';

  @override
  String get profileBirthdayDescription =>
      'Without the year. Everyone who can see your profile sees it; on that day a cake appears next to your name.';

  @override
  String get profileBirthdayNone => 'Not set';

  @override
  String get profileBirthdaySet => 'Set';

  @override
  String get profileBirthdayChange => 'Change';

  @override
  String get profileBirthdayRemove => 'Remove';

  @override
  String get profileBirthdayInput => 'Day and month';

  @override
  String get profileBirthdayHint => '17.04';

  @override
  String get profileBirthdayInvalid =>
      'No such date: write the day and month, for example 17.04';

  @override
  String get personCardTitle => 'Profile';

  @override
  String get personBirthday => 'Birthday';

  @override
  String get personNoteLabel => 'Note';

  @override
  String get personCommonNone => 'No groups or servers in common';

  @override
  String get personCommonFailed => 'Could not find out';

  @override
  String get personCommonGroup => 'Group';

  @override
  String get personCommonSpace => 'Server';

  @override
  String get secretStart => 'Secret chat';

  @override
  String secretWith(String name) {
    return 'Secret: $name';
  }

  @override
  String get secretWaiting => 'Waiting for consent';

  @override
  String secretWaitingLong(String name) {
    return 'Invitation sent. The chat opens when $name agrees.';
  }

  @override
  String get secretInvites => 'Invites you to a secret chat';

  @override
  String secretInvite(String name) {
    return '$name invites you to a secret chat.';
  }

  @override
  String get secretInviteShort => 'Invites you to a secret chat';

  @override
  String get secretOpen => 'End-to-end encryption, nothing is saved';

  @override
  String get secretHint =>
      'Messages go directly between two devices and are not saved anywhere. The chat closes when one of you closes it or goes offline.';

  @override
  String get secretClosed => 'Chat closed';

  @override
  String get secretClosedLong =>
      'The secret chat is closed, messages are erased for both of you.';

  @override
  String get secretAccept => 'Open chat';

  @override
  String get secretDecline => 'Decline';

  @override
  String get secretCloseChat => 'Close chat';

  @override
  String get secretCancel => 'Withdraw';

  @override
  String get secretDismiss => 'Remove';

  @override
  String get secretComposerHint => 'Secret message';

  @override
  String get secretTtlOff => 'Do not disappear';

  @override
  String secretTtlAfter(String time) {
    return 'Disappears in $time';
  }

  @override
  String errorP2p(String reason) {
    return 'Could not transfer the file directly: $reason';
  }

  @override
  String get p2pAttachDirect =>
      'Send directly, without uploading to the server';

  @override
  String p2pAttachRow(String size) {
    return '$size · direct';
  }

  @override
  String get p2pAttachHint =>
      'The file is downloaded right from your device: the app must be running and the file must stay in place. Others will see your IP address.';

  @override
  String p2pFile(String size) {
    return '$size · direct';
  }

  @override
  String p2pSearching(String size) {
    return '$size · looking for a source';
  }

  @override
  String p2pConnecting(String size) {
    return '$size · connecting';
  }

  @override
  String p2pUnreachable(String size) {
    return '$size · no direct connection yet, trying again';
  }

  @override
  String p2pSpeed(String speed) {
    return '$speed/s';
  }

  @override
  String p2pProgress(String done, String size, int peers) {
    return '$done of $size · sources: $peers';
  }

  @override
  String p2pSeeding(String size) {
    return '$size · sharing';
  }

  @override
  String p2pUploading(String size, int peers) {
    return '$size · downloading: $peers';
  }

  @override
  String p2pFailed(String size) {
    return '$size · download failed';
  }

  @override
  String p2pLost(String size) {
    return '$size · file moved or deleted';
  }

  @override
  String get p2pDownload => 'Download';

  @override
  String get p2pCancel => 'Stop download';

  @override
  String get p2pSeedStop => 'Stop sharing';

  @override
  String get p2pSeedStart => 'Share';

  @override
  String get windowOpenChat => 'Open in a separate window';

  @override
  String get windowOpenStream => 'Separate window';

  @override
  String get windowOnTop => 'Always on top';

  @override
  String get windowOnTopOff => 'Stop keeping on top';

  @override
  String get windowReturn => 'Return to the main window';

  @override
  String get windowScreenAway => 'The stream is in a separate window';

  @override
  String get windowCameraAway => 'The camera is in a separate window';

  @override
  String get windowBack => 'Bring back here';

  @override
  String get themeColorBubbleMine => 'My messages';

  @override
  String get themeColorBubbleTheirs => 'Other people\'s messages';

  @override
  String get themeColorBubbleText => 'Message text';

  @override
  String get themeColorBubbleMeta => 'Time in other people\'s messages';

  @override
  String get themeColorBubbleMetaMine => 'Time in my messages';

  @override
  String get themeColorRead => '“Read” ticks';

  @override
  String get themeColorChatBackground => 'Chat background';

  @override
  String get themeColorOnline => '“Online” label';

  @override
  String get themeColorSleeping => '“Sleeping” dot';

  @override
  String get themeColorScroll => 'Scrollbar';

  @override
  String get themeGroupChat => 'Chat window';

  @override
  String get sideMenu => 'Menu';

  @override
  String get sideMenuClose => 'Close menu';

  @override
  String get sideSearch => 'Search';

  @override
  String get sideCompose => 'New chat';

  @override
  String get sideNewDm => 'New direct chat';

  @override
  String get sideNewGroup => 'New group';

  @override
  String get sideFindPerson => 'Find a person';

  @override
  String get sideCreateGroup => 'Create a group';

  @override
  String get sideCreateSpace => 'Create a server';

  @override
  String get sideJoinSpace => 'Join by invite';

  @override
  String get sideInviteFriend => 'Invite a friend';

  @override
  String get sideNight => 'Night mode';

  @override
  String get sideSaved => 'Saved messages';

  @override
  String get sideSearchChats => 'Chats';

  @override
  String get sideSearchPeople => 'People';

  @override
  String get sideSearchMessages => 'Messages';

  @override
  String get sideSearchNothing => 'Nothing found';

  @override
  String get inviteFriendText =>
      'Send the link to a friend: they sign up with it and appear in your contacts right away. If they already have an account, the link simply adds you to each other.';

  @override
  String inviteFriendMessage(String link) {
    return 'Write to me in Koksha: $link';
  }

  @override
  String get inviteFriendCopy => 'Copy invite';

  @override
  String get inviteFriendCopied => 'Invite copied';

  @override
  String previewMine(String text) {
    return 'You: $text';
  }

  @override
  String get dayToday => 'Today';

  @override
  String get dayYesterday => 'Yesterday';

  @override
  String dayDate(int day, String month) {
    return '$day $month';
  }

  @override
  String dayDateYear(int day, String month, int year) {
    return '$day $month $year';
  }

  @override
  String get timelineNew => 'New messages';

  @override
  String get timelineToBottom => 'To the latest message';

  @override
  String channelWelcome(String name) {
    return 'Welcome to #$name';
  }

  @override
  String get channelWelcomeText => 'This is the start of the channel.';

  @override
  String composerHintTo(String name) {
    return 'Write to $name';
  }

  @override
  String composerHintChannel(String name) {
    return 'Write to #$name';
  }

  @override
  String get composerStickers => 'Stickers';

  @override
  String get msgReact => 'React';

  @override
  String get msgReactMore => 'Other reactions';

  @override
  String get chatMore => 'More';

  @override
  String get roomInfo => 'About the group';

  @override
  String get personInfo => 'Profile';

  @override
  String get channelsText => 'Text channels';

  @override
  String get channelsVoice => 'Voice channels';

  @override
  String get spacesBack => 'All servers';

  @override
  String get userSettings => 'Settings';

  @override
  String get spaceMenu => 'Server menu';

  @override
  String logoutAsk(String address) {
    return 'Log out of $address on this device? Chats on it will be erased and you will need the password next time.';
  }

  @override
  String get settingsLogout => 'Log out';

  @override
  String accountsLogoutConfirm(String address) {
    return 'Log out of $address on this device? Chats stay on the server, you will need the password.';
  }

  @override
  String get authTagline => 'A messenger for friends';

  @override
  String get authLoginSubmit => 'Log in';

  @override
  String get contactsSearchLabel => 'Find people';

  @override
  String get callSoundOff => 'Mute the stream';

  @override
  String get callSoundOn => 'Turn sound on';

  @override
  String get callFullscreen => 'Full screen';

  @override
  String get callFullscreenExit => 'Exit full screen';

  @override
  String get callNobody => 'Nobody is here right now';

  @override
  String get callJoinAction => 'Join';

  @override
  String get voiceConnected => 'Voice connected';

  @override
  String get voiceElsewhere => 'You are in a call on another device';

  @override
  String get voiceMoveHere => 'Join from this device';

  @override
  String voiceIn(String name) {
    return 'Call: $name';
  }

  @override
  String get voiceChatShow => 'Voice channel chat';

  @override
  String get voiceChatHide => 'Hide chat';

  @override
  String get callExpand => 'Expand the call';

  @override
  String get callCollapse => 'Show the messages below';

  @override
  String get callChatShow => 'Show the chat';

  @override
  String membersOnline(int count) {
    return 'Online — $count';
  }

  @override
  String membersOffline(int count) {
    return 'Offline — $count';
  }

  @override
  String get membersExpand => 'Show the list with names';

  @override
  String get membersCollapse => 'Collapse to avatars';

  @override
  String membersCountOnline(String members, int online) {
    return '$members, $online online';
  }

  @override
  String callYouNamed(String name) {
    return '$name (you)';
  }

  @override
  String get avatarBadFile => 'Could not open the picture';

  @override
  String get avatarCrop => 'Crop';

  @override
  String get avatarPreview => 'How it will look:';

  @override
  String get avatarCropHint =>
      'Drag the picture with the mouse, zoom with the wheel or the slider.';

  @override
  String get avatarDone => 'Done';

  @override
  String get avatarPick => 'Upload a picture';

  @override
  String get avatarChange => 'Change picture';

  @override
  String get avatarRemove => 'Remove';

  @override
  String get profilePhotoSet => 'Upload photo';

  @override
  String get profilePhotoChange => 'Change photo';

  @override
  String get msgRoomAvatar => 'New picture';

  @override
  String roomAvatarBy(String who) {
    return '$who changed the picture';
  }

  @override
  String get groupEdit => 'Edit group';

  @override
  String get roomPeek => 'Read quietly';

  @override
  String get peekChip => 'Quietly';

  @override
  String get peekHint =>
      'They will not see that you read it. Press to mark as read';

  @override
  String get msgPin => 'Pin';

  @override
  String get msgUnpin => 'Unpin';

  @override
  String get msgPinned => 'Pinned';

  @override
  String get pinDone => 'Message pinned';

  @override
  String get pinRemoved => 'Message unpinned';

  @override
  String get pinLimit => 'Only an admin can pin here, up to 50 messages';

  @override
  String get pinTitle => 'Pinned message';

  @override
  String pinTitleOf(int n, int count) {
    return 'Pinned $n of $count';
  }

  @override
  String get pinsAll => 'All pinned';

  @override
  String get pinsTitle => 'Pinned messages';

  @override
  String get pinsEmpty => 'No pinned messages.';

  @override
  String get jumpNotFound => 'Message not found';

  @override
  String get accentTitle => 'Accent colour';

  @override
  String get accentDefault => 'Default';

  @override
  String get accentCustom => 'Custom colour';

  @override
  String get backdropTitle => 'Chat background';

  @override
  String get callBackdropTitle => 'Call background';

  @override
  String get backdropGradient => 'Gradient';

  @override
  String get backdropPlain => 'Plain';

  @override
  String get backdropDots => 'Dots';

  @override
  String get backdropWaves => 'Stripes';

  @override
  String get backdropImage => 'Picture';

  @override
  String get backdropPickOther => 'Choose another picture';

  @override
  String get backdropColor => 'Background colour';

  @override
  String get backdropLikeTheme => 'As in the theme';

  @override
  String get backdropDotsColor => 'Colour of the dots';

  @override
  String get backdropWavesColor => 'Colour of the stripes';

  @override
  String get backdropMarkStrength => 'Visibility';

  @override
  String get gradAccent => 'Like the accent';

  @override
  String get gradSunset => 'Sunset';

  @override
  String get gradSea => 'Sea';

  @override
  String get gradFire => 'Fire';

  @override
  String get gradNeon => 'Neon';

  @override
  String get gradSummer => 'Summer';

  @override
  String get gradGraphite => 'Graphite';

  @override
  String get gradPeach => 'Peach';

  @override
  String get gradFirst => 'Colour 1';

  @override
  String get gradSecond => 'Colour 2';

  @override
  String get gradStrength => 'Gradient strength';

  @override
  String get fontTitle => 'Font';

  @override
  String get fontSystem => 'System';

  @override
  String get bubbleRadiusTitle => 'Message corner radius';

  @override
  String get compactTitle => 'Compact chat list';

  @override
  String get compactHint => 'More chats fit on the screen';

  @override
  String get appearanceHint =>
      'Drag the edge of the chat list to change its width. Appearance is stored on this device.';

  @override
  String get appearanceReset => 'Reset appearance';

  @override
  String pixels(int n) {
    return '$n px';
  }

  @override
  String percent(int n) {
    return '$n%';
  }

  @override
  String get secretAttach => 'Attach a file';

  @override
  String get settingMicrophone => 'Microphone';

  @override
  String get settingSpeaker => 'Sound output';

  @override
  String get settingCamera => 'Camera';

  @override
  String get deviceDefault => 'Default';

  @override
  String get deviceMissing => 'The chosen device is disconnected';

  @override
  String get stickersHint =>
      'PNG, WebP or GIF pictures. You can edit your own packs; add other people\'s by pressing a sticker in a chat.';

  @override
  String get sharedMedia => 'Media';

  @override
  String get sharedFiles => 'Files';

  @override
  String get sharedAudio => 'Audio';

  @override
  String get sharedLinks => 'Links';

  @override
  String get sharedEmpty => 'Nothing here yet';

  @override
  String get sharedMore => 'Look further back';

  @override
  String get callSoundOnly => 'Sound only';

  @override
  String get spaceInviteWho => 'Who to invite';

  @override
  String get settingCallVolume => 'Call volume';

  @override
  String get settingMicGain => 'Microphone gain';

  @override
  String decibels(String value) {
    return '$value dB';
  }

  @override
  String get micTestTitle => 'Microphone level';

  @override
  String get micListen => 'Hear myself';

  @override
  String get micListenStop => 'Stop';

  @override
  String get screenModeTitle => 'What to share';

  @override
  String get screenModeBoth => 'Video and sound';

  @override
  String get screenModeVideo => 'Video only';

  @override
  String get screenModeSound => 'Sound only';

  @override
  String get screenSoundScreen =>
      'Sound: everything playing on the computer except the call.';

  @override
  String get screenSoundWindow => 'Sound: only from this program.';

  @override
  String get screenVideoOnlyNote => 'Viewers will not hear the computer.';

  @override
  String get callScreenChoose => 'Choose a screen or a window';

  @override
  String get screenQualityTitle => 'What matters more';

  @override
  String get screenQualitySharp => 'Sharpness';

  @override
  String get screenQualitySmooth => 'Smoothness';

  @override
  String get screenQualityEconomy => 'Economy';

  @override
  String get screenQualitySharpNote =>
      'Text, code, browser, drawing. Up to 1440p and 30 fps.';

  @override
  String get screenQualitySmoothNote => 'Games and video. 1080p, 60 fps.';

  @override
  String get screenQualityEconomyNote =>
      'Slow internet for you or your friends. 720p, 30 fps.';

  @override
  String get settingOwnPreview => 'Show my own stream to me';

  @override
  String get settingOwnPreviewDescription =>
      'Viewers see it anyway. Turned off, the computer works less.';

  @override
  String get ownPreviewHide => 'Hide the preview from me';

  @override
  String get ownPreviewHidden => 'Preview is hidden';

  @override
  String get ownPreviewHiddenNote => 'Viewers see the stream as usual';

  @override
  String get ownPreviewShow => 'Show';

  @override
  String get settingCardDecoding => 'Decode streams on the video card';

  @override
  String get settingCardDecodingDescription =>
      'The processor works less. Turn off if the picture of streams is broken.';

  @override
  String get screenCodecTitle => 'Codec';

  @override
  String screenCodecMissing(String name) {
    return '$name (not supported)';
  }

  @override
  String get screenCodecAuto => 'Auto';

  @override
  String get screenCodecAutoNote =>
      'The video card encodes if it can, otherwise VP9.';

  @override
  String get screenCodecVp9Note =>
      'Sharp at the same bandwidth, but loads the processor.';

  @override
  String get screenCodecAv1Note =>
      'Even sharper, but only for those you are connected to directly: the rest get H.264 or VP9. Without AV1 on the video card, heavy on the processor.';

  @override
  String get screenCodecH264Note =>
      'The video card encodes if it can. Slightly softer picture.';

  @override
  String get screenCodecVp8Note => 'Works everywhere, but the least sharp.';

  @override
  String get screenVideoPause => 'Turn picture off';

  @override
  String get screenVideoResume => 'Turn picture on';

  @override
  String get screenSoundPause => 'Turn sound off';

  @override
  String get screenSoundResume => 'Turn sound on';

  @override
  String get screenOptions => 'Sharing controls';

  @override
  String get screenChange => 'Change window and settings';

  @override
  String get screenChangeTitle => 'Change the stream';

  @override
  String get screenChangeApply => 'Apply';

  @override
  String get screenSoundOnlyOf => 'Shares sound only';

  @override
  String get screenSoundOnlyMine => 'You are sharing sound only';

  @override
  String get streamSlowMine => 'Your internet is too slow for this stream';

  @override
  String get streamSlowSharer => 'Poor connection to the sharer';

  @override
  String get streamSlowComputer => 'The sharer\'s computer is not keeping up';

  @override
  String get streamSlowMyComputer => 'Your computer is not keeping up';

  @override
  String get streamSlowViewer => 'Lower quality: a viewer\'s internet is slow';

  @override
  String get streamSlowServer => 'The call server is shared with other streams';

  @override
  String get settingDirectStreams => 'Direct streams';

  @override
  String get settingDirectStreamsDescription =>
      'In personal calls and groups of up to 5 people, streams go from person to person, past the server. Participants can see each other\'s IP address.';

  @override
  String get settingDirectStreamsBig =>
      'Direct streams in spaces and big groups';

  @override
  String get settingDirectStreamsBigDescription =>
      'Others, even strangers, will learn your IP address, and each viewer adds to the sharer\'s upload.';

  @override
  String get directTitle => 'Path';

  @override
  String get directWay => 'Directly';

  @override
  String get directServer => 'Through the server';

  @override
  String get directWayNote => 'Past the server, up to 4 viewers.';

  @override
  String get directServerNote => 'IP addresses stay hidden.';

  @override
  String get directShareTitle => 'Stream directly?';

  @override
  String directShareText(int speed) {
    return 'Viewers will learn your IP address and you theirs. Each viewer takes up to $speed Mbit/s of your upload.';
  }

  @override
  String get directWatchTitle => 'Watch directly?';

  @override
  String directWatchText(String name) {
    return '$name streams directly, past the server. You will learn each other\'s IP address.';
  }

  @override
  String get screenVideoOffByMe => 'You turned the stream picture off';

  @override
  String get screenListen => 'Listen to the stream';

  @override
  String get screenUnlisten => 'Stop listening to the stream';

  @override
  String get screenVolume => 'Stream volume';

  @override
  String screenVolumeOf(String name) {
    return 'Stream: $name';
  }

  @override
  String get callConfirm => 'Call?';

  @override
  String get callConfirmGroup => 'Start a group call?';

  @override
  String get callConfirmYes => 'Call';

  @override
  String get cameraTitle => 'Camera';

  @override
  String get cameraQualityTitle => 'Quality';

  @override
  String get cameraQuality480 => '480p: slow internet';

  @override
  String get cameraQuality720 => '720p: normal';

  @override
  String get cameraQuality1080 => '1080p: sharp';

  @override
  String get cameraMirror => 'Mirror my view';

  @override
  String get cameraMirrorNote => 'Others see you as you are.';

  @override
  String get cameraTurnOn => 'Turn camera on';

  @override
  String get cameraFailed =>
      'The camera did not open. Another program may be using it.';

  @override
  String get cameraOpening => 'Opening the camera…';

  @override
  String get cameraOptions => 'Camera settings';

  @override
  String get cameraPreviewAndOn => 'Preview and turn on…';

  @override
  String get micOptions => 'Microphone settings';

  @override
  String get micAllSettings => 'All microphone settings…';

  @override
  String get drawMove => 'Select: move, resize, change or delete any drawing';

  @override
  String get drawLaser => 'Pointer: a glowing trail that fades at once';

  @override
  String get drawCurve =>
      'Curve: drag a line, then move the mouse to bend it and click';

  @override
  String get drawPoly =>
      'Polyline: click point by point; finish with the right button, Esc or a double click';

  @override
  String get drawText => 'Text: click, type and press Enter';

  @override
  String get drawTextHint => 'Text…';

  @override
  String get drawCurveHint => 'Move the mouse to bend it and click';

  @override
  String get drawImage => 'Picture from the computer';

  @override
  String get drawImageHint =>
      'Drag to mark the place for the picture or just click. Esc to cancel';

  @override
  String get drawImageFailed => 'Could not open the picture';

  @override
  String get drawImageNoClipboard => 'There is no picture in the clipboard';

  @override
  String get drawLock => 'Lock: cannot be moved or erased by accident';

  @override
  String get drawUnlock => 'Unlock';

  @override
  String get drawResize => 'Drag to resize';

  @override
  String get drawWidth => 'Thickness';

  @override
  String get drawAlpha => 'Opacity';

  @override
  String get drawTail => 'Trail';

  @override
  String drawTailSeconds(String value) {
    return '$value s';
  }

  @override
  String get drawColor => 'Colour';

  @override
  String get drawColorCustom => 'Custom colour';

  @override
  String get drawTextEdit => 'Edit text';

  @override
  String get drawFontSans => 'Regular';

  @override
  String get drawFontRound => 'Rounded';

  @override
  String get drawFontSerif => 'Serif';

  @override
  String get drawFontMono => 'Monospace';

  @override
  String get drawFontHand => 'Handwritten';

  @override
  String get drawFontPoster => 'Poster';

  @override
  String get drawTextBold => 'Bold';

  @override
  String get drawTextSize => 'Size';

  @override
  String get drawPlateNone => 'No background';

  @override
  String get drawPlateDark => 'Dark plate';

  @override
  String get drawPlateLight => 'Light plate';

  @override
  String get drawPlateColor => 'Plate in the text colour';

  @override
  String get drawBackground => 'Board colour and pattern';

  @override
  String get drawPattern => 'Pattern';

  @override
  String get drawPatternNone => 'No pattern';

  @override
  String get drawPatternDots => 'Dots';

  @override
  String get drawPatternGrid => 'Grid';

  @override
  String get drawPatternLines => 'Lines';

  @override
  String get drawLook => 'Colour and thickness';

  @override
  String get drawImagePaste => 'Picture from the clipboard';

  @override
  String get drawSave => 'Save drawing';

  @override
  String get drawFade => 'Disappears by itself';

  @override
  String get drawMoveHandle => 'Move';

  @override
  String get drawSaveSnapshot => 'Snapshot with the drawing';

  @override
  String get drawSaveBoard => 'Board with the background';

  @override
  String get drawSaveOnly => 'Only the drawing';

  @override
  String drawSaveToChat(String what) {
    return '$what: to the call chat';
  }

  @override
  String drawSaveToFile(String what) {
    return '$what: to a file';
  }

  @override
  String drawSaved(String path) {
    return 'Drawing saved: $path';
  }

  @override
  String get drawSentToChat => 'Drawing sent to the chat';

  @override
  String get drawNothingToUndo => 'Nothing more to undo';

  @override
  String get drawCleared => 'Clearing undone';

  @override
  String get drawPerm => 'Who can draw on my screen';

  @override
  String get drawPermAll => 'Everyone';

  @override
  String get drawPermNone => 'Nobody';

  @override
  String get drawPermSome => 'Only chosen people';

  @override
  String get drawForbidden => 'The person sharing turned drawing off for you';

  @override
  String get callRecordCall => 'Record the call, it will be sent to the chat';

  @override
  String get callRecordCallAsk =>
      'Record the call, everyone will be asked for consent';

  @override
  String get callRecordCallStop => 'Stop recording the call';

  @override
  String callRecordStream(String name) {
    return 'Record the stream: $name';
  }

  @override
  String get callRecordMine => 'Record my screen';

  @override
  String get callRecordStreamStop => 'Stop recording the stream';

  @override
  String get callRecordNoStreams => 'Nobody is sharing a screen right now';

  @override
  String get callRecordingStream => 'Recording the stream';

  @override
  String callRecordingStreamBy(String names) {
    return 'Recording the stream: $names';
  }

  @override
  String get callRecordSent => 'The call recording was sent to the chat';

  @override
  String get windowMinimize => 'Minimise';

  @override
  String get windowMaximize => 'Maximise';

  @override
  String get settingMicCompress => 'Compressor';

  @override
  String get settingMicCompressDescription =>
      'Makes quiet louder and loud quieter: the voice sounds even.';

  @override
  String get settingMicLimiter => 'Limiter';

  @override
  String get settingMicLimiterDescription =>
      'A shout or a desk hit will not deafen others.';

  @override
  String get settingCallSounds => 'Call sounds';

  @override
  String get settingCallSoundsDescription =>
      'Someone joined or left, a click when the microphone is turned on or off.';

  @override
  String get settingNotifyMode => 'What to notify about';

  @override
  String get notifyAll => 'All messages';

  @override
  String get notifyPersonal => 'Direct messages only';

  @override
  String get notifyOff => 'Nothing';

  @override
  String get settingMessageSound => 'Message sound';

  @override
  String get settingMessageSoundDescription =>
      'A soft signal when a new message arrives.';

  @override
  String get settingNoticeCards => 'Message cards in the app';

  @override
  String get settingNoticeCardsDescription =>
      'A message from another chat appears as a card in the top right.';

  @override
  String get penPanel => 'Drawing on the screen';

  @override
  String get penStart => 'Draw on the screen (Ctrl+Shift+D)';

  @override
  String get penStop => 'Stop drawing on the screen';

  @override
  String get penDone => 'Done';

  @override
  String get callControlPanel => 'Screen control';

  @override
  String get controlMouse => 'Mouse';

  @override
  String get controlKeyboard => 'Keyboard';

  @override
  String get controlSystem => 'System windows';

  @override
  String get controlSystemNote =>
      'The command line, PowerShell, the registry editor, the task manager and shortcuts with the Win key stay closed. They can be opened separately.';

  @override
  String controlSystemAsk(String name, String what) {
    return '$name asks to open: $what';
  }

  @override
  String get controlSystemWarning =>
      'Anything on your computer can be changed or deleted through system windows. Allow it only if you trust this person and see what is going on.';

  @override
  String get controlSystemOne => 'Only this window';

  @override
  String get controlSystemAll => 'All until control ends';

  @override
  String get controlSystemIsClosed => 'System windows are closed.';

  @override
  String get controlSystemIsOpen =>
      'System windows are open until control ends.';

  @override
  String controlSystemOneOpen(String what) {
    return 'One window is open: $what.';
  }

  @override
  String controlClosed(String what) {
    return 'Closed for control: $what';
  }

  @override
  String get controlClosedAsk => 'Ask for access';

  @override
  String get controlClosedWaiting => 'Waiting for an answer…';

  @override
  String controlClosedRefused(String what) {
    return 'Access was not given: $what';
  }

  @override
  String get systemCommandLine => 'Command line';

  @override
  String get systemPowerShell => 'PowerShell';

  @override
  String get systemTerminal => 'Terminal';

  @override
  String get systemRegistry => 'Registry editor';

  @override
  String get systemTaskManager => 'Task manager';

  @override
  String get systemManagement => 'Computer management';

  @override
  String get systemRun => 'Run';

  @override
  String get systemWinKey => 'shortcuts with the Win key';

  @override
  String get controlEmergency => 'Emergency stop: Esc twice or Ctrl+Alt+Esc';

  @override
  String get settingsSectionConnection => 'Connection';

  @override
  String get qualityExcellent => 'excellent';

  @override
  String get qualityGood => 'good';

  @override
  String get qualityPoor => 'poor';

  @override
  String get qualityLost => 'connection lost';

  @override
  String get qualityUnknown => 'not known yet';

  @override
  String get statVoice => 'Voice';

  @override
  String get statNoCall =>
      'You are not in a call. Join a voice channel to see ping and losses here.';

  @override
  String get statPing => 'Ping';

  @override
  String get statQuality => 'Connection quality';

  @override
  String get statLoss => 'Loss';

  @override
  String get statJitter => 'Jitter';

  @override
  String get statCodec => 'Codec';

  @override
  String get statTraffic => 'Upload / download';

  @override
  String get statVideoOut => 'Your video';

  @override
  String get statVideoIn => 'Incoming video';

  @override
  String get statChat => 'Chat';

  @override
  String get statState => 'State';

  @override
  String get statConnected => 'Connected';

  @override
  String get statReconnecting => 'Reconnecting…';

  @override
  String get statServer => 'Server address';

  @override
  String get statServerSection => 'Server (only admins see this)';

  @override
  String get statLoading => 'Asking the server…';

  @override
  String get statUptime => 'Uptime';

  @override
  String get statCpu => 'Processor load';

  @override
  String get statMemory => 'Memory';

  @override
  String get statMemoryApp => 'Used by the messenger';

  @override
  String get statDisk => 'Free disk space';

  @override
  String get statFiles => 'Files in chats';

  @override
  String get statOnline => 'Online / in calls';

  @override
  String get statUsers => 'Users / messages';

  @override
  String get statOpen => 'Connection statistics';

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
    return '$v%';
  }

  @override
  String statKbps(int up, int down) {
    return '$up / $down kbit/s';
  }

  @override
  String statOf(String a, String b) {
    return '$a of $b';
  }

  @override
  String statUptimeValue(int d, int h, int m) {
    return '$d d $h h $m min';
  }

  @override
  String get codeTitle => 'Encryption code';

  @override
  String get codeHintCall =>
      'Compare these emoji with the others by voice. If they match for everyone, only you can hear the conversation.';

  @override
  String get codeHintSecret =>
      'Compare these emoji with the other person in some other way. If they match, only the two of you can read the chat.';

  @override
  String get windowOpenMini => 'Mini window on top of all programs';

  @override
  String get callMutedByAdmin => 'Muted by an admin';

  @override
  String get callMuteForAll => 'Mute for everyone';

  @override
  String get callUnmuteForAll => 'Unmute';

  @override
  String get leaveCallTitle => 'You are in a call';

  @override
  String get leaveCallText => 'Switching the account will end the call.';

  @override
  String get leaveCallStay => 'Stay';

  @override
  String get leaveCallGo => 'Leave the call and switch';

  @override
  String floatingSoundOnly(String name) {
    return '$name: sound only';
  }

  @override
  String get floatingShow => 'Show the picture';

  @override
  String get floatingHide => 'Hide the picture, sound only';

  @override
  String get floatingOpen => 'Open the call';

  @override
  String get callLogTitle => 'Call';

  @override
  String get callLogNoAnswer => 'No answer';

  @override
  String get callLogMissed => 'Missed call';

  @override
  String get callLogOutgoing => 'Outgoing call';

  @override
  String get callLogIncoming => 'Incoming call';

  @override
  String get callLogWithoutMe => 'A call without you';

  @override
  String get callLogAgain => 'Call again';

  @override
  String durationHours(int h, int m) {
    return '$h h $m min';
  }

  @override
  String durationMinutes(int m, int s) {
    return '$m min $s s';
  }

  @override
  String durationSeconds(int s) {
    return '$s s';
  }

  @override
  String get spellNone => 'No suggestions';

  @override
  String get spellLearn => 'Add to dictionary';

  @override
  String get fieldCut => 'Cut';

  @override
  String get fieldPaste => 'Paste';

  @override
  String get fieldSelectAll => 'Select all';

  @override
  String get sendSpoiler => 'Send as spoiler';

  @override
  String get ttlCustom => 'Custom time…';

  @override
  String get ttlTitle => 'Disappearing message';

  @override
  String get ttlHours => 'Hours';

  @override
  String get ttlMinutes => 'Minutes';

  @override
  String get ttlSeconds => 'Seconds';

  @override
  String ttlHint(String ttl) {
    return 'Disappears $ttl after opening';
  }

  @override
  String get ttlRange => 'From 1 second to 23:59:59';

  @override
  String get ttlDone => 'Done';

  @override
  String get scheduledSendNow => 'Send now';

  @override
  String scheduledMore(int count) {
    return '$count more';
  }

  @override
  String get dropHint => 'Drop the files to send them';

  @override
  String get attachSpoiler => 'Hide under a spoiler';

  @override
  String get attachSpoilerHint =>
      'The picture or video stays blurred until pressed';

  @override
  String get attachDisappearing => 'Disappearing message';

  @override
  String get attachDisappearingHint =>
      'The other person opens it with a press, then the countdown starts';

  @override
  String get imageCopied => 'Picture copied';

  @override
  String get imageCopyFailed => 'Could not copy the picture';

  @override
  String get imageCopy => 'Copy picture';

  @override
  String get fileSaveAs => 'Save to Downloads';

  @override
  String get spoilerHint => 'Spoiler';

  @override
  String get videoSound => 'Sound';

  @override
  String get videoExpand => 'Full screen';

  @override
  String get stickerMake => 'Make a sticker';

  @override
  String get stickerCopy => 'Copy sticker to my pack';

  @override
  String get msgReaders => 'Read by';

  @override
  String msgReadAt(String when) {
    return 'Read $when';
  }

  @override
  String get msgNotRead => 'Not read yet';

  @override
  String get msgReactions => 'Reactions';

  @override
  String whenToday(String time) {
    return 'today at $time';
  }

  @override
  String get readersNone => 'Nobody has read it yet';

  @override
  String msgOpenHidden(String ttl) {
    return 'Press to open · disappears in $ttl';
  }

  @override
  String get msgForwardedHidden => 'Forwarded message';

  @override
  String get draftLabel => 'Draft:';

  @override
  String get msgForwardSearch => 'Find a chat';

  @override
  String get msgForwardHide => 'Hide the author';

  @override
  String msgForwardSend(int count) {
    return 'Forward to $count';
  }

  @override
  String get stickerToPack => 'Pack';

  @override
  String get stickerEmoji => 'Emoji';

  @override
  String get stickerMakeTitle => 'New sticker';

  @override
  String get stickerPickFirst => 'Choose a picture';

  @override
  String get stickerBadImage => 'The picture cannot be read';

  @override
  String get stickerPickImage => 'Choose a picture';

  @override
  String get stickerOutline => 'White outline';

  @override
  String get stickerOutlineHint =>
      'Best for pictures with a transparent background';

  @override
  String get stickerNamePack => 'Name the new pack';

  @override
  String get stickerTelegram => 'Pack from Telegram';

  @override
  String get stickerTelegramTitle => 'Stickers from Telegram';

  @override
  String get stickerTelegramHint =>
      'Paste a link to a pack. All its stickers, animated ones too, become your pack.';

  @override
  String get stickerTelegramLink => 'Pack link';

  @override
  String get stickerTelegramImport => 'Import';

  @override
  String get stickerRecent => 'Recent';

  @override
  String get stickerRecentRemove => 'Remove from recent';

  @override
  String get stickerFavorites => 'Favorites';

  @override
  String get stickerFavoriteAdd => 'Add to favorites';

  @override
  String get stickerFavoriteRemove => 'Remove from favorites';

  @override
  String get stickerFavoritesEmpty =>
      'Add stickers to favorites from their menu, and they appear here.';

  @override
  String stickerFavoritesFull(int max) {
    return 'There is room for $max favorite stickers. Remove some to add new ones.';
  }

  @override
  String get stickerTelegramUpdate => 'Update from Telegram';

  @override
  String get stickerTelegramUpdated => 'The pack is updated';

  @override
  String get stickerTelegramSame => 'The pack has not changed in Telegram';

  @override
  String get stickerAdd => 'Add stickers';

  @override
  String get statusBusyFeminine => 'Busy';

  @override
  String contactRequestTitle(String name) {
    return 'Contact request: $name';
  }

  @override
  String get contactRequestNote => 'Message with the request';

  @override
  String get contactRequestNoteHint => 'For example: hi, it\'s Anna from work';

  @override
  String contactRequestNoteLimit(int max) {
    return 'Optional, up to $max characters';
  }

  @override
  String get contactRequestSend => 'Send request';

  @override
  String get contactAdded => 'Added to contacts';

  @override
  String get contactWants => 'Wants to add you to contacts';

  @override
  String contactsBlockAsk(String name) {
    return '$name will not be able to write to you or call you. You can unblock them in contacts.';
  }

  @override
  String get friendInviteTitle => 'Contact invite';

  @override
  String friendInviteAsk(String address) {
    return 'Add $address to contacts?';
  }

  @override
  String get memberMakeAdmin => 'Make admin';

  @override
  String get memberRemoveAdmin => 'Remove admin rights';

  @override
  String get memberAllowInvite => 'Allow inviting';

  @override
  String get memberDenyInvite => 'Forbid inviting';

  @override
  String get memberAllowChannels => 'Allow creating channels';

  @override
  String get memberDenyChannels => 'Forbid creating channels';

  @override
  String get memberKickSpace => 'Remove from the server';

  @override
  String get memberKickGroup => 'Remove from the group';

  @override
  String get memberKickTitle => 'Remove member';

  @override
  String memberKickAsk(String name, String room) {
    return 'Remove $name from “$room”?';
  }

  @override
  String get memberKick => 'Remove';

  @override
  String get roleInviter => 'can invite';

  @override
  String get roleChannelMaker => 'can create channels';

  @override
  String get deletePasswordNeeded => 'Enter your account password';

  @override
  String get deletePasswordWrong => 'Wrong password';

  @override
  String get deletePassword => 'Account password';

  @override
  String get deleteForbidden => 'Only the owner can delete it';

  @override
  String get deleteGroup => 'Delete group';

  @override
  String get deleteSpace => 'Delete server';

  @override
  String get deleteChannel => 'Delete channel';

  @override
  String get deleteChat => 'Delete chat';

  @override
  String get deleteAction => 'Delete';

  @override
  String deleteGroupAsk(String name) {
    return 'The group “$name” and all its messages will disappear for every member. This cannot be undone.';
  }

  @override
  String deleteSpaceAsk(String name) {
    return 'The server “$name”, all its channels and messages will disappear for every member. This cannot be undone.';
  }

  @override
  String deleteChannelAsk(String name) {
    return 'The channel “$name” and its messages will disappear for everyone. This cannot be undone.';
  }

  @override
  String deleteChatAsk(String name) {
    return 'Delete the chat with $name? It will disappear from all your devices.';
  }

  @override
  String deleteForBoth(String name) {
    return 'Also delete for $name';
  }

  @override
  String groupLeaveAsk(String name) {
    return 'Leave the group “$name”? You can return only if you are added again.';
  }

  @override
  String roomDeletedBy(String who, String title) {
    return '$who: chat “$title” deleted';
  }

  @override
  String birthdayTodayHint(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '🎂 Birthdays today: $names!',
      one: '🎂 It is $names\'s birthday today!',
    );
    return '$_temp0';
  }

  @override
  String get proposeTitle => 'Suggest a member';

  @override
  String get proposeText =>
      'You have no right to invite to this server. Choose who to suggest, and the owner or an admin will decide.';

  @override
  String get proposeNobody => 'All your contacts are already on the server';

  @override
  String get proposeAction => 'Suggest';

  @override
  String get proposeDone => 'Suggested';

  @override
  String get proposalsTitle => 'Suggested members';

  @override
  String proposalsCount(int count) {
    return 'Suggested members: $count';
  }

  @override
  String get proposalsNone => 'No suggestions';

  @override
  String proposalBy(String name) {
    return 'Suggested by $name';
  }

  @override
  String spaceMenuProposals(int count) {
    return 'Server menu · suggestions: $count';
  }

  @override
  String get channelAccess => 'Who sees the channel';

  @override
  String channelAccessOf(String name) {
    return 'Who sees the channel “$name”';
  }

  @override
  String get channelAccessHint =>
      'Only admins and the people you tick see the channel';

  @override
  String get channelAccessNobody =>
      'The server has only admins so far, they see everything';

  @override
  String get personCommonHidden =>
      'This person hides groups and servers in common';

  @override
  String get privacyHideCommon => 'Hide groups and servers in common';

  @override
  String get privacyHideCommonDescription =>
      'Others will not see in your profile which groups you share';

  @override
  String get profileRealName => 'First and last name';

  @override
  String get profileRealNameHint =>
      'People can find you by them in search. In chats they are shown only if you allow it below.';

  @override
  String get profileFirstName => 'First name';

  @override
  String get profileLastName => 'Last name';

  @override
  String get profileColor => 'Name colour';

  @override
  String get profileColorHint =>
      'Your name has this colour in groups and on servers';

  @override
  String get profileColorPick => 'Choose a colour';

  @override
  String get profileColorReset => 'Restore the usual colour';

  @override
  String get profileGender => 'Gender';

  @override
  String get profileGenderHint =>
      'Only you see it. Some languages use it to choose word endings.';

  @override
  String get profileGenderNone => 'Not set';

  @override
  String get profileGenderMale => 'Male';

  @override
  String get profileGenderFemale => 'Female';

  @override
  String trayUnread(String app, int count) {
    return '$app — unread: $count';
  }

  @override
  String unreadCount(int count) {
    return 'Unread: $count';
  }

  @override
  String get fileReveal => 'Show in folder';

  @override
  String p2pDone(String name) {
    return 'File “$name” downloaded';
  }

  @override
  String get mutedTitle => 'Muted chats';

  @override
  String get mutedEmpty => 'Notifications are on in all chats.';

  @override
  String get mutedEnable => 'Turn on';

  @override
  String mutedChannel(String space, String channel) {
    return '$space — $channel';
  }

  @override
  String get storageDownloads => 'Downloads';

  @override
  String get storageDownloadsHint => 'Files and call recordings are saved here';

  @override
  String get storageDownloadsOpen => 'Open downloads';

  @override
  String get storageFull =>
      'You have run out of space on the server: new files will not be sent until you delete old ones.';

  @override
  String get storageAlmostFull =>
      'Your space on the server is almost full. Delete what you do not need in “My files”.';

  @override
  String get storagePlaceAll => 'Everywhere';

  @override
  String get storagePlaceOther => 'Stickers, avatars and other';

  @override
  String get storagePlaceGone => 'A chat that no longer exists';

  @override
  String storagePlaceSize(String name, String size) {
    return '$name — $size';
  }

  @override
  String get storageFilterAll => 'All';

  @override
  String get storageFilterMedia => 'Media';

  @override
  String get storageFilterFiles => 'Files';

  @override
  String get storageOrderOldest => 'Oldest first';

  @override
  String get storageNothing => 'Nothing matches this filter.';

  @override
  String storageSelectAll(int count) {
    return 'Select all ($count)';
  }

  @override
  String get roomStorage => 'My files in this chat';

  @override
  String get logTitle => 'App log';

  @override
  String get logHint =>
      'Start, connection, calls, errors. It has no message texts, addresses are hidden. It is sent only with your report.';

  @override
  String get logOpen => 'Show log';

  @override
  String storageAge(String age) {
    String _temp0 = intl.Intl.selectLogic(age, {
      'week': 'Older than a week',
      'month': 'Older than a month',
      'quarter': 'Older than three months',
      'year': 'Older than a year',
      'other': 'All time',
    });
    return '$_temp0';
  }

  @override
  String get themeGroupSidebar => 'Chat list on the left';

  @override
  String get themeGroupPanel => 'Bottom panel: profile and call';

  @override
  String get themeGroupBubbles => 'Message bubbles';

  @override
  String get themeGroupComposer => 'Message field';

  @override
  String get themeGroupMembers => 'Members on the right';

  @override
  String get themeGroupMenu => 'Menu';

  @override
  String get themeGroupWindow => 'Windows and settings';

  @override
  String get themeGroupPalette => 'Shared palette';

  @override
  String get themeGroupPaletteHint =>
      'These colours change many places at once. To change just one thing, look for it in the groups above.';

  @override
  String get themeElSidebar => 'Chat list background';

  @override
  String get themeElSearch => 'Search field';

  @override
  String get themeElPanel => 'Panel background';

  @override
  String get themeElComposer => 'Message field background';

  @override
  String get themeElMembers => 'Members panel background';

  @override
  String get themeElMenu => 'Menu background';

  @override
  String get themeElWindow => 'Window background';

  @override
  String get themeElRowHover => 'Chat under the cursor';

  @override
  String get themeElRowActive => 'Selected chat';

  @override
  String get themeEditorDone => 'Done';

  @override
  String get themeEditorHint =>
      'You can move and collapse this window. The app next to it changes at once, and the place coloured by a group gets an outline.';

  @override
  String get toolExpand => 'Expand';

  @override
  String get toolCollapse => 'Collapse';

  @override
  String get toolCancel => 'Close without saving';

  @override
  String get previewButton => 'Button';

  @override
  String get previewLink => 'Link';

  @override
  String get previewChatSelected => 'Selected chat';

  @override
  String get previewChatHover => 'Chat under the cursor';

  @override
  String get previewChat => 'Ordinary chat';

  @override
  String get previewHello => 'Hi!';

  @override
  String get previewMyName => 'My name';

  @override
  String get previewName => 'Anna';

  @override
  String get previewMessage => 'Ordinary message';

  @override
  String get previewTheirs => 'Their message';

  @override
  String get previewTyped => 'Typed text';

  @override
  String get previewHint => 'Hint in an empty field';

  @override
  String get previewSend => 'Send';

  @override
  String get previewMenuItem => 'Reply';

  @override
  String get previewMenuHover => 'Copy';

  @override
  String get previewWindowTitle => 'Window title';

  @override
  String get previewWindowText => 'Text inside a window';

  @override
  String get previewField => 'Input field';

  @override
  String get previewMineBubble => 'My message';

  @override
  String get msgUnselect => 'Unselect';

  @override
  String get msgSelectCancel => 'Cancel selection';

  @override
  String get penMouse => 'Ordinary mouse, no drawing (Esc)';

  @override
  String get adminTitle => 'Server management';

  @override
  String get adminOverview => 'Load';

  @override
  String get adminSettings => 'Settings';

  @override
  String get adminUsers => 'People';

  @override
  String get adminServers => 'Servers';

  @override
  String get adminSettingsHint =>
      'After saving, the server restarts and the connection drops for a few seconds. Domain, HTTPS and calls are changed through the installer.';

  @override
  String get adminSave => 'Save';

  @override
  String get adminSaved => 'Settings saved';

  @override
  String adminRejected(String reason) {
    return 'The server rejected the setting: $reason';
  }

  @override
  String get adminSecretSet => 'Set. Enter a new value to replace it';

  @override
  String get adminUserSearch => 'Search by name';

  @override
  String get adminIsAdmin => 'admin';

  @override
  String get adminBlocked => 'login closed';

  @override
  String adminRegistered(String date) {
    return 'since $date';
  }

  @override
  String get adminGiveRights => 'Make server admin';

  @override
  String get adminRemoveRights => 'Remove admin rights';

  @override
  String get adminBlock => 'Close login';

  @override
  String get adminUnblock => 'Open login';

  @override
  String adminBlockTitle(String name) {
    return 'Close login for $name?';
  }

  @override
  String get adminBlockText =>
      'This person will be logged out on all devices and cannot log in until you open login again. Their chats stay.';

  @override
  String get adminServersHint =>
      'Servers learn about each other on their own. They give encrypted account copies to reliable ones for safekeeping. If you have several servers, mark them as trusted on each of them.';

  @override
  String get adminBackedUp => 'People with a backup copy';

  @override
  String get adminMirrorsHere => 'Copies kept here for others';

  @override
  String get adminServerDomain => 'Domain of another server';

  @override
  String get adminServerAdd => 'Introduce';

  @override
  String adminServerAdded(String domain) {
    return 'Server $domain added';
  }

  @override
  String get adminServersEmpty => 'No other servers known yet';

  @override
  String get adminServerUp => 'online';

  @override
  String adminServerDown(String time) {
    return 'silent since $time';
  }

  @override
  String get adminServerOpen => 'open sign-up';

  @override
  String get adminServerMirrors => 'keeps copies';

  @override
  String get adminServerTelegram => 'helps with stickers';

  @override
  String get adminServerTrusted => 'trusted';

  @override
  String get adminServerTrust => 'Trust';

  @override
  String get adminServerUntrust => 'Stop trusting';

  @override
  String get adminServerTrustNew => 'This is my server, trust it';

  @override
  String adminServerTrustDone(String domain) {
    return '$domain is now trusted. Mark this server there too, trust works in one direction.';
  }

  @override
  String adminServerUntrustDone(String domain) {
    return '$domain is no longer trusted';
  }

  @override
  String get backupServerSearching => 'No suitable server yet, no copy is kept';

  @override
  String get backupServerAuto => 'Choose automatically';

  @override
  String get backupServerAutoOn =>
      'The backup server will be chosen automatically';

  @override
  String outageNoBackup(String since) {
    return 'The server has been silent since $since. The account has no backup server. History is available, new messages will be sent when the server is back.';
  }

  @override
  String outageReady(String since, String server) {
    return 'The server has been silent since $since. You can continue on the backup server $server.';
  }

  @override
  String outageBackupSilent(String since, String server) {
    return 'The server has been silent since $since, and so is the backup $server. Check your network.';
  }

  @override
  String get outageMove => 'Move to the backup';

  @override
  String get outageMoveTitle => 'Moving to the backup server';

  @override
  String outageMoveHelp(String server) {
    return 'The account will continue on $server. Your contacts will learn the new address on their own, and the earlier chats stay on this device for reading. Enter your current password.';
  }

  @override
  String get outageNoCopy => 'This server has no copy of the account';

  @override
  String get chatArchived =>
      'Chats from the previous server. They are read-only.';

  @override
  String get setName => 'Server name';

  @override
  String get setNameHelp => 'Users see it.';

  @override
  String get setRegistration => 'Sign-up';

  @override
  String get setRegistrationHelp => 'Who can create an account on the server.';

  @override
  String get setInvite => 'Server code';

  @override
  String get setInviteHelp =>
      'The first account signs up with it. Other people come with one-time invites.';

  @override
  String get setFileMax => 'Largest file, MB';

  @override
  String get setFileMaxHelp => 'Larger files are sent directly between people.';

  @override
  String get setFileQuota => 'Space per person, MB';

  @override
  String get setFileQuotaHelp =>
      'How many files in total one person can upload. 0 means no limit.';

  @override
  String get setDiskReserve => 'Free disk space to keep, MB';

  @override
  String get setDiskReserveHelp =>
      'When less than this is left, new files are refused, and messages keep working. 0 means no reserve.';

  @override
  String get setStun => 'STUN servers';

  @override
  String get setStunHelp =>
      'Help send files directly, host:port separated by commas. Empty: local network only.';

  @override
  String get setAdmins => 'Server admins';

  @override
  String get setAdminsHelp =>
      'Names separated by commas. Empty: the first registered user.';

  @override
  String get setTelegramToken => 'Telegram bot token';

  @override
  String get setTelegramTokenHelp =>
      'Allows importing sticker packs by link. Get the token from @BotFather.';

  @override
  String get setTelegramProxy => 'Telegram proxy';

  @override
  String get setTelegramProxyHelp =>
      'If Telegram is unreachable from the server: socks5h://host:port or http://host:port.';

  @override
  String get setTelegramShare => 'Stickers for other servers';

  @override
  String get setTelegramShareHelp =>
      'Fetch Telegram packs for servers that cannot reach it.';

  @override
  String get setSeeds => 'First known servers';

  @override
  String get setSeedsHelp =>
      'The server learns about the others through them. Domains separated by commas.';

  @override
  String get setFederation => 'Connection with other servers';

  @override
  String get setFederationHelp =>
      'Without it people can only chat inside this server.';

  @override
  String get setFederationDeny => 'Forbidden servers';

  @override
  String get setFederationDenyHelp => 'Domains separated by commas.';

  @override
  String get setFederationAllow => 'Only these servers';

  @override
  String get setFederationAllowHelp =>
      'If not empty, only they are connected. Domains separated by commas.';

  @override
  String get setTrusted => 'Trusted servers';

  @override
  String get setTrustedHelp =>
      'Your other servers. There are no request limits between trusted servers, they are the first choice for backup copies and share stickers from Telegram. List this server on them too. Domains separated by commas.';

  @override
  String get setFederationPeers => 'Show known servers';

  @override
  String get setFederationPeersHelp =>
      'Helps other servers and new people find the network.';

  @override
  String get setMirrors => 'Keep copies of other accounts';

  @override
  String get setMirrorsHelp =>
      'The server becomes a backup for people from other servers. Copies are encrypted.';

  @override
  String get setRelay => 'Relay for home computers';

  @override
  String get setRelayHelp =>
      'Opens servers running on home PCs to the internet.';

  @override
  String get setRelayDomain => 'Relay domain';

  @override
  String get setRelayDomainHelp => 'Empty: the server\'s domain.';

  @override
  String get setRelayMax => 'Servers through the relay';

  @override
  String get setRelayMaxHelp =>
      'How many home servers can work at the same time.';

  @override
  String get setDirectory => 'List of open servers';

  @override
  String get setDirectoryHelp =>
      'Publish a signed list of servers with open sign-up.';

  @override
  String get setReportsTo => 'Who gets reports';

  @override
  String get setReportsToHelp =>
      'A name on this server or an address name@domain. Everyone here may write to this person, and only they can read the reports. Empty: a report can only be saved to a file.';

  @override
  String get setCallMbit => 'Channel of the calls, Mbit/s';

  @override
  String get setCallMbitHelp =>
      'Streams that go through the server share it and get a lower quality before it is full. 0: no limit.';

  @override
  String get setExtensions => 'Catalogue of extensions';

  @override
  String get setExtensionsHelp =>
      'People publish their extensions here for everyone.';

  @override
  String get languageTitle => 'Language';

  @override
  String get languageSystem => 'As in the system';

  @override
  String get languagePick => 'Choose your language';

  @override
  String get serversImageHelper => 'Leave empty to run the released server';

  @override
  String get languageName => 'English';

  @override
  String get languageContinue => 'Continue';

  @override
  String get decimalPoint => '.';

  @override
  String get monthsShort => 'Jan,Feb,Mar,Apr,May,Jun,Jul,Aug,Sep,Oct,Nov,Dec';

  @override
  String dateShort(int day, int month, String dd, String mm, String name) {
    return '$day $name';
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
    return '$day $name $year';
  }

  @override
  String quoted(String text) {
    return '“$text”';
  }

  @override
  String get inviteOnceText =>
      'Each link works for one person: they sign up with it and appear in your contacts right away. People you invite cannot invite others.';

  @override
  String get inviteOnceAdminText =>
      'Each link works for one person: they sign up with it and appear in your contacts right away. The people you invite can invite others the same way, but their guests cannot.';

  @override
  String get inviteOnceCreate => 'Create a one-time link';

  @override
  String get inviteOnceUnused => 'Not used yet';

  @override
  String get inviteOnceDelete => 'Cancel the link';

  @override
  String get inviteOnceLimit =>
      'Too many unused links. Cancel the ones you do not need';

  @override
  String get inviteContactText =>
      'The link adds you to each other if the friend already has an account. Only the administrator and the people they invited can bring new people to this server.';

  @override
  String updateTitle(String version) {
    return 'Version $version is available';
  }

  @override
  String updateText(String version) {
    return 'You have $version. The update takes less than a minute, the app restarts by itself.';
  }

  @override
  String get updateCall => 'You are in a call: it will be interrupted.';

  @override
  String get updateLater => 'Run this version';

  @override
  String get updateNow => 'Update';

  @override
  String updateDownloading(int percent) {
    return 'Downloading: $percent %';
  }

  @override
  String updateBar(String version) {
    return 'New version $version is available';
  }

  @override
  String get updateCheck => 'Check for updates';

  @override
  String get updateChecking => 'Checking for updates…';

  @override
  String get updateLatest => 'You have the latest version';

  @override
  String updateVersion(String version) {
    return 'Version $version';
  }

  @override
  String get updateFailed =>
      'Could not update. Try again or download the new version from the site and unpack it over this one.';

  @override
  String get updateOpenPage => 'Open the site';

  @override
  String get pickTitle => 'When to send';

  @override
  String get pickTime => 'Time';

  @override
  String get pickTimeWrong => 'For example, 18:30';

  @override
  String get settingHighPassSlope => 'Steepness of the cut';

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
      'Shows which frequencies the microphone picks up now, and lets you turn down the unwanted ones.';

  @override
  String get micEqSound => 'Microphone';

  @override
  String get micEqResult => 'What others hear';

  @override
  String get micEqNoise => 'Constant noise';

  @override
  String get micEqHint =>
      'Press the graph to add a point and drag it: down makes the frequency quieter, up makes it louder. The wheel over a point changes its width, a double click removes it.';

  @override
  String get micEqWidth => 'Width';

  @override
  String get micEqRemove => 'Remove the point';

  @override
  String get micEqClear => 'Remove all points';

  @override
  String get addressCopied => 'Address copied';

  @override
  String get profilePhoto => 'Profile photo';

  @override
  String get profileNickname => 'Nickname';

  @override
  String get profileNicknameEmoji => 'Add an emoji';

  @override
  String get profileShowRealName => 'Show first and last name';

  @override
  String get profileShowRealNameHint =>
      'Everyone sees them: in chats, in groups and in search.';

  @override
  String get profileNameLook => 'How the name looks';

  @override
  String get profileNamePreview => 'Others see';

  @override
  String get settingsSectionHotkeys => 'Hotkeys';

  @override
  String get hotkeysNote =>
      'A plain letter or digit does not work while you type.';

  @override
  String get hotkeysShareNote =>
      'Combinations with Ctrl or Alt and F1–F12 also work above other programs: voice and stream during a call, drawing while you share your screen, the system ones always.';

  @override
  String get hotkeyNone => 'Not set';

  @override
  String get hotkeyPress => 'Press a key…';

  @override
  String get hotkeyRemove => 'Remove the key';

  @override
  String get hotkeyHold => 'While held';

  @override
  String get hotkeyToggle => 'On and off';

  @override
  String get hotkeysModeNote =>
      'A key either works while you hold it or switches. While the microphone key is held, the microphone is the other way round: one that is off works until you let go.';

  @override
  String get stickerSend => 'Send';

  @override
  String get peopleAdd => 'Add people';

  @override
  String get peopleAdded => 'Added';

  @override
  String get peopleAllInside => 'All your contacts are already here';

  @override
  String get peopleNoContacts => 'You have no contacts yet';

  @override
  String get peopleFromContacts => 'From contacts';

  @override
  String get peopleByLink => 'By link';

  @override
  String get accountDeletedName => 'Deleted account';

  @override
  String get chatPeerDeleted =>
      'This account is deleted. The chat is read-only.';

  @override
  String get accountDelete => 'Delete account';

  @override
  String get accountDeleteHint =>
      'For good, on all devices. It cannot be restored.';

  @override
  String accountDeleteText(String address) {
    return 'Your profile, contacts, settings, keys and Saved messages are erased, and nobody can take the name $address again.\n\nPeople keep the chats with you but cannot write there. Your groups and servers go to the senior administrator, or else to the longest-standing member; the ones without other people are deleted.';
  }

  @override
  String get accountDeleteErase =>
      'Also erase all my messages and files for everyone';

  @override
  String get accountDeleteEraseHint =>
      'Otherwise they stay, signed “Deleted account”. Servers that are off now do it when they are back. What people saved to their computers stays.';

  @override
  String get accountDeleteOld =>
      'The server is too old for this. Update it first.';

  @override
  String get callToGrid => 'Shrink into the grid';

  @override
  String get callSideBySide => 'Side by side';

  @override
  String get callStripHide => 'Hide the others';

  @override
  String get callStripShow => 'Show the others';

  @override
  String get spaceInviteTitle => 'Server invite';

  @override
  String get spaceInviteOpen => 'Open server';

  @override
  String get spaceInviteSent => 'Invite sent';

  @override
  String proposalForward(String name) {
    return 'You are not acquainted with this person, so the invite went to $name: let them forward it';
  }

  @override
  String get msgSelectText => 'Select text';

  @override
  String get attachMedia => 'Photo or video';

  @override
  String get attachFile => 'File';

  @override
  String get callChannel => 'Current call';

  @override
  String get voiceRecord => 'Record a voice message';

  @override
  String get voiceNoMicrophone =>
      'The microphone does not work. Check that it is connected and that apps may use it.';

  @override
  String get voiceTextShow => 'To text';

  @override
  String get voiceTextHide => 'Hide';

  @override
  String get voiceTextReading => 'Listening to the message…';

  @override
  String get voiceTextNone => '(No speech was heard)';

  @override
  String speechDownloading(String done, String size) {
    return 'Downloading speech recognition, $done of $size';
  }

  @override
  String get speechDownloadFailed =>
      'Speech recognition was not downloaded. Check the internet and try again.';

  @override
  String get settingsSectionVoiceMessages => 'Voice messages';

  @override
  String get settingShowVoiceText => 'Show the text at once';

  @override
  String get settingShowVoiceTextDescription =>
      'Voice messages become text when you open a chat.';

  @override
  String get speechTitle => 'Speech recognition';

  @override
  String speechHere(String size) {
    return 'Downloaded, $size.';
  }

  @override
  String speechLater(String size) {
    return 'Not downloaded. It comes by itself with the first text, $size.';
  }

  @override
  String get speechNote =>
      'The text is made on your device: the recording is not sent anywhere, and the other person does not see it. Languages: Russian, Ukrainian and English.';

  @override
  String get videoNote => 'Video message';

  @override
  String get videoNoteRecord => 'Record a video message';

  @override
  String get videoNoteStart => 'Start recording';

  @override
  String get videoNoteStop => 'Stop';

  @override
  String get videoNoteAgain => 'Record again';

  @override
  String videoNoteUpTo(String time) {
    return 'up to $time';
  }

  @override
  String get videoNoteIdle => 'Nothing is being recorded yet';

  @override
  String get videoNoteGoing => 'Recording';

  @override
  String get videoNoteCheck => 'Watch it before sending';

  @override
  String get videoNoteFailed =>
      'Could not record the video. Check the camera and the microphone.';

  @override
  String get sharedVoice => 'Voice';

  @override
  String get voiceMessage => 'Voice message';

  @override
  String get voiceHold => 'Hold to record, then listen and send';

  @override
  String get voiceSlide => 'Left: cancel';

  @override
  String get voiceDenied => 'Allow the microphone in the settings of the phone';

  @override
  String get attachCamera => 'Camera';

  @override
  String get settingStayConnected => 'Stay connected when closed';

  @override
  String get settingStayConnectedDescription =>
      'Messages and calls come even when Koksha is closed. The system shows a quiet line about it and the battery drains a little faster.';

  @override
  String get connectionActive => 'Koksha is connected';

  @override
  String get connectionChannel => 'Connection';

  @override
  String get ringChannel => 'Incoming calls';

  @override
  String get micCalWeak =>
      'The microphone is very quiet. Koksha makes it louder, but the sound will be cleaner if you raise its level in the system settings or on the sound card.';

  @override
  String get micCalOverload =>
      'The microphone is too loud, the sound is overloaded. Lower its level in the system settings or on the sound card and calibrate again.';

  @override
  String get chatSearch => 'Search in this chat';

  @override
  String get chatSearchOlder => 'Older result';

  @override
  String get chatSearchNewer => 'Newer result';

  @override
  String get chatSearchList => 'All results';

  @override
  String get chatSearchFromAnyone => 'From: anyone';

  @override
  String chatSearchFrom(String name) {
    return 'From: $name';
  }

  @override
  String get chatSearchSender => 'Whose messages';

  @override
  String get chatSearchAnyone => 'Anyone';

  @override
  String get chatSearchAnyDate => 'Any date';

  @override
  String get chatSearchDates => 'Messages of which days';

  @override
  String get chatSearchDatesHint =>
      'Press one day, or the first and the last one.';

  @override
  String get chatSearchFailed => 'Older messages could not be looked through.';

  @override
  String chatSearchCount(int index, String count) {
    return '$index of $count';
  }

  @override
  String get chatMedia => 'Media and files';

  @override
  String get chatMediaTitle => 'Media, files and links';

  @override
  String updateTextPhone(String version, String size) {
    return 'You have $version. $size will be downloaded, then Android will ask to install it.';
  }

  @override
  String get updateFailedPhone =>
      'Could not update. Try again or download the new version from the site.';

  @override
  String get settingsAdvanced => 'Advanced settings';

  @override
  String get settingMicDeessDescription =>
      'Quietens hissing sounds that stick out of the voice, the rest stays as it is.';

  @override
  String get micSampleRecord => 'Record a sample';

  @override
  String get micSampleAgain => 'Record the sample again';

  @override
  String get micSampleRecording =>
      'Speak for 10 seconds the way you do in calls: first in your usual voice, then a phrase in a whisper and one loudly.';

  @override
  String get micSampleBroken =>
      'The sample could not be played. Record it again.';

  @override
  String get micPresetStop => 'Stop';

  @override
  String get micPresetNatural => 'Natural';

  @override
  String get micPresetEven => 'Even';

  @override
  String get micPresetStudio => 'Radio host';

  @override
  String get micPresetNoisy => 'Noisy room';

  @override
  String get startFailed => 'Koksha could not start';

  @override
  String startFailedText(String file) {
    return 'Install the latest version over this one: your account and chats stay. If that does not help, the log tells why: $file';
  }

  @override
  String get rackModuleOn => 'Turn on';

  @override
  String get rackModuleOff => 'Turn off';

  @override
  String get rackPreset => 'Preset';

  @override
  String get rackPresetChanged => 'Changed by hand';

  @override
  String get rackPresetClean => 'Clean start';

  @override
  String get rackPresetSave => 'Save as a preset';

  @override
  String get rackPresetName => 'Name of the preset';

  @override
  String get rackPresetDelete => 'Delete the preset';

  @override
  String get rackSave => 'Save';

  @override
  String get rackCompare => 'Compare two versions';

  @override
  String get rackSamplePlay => 'Play my sample';

  @override
  String get rackSampleNote =>
      'The sample plays with the processing as it is set, so every change is heard at once. It stays on this computer.';

  @override
  String get rackInput => 'Input';

  @override
  String get rackOutput => 'Output';

  @override
  String rackDelay(String value) {
    return 'The processing adds $value of delay.';
  }

  @override
  String get rackGate => 'Gate';

  @override
  String get rackGateNote =>
      'Below the threshold (the mark on the level bar above) the microphone gets quieter.';

  @override
  String get rackDeesser => 'De-esser';

  @override
  String get rackThreshold => 'Threshold';

  @override
  String get rackReduce => 'Reduction';

  @override
  String get rackSilence => 'silence';

  @override
  String get rackHold => 'Hold';

  @override
  String get rackAttack => 'Attack';

  @override
  String get rackRelease => 'Release';

  @override
  String get rackRatio => 'Ratio';

  @override
  String get rackKnee => 'Knee';

  @override
  String get rackMakeup => 'Makeup';

  @override
  String get rackCeiling => 'Ceiling';

  @override
  String get rackFrequency => 'Frequency';

  @override
  String get extTitle => 'Extensions';

  @override
  String get extHint =>
      'Small programs that change the look and behaviour of Koksha. Each works apart from the others and can do only what you have allowed.';

  @override
  String get extOfficial => 'Official';

  @override
  String get extOwn => 'Own';

  @override
  String get extPublic => 'From people';

  @override
  String get extOwnEmpty =>
      'Extensions from your files will be here. Only you see them.';

  @override
  String get extFromFile => 'Install from a file';

  @override
  String get extGuide => 'Guide for your own';

  @override
  String get extHeld =>
      'The previous start of the app failed, so extensions are stopped.';

  @override
  String get extHeldRelease => 'Turn on again';

  @override
  String extAsk(String name) {
    return 'Allow “$name”?';
  }

  @override
  String get extAllow => 'Allow';

  @override
  String get extPermLook =>
      'Change colours, the font and the background, show effects over the app';

  @override
  String get extPermVoice =>
      'Change where your voice is heard from in calls. It does not get the sound itself';

  @override
  String get extPermControl =>
      'Change how remote control looks and is sent, and get its numbers: delay, size, speed. It cannot start control, press anything or see the picture';

  @override
  String get extPermAction =>
      'Get a message when you press its item in the menu of that message';

  @override
  String get extPermRead => 'Read new messages in the chats you choose';

  @override
  String get extPermReact =>
      'Put reactions in your name in the chats you choose';

  @override
  String get extPermSend =>
      'Send messages in your name in the chats you choose';

  @override
  String extPermHosts(String hosts) {
    return 'Reach these sites: $hosts';
  }

  @override
  String get extPermNone =>
      'Nothing special: only its own windows and settings';

  @override
  String get extPermLeak =>
      'It reads chats and goes to the internet, so the text of the chosen chats may leave for these sites. Choose chats with care.';

  @override
  String get extPermNever =>
      'Extensions never get passwords, keys, files, the list of chats or secret chats.';

  @override
  String extProblem(String text) {
    return 'Turned off by itself: $text';
  }

  @override
  String get extWantsMore =>
      'The new version needs other rights. Turn it on to see which.';

  @override
  String get extNoChats => 'Choose the chats it works in';

  @override
  String get extOptions => 'Options';

  @override
  String get extBack => 'All extensions';

  @override
  String get extChats => 'Where it works';

  @override
  String get extAllChats => 'In all chats';

  @override
  String get extChooseChats => 'Choose chats';

  @override
  String extChatsCount(int count) {
    return 'Chosen: $count';
  }

  @override
  String get extRights => 'Rights';

  @override
  String get extJournal => 'What it has been doing';

  @override
  String get extJournalEmpty => 'Nothing yet';

  @override
  String extJournalFetch(String text) {
    return 'Request to $text';
  }

  @override
  String extJournalSend(String text) {
    return 'Message in: $text';
  }

  @override
  String extJournalReact(String text) {
    return 'Reaction $text';
  }

  @override
  String extJournalError(String text) {
    return 'Error: $text';
  }

  @override
  String get extRemove => 'Delete';

  @override
  String extRemoveAsk(String name) {
    return 'Delete “$name” with everything it has saved?';
  }

  @override
  String extVersion(String version) {
    return 'Version $version';
  }

  @override
  String extWindowOf(String name) {
    return 'Window of the extension “$name”.';
  }

  @override
  String get extWindowSecrets => 'Do not type passwords here.';

  @override
  String extVia(String name) {
    return 'via “$name”';
  }

  @override
  String get extActionRefused => 'This message is not given to extensions';

  @override
  String get extAnyone => 'Anyone';

  @override
  String get extNoteClose => 'Hide';

  @override
  String errorExtension(String message) {
    return 'The extension did not work: $message';
  }

  @override
  String get extGuideSaved =>
      'The guide is saved. Give the file to Claude and say what extension you want.';

  @override
  String get extCatalogue => 'Catalogue';

  @override
  String get extCatalogueHint =>
      'Made by other people. Koksha checks that a file was really published by its author, but nobody has read the code: look at the rights it asks for.';

  @override
  String get extCatalogueNone => 'Your server has no catalogue of extensions.';

  @override
  String get extCatalogueEmpty =>
      'Nothing here yet. Install your own from a file and publish it on its page.';

  @override
  String get extCatalogueSearch => 'Find an extension';

  @override
  String get extPublicEmpty =>
      'Extensions of other people that you install will be here.';

  @override
  String get extNothingFound => 'Nothing found';

  @override
  String get extInstall => 'Install';

  @override
  String get extInstalled => 'Installed';

  @override
  String extUpdateTo(String version) {
    return 'Update to $version';
  }

  @override
  String get extWithdrawn =>
      'The administrator of the server has withdrawn it as harmful. It does not run any more.';

  @override
  String get extPublish => 'Publish for everyone';

  @override
  String get extPublishText =>
      'The file will be seen by people on your server and on servers connected with it, together with your address. You and the helpers you choose can publish new versions.';

  @override
  String get extPublishAs => 'As';

  @override
  String get extPublishMine => 'My extension';

  @override
  String extPublishFor(String name) {
    return 'A new version for $name';
  }

  @override
  String get extPublishDone => 'Published';

  @override
  String get extPublishOld =>
      'This or a newer version is published already. Raise “version” in the file.';

  @override
  String extPublishRefused(String text) {
    return 'The server did not accept it: $text';
  }

  @override
  String get extHelpers => 'Helpers';

  @override
  String extHelpersText(String name) {
    return 'They can publish new versions of “$name”. Only you can take it out of the catalogue and change the helpers.';
  }

  @override
  String get extHelpersSearch => 'Name or address';

  @override
  String get extUnpublish => 'Take out of the catalogue';

  @override
  String extUnpublishAsk(String name) {
    return 'Take “$name” out of the catalogue? Those who have installed it keep it.';
  }

  @override
  String get extWithdraw => 'Withdraw as harmful';

  @override
  String extWithdrawAsk(String name) {
    return 'Withdraw “$name”? It will be turned off for everyone on this server and cannot be published here again.';
  }

  @override
  String get cameraFlip => 'Front or back camera';

  @override
  String get themeGroupCall => 'Call';

  @override
  String get themeElStage => 'Call area';

  @override
  String get themeElStageTile => 'Participant\'s tile';

  @override
  String get themeElHeader => 'Header of a chat';

  @override
  String get themeElTitleBar => 'Title bar of the window';

  @override
  String get themeElOnTitleBar => 'Text on the title bar';

  @override
  String get themeElBubbleTextMine => 'Text of own messages';

  @override
  String get micMonitor => 'Monitoring';

  @override
  String get micListenAlone =>
      'Others in the call do not hear you now: your microphone is off for them.';

  @override
  String get micMonitorOn =>
      'You hear yourself, and others in the call hear you as usual.';

  @override
  String get rackModuleIsOff => 'Off';

  @override
  String get lagTitle => 'Delay of the stream';

  @override
  String get lagMine => 'My stream';

  @override
  String get lagEncoding => 'Compressing';

  @override
  String get lagQueue => 'Waiting to be sent';

  @override
  String get lagWay => 'On the way, by the server';

  @override
  String get lagWayDirect => 'On the way, directly';

  @override
  String get lagBuffer => 'Buffer';

  @override
  String get lagDecoding => 'Unpacking';

  @override
  String get lagControl => 'Control, from hand to picture';

  @override
  String get lagInput => 'The command: network';

  @override
  String get lagApps => 'The command: both apps';

  @override
  String get lagDoing => 'Done there';

  @override
  String get lagBack => 'The picture back';

  @override
  String get lagInputLost => 'Movements lost';

  @override
  String get lagPicture => 'Picture';

  @override
  String get lagSize => 'Size';

  @override
  String get lagSpeed => 'Speed';

  @override
  String lagMbps(String speed) {
    return '$speed Mbit/s';
  }

  @override
  String get lagFreezes => 'Freezes';

  @override
  String get lagUnknown =>
      'The other side has an older version: its part is not known.';

  @override
  String get peopleHistory => 'Show earlier messages to new members';

  @override
  String get timelineClosed =>
      'Earlier messages will open once someone who has them is online.';

  @override
  String get msgEarlier => 'Earlier message';

  @override
  String get settingsSectionStream => 'Stream';

  @override
  String get settingsVideo => 'Camera and stream';

  @override
  String get settingsPersonal => 'Personalisation';

  @override
  String get settingsGeneral => 'General';

  @override
  String get settingsProtection => 'Security and privacy';

  @override
  String get hotkeysVoice => 'Voice';

  @override
  String get hotkeysDrawing => 'Drawing';

  @override
  String get hotkeysSystem => 'System and notifications';

  @override
  String get hotkeyMic => 'Microphone';

  @override
  String get hotkeyDeafen => 'Microphone and headphones';

  @override
  String get hotkeyStream => 'Start or stop the stream';

  @override
  String get hotkeyStreamPicture => 'Picture of the stream';

  @override
  String get hotkeyStreamSound => 'Sound of the stream';

  @override
  String get hotkeyWindow => 'Show or hide the window';

  @override
  String fileSavedSize(String size) {
    return '$size · saved';
  }

  @override
  String get fileGone => 'The file is not there any more';

  @override
  String get voiceVersion => 'Version of the processing';

  @override
  String get voiceNew => 'New';

  @override
  String get settingMicClicks => 'Remove mouse and keyboard clicks';

  @override
  String get settingMicClicksDescription =>
      'Recognizes a voice and mutes everything else. Between words nothing is heard, during speech clicks get quieter. The voice may sound a little less natural.';

  @override
  String get settingAutoGain => 'Automatic gain';

  @override
  String get settingAutoGainMemory =>
      'Keeps the voice at one volume and remembers the right gain for every microphone';

  @override
  String get settingNoiseSuppressionDescription =>
      'Removes background noise: fans, keyboard, street';

  @override
  String get voiceLegacy => 'Legacy';

  @override
  String get voiceLevel => 'Voice processing';

  @override
  String get voiceLevelNone => 'None';

  @override
  String get voiceLevelUsual => 'Standard';

  @override
  String get voiceLevelMost => 'Maximum';

  @override
  String get voiceLevelNoneNote =>
      'The sound goes as it is. For those who already have a good microphone and a quiet room.';

  @override
  String get voiceLevelUsualNote =>
      'Removes noise and evens out the volume. The voice sounds natural. Suits most people.';

  @override
  String get voiceLevelMostNote =>
      'Removes noise and evens out the volume more strongly. For a noisy room.';

  @override
  String get voiceStrengthOff => 'Off';

  @override
  String get voiceStrengthOn => 'On';

  @override
  String get voiceStrengthMost => 'Max';

  @override
  String get voiceVolume => 'Volume of the voice';

  @override
  String get voiceVolumeNote => 'Works together with the automatic volume.';

  @override
  String get voiceNoise => 'Noise removal';

  @override
  String get voiceNoiseNote =>
      'Removes the noise of the room, fans and other sounds. Loads the computer the most.';

  @override
  String get voiceEven => 'Compression';

  @override
  String get voiceEvenNote =>
      'Makes loud words quieter, so that speech sounds more even.';

  @override
  String get voiceClicks => 'Keyboard and mouse clicks';

  @override
  String get voiceClicksNote => 'Removes the sound of keys and clicks.';

  @override
  String get voiceWithNoise => 'Works together with noise removal.';

  @override
  String get voiceDeclip => 'Repair of overload';

  @override
  String get voiceDeclipNote =>
      'Restores the cut tops of the wave when the microphone is too loud.';

  @override
  String get voiceGain => 'Automatic volume';

  @override
  String get voiceGainNote =>
      'You are heard equally loud with any microphone. The volume in the system settings does not change.';

  @override
  String get voiceSilence => 'Silence between words';

  @override
  String get voiceSilenceNote =>
      'Mutes what is left of the background while you are silent.';

  @override
  String get voiceReset => 'Restore as it was';

  @override
  String get voiceListenNote =>
      'Better with headphones. “Hear myself” turns your microphone off for others in the call, “Monitoring” leaves it on. You hear yourself already processed, so a little later.';

  @override
  String get voiceFormerOpen => 'Open';

  @override
  String get voiceExtOff =>
      'Turn the extension on, and its settings will appear here.';

  @override
  String get voiceBroken =>
      'The neural noise suppression has not started, so the usual one works. Reinstall the app.';

  @override
  String get voiceSlow =>
      'The computer cannot keep up now, so the usual noise suppression works. The neural one comes back by itself.';

  @override
  String get voiceSectionVolume => 'Volume';

  @override
  String get phoneNoiseUsual => 'Usual';

  @override
  String get phoneNoiseNetwork => 'Neural';

  @override
  String get phoneNoiseOffNote => 'Everything around you is heard.';

  @override
  String get phoneNoiseUsualNote =>
      'As before: removes steady noise, such as a fan.';

  @override
  String get phoneNoiseNetworkNote =>
      'The same as in the app for computers: removes the noise of the room and other sounds. Uses more battery. If the phone cannot keep up, it switches to the usual one by itself.';

  @override
  String get phoneNoiseSlow =>
      'The phone cannot keep up, so the usual noise suppression works now.';

  @override
  String get phoneNoiseBroken =>
      'The neural one has not started, so the usual noise suppression works now.';

  @override
  String get devicesTitle => 'Devices';

  @override
  String devicesHint(String address) {
    return 'Where $address is open. If you do not know a device, log out on it and change the password.';
  }

  @override
  String get devicesThis => 'this device';

  @override
  String deviceLastSeen(String when) {
    return 'last online $when';
  }

  @override
  String get devicesAlone => 'Not open anywhere else.';

  @override
  String get devicesEndAll => 'Log out on all but this one';

  @override
  String get devicesEndTitle => 'Log out on this device?';

  @override
  String devicesEndText(String name) {
    return 'You will need to log in again on “$name”. Chats stay on the server.';
  }

  @override
  String get devicesEndAllTitle => 'Log out on all the others?';

  @override
  String get devicesEndAllText =>
      'Only this device stays. You will need to log in again on the others.';

  @override
  String get signInTitle => 'Sign-in';

  @override
  String get passwordRowHint =>
      'After a change you will need to log in again on the other devices.';

  @override
  String get passwordChange => 'Change password';

  @override
  String get passwordSubmit => 'Change';

  @override
  String get passwordCurrent => 'Current password';

  @override
  String get passwordAgain => 'New password again';

  @override
  String get passwordDiffers => 'The new passwords do not match.';

  @override
  String get passwordChangeNote =>
      'The recovery phrase keeps working. You will need to log in again on the other devices.';

  @override
  String get passwordChanged => 'Password changed';

  @override
  String get helpTitle => 'Help';

  @override
  String get reportTitle => 'Report an error or an idea';

  @override
  String get reportRowHint => 'You can attach the journal of the last minutes.';

  @override
  String get reportOpen => 'Report';

  @override
  String get reportBug => 'Error';

  @override
  String get reportIdea => 'Suggestion';

  @override
  String get reportWhen => 'When it happened';

  @override
  String get reportFiveMinutes => 'Last 5 minutes';

  @override
  String get reportHalfHour => 'Last 30 minutes';

  @override
  String get reportHour => 'Last hour';

  @override
  String get reportWhatBug => 'What happened';

  @override
  String get reportWhatIdea => 'What to improve';

  @override
  String get reportHintBug => 'What you were doing and what went wrong';

  @override
  String get reportHintIdea => 'What is missing or inconvenient';

  @override
  String get reportShow => 'Show what will be sent';

  @override
  String get reportHide => 'Hide the journal';

  @override
  String get reportNoteBug =>
      'The description, the versions of the app and the system and the journal will be sent. The journal has no message texts or passwords, addresses are replaced with *.';

  @override
  String get reportNoteIdea =>
      'Only the description and the versions of the app and the system will be sent, without the journal.';

  @override
  String get reportNobody =>
      'On this server nobody receives reports. You can save one to a file and hand it over yourself.';

  @override
  String get reportSave => 'Save to a file';

  @override
  String get reportSend => 'Send';

  @override
  String get reportSent => 'Sent, thank you';

  @override
  String get reportSentHint =>
      'If details are needed, you will get a direct message.';

  @override
  String get reportAgain => 'Another one';

  @override
  String get reportsTitle => 'Reports';

  @override
  String get reportsReceived => 'Received reports';

  @override
  String get reportsReceivedHint =>
      'Only you see this line: reports of this server come to you.';

  @override
  String get reportsOpen => 'Open';

  @override
  String get reportsAll => 'All';

  @override
  String get reportsBugs => 'Errors';

  @override
  String get reportsIdeas => 'Suggestions';

  @override
  String get reportsEmpty => 'Nothing here yet';

  @override
  String get reportsPick => 'Select';

  @override
  String reportsPickAll(int n) {
    return 'Select all ($n)';
  }

  @override
  String reportsPicked(int n) {
    return 'Selected: $n';
  }

  @override
  String get reportsExportAll => 'Export all';

  @override
  String reportsExportPicked(int n) {
    return 'Export selected ($n)';
  }

  @override
  String get reportExport => 'Export';

  @override
  String get reportWrite => 'Write';

  @override
  String get reportJournal => 'Journal';

  @override
  String reportJournalFor(int n) {
    return 'Journal of $n min';
  }

  @override
  String get reportDelete => 'Delete';

  @override
  String get reportDeleteTitle => 'Delete the report?';

  @override
  String get reportDeleteText =>
      'It will disappear for you, also from the chat with this person.';

  @override
  String get serversOnVps => 'On a VPS';

  @override
  String get hostFailed => 'Did not start';

  @override
  String hostLineRelay(String domain) {
    return '$domain, over the internet';
  }

  @override
  String hostLineLocal(String domain) {
    return '$domain, my network only';
  }

  @override
  String hostPortTaken(String port) {
    return 'Port $port is taken by another program. Koksha can take a free one.';
  }

  @override
  String get hostTakeFreePort => 'Take a free port';

  @override
  String get hostPortHint => 'Pick a free one';

  @override
  String errorPortTaken(String port) {
    return 'Port $port is taken by another program. Enter another one or leave the field empty.';
  }

  @override
  String get hostDelete => 'Delete';

  @override
  String get hostDeleteTitle => 'Delete the server?';

  @override
  String hostDeleteText(String name) {
    return '“$name” and everything on it (accounts, messages and files) will be deleted from this computer. This cannot be undone.';
  }

  @override
  String extSwitchOn(String name) {
    return '$name: on';
  }

  @override
  String extSwitchPaused(String name) {
    return '$name: paused';
  }

  @override
  String get extWorks => 'On';

  @override
  String get extPaused => 'Paused';

  @override
  String get extSwitchMore => 'More extensions';

  @override
  String get extShowSwitch => 'Show the switch at the top';

  @override
  String get extShowSwitchPhone => 'Show the switch in the side menu';

  @override
  String get extShowSwitchHint =>
      'It pauses the extension and turns it on again.';

  @override
  String get rackOrder => 'Order of the processing';

  @override
  String get rackOrderReset => 'Restore the order';

  @override
  String get rackOrderNote =>
      'Modules with dots on the left can be dragged. The repair of overload is always the first, the limiter is always the last.';

  @override
  String get rackMove => 'Drag to change the order';

  @override
  String get rackOwn =>
      'Only your own tuning works. Turn 🎚️ at the top off, and the usual processing comes back. Your tuning is kept.';

  @override
  String get rackCleaning => 'Cleaning and volume';

  @override
  String get rackCleaningNote => 'Noise, clicks and the volume of the voice.';

  @override
  String get rackNetwork => 'Neural network';

  @override
  String get rackWayFresh => 'New';

  @override
  String get rackWayFormer => 'Former';

  @override
  String get rackClean => 'Strength';

  @override
  String get rackEven => 'Evenness';

  @override
  String get rackTwoNoises =>
      'Two noise removals are on: the neural network and the one by a sample. The voice may sound dull.';

  @override
  String get rackClicksNeedNetwork =>
      'The new way needs the neural network. Without it only the former one works.';

  @override
  String get rackExport => 'Save to a file';

  @override
  String get rackImport => 'Load from a file';

  @override
  String rackImported(String name) {
    return 'Preset “$name” loaded';
  }

  @override
  String get rackImportBroken => 'This is not a microphone preset of Koksha';

  @override
  String get rackIsThere =>
      'The settings are in the section “Voice and microphone”.';

  @override
  String get reportMenu => 'Report a problem';

  @override
  String get compactMode => 'Compact mode';

  @override
  String get compactExit => 'Expand the app';

  @override
  String get callOpen => 'Open the call';

  @override
  String get clipToCorner => 'To the corner';

  @override
  String get clipBack => 'Back to the chat';

  @override
  String get clipInCorner => 'Plays in the corner';

  @override
  String get voiceStop => 'Stop and listen';

  @override
  String get voiceDelete => 'Delete the recording';

  @override
  String get personTileCommon => 'Groups in common';

  @override
  String get personTileCommonShort => 'In common';

  @override
  String get personTileSound => 'Sound';

  @override
  String get personNoteMine => 'My note';

  @override
  String personCommonWith(String name) {
    return 'In common with $name';
  }

  @override
  String get searchScope => 'Where and whose messages';

  @override
  String get searchWhere => 'Where';

  @override
  String get searchWho => 'From whom';

  @override
  String get searchInAll => 'Everywhere';

  @override
  String get searchInDirect => 'Direct chats';

  @override
  String get searchInGroups => 'Groups';

  @override
  String get searchInServers => 'Servers';

  @override
  String get searchInList => 'Chats and servers';

  @override
  String get searchPlaceHint => 'Chat or server';

  @override
  String get searchFromMe => 'Me';

  @override
  String get reportsAnyState => 'Any';

  @override
  String get reportsState => 'State';

  @override
  String get reportWaiting => 'Waiting';

  @override
  String get reportWorking => 'In progress';

  @override
  String get reportChecking => 'Being checked';

  @override
  String get reportPostponed => 'Postponed';

  @override
  String get reportSolved => 'Solved';

  @override
  String get mentionedYou => 'You were mentioned';

  @override
  String get mentionOnline => 'everyone who is online now';

  @override
  String get mentionHere => 'everyone with access to this channel';

  @override
  String get mentionEveryone => 'all members';

  @override
  String get settingAway => 'When Koksha is minimized';

  @override
  String get awayPopups => 'Pop-up notifications';

  @override
  String get awayPopupsNote =>
      'Koksha itself shows them in the corner of the screen, even if Windows notifications are off';

  @override
  String get awaySystem => 'Windows notifications';

  @override
  String get awaySystemNote =>
      'The system shows them and keeps them in its notification centre';

  @override
  String get awayShow => 'Show';

  @override
  String get awayShowNote => 'Notifications of the system';

  @override
  String get awayShowPhoneNote => 'Notifications of the phone';

  @override
  String get awayNone => 'Do not show';

  @override
  String get awayNoneNote =>
      'The sound, the unread count and the flashing taskbar button stay';

  @override
  String get awayNonePhoneNote => 'The sound and the unread count stay';

  @override
  String get settingMentions => 'Mentions';

  @override
  String get settingMentionsMe => 'I am mentioned';

  @override
  String get settingMentionsMeDescription =>
      'Notify even if the chat is muted.';

  @override
  String get settingMentionsAll => 'To everybody: @online, @here, @everyone';

  @override
  String get settingMentionsAllDescription =>
      'When everybody is called at once.';

  @override
  String get roomMentionsMe => 'Mentions of me';

  @override
  String get roomMentionsAll => 'Mentions of everybody';

  @override
  String settingHideConnection(String title) {
    return 'Hide the notification “$title”';
  }

  @override
  String settingHideConnectionDescription(String channel) {
    return 'The Android settings will open: turn off “$channel” there. Messages and calls will keep coming.';
  }

  @override
  String get settingHideConnectionOpen => 'Open';

  @override
  String get emojiCredit =>
      'Emoji: Noto Emoji by Google, licences OFL 1.1 and CC BY 4.0';

  @override
  String get extPermDrawings =>
      'Show the drawings on your stream to other programs on this computer';

  @override
  String get obsOff => 'The extension is off, the link does not work.';

  @override
  String get obsLink => 'Link for OBS';

  @override
  String get obsCopy => 'Copy';

  @override
  String get obsCopied => 'Copied';

  @override
  String get obsChange => 'Change the link';

  @override
  String get obsLinkHint =>
      'The link works only on this computer and does not change by itself. Change it if viewers have seen it by accident.';

  @override
  String get obsBusy =>
      'Another program has taken the address of this link. Change the link and paste the new one into OBS.';

  @override
  String get obsHow => 'How to connect';

  @override
  String get obsStep1 => 'In OBS add a “Browser” source.';

  @override
  String get obsStep2 => 'Paste the link, set the size to that of the stream.';

  @override
  String get obsStep3 => 'Put the source above the screen capture.';

  @override
  String get obsConnected => 'OBS is connected';

  @override
  String get obsWaiting => 'OBS is not connected yet';
}
