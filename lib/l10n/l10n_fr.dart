// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'l10n.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class L10nFr extends L10n {
  L10nFr([String locale = 'fr']) : super(locale);

  @override
  String get appName => 'Koksha';

  @override
  String get navChats => 'Discussions';

  @override
  String get navContacts => 'Contacts';

  @override
  String get navSettings => 'Paramètres';

  @override
  String get navShowcase => 'Catalogue des composants';

  @override
  String get fieldShowPassword => 'Afficher ou masquer le mot de passe';

  @override
  String get fieldClear => 'Effacer';

  @override
  String get back => 'Retour';

  @override
  String get close => 'Fermer';

  @override
  String get chatsTitle => 'Discussions';

  @override
  String get chatsEmpty =>
      'Aucune discussion pour l\'instant. Trouvez quelqu\'un dans Contacts et écrivez-lui, ou créez un groupe.';

  @override
  String get chatPick => 'Choisissez une discussion à gauche';

  @override
  String get chatSaved => 'Messages enregistrés';

  @override
  String get chatSavedHint => 'Notes et fichiers pour vous';

  @override
  String get chatUntitled => 'Sans nom';

  @override
  String get chatEmpty => 'Aucun message';

  @override
  String get linkOffline =>
      'Pas de connexion au serveur. Les messages partiront dès son retour';

  @override
  String get linkConnecting => 'Connexion…';

  @override
  String get timelineEmpty =>
      'Aucun message pour l\'instant. Tout ce que vous écrivez est chiffré sur cet appareil.';

  @override
  String get timelineError => 'Impossible de charger les messages';

  @override
  String membersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count membres',
      one: '$count membre',
    );
    return '$_temp0';
  }

  @override
  String get typingDm => 'écrit…';

  @override
  String typingOne(String name) {
    return '$name écrit…';
  }

  @override
  String typingMany(int count) {
    return '$count personnes écrivent…';
  }

  @override
  String get msgWaiting => 'En attente de la clé de déchiffrement…';

  @override
  String get msgUndecryptable => 'Impossible de déchiffrer le message';

  @override
  String get msgRedacted => 'Message supprimé';

  @override
  String get msgMemberChange => 'Les membres ont changé';

  @override
  String get msgRoomRenamed => 'Groupe renommé';

  @override
  String get msgUnsupported => 'Événement non pris en charge';

  @override
  String get msgFile => 'Fichier';

  @override
  String get msgEdited => 'modifié';

  @override
  String get msgFailed => 'non envoyé';

  @override
  String get roomPin => 'Épingler';

  @override
  String get roomUnpin => 'Désépingler';

  @override
  String get roomMute => 'Couper les notifications';

  @override
  String get roomMuteHour => 'Pendant une heure';

  @override
  String get roomMute8h => 'Pendant 8 heures';

  @override
  String get roomMuteDay => 'Pendant un jour';

  @override
  String get roomMuteForever => 'Pour toujours';

  @override
  String get roomUnmute => 'Réactiver les notifications';

  @override
  String get roomMarkUnread => 'Marquer comme non lu';

  @override
  String get roomMarkRead => 'Marquer comme lu';

  @override
  String get personAliasNote => 'Surnom et note';

  @override
  String get personAlias => 'Surnom (visible par vous seul)';

  @override
  String get personNote => 'Note (visible par vous seul)';

  @override
  String get msgReply => 'Répondre';

  @override
  String get msgReplyQuote => 'Répondre avec citation';

  @override
  String get msgForward => 'Transférer';

  @override
  String get msgSelect => 'Sélectionner';

  @override
  String msgForwardedFrom(String name) {
    return 'Transféré de $name';
  }

  @override
  String get msgForwardTitle => 'Transférer à…';

  @override
  String get msgForwarded => 'Transféré';

  @override
  String msgSelectedCount(int count) {
    return 'Sélectionnés : $count';
  }

  @override
  String get msgDeleteSelected => 'Supprimer les messages sélectionnés ?';

  @override
  String get msgCopied => 'Copié';

  @override
  String get fmtBold => 'Gras';

  @override
  String get fmtItalic => 'Italique';

  @override
  String get fmtUnderline => 'Souligné';

  @override
  String get fmtStrike => 'Barré';

  @override
  String get fmtCode => 'Code';

  @override
  String get fmtSpoiler => 'Spoiler';

  @override
  String get msgEdit => 'Modifier';

  @override
  String get msgCopy => 'Copier';

  @override
  String get msgCopySelected => 'Copier la sélection';

  @override
  String get msgDelete => 'Supprimer';

  @override
  String get msgDeleteForMe => 'Supprimer pour moi';

  @override
  String get msgDeleteForAll => 'Supprimer pour tous';

  @override
  String get msgRetry => 'Renvoyer';

  @override
  String get msgDiscard => 'Supprimer le brouillon';

  @override
  String memberJoined(String name) {
    return '$name a rejoint le groupe';
  }

  @override
  String memberInvited(String name) {
    return '$name a reçu une invitation';
  }

  @override
  String memberLeft(String name) {
    return '$name a quitté le groupe';
  }

  @override
  String memberKicked(String name) {
    return '$name ne fait plus partie du groupe';
  }

  @override
  String roomRenamedTo(String who, String name) {
    return '$who a renommé le groupe en « $name »';
  }

  @override
  String get composerHint => 'Message';

  @override
  String get composerSend => 'Envoyer';

  @override
  String get composerAttach => 'Joindre un fichier';

  @override
  String get composerEditing => 'Modification du message';

  @override
  String composerReplyTo(String name, String text) {
    return 'Réponse à $name : $text';
  }

  @override
  String get fileSave => 'Enregistrer';

  @override
  String fileSaved(String path) {
    return 'Enregistré : $path';
  }

  @override
  String get fileUnavailable => 'Fichier indisponible';

  @override
  String sizeBytes(int n) {
    return '$n o';
  }

  @override
  String sizeKb(String n) {
    return '$n Ko';
  }

  @override
  String sizeMb(String n) {
    return '$n Mo';
  }

  @override
  String sizeGb(String n) {
    return '$n Go';
  }

  @override
  String get groupNew => 'Nouveau groupe';

  @override
  String get groupName => 'Nom';

  @override
  String get groupPick => 'Qui ajouter :';

  @override
  String get groupNoContacts =>
      'Aucun contact pour l\'instant. Vous pourrez ajouter des membres plus tard.';

  @override
  String get groupCreate => 'Créer';

  @override
  String get groupCantAdd =>
      'Vous ne pouvez ajouter que des personnes de vos contacts';

  @override
  String get groupLeave => 'Quitter le groupe';

  @override
  String get membersTitle => 'Membres';

  @override
  String get membersAdd => 'Ajouter';

  @override
  String membersYou(String name) {
    return '$name (vous)';
  }

  @override
  String get roleOwner => 'propriétaire';

  @override
  String get roleAdmin => 'admin';

  @override
  String get contactsTitle => 'Contacts';

  @override
  String get contactsSearchHint => 'Nom ou nom@serveur';

  @override
  String get contactsNotFound => 'Personne trouvé';

  @override
  String get contactsAdd => 'Ajouter le contact';

  @override
  String get contactsWrite => 'Écrire';

  @override
  String get contactsRequestSent => 'Demande envoyée';

  @override
  String get contactsIncoming => 'Veulent vous ajouter';

  @override
  String get contactsAccept => 'Accepter';

  @override
  String get contactsDecline => 'Refuser';

  @override
  String get contactsList => 'Contacts';

  @override
  String get contactsEmpty =>
      'Personne ici pour l\'instant. Trouvez quelqu\'un par son nom ou son adresse et envoyez une demande.';

  @override
  String get contactsOutgoing => 'Vos demandes';

  @override
  String get contactsCancelRequest => 'Retirer';

  @override
  String get contactsBlocked => 'Bloqués';

  @override
  String get contactsUnblock => 'Débloquer';

  @override
  String get contactsRemove => 'Retirer des contacts';

  @override
  String get contactsBlock => 'Bloquer';

  @override
  String get contactsMore => 'Plus';

  @override
  String get contactsForbidden => 'Cette action n\'est pas disponible';

  @override
  String get contactsNeedAccept =>
      'Vous pourrez écrire quand votre demande sera acceptée';

  @override
  String get authRegister => 'Inscription';

  @override
  String get authLogin => 'Connexion';

  @override
  String get authCancel => 'Annuler';

  @override
  String get authServer => 'Serveur';

  @override
  String get authServerHint => 'example.org';

  @override
  String get authServerOrLinkHint => 'example.org ou un lien d\'invitation';

  @override
  String get authServerApply => 'Terminé';

  @override
  String get authServerSearching => 'Recherche d\'un serveur…';

  @override
  String authServerLine(String domain) {
    return 'Serveur : $domain';
  }

  @override
  String get authServerChange => 'Autre serveur';

  @override
  String get authUsername => 'Nom';

  @override
  String get authUsernameHint => 'Lettres latines, chiffres, point, _ et -';

  @override
  String authAddressPreview(String address) {
    return 'Votre adresse : $address';
  }

  @override
  String get authInvite => 'Code d\'invitation';

  @override
  String get authInviteHint => 'Le propriétaire du serveur vous le donne';

  @override
  String get authPassword => 'Mot de passe';

  @override
  String get authPasswordWarning =>
      'Le mot de passe chiffre votre clé et ne quitte jamais cet appareil. Il est impossible de le récupérer, alors retenez-le bien.';

  @override
  String get authCreate => 'Créer un compte';

  @override
  String get authNameTaken => 'Ce nom est déjà pris';

  @override
  String get authInviteWrong =>
      'Le code d\'invitation est incorrect ou déjà utilisé';

  @override
  String get authBadInput => 'Vérifiez le nom et le mot de passe';

  @override
  String get authLoginField => 'Nom ou adresse';

  @override
  String authLoginHint(String server) {
    return 'nom ou nom@$server';
  }

  @override
  String get authWrongPassword => 'Nom ou mot de passe incorrect';

  @override
  String get accountsTitle => 'Comptes';

  @override
  String accountsCurrent(String address) {
    return '$address · actuel';
  }

  @override
  String get accountsSwitch => 'Changer';

  @override
  String get accountsLogout => 'Se déconnecter';

  @override
  String get accountsAdd => 'Ajouter un compte';

  @override
  String get errorInvalidUrl =>
      'Cela ne ressemble pas à une adresse de serveur';

  @override
  String get errorNetwork =>
      'Le serveur ne répond pas. Vérifiez l\'adresse et votre connexion internet';

  @override
  String get errorNotKoksha =>
      'Il n\'y a pas de serveur Koksha à cette adresse';

  @override
  String errorApi(String code) {
    return 'Le serveur a renvoyé une erreur : $code';
  }

  @override
  String get errorInvalidAddress =>
      'Nom non valide. Utilisez des lettres latines, des chiffres, le point, _ et -';

  @override
  String get errorCrypto => 'Impossible de déchiffrer la clé du compte';

  @override
  String get errorRegistrationClosed =>
      'L\'inscription est fermée sur ce serveur';

  @override
  String get errorNoServer =>
      'Aucun serveur ne répond. Vérifiez votre connexion internet';

  @override
  String get errorIncompatible =>
      'La version du serveur ne correspond pas à cette version de l\'application';

  @override
  String get errorRateLimited => 'Trop de tentatives. Patientez un peu';

  @override
  String get errorUnavailable =>
      'L\'autre serveur ne répond pas pour le moment. Réessayez plus tard';

  @override
  String get errorUnauthorized =>
      'La session n\'est plus valide, reconnectez-vous';

  @override
  String get errorGone => 'Ce compte a déménagé sur un autre serveur';

  @override
  String errorMovedTo(String address) {
    return 'Ce compte a déménagé. Nouvelle adresse : $address';
  }

  @override
  String get errorStorage => 'Impossible d\'ouvrir les données de cet appareil';

  @override
  String get errorIo => 'Impossible de lire ou d\'écrire le fichier';

  @override
  String get errorSshAuth =>
      'Le VPS a refusé l\'identifiant, le mot de passe ou la clé. Il faut root ou un utilisateur avec sudo';

  @override
  String get errorHostKeyChanged =>
      'La clé du VPS a changé depuis la dernière connexion. Si vous n\'avez pas réinstallé le système, arrêtez-vous : quelqu\'un se fait peut-être passer pour lui';

  @override
  String errorInstall(String details) {
    return 'L\'installation s\'est arrêtée : $details';
  }

  @override
  String get errorUnknown => 'Erreur inconnue';

  @override
  String get settingsTitle => 'Paramètres';

  @override
  String get settingsSectionAppearance => 'Apparence';

  @override
  String get settingTheme => 'Thème';

  @override
  String get settingThemeDescription => 'Couleurs de toute l\'application';

  @override
  String get themeDark => 'Sombre';

  @override
  String get themeGray => 'Gris';

  @override
  String get themeNight => 'Nuit';

  @override
  String get themeLight => 'Clair';

  @override
  String get showcaseTitle => 'Catalogue des composants';

  @override
  String get showcaseIntro =>
      'Tous les éléments de l\'interface dans tous les thèmes. Un nouvel élément apparaît d\'abord ici.';

  @override
  String get showcaseSample => 'Texte d\'exemple';

  @override
  String get showcasePrimary => 'Principal';

  @override
  String get showcaseSecondary => 'Secondaire';

  @override
  String get showcaseDanger => 'Danger';

  @override
  String get showcaseGhost => 'Transparent';

  @override
  String get showcaseBusy => 'Chargement';

  @override
  String get showcaseDisabled => 'Désactivé';

  @override
  String get showcaseFieldError => 'Texte d\'erreur';

  @override
  String get settingsSectionNotifications => 'Notifications';

  @override
  String get settingsSectionDesktop => 'Application';

  @override
  String get settingNotifyHide => 'Masquer dans les notifications';

  @override
  String get settingNotifyHideDescription =>
      'Ce qui est masqué devient des points. Pour lire, passez la souris sur la notification.';

  @override
  String get settingNotifyHideSystem =>
      'Le système affiche les notifications sans ce qui est masqué : « Nouveau message » au lieu du texte et Koksha au lieu du nom.';

  @override
  String get notifyHideNothing => 'Rien';

  @override
  String get notifyHideText => 'Message';

  @override
  String get notifyHideAll => 'Tout';

  @override
  String get settingNotifyHideFromViewers => 'Masquer aux spectateurs';

  @override
  String get settingNotifyHideFromViewersDescription =>
      'Vous lisez les notifications comme d’habitude, les spectateurs ne voient que des points.';

  @override
  String get settingNotifyHideFromViewersSystem =>
      'Pendant le partage d’écran, les notifications n’affichent que « Nouveau message ».';

  @override
  String get notificationPicture => 'Photo';

  @override
  String get settingCloseToTray => 'Fermer dans la zone de notification';

  @override
  String get settingCloseToTrayDescription =>
      'Le bouton de fermeture masque la fenêtre, l\'application reste dans la zone de notification';

  @override
  String get settingAutostart => 'Démarrer avec le système';

  @override
  String get settingAutostartDescription =>
      'L\'application démarre masquée dans la zone de notification';

  @override
  String get settingScreenAwake => 'Garder l’écran allumé pendant un appel';

  @override
  String get settingScreenAwakeDescription =>
      'L’ordinateur et le téléphone ne se mettent pas en veille pendant un appel.';

  @override
  String get profileTitle => 'Profil';

  @override
  String get profileSave => 'Enregistrer';

  @override
  String get profileDiscoverable => 'Me trouver par mon nom';

  @override
  String get profileDiscoverableDescription =>
      'Les personnes de ce serveur et des autres vous trouveront dans la recherche. Votre adresse complète fonctionne toujours';

  @override
  String get notificationNewMessage => 'Nouveau message';

  @override
  String get trayOpen => 'Ouvrir';

  @override
  String get trayQuit => 'Quitter';

  @override
  String get notificationChannel => 'Messages';

  @override
  String get callStart => 'Appeler';

  @override
  String get callJoin => 'Rejoindre l\'appel';

  @override
  String get callIncoming => 'Appel entrant';

  @override
  String callIncomingGroup(String name) {
    return '$name vous appelle';
  }

  @override
  String get callAccept => 'Répondre';

  @override
  String get callDecline => 'Refuser';

  @override
  String get callHangUp => 'Raccrocher';

  @override
  String get callMicOn => 'Activer le micro';

  @override
  String get callMicOff => 'Couper le micro';

  @override
  String get callCameraOn => 'Activer la caméra';

  @override
  String get callCameraOff => 'Couper la caméra';

  @override
  String get callConnecting => 'Connexion…';

  @override
  String get callWaitingKey => 'Récupération de la clé de chiffrement…';

  @override
  String get callWaiting => 'En attente de réponse';

  @override
  String get callEncrypted => 'L\'appel est chiffré';

  @override
  String get callYou => 'Vous';

  @override
  String callDeclinedBy(String name) {
    return '$name ne peut pas répondre';
  }

  @override
  String get settingsSectionCalls => 'Voix et micro';

  @override
  String get settingsSectionSounds => 'Sons';

  @override
  String get soundThemeTitle => 'Thème sonore';

  @override
  String get soundThemeHint =>
      'Le thème change tous les sons, sauf vos propres fichiers. Plus bas, chacun peut être choisi séparément.';

  @override
  String get soundThemeCalm => 'Calme';

  @override
  String get soundThemeNewYear => 'Nouvel An';

  @override
  String get soundThemeAlien => 'Extraterrestre';

  @override
  String get soundThemeRetro => '8 bits';

  @override
  String get soundThemeDrops => 'Gouttes et oiseaux';

  @override
  String get soundThemePiano => 'Piano';

  @override
  String get soundVolume => 'Volume des sons de l\'application';

  @override
  String get soundMessage => 'Nouveau message';

  @override
  String get soundRing => 'Appel entrant';

  @override
  String get soundRingback => 'En attente de réponse';

  @override
  String get soundJoin => 'Quelqu\'un a rejoint l\'appel';

  @override
  String get soundLeave => 'Quelqu\'un a quitté l\'appel';

  @override
  String get soundStreamStart => 'Quelqu’un a lancé un stream';

  @override
  String get soundStreamStop => 'Un stream est terminé';

  @override
  String get soundViewerJoin => 'Quelqu’un a rejoint un stream';

  @override
  String get soundViewerLeave => 'Quelqu’un a quitté un stream';

  @override
  String get soundSwitchOn => 'Micro ou son activé';

  @override
  String get soundSwitchOff => 'Micro ou son coupé';

  @override
  String get soundUpdate => 'Mise à jour prête';

  @override
  String get soundAsTheme => 'Comme dans le thème';

  @override
  String get soundNone => 'Aucun son';

  @override
  String get soundPickFile => 'Choisir un fichier…';

  @override
  String get soundListen => 'Écouter';

  @override
  String get soundTooLarge =>
      'Le fichier est trop volumineux, 10 Mo au maximum';

  @override
  String get settingNoiseSuppression => 'Suppression du bruit';

  @override
  String get settingMicDenoise => 'Supprimer le bruit enregistré';

  @override
  String get settingMicDenoiseDescription =>
      'Enregistrez une fois le bruit constant de la pièce (ventilateur, ronflement) et il sera retiré de la voix. N\'utilise pas le réseau de neurones et charge à peine l\'ordinateur.';

  @override
  String get micNoiseRecord => 'Enregistrer le bruit';

  @override
  String get micNoiseRecordAgain => 'Réenregistrer le bruit';

  @override
  String get micNoiseRecording =>
      'Enregistrement, gardez le silence 4 secondes…';

  @override
  String get micNoiseFailed =>
      'Rien n’a été entendu. Vérifiez que le bon micro est choisi et réessayez.';

  @override
  String get micNoiseReady =>
      'Le bruit de ce micro est enregistré. Réenregistrez-le si le bruit ou le volume du micro a changé.';

  @override
  String get micNoiseMissing =>
      'Aucun bruit enregistré pour ce micro. Appuyez sur le bouton et gardez le silence 4 secondes.';

  @override
  String get micCalTitle => 'Calibrage du micro';

  @override
  String get micCalOpen => 'Calibrer le micro';

  @override
  String get micCalNote =>
      'Enregistre le bruit de la pièce et règle le volume sur votre voix normale, votre chuchotement et votre cri.';

  @override
  String micCalResult(String name, String level, String gain) {
    return '$name : $level, gain automatique $gain';
  }

  @override
  String micCalResultOff(String name, String level) {
    return '$name : $level';
  }

  @override
  String get micCalInCall => 'Indisponible pendant un appel.';

  @override
  String get micCalIntro =>
      'L’application va apprendre comment sonne votre micro : elle enregistrera le bruit de la pièce, puis vous lirez un court texte d’une voix normale, en chuchotant et en criant. Cela prend environ une minute. Vous pourrez recommencer à tout moment dans « Voix et micro ».';

  @override
  String get micCalStart => 'Commencer';

  @override
  String get micCalLater => 'Pas maintenant';

  @override
  String micCalStep(int step, int total) {
    return 'Étape $step sur $total';
  }

  @override
  String get micCalQuiet => 'Silence';

  @override
  String get micCalQuietText =>
      'Restez silencieux 4 secondes : le bruit de la pièce sera enregistré. Vous pourrez ensuite le retirer de votre voix dans les réglages du micro.';

  @override
  String get micCalNormal => 'Voix normale';

  @override
  String get micCalNormalText =>
      'Appuyez sur « Enregistrer » et lisez le texte comme vous parlez à vos amis.';

  @override
  String get micCalReadNormal =>
      'Ce matin-là, la ville était calme. Les magasins ouvraient à peine et une odeur de pain frais flottait dans la rue. J’ai pris mon café, je me suis assis près de la fenêtre et j’ai pensé qu’une bonne journée commence par une bonne conversation.';

  @override
  String get micCalWhisper => 'Chuchotement';

  @override
  String get micCalWhisperText =>
      'Lisez maintenant ceci en chuchotant, comme si quelqu’un dormait à côté.';

  @override
  String get micCalReadWhisper =>
      'Doucement, s’il te plaît, les enfants dorment. Parlons tout bas et éteignons la lumière du couloir.';

  @override
  String get micCalShout => 'Cri';

  @override
  String get micCalShoutText => 'Dites ceci très fort, comme en pleine partie.';

  @override
  String get micCalReadShout =>
      'Viens vite ! On a gagné ! Je n’y crois pas, on a vraiment gagné !';

  @override
  String get micCalDone => 'Terminé';

  @override
  String get micCalDoneText =>
      'Le micro est réglé, le gain automatique est activé. Écoutez-vous, de préférence au casque.';

  @override
  String get micCalFinish => 'Terminer';

  @override
  String get micCalSkip => 'Passer l’étape';

  @override
  String get micCalRecord => 'Enregistrer';

  @override
  String get micCalAgain => 'Réessayer';

  @override
  String get micCalListening => 'Écoute…';

  @override
  String get micCalNothing =>
      'Aucune voix entendue. Parlez plus près du micro ou vérifiez que le bon est choisi.';

  @override
  String get micCalTooLoud =>
      'C’était presque aussi fort que votre voix normale. Chuchotez plus bas.';

  @override
  String get micCalTooQuiet =>
      'C’était presque aussi bas que votre voix normale. Essayez plus fort.';

  @override
  String get settingEchoCancellation => 'Annulation de l\'écho';

  @override
  String get settingEchoCancellationDescription =>
      'Nécessaire quand on entend les autres par les haut-parleurs';

  @override
  String get settingEchoCancellationPhone =>
      'Utile quand on entend les autres par le haut-parleur';

  @override
  String get settingHighPass => 'Suppression des graves';

  @override
  String get settingHighPassDescription =>
      'Élimine le bourdonnement grave et les coups sur le bureau';

  @override
  String get callScreenShare => 'Partager l\'écran';

  @override
  String get callScreenStop => 'Arrêter le partage';

  @override
  String get callScreenPick => 'Que partager';

  @override
  String get callScreenScreens => 'Écrans';

  @override
  String get callScreenWindows => 'Fenêtres';

  @override
  String get callScreenNone => 'Rien à partager';

  @override
  String get callScreenMinimized => 'Réduite';

  @override
  String get callScreenWillOpen => 'La fenêtre s\'ouvrira au début du partage.';

  @override
  String get callScreenStart => 'Partager';

  @override
  String get commonCancel => 'Annuler';

  @override
  String callScreenOf(String name) {
    return 'Diffusion ($name)';
  }

  @override
  String get callViewers => 'Spectateurs';

  @override
  String zoomReset(int percent) {
    return '$percent % · Réinitialiser';
  }

  @override
  String get navServers => 'Héberger Koksha';

  @override
  String get authOwnServer => 'Installer votre propre serveur';

  @override
  String get serversTitle => 'Votre serveur';

  @override
  String get serversIntro =>
      'Votre propre serveur fonctionne sur n\'importe quel VPS sous Debian ou Ubuntu. Il faut son adresse, l\'identifiant et un mot de passe ou une clé SSH. Le mot de passe et la clé ne sont jamais enregistrés : l\'application les redemande avant une mise à jour ou une sauvegarde.';

  @override
  String get serversInstall => 'Installer sur votre serveur';

  @override
  String get serversRegister => 'S\'y inscrire';

  @override
  String get serversUpdate => 'Mettre à jour';

  @override
  String get serversStatus => 'Vérifier';

  @override
  String get serversBackup => 'Sauvegarder';

  @override
  String get serversCopyInvite => 'Copier le code';

  @override
  String get serversInviteCopied => 'Code copié';

  @override
  String get serversRemove => 'Retirer de la liste';

  @override
  String get serversRemoveText =>
      'Le serveur continue de fonctionner sur le VPS, l\'application l\'oublie simplement.';

  @override
  String get serversMore => 'Plus';

  @override
  String get serversHost => 'Adresse du VPS';

  @override
  String get serversHostHint => 'IP ou domaine';

  @override
  String get serversPort => 'Port SSH';

  @override
  String get serversUser => 'Utilisateur';

  @override
  String get serversAuthPassword => 'Mot de passe';

  @override
  String get serversAuthKey => 'Clé SSH';

  @override
  String get serversPassword => 'Mot de passe';

  @override
  String get serversSecretHelper =>
      'Non enregistré, nécessaire seulement pour cette tâche';

  @override
  String get serversKey => 'Clé privée';

  @override
  String get serversKeyHint =>
      'Contenu du fichier de clé, par exemple id_ed25519';

  @override
  String get serversKeyPick => 'Charger depuis un fichier';

  @override
  String get serversKeyPassphrase => 'Mot de passe de la clé, s\'il y en a un';

  @override
  String get serversNeedHost => 'Saisissez l\'adresse du VPS';

  @override
  String get serversNeedUser => 'Saisissez l\'utilisateur';

  @override
  String get serversNeedPassword => 'Saisissez le mot de passe';

  @override
  String get serversNeedKey => 'Collez la clé';

  @override
  String get serversNeedDomain => 'Saisissez le domaine';

  @override
  String get serversBadPort => 'Le port est un nombre de 1 à 65535';

  @override
  String get serversContinue => 'Continuer';

  @override
  String get serversNext => 'Suivant';

  @override
  String get serversBack => 'Retour';

  @override
  String get serversClose => 'Fermer';

  @override
  String get serversHide => 'Masquer';

  @override
  String get serversHideHint =>
      'L\'installation continue, suivez-la dans « Votre serveur ».';

  @override
  String get serversConfirmKeyTitle => 'Vérifiez la clé du serveur';

  @override
  String get serversConfirmKeyText =>
      'Voici l\'empreinte de la clé du VPS. Vous pouvez la comparer dans le panneau de l\'hébergeur ou en lançant ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub sur le VPS. L\'application la retiendra et vous avertira si elle change.';

  @override
  String get serversConfirmKey => 'La clé est bonne';

  @override
  String get serversDetailSimple => 'Simple';

  @override
  String get serversDetailAdvanced => 'Avancé';

  @override
  String get serversDomain => 'Domaine';

  @override
  String get serversDomainHelper =>
      'Pour une adresse IP, un domaine gratuit sslip.io est proposé. Votre propre domaine doit pointer vers ce VPS.';

  @override
  String get serversAutoUpdate => 'Mises à jour automatiques';

  @override
  String get serversAutoUpdateDescription =>
      'Cherche une nouvelle version chaque nuit et revient à la précédente si elle ne démarre pas';

  @override
  String get serversVoice => 'Appels';

  @override
  String get serversVoiceDescription =>
      'Installe LiveKit pour la voix et la vidéo sur le même domaine';

  @override
  String get serversGeneral => 'Installation';

  @override
  String get serversName => 'Nom du serveur';

  @override
  String get serversRegistration => 'Inscription';

  @override
  String get serversRegInvite => 'Avec un code';

  @override
  String get serversRegOpen => 'Ouverte';

  @override
  String get serversRegClosed => 'Fermée';

  @override
  String get serversRunMode => 'Mode d\'exécution';

  @override
  String get serversRunDocker => 'Docker';

  @override
  String get serversRunSystemd => 'Sans Docker';

  @override
  String get serversCaddy => 'Serveur web intégré avec HTTPS';

  @override
  String get serversCaddyDescription =>
      'Caddy avec un certificat Let\'s Encrypt. Désactivez-le si le VPS a déjà un serveur web : le serveur écoutera alors sur le port ci-dessous.';

  @override
  String get serversAppPort => 'Port du serveur';

  @override
  String get serversMemLimit => 'Limite de mémoire';

  @override
  String get serversImage => 'Image Docker personnelle';

  @override
  String get serversBinaryUrl => 'Lien vers le programme du serveur';

  @override
  String get serversBinaryUrlHelper =>
      'Le fichier koksha-server pour Linux. Vide : la dernière version';

  @override
  String get serversSettings => 'Paramètres du serveur';

  @override
  String get serversSettingsHelper =>
      'Un champ vide signifie la valeur par défaut.';

  @override
  String get serversStart => 'Installer';

  @override
  String get serversRunning => 'Une tâche est déjà en cours sur le serveur';

  @override
  String get serversStepCheck => 'Vérification du VPS';

  @override
  String get serversStepDeps => 'Installation de Docker et des dépendances';

  @override
  String get serversStepFiles => 'Paramètres et fichiers';

  @override
  String get serversStepBinary => 'Téléchargement du serveur';

  @override
  String get serversStepStart => 'Démarrage';

  @override
  String get serversStepWait => 'En attente de la réponse du serveur';

  @override
  String get serversStepBackup => 'Sauvegarde';

  @override
  String get serversStepDone => 'Terminé';

  @override
  String get serversJobInstall => 'Installation';

  @override
  String get serversJobUpdate => 'Mise à jour';

  @override
  String get serversJobStatus => 'Vérification';

  @override
  String get serversJobBackup => 'Sauvegarde';

  @override
  String get serversJobFailed => 'La tâche s\'est arrêtée';

  @override
  String get serversCallsOn => 'Les appels sont activés';

  @override
  String get serversCallsOff => 'Les appels sont désactivés';

  @override
  String get serversLogShow => 'Afficher le journal';

  @override
  String get serversLogHide => 'Masquer le journal';

  @override
  String serversLoginTitle(String target) {
    return 'Connexion à $target';
  }

  @override
  String serversRemoveTitle(String domain) {
    return 'Retirer $domain ?';
  }

  @override
  String serversInstalled(String url) {
    return 'Le serveur fonctionne : $url';
  }

  @override
  String serversInvite(String code) {
    return 'Code pour le premier compte : $code';
  }

  @override
  String serversBackupSaved(String path) {
    return 'Sauvegarde enregistrée : $path';
  }

  @override
  String serversLine(String url, String login) {
    return '$url · identifiant $login';
  }

  @override
  String get authBack => 'Retour';

  @override
  String get authForgot => 'Mot de passe oublié ?';

  @override
  String get authRestore =>
      'Votre serveur a disparu ? Restaurez sur celui de secours';

  @override
  String get authNewPassword => 'Nouveau mot de passe';

  @override
  String get recoverTitle => 'Nouveau mot de passe avec la phrase';

  @override
  String get recoverHelp =>
      'Saisissez l\'adresse du compte et la phrase de récupération de 12 mots. Les autres appareils seront déconnectés.';

  @override
  String get recoverSubmit => 'Changer le mot de passe et se connecter';

  @override
  String get recoverWrongPhrase => 'La phrase ne correspond pas à ce compte';

  @override
  String get restoreTitle => 'Restaurer sur le serveur de secours';

  @override
  String get restoreHelp =>
      'Si votre serveur ne fonctionne plus, le compte peut être rétabli sur le serveur de secours. Vos contacts recevront la nouvelle adresse.';

  @override
  String get restoreServer => 'Serveur de secours';

  @override
  String get restoreOldAddress => 'Ancienne adresse';

  @override
  String get restoreOldAddressHint => 'nom@ancien.serveur';

  @override
  String get restoreByPassword => 'Ancien mot de passe';

  @override
  String get restoreByPhrase => 'Phrase';

  @override
  String get restoreOldPassword => 'Mot de passe de l\'ancien compte';

  @override
  String get restoreNameHelp =>
      'Nom sur le serveur de secours, il peut rester le même';

  @override
  String get restoreSubmit => 'Restaurer';

  @override
  String get restoreWrongSecret =>
      'Le mot de passe ou la phrase ne correspond pas';

  @override
  String get restoreNoCopy => 'Ce serveur n\'a pas de copie de ce compte';

  @override
  String get securityTitle => 'Sécurité';

  @override
  String get securityContinue => 'Continuer';

  @override
  String get securityWrongPassword => 'Mot de passe incorrect';

  @override
  String get recoveryTitle => 'Phrase de récupération';

  @override
  String get recoveryOn =>
      'Activée : elle permet de définir un nouveau mot de passe';

  @override
  String get recoveryOff =>
      'Désactivée : sans le mot de passe, le compte est perdu';

  @override
  String get recoveryEnable => 'Activer';

  @override
  String get recoveryReplace => 'Nouvelle phrase';

  @override
  String get recoveryDisable => 'Désactiver';

  @override
  String get recoveryEnableNote =>
      'Une nouvelle phrase demande votre mot de passe actuel. La phrase précédente, s\'il y en a une, cessera de fonctionner.';

  @override
  String get recoveryDisableNote =>
      'Sans la phrase, un mot de passe oublié ne peut pas être récupéré.';

  @override
  String get recoveryDisabled => 'Phrase de récupération désactivée';

  @override
  String get recoveryPhrase => 'Phrase de récupération';

  @override
  String get recoveryPhraseHint => '12 mots séparés par des espaces';

  @override
  String get recoveryPhraseOnce =>
      'Notez ces mots et gardez-les loin de l\'appareil. Ils n\'existent nulle part ailleurs et ne peuvent pas être affichés à nouveau.';

  @override
  String get recoveryCopy => 'Copier';

  @override
  String get recoveryCopied => 'Phrase copiée';

  @override
  String get recoverySaved => 'C\'est noté';

  @override
  String get backupServerTitle => 'Serveur de secours';

  @override
  String get backupServerNone => 'Non choisi, aucune copie n\'est conservée';

  @override
  String backupServerSynced(String server, String time) {
    return '$server, copie du $time';
  }

  @override
  String backupServerPending(String server) {
    return '$server, la copie n\'est pas encore arrivée';
  }

  @override
  String get backupServerChoose => 'Choisir';

  @override
  String get backupServerChange => 'Changer';

  @override
  String get backupServerHelp =>
      'Le serveur de secours conserve une copie chiffrée de votre compte. Si votre serveur disparaît, vous pourrez le restaurer avec le mot de passe ou la phrase.';

  @override
  String get backupServerRemove => 'Ne plus utiliser';

  @override
  String get backupServerRemoved => 'Serveur de secours retiré';

  @override
  String backupServerSet(String server) {
    return 'Copie envoyée à $server';
  }

  @override
  String get backupServerRefused => 'Ce serveur n\'accepte pas les copies';

  @override
  String get moveTitle => 'Déménager sur un autre serveur';

  @override
  String get moveDescription =>
      'Nouvelle adresse, les contacts et groupes vous suivent';

  @override
  String get moveOpen => 'Déménager';

  @override
  String get moveHelp =>
      'Le compte apparaîtra sur le nouveau serveur avec la même clé. L\'ancien serveur et vos contacts reçoivent un avis signé du déménagement, les groupes continuent depuis la nouvelle adresse.';

  @override
  String get moveServer => 'Nouveau serveur';

  @override
  String get moveInviteHint => 'Si le serveur le demande';

  @override
  String get movePasswordHelp =>
      'Votre mot de passe actuel, il reste le même sur le nouveau serveur';

  @override
  String get moveSubmit => 'Déménager';

  @override
  String moveDone(String address) {
    return 'C\'est fait, votre nouvelle adresse : $address';
  }

  @override
  String moveDoneOldOffline(String address) {
    return 'C\'est fait, votre nouvelle adresse : $address. L\'ancien serveur n\'a pas répondu, le nouveau a prévenu vos contacts';
  }

  @override
  String errorHost(String reason) {
    return 'Le serveur n\'a pas démarré : $reason';
  }

  @override
  String get hostTitle => 'Sur cet ordinateur';

  @override
  String get hostIntro =>
      'Un serveur fonctionne tant que l\'application est ouverte. Il peut y en avoir plusieurs.';

  @override
  String get hostCreate => 'Lancer en local';

  @override
  String get hostCreateHelp =>
      'L\'adresse du serveur se choisit une seule fois : les adresses des personnes en dépendent (nom@adresse).';

  @override
  String get hostName => 'Nom';

  @override
  String get hostNameHint => 'Par exemple, Maison';

  @override
  String get hostDomainField => 'Adresse du serveur';

  @override
  String get hostPort => 'Port';

  @override
  String get hostCreateSubmit => 'Lancer';

  @override
  String get hostBadDomain =>
      'L\'adresse se compose de lettres latines et de chiffres avec un point, par exemple home.lan';

  @override
  String get hostBadPort => 'Le port est un nombre de 1024 à 65535';

  @override
  String get hostRunning => 'En marche';

  @override
  String get hostStopped => 'Arrêté';

  @override
  String get hostStart => 'Démarrer';

  @override
  String get hostStop => 'Arrêter';

  @override
  String get hostAccessRelay => 'Par internet';

  @override
  String get hostAccessLocal => 'Mon réseau seulement';

  @override
  String get hostRelayHelp =>
      'Le serveur sera accessible de partout par un relais, un serveur Koksha public qui transmet les requêtes à votre ordinateur. Ni IP publique ni domaine nécessaires. L\'adresse ressemble à pc-….domaine-du-relais et ne change jamais.';

  @override
  String get hostRelay => 'Relais';

  @override
  String get hostRelayFieldHelp =>
      'Adresse d\'un serveur public dont le relais est activé';

  @override
  String hostDirectOn(String url) {
    return 'Accès direct par le routeur : $url';
  }

  @override
  String get hostDirectOff =>
      'Pas d\'accès direct : le routeur n\'a pas ouvert le port 443, tout passe par le relais.';

  @override
  String get errorNotRelay => 'Ce serveur ne fonctionne pas comme relais';

  @override
  String get presenceOnline => 'en ligne';

  @override
  String get presenceOnlinePhone => 'en ligne sur mobile';

  @override
  String get presenceIdle => 'en veille';

  @override
  String get presenceBusy => 'occupé';

  @override
  String get presenceDnd => 'ne pas déranger';

  @override
  String presenceLastSeen(String when) {
    return 'vu pour la dernière fois $when';
  }

  @override
  String lastSeenYesterday(String time) {
    return 'hier à $time';
  }

  @override
  String lastSeenDate(String date, String time) {
    return '$date à $time';
  }

  @override
  String get statusTitle => 'Statut';

  @override
  String get statusOnline => 'En ligne';

  @override
  String get statusBusy => 'Occupé';

  @override
  String get statusDnd => 'Ne pas déranger';

  @override
  String get statusInvisible => 'Invisible';

  @override
  String get statusBusyNote => 'Les autres voient que vous êtes occupé';

  @override
  String get statusDndNote => 'Vous ne recevez pas de notifications';

  @override
  String get statusInvisibleNote => 'Les autres vous voient hors ligne';

  @override
  String statusUntil(String time) {
    return 'Jusqu’à $time';
  }

  @override
  String get statusFor15Minutes => 'Pendant 15 minutes';

  @override
  String get statusFor1Hour => 'Pendant 1 heure';

  @override
  String get statusFor8Hours => 'Pendant 8 heures';

  @override
  String get statusFor24Hours => 'Pendant 24 heures';

  @override
  String get statusFor3Days => 'Pendant 3 jours';

  @override
  String get statusForever => 'Pour toujours';

  @override
  String get statusDescription =>
      '« Ne pas déranger » coupe les notifications. En mode invisible, tout le monde vous voit hors ligne et les accusés de lecture sont masqués.';

  @override
  String get privacyTitle => 'Confidentialité';

  @override
  String get privacyShowOnline => 'Qui voit que je suis en ligne';

  @override
  String get privacyShowOnlineDescription =>
      'Et votre dernière visite. Les exceptions sont dans le menu du contact.';

  @override
  String get privacyShowAll => 'Tous ceux que je connais';

  @override
  String get privacyShowContacts => 'Contacts';

  @override
  String get privacyShowNobody => 'Personne';

  @override
  String get privacyReceipts => 'Accusés de lecture';

  @override
  String get privacyReceiptsDescription =>
      'Les autres voient que vous avez lu leurs messages';

  @override
  String get personShowOnline => 'Toujours montrer que je suis en ligne';

  @override
  String get personHideOnline => 'Retirer des exceptions « en ligne »';

  @override
  String get msgRead => 'Lu';

  @override
  String get msgDelivered => 'Envoyé';

  @override
  String galleryCounter(int n, int total) {
    return '$n sur $total';
  }

  @override
  String get fileOpen => 'Ouvrir';

  @override
  String get audioPlay => 'Lire';

  @override
  String get audioPause => 'Pause';

  @override
  String get playbackPrevious => 'Précédent';

  @override
  String get playbackNext => 'Suivant';

  @override
  String get playbackSpeed => 'Vitesse';

  @override
  String get playbackVoice => 'Vocal';

  @override
  String get playbackOpen => 'Aller au message';

  @override
  String playbackTimes(double times) {
    final intl.NumberFormat timesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String timesString = timesNumberFormat.format(times);

    return '$timesString×';
  }

  @override
  String get attachTitle => 'Envoyer des fichiers';

  @override
  String get attachCaption => 'Légende';

  @override
  String get attachSend => 'Envoyer';

  @override
  String get attachRemove => 'Retirer';

  @override
  String get sendSilent => 'Envoyer sans son';

  @override
  String get sendSchedule => 'Programmer…';

  @override
  String get sendDisappearing => 'Message éphémère…';

  @override
  String get scheduleInHour => 'Dans une heure';

  @override
  String get scheduleTonight => 'Aujourd\'hui à 20:00';

  @override
  String get scheduleTomorrow => 'Demain à 9:00';

  @override
  String get schedulePick => 'Choisir la date et l\'heure…';

  @override
  String get scheduleInPast => 'Cette heure est déjà passée';

  @override
  String scheduleDone(String when) {
    return 'Sera envoyé $when';
  }

  @override
  String get scheduledTitle => 'Messages programmés';

  @override
  String scheduledCount(int count) {
    return 'Programmés : $count';
  }

  @override
  String get scheduledCancel => 'Annuler l\'envoi';

  @override
  String get scheduledUnreadable => 'Message';

  @override
  String scheduleWhen(String date, String time) {
    return '$date à $time';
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
  String get msgDisappearing => 'Message éphémère';

  @override
  String msgDisappearsAfter(String time) {
    return 'Disparaît $time après la lecture';
  }

  @override
  String msgDisappearsIn(String time) {
    return 'Disparaît dans $time';
  }

  @override
  String get msgDisappeared => 'Le message a disparu';

  @override
  String get msgSilent => 'Sans son';

  @override
  String get composerEmoji => 'Émojis et stickers';

  @override
  String get emojiSearch => 'Chercher un émoji';

  @override
  String get panelEmoji => 'Émojis';

  @override
  String get panelStickers => 'Stickers';

  @override
  String get stickerNewPack => 'Nouveau pack';

  @override
  String get stickerPackName => 'Nom du pack';

  @override
  String get stickerPickImages => 'Ajouter des images';

  @override
  String get stickerHint =>
      'PNG, WebP ou GIF jusqu\'à 512 Ko, jusqu\'à 120 par pack';

  @override
  String get stickerCreate => 'Créer';

  @override
  String get stickerSave => 'Enregistrer';

  @override
  String get stickerEditPack => 'Modifier le pack';

  @override
  String get stickerRemovePack => 'Retirer le pack';

  @override
  String get stickerDeletePack => 'Supprimer complètement';

  @override
  String stickerDeletePackTitle(String name) {
    return 'Supprimer complètement le pack « $name » ?';
  }

  @override
  String get stickerDeletePackText =>
      'Le pack et ses fichiers sont effacés du serveur. Les stickers déjà envoyés ne s’afficheront plus dans les discussions, y compris chez ceux qui ont ajouté le pack.';

  @override
  String get stickerRemove => 'Retirer le sticker';

  @override
  String stickerAddPack(String name) {
    return 'Ajouter le pack « $name »';
  }

  @override
  String get stickerImporting => 'Ajout des stickers';

  @override
  String get stickerImportPaused =>
      'Le serveur demande une pause. Réessayez plus tard : les stickers déjà envoyés sont conservés';

  @override
  String stickerImported(int done, int total) {
    return '$done sur $total';
  }

  @override
  String stickerAdded(String name) {
    return 'Pack « $name » ajouté';
  }

  @override
  String get stickerHave => 'Vous avez déjà ce pack';

  @override
  String get stickerNoPacks =>
      'Aucun pack pour l\'instant. Créez le vôtre ou ajoutez-en un depuis un sticker reçu.';

  @override
  String stickerCount(int count) {
    return 'Stickers : $count';
  }

  @override
  String get msgSticker => 'Sticker';

  @override
  String get youtubeOpen => 'Ouvrir sur YouTube';

  @override
  String get navSpaces => 'Serveurs';

  @override
  String get spacesTitle => 'Serveurs';

  @override
  String get spacesEmpty =>
      'Aucun serveur pour l\'instant. Créez le vôtre ou rejoignez-en un avec un lien d\'invitation.';

  @override
  String get spaceNew => 'Nouveau serveur';

  @override
  String get spaceNewHint =>
      'Il commence avec les canaux « general » et « Voice ». Invitez vos amis avec un lien.';

  @override
  String get spaceName => 'Nom';

  @override
  String get spaceCreate => 'Créer';

  @override
  String get spaceJoin => 'Rejoindre avec une invitation';

  @override
  String get spaceJoinLink => 'Lien d\'invitation';

  @override
  String get spaceJoinAction => 'Rejoindre';

  @override
  String spaceJoinAsk(String server) {
    return 'Vous êtes invité sur le serveur $server. Le rejoindre ?';
  }

  @override
  String get spaceJoinBadLink =>
      'Ce n\'est pas une invitation à un serveur avec des canaux';

  @override
  String get spaceJoinBadCode => 'L\'invitation est périmée ou incorrecte';

  @override
  String get spaceInvite => 'Inviter';

  @override
  String get spaceInviteText =>
      'Envoyez le lien à vos amis : il leur permet de rejoindre le serveur même si vous n\'êtes pas en contact.';

  @override
  String get spaceInviteCopy => 'Copier';

  @override
  String get spaceInviteCopied => 'Lien copié';

  @override
  String get spaceInviteRenew => 'Nouveau lien';

  @override
  String get spaceInviteRenewed => 'L\'ancien lien ne fonctionne plus';

  @override
  String get spaceRename => 'Renommer le serveur';

  @override
  String get spaceLeave => 'Quitter le serveur';

  @override
  String spaceLeaveAsk(String name) {
    return 'Quitter le serveur « $name » ? Vous ne pourrez revenir qu\'avec une nouvelle invitation.';
  }

  @override
  String get spaceMembers => 'Membres du serveur';

  @override
  String get spaceAdminOnly => 'Seul un admin du serveur peut le faire';

  @override
  String get spacePickChannel => 'Choisissez un canal';

  @override
  String get channelNew => 'Nouveau canal';

  @override
  String get channelName => 'Nom du canal';

  @override
  String get channelVoice => 'Canal vocal';

  @override
  String get channelPrivate =>
      'Privé : seulement les membres choisis et les admins';

  @override
  String get channelUp => 'Monter';

  @override
  String get channelDown => 'Descendre';

  @override
  String get channelRename => 'Renommer le canal';

  @override
  String get channelSave => 'Enregistrer';

  @override
  String get channelVoiceHint =>
      'Canal vocal : appuyez sur le bouton d\'appel pour le rejoindre';

  @override
  String get callWatch => 'Regarder';

  @override
  String get callUnwatch => 'Ne plus regarder';

  @override
  String get callVolume => 'Volume';

  @override
  String callVolumePercent(int value) {
    return '$value %';
  }

  @override
  String get callVolumeReset => 'Réinitialiser';

  @override
  String get callBoard => 'Tableau blanc';

  @override
  String get callBoardOpen => 'Ouvrir le tableau blanc';

  @override
  String get callBoardClose => 'Fermer le tableau blanc';

  @override
  String get callDraw => 'Dessiner';

  @override
  String get callDrawStop => 'Arrêter de dessiner';

  @override
  String get callDrawUndo => 'Annuler ma dernière action (Ctrl+Z)';

  @override
  String get callDrawClear => 'Tout effacer pour tout le monde';

  @override
  String get drawPen => 'Stylo : le trait reste';

  @override
  String get drawMarker => 'Marqueur : un trait large et translucide';

  @override
  String get drawLine => 'Ligne';

  @override
  String get drawArrow => 'Flèche';

  @override
  String get drawRect => 'Rectangle';

  @override
  String get drawEllipse => 'Ellipse';

  @override
  String get drawEraser =>
      'Gomme : efface ce que vous survolez (les éléments verrouillés restent)';

  @override
  String get callRecord => 'Enregistrer';

  @override
  String get callRecordAsking => 'Demande aux participants…';

  @override
  String callRecordForbidden(String names) {
    return 'Enregistrement interdit par : $names';
  }

  @override
  String get callRecordUnsupported =>
      'L\'enregistrement des appels ne marche pour l\'instant que dans l\'application Windows';

  @override
  String get callRecording => 'Enregistrement';

  @override
  String callRecordingBy(String names) {
    return 'Enregistrent : $names';
  }

  @override
  String callRecordAsk(String name) {
    return '$name veut enregistrer l\'appel';
  }

  @override
  String callRecordAskVoice(String name) {
    return '$name enregistre une diffusion. Votre voix peut-elle y figurer ?';
  }

  @override
  String get callRecordAllow => 'Autoriser';

  @override
  String get callRecordDeny => 'Interdire';

  @override
  String get callRecordSaved =>
      'Enregistrement sauvegardé : Téléchargements → KokshaDownloads → Recordings';

  @override
  String callRecordStoppedBy(String name) {
    return '$name interdit l\'enregistrement, il a donc été arrêté et sauvegardé';
  }

  @override
  String get callRecordDeclined =>
      'Tout le monde n\'a pas accepté l\'enregistrement';

  @override
  String get callRecordFailed => 'Impossible d\'enregistrer l\'appel';

  @override
  String get privacyNoRec => 'Interdire d\'enregistrer les appels avec moi';

  @override
  String get privacyNoRecDescription =>
      'Tant que vous êtes dans un appel, les autres ne peuvent pas l\'enregistrer';

  @override
  String get errorRecord => 'L\'enregistrement de l\'appel a échoué';

  @override
  String get callControl => 'Contrôler';

  @override
  String get callControlStop => 'Arrêter le contrôle';

  @override
  String get callControlWaiting => 'En attente d\'autorisation…';

  @override
  String callControlAsk(String name) {
    return '$name veut contrôler votre écran';
  }

  @override
  String get callControlAllow => 'Autoriser';

  @override
  String get callControlDeny => 'Interdire';

  @override
  String callControlledBy(String name) {
    return '$name contrôle votre écran';
  }

  @override
  String callControllingHint(String name) {
    return 'Vous contrôlez l\'écran : $name';
  }

  @override
  String get callControlRevoke => 'Arrêter';

  @override
  String callControlDenied(String name) {
    return '$name n\'a pas autorisé le contrôle';
  }

  @override
  String callControlUnsupported(String name) {
    return 'Le contrôle n\'est pas disponible pour $name (pour l\'instant seulement dans l\'application Windows)';
  }

  @override
  String callControlTimeout(String name) {
    return '$name n\'a pas répondu';
  }

  @override
  String get callControlEnded => 'Le contrôle est terminé';

  @override
  String get callMini => 'Petite fenêtre au-dessus de tout';

  @override
  String get callMiniExit => 'Rétablir la fenêtre';

  @override
  String get commonDone => 'Terminé';

  @override
  String get themeEditor => 'Éditeur de thème';

  @override
  String get themeEditorDescription =>
      'Chaque couleur et chaque arrondi séparément';

  @override
  String get themeEditorChanged =>
      'Le thème est modifié : vos changements s\'ajoutent au thème choisi';

  @override
  String get themeEditorOpen => 'Ouvrir';

  @override
  String get themeGroupSurfaces => 'Fond et panneaux';

  @override
  String get themeGroupText => 'Texte';

  @override
  String get themeGroupAccent => 'Boutons, liens et sélection';

  @override
  String get themeGroupStates => 'Statuts et signaux';

  @override
  String get themeColorBackground => 'Fond de la fenêtre';

  @override
  String get themeColorSurface => 'Panneaux et cartes';

  @override
  String get themeColorSurfaceRaised => 'Champs, menus, boutons';

  @override
  String get themeColorHover => 'Survol';

  @override
  String get themeColorActive => 'Ligne sélectionnée';

  @override
  String get themeColorBorder => 'Bordures';

  @override
  String get themeColorBorderStrong => 'Bordures marquées';

  @override
  String get themeColorText => 'Texte';

  @override
  String get themeColorTextStrong => 'Titres';

  @override
  String get themeColorTextMuted => 'Légendes';

  @override
  String get themeColorTextFaint => 'Indications';

  @override
  String get themeColorLink => 'Liens';

  @override
  String get themeColorAccent => 'Accent';

  @override
  String get themeColorAccentHover => 'Accent au survol';

  @override
  String get themeColorOnAccent => 'Texte sur l\'accent';

  @override
  String get themeColorSuccess => 'Succès';

  @override
  String get themeColorDanger => 'Danger';

  @override
  String get themeColorWarning => 'Avertissement';

  @override
  String get themeColorReset => 'Rétablir la couleur du thème';

  @override
  String get themeRadius => 'Arrondi des coins';

  @override
  String get themeTextScale => 'Taille du texte';

  @override
  String get themeCopy => 'Copier le thème';

  @override
  String get themeCopied =>
      'Thème copié. Collez-le sur un autre appareil ou envoyez-le à un ami';

  @override
  String get themePaste => 'Coller un thème';

  @override
  String get themePasteInvalid =>
      'Il n\'y a pas de thème dans le presse-papiers';

  @override
  String get themeResetAll => 'Tout réinitialiser';

  @override
  String get colorHue => 'Teinte';

  @override
  String get colorSaturation => 'Saturation';

  @override
  String get colorBrightness => 'Luminosité';

  @override
  String get settingsSectionStorage => 'Stockage et cache';

  @override
  String get settingCacheLimit => 'Cache des fichiers sur cet appareil';

  @override
  String get settingCacheLimitDescription =>
      'Les images, sons et fichiers ouverts restent déchiffrés pour ne pas être retéléchargés. Au-delà de la limite, ceux qui n\'ont pas été ouverts depuis le plus longtemps sont effacés';

  @override
  String get cacheLimitNone => 'Sans limite';

  @override
  String get storageCache => 'Cache sur cet appareil';

  @override
  String storageCacheSize(String size) {
    return 'Utilisé : $size';
  }

  @override
  String get storageCounting => 'Calcul…';

  @override
  String get storageCacheClear => 'Vider';

  @override
  String get storageCacheCleared => 'Cache vidé';

  @override
  String get storageServer => 'Mes fichiers sur le serveur';

  @override
  String storageServerUsed(String used) {
    return 'Envoyé : $used';
  }

  @override
  String storageServerUsedOf(String used, String quota) {
    return 'Envoyé : $used sur $quota';
  }

  @override
  String get storageServerFailed => 'Impossible d\'interroger le serveur';

  @override
  String get storageServerFiles => 'Mes fichiers';

  @override
  String get storageServerEmpty =>
      'Vous n\'avez encore rien envoyé sur ce serveur';

  @override
  String get storageServerHint =>
      'Tout ce que vous avez envoyé sur votre serveur est ici. Personne ne pourra plus ouvrir un fichier supprimé, mais les messages qui le contiennent restent.';

  @override
  String get storageOrderNewest => 'Les plus récents d\'abord';

  @override
  String get storageOrderLargest => 'Les plus gros d\'abord';

  @override
  String storageKindSticker(String emoji) {
    return 'Sticker $emoji';
  }

  @override
  String storageKindPack(String name) {
    return 'Pack de stickers « $name »';
  }

  @override
  String get storageUnknownFile =>
      'Fichier sans nom (le message a été supprimé ou envoyé depuis un autre appareil)';

  @override
  String storageFileLine(String name, String size, String date) {
    return '$name — $size, $date';
  }

  @override
  String get storageDeleteSelected => 'Supprimer la sélection';

  @override
  String storageDeleteSelectedSize(int count, String size) {
    return 'Supprimer la sélection ($count, $size)';
  }

  @override
  String get storageDeleteTitle => 'Supprimer les fichiers du serveur ?';

  @override
  String get storageDeleteWarning =>
      'Ni vous ni personne ne pourra les ouvrir. Cette action est irréversible.';

  @override
  String get monthsGenitive =>
      'janvier,février,mars,avril,mai,juin,juillet,août,septembre,octobre,novembre,décembre';

  @override
  String birthdayDate(int day, String month) {
    return '$day $month';
  }

  @override
  String birthdayToday(String name) {
    return '$name 🎂';
  }

  @override
  String get profileBirthday => 'Anniversaire';

  @override
  String get profileBirthdayDescription =>
      'Sans l\'année. Tous ceux qui voient votre profil le voient ; ce jour-là, un gâteau apparaît à côté de votre nom.';

  @override
  String get profileBirthdayNone => 'Non indiqué';

  @override
  String get profileBirthdaySet => 'Indiquer';

  @override
  String get profileBirthdayChange => 'Changer';

  @override
  String get profileBirthdayRemove => 'Retirer';

  @override
  String get profileBirthdayInput => 'Jour et mois';

  @override
  String get profileBirthdayHint => '17.04';

  @override
  String get profileBirthdayInvalid =>
      'Cette date n\'existe pas : écrivez le jour et le mois, par exemple 17.04';

  @override
  String get personCardTitle => 'Profil';

  @override
  String get personBirthday => 'Anniversaire';

  @override
  String get personNoteLabel => 'Note';

  @override
  String get personCommonNone => 'Aucun groupe ni serveur en commun';

  @override
  String get personCommonFailed => 'Impossible de le savoir';

  @override
  String get personCommonGroup => 'Groupe';

  @override
  String get personCommonSpace => 'Serveur';

  @override
  String get secretStart => 'Discussion secrète';

  @override
  String secretWith(String name) {
    return 'Secrète : $name';
  }

  @override
  String get secretWaiting => 'En attente d\'accord';

  @override
  String secretWaitingLong(String name) {
    return 'Invitation envoyée. La discussion s\'ouvrira quand $name acceptera.';
  }

  @override
  String get secretInvites => 'Vous invite à une discussion secrète';

  @override
  String secretInvite(String name) {
    return '$name vous invite à une discussion secrète.';
  }

  @override
  String get secretInviteShort => 'Vous invite à une discussion secrète';

  @override
  String get secretOpen =>
      'Chiffrement de bout en bout, rien n\'est enregistré';

  @override
  String get secretHint =>
      'Les messages vont directement d\'un appareil à l\'autre et ne sont enregistrés nulle part. La discussion se ferme quand l\'un de vous la ferme ou se déconnecte.';

  @override
  String get secretClosed => 'Discussion fermée';

  @override
  String get secretClosedLong =>
      'La discussion secrète est fermée, les messages sont effacés des deux côtés.';

  @override
  String get secretAccept => 'Ouvrir la discussion';

  @override
  String get secretDecline => 'Refuser';

  @override
  String get secretCloseChat => 'Fermer la discussion';

  @override
  String get secretCancel => 'Retirer';

  @override
  String get secretDismiss => 'Retirer';

  @override
  String get secretComposerHint => 'Message secret';

  @override
  String get secretTtlOff => 'Ne disparaissent pas';

  @override
  String secretTtlAfter(String time) {
    return 'Disparaît dans $time';
  }

  @override
  String errorP2p(String reason) {
    return 'Impossible de transférer le fichier directement : $reason';
  }

  @override
  String get p2pAttachDirect =>
      'Envoyer directement, sans passer par le serveur';

  @override
  String p2pAttachRow(String size) {
    return '$size · direct';
  }

  @override
  String get p2pAttachHint =>
      'Le fichier est téléchargé depuis votre appareil : l\'application doit rester ouverte et le fichier à sa place. Les autres verront votre adresse IP.';

  @override
  String p2pFile(String size) {
    return '$size · direct';
  }

  @override
  String p2pSearching(String size) {
    return '$size · recherche d\'une source';
  }

  @override
  String p2pConnecting(String size) {
    return '$size · connexion';
  }

  @override
  String p2pUnreachable(String size) {
    return '$size · pas encore de connexion directe, nouvel essai';
  }

  @override
  String p2pSpeed(String speed) {
    return '$speed/s';
  }

  @override
  String p2pProgress(String done, String size, int peers) {
    return '$done sur $size · sources : $peers';
  }

  @override
  String p2pSeeding(String size) {
    return '$size · partagé';
  }

  @override
  String p2pUploading(String size, int peers) {
    return '$size · téléchargent : $peers';
  }

  @override
  String p2pFailed(String size) {
    return '$size · échec du téléchargement';
  }

  @override
  String p2pLost(String size) {
    return '$size · fichier déplacé ou supprimé';
  }

  @override
  String get p2pDownload => 'Télécharger';

  @override
  String get p2pCancel => 'Arrêter le téléchargement';

  @override
  String get p2pSeedStop => 'Arrêter le partage';

  @override
  String get p2pSeedStart => 'Partager';

  @override
  String get windowOpenChat => 'Ouvrir dans une fenêtre séparée';

  @override
  String get windowOpenStream => 'Fenêtre séparée';

  @override
  String get windowOnTop => 'Toujours au premier plan';

  @override
  String get windowOnTopOff => 'Ne plus garder au premier plan';

  @override
  String get windowReturn => 'Revenir à la fenêtre principale';

  @override
  String get windowScreenAway => 'Le partage est dans une fenêtre séparée';

  @override
  String get windowCameraAway => 'La caméra est dans une fenêtre séparée';

  @override
  String get windowBack => 'Ramener ici';

  @override
  String get themeColorBubbleMine => 'Mes messages';

  @override
  String get themeColorBubbleTheirs => 'Messages des autres';

  @override
  String get themeColorBubbleText => 'Texte des messages';

  @override
  String get themeColorBubbleMeta => 'Heure dans les messages des autres';

  @override
  String get themeColorBubbleMetaMine => 'Heure dans mes messages';

  @override
  String get themeColorRead => 'Coches « Lu »';

  @override
  String get themeColorChatBackground => 'Fond de la discussion';

  @override
  String get themeColorOnline => 'Texte « en ligne »';

  @override
  String get themeColorSleeping => 'Point « en veille »';

  @override
  String get themeColorScroll => 'Barre de défilement';

  @override
  String get themeGroupChat => 'Fenêtre de discussion';

  @override
  String get sideMenu => 'Menu';

  @override
  String get sideMenuClose => 'Fermer le menu';

  @override
  String get sideSearch => 'Rechercher';

  @override
  String get sideCompose => 'Nouvelle discussion';

  @override
  String get sideNewDm => 'Nouvelle discussion privée';

  @override
  String get sideNewGroup => 'Nouveau groupe';

  @override
  String get sideFindPerson => 'Trouver une personne';

  @override
  String get sideCreateGroup => 'Créer un groupe';

  @override
  String get sideCreateSpace => 'Créer un serveur';

  @override
  String get sideJoinSpace => 'Rejoindre avec une invitation';

  @override
  String get sideInviteFriend => 'Inviter un ami';

  @override
  String get sideNight => 'Mode nuit';

  @override
  String get sideSaved => 'Messages enregistrés';

  @override
  String get sideSearchChats => 'Discussions';

  @override
  String get sideSearchPeople => 'Personnes';

  @override
  String get sideSearchMessages => 'Messages';

  @override
  String get sideSearchNothing => 'Rien trouvé';

  @override
  String get inviteFriendText =>
      'Envoyez le lien à un ami : il s\'inscrit avec et apparaît aussitôt dans vos contacts. S\'il a déjà un compte, le lien vous ajoute simplement l\'un à l\'autre.';

  @override
  String inviteFriendMessage(String link) {
    return 'Écris-moi sur Koksha : $link';
  }

  @override
  String get inviteFriendCopy => 'Copier l\'invitation';

  @override
  String get inviteFriendCopied => 'Invitation copiée';

  @override
  String previewMine(String text) {
    return 'Vous : $text';
  }

  @override
  String get dayToday => 'Aujourd\'hui';

  @override
  String get dayYesterday => 'Hier';

  @override
  String dayDate(int day, String month) {
    return '$day $month';
  }

  @override
  String dayDateYear(int day, String month, int year) {
    return '$day $month $year';
  }

  @override
  String get timelineNew => 'Nouveaux messages';

  @override
  String get timelineToBottom => 'Au dernier message';

  @override
  String channelWelcome(String name) {
    return 'Bienvenue dans #$name';
  }

  @override
  String get channelWelcomeText => 'C\'est le début du canal.';

  @override
  String composerHintTo(String name) {
    return 'Écrire à $name';
  }

  @override
  String composerHintChannel(String name) {
    return 'Écrire dans #$name';
  }

  @override
  String get composerStickers => 'Stickers';

  @override
  String get msgReact => 'Réagir';

  @override
  String get msgReactMore => 'Autres réactions';

  @override
  String get chatMore => 'Plus';

  @override
  String get roomInfo => 'À propos du groupe';

  @override
  String get personInfo => 'Profil';

  @override
  String get channelsText => 'Canaux textuels';

  @override
  String get channelsVoice => 'Canaux vocaux';

  @override
  String get spacesBack => 'Tous les serveurs';

  @override
  String get userSettings => 'Paramètres';

  @override
  String get spaceMenu => 'Menu du serveur';

  @override
  String logoutAsk(String address) {
    return 'Déconnecter $address sur cet appareil ? Ses discussions y seront effacées et il faudra le mot de passe la prochaine fois.';
  }

  @override
  String get settingsLogout => 'Se déconnecter';

  @override
  String accountsLogoutConfirm(String address) {
    return 'Déconnecter $address sur cet appareil ? Les discussions restent sur le serveur, il faudra le mot de passe.';
  }

  @override
  String get authTagline => 'Une messagerie entre amis';

  @override
  String get authLoginSubmit => 'Se connecter';

  @override
  String get contactsSearchLabel => 'Trouver des personnes';

  @override
  String get callSoundOff => 'Couper le son du partage';

  @override
  String get callSoundOn => 'Activer le son';

  @override
  String get callFullscreen => 'Plein écran';

  @override
  String get callFullscreenExit => 'Quitter le plein écran';

  @override
  String get callNobody => 'Il n\'y a personne ici pour l\'instant';

  @override
  String get callJoinAction => 'Rejoindre';

  @override
  String get voiceConnected => 'Voix connectée';

  @override
  String get voiceElsewhere => 'Vous êtes en appel sur un autre appareil';

  @override
  String get voiceMoveHere => 'Rejoindre depuis cet appareil';

  @override
  String voiceIn(String name) {
    return 'Appel : $name';
  }

  @override
  String get voiceChatShow => 'Discussion du canal vocal';

  @override
  String get voiceChatHide => 'Masquer la discussion';

  @override
  String get callExpand => 'Agrandir l’appel';

  @override
  String get callCollapse => 'Afficher les messages en dessous';

  @override
  String get callChatShow => 'Afficher le chat';

  @override
  String membersOnline(int count) {
    return 'En ligne — $count';
  }

  @override
  String membersOffline(int count) {
    return 'Hors ligne — $count';
  }

  @override
  String get membersExpand => 'Afficher la liste avec les noms';

  @override
  String get membersCollapse => 'Réduire aux avatars';

  @override
  String membersCountOnline(String members, int online) {
    return '$members, $online en ligne';
  }

  @override
  String callYouNamed(String name) {
    return '$name (vous)';
  }

  @override
  String get avatarBadFile => 'Impossible d\'ouvrir l\'image';

  @override
  String get avatarCrop => 'Recadrer';

  @override
  String get avatarPreview => 'Aperçu :';

  @override
  String get avatarCropHint =>
      'Déplacez l\'image avec la souris, zoomez avec la molette ou le curseur.';

  @override
  String get avatarDone => 'Terminé';

  @override
  String get avatarPick => 'Envoyer une image';

  @override
  String get avatarChange => 'Changer l\'image';

  @override
  String get avatarRemove => 'Retirer';

  @override
  String get profilePhotoSet => 'Envoyer une photo';

  @override
  String get profilePhotoChange => 'Changer la photo';

  @override
  String get msgRoomAvatar => 'Nouvelle image';

  @override
  String roomAvatarBy(String who) {
    return '$who a changé l\'image';
  }

  @override
  String get groupEdit => 'Modifier le groupe';

  @override
  String get roomPeek => 'Lire discrètement';

  @override
  String get peekChip => 'Discrètement';

  @override
  String get peekHint =>
      'La personne ne verra pas que vous avez lu. Appuyez pour marquer comme lu';

  @override
  String get msgPin => 'Épingler';

  @override
  String get msgUnpin => 'Désépingler';

  @override
  String get msgPinned => 'Épinglé';

  @override
  String get pinDone => 'Message épinglé';

  @override
  String get pinRemoved => 'Message désépinglé';

  @override
  String get pinLimit =>
      'Seul un admin peut épingler ici, jusqu\'à 50 messages';

  @override
  String get pinTitle => 'Message épinglé';

  @override
  String pinTitleOf(int n, int count) {
    return 'Épinglé $n sur $count';
  }

  @override
  String get pinsAll => 'Tous les épinglés';

  @override
  String get pinsTitle => 'Messages épinglés';

  @override
  String get pinsEmpty => 'Aucun message épinglé.';

  @override
  String get jumpNotFound => 'Message introuvable';

  @override
  String get accentTitle => 'Couleur d\'accent';

  @override
  String get accentDefault => 'Par défaut';

  @override
  String get accentCustom => 'Couleur personnalisée';

  @override
  String get backdropTitle => 'Fond des discussions';

  @override
  String get callBackdropTitle => 'Fond de l’appel';

  @override
  String get backdropGradient => 'Dégradé';

  @override
  String get backdropPlain => 'Uni';

  @override
  String get backdropDots => 'Points';

  @override
  String get backdropWaves => 'Rayures';

  @override
  String get backdropImage => 'Image';

  @override
  String get backdropPickOther => 'Choisir une autre image';

  @override
  String get backdropColor => 'Couleur du fond';

  @override
  String get backdropLikeTheme => 'Comme dans le thème';

  @override
  String get backdropDotsColor => 'Couleur des points';

  @override
  String get backdropWavesColor => 'Couleur des rayures';

  @override
  String get backdropMarkStrength => 'Visibilité';

  @override
  String get gradAccent => 'Comme l\'accent';

  @override
  String get gradSunset => 'Coucher de soleil';

  @override
  String get gradSea => 'Mer';

  @override
  String get gradFire => 'Feu';

  @override
  String get gradNeon => 'Néon';

  @override
  String get gradSummer => 'Été';

  @override
  String get gradGraphite => 'Graphite';

  @override
  String get gradPeach => 'Pêche';

  @override
  String get gradFirst => 'Couleur 1';

  @override
  String get gradSecond => 'Couleur 2';

  @override
  String get gradStrength => 'Force du dégradé';

  @override
  String get fontTitle => 'Police';

  @override
  String get fontSystem => 'Système';

  @override
  String get bubbleRadiusTitle => 'Arrondi des messages';

  @override
  String get compactTitle => 'Liste de discussions compacte';

  @override
  String get compactHint => 'Plus de discussions tiennent à l\'écran';

  @override
  String get appearanceHint =>
      'Tirez le bord de la liste des discussions pour changer sa largeur. L\'apparence est enregistrée sur cet appareil.';

  @override
  String get appearanceReset => 'Réinitialiser l\'apparence';

  @override
  String pixels(int n) {
    return '$n px';
  }

  @override
  String percent(int n) {
    return '$n %';
  }

  @override
  String get secretAttach => 'Joindre un fichier';

  @override
  String get settingMicrophone => 'Micro';

  @override
  String get settingSpeaker => 'Sortie audio';

  @override
  String get settingCamera => 'Caméra';

  @override
  String get deviceDefault => 'Par défaut';

  @override
  String get deviceMissing => 'L\'appareil choisi est débranché';

  @override
  String get stickersHint =>
      'Images PNG, WebP ou GIF. Vous pouvez modifier vos packs ; ajoutez ceux des autres en appuyant sur un sticker dans une discussion.';

  @override
  String get sharedMedia => 'Médias';

  @override
  String get sharedFiles => 'Fichiers';

  @override
  String get sharedAudio => 'Audio';

  @override
  String get sharedLinks => 'Liens';

  @override
  String get sharedEmpty => 'Rien ici pour l\'instant';

  @override
  String get sharedMore => 'Chercher plus loin';

  @override
  String get callSoundOnly => 'Son seulement';

  @override
  String get spaceInviteWho => 'Qui inviter';

  @override
  String get settingCallVolume => 'Volume de l\'appel';

  @override
  String get settingMicGain => 'Gain du micro';

  @override
  String decibels(String value) {
    return '$value dB';
  }

  @override
  String get micTestTitle => 'Niveau du micro';

  @override
  String get micListen => 'M\'entendre';

  @override
  String get micListenStop => 'Arrêter';

  @override
  String get screenModeTitle => 'Que partager';

  @override
  String get screenModeBoth => 'Vidéo et son';

  @override
  String get screenModeVideo => 'Vidéo seulement';

  @override
  String get screenModeSound => 'Son seulement';

  @override
  String get screenSoundScreen =>
      'Son : tout ce qui joue sur l\'ordinateur sauf l\'appel.';

  @override
  String get screenSoundWindow => 'Son : seulement ce programme.';

  @override
  String get screenVideoOnlyNote =>
      'Les spectateurs n\'entendront pas l\'ordinateur.';

  @override
  String get callScreenChoose => 'Choisissez un écran ou une fenêtre';

  @override
  String get screenQualityTitle => 'Ce qui compte le plus';

  @override
  String get screenQualitySharp => 'Netteté';

  @override
  String get screenQualitySmooth => 'Fluidité';

  @override
  String get screenQualityEconomy => 'Économie';

  @override
  String get screenQualitySharpNote =>
      'Texte, code, navigateur, dessin. Jusqu\'à 1440p et 30 i/s.';

  @override
  String get screenQualitySmoothNote => 'Jeux et vidéo. 1080p, 60 i/s.';

  @override
  String get screenQualityEconomyNote =>
      'Internet lent chez vous ou vos amis. 720p, 30 i/s.';

  @override
  String get settingOwnPreview => 'Me montrer mon propre partage';

  @override
  String get settingOwnPreviewDescription =>
      'Les spectateurs le voient toujours. Désactivé, l’ordinateur travaille moins.';

  @override
  String get ownPreviewHide => 'Masquer l’aperçu chez moi';

  @override
  String get ownPreviewHidden => 'Aperçu masqué';

  @override
  String get ownPreviewHiddenNote =>
      'Les spectateurs voient le partage comme d’habitude';

  @override
  String get ownPreviewShow => 'Afficher';

  @override
  String get settingCardDecoding =>
      'Décoder les diffusions sur la carte graphique';

  @override
  String get settingCardDecodingDescription =>
      'Le processeur travaille moins. À désactiver si l’image des diffusions est abîmée.';

  @override
  String get screenCodecTitle => 'Codec';

  @override
  String screenCodecMissing(String name) {
    return '$name (non pris en charge)';
  }

  @override
  String get screenCodecAuto => 'Auto';

  @override
  String get screenCodecAutoNote =>
      'La carte graphique encode si elle le peut, sinon VP9.';

  @override
  String get screenCodecVp9Note =>
      'Net à débit égal, mais sollicite le processeur.';

  @override
  String get screenCodecAv1Note =>
      'Encore plus net, mais seulement en connexion directe ; les autres reçoivent H.264 ou VP9. Sans AV1 sur la carte graphique, c\'est lourd pour le processeur.';

  @override
  String get screenCodecH264Note =>
      'La carte graphique encode si elle le peut. Image un peu plus douce.';

  @override
  String get screenCodecVp8Note => 'Le plus compatible, mais le moins net.';

  @override
  String get screenVideoPause => 'Couper l\'image';

  @override
  String get screenVideoResume => 'Activer l\'image';

  @override
  String get screenSoundPause => 'Couper le son';

  @override
  String get screenSoundResume => 'Activer le son';

  @override
  String get screenOptions => 'Commandes du partage';

  @override
  String get screenChange => 'Changer de fenêtre et de réglages';

  @override
  String get screenChangeTitle => 'Modifier le partage';

  @override
  String get screenChangeApply => 'Appliquer';

  @override
  String get screenSoundOnlyOf => 'Partage seulement le son';

  @override
  String get screenSoundOnlyMine => 'Vous partagez seulement le son';

  @override
  String get streamSlowMine => 'Votre connexion est trop lente pour ce partage';

  @override
  String get streamSlowSharer =>
      'Mauvaise connexion avec la personne qui partage';

  @override
  String get streamSlowComputer =>
      'L\'ordinateur de la personne qui partage ne suit pas';

  @override
  String get streamSlowMyComputer => 'Votre ordinateur ne suit pas';

  @override
  String get streamSlowViewer =>
      'Qualité réduite : un spectateur a une connexion lente';

  @override
  String get streamSlowServer =>
      'Le serveur d\'appel est occupé par d\'autres diffusions';

  @override
  String get settingDirectStreams => 'Diffusions directes';

  @override
  String get settingDirectStreamsDescription =>
      'Dans les appels personnels et les groupes de 5 personnes au plus, la diffusion va de personne à personne, sans passer par le serveur. Les participants voient les adresses IP des autres.';

  @override
  String get settingDirectStreamsBig =>
      'Directes aussi sur les serveurs et dans les grands groupes';

  @override
  String get settingDirectStreamsBigDescription =>
      'Les autres, même inconnus, verront votre adresse IP, et chaque spectateur charge l\'envoi de celui qui partage.';

  @override
  String get directTitle => 'Chemin';

  @override
  String get directWay => 'Directement';

  @override
  String get directServer => 'Par le serveur';

  @override
  String get directWayNote => 'Sans le serveur, jusqu\'à 4 spectateurs.';

  @override
  String get directServerNote => 'Les adresses IP restent cachées.';

  @override
  String get directShareTitle => 'Diffuser directement ?';

  @override
  String directShareText(int speed) {
    return 'Les spectateurs verront votre adresse IP et vous les leurs. Chaque spectateur prend jusqu\'à $speed Mbit/s de votre envoi.';
  }

  @override
  String get directWatchTitle => 'Regarder directement ?';

  @override
  String directWatchText(String name) {
    return '$name diffuse directement, sans le serveur. Vous verrez chacun l\'adresse IP de l\'autre.';
  }

  @override
  String get screenVideoOffByMe => 'Vous avez coupé l\'image du partage';

  @override
  String get screenListen => 'Écouter le partage';

  @override
  String get screenUnlisten => 'Ne plus écouter le partage';

  @override
  String get screenVolume => 'Volume du partage';

  @override
  String screenVolumeOf(String name) {
    return 'Partage : $name';
  }

  @override
  String get callConfirm => 'Appeler ?';

  @override
  String get callConfirmGroup => 'Lancer un appel de groupe ?';

  @override
  String get callConfirmYes => 'Appeler';

  @override
  String get cameraTitle => 'Caméra';

  @override
  String get cameraQualityTitle => 'Qualité';

  @override
  String get cameraQuality480 => '480p : internet lent';

  @override
  String get cameraQuality720 => '720p : normale';

  @override
  String get cameraQuality1080 => '1080p : nette';

  @override
  String get cameraMirror => 'Mon image en miroir';

  @override
  String get cameraMirrorNote => 'Les autres vous voient tel que vous êtes.';

  @override
  String get cameraTurnOn => 'Activer la caméra';

  @override
  String get cameraFailed =>
      'La caméra ne s\'est pas ouverte. Un autre programme l\'utilise peut-être.';

  @override
  String get cameraOpening => 'Ouverture de la caméra…';

  @override
  String get cameraOptions => 'Paramètres de la caméra';

  @override
  String get cameraPreviewAndOn => 'Aperçu et activation…';

  @override
  String get micOptions => 'Paramètres du micro';

  @override
  String get micAllSettings => 'Tous les réglages du micro…';

  @override
  String get drawMove =>
      'Sélection : déplacer, modifier ou supprimer n’importe quel dessin';

  @override
  String get drawLaser =>
      'Pointeur : une trace lumineuse qui s\'efface aussitôt';

  @override
  String get drawCurve =>
      'Courbe : tracez une ligne, pliez-la avec la souris puis cliquez';

  @override
  String get drawPoly =>
      'Ligne brisée : cliquez point par point ; terminez par le bouton droit, Échap ou un double-clic';

  @override
  String get drawText => 'Texte : cliquez, écrivez et appuyez sur Entrée';

  @override
  String get drawTextHint => 'Texte…';

  @override
  String get drawCurveHint => 'Pliez avec la souris puis cliquez';

  @override
  String get drawImage => 'Image de l\'ordinateur';

  @override
  String get drawImageHint =>
      'Tracez l\'emplacement de l\'image ou cliquez simplement. Échap pour annuler';

  @override
  String get drawImageFailed => 'Impossible d\'ouvrir l\'image';

  @override
  String get drawImageNoClipboard =>
      'Il n\'y a pas d\'image dans le presse-papiers';

  @override
  String get drawLock =>
      'Verrouiller : impossible de déplacer ou d\'effacer par accident';

  @override
  String get drawUnlock => 'Déverrouiller';

  @override
  String get drawResize => 'Tirez pour redimensionner';

  @override
  String get drawWidth => 'Épaisseur';

  @override
  String get drawAlpha => 'Opacité';

  @override
  String get drawTail => 'Trace';

  @override
  String drawTailSeconds(String value) {
    return '$value s';
  }

  @override
  String get drawColor => 'Couleur';

  @override
  String get drawColorCustom => 'Couleur personnalisée';

  @override
  String get drawTextEdit => 'Modifier le texte';

  @override
  String get drawFontSans => 'Normale';

  @override
  String get drawFontRound => 'Arrondie';

  @override
  String get drawFontSerif => 'Avec empattements';

  @override
  String get drawFontMono => 'Chasse fixe';

  @override
  String get drawFontHand => 'Manuscrite';

  @override
  String get drawFontPoster => 'Affiche';

  @override
  String get drawTextBold => 'Gras';

  @override
  String get drawTextSize => 'Taille';

  @override
  String get drawPlateNone => 'Sans fond';

  @override
  String get drawPlateDark => 'Fond sombre';

  @override
  String get drawPlateLight => 'Fond clair';

  @override
  String get drawPlateColor => 'Fond de la couleur du texte';

  @override
  String get drawBackground => 'Couleur et motif du tableau';

  @override
  String get drawPattern => 'Motif';

  @override
  String get drawPatternNone => 'Sans motif';

  @override
  String get drawPatternDots => 'Points';

  @override
  String get drawPatternGrid => 'Quadrillage';

  @override
  String get drawPatternLines => 'Lignes';

  @override
  String get drawLook => 'Couleur et épaisseur';

  @override
  String get drawImagePaste => 'Image du presse-papiers';

  @override
  String get drawSave => 'Enregistrer le dessin';

  @override
  String get drawFade => 'Disparaît tout seul';

  @override
  String get drawMoveHandle => 'Déplacer';

  @override
  String get drawSaveSnapshot => 'Capture avec le dessin';

  @override
  String get drawSaveBoard => 'Tableau avec le fond';

  @override
  String get drawSaveOnly => 'Le dessin seul';

  @override
  String drawSaveToChat(String what) {
    return '$what : vers le chat de l’appel';
  }

  @override
  String drawSaveToFile(String what) {
    return '$what : vers un fichier';
  }

  @override
  String drawSaved(String path) {
    return 'Dessin enregistré : $path';
  }

  @override
  String get drawSentToChat => 'Dessin envoyé dans la discussion';

  @override
  String get drawNothingToUndo => 'Plus rien à annuler';

  @override
  String get drawCleared => 'Ce qui était effacé est revenu';

  @override
  String get drawPerm => 'Qui peut dessiner sur mon écran';

  @override
  String get drawPermAll => 'Tout le monde';

  @override
  String get drawPermNone => 'Personne';

  @override
  String get drawPermSome => 'Seulement les personnes choisies';

  @override
  String get drawForbidden =>
      'La personne qui partage a désactivé le dessin pour vous';

  @override
  String get callRecordCall =>
      'Enregistrer l\'appel, il sera envoyé dans la discussion';

  @override
  String get callRecordCallAsk =>
      'Enregistrer l\'appel, l\'accord de tous sera demandé';

  @override
  String get callRecordCallStop => 'Arrêter l\'enregistrement de l\'appel';

  @override
  String callRecordStream(String name) {
    return 'Enregistrer le partage : $name';
  }

  @override
  String get callRecordMine => 'Enregistrer mon écran';

  @override
  String get callRecordStreamStop => 'Arrêter l\'enregistrement du partage';

  @override
  String get callRecordNoStreams =>
      'Personne ne partage son écran pour l\'instant';

  @override
  String get callRecordingStream => 'Enregistrement du partage';

  @override
  String callRecordingStreamBy(String names) {
    return 'Enregistrent le partage : $names';
  }

  @override
  String get callRecordSent =>
      'L\'enregistrement de l\'appel a été envoyé dans la discussion';

  @override
  String get windowMinimize => 'Réduire';

  @override
  String get windowMaximize => 'Agrandir';

  @override
  String get settingMicCompress => 'Compresseur';

  @override
  String get settingMicCompressDescription =>
      'Monte ce qui est faible et baisse ce qui est fort : la voix est régulière.';

  @override
  String get settingMicLimiter => 'Limiteur';

  @override
  String get settingMicLimiterDescription =>
      'Un cri ou un coup sur le bureau n\'assourdira personne.';

  @override
  String get settingCallSounds => 'Sons de l\'appel';

  @override
  String get settingCallSoundsDescription =>
      'Quelqu\'un arrive ou part, un clic quand le micro s\'active ou se coupe.';

  @override
  String get settingNotifyMode => 'Quoi notifier';

  @override
  String get notifyAll => 'Tous les messages';

  @override
  String get notifyPersonal => 'Messages privés seulement';

  @override
  String get notifyOff => 'Rien';

  @override
  String get settingMessageSound => 'Son des messages';

  @override
  String get settingMessageSoundDescription =>
      'Un signal doux à l\'arrivée d\'un nouveau message.';

  @override
  String get settingNoticeCards => 'Cartes de messages dans l\'application';

  @override
  String get settingNoticeCardsDescription =>
      'Un message d\'une autre discussion apparaît sous forme de carte en haut à droite.';

  @override
  String get penPanel => 'Dessin sur l\'écran';

  @override
  String get penStart => 'Dessiner sur l\'écran (Ctrl+Maj+D)';

  @override
  String get penStop => 'Arrêter de dessiner sur l\'écran';

  @override
  String get penDone => 'Terminé';

  @override
  String get callControlPanel => 'Contrôle de l\'écran';

  @override
  String get controlMouse => 'Souris';

  @override
  String get controlKeyboard => 'Clavier';

  @override
  String get controlSystem => 'Fenêtres système';

  @override
  String get controlSystemNote =>
      'L\'invite de commandes, PowerShell, l\'éditeur du registre, le gestionnaire des tâches et les raccourcis avec la touche Win restent fermés. On peut les ouvrir à part.';

  @override
  String controlSystemAsk(String name, String what) {
    return '$name demande à ouvrir : $what';
  }

  @override
  String get controlSystemWarning =>
      'Les fenêtres système permettent de modifier ou supprimer n\'importe quoi sur votre ordinateur. N\'acceptez que si vous faites confiance à cette personne et voyez ce qui se passe.';

  @override
  String get controlSystemOne => 'Seulement cette fenêtre';

  @override
  String get controlSystemAll => 'Tout jusqu\'à la fin';

  @override
  String get controlSystemIsClosed => 'Les fenêtres système sont fermées.';

  @override
  String get controlSystemIsOpen =>
      'Les fenêtres système sont ouvertes jusqu\'à la fin du contrôle.';

  @override
  String controlSystemOneOpen(String what) {
    return 'Une fenêtre est ouverte : $what.';
  }

  @override
  String controlClosed(String what) {
    return 'Fermé au contrôle : $what';
  }

  @override
  String get controlClosedAsk => 'Demander l\'accès';

  @override
  String get controlClosedWaiting => 'En attente de réponse…';

  @override
  String controlClosedRefused(String what) {
    return 'Accès refusé : $what';
  }

  @override
  String get systemCommandLine => 'Invite de commandes';

  @override
  String get systemPowerShell => 'PowerShell';

  @override
  String get systemTerminal => 'Terminal';

  @override
  String get systemRegistry => 'Éditeur du registre';

  @override
  String get systemTaskManager => 'Gestionnaire des tâches';

  @override
  String get systemManagement => 'Gestion de l\'ordinateur';

  @override
  String get systemRun => 'Exécuter';

  @override
  String get systemWinKey => 'raccourcis avec la touche Win';

  @override
  String get controlEmergency =>
      'Arrêt d\'urgence : Échap deux fois ou Ctrl+Alt+Échap';

  @override
  String get settingsSectionConnection => 'Connexion';

  @override
  String get qualityExcellent => 'excellente';

  @override
  String get qualityGood => 'bonne';

  @override
  String get qualityPoor => 'mauvaise';

  @override
  String get qualityLost => 'connexion perdue';

  @override
  String get qualityUnknown => 'encore inconnue';

  @override
  String get statVoice => 'Voix';

  @override
  String get statNoCall =>
      'Vous n\'êtes pas dans un appel. Rejoignez un canal vocal pour voir ici le ping et les pertes.';

  @override
  String get statPing => 'Ping';

  @override
  String get statQuality => 'Qualité de la connexion';

  @override
  String get statLoss => 'Pertes';

  @override
  String get statJitter => 'Gigue';

  @override
  String get statCodec => 'Codec';

  @override
  String get statTraffic => 'Envoi / réception';

  @override
  String get statVideoOut => 'Votre vidéo';

  @override
  String get statVideoIn => 'Vidéo entrante';

  @override
  String get statChat => 'Discussion';

  @override
  String get statState => 'État';

  @override
  String get statConnected => 'Connecté';

  @override
  String get statReconnecting => 'Reconnexion…';

  @override
  String get statServer => 'Adresse du serveur';

  @override
  String get statServerSection => 'Serveur (visible par les admins seulement)';

  @override
  String get statLoading => 'Interrogation du serveur…';

  @override
  String get statUptime => 'Temps de fonctionnement';

  @override
  String get statCpu => 'Charge du processeur';

  @override
  String get statMemory => 'Mémoire';

  @override
  String get statMemoryApp => 'Utilisée par la messagerie';

  @override
  String get statDisk => 'Espace disque libre';

  @override
  String get statFiles => 'Fichiers dans les discussions';

  @override
  String get statOnline => 'En ligne / en appel';

  @override
  String get statUsers => 'Utilisateurs / messages';

  @override
  String get statOpen => 'Statistiques de connexion';

  @override
  String statMs(int ms) {
    return '$ms ms';
  }

  @override
  String statFps(int n) {
    return '$n i/s';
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
    return '$a sur $b';
  }

  @override
  String statUptimeValue(int d, int h, int m) {
    return '$d j $h h $m min';
  }

  @override
  String get codeTitle => 'Code de chiffrement';

  @override
  String get codeHintCall =>
      'Comparez ces émojis avec les autres de vive voix. S\'ils sont identiques pour tous, vous seuls entendez la conversation.';

  @override
  String get codeHintSecret =>
      'Comparez ces émojis avec l\'autre personne par un autre moyen. S\'ils sont identiques, vous êtes les deux seuls à pouvoir lire la discussion.';

  @override
  String get windowOpenMini => 'Mini-fenêtre au-dessus de tous les programmes';

  @override
  String get callMutedByAdmin => 'Micro coupé par un admin';

  @override
  String get callMuteForAll => 'Couper le micro pour tous';

  @override
  String get callUnmuteForAll => 'Rétablir le micro';

  @override
  String get leaveCallTitle => 'Vous êtes dans un appel';

  @override
  String get leaveCallText => 'Changer de compte mettra fin à l\'appel.';

  @override
  String get leaveCallStay => 'Rester';

  @override
  String get leaveCallGo => 'Quitter l\'appel et changer';

  @override
  String floatingSoundOnly(String name) {
    return '$name : son seulement';
  }

  @override
  String get floatingShow => 'Afficher l\'image';

  @override
  String get floatingHide => 'Masquer l\'image, son seulement';

  @override
  String get floatingOpen => 'Ouvrir l\'appel';

  @override
  String get callLogTitle => 'Appel';

  @override
  String get callLogNoAnswer => 'Pas de réponse';

  @override
  String get callLogMissed => 'Appel manqué';

  @override
  String get callLogOutgoing => 'Appel sortant';

  @override
  String get callLogIncoming => 'Appel entrant';

  @override
  String get callLogWithoutMe => 'Un appel sans vous';

  @override
  String get callLogAgain => 'Rappeler';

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
  String get spellNone => 'Aucune suggestion';

  @override
  String get spellLearn => 'Ajouter au dictionnaire';

  @override
  String get fieldCut => 'Couper';

  @override
  String get fieldPaste => 'Coller';

  @override
  String get fieldSelectAll => 'Tout sélectionner';

  @override
  String get sendSpoiler => 'Envoyer sous spoiler';

  @override
  String get ttlCustom => 'Durée personnalisée…';

  @override
  String get ttlTitle => 'Message éphémère';

  @override
  String get ttlHours => 'Heures';

  @override
  String get ttlMinutes => 'Minutes';

  @override
  String get ttlSeconds => 'Secondes';

  @override
  String ttlHint(String ttl) {
    return 'Disparaît $ttl après l\'ouverture';
  }

  @override
  String get ttlRange => 'De 1 seconde à 23:59:59';

  @override
  String get ttlDone => 'Terminé';

  @override
  String get scheduledSendNow => 'Envoyer maintenant';

  @override
  String scheduledMore(int count) {
    return 'Encore $count';
  }

  @override
  String get dropHint => 'Déposez les fichiers pour les envoyer';

  @override
  String get attachSpoiler => 'Masquer sous un spoiler';

  @override
  String get attachSpoilerHint =>
      'L\'image ou la vidéo reste floue jusqu\'à ce qu\'on appuie dessus';

  @override
  String get attachDisappearing => 'Message éphémère';

  @override
  String get attachDisappearingHint =>
      'L\'autre personne l\'ouvre en appuyant, puis le compte à rebours commence';

  @override
  String get imageCopied => 'Image copiée';

  @override
  String get imageCopyFailed => 'Impossible de copier l\'image';

  @override
  String get imageCopy => 'Copier l\'image';

  @override
  String get fileSaveAs => 'Enregistrer dans Téléchargements';

  @override
  String get spoilerHint => 'Spoiler';

  @override
  String get videoSound => 'Son';

  @override
  String get videoExpand => 'Plein écran';

  @override
  String get stickerMake => 'Créer un sticker';

  @override
  String get stickerCopy => 'Copier le sticker dans mon pack';

  @override
  String get msgReaders => 'Lu par';

  @override
  String msgReadAt(String when) {
    return 'Lu $when';
  }

  @override
  String get msgNotRead => 'Pas encore lu';

  @override
  String get msgReactions => 'Réactions';

  @override
  String whenToday(String time) {
    return 'aujourd\'hui à $time';
  }

  @override
  String get readersNone => 'Personne ne l\'a encore lu';

  @override
  String msgOpenHidden(String ttl) {
    return 'Appuyez pour ouvrir · disparaît dans $ttl';
  }

  @override
  String get msgForwardedHidden => 'Message transféré';

  @override
  String get draftLabel => 'Brouillon :';

  @override
  String get msgForwardSearch => 'Chercher une discussion';

  @override
  String get msgForwardHide => 'Masquer l\'auteur';

  @override
  String msgForwardSend(int count) {
    return 'Transférer à $count';
  }

  @override
  String get stickerToPack => 'Pack';

  @override
  String get stickerEmoji => 'Émoji';

  @override
  String get stickerMakeTitle => 'Nouveau sticker';

  @override
  String get stickerPickFirst => 'Choisissez une image';

  @override
  String get stickerBadImage => 'L\'image est illisible';

  @override
  String get stickerPickImage => 'Choisir une image';

  @override
  String get stickerOutline => 'Contour blanc';

  @override
  String get stickerOutlineHint => 'Idéal pour les images à fond transparent';

  @override
  String get stickerNamePack => 'Nommez le nouveau pack';

  @override
  String get stickerTelegram => 'Pack de Telegram';

  @override
  String get stickerTelegramTitle => 'Stickers de Telegram';

  @override
  String get stickerTelegramHint =>
      'Collez le lien d\'un pack. Tous ses stickers, y compris les animés, deviendront votre pack.';

  @override
  String get stickerTelegramLink => 'Lien du pack';

  @override
  String get stickerTelegramImport => 'Importer';

  @override
  String get stickerRecent => 'Récents';

  @override
  String get stickerRecentRemove => 'Retirer des récents';

  @override
  String get stickerFavorites => 'Favoris';

  @override
  String get stickerFavoriteAdd => 'Ajouter aux favoris';

  @override
  String get stickerFavoriteRemove => 'Retirer des favoris';

  @override
  String get stickerFavoritesEmpty =>
      'Ajoutez des stickers aux favoris depuis leur menu : ils apparaîtront ici.';

  @override
  String stickerFavoritesFull(int max) {
    return 'Il y a de la place pour $max stickers favoris. Retirez-en pour en ajouter d’autres.';
  }

  @override
  String get stickerTelegramUpdate => 'Mettre à jour depuis Telegram';

  @override
  String get stickerTelegramUpdated => 'Pack mis à jour';

  @override
  String get stickerTelegramSame => 'Le pack n’a pas changé dans Telegram';

  @override
  String get stickerAdd => 'Ajouter des stickers';

  @override
  String get statusBusyFeminine => 'Occupé';

  @override
  String contactRequestTitle(String name) {
    return 'Demande de contact : $name';
  }

  @override
  String get contactRequestNote => 'Message avec la demande';

  @override
  String get contactRequestNoteHint =>
      'Par exemple : bonjour, c\'est Anna du travail';

  @override
  String contactRequestNoteLimit(int max) {
    return 'Facultatif, jusqu\'à $max caractères';
  }

  @override
  String get contactRequestSend => 'Envoyer la demande';

  @override
  String get contactAdded => 'Ajouté aux contacts';

  @override
  String get contactWants => 'Veut vous ajouter à ses contacts';

  @override
  String contactsBlockAsk(String name) {
    return '$name ne pourra plus vous écrire ni vous appeler. Le déblocage se fait dans les contacts.';
  }

  @override
  String get friendInviteTitle => 'Invitation de contact';

  @override
  String friendInviteAsk(String address) {
    return 'Ajouter $address aux contacts ?';
  }

  @override
  String get memberMakeAdmin => 'Nommer admin';

  @override
  String get memberRemoveAdmin => 'Retirer les droits d\'admin';

  @override
  String get memberAllowInvite => 'Autoriser à inviter';

  @override
  String get memberDenyInvite => 'Interdire d\'inviter';

  @override
  String get memberAllowChannels => 'Autoriser à créer des canaux';

  @override
  String get memberDenyChannels => 'Interdire de créer des canaux';

  @override
  String get memberKickSpace => 'Retirer du serveur';

  @override
  String get memberKickGroup => 'Retirer du groupe';

  @override
  String get memberKickTitle => 'Retirer un membre';

  @override
  String memberKickAsk(String name, String room) {
    return 'Retirer $name de « $room » ?';
  }

  @override
  String get memberKick => 'Retirer';

  @override
  String get roleInviter => 'peut inviter';

  @override
  String get roleChannelMaker => 'peut créer des canaux';

  @override
  String get deletePasswordNeeded =>
      'Saisissez le mot de passe de votre compte';

  @override
  String get deletePasswordWrong => 'Mot de passe incorrect';

  @override
  String get deletePassword => 'Mot de passe du compte';

  @override
  String get deleteForbidden => 'Seul le propriétaire peut supprimer';

  @override
  String get deleteGroup => 'Supprimer le groupe';

  @override
  String get deleteSpace => 'Supprimer le serveur';

  @override
  String get deleteChannel => 'Supprimer le canal';

  @override
  String get deleteChat => 'Supprimer la discussion';

  @override
  String get deleteAction => 'Supprimer';

  @override
  String deleteGroupAsk(String name) {
    return 'Le groupe « $name » et tous ses messages disparaîtront pour tous les membres. Cette action est irréversible.';
  }

  @override
  String deleteSpaceAsk(String name) {
    return 'Le serveur « $name », tous ses canaux et messages disparaîtront pour tous les membres. Cette action est irréversible.';
  }

  @override
  String deleteChannelAsk(String name) {
    return 'Le canal « $name » et ses messages disparaîtront pour tout le monde. Cette action est irréversible.';
  }

  @override
  String deleteChatAsk(String name) {
    return 'Supprimer la discussion avec $name ? Elle disparaîtra de tous vos appareils.';
  }

  @override
  String deleteForBoth(String name) {
    return 'Supprimer aussi pour $name';
  }

  @override
  String groupLeaveAsk(String name) {
    return 'Quitter le groupe « $name » ? Vous ne pourrez revenir que si l\'on vous ajoute à nouveau.';
  }

  @override
  String roomDeletedBy(String who, String title) {
    return '$who : discussion « $title » supprimée';
  }

  @override
  String birthdayTodayHint(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '🎂 Anniversaires du jour : $names !',
      one: '🎂 C\'est l\'anniversaire de $names aujourd\'hui !',
    );
    return '$_temp0';
  }

  @override
  String get proposeTitle => 'Proposer un membre';

  @override
  String get proposeText =>
      'Vous ne pouvez pas inviter sur ce serveur. Choisissez qui proposer, le propriétaire ou un admin décidera.';

  @override
  String get proposeNobody => 'Tous vos contacts sont déjà sur le serveur';

  @override
  String get proposeAction => 'Proposer';

  @override
  String get proposeDone => 'Proposé';

  @override
  String get proposalsTitle => 'Membres proposés';

  @override
  String proposalsCount(int count) {
    return 'Membres proposés : $count';
  }

  @override
  String get proposalsNone => 'Aucune proposition';

  @override
  String proposalBy(String name) {
    return 'Proposé par $name';
  }

  @override
  String spaceMenuProposals(int count) {
    return 'Menu du serveur · propositions : $count';
  }

  @override
  String get channelAccess => 'Qui voit le canal';

  @override
  String channelAccessOf(String name) {
    return 'Qui voit le canal « $name »';
  }

  @override
  String get channelAccessHint =>
      'Seuls les admins et les personnes cochées voient le canal';

  @override
  String get channelAccessNobody =>
      'Il n\'y a que des admins sur le serveur pour l\'instant, ils voient tout';

  @override
  String get personCommonHidden =>
      'Cette personne masque les groupes et serveurs en commun';

  @override
  String get privacyHideCommon => 'Masquer les groupes et serveurs en commun';

  @override
  String get privacyHideCommonDescription =>
      'Les autres ne verront pas dans votre profil quels groupes vous partagez';

  @override
  String get profileRealName => 'Prénom et nom';

  @override
  String get profileRealNameHint =>
      'Ils permettent de vous trouver dans la recherche. Dans les discussions, ils n\'apparaissent que si vous l\'autorisez ci-dessous.';

  @override
  String get profileFirstName => 'Prénom';

  @override
  String get profileLastName => 'Nom de famille';

  @override
  String get profileColor => 'Couleur du nom';

  @override
  String get profileColorHint =>
      'Votre nom a cette couleur dans les groupes et sur les serveurs';

  @override
  String get profileColorPick => 'Choisir une couleur';

  @override
  String get profileColorReset => 'Rétablir la couleur habituelle';

  @override
  String get profileGender => 'Genre';

  @override
  String get profileGenderHint =>
      'Visible par vous seul. Certaines langues s\'en servent pour accorder les mots.';

  @override
  String get profileGenderNone => 'Non indiqué';

  @override
  String get profileGenderMale => 'Masculin';

  @override
  String get profileGenderFemale => 'Féminin';

  @override
  String trayUnread(String app, int count) {
    return '$app — non lus : $count';
  }

  @override
  String unreadCount(int count) {
    return 'Non lus : $count';
  }

  @override
  String get fileReveal => 'Afficher dans le dossier';

  @override
  String p2pDone(String name) {
    return 'Fichier « $name » téléchargé';
  }

  @override
  String get mutedTitle => 'Discussions sans notifications';

  @override
  String get mutedEmpty =>
      'Les notifications sont activées dans toutes les discussions.';

  @override
  String get mutedEnable => 'Activer';

  @override
  String mutedChannel(String space, String channel) {
    return '$space — $channel';
  }

  @override
  String get storageDownloads => 'Téléchargements';

  @override
  String get storageDownloadsHint =>
      'Les fichiers et les enregistrements d\'appels sont sauvegardés ici';

  @override
  String get storageDownloadsOpen => 'Ouvrir les téléchargements';

  @override
  String get storageFull =>
      'Vous n\'avez plus de place sur le serveur : les nouveaux fichiers ne partiront pas tant que vous n\'aurez pas supprimé les anciens.';

  @override
  String get storageAlmostFull =>
      'Votre place sur le serveur est presque épuisée. Supprimez l\'inutile dans « Mes fichiers ».';

  @override
  String get storagePlaceAll => 'Partout';

  @override
  String get storagePlaceOther => 'Stickers, avatars et autres';

  @override
  String get storagePlaceGone => 'Une discussion qui n\'existe plus';

  @override
  String storagePlaceSize(String name, String size) {
    return '$name — $size';
  }

  @override
  String get storageFilterAll => 'Tous';

  @override
  String get storageFilterMedia => 'Médias';

  @override
  String get storageFilterFiles => 'Fichiers';

  @override
  String get storageOrderOldest => 'Les plus anciens d\'abord';

  @override
  String get storageNothing => 'Rien ne correspond à ce filtre.';

  @override
  String storageSelectAll(int count) {
    return 'Tout sélectionner ($count)';
  }

  @override
  String get roomStorage => 'Mes fichiers dans cette discussion';

  @override
  String get logTitle => 'Journal de l\'application';

  @override
  String get logHint =>
      'Démarrage, connexion, appels, erreurs. Sans textes de messages, les adresses sont masquées. Envoyé seulement avec votre signalement.';

  @override
  String get logOpen => 'Afficher le journal';

  @override
  String storageAge(String age) {
    String _temp0 = intl.Intl.selectLogic(age, {
      'week': 'Plus d\'une semaine',
      'month': 'Plus d\'un mois',
      'quarter': 'Plus de trois mois',
      'year': 'Plus d\'un an',
      'other': 'Toute la période',
    });
    return '$_temp0';
  }

  @override
  String get themeGroupSidebar => 'Liste des discussions à gauche';

  @override
  String get themeGroupPanel => 'Panneau du bas : profil et appel';

  @override
  String get themeGroupBubbles => 'Bulles de messages';

  @override
  String get themeGroupComposer => 'Champ de message';

  @override
  String get themeGroupMembers => 'Membres à droite';

  @override
  String get themeGroupMenu => 'Menu';

  @override
  String get themeGroupWindow => 'Fenêtres et paramètres';

  @override
  String get themeGroupPalette => 'Palette commune';

  @override
  String get themeGroupPaletteHint =>
      'Ces couleurs changent beaucoup d\'endroits à la fois. Pour ne changer qu\'une chose, cherchez-la dans les groupes ci-dessus.';

  @override
  String get themeElSidebar => 'Fond de la liste des discussions';

  @override
  String get themeElSearch => 'Champ de recherche';

  @override
  String get themeElPanel => 'Fond des panneaux';

  @override
  String get themeElComposer => 'Fond du champ de message';

  @override
  String get themeElMembers => 'Fond du panneau des membres';

  @override
  String get themeElMenu => 'Fond du menu';

  @override
  String get themeElWindow => 'Fond des fenêtres';

  @override
  String get themeElRowHover => 'Discussion survolée';

  @override
  String get themeElRowActive => 'Discussion sélectionnée';

  @override
  String get themeEditorDone => 'Terminé';

  @override
  String get themeEditorHint =>
      'Vous pouvez déplacer et réduire cette fenêtre. L\'application change aussitôt, et l\'endroit coloré par un groupe est entouré.';

  @override
  String get toolExpand => 'Développer';

  @override
  String get toolCollapse => 'Réduire';

  @override
  String get toolCancel => 'Fermer sans enregistrer';

  @override
  String get previewButton => 'Bouton';

  @override
  String get previewLink => 'Lien';

  @override
  String get previewChatSelected => 'Discussion sélectionnée';

  @override
  String get previewChatHover => 'Discussion survolée';

  @override
  String get previewChat => 'Discussion ordinaire';

  @override
  String get previewHello => 'Salut !';

  @override
  String get previewMyName => 'Mon nom';

  @override
  String get previewName => 'Anna';

  @override
  String get previewMessage => 'Message ordinaire';

  @override
  String get previewTheirs => 'Message d\'une autre personne';

  @override
  String get previewTyped => 'Texte saisi';

  @override
  String get previewHint => 'Indication dans un champ vide';

  @override
  String get previewSend => 'Envoyer';

  @override
  String get previewMenuItem => 'Répondre';

  @override
  String get previewMenuHover => 'Copier';

  @override
  String get previewWindowTitle => 'Titre de la fenêtre';

  @override
  String get previewWindowText => 'Texte dans une fenêtre';

  @override
  String get previewField => 'Champ de saisie';

  @override
  String get previewMineBubble => 'Mon message';

  @override
  String get msgUnselect => 'Désélectionner';

  @override
  String get msgSelectCancel => 'Annuler la sélection';

  @override
  String get penMouse => 'Souris ordinaire, sans dessin (Échap)';

  @override
  String get adminTitle => 'Administration du serveur';

  @override
  String get adminOverview => 'Charge';

  @override
  String get adminSettings => 'Paramètres';

  @override
  String get adminUsers => 'Personnes';

  @override
  String get adminServers => 'Serveurs';

  @override
  String get adminSettingsHint =>
      'Après l\'enregistrement, le serveur redémarre et la connexion est coupée quelques secondes. Le domaine, HTTPS et les appels se changent par l\'installation.';

  @override
  String get adminSave => 'Enregistrer';

  @override
  String get adminSaved => 'Paramètres enregistrés';

  @override
  String adminRejected(String reason) {
    return 'Le serveur a refusé le paramètre : $reason';
  }

  @override
  String get adminSecretSet =>
      'Défini. Saisissez une nouvelle valeur pour le remplacer';

  @override
  String get adminUserSearch => 'Rechercher par nom';

  @override
  String get adminIsAdmin => 'admin';

  @override
  String get adminBlocked => 'accès fermé';

  @override
  String adminRegistered(String date) {
    return 'depuis le $date';
  }

  @override
  String get adminGiveRights => 'Nommer admin du serveur';

  @override
  String get adminRemoveRights => 'Retirer les droits d\'admin';

  @override
  String get adminBlock => 'Fermer l\'accès';

  @override
  String get adminUnblock => 'Ouvrir l\'accès';

  @override
  String adminBlockTitle(String name) {
    return 'Fermer l\'accès de $name ?';
  }

  @override
  String get adminBlockText =>
      'Cette personne sera déconnectée de tous ses appareils et ne pourra pas se connecter tant que vous n\'aurez pas rouvert l\'accès. Ses discussions restent.';

  @override
  String get adminServersHint =>
      'Les serveurs font connaissance tout seuls. Ils confient aux plus fiables des copies chiffrées des comptes. Si vous avez plusieurs serveurs, marquez-les comme étant de confiance sur chacun.';

  @override
  String get adminBackedUp => 'Personnes ayant une copie de secours';

  @override
  String get adminMirrorsHere => 'Copies conservées ici pour d\'autres';

  @override
  String get adminServerDomain => 'Domaine d\'un autre serveur';

  @override
  String get adminServerAdd => 'Présenter';

  @override
  String adminServerAdded(String domain) {
    return 'Serveur $domain ajouté';
  }

  @override
  String get adminServersEmpty => 'Aucun autre serveur connu pour l\'instant';

  @override
  String get adminServerUp => 'en ligne';

  @override
  String adminServerDown(String time) {
    return 'sans réponse depuis $time';
  }

  @override
  String get adminServerOpen => 'inscription ouverte';

  @override
  String get adminServerMirrors => 'conserve des copies';

  @override
  String get adminServerTelegram => 'aide pour les stickers';

  @override
  String get adminServerTrusted => 'de confiance';

  @override
  String get adminServerTrust => 'Faire confiance';

  @override
  String get adminServerUntrust => 'Ne plus faire confiance';

  @override
  String get adminServerTrustNew => 'C\'est mon serveur, lui faire confiance';

  @override
  String adminServerTrustDone(String domain) {
    return '$domain est maintenant de confiance. Indiquez-y aussi ce serveur : la confiance ne vaut que dans un sens.';
  }

  @override
  String adminServerUntrustDone(String domain) {
    return '$domain n\'est plus de confiance';
  }

  @override
  String get backupServerSearching =>
      'Pas encore de serveur adapté, aucune copie n\'est conservée';

  @override
  String get backupServerAuto => 'Choisir automatiquement';

  @override
  String get backupServerAutoOn =>
      'Le serveur de secours sera choisi automatiquement';

  @override
  String outageNoBackup(String since) {
    return 'Le serveur ne répond plus depuis $since. Le compte n\'a pas de serveur de secours. L\'historique est disponible, les nouveaux messages partiront au retour du serveur.';
  }

  @override
  String outageReady(String since, String server) {
    return 'Le serveur ne répond plus depuis $since. Vous pouvez continuer sur le serveur de secours $server.';
  }

  @override
  String outageBackupSilent(String since, String server) {
    return 'Le serveur ne répond plus depuis $since, celui de secours $server non plus. Vérifiez votre réseau.';
  }

  @override
  String get outageMove => 'Passer sur celui de secours';

  @override
  String get outageMoveTitle => 'Passage sur le serveur de secours';

  @override
  String outageMoveHelp(String server) {
    return 'Le compte continuera sur $server. Vos contacts apprendront la nouvelle adresse tout seuls, et les anciennes discussions restent lisibles sur cet appareil. Saisissez votre mot de passe actuel.';
  }

  @override
  String get outageNoCopy => 'Ce serveur n\'a pas de copie du compte';

  @override
  String get chatArchived =>
      'Discussions du serveur précédent. Elles sont en lecture seule.';

  @override
  String get setName => 'Nom du serveur';

  @override
  String get setNameHelp => 'Visible par les utilisateurs.';

  @override
  String get setRegistration => 'Inscription';

  @override
  String get setRegistrationHelp => 'Qui peut créer un compte sur le serveur.';

  @override
  String get setInvite => 'Code du serveur';

  @override
  String get setInviteHelp =>
      'Le premier compte s\'inscrit avec. Les autres arrivent avec des invitations à usage unique.';

  @override
  String get setFileMax => 'Taille maximale d\'un fichier, Mo';

  @override
  String get setFileMaxHelp =>
      'Les fichiers plus gros sont envoyés directement entre les personnes.';

  @override
  String get setFileQuota => 'Espace par personne, Mo';

  @override
  String get setFileQuotaHelp =>
      'Combien de fichiers au total une personne peut envoyer. 0 : sans limite.';

  @override
  String get setDiskReserve => 'Espace disque à garder libre, Mo';

  @override
  String get setDiskReserveHelp =>
      'S’il reste moins, les nouveaux fichiers sont refusés, mais les messages continuent de fonctionner. 0 : sans réserve.';

  @override
  String get setStun => 'Serveurs STUN';

  @override
  String get setStunHelp =>
      'Aident à envoyer les fichiers directement, host:port séparés par des virgules. Vide : réseau local seulement.';

  @override
  String get setAdmins => 'Admins du serveur';

  @override
  String get setAdminsHelp =>
      'Noms séparés par des virgules. Vide : le premier utilisateur inscrit.';

  @override
  String get setTelegramToken => 'Jeton du bot Telegram';

  @override
  String get setTelegramTokenHelp =>
      'Permet d\'importer des packs de stickers par lien. Le jeton s\'obtient auprès de @BotFather.';

  @override
  String get setTelegramProxy => 'Proxy pour Telegram';

  @override
  String get setTelegramProxyHelp =>
      'Si Telegram est inaccessible depuis le serveur : socks5h://host:port ou http://host:port.';

  @override
  String get setTelegramShare => 'Stickers pour les autres serveurs';

  @override
  String get setTelegramShareHelp =>
      'Télécharger les packs Telegram pour les serveurs qui n\'y ont pas accès.';

  @override
  String get setSeeds => 'Premiers serveurs connus';

  @override
  String get setSeedsHelp =>
      'Le serveur découvre les autres grâce à eux. Domaines séparés par des virgules.';

  @override
  String get setFederation => 'Liaison avec les autres serveurs';

  @override
  String get setFederationHelp =>
      'Sans elle, on ne peut discuter qu\'à l\'intérieur de ce serveur.';

  @override
  String get setFederationDeny => 'Serveurs interdits';

  @override
  String get setFederationDenyHelp => 'Domaines séparés par des virgules.';

  @override
  String get setFederationAllow => 'Seulement ces serveurs';

  @override
  String get setFederationAllowHelp =>
      'Si ce champ n\'est pas vide, la liaison ne se fait qu\'avec eux. Domaines séparés par des virgules.';

  @override
  String get setTrusted => 'Serveurs de confiance';

  @override
  String get setTrustedHelp =>
      'Vos autres serveurs. Entre serveurs de confiance, il n\'y a pas de limite de requêtes, ils sont choisis en premier pour les copies de secours et partagent les stickers de Telegram. Indiquez-y aussi ce serveur. Domaines séparés par des virgules.';

  @override
  String get setFederationPeers => 'Montrer les serveurs connus';

  @override
  String get setFederationPeersHelp =>
      'Aide les autres serveurs et les nouveaux venus à trouver le réseau.';

  @override
  String get setMirrors => 'Conserver des copies d\'autres comptes';

  @override
  String get setMirrorsHelp =>
      'Le serveur devient un secours pour les personnes d\'autres serveurs. Les copies sont chiffrées.';

  @override
  String get setRelay => 'Relais pour les ordinateurs personnels';

  @override
  String get setRelayHelp =>
      'Ouvre à internet les serveurs qui tournent sur des PC à la maison.';

  @override
  String get setRelayDomain => 'Domaine du relais';

  @override
  String get setRelayDomainHelp => 'Vide : le domaine du serveur.';

  @override
  String get setRelayMax => 'Serveurs par le relais';

  @override
  String get setRelayMaxHelp =>
      'Combien de serveurs personnels peuvent fonctionner en même temps.';

  @override
  String get setDirectory => 'Liste des serveurs ouverts';

  @override
  String get setDirectoryHelp =>
      'Publier une liste signée de serveurs dont l\'inscription est ouverte.';

  @override
  String get setReportsTo => 'Qui reçoit les signalements';

  @override
  String get setReportsToHelp =>
      'Un nom sur ce serveur ou une adresse nom@domaine. Tout le monde ici peut écrire à cette personne, et elle seule peut lire les signalements. Vide : un signalement peut seulement être enregistré dans un fichier.';

  @override
  String get setCallMbit => 'Débit pour les appels, Mbit/s';

  @override
  String get setCallMbitHelp =>
      'Les diffusions qui passent par le serveur se le partagent et baissent en qualité avant qu\'il soit plein. 0 : sans limite.';

  @override
  String get setExtensions => 'Catalogue d\'extensions';

  @override
  String get setExtensionsHelp => 'Chacun publie ici ses extensions pour tous.';

  @override
  String get languageTitle => 'Langue';

  @override
  String get languageSystem => 'Comme dans le système';

  @override
  String get languagePick => 'Choisissez votre langue';

  @override
  String get serversImageHelper =>
      'Laissez vide pour utiliser le serveur fourni';

  @override
  String get languageName => 'Français';

  @override
  String get languageContinue => 'Continuer';

  @override
  String get decimalPoint => ',';

  @override
  String get monthsShort =>
      'janv.,févr.,mars,avr.,mai,juin,juil.,août,sept.,oct.,nov.,déc.';

  @override
  String dateShort(int day, int month, String dd, String mm, String name) {
    return '$dd/$mm';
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
    return '$dd/$mm/$year';
  }

  @override
  String quoted(String text) {
    return '« $text »';
  }

  @override
  String get inviteOnceText =>
      'Chaque lien sert à une seule personne : elle s\'inscrit avec et apparaît aussitôt dans vos contacts. Vos invités ne pourront inviter personne.';

  @override
  String get inviteOnceAdminText =>
      'Chaque lien sert à une seule personne : elle s\'inscrit avec et apparaît aussitôt dans vos contacts. Vos invités pourront inviter de la même façon, mais pas leurs invités.';

  @override
  String get inviteOnceCreate => 'Créer un lien à usage unique';

  @override
  String get inviteOnceUnused => 'Pas encore utilisés';

  @override
  String get inviteOnceDelete => 'Annuler le lien';

  @override
  String get inviteOnceLimit =>
      'Trop de liens non utilisés. Annulez ceux dont vous n\'avez pas besoin';

  @override
  String get inviteContactText =>
      'Le lien vous ajoute l\'un à l\'autre si votre ami a déjà un compte. Seuls l\'administrateur et les personnes qu\'il a invitées peuvent faire venir du monde sur ce serveur.';

  @override
  String updateTitle(String version) {
    return 'La version $version est disponible';
  }

  @override
  String updateText(String version) {
    return 'Vous avez la $version. La mise à jour prend moins d\'une minute, l\'application redémarre toute seule.';
  }

  @override
  String get updateCall => 'Vous êtes en appel : il sera interrompu.';

  @override
  String get updateLater => 'Lancer cette version';

  @override
  String get updateNow => 'Mettre à jour';

  @override
  String updateDownloading(int percent) {
    return 'Téléchargement : $percent %';
  }

  @override
  String updateBar(String version) {
    return 'Nouvelle version $version disponible';
  }

  @override
  String get updateCheck => 'Rechercher des mises à jour';

  @override
  String get updateChecking => 'Recherche de mises à jour…';

  @override
  String get updateLatest => 'Vous avez la dernière version';

  @override
  String updateVersion(String version) {
    return 'Version $version';
  }

  @override
  String get updateFailed =>
      'La mise à jour a échoué. Réessayez ou téléchargez la nouvelle version sur le site et décompressez-la par-dessus celle-ci.';

  @override
  String get updateOpenPage => 'Ouvrir le site';

  @override
  String get pickTitle => 'Quand envoyer';

  @override
  String get pickTime => 'Heure';

  @override
  String get pickTimeWrong => 'Par exemple 18:30';

  @override
  String get settingHighPassSlope => 'Pente de la coupure';

  @override
  String hertz(String value) {
    return '$value Hz';
  }

  @override
  String milliseconds(String value) {
    return '$value ms';
  }

  @override
  String get settingMicEq => 'Égaliseur';

  @override
  String get settingMicEqDescription =>
      'Montre les fréquences captées par le micro et permet d\'atténuer celles qui gênent.';

  @override
  String get micEqSound => 'Micro';

  @override
  String get micEqResult => 'Ce que les autres entendent';

  @override
  String get micEqNoise => 'Bruit constant';

  @override
  String get micEqHint =>
      'Cliquez sur le graphique pour ajouter un point et faites-le glisser : vers le bas, la fréquence est atténuée, vers le haut, amplifiée. La molette sur un point change sa largeur, un double clic le supprime.';

  @override
  String get micEqWidth => 'Largeur';

  @override
  String get micEqRemove => 'Supprimer le point';

  @override
  String get micEqClear => 'Supprimer tous les points';

  @override
  String get addressCopied => 'Adresse copiée';

  @override
  String get profilePhoto => 'Photo de profil';

  @override
  String get profileNickname => 'Pseudo';

  @override
  String get profileNicknameEmoji => 'Ajouter un émoji';

  @override
  String get profileShowRealName => 'Afficher le prénom et le nom';

  @override
  String get profileShowRealNameHint =>
      'Tout le monde les voit : dans les discussions, les groupes et la recherche.';

  @override
  String get profileNameLook => 'Apparence du nom';

  @override
  String get profileNamePreview => 'Les autres voient';

  @override
  String get settingsSectionHotkeys => 'Raccourcis clavier';

  @override
  String get hotkeysNote =>
      'Une simple lettre ou un chiffre ne fonctionne pas pendant la saisie.';

  @override
  String get hotkeysShareNote =>
      'Les combinaisons avec Ctrl ou Alt et les touches F1–F12 fonctionnent aussi par-dessus les autres programmes : voix et diffusion pendant un appel, dessin pendant le partage de l’écran, celles du système toujours.';

  @override
  String get hotkeyNone => 'Non défini';

  @override
  String get hotkeyPress => 'Appuyez sur une touche…';

  @override
  String get hotkeyRemove => 'Retirer la touche';

  @override
  String get hotkeyHold => 'Tant qu\'elle est tenue';

  @override
  String get hotkeyToggle => 'Activer et désactiver';

  @override
  String get hotkeysModeNote =>
      'Une touche agit tant que vous la maintenez ou sert d’interrupteur. Tant que la touche du micro est maintenue, il fonctionne à l’inverse : coupé, il est actif jusqu’à ce que vous relâchiez.';

  @override
  String get stickerSend => 'Envoyer';

  @override
  String get peopleAdd => 'Ajouter des personnes';

  @override
  String get peopleAdded => 'Ajouté';

  @override
  String get peopleAllInside => 'Tous vos contacts sont déjà ici';

  @override
  String get peopleNoContacts => 'Vous n’avez pas encore de contacts';

  @override
  String get peopleFromContacts => 'Depuis vos contacts';

  @override
  String get peopleByLink => 'Par lien';

  @override
  String get accountDeletedName => 'Compte supprimé';

  @override
  String get chatPeerDeleted =>
      'Ce compte est supprimé. La discussion est en lecture seule.';

  @override
  String get accountDelete => 'Supprimer le compte';

  @override
  String get accountDeleteHint =>
      'Définitivement, sur tous les appareils. Il ne pourra pas être rétabli.';

  @override
  String accountDeleteText(String address) {
    return 'Votre profil, vos contacts, réglages, clés et messages enregistrés seront effacés, et personne ne pourra reprendre le nom $address.\n\nLes autres gardent leurs discussions avec vous, mais ne pourront plus y écrire. Vos groupes et serveurs iront à l’administrateur principal ou, à défaut, au membre le plus ancien ; ceux où il n’y a personne d’autre seront supprimés.';
  }

  @override
  String get accountDeleteErase =>
      'Effacer aussi tous mes messages et fichiers chez tout le monde';

  @override
  String get accountDeleteEraseHint =>
      'Sinon ils restent, signés « Compte supprimé ». Les serveurs éteints le feront à leur retour. Ce que les gens ont enregistré sur leur ordinateur reste.';

  @override
  String get accountDeleteOld =>
      'Le serveur est trop ancien. Mettez-le d’abord à jour.';

  @override
  String get callToGrid => 'Réduire parmi les autres';

  @override
  String get callSideBySide => 'Côte à côte';

  @override
  String get callStripHide => 'Masquer les autres';

  @override
  String get callStripShow => 'Afficher les autres';

  @override
  String get spaceInviteTitle => 'Invitation à un serveur';

  @override
  String get spaceInviteOpen => 'Ouvrir le serveur';

  @override
  String get spaceInviteSent => 'Invitation envoyée';

  @override
  String proposalForward(String name) {
    return 'Vous ne connaissez pas cette personne : l’invitation est allée à $name, qui peut la transférer';
  }

  @override
  String get msgSelectText => 'Sélectionner le texte';

  @override
  String get attachMedia => 'Photo ou vidéo';

  @override
  String get attachFile => 'Fichier';

  @override
  String get callChannel => 'Appel en cours';

  @override
  String get voiceRecord => 'Enregistrer un message vocal';

  @override
  String get voiceNoMicrophone =>
      'Le micro ne fonctionne pas. Vérifiez qu’il est branché et que les applications peuvent l’utiliser.';

  @override
  String get voiceTextShow => 'En texte';

  @override
  String get voiceTextHide => 'Masquer';

  @override
  String get voiceTextReading => 'Conversion en texte…';

  @override
  String get voiceTextNone => '(Aucune parole reconnue)';

  @override
  String speechDownloading(String done, String size) {
    return 'Téléchargement de la reconnaissance vocale, $done sur $size';
  }

  @override
  String get speechDownloadFailed =>
      'La reconnaissance vocale n’a pas été téléchargée. Vérifiez Internet et réessayez.';

  @override
  String get settingsSectionVoiceMessages => 'Messages vocaux';

  @override
  String get settingShowVoiceText => 'Afficher le texte tout de suite';

  @override
  String get settingShowVoiceTextDescription =>
      'Les messages vocaux deviennent du texte à l’ouverture d’une discussion.';

  @override
  String get speechTitle => 'Reconnaissance vocale';

  @override
  String speechHere(String size) {
    return 'Téléchargée, $size.';
  }

  @override
  String speechLater(String size) {
    return 'Pas encore téléchargée. Elle viendra avec le premier texte, $size.';
  }

  @override
  String get speechNote =>
      'Le texte est créé sur votre appareil : l’enregistrement n’est envoyé nulle part et l’autre personne ne le voit pas. Langues : russe, ukrainien et anglais.';

  @override
  String get videoNote => 'Message vidéo';

  @override
  String get videoNoteRecord => 'Enregistrer un message vidéo';

  @override
  String get videoNoteStart => 'Commencer l’enregistrement';

  @override
  String get videoNoteStop => 'Arrêter';

  @override
  String get videoNoteAgain => 'Recommencer';

  @override
  String videoNoteUpTo(String time) {
    return 'jusqu’à $time';
  }

  @override
  String get videoNoteIdle => 'Rien n’est encore enregistré';

  @override
  String get videoNoteGoing => 'Enregistrement en cours';

  @override
  String get videoNoteCheck => 'Regardez avant d’envoyer';

  @override
  String get videoNoteFailed =>
      'Impossible d’enregistrer la vidéo. Vérifiez la caméra et le micro.';

  @override
  String get sharedVoice => 'Vocaux';

  @override
  String get voiceMessage => 'Message vocal';

  @override
  String get voiceHold => 'Maintenez pour enregistrer, puis écoutez et envoyez';

  @override
  String get voiceSlide => 'À gauche : annuler';

  @override
  String get voiceDenied => 'Autorisez le micro dans les réglages du téléphone';

  @override
  String get attachCamera => 'Appareil photo';

  @override
  String get settingStayConnected => 'Rester connecté une fois fermé';

  @override
  String get settingStayConnectedDescription =>
      'Les messages et les appels arrivent même quand Koksha est fermé. Le système affiche une ligne discrète et la batterie se vide un peu plus vite.';

  @override
  String get connectionActive => 'Koksha est connecté';

  @override
  String get connectionChannel => 'Connexion';

  @override
  String get ringChannel => 'Appels entrants';

  @override
  String get micCalWeak =>
      'Le micro est très faible. Koksha l\'amplifie, mais le son sera plus propre si vous augmentez son niveau dans les réglages du système ou sur la carte son.';

  @override
  String get micCalOverload =>
      'Le micro est trop fort, le son sature. Baissez son niveau dans les réglages du système ou sur la carte son, puis recommencez le calibrage.';

  @override
  String get chatSearch => 'Rechercher dans ce chat';

  @override
  String get chatSearchOlder => 'Résultat plus ancien';

  @override
  String get chatSearchNewer => 'Résultat plus récent';

  @override
  String get chatSearchList => 'Tous les résultats';

  @override
  String get chatSearchFromAnyone => 'De : tout le monde';

  @override
  String chatSearchFrom(String name) {
    return 'De : $name';
  }

  @override
  String get chatSearchSender => 'Messages de qui';

  @override
  String get chatSearchAnyone => 'Tout le monde';

  @override
  String get chatSearchAnyDate => 'Toutes les dates';

  @override
  String get chatSearchDates => 'Messages de quels jours';

  @override
  String get chatSearchDatesHint =>
      'Choisissez un jour, ou le premier et le dernier.';

  @override
  String get chatSearchFailed =>
      'Impossible de parcourir les messages plus anciens.';

  @override
  String chatSearchCount(int index, String count) {
    return '$index sur $count';
  }

  @override
  String get chatMedia => 'Médias et fichiers';

  @override
  String get chatMediaTitle => 'Médias, fichiers et liens';

  @override
  String updateTextPhone(String version, String size) {
    return 'Vous avez la $version. $size seront téléchargés, puis Android proposera l\'installation.';
  }

  @override
  String get updateFailedPhone =>
      'Mise à jour impossible. Réessayez ou téléchargez la nouvelle version depuis le site.';

  @override
  String get settingsAdvanced => 'Paramètres avancés';

  @override
  String get settingMicDeessDescription =>
      'Atténue les sifflantes trop fortes, le reste de la voix ne change pas.';

  @override
  String get micSampleRecord => 'Enregistrer un échantillon';

  @override
  String get micSampleAgain => 'Réenregistrer l’échantillon';

  @override
  String get micSampleRecording =>
      'Parlez 10 secondes comme en appel : d’abord normalement, puis une phrase en chuchotant et une à voix haute.';

  @override
  String get micSampleBroken =>
      'Impossible de lire l’échantillon. Réenregistrez-le.';

  @override
  String get micPresetStop => 'Arrêter';

  @override
  String get micPresetNatural => 'Naturel';

  @override
  String get micPresetEven => 'Régulier';

  @override
  String get micPresetStudio => 'Animateur radio';

  @override
  String get micPresetNoisy => 'Pièce bruyante';

  @override
  String get startFailed => 'Koksha n’a pas pu démarrer';

  @override
  String startFailedText(String file) {
    return 'Installez la dernière version par-dessus celle-ci : votre compte et vos discussions restent. Si cela ne suffit pas, la raison est dans le journal : $file';
  }

  @override
  String get rackModuleOn => 'Activer';

  @override
  String get rackModuleOff => 'Désactiver';

  @override
  String get rackPreset => 'Préréglage';

  @override
  String get rackPresetChanged => 'Modifié à la main';

  @override
  String get rackPresetClean => 'Départ vierge';

  @override
  String get rackPresetSave => 'Enregistrer comme préréglage';

  @override
  String get rackPresetName => 'Nom du préréglage';

  @override
  String get rackPresetDelete => 'Supprimer le préréglage';

  @override
  String get rackSave => 'Enregistrer';

  @override
  String get rackCompare => 'Comparer deux versions';

  @override
  String get rackSamplePlay => 'Écouter mon échantillon';

  @override
  String get rackSampleNote =>
      'L’échantillon est joué avec le traitement actuel, chaque changement s’entend aussitôt. Il reste sur cet ordinateur.';

  @override
  String get rackInput => 'Entrée';

  @override
  String get rackOutput => 'Sortie';

  @override
  String rackDelay(String value) {
    return 'Le traitement ajoute $value de retard.';
  }

  @override
  String get rackGate => 'Gate';

  @override
  String get rackGateNote =>
      'Sous le seuil (repère sur la barre de niveau ci-dessus), le micro devient moins fort.';

  @override
  String get rackDeesser => 'Dé-esseur';

  @override
  String get rackThreshold => 'Seuil';

  @override
  String get rackReduce => 'Réduction';

  @override
  String get rackSilence => 'silence';

  @override
  String get rackHold => 'Maintien';

  @override
  String get rackAttack => 'Attaque';

  @override
  String get rackRelease => 'Relâche';

  @override
  String get rackRatio => 'Ratio';

  @override
  String get rackKnee => 'Coude';

  @override
  String get rackMakeup => 'Gain';

  @override
  String get rackCeiling => 'Plafond';

  @override
  String get rackFrequency => 'Fréquence';

  @override
  String get extTitle => 'Extensions';

  @override
  String get extHint =>
      'De petits programmes qui changent l\'apparence et le comportement de Koksha. Chacun fonctionne à part et ne peut faire que ce que vous avez autorisé.';

  @override
  String get extOfficial => 'Officielles';

  @override
  String get extOwn => 'Personnelles';

  @override
  String get extPublic => 'Des utilisateurs';

  @override
  String get extOwnEmpty =>
      'Les extensions de vos fichiers apparaîtront ici. Vous seul les voyez.';

  @override
  String get extFromFile => 'Installer depuis un fichier';

  @override
  String get extGuide => 'Guide pour créer la vôtre';

  @override
  String get extHeld =>
      'Le dernier démarrage a échoué, les extensions sont donc arrêtées.';

  @override
  String get extHeldRelease => 'Réactiver';

  @override
  String extAsk(String name) {
    return 'Autoriser « $name » ?';
  }

  @override
  String get extAllow => 'Autoriser';

  @override
  String get extPermLook =>
      'Changer les couleurs, la police et le fond, afficher des effets par-dessus l\'application';

  @override
  String get extPermVoice =>
      'Changer d\'où l\'on entend votre voix dans les appels. Elle ne reçoit pas le son';

  @override
  String get extPermControl =>
      'Changer l’aspect et la qualité du contrôle à distance et recevoir ses chiffres : délai, taille, débit. Elle ne peut ni lancer le contrôle, ni appuyer, ni voir l’image';

  @override
  String get extPermAction =>
      'Recevoir un message quand vous choisissez son option dans le menu de ce message';

  @override
  String get extPermRead =>
      'Lire les nouveaux messages dans les discussions que vous choisissez';

  @override
  String get extPermReact =>
      'Réagir en votre nom dans les discussions choisies';

  @override
  String get extPermSend =>
      'Envoyer des messages en votre nom dans les discussions choisies';

  @override
  String extPermHosts(String hosts) {
    return 'Accéder à ces sites : $hosts';
  }

  @override
  String get extPermNone =>
      'Rien de particulier : seulement ses propres fenêtres et réglages';

  @override
  String get extPermLeak =>
      'Elle lit des discussions et va sur internet : le texte des discussions choisies peut partir vers ces sites. Choisissez avec soin.';

  @override
  String get extPermNever =>
      'Les extensions ne reçoivent jamais les mots de passe, les clés, les fichiers, la liste des discussions ni les discussions secrètes.';

  @override
  String extProblem(String text) {
    return 'S\'est désactivée : $text';
  }

  @override
  String get extWantsMore =>
      'La nouvelle version demande d\'autres droits. Activez-la pour les voir.';

  @override
  String get extNoChats => 'Choisissez les discussions où elle agit';

  @override
  String get extOptions => 'Options';

  @override
  String get extBack => 'Toutes les extensions';

  @override
  String get extChats => 'Où elle agit';

  @override
  String get extAllChats => 'Dans toutes les discussions';

  @override
  String get extChooseChats => 'Choisir';

  @override
  String extChatsCount(int count) {
    return 'Choisies : $count';
  }

  @override
  String get extRights => 'Droits';

  @override
  String get extJournal => 'Ce qu\'elle a fait';

  @override
  String get extJournalEmpty => 'Rien pour l\'instant';

  @override
  String extJournalFetch(String text) {
    return 'Requête vers $text';
  }

  @override
  String extJournalSend(String text) {
    return 'Message dans : $text';
  }

  @override
  String extJournalReact(String text) {
    return 'Réaction $text';
  }

  @override
  String extJournalError(String text) {
    return 'Erreur : $text';
  }

  @override
  String get extRemove => 'Supprimer';

  @override
  String extRemoveAsk(String name) {
    return 'Supprimer « $name » et tout ce qu\'elle a enregistré ?';
  }

  @override
  String extVersion(String version) {
    return 'Version $version';
  }

  @override
  String extWindowOf(String name) {
    return 'Fenêtre de l\'extension « $name ».';
  }

  @override
  String get extWindowSecrets => 'N\'y saisissez pas de mots de passe.';

  @override
  String extVia(String name) {
    return 'via « $name »';
  }

  @override
  String get extActionRefused =>
      'Ce message n\'est pas transmis aux extensions';

  @override
  String get extAnyone => 'N\'importe qui';

  @override
  String get extNoteClose => 'Masquer';

  @override
  String errorExtension(String message) {
    return 'L\'extension a échoué : $message';
  }

  @override
  String get extGuideSaved =>
      'Le guide est enregistré. Donnez le fichier à Claude et dites quelle extension vous voulez.';

  @override
  String get extCatalogue => 'Catalogue';

  @override
  String get extCatalogueHint =>
      'Créées par d\'autres personnes. Koksha vérifie que le fichier vient bien de son auteur, mais personne n\'a relu le code : regardez les droits demandés.';

  @override
  String get extCatalogueNone =>
      'Votre serveur n\'a pas de catalogue d\'extensions.';

  @override
  String get extCatalogueEmpty =>
      'Rien pour l\'instant. Installez la vôtre depuis un fichier et publiez-la depuis sa page.';

  @override
  String get extCatalogueSearch => 'Chercher une extension';

  @override
  String get extPublicEmpty =>
      'Les extensions d\'autres personnes que vous installez apparaîtront ici.';

  @override
  String get extNothingFound => 'Aucun résultat';

  @override
  String get extInstall => 'Installer';

  @override
  String get extInstalled => 'Installée';

  @override
  String extUpdateTo(String version) {
    return 'Mettre à jour vers $version';
  }

  @override
  String get extWithdrawn =>
      'L\'administrateur du serveur l\'a retirée car nuisible. Elle ne s\'exécute plus.';

  @override
  String get extPublish => 'Publier pour tous';

  @override
  String get extPublishText =>
      'Le fichier et votre adresse seront visibles des personnes de votre serveur et des serveurs reliés. Vous et les assistants choisis pourrez publier de nouvelles versions.';

  @override
  String get extPublishAs => 'Comme';

  @override
  String get extPublishMine => 'Mon extension';

  @override
  String extPublishFor(String name) {
    return 'Nouvelle version pour $name';
  }

  @override
  String get extPublishDone => 'Publiée';

  @override
  String get extPublishOld =>
      'Cette version ou une plus récente est déjà publiée. Augmentez « version » dans le fichier.';

  @override
  String extPublishRefused(String text) {
    return 'Le serveur l\'a refusée : $text';
  }

  @override
  String get extHelpers => 'Assistants';

  @override
  String extHelpersText(String name) {
    return 'Ils peuvent publier de nouvelles versions de « $name ». Vous seul pouvez la retirer du catalogue et changer les assistants.';
  }

  @override
  String get extHelpersSearch => 'Nom ou adresse';

  @override
  String get extUnpublish => 'Retirer du catalogue';

  @override
  String extUnpublishAsk(String name) {
    return 'Retirer « $name » du catalogue ? Ceux qui l\'ont installée la gardent.';
  }

  @override
  String get extWithdraw => 'Retirer car nuisible';

  @override
  String extWithdrawAsk(String name) {
    return 'Retirer « $name » ? Elle sera désactivée pour tous sur ce serveur et ne pourra plus y être publiée.';
  }

  @override
  String get cameraFlip => 'Caméra avant ou arrière';

  @override
  String get themeGroupCall => 'Appel';

  @override
  String get themeElStage => 'Zone d\'appel';

  @override
  String get themeElStageTile => 'Vignette du participant';

  @override
  String get themeElHeader => 'En-tête de la discussion';

  @override
  String get themeElTitleBar => 'Barre de titre de la fenêtre';

  @override
  String get themeElOnTitleBar => 'Texte de la barre de titre';

  @override
  String get themeElBubbleTextMine => 'Texte de ses messages';

  @override
  String get micMonitor => 'Retour micro';

  @override
  String get micListenAlone =>
      'Les autres ne vous entendent pas en ce moment : votre micro est coupé pour eux.';

  @override
  String get micMonitorOn =>
      'Vous vous entendez, et les autres vous entendent comme d\'habitude.';

  @override
  String get rackModuleIsOff => 'Désactivé';

  @override
  String get lagTitle => 'Retard du partage';

  @override
  String get lagMine => 'Mon partage';

  @override
  String get lagEncoding => 'Compression';

  @override
  String get lagQueue => 'Attente d’envoi';

  @override
  String get lagWay => 'Trajet par le serveur';

  @override
  String get lagWayDirect => 'Trajet direct';

  @override
  String get lagBuffer => 'Tampon';

  @override
  String get lagDecoding => 'Décompression';

  @override
  String get lagControl => 'Contrôle : de la main à l’image';

  @override
  String get lagInput => 'Commande : réseau';

  @override
  String get lagApps => 'Commande : les deux applications';

  @override
  String get lagDoing => 'Exécution là-bas';

  @override
  String get lagBack => 'Image retour';

  @override
  String get lagInputLost => 'Mouvements perdus';

  @override
  String get lagPicture => 'Image';

  @override
  String get lagSize => 'Taille';

  @override
  String get lagSpeed => 'Débit';

  @override
  String lagMbps(String speed) {
    return '$speed Mbit/s';
  }

  @override
  String get lagFreezes => 'Blocages';

  @override
  String get lagUnknown =>
      'L’autre côté a une version plus ancienne : sa part est inconnue.';

  @override
  String get peopleHistory =>
      'Montrer les messages précédents aux nouveaux membres';

  @override
  String get timelineClosed =>
      'Les messages précédents s’ouvriront dès qu’une personne qui les a sera en ligne.';

  @override
  String get msgEarlier => 'Message précédent';

  @override
  String get settingsSectionStream => 'Diffusion';

  @override
  String get settingsVideo => 'Caméra et diffusion';

  @override
  String get settingsPersonal => 'Personnalisation';

  @override
  String get settingsGeneral => 'Général';

  @override
  String get settingsProtection => 'Sécurité et confidentialité';

  @override
  String get hotkeysVoice => 'Voix';

  @override
  String get hotkeysDrawing => 'Dessin';

  @override
  String get hotkeysSystem => 'Système et notifications';

  @override
  String get hotkeyMic => 'Micro';

  @override
  String get hotkeyDeafen => 'Micro et casque';

  @override
  String get hotkeyStream => 'Démarrer ou arrêter la diffusion';

  @override
  String get hotkeyStreamPicture => 'Image de la diffusion';

  @override
  String get hotkeyStreamSound => 'Son de la diffusion';

  @override
  String get hotkeyWindow => 'Afficher ou masquer la fenêtre';

  @override
  String fileSavedSize(String size) {
    return '$size · enregistré';
  }

  @override
  String get fileGone => 'Le fichier n’est plus là';

  @override
  String get voiceVersion => 'Version du traitement';

  @override
  String get voiceNew => 'New';

  @override
  String get settingMicClicks => 'Supprimer les clics de souris et de clavier';

  @override
  String get settingMicClicksDescription =>
      'Reconnaît la voix et coupe tout le reste. Entre les mots, on n’entend rien ; pendant la parole, les clics sont atténués. La voix peut paraître un peu moins naturelle.';

  @override
  String get settingAutoGain => 'Gain automatique';

  @override
  String get settingAutoGainMemory =>
      'Garde la voix au même volume et retient le bon gain pour chaque micro';

  @override
  String get settingNoiseSuppressionDescription =>
      'Élimine le bruit de fond : ventilateurs, clavier, rue';

  @override
  String get voiceLegacy => 'Legacy';

  @override
  String get voiceLevel => 'Traitement de la voix';

  @override
  String get voiceLevelNone => 'Aucun';

  @override
  String get voiceLevelUsual => 'Standard';

  @override
  String get voiceLevelMost => 'Maximum';

  @override
  String get voiceLevelNoneNote =>
      'Le son passe tel quel. Pour ceux qui ont déjà un bon micro et une pièce calme.';

  @override
  String get voiceLevelUsualNote =>
      'Supprime le bruit et égalise le volume. La voix reste naturelle. Convient à la plupart.';

  @override
  String get voiceLevelMostNote =>
      'Supprime le bruit et égalise le volume plus fortement. Pour une pièce bruyante.';

  @override
  String get voiceStrengthOff => 'Non';

  @override
  String get voiceStrengthOn => 'Oui';

  @override
  String get voiceStrengthMost => 'Max';

  @override
  String get voiceVolume => 'Volume de la voix';

  @override
  String get voiceVolumeNote => 'Fonctionne avec le volume automatique.';

  @override
  String get voiceNoise => 'Suppression du bruit';

  @override
  String get voiceNoiseNote =>
      'Supprime le bruit de la pièce, les ventilateurs et les autres sons. C’est ce qui charge le plus l’ordinateur.';

  @override
  String get voiceEven => 'Compression';

  @override
  String get voiceEvenNote =>
      'Baisse les mots trop forts pour une parole plus régulière.';

  @override
  String get voiceClicks => 'Clics du clavier et de la souris';

  @override
  String get voiceClicksNote => 'Supprime le bruit des touches et des clics.';

  @override
  String get voiceWithNoise => 'Fonctionne avec la suppression du bruit.';

  @override
  String get voiceDeclip => 'Correction de la saturation';

  @override
  String get voiceDeclipNote =>
      'Rétablit les crêtes coupées de l’onde quand le micro est trop fort.';

  @override
  String get voiceGain => 'Volume automatique';

  @override
  String get voiceGainNote =>
      'On vous entend aussi fort avec n’importe quel micro. Le volume dans les réglages du système ne change pas.';

  @override
  String get voiceSilence => 'Silence entre les mots';

  @override
  String get voiceSilenceNote =>
      'Coupe ce qui reste du fond pendant que vous vous taisez.';

  @override
  String get voiceReset => 'Rétablir';

  @override
  String get voiceListenNote =>
      'Mieux avec un casque. « M\'entendre » coupe votre micro pour les autres, « Retour micro » le laisse ouvert. Vous vous entendez déjà avec le traitement, donc avec un léger retard.';

  @override
  String get voiceFormerOpen => 'Ouvrir';

  @override
  String get voiceExtOff =>
      'Activez l’extension et ses réglages apparaîtront ici.';

  @override
  String get voiceBroken =>
      'La réduction de bruit neuronale n’a pas démarré, la normale est donc utilisée. Réinstallez l’application.';

  @override
  String get voiceSlow =>
      'L’ordinateur ne suit pas pour le moment : la réduction de bruit normale est utilisée. La neuronale reviendra d’elle-même.';

  @override
  String get voiceSectionVolume => 'Volume';

  @override
  String get phoneNoiseUsual => 'Normale';

  @override
  String get phoneNoiseNetwork => 'Neuronale';

  @override
  String get phoneNoiseOffNote => 'On entend tout ce qui vous entoure.';

  @override
  String get phoneNoiseUsualNote =>
      'Comme avant : enlève un bruit constant, par exemple un ventilateur.';

  @override
  String get phoneNoiseNetworkNote =>
      'Comme dans l’application pour ordinateur : enlève le bruit de la pièce et les sons étrangers. Consomme plus de batterie. Si le téléphone ne suit pas, il revient de lui-même à la normale.';

  @override
  String get phoneNoiseSlow =>
      'Le téléphone ne suit pas, la réduction de bruit normale est donc utilisée.';

  @override
  String get phoneNoiseBroken =>
      'La neuronale n’a pas démarré, la réduction de bruit normale est donc utilisée.';

  @override
  String get devicesTitle => 'Appareils';

  @override
  String devicesHint(String address) {
    return 'Où $address est ouvert. Si vous ne reconnaissez pas un appareil, déconnectez-le et changez le mot de passe.';
  }

  @override
  String get devicesThis => 'cet appareil';

  @override
  String deviceLastSeen(String when) {
    return 'en ligne pour la dernière fois $when';
  }

  @override
  String get devicesAlone => 'N’est ouvert nulle part ailleurs.';

  @override
  String get devicesEndAll => 'Déconnecter tous les autres';

  @override
  String get devicesEndTitle => 'Déconnecter cet appareil ?';

  @override
  String devicesEndText(String name) {
    return 'Il faudra se reconnecter sur « $name ». Les discussions restent sur le serveur.';
  }

  @override
  String get devicesEndAllTitle => 'Déconnecter tous les autres ?';

  @override
  String get devicesEndAllText =>
      'Il ne restera que cet appareil. Il faudra se reconnecter sur les autres.';

  @override
  String get signInTitle => 'Connexion';

  @override
  String get passwordRowHint =>
      'Après le changement, il faudra se reconnecter sur les autres appareils.';

  @override
  String get passwordChange => 'Changer le mot de passe';

  @override
  String get passwordSubmit => 'Changer';

  @override
  String get passwordCurrent => 'Mot de passe actuel';

  @override
  String get passwordAgain => 'Nouveau mot de passe, encore une fois';

  @override
  String get passwordDiffers =>
      'Les nouveaux mots de passe ne correspondent pas.';

  @override
  String get passwordChangeNote =>
      'La phrase de récupération continue de fonctionner. Il faudra se reconnecter sur les autres appareils.';

  @override
  String get passwordChanged => 'Mot de passe changé';

  @override
  String get helpTitle => 'Aide';

  @override
  String get reportTitle => 'Signaler une erreur ou une idée';

  @override
  String get reportRowHint =>
      'Vous pouvez joindre le journal des dernières minutes.';

  @override
  String get reportOpen => 'Signaler';

  @override
  String get reportBug => 'Erreur';

  @override
  String get reportIdea => 'Suggestion';

  @override
  String get reportWhen => 'Quand c’est arrivé';

  @override
  String get reportFiveMinutes => '5 minutes';

  @override
  String get reportHalfHour => '30 minutes';

  @override
  String get reportHour => '1 heure';

  @override
  String get reportWhatBug => 'Ce qui s’est passé';

  @override
  String get reportWhatIdea => 'Ce qu’il faut améliorer';

  @override
  String get reportHintBug => 'Ce que vous faisiez et ce qui n’a pas marché';

  @override
  String get reportHintIdea => 'Ce qui manque ou n’est pas pratique';

  @override
  String get reportShow => 'Voir ce qui sera envoyé';

  @override
  String get reportHide => 'Masquer le journal';

  @override
  String get reportNoteBug =>
      'Seront envoyés la description, les versions de l’application et du système et le journal. Il ne contient ni textes de messages ni mots de passe, les adresses sont remplacées par *.';

  @override
  String get reportNoteIdea =>
      'Seules la description et les versions de l’application et du système seront envoyées, sans le journal.';

  @override
  String get reportNobody =>
      'Sur ce serveur, personne ne reçoit les signalements. Vous pouvez l’enregistrer dans un fichier et le transmettre vous-même.';

  @override
  String get reportSave => 'Enregistrer dans un fichier';

  @override
  String get reportSend => 'Envoyer';

  @override
  String get reportSent => 'Envoyé, merci';

  @override
  String get reportSentHint =>
      'S’il faut des précisions, vous recevrez un message direct.';

  @override
  String get reportAgain => 'Un autre';

  @override
  String get reportsTitle => 'Signalements';

  @override
  String get reportsReceived => 'Signalements reçus';

  @override
  String get reportsReceivedHint =>
      'Vous seul voyez cette ligne : les signalements de ce serveur vous parviennent.';

  @override
  String get reportsOpen => 'Ouvrir';

  @override
  String get reportsAll => 'Tous';

  @override
  String get reportsBugs => 'Erreurs';

  @override
  String get reportsIdeas => 'Suggestions';

  @override
  String get reportsEmpty => 'Rien pour l’instant';

  @override
  String get reportsPick => 'Sélectionner';

  @override
  String reportsPickAll(int n) {
    return 'Tout sélectionner ($n)';
  }

  @override
  String reportsPicked(int n) {
    return 'Sélectionnés : $n';
  }

  @override
  String get reportsExportAll => 'Tout exporter';

  @override
  String reportsExportPicked(int n) {
    return 'Exporter la sélection ($n)';
  }

  @override
  String get reportExport => 'Exporter';

  @override
  String get reportWrite => 'Écrire';

  @override
  String get reportJournal => 'Journal';

  @override
  String reportJournalFor(int n) {
    return 'Journal de $n min';
  }

  @override
  String get reportDelete => 'Supprimer';

  @override
  String get reportDeleteTitle => 'Supprimer le signalement ?';

  @override
  String get reportDeleteText =>
      'Il disparaîtra seulement chez vous, y compris de la discussion avec cette personne.';

  @override
  String get serversOnVps => 'Sur un VPS';

  @override
  String get hostFailed => 'N\'a pas démarré';

  @override
  String hostLineRelay(String domain) {
    return '$domain, par internet';
  }

  @override
  String hostLineLocal(String domain) {
    return '$domain, mon réseau seulement';
  }

  @override
  String hostPortTaken(String port) {
    return 'Le port $port est occupé par un autre programme. Koksha peut en prendre un libre.';
  }

  @override
  String get hostTakeFreePort => 'Prendre un port libre';

  @override
  String get hostPortHint => 'En choisir un libre';

  @override
  String errorPortTaken(String port) {
    return 'Le port $port est occupé par un autre programme. Saisissez-en un autre ou laissez le champ vide.';
  }

  @override
  String get hostDelete => 'Supprimer';

  @override
  String get hostDeleteTitle => 'Supprimer le serveur ?';

  @override
  String hostDeleteText(String name) {
    return '« $name » et tout ce qu\'il contient (comptes, messages et fichiers) seront supprimés de cet ordinateur. C\'est irréversible.';
  }

  @override
  String extSwitchOn(String name) {
    return '$name : actif';
  }

  @override
  String extSwitchPaused(String name) {
    return '$name : en pause';
  }

  @override
  String get extWorks => 'Actif';

  @override
  String get extPaused => 'En pause';

  @override
  String get extSwitchMore => 'Plus d\'extensions';

  @override
  String get extShowSwitch => 'Afficher l\'interrupteur en haut';

  @override
  String get extShowSwitchPhone =>
      'Afficher l\'interrupteur dans le menu latéral';

  @override
  String get extShowSwitchHint => 'Il met l\'extension en pause et la relance.';

  @override
  String get rackOrder => 'Ordre du traitement';

  @override
  String get rackOrderReset => 'Rétablir l\'ordre';

  @override
  String get rackOrderNote =>
      'Les modules avec des points à gauche peuvent être déplacés. La réparation de la saturation est toujours la première, le limiteur toujours le dernier.';

  @override
  String get rackMove => 'Faites glisser pour changer l\'ordre';

  @override
  String get rackOwn =>
      'Seul votre réglage fonctionne. Désactivez 🎚️ en haut et le traitement habituel revient. Votre réglage est conservé.';

  @override
  String get rackCleaning => 'Nettoyage et volume';

  @override
  String get rackCleaningNote => 'Bruit, clics et volume de la voix.';

  @override
  String get rackNetwork => 'Réseau de neurones';

  @override
  String get rackWayFresh => 'Nouveau';

  @override
  String get rackWayFormer => 'Ancien';

  @override
  String get rackClean => 'Intensité';

  @override
  String get rackEven => 'Régularité';

  @override
  String get rackTwoNoises =>
      'Deux réducteurs de bruit sont actifs : le réseau de neurones et celui par échantillon. La voix peut sembler étouffée.';

  @override
  String get rackClicksNeedNetwork =>
      'La nouvelle méthode a besoin du réseau de neurones. Sans lui, seule l’ancienne fonctionne.';

  @override
  String get rackExport => 'Enregistrer dans un fichier';

  @override
  String get rackImport => 'Charger depuis un fichier';

  @override
  String rackImported(String name) {
    return 'Préréglage « $name » chargé';
  }

  @override
  String get rackImportBroken =>
      'Ce n\'est pas un préréglage de micro de Koksha';

  @override
  String get rackIsThere =>
      'Les réglages se trouvent dans la section « Voix et micro ».';

  @override
  String get reportMenu => 'Signaler un problème';

  @override
  String get compactMode => 'Mode compact';

  @override
  String get compactExit => 'Agrandir l’application';

  @override
  String get callOpen => 'Ouvrir l’appel';

  @override
  String get clipToCorner => 'Dans le coin';

  @override
  String get clipBack => 'Revenir à la discussion';

  @override
  String get clipInCorner => 'Lecture dans le coin';

  @override
  String get voiceStop => 'Arrêter et écouter';

  @override
  String get voiceDelete => 'Supprimer l’enregistrement';

  @override
  String get personTileCommon => 'Groupes en commun';

  @override
  String get personTileCommonShort => 'En commun';

  @override
  String get personTileSound => 'Son';

  @override
  String get personNoteMine => 'Ma note';

  @override
  String personCommonWith(String name) {
    return 'En commun avec $name';
  }

  @override
  String get searchScope => 'Où et de qui chercher';

  @override
  String get searchWhere => 'Où';

  @override
  String get searchWho => 'De qui';

  @override
  String get searchInAll => 'Partout';

  @override
  String get searchInDirect => 'Discussions privées';

  @override
  String get searchInGroups => 'Groupes';

  @override
  String get searchInServers => 'Serveurs';

  @override
  String get searchInList => 'Discussions et serveurs';

  @override
  String get searchPlaceHint => 'Discussion ou serveur';

  @override
  String get searchFromMe => 'Moi';

  @override
  String get reportsAnyState => 'Tous';

  @override
  String get reportsState => 'État';

  @override
  String get reportWaiting => 'En attente';

  @override
  String get reportWorking => 'En cours';

  @override
  String get reportChecking => 'En vérification';

  @override
  String get reportPostponed => 'Reporté';

  @override
  String get reportSolved => 'Résolu';

  @override
  String get mentionedYou => 'On vous a mentionné';

  @override
  String get mentionOnline => 'tous ceux qui sont en ligne';

  @override
  String get mentionHere => 'tous ceux qui ont accès à ce salon';

  @override
  String get mentionEveryone => 'tous les membres';

  @override
  String get settingAway => 'Quand Koksha est réduit';

  @override
  String get awayPopups => 'Notifications surgissantes';

  @override
  String get awayPopupsNote =>
      'Koksha les affiche elle-même dans le coin de l’écran, même si les notifications de Windows sont désactivées';

  @override
  String get awaySystem => 'Notifications de Windows';

  @override
  String get awaySystemNote =>
      'Le système les affiche et les garde dans son centre de notifications';

  @override
  String get awayShow => 'Afficher';

  @override
  String get awayShowNote => 'Notifications du système';

  @override
  String get awayShowPhoneNote => 'Notifications du téléphone';

  @override
  String get awayNone => 'Ne pas afficher';

  @override
  String get awayNoneNote =>
      'Restent le son, le nombre de non lus et le clignotement dans la barre des tâches';

  @override
  String get awayNonePhoneNote => 'Restent le son et le nombre de non lus';

  @override
  String get settingMentions => 'Mentions';

  @override
  String get settingMentionsMe => 'On me mentionne';

  @override
  String get settingMentionsMeDescription =>
      'Notifier même si la discussion est en sourdine.';

  @override
  String get settingMentionsAll => 'À tous : @online, @here, @everyone';

  @override
  String get settingMentionsAllDescription =>
      'Quand tout le monde est appelé à la fois.';

  @override
  String get roomMentionsMe => 'Mentions de moi';

  @override
  String get roomMentionsAll => 'Mentions de tous';

  @override
  String settingHideConnection(String title) {
    return 'Masquer la notification « $title »';
  }

  @override
  String settingHideConnectionDescription(String channel) {
    return 'Les paramètres Android s’ouvriront : désactivez-y « $channel ». Les messages et les appels continueront d’arriver.';
  }

  @override
  String get settingHideConnectionOpen => 'Ouvrir';

  @override
  String get emojiCredit =>
      'Émojis : Noto Emoji de Google, licences OFL 1.1 et CC BY 4.0';

  @override
  String get extPermDrawings =>
      'Montrer les dessins de votre diffusion à d\'autres programmes de cet ordinateur';

  @override
  String get obsOff =>
      'L\'extension est désactivée, le lien ne fonctionne pas.';

  @override
  String get obsLink => 'Lien pour OBS';

  @override
  String get obsCopy => 'Copier';

  @override
  String get obsCopied => 'Copié';

  @override
  String get obsChange => 'Changer le lien';

  @override
  String get obsLinkHint =>
      'Le lien ne fonctionne que sur cet ordinateur et ne change pas tout seul. Changez-le si des spectateurs l\'ont vu par accident.';

  @override
  String get obsBusy =>
      'Un autre programme occupe l\'adresse de ce lien. Changez le lien et collez le nouveau dans OBS.';

  @override
  String get obsHow => 'Comment connecter';

  @override
  String get obsStep1 => 'Dans OBS, ajoutez une source « Navigateur ».';

  @override
  String get obsStep2 =>
      'Collez le lien et choisissez la même taille que la diffusion.';

  @override
  String get obsStep3 => 'Placez la source au-dessus de la capture d\'écran.';

  @override
  String get obsConnected => 'OBS est connecté';

  @override
  String get obsWaiting => 'OBS n\'est pas encore connecté';
}
