// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'l10n.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class L10nJa extends L10n {
  L10nJa([String locale = 'ja']) : super(locale);

  @override
  String get appName => 'Koksha';

  @override
  String get navChats => 'チャット';

  @override
  String get navContacts => '連絡先';

  @override
  String get navSettings => '設定';

  @override
  String get navShowcase => 'コンポーネント一覧';

  @override
  String get fieldShowPassword => 'パスワードの表示を切り替え';

  @override
  String get fieldClear => 'クリア';

  @override
  String get back => '戻る';

  @override
  String get close => '閉じる';

  @override
  String get chatsTitle => 'チャット';

  @override
  String get chatsEmpty => 'まだチャットがありません。連絡先で相手を探してメッセージを送るか、グループを作成してください。';

  @override
  String get chatPick => '左のチャットを選んでください';

  @override
  String get chatSaved => '保存済み';

  @override
  String get chatSavedHint => '自分用のメモとファイル';

  @override
  String get chatUntitled => '名前なし';

  @override
  String get chatEmpty => 'メッセージなし';

  @override
  String get linkOffline => 'サーバーに接続できません。接続が戻るとメッセージが送信されます';

  @override
  String get linkConnecting => '接続中…';

  @override
  String get timelineEmpty => 'まだメッセージがありません。書いた内容はすべてこの端末で暗号化されます。';

  @override
  String get timelineError => 'メッセージを読み込めませんでした';

  @override
  String membersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'メンバー $count 人',
    );
    return '$_temp0';
  }

  @override
  String get typingDm => '入力中…';

  @override
  String typingOne(String name) {
    return '$name さんが入力中…';
  }

  @override
  String typingMany(int count) {
    return '$count 人が入力中…';
  }

  @override
  String get msgWaiting => '復号キーを待っています…';

  @override
  String get msgUndecryptable => 'メッセージを復号できませんでした';

  @override
  String get msgRedacted => 'メッセージは削除されました';

  @override
  String get msgMemberChange => 'メンバーが変わりました';

  @override
  String get msgRoomRenamed => 'グループ名が変わりました';

  @override
  String get msgUnsupported => '未対応のイベント';

  @override
  String get msgFile => 'ファイル';

  @override
  String get msgEdited => '編集済み';

  @override
  String get msgFailed => '未送信';

  @override
  String get roomPin => 'ピン留め';

  @override
  String get roomUnpin => 'ピン留めを解除';

  @override
  String get roomMute => '通知をオフ';

  @override
  String get roomMuteHour => '1時間';

  @override
  String get roomMute8h => '8時間';

  @override
  String get roomMuteDay => '1日';

  @override
  String get roomMuteForever => 'ずっと';

  @override
  String get roomUnmute => '通知をオン';

  @override
  String get roomMarkUnread => '未読にする';

  @override
  String get roomMarkRead => '既読にする';

  @override
  String get personAliasNote => 'ニックネームとメモ';

  @override
  String get personAlias => 'ニックネーム（自分だけに表示）';

  @override
  String get personNote => 'メモ（自分だけに表示）';

  @override
  String get msgReply => '返信';

  @override
  String get msgReplyQuote => '引用して返信';

  @override
  String get msgForward => '転送';

  @override
  String get msgSelect => '選択';

  @override
  String msgForwardedFrom(String name) {
    return '$name さんから転送';
  }

  @override
  String get msgForwardTitle => '転送先…';

  @override
  String get msgForwarded => '転送しました';

  @override
  String msgSelectedCount(int count) {
    return '選択中：$count';
  }

  @override
  String get msgDeleteSelected => '選択したメッセージを削除しますか？';

  @override
  String get msgCopied => 'コピーしました';

  @override
  String get fmtBold => '太字';

  @override
  String get fmtItalic => '斜体';

  @override
  String get fmtUnderline => '下線';

  @override
  String get fmtStrike => '取り消し線';

  @override
  String get fmtCode => 'コード';

  @override
  String get fmtSpoiler => 'ネタバレ';

  @override
  String get msgEdit => '編集';

  @override
  String get msgCopy => 'コピー';

  @override
  String get msgCopySelected => '選択部分をコピー';

  @override
  String get msgDelete => '削除';

  @override
  String get msgDeleteForMe => '自分側で削除';

  @override
  String get msgDeleteForAll => '全員から削除';

  @override
  String get msgRetry => '再送信';

  @override
  String get msgDiscard => '下書きを削除';

  @override
  String memberJoined(String name) {
    return '$name さんがグループに参加しました';
  }

  @override
  String memberInvited(String name) {
    return '$name さんが招待されました';
  }

  @override
  String memberLeft(String name) {
    return '$name さんがグループを退出しました';
  }

  @override
  String memberKicked(String name) {
    return '$name さんがグループから外されました';
  }

  @override
  String roomRenamedTo(String who, String name) {
    return '$who さんがグループ名を「$name」に変更しました';
  }

  @override
  String get composerHint => 'メッセージ';

  @override
  String get composerSend => '送信';

  @override
  String get composerAttach => 'ファイルを添付';

  @override
  String get composerEditing => 'メッセージを編集中';

  @override
  String composerReplyTo(String name, String text) {
    return '$name さんへの返信：$text';
  }

  @override
  String get fileSave => '保存';

  @override
  String fileSaved(String path) {
    return '保存しました：$path';
  }

  @override
  String get fileUnavailable => 'ファイルを利用できません';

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
  String get groupNew => '新しいグループ';

  @override
  String get groupName => '名前';

  @override
  String get groupPick => '追加する人：';

  @override
  String get groupNoContacts => 'まだ連絡先がありません。メンバーは後で追加できます。';

  @override
  String get groupCreate => '作成';

  @override
  String get groupCantAdd => '追加できるのは連絡先にいる人だけです';

  @override
  String get groupLeave => 'グループを退出';

  @override
  String get membersTitle => 'メンバー';

  @override
  String get membersAdd => '追加';

  @override
  String membersYou(String name) {
    return '$name（自分）';
  }

  @override
  String get roleOwner => 'オーナー';

  @override
  String get roleAdmin => '管理者';

  @override
  String get contactsTitle => '連絡先';

  @override
  String get contactsSearchHint => '名前 または 名前@サーバー';

  @override
  String get contactsNotFound => '見つかりませんでした';

  @override
  String get contactsAdd => '連絡先に追加';

  @override
  String get contactsWrite => 'メッセージを送る';

  @override
  String get contactsRequestSent => 'リクエストを送信しました';

  @override
  String get contactsIncoming => 'あなたを追加したい人';

  @override
  String get contactsAccept => '承認';

  @override
  String get contactsDecline => '拒否';

  @override
  String get contactsList => '連絡先';

  @override
  String get contactsEmpty => 'まだ誰もいません。名前またはアドレスで探してリクエストを送ってください。';

  @override
  String get contactsOutgoing => '送信したリクエスト';

  @override
  String get contactsCancelRequest => '取り消す';

  @override
  String get contactsBlocked => 'ブロック中';

  @override
  String get contactsUnblock => 'ブロックを解除';

  @override
  String get contactsRemove => '連絡先から削除';

  @override
  String get contactsBlock => 'ブロック';

  @override
  String get contactsMore => 'その他';

  @override
  String get contactsForbidden => 'この操作はできません';

  @override
  String get contactsNeedAccept => 'リクエストが承認されるとメッセージを送れます';

  @override
  String get authRegister => '新規登録';

  @override
  String get authLogin => 'ログイン';

  @override
  String get authCancel => 'キャンセル';

  @override
  String get authServer => 'サーバー';

  @override
  String get authServerHint => 'example.org';

  @override
  String get authServerOrLinkHint => 'example.org または招待リンク';

  @override
  String get authServerApply => '完了';

  @override
  String get authServerSearching => 'サーバーを探しています…';

  @override
  String authServerLine(String domain) {
    return 'サーバー：$domain';
  }

  @override
  String get authServerChange => '別のサーバー';

  @override
  String get authUsername => '名前';

  @override
  String get authUsernameHint => '英字、数字、ピリオド、_ と -';

  @override
  String authAddressPreview(String address) {
    return 'あなたのアドレス：$address';
  }

  @override
  String get authInvite => '招待コード';

  @override
  String get authInviteHint => 'サーバーのオーナーから受け取ります';

  @override
  String get authPassword => 'パスワード';

  @override
  String get authPasswordWarning =>
      'パスワードはあなたの鍵を暗号化し、この端末から外に出ることはありません。復元できないので、しっかり覚えておいてください。';

  @override
  String get authCreate => 'アカウントを作成';

  @override
  String get authNameTaken => 'この名前は使われています';

  @override
  String get authInviteWrong => '招待コードが違うか、すでに使われています';

  @override
  String get authBadInput => '名前とパスワードを確認してください';

  @override
  String get authLoginField => '名前またはアドレス';

  @override
  String authLoginHint(String server) {
    return '名前 または 名前@$server';
  }

  @override
  String get authWrongPassword => '名前またはパスワードが違います';

  @override
  String get accountsTitle => 'アカウント';

  @override
  String accountsCurrent(String address) {
    return '$address · 使用中';
  }

  @override
  String get accountsSwitch => '切り替え';

  @override
  String get accountsLogout => 'ログアウト';

  @override
  String get accountsAdd => 'アカウントを追加';

  @override
  String get errorInvalidUrl => 'サーバーのアドレスではないようです';

  @override
  String get errorNetwork => 'サーバーが応答しません。アドレスとインターネット接続を確認してください';

  @override
  String get errorNotKoksha => 'このアドレスに Koksha サーバーはありません';

  @override
  String errorApi(String code) {
    return 'サーバーがエラーを返しました：$code';
  }

  @override
  String get errorInvalidAddress => '名前が無効です。英字、数字、ピリオド、_ と - を使ってください';

  @override
  String get errorCrypto => 'アカウントの鍵を復号できませんでした';

  @override
  String get errorRegistrationClosed => 'このサーバーでは新規登録を受け付けていません';

  @override
  String get errorNoServer => '応答するサーバーがありません。インターネット接続を確認してください';

  @override
  String get errorIncompatible => 'サーバーのバージョンがこのアプリに対応していません';

  @override
  String get errorRateLimited => '試行回数が多すぎます。少し待ってください';

  @override
  String get errorUnavailable => '相手のサーバーが今応答していません。後でもう一度お試しください';

  @override
  String get errorUnauthorized => 'セッションが無効になりました。もう一度ログインしてください';

  @override
  String get errorGone => 'このアカウントは別のサーバーに移転しました';

  @override
  String errorMovedTo(String address) {
    return 'このアカウントは移転しました。新しいアドレス：$address';
  }

  @override
  String get errorStorage => 'この端末のデータを開けませんでした';

  @override
  String get errorIo => 'ファイルの読み書きができませんでした';

  @override
  String get errorSshAuth =>
      'VPS がユーザー名、パスワード、または鍵を拒否しました。root または sudo が使えるユーザーが必要です';

  @override
  String get errorHostKeyChanged =>
      '前回のログイン以降に VPS の鍵が変わりました。システムを再インストールしていない場合は中止してください。誰かがなりすましている可能性があります';

  @override
  String errorInstall(String details) {
    return 'インストールが止まりました：$details';
  }

  @override
  String get errorUnknown => '不明なエラー';

  @override
  String get settingsTitle => '設定';

  @override
  String get settingsSectionAppearance => '外観';

  @override
  String get settingTheme => 'テーマ';

  @override
  String get settingThemeDescription => 'アプリ全体の色';

  @override
  String get themeDark => 'ダーク';

  @override
  String get themeGray => 'グレー';

  @override
  String get themeNight => 'ナイト';

  @override
  String get themeLight => 'ライト';

  @override
  String get showcaseTitle => 'コンポーネント一覧';

  @override
  String get showcaseIntro => 'すべてのテーマでの画面部品の一覧です。新しい部品は最初にここに現れます。';

  @override
  String get showcaseSample => 'サンプルテキスト';

  @override
  String get showcasePrimary => 'メイン';

  @override
  String get showcaseSecondary => 'サブ';

  @override
  String get showcaseDanger => '危険';

  @override
  String get showcaseGhost => '透明';

  @override
  String get showcaseBusy => '読み込み中';

  @override
  String get showcaseDisabled => '無効';

  @override
  String get showcaseFieldError => 'エラーの文章';

  @override
  String get settingsSectionNotifications => '通知';

  @override
  String get settingsSectionDesktop => 'アプリ';

  @override
  String get settingNotifyHide => '通知で隠す内容';

  @override
  String get settingNotifyHideDescription => '隠した内容は点になります。通知にマウスを合わせると読めます。';

  @override
  String get settingNotifyHideSystem =>
      'システムの通知には隠した内容が表示されません。本文は「新しいメッセージ」、名前は Koksha になります。';

  @override
  String get notifyHideNothing => 'なし';

  @override
  String get notifyHideText => 'メッセージ';

  @override
  String get notifyHideAll => 'すべて';

  @override
  String get settingNotifyHideFromViewers => '配信の視聴者から隠す';

  @override
  String get settingNotifyHideFromViewersDescription =>
      '自分はいつもどおり読めますが、視聴者には点だけが見えます。';

  @override
  String get settingNotifyHideFromViewersSystem =>
      '画面の共有中、通知には「新しいメッセージ」とだけ表示されます。';

  @override
  String get notificationPicture => '写真';

  @override
  String get settingCloseToTray => '閉じるとトレイに格納';

  @override
  String get settingCloseToTrayDescription => '閉じるボタンでウィンドウが隠れ、アプリはトレイに残ります';

  @override
  String get settingAutostart => 'システムと同時に起動';

  @override
  String get settingAutostartDescription => 'アプリはトレイに隠れた状態で起動します';

  @override
  String get settingScreenAwake => '通話中は画面を消さない';

  @override
  String get settingScreenAwakeDescription => '通話中はパソコンやスマートフォンがスリープしません。';

  @override
  String get profileTitle => 'プロフィール';

  @override
  String get profileSave => '保存';

  @override
  String get profileDiscoverable => '名前で見つけられるようにする';

  @override
  String get profileDiscoverableDescription =>
      'このサーバーや他のサーバーの人が検索であなたを見つけられます。完全なアドレスでは常に見つけられます';

  @override
  String get notificationNewMessage => '新しいメッセージ';

  @override
  String get trayOpen => '開く';

  @override
  String get trayQuit => '終了';

  @override
  String get notificationChannel => 'メッセージ';

  @override
  String get callStart => '通話';

  @override
  String get callJoin => '通話に参加';

  @override
  String get callIncoming => '着信';

  @override
  String callIncomingGroup(String name) {
    return '$name さんから着信';
  }

  @override
  String get callAccept => '応答';

  @override
  String get callDecline => '拒否';

  @override
  String get callHangUp => '切る';

  @override
  String get callMicOn => 'マイクをオン';

  @override
  String get callMicOff => 'マイクをオフ';

  @override
  String get callCameraOn => 'カメラをオン';

  @override
  String get callCameraOff => 'カメラをオフ';

  @override
  String get callConnecting => '接続中…';

  @override
  String get callWaitingKey => '暗号キーを取得中…';

  @override
  String get callWaiting => '応答を待っています';

  @override
  String get callEncrypted => '通話は暗号化されています';

  @override
  String get callYou => '自分';

  @override
  String callDeclinedBy(String name) {
    return '$name さんは応答できません';
  }

  @override
  String get settingsSectionCalls => '音声とマイク';

  @override
  String get settingsSectionSounds => 'サウンド';

  @override
  String get soundThemeTitle => 'サウンドテーマ';

  @override
  String get soundThemeHint => 'テーマは、自分のファイル以外のすべての音を変更します。下で一つずつ選ぶこともできます。';

  @override
  String get soundThemeCalm => '穏やか';

  @override
  String get soundThemeNewYear => 'お正月';

  @override
  String get soundThemeAlien => 'エイリアン';

  @override
  String get soundThemeRetro => '8ビット';

  @override
  String get soundThemeDrops => '水滴と鳥';

  @override
  String get soundThemePiano => 'ピアノ';

  @override
  String get soundVolume => 'アプリの音の音量';

  @override
  String get soundMessage => '新しいメッセージ';

  @override
  String get soundRing => '着信';

  @override
  String get soundRingback => '応答待ち';

  @override
  String get soundJoin => '誰かが通話に参加';

  @override
  String get soundLeave => '誰かが通話から退出';

  @override
  String get soundStreamStart => '誰かが配信を開始';

  @override
  String get soundStreamStop => '配信が終了';

  @override
  String get soundViewerJoin => '誰かが配信に参加';

  @override
  String get soundViewerLeave => '誰かが配信から退出';

  @override
  String get soundSwitchOn => 'マイクまたは音声オン';

  @override
  String get soundSwitchOff => 'マイクまたは音声オフ';

  @override
  String get soundUpdate => 'アップデートの準備完了';

  @override
  String get soundAsTheme => 'テーマに合わせる';

  @override
  String get soundNone => '音なし';

  @override
  String get soundPickFile => 'ファイルを選択…';

  @override
  String get soundListen => '試聴';

  @override
  String get soundTooLarge => 'ファイルが大きすぎます。最大10 MBです';

  @override
  String get settingNoiseSuppression => 'ノイズ除去';

  @override
  String get settingMicDenoise => '録音したノイズを除去';

  @override
  String get settingMicDenoiseDescription =>
      '部屋の定常ノイズ（ファン、ハム音）を一度録音すると、声から取り除かれます。ニューラルネットを使わず、負荷もほとんどありません。';

  @override
  String get micNoiseRecord => 'ノイズを録音';

  @override
  String get micNoiseRecordAgain => 'ノイズを録音し直す';

  @override
  String get micNoiseRecording => '録音中です。4秒間静かにしてください…';

  @override
  String get micNoiseFailed => '何も聞こえませんでした。正しいマイクが選ばれているか確認して、もう一度お試しください。';

  @override
  String get micNoiseReady => 'このマイクのノイズは録音済みです。ノイズやマイクの音量が変わったら録音し直してください。';

  @override
  String get micNoiseMissing => 'このマイクのノイズはまだ録音されていません。ボタンを押して4秒間静かにしてください。';

  @override
  String get micCalTitle => 'マイクの調整';

  @override
  String get micCalOpen => 'マイクを調整';

  @override
  String get micCalNote => '部屋のノイズを録音し、普段の声、ささやき声、大声に合わせて音量を調整します。';

  @override
  String micCalResult(String name, String level, String gain) {
    return '$name：$level、自動ゲイン $gain';
  }

  @override
  String micCalResultOff(String name, String level) {
    return '$name：$level';
  }

  @override
  String get micCalInCall => '通話中は使用できません。';

  @override
  String get micCalIntro =>
      'マイクの音の特徴をアプリが覚えます。部屋のノイズを録音したあと、短い文章を普段の声、ささやき声、大声で読みます。1分ほどで終わります。「音声とマイク」からいつでもやり直せます。';

  @override
  String get micCalStart => '開始';

  @override
  String get micCalLater => '今はしない';

  @override
  String micCalStep(int step, int total) {
    return 'ステップ $step/$total';
  }

  @override
  String get micCalQuiet => '静かに';

  @override
  String get micCalQuietText =>
      '4 秒間静かにしてください。部屋の雑音を録音します。あとでマイクの設定から声の雑音を取り除けます。';

  @override
  String get micCalNormal => '普段の声';

  @override
  String get micCalNormalText => '「録音」を押し、友だちと話すときのように読んでください。';

  @override
  String get micCalReadNormal =>
      'その朝、街はとても静かでした。店がちょうど開き始め、通りには焼きたてのパンの香りが漂っていました。私はコーヒーを手に窓辺に座り、良い一日は良い会話から始まるのだと思いました。';

  @override
  String get micCalWhisper => 'ささやき声';

  @override
  String get micCalWhisperText => '近くで誰かが眠っているつもりで、ささやき声で読んでください。';

  @override
  String get micCalReadWhisper =>
      '静かにしてね、子どもたちはもう寝ています。小さな声で話して、廊下の明かりを消しましょう。';

  @override
  String get micCalShout => '大声';

  @override
  String get micCalShoutText => 'ゲームが盛り上がったときのように、大きな声で言ってください。';

  @override
  String get micCalReadShout => '早く来て!勝ったよ!信じられない、本当に勝ったんだ!';

  @override
  String get micCalDone => '完了';

  @override
  String get micCalDoneText =>
      'マイクの調整が終わり、自動音量調整がオンになりました。ヘッドホンで自分の声を確認してみてください。';

  @override
  String get micCalFinish => '終了';

  @override
  String get micCalSkip => 'このステップを飛ばす';

  @override
  String get micCalRecord => '録音';

  @override
  String get micCalAgain => 'もう一度';

  @override
  String get micCalListening => '聞いています…';

  @override
  String get micCalNothing => '声が聞こえませんでした。マイクに近づいて話すか、正しいマイクが選ばれているか確認してください。';

  @override
  String get micCalTooLoud => '普段の声とほとんど同じ大きさでした。もっと小さくささやいてください。';

  @override
  String get micCalTooQuiet => '普段の声とほとんど同じ大きさでした。もっと大きな声でお試しください。';

  @override
  String get settingEchoCancellation => 'エコー除去';

  @override
  String get settingEchoCancellationDescription => '相手の声をスピーカーで聞くときに必要です';

  @override
  String get settingEchoCancellationPhone => '相手の声がスピーカーから聞こえるときに必要です';

  @override
  String get settingHighPass => '低音カット';

  @override
  String get settingHighPassDescription => '低いうなりや机をたたく音を取り除きます';

  @override
  String get callScreenShare => '画面を共有';

  @override
  String get callScreenStop => '共有を停止';

  @override
  String get callScreenPick => '共有するもの';

  @override
  String get callScreenScreens => '画面';

  @override
  String get callScreenWindows => 'ウィンドウ';

  @override
  String get callScreenNone => '共有できるものがありません';

  @override
  String get callScreenMinimized => '最小化中';

  @override
  String get callScreenWillOpen => '配信を始めるとウィンドウが開きます。';

  @override
  String get callScreenStart => '共有';

  @override
  String get commonCancel => 'キャンセル';

  @override
  String callScreenOf(String name) {
    return '配信（$name）';
  }

  @override
  String get callViewers => '視聴中';

  @override
  String zoomReset(int percent) {
    return '$percent%・元に戻す';
  }

  @override
  String get navServers => 'Kokshaをホストする';

  @override
  String get authOwnServer => '自分のサーバーを立てる';

  @override
  String get serversTitle => '自分のサーバー';

  @override
  String get serversIntro =>
      '自分のサーバーは Debian または Ubuntu の VPS で動きます。アドレス、ユーザー名、パスワードまたは SSH 鍵が必要です。パスワードと鍵は保存されず、更新やバックアップの前に毎回入力します。';

  @override
  String get serversInstall => '自分のサーバーにインストール';

  @override
  String get serversRegister => 'ここに登録';

  @override
  String get serversUpdate => '更新';

  @override
  String get serversStatus => '確認';

  @override
  String get serversBackup => 'バックアップ';

  @override
  String get serversCopyInvite => 'コードをコピー';

  @override
  String get serversInviteCopied => 'コードをコピーしました';

  @override
  String get serversRemove => '一覧から削除';

  @override
  String get serversRemoveText => 'サーバーは VPS で動き続けます。アプリが情報を忘れるだけです。';

  @override
  String get serversMore => 'その他';

  @override
  String get serversHost => 'VPS のアドレス';

  @override
  String get serversHostHint => 'IP またはドメイン';

  @override
  String get serversPort => 'SSH ポート';

  @override
  String get serversUser => 'ユーザー';

  @override
  String get serversAuthPassword => 'パスワード';

  @override
  String get serversAuthKey => 'SSH 鍵';

  @override
  String get serversPassword => 'パスワード';

  @override
  String get serversSecretHelper => '保存されません。この作業にだけ使います';

  @override
  String get serversKey => '秘密鍵';

  @override
  String get serversKeyHint => 'id_ed25519 などの鍵ファイルの中身';

  @override
  String get serversKeyPick => 'ファイルから読み込む';

  @override
  String get serversKeyPassphrase => '鍵のパスワード（ある場合）';

  @override
  String get serversNeedHost => 'VPS のアドレスを入力してください';

  @override
  String get serversNeedUser => 'ユーザーを入力してください';

  @override
  String get serversNeedPassword => 'パスワードを入力してください';

  @override
  String get serversNeedKey => '鍵を貼り付けてください';

  @override
  String get serversNeedDomain => 'ドメインを入力してください';

  @override
  String get serversBadPort => 'ポートは 1 から 65535 の数字です';

  @override
  String get serversContinue => '続ける';

  @override
  String get serversNext => '次へ';

  @override
  String get serversBack => '戻る';

  @override
  String get serversClose => '閉じる';

  @override
  String get serversHide => '隠す';

  @override
  String get serversHideHint => 'インストールは続いています。「自分のサーバー」で進み具合を確認できます。';

  @override
  String get serversConfirmKeyTitle => 'サーバーの鍵を確認してください';

  @override
  String get serversConfirmKeyText =>
      'これは VPS の鍵のフィンガープリントです。ホスティングの管理画面、または VPS で ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub を実行して照合できます。アプリはこれを記憶し、変わったときに警告します。';

  @override
  String get serversConfirmKey => '鍵は正しい';

  @override
  String get serversDetailSimple => 'かんたん';

  @override
  String get serversDetailAdvanced => '詳細';

  @override
  String get serversDomain => 'ドメイン';

  @override
  String get serversDomainHelper =>
      'IP アドレスの場合は無料の sslip.io ドメインが入ります。自分のドメインはこの VPS を指している必要があります。';

  @override
  String get serversAutoUpdate => '自動更新';

  @override
  String get serversAutoUpdateDescription =>
      '毎晩新しいバージョンを確認し、起動しない場合は前のバージョンに戻します';

  @override
  String get serversVoice => '通話';

  @override
  String get serversVoiceDescription => '音声とビデオ用の LiveKit を同じドメインに導入します';

  @override
  String get serversGeneral => 'インストール';

  @override
  String get serversName => 'サーバー名';

  @override
  String get serversRegistration => '新規登録';

  @override
  String get serversRegInvite => 'コードで';

  @override
  String get serversRegOpen => '自由';

  @override
  String get serversRegClosed => '受付停止';

  @override
  String get serversRunMode => '実行方法';

  @override
  String get serversRunDocker => 'Docker';

  @override
  String get serversRunSystemd => 'Docker なし';

  @override
  String get serversCaddy => 'HTTPS 付きの内蔵ウェブサーバー';

  @override
  String get serversCaddyDescription =>
      'Let\'s Encrypt の証明書を使う Caddy です。VPS にすでにウェブサーバーがある場合はオフにしてください。サーバーは下のポートで待ち受けます。';

  @override
  String get serversAppPort => 'サーバーのポート';

  @override
  String get serversMemLimit => 'メモリ上限';

  @override
  String get serversImage => '独自の Docker イメージ';

  @override
  String get serversBinaryUrl => 'サーバープログラムへのリンク';

  @override
  String get serversBinaryUrlHelper => 'Linux 用の koksha-server ファイル。空欄なら最新版';

  @override
  String get serversSettings => 'サーバーの設定';

  @override
  String get serversSettingsHelper => '空欄は既定値を意味します。';

  @override
  String get serversStart => 'インストール';

  @override
  String get serversRunning => 'サーバーで別の作業が実行中です';

  @override
  String get serversStepCheck => 'VPS を確認中';

  @override
  String get serversStepDeps => 'Docker と依存関係をインストール中';

  @override
  String get serversStepFiles => '設定とファイル';

  @override
  String get serversStepBinary => 'サーバーをダウンロード中';

  @override
  String get serversStepStart => '起動';

  @override
  String get serversStepWait => 'サーバーの応答を待っています';

  @override
  String get serversStepBackup => 'バックアップ';

  @override
  String get serversStepDone => '完了';

  @override
  String get serversJobInstall => 'インストール';

  @override
  String get serversJobUpdate => '更新';

  @override
  String get serversJobStatus => '確認';

  @override
  String get serversJobBackup => 'バックアップ';

  @override
  String get serversJobFailed => '作業が止まりました';

  @override
  String get serversCallsOn => '通話は有効です';

  @override
  String get serversCallsOff => '通話は無効です';

  @override
  String get serversLogShow => 'ログを表示';

  @override
  String get serversLogHide => 'ログを隠す';

  @override
  String serversLoginTitle(String target) {
    return '$target にログイン';
  }

  @override
  String serversRemoveTitle(String domain) {
    return '$domain を削除しますか？';
  }

  @override
  String serversInstalled(String url) {
    return 'サーバーは動作中です：$url';
  }

  @override
  String serversInvite(String code) {
    return '最初のアカウント用コード：$code';
  }

  @override
  String serversBackupSaved(String path) {
    return 'バックアップを保存しました：$path';
  }

  @override
  String serversLine(String url, String login) {
    return '$url · ユーザー $login';
  }

  @override
  String get authBack => '戻る';

  @override
  String get authForgot => 'パスワードを忘れましたか？';

  @override
  String get authRestore => 'ホームサーバーがなくなった場合は予備サーバーで復元';

  @override
  String get authNewPassword => '新しいパスワード';

  @override
  String get recoverTitle => 'フレーズで新しいパスワードを設定';

  @override
  String get recoverHelp => 'アカウントのアドレスと 12 語の復元フレーズを入力してください。他の端末はログアウトされます。';

  @override
  String get recoverSubmit => 'パスワードを変更してログイン';

  @override
  String get recoverWrongPhrase => 'フレーズがこのアカウントと一致しません';

  @override
  String get restoreTitle => '予備サーバーで復元';

  @override
  String get restoreHelp =>
      'サーバーが動かなくなった場合、予備サーバーでアカウントを取り戻せます。連絡先には新しいアドレスが届きます。';

  @override
  String get restoreServer => '予備サーバー';

  @override
  String get restoreOldAddress => '以前のアドレス';

  @override
  String get restoreOldAddressHint => 'name@old.server';

  @override
  String get restoreByPassword => '以前のパスワード';

  @override
  String get restoreByPhrase => 'フレーズ';

  @override
  String get restoreOldPassword => '以前のアカウントのパスワード';

  @override
  String get restoreNameHelp => '予備サーバーでの名前（同じままでも構いません）';

  @override
  String get restoreSubmit => '復元';

  @override
  String get restoreWrongSecret => 'パスワードまたはフレーズが一致しません';

  @override
  String get restoreNoCopy => 'このサーバーにこのアカウントのコピーはありません';

  @override
  String get securityTitle => 'セキュリティ';

  @override
  String get securityContinue => '続ける';

  @override
  String get securityWrongPassword => 'パスワードが違います';

  @override
  String get recoveryTitle => '復元フレーズ';

  @override
  String get recoveryOn => 'オン：新しいパスワードを設定できます';

  @override
  String get recoveryOff => 'オフ：パスワードを忘れるとアカウントを失います';

  @override
  String get recoveryEnable => 'オンにする';

  @override
  String get recoveryReplace => '新しいフレーズ';

  @override
  String get recoveryDisable => 'オフにする';

  @override
  String get recoveryEnableNote =>
      '新しいフレーズには現在のパスワードが必要です。以前のフレーズがある場合は使えなくなります。';

  @override
  String get recoveryDisableNote => 'フレーズがないと、忘れたパスワードは復元できません。';

  @override
  String get recoveryDisabled => '復元フレーズをオフにしました';

  @override
  String get recoveryPhrase => '復元フレーズ';

  @override
  String get recoveryPhraseHint => 'スペースで区切った 12 語';

  @override
  String get recoveryPhraseOnce =>
      'この単語を書き留め、端末とは別の場所に保管してください。他のどこにも存在せず、もう一度表示することはできません。';

  @override
  String get recoveryCopy => 'コピー';

  @override
  String get recoveryCopied => 'フレーズをコピーしました';

  @override
  String get recoverySaved => '書き留めました';

  @override
  String get backupServerTitle => '予備サーバー';

  @override
  String get backupServerNone => '未選択。コピーは保管されていません';

  @override
  String backupServerSynced(String server, String time) {
    return '$server、コピー日時 $time';
  }

  @override
  String backupServerPending(String server) {
    return '$server、コピーはまだ届いていません';
  }

  @override
  String get backupServerChoose => '選択';

  @override
  String get backupServerChange => '変更';

  @override
  String get backupServerHelp =>
      '予備サーバーはアカウントの暗号化されたコピーを保管します。サーバーがなくなっても、パスワードまたはフレーズで復元できます。';

  @override
  String get backupServerRemove => '使用をやめる';

  @override
  String get backupServerRemoved => '予備サーバーを解除しました';

  @override
  String backupServerSet(String server) {
    return 'コピーを $server に送信しました';
  }

  @override
  String get backupServerRefused => 'このサーバーはコピーを受け付けていません';

  @override
  String get moveTitle => '別のサーバーに移転';

  @override
  String get moveDescription => 'アドレスが変わり、連絡先とグループは引き継がれます';

  @override
  String get moveOpen => '移転する';

  @override
  String get moveHelp =>
      '同じ鍵のまま新しいサーバーにアカウントが作られます。以前のサーバーと連絡先には署名付きの移転通知が届き、グループは新しいアドレスから続けられます。';

  @override
  String get moveServer => '新しいサーバー';

  @override
  String get moveInviteHint => 'サーバーが求める場合';

  @override
  String get movePasswordHelp => '現在のパスワード。新しいサーバーでも同じです';

  @override
  String get moveSubmit => '移転する';

  @override
  String moveDone(String address) {
    return '完了しました。新しいアドレス：$address';
  }

  @override
  String moveDoneOldOffline(String address) {
    return '完了しました。新しいアドレス：$address。以前のサーバーは応答しませんでしたが、新しいサーバーが連絡先に知らせました';
  }

  @override
  String errorHost(String reason) {
    return 'サーバーが起動しませんでした：$reason';
  }

  @override
  String get hostTitle => 'このパソコン';

  @override
  String get hostIntro => 'サーバーはアプリを開いている間だけ動きます。複数つくれます。';

  @override
  String get hostCreate => 'ローカルで起動';

  @override
  String get hostCreateHelp =>
      'サーバーのアドレスは一度だけ選べます。ユーザーのアドレス（名前@アドレス）はこれで決まります。';

  @override
  String get hostName => '名前';

  @override
  String get hostNameHint => '例：自宅';

  @override
  String get hostDomainField => 'サーバーのアドレス';

  @override
  String get hostPort => 'ポート';

  @override
  String get hostCreateSubmit => '起動';

  @override
  String get hostBadDomain => 'アドレスは英字と数字にピリオドを含む形です。例：home.lan';

  @override
  String get hostBadPort => 'ポートは 1024 から 65535 の数字です';

  @override
  String get hostRunning => '動作中';

  @override
  String get hostStopped => '停止中';

  @override
  String get hostStart => '起動';

  @override
  String get hostStop => '停止';

  @override
  String get hostAccessRelay => 'インターネット経由';

  @override
  String get hostAccessLocal => '自分のネットワークのみ';

  @override
  String get hostRelayHelp =>
      'サーバーは中継を通してどこからでも使えます。中継とは、リクエストをあなたのコンピューターに渡す公開 Koksha サーバーです。グローバル IP もドメインも不要です。アドレスは pc-….中継のドメイン の形で、変わることはありません。';

  @override
  String get hostRelay => '中継';

  @override
  String get hostRelayFieldHelp => '中継が有効な公開サーバーのアドレス';

  @override
  String hostDirectOn(String url) {
    return 'ルーター経由の直接アクセス：$url';
  }

  @override
  String get hostDirectOff => '直接アクセスなし：ルーターが 443 番ポートを開いていないため、すべて中継を通ります。';

  @override
  String get errorNotRelay => 'このサーバーは中継として動いていません';

  @override
  String get presenceOnline => 'オンライン';

  @override
  String get presenceOnlinePhone => 'スマホからオンライン';

  @override
  String get presenceIdle => '離席中';

  @override
  String get presenceBusy => '取り込み中';

  @override
  String get presenceDnd => '通知オフ';

  @override
  String presenceLastSeen(String when) {
    return '最終オンライン：$when';
  }

  @override
  String lastSeenYesterday(String time) {
    return '昨日 $time';
  }

  @override
  String lastSeenDate(String date, String time) {
    return '$date $time';
  }

  @override
  String get statusTitle => 'ステータス';

  @override
  String get statusOnline => 'オンライン';

  @override
  String get statusBusy => '取り込み中';

  @override
  String get statusDnd => '通知オフ';

  @override
  String get statusInvisible => '非表示';

  @override
  String get statusBusyNote => '取り込み中であることが相手に表示されます';

  @override
  String get statusDndNote => '通知は届きません';

  @override
  String get statusInvisibleNote => '相手にはオフラインと表示されます';

  @override
  String statusUntil(String time) {
    return '$timeまで';
  }

  @override
  String get statusFor15Minutes => '15分間';

  @override
  String get statusFor1Hour => '1時間';

  @override
  String get statusFor8Hours => '8時間';

  @override
  String get statusFor24Hours => '24時間';

  @override
  String get statusFor3Days => '3日間';

  @override
  String get statusForever => '無期限';

  @override
  String get statusDescription =>
      '「通知オフ」では通知が鳴りません。「非表示」では全員にオフラインと表示され、既読も隠されます。';

  @override
  String get privacyTitle => 'プライバシー';

  @override
  String get privacyShowOnline => 'オンライン状態を見られる人';

  @override
  String get privacyShowOnlineDescription =>
      '最後にオンラインだった時刻も含みます。例外は連絡先のメニューで設定できます。';

  @override
  String get privacyShowAll => '知り合い全員';

  @override
  String get privacyShowContacts => '連絡先';

  @override
  String get privacyShowNobody => '誰にも見せない';

  @override
  String get privacyReceipts => '既読の表示';

  @override
  String get privacyReceiptsDescription => '相手のメッセージを読んだことが相手に表示されます';

  @override
  String get personShowOnline => 'オンライン状態を常に見せる';

  @override
  String get personHideOnline => 'オンライン表示の例外から外す';

  @override
  String get msgRead => '既読';

  @override
  String get msgDelivered => '送信済み';

  @override
  String galleryCounter(int n, int total) {
    return '$n / $total';
  }

  @override
  String get fileOpen => '開く';

  @override
  String get audioPlay => '再生';

  @override
  String get audioPause => '一時停止';

  @override
  String get playbackPrevious => '前へ';

  @override
  String get playbackNext => '次へ';

  @override
  String get playbackSpeed => '速度';

  @override
  String get playbackVoice => '音声';

  @override
  String get playbackOpen => 'メッセージへ';

  @override
  String playbackTimes(double times) {
    final intl.NumberFormat timesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String timesString = timesNumberFormat.format(times);

    return '$timesString×';
  }

  @override
  String get attachTitle => 'ファイルを送信';

  @override
  String get attachCaption => 'キャプション';

  @override
  String get attachSend => '送信';

  @override
  String get attachRemove => '削除';

  @override
  String get sendSilent => '通知音なしで送信';

  @override
  String get sendSchedule => '日時を指定…';

  @override
  String get sendDisappearing => '消えるメッセージ…';

  @override
  String get scheduleInHour => '1時間後';

  @override
  String get scheduleTonight => '今日の 20:00';

  @override
  String get scheduleTomorrow => '明日の 9:00';

  @override
  String get schedulePick => '日時を選ぶ…';

  @override
  String get scheduleInPast => 'その時刻は過ぎています';

  @override
  String scheduleDone(String when) {
    return '$when に送信されます';
  }

  @override
  String get scheduledTitle => '予約メッセージ';

  @override
  String scheduledCount(int count) {
    return '予約：$count';
  }

  @override
  String get scheduledCancel => '送信を取り消す';

  @override
  String get scheduledUnreadable => 'メッセージ';

  @override
  String scheduleWhen(String date, String time) {
    return '$date $time';
  }

  @override
  String durSeconds(int n) {
    return '$n 秒';
  }

  @override
  String durMinutes(int n) {
    return '$n 分';
  }

  @override
  String durHours(int n) {
    return '$n 時間';
  }

  @override
  String get msgDisappearing => '消えるメッセージ';

  @override
  String msgDisappearsAfter(String time) {
    return '読んでから $time で消えます';
  }

  @override
  String msgDisappearsIn(String time) {
    return 'あと $time で消えます';
  }

  @override
  String get msgDisappeared => 'メッセージは消えました';

  @override
  String get msgSilent => '通知音なし';

  @override
  String get composerEmoji => '絵文字とスタンプ';

  @override
  String get emojiSearch => '絵文字を検索';

  @override
  String get panelEmoji => '絵文字';

  @override
  String get panelStickers => 'スタンプ';

  @override
  String get stickerNewPack => '新しいセット';

  @override
  String get stickerPackName => 'セットの名前';

  @override
  String get stickerPickImages => '画像を追加';

  @override
  String get stickerHint => 'PNG、WebP、GIF（512 KB まで、1セット 120 個まで）';

  @override
  String get stickerCreate => '作成';

  @override
  String get stickerSave => '保存';

  @override
  String get stickerEditPack => 'セットを編集';

  @override
  String get stickerRemovePack => 'セットを外す';

  @override
  String get stickerDeletePack => '完全に削除';

  @override
  String stickerDeletePackTitle(String name) {
    return 'セット「$name」を完全に削除しますか？';
  }

  @override
  String get stickerDeletePackText =>
      'セットとそのファイルがサーバーから消去されます。送信済みのステッカーは、セットを追加した人も含めてチャットに表示されなくなります。';

  @override
  String get stickerRemove => 'スタンプを外す';

  @override
  String stickerAddPack(String name) {
    return 'セット「$name」を追加';
  }

  @override
  String get stickerImporting => 'ステッカーを追加中';

  @override
  String get stickerImportPaused =>
      'サーバーが休止を求めています。後でもう一度お試しください。アップロード済みのステッカーは残ります';

  @override
  String stickerImported(int done, int total) {
    return '$done / $total';
  }

  @override
  String stickerAdded(String name) {
    return 'セット「$name」を追加しました';
  }

  @override
  String get stickerHave => 'このセットはすでに持っています';

  @override
  String get stickerNoPacks => 'まだセットがありません。自分で作るか、受け取ったスタンプから追加してください。';

  @override
  String stickerCount(int count) {
    return 'スタンプ：$count';
  }

  @override
  String get msgSticker => 'スタンプ';

  @override
  String get youtubeOpen => 'YouTube で開く';

  @override
  String get navSpaces => 'サーバー';

  @override
  String get spacesTitle => 'サーバー';

  @override
  String get spacesEmpty => 'まだサーバーがありません。自分で作るか、招待リンクで参加してください。';

  @override
  String get spaceNew => '新しいサーバー';

  @override
  String get spaceNewHint =>
      '「general」と「Voice」の2つのチャンネルから始まります。リンクで友だちを招待しましょう。';

  @override
  String get spaceName => '名前';

  @override
  String get spaceCreate => '作成';

  @override
  String get spaceJoin => '招待で参加';

  @override
  String get spaceJoinLink => '招待リンク';

  @override
  String get spaceJoinAction => '参加';

  @override
  String spaceJoinAsk(String server) {
    return 'サーバー $server に招待されています。参加しますか？';
  }

  @override
  String get spaceJoinBadLink => 'チャンネルのあるサーバーへの招待ではありません';

  @override
  String get spaceJoinBadCode => '招待の期限が切れているか、正しくありません';

  @override
  String get spaceInvite => '招待';

  @override
  String get spaceInviteText => 'リンクを友だちに送ってください。連絡先に登録していなくてもサーバーに参加できます。';

  @override
  String get spaceInviteCopy => 'コピー';

  @override
  String get spaceInviteCopied => 'リンクをコピーしました';

  @override
  String get spaceInviteRenew => '新しいリンク';

  @override
  String get spaceInviteRenewed => '以前のリンクは使えなくなりました';

  @override
  String get spaceRename => 'サーバー名を変更';

  @override
  String get spaceLeave => 'サーバーを退出';

  @override
  String spaceLeaveAsk(String name) {
    return 'サーバー「$name」を退出しますか？戻るには新しい招待が必要です。';
  }

  @override
  String get spaceMembers => 'サーバーのメンバー';

  @override
  String get spaceAdminOnly => 'サーバーの管理者だけができます';

  @override
  String get spacePickChannel => 'チャンネルを選んでください';

  @override
  String get channelNew => '新しいチャンネル';

  @override
  String get channelName => 'チャンネル名';

  @override
  String get channelVoice => 'ボイスチャンネル';

  @override
  String get channelPrivate => '非公開：選んだメンバーと管理者のみ';

  @override
  String get channelUp => '上へ';

  @override
  String get channelDown => '下へ';

  @override
  String get channelRename => 'チャンネル名を変更';

  @override
  String get channelSave => '保存';

  @override
  String get channelVoiceHint => 'ボイスチャンネル：通話ボタンを押して参加';

  @override
  String get callWatch => '見る';

  @override
  String get callUnwatch => '視聴をやめる';

  @override
  String get callVolume => '音量';

  @override
  String callVolumePercent(int value) {
    return '$value%';
  }

  @override
  String get callVolumeReset => 'リセット';

  @override
  String get callBoard => 'ホワイトボード';

  @override
  String get callBoardOpen => 'ホワイトボードを開く';

  @override
  String get callBoardClose => 'ホワイトボードを閉じる';

  @override
  String get callDraw => '描く';

  @override
  String get callDrawStop => '描くのをやめる';

  @override
  String get callDrawUndo => '自分の直前の操作を取り消す（Ctrl+Z）';

  @override
  String get callDrawClear => '全員の画面からすべて消す';

  @override
  String get drawPen => 'ペン：線が残ります';

  @override
  String get drawMarker => 'マーカー：太く半透明の線';

  @override
  String get drawLine => '直線';

  @override
  String get drawArrow => '矢印';

  @override
  String get drawRect => '四角形';

  @override
  String get drawEllipse => '楕円';

  @override
  String get drawEraser => '消しゴム：なぞったものを消します（ロックしたものは残ります）';

  @override
  String get callRecord => '録画';

  @override
  String get callRecordAsking => '参加者に確認中…';

  @override
  String callRecordForbidden(String names) {
    return '録画を禁止している人：$names';
  }

  @override
  String get callRecordUnsupported => '通話の録画は今のところ Windows 版アプリだけで使えます';

  @override
  String get callRecording => '録画中';

  @override
  String callRecordingBy(String names) {
    return '録画している人：$names';
  }

  @override
  String callRecordAsk(String name) {
    return '$name さんが通話を録画したいそうです';
  }

  @override
  String callRecordAskVoice(String name) {
    return '$name さんが配信を録画しています。あなたの声も録音してよいですか？';
  }

  @override
  String get callRecordAllow => '許可';

  @override
  String get callRecordDeny => '禁止';

  @override
  String get callRecordSaved =>
      '録画を保存しました：ダウンロード → KokshaDownloads → Recordings';

  @override
  String callRecordStoppedBy(String name) {
    return '$name さんが録画を禁止しているため、録画を止めて保存しました';
  }

  @override
  String get callRecordDeclined => '全員が録画に同意しませんでした';

  @override
  String get callRecordFailed => '通話を録画できませんでした';

  @override
  String get privacyNoRec => '自分が参加する通話の録画を禁止';

  @override
  String get privacyNoRecDescription => 'あなたが通話にいる間、他の人は録画できません';

  @override
  String get errorRecord => '通話の録画に失敗しました';

  @override
  String get callControl => '操作する';

  @override
  String get callControlStop => '操作をやめる';

  @override
  String get callControlWaiting => '許可を待っています…';

  @override
  String callControlAsk(String name) {
    return '$name さんがあなたの画面を操作したいそうです';
  }

  @override
  String get callControlAllow => '許可';

  @override
  String get callControlDeny => '禁止';

  @override
  String callControlledBy(String name) {
    return '$name さんがあなたの画面を操作しています';
  }

  @override
  String callControllingHint(String name) {
    return '画面を操作中：$name';
  }

  @override
  String get callControlRevoke => '停止';

  @override
  String callControlDenied(String name) {
    return '$name さんは操作を許可しませんでした';
  }

  @override
  String callControlUnsupported(String name) {
    return '$name さんの画面は操作できません（今のところ Windows 版アプリのみ）';
  }

  @override
  String callControlTimeout(String name) {
    return '$name さんから返事がありませんでした';
  }

  @override
  String get callControlEnded => '操作が終わりました';

  @override
  String get callMini => '最前面の小さなウィンドウ';

  @override
  String get callMiniExit => 'ウィンドウを元に戻す';

  @override
  String get commonDone => '完了';

  @override
  String get themeEditor => 'テーマエディター';

  @override
  String get themeEditorDescription => '色や角の丸みを1つずつ';

  @override
  String get themeEditorChanged => 'テーマが変更されています。選んだテーマの上に変更が重なっています';

  @override
  String get themeEditorOpen => '開く';

  @override
  String get themeGroupSurfaces => '背景とパネル';

  @override
  String get themeGroupText => '文字';

  @override
  String get themeGroupAccent => 'ボタン、リンク、選択';

  @override
  String get themeGroupStates => '状態と合図';

  @override
  String get themeColorBackground => 'ウィンドウの背景';

  @override
  String get themeColorSurface => 'パネルとカード';

  @override
  String get themeColorSurfaceRaised => '入力欄、メニュー、ボタン';

  @override
  String get themeColorHover => 'マウスを重ねたとき';

  @override
  String get themeColorActive => '選択中の行';

  @override
  String get themeColorBorder => '枠線';

  @override
  String get themeColorBorderStrong => 'はっきりした枠線';

  @override
  String get themeColorText => '文字';

  @override
  String get themeColorTextStrong => '見出し';

  @override
  String get themeColorTextMuted => '説明文';

  @override
  String get themeColorTextFaint => 'ヒント';

  @override
  String get themeColorLink => 'リンク';

  @override
  String get themeColorAccent => 'アクセント';

  @override
  String get themeColorAccentHover => 'マウスを重ねたときのアクセント';

  @override
  String get themeColorOnAccent => 'アクセント上の文字';

  @override
  String get themeColorSuccess => '成功';

  @override
  String get themeColorDanger => '危険';

  @override
  String get themeColorWarning => '警告';

  @override
  String get themeColorReset => 'テーマの色に戻す';

  @override
  String get themeRadius => '角の丸み';

  @override
  String get themeTextScale => '文字の大きさ';

  @override
  String get themeCopy => 'テーマをコピー';

  @override
  String get themeCopied => 'テーマをコピーしました。別の端末に貼り付けたり、友だちに送ったりできます';

  @override
  String get themePaste => 'テーマを貼り付け';

  @override
  String get themePasteInvalid => 'クリップボードにテーマがありません';

  @override
  String get themeResetAll => 'すべてリセット';

  @override
  String get colorHue => '色相';

  @override
  String get colorSaturation => '彩度';

  @override
  String get colorBrightness => '明るさ';

  @override
  String get settingsSectionStorage => 'ストレージとキャッシュ';

  @override
  String get settingCacheLimit => 'この端末のファイルキャッシュ';

  @override
  String get settingCacheLimitDescription =>
      '開いた画像、音声、ファイルは、再ダウンロードしなくて済むように復号した状態で保存されます。上限を超えると、長く開いていないものから消えます';

  @override
  String get cacheLimitNone => '無制限';

  @override
  String get storageCache => 'この端末のキャッシュ';

  @override
  String storageCacheSize(String size) {
    return '使用量：$size';
  }

  @override
  String get storageCounting => '計算中…';

  @override
  String get storageCacheClear => '消去';

  @override
  String get storageCacheCleared => 'キャッシュを消去しました';

  @override
  String get storageServer => 'サーバー上の自分のファイル';

  @override
  String storageServerUsed(String used) {
    return 'アップロード済み：$used';
  }

  @override
  String storageServerUsedOf(String used, String quota) {
    return 'アップロード済み：$used / $quota';
  }

  @override
  String get storageServerFailed => 'サーバーに問い合わせできませんでした';

  @override
  String get storageServerFiles => '自分のファイル';

  @override
  String get storageServerEmpty => 'このサーバーにはまだ何もアップロードしていません';

  @override
  String get storageServerHint =>
      '自分のサーバーにアップロードしたものがすべてあります。削除したファイルは誰も開けなくなりますが、メッセージは残ります。';

  @override
  String get storageOrderNewest => '新しい順';

  @override
  String get storageOrderLargest => '大きい順';

  @override
  String storageKindSticker(String emoji) {
    return 'スタンプ $emoji';
  }

  @override
  String storageKindPack(String name) {
    return 'スタンプのセット「$name」';
  }

  @override
  String get storageUnknownFile => '名前のないファイル（メッセージが削除されたか、別の端末から送信）';

  @override
  String storageFileLine(String name, String size, String date) {
    return '$name — $size、$date';
  }

  @override
  String get storageDeleteSelected => '選択したものを削除';

  @override
  String storageDeleteSelectedSize(int count, String size) {
    return '選択したものを削除（$count、$size）';
  }

  @override
  String get storageDeleteTitle => 'サーバーからファイルを削除しますか？';

  @override
  String get storageDeleteWarning => 'あなたも他の人も開けなくなります。この操作は取り消せません。';

  @override
  String get monthsGenitive => '1月,2月,3月,4月,5月,6月,7月,8月,9月,10月,11月,12月';

  @override
  String birthdayDate(int day, String month) {
    return '$month$day日';
  }

  @override
  String birthdayToday(String name) {
    return '$name 🎂';
  }

  @override
  String get profileBirthday => '誕生日';

  @override
  String get profileBirthdayDescription =>
      '年は含みません。プロフィールを見られる人全員に表示され、当日は名前の横にケーキが付きます。';

  @override
  String get profileBirthdayNone => '未設定';

  @override
  String get profileBirthdaySet => '設定';

  @override
  String get profileBirthdayChange => '変更';

  @override
  String get profileBirthdayRemove => '削除';

  @override
  String get profileBirthdayInput => '日と月';

  @override
  String get profileBirthdayHint => '17.04';

  @override
  String get profileBirthdayInvalid => 'その日付はありません。17.04 のように日と月を入力してください';

  @override
  String get personCardTitle => 'プロフィール';

  @override
  String get personBirthday => '誕生日';

  @override
  String get personNoteLabel => 'メモ';

  @override
  String get personCommonNone => '共通のグループやサーバーはありません';

  @override
  String get personCommonFailed => '確認できませんでした';

  @override
  String get personCommonGroup => 'グループ';

  @override
  String get personCommonSpace => 'サーバー';

  @override
  String get secretStart => 'シークレットチャット';

  @override
  String secretWith(String name) {
    return 'シークレット：$name';
  }

  @override
  String get secretWaiting => '同意を待っています';

  @override
  String secretWaitingLong(String name) {
    return '招待を送りました。$name さんが同意するとチャットが開きます。';
  }

  @override
  String get secretInvites => 'シークレットチャットに招待しています';

  @override
  String secretInvite(String name) {
    return '$name さんがシークレットチャットに招待しています。';
  }

  @override
  String get secretInviteShort => 'シークレットチャットに招待しています';

  @override
  String get secretOpen => 'エンドツーエンド暗号化、何も保存されません';

  @override
  String get secretHint =>
      'メッセージは2台の端末の間で直接やり取りされ、どこにも保存されません。どちらかが閉じるかオフラインになるとチャットは終わります。';

  @override
  String get secretClosed => 'チャットは終了しました';

  @override
  String get secretClosedLong => 'シークレットチャットは終了し、双方のメッセージが消えました。';

  @override
  String get secretAccept => 'チャットを開く';

  @override
  String get secretDecline => '拒否';

  @override
  String get secretCloseChat => 'チャットを終了';

  @override
  String get secretCancel => '取り消す';

  @override
  String get secretDismiss => '削除';

  @override
  String get secretComposerHint => 'シークレットメッセージ';

  @override
  String get secretTtlOff => '消さない';

  @override
  String secretTtlAfter(String time) {
    return 'あと $time で消えます';
  }

  @override
  String errorP2p(String reason) {
    return 'ファイルを直接転送できませんでした：$reason';
  }

  @override
  String get p2pAttachDirect => 'サーバーに上げずに直接送る';

  @override
  String p2pAttachRow(String size) {
    return '$size · 直接';
  }

  @override
  String get p2pAttachHint =>
      'ファイルはあなたの端末から直接ダウンロードされます。アプリを起動したまま、ファイルを移動しないでください。相手にあなたの IP アドレスが見えます。';

  @override
  String p2pFile(String size) {
    return '$size · 直接';
  }

  @override
  String p2pSearching(String size) {
    return '$size · 配布元を探しています';
  }

  @override
  String p2pConnecting(String size) {
    return '$size · 接続しています';
  }

  @override
  String p2pUnreachable(String size) {
    return '$size · まだ直接接続できません。再試行しています';
  }

  @override
  String p2pSpeed(String speed) {
    return '$speed/秒';
  }

  @override
  String p2pProgress(String done, String size, int peers) {
    return '$done / $size · 配布元：$peers';
  }

  @override
  String p2pSeeding(String size) {
    return '$size · 共有中';
  }

  @override
  String p2pUploading(String size, int peers) {
    return '$size · ダウンロード中の人数：$peers';
  }

  @override
  String p2pFailed(String size) {
    return '$size · ダウンロード失敗';
  }

  @override
  String p2pLost(String size) {
    return '$size · ファイルが移動または削除されました';
  }

  @override
  String get p2pDownload => 'ダウンロード';

  @override
  String get p2pCancel => 'ダウンロードを中止';

  @override
  String get p2pSeedStop => '共有をやめる';

  @override
  String get p2pSeedStart => '共有する';

  @override
  String get windowOpenChat => '別ウィンドウで開く';

  @override
  String get windowOpenStream => '別ウィンドウ';

  @override
  String get windowOnTop => '常に手前に表示';

  @override
  String get windowOnTopOff => '手前に表示しない';

  @override
  String get windowReturn => 'メインウィンドウに戻す';

  @override
  String get windowScreenAway => '画面共有は別ウィンドウにあります';

  @override
  String get windowCameraAway => 'カメラ映像は別ウィンドウにあります';

  @override
  String get windowBack => 'ここに戻す';

  @override
  String get themeColorBubbleMine => '自分のメッセージ';

  @override
  String get themeColorBubbleTheirs => '相手のメッセージ';

  @override
  String get themeColorBubbleText => 'メッセージの文字';

  @override
  String get themeColorBubbleMeta => '相手のメッセージの時刻';

  @override
  String get themeColorBubbleMetaMine => '自分のメッセージの時刻';

  @override
  String get themeColorRead => '既読のチェック';

  @override
  String get themeColorChatBackground => 'チャットの背景';

  @override
  String get themeColorOnline => '「オンライン」の文字';

  @override
  String get themeColorSleeping => '「離席中」の点';

  @override
  String get themeColorScroll => 'スクロールバー';

  @override
  String get themeGroupChat => 'チャットウィンドウ';

  @override
  String get sideMenu => 'メニュー';

  @override
  String get sideMenuClose => 'メニューを閉じる';

  @override
  String get sideSearch => '検索';

  @override
  String get sideCompose => '新しいチャット';

  @override
  String get sideNewDm => '新しいダイレクトチャット';

  @override
  String get sideNewGroup => '新しいグループ';

  @override
  String get sideFindPerson => '人を探す';

  @override
  String get sideCreateGroup => 'グループを作成';

  @override
  String get sideCreateSpace => 'サーバーを作成';

  @override
  String get sideJoinSpace => '招待で参加';

  @override
  String get sideInviteFriend => '友だちを招待';

  @override
  String get sideNight => 'ナイトモード';

  @override
  String get sideSaved => '保存済み';

  @override
  String get sideSearchChats => 'チャット';

  @override
  String get sideSearchPeople => '人';

  @override
  String get sideSearchMessages => 'メッセージ';

  @override
  String get sideSearchNothing => '見つかりませんでした';

  @override
  String get inviteFriendText =>
      'リンクを友だちに送ってください。登録するとすぐにあなたの連絡先に現れます。すでにアカウントがある場合は、お互いを連絡先に追加するだけです。';

  @override
  String inviteFriendMessage(String link) {
    return 'Koksha で連絡してね：$link';
  }

  @override
  String get inviteFriendCopy => '招待をコピー';

  @override
  String get inviteFriendCopied => '招待をコピーしました';

  @override
  String previewMine(String text) {
    return '自分：$text';
  }

  @override
  String get dayToday => '今日';

  @override
  String get dayYesterday => '昨日';

  @override
  String dayDate(int day, String month) {
    return '$month$day日';
  }

  @override
  String dayDateYear(int day, String month, int year) {
    return '$year年$month$day日';
  }

  @override
  String get timelineNew => '新しいメッセージ';

  @override
  String get timelineToBottom => '最新のメッセージへ';

  @override
  String channelWelcome(String name) {
    return '#$name へようこそ';
  }

  @override
  String get channelWelcomeText => 'ここがチャンネルの始まりです。';

  @override
  String composerHintTo(String name) {
    return '$name さんにメッセージ';
  }

  @override
  String composerHintChannel(String name) {
    return '#$name にメッセージ';
  }

  @override
  String get composerStickers => 'スタンプ';

  @override
  String get msgReact => 'リアクション';

  @override
  String get msgReactMore => '他のリアクション';

  @override
  String get chatMore => 'その他';

  @override
  String get roomInfo => 'グループについて';

  @override
  String get personInfo => 'プロフィール';

  @override
  String get channelsText => 'テキストチャンネル';

  @override
  String get channelsVoice => 'ボイスチャンネル';

  @override
  String get spacesBack => 'すべてのサーバー';

  @override
  String get userSettings => '設定';

  @override
  String get spaceMenu => 'サーバーメニュー';

  @override
  String logoutAsk(String address) {
    return 'この端末で $address からログアウトしますか？チャットは端末から消え、次回はパスワードが必要です。';
  }

  @override
  String get settingsLogout => 'ログアウト';

  @override
  String accountsLogoutConfirm(String address) {
    return 'この端末で $address からログアウトしますか？チャットはサーバーに残り、パスワードが必要になります。';
  }

  @override
  String get authTagline => '友だちのためのメッセンジャー';

  @override
  String get authLoginSubmit => 'ログイン';

  @override
  String get contactsSearchLabel => '人を探す';

  @override
  String get callSoundOff => '共有の音を消す';

  @override
  String get callSoundOn => '音を出す';

  @override
  String get callFullscreen => '全画面';

  @override
  String get callFullscreenExit => '全画面を終了';

  @override
  String get callNobody => '今は誰もいません';

  @override
  String get callJoinAction => '参加';

  @override
  String get voiceConnected => '音声接続中';

  @override
  String get voiceElsewhere => '別の端末で通話中です';

  @override
  String get voiceMoveHere => 'この端末で参加';

  @override
  String voiceIn(String name) {
    return '通話：$name';
  }

  @override
  String get voiceChatShow => 'ボイスチャンネルのチャット';

  @override
  String get voiceChatHide => 'チャットを隠す';

  @override
  String get callExpand => '通話を広げる';

  @override
  String get callCollapse => 'メッセージを下に表示';

  @override
  String get callChatShow => 'チャットを表示';

  @override
  String membersOnline(int count) {
    return 'オンライン — $count';
  }

  @override
  String membersOffline(int count) {
    return 'オフライン — $count';
  }

  @override
  String get membersExpand => '名前の一覧を表示';

  @override
  String get membersCollapse => 'アイコンだけにする';

  @override
  String membersCountOnline(String members, int online) {
    return '$members、$online 人オンライン';
  }

  @override
  String callYouNamed(String name) {
    return '$name（自分）';
  }

  @override
  String get avatarBadFile => '画像を開けませんでした';

  @override
  String get avatarCrop => '切り抜き';

  @override
  String get avatarPreview => '仕上がり：';

  @override
  String get avatarCropHint => 'マウスで画像を動かし、ホイールかスライダーで拡大できます。';

  @override
  String get avatarDone => '完了';

  @override
  String get avatarPick => '画像をアップロード';

  @override
  String get avatarChange => '画像を変更';

  @override
  String get avatarRemove => '削除';

  @override
  String get profilePhotoSet => '写真をアップロード';

  @override
  String get profilePhotoChange => '写真を変更';

  @override
  String get msgRoomAvatar => '新しい画像';

  @override
  String roomAvatarBy(String who) {
    return '$who さんが画像を変更しました';
  }

  @override
  String get groupEdit => 'グループを編集';

  @override
  String get roomPeek => '既読を付けずに読む';

  @override
  String get peekChip => '既読なし';

  @override
  String get peekHint => '読んだことは相手に伝わりません。押すと既読になります';

  @override
  String get msgPin => 'ピン留め';

  @override
  String get msgUnpin => 'ピン留めを解除';

  @override
  String get msgPinned => 'ピン留め';

  @override
  String get pinDone => 'メッセージをピン留めしました';

  @override
  String get pinRemoved => 'ピン留めを解除しました';

  @override
  String get pinLimit => 'ここでピン留めできるのは管理者だけで、50 件までです';

  @override
  String get pinTitle => 'ピン留めメッセージ';

  @override
  String pinTitleOf(int n, int count) {
    return 'ピン留め $n / $count';
  }

  @override
  String get pinsAll => 'すべてのピン留め';

  @override
  String get pinsTitle => 'ピン留めメッセージ';

  @override
  String get pinsEmpty => 'ピン留めメッセージはありません。';

  @override
  String get jumpNotFound => 'メッセージが見つかりません';

  @override
  String get accentTitle => 'アクセントカラー';

  @override
  String get accentDefault => '標準';

  @override
  String get accentCustom => '好きな色';

  @override
  String get backdropTitle => 'チャットの背景';

  @override
  String get callBackdropTitle => '通話の背景';

  @override
  String get backdropGradient => 'グラデーション';

  @override
  String get backdropPlain => '単色';

  @override
  String get backdropDots => 'ドット';

  @override
  String get backdropWaves => 'ストライプ';

  @override
  String get backdropImage => '画像';

  @override
  String get backdropPickOther => '別の画像を選ぶ';

  @override
  String get backdropColor => '背景の色';

  @override
  String get backdropLikeTheme => 'テーマと同じ';

  @override
  String get backdropDotsColor => 'ドットの色';

  @override
  String get backdropWavesColor => 'ストライプの色';

  @override
  String get backdropMarkStrength => '見えやすさ';

  @override
  String get gradAccent => 'アクセントに合わせる';

  @override
  String get gradSunset => '夕焼け';

  @override
  String get gradSea => '海';

  @override
  String get gradFire => '炎';

  @override
  String get gradNeon => 'ネオン';

  @override
  String get gradSummer => '夏';

  @override
  String get gradGraphite => 'グラファイト';

  @override
  String get gradPeach => 'ピーチ';

  @override
  String get gradFirst => '色 1';

  @override
  String get gradSecond => '色 2';

  @override
  String get gradStrength => 'グラデーションの強さ';

  @override
  String get fontTitle => 'フォント';

  @override
  String get fontSystem => 'システム';

  @override
  String get bubbleRadiusTitle => '吹き出しの角の丸み';

  @override
  String get compactTitle => 'コンパクトなチャット一覧';

  @override
  String get compactHint => '画面により多くのチャットが収まります';

  @override
  String get appearanceHint => 'チャット一覧の端をドラッグすると幅が変わります。外観はこの端末に保存されます。';

  @override
  String get appearanceReset => '外観をリセット';

  @override
  String pixels(int n) {
    return '$n px';
  }

  @override
  String percent(int n) {
    return '$n%';
  }

  @override
  String get secretAttach => 'ファイルを添付';

  @override
  String get settingMicrophone => 'マイク';

  @override
  String get settingSpeaker => '音声の出力先';

  @override
  String get settingCamera => 'カメラ';

  @override
  String get deviceDefault => '標準';

  @override
  String get deviceMissing => '選んだ機器が外れています';

  @override
  String get stickersHint =>
      'PNG、WebP、GIF の画像。自分のセットは編集できます。他の人のセットは、チャットのスタンプを押すと追加できます。';

  @override
  String get sharedMedia => 'メディア';

  @override
  String get sharedFiles => 'ファイル';

  @override
  String get sharedAudio => '音声';

  @override
  String get sharedLinks => 'リンク';

  @override
  String get sharedEmpty => 'まだ何もありません';

  @override
  String get sharedMore => 'さらに前を探す';

  @override
  String get callSoundOnly => '音声のみ';

  @override
  String get spaceInviteWho => '招待する人';

  @override
  String get settingCallVolume => '通話の音量';

  @override
  String get settingMicGain => 'マイクの増幅';

  @override
  String decibels(String value) {
    return '$value dB';
  }

  @override
  String get micTestTitle => 'マイクの音量';

  @override
  String get micListen => '自分の声を聞く';

  @override
  String get micListenStop => '停止';

  @override
  String get screenModeTitle => '共有するもの';

  @override
  String get screenModeBoth => '映像と音声';

  @override
  String get screenModeVideo => '映像のみ';

  @override
  String get screenModeSound => '音声のみ';

  @override
  String get screenSoundScreen => '音声：通話以外の、コンピューターで鳴っているすべての音。';

  @override
  String get screenSoundWindow => '音声：このプログラムのみ。';

  @override
  String get screenVideoOnlyNote => '視聴者にコンピューターの音は聞こえません。';

  @override
  String get callScreenChoose => '画面またはウィンドウを選んでください';

  @override
  String get screenQualityTitle => '重視するもの';

  @override
  String get screenQualitySharp => '鮮明さ';

  @override
  String get screenQualitySmooth => 'なめらかさ';

  @override
  String get screenQualityEconomy => '節約';

  @override
  String get screenQualitySharpNote => '文章、コード、ブラウザー、お絵描き向け。最大1440p、30 fps。';

  @override
  String get screenQualitySmoothNote => 'ゲームと動画向け。1080p、60 fps。';

  @override
  String get screenQualityEconomyNote => '自分や友だちの回線が遅いとき向け。720p、30 fps。';

  @override
  String get settingOwnPreview => '自分の配信を自分に表示';

  @override
  String get settingOwnPreviewDescription => '視聴者には常に見えます。オフにするとパソコンの負担が減ります。';

  @override
  String get ownPreviewHide => '自分のプレビューを隠す';

  @override
  String get ownPreviewHidden => 'プレビューは非表示です';

  @override
  String get ownPreviewHiddenNote => '視聴者には通常どおり配信が見えます';

  @override
  String get ownPreviewShow => '表示';

  @override
  String get settingCardDecoding => '配信をグラフィックボードでデコード';

  @override
  String get settingCardDecodingDescription =>
      'プロセッサの負荷が減ります。配信の映像が乱れる場合はオフにしてください。';

  @override
  String get screenCodecTitle => 'コーデック';

  @override
  String screenCodecMissing(String name) {
    return '$name（未対応）';
  }

  @override
  String get screenCodecAuto => '自動';

  @override
  String get screenCodecAutoNote => '対応していればグラフィックボードで処理、非対応ならVP9。';

  @override
  String get screenCodecVp9Note => '同じ通信量で鮮明ですが、CPUに負担がかかります。';

  @override
  String get screenCodecAv1Note =>
      'さらに鮮明ですが、直接接続の相手だけに届き、ほかの人にはH.264またはVP9で届きます。グラフィックボードがAV1に対応していないと、CPUに大きな負担がかかります。';

  @override
  String get screenCodecH264Note => '対応していればグラフィックボードで処理。映像は少しやわらかめ。';

  @override
  String get screenCodecVp8Note => '互換性は最高ですが、鮮明さは最も低めです。';

  @override
  String get screenVideoPause => '映像をオフ';

  @override
  String get screenVideoResume => '映像をオン';

  @override
  String get screenSoundPause => '音声をオフ';

  @override
  String get screenSoundResume => '音声をオン';

  @override
  String get screenOptions => '共有の操作';

  @override
  String get screenChange => 'ウィンドウと設定を変更';

  @override
  String get screenChangeTitle => '配信を変更';

  @override
  String get screenChangeApply => '適用';

  @override
  String get screenSoundOnlyOf => '音声のみ共有中';

  @override
  String get screenSoundOnlyMine => '音声のみ共有しています';

  @override
  String get streamSlowMine => 'この共有には回線速度が足りません';

  @override
  String get streamSlowSharer => '共有している人との接続が良くありません';

  @override
  String get streamSlowComputer => '共有している人のパソコンが追いついていません';

  @override
  String get streamSlowMyComputer => 'パソコンの処理が追いついていません';

  @override
  String get streamSlowViewer => '画質を下げています：視聴者の回線が遅いため';

  @override
  String get streamSlowServer => '通話サーバーは他の配信と共有されています';

  @override
  String get settingDirectStreams => '直接配信';

  @override
  String get settingDirectStreamsDescription =>
      '個人通話と5人までのグループでは、配信はサーバーを通らず相手に直接届きます。参加者は互いのIPアドレスを見ることができます。';

  @override
  String get settingDirectStreamsBig => 'サーバーや大きなグループでも直接配信';

  @override
  String get settingDirectStreamsBigDescription =>
      '知らない人にもIPアドレスが知られます。視聴者が増えるほど配信者の上り回線を使います。';

  @override
  String get directTitle => '経路';

  @override
  String get directWay => '直接';

  @override
  String get directServer => 'サーバー経由';

  @override
  String get directWayNote => 'サーバーを通らず、4人まで。';

  @override
  String get directServerNote => 'IPアドレスは隠れます。';

  @override
  String get directShareTitle => '直接配信しますか？';

  @override
  String directShareText(int speed) {
    return '視聴者とあなたは互いのIPアドレスを知ることになります。視聴者1人につき上り回線を最大$speed Mbit/s使います。';
  }

  @override
  String get directWatchTitle => '直接視聴しますか？';

  @override
  String directWatchText(String name) {
    return '$nameさんはサーバーを通さず直接配信しています。互いのIPアドレスを知ることになります。';
  }

  @override
  String get screenVideoOffByMe => 'この共有の映像をオフにしています';

  @override
  String get screenListen => '共有の音を聞く';

  @override
  String get screenUnlisten => '共有の音を聞くのをやめる';

  @override
  String get screenVolume => '共有の音量';

  @override
  String screenVolumeOf(String name) {
    return '共有：$name';
  }

  @override
  String get callConfirm => '通話しますか？';

  @override
  String get callConfirmGroup => 'グループ通話を始めますか？';

  @override
  String get callConfirmYes => '通話する';

  @override
  String get cameraTitle => 'カメラ';

  @override
  String get cameraQualityTitle => '画質';

  @override
  String get cameraQuality480 => '480p：遅い回線向け';

  @override
  String get cameraQuality720 => '720p：普通';

  @override
  String get cameraQuality1080 => '1080p：鮮明';

  @override
  String get cameraMirror => '自分の映像を左右反転';

  @override
  String get cameraMirrorNote => '相手には反転せずに表示されます。';

  @override
  String get cameraTurnOn => 'カメラをオン';

  @override
  String get cameraFailed => 'カメラを開けませんでした。別のプログラムが使っているかもしれません。';

  @override
  String get cameraOpening => 'カメラを開いています…';

  @override
  String get cameraOptions => 'カメラの設定';

  @override
  String get cameraPreviewAndOn => 'プレビューしてオン…';

  @override
  String get micOptions => 'マイクの設定';

  @override
  String get micAllSettings => 'マイクの全設定…';

  @override
  String get drawMove => '選択: どの描画も移動・変更・削除';

  @override
  String get drawLaser => 'ポインター：すぐに消える光の跡';

  @override
  String get drawCurve => '曲線：線を引き、マウスで曲げてクリック';

  @override
  String get drawPoly => '折れ線：点を順にクリック。右ボタン、Esc、ダブルクリックで終了';

  @override
  String get drawText => '文字：クリックして入力し、Enter を押す';

  @override
  String get drawTextHint => '文字…';

  @override
  String get drawCurveHint => 'マウスで曲げてクリック';

  @override
  String get drawImage => 'コンピューターの画像';

  @override
  String get drawImageHint => 'ドラッグして画像の場所を決めるか、そのままクリック。Esc でキャンセル';

  @override
  String get drawImageFailed => '画像を開けませんでした';

  @override
  String get drawImageNoClipboard => 'クリップボードに画像がありません';

  @override
  String get drawLock => 'ロック：誤って動かしたり消したりできなくなります';

  @override
  String get drawUnlock => 'ロックを解除';

  @override
  String get drawResize => 'ドラッグしてサイズを変更';

  @override
  String get drawWidth => '太さ';

  @override
  String get drawAlpha => '不透明度';

  @override
  String get drawTail => '跡';

  @override
  String drawTailSeconds(String value) {
    return '$value 秒';
  }

  @override
  String get drawColor => '色';

  @override
  String get drawColorCustom => '好きな色';

  @override
  String get drawTextEdit => '文字を編集';

  @override
  String get drawFontSans => '標準';

  @override
  String get drawFontRound => '丸文字';

  @override
  String get drawFontSerif => '明朝';

  @override
  String get drawFontMono => '等幅';

  @override
  String get drawFontHand => '手書き';

  @override
  String get drawFontPoster => 'ポスター';

  @override
  String get drawTextBold => '太字';

  @override
  String get drawTextSize => '大きさ';

  @override
  String get drawPlateNone => '背景なし';

  @override
  String get drawPlateDark => '暗い背景';

  @override
  String get drawPlateLight => '明るい背景';

  @override
  String get drawPlateColor => '文字色の背景';

  @override
  String get drawBackground => 'ホワイトボードの色と模様';

  @override
  String get drawPattern => '模様';

  @override
  String get drawPatternNone => '模様なし';

  @override
  String get drawPatternDots => 'ドット';

  @override
  String get drawPatternGrid => '方眼';

  @override
  String get drawPatternLines => '罫線';

  @override
  String get drawLook => '色と太さ';

  @override
  String get drawImagePaste => 'クリップボードの画像';

  @override
  String get drawSave => '絵を保存';

  @override
  String get drawFade => '自動的に消える';

  @override
  String get drawMoveHandle => '移動';

  @override
  String get drawSaveSnapshot => '描画を含むスナップショット';

  @override
  String get drawSaveBoard => '背景付きのボード';

  @override
  String get drawSaveOnly => '描画のみ';

  @override
  String drawSaveToChat(String what) {
    return '$what：通話チャットへ';
  }

  @override
  String drawSaveToFile(String what) {
    return '$what：ファイルへ';
  }

  @override
  String drawSaved(String path) {
    return '絵を保存しました：$path';
  }

  @override
  String get drawSentToChat => '絵をチャットに送りました';

  @override
  String get drawNothingToUndo => '取り消せる操作はもうありません';

  @override
  String get drawCleared => '消したものを元に戻しました';

  @override
  String get drawPerm => '自分の画面に描ける人';

  @override
  String get drawPermAll => '全員';

  @override
  String get drawPermNone => '誰も描けない';

  @override
  String get drawPermSome => '選んだ人のみ';

  @override
  String get drawForbidden => '共有している人が、あなたの描画をオフにしています';

  @override
  String get callRecordCall => '通話を録画してチャットに送る';

  @override
  String get callRecordCallAsk => '通話を録画する（全員に同意を求めます）';

  @override
  String get callRecordCallStop => '通話の録画を停止';

  @override
  String callRecordStream(String name) {
    return '共有を録画：$name';
  }

  @override
  String get callRecordMine => '自分の画面を録画';

  @override
  String get callRecordStreamStop => '共有の録画を停止';

  @override
  String get callRecordNoStreams => '今は誰も画面を共有していません';

  @override
  String get callRecordingStream => '共有を録画中';

  @override
  String callRecordingStreamBy(String names) {
    return '共有を録画している人：$names';
  }

  @override
  String get callRecordSent => '通話の録画をチャットに送りました';

  @override
  String get windowMinimize => '最小化';

  @override
  String get windowMaximize => '最大化';

  @override
  String get settingMicCompress => 'コンプレッサー';

  @override
  String get settingMicCompressDescription => '小さい音を大きく、大きい音を小さくして、声を均一にします。';

  @override
  String get settingMicLimiter => 'リミッター';

  @override
  String get settingMicLimiterDescription => '叫び声や机をたたく音で相手の耳を痛めません。';

  @override
  String get settingCallSounds => '通話の効果音';

  @override
  String get settingCallSoundsDescription => '誰かの入退室、マイクのオンとオフで音が鳴ります。';

  @override
  String get settingNotifyMode => '通知するもの';

  @override
  String get notifyAll => 'すべてのメッセージ';

  @override
  String get notifyPersonal => 'ダイレクトメッセージのみ';

  @override
  String get notifyOff => '通知しない';

  @override
  String get settingMessageSound => 'メッセージの音';

  @override
  String get settingMessageSoundDescription => '新しいメッセージが届くと、やわらかい音が鳴ります。';

  @override
  String get settingNoticeCards => 'アプリ内のメッセージカード';

  @override
  String get settingNoticeCardsDescription => '別のチャットのメッセージが右上にカードで表示されます。';

  @override
  String get penPanel => '画面への描画';

  @override
  String get penStart => '画面に描く（Ctrl+Shift+D）';

  @override
  String get penStop => '画面に描くのをやめる';

  @override
  String get penDone => '完了';

  @override
  String get callControlPanel => '画面の操作';

  @override
  String get controlMouse => 'マウス';

  @override
  String get controlKeyboard => 'キーボード';

  @override
  String get controlSystem => 'システムのウィンドウ';

  @override
  String get controlSystemNote =>
      'コマンドプロンプト、PowerShell、レジストリエディター、タスクマネージャー、Winキーの組み合わせは閉じたままです。別に許可できます。';

  @override
  String controlSystemAsk(String name, String what) {
    return '$nameが許可を求めています: $what';
  }

  @override
  String get controlSystemWarning =>
      'システムのウィンドウからは、パソコンの何でも変更・削除できます。相手を信頼し、何をしているか見える場合だけ許可してください。';

  @override
  String get controlSystemOne => 'このウィンドウだけ';

  @override
  String get controlSystemAll => '操作が終わるまですべて';

  @override
  String get controlSystemIsClosed => 'システムのウィンドウは閉じています。';

  @override
  String get controlSystemIsOpen => 'システムのウィンドウは操作が終わるまで使えます。';

  @override
  String controlSystemOneOpen(String what) {
    return '使えるウィンドウは1つ: $what';
  }

  @override
  String controlClosed(String what) {
    return '操作できません: $what';
  }

  @override
  String get controlClosedAsk => '許可を求める';

  @override
  String get controlClosedWaiting => '返事を待っています…';

  @override
  String controlClosedRefused(String what) {
    return '許可されませんでした: $what';
  }

  @override
  String get systemCommandLine => 'コマンドプロンプト';

  @override
  String get systemPowerShell => 'PowerShell';

  @override
  String get systemTerminal => 'ターミナル';

  @override
  String get systemRegistry => 'レジストリエディター';

  @override
  String get systemTaskManager => 'タスクマネージャー';

  @override
  String get systemManagement => 'コンピューターの管理';

  @override
  String get systemRun => 'ファイル名を指定して実行';

  @override
  String get systemWinKey => 'Winキーの組み合わせ';

  @override
  String get controlEmergency => '緊急停止：Esc を2回、または Ctrl+Alt+Esc';

  @override
  String get settingsSectionConnection => '接続';

  @override
  String get qualityExcellent => 'とても良い';

  @override
  String get qualityGood => '良い';

  @override
  String get qualityPoor => '悪い';

  @override
  String get qualityLost => '接続が切れました';

  @override
  String get qualityUnknown => 'まだ不明';

  @override
  String get statVoice => '音声';

  @override
  String get statNoCall => '通話中ではありません。ボイスチャンネルに参加すると、遅延と損失がここに表示されます。';

  @override
  String get statPing => '遅延';

  @override
  String get statQuality => '接続の品質';

  @override
  String get statLoss => '損失';

  @override
  String get statJitter => 'ゆらぎ';

  @override
  String get statCodec => 'コーデック';

  @override
  String get statTraffic => '送信 / 受信';

  @override
  String get statVideoOut => '自分の映像';

  @override
  String get statVideoIn => '受信中の映像';

  @override
  String get statChat => 'チャット';

  @override
  String get statState => '状態';

  @override
  String get statConnected => '接続済み';

  @override
  String get statReconnecting => '再接続中…';

  @override
  String get statServer => 'サーバーのアドレス';

  @override
  String get statServerSection => 'サーバー（管理者だけに表示）';

  @override
  String get statLoading => 'サーバーに問い合わせ中…';

  @override
  String get statUptime => '稼働時間';

  @override
  String get statCpu => 'CPU の負荷';

  @override
  String get statMemory => 'メモリ';

  @override
  String get statMemoryApp => 'メッセンジャーの使用量';

  @override
  String get statDisk => 'ディスクの空き';

  @override
  String get statFiles => 'チャットのファイル';

  @override
  String get statOnline => 'オンライン / 通話中';

  @override
  String get statUsers => 'ユーザー / メッセージ';

  @override
  String get statOpen => '接続の統計';

  @override
  String statMs(int ms) {
    return '$ms ミリ秒';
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
    return '$a / $b';
  }

  @override
  String statUptimeValue(int d, int h, int m) {
    return '$d日 $h時間 $m分';
  }

  @override
  String get codeTitle => '暗号化コード';

  @override
  String get codeHintCall => 'この絵文字を他の人と声で照合してください。全員同じなら、通話を聞いているのは参加者だけです。';

  @override
  String get codeHintSecret => 'この絵文字を別の手段で相手と照合してください。同じなら、チャットを読めるのは2人だけです。';

  @override
  String get windowOpenMini => 'すべてのプログラムの上に小さなウィンドウ';

  @override
  String get callMutedByAdmin => '管理者によってミュートされています';

  @override
  String get callMuteForAll => '全員に対してミュート';

  @override
  String get callUnmuteForAll => 'ミュートを解除';

  @override
  String get leaveCallTitle => '通話中です';

  @override
  String get leaveCallText => 'アカウントを切り替えると通話が終わります。';

  @override
  String get leaveCallStay => 'とどまる';

  @override
  String get leaveCallGo => '通話を抜けて切り替える';

  @override
  String floatingSoundOnly(String name) {
    return '$name：音声のみ';
  }

  @override
  String get floatingShow => '映像を表示';

  @override
  String get floatingHide => '映像を隠して音声のみ';

  @override
  String get floatingOpen => '通話を開く';

  @override
  String get callLogTitle => '通話';

  @override
  String get callLogNoAnswer => '応答なし';

  @override
  String get callLogMissed => '不在着信';

  @override
  String get callLogOutgoing => '発信';

  @override
  String get callLogIncoming => '着信';

  @override
  String get callLogWithoutMe => '参加しなかった通話';

  @override
  String get callLogAgain => 'かけ直す';

  @override
  String durationHours(int h, int m) {
    return '$h時間 $m分';
  }

  @override
  String durationMinutes(int m, int s) {
    return '$m分 $s秒';
  }

  @override
  String durationSeconds(int s) {
    return '$s秒';
  }

  @override
  String get spellNone => '候補なし';

  @override
  String get spellLearn => '辞書に追加';

  @override
  String get fieldCut => '切り取り';

  @override
  String get fieldPaste => '貼り付け';

  @override
  String get fieldSelectAll => 'すべて選択';

  @override
  String get sendSpoiler => 'ネタバレとして送信';

  @override
  String get ttlCustom => '時間を指定…';

  @override
  String get ttlTitle => '消えるメッセージ';

  @override
  String get ttlHours => '時間';

  @override
  String get ttlMinutes => '分';

  @override
  String get ttlSeconds => '秒';

  @override
  String ttlHint(String ttl) {
    return '開いてから $ttl で消えます';
  }

  @override
  String get ttlRange => '1 秒から 23:59:59 まで';

  @override
  String get ttlDone => '完了';

  @override
  String get scheduledSendNow => '今すぐ送信';

  @override
  String scheduledMore(int count) {
    return '残り $count 件';
  }

  @override
  String get dropHint => 'ファイルを離すと送信できます';

  @override
  String get attachSpoiler => 'ネタバレとして隠す';

  @override
  String get attachSpoilerHint => '画像や動画は押すまでぼやけて表示されます';

  @override
  String get attachDisappearing => '消えるメッセージ';

  @override
  String get attachDisappearingHint => '相手が押して開くとカウントダウンが始まります';

  @override
  String get imageCopied => '画像をコピーしました';

  @override
  String get imageCopyFailed => '画像をコピーできませんでした';

  @override
  String get imageCopy => '画像をコピー';

  @override
  String get fileSaveAs => 'ダウンロードに保存';

  @override
  String get spoilerHint => 'ネタバレ';

  @override
  String get videoSound => '音声';

  @override
  String get videoExpand => '全画面';

  @override
  String get stickerMake => 'スタンプを作る';

  @override
  String get stickerCopy => 'スタンプを自分のセットにコピー';

  @override
  String get msgReaders => '既読の人';

  @override
  String msgReadAt(String when) {
    return '$whenに既読';
  }

  @override
  String get msgNotRead => 'まだ読まれていません';

  @override
  String get msgReactions => 'リアクション';

  @override
  String whenToday(String time) {
    return '今日 $time';
  }

  @override
  String get readersNone => 'まだ誰も読んでいません';

  @override
  String msgOpenHidden(String ttl) {
    return '押して開く · $ttl で消えます';
  }

  @override
  String get msgForwardedHidden => '転送されたメッセージ';

  @override
  String get draftLabel => '下書き：';

  @override
  String get msgForwardSearch => 'チャットを検索';

  @override
  String get msgForwardHide => '送信者を隠す';

  @override
  String msgForwardSend(int count) {
    return '$count 件に転送';
  }

  @override
  String get stickerToPack => 'セット';

  @override
  String get stickerEmoji => '絵文字';

  @override
  String get stickerMakeTitle => '新しいスタンプ';

  @override
  String get stickerPickFirst => '画像を選んでください';

  @override
  String get stickerBadImage => '画像を読み取れません';

  @override
  String get stickerPickImage => '画像を選ぶ';

  @override
  String get stickerOutline => '白いふちどり';

  @override
  String get stickerOutlineHint => '背景が透明な画像に最適です';

  @override
  String get stickerNamePack => '新しいセットに名前を付けてください';

  @override
  String get stickerTelegram => 'Telegram のセット';

  @override
  String get stickerTelegramTitle => 'Telegram のスタンプ';

  @override
  String get stickerTelegramHint =>
      'セットへのリンクを貼り付けてください。動くものも含め、すべてのスタンプがあなたのセットになります。';

  @override
  String get stickerTelegramLink => 'セットへのリンク';

  @override
  String get stickerTelegramImport => '取り込む';

  @override
  String get stickerRecent => '最近使ったもの';

  @override
  String get stickerRecentRemove => '最近使ったものから外す';

  @override
  String get stickerFavorites => 'お気に入り';

  @override
  String get stickerFavoriteAdd => 'お気に入りに追加';

  @override
  String get stickerFavoriteRemove => 'お気に入りから外す';

  @override
  String get stickerFavoritesEmpty => 'スタンプのメニューからお気に入りに追加すると、ここに表示されます。';

  @override
  String stickerFavoritesFull(int max) {
    return 'お気に入りは $max 個までです。追加するには不要なものを外してください。';
  }

  @override
  String get stickerTelegramUpdate => 'Telegram から更新';

  @override
  String get stickerTelegramUpdated => 'セットを更新しました';

  @override
  String get stickerTelegramSame => 'Telegram のセットに変更はありません';

  @override
  String get stickerAdd => 'スタンプを追加';

  @override
  String get statusBusyFeminine => '取り込み中';

  @override
  String contactRequestTitle(String name) {
    return '連絡先リクエスト：$name';
  }

  @override
  String get contactRequestNote => 'リクエストに添えるメッセージ';

  @override
  String get contactRequestNoteHint => '例：こんにちは、職場のアンナです';

  @override
  String contactRequestNoteLimit(int max) {
    return '任意、$max 文字まで';
  }

  @override
  String get contactRequestSend => 'リクエストを送信';

  @override
  String get contactAdded => '連絡先に追加しました';

  @override
  String get contactWants => 'あなたを連絡先に追加したいそうです';

  @override
  String contactsBlockAsk(String name) {
    return '$name さんはあなたにメッセージも通話もできなくなります。ブロックは連絡先で解除できます。';
  }

  @override
  String get friendInviteTitle => '連絡先への招待';

  @override
  String friendInviteAsk(String address) {
    return '$address を連絡先に追加しますか？';
  }

  @override
  String get memberMakeAdmin => '管理者にする';

  @override
  String get memberRemoveAdmin => '管理者から外す';

  @override
  String get memberAllowInvite => '招待を許可';

  @override
  String get memberDenyInvite => '招待を禁止';

  @override
  String get memberAllowChannels => 'チャンネル作成を許可';

  @override
  String get memberDenyChannels => 'チャンネル作成を禁止';

  @override
  String get memberKickSpace => 'サーバーから外す';

  @override
  String get memberKickGroup => 'グループから外す';

  @override
  String get memberKickTitle => 'メンバーを外す';

  @override
  String memberKickAsk(String name, String room) {
    return '$name さんを「$room」から外しますか？';
  }

  @override
  String get memberKick => '外す';

  @override
  String get roleInviter => '招待できる';

  @override
  String get roleChannelMaker => 'チャンネルを作成できる';

  @override
  String get deletePasswordNeeded => 'アカウントのパスワードを入力してください';

  @override
  String get deletePasswordWrong => 'パスワードが違います';

  @override
  String get deletePassword => 'アカウントのパスワード';

  @override
  String get deleteForbidden => '削除できるのはオーナーだけです';

  @override
  String get deleteGroup => 'グループを削除';

  @override
  String get deleteSpace => 'サーバーを削除';

  @override
  String get deleteChannel => 'チャンネルを削除';

  @override
  String get deleteChat => 'チャットを削除';

  @override
  String get deleteAction => '削除';

  @override
  String deleteGroupAsk(String name) {
    return 'グループ「$name」とすべてのメッセージが全メンバーから消えます。この操作は取り消せません。';
  }

  @override
  String deleteSpaceAsk(String name) {
    return 'サーバー「$name」とそのすべてのチャンネル、メッセージが全メンバーから消えます。この操作は取り消せません。';
  }

  @override
  String deleteChannelAsk(String name) {
    return 'チャンネル「$name」とそのメッセージが全員から消えます。この操作は取り消せません。';
  }

  @override
  String deleteChatAsk(String name) {
    return '$name さんとのチャットを削除しますか？あなたのすべての端末から消えます。';
  }

  @override
  String deleteForBoth(String name) {
    return '$name さんの側でも削除';
  }

  @override
  String groupLeaveAsk(String name) {
    return 'グループ「$name」を退出しますか？戻るには、もう一度追加してもらう必要があります。';
  }

  @override
  String roomDeletedBy(String who, String title) {
    return '$who さんがチャット「$title」を削除しました';
  }

  @override
  String birthdayTodayHint(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '🎂 今日は $names さんの誕生日です！',
    );
    return '$_temp0';
  }

  @override
  String get proposeTitle => 'メンバーを提案';

  @override
  String get proposeText => 'このサーバーには招待できません。提案する人を選ぶと、オーナーか管理者が決めます。';

  @override
  String get proposeNobody => '連絡先の全員がすでにサーバーにいます';

  @override
  String get proposeAction => '提案';

  @override
  String get proposeDone => '提案済み';

  @override
  String get proposalsTitle => '提案されたメンバー';

  @override
  String proposalsCount(int count) {
    return '提案されたメンバー：$count';
  }

  @override
  String get proposalsNone => '提案はありません';

  @override
  String proposalBy(String name) {
    return '提案者：$name';
  }

  @override
  String spaceMenuProposals(int count) {
    return 'サーバーメニュー · 提案：$count';
  }

  @override
  String get channelAccess => 'チャンネルを見られる人';

  @override
  String channelAccessOf(String name) {
    return 'チャンネル「$name」を見られる人';
  }

  @override
  String get channelAccessHint => '管理者とチェックを付けた人だけにチャンネルが見えます';

  @override
  String get channelAccessNobody => 'サーバーにはまだ管理者しかいません。管理者にはすべて見えます';

  @override
  String get personCommonHidden => 'この人は共通のグループとサーバーを隠しています';

  @override
  String get privacyHideCommon => '共通のグループとサーバーを隠す';

  @override
  String get privacyHideCommonDescription => 'あなたのプロフィールで、共通のグループが相手に見えなくなります';

  @override
  String get profileRealName => '氏名';

  @override
  String get profileRealNameHint =>
      '検索で見つけてもらうために使われます。チャットでは、下で許可した場合だけ表示されます。';

  @override
  String get profileFirstName => '名';

  @override
  String get profileLastName => '姓';

  @override
  String get profileColor => '名前の色';

  @override
  String get profileColorHint => 'グループとサーバーで、あなたの名前がこの色になります';

  @override
  String get profileColorPick => '色を選ぶ';

  @override
  String get profileColorReset => '通常の色に戻す';

  @override
  String get profileGender => '性別';

  @override
  String get profileGenderHint => '自分だけに表示されます。言語によっては言葉の形を選ぶために使われます。';

  @override
  String get profileGenderNone => '未設定';

  @override
  String get profileGenderMale => '男性';

  @override
  String get profileGenderFemale => '女性';

  @override
  String trayUnread(String app, int count) {
    return '$app — 未読：$count';
  }

  @override
  String unreadCount(int count) {
    return '未読：$count';
  }

  @override
  String get fileReveal => 'フォルダーに表示';

  @override
  String p2pDone(String name) {
    return 'ファイル「$name」をダウンロードしました';
  }

  @override
  String get mutedTitle => '通知オフのチャット';

  @override
  String get mutedEmpty => 'すべてのチャットで通知がオンです。';

  @override
  String get mutedEnable => 'オンにする';

  @override
  String mutedChannel(String space, String channel) {
    return '$space — $channel';
  }

  @override
  String get storageDownloads => 'ダウンロード';

  @override
  String get storageDownloadsHint => 'ファイルと通話の録画はここに保存されます';

  @override
  String get storageDownloadsOpen => 'ダウンロードを開く';

  @override
  String get storageFull => 'サーバー上の空き容量がなくなりました。古いファイルを削除するまで新しいファイルは送れません。';

  @override
  String get storageAlmostFull =>
      'サーバー上の空き容量が残りわずかです。「自分のファイル」で不要なものを削除してください。';

  @override
  String get storagePlaceAll => 'すべての場所';

  @override
  String get storagePlaceOther => 'スタンプ、アイコンなど';

  @override
  String get storagePlaceGone => 'もう存在しないチャット';

  @override
  String storagePlaceSize(String name, String size) {
    return '$name — $size';
  }

  @override
  String get storageFilterAll => 'すべて';

  @override
  String get storageFilterMedia => 'メディア';

  @override
  String get storageFilterFiles => 'ファイル';

  @override
  String get storageOrderOldest => '古い順';

  @override
  String get storageNothing => 'この条件に合うものはありません。';

  @override
  String storageSelectAll(int count) {
    return 'すべて選択（$count）';
  }

  @override
  String get roomStorage => 'このチャットの自分のファイル';

  @override
  String get logTitle => 'アプリのログ';

  @override
  String get logHint => '起動、接続、通話、エラー。メッセージ本文は含まれず、アドレスは隠されます。報告と一緒にのみ送信されます。';

  @override
  String get logOpen => 'ログを表示';

  @override
  String storageAge(String age) {
    String _temp0 = intl.Intl.selectLogic(age, {
      'week': '1週間より前',
      'month': '1か月より前',
      'quarter': '3か月より前',
      'year': '1年より前',
      'other': '全期間',
    });
    return '$_temp0';
  }

  @override
  String get themeGroupSidebar => '左のチャット一覧';

  @override
  String get themeGroupPanel => '下のパネル：プロフィールと通話';

  @override
  String get themeGroupBubbles => '吹き出し';

  @override
  String get themeGroupComposer => 'メッセージ入力欄';

  @override
  String get themeGroupMembers => '右のメンバー';

  @override
  String get themeGroupMenu => 'メニュー';

  @override
  String get themeGroupWindow => 'ウィンドウと設定';

  @override
  String get themeGroupPalette => '共通パレット';

  @override
  String get themeGroupPaletteHint =>
      'これらの色は多くの場所を一度に変えます。1か所だけ変えたいときは、上のグループで探してください。';

  @override
  String get themeElSidebar => 'チャット一覧の背景';

  @override
  String get themeElSearch => '検索欄';

  @override
  String get themeElPanel => 'パネルの背景';

  @override
  String get themeElComposer => 'メッセージ入力欄の背景';

  @override
  String get themeElMembers => 'メンバーパネルの背景';

  @override
  String get themeElMenu => 'メニューの背景';

  @override
  String get themeElWindow => 'ウィンドウの背景';

  @override
  String get themeElRowHover => 'マウスを重ねたチャット';

  @override
  String get themeElRowActive => '選択中のチャット';

  @override
  String get themeEditorDone => '完了';

  @override
  String get themeEditorHint =>
      'このウィンドウは動かしたりたたんだりできます。隣のアプリはすぐに変わり、グループが色を付ける場所に枠が表示されます。';

  @override
  String get toolExpand => '広げる';

  @override
  String get toolCollapse => 'たたむ';

  @override
  String get toolCancel => '保存せずに閉じる';

  @override
  String get previewButton => 'ボタン';

  @override
  String get previewLink => 'リンク';

  @override
  String get previewChatSelected => '選択中のチャット';

  @override
  String get previewChatHover => 'マウスを重ねたチャット';

  @override
  String get previewChat => '通常のチャット';

  @override
  String get previewHello => 'こんにちは！';

  @override
  String get previewMyName => '自分の名前';

  @override
  String get previewName => 'アンナ';

  @override
  String get previewMessage => '通常のメッセージ';

  @override
  String get previewTheirs => '相手のメッセージ';

  @override
  String get previewTyped => '入力した文字';

  @override
  String get previewHint => '空の入力欄のヒント';

  @override
  String get previewSend => '送信';

  @override
  String get previewMenuItem => '返信';

  @override
  String get previewMenuHover => 'コピー';

  @override
  String get previewWindowTitle => 'ウィンドウのタイトル';

  @override
  String get previewWindowText => 'ウィンドウの文字';

  @override
  String get previewField => '入力欄';

  @override
  String get previewMineBubble => '自分のメッセージ';

  @override
  String get msgUnselect => '選択を外す';

  @override
  String get msgSelectCancel => '選択をやめる';

  @override
  String get penMouse => '通常のマウス、描画なし（Esc）';

  @override
  String get adminTitle => 'サーバー管理';

  @override
  String get adminOverview => '負荷';

  @override
  String get adminSettings => '設定';

  @override
  String get adminUsers => 'ユーザー';

  @override
  String get adminServers => 'サーバー';

  @override
  String get adminSettingsHint =>
      '保存するとサーバーが再起動し、数秒間接続が切れます。ドメイン、HTTPS、通話はインストーラーで変更します。';

  @override
  String get adminSave => '保存';

  @override
  String get adminSaved => '設定を保存しました';

  @override
  String adminRejected(String reason) {
    return 'サーバーが設定を拒否しました：$reason';
  }

  @override
  String get adminSecretSet => '設定済み。新しい値を入力すると置き換わります';

  @override
  String get adminUserSearch => '名前で検索';

  @override
  String get adminIsAdmin => '管理者';

  @override
  String get adminBlocked => 'ログイン停止中';

  @override
  String adminRegistered(String date) {
    return '$date から';
  }

  @override
  String get adminGiveRights => 'サーバー管理者にする';

  @override
  String get adminRemoveRights => '管理者から外す';

  @override
  String get adminBlock => 'ログインを停止';

  @override
  String get adminUnblock => 'ログインを再開';

  @override
  String adminBlockTitle(String name) {
    return '$name さんのログインを停止しますか？';
  }

  @override
  String get adminBlockText => 'この人はすべての端末でログアウトされ、再開するまでログインできません。チャットは残ります。';

  @override
  String get adminServersHint =>
      'サーバー同士は自動で知り合います。安定したサーバーには、アカウントの暗号化されたコピーを預けます。複数のサーバーをお持ちの場合は、それぞれで互いを信頼済みにしてください。';

  @override
  String get adminBackedUp => '予備コピーのある人';

  @override
  String get adminMirrorsHere => 'ここで預かっているコピー';

  @override
  String get adminServerDomain => '別のサーバーのドメイン';

  @override
  String get adminServerAdd => '紹介する';

  @override
  String adminServerAdded(String domain) {
    return 'サーバー $domain を追加しました';
  }

  @override
  String get adminServersEmpty => 'まだ知っているサーバーがありません';

  @override
  String get adminServerUp => 'オンライン';

  @override
  String adminServerDown(String time) {
    return '応答なし：$time';
  }

  @override
  String get adminServerOpen => '自由に登録可';

  @override
  String get adminServerMirrors => 'コピーを預かる';

  @override
  String get adminServerTelegram => 'スタンプを手伝う';

  @override
  String get adminServerTrusted => '信頼済み';

  @override
  String get adminServerTrust => '信頼する';

  @override
  String get adminServerUntrust => '信頼を解除';

  @override
  String get adminServerTrustNew => '自分のサーバーとして信頼する';

  @override
  String adminServerTrustDone(String domain) {
    return '$domain を信頼済みにしました。信頼は一方向なので、相手側でもこのサーバーを信頼済みにしてください。';
  }

  @override
  String adminServerUntrustDone(String domain) {
    return '$domain の信頼を解除しました';
  }

  @override
  String get backupServerSearching => '合うサーバーがまだなく、コピーは保管されていません';

  @override
  String get backupServerAuto => '自動で選ぶ';

  @override
  String get backupServerAutoOn => '予備サーバーは自動で選ばれます';

  @override
  String outageNoBackup(String since) {
    return 'サーバーが応答しません（$since）。このアカウントに予備サーバーはありません。履歴は見られ、新しいメッセージはサーバーが戻ると送信されます。';
  }

  @override
  String outageReady(String since, String server) {
    return 'サーバーが応答しません（$since）。予備サーバー $server で続けられます。';
  }

  @override
  String outageBackupSilent(String since, String server) {
    return 'サーバーが応答しません（$since）。予備サーバー $server も応答しません。ネットワークを確認してください。';
  }

  @override
  String get outageMove => '予備サーバーに移る';

  @override
  String get outageMoveTitle => '予備サーバーへの移転';

  @override
  String outageMoveHelp(String server) {
    return 'アカウントは $server で続きます。連絡先には新しいアドレスが自動で伝わり、以前のチャットはこの端末で読めます。現在のパスワードを入力してください。';
  }

  @override
  String get outageNoCopy => 'このサーバーにアカウントのコピーはありません';

  @override
  String get chatArchived => '以前のサーバーのチャットです。閲覧のみできます。';

  @override
  String get setName => 'サーバー名';

  @override
  String get setNameHelp => 'ユーザーに表示されます。';

  @override
  String get setRegistration => '新規登録';

  @override
  String get setRegistrationHelp => 'サーバーにアカウントを作れる人。';

  @override
  String get setInvite => 'サーバーコード';

  @override
  String get setInviteHelp => '最初のアカウントの登録に使います。ほかの人は1回限りの招待で登録します。';

  @override
  String get setFileMax => 'ファイルの最大サイズ（MB）';

  @override
  String get setFileMaxHelp => 'これより大きいファイルは、人から人へ直接送られます。';

  @override
  String get setFileQuota => '1人あたりの容量（MB）';

  @override
  String get setFileQuotaHelp => '1人がアップロードできるファイルの合計。0 は無制限です。';

  @override
  String get setDiskReserve => '確保する空き容量（MB）';

  @override
  String get setDiskReserveHelp =>
      '空きがこれより少なくなると新しいファイルは受け付けませんが、メッセージは引き続き使えます。0 は確保なしです。';

  @override
  String get setStun => 'STUN サーバー';

  @override
  String get setStunHelp =>
      'ファイルの直接転送を助けます。host:port をコンマで区切ります。空欄：ローカルネットワークのみ。';

  @override
  String get setAdmins => 'サーバー管理者';

  @override
  String get setAdminsHelp => '名前をコンマで区切ります。空欄：最初に登録したユーザー。';

  @override
  String get setTelegramToken => 'Telegram ボットのトークン';

  @override
  String get setTelegramTokenHelp =>
      'リンクからスタンプのセットを取り込めます。トークンは @BotFather で取得できます。';

  @override
  String get setTelegramProxy => 'Telegram 用プロキシ';

  @override
  String get setTelegramProxyHelp =>
      'サーバーから Telegram に接続できない場合：socks5h://host:port または http://host:port。';

  @override
  String get setTelegramShare => '他のサーバーのためのスタンプ';

  @override
  String get setTelegramShareHelp => 'Telegram に接続できないサーバーの代わりにセットをダウンロードします。';

  @override
  String get setSeeds => '最初に知っているサーバー';

  @override
  String get setSeedsHelp => 'これらを通して他のサーバーを知ります。ドメインをコンマで区切ります。';

  @override
  String get setFederation => '他のサーバーとの接続';

  @override
  String get setFederationHelp => 'オフにすると、このサーバー内だけでやり取りできます。';

  @override
  String get setFederationDeny => '禁止するサーバー';

  @override
  String get setFederationDenyHelp => 'ドメインをコンマで区切ります。';

  @override
  String get setFederationAllow => 'これらのサーバーのみ';

  @override
  String get setFederationAllowHelp =>
      '空欄でなければ、ここにあるサーバーとだけ接続します。ドメインをコンマで区切ります。';

  @override
  String get setTrusted => '信頼済みサーバー';

  @override
  String get setTrustedHelp =>
      'あなたの他のサーバーです。信頼済みサーバー間ではリクエスト数の制限がなく、バックアップの保存先として優先され、Telegramのスタンプも共有します。相手側にもこのサーバーを登録してください。ドメインをコンマで区切ります。';

  @override
  String get setFederationPeers => '知っているサーバーを公開';

  @override
  String get setFederationPeersHelp => '他のサーバーや新しい人がネットワークを見つけやすくなります。';

  @override
  String get setMirrors => '他のアカウントのコピーを預かる';

  @override
  String get setMirrorsHelp => 'このサーバーが他のサーバーの人の予備になります。コピーは暗号化されています。';

  @override
  String get setRelay => '家庭のコンピューター用の中継';

  @override
  String get setRelayHelp => '家庭の PC で動くサーバーをインターネットから使えるようにします。';

  @override
  String get setRelayDomain => '中継のドメイン';

  @override
  String get setRelayDomainHelp => '空欄：サーバーのドメイン。';

  @override
  String get setRelayMax => '中継を使うサーバーの数';

  @override
  String get setRelayMaxHelp => '同時に動かせる家庭のサーバーの数。';

  @override
  String get setDirectory => '公開サーバーの一覧';

  @override
  String get setDirectoryHelp => '自由に登録できるサーバーの署名付き一覧を公開します。';

  @override
  String get setReportsTo => '報告の受取人';

  @override
  String get setReportsToHelp =>
      'このサーバーの名前、または 名前@ドメイン のアドレス。ここの誰もがこの人に書くことができ、報告を読めるのはこの人だけです。空欄：報告はファイルへの保存のみ。';

  @override
  String get setCallMbit => '通話の帯域、Mbit/s';

  @override
  String get setCallMbitHelp => 'サーバーを通る配信はこれを分け合い、いっぱいになる前に画質を下げます。0：制限なし。';

  @override
  String get setExtensions => '拡張機能のカタログ';

  @override
  String get setExtensionsHelp => 'ここで拡張機能をみんなに公開できます。';

  @override
  String get languageTitle => '言語';

  @override
  String get languageSystem => 'システムに合わせる';

  @override
  String get languagePick => '言語を選んでください';

  @override
  String get serversImageHelper => '空欄なら公開版のサーバーを使います';

  @override
  String get languageName => '日本語';

  @override
  String get languageContinue => '続ける';

  @override
  String get decimalPoint => '.';

  @override
  String get monthsShort => '1月,2月,3月,4月,5月,6月,7月,8月,9月,10月,11月,12月';

  @override
  String dateShort(int day, int month, String dd, String mm, String name) {
    return '$month月$day日';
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
    return '$year年$month月$day日';
  }

  @override
  String quoted(String text) {
    return '「$text」';
  }

  @override
  String get inviteOnceText =>
      'リンク1つにつき1人だけ登録でき、登録するとすぐにあなたの連絡先に現れます。招待された人は他の人を招待できません。';

  @override
  String get inviteOnceAdminText =>
      'リンク1つにつき1人だけ登録でき、登録するとすぐにあなたの連絡先に現れます。招待した人も同じ方法で招待できますが、その人たちの招待客はできません。';

  @override
  String get inviteOnceCreate => '1回限りのリンクを作成';

  @override
  String get inviteOnceUnused => '未使用';

  @override
  String get inviteOnceDelete => 'リンクを取り消す';

  @override
  String get inviteOnceLimit => '未使用のリンクが多すぎます。不要なものを取り消してください';

  @override
  String get inviteContactText =>
      '友だちがすでにアカウントを持っている場合、リンクでお互いを追加できます。このサーバーに新しい人を招待できるのは、管理者と管理者が招待した人だけです。';

  @override
  String updateTitle(String version) {
    return 'バージョン $version があります';
  }

  @override
  String updateText(String version) {
    return '現在のバージョンは $version です。更新は1分もかからず、アプリは自動で再起動します。';
  }

  @override
  String get updateCall => '通話中です。更新すると通話が切れます。';

  @override
  String get updateLater => 'このバージョンを使う';

  @override
  String get updateNow => '更新';

  @override
  String updateDownloading(int percent) {
    return 'ダウンロード中：$percent%';
  }

  @override
  String updateBar(String version) {
    return '新しいバージョン $version があります';
  }

  @override
  String get updateCheck => '更新を確認';

  @override
  String get updateChecking => '更新を確認しています…';

  @override
  String get updateLatest => '最新バージョンです';

  @override
  String updateVersion(String version) {
    return 'バージョン $version';
  }

  @override
  String get updateFailed =>
      '更新できませんでした。もう一度試すか、サイトから新しいバージョンをダウンロードして上書き展開してください。';

  @override
  String get updateOpenPage => 'サイトを開く';

  @override
  String get pickTitle => '送信日時';

  @override
  String get pickTime => '時刻';

  @override
  String get pickTimeWrong => '例：18:30';

  @override
  String get settingHighPassSlope => 'カットの急さ';

  @override
  String hertz(String value) {
    return '$value Hz';
  }

  @override
  String milliseconds(String value) {
    return '$value ms';
  }

  @override
  String get settingMicEq => 'イコライザー';

  @override
  String get settingMicEqDescription => 'マイクが今拾っている周波数を表示し、不要なものを下げられます。';

  @override
  String get micEqSound => 'マイク';

  @override
  String get micEqResult => '相手に聞こえる音';

  @override
  String get micEqNoise => '常にある雑音';

  @override
  String get micEqHint =>
      'グラフを押すと点が追加されます。下に動かすとその周波数が小さく、上に動かすと大きくなります。点の上でホイールを回すと幅が変わり、ダブルクリックで消えます。';

  @override
  String get micEqWidth => '幅';

  @override
  String get micEqRemove => '点を消す';

  @override
  String get micEqClear => 'すべての点を消す';

  @override
  String get addressCopied => 'アドレスをコピーしました';

  @override
  String get profilePhoto => 'プロフィール写真';

  @override
  String get profileNickname => 'ニックネーム';

  @override
  String get profileNicknameEmoji => '絵文字を追加';

  @override
  String get profileShowRealName => '姓名を表示する';

  @override
  String get profileShowRealNameHint => 'チャット、グループ、検索で全員に見えます。';

  @override
  String get profileNameLook => '名前の表示形式';

  @override
  String get profileNamePreview => '相手に見える名前';

  @override
  String get settingsSectionHotkeys => 'ホットキー';

  @override
  String get hotkeysNote => '文字の入力中は、文字や数字だけのキーは働きません。';

  @override
  String get hotkeysShareNote =>
      'Ctrl や Alt との組み合わせと F1～F12 は、ほかのプログラムの上でも働きます。音声と配信は通話中、描画は画面の共有中、システムは常に使えます。';

  @override
  String get hotkeyNone => '未設定';

  @override
  String get hotkeyPress => 'キーを押してください…';

  @override
  String get hotkeyRemove => 'キーを外す';

  @override
  String get hotkeyHold => '押している間';

  @override
  String get hotkeyToggle => 'オン／オフ';

  @override
  String get hotkeysModeNote =>
      'キーは押している間だけ働くか、切り替えとして働きます。マイクのキーを押している間は逆になり、オフのマイクは離すまでオンになります。';

  @override
  String get stickerSend => '送信';

  @override
  String get peopleAdd => 'メンバーを追加';

  @override
  String get peopleAdded => '追加済み';

  @override
  String get peopleAllInside => '連絡先の全員がすでに参加しています';

  @override
  String get peopleNoContacts => '連絡先はまだありません';

  @override
  String get peopleFromContacts => '連絡先から';

  @override
  String get peopleByLink => 'リンクで招待';

  @override
  String get accountDeletedName => '削除されたアカウント';

  @override
  String get chatPeerDeleted => 'このアカウントは削除されました。チャットは閲覧のみです。';

  @override
  String get accountDelete => 'アカウントを削除';

  @override
  String get accountDeleteHint => 'すべてのデバイスで完全に削除されます。元に戻せません。';

  @override
  String accountDeleteText(String address) {
    return 'プロフィール、連絡先、設定、鍵、「保存済み」は消去され、$address という名前は二度と使えなくなります。\n\n相手側にはあなたとのチャットが残りますが、書き込みはできません。あなたのグループとサーバーは上位の管理者、いなければ最も古いメンバーに引き継がれ、他に誰もいないものは削除されます。';
  }

  @override
  String get accountDeleteErase => '自分のメッセージとファイルも全員から消去する';

  @override
  String get accountDeleteEraseHint =>
      'そうしない場合は「削除されたアカウント」として残ります。停止中のサーバーは再開後に処理します。相手がパソコンに保存したものは残ります。';

  @override
  String get accountDeleteOld => 'サーバーが古いため対応していません。先に更新してください。';

  @override
  String get callToGrid => '小さくして並べる';

  @override
  String get callSideBySide => '並べて表示';

  @override
  String get callStripHide => 'ほかを隠す';

  @override
  String get callStripShow => 'ほかを表示';

  @override
  String get spaceInviteTitle => 'サーバーへの招待';

  @override
  String get spaceInviteOpen => 'サーバーを開く';

  @override
  String get spaceInviteSent => '招待を送信しました';

  @override
  String proposalForward(String name) {
    return 'この人とは知り合いではないため、招待は $name に送信されました。転送してもらってください';
  }

  @override
  String get msgSelectText => 'テキストを選択';

  @override
  String get attachMedia => '写真または動画';

  @override
  String get attachFile => 'ファイル';

  @override
  String get callChannel => '通話中';

  @override
  String get voiceRecord => 'ボイスメッセージを録音';

  @override
  String get voiceNoMicrophone => 'マイクが使えません。接続されているか、アプリに使用が許可されているか確認してください。';

  @override
  String get voiceTextShow => '文字にする';

  @override
  String get voiceTextHide => '隠す';

  @override
  String get voiceTextReading => '文字にしています…';

  @override
  String get voiceTextNone => '（音声を認識できませんでした）';

  @override
  String speechDownloading(String done, String size) {
    return '音声認識をダウンロード中 $done / $size';
  }

  @override
  String get speechDownloadFailed =>
      '音声認識をダウンロードできませんでした。インターネットを確認してもう一度お試しください。';

  @override
  String get settingsSectionVoiceMessages => 'ボイスメッセージ';

  @override
  String get settingShowVoiceText => 'すぐに文字を表示';

  @override
  String get settingShowVoiceTextDescription => 'チャットを開くとボイスメッセージが文字になります。';

  @override
  String get speechTitle => '音声認識';

  @override
  String speechHere(String size) {
    return 'ダウンロード済み、$size。';
  }

  @override
  String speechLater(String size) {
    return '未ダウンロード。最初に文字にするときに自動で入ります、$size。';
  }

  @override
  String get speechNote =>
      '文字はこの端末で作られます。録音はどこにも送られず、相手にも分かりません。対応言語：ロシア語、ウクライナ語、英語。';

  @override
  String get videoNote => 'ビデオメッセージ';

  @override
  String get videoNoteRecord => 'ビデオメッセージを録画';

  @override
  String get videoNoteStart => '録画を開始';

  @override
  String get videoNoteStop => '停止';

  @override
  String get videoNoteAgain => '撮り直す';

  @override
  String videoNoteUpTo(String time) {
    return '最長 $time';
  }

  @override
  String get videoNoteIdle => 'まだ録画していません';

  @override
  String get videoNoteGoing => '録画中';

  @override
  String get videoNoteCheck => '送信する前に確認できます';

  @override
  String get videoNoteFailed => '録画できませんでした。カメラとマイクを確認してください。';

  @override
  String get sharedVoice => 'ボイス';

  @override
  String get voiceMessage => '音声メッセージ';

  @override
  String get voiceHold => '長押しで録音、離すと再生して送信できます';

  @override
  String get voiceSlide => '左へ: キャンセル';

  @override
  String get voiceDenied => '端末の設定でマイクを許可してください';

  @override
  String get attachCamera => 'カメラ';

  @override
  String get settingStayConnected => '閉じていても接続を保つ';

  @override
  String get settingStayConnectedDescription =>
      'Koksha を閉じていてもメッセージと通話が届きます。通知欄に音の出ない表示が残り、電池の減りが少し早くなります。';

  @override
  String get connectionActive => 'Koksha は接続中です';

  @override
  String get connectionChannel => '接続';

  @override
  String get ringChannel => '着信';

  @override
  String get micCalWeak =>
      'マイクの音がとても小さいです。Koksha が大きくしますが、システム設定またはオーディオ機器で入力レベルを上げると音がよりきれいになります。';

  @override
  String get micCalOverload =>
      'マイクの音が大きすぎて音が割れています。システム設定またはオーディオ機器で入力レベルを下げてから、もう一度調整してください。';

  @override
  String get chatSearch => 'このチャットを検索';

  @override
  String get chatSearchOlder => '古い結果';

  @override
  String get chatSearchNewer => '新しい結果';

  @override
  String get chatSearchList => 'すべての結果';

  @override
  String get chatSearchFromAnyone => '送信者: 全員';

  @override
  String chatSearchFrom(String name) {
    return '送信者: $name';
  }

  @override
  String get chatSearchSender => '誰のメッセージ';

  @override
  String get chatSearchAnyone => '全員';

  @override
  String get chatSearchAnyDate => 'すべての日付';

  @override
  String get chatSearchDates => 'どの日のメッセージ';

  @override
  String get chatSearchDatesHint => '1日、または最初と最後の日を選んでください。';

  @override
  String get chatSearchFailed => '古いメッセージを検索できませんでした。';

  @override
  String chatSearchCount(int index, String count) {
    return '$index / $count';
  }

  @override
  String get chatMedia => 'メディアとファイル';

  @override
  String get chatMediaTitle => 'メディア、ファイル、リンク';

  @override
  String updateTextPhone(String version, String size) {
    return '現在のバージョンは $version です。$size をダウンロードした後、Android がインストールの確認を表示します。';
  }

  @override
  String get updateFailedPhone =>
      '更新できませんでした。もう一度試すか、サイトから新しいバージョンをダウンロードしてください。';

  @override
  String get settingsAdvanced => '詳細設定';

  @override
  String get settingMicDeessDescription => '耳に刺さる音だけを抑え、声のほかの部分はそのままです。';

  @override
  String get micSampleRecord => 'サンプルを録音';

  @override
  String get micSampleAgain => 'サンプルを録音し直す';

  @override
  String get micSampleRecording =>
      '通話のときのように10秒間話してください。まず普通の声で、次にささやき声と大きな声で一言ずつ。';

  @override
  String get micSampleBroken => 'サンプルを再生できませんでした。録音し直してください。';

  @override
  String get micPresetStop => '停止';

  @override
  String get micPresetNatural => 'ナチュラル';

  @override
  String get micPresetEven => '均一';

  @override
  String get micPresetStudio => 'ラジオ風';

  @override
  String get micPresetNoisy => '騒がしい部屋';

  @override
  String get startFailed => 'Koksha を起動できませんでした';

  @override
  String startFailedText(String file) {
    return '最新版を上書きインストールしてください。アカウントとチャットは残ります。解決しない場合、理由はログに記録されています: $file';
  }

  @override
  String get rackModuleOn => 'オンにする';

  @override
  String get rackModuleOff => 'オフにする';

  @override
  String get rackPreset => 'プリセット';

  @override
  String get rackPresetChanged => '手動で変更済み';

  @override
  String get rackPresetClean => 'まっさらな状態';

  @override
  String get rackPresetSave => 'プリセットとして保存';

  @override
  String get rackPresetName => 'プリセットの名前';

  @override
  String get rackPresetDelete => 'プリセットを削除';

  @override
  String get rackSave => '保存';

  @override
  String get rackCompare => '2つの設定を比べる';

  @override
  String get rackSamplePlay => 'サンプルを再生';

  @override
  String get rackSampleNote =>
      'サンプルは現在の加工で再生され、変更はすぐに聞こえます。このコンピューターにのみ保存されます。';

  @override
  String get rackInput => '入力';

  @override
  String get rackOutput => '出力';

  @override
  String rackDelay(String value) {
    return '加工による遅延は$valueです。';
  }

  @override
  String get rackGate => 'ゲート';

  @override
  String get rackGateNote => 'しきい値（上の音量バーの印）より小さいとき、マイクの音を下げます。';

  @override
  String get rackDeesser => 'ディエッサー';

  @override
  String get rackThreshold => 'しきい値';

  @override
  String get rackReduce => '減衰量';

  @override
  String get rackSilence => '無音';

  @override
  String get rackHold => 'ホールド';

  @override
  String get rackAttack => 'アタック';

  @override
  String get rackRelease => 'リリース';

  @override
  String get rackRatio => 'レシオ';

  @override
  String get rackKnee => 'ニー';

  @override
  String get rackMakeup => '補正';

  @override
  String get rackCeiling => '上限';

  @override
  String get rackFrequency => '周波数';

  @override
  String get extTitle => '拡張機能';

  @override
  String get extHint =>
      'Koksha の見た目や動作を変える小さなプログラムです。それぞれ独立して動き、許可したことしかできません。';

  @override
  String get extOfficial => '公式';

  @override
  String get extOwn => '自分用';

  @override
  String get extPublic => 'みんなの拡張';

  @override
  String get extOwnEmpty => 'ファイルから入れた拡張機能がここに並びます。見えるのは自分だけです。';

  @override
  String get extFromFile => 'ファイルから入れる';

  @override
  String get extGuide => '自作ガイド';

  @override
  String get extHeld => '前回の起動に失敗したため、拡張機能を止めています。';

  @override
  String get extHeldRelease => 'もう一度オンにする';

  @override
  String extAsk(String name) {
    return '「$name」を許可しますか？';
  }

  @override
  String get extAllow => '許可';

  @override
  String get extPermLook => '色・フォント・背景を変え、アプリの上に効果を表示する';

  @override
  String get extPermVoice => '通話で自分の声が聞こえる位置を変える。音声そのものは渡されません';

  @override
  String get extPermControl =>
      'リモート操作の見た目と画質を変え、遅延・サイズ・速度の数値を受け取ります。操作を始めること、何かを押すこと、画面を見ることはできません';

  @override
  String get extPermAction => 'メッセージのメニューで拡張の項目を押したとき、そのメッセージを受け取る';

  @override
  String get extPermRead => '選んだチャットの新しいメッセージを読む';

  @override
  String get extPermReact => '選んだチャットであなたの名前でリアクションする';

  @override
  String get extPermSend => '選んだチャットであなたの名前でメッセージを送る';

  @override
  String extPermHosts(String hosts) {
    return '次のサイトに接続する：$hosts';
  }

  @override
  String get extPermNone => '特別なことはありません：自分のウィンドウと設定だけ';

  @override
  String get extPermLeak =>
      'チャットを読み、インターネットにも接続するため、選んだチャットの内容がこれらのサイトに送られる可能性があります。慎重に選んでください。';

  @override
  String get extPermNever => 'パスワード、鍵、ファイル、チャット一覧、シークレットチャットが拡張に渡ることはありません。';

  @override
  String extProblem(String text) {
    return '自動的にオフになりました：$text';
  }

  @override
  String get extWantsMore => '新しいバージョンには別の許可が必要です。オンにすると確認できます。';

  @override
  String get extNoChats => '動かすチャットを選んでください';

  @override
  String get extOptions => '詳細';

  @override
  String get extBack => '拡張機能の一覧';

  @override
  String get extChats => '動かすチャット';

  @override
  String get extAllChats => 'すべてのチャット';

  @override
  String get extChooseChats => 'チャットを選ぶ';

  @override
  String extChatsCount(int count) {
    return '選択中：$count';
  }

  @override
  String get extRights => '許可';

  @override
  String get extJournal => 'これまでの動作';

  @override
  String get extJournalEmpty => 'まだありません';

  @override
  String extJournalFetch(String text) {
    return '$text への接続';
  }

  @override
  String extJournalSend(String text) {
    return 'メッセージ送信：$text';
  }

  @override
  String extJournalReact(String text) {
    return 'リアクション $text';
  }

  @override
  String extJournalError(String text) {
    return 'エラー：$text';
  }

  @override
  String get extRemove => '削除';

  @override
  String extRemoveAsk(String name) {
    return '「$name」と保存内容をすべて削除しますか？';
  }

  @override
  String extVersion(String version) {
    return 'バージョン $version';
  }

  @override
  String extWindowOf(String name) {
    return '拡張機能「$name」のウィンドウです。';
  }

  @override
  String get extWindowSecrets => 'ここにパスワードを入力しないでください。';

  @override
  String extVia(String name) {
    return '「$name」経由';
  }

  @override
  String get extActionRefused => 'このメッセージは拡張機能に渡されません';

  @override
  String get extAnyone => '誰でも';

  @override
  String get extNoteClose => '隠す';

  @override
  String errorExtension(String message) {
    return '拡張機能のエラー：$message';
  }

  @override
  String get extGuideSaved => 'ガイドを保存しました。ファイルを Claude に渡して、欲しい拡張機能を伝えてください。';

  @override
  String get extCatalogue => 'カタログ';

  @override
  String get extCatalogueHint =>
      'ほかの人が作ったものです。Koksha は作者本人が公開したことを確かめますが、コードは誰も確認していません。求められる許可をよく見てください。';

  @override
  String get extCatalogueNone => 'このサーバーには拡張機能のカタログがありません。';

  @override
  String get extCatalogueEmpty => 'まだ何もありません。自分の拡張をファイルから入れて、そのページで公開できます。';

  @override
  String get extCatalogueSearch => '拡張機能を探す';

  @override
  String get extPublicEmpty => '入れたほかの人の拡張機能がここに並びます。';

  @override
  String get extNothingFound => '見つかりません';

  @override
  String get extInstall => '入れる';

  @override
  String get extInstalled => 'インストール済み';

  @override
  String extUpdateTo(String version) {
    return '$version に更新';
  }

  @override
  String get extWithdrawn => 'サーバーの管理者が有害として取り下げました。もう動きません。';

  @override
  String get extPublish => 'みんなに公開';

  @override
  String get extPublishText =>
      'ファイルとあなたのアドレスは、このサーバーとつながっているサーバーの人に見えます。新しい版はあなたと、あなたが選んだ協力者が公開できます。';

  @override
  String get extPublishAs => '公開のしかた';

  @override
  String get extPublishMine => '自分の拡張機能';

  @override
  String extPublishFor(String name) {
    return '$name の新しい版';
  }

  @override
  String get extPublishDone => '公開しました';

  @override
  String get extPublishOld => 'この版か、より新しい版がすでに公開されています。ファイルの version を上げてください。';

  @override
  String extPublishRefused(String text) {
    return 'サーバーが受け付けませんでした：$text';
  }

  @override
  String get extHelpers => '協力者';

  @override
  String extHelpersText(String name) {
    return '「$name」の新しい版を公開できます。カタログから外すことと協力者の変更ができるのはあなただけです。';
  }

  @override
  String get extHelpersSearch => '名前またはアドレス';

  @override
  String get extUnpublish => 'カタログから外す';

  @override
  String extUnpublishAsk(String name) {
    return '「$name」をカタログから外しますか？入れた人のところには残ります。';
  }

  @override
  String get extWithdraw => '有害として取り下げる';

  @override
  String extWithdrawAsk(String name) {
    return '「$name」を取り下げますか？このサーバーの全員でオフになり、ここで再び公開することはできません。';
  }

  @override
  String get cameraFlip => '前面・背面カメラの切り替え';

  @override
  String get themeGroupCall => '通話';

  @override
  String get themeElStage => '通話エリア';

  @override
  String get themeElStageTile => '参加者のタイル';

  @override
  String get themeElHeader => 'チャットのヘッダー';

  @override
  String get themeElTitleBar => 'ウィンドウのタイトルバー';

  @override
  String get themeElOnTitleBar => 'タイトルバーの文字';

  @override
  String get themeElBubbleTextMine => '自分のメッセージの文字';

  @override
  String get micMonitor => 'モニタリング';

  @override
  String get micListenAlone => 'いま通話相手にはあなたの声が聞こえません。相手側ではマイクがオフです。';

  @override
  String get micMonitorOn => '自分の声が聞こえ、通話相手にもいつも通り届きます。';

  @override
  String get rackModuleIsOff => 'オフ';

  @override
  String get lagTitle => '配信の遅延';

  @override
  String get lagMine => '自分の配信';

  @override
  String get lagEncoding => '圧縮';

  @override
  String get lagQueue => '送信待ち';

  @override
  String get lagWay => 'サーバー経由の経路';

  @override
  String get lagWayDirect => '直接の経路';

  @override
  String get lagBuffer => 'バッファー';

  @override
  String get lagDecoding => '展開';

  @override
  String get lagControl => '操作：手元から映像まで';

  @override
  String get lagInput => '命令：ネットワーク';

  @override
  String get lagApps => '命令：両方のアプリ';

  @override
  String get lagDoing => '相手側での実行';

  @override
  String get lagBack => '映像の戻り';

  @override
  String get lagInputLost => '失われた動き';

  @override
  String get lagPicture => '映像';

  @override
  String get lagSize => 'サイズ';

  @override
  String get lagSpeed => '速度';

  @override
  String lagMbps(String speed) {
    return '$speed Mbit/秒';
  }

  @override
  String get lagFreezes => '停止回数';

  @override
  String get lagUnknown => '相手のバージョンが古いため、相手側の時間は分かりません。';

  @override
  String get peopleHistory => '新しいメンバーに以前のメッセージを表示する';

  @override
  String get timelineClosed => '以前のメッセージは、それを持っている人がオンラインになると表示されます。';

  @override
  String get msgEarlier => '以前のメッセージ';

  @override
  String get settingsSectionStream => '配信';

  @override
  String get settingsVideo => 'カメラと配信';

  @override
  String get settingsPersonal => 'カスタマイズ';

  @override
  String get settingsGeneral => '全般';

  @override
  String get settingsProtection => 'セキュリティとプライバシー';

  @override
  String get hotkeysVoice => '音声';

  @override
  String get hotkeysDrawing => '描画';

  @override
  String get hotkeysSystem => 'システムと通知';

  @override
  String get hotkeyMic => 'マイク';

  @override
  String get hotkeyDeafen => 'マイクとヘッドホン';

  @override
  String get hotkeyStream => '配信を開始または停止';

  @override
  String get hotkeyStreamPicture => '配信の映像';

  @override
  String get hotkeyStreamSound => '配信の音声';

  @override
  String get hotkeyWindow => 'ウィンドウの表示・非表示';

  @override
  String fileSavedSize(String size) {
    return '$size · 保存済み';
  }

  @override
  String get fileGone => 'ファイルはもうそこにありません';

  @override
  String get voiceVersion => '処理のバージョン';

  @override
  String get voiceNew => 'New';

  @override
  String get settingMicClicks => 'マウスとキーボードのクリック音を消す';

  @override
  String get settingMicClicksDescription =>
      '声を認識し、それ以外を消音します。言葉の合間は何も聞こえず、話している間はクリック音が小さくなります。声が少し不自然に聞こえることがあります。';

  @override
  String get settingAutoGain => '自動音量調整';

  @override
  String get settingAutoGainMemory => '声を一定の大きさに保ち、マイクごとに適切な増幅量を記憶します';

  @override
  String get settingNoiseSuppressionDescription => 'ファン、キーボード、街の音などの雑音を取り除きます';

  @override
  String get voiceLegacy => 'Legacy';

  @override
  String get voiceLevel => '声の処理';

  @override
  String get voiceLevelNone => 'なし';

  @override
  String get voiceLevelUsual => '標準';

  @override
  String get voiceLevelMost => '最大';

  @override
  String get voiceLevelNoneNote => '音はそのまま送られます。よいマイクと静かな部屋がある人向けです。';

  @override
  String get voiceLevelUsualNote =>
      '雑音を取り除き、音量をそろえます。声は自然に聞こえます。ほとんどの人に向いています。';

  @override
  String get voiceLevelMostNote => '雑音の除去と音量の調整がより強くなります。騒がしい部屋向けです。';

  @override
  String get voiceStrengthOff => 'オフ';

  @override
  String get voiceStrengthOn => 'オン';

  @override
  String get voiceStrengthMost => '最大';

  @override
  String get voiceVolume => '声の音量';

  @override
  String get voiceVolumeNote => '自動音量と一緒に働きます。';

  @override
  String get voiceNoise => '雑音の除去';

  @override
  String get voiceNoiseNote => '部屋の雑音、ファンの音、その他の音を取り除きます。パソコンへの負荷が最も大きい機能です。';

  @override
  String get voiceEven => 'コンプレッション';

  @override
  String get voiceEvenNote => '大きすぎる言葉を小さくし、話し声をなめらかにします。';

  @override
  String get voiceClicks => 'キーボードとマウスの音';

  @override
  String get voiceClicksNote => 'キーを打つ音やクリック音を取り除きます。';

  @override
  String get voiceWithNoise => '雑音の除去と一緒に働きます。';

  @override
  String get voiceDeclip => '音割れの修復';

  @override
  String get voiceDeclipNote => 'マイクの音が大きすぎるとき、つぶれた波の頂点を復元します。';

  @override
  String get voiceGain => '自動音量';

  @override
  String get voiceGainNote => 'どのマイクでも同じ大きさで聞こえます。システムの音量は変わりません。';

  @override
  String get voiceSilence => '言葉の間の無音';

  @override
  String get voiceSilenceNote => '話していない間、残った背景音を消します。';

  @override
  String get voiceReset => '元に戻す';

  @override
  String get voiceListenNote =>
      'ヘッドホンの使用をおすすめします。「自分の声を聞く」は通話相手に対してマイクをオフにし、「モニタリング」はオンのままにします。処理後の自分の声が聞こえるため、少し遅れます。';

  @override
  String get voiceFormerOpen => '開く';

  @override
  String get voiceExtOff => '拡張機能をオンにすると、ここに設定が表示されます。';

  @override
  String get voiceBroken =>
      'ニューラルの雑音抑制が起動しなかったため、標準のものが働いています。アプリを再インストールしてください。';

  @override
  String get voiceSlow => '今はパソコンの処理が追いつかないため、標準の雑音抑制が働いています。ニューラルは自動で戻ります。';

  @override
  String get voiceSectionVolume => '音量';

  @override
  String get phoneNoiseUsual => '標準';

  @override
  String get phoneNoiseNetwork => 'ニューラル';

  @override
  String get phoneNoiseOffNote => '周囲の音がすべて聞こえます。';

  @override
  String get phoneNoiseUsualNote => 'これまでどおり、扇風機などの一定の雑音を消します。';

  @override
  String get phoneNoiseNetworkNote =>
      'パソコン版と同じで、部屋の雑音やほかの音を消します。電池を多く使います。処理が追いつかないときは自動で標準に切り替わります。';

  @override
  String get phoneNoiseSlow => '処理が追いつかないため、今は標準の雑音抑制が働いています。';

  @override
  String get phoneNoiseBroken => 'ニューラルが起動しなかったため、今は標準の雑音抑制が働いています。';

  @override
  String get devicesTitle => '端末';

  @override
  String devicesHint(String address) {
    return '$address を開いている端末です。見覚えのない端末があれば、ログアウトさせてパスワードを変更してください。';
  }

  @override
  String get devicesThis => 'この端末';

  @override
  String deviceLastSeen(String when) {
    return '最終オンライン：$when';
  }

  @override
  String get devicesAlone => 'ほかの端末では開いていません。';

  @override
  String get devicesEndAll => 'この端末以外をすべてログアウト';

  @override
  String get devicesEndTitle => 'この端末をログアウトさせますか？';

  @override
  String devicesEndText(String name) {
    return '「$name」では再度ログインが必要になります。チャットはサーバーに残ります。';
  }

  @override
  String get devicesEndAllTitle => 'ほかの端末をすべてログアウトさせますか？';

  @override
  String get devicesEndAllText => 'この端末だけが残ります。ほかの端末では再度ログインが必要になります。';

  @override
  String get signInTitle => 'ログイン';

  @override
  String get passwordRowHint => '変更後、ほかの端末では再度ログインが必要になります。';

  @override
  String get passwordChange => 'パスワードを変更';

  @override
  String get passwordSubmit => '変更';

  @override
  String get passwordCurrent => '現在のパスワード';

  @override
  String get passwordAgain => '新しいパスワード（もう一度）';

  @override
  String get passwordDiffers => '新しいパスワードが一致しません。';

  @override
  String get passwordChangeNote => '復元フレーズは引き続き使えます。ほかの端末では再度ログインが必要になります。';

  @override
  String get passwordChanged => 'パスワードを変更しました';

  @override
  String get helpTitle => 'ヘルプ';

  @override
  String get reportTitle => 'エラーや提案を送る';

  @override
  String get reportRowHint => '直近数分のログを添付できます。';

  @override
  String get reportOpen => '送る';

  @override
  String get reportBug => 'エラー';

  @override
  String get reportIdea => '提案';

  @override
  String get reportWhen => 'いつ起きたか';

  @override
  String get reportFiveMinutes => '直近5分';

  @override
  String get reportHalfHour => '直近30分';

  @override
  String get reportHour => '直近1時間';

  @override
  String get reportWhatBug => '何が起きたか';

  @override
  String get reportWhatIdea => '改善してほしい点';

  @override
  String get reportHintBug => '何をしていて、何がうまくいかなかったか';

  @override
  String get reportHintIdea => '足りないものや不便な点';

  @override
  String get reportShow => '送信内容を見る';

  @override
  String get reportHide => 'ログを隠す';

  @override
  String get reportNoteBug =>
      '説明、アプリとシステムのバージョン、ログが送信されます。ログにメッセージの本文やパスワードは含まれず、アドレスは * に置き換えられます。';

  @override
  String get reportNoteIdea => '説明とアプリ・システムのバージョンだけが送信されます。ログは添付されません。';

  @override
  String get reportNobody => 'このサーバーには受け取る人がいません。ファイルに保存して自分で渡せます。';

  @override
  String get reportSave => 'ファイルに保存';

  @override
  String get reportSend => '送信';

  @override
  String get reportSent => '送信しました。ありがとうございます';

  @override
  String get reportSentHint => '詳細が必要な場合は、ダイレクトメッセージで連絡が来ます。';

  @override
  String get reportAgain => 'もう一つ送る';

  @override
  String get reportsTitle => '届いた報告';

  @override
  String get reportsReceived => '届いた報告';

  @override
  String get reportsReceivedHint => 'この行はあなたにだけ表示されます。このサーバーの報告はあなたに届きます。';

  @override
  String get reportsOpen => '開く';

  @override
  String get reportsAll => 'すべて';

  @override
  String get reportsBugs => 'エラー';

  @override
  String get reportsIdeas => '提案';

  @override
  String get reportsEmpty => 'まだありません';

  @override
  String get reportsPick => '選択';

  @override
  String reportsPickAll(int n) {
    return 'すべて選択（$n）';
  }

  @override
  String reportsPicked(int n) {
    return '選択中：$n';
  }

  @override
  String get reportsExportAll => 'すべて書き出す';

  @override
  String reportsExportPicked(int n) {
    return '選択分を書き出す（$n）';
  }

  @override
  String get reportExport => '書き出す';

  @override
  String get reportWrite => 'メッセージ';

  @override
  String get reportJournal => 'ログ';

  @override
  String reportJournalFor(int n) {
    return '$n分間のログ';
  }

  @override
  String get reportDelete => '削除';

  @override
  String get reportDeleteTitle => '報告を削除しますか？';

  @override
  String get reportDeleteText => 'あなたの側からだけ消えます。この人とのチャットからも消えます。';

  @override
  String get serversOnVps => 'VPS 上';

  @override
  String get hostFailed => '起動していません';

  @override
  String hostLineRelay(String domain) {
    return '$domain、インターネット経由';
  }

  @override
  String hostLineLocal(String domain) {
    return '$domain、自分のネットワークのみ';
  }

  @override
  String hostPortTaken(String port) {
    return 'ポート $port は別のプログラムが使っています。空いているポートを使えます。';
  }

  @override
  String get hostTakeFreePort => '空いているポートを使う';

  @override
  String get hostPortHint => '空いているものを自動で選ぶ';

  @override
  String errorPortTaken(String port) {
    return 'ポート $port は別のプログラムが使っています。別の番号を入力するか、空欄にしてください。';
  }

  @override
  String get hostDelete => '削除';

  @override
  String get hostDeleteTitle => 'サーバーを削除しますか？';

  @override
  String hostDeleteText(String name) {
    return '「$name」とその中身（アカウント、メッセージ、ファイル）がこのパソコンから削除されます。元に戻せません。';
  }

  @override
  String extSwitchOn(String name) {
    return '$name：動作中';
  }

  @override
  String extSwitchPaused(String name) {
    return '$name：一時停止中';
  }

  @override
  String get extWorks => '動作中';

  @override
  String get extPaused => '一時停止中';

  @override
  String get extSwitchMore => 'その他の拡張機能';

  @override
  String get extShowSwitch => '上にスイッチを表示';

  @override
  String get extShowSwitchPhone => 'サイドメニューにスイッチを表示';

  @override
  String get extShowSwitchHint => '拡張機能を一時停止し、再開します。';

  @override
  String get rackOrder => '処理の順番';

  @override
  String get rackOrderReset => '順番を元に戻す';

  @override
  String get rackOrderNote =>
      '左に点のあるモジュールはドラッグで動かせます。音割れの修復は常に最初、リミッターは常に最後です。';

  @override
  String get rackMove => 'ドラッグして順番を変更';

  @override
  String get rackOwn => '自分の設定だけが働いています。上の 🎚️ をオフにすると通常の処理に戻ります。設定は保存されます。';

  @override
  String get rackCleaning => 'ノイズ除去と音量';

  @override
  String get rackCleaningNote => 'ノイズ、クリック音、声の音量。';

  @override
  String get rackNetwork => 'ニューラルネット';

  @override
  String get rackWayFresh => '新しい方式';

  @override
  String get rackWayFormer => '以前の方式';

  @override
  String get rackClean => '除去の強さ';

  @override
  String get rackEven => '均一さ';

  @override
  String get rackTwoNoises => 'ニューラルネットとサンプルの二つのノイズ除去が同時にオンです。声がこもることがあります。';

  @override
  String get rackClicksNeedNetwork => '新しい方式にはニューラルネットが必要です。ない場合は以前の方式だけが働きます。';

  @override
  String get rackExport => 'ファイルに保存';

  @override
  String get rackImport => 'ファイルから読み込む';

  @override
  String rackImported(String name) {
    return 'プリセット「$name」を読み込みました';
  }

  @override
  String get rackImportBroken => 'Koksha のマイクプリセットではありません';

  @override
  String get rackIsThere => '設定は「音声とマイク」にあります。';

  @override
  String get reportMenu => '問題を報告';

  @override
  String get compactMode => 'コンパクトモード';

  @override
  String get compactExit => 'アプリを広げる';

  @override
  String get callOpen => '通話を開く';

  @override
  String get clipToCorner => '隅に表示';

  @override
  String get clipBack => 'チャットに戻す';

  @override
  String get clipInCorner => '隅で再生中';

  @override
  String get voiceStop => '停止して聞く';

  @override
  String get voiceDelete => '録音を削除';

  @override
  String get personTileCommon => '共通のグループ';

  @override
  String get personTileCommonShort => '共通';

  @override
  String get personTileSound => 'サウンド';

  @override
  String get personNoteMine => '自分のメモ';

  @override
  String personCommonWith(String name) {
    return '$nameとの共通';
  }

  @override
  String get searchScope => '検索する場所と相手';

  @override
  String get searchWhere => '場所';

  @override
  String get searchWho => '相手';

  @override
  String get searchInAll => 'すべて';

  @override
  String get searchInDirect => '個人チャット';

  @override
  String get searchInGroups => 'グループ';

  @override
  String get searchInServers => 'サーバー';

  @override
  String get searchInList => 'チャットとサーバー';

  @override
  String get searchPlaceHint => 'チャットまたはサーバー';

  @override
  String get searchFromMe => '自分';

  @override
  String get reportsAnyState => 'すべて';

  @override
  String get reportsState => '状態';

  @override
  String get reportWaiting => '待機中';

  @override
  String get reportWorking => '対応中';

  @override
  String get reportChecking => '確認中';

  @override
  String get reportPostponed => '保留';

  @override
  String get reportSolved => '解決済み';

  @override
  String get mentionedYou => 'あなたへのメンションがあります';

  @override
  String get mentionOnline => '今オンラインの全員';

  @override
  String get mentionHere => 'このチャンネルを見られる全員';

  @override
  String get mentionEveryone => 'メンバー全員';

  @override
  String get settingAway => 'Koksha を最小化しているとき';

  @override
  String get awayPopups => 'ポップアップ通知';

  @override
  String get awayPopupsNote => 'Windows の通知がオフでも、Koksha が画面の隅に表示します';

  @override
  String get awaySystem => 'Windows の通知';

  @override
  String get awaySystemNote => 'システムが表示し、通知センターに残します';

  @override
  String get awayShow => '表示する';

  @override
  String get awayShowNote => 'システムの通知';

  @override
  String get awayShowPhoneNote => 'スマートフォンの通知';

  @override
  String get awayNone => '表示しない';

  @override
  String get awayNoneNote => '音、未読の数、タスクバーの点滅は残ります';

  @override
  String get awayNonePhoneNote => '音と未読の数は残ります';

  @override
  String get settingMentions => 'メンション';

  @override
  String get settingMentionsMe => '自分へのメンション';

  @override
  String get settingMentionsMeDescription => 'チャットがミュート中でも通知します。';

  @override
  String get settingMentionsAll => '全員宛て: @online、@here、@everyone';

  @override
  String get settingMentionsAllDescription => '全員がまとめて呼ばれたとき。';

  @override
  String get roomMentionsMe => '自分へのメンション';

  @override
  String get roomMentionsAll => '全員へのメンション';

  @override
  String settingHideConnection(String title) {
    return '通知「$title」を隠す';
  }

  @override
  String settingHideConnectionDescription(String channel) {
    return 'Android の設定が開きます。「$channel」をオフにしてください。メッセージと通話は引き続き届きます。';
  }

  @override
  String get settingHideConnectionOpen => '開く';

  @override
  String get emojiCredit => '絵文字：Google の Noto Emoji（OFL 1.1、CC BY 4.0）';

  @override
  String get extPermDrawings => '配信への描き込みをこのパソコンの他のプログラムに表示する';

  @override
  String get obsOff => '拡張機能がオフのため、リンクは使えません。';

  @override
  String get obsLink => 'OBS 用リンク';

  @override
  String get obsCopy => 'コピー';

  @override
  String get obsCopied => 'コピーしました';

  @override
  String get obsChange => 'リンクを変更';

  @override
  String get obsLinkHint =>
      'リンクはこのパソコンでのみ有効で、自動では変わりません。誤って視聴者に見せてしまったら変更してください。';

  @override
  String get obsBusy =>
      'このリンクのアドレスは他のプログラムが使用中です。リンクを変更し、新しいリンクを OBS に貼り付けてください。';

  @override
  String get obsHow => '接続方法';

  @override
  String get obsStep1 => 'OBS で「ブラウザ」ソースを追加します。';

  @override
  String get obsStep2 => 'リンクを貼り付け、サイズを配信と同じにします。';

  @override
  String get obsStep3 => 'ソースを画面キャプチャの上に置きます。';

  @override
  String get obsConnected => 'OBS に接続しました';

  @override
  String get obsWaiting => 'OBS はまだ接続されていません';
}
