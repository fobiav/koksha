// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'l10n.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class L10nPt extends L10n {
  L10nPt([String locale = 'pt']) : super(locale);

  @override
  String get appName => 'Koksha';

  @override
  String get navChats => 'Conversas';

  @override
  String get navContacts => 'Contatos';

  @override
  String get navSettings => 'Configurações';

  @override
  String get navShowcase => 'Mostruário de componentes';

  @override
  String get fieldShowPassword => 'Mostrar ou ocultar a senha';

  @override
  String get fieldClear => 'Limpar';

  @override
  String get back => 'Voltar';

  @override
  String get close => 'Fechar';

  @override
  String get chatsTitle => 'Conversas';

  @override
  String get chatsEmpty =>
      'Ainda não há conversas. Encontre alguém em Contatos e escreva, ou crie um grupo.';

  @override
  String get chatPick => 'Escolha uma conversa à esquerda';

  @override
  String get chatSaved => 'Mensagens salvas';

  @override
  String get chatSavedHint => 'Notas e arquivos para você';

  @override
  String get chatUntitled => 'Sem nome';

  @override
  String get chatEmpty => 'Nenhuma mensagem';

  @override
  String get linkOffline =>
      'Sem conexão com o servidor. As mensagens serão enviadas quando ela voltar';

  @override
  String get linkConnecting => 'Conectando…';

  @override
  String get timelineEmpty =>
      'Ainda não há mensagens. Tudo o que você escreve é criptografado neste dispositivo.';

  @override
  String get timelineError => 'Não foi possível carregar as mensagens';

  @override
  String membersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count membros',
      one: '$count membro',
    );
    return '$_temp0';
  }

  @override
  String get typingDm => 'digitando…';

  @override
  String typingOne(String name) {
    return '$name está digitando…';
  }

  @override
  String typingMany(int count) {
    return '$count pessoas estão digitando…';
  }

  @override
  String get msgWaiting => 'Aguardando a chave de descriptografia…';

  @override
  String get msgUndecryptable => 'Não foi possível descriptografar a mensagem';

  @override
  String get msgRedacted => 'Mensagem excluída';

  @override
  String get msgMemberChange => 'Os membros mudaram';

  @override
  String get msgRoomRenamed => 'Grupo renomeado';

  @override
  String get msgUnsupported => 'Evento não suportado';

  @override
  String get msgFile => 'Arquivo';

  @override
  String get msgEdited => 'editada';

  @override
  String get msgFailed => 'não enviada';

  @override
  String get roomPin => 'Fixar';

  @override
  String get roomUnpin => 'Desafixar';

  @override
  String get roomMute => 'Silenciar';

  @override
  String get roomMuteHour => 'Por uma hora';

  @override
  String get roomMute8h => 'Por 8 horas';

  @override
  String get roomMuteDay => 'Por um dia';

  @override
  String get roomMuteForever => 'Para sempre';

  @override
  String get roomUnmute => 'Ativar notificações';

  @override
  String get roomMarkUnread => 'Marcar como não lida';

  @override
  String get roomMarkRead => 'Marcar como lida';

  @override
  String get personAliasNote => 'Apelido e nota';

  @override
  String get personAlias => 'Apelido (só você vê)';

  @override
  String get personNote => 'Nota (só você vê)';

  @override
  String get msgReply => 'Responder';

  @override
  String get msgReplyQuote => 'Responder com citação';

  @override
  String get msgForward => 'Encaminhar';

  @override
  String get msgSelect => 'Selecionar';

  @override
  String msgForwardedFrom(String name) {
    return 'Encaminhada de $name';
  }

  @override
  String get msgForwardTitle => 'Encaminhar para…';

  @override
  String get msgForwarded => 'Encaminhada';

  @override
  String msgSelectedCount(int count) {
    return 'Selecionadas: $count';
  }

  @override
  String get msgDeleteSelected => 'Excluir as mensagens selecionadas?';

  @override
  String get msgCopied => 'Copiado';

  @override
  String get fmtBold => 'Negrito';

  @override
  String get fmtItalic => 'Itálico';

  @override
  String get fmtUnderline => 'Sublinhado';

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
  String get msgCopySelected => 'Copiar a seleção';

  @override
  String get msgDelete => 'Excluir';

  @override
  String get msgDeleteForMe => 'Excluir para mim';

  @override
  String get msgDeleteForAll => 'Excluir para todos';

  @override
  String get msgRetry => 'Enviar novamente';

  @override
  String get msgDiscard => 'Excluir rascunho';

  @override
  String memberJoined(String name) {
    return '$name entrou no grupo';
  }

  @override
  String memberInvited(String name) {
    return '$name recebeu um convite';
  }

  @override
  String memberLeft(String name) {
    return '$name saiu do grupo';
  }

  @override
  String memberKicked(String name) {
    return '$name foi removido do grupo';
  }

  @override
  String roomRenamedTo(String who, String name) {
    return '$who mudou o nome do grupo para “$name”';
  }

  @override
  String get composerHint => 'Mensagem';

  @override
  String get composerSend => 'Enviar';

  @override
  String get composerAttach => 'Anexar um arquivo';

  @override
  String get composerEditing => 'Editando a mensagem';

  @override
  String composerReplyTo(String name, String text) {
    return 'Resposta a $name: $text';
  }

  @override
  String get fileSave => 'Salvar';

  @override
  String fileSaved(String path) {
    return 'Salvo: $path';
  }

  @override
  String get fileUnavailable => 'Arquivo indisponível';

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
  String get groupNew => 'Novo grupo';

  @override
  String get groupName => 'Nome';

  @override
  String get groupPick => 'Quem adicionar:';

  @override
  String get groupNoContacts =>
      'Ainda não há contatos. Você pode adicionar membros depois.';

  @override
  String get groupCreate => 'Criar';

  @override
  String get groupCantAdd =>
      'Só é possível adicionar pessoas dos seus contatos';

  @override
  String get groupLeave => 'Sair do grupo';

  @override
  String get membersTitle => 'Membros';

  @override
  String get membersAdd => 'Adicionar';

  @override
  String membersYou(String name) {
    return '$name (você)';
  }

  @override
  String get roleOwner => 'dono';

  @override
  String get roleAdmin => 'admin';

  @override
  String get contactsTitle => 'Contatos';

  @override
  String get contactsSearchHint => 'Nome ou nome@servidor';

  @override
  String get contactsNotFound => 'Ninguém encontrado';

  @override
  String get contactsAdd => 'Adicionar contato';

  @override
  String get contactsWrite => 'Escrever';

  @override
  String get contactsRequestSent => 'Pedido enviado';

  @override
  String get contactsIncoming => 'Querem adicionar você';

  @override
  String get contactsAccept => 'Aceitar';

  @override
  String get contactsDecline => 'Recusar';

  @override
  String get contactsList => 'Contatos';

  @override
  String get contactsEmpty =>
      'Ninguém aqui ainda. Encontre alguém pelo nome ou endereço e envie um pedido.';

  @override
  String get contactsOutgoing => 'Seus pedidos';

  @override
  String get contactsCancelRequest => 'Retirar';

  @override
  String get contactsBlocked => 'Bloqueados';

  @override
  String get contactsUnblock => 'Desbloquear';

  @override
  String get contactsRemove => 'Remover dos contatos';

  @override
  String get contactsBlock => 'Bloquear';

  @override
  String get contactsMore => 'Mais';

  @override
  String get contactsForbidden => 'Esta ação não está disponível';

  @override
  String get contactsNeedAccept =>
      'Você poderá escrever quando o pedido for aceito';

  @override
  String get authRegister => 'Criar conta';

  @override
  String get authLogin => 'Entrar';

  @override
  String get authCancel => 'Cancelar';

  @override
  String get authServer => 'Servidor';

  @override
  String get authServerHint => 'example.org';

  @override
  String get authServerOrLinkHint => 'example.org ou um link de convite';

  @override
  String get authServerApply => 'Pronto';

  @override
  String get authServerSearching => 'Procurando um servidor…';

  @override
  String authServerLine(String domain) {
    return 'Servidor: $domain';
  }

  @override
  String get authServerChange => 'Outro servidor';

  @override
  String get authUsername => 'Nome';

  @override
  String get authUsernameHint => 'Letras latinas, números, ponto, _ e -';

  @override
  String authAddressPreview(String address) {
    return 'Seu endereço: $address';
  }

  @override
  String get authInvite => 'Código de convite';

  @override
  String get authInviteHint => 'O dono do servidor fornece o código';

  @override
  String get authPassword => 'Senha';

  @override
  String get authPasswordWarning =>
      'A senha criptografa sua chave e nunca sai deste dispositivo. Não é possível recuperá-la, então guarde-a bem.';

  @override
  String get authCreate => 'Criar conta';

  @override
  String get authNameTaken => 'Este nome já está em uso';

  @override
  String get authInviteWrong =>
      'O código de convite está errado ou já foi usado';

  @override
  String get authBadInput => 'Verifique o nome e a senha';

  @override
  String get authLoginField => 'Nome ou endereço';

  @override
  String authLoginHint(String server) {
    return 'nome ou nome@$server';
  }

  @override
  String get authWrongPassword => 'Nome ou senha incorretos';

  @override
  String get accountsTitle => 'Contas';

  @override
  String accountsCurrent(String address) {
    return '$address · atual';
  }

  @override
  String get accountsSwitch => 'Trocar';

  @override
  String get accountsLogout => 'Sair';

  @override
  String get accountsAdd => 'Adicionar conta';

  @override
  String get errorInvalidUrl => 'Isso não parece um endereço de servidor';

  @override
  String get errorNetwork =>
      'O servidor não responde. Verifique o endereço e sua conexão com a internet';

  @override
  String get errorNotKoksha => 'Não há um servidor Koksha neste endereço';

  @override
  String errorApi(String code) {
    return 'O servidor retornou um erro: $code';
  }

  @override
  String get errorInvalidAddress =>
      'Nome inválido. Use letras latinas, números, ponto, _ e -';

  @override
  String get errorCrypto => 'Não foi possível descriptografar a chave da conta';

  @override
  String get errorRegistrationClosed =>
      'O cadastro está fechado neste servidor';

  @override
  String get errorNoServer =>
      'Nenhum servidor responde. Verifique sua conexão com a internet';

  @override
  String get errorIncompatible =>
      'A versão do servidor não é compatível com esta versão do aplicativo';

  @override
  String get errorRateLimited => 'Tentativas demais. Espere um pouco';

  @override
  String get errorUnavailable =>
      'O outro servidor não está respondendo agora. Tente mais tarde';

  @override
  String get errorUnauthorized => 'A sessão não é mais válida, entre novamente';

  @override
  String get errorGone => 'Esta conta mudou para outro servidor';

  @override
  String errorMovedTo(String address) {
    return 'Esta conta mudou. Novo endereço: $address';
  }

  @override
  String get errorStorage =>
      'Não foi possível abrir os dados neste dispositivo';

  @override
  String get errorIo => 'Não foi possível ler ou gravar o arquivo';

  @override
  String get errorSshAuth =>
      'O VPS recusou o usuário, a senha ou a chave. Precisa ser root ou um usuário com sudo';

  @override
  String get errorHostKeyChanged =>
      'A chave do VPS mudou desde o último acesso. Se você não reinstalou o sistema, pare aqui: alguém pode estar se passando por ele';

  @override
  String errorInstall(String details) {
    return 'A instalação parou: $details';
  }

  @override
  String get errorUnknown => 'Erro desconhecido';

  @override
  String get settingsTitle => 'Configurações';

  @override
  String get settingsSectionAppearance => 'Aparência';

  @override
  String get settingTheme => 'Tema';

  @override
  String get settingThemeDescription => 'Cores de todo o aplicativo';

  @override
  String get themeDark => 'Escuro';

  @override
  String get themeGray => 'Cinza';

  @override
  String get themeNight => 'Noite';

  @override
  String get themeLight => 'Claro';

  @override
  String get showcaseTitle => 'Mostruário de componentes';

  @override
  String get showcaseIntro =>
      'Todos os elementos da interface em todos os temas. Um elemento novo aparece primeiro aqui.';

  @override
  String get showcaseSample => 'Texto de exemplo';

  @override
  String get showcasePrimary => 'Principal';

  @override
  String get showcaseSecondary => 'Secundário';

  @override
  String get showcaseDanger => 'Perigo';

  @override
  String get showcaseGhost => 'Transparente';

  @override
  String get showcaseBusy => 'Carregando';

  @override
  String get showcaseDisabled => 'Desativado';

  @override
  String get showcaseFieldError => 'Texto de erro';

  @override
  String get settingsSectionNotifications => 'Notificações';

  @override
  String get settingsSectionDesktop => 'Aplicativo';

  @override
  String get settingNotifyHide => 'Ocultar nas notificações';

  @override
  String get settingNotifyHideDescription =>
      'O que está oculto vira pontos. Para ler, coloque o mouse sobre a notificação.';

  @override
  String get settingNotifyHideSystem =>
      'O sistema mostra as notificações sem o que está oculto: “Nova mensagem” em vez do texto e Koksha em vez do nome.';

  @override
  String get notifyHideNothing => 'Nada';

  @override
  String get notifyHideText => 'Mensagem';

  @override
  String get notifyHideAll => 'Tudo';

  @override
  String get settingNotifyHideFromViewers => 'Ocultar dos espectadores';

  @override
  String get settingNotifyHideFromViewersDescription =>
      'Você lê as notificações normalmente e os espectadores veem só pontos.';

  @override
  String get settingNotifyHideFromViewersSystem =>
      'Enquanto você compartilha a tela, as notificações dizem só “Nova mensagem”.';

  @override
  String get notificationPicture => 'Foto';

  @override
  String get settingCloseToTray => 'Fechar para a bandeja';

  @override
  String get settingCloseToTrayDescription =>
      'O botão de fechar oculta a janela e o aplicativo continua na bandeja';

  @override
  String get settingAutostart => 'Iniciar com o sistema';

  @override
  String get settingAutostartDescription =>
      'O aplicativo inicia oculto na bandeja';

  @override
  String get settingScreenAwake => 'Manter a tela ligada durante a chamada';

  @override
  String get settingScreenAwakeDescription =>
      'O computador e o telefone não entram em repouso enquanto você está em uma chamada.';

  @override
  String get profileTitle => 'Perfil';

  @override
  String get profileSave => 'Salvar';

  @override
  String get profileDiscoverable => 'Permitir que me encontrem pelo nome';

  @override
  String get profileDiscoverableDescription =>
      'Pessoas deste e de outros servidores encontrarão você na busca. Seu endereço completo sempre funciona';

  @override
  String get notificationNewMessage => 'Nova mensagem';

  @override
  String get trayOpen => 'Abrir';

  @override
  String get trayQuit => 'Sair';

  @override
  String get notificationChannel => 'Mensagens';

  @override
  String get callStart => 'Ligar';

  @override
  String get callJoin => 'Entrar na chamada';

  @override
  String get callIncoming => 'Chamada recebida';

  @override
  String callIncomingGroup(String name) {
    return '$name está ligando';
  }

  @override
  String get callAccept => 'Atender';

  @override
  String get callDecline => 'Recusar';

  @override
  String get callHangUp => 'Desligar';

  @override
  String get callMicOn => 'Ligar o microfone';

  @override
  String get callMicOff => 'Desligar o microfone';

  @override
  String get callCameraOn => 'Ligar a câmera';

  @override
  String get callCameraOff => 'Desligar a câmera';

  @override
  String get callConnecting => 'Conectando…';

  @override
  String get callWaitingKey => 'Obtendo a chave de criptografia…';

  @override
  String get callWaiting => 'Aguardando resposta';

  @override
  String get callEncrypted => 'A chamada é criptografada';

  @override
  String get callYou => 'Você';

  @override
  String callDeclinedBy(String name) {
    return '$name não pode atender';
  }

  @override
  String get settingsSectionCalls => 'Voz e microfone';

  @override
  String get settingsSectionSounds => 'Sons';

  @override
  String get soundThemeTitle => 'Tema de som';

  @override
  String get soundThemeHint =>
      'O tema muda todos os sons, menos os seus próprios arquivos. Abaixo, cada um pode ser escolhido separadamente.';

  @override
  String get soundThemeCalm => 'Calmo';

  @override
  String get soundThemeNewYear => 'Ano Novo';

  @override
  String get soundThemeAlien => 'Alienígena';

  @override
  String get soundThemeRetro => '8 bits';

  @override
  String get soundThemeDrops => 'Gotas e pássaros';

  @override
  String get soundThemePiano => 'Piano';

  @override
  String get soundVolume => 'Volume dos sons do app';

  @override
  String get soundMessage => 'Nova mensagem';

  @override
  String get soundRing => 'Chamada recebida';

  @override
  String get soundRingback => 'Aguardando resposta';

  @override
  String get soundJoin => 'Alguém entrou na chamada';

  @override
  String get soundLeave => 'Alguém saiu da chamada';

  @override
  String get soundStreamStart => 'Alguém começou uma transmissão';

  @override
  String get soundStreamStop => 'Uma transmissão terminou';

  @override
  String get soundViewerJoin => 'Alguém entrou numa transmissão';

  @override
  String get soundViewerLeave => 'Alguém saiu de uma transmissão';

  @override
  String get soundSwitchOn => 'Microfone ou som ligado';

  @override
  String get soundSwitchOff => 'Microfone ou som desligado';

  @override
  String get soundUpdate => 'Atualização pronta';

  @override
  String get soundAsTheme => 'Como no tema';

  @override
  String get soundNone => 'Sem som';

  @override
  String get soundPickFile => 'Escolher um arquivo…';

  @override
  String get soundListen => 'Ouvir';

  @override
  String get soundTooLarge => 'O arquivo é grande demais, o limite é 10 MB';

  @override
  String get settingNoiseSuppression => 'Supressão de ruído';

  @override
  String get settingMicDenoise => 'Remover o ruído gravado';

  @override
  String get settingMicDenoiseDescription =>
      'Grave uma vez o ruído constante da divisão (ventoinha, zumbido) e ele é retirado da voz. Não usa a rede neural e quase não carrega o computador.';

  @override
  String get micNoiseRecord => 'Gravar ruído';

  @override
  String get micNoiseRecordAgain => 'Gravar ruído novamente';

  @override
  String get micNoiseRecording => 'Gravando, fique em silêncio por 4 segundos…';

  @override
  String get micNoiseFailed =>
      'Nada foi ouvido. Verifique se o microfone certo está selecionado e tente de novo.';

  @override
  String get micNoiseReady =>
      'O ruído deste microfone está gravado. Grave novamente se o ruído ou o volume do microfone mudar.';

  @override
  String get micNoiseMissing =>
      'Ainda não há ruído gravado para este microfone. Pressione o botão e fique em silêncio por 4 segundos.';

  @override
  String get micCalTitle => 'Calibração do microfone';

  @override
  String get micCalOpen => 'Calibrar microfone';

  @override
  String get micCalNote =>
      'Grava o ruído do ambiente e ajusta o volume à sua voz normal, ao sussurro e ao grito.';

  @override
  String micCalResult(String name, String level, String gain) {
    return '$name: $level, ganho automático $gain';
  }

  @override
  String micCalResultOff(String name, String level) {
    return '$name: $level';
  }

  @override
  String get micCalInCall => 'Indisponível durante uma chamada.';

  @override
  String get micCalIntro =>
      'O aplicativo vai aprender como seu microfone soa: vai gravar o ruído do ambiente e depois você lerá um texto curto com a voz normal, sussurrando e gritando. Leva cerca de um minuto. Você pode repetir quando quiser em “Voz e microfone”.';

  @override
  String get micCalStart => 'Começar';

  @override
  String get micCalLater => 'Agora não';

  @override
  String micCalStep(int step, int total) {
    return 'Etapa $step de $total';
  }

  @override
  String get micCalQuiet => 'Silêncio';

  @override
  String get micCalQuietText =>
      'Fique em silêncio por 4 segundos: o ruído do ambiente será gravado. Depois você pode removê-lo da voz nas configurações do microfone.';

  @override
  String get micCalNormal => 'Voz normal';

  @override
  String get micCalNormalText =>
      'Pressione “Gravar” e leia o texto como costuma falar com os amigos.';

  @override
  String get micCalReadNormal =>
      'Naquela manhã a cidade estava calma. As lojas acabavam de abrir e o cheiro de pão fresco vinha pela rua. Peguei meu café, sentei perto da janela e pensei que um bom dia começa com uma boa conversa.';

  @override
  String get micCalWhisper => 'Sussurro';

  @override
  String get micCalWhisperText =>
      'Agora leia isto sussurrando, como se alguém dormisse por perto.';

  @override
  String get micCalReadWhisper =>
      'Silêncio, por favor, as crianças já dormem. Vamos falar baixinho e apagar a luz do corredor.';

  @override
  String get micCalShout => 'Grito';

  @override
  String get micCalShoutText => 'Diga isto bem alto, como no auge de um jogo.';

  @override
  String get micCalReadShout =>
      'Venha aqui, rápido! Nós ganhamos! Não acredito, ganhamos mesmo!';

  @override
  String get micCalDone => 'Pronto';

  @override
  String get micCalDoneText =>
      'O microfone está ajustado e o ganho automático está ligado. Ouça a si mesmo, de preferência com fones.';

  @override
  String get micCalFinish => 'Concluir';

  @override
  String get micCalSkip => 'Pular etapa';

  @override
  String get micCalRecord => 'Gravar';

  @override
  String get micCalAgain => 'Tentar de novo';

  @override
  String get micCalListening => 'Ouvindo…';

  @override
  String get micCalNothing =>
      'Nenhuma voz foi ouvida. Fale mais perto do microfone ou verifique se o certo está selecionado.';

  @override
  String get micCalTooLoud =>
      'Foi quase tão alto quanto sua voz normal. Tente sussurrar mais baixo.';

  @override
  String get micCalTooQuiet =>
      'Foi quase tão baixo quanto sua voz normal. Tente mais alto.';

  @override
  String get settingEchoCancellation => 'Cancelamento de eco';

  @override
  String get settingEchoCancellationDescription =>
      'Necessário quando os outros são ouvidos pelos alto-falantes';

  @override
  String get settingEchoCancellationPhone =>
      'Necessário quando os outros são ouvidos pelo alto-falante';

  @override
  String get settingHighPass => 'Supressão de graves';

  @override
  String get settingHighPassDescription =>
      'Remove zumbidos graves e batidas na mesa';

  @override
  String get callScreenShare => 'Compartilhar tela';

  @override
  String get callScreenStop => 'Parar de compartilhar';

  @override
  String get callScreenPick => 'O que compartilhar';

  @override
  String get callScreenScreens => 'Telas';

  @override
  String get callScreenWindows => 'Janelas';

  @override
  String get callScreenNone => 'Nada para compartilhar';

  @override
  String get callScreenMinimized => 'Minimizada';

  @override
  String get callScreenWillOpen =>
      'A janela será aberta quando a transmissão começar.';

  @override
  String get callScreenStart => 'Compartilhar';

  @override
  String get commonCancel => 'Cancelar';

  @override
  String callScreenOf(String name) {
    return 'Transmissão ($name)';
  }

  @override
  String get callViewers => 'Assistindo';

  @override
  String zoomReset(int percent) {
    return '$percent% · Redefinir';
  }

  @override
  String get navServers => 'Hospedar o Koksha';

  @override
  String get authOwnServer => 'Instalar seu próprio servidor';

  @override
  String get serversTitle => 'Servidor próprio';

  @override
  String get serversIntro =>
      'Seu próprio servidor funciona em qualquer VPS com Debian ou Ubuntu. Você precisa do endereço, do usuário e de uma senha ou chave SSH. A senha e a chave nunca são salvas: o aplicativo pede de novo antes de atualizar ou fazer backup.';

  @override
  String get serversInstall => 'Instalar no seu servidor';

  @override
  String get serversRegister => 'Criar conta nele';

  @override
  String get serversUpdate => 'Atualizar';

  @override
  String get serversStatus => 'Verificar';

  @override
  String get serversBackup => 'Fazer backup';

  @override
  String get serversCopyInvite => 'Copiar código';

  @override
  String get serversInviteCopied => 'Código copiado';

  @override
  String get serversRemove => 'Remover da lista';

  @override
  String get serversRemoveText =>
      'O servidor continua funcionando no VPS, o aplicativo apenas o esquece.';

  @override
  String get serversMore => 'Mais';

  @override
  String get serversHost => 'Endereço do VPS';

  @override
  String get serversHostHint => 'IP ou domínio';

  @override
  String get serversPort => 'Porta SSH';

  @override
  String get serversUser => 'Usuário';

  @override
  String get serversAuthPassword => 'Senha';

  @override
  String get serversAuthKey => 'Chave SSH';

  @override
  String get serversPassword => 'Senha';

  @override
  String get serversSecretHelper =>
      'Não é salva, só é necessária para esta tarefa';

  @override
  String get serversKey => 'Chave privada';

  @override
  String get serversKeyHint =>
      'Conteúdo do arquivo da chave, por exemplo id_ed25519';

  @override
  String get serversKeyPick => 'Carregar de um arquivo';

  @override
  String get serversKeyPassphrase => 'Senha da chave, se houver';

  @override
  String get serversNeedHost => 'Digite o endereço do VPS';

  @override
  String get serversNeedUser => 'Digite o usuário';

  @override
  String get serversNeedPassword => 'Digite a senha';

  @override
  String get serversNeedKey => 'Cole a chave';

  @override
  String get serversNeedDomain => 'Digite o domínio';

  @override
  String get serversBadPort => 'A porta é um número de 1 a 65535';

  @override
  String get serversContinue => 'Continuar';

  @override
  String get serversNext => 'Avançar';

  @override
  String get serversBack => 'Voltar';

  @override
  String get serversClose => 'Fechar';

  @override
  String get serversHide => 'Ocultar';

  @override
  String get serversHideHint =>
      'A instalação continua, você pode acompanhá-la em “Servidor próprio”.';

  @override
  String get serversConfirmKeyTitle => 'Verifique a chave do servidor';

  @override
  String get serversConfirmKeyText =>
      'Esta é a impressão digital da chave do VPS. Você pode compará-la no painel da hospedagem ou executando ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub no VPS. O aplicativo vai lembrá-la e avisar se ela mudar.';

  @override
  String get serversConfirmKey => 'A chave está certa';

  @override
  String get serversDetailSimple => 'Simples';

  @override
  String get serversDetailAdvanced => 'Avançado';

  @override
  String get serversDomain => 'Domínio';

  @override
  String get serversDomainHelper =>
      'Para um endereço IP é usado um domínio gratuito do sslip.io. Seu próprio domínio deve apontar para este VPS.';

  @override
  String get serversAutoUpdate => 'Atualizações automáticas';

  @override
  String get serversAutoUpdateDescription =>
      'Procura uma versão nova todas as noites e volta à anterior se ela não iniciar';

  @override
  String get serversVoice => 'Chamadas';

  @override
  String get serversVoiceDescription =>
      'Instala o LiveKit para voz e vídeo no mesmo domínio';

  @override
  String get serversGeneral => 'Instalação';

  @override
  String get serversName => 'Nome do servidor';

  @override
  String get serversRegistration => 'Cadastro';

  @override
  String get serversRegInvite => 'Com código';

  @override
  String get serversRegOpen => 'Aberto';

  @override
  String get serversRegClosed => 'Fechado';

  @override
  String get serversRunMode => 'Como executar';

  @override
  String get serversRunDocker => 'Docker';

  @override
  String get serversRunSystemd => 'Sem Docker';

  @override
  String get serversCaddy => 'Servidor web próprio com HTTPS';

  @override
  String get serversCaddyDescription =>
      'Caddy com certificado Let\'s Encrypt. Desative se o VPS já tiver um servidor web: nesse caso o servidor escutará na porta abaixo.';

  @override
  String get serversAppPort => 'Porta do servidor';

  @override
  String get serversMemLimit => 'Limite de memória';

  @override
  String get serversImage => 'Imagem Docker própria';

  @override
  String get serversBinaryUrl => 'Link do programa do servidor';

  @override
  String get serversBinaryUrlHelper =>
      'O arquivo koksha-server para Linux. Vazio: a versão mais recente';

  @override
  String get serversSettings => 'Configurações do servidor';

  @override
  String get serversSettingsHelper =>
      'Um campo vazio significa o valor padrão.';

  @override
  String get serversStart => 'Instalar';

  @override
  String get serversRunning => 'Já há uma tarefa em andamento no servidor';

  @override
  String get serversStepCheck => 'Verificando o VPS';

  @override
  String get serversStepDeps => 'Instalando o Docker e as dependências';

  @override
  String get serversStepFiles => 'Configurações e arquivos';

  @override
  String get serversStepBinary => 'Baixando o servidor';

  @override
  String get serversStepStart => 'Iniciando';

  @override
  String get serversStepWait => 'Aguardando a resposta do servidor';

  @override
  String get serversStepBackup => 'Backup';

  @override
  String get serversStepDone => 'Pronto';

  @override
  String get serversJobInstall => 'Instalação';

  @override
  String get serversJobUpdate => 'Atualização';

  @override
  String get serversJobStatus => 'Verificação';

  @override
  String get serversJobBackup => 'Backup';

  @override
  String get serversJobFailed => 'A tarefa parou';

  @override
  String get serversCallsOn => 'As chamadas estão ativadas';

  @override
  String get serversCallsOff => 'As chamadas estão desativadas';

  @override
  String get serversLogShow => 'Mostrar registro';

  @override
  String get serversLogHide => 'Ocultar registro';

  @override
  String serversLoginTitle(String target) {
    return 'Entrar em $target';
  }

  @override
  String serversRemoveTitle(String domain) {
    return 'Remover $domain?';
  }

  @override
  String serversInstalled(String url) {
    return 'O servidor está funcionando: $url';
  }

  @override
  String serversInvite(String code) {
    return 'Código para a primeira conta: $code';
  }

  @override
  String serversBackupSaved(String path) {
    return 'Backup salvo: $path';
  }

  @override
  String serversLine(String url, String login) {
    return '$url · usuário $login';
  }

  @override
  String get authBack => 'Voltar';

  @override
  String get authForgot => 'Esqueceu a senha?';

  @override
  String get authRestore => 'Seu servidor sumiu? Restaure no de reserva';

  @override
  String get authNewPassword => 'Nova senha';

  @override
  String get recoverTitle => 'Nova senha com a frase';

  @override
  String get recoverHelp =>
      'Digite o endereço da conta e a frase de recuperação de 12 palavras. Os outros dispositivos serão desconectados.';

  @override
  String get recoverSubmit => 'Mudar a senha e entrar';

  @override
  String get recoverWrongPhrase => 'A frase não corresponde a esta conta';

  @override
  String get restoreTitle => 'Restaurar no servidor de reserva';

  @override
  String get restoreHelp =>
      'Se seu servidor parou de funcionar, a conta pode ser trazida de volta no servidor de reserva. Seus contatos receberão o novo endereço.';

  @override
  String get restoreServer => 'Servidor de reserva';

  @override
  String get restoreOldAddress => 'Endereço anterior';

  @override
  String get restoreOldAddressHint => 'nome@servidor.antigo';

  @override
  String get restoreByPassword => 'Senha antiga';

  @override
  String get restoreByPhrase => 'Frase';

  @override
  String get restoreOldPassword => 'Senha da conta antiga';

  @override
  String get restoreNameHelp => 'Nome no servidor de reserva, pode ser o mesmo';

  @override
  String get restoreSubmit => 'Restaurar';

  @override
  String get restoreWrongSecret => 'A senha ou a frase não conferem';

  @override
  String get restoreNoCopy => 'Este servidor não tem uma cópia dessa conta';

  @override
  String get securityTitle => 'Segurança';

  @override
  String get securityContinue => 'Continuar';

  @override
  String get securityWrongPassword => 'Senha incorreta';

  @override
  String get recoveryTitle => 'Frase de recuperação';

  @override
  String get recoveryOn => 'Ativada: com ela você pode definir uma nova senha';

  @override
  String get recoveryOff => 'Desativada: sem a senha a conta está perdida';

  @override
  String get recoveryEnable => 'Ativar';

  @override
  String get recoveryReplace => 'Nova frase';

  @override
  String get recoveryDisable => 'Desativar';

  @override
  String get recoveryEnableNote =>
      'Para uma nova frase é preciso a senha atual. A frase anterior, se houver, deixará de funcionar.';

  @override
  String get recoveryDisableNote =>
      'Sem a frase não é possível recuperar uma senha esquecida.';

  @override
  String get recoveryDisabled => 'Frase de recuperação desativada';

  @override
  String get recoveryPhrase => 'Frase de recuperação';

  @override
  String get recoveryPhraseHint => '12 palavras separadas por espaços';

  @override
  String get recoveryPhraseOnce =>
      'Anote estas palavras e guarde-as longe do dispositivo. Elas não existem em nenhum outro lugar e não podem ser mostradas de novo.';

  @override
  String get recoveryCopy => 'Copiar';

  @override
  String get recoveryCopied => 'Frase copiada';

  @override
  String get recoverySaved => 'Já anotei';

  @override
  String get backupServerTitle => 'Servidor de reserva';

  @override
  String get backupServerNone => 'Não escolhido, nenhuma cópia é guardada';

  @override
  String backupServerSynced(String server, String time) {
    return '$server, cópia de $time';
  }

  @override
  String backupServerPending(String server) {
    return '$server, a cópia ainda não chegou';
  }

  @override
  String get backupServerChoose => 'Escolher';

  @override
  String get backupServerChange => 'Mudar';

  @override
  String get backupServerHelp =>
      'O servidor de reserva guarda uma cópia criptografada da sua conta. Se o seu servidor sumir, você pode restaurá-la com a senha ou a frase.';

  @override
  String get backupServerRemove => 'Parar de usar';

  @override
  String get backupServerRemoved => 'Servidor de reserva removido';

  @override
  String backupServerSet(String server) {
    return 'Cópia enviada para $server';
  }

  @override
  String get backupServerRefused => 'Este servidor não aceita cópias';

  @override
  String get moveTitle => 'Mudar para outro servidor';

  @override
  String get moveDescription => 'Novo endereço; contatos e grupos vão com você';

  @override
  String get moveOpen => 'Mudar';

  @override
  String get moveHelp =>
      'A conta aparecerá no novo servidor com a mesma chave. O servidor antigo e seus contatos recebem um registro assinado da mudança, e os grupos continuam a partir do novo endereço.';

  @override
  String get moveServer => 'Novo servidor';

  @override
  String get moveInviteHint => 'Se o servidor pedir';

  @override
  String get movePasswordHelp =>
      'Sua senha atual, ela será a mesma no novo servidor';

  @override
  String get moveSubmit => 'Mudar';

  @override
  String moveDone(String address) {
    return 'Pronto, seu novo endereço: $address';
  }

  @override
  String moveDoneOldOffline(String address) {
    return 'Pronto, seu novo endereço: $address. O servidor antigo não respondeu, o novo avisou seus contatos';
  }

  @override
  String errorHost(String reason) {
    return 'O servidor não iniciou: $reason';
  }

  @override
  String get hostTitle => 'Neste computador';

  @override
  String get hostIntro =>
      'O servidor funciona enquanto o aplicativo está aberto. Pode haver vários.';

  @override
  String get hostCreate => 'Executar localmente';

  @override
  String get hostCreateHelp =>
      'O endereço do servidor é escolhido uma única vez: os endereços das pessoas dependem dele (nome@endereço).';

  @override
  String get hostName => 'Nome';

  @override
  String get hostNameHint => 'Por exemplo, Casa';

  @override
  String get hostDomainField => 'Endereço do servidor';

  @override
  String get hostPort => 'Porta';

  @override
  String get hostCreateSubmit => 'Executar';

  @override
  String get hostBadDomain =>
      'O endereço tem letras latinas e números com um ponto, por exemplo home.lan';

  @override
  String get hostBadPort => 'A porta é um número de 1024 a 65535';

  @override
  String get hostRunning => 'Funcionando';

  @override
  String get hostStopped => 'Parado';

  @override
  String get hostStart => 'Iniciar';

  @override
  String get hostStop => 'Parar';

  @override
  String get hostAccessRelay => 'Pela internet';

  @override
  String get hostAccessLocal => 'Só a minha rede';

  @override
  String get hostRelayHelp =>
      'O servidor ficará acessível de qualquer lugar por um relay, um servidor público do Koksha que repassa os pedidos para o seu computador. Não é preciso IP público nem domínio. O endereço é do tipo pc-….domínio-do-relay e nunca muda.';

  @override
  String get hostRelay => 'Relay';

  @override
  String get hostRelayFieldHelp =>
      'Endereço de um servidor público com o relay ativado';

  @override
  String hostDirectOn(String url) {
    return 'Acesso direto pelo roteador: $url';
  }

  @override
  String get hostDirectOff =>
      'Sem acesso direto: o roteador não abriu a porta 443, tudo passa pelo relay.';

  @override
  String get errorNotRelay => 'Este servidor não funciona como relay';

  @override
  String get presenceOnline => 'online';

  @override
  String get presenceOnlinePhone => 'online no telemóvel';

  @override
  String get presenceIdle => 'dormindo';

  @override
  String get presenceBusy => 'ocupado';

  @override
  String get presenceDnd => 'não perturbe';

  @override
  String presenceLastSeen(String when) {
    return 'visto por último $when';
  }

  @override
  String lastSeenYesterday(String time) {
    return 'ontem às $time';
  }

  @override
  String lastSeenDate(String date, String time) {
    return '$date às $time';
  }

  @override
  String get statusTitle => 'Status';

  @override
  String get statusOnline => 'Online';

  @override
  String get statusBusy => 'Ocupado';

  @override
  String get statusDnd => 'Não perturbe';

  @override
  String get statusInvisible => 'Invisível';

  @override
  String get statusBusyNote => 'Os outros veem que está ocupado';

  @override
  String get statusDndNote => 'Não recebe notificações';

  @override
  String get statusInvisibleNote => 'Os outros veem-no offline';

  @override
  String statusUntil(String time) {
    return 'Até $time';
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
  String get statusFor3Days => 'Durante 3 dias';

  @override
  String get statusForever => 'Para sempre';

  @override
  String get statusDescription =>
      '“Não perturbe” desativa as notificações. No modo invisível todos veem você offline e as confirmações de leitura ficam ocultas.';

  @override
  String get privacyTitle => 'Privacidade';

  @override
  String get privacyShowOnline => 'Quem vê que estou online';

  @override
  String get privacyShowOnlineDescription =>
      'E quando você esteve aqui por último. As exceções ficam no menu do contato.';

  @override
  String get privacyShowAll => 'Todos que conheço';

  @override
  String get privacyShowContacts => 'Contatos';

  @override
  String get privacyShowNobody => 'Ninguém';

  @override
  String get privacyReceipts => 'Confirmações de leitura';

  @override
  String get privacyReceiptsDescription =>
      'Os outros veem que você leu as mensagens deles';

  @override
  String get personShowOnline => 'Sempre mostrar que estou online';

  @override
  String get personHideOnline => 'Remover das exceções de “online”';

  @override
  String get msgRead => 'Lida';

  @override
  String get msgDelivered => 'Enviada';

  @override
  String galleryCounter(int n, int total) {
    return '$n de $total';
  }

  @override
  String get fileOpen => 'Abrir';

  @override
  String get audioPlay => 'Reproduzir';

  @override
  String get audioPause => 'Pausar';

  @override
  String get playbackPrevious => 'Anterior';

  @override
  String get playbackNext => 'Seguinte';

  @override
  String get playbackSpeed => 'Velocidade';

  @override
  String get playbackVoice => 'Voz';

  @override
  String get playbackOpen => 'Ir para a mensagem';

  @override
  String playbackTimes(double times) {
    final intl.NumberFormat timesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String timesString = timesNumberFormat.format(times);

    return '$timesString×';
  }

  @override
  String get attachTitle => 'Enviar arquivos';

  @override
  String get attachCaption => 'Legenda';

  @override
  String get attachSend => 'Enviar';

  @override
  String get attachRemove => 'Remover';

  @override
  String get sendSilent => 'Enviar sem som';

  @override
  String get sendSchedule => 'Agendar…';

  @override
  String get sendDisappearing => 'Mensagem temporária…';

  @override
  String get scheduleInHour => 'Daqui a uma hora';

  @override
  String get scheduleTonight => 'Hoje às 20:00';

  @override
  String get scheduleTomorrow => 'Amanhã às 9:00';

  @override
  String get schedulePick => 'Escolher data e hora…';

  @override
  String get scheduleInPast => 'Esse horário já passou';

  @override
  String scheduleDone(String when) {
    return 'Será enviada $when';
  }

  @override
  String get scheduledTitle => 'Mensagens agendadas';

  @override
  String scheduledCount(int count) {
    return 'Agendadas: $count';
  }

  @override
  String get scheduledCancel => 'Cancelar o envio';

  @override
  String get scheduledUnreadable => 'Mensagem';

  @override
  String scheduleWhen(String date, String time) {
    return '$date às $time';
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
  String get msgDisappearing => 'Mensagem temporária';

  @override
  String msgDisappearsAfter(String time) {
    return 'Desaparece $time depois de lida';
  }

  @override
  String msgDisappearsIn(String time) {
    return 'Desaparece em $time';
  }

  @override
  String get msgDisappeared => 'A mensagem desapareceu';

  @override
  String get msgSilent => 'Sem som';

  @override
  String get composerEmoji => 'Emojis e figurinhas';

  @override
  String get emojiSearch => 'Buscar emoji';

  @override
  String get panelEmoji => 'Emojis';

  @override
  String get panelStickers => 'Figurinhas';

  @override
  String get stickerNewPack => 'Novo pacote';

  @override
  String get stickerPackName => 'Nome do pacote';

  @override
  String get stickerPickImages => 'Adicionar imagens';

  @override
  String get stickerHint =>
      'PNG, WebP ou GIF de até 512 KB, até 120 por pacote';

  @override
  String get stickerCreate => 'Criar';

  @override
  String get stickerSave => 'Salvar';

  @override
  String get stickerEditPack => 'Editar pacote';

  @override
  String get stickerRemovePack => 'Remover pacote';

  @override
  String get stickerDeletePack => 'Excluir completamente';

  @override
  String stickerDeletePackTitle(String name) {
    return 'Excluir completamente o pacote “$name”?';
  }

  @override
  String get stickerDeletePackText =>
      'O pacote e seus arquivos são apagados do servidor. As figurinhas já enviadas deixarão de aparecer nas conversas, também para quem adicionou o pacote.';

  @override
  String get stickerRemove => 'Remover figurinha';

  @override
  String stickerAddPack(String name) {
    return 'Adicionar o pacote “$name”';
  }

  @override
  String get stickerImporting => 'Adicionando figurinhas';

  @override
  String get stickerImportPaused =>
      'O servidor pede uma pausa. Tente mais tarde: os stickers já enviados ficam guardados';

  @override
  String stickerImported(int done, int total) {
    return '$done de $total';
  }

  @override
  String stickerAdded(String name) {
    return 'Pacote “$name” adicionado';
  }

  @override
  String get stickerHave => 'Você já tem este pacote';

  @override
  String get stickerNoPacks =>
      'Ainda não há pacotes. Crie o seu ou adicione um a partir de uma figurinha recebida.';

  @override
  String stickerCount(int count) {
    return 'Figurinhas: $count';
  }

  @override
  String get msgSticker => 'Figurinha';

  @override
  String get youtubeOpen => 'Abrir no YouTube';

  @override
  String get navSpaces => 'Servidores';

  @override
  String get spacesTitle => 'Servidores';

  @override
  String get spacesEmpty =>
      'Ainda não há servidores. Crie o seu ou entre com um link de convite.';

  @override
  String get spaceNew => 'Novo servidor';

  @override
  String get spaceNewHint =>
      'Ele começa com os canais “general” e “Voice”. Convide amigos com um link.';

  @override
  String get spaceName => 'Nome';

  @override
  String get spaceCreate => 'Criar';

  @override
  String get spaceJoin => 'Entrar com convite';

  @override
  String get spaceJoinLink => 'Link de convite';

  @override
  String get spaceJoinAction => 'Entrar';

  @override
  String spaceJoinAsk(String server) {
    return 'Você recebeu um convite para o servidor $server. Entrar?';
  }

  @override
  String get spaceJoinBadLink =>
      'Isto não é um convite para um servidor com canais';

  @override
  String get spaceJoinBadCode => 'O convite expirou ou está incorreto';

  @override
  String get spaceInvite => 'Convidar';

  @override
  String get spaceInviteText =>
      'Envie o link aos amigos: com ele podem entrar no servidor mesmo sem estar nos seus contatos.';

  @override
  String get spaceInviteCopy => 'Copiar';

  @override
  String get spaceInviteCopied => 'Link copiado';

  @override
  String get spaceInviteRenew => 'Novo link';

  @override
  String get spaceInviteRenewed => 'O link anterior não funciona mais';

  @override
  String get spaceRename => 'Renomear servidor';

  @override
  String get spaceLeave => 'Sair do servidor';

  @override
  String spaceLeaveAsk(String name) {
    return 'Sair do servidor “$name”? Você só poderá voltar com um novo convite.';
  }

  @override
  String get spaceMembers => 'Membros do servidor';

  @override
  String get spaceAdminOnly => 'Só um admin do servidor pode fazer isso';

  @override
  String get spacePickChannel => 'Escolha um canal';

  @override
  String get channelNew => 'Novo canal';

  @override
  String get channelName => 'Nome do canal';

  @override
  String get channelVoice => 'Canal de voz';

  @override
  String get channelPrivate => 'Privado: só membros escolhidos e admins';

  @override
  String get channelUp => 'Mover para cima';

  @override
  String get channelDown => 'Mover para baixo';

  @override
  String get channelRename => 'Renomear canal';

  @override
  String get channelSave => 'Salvar';

  @override
  String get channelVoiceHint =>
      'Canal de voz: pressione o botão de chamada para entrar';

  @override
  String get callWatch => 'Assistir';

  @override
  String get callUnwatch => 'Parar de assistir';

  @override
  String get callVolume => 'Volume';

  @override
  String callVolumePercent(int value) {
    return '$value%';
  }

  @override
  String get callVolumeReset => 'Redefinir';

  @override
  String get callBoard => 'Quadro';

  @override
  String get callBoardOpen => 'Abrir o quadro';

  @override
  String get callBoardClose => 'Fechar o quadro';

  @override
  String get callDraw => 'Desenhar';

  @override
  String get callDrawStop => 'Parar de desenhar';

  @override
  String get callDrawUndo => 'Desfazer minha última ação (Ctrl+Z)';

  @override
  String get callDrawClear => 'Limpar tudo para todos';

  @override
  String get drawPen => 'Caneta: a linha permanece';

  @override
  String get drawMarker => 'Marcador: linha larga e translúcida';

  @override
  String get drawLine => 'Linha';

  @override
  String get drawArrow => 'Seta';

  @override
  String get drawRect => 'Retângulo';

  @override
  String get drawEllipse => 'Elipse';

  @override
  String get drawEraser =>
      'Borracha: apaga o que você arrasta (itens bloqueados ficam)';

  @override
  String get callRecord => 'Gravar';

  @override
  String get callRecordAsking => 'Perguntando aos participantes…';

  @override
  String callRecordForbidden(String names) {
    return 'Gravação proibida por: $names';
  }

  @override
  String get callRecordUnsupported =>
      'A gravação de chamadas por enquanto só funciona no aplicativo para Windows';

  @override
  String get callRecording => 'Gravando';

  @override
  String callRecordingBy(String names) {
    return 'Gravando: $names';
  }

  @override
  String callRecordAsk(String name) {
    return '$name quer gravar a chamada';
  }

  @override
  String callRecordAskVoice(String name) {
    return '$name está gravando uma transmissão. Sua voz pode ser gravada?';
  }

  @override
  String get callRecordAllow => 'Permitir';

  @override
  String get callRecordDeny => 'Proibir';

  @override
  String get callRecordSaved =>
      'Gravação salva: Downloads → KokshaDownloads → Recordings';

  @override
  String callRecordStoppedBy(String name) {
    return '$name proíbe a gravação, então ela foi interrompida e salva';
  }

  @override
  String get callRecordDeclined => 'Nem todos concordaram com a gravação';

  @override
  String get callRecordFailed => 'Não foi possível gravar a chamada';

  @override
  String get privacyNoRec => 'Proibir gravar chamadas comigo';

  @override
  String get privacyNoRecDescription =>
      'Enquanto você estiver em uma chamada, os outros não poderão gravá-la';

  @override
  String get errorRecord => 'A gravação da chamada falhou';

  @override
  String get callControl => 'Controlar';

  @override
  String get callControlStop => 'Parar de controlar';

  @override
  String get callControlWaiting => 'Aguardando permissão…';

  @override
  String callControlAsk(String name) {
    return '$name quer controlar sua tela';
  }

  @override
  String get callControlAllow => 'Permitir';

  @override
  String get callControlDeny => 'Proibir';

  @override
  String callControlledBy(String name) {
    return '$name está controlando sua tela';
  }

  @override
  String callControllingHint(String name) {
    return 'Você está controlando a tela: $name';
  }

  @override
  String get callControlRevoke => 'Parar';

  @override
  String callControlDenied(String name) {
    return '$name não permitiu o controle';
  }

  @override
  String callControlUnsupported(String name) {
    return 'O controle não está disponível para $name (por enquanto só no aplicativo para Windows)';
  }

  @override
  String callControlTimeout(String name) {
    return '$name não respondeu';
  }

  @override
  String get callControlEnded => 'O controle terminou';

  @override
  String get callMini => 'Janela pequena acima de tudo';

  @override
  String get callMiniExit => 'Restaurar a janela';

  @override
  String get commonDone => 'Pronto';

  @override
  String get themeEditor => 'Editor de temas';

  @override
  String get themeEditorDescription => 'Cada cor e canto separadamente';

  @override
  String get themeEditorChanged =>
      'O tema foi alterado: suas edições ficam por cima do tema escolhido';

  @override
  String get themeEditorOpen => 'Abrir';

  @override
  String get themeGroupSurfaces => 'Fundo e painéis';

  @override
  String get themeGroupText => 'Texto';

  @override
  String get themeGroupAccent => 'Botões, links e seleção';

  @override
  String get themeGroupStates => 'Status e sinais';

  @override
  String get themeColorBackground => 'Fundo da janela';

  @override
  String get themeColorSurface => 'Painéis e cartões';

  @override
  String get themeColorSurfaceRaised => 'Campos, menus, botões';

  @override
  String get themeColorHover => 'Sob o cursor';

  @override
  String get themeColorActive => 'Linha selecionada';

  @override
  String get themeColorBorder => 'Bordas';

  @override
  String get themeColorBorderStrong => 'Bordas fortes';

  @override
  String get themeColorText => 'Texto';

  @override
  String get themeColorTextStrong => 'Títulos';

  @override
  String get themeColorTextMuted => 'Legendas';

  @override
  String get themeColorTextFaint => 'Dicas';

  @override
  String get themeColorLink => 'Links';

  @override
  String get themeColorAccent => 'Destaque';

  @override
  String get themeColorAccentHover => 'Destaque sob o cursor';

  @override
  String get themeColorOnAccent => 'Texto sobre o destaque';

  @override
  String get themeColorSuccess => 'Sucesso';

  @override
  String get themeColorDanger => 'Perigo';

  @override
  String get themeColorWarning => 'Aviso';

  @override
  String get themeColorReset => 'Restaurar a cor do tema';

  @override
  String get themeRadius => 'Raio dos cantos';

  @override
  String get themeTextScale => 'Tamanho do texto';

  @override
  String get themeCopy => 'Copiar tema';

  @override
  String get themeCopied =>
      'Tema copiado. Cole-o em outro dispositivo ou envie a um amigo';

  @override
  String get themePaste => 'Colar tema';

  @override
  String get themePasteInvalid => 'Não há tema na área de transferência';

  @override
  String get themeResetAll => 'Redefinir tudo';

  @override
  String get colorHue => 'Matiz';

  @override
  String get colorSaturation => 'Saturação';

  @override
  String get colorBrightness => 'Brilho';

  @override
  String get settingsSectionStorage => 'Armazenamento e cache';

  @override
  String get settingCacheLimit => 'Cache de arquivos neste dispositivo';

  @override
  String get settingCacheLimitDescription =>
      'Imagens, áudio e arquivos abertos ficam descriptografados para não baixar de novo. Acima do limite, são apagados os que estão há mais tempo sem abrir';

  @override
  String get cacheLimitNone => 'Sem limite';

  @override
  String get storageCache => 'Cache neste dispositivo';

  @override
  String storageCacheSize(String size) {
    return 'Usado: $size';
  }

  @override
  String get storageCounting => 'Calculando…';

  @override
  String get storageCacheClear => 'Limpar';

  @override
  String get storageCacheCleared => 'Cache limpo';

  @override
  String get storageServer => 'Meus arquivos no servidor';

  @override
  String storageServerUsed(String used) {
    return 'Enviado: $used';
  }

  @override
  String storageServerUsedOf(String used, String quota) {
    return 'Enviado: $used de $quota';
  }

  @override
  String get storageServerFailed => 'Não foi possível consultar o servidor';

  @override
  String get storageServerFiles => 'Meus arquivos';

  @override
  String get storageServerEmpty =>
      'Você ainda não enviou nada para este servidor';

  @override
  String get storageServerHint =>
      'Aqui está tudo o que você enviou ao seu servidor. Ninguém mais poderá abrir um arquivo excluído, mas as mensagens com ele permanecem.';

  @override
  String get storageOrderNewest => 'Mais novos primeiro';

  @override
  String get storageOrderLargest => 'Maiores primeiro';

  @override
  String storageKindSticker(String emoji) {
    return 'Figurinha $emoji';
  }

  @override
  String storageKindPack(String name) {
    return 'Pacote de figurinhas “$name”';
  }

  @override
  String get storageUnknownFile =>
      'Arquivo sem nome (a mensagem foi excluída ou enviada de outro dispositivo)';

  @override
  String storageFileLine(String name, String size, String date) {
    return '$name — $size, $date';
  }

  @override
  String get storageDeleteSelected => 'Excluir selecionados';

  @override
  String storageDeleteSelectedSize(int count, String size) {
    return 'Excluir selecionados ($count, $size)';
  }

  @override
  String get storageDeleteTitle => 'Excluir os arquivos do servidor?';

  @override
  String get storageDeleteWarning =>
      'Nem você nem ninguém poderá abri-los. Isso não pode ser desfeito.';

  @override
  String get monthsGenitive =>
      'janeiro,fevereiro,março,abril,maio,junho,julho,agosto,setembro,outubro,novembro,dezembro';

  @override
  String birthdayDate(int day, String month) {
    return '$day de $month';
  }

  @override
  String birthdayToday(String name) {
    return '$name 🎂';
  }

  @override
  String get profileBirthday => 'Aniversário';

  @override
  String get profileBirthdayDescription =>
      'Sem o ano. Todos que podem ver seu perfil veem; nesse dia aparece um bolo ao lado do seu nome.';

  @override
  String get profileBirthdayNone => 'Não informado';

  @override
  String get profileBirthdaySet => 'Informar';

  @override
  String get profileBirthdayChange => 'Mudar';

  @override
  String get profileBirthdayRemove => 'Remover';

  @override
  String get profileBirthdayInput => 'Dia e mês';

  @override
  String get profileBirthdayHint => '17.04';

  @override
  String get profileBirthdayInvalid =>
      'Essa data não existe: escreva o dia e o mês, por exemplo 17.04';

  @override
  String get personCardTitle => 'Perfil';

  @override
  String get personBirthday => 'Aniversário';

  @override
  String get personNoteLabel => 'Nota';

  @override
  String get personCommonNone => 'Nenhum grupo ou servidor em comum';

  @override
  String get personCommonFailed => 'Não foi possível descobrir';

  @override
  String get personCommonGroup => 'Grupo';

  @override
  String get personCommonSpace => 'Servidor';

  @override
  String get secretStart => 'Conversa secreta';

  @override
  String secretWith(String name) {
    return 'Secreta: $name';
  }

  @override
  String get secretWaiting => 'Aguardando consentimento';

  @override
  String secretWaitingLong(String name) {
    return 'Convite enviado. A conversa abre quando $name aceitar.';
  }

  @override
  String get secretInvites => 'Convida você para uma conversa secreta';

  @override
  String secretInvite(String name) {
    return '$name convida você para uma conversa secreta.';
  }

  @override
  String get secretInviteShort => 'Convida você para uma conversa secreta';

  @override
  String get secretOpen => 'Criptografia de ponta a ponta, nada é salvo';

  @override
  String get secretHint =>
      'As mensagens vão diretamente entre dois dispositivos e não são salvas em lugar nenhum. A conversa se encerra quando um de vocês a fecha ou fica offline.';

  @override
  String get secretClosed => 'Conversa encerrada';

  @override
  String get secretClosedLong =>
      'A conversa secreta foi encerrada, as mensagens foram apagadas para os dois.';

  @override
  String get secretAccept => 'Abrir conversa';

  @override
  String get secretDecline => 'Recusar';

  @override
  String get secretCloseChat => 'Encerrar conversa';

  @override
  String get secretCancel => 'Retirar';

  @override
  String get secretDismiss => 'Remover';

  @override
  String get secretComposerHint => 'Mensagem secreta';

  @override
  String get secretTtlOff => 'Não desaparecem';

  @override
  String secretTtlAfter(String time) {
    return 'Desaparece em $time';
  }

  @override
  String errorP2p(String reason) {
    return 'Não foi possível transferir o arquivo diretamente: $reason';
  }

  @override
  String get p2pAttachDirect => 'Enviar diretamente, sem passar pelo servidor';

  @override
  String p2pAttachRow(String size) {
    return '$size · direto';
  }

  @override
  String get p2pAttachHint =>
      'O arquivo é baixado do seu dispositivo: o aplicativo precisa estar aberto e o arquivo no mesmo lugar. Os outros verão seu endereço IP.';

  @override
  String p2pFile(String size) {
    return '$size · direto';
  }

  @override
  String p2pSearching(String size) {
    return '$size · procurando uma fonte';
  }

  @override
  String p2pConnecting(String size) {
    return '$size · conectando';
  }

  @override
  String p2pUnreachable(String size) {
    return '$size · ainda sem conexão direta, tentando de novo';
  }

  @override
  String p2pSpeed(String speed) {
    return '$speed/s';
  }

  @override
  String p2pProgress(String done, String size, int peers) {
    return '$done de $size · fontes: $peers';
  }

  @override
  String p2pSeeding(String size) {
    return '$size · compartilhando';
  }

  @override
  String p2pUploading(String size, int peers) {
    return '$size · baixando: $peers';
  }

  @override
  String p2pFailed(String size) {
    return '$size · falha no download';
  }

  @override
  String p2pLost(String size) {
    return '$size · arquivo movido ou excluído';
  }

  @override
  String get p2pDownload => 'Baixar';

  @override
  String get p2pCancel => 'Parar download';

  @override
  String get p2pSeedStop => 'Parar de compartilhar';

  @override
  String get p2pSeedStart => 'Compartilhar';

  @override
  String get windowOpenChat => 'Abrir em outra janela';

  @override
  String get windowOpenStream => 'Janela separada';

  @override
  String get windowOnTop => 'Sempre visível';

  @override
  String get windowOnTopOff => 'Não manter sempre visível';

  @override
  String get windowReturn => 'Voltar para a janela principal';

  @override
  String get windowScreenAway => 'A transmissão está em outra janela';

  @override
  String get windowCameraAway => 'A câmera está em outra janela';

  @override
  String get windowBack => 'Trazer de volta para cá';

  @override
  String get themeColorBubbleMine => 'Minhas mensagens';

  @override
  String get themeColorBubbleTheirs => 'Mensagens dos outros';

  @override
  String get themeColorBubbleText => 'Texto das mensagens';

  @override
  String get themeColorBubbleMeta => 'Hora nas mensagens dos outros';

  @override
  String get themeColorBubbleMetaMine => 'Hora nas minhas mensagens';

  @override
  String get themeColorRead => 'Marcas de “Lida”';

  @override
  String get themeColorChatBackground => 'Fundo da conversa';

  @override
  String get themeColorOnline => 'Texto “online”';

  @override
  String get themeColorSleeping => 'Ponto “dormindo”';

  @override
  String get themeColorScroll => 'Barra de rolagem';

  @override
  String get themeGroupChat => 'Janela da conversa';

  @override
  String get sideMenu => 'Menu';

  @override
  String get sideMenuClose => 'Fechar menu';

  @override
  String get sideSearch => 'Buscar';

  @override
  String get sideCompose => 'Nova conversa';

  @override
  String get sideNewDm => 'Nova conversa direta';

  @override
  String get sideNewGroup => 'Novo grupo';

  @override
  String get sideFindPerson => 'Encontrar uma pessoa';

  @override
  String get sideCreateGroup => 'Criar um grupo';

  @override
  String get sideCreateSpace => 'Criar um servidor';

  @override
  String get sideJoinSpace => 'Entrar com convite';

  @override
  String get sideInviteFriend => 'Convidar um amigo';

  @override
  String get sideNight => 'Modo noturno';

  @override
  String get sideSaved => 'Mensagens salvas';

  @override
  String get sideSearchChats => 'Conversas';

  @override
  String get sideSearchPeople => 'Pessoas';

  @override
  String get sideSearchMessages => 'Mensagens';

  @override
  String get sideSearchNothing => 'Nada encontrado';

  @override
  String get inviteFriendText =>
      'Envie o link a um amigo: ele cria a conta com o link e aparece na hora nos seus contatos. Se já tiver conta, o link apenas adiciona vocês um ao outro.';

  @override
  String inviteFriendMessage(String link) {
    return 'Fale comigo no Koksha: $link';
  }

  @override
  String get inviteFriendCopy => 'Copiar convite';

  @override
  String get inviteFriendCopied => 'Convite copiado';

  @override
  String previewMine(String text) {
    return 'Você: $text';
  }

  @override
  String get dayToday => 'Hoje';

  @override
  String get dayYesterday => 'Ontem';

  @override
  String dayDate(int day, String month) {
    return '$day de $month';
  }

  @override
  String dayDateYear(int day, String month, int year) {
    return '$day de $month de $year';
  }

  @override
  String get timelineNew => 'Novas mensagens';

  @override
  String get timelineToBottom => 'Para a última mensagem';

  @override
  String channelWelcome(String name) {
    return 'Boas-vindas a #$name';
  }

  @override
  String get channelWelcomeText => 'Este é o começo do canal.';

  @override
  String composerHintTo(String name) {
    return 'Escrever para $name';
  }

  @override
  String composerHintChannel(String name) {
    return 'Escrever em #$name';
  }

  @override
  String get composerStickers => 'Figurinhas';

  @override
  String get msgReact => 'Reagir';

  @override
  String get msgReactMore => 'Outras reações';

  @override
  String get chatMore => 'Mais';

  @override
  String get roomInfo => 'Sobre o grupo';

  @override
  String get personInfo => 'Perfil';

  @override
  String get channelsText => 'Canais de texto';

  @override
  String get channelsVoice => 'Canais de voz';

  @override
  String get spacesBack => 'Todos os servidores';

  @override
  String get userSettings => 'Configurações';

  @override
  String get spaceMenu => 'Menu do servidor';

  @override
  String logoutAsk(String address) {
    return 'Sair de $address neste dispositivo? As conversas nele serão apagadas e você precisará da senha na próxima vez.';
  }

  @override
  String get settingsLogout => 'Sair';

  @override
  String accountsLogoutConfirm(String address) {
    return 'Sair de $address neste dispositivo? As conversas ficam no servidor, você precisará da senha.';
  }

  @override
  String get authTagline => 'Um mensageiro para amigos';

  @override
  String get authLoginSubmit => 'Entrar';

  @override
  String get contactsSearchLabel => 'Encontrar pessoas';

  @override
  String get callSoundOff => 'Silenciar a transmissão';

  @override
  String get callSoundOn => 'Ligar o som';

  @override
  String get callFullscreen => 'Tela cheia';

  @override
  String get callFullscreenExit => 'Sair da tela cheia';

  @override
  String get callNobody => 'Ninguém está aqui agora';

  @override
  String get callJoinAction => 'Entrar';

  @override
  String get voiceConnected => 'Voz conectada';

  @override
  String get voiceElsewhere => 'Você está em uma chamada em outro dispositivo';

  @override
  String get voiceMoveHere => 'Entrar por este dispositivo';

  @override
  String voiceIn(String name) {
    return 'Chamada: $name';
  }

  @override
  String get voiceChatShow => 'Conversa do canal de voz';

  @override
  String get voiceChatHide => 'Ocultar conversa';

  @override
  String get callExpand => 'Expandir a chamada';

  @override
  String get callCollapse => 'Mostrar as mensagens abaixo';

  @override
  String get callChatShow => 'Mostrar o chat';

  @override
  String membersOnline(int count) {
    return 'Online — $count';
  }

  @override
  String membersOffline(int count) {
    return 'Offline — $count';
  }

  @override
  String get membersExpand => 'Mostrar a lista com nomes';

  @override
  String get membersCollapse => 'Recolher para avatares';

  @override
  String membersCountOnline(String members, int online) {
    return '$members, $online online';
  }

  @override
  String callYouNamed(String name) {
    return '$name (você)';
  }

  @override
  String get avatarBadFile => 'Não foi possível abrir a imagem';

  @override
  String get avatarCrop => 'Cortar';

  @override
  String get avatarPreview => 'Como vai ficar:';

  @override
  String get avatarCropHint =>
      'Arraste a imagem com o mouse e ajuste o zoom com a roda ou o controle deslizante.';

  @override
  String get avatarDone => 'Pronto';

  @override
  String get avatarPick => 'Enviar uma imagem';

  @override
  String get avatarChange => 'Mudar imagem';

  @override
  String get avatarRemove => 'Remover';

  @override
  String get profilePhotoSet => 'Enviar foto';

  @override
  String get profilePhotoChange => 'Mudar foto';

  @override
  String get msgRoomAvatar => 'Nova imagem';

  @override
  String roomAvatarBy(String who) {
    return '$who mudou a imagem';
  }

  @override
  String get groupEdit => 'Editar grupo';

  @override
  String get roomPeek => 'Ler discretamente';

  @override
  String get peekChip => 'Discretamente';

  @override
  String get peekHint =>
      'A pessoa não verá que você leu. Pressione para marcar como lida';

  @override
  String get msgPin => 'Fixar';

  @override
  String get msgUnpin => 'Desafixar';

  @override
  String get msgPinned => 'Fixada';

  @override
  String get pinDone => 'Mensagem fixada';

  @override
  String get pinRemoved => 'Mensagem desafixada';

  @override
  String get pinLimit => 'Aqui só um admin pode fixar, até 50 mensagens';

  @override
  String get pinTitle => 'Mensagem fixada';

  @override
  String pinTitleOf(int n, int count) {
    return 'Fixada $n de $count';
  }

  @override
  String get pinsAll => 'Todas as fixadas';

  @override
  String get pinsTitle => 'Mensagens fixadas';

  @override
  String get pinsEmpty => 'Nenhuma mensagem fixada.';

  @override
  String get jumpNotFound => 'Mensagem não encontrada';

  @override
  String get accentTitle => 'Cor de destaque';

  @override
  String get accentDefault => 'Padrão';

  @override
  String get accentCustom => 'Cor personalizada';

  @override
  String get backdropTitle => 'Fundo das conversas';

  @override
  String get callBackdropTitle => 'Fundo da chamada';

  @override
  String get backdropGradient => 'Gradiente';

  @override
  String get backdropPlain => 'Liso';

  @override
  String get backdropDots => 'Pontos';

  @override
  String get backdropWaves => 'Listras';

  @override
  String get backdropImage => 'Imagem';

  @override
  String get backdropPickOther => 'Escolher outra imagem';

  @override
  String get backdropColor => 'Cor de fundo';

  @override
  String get backdropLikeTheme => 'Como no tema';

  @override
  String get backdropDotsColor => 'Cor dos pontos';

  @override
  String get backdropWavesColor => 'Cor das listras';

  @override
  String get backdropMarkStrength => 'Visibilidade';

  @override
  String get gradAccent => 'Como o destaque';

  @override
  String get gradSunset => 'Pôr do sol';

  @override
  String get gradSea => 'Mar';

  @override
  String get gradFire => 'Fogo';

  @override
  String get gradNeon => 'Neon';

  @override
  String get gradSummer => 'Verão';

  @override
  String get gradGraphite => 'Grafite';

  @override
  String get gradPeach => 'Pêssego';

  @override
  String get gradFirst => 'Cor 1';

  @override
  String get gradSecond => 'Cor 2';

  @override
  String get gradStrength => 'Intensidade do gradiente';

  @override
  String get fontTitle => 'Fonte';

  @override
  String get fontSystem => 'Do sistema';

  @override
  String get bubbleRadiusTitle => 'Raio dos cantos das mensagens';

  @override
  String get compactTitle => 'Lista de conversas compacta';

  @override
  String get compactHint => 'Mais conversas cabem na tela';

  @override
  String get appearanceHint =>
      'Arraste a borda da lista de conversas para mudar a largura. A aparência fica salva neste dispositivo.';

  @override
  String get appearanceReset => 'Redefinir aparência';

  @override
  String pixels(int n) {
    return '$n px';
  }

  @override
  String percent(int n) {
    return '$n%';
  }

  @override
  String get secretAttach => 'Anexar um arquivo';

  @override
  String get settingMicrophone => 'Microfone';

  @override
  String get settingSpeaker => 'Saída de som';

  @override
  String get settingCamera => 'Câmera';

  @override
  String get deviceDefault => 'Padrão';

  @override
  String get deviceMissing => 'O dispositivo escolhido está desconectado';

  @override
  String get stickersHint =>
      'Imagens PNG, WebP ou GIF. Você pode editar seus pacotes; adicione os de outras pessoas pressionando uma figurinha em uma conversa.';

  @override
  String get sharedMedia => 'Mídia';

  @override
  String get sharedFiles => 'Arquivos';

  @override
  String get sharedAudio => 'Áudio';

  @override
  String get sharedLinks => 'Links';

  @override
  String get sharedEmpty => 'Nada aqui ainda';

  @override
  String get sharedMore => 'Procurar mais atrás';

  @override
  String get callSoundOnly => 'Só som';

  @override
  String get spaceInviteWho => 'Quem convidar';

  @override
  String get settingCallVolume => 'Volume da chamada';

  @override
  String get settingMicGain => 'Ganho do microfone';

  @override
  String decibels(String value) {
    return '$value dB';
  }

  @override
  String get micTestTitle => 'Nível do microfone';

  @override
  String get micListen => 'Ouvir a mim mesmo';

  @override
  String get micListenStop => 'Parar';

  @override
  String get screenModeTitle => 'O que compartilhar';

  @override
  String get screenModeBoth => 'Vídeo e som';

  @override
  String get screenModeVideo => 'Só vídeo';

  @override
  String get screenModeSound => 'Só som';

  @override
  String get screenSoundScreen =>
      'Som: tudo o que toca no computador, exceto a chamada.';

  @override
  String get screenSoundWindow => 'Som: só deste programa.';

  @override
  String get screenVideoOnlyNote => 'Quem assiste não vai ouvir o computador.';

  @override
  String get callScreenChoose => 'Escolha uma tela ou uma janela';

  @override
  String get screenQualityTitle => 'O que importa mais';

  @override
  String get screenQualitySharp => 'Nitidez';

  @override
  String get screenQualitySmooth => 'Fluidez';

  @override
  String get screenQualityEconomy => 'Economia';

  @override
  String get screenQualitySharpNote =>
      'Texto, código, navegador, desenho. Até 1440p e 30 fps.';

  @override
  String get screenQualitySmoothNote => 'Jogos e vídeo. 1080p, 60 fps.';

  @override
  String get screenQualityEconomyNote =>
      'Internet lenta, sua ou dos amigos. 720p, 30 fps.';

  @override
  String get settingOwnPreview => 'Mostrar minha transmissão para mim';

  @override
  String get settingOwnPreviewDescription =>
      'Os espectadores a veem de qualquer forma. Desligado, o computador trabalha menos.';

  @override
  String get ownPreviewHide => 'Ocultar a prévia para mim';

  @override
  String get ownPreviewHidden => 'Prévia oculta';

  @override
  String get ownPreviewHiddenNote =>
      'Os espectadores veem a transmissão normalmente';

  @override
  String get ownPreviewShow => 'Mostrar';

  @override
  String get settingCardDecoding =>
      'Decodificar transmissões na placa de vídeo';

  @override
  String get settingCardDecodingDescription =>
      'O processador trabalha menos. Desative se a imagem das transmissões ficar com defeito.';

  @override
  String get screenCodecTitle => 'Codec';

  @override
  String screenCodecMissing(String name) {
    return '$name (não suportado)';
  }

  @override
  String get screenCodecAuto => 'Automático';

  @override
  String get screenCodecAutoNote =>
      'A placa de vídeo codifica, se puder; senão, VP9.';

  @override
  String get screenCodecVp9Note =>
      'Nítido com a mesma banda, mas carrega o processador.';

  @override
  String get screenCodecAv1Note =>
      'Ainda mais nítido, mas só com conexão direta; os demais recebem H.264 ou VP9. Sem AV1 na placa de vídeo, pesa muito no processador.';

  @override
  String get screenCodecH264Note =>
      'A placa de vídeo codifica, se puder. Imagem um pouco mais suave.';

  @override
  String get screenCodecVp8Note => 'O mais compatível, mas o menos nítido.';

  @override
  String get screenVideoPause => 'Desligar a imagem';

  @override
  String get screenVideoResume => 'Ligar a imagem';

  @override
  String get screenSoundPause => 'Desligar o som';

  @override
  String get screenSoundResume => 'Ligar o som';

  @override
  String get screenOptions => 'Controles da transmissão';

  @override
  String get screenChange => 'Mudar janela e configurações';

  @override
  String get screenChangeTitle => 'Mudar a transmissão';

  @override
  String get screenChangeApply => 'Aplicar';

  @override
  String get screenSoundOnlyOf => 'Compartilha só som';

  @override
  String get screenSoundOnlyMine => 'Você está compartilhando só som';

  @override
  String get streamSlowMine =>
      'Sua internet é lenta demais para esta transmissão';

  @override
  String get streamSlowSharer => 'Conexão ruim com quem compartilha';

  @override
  String get streamSlowComputer =>
      'O computador de quem compartilha não está dando conta';

  @override
  String get streamSlowMyComputer => 'Seu computador não está dando conta';

  @override
  String get streamSlowViewer =>
      'Qualidade reduzida: um espectador tem internet lenta';

  @override
  String get streamSlowServer =>
      'O servidor de chamadas está ocupado com outras transmissões';

  @override
  String get settingDirectStreams => 'Transmissões diretas';

  @override
  String get settingDirectStreamsDescription =>
      'Em chamadas pessoais e grupos de até 5 pessoas, a transmissão vai de pessoa para pessoa, sem passar pelo servidor. Os participantes veem os endereços IP uns dos outros.';

  @override
  String get settingDirectStreamsBig =>
      'Diretas também em servidores e grupos grandes';

  @override
  String get settingDirectStreamsBigDescription =>
      'Outros, até desconhecidos, saberão seu endereço IP, e cada espectador ocupa o envio de quem compartilha.';

  @override
  String get directTitle => 'Caminho';

  @override
  String get directWay => 'Direto';

  @override
  String get directServer => 'Pelo servidor';

  @override
  String get directWayNote => 'Sem o servidor, até 4 espectadores.';

  @override
  String get directServerNote => 'Os endereços IP ficam ocultos.';

  @override
  String get directShareTitle => 'Transmitir direto?';

  @override
  String directShareText(int speed) {
    return 'Os espectadores saberão seu endereço IP e você os deles. Cada espectador usa até $speed Mbit/s do seu envio.';
  }

  @override
  String get directWatchTitle => 'Assistir direto?';

  @override
  String directWatchText(String name) {
    return '$name transmite direto, sem o servidor. Vocês saberão o endereço IP um do outro.';
  }

  @override
  String get screenVideoOffByMe => 'Você desligou a imagem da transmissão';

  @override
  String get screenListen => 'Ouvir a transmissão';

  @override
  String get screenUnlisten => 'Parar de ouvir a transmissão';

  @override
  String get screenVolume => 'Volume da transmissão';

  @override
  String screenVolumeOf(String name) {
    return 'Transmissão: $name';
  }

  @override
  String get callConfirm => 'Ligar?';

  @override
  String get callConfirmGroup => 'Iniciar uma chamada em grupo?';

  @override
  String get callConfirmYes => 'Ligar';

  @override
  String get cameraTitle => 'Câmera';

  @override
  String get cameraQualityTitle => 'Qualidade';

  @override
  String get cameraQuality480 => '480p: internet lenta';

  @override
  String get cameraQuality720 => '720p: normal';

  @override
  String get cameraQuality1080 => '1080p: nítida';

  @override
  String get cameraMirror => 'Espelhar minha imagem';

  @override
  String get cameraMirrorNote => 'Os outros veem você como é.';

  @override
  String get cameraTurnOn => 'Ligar a câmera';

  @override
  String get cameraFailed =>
      'A câmera não abriu. Outro programa pode estar usando-a.';

  @override
  String get cameraOpening => 'Abrindo a câmera…';

  @override
  String get cameraOptions => 'Configurações da câmera';

  @override
  String get cameraPreviewAndOn => 'Visualizar e ligar…';

  @override
  String get micOptions => 'Configurações do microfone';

  @override
  String get micAllSettings => 'Todas as configurações do microfone…';

  @override
  String get drawMove =>
      'Selecionar: mover, alterar ou excluir qualquer desenho';

  @override
  String get drawLaser => 'Ponteiro: um rastro brilhante que some logo';

  @override
  String get drawCurve =>
      'Curva: trace uma linha, mova o mouse para curvá-la e clique';

  @override
  String get drawPoly =>
      'Polilinha: clique ponto a ponto; termine com o botão direito, Esc ou clique duplo';

  @override
  String get drawText => 'Texto: clique, digite e pressione Enter';

  @override
  String get drawTextHint => 'Texto…';

  @override
  String get drawCurveHint => 'Mova o mouse para curvar e clique';

  @override
  String get drawImage => 'Imagem do computador';

  @override
  String get drawImageHint =>
      'Arraste para marcar o lugar da imagem ou apenas clique. Esc para cancelar';

  @override
  String get drawImageFailed => 'Não foi possível abrir a imagem';

  @override
  String get drawImageNoClipboard => 'Não há imagem na área de transferência';

  @override
  String get drawLock =>
      'Bloquear: não pode ser movido ou apagado por acidente';

  @override
  String get drawUnlock => 'Desbloquear';

  @override
  String get drawResize => 'Arraste para redimensionar';

  @override
  String get drawWidth => 'Espessura';

  @override
  String get drawAlpha => 'Opacidade';

  @override
  String get drawTail => 'Rastro';

  @override
  String drawTailSeconds(String value) {
    return '$value s';
  }

  @override
  String get drawColor => 'Cor';

  @override
  String get drawColorCustom => 'Cor personalizada';

  @override
  String get drawTextEdit => 'Editar texto';

  @override
  String get drawFontSans => 'Normal';

  @override
  String get drawFontRound => 'Arredondada';

  @override
  String get drawFontSerif => 'Com serifa';

  @override
  String get drawFontMono => 'Monoespaçada';

  @override
  String get drawFontHand => 'Manuscrita';

  @override
  String get drawFontPoster => 'Cartaz';

  @override
  String get drawTextBold => 'Negrito';

  @override
  String get drawTextSize => 'Tamanho';

  @override
  String get drawPlateNone => 'Sem fundo';

  @override
  String get drawPlateDark => 'Fundo escuro';

  @override
  String get drawPlateLight => 'Fundo claro';

  @override
  String get drawPlateColor => 'Fundo na cor do texto';

  @override
  String get drawBackground => 'Cor e padrão do quadro';

  @override
  String get drawPattern => 'Padrão';

  @override
  String get drawPatternNone => 'Sem padrão';

  @override
  String get drawPatternDots => 'Pontos';

  @override
  String get drawPatternGrid => 'Grade';

  @override
  String get drawPatternLines => 'Linhas';

  @override
  String get drawLook => 'Cor e espessura';

  @override
  String get drawImagePaste => 'Imagem da área de transferência';

  @override
  String get drawSave => 'Salvar desenho';

  @override
  String get drawFade => 'Desaparece sozinho';

  @override
  String get drawMoveHandle => 'Mover';

  @override
  String get drawSaveSnapshot => 'Captura com o desenho';

  @override
  String get drawSaveBoard => 'Quadro com o fundo';

  @override
  String get drawSaveOnly => 'Somente o desenho';

  @override
  String drawSaveToChat(String what) {
    return '$what: para o chat da chamada';
  }

  @override
  String drawSaveToFile(String what) {
    return '$what: para um arquivo';
  }

  @override
  String drawSaved(String path) {
    return 'Desenho salvo: $path';
  }

  @override
  String get drawSentToChat => 'Desenho enviado para a conversa';

  @override
  String get drawNothingToUndo => 'Nada mais para desfazer';

  @override
  String get drawCleared => 'O que foi apagado voltou';

  @override
  String get drawPerm => 'Quem pode desenhar na minha tela';

  @override
  String get drawPermAll => 'Todos';

  @override
  String get drawPermNone => 'Ninguém';

  @override
  String get drawPermSome => 'Só pessoas escolhidas';

  @override
  String get drawForbidden => 'Quem compartilha desativou o desenho para você';

  @override
  String get callRecordCall =>
      'Gravar a chamada, ela será enviada para a conversa';

  @override
  String get callRecordCallAsk => 'Gravar a chamada, todos serão consultados';

  @override
  String get callRecordCallStop => 'Parar de gravar a chamada';

  @override
  String callRecordStream(String name) {
    return 'Gravar a transmissão: $name';
  }

  @override
  String get callRecordMine => 'Gravar minha tela';

  @override
  String get callRecordStreamStop => 'Parar de gravar a transmissão';

  @override
  String get callRecordNoStreams => 'Ninguém está compartilhando a tela agora';

  @override
  String get callRecordingStream => 'Gravando a transmissão';

  @override
  String callRecordingStreamBy(String names) {
    return 'Gravando a transmissão: $names';
  }

  @override
  String get callRecordSent =>
      'A gravação da chamada foi enviada para a conversa';

  @override
  String get windowMinimize => 'Minimizar';

  @override
  String get windowMaximize => 'Maximizar';

  @override
  String get settingMicCompress => 'Compressor';

  @override
  String get settingMicCompressDescription =>
      'Deixa o baixo mais alto e o alto mais baixo: a voz soa uniforme.';

  @override
  String get settingMicLimiter => 'Limitador';

  @override
  String get settingMicLimiterDescription =>
      'Um grito ou uma batida na mesa não vai ensurdecer os outros.';

  @override
  String get settingCallSounds => 'Sons da chamada';

  @override
  String get settingCallSoundsDescription =>
      'Alguém entrou ou saiu, um clique ao ligar ou desligar o microfone.';

  @override
  String get settingNotifyMode => 'O que notificar';

  @override
  String get notifyAll => 'Todas as mensagens';

  @override
  String get notifyPersonal => 'Só mensagens diretas';

  @override
  String get notifyOff => 'Nada';

  @override
  String get settingMessageSound => 'Som de mensagem';

  @override
  String get settingMessageSoundDescription =>
      'Um sinal suave quando chega uma nova mensagem.';

  @override
  String get settingNoticeCards => 'Cartões de mensagem no aplicativo';

  @override
  String get settingNoticeCardsDescription =>
      'Uma mensagem de outra conversa aparece como um cartão no canto superior direito.';

  @override
  String get penPanel => 'Desenho na tela';

  @override
  String get penStart => 'Desenhar na tela (Ctrl+Shift+D)';

  @override
  String get penStop => 'Parar de desenhar na tela';

  @override
  String get penDone => 'Pronto';

  @override
  String get callControlPanel => 'Controle da tela';

  @override
  String get controlMouse => 'Mouse';

  @override
  String get controlKeyboard => 'Teclado';

  @override
  String get controlSystem => 'Janelas do sistema';

  @override
  String get controlSystemNote =>
      'O prompt de comando, o PowerShell, o editor do registro, o gerenciador de tarefas e os atalhos com a tecla Win continuam fechados. Podem ser abertos à parte.';

  @override
  String controlSystemAsk(String name, String what) {
    return '$name pede para abrir: $what';
  }

  @override
  String get controlSystemWarning =>
      'Pelas janelas do sistema dá para mudar ou apagar qualquer coisa no seu computador. Permita só se confiar nessa pessoa e vir o que acontece.';

  @override
  String get controlSystemOne => 'Só esta janela';

  @override
  String get controlSystemAll => 'Tudo até o fim';

  @override
  String get controlSystemIsClosed => 'As janelas do sistema estão fechadas.';

  @override
  String get controlSystemIsOpen =>
      'As janelas do sistema estão abertas até o fim do controle.';

  @override
  String controlSystemOneOpen(String what) {
    return 'Uma janela está aberta: $what.';
  }

  @override
  String controlClosed(String what) {
    return 'Fechado para o controle: $what';
  }

  @override
  String get controlClosedAsk => 'Pedir acesso';

  @override
  String get controlClosedWaiting => 'Aguardando resposta…';

  @override
  String controlClosedRefused(String what) {
    return 'Acesso não concedido: $what';
  }

  @override
  String get systemCommandLine => 'Prompt de comando';

  @override
  String get systemPowerShell => 'PowerShell';

  @override
  String get systemTerminal => 'Terminal';

  @override
  String get systemRegistry => 'Editor do registro';

  @override
  String get systemTaskManager => 'Gerenciador de tarefas';

  @override
  String get systemManagement => 'Gerenciamento do computador';

  @override
  String get systemRun => 'Executar';

  @override
  String get systemWinKey => 'atalhos com a tecla Win';

  @override
  String get controlEmergency =>
      'Parada de emergência: Esc duas vezes ou Ctrl+Alt+Esc';

  @override
  String get settingsSectionConnection => 'Conexão';

  @override
  String get qualityExcellent => 'excelente';

  @override
  String get qualityGood => 'boa';

  @override
  String get qualityPoor => 'ruim';

  @override
  String get qualityLost => 'conexão perdida';

  @override
  String get qualityUnknown => 'ainda desconhecido';

  @override
  String get statVoice => 'Voz';

  @override
  String get statNoCall =>
      'Você não está em uma chamada. Entre em um canal de voz para ver aqui o ping e as perdas.';

  @override
  String get statPing => 'Ping';

  @override
  String get statQuality => 'Qualidade da conexão';

  @override
  String get statLoss => 'Perda';

  @override
  String get statJitter => 'Jitter';

  @override
  String get statCodec => 'Codec';

  @override
  String get statTraffic => 'Envio / recebimento';

  @override
  String get statVideoOut => 'Seu vídeo';

  @override
  String get statVideoIn => 'Vídeo recebido';

  @override
  String get statChat => 'Conversa';

  @override
  String get statState => 'Estado';

  @override
  String get statConnected => 'Conectado';

  @override
  String get statReconnecting => 'Reconectando…';

  @override
  String get statServer => 'Endereço do servidor';

  @override
  String get statServerSection => 'Servidor (só admins veem)';

  @override
  String get statLoading => 'Consultando o servidor…';

  @override
  String get statUptime => 'Tempo ativo';

  @override
  String get statCpu => 'Carga do processador';

  @override
  String get statMemory => 'Memória';

  @override
  String get statMemoryApp => 'Usada pelo mensageiro';

  @override
  String get statDisk => 'Espaço livre em disco';

  @override
  String get statFiles => 'Arquivos nas conversas';

  @override
  String get statOnline => 'Online / em chamadas';

  @override
  String get statUsers => 'Usuários / mensagens';

  @override
  String get statOpen => 'Estatísticas da conexão';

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
  String get codeTitle => 'Código de criptografia';

  @override
  String get codeHintCall =>
      'Compare estes emojis com os outros por voz. Se forem iguais para todos, só vocês ouvem a conversa.';

  @override
  String get codeHintSecret =>
      'Compare estes emojis com a outra pessoa por outro meio. Se forem iguais, só vocês dois podem ler a conversa.';

  @override
  String get windowOpenMini => 'Minijanela acima de todos os programas';

  @override
  String get callMutedByAdmin => 'Silenciado por um admin';

  @override
  String get callMuteForAll => 'Silenciar para todos';

  @override
  String get callUnmuteForAll => 'Ativar o microfone';

  @override
  String get leaveCallTitle => 'Você está em uma chamada';

  @override
  String get leaveCallText => 'Trocar de conta vai encerrar a chamada.';

  @override
  String get leaveCallStay => 'Ficar';

  @override
  String get leaveCallGo => 'Sair da chamada e trocar';

  @override
  String floatingSoundOnly(String name) {
    return '$name: só som';
  }

  @override
  String get floatingShow => 'Mostrar a imagem';

  @override
  String get floatingHide => 'Ocultar a imagem, só som';

  @override
  String get floatingOpen => 'Abrir a chamada';

  @override
  String get callLogTitle => 'Chamada';

  @override
  String get callLogNoAnswer => 'Sem resposta';

  @override
  String get callLogMissed => 'Chamada perdida';

  @override
  String get callLogOutgoing => 'Chamada feita';

  @override
  String get callLogIncoming => 'Chamada recebida';

  @override
  String get callLogWithoutMe => 'Uma chamada sem você';

  @override
  String get callLogAgain => 'Ligar de novo';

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
  String get spellNone => 'Sem sugestões';

  @override
  String get spellLearn => 'Adicionar ao dicionário';

  @override
  String get fieldCut => 'Recortar';

  @override
  String get fieldPaste => 'Colar';

  @override
  String get fieldSelectAll => 'Selecionar tudo';

  @override
  String get sendSpoiler => 'Enviar como spoiler';

  @override
  String get ttlCustom => 'Tempo personalizado…';

  @override
  String get ttlTitle => 'Mensagem temporária';

  @override
  String get ttlHours => 'Horas';

  @override
  String get ttlMinutes => 'Minutos';

  @override
  String get ttlSeconds => 'Segundos';

  @override
  String ttlHint(String ttl) {
    return 'Desaparece $ttl depois de aberta';
  }

  @override
  String get ttlRange => 'De 1 segundo a 23:59:59';

  @override
  String get ttlDone => 'Pronto';

  @override
  String get scheduledSendNow => 'Enviar agora';

  @override
  String scheduledMore(int count) {
    return 'Mais $count';
  }

  @override
  String get dropHint => 'Solte os arquivos para enviá-los';

  @override
  String get attachSpoiler => 'Ocultar sob um spoiler';

  @override
  String get attachSpoilerHint =>
      'A imagem ou o vídeo ficam borrados até serem pressionados';

  @override
  String get attachDisappearing => 'Mensagem temporária';

  @override
  String get attachDisappearingHint =>
      'A outra pessoa abre com um toque e então começa a contagem';

  @override
  String get imageCopied => 'Imagem copiada';

  @override
  String get imageCopyFailed => 'Não foi possível copiar a imagem';

  @override
  String get imageCopy => 'Copiar imagem';

  @override
  String get fileSaveAs => 'Salvar em Downloads';

  @override
  String get spoilerHint => 'Spoiler';

  @override
  String get videoSound => 'Som';

  @override
  String get videoExpand => 'Tela cheia';

  @override
  String get stickerMake => 'Fazer uma figurinha';

  @override
  String get stickerCopy => 'Copiar a figurinha para meu pacote';

  @override
  String get msgReaders => 'Lida por';

  @override
  String msgReadAt(String when) {
    return 'Lida $when';
  }

  @override
  String get msgNotRead => 'Ainda não lida';

  @override
  String get msgReactions => 'Reações';

  @override
  String whenToday(String time) {
    return 'hoje às $time';
  }

  @override
  String get readersNone => 'Ninguém leu ainda';

  @override
  String msgOpenHidden(String ttl) {
    return 'Pressione para abrir · desaparece em $ttl';
  }

  @override
  String get msgForwardedHidden => 'Mensagem encaminhada';

  @override
  String get draftLabel => 'Rascunho:';

  @override
  String get msgForwardSearch => 'Buscar uma conversa';

  @override
  String get msgForwardHide => 'Ocultar o autor';

  @override
  String msgForwardSend(int count) {
    return 'Encaminhar para $count';
  }

  @override
  String get stickerToPack => 'Pacote';

  @override
  String get stickerEmoji => 'Emoji';

  @override
  String get stickerMakeTitle => 'Nova figurinha';

  @override
  String get stickerPickFirst => 'Escolha uma imagem';

  @override
  String get stickerBadImage => 'Não foi possível ler a imagem';

  @override
  String get stickerPickImage => 'Escolher uma imagem';

  @override
  String get stickerOutline => 'Contorno branco';

  @override
  String get stickerOutlineHint => 'Melhor para imagens com fundo transparente';

  @override
  String get stickerNamePack => 'Dê um nome ao novo pacote';

  @override
  String get stickerTelegram => 'Pacote do Telegram';

  @override
  String get stickerTelegramTitle => 'Figurinhas do Telegram';

  @override
  String get stickerTelegramHint =>
      'Cole o link de um pacote. Todas as figurinhas, inclusive as animadas, viram um pacote seu.';

  @override
  String get stickerTelegramLink => 'Link do pacote';

  @override
  String get stickerTelegramImport => 'Importar';

  @override
  String get stickerRecent => 'Recentes';

  @override
  String get stickerRecentRemove => 'Remover dos recentes';

  @override
  String get stickerFavorites => 'Favoritas';

  @override
  String get stickerFavoriteAdd => 'Adicionar às favoritas';

  @override
  String get stickerFavoriteRemove => 'Remover das favoritas';

  @override
  String get stickerFavoritesEmpty =>
      'Adicione figurinhas às favoritas pelo menu delas e elas aparecerão aqui.';

  @override
  String stickerFavoritesFull(int max) {
    return 'Cabem $max figurinhas favoritas. Remova algumas para adicionar outras.';
  }

  @override
  String get stickerTelegramUpdate => 'Atualizar do Telegram';

  @override
  String get stickerTelegramUpdated => 'Pacote atualizado';

  @override
  String get stickerTelegramSame => 'O pacote não mudou no Telegram';

  @override
  String get stickerAdd => 'Adicionar figurinhas';

  @override
  String get statusBusyFeminine => 'Ocupado';

  @override
  String contactRequestTitle(String name) {
    return 'Pedido de contato: $name';
  }

  @override
  String get contactRequestNote => 'Mensagem com o pedido';

  @override
  String get contactRequestNoteHint => 'Por exemplo: oi, é a Anna do trabalho';

  @override
  String contactRequestNoteLimit(int max) {
    return 'Opcional, até $max caracteres';
  }

  @override
  String get contactRequestSend => 'Enviar pedido';

  @override
  String get contactAdded => 'Adicionado aos contatos';

  @override
  String get contactWants => 'Quer adicionar você aos contatos';

  @override
  String contactsBlockAsk(String name) {
    return '$name não poderá escrever nem ligar para você. É possível desbloquear em contatos.';
  }

  @override
  String get friendInviteTitle => 'Convite de contato';

  @override
  String friendInviteAsk(String address) {
    return 'Adicionar $address aos contatos?';
  }

  @override
  String get memberMakeAdmin => 'Tornar admin';

  @override
  String get memberRemoveAdmin => 'Remover direitos de admin';

  @override
  String get memberAllowInvite => 'Permitir convidar';

  @override
  String get memberDenyInvite => 'Proibir convidar';

  @override
  String get memberAllowChannels => 'Permitir criar canais';

  @override
  String get memberDenyChannels => 'Proibir criar canais';

  @override
  String get memberKickSpace => 'Remover do servidor';

  @override
  String get memberKickGroup => 'Remover do grupo';

  @override
  String get memberKickTitle => 'Remover membro';

  @override
  String memberKickAsk(String name, String room) {
    return 'Remover $name de “$room”?';
  }

  @override
  String get memberKick => 'Remover';

  @override
  String get roleInviter => 'pode convidar';

  @override
  String get roleChannelMaker => 'pode criar canais';

  @override
  String get deletePasswordNeeded => 'Digite a senha da sua conta';

  @override
  String get deletePasswordWrong => 'Senha incorreta';

  @override
  String get deletePassword => 'Senha da conta';

  @override
  String get deleteForbidden => 'Só o dono pode excluir';

  @override
  String get deleteGroup => 'Excluir grupo';

  @override
  String get deleteSpace => 'Excluir servidor';

  @override
  String get deleteChannel => 'Excluir canal';

  @override
  String get deleteChat => 'Excluir conversa';

  @override
  String get deleteAction => 'Excluir';

  @override
  String deleteGroupAsk(String name) {
    return 'O grupo “$name” e todas as suas mensagens desaparecerão para todos os membros. Isso não pode ser desfeito.';
  }

  @override
  String deleteSpaceAsk(String name) {
    return 'O servidor “$name”, todos os seus canais e mensagens desaparecerão para todos os membros. Isso não pode ser desfeito.';
  }

  @override
  String deleteChannelAsk(String name) {
    return 'O canal “$name” e suas mensagens desaparecerão para todos. Isso não pode ser desfeito.';
  }

  @override
  String deleteChatAsk(String name) {
    return 'Excluir a conversa com $name? Ela desaparecerá de todos os seus dispositivos.';
  }

  @override
  String deleteForBoth(String name) {
    return 'Excluir também para $name';
  }

  @override
  String groupLeaveAsk(String name) {
    return 'Sair do grupo “$name”? Você só poderá voltar se for adicionado de novo.';
  }

  @override
  String roomDeletedBy(String who, String title) {
    return '$who: conversa “$title” excluída';
  }

  @override
  String birthdayTodayHint(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '🎂 Aniversários de hoje: $names!',
      one: '🎂 Hoje é aniversário de $names!',
    );
    return '$_temp0';
  }

  @override
  String get proposeTitle => 'Sugerir um membro';

  @override
  String get proposeText =>
      'Você não pode convidar para este servidor. Escolha quem sugerir, e o dono ou um admin decidirá.';

  @override
  String get proposeNobody => 'Todos os seus contatos já estão no servidor';

  @override
  String get proposeAction => 'Sugerir';

  @override
  String get proposeDone => 'Sugerido';

  @override
  String get proposalsTitle => 'Membros sugeridos';

  @override
  String proposalsCount(int count) {
    return 'Membros sugeridos: $count';
  }

  @override
  String get proposalsNone => 'Nenhuma sugestão';

  @override
  String proposalBy(String name) {
    return 'Sugerido por $name';
  }

  @override
  String spaceMenuProposals(int count) {
    return 'Menu do servidor · sugestões: $count';
  }

  @override
  String get channelAccess => 'Quem vê o canal';

  @override
  String channelAccessOf(String name) {
    return 'Quem vê o canal “$name”';
  }

  @override
  String get channelAccessHint =>
      'Só admins e as pessoas que você marcar veem o canal';

  @override
  String get channelAccessNobody =>
      'Por enquanto o servidor só tem admins, eles veem tudo';

  @override
  String get personCommonHidden =>
      'Esta pessoa oculta grupos e servidores em comum';

  @override
  String get privacyHideCommon => 'Ocultar grupos e servidores em comum';

  @override
  String get privacyHideCommonDescription =>
      'Os outros não verão no seu perfil quais grupos vocês têm em comum';

  @override
  String get profileRealName => 'Nome e sobrenome';

  @override
  String get profileRealNameHint =>
      'Com eles é possível encontrar você na busca. Nas conversas só aparecem se você permitir abaixo.';

  @override
  String get profileFirstName => 'Nome';

  @override
  String get profileLastName => 'Sobrenome';

  @override
  String get profileColor => 'Cor do nome';

  @override
  String get profileColorHint => 'Seu nome tem esta cor em grupos e servidores';

  @override
  String get profileColorPick => 'Escolher uma cor';

  @override
  String get profileColorReset => 'Restaurar a cor comum';

  @override
  String get profileGender => 'Gênero';

  @override
  String get profileGenderHint =>
      'Só você vê. Alguns idiomas usam isso para escolher as terminações das palavras.';

  @override
  String get profileGenderNone => 'Não informado';

  @override
  String get profileGenderMale => 'Masculino';

  @override
  String get profileGenderFemale => 'Feminino';

  @override
  String trayUnread(String app, int count) {
    return '$app — não lidas: $count';
  }

  @override
  String unreadCount(int count) {
    return 'Não lidas: $count';
  }

  @override
  String get fileReveal => 'Mostrar na pasta';

  @override
  String p2pDone(String name) {
    return 'Arquivo “$name” baixado';
  }

  @override
  String get mutedTitle => 'Conversas silenciadas';

  @override
  String get mutedEmpty =>
      'As notificações estão ativadas em todas as conversas.';

  @override
  String get mutedEnable => 'Ativar';

  @override
  String mutedChannel(String space, String channel) {
    return '$space — $channel';
  }

  @override
  String get storageDownloads => 'Downloads';

  @override
  String get storageDownloadsHint =>
      'Arquivos e gravações de chamadas são salvos aqui';

  @override
  String get storageDownloadsOpen => 'Abrir downloads';

  @override
  String get storageFull =>
      'Seu espaço no servidor acabou: novos arquivos não serão enviados até você excluir os antigos.';

  @override
  String get storageAlmostFull =>
      'Seu espaço no servidor está quase cheio. Exclua o que não precisa em “Meus arquivos”.';

  @override
  String get storagePlaceAll => 'Em toda parte';

  @override
  String get storagePlaceOther => 'Figurinhas, avatares e outros';

  @override
  String get storagePlaceGone => 'Uma conversa que não existe mais';

  @override
  String storagePlaceSize(String name, String size) {
    return '$name — $size';
  }

  @override
  String get storageFilterAll => 'Todos';

  @override
  String get storageFilterMedia => 'Mídia';

  @override
  String get storageFilterFiles => 'Arquivos';

  @override
  String get storageOrderOldest => 'Mais antigos primeiro';

  @override
  String get storageNothing => 'Nada corresponde a este filtro.';

  @override
  String storageSelectAll(int count) {
    return 'Selecionar tudo ($count)';
  }

  @override
  String get roomStorage => 'Meus arquivos nesta conversa';

  @override
  String get logTitle => 'Registro do aplicativo';

  @override
  String get logHint =>
      'Início, conexão, chamadas, erros. Sem textos de mensagens, os endereços ficam ocultos. Só é enviado com o seu relato.';

  @override
  String get logOpen => 'Mostrar registro';

  @override
  String storageAge(String age) {
    String _temp0 = intl.Intl.selectLogic(age, {
      'week': 'Mais de uma semana',
      'month': 'Mais de um mês',
      'quarter': 'Mais de três meses',
      'year': 'Mais de um ano',
      'other': 'Todo o período',
    });
    return '$_temp0';
  }

  @override
  String get themeGroupSidebar => 'Lista de conversas à esquerda';

  @override
  String get themeGroupPanel => 'Painel inferior: perfil e chamada';

  @override
  String get themeGroupBubbles => 'Balões de mensagem';

  @override
  String get themeGroupComposer => 'Campo de mensagem';

  @override
  String get themeGroupMembers => 'Membros à direita';

  @override
  String get themeGroupMenu => 'Menu';

  @override
  String get themeGroupWindow => 'Janelas e configurações';

  @override
  String get themeGroupPalette => 'Paleta comum';

  @override
  String get themeGroupPaletteHint =>
      'Estas cores mudam vários lugares de uma vez. Para mudar só uma coisa, procure-a nos grupos acima.';

  @override
  String get themeElSidebar => 'Fundo da lista de conversas';

  @override
  String get themeElSearch => 'Campo de busca';

  @override
  String get themeElPanel => 'Fundo dos painéis';

  @override
  String get themeElComposer => 'Fundo do campo de mensagem';

  @override
  String get themeElMembers => 'Fundo do painel de membros';

  @override
  String get themeElMenu => 'Fundo do menu';

  @override
  String get themeElWindow => 'Fundo das janelas';

  @override
  String get themeElRowHover => 'Conversa sob o cursor';

  @override
  String get themeElRowActive => 'Conversa selecionada';

  @override
  String get themeEditorDone => 'Pronto';

  @override
  String get themeEditorHint =>
      'Você pode mover e recolher esta janela. O aplicativo ao lado muda na hora, e o lugar colorido por um grupo ganha um contorno.';

  @override
  String get toolExpand => 'Expandir';

  @override
  String get toolCollapse => 'Recolher';

  @override
  String get toolCancel => 'Fechar sem salvar';

  @override
  String get previewButton => 'Botão';

  @override
  String get previewLink => 'Link';

  @override
  String get previewChatSelected => 'Conversa selecionada';

  @override
  String get previewChatHover => 'Conversa sob o cursor';

  @override
  String get previewChat => 'Conversa comum';

  @override
  String get previewHello => 'Oi!';

  @override
  String get previewMyName => 'Meu nome';

  @override
  String get previewName => 'Anna';

  @override
  String get previewMessage => 'Mensagem comum';

  @override
  String get previewTheirs => 'Mensagem de outra pessoa';

  @override
  String get previewTyped => 'Texto digitado';

  @override
  String get previewHint => 'Dica em um campo vazio';

  @override
  String get previewSend => 'Enviar';

  @override
  String get previewMenuItem => 'Responder';

  @override
  String get previewMenuHover => 'Copiar';

  @override
  String get previewWindowTitle => 'Título da janela';

  @override
  String get previewWindowText => 'Texto dentro de uma janela';

  @override
  String get previewField => 'Campo de entrada';

  @override
  String get previewMineBubble => 'Minha mensagem';

  @override
  String get msgUnselect => 'Desmarcar';

  @override
  String get msgSelectCancel => 'Cancelar seleção';

  @override
  String get penMouse => 'Mouse comum, sem desenhar (Esc)';

  @override
  String get adminTitle => 'Administração do servidor';

  @override
  String get adminOverview => 'Carga';

  @override
  String get adminSettings => 'Configurações';

  @override
  String get adminUsers => 'Pessoas';

  @override
  String get adminServers => 'Servidores';

  @override
  String get adminSettingsHint =>
      'Depois de salvar, o servidor reinicia e a conexão cai por alguns segundos. Domínio, HTTPS e chamadas são alterados pelo instalador.';

  @override
  String get adminSave => 'Salvar';

  @override
  String get adminSaved => 'Configurações salvas';

  @override
  String adminRejected(String reason) {
    return 'O servidor recusou a configuração: $reason';
  }

  @override
  String get adminSecretSet => 'Definido. Digite um novo valor para substituir';

  @override
  String get adminUserSearch => 'Buscar por nome';

  @override
  String get adminIsAdmin => 'admin';

  @override
  String get adminBlocked => 'acesso fechado';

  @override
  String adminRegistered(String date) {
    return 'desde $date';
  }

  @override
  String get adminGiveRights => 'Tornar admin do servidor';

  @override
  String get adminRemoveRights => 'Remover direitos de admin';

  @override
  String get adminBlock => 'Fechar acesso';

  @override
  String get adminUnblock => 'Abrir acesso';

  @override
  String adminBlockTitle(String name) {
    return 'Fechar o acesso de $name?';
  }

  @override
  String get adminBlockText =>
      'A pessoa será desconectada em todos os dispositivos e não poderá entrar até você abrir o acesso de novo. As conversas dela permanecem.';

  @override
  String get adminServersHint =>
      'Os servidores se conhecem sozinhos. Aos mais estáveis eles entregam cópias criptografadas das contas para guardar. Se você tem vários servidores, marque-os como de confiança em cada um.';

  @override
  String get adminBackedUp => 'Pessoas com cópia de reserva';

  @override
  String get adminMirrorsHere => 'Cópias guardadas aqui para outros';

  @override
  String get adminServerDomain => 'Domínio de outro servidor';

  @override
  String get adminServerAdd => 'Apresentar';

  @override
  String adminServerAdded(String domain) {
    return 'Servidor $domain adicionado';
  }

  @override
  String get adminServersEmpty => 'Nenhum outro servidor conhecido ainda';

  @override
  String get adminServerUp => 'online';

  @override
  String adminServerDown(String time) {
    return 'sem resposta desde $time';
  }

  @override
  String get adminServerOpen => 'cadastro aberto';

  @override
  String get adminServerMirrors => 'guarda cópias';

  @override
  String get adminServerTelegram => 'ajuda com figurinhas';

  @override
  String get adminServerTrusted => 'de confiança';

  @override
  String get adminServerTrust => 'Confiar';

  @override
  String get adminServerUntrust => 'Deixar de confiar';

  @override
  String get adminServerTrustNew => 'É meu servidor, confiar nele';

  @override
  String adminServerTrustDone(String domain) {
    return '$domain agora é de confiança. Marque este servidor lá também: a confiança vale em um só sentido.';
  }

  @override
  String adminServerUntrustDone(String domain) {
    return '$domain não é mais de confiança';
  }

  @override
  String get backupServerSearching =>
      'Ainda não há servidor adequado, nenhuma cópia é guardada';

  @override
  String get backupServerAuto => 'Escolher automaticamente';

  @override
  String get backupServerAutoOn =>
      'O servidor de reserva será escolhido automaticamente';

  @override
  String outageNoBackup(String since) {
    return 'O servidor não responde desde $since. A conta não tem servidor de reserva. O histórico está disponível, e novas mensagens serão enviadas quando o servidor voltar.';
  }

  @override
  String outageReady(String since, String server) {
    return 'O servidor não responde desde $since. Você pode continuar no servidor de reserva $server.';
  }

  @override
  String outageBackupSilent(String since, String server) {
    return 'O servidor não responde desde $since, e o de reserva $server também não. Verifique sua rede.';
  }

  @override
  String get outageMove => 'Mudar para o de reserva';

  @override
  String get outageMoveTitle => 'Mudança para o servidor de reserva';

  @override
  String outageMoveHelp(String server) {
    return 'A conta continuará em $server. Seus contatos saberão o novo endereço sozinhos, e as conversas anteriores ficam neste dispositivo para leitura. Digite sua senha atual.';
  }

  @override
  String get outageNoCopy => 'Este servidor não tem uma cópia da conta';

  @override
  String get chatArchived =>
      'Conversas do servidor anterior. São somente para leitura.';

  @override
  String get setName => 'Nome do servidor';

  @override
  String get setNameHelp => 'Os usuários o veem.';

  @override
  String get setRegistration => 'Cadastro';

  @override
  String get setRegistrationHelp => 'Quem pode criar uma conta no servidor.';

  @override
  String get setInvite => 'Código do servidor';

  @override
  String get setInviteHelp =>
      'A primeira conta é criada com ele. Os demais entram com convites de uso único.';

  @override
  String get setFileMax => 'Maior arquivo, MB';

  @override
  String get setFileMaxHelp =>
      'Arquivos maiores são enviados diretamente entre as pessoas.';

  @override
  String get setFileQuota => 'Espaço por pessoa, MB';

  @override
  String get setFileQuotaHelp =>
      'Quantos arquivos no total uma pessoa pode enviar. 0 significa sem limite.';

  @override
  String get setDiskReserve => 'Espaço livre a reservar, MB';

  @override
  String get setDiskReserveHelp =>
      'Quando resta menos, novos arquivos são recusados, mas as mensagens continuam funcionando. 0 significa sem reserva.';

  @override
  String get setStun => 'Servidores STUN';

  @override
  String get setStunHelp =>
      'Ajudam a enviar arquivos diretamente, host:port separados por vírgulas. Vazio: só a rede local.';

  @override
  String get setAdmins => 'Admins do servidor';

  @override
  String get setAdminsHelp =>
      'Nomes separados por vírgulas. Vazio: o primeiro usuário cadastrado.';

  @override
  String get setTelegramToken => 'Token do bot do Telegram';

  @override
  String get setTelegramTokenHelp =>
      'Permite importar pacotes de figurinhas por link. O token é obtido com o @BotFather.';

  @override
  String get setTelegramProxy => 'Proxy do Telegram';

  @override
  String get setTelegramProxyHelp =>
      'Se o Telegram não for acessível do servidor: socks5h://host:port ou http://host:port.';

  @override
  String get setTelegramShare => 'Figurinhas para outros servidores';

  @override
  String get setTelegramShareHelp =>
      'Baixar pacotes do Telegram para servidores que não têm acesso a ele.';

  @override
  String get setSeeds => 'Primeiros servidores conhecidos';

  @override
  String get setSeedsHelp =>
      'Por meio deles o servidor conhece os demais. Domínios separados por vírgulas.';

  @override
  String get setFederation => 'Conexão com outros servidores';

  @override
  String get setFederationHelp =>
      'Sem ela as pessoas só conversam dentro deste servidor.';

  @override
  String get setFederationDeny => 'Servidores proibidos';

  @override
  String get setFederationDenyHelp => 'Domínios separados por vírgulas.';

  @override
  String get setFederationAllow => 'Só estes servidores';

  @override
  String get setFederationAllowHelp =>
      'Se não estiver vazio, só eles são conectados. Domínios separados por vírgulas.';

  @override
  String get setTrusted => 'Servidores de confiança';

  @override
  String get setTrustedHelp =>
      'Seus outros servidores. Entre servidores de confiança não há limite de solicitações, eles são a primeira opção para cópias de reserva e compartilham figurinhas do Telegram. Indique este servidor neles também. Domínios separados por vírgulas.';

  @override
  String get setFederationPeers => 'Mostrar os servidores conhecidos';

  @override
  String get setFederationPeersHelp =>
      'Ajuda outros servidores e pessoas novas a encontrar a rede.';

  @override
  String get setMirrors => 'Guardar cópias de contas de outros';

  @override
  String get setMirrorsHelp =>
      'O servidor vira reserva para pessoas de outros servidores. As cópias são criptografadas.';

  @override
  String get setRelay => 'Relay para computadores domésticos';

  @override
  String get setRelayHelp =>
      'Abre para a internet servidores que rodam em PCs domésticos.';

  @override
  String get setRelayDomain => 'Domínio do relay';

  @override
  String get setRelayDomainHelp => 'Vazio: o domínio do servidor.';

  @override
  String get setRelayMax => 'Servidores pelo relay';

  @override
  String get setRelayMaxHelp =>
      'Quantos servidores domésticos podem funcionar ao mesmo tempo.';

  @override
  String get setDirectory => 'Lista de servidores abertos';

  @override
  String get setDirectoryHelp =>
      'Publicar uma lista assinada de servidores com cadastro aberto.';

  @override
  String get setReportsTo => 'Quem recebe os relatos';

  @override
  String get setReportsToHelp =>
      'Um nome neste servidor ou um endereço nome@domínio. Todos aqui podem escrever para essa pessoa, e só ela pode ler os relatos. Vazio: um relato só pode ser salvo em arquivo.';

  @override
  String get setCallMbit => 'Canal para chamadas, Mbit/s';

  @override
  String get setCallMbitHelp =>
      'As transmissões que passam pelo servidor o dividem e reduzem a qualidade antes que ele fique cheio. 0: sem limite.';

  @override
  String get setExtensions => 'Catálogo de extensões';

  @override
  String get setExtensionsHelp =>
      'As pessoas publicam aqui suas extensões para todos.';

  @override
  String get languageTitle => 'Idioma';

  @override
  String get languageSystem => 'Como no sistema';

  @override
  String get languagePick => 'Escolha seu idioma';

  @override
  String get serversImageHelper => 'Deixe vazio para usar o servidor pronto';

  @override
  String get languageName => 'Português';

  @override
  String get languageContinue => 'Continuar';

  @override
  String get decimalPoint => ',';

  @override
  String get monthsShort => 'jan,fev,mar,abr,mai,jun,jul,ago,set,out,nov,dez';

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
    return '“$text”';
  }

  @override
  String get inviteOnceText =>
      'Cada link serve para uma pessoa: ela cria a conta com ele e aparece na hora nos seus contatos. Quem você convidar não poderá convidar outros.';

  @override
  String get inviteOnceAdminText =>
      'Cada link serve para uma pessoa: ela cria a conta com ele e aparece na hora nos seus contatos. Quem você convidar poderá convidar outros do mesmo jeito, mas os convidados deles não.';

  @override
  String get inviteOnceCreate => 'Criar um link de uso único';

  @override
  String get inviteOnceUnused => 'Ainda não usados';

  @override
  String get inviteOnceDelete => 'Cancelar o link';

  @override
  String get inviteOnceLimit =>
      'Links não usados demais. Cancele os desnecessários';

  @override
  String get inviteContactText =>
      'O link adiciona vocês um ao outro se o amigo já tiver conta. Só o administrador e as pessoas que ele convidou podem trazer gente nova para este servidor.';

  @override
  String updateTitle(String version) {
    return 'Versão $version disponível';
  }

  @override
  String updateText(String version) {
    return 'Você tem a $version. A atualização leva menos de um minuto e o aplicativo reinicia sozinho.';
  }

  @override
  String get updateCall => 'Você está em uma chamada: ela será interrompida.';

  @override
  String get updateLater => 'Usar esta versão';

  @override
  String get updateNow => 'Atualizar';

  @override
  String updateDownloading(int percent) {
    return 'Baixando: $percent %';
  }

  @override
  String updateBar(String version) {
    return 'Há uma versão nova: $version';
  }

  @override
  String get updateCheck => 'Procurar atualizações';

  @override
  String get updateChecking => 'Procurando atualizações…';

  @override
  String get updateLatest => 'Você tem a versão mais recente';

  @override
  String updateVersion(String version) {
    return 'Versão $version';
  }

  @override
  String get updateFailed =>
      'Não foi possível atualizar. Tente de novo ou baixe a versão nova do site e descompacte por cima desta.';

  @override
  String get updateOpenPage => 'Abrir o site';

  @override
  String get pickTitle => 'Quando enviar';

  @override
  String get pickTime => 'Hora';

  @override
  String get pickTimeWrong => 'Por exemplo, 18:30';

  @override
  String get settingHighPassSlope => 'Inclinação do corte';

  @override
  String hertz(String value) {
    return '$value Hz';
  }

  @override
  String milliseconds(String value) {
    return '$value ms';
  }

  @override
  String get settingMicEq => 'Equalizador';

  @override
  String get settingMicEqDescription =>
      'Mostra quais frequências o microfone capta agora e permite reduzir as indesejadas.';

  @override
  String get micEqSound => 'Microfone';

  @override
  String get micEqResult => 'O que os outros ouvem';

  @override
  String get micEqNoise => 'Ruído constante';

  @override
  String get micEqHint =>
      'Clique no gráfico para adicionar um ponto e arraste-o: para baixo a frequência fica mais baixa, para cima mais alta. A roda do mouse sobre um ponto muda a largura, um clique duplo o remove.';

  @override
  String get micEqWidth => 'Largura';

  @override
  String get micEqRemove => 'Remover o ponto';

  @override
  String get micEqClear => 'Remover todos os pontos';

  @override
  String get addressCopied => 'Endereço copiado';

  @override
  String get profilePhoto => 'Foto do perfil';

  @override
  String get profileNickname => 'Apelido';

  @override
  String get profileNicknameEmoji => 'Adicionar emoji';

  @override
  String get profileShowRealName => 'Mostrar nome e sobrenome';

  @override
  String get profileShowRealNameHint =>
      'Todos veem: nas conversas, nos grupos e na busca.';

  @override
  String get profileNameLook => 'Aparência do nome';

  @override
  String get profileNamePreview => 'Os outros veem';

  @override
  String get settingsSectionHotkeys => 'Teclas de atalho';

  @override
  String get hotkeysNote =>
      'Uma letra ou um número sozinho não funciona enquanto você digita.';

  @override
  String get hotkeysShareNote =>
      'Combinações com Ctrl ou Alt e as teclas F1–F12 também funcionam sobre outros programas: voz e transmissão durante uma chamada, desenho enquanto você compartilha a tela e as do sistema sempre.';

  @override
  String get hotkeyNone => 'Não definida';

  @override
  String get hotkeyPress => 'Pressione uma tecla…';

  @override
  String get hotkeyRemove => 'Remover a tecla';

  @override
  String get hotkeyHold => 'Enquanto pressionada';

  @override
  String get hotkeyToggle => 'Ligar e desligar';

  @override
  String get hotkeysModeNote =>
      'A tecla funciona enquanto você a segura ou como interruptor. Enquanto a tecla do microfone está pressionada, ele funciona ao contrário: desligado, fica ligado até você soltar.';

  @override
  String get stickerSend => 'Enviar';

  @override
  String get peopleAdd => 'Adicionar pessoas';

  @override
  String get peopleAdded => 'Adicionado';

  @override
  String get peopleAllInside => 'Todos os seus contatos já estão aqui';

  @override
  String get peopleNoContacts => 'Você ainda não tem contatos';

  @override
  String get peopleFromContacts => 'Dos contatos';

  @override
  String get peopleByLink => 'Por link';

  @override
  String get accountDeletedName => 'Conta excluída';

  @override
  String get chatPeerDeleted =>
      'Esta conta foi excluída. A conversa é somente leitura.';

  @override
  String get accountDelete => 'Excluir conta';

  @override
  String get accountDeleteHint =>
      'Para sempre e em todos os dispositivos. Não pode ser recuperada.';

  @override
  String accountDeleteText(String address) {
    return 'Seu perfil, contatos, configurações, chaves e mensagens salvas serão apagados, e ninguém poderá usar o nome $address novamente.\n\nAs pessoas manterão as conversas com você, mas não poderão escrever nelas. Seus grupos e servidores passarão ao administrador principal ou, se não houver, ao membro mais antigo; os que não tiverem mais ninguém serão excluídos.';
  }

  @override
  String get accountDeleteErase =>
      'Apagar também todas as minhas mensagens e arquivos para todos';

  @override
  String get accountDeleteEraseHint =>
      'Caso contrário, ficam assinados como “Conta excluída”. Servidores desligados farão isso quando voltarem. O que as pessoas salvaram no computador permanece.';

  @override
  String get accountDeleteOld =>
      'O servidor é muito antigo. Atualize-o primeiro.';

  @override
  String get callToGrid => 'Reduzir junto aos outros';

  @override
  String get callSideBySide => 'Lado a lado';

  @override
  String get callStripHide => 'Ocultar os outros';

  @override
  String get callStripShow => 'Mostrar os outros';

  @override
  String get spaceInviteTitle => 'Convite para um servidor';

  @override
  String get spaceInviteOpen => 'Abrir servidor';

  @override
  String get spaceInviteSent => 'Convite enviado';

  @override
  String proposalForward(String name) {
    return 'Você não conhece esta pessoa: o convite foi para $name, que pode encaminhá-lo';
  }

  @override
  String get msgSelectText => 'Selecionar texto';

  @override
  String get attachMedia => 'Foto ou vídeo';

  @override
  String get attachFile => 'Arquivo';

  @override
  String get callChannel => 'Chamada em andamento';

  @override
  String get voiceRecord => 'Gravar mensagem de voz';

  @override
  String get voiceNoMicrophone =>
      'O microfone não funciona. Verifique se está ligado e se as aplicações podem usá-lo.';

  @override
  String get voiceTextShow => 'Em texto';

  @override
  String get voiceTextHide => 'Ocultar';

  @override
  String get voiceTextReading => 'A converter em texto…';

  @override
  String get voiceTextNone => '(Nenhuma fala reconhecida)';

  @override
  String speechDownloading(String done, String size) {
    return 'A transferir o reconhecimento de voz, $done de $size';
  }

  @override
  String get speechDownloadFailed =>
      'Não foi possível transferir o reconhecimento de voz. Verifique a Internet e tente de novo.';

  @override
  String get settingsSectionVoiceMessages => 'Mensagens de voz';

  @override
  String get settingShowVoiceText => 'Mostrar logo o texto';

  @override
  String get settingShowVoiceTextDescription =>
      'As mensagens de voz passam a texto quando abre uma conversa.';

  @override
  String get speechTitle => 'Reconhecimento de voz';

  @override
  String speechHere(String size) {
    return 'Transferido, $size.';
  }

  @override
  String speechLater(String size) {
    return 'Ainda não transferido. Chega com o primeiro texto, $size.';
  }

  @override
  String get speechNote =>
      'O texto é criado no seu dispositivo: a gravação não é enviada para lado nenhum e a outra pessoa não vê. Idiomas: russo, ucraniano e inglês.';

  @override
  String get videoNote => 'Mensagem de vídeo';

  @override
  String get videoNoteRecord => 'Gravar uma mensagem de vídeo';

  @override
  String get videoNoteStart => 'Começar a gravar';

  @override
  String get videoNoteStop => 'Parar';

  @override
  String get videoNoteAgain => 'Gravar de novo';

  @override
  String videoNoteUpTo(String time) {
    return 'até $time';
  }

  @override
  String get videoNoteIdle => 'Ainda não está gravando';

  @override
  String get videoNoteGoing => 'Gravando';

  @override
  String get videoNoteCheck => 'Assista antes de enviar';

  @override
  String get videoNoteFailed =>
      'Não foi possível gravar o vídeo. Verifique a câmera e o microfone.';

  @override
  String get sharedVoice => 'Voz';

  @override
  String get voiceMessage => 'Mensagem de voz';

  @override
  String get voiceHold => 'Segure para gravar, depois ouça e envie';

  @override
  String get voiceSlide => 'Esquerda: cancelar';

  @override
  String get voiceDenied => 'Permita o microfone nas configurações do telefone';

  @override
  String get attachCamera => 'Câmera';

  @override
  String get settingStayConnected => 'Continuar conectado ao fechar';

  @override
  String get settingStayConnectedDescription =>
      'Mensagens e chamadas chegam mesmo com o Koksha fechado. O sistema mostra uma linha silenciosa e a bateria acaba um pouco mais rápido.';

  @override
  String get connectionActive => 'Koksha está conectado';

  @override
  String get connectionChannel => 'Conexão';

  @override
  String get ringChannel => 'Chamadas recebidas';

  @override
  String get micCalWeak =>
      'O microfone está muito baixo. O Koksha aumenta o volume, mas o som ficará mais limpo se você subir o nível nas definições do sistema ou na placa de som.';

  @override
  String get micCalOverload =>
      'O microfone está alto demais e o som satura. Abaixe o nível nas definições do sistema ou na placa de som e calibre de novo.';

  @override
  String get chatSearch => 'Pesquisar nesta conversa';

  @override
  String get chatSearchOlder => 'Resultado mais antigo';

  @override
  String get chatSearchNewer => 'Resultado mais recente';

  @override
  String get chatSearchList => 'Todos os resultados';

  @override
  String get chatSearchFromAnyone => 'De: qualquer pessoa';

  @override
  String chatSearchFrom(String name) {
    return 'De: $name';
  }

  @override
  String get chatSearchSender => 'Mensagens de quem';

  @override
  String get chatSearchAnyone => 'Qualquer pessoa';

  @override
  String get chatSearchAnyDate => 'Qualquer data';

  @override
  String get chatSearchDates => 'Mensagens de quais dias';

  @override
  String get chatSearchDatesHint =>
      'Toque em um dia, ou no primeiro e no último.';

  @override
  String get chatSearchFailed =>
      'Não foi possível ver as mensagens mais antigas.';

  @override
  String chatSearchCount(int index, String count) {
    return '$index de $count';
  }

  @override
  String get chatMedia => 'Mídia e arquivos';

  @override
  String get chatMediaTitle => 'Mídia, arquivos e links';

  @override
  String updateTextPhone(String version, String size) {
    return 'Você tem a $version. Serão baixados $size e depois o Android pedirá para instalar.';
  }

  @override
  String get updateFailedPhone =>
      'Não foi possível atualizar. Tente de novo ou baixe a nova versão do site.';

  @override
  String get settingsAdvanced => 'Configurações avançadas';

  @override
  String get settingMicDeessDescription =>
      'Atenua os sons sibilantes que incomodam; o resto da voz não muda.';

  @override
  String get micSampleRecord => 'Gravar uma amostra';

  @override
  String get micSampleAgain => 'Gravar a amostra de novo';

  @override
  String get micSampleRecording =>
      'Fale durante 10 segundos como numa chamada: primeiro com a voz normal, depois uma frase a sussurrar e outra em voz alta.';

  @override
  String get micSampleBroken =>
      'Não foi possível reproduzir a amostra. Grave-a de novo.';

  @override
  String get micPresetStop => 'Parar';

  @override
  String get micPresetNatural => 'Natural';

  @override
  String get micPresetEven => 'Uniforme';

  @override
  String get micPresetStudio => 'Locutor de rádio';

  @override
  String get micPresetNoisy => 'Sala barulhenta';

  @override
  String get startFailed => 'O Koksha não conseguiu iniciar';

  @override
  String startFailedText(String file) {
    return 'Instale a versão mais recente por cima desta: sua conta e suas conversas continuam. Se não ajudar, o motivo está no registro: $file';
  }

  @override
  String get rackModuleOn => 'Ativar';

  @override
  String get rackModuleOff => 'Desativar';

  @override
  String get rackPreset => 'Predefinição';

  @override
  String get rackPresetChanged => 'Alterado à mão';

  @override
  String get rackPresetClean => 'Começo limpo';

  @override
  String get rackPresetSave => 'Salvar como predefinição';

  @override
  String get rackPresetName => 'Nome da predefinição';

  @override
  String get rackPresetDelete => 'Excluir a predefinição';

  @override
  String get rackSave => 'Salvar';

  @override
  String get rackCompare => 'Comparar duas versões';

  @override
  String get rackSamplePlay => 'Tocar minha amostra';

  @override
  String get rackSampleNote =>
      'A amostra toca com o processamento atual, então cada mudança é ouvida na hora. Fica só neste computador.';

  @override
  String get rackInput => 'Entrada';

  @override
  String get rackOutput => 'Saída';

  @override
  String rackDelay(String value) {
    return 'O processamento adiciona $value de atraso.';
  }

  @override
  String get rackGate => 'Gate';

  @override
  String get rackGateNote =>
      'Abaixo do limiar (a marca na barra de nível acima) o microfone fica mais baixo.';

  @override
  String get rackDeesser => 'De-esser';

  @override
  String get rackThreshold => 'Limiar';

  @override
  String get rackReduce => 'Redução';

  @override
  String get rackSilence => 'silêncio';

  @override
  String get rackHold => 'Retenção';

  @override
  String get rackAttack => 'Ataque';

  @override
  String get rackRelease => 'Liberação';

  @override
  String get rackRatio => 'Razão';

  @override
  String get rackKnee => 'Joelho';

  @override
  String get rackMakeup => 'Ganho';

  @override
  String get rackCeiling => 'Teto';

  @override
  String get rackFrequency => 'Frequência';

  @override
  String get extTitle => 'Extensões';

  @override
  String get extHint =>
      'Pequenos programas que mudam a aparência e o comportamento do Koksha. Cada um funciona separadamente e só pode fazer o que você permitiu.';

  @override
  String get extOfficial => 'Oficiais';

  @override
  String get extOwn => 'Próprias';

  @override
  String get extPublic => 'De pessoas';

  @override
  String get extOwnEmpty =>
      'As extensões dos seus arquivos aparecerão aqui. Só você as vê.';

  @override
  String get extFromFile => 'Instalar de um arquivo';

  @override
  String get extGuide => 'Guia para criar a sua';

  @override
  String get extHeld =>
      'A última inicialização falhou, por isso as extensões estão paradas.';

  @override
  String get extHeldRelease => 'Ativar novamente';

  @override
  String extAsk(String name) {
    return 'Permitir “$name”?';
  }

  @override
  String get extAllow => 'Permitir';

  @override
  String get extPermLook =>
      'Mudar cores, fonte e fundo, mostrar efeitos sobre o aplicativo';

  @override
  String get extPermVoice =>
      'Mudar de onde sua voz é ouvida nas chamadas. Não recebe o som';

  @override
  String get extPermControl =>
      'Mudar o aspeto e a qualidade do controlo remoto e receber os seus números: atraso, tamanho, velocidade. Não pode iniciar o controlo, premir nada nem ver a imagem';

  @override
  String get extPermAction =>
      'Receber uma mensagem quando você toca no item dela no menu dessa mensagem';

  @override
  String get extPermRead =>
      'Ler novas mensagens nas conversas que você escolher';

  @override
  String get extPermReact =>
      'Colocar reações em seu nome nas conversas escolhidas';

  @override
  String get extPermSend =>
      'Enviar mensagens em seu nome nas conversas escolhidas';

  @override
  String extPermHosts(String hosts) {
    return 'Acessar estes sites: $hosts';
  }

  @override
  String get extPermNone =>
      'Nada especial: só as próprias janelas e configurações';

  @override
  String get extPermLeak =>
      'Ela lê conversas e usa a internet, então o texto das conversas escolhidas pode ir para esses sites. Escolha com cuidado.';

  @override
  String get extPermNever =>
      'As extensões nunca recebem senhas, chaves, arquivos, a lista de conversas nem conversas secretas.';

  @override
  String extProblem(String text) {
    return 'Desligou-se sozinha: $text';
  }

  @override
  String get extWantsMore =>
      'A nova versão precisa de outras permissões. Ative para ver quais.';

  @override
  String get extNoChats => 'Escolha as conversas em que funciona';

  @override
  String get extOptions => 'Opções';

  @override
  String get extBack => 'Todas as extensões';

  @override
  String get extChats => 'Onde funciona';

  @override
  String get extAllChats => 'Em todas as conversas';

  @override
  String get extChooseChats => 'Escolher conversas';

  @override
  String extChatsCount(int count) {
    return 'Escolhidas: $count';
  }

  @override
  String get extRights => 'Permissões';

  @override
  String get extJournal => 'O que ela fez';

  @override
  String get extJournalEmpty => 'Nada ainda';

  @override
  String extJournalFetch(String text) {
    return 'Pedido a $text';
  }

  @override
  String extJournalSend(String text) {
    return 'Mensagem em: $text';
  }

  @override
  String extJournalReact(String text) {
    return 'Reação $text';
  }

  @override
  String extJournalError(String text) {
    return 'Erro: $text';
  }

  @override
  String get extRemove => 'Excluir';

  @override
  String extRemoveAsk(String name) {
    return 'Excluir “$name” com tudo o que salvou?';
  }

  @override
  String extVersion(String version) {
    return 'Versão $version';
  }

  @override
  String extWindowOf(String name) {
    return 'Janela da extensão “$name”.';
  }

  @override
  String get extWindowSecrets => 'Não digite senhas aqui.';

  @override
  String extVia(String name) {
    return 'via “$name”';
  }

  @override
  String get extActionRefused => 'Esta mensagem não é entregue a extensões';

  @override
  String get extAnyone => 'Qualquer pessoa';

  @override
  String get extNoteClose => 'Ocultar';

  @override
  String errorExtension(String message) {
    return 'A extensão falhou: $message';
  }

  @override
  String get extGuideSaved =>
      'O guia foi salvo. Dê o arquivo ao Claude e diga que extensão você quer.';

  @override
  String get extCatalogue => 'Catálogo';

  @override
  String get extCatalogueHint =>
      'Feitas por outras pessoas. O Koksha verifica se o arquivo foi publicado pelo autor, mas ninguém revisou o código: veja as permissões que ela pede.';

  @override
  String get extCatalogueNone => 'Seu servidor não tem catálogo de extensões.';

  @override
  String get extCatalogueEmpty =>
      'Ainda não há nada. Instale a sua de um arquivo e publique-a na página dela.';

  @override
  String get extCatalogueSearch => 'Procurar uma extensão';

  @override
  String get extPublicEmpty =>
      'As extensões de outras pessoas que você instalar aparecerão aqui.';

  @override
  String get extNothingFound => 'Nada encontrado';

  @override
  String get extInstall => 'Instalar';

  @override
  String get extInstalled => 'Instalada';

  @override
  String extUpdateTo(String version) {
    return 'Atualizar para $version';
  }

  @override
  String get extWithdrawn =>
      'O administrador do servidor a retirou por ser nociva. Ela não funciona mais.';

  @override
  String get extPublish => 'Publicar para todos';

  @override
  String get extPublishText =>
      'O arquivo e seu endereço serão vistos por pessoas do seu servidor e dos servidores ligados a ele. Você e os ajudantes escolhidos poderão publicar novas versões.';

  @override
  String get extPublishAs => 'Como';

  @override
  String get extPublishMine => 'Minha extensão';

  @override
  String extPublishFor(String name) {
    return 'Nova versão para $name';
  }

  @override
  String get extPublishDone => 'Publicada';

  @override
  String get extPublishOld =>
      'Esta versão ou uma mais nova já está publicada. Aumente “version” no arquivo.';

  @override
  String extPublishRefused(String text) {
    return 'O servidor não aceitou: $text';
  }

  @override
  String get extHelpers => 'Ajudantes';

  @override
  String extHelpersText(String name) {
    return 'Podem publicar novas versões de “$name”. Só você pode tirá-la do catálogo e mudar os ajudantes.';
  }

  @override
  String get extHelpersSearch => 'Nome ou endereço';

  @override
  String get extUnpublish => 'Tirar do catálogo';

  @override
  String extUnpublishAsk(String name) {
    return 'Tirar “$name” do catálogo? Quem já instalou continuará com ela.';
  }

  @override
  String get extWithdraw => 'Retirar por ser nociva';

  @override
  String extWithdrawAsk(String name) {
    return 'Retirar “$name”? Ela será desligada para todos neste servidor e não poderá ser publicada aqui de novo.';
  }

  @override
  String get cameraFlip => 'Câmera frontal ou traseira';

  @override
  String get themeGroupCall => 'Chamada';

  @override
  String get themeElStage => 'Área da chamada';

  @override
  String get themeElStageTile => 'Quadro do participante';

  @override
  String get themeElHeader => 'Cabeçalho da conversa';

  @override
  String get themeElTitleBar => 'Barra de título da janela';

  @override
  String get themeElOnTitleBar => 'Texto da barra de título';

  @override
  String get themeElBubbleTextMine => 'Texto das próprias mensagens';

  @override
  String get micMonitor => 'Monitoramento';

  @override
  String get micListenAlone =>
      'Agora os outros na chamada não ouvem você: seu microfone está desligado para eles.';

  @override
  String get micMonitorOn =>
      'Você se ouve, e os outros na chamada ouvem você normalmente.';

  @override
  String get rackModuleIsOff => 'Desligado';

  @override
  String get lagTitle => 'Atraso da transmissão';

  @override
  String get lagMine => 'Minha transmissão';

  @override
  String get lagEncoding => 'Compressão';

  @override
  String get lagQueue => 'Espera de envio';

  @override
  String get lagWay => 'Caminho pelo servidor';

  @override
  String get lagWayDirect => 'Caminho direto';

  @override
  String get lagBuffer => 'Buffer';

  @override
  String get lagDecoding => 'Descompressão';

  @override
  String get lagControl => 'Controle: da mão à imagem';

  @override
  String get lagInput => 'Comando: rede';

  @override
  String get lagApps => 'Comando: os dois aplicativos';

  @override
  String get lagDoing => 'Execução lá';

  @override
  String get lagBack => 'Imagem de volta';

  @override
  String get lagInputLost => 'Movimentos perdidos';

  @override
  String get lagPicture => 'Imagem';

  @override
  String get lagSize => 'Tamanho';

  @override
  String get lagSpeed => 'Velocidade';

  @override
  String lagMbps(String speed) {
    return '$speed Mbit/s';
  }

  @override
  String get lagFreezes => 'Congelamentos';

  @override
  String get lagUnknown =>
      'O outro lado tem uma versão antiga: a parte dele não é conhecida.';

  @override
  String get peopleHistory =>
      'Mostrar as mensagens anteriores aos novos membros';

  @override
  String get timelineClosed =>
      'As mensagens anteriores serão abertas quando alguém que as tenha estiver online.';

  @override
  String get msgEarlier => 'Mensagem anterior';

  @override
  String get settingsSectionStream => 'Transmissão';

  @override
  String get settingsVideo => 'Câmera e transmissão';

  @override
  String get settingsPersonal => 'Personalização';

  @override
  String get settingsGeneral => 'Geral';

  @override
  String get settingsProtection => 'Segurança e privacidade';

  @override
  String get hotkeysVoice => 'Voz';

  @override
  String get hotkeysDrawing => 'Desenho';

  @override
  String get hotkeysSystem => 'Sistema e notificações';

  @override
  String get hotkeyMic => 'Microfone';

  @override
  String get hotkeyDeafen => 'Microfone e fones';

  @override
  String get hotkeyStream => 'Iniciar ou parar a transmissão';

  @override
  String get hotkeyStreamPicture => 'Imagem da transmissão';

  @override
  String get hotkeyStreamSound => 'Som da transmissão';

  @override
  String get hotkeyWindow => 'Mostrar ou ocultar a janela';

  @override
  String fileSavedSize(String size) {
    return '$size · salvo';
  }

  @override
  String get fileGone => 'O arquivo não está mais lá';

  @override
  String get voiceVersion => 'Versão do processamento';

  @override
  String get voiceNew => 'New';

  @override
  String get settingMicClicks => 'Remover cliques do mouse e do teclado';

  @override
  String get settingMicClicksDescription =>
      'Reconhece a voz e silencia o resto. Entre as palavras nada é ouvido; durante a fala os cliques ficam mais baixos. A voz pode soar um pouco menos natural.';

  @override
  String get settingAutoGain => 'Ganho automático';

  @override
  String get settingAutoGainMemory =>
      'Mantém a voz no mesmo volume e lembra o ganho certo para cada microfone';

  @override
  String get settingNoiseSuppressionDescription =>
      'Remove ruído de fundo: ventiladores, teclado, rua';

  @override
  String get voiceLegacy => 'Legacy';

  @override
  String get voiceLevel => 'Processamento da voz';

  @override
  String get voiceLevelNone => 'Nenhum';

  @override
  String get voiceLevelUsual => 'Padrão';

  @override
  String get voiceLevelMost => 'Máximo';

  @override
  String get voiceLevelNoneNote =>
      'O som vai como está. Para quem já tem um bom microfone e um quarto silencioso.';

  @override
  String get voiceLevelUsualNote =>
      'Remove o ruído e nivela o volume. A voz soa natural. Serve para a maioria.';

  @override
  String get voiceLevelMostNote =>
      'Remove o ruído e nivela o volume com mais força. Para um quarto ruidoso.';

  @override
  String get voiceStrengthOff => 'Não';

  @override
  String get voiceStrengthOn => 'Sim';

  @override
  String get voiceStrengthMost => 'Máx';

  @override
  String get voiceVolume => 'Volume da voz';

  @override
  String get voiceVolumeNote => 'Funciona em conjunto com o volume automático.';

  @override
  String get voiceNoise => 'Supressão de ruído';

  @override
  String get voiceNoiseNote =>
      'Remove o ruído do quarto, ventiladores e outros sons. É o que mais carrega o computador.';

  @override
  String get voiceEven => 'Compressão';

  @override
  String get voiceEvenNote =>
      'Baixa as palavras altas para que a fala soe mais uniforme.';

  @override
  String get voiceClicks => 'Cliques do teclado e do mouse';

  @override
  String get voiceClicksNote => 'Remove o som das teclas e dos cliques.';

  @override
  String get voiceWithNoise => 'Funciona em conjunto com a supressão de ruído.';

  @override
  String get voiceDeclip => 'Correção da saturação';

  @override
  String get voiceDeclipNote =>
      'Restaura os picos cortados da onda se o microfone estiver alto demais.';

  @override
  String get voiceGain => 'Volume automático';

  @override
  String get voiceGainNote =>
      'Você é ouvido com o mesmo volume com qualquer microfone. O volume nas definições do sistema não muda.';

  @override
  String get voiceSilence => 'Silêncio entre palavras';

  @override
  String get voiceSilenceNote =>
      'Silencia o que resta do fundo enquanto você está calado.';

  @override
  String get voiceReset => 'Restaurar como estava';

  @override
  String get voiceListenNote =>
      'Melhor com fones. “Ouvir a mim mesmo” desliga seu microfone para os outros na chamada, “Monitoramento” o deixa ligado. Você se ouve já com o processamento, por isso com um pequeno atraso.';

  @override
  String get voiceFormerOpen => 'Abrir';

  @override
  String get voiceExtOff => 'Ligue a extensão e as definições aparecerão aqui.';

  @override
  String get voiceBroken =>
      'A redução de ruído neural não iniciou, então funciona a normal. Reinstale o aplicativo.';

  @override
  String get voiceSlow =>
      'O computador não dá conta agora, então funciona a redução de ruído normal. A neural volta sozinha.';

  @override
  String get voiceSectionVolume => 'Volume';

  @override
  String get phoneNoiseUsual => 'Normal';

  @override
  String get phoneNoiseNetwork => 'Neural';

  @override
  String get phoneNoiseOffNote => 'Ouve-se tudo à sua volta.';

  @override
  String get phoneNoiseUsualNote =>
      'Como antes: remove ruído constante, como o de um ventilador.';

  @override
  String get phoneNoiseNetworkNote =>
      'Igual ao aplicativo para computador: remove o ruído do ambiente e sons alheios. Gasta mais bateria. Se o telefone não der conta, volta sozinho à normal.';

  @override
  String get phoneNoiseSlow =>
      'O telefone não dá conta, então agora funciona a redução de ruído normal.';

  @override
  String get phoneNoiseBroken =>
      'A neural não iniciou, então agora funciona a redução de ruído normal.';

  @override
  String get devicesTitle => 'Dispositivos';

  @override
  String devicesHint(String address) {
    return 'Onde $address está aberto. Se você não reconhecer um dispositivo, saia nele e troque a senha.';
  }

  @override
  String get devicesThis => 'este dispositivo';

  @override
  String deviceLastSeen(String when) {
    return 'online pela última vez $when';
  }

  @override
  String get devicesAlone => 'Não está aberto em nenhum outro lugar.';

  @override
  String get devicesEndAll => 'Sair de todos, menos deste';

  @override
  String get devicesEndTitle => 'Sair neste dispositivo?';

  @override
  String devicesEndText(String name) {
    return 'Será preciso entrar de novo em “$name”. As conversas ficam no servidor.';
  }

  @override
  String get devicesEndAllTitle => 'Sair de todos os outros?';

  @override
  String get devicesEndAllText =>
      'Só este dispositivo fica. Nos outros será preciso entrar de novo.';

  @override
  String get signInTitle => 'Acesso';

  @override
  String get passwordRowHint =>
      'Depois da troca será preciso entrar de novo nos outros dispositivos.';

  @override
  String get passwordChange => 'Trocar senha';

  @override
  String get passwordSubmit => 'Trocar';

  @override
  String get passwordCurrent => 'Senha atual';

  @override
  String get passwordAgain => 'Nova senha mais uma vez';

  @override
  String get passwordDiffers => 'As novas senhas não coincidem.';

  @override
  String get passwordChangeNote =>
      'A frase de recuperação continua funcionando. Nos outros dispositivos será preciso entrar de novo.';

  @override
  String get passwordChanged => 'Senha trocada';

  @override
  String get helpTitle => 'Ajuda';

  @override
  String get reportTitle => 'Relatar um erro ou uma ideia';

  @override
  String get reportRowHint =>
      'Você pode anexar o registro dos últimos minutos.';

  @override
  String get reportOpen => 'Relatar';

  @override
  String get reportBug => 'Erro';

  @override
  String get reportIdea => 'Sugestão';

  @override
  String get reportWhen => 'Quando aconteceu';

  @override
  String get reportFiveMinutes => '5 minutos';

  @override
  String get reportHalfHour => '30 minutos';

  @override
  String get reportHour => '1 hora';

  @override
  String get reportWhatBug => 'O que aconteceu';

  @override
  String get reportWhatIdea => 'O que melhorar';

  @override
  String get reportHintBug => 'O que você fazia e o que deu errado';

  @override
  String get reportHintIdea => 'O que falta ou incomoda';

  @override
  String get reportShow => 'Ver o que será enviado';

  @override
  String get reportHide => 'Ocultar o registro';

  @override
  String get reportNoteBug =>
      'Serão enviados a descrição, as versões do app e do sistema e o registro. Nele não há textos de mensagens nem senhas, os endereços são trocados por *.';

  @override
  String get reportNoteIdea =>
      'Serão enviadas só a descrição e as versões do app e do sistema, sem o registro.';

  @override
  String get reportNobody =>
      'Neste servidor ninguém recebe relatos. Você pode salvar em um arquivo e entregar por conta própria.';

  @override
  String get reportSave => 'Salvar em arquivo';

  @override
  String get reportSend => 'Enviar';

  @override
  String get reportSent => 'Enviado, obrigado';

  @override
  String get reportSentHint =>
      'Se forem necessários detalhes, você receberá uma mensagem direta.';

  @override
  String get reportAgain => 'Mais um';

  @override
  String get reportsTitle => 'Relatos';

  @override
  String get reportsReceived => 'Relatos recebidos';

  @override
  String get reportsReceivedHint =>
      'Só você vê esta linha: os relatos deste servidor chegam a você.';

  @override
  String get reportsOpen => 'Abrir';

  @override
  String get reportsAll => 'Todos';

  @override
  String get reportsBugs => 'Erros';

  @override
  String get reportsIdeas => 'Sugestões';

  @override
  String get reportsEmpty => 'Nada por enquanto';

  @override
  String get reportsPick => 'Selecionar';

  @override
  String reportsPickAll(int n) {
    return 'Selecionar todos ($n)';
  }

  @override
  String reportsPicked(int n) {
    return 'Selecionados: $n';
  }

  @override
  String get reportsExportAll => 'Exportar todos';

  @override
  String reportsExportPicked(int n) {
    return 'Exportar selecionados ($n)';
  }

  @override
  String get reportExport => 'Exportar';

  @override
  String get reportWrite => 'Escrever';

  @override
  String get reportJournal => 'Registro';

  @override
  String reportJournalFor(int n) {
    return 'Registro de $n min';
  }

  @override
  String get reportDelete => 'Excluir';

  @override
  String get reportDeleteTitle => 'Excluir o relato?';

  @override
  String get reportDeleteText =>
      'Ele sumirá só para você, também da conversa com essa pessoa.';

  @override
  String get serversOnVps => 'Em um VPS';

  @override
  String get hostFailed => 'Não iniciou';

  @override
  String hostLineRelay(String domain) {
    return '$domain, pela internet';
  }

  @override
  String hostLineLocal(String domain) {
    return '$domain, só a minha rede';
  }

  @override
  String hostPortTaken(String port) {
    return 'A porta $port está ocupada por outro programa. O Koksha pode usar uma livre.';
  }

  @override
  String get hostTakeFreePort => 'Usar uma porta livre';

  @override
  String get hostPortHint => 'Escolher uma livre';

  @override
  String errorPortTaken(String port) {
    return 'A porta $port está ocupada por outro programa. Digite outra ou deixe o campo vazio.';
  }

  @override
  String get hostDelete => 'Excluir';

  @override
  String get hostDeleteTitle => 'Excluir o servidor?';

  @override
  String hostDeleteText(String name) {
    return '“$name” e tudo o que há nele (contas, mensagens e arquivos) será excluído deste computador. Não é possível desfazer.';
  }

  @override
  String extSwitchOn(String name) {
    return '$name: ativo';
  }

  @override
  String extSwitchPaused(String name) {
    return '$name: em pausa';
  }

  @override
  String get extWorks => 'Ativo';

  @override
  String get extPaused => 'Em pausa';

  @override
  String get extSwitchMore => 'Mais extensões';

  @override
  String get extShowSwitch => 'Mostrar o interruptor no topo';

  @override
  String get extShowSwitchPhone => 'Mostrar o interruptor no menu lateral';

  @override
  String get extShowSwitchHint => 'Ele pausa a extensão e a retoma.';

  @override
  String get rackOrder => 'Ordem do processamento';

  @override
  String get rackOrderReset => 'Repor a ordem';

  @override
  String get rackOrderNote =>
      'Os módulos com pontos à esquerda podem ser arrastados. A reparação da sobrecarga é sempre a primeira e o limitador é sempre o último.';

  @override
  String get rackMove => 'Arraste para mudar a ordem';

  @override
  String get rackOwn =>
      'Só funciona a sua configuração. Desligue 🎚️ no topo e o processamento normal volta. A sua configuração fica guardada.';

  @override
  String get rackCleaning => 'Limpeza e volume';

  @override
  String get rackCleaningNote => 'Ruído, cliques e o volume da voz.';

  @override
  String get rackNetwork => 'Rede neural';

  @override
  String get rackWayFresh => 'Novo';

  @override
  String get rackWayFormer => 'Anterior';

  @override
  String get rackClean => 'Intensidade';

  @override
  String get rackEven => 'Uniformidade';

  @override
  String get rackTwoNoises =>
      'Estão ligadas duas reduções de ruído: a rede neural e a por amostra. A voz pode soar abafada.';

  @override
  String get rackClicksNeedNetwork =>
      'A forma nova precisa da rede neural. Sem ela só funciona a anterior.';

  @override
  String get rackExport => 'Guardar num ficheiro';

  @override
  String get rackImport => 'Carregar de um ficheiro';

  @override
  String rackImported(String name) {
    return 'Predefinição «$name» carregada';
  }

  @override
  String get rackImportBroken =>
      'Isto não é uma predefinição de microfone do Koksha';

  @override
  String get rackIsThere => 'As definições estão na secção «Voz e microfone».';

  @override
  String get reportMenu => 'Comunicar um erro';

  @override
  String get compactMode => 'Modo compacto';

  @override
  String get compactExit => 'Expandir o aplicativo';

  @override
  String get callOpen => 'Abrir a chamada';

  @override
  String get clipToCorner => 'Para o canto';

  @override
  String get clipBack => 'Voltar ao chat';

  @override
  String get clipInCorner => 'Reproduzindo no canto';

  @override
  String get voiceStop => 'Parar e ouvir';

  @override
  String get voiceDelete => 'Apagar a gravação';

  @override
  String get personTileCommon => 'Grupos em comum';

  @override
  String get personTileCommonShort => 'Em comum';

  @override
  String get personTileSound => 'Som';

  @override
  String get personNoteMine => 'Minha nota';

  @override
  String personCommonWith(String name) {
    return 'Em comum com $name';
  }

  @override
  String get searchScope => 'Onde e de quem buscar';

  @override
  String get searchWhere => 'Onde';

  @override
  String get searchWho => 'De quem';

  @override
  String get searchInAll => 'Em todo lugar';

  @override
  String get searchInDirect => 'Conversas diretas';

  @override
  String get searchInGroups => 'Grupos';

  @override
  String get searchInServers => 'Servidores';

  @override
  String get searchInList => 'Conversas e servidores';

  @override
  String get searchPlaceHint => 'Conversa ou servidor';

  @override
  String get searchFromMe => 'Eu';

  @override
  String get reportsAnyState => 'Todos';

  @override
  String get reportsState => 'Estado';

  @override
  String get reportWaiting => 'Aguardando';

  @override
  String get reportWorking => 'Em andamento';

  @override
  String get reportChecking => 'Em verificação';

  @override
  String get reportPostponed => 'Adiado';

  @override
  String get reportSolved => 'Resolvido';

  @override
  String get mentionedYou => 'Você foi mencionado';

  @override
  String get mentionOnline => 'todos que estão on-line agora';

  @override
  String get mentionHere => 'todos com acesso a este canal';

  @override
  String get mentionEveryone => 'todos os membros';

  @override
  String get settingAway => 'Quando o Koksha está minimizado';

  @override
  String get awayPopups => 'Notificações pop-up';

  @override
  String get awayPopupsNote =>
      'O próprio Koksha mostra no canto da tela, mesmo com as notificações do Windows desativadas';

  @override
  String get awaySystem => 'Notificações do Windows';

  @override
  String get awaySystemNote =>
      'O sistema mostra e guarda na central de notificações';

  @override
  String get awayShow => 'Mostrar';

  @override
  String get awayShowNote => 'Notificações do sistema';

  @override
  String get awayShowPhoneNote => 'Notificações do telefone';

  @override
  String get awayNone => 'Não mostrar';

  @override
  String get awayNoneNote =>
      'Ficam o som, o número de não lidas e o piscar na barra de tarefas';

  @override
  String get awayNonePhoneNote => 'Ficam o som e o número de não lidas';

  @override
  String get settingMentions => 'Menções';

  @override
  String get settingMentionsMe => 'Mencionaram você';

  @override
  String get settingMentionsMeDescription =>
      'Notificar mesmo com a conversa silenciada.';

  @override
  String get settingMentionsAll => 'Para todos: @online, @here, @everyone';

  @override
  String get settingMentionsAllDescription =>
      'Quando todos são chamados de uma vez.';

  @override
  String get roomMentionsMe => 'Menções a mim';

  @override
  String get roomMentionsAll => 'Menções a todos';

  @override
  String settingHideConnection(String title) {
    return 'Ocultar a notificação “$title”';
  }

  @override
  String settingHideConnectionDescription(String channel) {
    return 'As configurações do Android serão abertas: desative “$channel” lá. Mensagens e chamadas continuarão chegando.';
  }

  @override
  String get settingHideConnectionOpen => 'Abrir';

  @override
  String get emojiCredit =>
      'Emojis: Noto Emoji do Google, licenças OFL 1.1 e CC BY 4.0';

  @override
  String get extPermDrawings =>
      'Mostrar os desenhos da sua transmissão a outros programas neste computador';

  @override
  String get obsOff => 'A extensão está desligada, o link não funciona.';

  @override
  String get obsLink => 'Link para o OBS';

  @override
  String get obsCopy => 'Copiar';

  @override
  String get obsCopied => 'Copiado';

  @override
  String get obsChange => 'Mudar o link';

  @override
  String get obsLinkHint =>
      'O link só funciona neste computador e não muda sozinho. Mude-o se os espectadores o viram por acidente.';

  @override
  String get obsBusy =>
      'Outro programa ocupa o endereço deste link. Mude o link e cole o novo no OBS.';

  @override
  String get obsHow => 'Como conectar';

  @override
  String get obsStep1 => 'No OBS, adicione uma fonte «Navegador».';

  @override
  String get obsStep2 => 'Cole o link e defina o mesmo tamanho da transmissão.';

  @override
  String get obsStep3 => 'Coloque a fonte acima da captura de tela.';

  @override
  String get obsConnected => 'O OBS está conectado';

  @override
  String get obsWaiting => 'O OBS ainda não está conectado';
}
