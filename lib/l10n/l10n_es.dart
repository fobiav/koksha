// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'l10n.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class L10nEs extends L10n {
  L10nEs([String locale = 'es']) : super(locale);

  @override
  String get appName => 'Koksha';

  @override
  String get navChats => 'Chats';

  @override
  String get navContacts => 'Contactos';

  @override
  String get navSettings => 'Ajustes';

  @override
  String get navShowcase => 'Muestrario de componentes';

  @override
  String get fieldShowPassword => 'Mostrar u ocultar la contraseña';

  @override
  String get fieldClear => 'Borrar';

  @override
  String get back => 'Atrás';

  @override
  String get close => 'Cerrar';

  @override
  String get chatsTitle => 'Chats';

  @override
  String get chatsEmpty =>
      'Todavía no hay chats. Busca a alguien en Contactos y escríbele, o crea un grupo.';

  @override
  String get chatPick => 'Elige un chat a la izquierda';

  @override
  String get chatSaved => 'Guardados';

  @override
  String get chatSavedHint => 'Notas y archivos para ti';

  @override
  String get chatUntitled => 'Sin nombre';

  @override
  String get chatEmpty => 'No hay mensajes';

  @override
  String get linkOffline =>
      'Sin conexión con el servidor. Los mensajes se enviarán cuando vuelva';

  @override
  String get linkConnecting => 'Conectando…';

  @override
  String get timelineEmpty =>
      'Todavía no hay mensajes. Todo lo que escribes se cifra en este dispositivo.';

  @override
  String get timelineError => 'No se pudieron cargar los mensajes';

  @override
  String membersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count miembros',
      one: '$count miembro',
    );
    return '$_temp0';
  }

  @override
  String get typingDm => 'escribiendo…';

  @override
  String typingOne(String name) {
    return '$name está escribiendo…';
  }

  @override
  String typingMany(int count) {
    return '$count personas están escribiendo…';
  }

  @override
  String get msgWaiting => 'Esperando la clave de descifrado…';

  @override
  String get msgUndecryptable => 'No se pudo descifrar el mensaje';

  @override
  String get msgRedacted => 'Mensaje eliminado';

  @override
  String get msgMemberChange => 'Cambiaron los miembros';

  @override
  String get msgRoomRenamed => 'Se cambió el nombre del grupo';

  @override
  String get msgUnsupported => 'Evento no compatible';

  @override
  String get msgFile => 'Archivo';

  @override
  String get msgEdited => 'editado';

  @override
  String get msgFailed => 'no enviado';

  @override
  String get roomPin => 'Fijar';

  @override
  String get roomUnpin => 'Desfijar';

  @override
  String get roomMute => 'Silenciar';

  @override
  String get roomMuteHour => 'Durante una hora';

  @override
  String get roomMute8h => 'Durante 8 horas';

  @override
  String get roomMuteDay => 'Durante un día';

  @override
  String get roomMuteForever => 'Para siempre';

  @override
  String get roomUnmute => 'Activar notificaciones';

  @override
  String get roomMarkUnread => 'Marcar como no leído';

  @override
  String get roomMarkRead => 'Marcar como leído';

  @override
  String get personAliasNote => 'Apodo y nota';

  @override
  String get personAlias => 'Apodo (solo lo ves tú)';

  @override
  String get personNote => 'Nota (solo la ves tú)';

  @override
  String get msgReply => 'Responder';

  @override
  String get msgReplyQuote => 'Responder con cita';

  @override
  String get msgForward => 'Reenviar';

  @override
  String get msgSelect => 'Seleccionar';

  @override
  String msgForwardedFrom(String name) {
    return 'Reenviado de $name';
  }

  @override
  String get msgForwardTitle => 'Reenviar a…';

  @override
  String get msgForwarded => 'Reenviado';

  @override
  String msgSelectedCount(int count) {
    return 'Seleccionados: $count';
  }

  @override
  String get msgDeleteSelected => '¿Eliminar los mensajes seleccionados?';

  @override
  String get msgCopied => 'Copiado';

  @override
  String get fmtBold => 'Negrita';

  @override
  String get fmtItalic => 'Cursiva';

  @override
  String get fmtUnderline => 'Subrayado';

  @override
  String get fmtStrike => 'Tachado';

  @override
  String get fmtCode => 'Código';

  @override
  String get fmtSpoiler => 'Spoiler';

  @override
  String get msgEdit => 'Editar';

  @override
  String get msgCopy => 'Copiar';

  @override
  String get msgCopySelected => 'Copiar lo seleccionado';

  @override
  String get msgDelete => 'Eliminar';

  @override
  String get msgDeleteForMe => 'Eliminar para mí';

  @override
  String get msgDeleteForAll => 'Eliminar para todos';

  @override
  String get msgRetry => 'Enviar de nuevo';

  @override
  String get msgDiscard => 'Eliminar borrador';

  @override
  String memberJoined(String name) {
    return '$name se unió al grupo';
  }

  @override
  String memberInvited(String name) {
    return '$name recibió una invitación';
  }

  @override
  String memberLeft(String name) {
    return '$name salió del grupo';
  }

  @override
  String memberKicked(String name) {
    return '$name fue eliminado del grupo';
  }

  @override
  String roomRenamedTo(String who, String name) {
    return '$who cambió el nombre del grupo a «$name»';
  }

  @override
  String get composerHint => 'Mensaje';

  @override
  String get composerSend => 'Enviar';

  @override
  String get composerAttach => 'Adjuntar un archivo';

  @override
  String get composerEditing => 'Editando el mensaje';

  @override
  String composerReplyTo(String name, String text) {
    return 'Respuesta a $name: $text';
  }

  @override
  String get fileSave => 'Guardar';

  @override
  String fileSaved(String path) {
    return 'Guardado: $path';
  }

  @override
  String get fileUnavailable => 'Archivo no disponible';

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
  String get groupNew => 'Grupo nuevo';

  @override
  String get groupName => 'Nombre';

  @override
  String get groupPick => 'A quién añadir:';

  @override
  String get groupNoContacts =>
      'Todavía no hay contactos. Puedes añadir miembros más tarde.';

  @override
  String get groupCreate => 'Crear';

  @override
  String get groupCantAdd => 'Solo puedes añadir a personas de tus contactos';

  @override
  String get groupLeave => 'Salir del grupo';

  @override
  String get membersTitle => 'Miembros';

  @override
  String get membersAdd => 'Añadir';

  @override
  String membersYou(String name) {
    return '$name (tú)';
  }

  @override
  String get roleOwner => 'propietario';

  @override
  String get roleAdmin => 'admin';

  @override
  String get contactsTitle => 'Contactos';

  @override
  String get contactsSearchHint => 'Nombre o nombre@servidor';

  @override
  String get contactsNotFound => 'No se encontró a nadie';

  @override
  String get contactsAdd => 'Añadir contacto';

  @override
  String get contactsWrite => 'Escribir';

  @override
  String get contactsRequestSent => 'Solicitud enviada';

  @override
  String get contactsIncoming => 'Quieren añadirte';

  @override
  String get contactsAccept => 'Aceptar';

  @override
  String get contactsDecline => 'Rechazar';

  @override
  String get contactsList => 'Contactos';

  @override
  String get contactsEmpty =>
      'Aquí no hay nadie todavía. Busca a alguien por nombre o dirección y envíale una solicitud.';

  @override
  String get contactsOutgoing => 'Tus solicitudes';

  @override
  String get contactsCancelRequest => 'Retirar';

  @override
  String get contactsBlocked => 'Bloqueados';

  @override
  String get contactsUnblock => 'Desbloquear';

  @override
  String get contactsRemove => 'Quitar de contactos';

  @override
  String get contactsBlock => 'Bloquear';

  @override
  String get contactsMore => 'Más';

  @override
  String get contactsForbidden => 'Esta acción no está disponible';

  @override
  String get contactsNeedAccept => 'Podrás escribir cuando acepte tu solicitud';

  @override
  String get authRegister => 'Registrarse';

  @override
  String get authLogin => 'Entrar';

  @override
  String get authCancel => 'Cancelar';

  @override
  String get authServer => 'Servidor';

  @override
  String get authServerHint => 'example.org';

  @override
  String get authServerOrLinkHint => 'example.org o un enlace de invitación';

  @override
  String get authServerApply => 'Listo';

  @override
  String get authServerSearching => 'Buscando un servidor…';

  @override
  String authServerLine(String domain) {
    return 'Servidor: $domain';
  }

  @override
  String get authServerChange => 'Otro servidor';

  @override
  String get authUsername => 'Nombre';

  @override
  String get authUsernameHint => 'Letras latinas, cifras, punto, _ y -';

  @override
  String authAddressPreview(String address) {
    return 'Tu dirección: $address';
  }

  @override
  String get authInvite => 'Código de invitación';

  @override
  String get authInviteHint => 'Te lo da el propietario del servidor';

  @override
  String get authPassword => 'Contraseña';

  @override
  String get authPasswordWarning =>
      'La contraseña cifra tu clave y nunca sale de este dispositivo. No se puede recuperar, así que recuérdala.';

  @override
  String get authCreate => 'Crear cuenta';

  @override
  String get authNameTaken => 'Este nombre está ocupado';

  @override
  String get authInviteWrong =>
      'El código de invitación es incorrecto o ya se usó';

  @override
  String get authBadInput => 'Comprueba el nombre y la contraseña';

  @override
  String get authLoginField => 'Nombre o dirección';

  @override
  String authLoginHint(String server) {
    return 'nombre o nombre@$server';
  }

  @override
  String get authWrongPassword => 'Nombre o contraseña incorrectos';

  @override
  String get accountsTitle => 'Cuentas';

  @override
  String accountsCurrent(String address) {
    return '$address · actual';
  }

  @override
  String get accountsSwitch => 'Cambiar';

  @override
  String get accountsLogout => 'Cerrar sesión';

  @override
  String get accountsAdd => 'Añadir cuenta';

  @override
  String get errorInvalidUrl => 'Esto no parece la dirección de un servidor';

  @override
  String get errorNetwork =>
      'El servidor no responde. Comprueba la dirección y tu conexión a internet';

  @override
  String get errorNotKoksha => 'En esta dirección no hay un servidor de Koksha';

  @override
  String errorApi(String code) {
    return 'El servidor devolvió un error: $code';
  }

  @override
  String get errorInvalidAddress =>
      'Nombre no válido. Usa letras latinas, cifras, punto, _ y -';

  @override
  String get errorCrypto => 'No se pudo descifrar la clave de la cuenta';

  @override
  String get errorRegistrationClosed =>
      'El registro está cerrado en este servidor';

  @override
  String get errorNoServer =>
      'Ningún servidor responde. Comprueba tu conexión a internet';

  @override
  String get errorIncompatible =>
      'La versión del servidor no es compatible con esta versión de la aplicación';

  @override
  String get errorRateLimited => 'Demasiados intentos. Espera un poco';

  @override
  String get errorUnavailable =>
      'El otro servidor no responde ahora. Inténtalo más tarde';

  @override
  String get errorUnauthorized => 'La sesión ya no es válida, vuelve a entrar';

  @override
  String get errorGone => 'Esta cuenta se mudó a otro servidor';

  @override
  String errorMovedTo(String address) {
    return 'Esta cuenta se mudó. Nueva dirección: $address';
  }

  @override
  String get errorStorage =>
      'No se pudieron abrir los datos de este dispositivo';

  @override
  String get errorIo => 'No se pudo leer o escribir el archivo';

  @override
  String get errorSshAuth =>
      'El VPS rechazó el usuario, la contraseña o la clave. Debe ser root o un usuario con sudo';

  @override
  String get errorHostKeyChanged =>
      'La clave del VPS cambió desde la última vez. Si no has reinstalado el sistema, detente: alguien podría estar suplantándolo';

  @override
  String errorInstall(String details) {
    return 'La instalación se detuvo: $details';
  }

  @override
  String get errorUnknown => 'Error desconocido';

  @override
  String get settingsTitle => 'Ajustes';

  @override
  String get settingsSectionAppearance => 'Apariencia';

  @override
  String get settingTheme => 'Tema';

  @override
  String get settingThemeDescription => 'Colores de toda la aplicación';

  @override
  String get themeDark => 'Oscuro';

  @override
  String get themeGray => 'Gris';

  @override
  String get themeNight => 'Noche';

  @override
  String get themeLight => 'Claro';

  @override
  String get showcaseTitle => 'Muestrario de componentes';

  @override
  String get showcaseIntro =>
      'Todos los elementos de la interfaz en todos los temas. Un elemento nuevo aparece primero aquí.';

  @override
  String get showcaseSample => 'Texto de ejemplo';

  @override
  String get showcasePrimary => 'Principal';

  @override
  String get showcaseSecondary => 'Secundario';

  @override
  String get showcaseDanger => 'Peligro';

  @override
  String get showcaseGhost => 'Transparente';

  @override
  String get showcaseBusy => 'Cargando';

  @override
  String get showcaseDisabled => 'Desactivado';

  @override
  String get showcaseFieldError => 'Texto de error';

  @override
  String get settingsSectionNotifications => 'Notificaciones';

  @override
  String get settingsSectionDesktop => 'Aplicación';

  @override
  String get settingNotifyHide => 'Ocultar en las notificaciones';

  @override
  String get settingNotifyHideDescription =>
      'Lo oculto se convierte en puntos. Para leerlo, pon el ratón sobre la notificación.';

  @override
  String get settingNotifyHideSystem =>
      'El sistema muestra las notificaciones sin lo oculto: «Nuevo mensaje» en lugar del texto y Koksha en lugar del nombre.';

  @override
  String get notifyHideNothing => 'Nada';

  @override
  String get notifyHideText => 'Mensaje';

  @override
  String get notifyHideAll => 'Todo';

  @override
  String get settingNotifyHideFromViewers => 'Ocultar a los espectadores';

  @override
  String get settingNotifyHideFromViewersDescription =>
      'Tú lees las notificaciones como siempre y los espectadores solo ven puntos.';

  @override
  String get settingNotifyHideFromViewersSystem =>
      'Mientras compartes la pantalla, las notificaciones solo dicen «Nuevo mensaje».';

  @override
  String get notificationPicture => 'Foto';

  @override
  String get settingCloseToTray => 'Cerrar a la bandeja';

  @override
  String get settingCloseToTrayDescription =>
      'El botón de cerrar oculta la ventana y la aplicación sigue en la bandeja';

  @override
  String get settingAutostart => 'Iniciar con el sistema';

  @override
  String get settingAutostartDescription =>
      'La aplicación se inicia oculta en la bandeja';

  @override
  String get settingScreenAwake => 'No apagar la pantalla durante una llamada';

  @override
  String get settingScreenAwakeDescription =>
      'El ordenador y el teléfono no entran en reposo mientras estás en una llamada.';

  @override
  String get profileTitle => 'Perfil';

  @override
  String get profileSave => 'Guardar';

  @override
  String get profileDiscoverable => 'Permitir que me encuentren por mi nombre';

  @override
  String get profileDiscoverableDescription =>
      'Las personas de este y otros servidores te encontrarán en la búsqueda. Tu dirección completa siempre funciona';

  @override
  String get notificationNewMessage => 'Mensaje nuevo';

  @override
  String get trayOpen => 'Abrir';

  @override
  String get trayQuit => 'Salir';

  @override
  String get notificationChannel => 'Mensajes';

  @override
  String get callStart => 'Llamar';

  @override
  String get callJoin => 'Unirse a la llamada';

  @override
  String get callIncoming => 'Llamada entrante';

  @override
  String callIncomingGroup(String name) {
    return 'Llama $name';
  }

  @override
  String get callAccept => 'Contestar';

  @override
  String get callDecline => 'Rechazar';

  @override
  String get callHangUp => 'Colgar';

  @override
  String get callMicOn => 'Activar el micrófono';

  @override
  String get callMicOff => 'Desactivar el micrófono';

  @override
  String get callCameraOn => 'Activar la cámara';

  @override
  String get callCameraOff => 'Desactivar la cámara';

  @override
  String get callConnecting => 'Conectando…';

  @override
  String get callWaitingKey => 'Obteniendo la clave de cifrado…';

  @override
  String get callWaiting => 'Esperando respuesta';

  @override
  String get callEncrypted => 'La llamada está cifrada';

  @override
  String get callYou => 'Tú';

  @override
  String callDeclinedBy(String name) {
    return '$name no puede contestar';
  }

  @override
  String get settingsSectionCalls => 'Voz y micrófono';

  @override
  String get settingsSectionSounds => 'Sonidos';

  @override
  String get soundThemeTitle => 'Tema de sonido';

  @override
  String get soundThemeHint =>
      'El tema cambia todos los sonidos salvo tus propios archivos. Abajo puedes elegir cada uno por separado.';

  @override
  String get soundThemeCalm => 'Tranquilo';

  @override
  String get soundThemeNewYear => 'Año Nuevo';

  @override
  String get soundThemeAlien => 'Alienígena';

  @override
  String get soundThemeRetro => '8 bits';

  @override
  String get soundThemeDrops => 'Gotas y pájaros';

  @override
  String get soundThemePiano => 'Piano';

  @override
  String get soundVolume => 'Volumen de los sonidos de la app';

  @override
  String get soundMessage => 'Mensaje nuevo';

  @override
  String get soundRing => 'Llamada entrante';

  @override
  String get soundRingback => 'Esperando respuesta';

  @override
  String get soundJoin => 'Alguien entró en la llamada';

  @override
  String get soundLeave => 'Alguien salió de la llamada';

  @override
  String get soundStreamStart => 'Alguien empezó una transmisión';

  @override
  String get soundStreamStop => 'Terminó una transmisión';

  @override
  String get soundViewerJoin => 'Alguien entró en una transmisión';

  @override
  String get soundViewerLeave => 'Alguien salió de una transmisión';

  @override
  String get soundSwitchOn => 'Micrófono o sonido activado';

  @override
  String get soundSwitchOff => 'Micrófono o sonido desactivado';

  @override
  String get soundUpdate => 'Actualización lista';

  @override
  String get soundAsTheme => 'Como en el tema';

  @override
  String get soundNone => 'Sin sonido';

  @override
  String get soundPickFile => 'Elegir un archivo…';

  @override
  String get soundListen => 'Escuchar';

  @override
  String get soundTooLarge =>
      'El archivo es demasiado grande, el máximo es 10 MB';

  @override
  String get settingNoiseSuppression => 'Supresión de ruido';

  @override
  String get settingMicDenoise => 'Eliminar el ruido grabado';

  @override
  String get settingMicDenoiseDescription =>
      'Graba una vez el ruido constante de la habitación (un ventilador, un zumbido) y se eliminará de la voz. No usa la red neuronal y apenas carga el ordenador.';

  @override
  String get micNoiseRecord => 'Grabar ruido';

  @override
  String get micNoiseRecordAgain => 'Grabar ruido de nuevo';

  @override
  String get micNoiseRecording => 'Grabando, guarda silencio 4 segundos…';

  @override
  String get micNoiseFailed =>
      'No se oyó nada. Comprueba que has elegido el micrófono correcto e inténtalo de nuevo.';

  @override
  String get micNoiseReady =>
      'El ruido de este micrófono está grabado. Grábalo de nuevo si cambia el ruido o el volumen del micrófono.';

  @override
  String get micNoiseMissing =>
      'Aún no hay ruido grabado para este micrófono. Pulsa el botón y guarda silencio 4 segundos.';

  @override
  String get micCalTitle => 'Calibración del micrófono';

  @override
  String get micCalOpen => 'Calibrar el micrófono';

  @override
  String get micCalNote =>
      'Graba el ruido de la habitación y ajusta el volumen a tu voz normal, tu susurro y tu grito.';

  @override
  String micCalResult(String name, String level, String gain) {
    return '$name: $level, ganancia automática $gain';
  }

  @override
  String micCalResultOff(String name, String level) {
    return '$name: $level';
  }

  @override
  String get micCalInCall => 'No disponible durante una llamada.';

  @override
  String get micCalIntro =>
      'La aplicación aprenderá cómo suena tu micrófono: grabará el ruido de la habitación y luego leerás un texto corto con tu voz normal, en susurros y gritando. Tarda alrededor de un minuto. Puedes repetirlo cuando quieras en «Voz y micrófono».';

  @override
  String get micCalStart => 'Empezar';

  @override
  String get micCalLater => 'Ahora no';

  @override
  String micCalStep(int step, int total) {
    return 'Paso $step de $total';
  }

  @override
  String get micCalQuiet => 'Silencio';

  @override
  String get micCalQuietText =>
      'Guarda silencio durante 4 segundos: se grabará el ruido de la habitación. Después puedes quitarlo de tu voz en los ajustes del micrófono.';

  @override
  String get micCalNormal => 'Voz normal';

  @override
  String get micCalNormalText =>
      'Pulsa «Grabar» y lee el texto como sueles hablar con tus amigos.';

  @override
  String get micCalReadNormal =>
      'Aquella mañana la ciudad estaba tranquila. Las tiendas acababan de abrir y por la calle llegaba el olor a pan recién hecho. Tomé mi café, me senté junto a la ventana y pensé que un buen día empieza con una buena charla.';

  @override
  String get micCalWhisper => 'Susurro';

  @override
  String get micCalWhisperText =>
      'Ahora lee esto en susurros, como si alguien durmiera cerca.';

  @override
  String get micCalReadWhisper =>
      'Silencio, por favor, los niños ya duermen. Hablemos bajito y apaguemos la luz del pasillo.';

  @override
  String get micCalShout => 'Grito';

  @override
  String get micCalShoutText => 'Di esto en voz alta, como en plena partida.';

  @override
  String get micCalReadShout =>
      '¡Ven aquí, rápido! ¡Hemos ganado! ¡No me lo creo, hemos ganado de verdad!';

  @override
  String get micCalDone => 'Listo';

  @override
  String get micCalDoneText =>
      'El micrófono está ajustado y la ganancia automática, activada. Escúchate, mejor con auriculares.';

  @override
  String get micCalFinish => 'Terminar';

  @override
  String get micCalSkip => 'Omitir paso';

  @override
  String get micCalRecord => 'Grabar';

  @override
  String get micCalAgain => 'Intentar de nuevo';

  @override
  String get micCalListening => 'Escuchando…';

  @override
  String get micCalNothing =>
      'No se oyó ninguna voz. Habla más cerca del micrófono o comprueba que has elegido el correcto.';

  @override
  String get micCalTooLoud =>
      'Fue casi tan fuerte como tu voz normal. Intenta susurrar más bajo.';

  @override
  String get micCalTooQuiet =>
      'Fue casi tan bajo como tu voz normal. Inténtalo más fuerte.';

  @override
  String get settingEchoCancellation => 'Cancelación de eco';

  @override
  String get settingEchoCancellationDescription =>
      'Necesaria cuando los demás suenan por los altavoces';

  @override
  String get settingEchoCancellationPhone =>
      'Hace falta si a los demás se les oye por el altavoz';

  @override
  String get settingHighPass => 'Supresión de graves';

  @override
  String get settingHighPassDescription =>
      'Elimina zumbidos graves y golpes en la mesa';

  @override
  String get callScreenShare => 'Compartir pantalla';

  @override
  String get callScreenStop => 'Dejar de compartir';

  @override
  String get callScreenPick => 'Qué compartir';

  @override
  String get callScreenScreens => 'Pantallas';

  @override
  String get callScreenWindows => 'Ventanas';

  @override
  String get callScreenNone => 'No hay nada que compartir';

  @override
  String get callScreenMinimized => 'Minimizada';

  @override
  String get callScreenWillOpen =>
      'La ventana se abrirá cuando empiece la transmisión.';

  @override
  String get callScreenStart => 'Compartir';

  @override
  String get commonCancel => 'Cancelar';

  @override
  String callScreenOf(String name) {
    return 'Transmisión ($name)';
  }

  @override
  String get callViewers => 'Están viendo';

  @override
  String zoomReset(int percent) {
    return '$percent % · Restablecer';
  }

  @override
  String get navServers => 'Alojar Koksha';

  @override
  String get authOwnServer => 'Instalar tu propio servidor';

  @override
  String get serversTitle => 'Servidor propio';

  @override
  String get serversIntro =>
      'Tu propio servidor funciona en cualquier VPS con Debian o Ubuntu. Necesitas su dirección, el usuario y una contraseña o clave SSH. La contraseña y la clave nunca se guardan: la aplicación las pide de nuevo antes de actualizar o hacer una copia.';

  @override
  String get serversInstall => 'Instalar en tu servidor';

  @override
  String get serversRegister => 'Registrarse en él';

  @override
  String get serversUpdate => 'Actualizar';

  @override
  String get serversStatus => 'Comprobar';

  @override
  String get serversBackup => 'Hacer copia';

  @override
  String get serversCopyInvite => 'Copiar código';

  @override
  String get serversInviteCopied => 'Código copiado';

  @override
  String get serversRemove => 'Quitar de la lista';

  @override
  String get serversRemoveText =>
      'El servidor sigue funcionando en el VPS, la aplicación simplemente lo olvida.';

  @override
  String get serversMore => 'Más';

  @override
  String get serversHost => 'Dirección del VPS';

  @override
  String get serversHostHint => 'IP o dominio';

  @override
  String get serversPort => 'Puerto SSH';

  @override
  String get serversUser => 'Usuario';

  @override
  String get serversAuthPassword => 'Contraseña';

  @override
  String get serversAuthKey => 'Clave SSH';

  @override
  String get serversPassword => 'Contraseña';

  @override
  String get serversSecretHelper =>
      'No se guarda, solo hace falta para esta tarea';

  @override
  String get serversKey => 'Clave privada';

  @override
  String get serversKeyHint =>
      'Contenido del archivo de la clave, por ejemplo id_ed25519';

  @override
  String get serversKeyPick => 'Cargar desde un archivo';

  @override
  String get serversKeyPassphrase => 'Contraseña de la clave, si tiene';

  @override
  String get serversNeedHost => 'Escribe la dirección del VPS';

  @override
  String get serversNeedUser => 'Escribe el usuario';

  @override
  String get serversNeedPassword => 'Escribe la contraseña';

  @override
  String get serversNeedKey => 'Pega la clave';

  @override
  String get serversNeedDomain => 'Escribe el dominio';

  @override
  String get serversBadPort => 'El puerto es un número de 1 a 65535';

  @override
  String get serversContinue => 'Continuar';

  @override
  String get serversNext => 'Siguiente';

  @override
  String get serversBack => 'Atrás';

  @override
  String get serversClose => 'Cerrar';

  @override
  String get serversHide => 'Ocultar';

  @override
  String get serversHideHint =>
      'La instalación continúa, puedes seguirla en «Servidor propio».';

  @override
  String get serversConfirmKeyTitle => 'Comprueba la clave del servidor';

  @override
  String get serversConfirmKeyText =>
      'Esta es la huella de la clave del VPS. Puedes compararla en el panel del hosting o ejecutando ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub en el VPS. La aplicación la recordará y te avisará si cambia.';

  @override
  String get serversConfirmKey => 'La clave es correcta';

  @override
  String get serversDetailSimple => 'Simple';

  @override
  String get serversDetailAdvanced => 'Avanzado';

  @override
  String get serversDomain => 'Dominio';

  @override
  String get serversDomainHelper =>
      'Para una dirección IP se usa un dominio gratuito de sslip.io. Tu propio dominio debe apuntar a este VPS.';

  @override
  String get serversAutoUpdate => 'Actualizaciones automáticas';

  @override
  String get serversAutoUpdateDescription =>
      'Busca una versión nueva cada noche y vuelve a la anterior si no arranca';

  @override
  String get serversVoice => 'Llamadas';

  @override
  String get serversVoiceDescription =>
      'Instala LiveKit para voz y vídeo en el mismo dominio';

  @override
  String get serversGeneral => 'Instalación';

  @override
  String get serversName => 'Nombre del servidor';

  @override
  String get serversRegistration => 'Registro';

  @override
  String get serversRegInvite => 'Con código';

  @override
  String get serversRegOpen => 'Abierto';

  @override
  String get serversRegClosed => 'Cerrado';

  @override
  String get serversRunMode => 'Cómo ejecutarlo';

  @override
  String get serversRunDocker => 'Docker';

  @override
  String get serversRunSystemd => 'Sin Docker';

  @override
  String get serversCaddy => 'Servidor web propio con HTTPS';

  @override
  String get serversCaddyDescription =>
      'Caddy con un certificado de Let\'s Encrypt. Desactívalo si el VPS ya tiene un servidor web: entonces el servidor escuchará en el puerto de abajo.';

  @override
  String get serversAppPort => 'Puerto del servidor';

  @override
  String get serversMemLimit => 'Límite de memoria';

  @override
  String get serversImage => 'Imagen Docker propia';

  @override
  String get serversBinaryUrl => 'Enlace al programa del servidor';

  @override
  String get serversBinaryUrlHelper =>
      'El archivo koksha-server para Linux. Vacío: la última versión';

  @override
  String get serversSettings => 'Ajustes del servidor';

  @override
  String get serversSettingsHelper =>
      'Un campo vacío significa el valor predeterminado.';

  @override
  String get serversStart => 'Instalar';

  @override
  String get serversRunning => 'Ya hay una tarea en marcha en el servidor';

  @override
  String get serversStepCheck => 'Comprobando el VPS';

  @override
  String get serversStepDeps => 'Instalando Docker y dependencias';

  @override
  String get serversStepFiles => 'Ajustes y archivos';

  @override
  String get serversStepBinary => 'Descargando el servidor';

  @override
  String get serversStepStart => 'Iniciando';

  @override
  String get serversStepWait => 'Esperando a que responda el servidor';

  @override
  String get serversStepBackup => 'Copia de seguridad';

  @override
  String get serversStepDone => 'Listo';

  @override
  String get serversJobInstall => 'Instalación';

  @override
  String get serversJobUpdate => 'Actualización';

  @override
  String get serversJobStatus => 'Comprobación';

  @override
  String get serversJobBackup => 'Copia de seguridad';

  @override
  String get serversJobFailed => 'La tarea se detuvo';

  @override
  String get serversCallsOn => 'Las llamadas están activadas';

  @override
  String get serversCallsOff => 'Las llamadas están desactivadas';

  @override
  String get serversLogShow => 'Mostrar registro';

  @override
  String get serversLogHide => 'Ocultar registro';

  @override
  String serversLoginTitle(String target) {
    return 'Entrar en $target';
  }

  @override
  String serversRemoveTitle(String domain) {
    return '¿Quitar $domain?';
  }

  @override
  String serversInstalled(String url) {
    return 'El servidor funciona: $url';
  }

  @override
  String serversInvite(String code) {
    return 'Código para la primera cuenta: $code';
  }

  @override
  String serversBackupSaved(String path) {
    return 'Copia guardada: $path';
  }

  @override
  String serversLine(String url, String login) {
    return '$url · usuario $login';
  }

  @override
  String get authBack => 'Atrás';

  @override
  String get authForgot => '¿Olvidaste la contraseña?';

  @override
  String get authRestore =>
      '¿Tu servidor desapareció? Restaura en el de respaldo';

  @override
  String get authNewPassword => 'Contraseña nueva';

  @override
  String get recoverTitle => 'Contraseña nueva con la frase';

  @override
  String get recoverHelp =>
      'Escribe la dirección de la cuenta y la frase de recuperación de 12 palabras. Se cerrará la sesión en los demás dispositivos.';

  @override
  String get recoverSubmit => 'Cambiar contraseña y entrar';

  @override
  String get recoverWrongPhrase => 'La frase no corresponde a esta cuenta';

  @override
  String get restoreTitle => 'Restaurar en el servidor de respaldo';

  @override
  String get restoreHelp =>
      'Si tu servidor dejó de funcionar, puedes recuperar la cuenta en el de respaldo. Tus contactos recibirán la nueva dirección.';

  @override
  String get restoreServer => 'Servidor de respaldo';

  @override
  String get restoreOldAddress => 'Dirección anterior';

  @override
  String get restoreOldAddressHint => 'nombre@servidor.antiguo';

  @override
  String get restoreByPassword => 'Contraseña antigua';

  @override
  String get restoreByPhrase => 'Frase';

  @override
  String get restoreOldPassword => 'Contraseña de la cuenta antigua';

  @override
  String get restoreNameHelp =>
      'Nombre en el servidor de respaldo, puede ser el mismo';

  @override
  String get restoreSubmit => 'Restaurar';

  @override
  String get restoreWrongSecret => 'La contraseña o la frase no son correctas';

  @override
  String get restoreNoCopy => 'Este servidor no tiene una copia de esa cuenta';

  @override
  String get securityTitle => 'Seguridad';

  @override
  String get securityContinue => 'Continuar';

  @override
  String get securityWrongPassword => 'Contraseña incorrecta';

  @override
  String get recoveryTitle => 'Frase de recuperación';

  @override
  String get recoveryOn =>
      'Activada: con ella puedes poner una contraseña nueva';

  @override
  String get recoveryOff =>
      'Desactivada: sin la contraseña la cuenta se pierde';

  @override
  String get recoveryEnable => 'Activar';

  @override
  String get recoveryReplace => 'Frase nueva';

  @override
  String get recoveryDisable => 'Desactivar';

  @override
  String get recoveryEnableNote =>
      'Para una frase nueva hace falta tu contraseña actual. La frase anterior, si la había, dejará de funcionar.';

  @override
  String get recoveryDisableNote =>
      'Sin la frase no se puede recuperar una contraseña olvidada.';

  @override
  String get recoveryDisabled => 'Frase de recuperación desactivada';

  @override
  String get recoveryPhrase => 'Frase de recuperación';

  @override
  String get recoveryPhraseHint => '12 palabras separadas por espacios';

  @override
  String get recoveryPhraseOnce =>
      'Apunta estas palabras y guárdalas lejos del dispositivo. No existen en ningún otro lugar y no se pueden volver a mostrar.';

  @override
  String get recoveryCopy => 'Copiar';

  @override
  String get recoveryCopied => 'Frase copiada';

  @override
  String get recoverySaved => 'Ya la apunté';

  @override
  String get backupServerTitle => 'Servidor de respaldo';

  @override
  String get backupServerNone => 'Sin elegir, no se guarda ninguna copia';

  @override
  String backupServerSynced(String server, String time) {
    return '$server, copia del $time';
  }

  @override
  String backupServerPending(String server) {
    return '$server, la copia aún no ha llegado';
  }

  @override
  String get backupServerChoose => 'Elegir';

  @override
  String get backupServerChange => 'Cambiar';

  @override
  String get backupServerHelp =>
      'El servidor de respaldo guarda una copia cifrada de tu cuenta. Si tu servidor desaparece, puedes restaurarla con tu contraseña o frase.';

  @override
  String get backupServerRemove => 'Dejar de usar';

  @override
  String get backupServerRemoved => 'Servidor de respaldo quitado';

  @override
  String backupServerSet(String server) {
    return 'Copia enviada a $server';
  }

  @override
  String get backupServerRefused => 'Este servidor no acepta copias';

  @override
  String get moveTitle => 'Mudarse a otro servidor';

  @override
  String get moveDescription =>
      'Nueva dirección; los contactos y grupos se van contigo';

  @override
  String get moveOpen => 'Mudarse';

  @override
  String get moveHelp =>
      'La cuenta aparecerá en el nuevo servidor con la misma clave. El servidor anterior y tus contactos recibirán un registro firmado de la mudanza, y los chats de grupo seguirán desde la nueva dirección.';

  @override
  String get moveServer => 'Servidor nuevo';

  @override
  String get moveInviteHint => 'Si el servidor lo pide';

  @override
  String get movePasswordHelp =>
      'Tu contraseña actual, será la misma en el nuevo servidor';

  @override
  String get moveSubmit => 'Mudarse';

  @override
  String moveDone(String address) {
    return 'Listo, tu nueva dirección: $address';
  }

  @override
  String moveDoneOldOffline(String address) {
    return 'Listo, tu nueva dirección: $address. El servidor anterior no respondió, el nuevo avisó a tus contactos';
  }

  @override
  String errorHost(String reason) {
    return 'El servidor no se inició: $reason';
  }

  @override
  String get hostTitle => 'En este equipo';

  @override
  String get hostIntro =>
      'El servidor funciona mientras la aplicación está abierta. Puede haber varios.';

  @override
  String get hostCreate => 'Ejecutar en local';

  @override
  String get hostCreateHelp =>
      'La dirección del servidor se elige una sola vez: de ella dependen las direcciones de las personas (nombre@dirección).';

  @override
  String get hostName => 'Nombre';

  @override
  String get hostNameHint => 'Por ejemplo, Casa';

  @override
  String get hostDomainField => 'Dirección del servidor';

  @override
  String get hostPort => 'Puerto';

  @override
  String get hostCreateSubmit => 'Ejecutar';

  @override
  String get hostBadDomain =>
      'La dirección lleva letras latinas y cifras con un punto, por ejemplo home.lan';

  @override
  String get hostBadPort => 'El puerto es un número de 1024 a 65535';

  @override
  String get hostRunning => 'En marcha';

  @override
  String get hostStopped => 'Detenido';

  @override
  String get hostStart => 'Iniciar';

  @override
  String get hostStop => 'Detener';

  @override
  String get hostAccessRelay => 'Por internet';

  @override
  String get hostAccessLocal => 'Solo mi red';

  @override
  String get hostRelayHelp =>
      'El servidor estará disponible desde cualquier lugar a través de un relé, un servidor público de Koksha que pasa las peticiones a tu ordenador. No hace falta IP pública ni dominio. La dirección es del tipo pc-….dominio-del-relé y nunca cambia.';

  @override
  String get hostRelay => 'Relé';

  @override
  String get hostRelayFieldHelp =>
      'Dirección de un servidor público con el relé activado';

  @override
  String hostDirectOn(String url) {
    return 'Acceso directo por el router: $url';
  }

  @override
  String get hostDirectOff =>
      'Sin acceso directo: el router no abrió el puerto 443, todo pasa por el relé.';

  @override
  String get errorNotRelay => 'Este servidor no funciona como relé';

  @override
  String get presenceOnline => 'en línea';

  @override
  String get presenceOnlinePhone => 'en línea desde el móvil';

  @override
  String get presenceIdle => 'durmiendo';

  @override
  String get presenceBusy => 'ocupado';

  @override
  String get presenceDnd => 'no molestar';

  @override
  String presenceLastSeen(String when) {
    return 'última vez $when';
  }

  @override
  String lastSeenYesterday(String time) {
    return 'ayer a las $time';
  }

  @override
  String lastSeenDate(String date, String time) {
    return '$date a las $time';
  }

  @override
  String get statusTitle => 'Estado';

  @override
  String get statusOnline => 'En línea';

  @override
  String get statusBusy => 'Ocupado';

  @override
  String get statusDnd => 'No molestar';

  @override
  String get statusInvisible => 'Invisible';

  @override
  String get statusBusyNote => 'Los demás ven que estás ocupado';

  @override
  String get statusDndNote => 'No recibes notificaciones';

  @override
  String get statusInvisibleNote => 'Los demás te ven desconectado';

  @override
  String statusUntil(String time) {
    return 'Hasta $time';
  }

  @override
  String get statusFor15Minutes => 'Durante 15 minutos';

  @override
  String get statusFor1Hour => 'Durante 1 hora';

  @override
  String get statusFor8Hours => 'Durante 8 horas';

  @override
  String get statusFor24Hours => 'Durante 24 horas';

  @override
  String get statusFor3Days => 'Durante 3 días';

  @override
  String get statusForever => 'Para siempre';

  @override
  String get statusDescription =>
      '«No molestar» desactiva las notificaciones. En modo invisible todos te ven desconectado y las confirmaciones de lectura se ocultan.';

  @override
  String get privacyTitle => 'Privacidad';

  @override
  String get privacyShowOnline => 'Quién ve que estoy en línea';

  @override
  String get privacyShowOnlineDescription =>
      'Y cuándo estuviste por última vez. Las excepciones están en el menú del contacto.';

  @override
  String get privacyShowAll => 'Todos los que conozco';

  @override
  String get privacyShowContacts => 'Contactos';

  @override
  String get privacyShowNobody => 'Nadie';

  @override
  String get privacyReceipts => 'Confirmaciones de lectura';

  @override
  String get privacyReceiptsDescription =>
      'Los demás ven que has leído sus mensajes';

  @override
  String get personShowOnline => 'Mostrar siempre que estoy en línea';

  @override
  String get personHideOnline => 'Quitar de las excepciones de «en línea»';

  @override
  String get msgRead => 'Leído';

  @override
  String get msgDelivered => 'Enviado';

  @override
  String galleryCounter(int n, int total) {
    return '$n de $total';
  }

  @override
  String get fileOpen => 'Abrir';

  @override
  String get audioPlay => 'Reproducir';

  @override
  String get audioPause => 'Pausa';

  @override
  String get playbackPrevious => 'Anterior';

  @override
  String get playbackNext => 'Siguiente';

  @override
  String get playbackSpeed => 'Velocidad';

  @override
  String get playbackVoice => 'Voz';

  @override
  String get playbackOpen => 'Ir al mensaje';

  @override
  String playbackTimes(double times) {
    final intl.NumberFormat timesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String timesString = timesNumberFormat.format(times);

    return '$timesString×';
  }

  @override
  String get attachTitle => 'Enviar archivos';

  @override
  String get attachCaption => 'Pie de foto';

  @override
  String get attachSend => 'Enviar';

  @override
  String get attachRemove => 'Quitar';

  @override
  String get sendSilent => 'Enviar sin sonido';

  @override
  String get sendSchedule => 'Programar…';

  @override
  String get sendDisappearing => 'Mensaje temporal…';

  @override
  String get scheduleInHour => 'Dentro de una hora';

  @override
  String get scheduleTonight => 'Hoy a las 20:00';

  @override
  String get scheduleTomorrow => 'Mañana a las 9:00';

  @override
  String get schedulePick => 'Elegir fecha y hora…';

  @override
  String get scheduleInPast => 'Esa hora ya pasó';

  @override
  String scheduleDone(String when) {
    return 'Se enviará $when';
  }

  @override
  String get scheduledTitle => 'Mensajes programados';

  @override
  String scheduledCount(int count) {
    return 'Programados: $count';
  }

  @override
  String get scheduledCancel => 'Cancelar el envío';

  @override
  String get scheduledUnreadable => 'Mensaje';

  @override
  String scheduleWhen(String date, String time) {
    return '$date a las $time';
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
  String get msgDisappearing => 'Mensaje temporal';

  @override
  String msgDisappearsAfter(String time) {
    return 'Desaparece $time después de leerse';
  }

  @override
  String msgDisappearsIn(String time) {
    return 'Desaparece en $time';
  }

  @override
  String get msgDisappeared => 'El mensaje ha desaparecido';

  @override
  String get msgSilent => 'Sin sonido';

  @override
  String get composerEmoji => 'Emojis y stickers';

  @override
  String get emojiSearch => 'Buscar emoji';

  @override
  String get panelEmoji => 'Emojis';

  @override
  String get panelStickers => 'Stickers';

  @override
  String get stickerNewPack => 'Paquete nuevo';

  @override
  String get stickerPackName => 'Nombre del paquete';

  @override
  String get stickerPickImages => 'Añadir imágenes';

  @override
  String get stickerHint =>
      'PNG, WebP o GIF de hasta 512 KB, hasta 120 por paquete';

  @override
  String get stickerCreate => 'Crear';

  @override
  String get stickerSave => 'Guardar';

  @override
  String get stickerEditPack => 'Editar paquete';

  @override
  String get stickerRemovePack => 'Quitar paquete';

  @override
  String get stickerDeletePack => 'Eliminar por completo';

  @override
  String stickerDeletePackTitle(String name) {
    return '¿Eliminar por completo el paquete «$name»?';
  }

  @override
  String get stickerDeletePackText =>
      'El paquete y sus archivos se borran del servidor. Los stickers ya enviados dejarán de mostrarse en los chats, también a quienes añadieron el paquete.';

  @override
  String get stickerRemove => 'Quitar sticker';

  @override
  String stickerAddPack(String name) {
    return 'Añadir el paquete «$name»';
  }

  @override
  String get stickerImporting => 'Añadiendo stickers';

  @override
  String get stickerImportPaused =>
      'El servidor pide una pausa. Inténtalo más tarde: los stickers ya subidos se conservan';

  @override
  String stickerImported(int done, int total) {
    return '$done de $total';
  }

  @override
  String stickerAdded(String name) {
    return 'Paquete «$name» añadido';
  }

  @override
  String get stickerHave => 'Ya tienes este paquete';

  @override
  String get stickerNoPacks =>
      'Todavía no hay paquetes. Crea el tuyo o añade uno desde un sticker que te envíen.';

  @override
  String stickerCount(int count) {
    return 'Stickers: $count';
  }

  @override
  String get msgSticker => 'Sticker';

  @override
  String get youtubeOpen => 'Abrir en YouTube';

  @override
  String get navSpaces => 'Servidores';

  @override
  String get spacesTitle => 'Servidores';

  @override
  String get spacesEmpty =>
      'Todavía no hay servidores. Crea el tuyo o únete con un enlace de invitación.';

  @override
  String get spaceNew => 'Servidor nuevo';

  @override
  String get spaceNewHint =>
      'Empieza con los canales «general» y «Voice». Invita a tus amigos con un enlace.';

  @override
  String get spaceName => 'Nombre';

  @override
  String get spaceCreate => 'Crear';

  @override
  String get spaceJoin => 'Unirse con invitación';

  @override
  String get spaceJoinLink => 'Enlace de invitación';

  @override
  String get spaceJoinAction => 'Unirse';

  @override
  String spaceJoinAsk(String server) {
    return 'Te invitaron al servidor $server. ¿Unirse?';
  }

  @override
  String get spaceJoinBadLink =>
      'Esto no es una invitación a un servidor con canales';

  @override
  String get spaceJoinBadCode => 'La invitación caducó o es incorrecta';

  @override
  String get spaceInvite => 'Invitar';

  @override
  String get spaceInviteText =>
      'Envía el enlace a tus amigos: con él pueden unirse al servidor aunque no sean tus contactos.';

  @override
  String get spaceInviteCopy => 'Copiar';

  @override
  String get spaceInviteCopied => 'Enlace copiado';

  @override
  String get spaceInviteRenew => 'Enlace nuevo';

  @override
  String get spaceInviteRenewed => 'El enlace anterior ya no funciona';

  @override
  String get spaceRename => 'Cambiar nombre del servidor';

  @override
  String get spaceLeave => 'Salir del servidor';

  @override
  String spaceLeaveAsk(String name) {
    return '¿Salir del servidor «$name»? Solo podrás volver con una nueva invitación.';
  }

  @override
  String get spaceMembers => 'Miembros del servidor';

  @override
  String get spaceAdminOnly => 'Solo puede hacerlo un admin del servidor';

  @override
  String get spacePickChannel => 'Elige un canal';

  @override
  String get channelNew => 'Canal nuevo';

  @override
  String get channelName => 'Nombre del canal';

  @override
  String get channelVoice => 'Canal de voz';

  @override
  String get channelPrivate =>
      'Privado: solo los miembros elegidos y los admins';

  @override
  String get channelUp => 'Subir';

  @override
  String get channelDown => 'Bajar';

  @override
  String get channelRename => 'Cambiar nombre del canal';

  @override
  String get channelSave => 'Guardar';

  @override
  String get channelVoiceHint =>
      'Canal de voz: pulsa el botón de llamada para entrar';

  @override
  String get callWatch => 'Ver';

  @override
  String get callUnwatch => 'Dejar de ver';

  @override
  String get callVolume => 'Volumen';

  @override
  String callVolumePercent(int value) {
    return '$value%';
  }

  @override
  String get callVolumeReset => 'Restablecer';

  @override
  String get callBoard => 'Pizarra';

  @override
  String get callBoardOpen => 'Abrir la pizarra';

  @override
  String get callBoardClose => 'Cerrar la pizarra';

  @override
  String get callDraw => 'Dibujar';

  @override
  String get callDrawStop => 'Dejar de dibujar';

  @override
  String get callDrawUndo => 'Deshacer mi última acción (Ctrl+Z)';

  @override
  String get callDrawClear => 'Borrar todo para todos';

  @override
  String get drawPen => 'Bolígrafo: la línea permanece';

  @override
  String get drawMarker => 'Marcador: línea ancha y translúcida';

  @override
  String get drawLine => 'Línea';

  @override
  String get drawArrow => 'Flecha';

  @override
  String get drawRect => 'Rectángulo';

  @override
  String get drawEllipse => 'Elipse';

  @override
  String get drawEraser =>
      'Goma: borra lo que tocas al arrastrar (lo bloqueado se queda)';

  @override
  String get callRecord => 'Grabar';

  @override
  String get callRecordAsking => 'Preguntando a los participantes…';

  @override
  String callRecordForbidden(String names) {
    return 'No permiten grabar: $names';
  }

  @override
  String get callRecordUnsupported =>
      'La grabación de llamadas por ahora solo funciona en la aplicación para Windows';

  @override
  String get callRecording => 'Grabando';

  @override
  String callRecordingBy(String names) {
    return 'Graban: $names';
  }

  @override
  String callRecordAsk(String name) {
    return '$name quiere grabar la llamada';
  }

  @override
  String callRecordAskVoice(String name) {
    return '$name está grabando una transmisión. ¿Puede incluir tu voz?';
  }

  @override
  String get callRecordAllow => 'Permitir';

  @override
  String get callRecordDeny => 'Prohibir';

  @override
  String get callRecordSaved =>
      'Grabación guardada: Descargas → KokshaDownloads → Recordings';

  @override
  String callRecordStoppedBy(String name) {
    return '$name no permite grabar, así que se detuvo y se guardó';
  }

  @override
  String get callRecordDeclined => 'No todos aceptaron la grabación';

  @override
  String get callRecordFailed => 'No se pudo grabar la llamada';

  @override
  String get privacyNoRec => 'Prohibir grabar llamadas conmigo';

  @override
  String get privacyNoRecDescription =>
      'Mientras estés en una llamada, los demás no podrán grabarla';

  @override
  String get errorRecord => 'Falló la grabación de la llamada';

  @override
  String get callControl => 'Controlar';

  @override
  String get callControlStop => 'Dejar de controlar';

  @override
  String get callControlWaiting => 'Esperando permiso…';

  @override
  String callControlAsk(String name) {
    return '$name quiere controlar tu pantalla';
  }

  @override
  String get callControlAllow => 'Permitir';

  @override
  String get callControlDeny => 'Prohibir';

  @override
  String callControlledBy(String name) {
    return '$name controla tu pantalla';
  }

  @override
  String callControllingHint(String name) {
    return 'Controlas la pantalla: $name';
  }

  @override
  String get callControlRevoke => 'Detener';

  @override
  String callControlDenied(String name) {
    return '$name no permitió el control';
  }

  @override
  String callControlUnsupported(String name) {
    return 'El control no está disponible para $name (por ahora solo en la aplicación para Windows)';
  }

  @override
  String callControlTimeout(String name) {
    return '$name no respondió';
  }

  @override
  String get callControlEnded => 'El control terminó';

  @override
  String get callMini => 'Ventana pequeña encima de todo';

  @override
  String get callMiniExit => 'Restaurar la ventana';

  @override
  String get commonDone => 'Listo';

  @override
  String get themeEditor => 'Editor de temas';

  @override
  String get themeEditorDescription => 'Cada color y esquina por separado';

  @override
  String get themeEditorChanged =>
      'El tema está modificado: tus cambios van encima del tema elegido';

  @override
  String get themeEditorOpen => 'Abrir';

  @override
  String get themeGroupSurfaces => 'Fondo y paneles';

  @override
  String get themeGroupText => 'Texto';

  @override
  String get themeGroupAccent => 'Botones, enlaces y selección';

  @override
  String get themeGroupStates => 'Estados y señales';

  @override
  String get themeColorBackground => 'Fondo de la ventana';

  @override
  String get themeColorSurface => 'Paneles y tarjetas';

  @override
  String get themeColorSurfaceRaised => 'Campos, menús, botones';

  @override
  String get themeColorHover => 'Al pasar el cursor';

  @override
  String get themeColorActive => 'Fila seleccionada';

  @override
  String get themeColorBorder => 'Bordes';

  @override
  String get themeColorBorderStrong => 'Bordes marcados';

  @override
  String get themeColorText => 'Texto';

  @override
  String get themeColorTextStrong => 'Títulos';

  @override
  String get themeColorTextMuted => 'Leyendas';

  @override
  String get themeColorTextFaint => 'Sugerencias';

  @override
  String get themeColorLink => 'Enlaces';

  @override
  String get themeColorAccent => 'Acento';

  @override
  String get themeColorAccentHover => 'Acento al pasar el cursor';

  @override
  String get themeColorOnAccent => 'Texto sobre el acento';

  @override
  String get themeColorSuccess => 'Éxito';

  @override
  String get themeColorDanger => 'Peligro';

  @override
  String get themeColorWarning => 'Advertencia';

  @override
  String get themeColorReset => 'Restaurar el color del tema';

  @override
  String get themeRadius => 'Radio de las esquinas';

  @override
  String get themeTextScale => 'Tamaño del texto';

  @override
  String get themeCopy => 'Copiar tema';

  @override
  String get themeCopied =>
      'Tema copiado. Pégalo en otro dispositivo o envíaselo a un amigo';

  @override
  String get themePaste => 'Pegar tema';

  @override
  String get themePasteInvalid => 'No hay ningún tema en el portapapeles';

  @override
  String get themeResetAll => 'Restablecer todo';

  @override
  String get colorHue => 'Tono';

  @override
  String get colorSaturation => 'Saturación';

  @override
  String get colorBrightness => 'Brillo';

  @override
  String get settingsSectionStorage => 'Almacenamiento y caché';

  @override
  String get settingCacheLimit => 'Caché de archivos en este dispositivo';

  @override
  String get settingCacheLimitDescription =>
      'Las imágenes, el audio y los archivos abiertos se guardan descifrados para no descargarlos de nuevo. Al superar el límite se borran los que llevan más tiempo sin abrirse';

  @override
  String get cacheLimitNone => 'Sin límite';

  @override
  String get storageCache => 'Caché en este dispositivo';

  @override
  String storageCacheSize(String size) {
    return 'Usado: $size';
  }

  @override
  String get storageCounting => 'Calculando…';

  @override
  String get storageCacheClear => 'Vaciar';

  @override
  String get storageCacheCleared => 'Caché vaciada';

  @override
  String get storageServer => 'Mis archivos en el servidor';

  @override
  String storageServerUsed(String used) {
    return 'Subido: $used';
  }

  @override
  String storageServerUsedOf(String used, String quota) {
    return 'Subido: $used de $quota';
  }

  @override
  String get storageServerFailed => 'No se pudo consultar al servidor';

  @override
  String get storageServerFiles => 'Mis archivos';

  @override
  String get storageServerEmpty => 'Todavía no has subido nada a este servidor';

  @override
  String get storageServerHint =>
      'Aquí está todo lo que subiste a tu servidor. Nadie podrá abrir un archivo eliminado, pero los mensajes que lo llevan se quedan.';

  @override
  String get storageOrderNewest => 'Primero los nuevos';

  @override
  String get storageOrderLargest => 'Primero los grandes';

  @override
  String storageKindSticker(String emoji) {
    return 'Sticker $emoji';
  }

  @override
  String storageKindPack(String name) {
    return 'Paquete de stickers «$name»';
  }

  @override
  String get storageUnknownFile =>
      'Archivo sin nombre (el mensaje se eliminó o se envió desde otro dispositivo)';

  @override
  String storageFileLine(String name, String size, String date) {
    return '$name — $size, $date';
  }

  @override
  String get storageDeleteSelected => 'Eliminar seleccionados';

  @override
  String storageDeleteSelectedSize(int count, String size) {
    return 'Eliminar seleccionados ($count, $size)';
  }

  @override
  String get storageDeleteTitle => '¿Eliminar los archivos del servidor?';

  @override
  String get storageDeleteWarning =>
      'Ni tú ni nadie podrá abrirlos. Esto no se puede deshacer.';

  @override
  String get monthsGenitive =>
      'enero,febrero,marzo,abril,mayo,junio,julio,agosto,septiembre,octubre,noviembre,diciembre';

  @override
  String birthdayDate(int day, String month) {
    return '$day de $month';
  }

  @override
  String birthdayToday(String name) {
    return '$name 🎂';
  }

  @override
  String get profileBirthday => 'Cumpleaños';

  @override
  String get profileBirthdayDescription =>
      'Sin el año. Lo ven todos los que pueden ver tu perfil; ese día aparece una tarta junto a tu nombre.';

  @override
  String get profileBirthdayNone => 'Sin indicar';

  @override
  String get profileBirthdaySet => 'Indicar';

  @override
  String get profileBirthdayChange => 'Cambiar';

  @override
  String get profileBirthdayRemove => 'Quitar';

  @override
  String get profileBirthdayInput => 'Día y mes';

  @override
  String get profileBirthdayHint => '17.04';

  @override
  String get profileBirthdayInvalid =>
      'No existe esa fecha: escribe el día y el mes, por ejemplo 17.04';

  @override
  String get personCardTitle => 'Perfil';

  @override
  String get personBirthday => 'Cumpleaños';

  @override
  String get personNoteLabel => 'Nota';

  @override
  String get personCommonNone => 'No hay grupos ni servidores en común';

  @override
  String get personCommonFailed => 'No se pudo averiguar';

  @override
  String get personCommonGroup => 'Grupo';

  @override
  String get personCommonSpace => 'Servidor';

  @override
  String get secretStart => 'Chat secreto';

  @override
  String secretWith(String name) {
    return 'Secreto: $name';
  }

  @override
  String get secretWaiting => 'Esperando el consentimiento';

  @override
  String secretWaitingLong(String name) {
    return 'Invitación enviada. El chat se abrirá cuando $name acepte.';
  }

  @override
  String get secretInvites => 'Te invita a un chat secreto';

  @override
  String secretInvite(String name) {
    return '$name te invita a un chat secreto.';
  }

  @override
  String get secretInviteShort => 'Te invita a un chat secreto';

  @override
  String get secretOpen => 'Cifrado de extremo a extremo, no se guarda nada';

  @override
  String get secretHint =>
      'Los mensajes van directamente entre dos dispositivos y no se guardan en ningún sitio. El chat se cierra cuando uno de los dos lo cierra o se desconecta.';

  @override
  String get secretClosed => 'Chat cerrado';

  @override
  String get secretClosedLong =>
      'El chat secreto está cerrado, los mensajes se borraron para ambos.';

  @override
  String get secretAccept => 'Abrir chat';

  @override
  String get secretDecline => 'Rechazar';

  @override
  String get secretCloseChat => 'Cerrar chat';

  @override
  String get secretCancel => 'Retirar';

  @override
  String get secretDismiss => 'Quitar';

  @override
  String get secretComposerHint => 'Mensaje secreto';

  @override
  String get secretTtlOff => 'No desaparecen';

  @override
  String secretTtlAfter(String time) {
    return 'Desaparece en $time';
  }

  @override
  String errorP2p(String reason) {
    return 'No se pudo transferir el archivo directamente: $reason';
  }

  @override
  String get p2pAttachDirect => 'Enviar directamente, sin subirlo al servidor';

  @override
  String p2pAttachRow(String size) {
    return '$size · directo';
  }

  @override
  String get p2pAttachHint =>
      'El archivo se descarga desde tu dispositivo: la aplicación debe estar abierta y el archivo seguir en su sitio. Los demás verán tu dirección IP.';

  @override
  String p2pFile(String size) {
    return '$size · directo';
  }

  @override
  String p2pSearching(String size) {
    return '$size · buscando una fuente';
  }

  @override
  String p2pConnecting(String size) {
    return '$size · conectando';
  }

  @override
  String p2pUnreachable(String size) {
    return '$size · sin conexión directa por ahora, reintentando';
  }

  @override
  String p2pSpeed(String speed) {
    return '$speed/s';
  }

  @override
  String p2pProgress(String done, String size, int peers) {
    return '$done de $size · fuentes: $peers';
  }

  @override
  String p2pSeeding(String size) {
    return '$size · compartiendo';
  }

  @override
  String p2pUploading(String size, int peers) {
    return '$size · descargando: $peers';
  }

  @override
  String p2pFailed(String size) {
    return '$size · falló la descarga';
  }

  @override
  String p2pLost(String size) {
    return '$size · archivo movido o eliminado';
  }

  @override
  String get p2pDownload => 'Descargar';

  @override
  String get p2pCancel => 'Detener descarga';

  @override
  String get p2pSeedStop => 'Dejar de compartir';

  @override
  String get p2pSeedStart => 'Compartir';

  @override
  String get windowOpenChat => 'Abrir en otra ventana';

  @override
  String get windowOpenStream => 'Ventana aparte';

  @override
  String get windowOnTop => 'Siempre visible';

  @override
  String get windowOnTopOff => 'No mantener siempre visible';

  @override
  String get windowReturn => 'Volver a la ventana principal';

  @override
  String get windowScreenAway => 'La transmisión está en otra ventana';

  @override
  String get windowCameraAway => 'La cámara está en otra ventana';

  @override
  String get windowBack => 'Traer de vuelta aquí';

  @override
  String get themeColorBubbleMine => 'Mis mensajes';

  @override
  String get themeColorBubbleTheirs => 'Mensajes de los demás';

  @override
  String get themeColorBubbleText => 'Texto de los mensajes';

  @override
  String get themeColorBubbleMeta => 'Hora en los mensajes de los demás';

  @override
  String get themeColorBubbleMetaMine => 'Hora en mis mensajes';

  @override
  String get themeColorRead => 'Marcas de «Leído»';

  @override
  String get themeColorChatBackground => 'Fondo del chat';

  @override
  String get themeColorOnline => 'Texto «en línea»';

  @override
  String get themeColorSleeping => 'Punto «durmiendo»';

  @override
  String get themeColorScroll => 'Barra de desplazamiento';

  @override
  String get themeGroupChat => 'Ventana del chat';

  @override
  String get sideMenu => 'Menú';

  @override
  String get sideMenuClose => 'Cerrar menú';

  @override
  String get sideSearch => 'Buscar';

  @override
  String get sideCompose => 'Chat nuevo';

  @override
  String get sideNewDm => 'Chat directo nuevo';

  @override
  String get sideNewGroup => 'Grupo nuevo';

  @override
  String get sideFindPerson => 'Buscar a una persona';

  @override
  String get sideCreateGroup => 'Crear un grupo';

  @override
  String get sideCreateSpace => 'Crear un servidor';

  @override
  String get sideJoinSpace => 'Unirse con invitación';

  @override
  String get sideInviteFriend => 'Invitar a un amigo';

  @override
  String get sideNight => 'Modo nocturno';

  @override
  String get sideSaved => 'Guardados';

  @override
  String get sideSearchChats => 'Chats';

  @override
  String get sideSearchPeople => 'Personas';

  @override
  String get sideSearchMessages => 'Mensajes';

  @override
  String get sideSearchNothing => 'No se encontró nada';

  @override
  String get inviteFriendText =>
      'Envía el enlace a un amigo: se registrará con él y aparecerá enseguida en tus contactos. Si ya tiene cuenta, el enlace simplemente os añade mutuamente.';

  @override
  String inviteFriendMessage(String link) {
    return 'Escríbeme en Koksha: $link';
  }

  @override
  String get inviteFriendCopy => 'Copiar invitación';

  @override
  String get inviteFriendCopied => 'Invitación copiada';

  @override
  String previewMine(String text) {
    return 'Tú: $text';
  }

  @override
  String get dayToday => 'Hoy';

  @override
  String get dayYesterday => 'Ayer';

  @override
  String dayDate(int day, String month) {
    return '$day de $month';
  }

  @override
  String dayDateYear(int day, String month, int year) {
    return '$day de $month de $year';
  }

  @override
  String get timelineNew => 'Mensajes nuevos';

  @override
  String get timelineToBottom => 'Al último mensaje';

  @override
  String channelWelcome(String name) {
    return 'Te damos la bienvenida a #$name';
  }

  @override
  String get channelWelcomeText => 'Este es el comienzo del canal.';

  @override
  String composerHintTo(String name) {
    return 'Escribir a $name';
  }

  @override
  String composerHintChannel(String name) {
    return 'Escribir en #$name';
  }

  @override
  String get composerStickers => 'Stickers';

  @override
  String get msgReact => 'Reaccionar';

  @override
  String get msgReactMore => 'Otras reacciones';

  @override
  String get chatMore => 'Más';

  @override
  String get roomInfo => 'Sobre el grupo';

  @override
  String get personInfo => 'Perfil';

  @override
  String get channelsText => 'Canales de texto';

  @override
  String get channelsVoice => 'Canales de voz';

  @override
  String get spacesBack => 'Todos los servidores';

  @override
  String get userSettings => 'Ajustes';

  @override
  String get spaceMenu => 'Menú del servidor';

  @override
  String logoutAsk(String address) {
    return '¿Cerrar la sesión de $address en este dispositivo? Se borrarán sus chats y la próxima vez necesitarás la contraseña.';
  }

  @override
  String get settingsLogout => 'Cerrar sesión';

  @override
  String accountsLogoutConfirm(String address) {
    return '¿Cerrar la sesión de $address en este dispositivo? Los chats se quedan en el servidor, necesitarás la contraseña.';
  }

  @override
  String get authTagline => 'Un mensajero para amigos';

  @override
  String get authLoginSubmit => 'Entrar';

  @override
  String get contactsSearchLabel => 'Buscar personas';

  @override
  String get callSoundOff => 'Silenciar la transmisión';

  @override
  String get callSoundOn => 'Activar el sonido';

  @override
  String get callFullscreen => 'Pantalla completa';

  @override
  String get callFullscreenExit => 'Salir de pantalla completa';

  @override
  String get callNobody => 'Ahora no hay nadie aquí';

  @override
  String get callJoinAction => 'Unirse';

  @override
  String get voiceConnected => 'Voz conectada';

  @override
  String get voiceElsewhere => 'Estás en una llamada en otro dispositivo';

  @override
  String get voiceMoveHere => 'Unirse desde aquí';

  @override
  String voiceIn(String name) {
    return 'Llamada: $name';
  }

  @override
  String get voiceChatShow => 'Chat del canal de voz';

  @override
  String get voiceChatHide => 'Ocultar chat';

  @override
  String get callExpand => 'Ampliar la llamada';

  @override
  String get callCollapse => 'Mostrar los mensajes debajo';

  @override
  String get callChatShow => 'Mostrar el chat';

  @override
  String membersOnline(int count) {
    return 'En línea — $count';
  }

  @override
  String membersOffline(int count) {
    return 'Desconectados — $count';
  }

  @override
  String get membersExpand => 'Mostrar la lista con nombres';

  @override
  String get membersCollapse => 'Contraer a avatares';

  @override
  String membersCountOnline(String members, int online) {
    return '$members, $online en línea';
  }

  @override
  String callYouNamed(String name) {
    return '$name (tú)';
  }

  @override
  String get avatarBadFile => 'No se pudo abrir la imagen';

  @override
  String get avatarCrop => 'Recortar';

  @override
  String get avatarPreview => 'Así se verá:';

  @override
  String get avatarCropHint =>
      'Arrastra la imagen con el ratón y ajusta el tamaño con la rueda o el control deslizante.';

  @override
  String get avatarDone => 'Listo';

  @override
  String get avatarPick => 'Subir una imagen';

  @override
  String get avatarChange => 'Cambiar imagen';

  @override
  String get avatarRemove => 'Quitar';

  @override
  String get profilePhotoSet => 'Subir foto';

  @override
  String get profilePhotoChange => 'Cambiar foto';

  @override
  String get msgRoomAvatar => 'Imagen nueva';

  @override
  String roomAvatarBy(String who) {
    return '$who cambió la imagen';
  }

  @override
  String get groupEdit => 'Editar grupo';

  @override
  String get roomPeek => 'Leer en silencio';

  @override
  String get peekChip => 'En silencio';

  @override
  String get peekHint =>
      'No verá que lo has leído. Pulsa para marcar como leído';

  @override
  String get msgPin => 'Fijar';

  @override
  String get msgUnpin => 'Desfijar';

  @override
  String get msgPinned => 'Fijado';

  @override
  String get pinDone => 'Mensaje fijado';

  @override
  String get pinRemoved => 'Mensaje desfijado';

  @override
  String get pinLimit => 'Aquí solo puede fijar un admin, hasta 50 mensajes';

  @override
  String get pinTitle => 'Mensaje fijado';

  @override
  String pinTitleOf(int n, int count) {
    return 'Fijado $n de $count';
  }

  @override
  String get pinsAll => 'Todos los fijados';

  @override
  String get pinsTitle => 'Mensajes fijados';

  @override
  String get pinsEmpty => 'No hay mensajes fijados.';

  @override
  String get jumpNotFound => 'Mensaje no encontrado';

  @override
  String get accentTitle => 'Color de acento';

  @override
  String get accentDefault => 'Predeterminado';

  @override
  String get accentCustom => 'Color propio';

  @override
  String get backdropTitle => 'Fondo de los chats';

  @override
  String get callBackdropTitle => 'Fondo de la llamada';

  @override
  String get backdropGradient => 'Degradado';

  @override
  String get backdropPlain => 'Liso';

  @override
  String get backdropDots => 'Puntos';

  @override
  String get backdropWaves => 'Rayas';

  @override
  String get backdropImage => 'Imagen';

  @override
  String get backdropPickOther => 'Elegir otra imagen';

  @override
  String get backdropColor => 'Color de fondo';

  @override
  String get backdropLikeTheme => 'Como en el tema';

  @override
  String get backdropDotsColor => 'Color de los puntos';

  @override
  String get backdropWavesColor => 'Color de las rayas';

  @override
  String get backdropMarkStrength => 'Visibilidad';

  @override
  String get gradAccent => 'Como el acento';

  @override
  String get gradSunset => 'Atardecer';

  @override
  String get gradSea => 'Mar';

  @override
  String get gradFire => 'Fuego';

  @override
  String get gradNeon => 'Neón';

  @override
  String get gradSummer => 'Verano';

  @override
  String get gradGraphite => 'Grafito';

  @override
  String get gradPeach => 'Melocotón';

  @override
  String get gradFirst => 'Color 1';

  @override
  String get gradSecond => 'Color 2';

  @override
  String get gradStrength => 'Intensidad del degradado';

  @override
  String get fontTitle => 'Fuente';

  @override
  String get fontSystem => 'Del sistema';

  @override
  String get bubbleRadiusTitle => 'Radio de las esquinas de los mensajes';

  @override
  String get compactTitle => 'Lista de chats compacta';

  @override
  String get compactHint => 'Caben más chats en la pantalla';

  @override
  String get appearanceHint =>
      'Arrastra el borde de la lista de chats para cambiar su ancho. La apariencia se guarda en este dispositivo.';

  @override
  String get appearanceReset => 'Restablecer apariencia';

  @override
  String pixels(int n) {
    return '$n px';
  }

  @override
  String percent(int n) {
    return '$n%';
  }

  @override
  String get secretAttach => 'Adjuntar un archivo';

  @override
  String get settingMicrophone => 'Micrófono';

  @override
  String get settingSpeaker => 'Salida de sonido';

  @override
  String get settingCamera => 'Cámara';

  @override
  String get deviceDefault => 'Predeterminado';

  @override
  String get deviceMissing => 'El dispositivo elegido está desconectado';

  @override
  String get stickersHint =>
      'Imágenes PNG, WebP o GIF. Puedes editar tus paquetes; los de otros se añaden pulsando un sticker en un chat.';

  @override
  String get sharedMedia => 'Multimedia';

  @override
  String get sharedFiles => 'Archivos';

  @override
  String get sharedAudio => 'Audio';

  @override
  String get sharedLinks => 'Enlaces';

  @override
  String get sharedEmpty => 'Aquí no hay nada todavía';

  @override
  String get sharedMore => 'Buscar más atrás';

  @override
  String get callSoundOnly => 'Solo sonido';

  @override
  String get spaceInviteWho => 'A quién invitar';

  @override
  String get settingCallVolume => 'Volumen de la llamada';

  @override
  String get settingMicGain => 'Ganancia del micrófono';

  @override
  String decibels(String value) {
    return '$value dB';
  }

  @override
  String get micTestTitle => 'Nivel del micrófono';

  @override
  String get micListen => 'Oírme';

  @override
  String get micListenStop => 'Detener';

  @override
  String get screenModeTitle => 'Qué compartir';

  @override
  String get screenModeBoth => 'Vídeo y sonido';

  @override
  String get screenModeVideo => 'Solo vídeo';

  @override
  String get screenModeSound => 'Solo sonido';

  @override
  String get screenSoundScreen =>
      'Sonido: todo lo que suena en el ordenador excepto la llamada.';

  @override
  String get screenSoundWindow => 'Sonido: solo de este programa.';

  @override
  String get screenVideoOnlyNote => 'Los espectadores no oirán el ordenador.';

  @override
  String get callScreenChoose => 'Elige una pantalla o una ventana';

  @override
  String get screenQualityTitle => 'Qué importa más';

  @override
  String get screenQualitySharp => 'Nitidez';

  @override
  String get screenQualitySmooth => 'Fluidez';

  @override
  String get screenQualityEconomy => 'Ahorro';

  @override
  String get screenQualitySharpNote =>
      'Texto, código, navegador, dibujo. Hasta 1440p y 30 fps.';

  @override
  String get screenQualitySmoothNote => 'Juegos y vídeo. 1080p, 60 fps.';

  @override
  String get screenQualityEconomyNote =>
      'Internet lento, tuyo o de tus amigos. 720p, 30 fps.';

  @override
  String get settingOwnPreview => 'Mostrarme mi propia transmisión';

  @override
  String get settingOwnPreviewDescription =>
      'Los espectadores la ven igualmente. Desactivado, el ordenador trabaja menos.';

  @override
  String get ownPreviewHide => 'Ocultar la vista previa para mí';

  @override
  String get ownPreviewHidden => 'Vista previa oculta';

  @override
  String get ownPreviewHiddenNote =>
      'Los espectadores ven la transmisión como siempre';

  @override
  String get ownPreviewShow => 'Mostrar';

  @override
  String get settingCardDecoding =>
      'Decodificar transmisiones en la tarjeta gráfica';

  @override
  String get settingCardDecodingDescription =>
      'El procesador trabaja menos. Desactívalo si la imagen de las transmisiones se ve mal.';

  @override
  String get screenCodecTitle => 'Códec';

  @override
  String screenCodecMissing(String name) {
    return '$name (no compatible)';
  }

  @override
  String get screenCodecAuto => 'Automático';

  @override
  String get screenCodecAutoNote =>
      'Codifica la tarjeta gráfica si puede; si no, VP9.';

  @override
  String get screenCodecVp9Note =>
      'Nítido con el mismo ancho de banda, pero carga el procesador.';

  @override
  String get screenCodecAv1Note =>
      'Aún más nítido, pero solo con conexión directa; los demás reciben H.264 o VP9. Sin AV1 en la tarjeta gráfica, exige mucho al procesador.';

  @override
  String get screenCodecH264Note =>
      'Codifica la tarjeta gráfica si puede. Imagen algo más suave.';

  @override
  String get screenCodecVp8Note => 'El más compatible, pero el menos nítido.';

  @override
  String get screenVideoPause => 'Desactivar la imagen';

  @override
  String get screenVideoResume => 'Activar la imagen';

  @override
  String get screenSoundPause => 'Desactivar el sonido';

  @override
  String get screenSoundResume => 'Activar el sonido';

  @override
  String get screenOptions => 'Controles de la transmisión';

  @override
  String get screenChange => 'Cambiar ventana y ajustes';

  @override
  String get screenChangeTitle => 'Cambiar la transmisión';

  @override
  String get screenChangeApply => 'Aplicar';

  @override
  String get screenSoundOnlyOf => 'Comparte solo sonido';

  @override
  String get screenSoundOnlyMine => 'Compartes solo sonido';

  @override
  String get streamSlowMine =>
      'Tu internet es demasiado lento para esta transmisión';

  @override
  String get streamSlowSharer => 'Mala conexión con quien comparte';

  @override
  String get streamSlowComputer =>
      'El ordenador de quien comparte no da abasto';

  @override
  String get streamSlowMyComputer => 'Tu ordenador no da abasto';

  @override
  String get streamSlowViewer =>
      'Calidad reducida: un espectador tiene internet lento';

  @override
  String get streamSlowServer =>
      'El servidor de llamadas está ocupado con otras transmisiones';

  @override
  String get settingDirectStreams => 'Transmisiones directas';

  @override
  String get settingDirectStreamsDescription =>
      'En llamadas personales y grupos de hasta 5 personas, la transmisión va de persona a persona, sin pasar por el servidor. Los participantes ven las direcciones IP de los demás.';

  @override
  String get settingDirectStreamsBig =>
      'Directas también en servidores y grupos grandes';

  @override
  String get settingDirectStreamsBigDescription =>
      'Otros, incluso desconocidos, sabrán tu dirección IP, y cada espectador carga la subida de quien comparte.';

  @override
  String get directTitle => 'Ruta';

  @override
  String get directWay => 'Directamente';

  @override
  String get directServer => 'Por el servidor';

  @override
  String get directWayNote => 'Sin el servidor, hasta 4 espectadores.';

  @override
  String get directServerNote => 'Las direcciones IP quedan ocultas.';

  @override
  String get directShareTitle => '¿Transmitir directamente?';

  @override
  String directShareText(int speed) {
    return 'Los espectadores sabrán tu dirección IP y tú las suyas. Cada espectador ocupa hasta $speed Mbit/s de tu subida.';
  }

  @override
  String get directWatchTitle => '¿Ver directamente?';

  @override
  String directWatchText(String name) {
    return '$name transmite directamente, sin el servidor. Cada uno sabrá la dirección IP del otro.';
  }

  @override
  String get screenVideoOffByMe => 'Desactivaste la imagen de la transmisión';

  @override
  String get screenListen => 'Escuchar la transmisión';

  @override
  String get screenUnlisten => 'Dejar de escuchar la transmisión';

  @override
  String get screenVolume => 'Volumen de la transmisión';

  @override
  String screenVolumeOf(String name) {
    return 'Transmisión: $name';
  }

  @override
  String get callConfirm => '¿Llamar?';

  @override
  String get callConfirmGroup => '¿Iniciar una llamada de grupo?';

  @override
  String get callConfirmYes => 'Llamar';

  @override
  String get cameraTitle => 'Cámara';

  @override
  String get cameraQualityTitle => 'Calidad';

  @override
  String get cameraQuality480 => '480p: internet lento';

  @override
  String get cameraQuality720 => '720p: normal';

  @override
  String get cameraQuality1080 => '1080p: nítida';

  @override
  String get cameraMirror => 'Reflejar mi imagen';

  @override
  String get cameraMirrorNote => 'Los demás te ven tal como eres.';

  @override
  String get cameraTurnOn => 'Activar la cámara';

  @override
  String get cameraFailed =>
      'La cámara no se abrió. Puede que la use otro programa.';

  @override
  String get cameraOpening => 'Abriendo la cámara…';

  @override
  String get cameraOptions => 'Ajustes de la cámara';

  @override
  String get cameraPreviewAndOn => 'Vista previa y activar…';

  @override
  String get micOptions => 'Ajustes del micrófono';

  @override
  String get micAllSettings => 'Todos los ajustes del micrófono…';

  @override
  String get drawMove =>
      'Seleccionar: mover, cambiar o eliminar cualquier dibujo';

  @override
  String get drawLaser =>
      'Puntero: un rastro luminoso que se desvanece enseguida';

  @override
  String get drawCurve =>
      'Curva: traza una línea, mueve el ratón para doblarla y haz clic';

  @override
  String get drawPoly =>
      'Polilínea: haz clic punto por punto; termina con el botón derecho, Esc o doble clic';

  @override
  String get drawText => 'Texto: haz clic, escribe y pulsa Enter';

  @override
  String get drawTextHint => 'Texto…';

  @override
  String get drawCurveHint => 'Mueve el ratón para doblarla y haz clic';

  @override
  String get drawImage => 'Imagen del ordenador';

  @override
  String get drawImageHint =>
      'Arrastra para marcar el lugar de la imagen o simplemente haz clic. Esc para cancelar';

  @override
  String get drawImageFailed => 'No se pudo abrir la imagen';

  @override
  String get drawImageNoClipboard => 'No hay ninguna imagen en el portapapeles';

  @override
  String get drawLock => 'Bloquear: no se puede mover ni borrar por accidente';

  @override
  String get drawUnlock => 'Desbloquear';

  @override
  String get drawResize => 'Arrastra para cambiar el tamaño';

  @override
  String get drawWidth => 'Grosor';

  @override
  String get drawAlpha => 'Opacidad';

  @override
  String get drawTail => 'Rastro';

  @override
  String drawTailSeconds(String value) {
    return '$value s';
  }

  @override
  String get drawColor => 'Color';

  @override
  String get drawColorCustom => 'Color propio';

  @override
  String get drawTextEdit => 'Editar texto';

  @override
  String get drawFontSans => 'Normal';

  @override
  String get drawFontRound => 'Redondeada';

  @override
  String get drawFontSerif => 'Con serifa';

  @override
  String get drawFontMono => 'Monoespaciada';

  @override
  String get drawFontHand => 'Manuscrita';

  @override
  String get drawFontPoster => 'Cartel';

  @override
  String get drawTextBold => 'Negrita';

  @override
  String get drawTextSize => 'Tamaño';

  @override
  String get drawPlateNone => 'Sin fondo';

  @override
  String get drawPlateDark => 'Fondo oscuro';

  @override
  String get drawPlateLight => 'Fondo claro';

  @override
  String get drawPlateColor => 'Fondo del color del texto';

  @override
  String get drawBackground => 'Color y patrón de la pizarra';

  @override
  String get drawPattern => 'Patrón';

  @override
  String get drawPatternNone => 'Sin patrón';

  @override
  String get drawPatternDots => 'Puntos';

  @override
  String get drawPatternGrid => 'Cuadrícula';

  @override
  String get drawPatternLines => 'Líneas';

  @override
  String get drawLook => 'Color y grosor';

  @override
  String get drawImagePaste => 'Imagen del portapapeles';

  @override
  String get drawSave => 'Guardar dibujo';

  @override
  String get drawFade => 'Desaparece solo';

  @override
  String get drawMoveHandle => 'Mover';

  @override
  String get drawSaveSnapshot => 'Captura con el dibujo';

  @override
  String get drawSaveBoard => 'Pizarra con el fondo';

  @override
  String get drawSaveOnly => 'Solo el dibujo';

  @override
  String drawSaveToChat(String what) {
    return '$what: al chat de la llamada';
  }

  @override
  String drawSaveToFile(String what) {
    return '$what: a un archivo';
  }

  @override
  String drawSaved(String path) {
    return 'Dibujo guardado: $path';
  }

  @override
  String get drawSentToChat => 'Dibujo enviado al chat';

  @override
  String get drawNothingToUndo => 'No hay nada más que deshacer';

  @override
  String get drawCleared => 'Se recuperó lo borrado';

  @override
  String get drawPerm => 'Quién puede dibujar en mi pantalla';

  @override
  String get drawPermAll => 'Todos';

  @override
  String get drawPermNone => 'Nadie';

  @override
  String get drawPermSome => 'Solo las personas elegidas';

  @override
  String get drawForbidden => 'Quien comparte desactivó el dibujo para ti';

  @override
  String get callRecordCall => 'Grabar la llamada, se enviará al chat';

  @override
  String get callRecordCallAsk =>
      'Grabar la llamada, se pedirá permiso a todos';

  @override
  String get callRecordCallStop => 'Dejar de grabar la llamada';

  @override
  String callRecordStream(String name) {
    return 'Grabar la transmisión: $name';
  }

  @override
  String get callRecordMine => 'Grabar mi pantalla';

  @override
  String get callRecordStreamStop => 'Dejar de grabar la transmisión';

  @override
  String get callRecordNoStreams => 'Ahora nadie comparte la pantalla';

  @override
  String get callRecordingStream => 'Grabando la transmisión';

  @override
  String callRecordingStreamBy(String names) {
    return 'Graban la transmisión: $names';
  }

  @override
  String get callRecordSent => 'La grabación de la llamada se envió al chat';

  @override
  String get windowMinimize => 'Minimizar';

  @override
  String get windowMaximize => 'Maximizar';

  @override
  String get settingMicCompress => 'Compresor';

  @override
  String get settingMicCompressDescription =>
      'Sube lo bajo y baja lo alto: la voz suena uniforme.';

  @override
  String get settingMicLimiter => 'Limitador';

  @override
  String get settingMicLimiterDescription =>
      'Un grito o un golpe en la mesa no ensordecerá a los demás.';

  @override
  String get settingCallSounds => 'Sonidos de la llamada';

  @override
  String get settingCallSoundsDescription =>
      'Alguien entra o sale, un clic al activar o desactivar el micrófono.';

  @override
  String get settingNotifyMode => 'Qué notificar';

  @override
  String get notifyAll => 'Todos los mensajes';

  @override
  String get notifyPersonal => 'Solo mensajes directos';

  @override
  String get notifyOff => 'Nada';

  @override
  String get settingMessageSound => 'Sonido de los mensajes';

  @override
  String get settingMessageSoundDescription =>
      'Una señal suave cuando llega un mensaje nuevo.';

  @override
  String get settingNoticeCards => 'Tarjetas de mensajes en la aplicación';

  @override
  String get settingNoticeCardsDescription =>
      'Un mensaje de otro chat aparece como una tarjeta arriba a la derecha.';

  @override
  String get penPanel => 'Dibujar en la pantalla';

  @override
  String get penStart => 'Dibujar en la pantalla (Ctrl+Shift+D)';

  @override
  String get penStop => 'Dejar de dibujar en la pantalla';

  @override
  String get penDone => 'Listo';

  @override
  String get callControlPanel => 'Control de la pantalla';

  @override
  String get controlMouse => 'Ratón';

  @override
  String get controlKeyboard => 'Teclado';

  @override
  String get controlSystem => 'Ventanas del sistema';

  @override
  String get controlSystemNote =>
      'El símbolo del sistema, PowerShell, el editor del registro, el administrador de tareas y los atajos con la tecla Win quedan cerrados. Se pueden abrir por separado.';

  @override
  String controlSystemAsk(String name, String what) {
    return '$name pide abrir: $what';
  }

  @override
  String get controlSystemWarning =>
      'Desde las ventanas del sistema se puede cambiar o borrar cualquier cosa de tu ordenador. Permítelo solo si confías en esta persona y ves lo que ocurre.';

  @override
  String get controlSystemOne => 'Solo esta ventana';

  @override
  String get controlSystemAll => 'Todo hasta el final';

  @override
  String get controlSystemIsClosed =>
      'Las ventanas del sistema están cerradas.';

  @override
  String get controlSystemIsOpen =>
      'Las ventanas del sistema están abiertas hasta que acabe el control.';

  @override
  String controlSystemOneOpen(String what) {
    return 'Hay una ventana abierta: $what.';
  }

  @override
  String controlClosed(String what) {
    return 'Cerrado para el control: $what';
  }

  @override
  String get controlClosedAsk => 'Pedir acceso';

  @override
  String get controlClosedWaiting => 'Esperando respuesta…';

  @override
  String controlClosedRefused(String what) {
    return 'No se dio acceso: $what';
  }

  @override
  String get systemCommandLine => 'Símbolo del sistema';

  @override
  String get systemPowerShell => 'PowerShell';

  @override
  String get systemTerminal => 'Terminal';

  @override
  String get systemRegistry => 'Editor del registro';

  @override
  String get systemTaskManager => 'Administrador de tareas';

  @override
  String get systemManagement => 'Administración de equipos';

  @override
  String get systemRun => 'Ejecutar';

  @override
  String get systemWinKey => 'atajos con la tecla Win';

  @override
  String get controlEmergency =>
      'Parada de emergencia: Esc dos veces o Ctrl+Alt+Esc';

  @override
  String get settingsSectionConnection => 'Conexión';

  @override
  String get qualityExcellent => 'excelente';

  @override
  String get qualityGood => 'buena';

  @override
  String get qualityPoor => 'mala';

  @override
  String get qualityLost => 'conexión perdida';

  @override
  String get qualityUnknown => 'todavía se desconoce';

  @override
  String get statVoice => 'Voz';

  @override
  String get statNoCall =>
      'No estás en una llamada. Entra en un canal de voz para ver aquí el ping y las pérdidas.';

  @override
  String get statPing => 'Ping';

  @override
  String get statQuality => 'Calidad de la conexión';

  @override
  String get statLoss => 'Pérdidas';

  @override
  String get statJitter => 'Jitter';

  @override
  String get statCodec => 'Códec';

  @override
  String get statTraffic => 'Subida / bajada';

  @override
  String get statVideoOut => 'Tu vídeo';

  @override
  String get statVideoIn => 'Vídeo entrante';

  @override
  String get statChat => 'Chat';

  @override
  String get statState => 'Estado';

  @override
  String get statConnected => 'Conectado';

  @override
  String get statReconnecting => 'Reconectando…';

  @override
  String get statServer => 'Dirección del servidor';

  @override
  String get statServerSection => 'Servidor (solo lo ven los admins)';

  @override
  String get statLoading => 'Consultando al servidor…';

  @override
  String get statUptime => 'Tiempo activo';

  @override
  String get statCpu => 'Carga del procesador';

  @override
  String get statMemory => 'Memoria';

  @override
  String get statMemoryApp => 'Usada por el mensajero';

  @override
  String get statDisk => 'Espacio libre en disco';

  @override
  String get statFiles => 'Archivos en los chats';

  @override
  String get statOnline => 'En línea / en llamadas';

  @override
  String get statUsers => 'Usuarios / mensajes';

  @override
  String get statOpen => 'Estadísticas de la conexión';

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
    return '$a de $b';
  }

  @override
  String statUptimeValue(int d, int h, int m) {
    return '$d d $h h $m min';
  }

  @override
  String get codeTitle => 'Código de cifrado';

  @override
  String get codeHintCall =>
      'Compara estos emojis con los demás de viva voz. Si coinciden para todos, solo vosotros oís la conversación.';

  @override
  String get codeHintSecret =>
      'Compara estos emojis con la otra persona por otro medio. Si coinciden, solo vosotros dos podéis leer el chat.';

  @override
  String get windowOpenMini => 'Miniventana encima de todos los programas';

  @override
  String get callMutedByAdmin => 'Silenciado por un admin';

  @override
  String get callMuteForAll => 'Silenciar para todos';

  @override
  String get callUnmuteForAll => 'Activar el micrófono';

  @override
  String get leaveCallTitle => 'Estás en una llamada';

  @override
  String get leaveCallText => 'Cambiar de cuenta terminará la llamada.';

  @override
  String get leaveCallStay => 'Quedarse';

  @override
  String get leaveCallGo => 'Salir de la llamada y cambiar';

  @override
  String floatingSoundOnly(String name) {
    return '$name: solo sonido';
  }

  @override
  String get floatingShow => 'Mostrar la imagen';

  @override
  String get floatingHide => 'Ocultar la imagen, solo sonido';

  @override
  String get floatingOpen => 'Abrir la llamada';

  @override
  String get callLogTitle => 'Llamada';

  @override
  String get callLogNoAnswer => 'Sin respuesta';

  @override
  String get callLogMissed => 'Llamada perdida';

  @override
  String get callLogOutgoing => 'Llamada saliente';

  @override
  String get callLogIncoming => 'Llamada entrante';

  @override
  String get callLogWithoutMe => 'Una llamada sin ti';

  @override
  String get callLogAgain => 'Volver a llamar';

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
  String get spellNone => 'Sin sugerencias';

  @override
  String get spellLearn => 'Añadir al diccionario';

  @override
  String get fieldCut => 'Cortar';

  @override
  String get fieldPaste => 'Pegar';

  @override
  String get fieldSelectAll => 'Seleccionar todo';

  @override
  String get sendSpoiler => 'Enviar como spoiler';

  @override
  String get ttlCustom => 'Tiempo propio…';

  @override
  String get ttlTitle => 'Mensaje temporal';

  @override
  String get ttlHours => 'Horas';

  @override
  String get ttlMinutes => 'Minutos';

  @override
  String get ttlSeconds => 'Segundos';

  @override
  String ttlHint(String ttl) {
    return 'Desaparece $ttl después de abrirse';
  }

  @override
  String get ttlRange => 'De 1 segundo a 23:59:59';

  @override
  String get ttlDone => 'Listo';

  @override
  String get scheduledSendNow => 'Enviar ahora';

  @override
  String scheduledMore(int count) {
    return '$count más';
  }

  @override
  String get dropHint => 'Suelta los archivos para enviarlos';

  @override
  String get attachSpoiler => 'Ocultar bajo un spoiler';

  @override
  String get attachSpoilerHint =>
      'La imagen o el vídeo se ven borrosos hasta que se pulsan';

  @override
  String get attachDisappearing => 'Mensaje temporal';

  @override
  String get attachDisappearingHint =>
      'La otra persona lo abre pulsando y entonces empieza la cuenta atrás';

  @override
  String get imageCopied => 'Imagen copiada';

  @override
  String get imageCopyFailed => 'No se pudo copiar la imagen';

  @override
  String get imageCopy => 'Copiar imagen';

  @override
  String get fileSaveAs => 'Guardar en Descargas';

  @override
  String get spoilerHint => 'Spoiler';

  @override
  String get videoSound => 'Sonido';

  @override
  String get videoExpand => 'Pantalla completa';

  @override
  String get stickerMake => 'Hacer un sticker';

  @override
  String get stickerCopy => 'Copiar el sticker a mi paquete';

  @override
  String get msgReaders => 'Leído por';

  @override
  String msgReadAt(String when) {
    return 'Leído $when';
  }

  @override
  String get msgNotRead => 'Aún no leído';

  @override
  String get msgReactions => 'Reacciones';

  @override
  String whenToday(String time) {
    return 'hoy a las $time';
  }

  @override
  String get readersNone => 'Nadie lo ha leído todavía';

  @override
  String msgOpenHidden(String ttl) {
    return 'Pulsa para abrir · desaparece en $ttl';
  }

  @override
  String get msgForwardedHidden => 'Mensaje reenviado';

  @override
  String get draftLabel => 'Borrador:';

  @override
  String get msgForwardSearch => 'Buscar un chat';

  @override
  String get msgForwardHide => 'Ocultar al autor';

  @override
  String msgForwardSend(int count) {
    return 'Reenviar a $count';
  }

  @override
  String get stickerToPack => 'Paquete';

  @override
  String get stickerEmoji => 'Emoji';

  @override
  String get stickerMakeTitle => 'Sticker nuevo';

  @override
  String get stickerPickFirst => 'Elige una imagen';

  @override
  String get stickerBadImage => 'No se puede leer la imagen';

  @override
  String get stickerPickImage => 'Elegir una imagen';

  @override
  String get stickerOutline => 'Contorno blanco';

  @override
  String get stickerOutlineHint => 'Ideal para imágenes con fondo transparente';

  @override
  String get stickerNamePack => 'Ponle nombre al paquete nuevo';

  @override
  String get stickerTelegram => 'Paquete de Telegram';

  @override
  String get stickerTelegramTitle => 'Stickers de Telegram';

  @override
  String get stickerTelegramHint =>
      'Pega el enlace de un paquete. Todos sus stickers, también los animados, pasarán a ser tu paquete.';

  @override
  String get stickerTelegramLink => 'Enlace del paquete';

  @override
  String get stickerTelegramImport => 'Importar';

  @override
  String get stickerRecent => 'Recientes';

  @override
  String get stickerRecentRemove => 'Quitar de recientes';

  @override
  String get stickerFavorites => 'Favoritos';

  @override
  String get stickerFavoriteAdd => 'Añadir a favoritos';

  @override
  String get stickerFavoriteRemove => 'Quitar de favoritos';

  @override
  String get stickerFavoritesEmpty =>
      'Añade stickers a favoritos desde su menú y aparecerán aquí.';

  @override
  String stickerFavoritesFull(int max) {
    return 'Caben $max stickers favoritos. Quita alguno para añadir otros.';
  }

  @override
  String get stickerTelegramUpdate => 'Actualizar desde Telegram';

  @override
  String get stickerTelegramUpdated => 'Paquete actualizado';

  @override
  String get stickerTelegramSame => 'El paquete no ha cambiado en Telegram';

  @override
  String get stickerAdd => 'Añadir stickers';

  @override
  String get statusBusyFeminine => 'Ocupado';

  @override
  String contactRequestTitle(String name) {
    return 'Solicitud de contacto: $name';
  }

  @override
  String get contactRequestNote => 'Mensaje con la solicitud';

  @override
  String get contactRequestNoteHint =>
      'Por ejemplo: hola, soy Anna, del trabajo';

  @override
  String contactRequestNoteLimit(int max) {
    return 'Opcional, hasta $max caracteres';
  }

  @override
  String get contactRequestSend => 'Enviar solicitud';

  @override
  String get contactAdded => 'Añadido a contactos';

  @override
  String get contactWants => 'Quiere añadirte a sus contactos';

  @override
  String contactsBlockAsk(String name) {
    return '$name no podrá escribirte ni llamarte. Puedes desbloquear en contactos.';
  }

  @override
  String get friendInviteTitle => 'Invitación de contacto';

  @override
  String friendInviteAsk(String address) {
    return '¿Añadir a $address a los contactos?';
  }

  @override
  String get memberMakeAdmin => 'Hacer admin';

  @override
  String get memberRemoveAdmin => 'Quitar permisos de admin';

  @override
  String get memberAllowInvite => 'Permitir invitar';

  @override
  String get memberDenyInvite => 'Prohibir invitar';

  @override
  String get memberAllowChannels => 'Permitir crear canales';

  @override
  String get memberDenyChannels => 'Prohibir crear canales';

  @override
  String get memberKickSpace => 'Quitar del servidor';

  @override
  String get memberKickGroup => 'Quitar del grupo';

  @override
  String get memberKickTitle => 'Quitar miembro';

  @override
  String memberKickAsk(String name, String room) {
    return '¿Quitar a $name de «$room»?';
  }

  @override
  String get memberKick => 'Quitar';

  @override
  String get roleInviter => 'puede invitar';

  @override
  String get roleChannelMaker => 'puede crear canales';

  @override
  String get deletePasswordNeeded => 'Escribe la contraseña de tu cuenta';

  @override
  String get deletePasswordWrong => 'Contraseña incorrecta';

  @override
  String get deletePassword => 'Contraseña de la cuenta';

  @override
  String get deleteForbidden => 'Solo puede eliminarlo el propietario';

  @override
  String get deleteGroup => 'Eliminar grupo';

  @override
  String get deleteSpace => 'Eliminar servidor';

  @override
  String get deleteChannel => 'Eliminar canal';

  @override
  String get deleteChat => 'Eliminar chat';

  @override
  String get deleteAction => 'Eliminar';

  @override
  String deleteGroupAsk(String name) {
    return 'El grupo «$name» y todos sus mensajes desaparecerán para todos los miembros. Esto no se puede deshacer.';
  }

  @override
  String deleteSpaceAsk(String name) {
    return 'El servidor «$name», todos sus canales y mensajes desaparecerán para todos los miembros. Esto no se puede deshacer.';
  }

  @override
  String deleteChannelAsk(String name) {
    return 'El canal «$name» y sus mensajes desaparecerán para todos. Esto no se puede deshacer.';
  }

  @override
  String deleteChatAsk(String name) {
    return '¿Eliminar el chat con $name? Desaparecerá de todos tus dispositivos.';
  }

  @override
  String deleteForBoth(String name) {
    return 'Eliminar también para $name';
  }

  @override
  String groupLeaveAsk(String name) {
    return '¿Salir del grupo «$name»? Solo podrás volver si te añaden de nuevo.';
  }

  @override
  String roomDeletedBy(String who, String title) {
    return '$who: chat «$title» eliminado';
  }

  @override
  String birthdayTodayHint(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '🎂 Cumpleaños de hoy: $names!',
      one: '🎂 ¡Hoy es el cumpleaños de $names!',
    );
    return '$_temp0';
  }

  @override
  String get proposeTitle => 'Proponer un miembro';

  @override
  String get proposeText =>
      'No puedes invitar a este servidor. Elige a quién proponer y el propietario o un admin decidirá.';

  @override
  String get proposeNobody => 'Todos tus contactos ya están en el servidor';

  @override
  String get proposeAction => 'Proponer';

  @override
  String get proposeDone => 'Propuesto';

  @override
  String get proposalsTitle => 'Miembros propuestos';

  @override
  String proposalsCount(int count) {
    return 'Miembros propuestos: $count';
  }

  @override
  String get proposalsNone => 'No hay propuestas';

  @override
  String proposalBy(String name) {
    return 'Propuesto por $name';
  }

  @override
  String spaceMenuProposals(int count) {
    return 'Menú del servidor · propuestas: $count';
  }

  @override
  String get channelAccess => 'Quién ve el canal';

  @override
  String channelAccessOf(String name) {
    return 'Quién ve el canal «$name»';
  }

  @override
  String get channelAccessHint =>
      'Solo ven el canal los admins y las personas que marques';

  @override
  String get channelAccessNobody =>
      'Por ahora en el servidor solo hay admins, ellos lo ven todo';

  @override
  String get personCommonHidden =>
      'Esta persona oculta los grupos y servidores en común';

  @override
  String get privacyHideCommon => 'Ocultar grupos y servidores en común';

  @override
  String get privacyHideCommonDescription =>
      'Los demás no verán en tu perfil qué grupos compartís';

  @override
  String get profileRealName => 'Nombre y apellido';

  @override
  String get profileRealNameHint =>
      'Con ellos pueden encontrarte en la búsqueda. En los chats solo se ven si lo permites abajo.';

  @override
  String get profileFirstName => 'Nombre';

  @override
  String get profileLastName => 'Apellido';

  @override
  String get profileColor => 'Color del nombre';

  @override
  String get profileColorHint =>
      'Tu nombre lleva este color en grupos y servidores';

  @override
  String get profileColorPick => 'Elegir un color';

  @override
  String get profileColorReset => 'Restaurar el color habitual';

  @override
  String get profileGender => 'Género';

  @override
  String get profileGenderHint =>
      'Solo lo ves tú. Algunos idiomas lo usan para elegir las terminaciones de las palabras.';

  @override
  String get profileGenderNone => 'Sin indicar';

  @override
  String get profileGenderMale => 'Masculino';

  @override
  String get profileGenderFemale => 'Femenino';

  @override
  String trayUnread(String app, int count) {
    return '$app — sin leer: $count';
  }

  @override
  String unreadCount(int count) {
    return 'Sin leer: $count';
  }

  @override
  String get fileReveal => 'Mostrar en la carpeta';

  @override
  String p2pDone(String name) {
    return 'Archivo «$name» descargado';
  }

  @override
  String get mutedTitle => 'Chats silenciados';

  @override
  String get mutedEmpty =>
      'Las notificaciones están activadas en todos los chats.';

  @override
  String get mutedEnable => 'Activar';

  @override
  String mutedChannel(String space, String channel) {
    return '$space — $channel';
  }

  @override
  String get storageDownloads => 'Descargas';

  @override
  String get storageDownloadsHint =>
      'Aquí se guardan los archivos y las grabaciones de llamadas';

  @override
  String get storageDownloadsOpen => 'Abrir descargas';

  @override
  String get storageFull =>
      'Te quedaste sin espacio en el servidor: no se enviarán archivos nuevos hasta que elimines los antiguos.';

  @override
  String get storageAlmostFull =>
      'Tu espacio en el servidor está casi lleno. Elimina lo que no necesites en «Mis archivos».';

  @override
  String get storagePlaceAll => 'En todas partes';

  @override
  String get storagePlaceOther => 'Stickers, avatares y otros';

  @override
  String get storagePlaceGone => 'Un chat que ya no existe';

  @override
  String storagePlaceSize(String name, String size) {
    return '$name — $size';
  }

  @override
  String get storageFilterAll => 'Todos';

  @override
  String get storageFilterMedia => 'Multimedia';

  @override
  String get storageFilterFiles => 'Archivos';

  @override
  String get storageOrderOldest => 'Primero los antiguos';

  @override
  String get storageNothing => 'No hay nada con este filtro.';

  @override
  String storageSelectAll(int count) {
    return 'Seleccionar todo ($count)';
  }

  @override
  String get roomStorage => 'Mis archivos en este chat';

  @override
  String get logTitle => 'Registro de la aplicación';

  @override
  String get logHint =>
      'Inicio, conexión, llamadas, errores. Sin textos de mensajes, las direcciones están ocultas. Solo se envía con tu informe.';

  @override
  String get logOpen => 'Mostrar registro';

  @override
  String storageAge(String age) {
    String _temp0 = intl.Intl.selectLogic(age, {
      'week': 'Más de una semana',
      'month': 'Más de un mes',
      'quarter': 'Más de tres meses',
      'year': 'Más de un año',
      'other': 'Todo el tiempo',
    });
    return '$_temp0';
  }

  @override
  String get themeGroupSidebar => 'Lista de chats a la izquierda';

  @override
  String get themeGroupPanel => 'Panel inferior: perfil y llamada';

  @override
  String get themeGroupBubbles => 'Burbujas de mensajes';

  @override
  String get themeGroupComposer => 'Campo de mensaje';

  @override
  String get themeGroupMembers => 'Miembros a la derecha';

  @override
  String get themeGroupMenu => 'Menú';

  @override
  String get themeGroupWindow => 'Ventanas y ajustes';

  @override
  String get themeGroupPalette => 'Paleta común';

  @override
  String get themeGroupPaletteHint =>
      'Estos colores cambian muchos sitios a la vez. Para cambiar solo una cosa, búscala en los grupos de arriba.';

  @override
  String get themeElSidebar => 'Fondo de la lista de chats';

  @override
  String get themeElSearch => 'Campo de búsqueda';

  @override
  String get themeElPanel => 'Fondo de los paneles';

  @override
  String get themeElComposer => 'Fondo del campo de mensaje';

  @override
  String get themeElMembers => 'Fondo del panel de miembros';

  @override
  String get themeElMenu => 'Fondo del menú';

  @override
  String get themeElWindow => 'Fondo de las ventanas';

  @override
  String get themeElRowHover => 'Chat bajo el cursor';

  @override
  String get themeElRowActive => 'Chat seleccionado';

  @override
  String get themeEditorDone => 'Listo';

  @override
  String get themeEditorHint =>
      'Puedes mover y contraer esta ventana. La aplicación cambia al instante y el lugar que colorea un grupo se resalta con un contorno.';

  @override
  String get toolExpand => 'Expandir';

  @override
  String get toolCollapse => 'Contraer';

  @override
  String get toolCancel => 'Cerrar sin guardar';

  @override
  String get previewButton => 'Botón';

  @override
  String get previewLink => 'Enlace';

  @override
  String get previewChatSelected => 'Chat seleccionado';

  @override
  String get previewChatHover => 'Chat bajo el cursor';

  @override
  String get previewChat => 'Chat normal';

  @override
  String get previewHello => '¡Hola!';

  @override
  String get previewMyName => 'Mi nombre';

  @override
  String get previewName => 'Anna';

  @override
  String get previewMessage => 'Mensaje normal';

  @override
  String get previewTheirs => 'Mensaje de otra persona';

  @override
  String get previewTyped => 'Texto escrito';

  @override
  String get previewHint => 'Sugerencia en un campo vacío';

  @override
  String get previewSend => 'Enviar';

  @override
  String get previewMenuItem => 'Responder';

  @override
  String get previewMenuHover => 'Copiar';

  @override
  String get previewWindowTitle => 'Título de la ventana';

  @override
  String get previewWindowText => 'Texto dentro de una ventana';

  @override
  String get previewField => 'Campo de entrada';

  @override
  String get previewMineBubble => 'Mi mensaje';

  @override
  String get msgUnselect => 'Quitar selección';

  @override
  String get msgSelectCancel => 'Cancelar selección';

  @override
  String get penMouse => 'Ratón normal, sin dibujar (Esc)';

  @override
  String get adminTitle => 'Administración del servidor';

  @override
  String get adminOverview => 'Carga';

  @override
  String get adminSettings => 'Ajustes';

  @override
  String get adminUsers => 'Personas';

  @override
  String get adminServers => 'Servidores';

  @override
  String get adminSettingsHint =>
      'Al guardar, el servidor se reinicia y la conexión se corta unos segundos. El dominio, HTTPS y las llamadas se cambian con el instalador.';

  @override
  String get adminSave => 'Guardar';

  @override
  String get adminSaved => 'Ajustes guardados';

  @override
  String adminRejected(String reason) {
    return 'El servidor rechazó el ajuste: $reason';
  }

  @override
  String get adminSecretSet =>
      'Definido. Escribe un valor nuevo para sustituirlo';

  @override
  String get adminUserSearch => 'Buscar por nombre';

  @override
  String get adminIsAdmin => 'admin';

  @override
  String get adminBlocked => 'acceso cerrado';

  @override
  String adminRegistered(String date) {
    return 'desde el $date';
  }

  @override
  String get adminGiveRights => 'Hacer admin del servidor';

  @override
  String get adminRemoveRights => 'Quitar permisos de admin';

  @override
  String get adminBlock => 'Cerrar acceso';

  @override
  String get adminUnblock => 'Abrir acceso';

  @override
  String adminBlockTitle(String name) {
    return '¿Cerrar el acceso a $name?';
  }

  @override
  String get adminBlockText =>
      'Se cerrará su sesión en todos los dispositivos y no podrá entrar hasta que vuelvas a abrir el acceso. Sus chats se conservan.';

  @override
  String get adminServersHint =>
      'Los servidores se conocen entre sí por su cuenta. A los fiables les dan a guardar copias cifradas de las cuentas. Si tienes varios servidores, márcalos como de confianza en cada uno.';

  @override
  String get adminBackedUp => 'Personas con copia de respaldo';

  @override
  String get adminMirrorsHere => 'Copias guardadas aquí para otros';

  @override
  String get adminServerDomain => 'Dominio de otro servidor';

  @override
  String get adminServerAdd => 'Presentar';

  @override
  String adminServerAdded(String domain) {
    return 'Servidor $domain añadido';
  }

  @override
  String get adminServersEmpty => 'Todavía no se conocen otros servidores';

  @override
  String get adminServerUp => 'en línea';

  @override
  String adminServerDown(String time) {
    return 'sin respuesta desde $time';
  }

  @override
  String get adminServerOpen => 'registro abierto';

  @override
  String get adminServerMirrors => 'guarda copias';

  @override
  String get adminServerTelegram => 'ayuda con stickers';

  @override
  String get adminServerTrusted => 'de confianza';

  @override
  String get adminServerTrust => 'Confiar';

  @override
  String get adminServerUntrust => 'Dejar de confiar';

  @override
  String get adminServerTrustNew => 'Es mi servidor, confiar en él';

  @override
  String adminServerTrustDone(String domain) {
    return '$domain ahora es de confianza. Marca allí también este servidor: la confianza funciona en un solo sentido.';
  }

  @override
  String adminServerUntrustDone(String domain) {
    return '$domain ya no es de confianza';
  }

  @override
  String get backupServerSearching =>
      'Todavía no hay un servidor adecuado, no se guarda ninguna copia';

  @override
  String get backupServerAuto => 'Elegir automáticamente';

  @override
  String get backupServerAutoOn =>
      'El servidor de respaldo se elegirá automáticamente';

  @override
  String outageNoBackup(String since) {
    return 'El servidor no responde desde $since. La cuenta no tiene servidor de respaldo. El historial está disponible y los mensajes nuevos se enviarán cuando el servidor vuelva.';
  }

  @override
  String outageReady(String since, String server) {
    return 'El servidor no responde desde $since. Puedes continuar en el servidor de respaldo $server.';
  }

  @override
  String outageBackupSilent(String since, String server) {
    return 'El servidor no responde desde $since, y el de respaldo $server tampoco. Comprueba tu red.';
  }

  @override
  String get outageMove => 'Pasar al de respaldo';

  @override
  String get outageMoveTitle => 'Paso al servidor de respaldo';

  @override
  String outageMoveHelp(String server) {
    return 'La cuenta continuará en $server. Tus contactos sabrán la nueva dirección por sí solos y los chats anteriores se quedarán en este dispositivo para leerlos. Escribe tu contraseña actual.';
  }

  @override
  String get outageNoCopy => 'Este servidor no tiene una copia de la cuenta';

  @override
  String get chatArchived =>
      'Chats del servidor anterior. Son de solo lectura.';

  @override
  String get setName => 'Nombre del servidor';

  @override
  String get setNameHelp => 'Lo ven los usuarios.';

  @override
  String get setRegistration => 'Registro';

  @override
  String get setRegistrationHelp =>
      'Quién puede crear una cuenta en el servidor.';

  @override
  String get setInvite => 'Código del servidor';

  @override
  String get setInviteHelp =>
      'Con él se registra la primera cuenta. Los demás llegan con invitaciones de un solo uso.';

  @override
  String get setFileMax => 'Archivo más grande, MB';

  @override
  String get setFileMaxHelp =>
      'Los archivos mayores se envían directamente entre personas.';

  @override
  String get setFileQuota => 'Espacio por persona, MB';

  @override
  String get setFileQuotaHelp =>
      'Cuántos archivos en total puede subir una persona. 0 significa sin límite.';

  @override
  String get setDiskReserve => 'Espacio libre a reservar, MB';

  @override
  String get setDiskReserveHelp =>
      'Cuando queda menos, no se aceptan archivos nuevos, pero los mensajes siguen funcionando. 0 significa sin reserva.';

  @override
  String get setStun => 'Servidores STUN';

  @override
  String get setStunHelp =>
      'Ayudan a enviar archivos directamente, host:port separados por comas. Vacío: solo la red local.';

  @override
  String get setAdmins => 'Admins del servidor';

  @override
  String get setAdminsHelp =>
      'Nombres separados por comas. Vacío: el primer usuario registrado.';

  @override
  String get setTelegramToken => 'Token del bot de Telegram';

  @override
  String get setTelegramTokenHelp =>
      'Permite importar paquetes de stickers por enlace. El token lo da @BotFather.';

  @override
  String get setTelegramProxy => 'Proxy para Telegram';

  @override
  String get setTelegramProxyHelp =>
      'Si el servidor no puede acceder a Telegram: socks5h://host:port o http://host:port.';

  @override
  String get setTelegramShare => 'Stickers para otros servidores';

  @override
  String get setTelegramShareHelp =>
      'Descargar paquetes de Telegram para servidores que no pueden acceder a él.';

  @override
  String get setSeeds => 'Primeros servidores conocidos';

  @override
  String get setSeedsHelp =>
      'A través de ellos el servidor conoce a los demás. Dominios separados por comas.';

  @override
  String get setFederation => 'Conexión con otros servidores';

  @override
  String get setFederationHelp =>
      'Sin ella solo se puede chatear dentro de este servidor.';

  @override
  String get setFederationDeny => 'Servidores prohibidos';

  @override
  String get setFederationDenyHelp => 'Dominios separados por comas.';

  @override
  String get setFederationAllow => 'Solo estos servidores';

  @override
  String get setFederationAllowHelp =>
      'Si no está vacío, solo hay conexión con ellos. Dominios separados por comas.';

  @override
  String get setTrusted => 'Servidores de confianza';

  @override
  String get setTrustedHelp =>
      'Tus otros servidores. Entre servidores de confianza no hay límites de solicitudes, son la primera opción para las copias de respaldo y comparten stickers de Telegram. Indica también este servidor en ellos. Dominios separados por comas.';

  @override
  String get setFederationPeers => 'Mostrar los servidores conocidos';

  @override
  String get setFederationPeersHelp =>
      'Ayuda a otros servidores y a personas nuevas a encontrar la red.';

  @override
  String get setMirrors => 'Guardar copias de cuentas ajenas';

  @override
  String get setMirrorsHelp =>
      'El servidor se convierte en respaldo para personas de otros servidores. Las copias están cifradas.';

  @override
  String get setRelay => 'Relé para ordenadores domésticos';

  @override
  String get setRelayHelp =>
      'Abre a internet los servidores que funcionan en ordenadores de casa.';

  @override
  String get setRelayDomain => 'Dominio del relé';

  @override
  String get setRelayDomainHelp => 'Vacío: el dominio del servidor.';

  @override
  String get setRelayMax => 'Servidores a través del relé';

  @override
  String get setRelayMaxHelp =>
      'Cuántos servidores domésticos pueden funcionar a la vez.';

  @override
  String get setDirectory => 'Lista de servidores abiertos';

  @override
  String get setDirectoryHelp =>
      'Publicar una lista firmada de servidores con registro abierto.';

  @override
  String get setReportsTo => 'Quién recibe los avisos';

  @override
  String get setReportsToHelp =>
      'Un nombre en este servidor o una dirección nombre@dominio. Cualquiera de aquí puede escribir a esta persona y solo ella puede leer los avisos. Vacío: un aviso solo se puede guardar en un archivo.';

  @override
  String get setCallMbit => 'Canal para llamadas, Mbit/s';

  @override
  String get setCallMbitHelp =>
      'Las transmisiones que pasan por el servidor lo comparten y bajan la calidad antes de que se llene. 0: sin límite.';

  @override
  String get setExtensions => 'Catálogo de extensiones';

  @override
  String get setExtensionsHelp =>
      'Aquí la gente publica sus extensiones para todos.';

  @override
  String get languageTitle => 'Idioma';

  @override
  String get languageSystem => 'Como en el sistema';

  @override
  String get languagePick => 'Elige tu idioma';

  @override
  String get serversImageHelper =>
      'Déjalo vacío para usar el servidor ya preparado';

  @override
  String get languageName => 'Español';

  @override
  String get languageContinue => 'Continuar';

  @override
  String get decimalPoint => ',';

  @override
  String get monthsShort => 'ene,feb,mar,abr,may,jun,jul,ago,sept,oct,nov,dic';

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
    return '«$text»';
  }

  @override
  String get inviteOnceText =>
      'Cada enlace sirve para una persona: se registra con él y aparece enseguida en tus contactos. Quienes invites no podrán invitar a otros.';

  @override
  String get inviteOnceAdminText =>
      'Cada enlace sirve para una persona: se registra con él y aparece enseguida en tus contactos. Quienes invites podrán invitar a otros igual, pero sus invitados no.';

  @override
  String get inviteOnceCreate => 'Crear un enlace de un solo uso';

  @override
  String get inviteOnceUnused => 'Sin usar';

  @override
  String get inviteOnceDelete => 'Anular el enlace';

  @override
  String get inviteOnceLimit =>
      'Demasiados enlaces sin usar. Anula los que no necesites';

  @override
  String get inviteContactText =>
      'El enlace os añade mutuamente si tu amigo ya tiene cuenta. Solo el administrador y las personas que él invitó pueden traer gente nueva a este servidor.';

  @override
  String updateTitle(String version) {
    return 'Versión $version disponible';
  }

  @override
  String updateText(String version) {
    return 'Tienes la $version. La actualización tarda menos de un minuto y la aplicación se reinicia sola.';
  }

  @override
  String get updateCall => 'Estás en una llamada: se interrumpirá.';

  @override
  String get updateLater => 'Usar esta versión';

  @override
  String get updateNow => 'Actualizar';

  @override
  String updateDownloading(int percent) {
    return 'Descargando: $percent %';
  }

  @override
  String updateBar(String version) {
    return 'Hay una versión nueva: $version';
  }

  @override
  String get updateCheck => 'Buscar actualizaciones';

  @override
  String get updateChecking => 'Buscando actualizaciones…';

  @override
  String get updateLatest => 'Tienes la última versión';

  @override
  String updateVersion(String version) {
    return 'Versión $version';
  }

  @override
  String get updateFailed =>
      'No se pudo actualizar. Inténtalo de nuevo o descarga la versión nueva del sitio y descomprímela sobre esta.';

  @override
  String get updateOpenPage => 'Abrir el sitio';

  @override
  String get pickTitle => 'Cuándo enviar';

  @override
  String get pickTime => 'Hora';

  @override
  String get pickTimeWrong => 'Por ejemplo, 18:30';

  @override
  String get settingHighPassSlope => 'Pendiente del corte';

  @override
  String hertz(String value) {
    return '$value Hz';
  }

  @override
  String milliseconds(String value) {
    return '$value ms';
  }

  @override
  String get settingMicEq => 'Ecualizador';

  @override
  String get settingMicEqDescription =>
      'Muestra qué frecuencias capta ahora el micrófono y permite bajar las que sobran.';

  @override
  String get micEqSound => 'Micrófono';

  @override
  String get micEqResult => 'Lo que oyen los demás';

  @override
  String get micEqNoise => 'Ruido constante';

  @override
  String get micEqHint =>
      'Pulsa en el gráfico para añadir un punto y arrástralo: hacia abajo la frecuencia suena más baja, hacia arriba más alta. La rueda sobre un punto cambia su anchura y un doble clic lo elimina.';

  @override
  String get micEqWidth => 'Anchura';

  @override
  String get micEqRemove => 'Eliminar el punto';

  @override
  String get micEqClear => 'Eliminar todos los puntos';

  @override
  String get addressCopied => 'Dirección copiada';

  @override
  String get profilePhoto => 'Foto de perfil';

  @override
  String get profileNickname => 'Apodo';

  @override
  String get profileNicknameEmoji => 'Añadir un emoji';

  @override
  String get profileShowRealName => 'Mostrar nombre y apellido';

  @override
  String get profileShowRealNameHint =>
      'Los ven todos: en chats, grupos y búsqueda.';

  @override
  String get profileNameLook => 'Aspecto del nombre';

  @override
  String get profileNamePreview => 'Los demás ven';

  @override
  String get settingsSectionHotkeys => 'Atajos de teclado';

  @override
  String get hotkeysNote =>
      'Una letra o un número solos no funcionan mientras escribes.';

  @override
  String get hotkeysShareNote =>
      'Las combinaciones con Ctrl o Alt y las teclas F1–F12 también funcionan sobre otros programas: voz y transmisión durante una llamada, dibujo mientras compartes la pantalla y las del sistema siempre.';

  @override
  String get hotkeyNone => 'Sin asignar';

  @override
  String get hotkeyPress => 'Pulsa una tecla…';

  @override
  String get hotkeyRemove => 'Quitar la tecla';

  @override
  String get hotkeyHold => 'Mientras se mantiene';

  @override
  String get hotkeyToggle => 'Activar y desactivar';

  @override
  String get hotkeysModeNote =>
      'Una tecla funciona mientras la mantienes pulsada o como interruptor. Mientras mantienes la tecla del micrófono, este funciona al revés: si está apagado, se enciende hasta que la sueltas.';

  @override
  String get stickerSend => 'Enviar';

  @override
  String get peopleAdd => 'Añadir personas';

  @override
  String get peopleAdded => 'Añadido';

  @override
  String get peopleAllInside => 'Todos tus contactos ya están aquí';

  @override
  String get peopleNoContacts => 'Aún no tienes contactos';

  @override
  String get peopleFromContacts => 'De tus contactos';

  @override
  String get peopleByLink => 'Con un enlace';

  @override
  String get accountDeletedName => 'Cuenta eliminada';

  @override
  String get chatPeerDeleted =>
      'Esta cuenta se eliminó. El chat es de solo lectura.';

  @override
  String get accountDelete => 'Eliminar cuenta';

  @override
  String get accountDeleteHint =>
      'Para siempre y en todos los dispositivos. No se puede recuperar.';

  @override
  String accountDeleteText(String address) {
    return 'Se borrarán tu perfil, contactos, ajustes, claves y mensajes guardados, y nadie podrá volver a usar el nombre $address.\n\nLa gente conservará los chats contigo, pero no podrá escribir en ellos. Tus grupos y servidores pasarán al administrador principal o, si no lo hay, al miembro más antiguo; los que no tengan a nadie más se eliminarán.';
  }

  @override
  String get accountDeleteErase =>
      'Borrar también todos mis mensajes y archivos para todos';

  @override
  String get accountDeleteEraseHint =>
      'Si no, quedarán firmados como «Cuenta eliminada». Los servidores apagados lo harán al volver. Lo que la gente guardó en su ordenador se queda.';

  @override
  String get accountDeleteOld =>
      'El servidor es demasiado antiguo. Actualízalo primero.';

  @override
  String get callToGrid => 'Reducir junto a los demás';

  @override
  String get callSideBySide => 'Lado a lado';

  @override
  String get callStripHide => 'Ocultar a los demás';

  @override
  String get callStripShow => 'Mostrar a los demás';

  @override
  String get spaceInviteTitle => 'Invitación a un servidor';

  @override
  String get spaceInviteOpen => 'Abrir servidor';

  @override
  String get spaceInviteSent => 'Invitación enviada';

  @override
  String proposalForward(String name) {
    return 'No conoces a esta persona: la invitación se envió a $name, que puede reenviarla';
  }

  @override
  String get msgSelectText => 'Seleccionar texto';

  @override
  String get attachMedia => 'Foto o vídeo';

  @override
  String get attachFile => 'Archivo';

  @override
  String get callChannel => 'Llamada en curso';

  @override
  String get voiceRecord => 'Grabar un mensaje de voz';

  @override
  String get voiceNoMicrophone =>
      'El micrófono no funciona. Compruebe que está conectado y que las aplicaciones pueden usarlo.';

  @override
  String get voiceTextShow => 'A texto';

  @override
  String get voiceTextHide => 'Ocultar';

  @override
  String get voiceTextReading => 'Convirtiendo a texto…';

  @override
  String get voiceTextNone => '(No se ha reconocido el habla)';

  @override
  String speechDownloading(String done, String size) {
    return 'Descargando el reconocimiento de voz, $done de $size';
  }

  @override
  String get speechDownloadFailed =>
      'No se pudo descargar el reconocimiento de voz. Compruebe Internet e inténtelo de nuevo.';

  @override
  String get settingsSectionVoiceMessages => 'Mensajes de voz';

  @override
  String get settingShowVoiceText => 'Mostrar el texto enseguida';

  @override
  String get settingShowVoiceTextDescription =>
      'Los mensajes de voz se convierten en texto al abrir un chat.';

  @override
  String get speechTitle => 'Reconocimiento de voz';

  @override
  String speechHere(String size) {
    return 'Descargado, $size.';
  }

  @override
  String speechLater(String size) {
    return 'Sin descargar. Se descargará con el primer texto, $size.';
  }

  @override
  String get speechNote =>
      'El texto se crea en su dispositivo: la grabación no se envía a ninguna parte y la otra persona no lo ve. Idiomas: ruso, ucraniano e inglés.';

  @override
  String get videoNote => 'Mensaje de vídeo';

  @override
  String get videoNoteRecord => 'Grabar un mensaje de vídeo';

  @override
  String get videoNoteStart => 'Empezar a grabar';

  @override
  String get videoNoteStop => 'Detener';

  @override
  String get videoNoteAgain => 'Grabar de nuevo';

  @override
  String videoNoteUpTo(String time) {
    return 'hasta $time';
  }

  @override
  String get videoNoteIdle => 'Aún no se está grabando';

  @override
  String get videoNoteGoing => 'Grabando';

  @override
  String get videoNoteCheck => 'Míralo antes de enviarlo';

  @override
  String get videoNoteFailed =>
      'No se pudo grabar el vídeo. Comprueba la cámara y el micrófono.';

  @override
  String get sharedVoice => 'Voz';

  @override
  String get voiceMessage => 'Mensaje de voz';

  @override
  String get voiceHold => 'Mantén pulsado para grabar; luego escucha y envía';

  @override
  String get voiceSlide => 'Izquierda: cancelar';

  @override
  String get voiceDenied => 'Permite el micrófono en los ajustes del teléfono';

  @override
  String get attachCamera => 'Cámara';

  @override
  String get settingStayConnected => 'Seguir conectado al cerrar';

  @override
  String get settingStayConnectedDescription =>
      'Los mensajes y las llamadas llegan aunque Koksha esté cerrada. El sistema muestra una línea silenciosa y la batería se gasta un poco más rápido.';

  @override
  String get connectionActive => 'Koksha está conectada';

  @override
  String get connectionChannel => 'Conexión';

  @override
  String get ringChannel => 'Llamadas entrantes';

  @override
  String get micCalWeak =>
      'El micrófono suena muy bajo. Koksha lo amplifica, pero el sonido será más limpio si subes su nivel en los ajustes del sistema o en la tarjeta de sonido.';

  @override
  String get micCalOverload =>
      'El micrófono suena demasiado fuerte y el sonido se satura. Baja su nivel en los ajustes del sistema o en la tarjeta de sonido y calibra de nuevo.';

  @override
  String get chatSearch => 'Buscar en este chat';

  @override
  String get chatSearchOlder => 'Resultado anterior';

  @override
  String get chatSearchNewer => 'Resultado más reciente';

  @override
  String get chatSearchList => 'Todos los resultados';

  @override
  String get chatSearchFromAnyone => 'De: cualquiera';

  @override
  String chatSearchFrom(String name) {
    return 'De: $name';
  }

  @override
  String get chatSearchSender => 'Mensajes de quién';

  @override
  String get chatSearchAnyone => 'Cualquiera';

  @override
  String get chatSearchAnyDate => 'Cualquier fecha';

  @override
  String get chatSearchDates => 'Mensajes de qué días';

  @override
  String get chatSearchDatesHint => 'Pulsa un día, o el primero y el último.';

  @override
  String get chatSearchFailed =>
      'No se pudieron revisar los mensajes anteriores.';

  @override
  String chatSearchCount(int index, String count) {
    return '$index de $count';
  }

  @override
  String get chatMedia => 'Multimedia y archivos';

  @override
  String get chatMediaTitle => 'Multimedia, archivos y enlaces';

  @override
  String updateTextPhone(String version, String size) {
    return 'Tienes la $version. Se descargarán $size y luego Android pedirá instalarla.';
  }

  @override
  String get updateFailedPhone =>
      'No se pudo actualizar. Inténtalo de nuevo o descarga la nueva versión del sitio.';

  @override
  String get settingsAdvanced => 'Ajustes avanzados';

  @override
  String get settingMicDeessDescription =>
      'Atenúa los sonidos sibilantes que molestan; el resto de la voz no cambia.';

  @override
  String get micSampleRecord => 'Grabar una muestra';

  @override
  String get micSampleAgain => 'Volver a grabar la muestra';

  @override
  String get micSampleRecording =>
      'Habla 10 segundos como en una llamada: primero con tu voz normal, luego una frase susurrando y otra en voz alta.';

  @override
  String get micSampleBroken =>
      'No se pudo reproducir la muestra. Grábala de nuevo.';

  @override
  String get micPresetStop => 'Parar';

  @override
  String get micPresetNatural => 'Natural';

  @override
  String get micPresetEven => 'Uniforme';

  @override
  String get micPresetStudio => 'Locutor de radio';

  @override
  String get micPresetNoisy => 'Habitación ruidosa';

  @override
  String get startFailed => 'Koksha no pudo iniciarse';

  @override
  String startFailedText(String file) {
    return 'Instala la última versión sobre esta: tu cuenta y tus chats se conservan. Si no ayuda, el motivo está en el registro: $file';
  }

  @override
  String get rackModuleOn => 'Activar';

  @override
  String get rackModuleOff => 'Desactivar';

  @override
  String get rackPreset => 'Preajuste';

  @override
  String get rackPresetChanged => 'Cambiado a mano';

  @override
  String get rackPresetClean => 'Desde cero';

  @override
  String get rackPresetSave => 'Guardar como preajuste';

  @override
  String get rackPresetName => 'Nombre del preajuste';

  @override
  String get rackPresetDelete => 'Eliminar el preajuste';

  @override
  String get rackSave => 'Guardar';

  @override
  String get rackCompare => 'Comparar dos versiones';

  @override
  String get rackSamplePlay => 'Reproducir mi muestra';

  @override
  String get rackSampleNote =>
      'La muestra suena con el procesado actual, así que cada cambio se oye al instante. Se queda en este ordenador.';

  @override
  String get rackInput => 'Entrada';

  @override
  String get rackOutput => 'Salida';

  @override
  String rackDelay(String value) {
    return 'El procesado añade $value de retardo.';
  }

  @override
  String get rackGate => 'Puerta';

  @override
  String get rackGateNote =>
      'Por debajo del umbral (la marca en la barra de nivel de arriba) el micrófono baja de volumen.';

  @override
  String get rackDeesser => 'De-esser';

  @override
  String get rackThreshold => 'Umbral';

  @override
  String get rackReduce => 'Reducción';

  @override
  String get rackSilence => 'silencio';

  @override
  String get rackHold => 'Retención';

  @override
  String get rackAttack => 'Ataque';

  @override
  String get rackRelease => 'Relajación';

  @override
  String get rackRatio => 'Ratio';

  @override
  String get rackKnee => 'Codo';

  @override
  String get rackMakeup => 'Ganancia';

  @override
  String get rackCeiling => 'Techo';

  @override
  String get rackFrequency => 'Frecuencia';

  @override
  String get extTitle => 'Extensiones';

  @override
  String get extHint =>
      'Pequeños programas que cambian el aspecto y el comportamiento de Koksha. Cada uno funciona por separado y solo puede hacer lo que le has permitido.';

  @override
  String get extOfficial => 'Oficiales';

  @override
  String get extOwn => 'Propias';

  @override
  String get extPublic => 'De la gente';

  @override
  String get extOwnEmpty =>
      'Aquí aparecerán las extensiones de tus archivos. Solo tú las ves.';

  @override
  String get extFromFile => 'Instalar desde un archivo';

  @override
  String get extGuide => 'Guía para crear la tuya';

  @override
  String get extHeld =>
      'El inicio anterior falló, así que las extensiones están detenidas.';

  @override
  String get extHeldRelease => 'Activar de nuevo';

  @override
  String extAsk(String name) {
    return '¿Permitir «$name»?';
  }

  @override
  String get extAllow => 'Permitir';

  @override
  String get extPermLook =>
      'Cambiar colores, fuente y fondo, mostrar efectos sobre la aplicación';

  @override
  String get extPermVoice =>
      'Cambiar desde dónde se oye tu voz en las llamadas. No recibe el sonido';

  @override
  String get extPermControl =>
      'Cambiar el aspecto y la calidad del control remoto y recibir sus cifras: retardo, tamaño, velocidad. No puede iniciar el control, pulsar nada ni ver la imagen';

  @override
  String get extPermAction =>
      'Recibir un mensaje cuando pulsas su opción en el menú de ese mensaje';

  @override
  String get extPermRead => 'Leer los mensajes nuevos en los chats que elijas';

  @override
  String get extPermReact =>
      'Poner reacciones en tu nombre en los chats que elijas';

  @override
  String get extPermSend =>
      'Enviar mensajes en tu nombre en los chats que elijas';

  @override
  String extPermHosts(String hosts) {
    return 'Acceder a estos sitios: $hosts';
  }

  @override
  String get extPermNone =>
      'Nada especial: solo sus propias ventanas y ajustes';

  @override
  String get extPermLeak =>
      'Lee chats y usa internet, así que el texto de los chats elegidos puede llegar a esos sitios. Elige con cuidado.';

  @override
  String get extPermNever =>
      'Las extensiones nunca reciben contraseñas, claves, archivos, la lista de chats ni los chats secretos.';

  @override
  String extProblem(String text) {
    return 'Se desactivó sola: $text';
  }

  @override
  String get extWantsMore =>
      'La versión nueva necesita otros permisos. Actívala para verlos.';

  @override
  String get extNoChats => 'Elige los chats en los que funciona';

  @override
  String get extOptions => 'Opciones';

  @override
  String get extBack => 'Todas las extensiones';

  @override
  String get extChats => 'Dónde funciona';

  @override
  String get extAllChats => 'En todos los chats';

  @override
  String get extChooseChats => 'Elegir chats';

  @override
  String extChatsCount(int count) {
    return 'Elegidos: $count';
  }

  @override
  String get extRights => 'Permisos';

  @override
  String get extJournal => 'Qué ha hecho';

  @override
  String get extJournalEmpty => 'Nada todavía';

  @override
  String extJournalFetch(String text) {
    return 'Petición a $text';
  }

  @override
  String extJournalSend(String text) {
    return 'Mensaje en: $text';
  }

  @override
  String extJournalReact(String text) {
    return 'Reacción $text';
  }

  @override
  String extJournalError(String text) {
    return 'Error: $text';
  }

  @override
  String get extRemove => 'Eliminar';

  @override
  String extRemoveAsk(String name) {
    return '¿Eliminar «$name» con todo lo que ha guardado?';
  }

  @override
  String extVersion(String version) {
    return 'Versión $version';
  }

  @override
  String extWindowOf(String name) {
    return 'Ventana de la extensión «$name».';
  }

  @override
  String get extWindowSecrets => 'No escribas contraseñas aquí.';

  @override
  String extVia(String name) {
    return 'con «$name»';
  }

  @override
  String get extActionRefused => 'Este mensaje no se entrega a las extensiones';

  @override
  String get extAnyone => 'Cualquiera';

  @override
  String get extNoteClose => 'Ocultar';

  @override
  String errorExtension(String message) {
    return 'La extensión falló: $message';
  }

  @override
  String get extGuideSaved =>
      'La guía está guardada. Dale el archivo a Claude y di qué extensión quieres.';

  @override
  String get extCatalogue => 'Catálogo';

  @override
  String get extCatalogueHint =>
      'Las han hecho otras personas. Koksha comprueba que el archivo lo publicó su autor, pero nadie ha revisado el código: fíjate en los permisos que pide.';

  @override
  String get extCatalogueNone =>
      'Tu servidor no tiene catálogo de extensiones.';

  @override
  String get extCatalogueEmpty =>
      'Aún no hay nada. Instala la tuya desde un archivo y publícala en su página.';

  @override
  String get extCatalogueSearch => 'Buscar una extensión';

  @override
  String get extPublicEmpty =>
      'Aquí aparecerán las extensiones de otras personas que instales.';

  @override
  String get extNothingFound => 'No se encontró nada';

  @override
  String get extInstall => 'Instalar';

  @override
  String get extInstalled => 'Instalada';

  @override
  String extUpdateTo(String version) {
    return 'Actualizar a $version';
  }

  @override
  String get extWithdrawn =>
      'El administrador del servidor la ha retirado por dañina. Ya no se ejecuta.';

  @override
  String get extPublish => 'Publicar para todos';

  @override
  String get extPublishText =>
      'El archivo y tu dirección los verán las personas de tu servidor y de los servidores conectados. Podrán publicar versiones nuevas tú y los ayudantes que elijas.';

  @override
  String get extPublishAs => 'Como';

  @override
  String get extPublishMine => 'Mi extensión';

  @override
  String extPublishFor(String name) {
    return 'Versión nueva para $name';
  }

  @override
  String get extPublishDone => 'Publicada';

  @override
  String get extPublishOld =>
      'Esta versión u otra más nueva ya está publicada. Sube «version» en el archivo.';

  @override
  String extPublishRefused(String text) {
    return 'El servidor no la aceptó: $text';
  }

  @override
  String get extHelpers => 'Ayudantes';

  @override
  String extHelpersText(String name) {
    return 'Pueden publicar versiones nuevas de «$name». Solo tú puedes retirarla del catálogo y cambiar los ayudantes.';
  }

  @override
  String get extHelpersSearch => 'Nombre o dirección';

  @override
  String get extUnpublish => 'Quitar del catálogo';

  @override
  String extUnpublishAsk(String name) {
    return '¿Quitar «$name» del catálogo? Quienes ya la tienen la conservarán.';
  }

  @override
  String get extWithdraw => 'Retirar por dañina';

  @override
  String extWithdrawAsk(String name) {
    return '¿Retirar «$name»? Se desactivará para todos en este servidor y no se podrá volver a publicar aquí.';
  }

  @override
  String get cameraFlip => 'Cámara frontal o trasera';

  @override
  String get themeGroupCall => 'Llamada';

  @override
  String get themeElStage => 'Zona de la llamada';

  @override
  String get themeElStageTile => 'Recuadro del participante';

  @override
  String get themeElHeader => 'Cabecera del chat';

  @override
  String get themeElTitleBar => 'Barra de título de la ventana';

  @override
  String get themeElOnTitleBar => 'Texto de la barra de título';

  @override
  String get themeElBubbleTextMine => 'Texto de los mensajes propios';

  @override
  String get micMonitor => 'Monitorización';

  @override
  String get micListenAlone =>
      'Ahora los demás en la llamada no te oyen: tu micrófono está apagado para ellos.';

  @override
  String get micMonitorOn =>
      'Te oyes, y los demás en la llamada te oyen como siempre.';

  @override
  String get rackModuleIsOff => 'Apagado';

  @override
  String get lagTitle => 'Retraso de la transmisión';

  @override
  String get lagMine => 'Mi transmisión';

  @override
  String get lagEncoding => 'Compresión';

  @override
  String get lagQueue => 'Espera de envío';

  @override
  String get lagWay => 'Camino por el servidor';

  @override
  String get lagWayDirect => 'Camino directo';

  @override
  String get lagBuffer => 'Búfer';

  @override
  String get lagDecoding => 'Descompresión';

  @override
  String get lagControl => 'Control: de la mano a la imagen';

  @override
  String get lagInput => 'Orden: red';

  @override
  String get lagApps => 'Orden: ambas aplicaciones';

  @override
  String get lagDoing => 'Ejecución allí';

  @override
  String get lagBack => 'Imagen de vuelta';

  @override
  String get lagInputLost => 'Movimientos perdidos';

  @override
  String get lagPicture => 'Imagen';

  @override
  String get lagSize => 'Tamaño';

  @override
  String get lagSpeed => 'Velocidad';

  @override
  String lagMbps(String speed) {
    return '$speed Mbit/s';
  }

  @override
  String get lagFreezes => 'Congelaciones';

  @override
  String get lagUnknown =>
      'El otro lado tiene una versión antigua: su parte no se conoce.';

  @override
  String get peopleHistory =>
      'Mostrar los mensajes anteriores a los nuevos miembros';

  @override
  String get timelineClosed =>
      'Los mensajes anteriores se abrirán cuando esté en línea alguien que los tenga.';

  @override
  String get msgEarlier => 'Mensaje anterior';

  @override
  String get settingsSectionStream => 'Transmisión';

  @override
  String get settingsVideo => 'Cámara y transmisión';

  @override
  String get settingsPersonal => 'Personalización';

  @override
  String get settingsGeneral => 'General';

  @override
  String get settingsProtection => 'Seguridad y privacidad';

  @override
  String get hotkeysVoice => 'Voz';

  @override
  String get hotkeysDrawing => 'Dibujo';

  @override
  String get hotkeysSystem => 'Sistema y notificaciones';

  @override
  String get hotkeyMic => 'Micrófono';

  @override
  String get hotkeyDeafen => 'Micrófono y auriculares';

  @override
  String get hotkeyStream => 'Iniciar o detener la transmisión';

  @override
  String get hotkeyStreamPicture => 'Imagen de la transmisión';

  @override
  String get hotkeyStreamSound => 'Sonido de la transmisión';

  @override
  String get hotkeyWindow => 'Mostrar u ocultar la ventana';

  @override
  String fileSavedSize(String size) {
    return '$size · guardado';
  }

  @override
  String get fileGone => 'El archivo ya no está ahí';

  @override
  String get voiceVersion => 'Versión del procesamiento';

  @override
  String get voiceNew => 'New';

  @override
  String get settingMicClicks => 'Eliminar clics del ratón y del teclado';

  @override
  String get settingMicClicksDescription =>
      'Reconoce la voz y silencia todo lo demás. Entre palabras no se oye nada; al hablar, los clics suenan más bajo. La voz puede sonar un poco menos natural.';

  @override
  String get settingAutoGain => 'Ganancia automática';

  @override
  String get settingAutoGainMemory =>
      'Mantiene la voz a un mismo volumen y recuerda la ganancia adecuada para cada micrófono';

  @override
  String get settingNoiseSuppressionDescription =>
      'Elimina el ruido de fondo: ventiladores, teclado, calle';

  @override
  String get voiceLegacy => 'Legacy';

  @override
  String get voiceLevel => 'Procesamiento de la voz';

  @override
  String get voiceLevelNone => 'Ninguno';

  @override
  String get voiceLevelUsual => 'Estándar';

  @override
  String get voiceLevelMost => 'Máximo';

  @override
  String get voiceLevelNoneNote =>
      'El sonido va tal cual. Para quien ya tiene un buen micrófono y una habitación silenciosa.';

  @override
  String get voiceLevelUsualNote =>
      'Elimina el ruido e iguala el volumen. La voz suena natural. Adecuado para la mayoría.';

  @override
  String get voiceLevelMostNote =>
      'Elimina el ruido e iguala el volumen con más fuerza. Para una habitación ruidosa.';

  @override
  String get voiceStrengthOff => 'No';

  @override
  String get voiceStrengthOn => 'Sí';

  @override
  String get voiceStrengthMost => 'Máx';

  @override
  String get voiceVolume => 'Volumen de la voz';

  @override
  String get voiceVolumeNote => 'Funciona junto con el volumen automático.';

  @override
  String get voiceNoise => 'Supresión de ruido';

  @override
  String get voiceNoiseNote =>
      'Elimina el ruido de la habitación, los ventiladores y otros sonidos. Es lo que más carga el ordenador.';

  @override
  String get voiceEven => 'Compresión';

  @override
  String get voiceEvenNote =>
      'Baja las palabras fuertes para que el habla suene más uniforme.';

  @override
  String get voiceClicks => 'Clics del teclado y del ratón';

  @override
  String get voiceClicksNote => 'Elimina el sonido de las teclas y los clics.';

  @override
  String get voiceWithNoise => 'Funciona junto con la supresión de ruido.';

  @override
  String get voiceDeclip => 'Corrección de la saturación';

  @override
  String get voiceDeclipNote =>
      'Restaura los picos cortados de la onda si el micrófono está demasiado alto.';

  @override
  String get voiceGain => 'Volumen automático';

  @override
  String get voiceGainNote =>
      'Se te oye igual de alto con cualquier micrófono. El volumen en los ajustes del sistema no cambia.';

  @override
  String get voiceSilence => 'Silencio entre palabras';

  @override
  String get voiceSilenceNote =>
      'Silencia los restos del fondo mientras callas.';

  @override
  String get voiceReset => 'Restablecer';

  @override
  String get voiceListenNote =>
      'Mejor con auriculares. «Oírme» apaga tu micrófono para los demás en la llamada, «Monitorización» lo deja encendido. Te oyes ya procesado, por eso con un pequeño retardo.';

  @override
  String get voiceFormerOpen => 'Abrir';

  @override
  String get voiceExtOff =>
      'Activa la extensión y aquí aparecerán sus ajustes.';

  @override
  String get voiceBroken =>
      'La reducción de ruido neuronal no se ha iniciado, así que funciona la normal. Reinstala la aplicación.';

  @override
  String get voiceSlow =>
      'El ordenador no da abasto ahora, así que funciona la reducción de ruido normal. La neuronal volverá sola.';

  @override
  String get voiceSectionVolume => 'Volumen';

  @override
  String get phoneNoiseUsual => 'Normal';

  @override
  String get phoneNoiseNetwork => 'Neuronal';

  @override
  String get phoneNoiseOffNote => 'Se oye todo lo que hay a tu alrededor.';

  @override
  String get phoneNoiseUsualNote =>
      'Como antes: quita el ruido constante, por ejemplo un ventilador.';

  @override
  String get phoneNoiseNetworkNote =>
      'Igual que en la aplicación para ordenador: quita el ruido de la habitación y los sonidos ajenos. Gasta más batería. Si el teléfono no da abasto, vuelve solo a la normal.';

  @override
  String get phoneNoiseSlow =>
      'El teléfono no da abasto, así que ahora funciona la reducción de ruido normal.';

  @override
  String get phoneNoiseBroken =>
      'La neuronal no se ha iniciado, así que ahora funciona la reducción de ruido normal.';

  @override
  String get devicesTitle => 'Dispositivos';

  @override
  String devicesHint(String address) {
    return 'Dónde está abierto $address. Si no reconoces un dispositivo, cierra la sesión en él y cambia la contraseña.';
  }

  @override
  String get devicesThis => 'este dispositivo';

  @override
  String deviceLastSeen(String when) {
    return 'última conexión: $when';
  }

  @override
  String get devicesAlone => 'No está abierto en ningún otro sitio.';

  @override
  String get devicesEndAll => 'Cerrar en todos menos en este';

  @override
  String get devicesEndTitle => '¿Cerrar la sesión en ese dispositivo?';

  @override
  String devicesEndText(String name) {
    return 'Habrá que iniciar sesión de nuevo en «$name». Los chats se quedan en el servidor.';
  }

  @override
  String get devicesEndAllTitle => '¿Cerrar la sesión en todos los demás?';

  @override
  String get devicesEndAllText =>
      'Solo quedará este dispositivo. En los demás habrá que iniciar sesión de nuevo.';

  @override
  String get signInTitle => 'Acceso';

  @override
  String get passwordRowHint =>
      'Tras el cambio habrá que iniciar sesión de nuevo en los demás dispositivos.';

  @override
  String get passwordChange => 'Cambiar contraseña';

  @override
  String get passwordSubmit => 'Cambiar';

  @override
  String get passwordCurrent => 'Contraseña actual';

  @override
  String get passwordAgain => 'Contraseña nueva otra vez';

  @override
  String get passwordDiffers => 'Las contraseñas nuevas no coinciden.';

  @override
  String get passwordChangeNote =>
      'La frase de recuperación seguirá funcionando. En los demás dispositivos habrá que iniciar sesión de nuevo.';

  @override
  String get passwordChanged => 'Contraseña cambiada';

  @override
  String get helpTitle => 'Ayuda';

  @override
  String get reportTitle => 'Informar de un error o una idea';

  @override
  String get reportRowHint =>
      'Se puede adjuntar el registro de los últimos minutos.';

  @override
  String get reportOpen => 'Informar';

  @override
  String get reportBug => 'Error';

  @override
  String get reportIdea => 'Sugerencia';

  @override
  String get reportWhen => 'Cuándo ocurrió';

  @override
  String get reportFiveMinutes => '5 minutos';

  @override
  String get reportHalfHour => '30 minutos';

  @override
  String get reportHour => '1 hora';

  @override
  String get reportWhatBug => 'Qué ocurrió';

  @override
  String get reportWhatIdea => 'Qué mejorar';

  @override
  String get reportHintBug => 'Qué hacías y qué salió mal';

  @override
  String get reportHintIdea => 'Qué falta o qué es incómodo';

  @override
  String get reportShow => 'Ver lo que se enviará';

  @override
  String get reportHide => 'Ocultar el registro';

  @override
  String get reportNoteBug =>
      'Se enviarán la descripción, las versiones de la aplicación y del sistema y el registro. No contiene textos de mensajes ni contraseñas, las direcciones se sustituyen por *.';

  @override
  String get reportNoteIdea =>
      'Solo se enviarán la descripción y las versiones de la aplicación y del sistema, sin el registro.';

  @override
  String get reportNobody =>
      'En este servidor nadie recibe los informes. Puedes guardarlo en un archivo y entregarlo tú.';

  @override
  String get reportSave => 'Guardar en un archivo';

  @override
  String get reportSend => 'Enviar';

  @override
  String get reportSent => 'Enviado, gracias';

  @override
  String get reportSentHint =>
      'Si hacen falta detalles, te escribirán por mensaje directo.';

  @override
  String get reportAgain => 'Otro más';

  @override
  String get reportsTitle => 'Informes';

  @override
  String get reportsReceived => 'Informes recibidos';

  @override
  String get reportsReceivedHint =>
      'Solo tú ves esta línea: los informes de este servidor te llegan a ti.';

  @override
  String get reportsOpen => 'Abrir';

  @override
  String get reportsAll => 'Todos';

  @override
  String get reportsBugs => 'Errores';

  @override
  String get reportsIdeas => 'Sugerencias';

  @override
  String get reportsEmpty => 'Aún no hay nada';

  @override
  String get reportsPick => 'Seleccionar';

  @override
  String reportsPickAll(int n) {
    return 'Seleccionar todos ($n)';
  }

  @override
  String reportsPicked(int n) {
    return 'Seleccionados: $n';
  }

  @override
  String get reportsExportAll => 'Exportar todos';

  @override
  String reportsExportPicked(int n) {
    return 'Exportar seleccionados ($n)';
  }

  @override
  String get reportExport => 'Exportar';

  @override
  String get reportWrite => 'Escribir';

  @override
  String get reportJournal => 'Registro';

  @override
  String reportJournalFor(int n) {
    return 'Registro de $n min';
  }

  @override
  String get reportDelete => 'Eliminar';

  @override
  String get reportDeleteTitle => '¿Eliminar el informe?';

  @override
  String get reportDeleteText =>
      'Desaparecerá solo para ti, también del chat con esta persona.';

  @override
  String get serversOnVps => 'En un VPS';

  @override
  String get hostFailed => 'No se inició';

  @override
  String hostLineRelay(String domain) {
    return '$domain, por internet';
  }

  @override
  String hostLineLocal(String domain) {
    return '$domain, solo mi red';
  }

  @override
  String hostPortTaken(String port) {
    return 'El puerto $port está ocupado por otro programa. Koksha puede usar uno libre.';
  }

  @override
  String get hostTakeFreePort => 'Usar un puerto libre';

  @override
  String get hostPortHint => 'Elegir uno libre';

  @override
  String errorPortTaken(String port) {
    return 'El puerto $port está ocupado por otro programa. Escribe otro o deja el campo vacío.';
  }

  @override
  String get hostDelete => 'Eliminar';

  @override
  String get hostDeleteTitle => '¿Eliminar el servidor?';

  @override
  String hostDeleteText(String name) {
    return '«$name» y todo lo que contiene (cuentas, mensajes y archivos) se eliminará de este equipo. No se puede deshacer.';
  }

  @override
  String extSwitchOn(String name) {
    return '$name: activo';
  }

  @override
  String extSwitchPaused(String name) {
    return '$name: en pausa';
  }

  @override
  String get extWorks => 'Activo';

  @override
  String get extPaused => 'En pausa';

  @override
  String get extSwitchMore => 'Más extensiones';

  @override
  String get extShowSwitch => 'Mostrar el interruptor arriba';

  @override
  String get extShowSwitchPhone => 'Mostrar el interruptor en el menú lateral';

  @override
  String get extShowSwitchHint => 'Pone la extensión en pausa y la reanuda.';

  @override
  String get rackOrder => 'Orden del procesamiento';

  @override
  String get rackOrderReset => 'Restablecer el orden';

  @override
  String get rackOrderNote =>
      'Los módulos con puntos a la izquierda se pueden arrastrar. La reparación de la saturación siempre va primero y el limitador, al final.';

  @override
  String get rackMove => 'Arrastra para cambiar el orden';

  @override
  String get rackOwn =>
      'Solo funciona tu propio ajuste. Apaga 🎚️ arriba y volverá el procesamiento habitual. Tu ajuste se conserva.';

  @override
  String get rackCleaning => 'Limpieza y volumen';

  @override
  String get rackCleaningNote => 'Ruido, clics y el volumen de la voz.';

  @override
  String get rackNetwork => 'Red neuronal';

  @override
  String get rackWayFresh => 'Nuevo';

  @override
  String get rackWayFormer => 'Anterior';

  @override
  String get rackClean => 'Intensidad';

  @override
  String get rackEven => 'Uniformidad';

  @override
  String get rackTwoNoises =>
      'Hay dos reductores de ruido activos: la red neuronal y el de muestra. La voz puede sonar apagada.';

  @override
  String get rackClicksNeedNetwork =>
      'La forma nueva necesita la red neuronal. Sin ella solo funciona la anterior.';

  @override
  String get rackExport => 'Guardar en un archivo';

  @override
  String get rackImport => 'Cargar desde un archivo';

  @override
  String rackImported(String name) {
    return 'Preajuste «$name» cargado';
  }

  @override
  String get rackImportBroken =>
      'Esto no es un preajuste de micrófono de Koksha';

  @override
  String get rackIsThere =>
      'Los ajustes están en la sección «Voz y micrófono».';

  @override
  String get reportMenu => 'Informar de un error';

  @override
  String get compactMode => 'Modo compacto';

  @override
  String get compactExit => 'Ampliar la aplicación';

  @override
  String get callOpen => 'Abrir la llamada';

  @override
  String get clipToCorner => 'A la esquina';

  @override
  String get clipBack => 'Volver al chat';

  @override
  String get clipInCorner => 'Se reproduce en la esquina';

  @override
  String get voiceStop => 'Parar y escuchar';

  @override
  String get voiceDelete => 'Borrar la grabación';

  @override
  String get personTileCommon => 'Grupos en común';

  @override
  String get personTileCommonShort => 'En común';

  @override
  String get personTileSound => 'Sonido';

  @override
  String get personNoteMine => 'Mi nota';

  @override
  String personCommonWith(String name) {
    return 'En común con $name';
  }

  @override
  String get searchScope => 'Dónde y de quién buscar';

  @override
  String get searchWhere => 'Dónde';

  @override
  String get searchWho => 'De quién';

  @override
  String get searchInAll => 'En todas partes';

  @override
  String get searchInDirect => 'Chats personales';

  @override
  String get searchInGroups => 'Grupos';

  @override
  String get searchInServers => 'Servidores';

  @override
  String get searchInList => 'Chats y servidores';

  @override
  String get searchPlaceHint => 'Chat o servidor';

  @override
  String get searchFromMe => 'Yo';

  @override
  String get reportsAnyState => 'Todos';

  @override
  String get reportsState => 'Estado';

  @override
  String get reportWaiting => 'En espera';

  @override
  String get reportWorking => 'En curso';

  @override
  String get reportChecking => 'En revisión';

  @override
  String get reportPostponed => 'Aplazado';

  @override
  String get reportSolved => 'Resuelto';

  @override
  String get mentionedYou => 'Te han mencionado';

  @override
  String get mentionOnline => 'todos los que están en línea ahora';

  @override
  String get mentionHere => 'todos los que tienen acceso a este canal';

  @override
  String get mentionEveryone => 'todos los miembros';

  @override
  String get settingAway => 'Cuando Koksha está minimizado';

  @override
  String get awayPopups => 'Notificaciones emergentes';

  @override
  String get awayPopupsNote =>
      'Las muestra Koksha en la esquina de la pantalla, aunque las notificaciones de Windows estén desactivadas';

  @override
  String get awaySystem => 'Notificaciones de Windows';

  @override
  String get awaySystemNote =>
      'Las muestra el sistema y las guarda en su centro de notificaciones';

  @override
  String get awayShow => 'Mostrar';

  @override
  String get awayShowNote => 'Notificaciones del sistema';

  @override
  String get awayShowPhoneNote => 'Notificaciones del teléfono';

  @override
  String get awayNone => 'No mostrar';

  @override
  String get awayNoneNote =>
      'Quedan el sonido, el número de no leídos y el parpadeo en la barra de tareas';

  @override
  String get awayNonePhoneNote => 'Quedan el sonido y el número de no leídos';

  @override
  String get settingMentions => 'Menciones';

  @override
  String get settingMentionsMe => 'Me mencionan';

  @override
  String get settingMentionsMeDescription =>
      'Avisar aunque el chat esté silenciado.';

  @override
  String get settingMentionsAll => 'A todos: @online, @here, @everyone';

  @override
  String get settingMentionsAllDescription =>
      'Cuando se llama a todos a la vez.';

  @override
  String get roomMentionsMe => 'Menciones a mí';

  @override
  String get roomMentionsAll => 'Menciones a todos';

  @override
  String settingHideConnection(String title) {
    return 'Ocultar la notificación «$title»';
  }

  @override
  String settingHideConnectionDescription(String channel) {
    return 'Se abrirán los ajustes de Android: desactiva allí «$channel». Los mensajes y las llamadas seguirán llegando.';
  }

  @override
  String get settingHideConnectionOpen => 'Abrir';

  @override
  String get emojiCredit =>
      'Emojis: Noto Emoji de Google, licencias OFL 1.1 y CC BY 4.0';

  @override
  String get extPermDrawings =>
      'Mostrar los dibujos de tu transmisión a otros programas de este ordenador';

  @override
  String get obsOff => 'La extensión está desactivada, el enlace no funciona.';

  @override
  String get obsLink => 'Enlace para OBS';

  @override
  String get obsCopy => 'Copiar';

  @override
  String get obsCopied => 'Copiado';

  @override
  String get obsChange => 'Cambiar el enlace';

  @override
  String get obsLinkHint =>
      'El enlace solo funciona en este ordenador y no cambia por sí solo. Cámbialo si los espectadores lo han visto por accidente.';

  @override
  String get obsBusy =>
      'Otro programa ocupa la dirección de este enlace. Cambia el enlace y pega el nuevo en OBS.';

  @override
  String get obsHow => 'Cómo conectar';

  @override
  String get obsStep1 => 'En OBS añade una fuente «Navegador».';

  @override
  String get obsStep2 => 'Pega el enlace y pon el mismo tamaño que la emisión.';

  @override
  String get obsStep3 => 'Coloca la fuente encima de la captura de pantalla.';

  @override
  String get obsConnected => 'OBS está conectado';

  @override
  String get obsWaiting => 'OBS aún no está conectado';
}
