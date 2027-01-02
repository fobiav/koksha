// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'l10n.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class L10nZh extends L10n {
  L10nZh([String locale = 'zh']) : super(locale);

  @override
  String get appName => 'Koksha';

  @override
  String get navChats => '聊天';

  @override
  String get navContacts => '联系人';

  @override
  String get navSettings => '设置';

  @override
  String get navShowcase => '组件一览';

  @override
  String get fieldShowPassword => '显示或隐藏密码';

  @override
  String get fieldClear => '清除';

  @override
  String get back => '返回';

  @override
  String get close => '关闭';

  @override
  String get chatsTitle => '聊天';

  @override
  String get chatsEmpty => '还没有聊天。在联系人中找到某人并给对方发消息，或创建一个群组。';

  @override
  String get chatPick => '请在左侧选择聊天';

  @override
  String get chatSaved => '收藏夹';

  @override
  String get chatSavedHint => '给自己的笔记和文件';

  @override
  String get chatUntitled => '无名称';

  @override
  String get chatEmpty => '没有消息';

  @override
  String get linkOffline => '无法连接服务器。恢复连接后消息会自动发送';

  @override
  String get linkConnecting => '正在连接…';

  @override
  String get timelineEmpty => '还没有消息。你写的所有内容都会在本设备上加密。';

  @override
  String get timelineError => '无法加载消息';

  @override
  String membersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 位成员',
    );
    return '$_temp0';
  }

  @override
  String get typingDm => '正在输入…';

  @override
  String typingOne(String name) {
    return '$name 正在输入…';
  }

  @override
  String typingMany(int count) {
    return '$count 人正在输入…';
  }

  @override
  String get msgWaiting => '正在等待解密密钥…';

  @override
  String get msgUndecryptable => '无法解密消息';

  @override
  String get msgRedacted => '消息已删除';

  @override
  String get msgMemberChange => '成员有变动';

  @override
  String get msgRoomRenamed => '群组已改名';

  @override
  String get msgUnsupported => '不支持的事件';

  @override
  String get msgFile => '文件';

  @override
  String get msgEdited => '已编辑';

  @override
  String get msgFailed => '未发送';

  @override
  String get roomPin => '置顶';

  @override
  String get roomUnpin => '取消置顶';

  @override
  String get roomMute => '静音';

  @override
  String get roomMuteHour => '1 小时';

  @override
  String get roomMute8h => '8 小时';

  @override
  String get roomMuteDay => '1 天';

  @override
  String get roomMuteForever => '永久';

  @override
  String get roomUnmute => '取消静音';

  @override
  String get roomMarkUnread => '标为未读';

  @override
  String get roomMarkRead => '标为已读';

  @override
  String get personAliasNote => '备注名和笔记';

  @override
  String get personAlias => '备注名（仅自己可见）';

  @override
  String get personNote => '笔记（仅自己可见）';

  @override
  String get msgReply => '回复';

  @override
  String get msgReplyQuote => '引用回复';

  @override
  String get msgForward => '转发';

  @override
  String get msgSelect => '选择';

  @override
  String msgForwardedFrom(String name) {
    return '转发自 $name';
  }

  @override
  String get msgForwardTitle => '转发给…';

  @override
  String get msgForwarded => '已转发';

  @override
  String msgSelectedCount(int count) {
    return '已选择：$count';
  }

  @override
  String get msgDeleteSelected => '删除所选消息？';

  @override
  String get msgCopied => '已复制';

  @override
  String get fmtBold => '粗体';

  @override
  String get fmtItalic => '斜体';

  @override
  String get fmtUnderline => '下划线';

  @override
  String get fmtStrike => '删除线';

  @override
  String get fmtCode => '代码';

  @override
  String get fmtSpoiler => '剧透';

  @override
  String get msgEdit => '编辑';

  @override
  String get msgCopy => '复制';

  @override
  String get msgCopySelected => '复制所选内容';

  @override
  String get msgDelete => '删除';

  @override
  String get msgDeleteForMe => '仅为我删除';

  @override
  String get msgDeleteForAll => '为所有人删除';

  @override
  String get msgRetry => '重新发送';

  @override
  String get msgDiscard => '删除草稿';

  @override
  String memberJoined(String name) {
    return '$name 加入了群组';
  }

  @override
  String memberInvited(String name) {
    return '$name 已被邀请';
  }

  @override
  String memberLeft(String name) {
    return '$name 离开了群组';
  }

  @override
  String memberKicked(String name) {
    return '$name 已被移出群组';
  }

  @override
  String roomRenamedTo(String who, String name) {
    return '$who 将群组改名为“$name”';
  }

  @override
  String get composerHint => '消息';

  @override
  String get composerSend => '发送';

  @override
  String get composerAttach => '添加文件';

  @override
  String get composerEditing => '正在编辑消息';

  @override
  String composerReplyTo(String name, String text) {
    return '回复 $name：$text';
  }

  @override
  String get fileSave => '保存';

  @override
  String fileSaved(String path) {
    return '已保存：$path';
  }

  @override
  String get fileUnavailable => '文件不可用';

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
  String get groupNew => '新建群组';

  @override
  String get groupName => '名称';

  @override
  String get groupPick => '添加谁：';

  @override
  String get groupNoContacts => '还没有联系人。你可以稍后添加成员。';

  @override
  String get groupCreate => '创建';

  @override
  String get groupCantAdd => '只能添加你的联系人';

  @override
  String get groupLeave => '退出群组';

  @override
  String get membersTitle => '成员';

  @override
  String get membersAdd => '添加';

  @override
  String membersYou(String name) {
    return '$name（你）';
  }

  @override
  String get roleOwner => '所有者';

  @override
  String get roleAdmin => '管理员';

  @override
  String get contactsTitle => '联系人';

  @override
  String get contactsSearchHint => '名字或 名字@服务器';

  @override
  String get contactsNotFound => '未找到任何人';

  @override
  String get contactsAdd => '添加联系人';

  @override
  String get contactsWrite => '发消息';

  @override
  String get contactsRequestSent => '请求已发送';

  @override
  String get contactsIncoming => '想添加你的人';

  @override
  String get contactsAccept => '接受';

  @override
  String get contactsDecline => '拒绝';

  @override
  String get contactsList => '联系人';

  @override
  String get contactsEmpty => '这里还没有人。按名字或地址找到某人并发送请求。';

  @override
  String get contactsOutgoing => '你的请求';

  @override
  String get contactsCancelRequest => '撤回';

  @override
  String get contactsBlocked => '已屏蔽';

  @override
  String get contactsUnblock => '取消屏蔽';

  @override
  String get contactsRemove => '从联系人中移除';

  @override
  String get contactsBlock => '屏蔽';

  @override
  String get contactsMore => '更多';

  @override
  String get contactsForbidden => '此操作不可用';

  @override
  String get contactsNeedAccept => '对方接受请求后你就可以发消息了';

  @override
  String get authRegister => '注册';

  @override
  String get authLogin => '登录';

  @override
  String get authCancel => '取消';

  @override
  String get authServer => '服务器';

  @override
  String get authServerHint => 'example.org';

  @override
  String get authServerOrLinkHint => 'example.org 或邀请链接';

  @override
  String get authServerApply => '完成';

  @override
  String get authServerSearching => '正在寻找服务器…';

  @override
  String authServerLine(String domain) {
    return '服务器：$domain';
  }

  @override
  String get authServerChange => '其他服务器';

  @override
  String get authUsername => '名字';

  @override
  String get authUsernameHint => '拉丁字母、数字、点、_ 和 -';

  @override
  String authAddressPreview(String address) {
    return '你的地址：$address';
  }

  @override
  String get authInvite => '邀请码';

  @override
  String get authInviteHint => '由服务器所有者提供';

  @override
  String get authPassword => '密码';

  @override
  String get authPasswordWarning => '密码用于加密你的密钥，绝不会离开本设备。密码无法找回，请务必牢记。';

  @override
  String get authCreate => '创建账号';

  @override
  String get authNameTaken => '该名字已被占用';

  @override
  String get authInviteWrong => '邀请码错误或已被使用';

  @override
  String get authBadInput => '请检查名字和密码';

  @override
  String get authLoginField => '名字或地址';

  @override
  String authLoginHint(String server) {
    return '名字 或 名字@$server';
  }

  @override
  String get authWrongPassword => '名字或密码错误';

  @override
  String get accountsTitle => '账号';

  @override
  String accountsCurrent(String address) {
    return '$address · 当前';
  }

  @override
  String get accountsSwitch => '切换';

  @override
  String get accountsLogout => '退出登录';

  @override
  String get accountsAdd => '添加账号';

  @override
  String get errorInvalidUrl => '这不像是服务器地址';

  @override
  String get errorNetwork => '服务器没有响应。请检查地址和网络连接';

  @override
  String get errorNotKoksha => '该地址没有 Koksha 服务器';

  @override
  String errorApi(String code) {
    return '服务器返回错误：$code';
  }

  @override
  String get errorInvalidAddress => '名字无效。请使用拉丁字母、数字、点、_ 和 -';

  @override
  String get errorCrypto => '无法解密账号密钥';

  @override
  String get errorRegistrationClosed => '此服务器已关闭注册';

  @override
  String get errorNoServer => '没有服务器响应。请检查网络连接';

  @override
  String get errorIncompatible => '服务器版本与此应用版本不兼容';

  @override
  String get errorRateLimited => '尝试次数过多，请稍等片刻';

  @override
  String get errorUnavailable => '另一台服务器暂时没有响应，请稍后再试';

  @override
  String get errorUnauthorized => '会话已失效，请重新登录';

  @override
  String get errorGone => '此账号已迁移到另一台服务器';

  @override
  String errorMovedTo(String address) {
    return '此账号已迁移。新地址：$address';
  }

  @override
  String get errorStorage => '无法打开本设备上的数据';

  @override
  String get errorIo => '无法读取或写入文件';

  @override
  String get errorSshAuth => 'VPS 拒绝了用户名、密码或密钥。需要 root 或拥有 sudo 权限的用户';

  @override
  String get errorHostKeyChanged => 'VPS 的密钥自上次登录后已改变。如果你没有重装系统，请停止操作：可能有人在冒充它';

  @override
  String errorInstall(String details) {
    return '安装已停止：$details';
  }

  @override
  String get errorUnknown => '未知错误';

  @override
  String get settingsTitle => '设置';

  @override
  String get settingsSectionAppearance => '外观';

  @override
  String get settingTheme => '主题';

  @override
  String get settingThemeDescription => '整个应用的颜色';

  @override
  String get themeDark => '深色';

  @override
  String get themeGray => '灰色';

  @override
  String get themeNight => '夜间';

  @override
  String get themeLight => '浅色';

  @override
  String get showcaseTitle => '组件一览';

  @override
  String get showcaseIntro => '所有主题下的全部界面元素。新元素会先出现在这里。';

  @override
  String get showcaseSample => '示例文字';

  @override
  String get showcasePrimary => '主要';

  @override
  String get showcaseSecondary => '次要';

  @override
  String get showcaseDanger => '危险';

  @override
  String get showcaseGhost => '透明';

  @override
  String get showcaseBusy => '加载中';

  @override
  String get showcaseDisabled => '已禁用';

  @override
  String get showcaseFieldError => '错误文字';

  @override
  String get settingsSectionNotifications => '通知';

  @override
  String get settingsSectionDesktop => '应用';

  @override
  String get settingNotifyHide => '在通知中隐藏';

  @override
  String get settingNotifyHideDescription => '隐藏的内容会变成小点。将鼠标移到通知上即可阅读。';

  @override
  String get settingNotifyHideSystem => '系统通知不显示隐藏的内容：正文显示“新消息”，名字显示 Koksha。';

  @override
  String get notifyHideNothing => '不隐藏';

  @override
  String get notifyHideText => '消息';

  @override
  String get notifyHideAll => '全部';

  @override
  String get settingNotifyHideFromViewers => '对直播观众隐藏';

  @override
  String get settingNotifyHideFromViewersDescription => '你照常阅读通知，观众只看到小点。';

  @override
  String get settingNotifyHideFromViewersSystem => '共享屏幕时，通知只显示“新消息”。';

  @override
  String get notificationPicture => '照片';

  @override
  String get settingCloseToTray => '关闭到托盘';

  @override
  String get settingCloseToTrayDescription => '关闭按钮会隐藏窗口，应用留在托盘中';

  @override
  String get settingAutostart => '开机启动';

  @override
  String get settingAutostartDescription => '应用启动后隐藏在托盘中';

  @override
  String get settingScreenAwake => '通话时保持屏幕常亮';

  @override
  String get settingScreenAwakeDescription => '通话期间电脑和手机不会进入睡眠。';

  @override
  String get profileTitle => '个人资料';

  @override
  String get profileSave => '保存';

  @override
  String get profileDiscoverable => '允许按名字找到我';

  @override
  String get profileDiscoverableDescription =>
      '本服务器和其他服务器上的人可以在搜索中找到你。完整地址始终可以找到你';

  @override
  String get notificationNewMessage => '新消息';

  @override
  String get trayOpen => '打开';

  @override
  String get trayQuit => '退出';

  @override
  String get notificationChannel => '消息';

  @override
  String get callStart => '呼叫';

  @override
  String get callJoin => '加入通话';

  @override
  String get callIncoming => '来电';

  @override
  String callIncomingGroup(String name) {
    return '$name 正在呼叫';
  }

  @override
  String get callAccept => '接听';

  @override
  String get callDecline => '拒绝';

  @override
  String get callHangUp => '挂断';

  @override
  String get callMicOn => '打开麦克风';

  @override
  String get callMicOff => '关闭麦克风';

  @override
  String get callCameraOn => '打开摄像头';

  @override
  String get callCameraOff => '关闭摄像头';

  @override
  String get callConnecting => '正在连接…';

  @override
  String get callWaitingKey => '正在获取加密密钥…';

  @override
  String get callWaiting => '等待接听';

  @override
  String get callEncrypted => '通话已加密';

  @override
  String get callYou => '你';

  @override
  String callDeclinedBy(String name) {
    return '$name 无法接听';
  }

  @override
  String get settingsSectionCalls => '语音和麦克风';

  @override
  String get settingsSectionSounds => '声音';

  @override
  String get soundThemeTitle => '声音主题';

  @override
  String get soundThemeHint => '主题会更改除您自己的文件以外的所有声音。您也可以在下方逐一选择。';

  @override
  String get soundThemeCalm => '平静';

  @override
  String get soundThemeNewYear => '新年';

  @override
  String get soundThemeAlien => '外星人';

  @override
  String get soundThemeRetro => '8 位';

  @override
  String get soundThemeDrops => '水滴与鸟鸣';

  @override
  String get soundThemePiano => '钢琴';

  @override
  String get soundVolume => '应用声音的音量';

  @override
  String get soundMessage => '新消息';

  @override
  String get soundRing => '来电';

  @override
  String get soundRingback => '等待接听';

  @override
  String get soundJoin => '有人加入通话';

  @override
  String get soundLeave => '有人离开通话';

  @override
  String get soundStreamStart => '有人开始直播';

  @override
  String get soundStreamStop => '直播已结束';

  @override
  String get soundViewerJoin => '有人进入直播';

  @override
  String get soundViewerLeave => '有人离开直播';

  @override
  String get soundSwitchOn => '麦克风或声音已开启';

  @override
  String get soundSwitchOff => '麦克风或声音已关闭';

  @override
  String get soundUpdate => '更新已就绪';

  @override
  String get soundAsTheme => '与主题相同';

  @override
  String get soundNone => '无声音';

  @override
  String get soundPickFile => '选择文件…';

  @override
  String get soundListen => '试听';

  @override
  String get soundTooLarge => '文件过大，最大 10 MB';

  @override
  String get settingNoiseSuppression => '降噪';

  @override
  String get settingMicDenoise => '去除录制的噪音';

  @override
  String get settingMicDenoiseDescription =>
      '录制一次房间的持续噪声（风扇、嗡嗡声），它就会从人声中去除。不使用神经网络，几乎不增加电脑负担。';

  @override
  String get micNoiseRecord => '录制噪音';

  @override
  String get micNoiseRecordAgain => '重新录制噪音';

  @override
  String get micNoiseRecording => '正在录制,请保持安静 4 秒…';

  @override
  String get micNoiseFailed => '没有听到声音。请检查是否选择了正确的麦克风,然后重试。';

  @override
  String get micNoiseReady => '已录制此麦克风的噪音。如果噪音或麦克风音量有变化,请重新录制。';

  @override
  String get micNoiseMissing => '此麦克风尚未录制噪音。请按下按钮并保持安静 4 秒。';

  @override
  String get micCalTitle => '麦克风校准';

  @override
  String get micCalOpen => '校准麦克风';

  @override
  String get micCalNote => '录制房间噪音,并根据您的正常说话、耳语和大喊调整音量。';

  @override
  String micCalResult(String name, String level, String gain) {
    return '$name：$level，自动增益 $gain';
  }

  @override
  String micCalResultOff(String name, String level) {
    return '$name：$level';
  }

  @override
  String get micCalInCall => '通话期间不可用。';

  @override
  String get micCalIntro =>
      '应用将了解您的麦克风:先录制房间噪音,然后您用正常声音、耳语和大声朗读一段短文。大约需要一分钟。您随时可以在“语音和麦克风”中重新校准。';

  @override
  String get micCalStart => '开始';

  @override
  String get micCalLater => '以后再说';

  @override
  String micCalStep(int step, int total) {
    return '第 $step 步,共 $total 步';
  }

  @override
  String get micCalQuiet => '安静';

  @override
  String get micCalQuietText => '请保持安静 4 秒：将录制房间的噪声。之后可在麦克风设置中将其从声音中去除。';

  @override
  String get micCalNormal => '正常声音';

  @override
  String get micCalNormalText => '按“录制”,像平时和朋友聊天那样朗读。';

  @override
  String get micCalReadNormal =>
      '那天早晨,城市里很安静。商店刚刚开门,街上飘着新鲜面包的香味。我端着咖啡坐在窗边,看着路上的行人,心想美好的一天总是从一次愉快的聊天开始。';

  @override
  String get micCalWhisper => '耳语';

  @override
  String get micCalWhisperText => '现在用耳语朗读,就像旁边有人在睡觉。';

  @override
  String get micCalReadWhisper => '请小声一点,孩子们已经睡着了。我们轻声说话,把走廊的灯也关掉吧。';

  @override
  String get micCalShout => '大喊';

  @override
  String get micCalShoutText => '大声说出来,就像游戏正激烈的时候。';

  @override
  String get micCalReadShout => '快过来!我们赢了!真不敢相信,我们真的赢了!';

  @override
  String get micCalDone => '完成';

  @override
  String get micCalDoneText => '麦克风已调好,自动增益已开启。请听听自己的声音,最好戴上耳机。';

  @override
  String get micCalFinish => '结束';

  @override
  String get micCalSkip => '跳过此步';

  @override
  String get micCalRecord => '录制';

  @override
  String get micCalAgain => '再试一次';

  @override
  String get micCalListening => '正在聆听…';

  @override
  String get micCalNothing => '没有听到说话声。请靠近麦克风,或检查是否选择了正确的麦克风。';

  @override
  String get micCalTooLoud => '几乎和正常声音一样大。请试着更轻地耳语。';

  @override
  String get micCalTooQuiet => '几乎和正常声音一样小。请试着更大声。';

  @override
  String get settingEchoCancellation => '回声消除';

  @override
  String get settingEchoCancellationDescription => '外放他人声音时需要';

  @override
  String get settingEchoCancellationPhone => '当对方的声音从扬声器传出时需要';

  @override
  String get settingHighPass => '低频抑制';

  @override
  String get settingHighPassDescription => '去除低频嗡嗡声和敲桌声';

  @override
  String get callScreenShare => '共享屏幕';

  @override
  String get callScreenStop => '停止共享';

  @override
  String get callScreenPick => '共享内容';

  @override
  String get callScreenScreens => '屏幕';

  @override
  String get callScreenWindows => '窗口';

  @override
  String get callScreenNone => '没有可共享的内容';

  @override
  String get callScreenMinimized => '已最小化';

  @override
  String get callScreenWillOpen => '开始共享时窗口会自动打开。';

  @override
  String get callScreenStart => '共享';

  @override
  String get commonCancel => '取消';

  @override
  String callScreenOf(String name) {
    return '直播（$name）';
  }

  @override
  String get callViewers => '正在观看';

  @override
  String zoomReset(int percent) {
    return '$percent% · 重置';
  }

  @override
  String get navServers => '托管 Koksha';

  @override
  String get authOwnServer => '搭建自己的服务器';

  @override
  String get serversTitle => '自己的服务器';

  @override
  String get serversIntro =>
      '你自己的服务器可以运行在任何 Debian 或 Ubuntu 的 VPS 上。需要它的地址、用户名以及密码或 SSH 密钥。密码和密钥从不保存：更新或备份前应用会再次询问。';

  @override
  String get serversInstall => '安装到自己的服务器';

  @override
  String get serversRegister => '在其上注册';

  @override
  String get serversUpdate => '更新';

  @override
  String get serversStatus => '检查';

  @override
  String get serversBackup => '备份';

  @override
  String get serversCopyInvite => '复制代码';

  @override
  String get serversInviteCopied => '邀请码已复制';

  @override
  String get serversRemove => '从列表移除';

  @override
  String get serversRemoveText => '服务器会继续在 VPS 上运行，应用只是不再记住它。';

  @override
  String get serversMore => '更多';

  @override
  String get serversHost => 'VPS 地址';

  @override
  String get serversHostHint => 'IP 或域名';

  @override
  String get serversPort => 'SSH 端口';

  @override
  String get serversUser => '用户';

  @override
  String get serversAuthPassword => '密码';

  @override
  String get serversAuthKey => 'SSH 密钥';

  @override
  String get serversPassword => '密码';

  @override
  String get serversSecretHelper => '不会保存，仅用于本次任务';

  @override
  String get serversKey => '私钥';

  @override
  String get serversKeyHint => '密钥文件的内容，例如 id_ed25519';

  @override
  String get serversKeyPick => '从文件加载';

  @override
  String get serversKeyPassphrase => '密钥的密码（如有）';

  @override
  String get serversNeedHost => '请输入 VPS 地址';

  @override
  String get serversNeedUser => '请输入用户';

  @override
  String get serversNeedPassword => '请输入密码';

  @override
  String get serversNeedKey => '请粘贴密钥';

  @override
  String get serversNeedDomain => '请输入域名';

  @override
  String get serversBadPort => '端口是 1 到 65535 之间的数字';

  @override
  String get serversContinue => '继续';

  @override
  String get serversNext => '下一步';

  @override
  String get serversBack => '返回';

  @override
  String get serversClose => '关闭';

  @override
  String get serversHide => '隐藏';

  @override
  String get serversHideHint => '安装仍在继续，可在“自己的服务器”中查看进度。';

  @override
  String get serversConfirmKeyTitle => '请核对服务器密钥';

  @override
  String get serversConfirmKeyText =>
      '这是 VPS 密钥的指纹。你可以在主机商面板中核对，或在 VPS 上运行 ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub。应用会记住它，如有变化会提醒你。';

  @override
  String get serversConfirmKey => '密钥正确';

  @override
  String get serversDetailSimple => '简单';

  @override
  String get serversDetailAdvanced => '高级';

  @override
  String get serversDomain => '域名';

  @override
  String get serversDomainHelper =>
      '对于 IP 地址，会自动填入免费的 sslip.io 域名。你自己的域名必须指向此 VPS。';

  @override
  String get serversAutoUpdate => '自动更新';

  @override
  String get serversAutoUpdateDescription => '每晚检查新版本，如果新版本无法启动则恢复旧版本';

  @override
  String get serversVoice => '通话';

  @override
  String get serversVoiceDescription => '在同一域名上安装用于语音和视频的 LiveKit';

  @override
  String get serversGeneral => '安装';

  @override
  String get serversName => '服务器名称';

  @override
  String get serversRegistration => '注册';

  @override
  String get serversRegInvite => '凭邀请码';

  @override
  String get serversRegOpen => '开放';

  @override
  String get serversRegClosed => '关闭';

  @override
  String get serversRunMode => '运行方式';

  @override
  String get serversRunDocker => 'Docker';

  @override
  String get serversRunSystemd => '不用 Docker';

  @override
  String get serversCaddy => '自带 HTTPS 网页服务器';

  @override
  String get serversCaddyDescription =>
      '使用 Let\'s Encrypt 证书的 Caddy。如果 VPS 上已有网页服务器，请关闭：服务器将监听下面的端口。';

  @override
  String get serversAppPort => '服务器端口';

  @override
  String get serversMemLimit => '内存限制';

  @override
  String get serversImage => '自己的 Docker 镜像';

  @override
  String get serversBinaryUrl => '服务器程序链接';

  @override
  String get serversBinaryUrlHelper => 'Linux 版的 koksha-server 文件。留空：最新版本';

  @override
  String get serversSettings => '服务器设置';

  @override
  String get serversSettingsHelper => '留空表示使用默认值。';

  @override
  String get serversStart => '安装';

  @override
  String get serversRunning => '服务器上已有任务在运行';

  @override
  String get serversStepCheck => '正在检查 VPS';

  @override
  String get serversStepDeps => '正在安装 Docker 和依赖';

  @override
  String get serversStepFiles => '设置和文件';

  @override
  String get serversStepBinary => '正在下载服务器';

  @override
  String get serversStepStart => '启动';

  @override
  String get serversStepWait => '等待服务器响应';

  @override
  String get serversStepBackup => '备份';

  @override
  String get serversStepDone => '完成';

  @override
  String get serversJobInstall => '安装';

  @override
  String get serversJobUpdate => '更新';

  @override
  String get serversJobStatus => '检查';

  @override
  String get serversJobBackup => '备份';

  @override
  String get serversJobFailed => '任务已停止';

  @override
  String get serversCallsOn => '通话已启用';

  @override
  String get serversCallsOff => '通话已停用';

  @override
  String get serversLogShow => '显示日志';

  @override
  String get serversLogHide => '隐藏日志';

  @override
  String serversLoginTitle(String target) {
    return '正在登录 $target';
  }

  @override
  String serversRemoveTitle(String domain) {
    return '移除 $domain？';
  }

  @override
  String serversInstalled(String url) {
    return '服务器正在运行：$url';
  }

  @override
  String serversInvite(String code) {
    return '首个账号的注册码：$code';
  }

  @override
  String serversBackupSaved(String path) {
    return '备份已保存：$path';
  }

  @override
  String serversLine(String url, String login) {
    return '$url · 用户 $login';
  }

  @override
  String get authBack => '返回';

  @override
  String get authForgot => '忘记密码？';

  @override
  String get authRestore => '主服务器没了？在备用服务器上恢复';

  @override
  String get authNewPassword => '新密码';

  @override
  String get recoverTitle => '用助记词设置新密码';

  @override
  String get recoverHelp => '输入账号地址和 12 个单词的恢复助记词。其他设备将退出登录。';

  @override
  String get recoverSubmit => '修改密码并登录';

  @override
  String get recoverWrongPhrase => '助记词与此账号不符';

  @override
  String get restoreTitle => '在备用服务器上恢复';

  @override
  String get restoreHelp => '如果你的服务器不再工作，可以在备用服务器上找回账号。你的联系人会收到新地址。';

  @override
  String get restoreServer => '备用服务器';

  @override
  String get restoreOldAddress => '原地址';

  @override
  String get restoreOldAddressHint => 'name@old.server';

  @override
  String get restoreByPassword => '旧密码';

  @override
  String get restoreByPhrase => '助记词';

  @override
  String get restoreOldPassword => '旧账号的密码';

  @override
  String get restoreNameHelp => '在备用服务器上的名字，可以不变';

  @override
  String get restoreSubmit => '恢复';

  @override
  String get restoreWrongSecret => '密码或助记词不符';

  @override
  String get restoreNoCopy => '此服务器没有该账号的副本';

  @override
  String get securityTitle => '安全';

  @override
  String get securityContinue => '继续';

  @override
  String get securityWrongPassword => '密码错误';

  @override
  String get recoveryTitle => '恢复助记词';

  @override
  String get recoveryOn => '已开启：可以用它设置新密码';

  @override
  String get recoveryOff => '已关闭：没有密码账号就会丢失';

  @override
  String get recoveryEnable => '开启';

  @override
  String get recoveryReplace => '新助记词';

  @override
  String get recoveryDisable => '关闭';

  @override
  String get recoveryEnableNote => '生成新助记词需要当前密码。之前的助记词（如有）将失效。';

  @override
  String get recoveryDisableNote => '没有助记词，忘记的密码无法找回。';

  @override
  String get recoveryDisabled => '恢复助记词已关闭';

  @override
  String get recoveryPhrase => '恢复助记词';

  @override
  String get recoveryPhraseHint => '12 个单词，用空格分隔';

  @override
  String get recoveryPhraseOnce => '请把这些单词写下来，并与设备分开保存。它们不存在于任何其他地方，也无法再次显示。';

  @override
  String get recoveryCopy => '复制';

  @override
  String get recoveryCopied => '助记词已复制';

  @override
  String get recoverySaved => '我已记下';

  @override
  String get backupServerTitle => '备用服务器';

  @override
  String get backupServerNone => '未选择，没有保存副本';

  @override
  String backupServerSynced(String server, String time) {
    return '$server，副本时间 $time';
  }

  @override
  String backupServerPending(String server) {
    return '$server，副本尚未送达';
  }

  @override
  String get backupServerChoose => '选择';

  @override
  String get backupServerChange => '更改';

  @override
  String get backupServerHelp => '备用服务器保存你账号的加密副本。如果你的服务器消失，可以用密码或助记词恢复账号。';

  @override
  String get backupServerRemove => '停止使用';

  @override
  String get backupServerRemoved => '备用服务器已移除';

  @override
  String backupServerSet(String server) {
    return '副本已发送到 $server';
  }

  @override
  String get backupServerRefused => '此服务器不接受副本';

  @override
  String get moveTitle => '迁移到另一台服务器';

  @override
  String get moveDescription => '地址会变，联系人和群组随你迁移';

  @override
  String get moveOpen => '迁移';

  @override
  String get moveHelp => '账号会以相同的密钥出现在新服务器上。旧服务器和你的联系人会收到签名的迁移记录，群聊会从新地址继续。';

  @override
  String get moveServer => '新服务器';

  @override
  String get moveInviteHint => '如果服务器要求';

  @override
  String get movePasswordHelp => '你的当前密码，在新服务器上保持不变';

  @override
  String get moveSubmit => '迁移';

  @override
  String moveDone(String address) {
    return '完成，你的新地址：$address';
  }

  @override
  String moveDoneOldOffline(String address) {
    return '完成，你的新地址：$address。旧服务器没有响应，新服务器已通知你的联系人';
  }

  @override
  String errorHost(String reason) {
    return '服务器未能启动：$reason';
  }

  @override
  String get hostTitle => '在这台电脑上';

  @override
  String get hostIntro => '服务器在应用打开期间运行，可以有多个。';

  @override
  String get hostCreate => '在本机运行';

  @override
  String get hostCreateHelp => '服务器地址只能选择一次：用户的地址取决于它（名字@地址）。';

  @override
  String get hostName => '名称';

  @override
  String get hostNameHint => '例如：家';

  @override
  String get hostDomainField => '服务器地址';

  @override
  String get hostPort => '端口';

  @override
  String get hostCreateSubmit => '运行';

  @override
  String get hostBadDomain => '地址由拉丁字母和数字组成并带有点，例如 home.lan';

  @override
  String get hostBadPort => '端口是 1024 到 65535 之间的数字';

  @override
  String get hostRunning => '运行中';

  @override
  String get hostStopped => '已停止';

  @override
  String get hostStart => '启动';

  @override
  String get hostStop => '停止';

  @override
  String get hostAccessRelay => '通过互联网';

  @override
  String get hostAccessLocal => '仅我的网络';

  @override
  String get hostRelayHelp =>
      '服务器可通过中继从任何地方访问。中继是一台公共 Koksha 服务器，负责把请求转给你的电脑。无需公网 IP 和域名。地址形如 pc-….中继域名，永不改变。';

  @override
  String get hostRelay => '中继';

  @override
  String get hostRelayFieldHelp => '已启用中继的公共服务器地址';

  @override
  String hostDirectOn(String url) {
    return '经路由器直接访问：$url';
  }

  @override
  String get hostDirectOff => '无法直接访问：路由器没有开放 443 端口，全部经由中继。';

  @override
  String get errorNotRelay => '此服务器不提供中继';

  @override
  String get presenceOnline => '在线';

  @override
  String get presenceOnlinePhone => '手机在线';

  @override
  String get presenceIdle => '离开';

  @override
  String get presenceBusy => '忙碌';

  @override
  String get presenceDnd => '请勿打扰';

  @override
  String presenceLastSeen(String when) {
    return '上次在线：$when';
  }

  @override
  String lastSeenYesterday(String time) {
    return '昨天 $time';
  }

  @override
  String lastSeenDate(String date, String time) {
    return '$date $time';
  }

  @override
  String get statusTitle => '状态';

  @override
  String get statusOnline => '在线';

  @override
  String get statusBusy => '忙碌';

  @override
  String get statusDnd => '请勿打扰';

  @override
  String get statusInvisible => '隐身';

  @override
  String get statusBusyNote => '其他人会看到您正忙';

  @override
  String get statusDndNote => '您不会收到通知';

  @override
  String get statusInvisibleNote => '其他人看到您离线';

  @override
  String statusUntil(String time) {
    return '直到$time';
  }

  @override
  String get statusFor15Minutes => '15 分钟';

  @override
  String get statusFor1Hour => '1 小时';

  @override
  String get statusFor8Hours => '8 小时';

  @override
  String get statusFor24Hours => '24 小时';

  @override
  String get statusFor3Days => '3 天';

  @override
  String get statusForever => '永久';

  @override
  String get statusDescription => '“请勿打扰”会关闭通知。隐身时所有人看到你离线，已读回执也会隐藏。';

  @override
  String get privacyTitle => '隐私';

  @override
  String get privacyShowOnline => '谁能看到我在线';

  @override
  String get privacyShowOnlineDescription => '以及你上次在线的时间。例外可在联系人菜单中设置。';

  @override
  String get privacyShowAll => '我认识的所有人';

  @override
  String get privacyShowContacts => '联系人';

  @override
  String get privacyShowNobody => '没有人';

  @override
  String get privacyReceipts => '已读回执';

  @override
  String get privacyReceiptsDescription => '其他人会看到你已读他们的消息';

  @override
  String get personShowOnline => '始终显示我在线';

  @override
  String get personHideOnline => '从“在线”例外中移除';

  @override
  String get msgRead => '已读';

  @override
  String get msgDelivered => '已发送';

  @override
  String galleryCounter(int n, int total) {
    return '$n / $total';
  }

  @override
  String get fileOpen => '打开';

  @override
  String get audioPlay => '播放';

  @override
  String get audioPause => '暂停';

  @override
  String get playbackPrevious => '上一条';

  @override
  String get playbackNext => '下一条';

  @override
  String get playbackSpeed => '速度';

  @override
  String get playbackVoice => '语音';

  @override
  String get playbackOpen => '转到消息';

  @override
  String playbackTimes(double times) {
    final intl.NumberFormat timesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String timesString = timesNumberFormat.format(times);

    return '$timesString×';
  }

  @override
  String get attachTitle => '发送文件';

  @override
  String get attachCaption => '说明';

  @override
  String get attachSend => '发送';

  @override
  String get attachRemove => '移除';

  @override
  String get sendSilent => '静默发送';

  @override
  String get sendSchedule => '定时发送…';

  @override
  String get sendDisappearing => '阅后即焚消息…';

  @override
  String get scheduleInHour => '1 小时后';

  @override
  String get scheduleTonight => '今天 20:00';

  @override
  String get scheduleTomorrow => '明天 9:00';

  @override
  String get schedulePick => '选择日期和时间…';

  @override
  String get scheduleInPast => '该时间已过';

  @override
  String scheduleDone(String when) {
    return '将于 $when 发送';
  }

  @override
  String get scheduledTitle => '定时消息';

  @override
  String scheduledCount(int count) {
    return '定时：$count';
  }

  @override
  String get scheduledCancel => '取消发送';

  @override
  String get scheduledUnreadable => '消息';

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
    return '$n 分钟';
  }

  @override
  String durHours(int n) {
    return '$n 小时';
  }

  @override
  String get msgDisappearing => '阅后即焚消息';

  @override
  String msgDisappearsAfter(String time) {
    return '阅读后 $time 消失';
  }

  @override
  String msgDisappearsIn(String time) {
    return '$time 后消失';
  }

  @override
  String get msgDisappeared => '消息已消失';

  @override
  String get msgSilent => '静默';

  @override
  String get composerEmoji => '表情和贴纸';

  @override
  String get emojiSearch => '搜索表情';

  @override
  String get panelEmoji => '表情';

  @override
  String get panelStickers => '贴纸';

  @override
  String get stickerNewPack => '新建贴纸包';

  @override
  String get stickerPackName => '贴纸包名称';

  @override
  String get stickerPickImages => '添加图片';

  @override
  String get stickerHint => 'PNG、WebP 或 GIF，每张不超过 512 KB，每包最多 120 张';

  @override
  String get stickerCreate => '创建';

  @override
  String get stickerSave => '保存';

  @override
  String get stickerEditPack => '编辑贴纸包';

  @override
  String get stickerRemovePack => '移除贴纸包';

  @override
  String get stickerDeletePack => '彻底删除';

  @override
  String stickerDeletePackTitle(String name) {
    return '彻底删除贴纸包“$name”？';
  }

  @override
  String get stickerDeletePackText =>
      '贴纸包及其文件将从服务器删除。已发送的贴纸将不再显示，添加了该贴纸包的人也一样。';

  @override
  String get stickerRemove => '移除贴纸';

  @override
  String stickerAddPack(String name) {
    return '添加贴纸包“$name”';
  }

  @override
  String get stickerImporting => '正在添加贴纸';

  @override
  String get stickerImportPaused => '服务器要求稍作等待。请稍后重试：已上传的贴纸会保留';

  @override
  String stickerImported(int done, int total) {
    return '$done / $total';
  }

  @override
  String stickerAdded(String name) {
    return '贴纸包“$name”已添加';
  }

  @override
  String get stickerHave => '你已有这个贴纸包';

  @override
  String get stickerNoPacks => '还没有贴纸包。自己创建一个，或从收到的贴纸添加。';

  @override
  String stickerCount(int count) {
    return '贴纸：$count';
  }

  @override
  String get msgSticker => '贴纸';

  @override
  String get youtubeOpen => '在 YouTube 上打开';

  @override
  String get navSpaces => '服务器';

  @override
  String get spacesTitle => '服务器';

  @override
  String get spacesEmpty => '还没有服务器。自己创建一个，或通过邀请链接加入。';

  @override
  String get spaceNew => '新建服务器';

  @override
  String get spaceNewHint => '初始带有“general”和“Voice”两个频道。用链接邀请朋友。';

  @override
  String get spaceName => '名称';

  @override
  String get spaceCreate => '创建';

  @override
  String get spaceJoin => '通过邀请加入';

  @override
  String get spaceJoinLink => '邀请链接';

  @override
  String get spaceJoinAction => '加入';

  @override
  String spaceJoinAsk(String server) {
    return '你被邀请加入服务器 $server。要加入吗？';
  }

  @override
  String get spaceJoinBadLink => '这不是带频道的服务器的邀请';

  @override
  String get spaceJoinBadCode => '邀请已过期或有误';

  @override
  String get spaceInvite => '邀请';

  @override
  String get spaceInviteText => '把链接发给朋友：即使你们不是联系人，对方也能加入服务器。';

  @override
  String get spaceInviteCopy => '复制';

  @override
  String get spaceInviteCopied => '链接已复制';

  @override
  String get spaceInviteRenew => '新链接';

  @override
  String get spaceInviteRenewed => '之前的链接已失效';

  @override
  String get spaceRename => '重命名服务器';

  @override
  String get spaceLeave => '退出服务器';

  @override
  String spaceLeaveAsk(String name) {
    return '退出服务器“$name”？只有收到新邀请才能重新加入。';
  }

  @override
  String get spaceMembers => '服务器成员';

  @override
  String get spaceAdminOnly => '只有服务器管理员可以这样做';

  @override
  String get spacePickChannel => '请选择频道';

  @override
  String get channelNew => '新建频道';

  @override
  String get channelName => '频道名称';

  @override
  String get channelVoice => '语音频道';

  @override
  String get channelPrivate => '私密：仅所选成员和管理员';

  @override
  String get channelUp => '上移';

  @override
  String get channelDown => '下移';

  @override
  String get channelRename => '重命名频道';

  @override
  String get channelSave => '保存';

  @override
  String get channelVoiceHint => '语音频道：按通话按钮加入';

  @override
  String get callWatch => '观看';

  @override
  String get callUnwatch => '停止观看';

  @override
  String get callVolume => '音量';

  @override
  String callVolumePercent(int value) {
    return '$value%';
  }

  @override
  String get callVolumeReset => '重置';

  @override
  String get callBoard => '白板';

  @override
  String get callBoardOpen => '打开白板';

  @override
  String get callBoardClose => '关闭白板';

  @override
  String get callDraw => '绘画';

  @override
  String get callDrawStop => '停止绘画';

  @override
  String get callDrawUndo => '撤销我的上一步操作（Ctrl+Z）';

  @override
  String get callDrawClear => '为所有人清除全部';

  @override
  String get drawPen => '钢笔：线条会保留';

  @override
  String get drawMarker => '马克笔：宽而半透明的线条';

  @override
  String get drawLine => '直线';

  @override
  String get drawArrow => '箭头';

  @override
  String get drawRect => '矩形';

  @override
  String get drawEllipse => '椭圆';

  @override
  String get drawEraser => '橡皮擦：擦除划过的内容（锁定的内容会保留）';

  @override
  String get callRecord => '录制';

  @override
  String get callRecordAsking => '正在征求参与者同意…';

  @override
  String callRecordForbidden(String names) {
    return '禁止录制：$names';
  }

  @override
  String get callRecordUnsupported => '目前只有 Windows 版应用可以录制通话';

  @override
  String get callRecording => '正在录制';

  @override
  String callRecordingBy(String names) {
    return '正在录制：$names';
  }

  @override
  String callRecordAsk(String name) {
    return '$name 想录制通话';
  }

  @override
  String callRecordAskVoice(String name) {
    return '$name 正在录制直播。可以录下你的声音吗？';
  }

  @override
  String get callRecordAllow => '允许';

  @override
  String get callRecordDeny => '禁止';

  @override
  String get callRecordSaved => '录音已保存：下载 → KokshaDownloads → Recordings';

  @override
  String callRecordStoppedBy(String name) {
    return '$name 禁止录制，因此录制已停止并保存';
  }

  @override
  String get callRecordDeclined => '并非所有人都同意录制';

  @override
  String get callRecordFailed => '无法录制通话';

  @override
  String get privacyNoRec => '禁止录制有我参与的通话';

  @override
  String get privacyNoRecDescription => '你在通话中时，其他人无法录制';

  @override
  String get errorRecord => '通话录制失败';

  @override
  String get callControl => '控制';

  @override
  String get callControlStop => '停止控制';

  @override
  String get callControlWaiting => '等待许可…';

  @override
  String callControlAsk(String name) {
    return '$name 想控制你的屏幕';
  }

  @override
  String get callControlAllow => '允许';

  @override
  String get callControlDeny => '禁止';

  @override
  String callControlledBy(String name) {
    return '$name 正在控制你的屏幕';
  }

  @override
  String callControllingHint(String name) {
    return '你正在控制屏幕：$name';
  }

  @override
  String get callControlRevoke => '停止';

  @override
  String callControlDenied(String name) {
    return '$name 未允许控制';
  }

  @override
  String callControlUnsupported(String name) {
    return '$name 不支持被控制（目前仅限 Windows 版应用）';
  }

  @override
  String callControlTimeout(String name) {
    return '$name 没有回应';
  }

  @override
  String get callControlEnded => '控制已结束';

  @override
  String get callMini => '置顶小窗口';

  @override
  String get callMiniExit => '恢复窗口';

  @override
  String get commonDone => '完成';

  @override
  String get themeEditor => '主题编辑器';

  @override
  String get themeEditorDescription => '单独调整每种颜色和圆角';

  @override
  String get themeEditorChanged => '主题已修改：你的改动叠加在所选主题之上';

  @override
  String get themeEditorOpen => '打开';

  @override
  String get themeGroupSurfaces => '背景和面板';

  @override
  String get themeGroupText => '文字';

  @override
  String get themeGroupAccent => '按钮、链接和选中项';

  @override
  String get themeGroupStates => '状态和提示';

  @override
  String get themeColorBackground => '窗口背景';

  @override
  String get themeColorSurface => '面板和卡片';

  @override
  String get themeColorSurfaceRaised => '输入框、菜单、按钮';

  @override
  String get themeColorHover => '悬停';

  @override
  String get themeColorActive => '选中的行';

  @override
  String get themeColorBorder => '边框';

  @override
  String get themeColorBorderStrong => '明显的边框';

  @override
  String get themeColorText => '文字';

  @override
  String get themeColorTextStrong => '标题';

  @override
  String get themeColorTextMuted => '说明文字';

  @override
  String get themeColorTextFaint => '提示';

  @override
  String get themeColorLink => '链接';

  @override
  String get themeColorAccent => '强调色';

  @override
  String get themeColorAccentHover => '悬停时的强调色';

  @override
  String get themeColorOnAccent => '强调色上的文字';

  @override
  String get themeColorSuccess => '成功';

  @override
  String get themeColorDanger => '危险';

  @override
  String get themeColorWarning => '警告';

  @override
  String get themeColorReset => '恢复主题颜色';

  @override
  String get themeRadius => '圆角';

  @override
  String get themeTextScale => '文字大小';

  @override
  String get themeCopy => '复制主题';

  @override
  String get themeCopied => '主题已复制。可在其他设备上粘贴或发给朋友';

  @override
  String get themePaste => '粘贴主题';

  @override
  String get themePasteInvalid => '剪贴板中没有主题';

  @override
  String get themeResetAll => '全部重置';

  @override
  String get colorHue => '色相';

  @override
  String get colorSaturation => '饱和度';

  @override
  String get colorBrightness => '亮度';

  @override
  String get settingsSectionStorage => '存储和缓存';

  @override
  String get settingCacheLimit => '本设备上的文件缓存';

  @override
  String get settingCacheLimitDescription =>
      '打开过的图片、音频和文件会以解密形式保存，以免重复下载。超过限制时，最久未打开的会被清除';

  @override
  String get cacheLimitNone => '无限制';

  @override
  String get storageCache => '本设备上的缓存';

  @override
  String storageCacheSize(String size) {
    return '已用：$size';
  }

  @override
  String get storageCounting => '正在计算…';

  @override
  String get storageCacheClear => '清除';

  @override
  String get storageCacheCleared => '缓存已清除';

  @override
  String get storageServer => '我在服务器上的文件';

  @override
  String storageServerUsed(String used) {
    return '已上传：$used';
  }

  @override
  String storageServerUsedOf(String used, String quota) {
    return '已上传：$used / $quota';
  }

  @override
  String get storageServerFailed => '无法查询服务器';

  @override
  String get storageServerFiles => '我的文件';

  @override
  String get storageServerEmpty => '你还没有向此服务器上传过文件';

  @override
  String get storageServerHint => '这里是你上传到自己服务器的所有内容。删除后没有人能再打开该文件，但包含它的消息会保留。';

  @override
  String get storageOrderNewest => '最新优先';

  @override
  String get storageOrderLargest => '最大优先';

  @override
  String storageKindSticker(String emoji) {
    return '贴纸 $emoji';
  }

  @override
  String storageKindPack(String name) {
    return '贴纸包“$name”';
  }

  @override
  String get storageUnknownFile => '无名文件（消息已删除或由其他设备发送）';

  @override
  String storageFileLine(String name, String size, String date) {
    return '$name — $size，$date';
  }

  @override
  String get storageDeleteSelected => '删除所选';

  @override
  String storageDeleteSelectedSize(int count, String size) {
    return '删除所选（$count，$size）';
  }

  @override
  String get storageDeleteTitle => '从服务器删除文件？';

  @override
  String get storageDeleteWarning => '你和其他人都将无法再打开它们。此操作无法撤销。';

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
  String get profileBirthday => '生日';

  @override
  String get profileBirthdayDescription => '不含年份。能看到你资料的人都能看到它；当天你的名字旁会出现蛋糕。';

  @override
  String get profileBirthdayNone => '未填写';

  @override
  String get profileBirthdaySet => '填写';

  @override
  String get profileBirthdayChange => '更改';

  @override
  String get profileBirthdayRemove => '移除';

  @override
  String get profileBirthdayInput => '日和月';

  @override
  String get profileBirthdayHint => '17.04';

  @override
  String get profileBirthdayInvalid => '没有这个日期：请输入日和月，例如 17.04';

  @override
  String get personCardTitle => '个人资料';

  @override
  String get personBirthday => '生日';

  @override
  String get personNoteLabel => '笔记';

  @override
  String get personCommonNone => '没有共同的群组或服务器';

  @override
  String get personCommonFailed => '无法查询';

  @override
  String get personCommonGroup => '群组';

  @override
  String get personCommonSpace => '服务器';

  @override
  String get secretStart => '私密聊天';

  @override
  String secretWith(String name) {
    return '私密：$name';
  }

  @override
  String get secretWaiting => '等待同意';

  @override
  String secretWaitingLong(String name) {
    return '邀请已发送。$name 同意后聊天会打开。';
  }

  @override
  String get secretInvites => '邀请你进行私密聊天';

  @override
  String secretInvite(String name) {
    return '$name 邀请你进行私密聊天。';
  }

  @override
  String get secretInviteShort => '邀请你进行私密聊天';

  @override
  String get secretOpen => '端到端加密，不保存任何内容';

  @override
  String get secretHint => '消息直接在两台设备之间传送，不会保存在任何地方。任何一方关闭聊天或离线时，聊天就会结束。';

  @override
  String get secretClosed => '聊天已关闭';

  @override
  String get secretClosedLong => '私密聊天已关闭，双方的消息都已清除。';

  @override
  String get secretAccept => '打开聊天';

  @override
  String get secretDecline => '拒绝';

  @override
  String get secretCloseChat => '关闭聊天';

  @override
  String get secretCancel => '撤回';

  @override
  String get secretDismiss => '移除';

  @override
  String get secretComposerHint => '私密消息';

  @override
  String get secretTtlOff => '不消失';

  @override
  String secretTtlAfter(String time) {
    return '$time 后消失';
  }

  @override
  String errorP2p(String reason) {
    return '无法直接传输文件：$reason';
  }

  @override
  String get p2pAttachDirect => '直接发送，不上传到服务器';

  @override
  String p2pAttachRow(String size) {
    return '$size · 直传';
  }

  @override
  String get p2pAttachHint => '文件直接从你的设备下载：请保持应用运行，并且不要移动文件。其他人会看到你的 IP 地址。';

  @override
  String p2pFile(String size) {
    return '$size · 直传';
  }

  @override
  String p2pSearching(String size) {
    return '$size · 正在寻找来源';
  }

  @override
  String p2pConnecting(String size) {
    return '$size · 正在连接';
  }

  @override
  String p2pUnreachable(String size) {
    return '$size · 暂时无法直接连接，正在重试';
  }

  @override
  String p2pSpeed(String speed) {
    return '$speed/秒';
  }

  @override
  String p2pProgress(String done, String size, int peers) {
    return '$done / $size · 来源：$peers';
  }

  @override
  String p2pSeeding(String size) {
    return '$size · 正在分享';
  }

  @override
  String p2pUploading(String size, int peers) {
    return '$size · 正在下载的人数：$peers';
  }

  @override
  String p2pFailed(String size) {
    return '$size · 下载失败';
  }

  @override
  String p2pLost(String size) {
    return '$size · 文件已移动或删除';
  }

  @override
  String get p2pDownload => '下载';

  @override
  String get p2pCancel => '停止下载';

  @override
  String get p2pSeedStop => '停止分享';

  @override
  String get p2pSeedStart => '分享';

  @override
  String get windowOpenChat => '在独立窗口中打开';

  @override
  String get windowOpenStream => '独立窗口';

  @override
  String get windowOnTop => '窗口置顶';

  @override
  String get windowOnTopOff => '取消窗口置顶';

  @override
  String get windowReturn => '回到主窗口';

  @override
  String get windowScreenAway => '共享画面在独立窗口中';

  @override
  String get windowCameraAway => '摄像头画面在独立窗口中';

  @override
  String get windowBack => '放回这里';

  @override
  String get themeColorBubbleMine => '我的消息';

  @override
  String get themeColorBubbleTheirs => '他人的消息';

  @override
  String get themeColorBubbleText => '消息文字';

  @override
  String get themeColorBubbleMeta => '他人消息中的时间';

  @override
  String get themeColorBubbleMetaMine => '我的消息中的时间';

  @override
  String get themeColorRead => '“已读”对勾';

  @override
  String get themeColorChatBackground => '聊天背景';

  @override
  String get themeColorOnline => '“在线”文字';

  @override
  String get themeColorSleeping => '“离开”圆点';

  @override
  String get themeColorScroll => '滚动条';

  @override
  String get themeGroupChat => '聊天窗口';

  @override
  String get sideMenu => '菜单';

  @override
  String get sideMenuClose => '关闭菜单';

  @override
  String get sideSearch => '搜索';

  @override
  String get sideCompose => '新建聊天';

  @override
  String get sideNewDm => '新建私聊';

  @override
  String get sideNewGroup => '新建群组';

  @override
  String get sideFindPerson => '查找用户';

  @override
  String get sideCreateGroup => '创建群组';

  @override
  String get sideCreateSpace => '创建服务器';

  @override
  String get sideJoinSpace => '通过邀请加入';

  @override
  String get sideInviteFriend => '邀请朋友';

  @override
  String get sideNight => '夜间模式';

  @override
  String get sideSaved => '收藏夹';

  @override
  String get sideSearchChats => '聊天';

  @override
  String get sideSearchPeople => '用户';

  @override
  String get sideSearchMessages => '消息';

  @override
  String get sideSearchNothing => '未找到任何内容';

  @override
  String get inviteFriendText =>
      '把链接发给朋友：对方用它注册后会立即出现在你的联系人中。如果对方已有账号，链接会直接让你们互相添加。';

  @override
  String inviteFriendMessage(String link) {
    return '在 Koksha 上联系我：$link';
  }

  @override
  String get inviteFriendCopy => '复制邀请';

  @override
  String get inviteFriendCopied => '邀请已复制';

  @override
  String previewMine(String text) {
    return '你：$text';
  }

  @override
  String get dayToday => '今天';

  @override
  String get dayYesterday => '昨天';

  @override
  String dayDate(int day, String month) {
    return '$month$day日';
  }

  @override
  String dayDateYear(int day, String month, int year) {
    return '$year年$month$day日';
  }

  @override
  String get timelineNew => '新消息';

  @override
  String get timelineToBottom => '跳到最新消息';

  @override
  String channelWelcome(String name) {
    return '欢迎来到 #$name';
  }

  @override
  String get channelWelcomeText => '这里是频道的开始。';

  @override
  String composerHintTo(String name) {
    return '给 $name 发消息';
  }

  @override
  String composerHintChannel(String name) {
    return '在 #$name 中发消息';
  }

  @override
  String get composerStickers => '贴纸';

  @override
  String get msgReact => '回应';

  @override
  String get msgReactMore => '其他回应';

  @override
  String get chatMore => '更多';

  @override
  String get roomInfo => '关于群组';

  @override
  String get personInfo => '个人资料';

  @override
  String get channelsText => '文字频道';

  @override
  String get channelsVoice => '语音频道';

  @override
  String get spacesBack => '所有服务器';

  @override
  String get userSettings => '设置';

  @override
  String get spaceMenu => '服务器菜单';

  @override
  String logoutAsk(String address) {
    return '在本设备上退出 $address？其聊天会从设备上清除，下次登录需要密码。';
  }

  @override
  String get settingsLogout => '退出登录';

  @override
  String accountsLogoutConfirm(String address) {
    return '在本设备上退出 $address？聊天仍保留在服务器上，登录时需要密码。';
  }

  @override
  String get authTagline => '朋友之间的聊天应用';

  @override
  String get authLoginSubmit => '登录';

  @override
  String get contactsSearchLabel => '查找用户';

  @override
  String get callSoundOff => '静音共享';

  @override
  String get callSoundOn => '打开声音';

  @override
  String get callFullscreen => '全屏';

  @override
  String get callFullscreenExit => '退出全屏';

  @override
  String get callNobody => '现在这里没有人';

  @override
  String get callJoinAction => '加入';

  @override
  String get voiceConnected => '语音已连接';

  @override
  String get voiceElsewhere => '您正在另一台设备上通话';

  @override
  String get voiceMoveHere => '在此设备上加入';

  @override
  String voiceIn(String name) {
    return '通话：$name';
  }

  @override
  String get voiceChatShow => '语音频道聊天';

  @override
  String get voiceChatHide => '隐藏聊天';

  @override
  String get callExpand => '展开通话';

  @override
  String get callCollapse => '在下方显示消息';

  @override
  String get callChatShow => '显示聊天';

  @override
  String membersOnline(int count) {
    return '在线 — $count';
  }

  @override
  String membersOffline(int count) {
    return '离线 — $count';
  }

  @override
  String get membersExpand => '显示名字列表';

  @override
  String get membersCollapse => '收起为头像';

  @override
  String membersCountOnline(String members, int online) {
    return '$members，$online 人在线';
  }

  @override
  String callYouNamed(String name) {
    return '$name（你）';
  }

  @override
  String get avatarBadFile => '无法打开图片';

  @override
  String get avatarCrop => '裁剪';

  @override
  String get avatarPreview => '预览效果：';

  @override
  String get avatarCropHint => '用鼠标拖动图片，用滚轮或滑块缩放。';

  @override
  String get avatarDone => '完成';

  @override
  String get avatarPick => '上传图片';

  @override
  String get avatarChange => '更换图片';

  @override
  String get avatarRemove => '移除';

  @override
  String get profilePhotoSet => '上传照片';

  @override
  String get profilePhotoChange => '更换照片';

  @override
  String get msgRoomAvatar => '新图片';

  @override
  String roomAvatarBy(String who) {
    return '$who 更换了图片';
  }

  @override
  String get groupEdit => '编辑群组';

  @override
  String get roomPeek => '悄悄阅读';

  @override
  String get peekChip => '悄悄';

  @override
  String get peekHint => '对方不会知道你已读。按一下即可标为已读';

  @override
  String get msgPin => '置顶';

  @override
  String get msgUnpin => '取消置顶';

  @override
  String get msgPinned => '已置顶';

  @override
  String get pinDone => '消息已置顶';

  @override
  String get pinRemoved => '消息已取消置顶';

  @override
  String get pinLimit => '此处只有管理员可以置顶，最多 50 条消息';

  @override
  String get pinTitle => '置顶消息';

  @override
  String pinTitleOf(int n, int count) {
    return '置顶 $n / $count';
  }

  @override
  String get pinsAll => '所有置顶';

  @override
  String get pinsTitle => '置顶消息';

  @override
  String get pinsEmpty => '没有置顶消息。';

  @override
  String get jumpNotFound => '未找到消息';

  @override
  String get accentTitle => '强调色';

  @override
  String get accentDefault => '默认';

  @override
  String get accentCustom => '自定义颜色';

  @override
  String get backdropTitle => '聊天背景';

  @override
  String get callBackdropTitle => '通话背景';

  @override
  String get backdropGradient => '渐变';

  @override
  String get backdropPlain => '纯色';

  @override
  String get backdropDots => '圆点';

  @override
  String get backdropWaves => '条纹';

  @override
  String get backdropImage => '图片';

  @override
  String get backdropPickOther => '选择其他图片';

  @override
  String get backdropColor => '背景颜色';

  @override
  String get backdropLikeTheme => '与主题一致';

  @override
  String get backdropDotsColor => '圆点颜色';

  @override
  String get backdropWavesColor => '条纹颜色';

  @override
  String get backdropMarkStrength => '明显程度';

  @override
  String get gradAccent => '与强调色一致';

  @override
  String get gradSunset => '日落';

  @override
  String get gradSea => '海洋';

  @override
  String get gradFire => '火焰';

  @override
  String get gradNeon => '霓虹';

  @override
  String get gradSummer => '夏日';

  @override
  String get gradGraphite => '石墨';

  @override
  String get gradPeach => '蜜桃';

  @override
  String get gradFirst => '颜色 1';

  @override
  String get gradSecond => '颜色 2';

  @override
  String get gradStrength => '渐变强度';

  @override
  String get fontTitle => '字体';

  @override
  String get fontSystem => '系统';

  @override
  String get bubbleRadiusTitle => '消息圆角';

  @override
  String get compactTitle => '紧凑的聊天列表';

  @override
  String get compactHint => '屏幕上可显示更多聊天';

  @override
  String get appearanceHint => '拖动聊天列表的边缘可调整宽度。外观设置保存在本设备上。';

  @override
  String get appearanceReset => '重置外观';

  @override
  String pixels(int n) {
    return '$n px';
  }

  @override
  String percent(int n) {
    return '$n%';
  }

  @override
  String get secretAttach => '添加文件';

  @override
  String get settingMicrophone => '麦克风';

  @override
  String get settingSpeaker => '音频输出';

  @override
  String get settingCamera => '摄像头';

  @override
  String get deviceDefault => '默认';

  @override
  String get deviceMissing => '所选设备已断开';

  @override
  String get stickersHint => 'PNG、WebP 或 GIF 图片。你可以编辑自己的贴纸包；在聊天中点击贴纸可添加他人的贴纸包。';

  @override
  String get sharedMedia => '媒体';

  @override
  String get sharedFiles => '文件';

  @override
  String get sharedAudio => '音频';

  @override
  String get sharedLinks => '链接';

  @override
  String get sharedEmpty => '这里还没有内容';

  @override
  String get sharedMore => '继续向前查找';

  @override
  String get callSoundOnly => '仅声音';

  @override
  String get spaceInviteWho => '邀请谁';

  @override
  String get settingCallVolume => '通话音量';

  @override
  String get settingMicGain => '麦克风增益';

  @override
  String decibels(String value) {
    return '$value dB';
  }

  @override
  String get micTestTitle => '麦克风音量';

  @override
  String get micListen => '听到自己的声音';

  @override
  String get micListenStop => '停止';

  @override
  String get screenModeTitle => '共享内容';

  @override
  String get screenModeBoth => '视频和声音';

  @override
  String get screenModeVideo => '仅视频';

  @override
  String get screenModeSound => '仅声音';

  @override
  String get screenSoundScreen => '声音：电脑上播放的所有声音，通话除外。';

  @override
  String get screenSoundWindow => '声音：仅此程序。';

  @override
  String get screenVideoOnlyNote => '观看者听不到电脑的声音。';

  @override
  String get callScreenChoose => '选择屏幕或窗口';

  @override
  String get screenQualityTitle => '优先考虑';

  @override
  String get screenQualitySharp => '清晰';

  @override
  String get screenQualitySmooth => '流畅';

  @override
  String get screenQualityEconomy => '节省';

  @override
  String get screenQualitySharpNote => '文字、代码、浏览器、绘画。最高 1440p、30 fps。';

  @override
  String get screenQualitySmoothNote => '游戏和视频。1080p、60 fps。';

  @override
  String get screenQualityEconomyNote => '你或朋友的网络较慢时使用。720p、30 fps。';

  @override
  String get settingOwnPreview => '向我显示自己的直播';

  @override
  String get settingOwnPreviewDescription => '观众始终能看到。关闭后电脑负担更小。';

  @override
  String get ownPreviewHide => '隐藏我的预览';

  @override
  String get ownPreviewHidden => '预览已隐藏';

  @override
  String get ownPreviewHiddenNote => '观众照常看到直播';

  @override
  String get ownPreviewShow => '显示';

  @override
  String get settingCardDecoding => '用显卡解码直播';

  @override
  String get settingCardDecodingDescription => '减轻处理器负担。如果直播画面异常，请关闭。';

  @override
  String get screenCodecTitle => '编解码器';

  @override
  String screenCodecMissing(String name) {
    return '$name（不支持）';
  }

  @override
  String get screenCodecAuto => '自动';

  @override
  String get screenCodecAutoNote => '显卡支持时由显卡编码，否则使用 VP9。';

  @override
  String get screenCodecVp9Note => '相同带宽下更清晰，但占用处理器。';

  @override
  String get screenCodecAv1Note =>
      '更清晰，但仅限直接连接的观众，其他人收到 H.264 或 VP9。如果显卡不支持 AV1 编码，处理器负担会很大。';

  @override
  String get screenCodecH264Note => '显卡支持时由显卡编码。画面略微柔和。';

  @override
  String get screenCodecVp8Note => '兼容性最好，但清晰度最低。';

  @override
  String get screenVideoPause => '关闭画面';

  @override
  String get screenVideoResume => '打开画面';

  @override
  String get screenSoundPause => '关闭声音';

  @override
  String get screenSoundResume => '打开声音';

  @override
  String get screenOptions => '共享控制';

  @override
  String get screenChange => '更改窗口和设置';

  @override
  String get screenChangeTitle => '更改直播';

  @override
  String get screenChangeApply => '应用';

  @override
  String get screenSoundOnlyOf => '仅共享声音';

  @override
  String get screenSoundOnlyMine => '你正在仅共享声音';

  @override
  String get streamSlowMine => '你的网速不足以流畅观看共享';

  @override
  String get streamSlowSharer => '与共享者的连接不佳';

  @override
  String get streamSlowComputer => '共享者的电脑跟不上';

  @override
  String get streamSlowMyComputer => '你的电脑跟不上';

  @override
  String get streamSlowViewer => '已降低画质：有观看者网速较慢';

  @override
  String get streamSlowServer => '通话服务器正被其他直播占用';

  @override
  String get settingDirectStreams => '直连直播';

  @override
  String get settingDirectStreamsDescription =>
      '在个人通话和不超过 5 人的群组中，直播不经过服务器，直接传给对方。参与者可以看到彼此的 IP 地址。';

  @override
  String get settingDirectStreamsBig => '在服务器和大群组中也直连';

  @override
  String get settingDirectStreamsBigDescription =>
      '其他人（包括陌生人）会知道你的 IP 地址，每位观众都会占用分享者的上行带宽。';

  @override
  String get directTitle => '路径';

  @override
  String get directWay => '直连';

  @override
  String get directServer => '通过服务器';

  @override
  String get directWayNote => '不经过服务器，最多 4 位观众。';

  @override
  String get directServerNote => 'IP 地址保持隐藏。';

  @override
  String get directShareTitle => '直连直播？';

  @override
  String directShareText(int speed) {
    return '观众会知道你的 IP 地址，你也会知道他们的。每位观众最多占用 $speed Mbit/s 上行带宽。';
  }

  @override
  String get directWatchTitle => '直连观看？';

  @override
  String directWatchText(String name) {
    return '$name 正在直连直播，不经过服务器。你们会知道彼此的 IP 地址。';
  }

  @override
  String get screenVideoOffByMe => '你已关闭共享的画面';

  @override
  String get screenListen => '收听共享';

  @override
  String get screenUnlisten => '停止收听共享';

  @override
  String get screenVolume => '共享音量';

  @override
  String screenVolumeOf(String name) {
    return '共享：$name';
  }

  @override
  String get callConfirm => '要呼叫吗？';

  @override
  String get callConfirmGroup => '发起群组通话？';

  @override
  String get callConfirmYes => '呼叫';

  @override
  String get cameraTitle => '摄像头';

  @override
  String get cameraQualityTitle => '画质';

  @override
  String get cameraQuality480 => '480p：网络较慢';

  @override
  String get cameraQuality720 => '720p：普通';

  @override
  String get cameraQuality1080 => '1080p：清晰';

  @override
  String get cameraMirror => '镜像我的画面';

  @override
  String get cameraMirrorNote => '其他人看到的是正常画面。';

  @override
  String get cameraTurnOn => '打开摄像头';

  @override
  String get cameraFailed => '无法打开摄像头。可能有其他程序正在使用它。';

  @override
  String get cameraOpening => '正在打开摄像头…';

  @override
  String get cameraOptions => '摄像头设置';

  @override
  String get cameraPreviewAndOn => '预览并打开…';

  @override
  String get micOptions => '麦克风设置';

  @override
  String get micAllSettings => '全部麦克风设置…';

  @override
  String get drawMove => '选择：移动、更改或删除任何绘图';

  @override
  String get drawLaser => '指针：立即消退的光迹';

  @override
  String get drawCurve => '曲线：拉出一条线，用鼠标弯曲后点击';

  @override
  String get drawPoly => '折线：逐点点击；用右键、Esc 或双击结束';

  @override
  String get drawText => '文字：点击、输入并按 Enter';

  @override
  String get drawTextHint => '文字…';

  @override
  String get drawCurveHint => '用鼠标弯曲后点击';

  @override
  String get drawImage => '电脑中的图片';

  @override
  String get drawImageHint => '拖动标出图片位置，或直接点击。按 Esc 取消';

  @override
  String get drawImageFailed => '无法打开图片';

  @override
  String get drawImageNoClipboard => '剪贴板中没有图片';

  @override
  String get drawLock => '锁定：防止误移动或误擦除';

  @override
  String get drawUnlock => '解锁';

  @override
  String get drawResize => '拖动以调整大小';

  @override
  String get drawWidth => '粗细';

  @override
  String get drawAlpha => '不透明度';

  @override
  String get drawTail => '轨迹';

  @override
  String drawTailSeconds(String value) {
    return '$value 秒';
  }

  @override
  String get drawColor => '颜色';

  @override
  String get drawColorCustom => '自定义颜色';

  @override
  String get drawTextEdit => '编辑文字';

  @override
  String get drawFontSans => '常规';

  @override
  String get drawFontRound => '圆体';

  @override
  String get drawFontSerif => '衬线';

  @override
  String get drawFontMono => '等宽';

  @override
  String get drawFontHand => '手写';

  @override
  String get drawFontPoster => '海报';

  @override
  String get drawTextBold => '粗体';

  @override
  String get drawTextSize => '大小';

  @override
  String get drawPlateNone => '无背景';

  @override
  String get drawPlateDark => '深色背景';

  @override
  String get drawPlateLight => '浅色背景';

  @override
  String get drawPlateColor => '背景与文字同色';

  @override
  String get drawBackground => '白板颜色和图案';

  @override
  String get drawPattern => '图案';

  @override
  String get drawPatternNone => '无图案';

  @override
  String get drawPatternDots => '圆点';

  @override
  String get drawPatternGrid => '网格';

  @override
  String get drawPatternLines => '横线';

  @override
  String get drawLook => '颜色和粗细';

  @override
  String get drawImagePaste => '剪贴板中的图片';

  @override
  String get drawSave => '保存绘画';

  @override
  String get drawFade => '自动消失';

  @override
  String get drawMoveHandle => '移动';

  @override
  String get drawSaveSnapshot => '带绘图的截图';

  @override
  String get drawSaveBoard => '带背景的白板';

  @override
  String get drawSaveOnly => '仅绘图';

  @override
  String drawSaveToChat(String what) {
    return '$what：发送到通话聊天';
  }

  @override
  String drawSaveToFile(String what) {
    return '$what：保存为文件';
  }

  @override
  String drawSaved(String path) {
    return '绘画已保存：$path';
  }

  @override
  String get drawSentToChat => '绘画已发送到聊天';

  @override
  String get drawNothingToUndo => '没有可撤销的操作了';

  @override
  String get drawCleared => '已恢复清除的内容';

  @override
  String get drawPerm => '谁可以在我的屏幕上绘画';

  @override
  String get drawPermAll => '所有人';

  @override
  String get drawPermNone => '没有人';

  @override
  String get drawPermSome => '仅所选的人';

  @override
  String get drawForbidden => '共享者已关闭你的绘画权限';

  @override
  String get callRecordCall => '录制通话，录音会发送到聊天';

  @override
  String get callRecordCallAsk => '录制通话，会征求所有人同意';

  @override
  String get callRecordCallStop => '停止录制通话';

  @override
  String callRecordStream(String name) {
    return '录制共享：$name';
  }

  @override
  String get callRecordMine => '录制我的屏幕';

  @override
  String get callRecordStreamStop => '停止录制共享';

  @override
  String get callRecordNoStreams => '现在没有人共享屏幕';

  @override
  String get callRecordingStream => '正在录制共享';

  @override
  String callRecordingStreamBy(String names) {
    return '正在录制共享：$names';
  }

  @override
  String get callRecordSent => '通话录音已发送到聊天';

  @override
  String get windowMinimize => '最小化';

  @override
  String get windowMaximize => '最大化';

  @override
  String get settingMicCompress => '压缩器';

  @override
  String get settingMicCompressDescription => '放大轻声、压低大声：让语音更均匀。';

  @override
  String get settingMicLimiter => '限幅器';

  @override
  String get settingMicLimiterDescription => '喊叫或拍桌子不会震到其他人的耳朵。';

  @override
  String get settingCallSounds => '通话提示音';

  @override
  String get settingCallSoundsDescription => '有人加入或离开时提示，开关麦克风时有咔嗒声。';

  @override
  String get settingNotifyMode => '通知哪些内容';

  @override
  String get notifyAll => '所有消息';

  @override
  String get notifyPersonal => '仅私聊消息';

  @override
  String get notifyOff => '不通知';

  @override
  String get settingMessageSound => '消息提示音';

  @override
  String get settingMessageSoundDescription => '收到新消息时轻声提示。';

  @override
  String get settingNoticeCards => '应用内的消息卡片';

  @override
  String get settingNoticeCardsDescription => '其他聊天的消息会以卡片形式出现在右上角。';

  @override
  String get penPanel => '在屏幕上绘画';

  @override
  String get penStart => '在屏幕上绘画（Ctrl+Shift+D）';

  @override
  String get penStop => '停止在屏幕上绘画';

  @override
  String get penDone => '完成';

  @override
  String get callControlPanel => '屏幕控制';

  @override
  String get controlMouse => '鼠标';

  @override
  String get controlKeyboard => '键盘';

  @override
  String get controlSystem => '系统窗口';

  @override
  String get controlSystemNote =>
      '命令提示符、PowerShell、注册表编辑器、任务管理器以及 Win 组合键保持关闭，可以单独开放。';

  @override
  String controlSystemAsk(String name, String what) {
    return '$name 请求打开：$what';
  }

  @override
  String get controlSystemWarning =>
      '通过系统窗口可以更改或删除您电脑上的任何内容。只有在信任对方并能看到操作时才允许。';

  @override
  String get controlSystemOne => '仅此窗口';

  @override
  String get controlSystemAll => '全部，直到控制结束';

  @override
  String get controlSystemIsClosed => '系统窗口已关闭。';

  @override
  String get controlSystemIsOpen => '系统窗口已开放，直到控制结束。';

  @override
  String controlSystemOneOpen(String what) {
    return '已开放一个窗口：$what。';
  }

  @override
  String controlClosed(String what) {
    return '不可控制：$what';
  }

  @override
  String get controlClosedAsk => '请求权限';

  @override
  String get controlClosedWaiting => '等待回应…';

  @override
  String controlClosedRefused(String what) {
    return '未获权限：$what';
  }

  @override
  String get systemCommandLine => '命令提示符';

  @override
  String get systemPowerShell => 'PowerShell';

  @override
  String get systemTerminal => '终端';

  @override
  String get systemRegistry => '注册表编辑器';

  @override
  String get systemTaskManager => '任务管理器';

  @override
  String get systemManagement => '计算机管理';

  @override
  String get systemRun => '运行';

  @override
  String get systemWinKey => 'Win 组合键';

  @override
  String get controlEmergency => '紧急停止：按两次 Esc 或 Ctrl+Alt+Esc';

  @override
  String get settingsSectionConnection => '连接';

  @override
  String get qualityExcellent => '极好';

  @override
  String get qualityGood => '良好';

  @override
  String get qualityPoor => '较差';

  @override
  String get qualityLost => '连接已断开';

  @override
  String get qualityUnknown => '尚不清楚';

  @override
  String get statVoice => '语音';

  @override
  String get statNoCall => '你不在通话中。加入语音频道后可在此查看延迟和丢包。';

  @override
  String get statPing => '延迟';

  @override
  String get statQuality => '连接质量';

  @override
  String get statLoss => '丢包';

  @override
  String get statJitter => '抖动';

  @override
  String get statCodec => '编解码器';

  @override
  String get statTraffic => '上传 / 下载';

  @override
  String get statVideoOut => '你的视频';

  @override
  String get statVideoIn => '接收的视频';

  @override
  String get statChat => '聊天';

  @override
  String get statState => '状态';

  @override
  String get statConnected => '已连接';

  @override
  String get statReconnecting => '正在重新连接…';

  @override
  String get statServer => '服务器地址';

  @override
  String get statServerSection => '服务器（仅管理员可见）';

  @override
  String get statLoading => '正在查询服务器…';

  @override
  String get statUptime => '运行时间';

  @override
  String get statCpu => '处理器负载';

  @override
  String get statMemory => '内存';

  @override
  String get statMemoryApp => '聊天应用占用';

  @override
  String get statDisk => '磁盘剩余空间';

  @override
  String get statFiles => '聊天中的文件';

  @override
  String get statOnline => '在线 / 通话中';

  @override
  String get statUsers => '用户 / 消息';

  @override
  String get statOpen => '连接统计';

  @override
  String statMs(int ms) {
    return '$ms 毫秒';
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
    return '$d 天 $h 小时 $m 分钟';
  }

  @override
  String get codeTitle => '加密验证码';

  @override
  String get codeHintCall => '与其他人口头核对这些表情。如果所有人的都一样，就只有你们能听到通话。';

  @override
  String get codeHintSecret => '通过其他方式与对方核对这些表情。如果一样，就只有你们两人能看到聊天内容。';

  @override
  String get windowOpenMini => '置于所有程序之上的小窗口';

  @override
  String get callMutedByAdmin => '已被管理员静音';

  @override
  String get callMuteForAll => '对所有人静音';

  @override
  String get callUnmuteForAll => '取消静音';

  @override
  String get leaveCallTitle => '你正在通话中';

  @override
  String get leaveCallText => '切换账号会结束通话。';

  @override
  String get leaveCallStay => '留下';

  @override
  String get leaveCallGo => '离开通话并切换';

  @override
  String floatingSoundOnly(String name) {
    return '$name：仅声音';
  }

  @override
  String get floatingShow => '显示画面';

  @override
  String get floatingHide => '隐藏画面，仅保留声音';

  @override
  String get floatingOpen => '打开通话';

  @override
  String get callLogTitle => '通话';

  @override
  String get callLogNoAnswer => '无人接听';

  @override
  String get callLogMissed => '未接来电';

  @override
  String get callLogOutgoing => '呼出通话';

  @override
  String get callLogIncoming => '来电';

  @override
  String get callLogWithoutMe => '你未参加的通话';

  @override
  String get callLogAgain => '回拨';

  @override
  String durationHours(int h, int m) {
    return '$h 小时 $m 分钟';
  }

  @override
  String durationMinutes(int m, int s) {
    return '$m 分 $s 秒';
  }

  @override
  String durationSeconds(int s) {
    return '$s 秒';
  }

  @override
  String get spellNone => '没有建议';

  @override
  String get spellLearn => '添加到词典';

  @override
  String get fieldCut => '剪切';

  @override
  String get fieldPaste => '粘贴';

  @override
  String get fieldSelectAll => '全选';

  @override
  String get sendSpoiler => '以剧透形式发送';

  @override
  String get ttlCustom => '自定义时间…';

  @override
  String get ttlTitle => '阅后即焚消息';

  @override
  String get ttlHours => '小时';

  @override
  String get ttlMinutes => '分钟';

  @override
  String get ttlSeconds => '秒';

  @override
  String ttlHint(String ttl) {
    return '打开后 $ttl 消失';
  }

  @override
  String get ttlRange => '从 1 秒到 23:59:59';

  @override
  String get ttlDone => '完成';

  @override
  String get scheduledSendNow => '立即发送';

  @override
  String scheduledMore(int count) {
    return '还有 $count 个';
  }

  @override
  String get dropHint => '松开文件即可发送';

  @override
  String get attachSpoiler => '隐藏为剧透';

  @override
  String get attachSpoilerHint => '图片或视频在点击前保持模糊';

  @override
  String get attachDisappearing => '阅后即焚消息';

  @override
  String get attachDisappearingHint => '对方点击打开后开始倒计时';

  @override
  String get imageCopied => '图片已复制';

  @override
  String get imageCopyFailed => '无法复制图片';

  @override
  String get imageCopy => '复制图片';

  @override
  String get fileSaveAs => '保存到下载';

  @override
  String get spoilerHint => '剧透';

  @override
  String get videoSound => '声音';

  @override
  String get videoExpand => '全屏';

  @override
  String get stickerMake => '制作成贴纸';

  @override
  String get stickerCopy => '将贴纸复制到我的贴纸包';

  @override
  String get msgReaders => '已读的人';

  @override
  String msgReadAt(String when) {
    return '$when已读';
  }

  @override
  String get msgNotRead => '尚未读';

  @override
  String get msgReactions => '回应';

  @override
  String whenToday(String time) {
    return '今天 $time';
  }

  @override
  String get readersNone => '还没有人读过';

  @override
  String msgOpenHidden(String ttl) {
    return '点击打开 · $ttl 后消失';
  }

  @override
  String get msgForwardedHidden => '转发的消息';

  @override
  String get draftLabel => '草稿：';

  @override
  String get msgForwardSearch => '搜索聊天';

  @override
  String get msgForwardHide => '隐藏作者';

  @override
  String msgForwardSend(int count) {
    return '转发给 $count 个聊天';
  }

  @override
  String get stickerToPack => '贴纸包';

  @override
  String get stickerEmoji => '表情';

  @override
  String get stickerMakeTitle => '新贴纸';

  @override
  String get stickerPickFirst => '请选择图片';

  @override
  String get stickerBadImage => '无法读取图片';

  @override
  String get stickerPickImage => '选择图片';

  @override
  String get stickerOutline => '白色描边';

  @override
  String get stickerOutlineHint => '最适合透明背景的图片';

  @override
  String get stickerNamePack => '为新贴纸包命名';

  @override
  String get stickerTelegram => '来自 Telegram 的贴纸包';

  @override
  String get stickerTelegramTitle => '来自 Telegram 的贴纸';

  @override
  String get stickerTelegramHint => '粘贴贴纸包链接。其中所有贴纸（包括动态贴纸）都会成为你的贴纸包。';

  @override
  String get stickerTelegramLink => '贴纸包链接';

  @override
  String get stickerTelegramImport => '导入';

  @override
  String get stickerRecent => '最近使用';

  @override
  String get stickerRecentRemove => '从最近使用中移除';

  @override
  String get stickerFavorites => '收藏';

  @override
  String get stickerFavoriteAdd => '添加到收藏';

  @override
  String get stickerFavoriteRemove => '从收藏中移除';

  @override
  String get stickerFavoritesEmpty => '通过贴纸的菜单将其添加到收藏，它们会显示在这里。';

  @override
  String stickerFavoritesFull(int max) {
    return '最多可收藏 $max 张贴纸。请先移除一些再添加。';
  }

  @override
  String get stickerTelegramUpdate => '从 Telegram 更新';

  @override
  String get stickerTelegramUpdated => '贴纸包已更新';

  @override
  String get stickerTelegramSame => 'Telegram 中的贴纸包没有变化';

  @override
  String get stickerAdd => '添加贴纸';

  @override
  String get statusBusyFeminine => '忙碌';

  @override
  String contactRequestTitle(String name) {
    return '联系人请求：$name';
  }

  @override
  String get contactRequestNote => '随请求附上的消息';

  @override
  String get contactRequestNoteHint => '例如：你好，我是同事安娜';

  @override
  String contactRequestNoteLimit(int max) {
    return '选填，最多 $max 个字符';
  }

  @override
  String get contactRequestSend => '发送请求';

  @override
  String get contactAdded => '已添加到联系人';

  @override
  String get contactWants => '想把你添加到联系人';

  @override
  String contactsBlockAsk(String name) {
    return '$name 将无法再给你发消息或呼叫你。可在联系人中取消屏蔽。';
  }

  @override
  String get friendInviteTitle => '联系人邀请';

  @override
  String friendInviteAsk(String address) {
    return '将 $address 添加到联系人？';
  }

  @override
  String get memberMakeAdmin => '设为管理员';

  @override
  String get memberRemoveAdmin => '取消管理员权限';

  @override
  String get memberAllowInvite => '允许邀请';

  @override
  String get memberDenyInvite => '禁止邀请';

  @override
  String get memberAllowChannels => '允许创建频道';

  @override
  String get memberDenyChannels => '禁止创建频道';

  @override
  String get memberKickSpace => '移出服务器';

  @override
  String get memberKickGroup => '移出群组';

  @override
  String get memberKickTitle => '移除成员';

  @override
  String memberKickAsk(String name, String room) {
    return '将 $name 移出“$room”？';
  }

  @override
  String get memberKick => '移除';

  @override
  String get roleInviter => '可以邀请';

  @override
  String get roleChannelMaker => '可以创建频道';

  @override
  String get deletePasswordNeeded => '请输入你的账号密码';

  @override
  String get deletePasswordWrong => '密码错误';

  @override
  String get deletePassword => '账号密码';

  @override
  String get deleteForbidden => '只有所有者可以删除';

  @override
  String get deleteGroup => '删除群组';

  @override
  String get deleteSpace => '删除服务器';

  @override
  String get deleteChannel => '删除频道';

  @override
  String get deleteChat => '删除聊天';

  @override
  String get deleteAction => '删除';

  @override
  String deleteGroupAsk(String name) {
    return '群组“$name”及其所有消息将对所有成员消失。此操作无法撤销。';
  }

  @override
  String deleteSpaceAsk(String name) {
    return '服务器“$name”及其所有频道和消息将对所有成员消失。此操作无法撤销。';
  }

  @override
  String deleteChannelAsk(String name) {
    return '频道“$name”及其消息将对所有人消失。此操作无法撤销。';
  }

  @override
  String deleteChatAsk(String name) {
    return '删除与 $name 的聊天？它会从你的所有设备上消失。';
  }

  @override
  String deleteForBoth(String name) {
    return '同时为 $name 删除';
  }

  @override
  String groupLeaveAsk(String name) {
    return '退出群组“$name”？只有再次被添加才能回来。';
  }

  @override
  String roomDeletedBy(String who, String title) {
    return '$who：聊天“$title”已删除';
  }

  @override
  String birthdayTodayHint(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '🎂 今天过生日的有：$names！',
    );
    return '$_temp0';
  }

  @override
  String get proposeTitle => '推荐成员';

  @override
  String get proposeText => '你不能向此服务器发出邀请。选择要推荐的人，由所有者或管理员决定。';

  @override
  String get proposeNobody => '你的所有联系人都已在服务器上';

  @override
  String get proposeAction => '推荐';

  @override
  String get proposeDone => '已推荐';

  @override
  String get proposalsTitle => '被推荐的成员';

  @override
  String proposalsCount(int count) {
    return '被推荐的成员：$count';
  }

  @override
  String get proposalsNone => '没有推荐';

  @override
  String proposalBy(String name) {
    return '由 $name 推荐';
  }

  @override
  String spaceMenuProposals(int count) {
    return '服务器菜单 · 推荐：$count';
  }

  @override
  String get channelAccess => '谁能看到频道';

  @override
  String channelAccessOf(String name) {
    return '谁能看到频道“$name”';
  }

  @override
  String get channelAccessHint => '只有管理员和你勾选的人能看到此频道';

  @override
  String get channelAccessNobody => '服务器上目前只有管理员，他们能看到一切';

  @override
  String get personCommonHidden => '此人隐藏了共同的群组和服务器';

  @override
  String get privacyHideCommon => '隐藏共同的群组和服务器';

  @override
  String get privacyHideCommonDescription => '其他人在你的资料中看不到你们共同的群组';

  @override
  String get profileRealName => '名和姓';

  @override
  String get profileRealNameHint => '别人可以通过姓名搜索到你。只有在下方允许后，聊天中才会显示。';

  @override
  String get profileFirstName => '名';

  @override
  String get profileLastName => '姓';

  @override
  String get profileColor => '名字颜色';

  @override
  String get profileColorHint => '在群组和服务器中，你的名字会显示为此颜色';

  @override
  String get profileColorPick => '选择颜色';

  @override
  String get profileColorReset => '恢复默认颜色';

  @override
  String get profileGender => '性别';

  @override
  String get profileGenderHint => '仅自己可见。有些语言据此选择词形。';

  @override
  String get profileGenderNone => '未填写';

  @override
  String get profileGenderMale => '男';

  @override
  String get profileGenderFemale => '女';

  @override
  String trayUnread(String app, int count) {
    return '$app — 未读：$count';
  }

  @override
  String unreadCount(int count) {
    return '未读：$count';
  }

  @override
  String get fileReveal => '在文件夹中显示';

  @override
  String p2pDone(String name) {
    return '文件“$name”已下载';
  }

  @override
  String get mutedTitle => '已静音的聊天';

  @override
  String get mutedEmpty => '所有聊天的通知均已开启。';

  @override
  String get mutedEnable => '开启';

  @override
  String mutedChannel(String space, String channel) {
    return '$space — $channel';
  }

  @override
  String get storageDownloads => '下载';

  @override
  String get storageDownloadsHint => '文件和通话录音保存在这里';

  @override
  String get storageDownloadsOpen => '打开下载文件夹';

  @override
  String get storageFull => '你在服务器上的空间已用完：删除旧文件之前无法发送新文件。';

  @override
  String get storageAlmostFull => '你在服务器上的空间快用完了。请在“我的文件”中删除不需要的内容。';

  @override
  String get storagePlaceAll => '全部位置';

  @override
  String get storagePlaceOther => '贴纸、头像及其他';

  @override
  String get storagePlaceGone => '已不存在的聊天';

  @override
  String storagePlaceSize(String name, String size) {
    return '$name — $size';
  }

  @override
  String get storageFilterAll => '全部';

  @override
  String get storageFilterMedia => '媒体';

  @override
  String get storageFilterFiles => '文件';

  @override
  String get storageOrderOldest => '最旧优先';

  @override
  String get storageNothing => '没有符合此筛选条件的内容。';

  @override
  String storageSelectAll(int count) {
    return '全选（$count）';
  }

  @override
  String get roomStorage => '我在此聊天中的文件';

  @override
  String get logTitle => '应用日志';

  @override
  String get logHint => '启动、连接、通话、错误。不含消息内容，地址已隐藏。仅随您的反馈一起发送。';

  @override
  String get logOpen => '显示日志';

  @override
  String storageAge(String age) {
    String _temp0 = intl.Intl.selectLogic(age, {
      'week': '超过一周',
      'month': '超过一个月',
      'quarter': '超过三个月',
      'year': '超过一年',
      'other': '全部时间',
    });
    return '$_temp0';
  }

  @override
  String get themeGroupSidebar => '左侧的聊天列表';

  @override
  String get themeGroupPanel => '底部面板：个人资料和通话';

  @override
  String get themeGroupBubbles => '消息气泡';

  @override
  String get themeGroupComposer => '消息输入框';

  @override
  String get themeGroupMembers => '右侧的成员';

  @override
  String get themeGroupMenu => '菜单';

  @override
  String get themeGroupWindow => '窗口和设置';

  @override
  String get themeGroupPalette => '通用调色板';

  @override
  String get themeGroupPaletteHint => '这些颜色会同时改变许多地方。若只想改一处，请在上面的分组中查找。';

  @override
  String get themeElSidebar => '聊天列表背景';

  @override
  String get themeElSearch => '搜索框';

  @override
  String get themeElPanel => '面板背景';

  @override
  String get themeElComposer => '消息输入框背景';

  @override
  String get themeElMembers => '成员面板背景';

  @override
  String get themeElMenu => '菜单背景';

  @override
  String get themeElWindow => '窗口背景';

  @override
  String get themeElRowHover => '悬停的聊天';

  @override
  String get themeElRowActive => '选中的聊天';

  @override
  String get themeEditorDone => '完成';

  @override
  String get themeEditorHint => '可以移动和收起此窗口。旁边的应用会立即变化，当前分组着色的位置会显示轮廓。';

  @override
  String get toolExpand => '展开';

  @override
  String get toolCollapse => '收起';

  @override
  String get toolCancel => '关闭而不保存';

  @override
  String get previewButton => '按钮';

  @override
  String get previewLink => '链接';

  @override
  String get previewChatSelected => '选中的聊天';

  @override
  String get previewChatHover => '悬停的聊天';

  @override
  String get previewChat => '普通聊天';

  @override
  String get previewHello => '你好！';

  @override
  String get previewMyName => '我的名字';

  @override
  String get previewName => '安娜';

  @override
  String get previewMessage => '普通消息';

  @override
  String get previewTheirs => '他人的消息';

  @override
  String get previewTyped => '输入的文字';

  @override
  String get previewHint => '空输入框中的提示';

  @override
  String get previewSend => '发送';

  @override
  String get previewMenuItem => '回复';

  @override
  String get previewMenuHover => '复制';

  @override
  String get previewWindowTitle => '窗口标题';

  @override
  String get previewWindowText => '窗口中的文字';

  @override
  String get previewField => '输入框';

  @override
  String get previewMineBubble => '我的消息';

  @override
  String get msgUnselect => '取消选中';

  @override
  String get msgSelectCancel => '取消选择';

  @override
  String get penMouse => '普通鼠标，不绘画（Esc）';

  @override
  String get adminTitle => '服务器管理';

  @override
  String get adminOverview => '负载';

  @override
  String get adminSettings => '设置';

  @override
  String get adminUsers => '用户';

  @override
  String get adminServers => '服务器';

  @override
  String get adminSettingsHint => '保存后服务器会重启，连接会中断几秒钟。域名、HTTPS 和通话需通过安装程序更改。';

  @override
  String get adminSave => '保存';

  @override
  String get adminSaved => '设置已保存';

  @override
  String adminRejected(String reason) {
    return '服务器拒绝了该设置：$reason';
  }

  @override
  String get adminSecretSet => '已设置。输入新值可替换';

  @override
  String get adminUserSearch => '按名字搜索';

  @override
  String get adminIsAdmin => '管理员';

  @override
  String get adminBlocked => '登录已封禁';

  @override
  String adminRegistered(String date) {
    return '自 $date';
  }

  @override
  String get adminGiveRights => '设为服务器管理员';

  @override
  String get adminRemoveRights => '取消管理员权限';

  @override
  String get adminBlock => '封禁登录';

  @override
  String get adminUnblock => '解除登录封禁';

  @override
  String adminBlockTitle(String name) {
    return '封禁 $name 的登录？';
  }

  @override
  String get adminBlockText => '此人将从所有设备上退出，在你解除封禁前无法登录。其聊天会保留。';

  @override
  String get adminServersHint =>
      '服务器之间会自动相互认识。它们会把加密的账号副本交给可靠的服务器保存。如果您有多台服务器，请在每台上将其他服务器设为受信任。';

  @override
  String get adminBackedUp => '有备用副本的用户';

  @override
  String get adminMirrorsHere => '在此为他人保存的副本';

  @override
  String get adminServerDomain => '另一台服务器的域名';

  @override
  String get adminServerAdd => '介绍';

  @override
  String adminServerAdded(String domain) {
    return '服务器 $domain 已添加';
  }

  @override
  String get adminServersEmpty => '还不认识其他服务器';

  @override
  String get adminServerUp => '在线';

  @override
  String adminServerDown(String time) {
    return '已无响应 $time';
  }

  @override
  String get adminServerOpen => '开放注册';

  @override
  String get adminServerMirrors => '保存副本';

  @override
  String get adminServerTelegram => '协助获取贴纸';

  @override
  String get adminServerTrusted => '受信任';

  @override
  String get adminServerTrust => '信任';

  @override
  String get adminServerUntrust => '取消信任';

  @override
  String get adminServerTrustNew => '这是我的服务器，信任它';

  @override
  String adminServerTrustDone(String domain) {
    return '$domain 已设为受信任。信任是单向的，请在对方服务器上也标记此服务器。';
  }

  @override
  String adminServerUntrustDone(String domain) {
    return '$domain 不再受信任';
  }

  @override
  String get backupServerSearching => '还没有合适的服务器，没有保存副本';

  @override
  String get backupServerAuto => '自动选择';

  @override
  String get backupServerAutoOn => '将自动选择备用服务器';

  @override
  String outageNoBackup(String since) {
    return '服务器已无响应 $since。账号没有备用服务器。历史记录仍可查看，新消息会在服务器恢复后发送。';
  }

  @override
  String outageReady(String since, String server) {
    return '服务器已无响应 $since。你可以在备用服务器 $server 上继续。';
  }

  @override
  String outageBackupSilent(String since, String server) {
    return '服务器已无响应 $since，备用服务器 $server 也没有响应。请检查网络。';
  }

  @override
  String get outageMove => '迁移到备用服务器';

  @override
  String get outageMoveTitle => '正在迁移到备用服务器';

  @override
  String outageMoveHelp(String server) {
    return '账号将在 $server 上继续使用。你的联系人会自动得知新地址，之前的聊天仍可在本设备上阅读。请输入当前密码。';
  }

  @override
  String get outageNoCopy => '此服务器没有该账号的副本';

  @override
  String get chatArchived => '来自之前服务器的聊天，仅供阅读。';

  @override
  String get setName => '服务器名称';

  @override
  String get setNameHelp => '用户可以看到它。';

  @override
  String get setRegistration => '注册';

  @override
  String get setRegistrationHelp => '谁可以在服务器上创建账号。';

  @override
  String get setInvite => '服务器代码';

  @override
  String get setInviteHelp => '首个账号用它注册，其他人通过一次性邀请加入。';

  @override
  String get setFileMax => '最大文件，MB';

  @override
  String get setFileMaxHelp => '更大的文件会在用户之间直接传输。';

  @override
  String get setFileQuota => '每人空间，MB';

  @override
  String get setFileQuotaHelp => '每人最多可上传的文件总量。0 表示不限制。';

  @override
  String get setDiskReserve => '保留的磁盘空间，MB';

  @override
  String get setDiskReserveHelp => '剩余空间低于此值时不再接收新文件，消息仍可正常使用。0 表示不保留。';

  @override
  String get setStun => 'STUN 服务器';

  @override
  String get setStunHelp => '帮助直接传输文件，格式为 host:port，以逗号分隔。留空：仅限局域网。';

  @override
  String get setAdmins => '服务器管理员';

  @override
  String get setAdminsHelp => '名字以逗号分隔。留空：第一个注册的用户。';

  @override
  String get setTelegramToken => 'Telegram 机器人令牌';

  @override
  String get setTelegramTokenHelp => '允许通过链接导入贴纸包。可从 @BotFather 获取令牌。';

  @override
  String get setTelegramProxy => 'Telegram 代理';

  @override
  String get setTelegramProxyHelp =>
      '当服务器无法访问 Telegram 时使用：socks5h://host:port 或 http://host:port。';

  @override
  String get setTelegramShare => '为其他服务器提供贴纸';

  @override
  String get setTelegramShareHelp => '为无法访问 Telegram 的服务器下载贴纸包。';

  @override
  String get setSeeds => '最初认识的服务器';

  @override
  String get setSeedsHelp => '服务器通过它们认识其他服务器。域名以逗号分隔。';

  @override
  String get setFederation => '与其他服务器连接';

  @override
  String get setFederationHelp => '关闭后只能在本服务器内聊天。';

  @override
  String get setFederationDeny => '禁止的服务器';

  @override
  String get setFederationDenyHelp => '域名以逗号分隔。';

  @override
  String get setFederationAllow => '仅限这些服务器';

  @override
  String get setFederationAllowHelp => '如不为空，则只与它们连接。域名以逗号分隔。';

  @override
  String get setTrusted => '受信任的服务器';

  @override
  String get setTrustedHelp =>
      '您的其他服务器。受信任的服务器之间没有请求数量限制，优先用于保存备份副本，并共享 Telegram 贴纸。请在它们上面也填写此服务器。域名以逗号分隔。';

  @override
  String get setFederationPeers => '显示已知服务器';

  @override
  String get setFederationPeersHelp => '帮助其他服务器和新用户找到网络。';

  @override
  String get setMirrors => '保存其他账号的副本';

  @override
  String get setMirrorsHelp => '本服务器将成为其他服务器用户的备用服务器。副本是加密的。';

  @override
  String get setRelay => '家用电脑中继';

  @override
  String get setRelayHelp => '让运行在家用电脑上的服务器可从互联网访问。';

  @override
  String get setRelayDomain => '中继域名';

  @override
  String get setRelayDomainHelp => '留空：服务器的域名。';

  @override
  String get setRelayMax => '通过中继的服务器数';

  @override
  String get setRelayMaxHelp => '可以同时工作的家用服务器数量。';

  @override
  String get setDirectory => '开放服务器列表';

  @override
  String get setDirectoryHelp => '发布开放注册的服务器的签名列表。';

  @override
  String get setReportsTo => '谁接收反馈';

  @override
  String get setReportsToHelp =>
      '此服务器上的名字，或 名字@域名 形式的地址。这里的每个人都可以给此人写信，只有此人能阅读反馈。留空：反馈只能保存为文件。';

  @override
  String get setCallMbit => '通话带宽，Mbit/s';

  @override
  String get setCallMbitHelp => '经过服务器的直播共享此带宽，并在占满之前降低画质。0：不限制。';

  @override
  String get setExtensions => '扩展目录';

  @override
  String get setExtensionsHelp => '用户在这里向所有人发布自己的扩展。';

  @override
  String get languageTitle => '语言';

  @override
  String get languageSystem => '跟随系统';

  @override
  String get languagePick => '选择你的语言';

  @override
  String get serversImageHelper => '留空则使用现成的服务器';

  @override
  String get languageName => '简体中文';

  @override
  String get languageContinue => '继续';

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
    return '“$text”';
  }

  @override
  String get inviteOnceText => '每个链接只供一人使用：对方用它注册后会立即出现在你的联系人中。你邀请的人不能再邀请别人。';

  @override
  String get inviteOnceAdminText =>
      '每个链接只供一人使用：对方用它注册后会立即出现在你的联系人中。你邀请的人也能这样邀请别人，但他们的客人不能。';

  @override
  String get inviteOnceCreate => '创建一次性链接';

  @override
  String get inviteOnceUnused => '尚未使用';

  @override
  String get inviteOnceDelete => '作废链接';

  @override
  String get inviteOnceLimit => '未使用的链接太多，请作废不需要的';

  @override
  String get inviteContactText =>
      '如果朋友已有账号，链接会让你们互相添加。只有管理员和管理员邀请的人才能邀请新人加入此服务器。';

  @override
  String updateTitle(String version) {
    return '新版本 $version 可用';
  }

  @override
  String updateText(String version) {
    return '当前版本为 $version。更新不到一分钟，应用会自动重启。';
  }

  @override
  String get updateCall => '你正在通话，更新会中断通话。';

  @override
  String get updateLater => '运行当前版本';

  @override
  String get updateNow => '更新';

  @override
  String updateDownloading(int percent) {
    return '正在下载：$percent%';
  }

  @override
  String updateBar(String version) {
    return '有新版本 $version';
  }

  @override
  String get updateCheck => '检查更新';

  @override
  String get updateChecking => '正在检查更新…';

  @override
  String get updateLatest => '已是最新版本';

  @override
  String updateVersion(String version) {
    return '版本 $version';
  }

  @override
  String get updateFailed => '更新失败。请重试，或从网站下载新版本并解压覆盖当前版本。';

  @override
  String get updateOpenPage => '打开网站';

  @override
  String get pickTitle => '何时发送';

  @override
  String get pickTime => '时间';

  @override
  String get pickTimeWrong => '例如 18:30';

  @override
  String get settingHighPassSlope => '滤除陡度';

  @override
  String hertz(String value) {
    return '$value Hz';
  }

  @override
  String milliseconds(String value) {
    return '$value 毫秒';
  }

  @override
  String get settingMicEq => '均衡器';

  @override
  String get settingMicEqDescription => '显示麦克风当前拾取的频率，并可压低不需要的部分。';

  @override
  String get micEqSound => '麦克风';

  @override
  String get micEqResult => '其他人听到的';

  @override
  String get micEqNoise => '持续噪音';

  @override
  String get micEqHint => '点击图表添加控制点并拖动：向下减弱该频率，向上增强。在点上滚动滚轮可调整宽度，双击可移除。';

  @override
  String get micEqWidth => '宽度';

  @override
  String get micEqRemove => '移除该点';

  @override
  String get micEqClear => '移除所有点';

  @override
  String get addressCopied => '地址已复制';

  @override
  String get profilePhoto => '头像';

  @override
  String get profileNickname => '昵称';

  @override
  String get profileNicknameEmoji => '添加表情';

  @override
  String get profileShowRealName => '显示姓名';

  @override
  String get profileShowRealNameHint => '所有人都能看到：聊天、群组和搜索中。';

  @override
  String get profileNameLook => '名称样式';

  @override
  String get profileNamePreview => '其他人看到';

  @override
  String get settingsSectionHotkeys => '快捷键';

  @override
  String get hotkeysNote => '输入文字时，单独的字母或数字不起作用。';

  @override
  String get hotkeysShareNote =>
      '带 Ctrl 或 Alt 的组合键以及 F1–F12 在其他程序上方也有效：通话中的语音和直播，共享屏幕时的绘图，系统类始终有效。';

  @override
  String get hotkeyNone => '未设置';

  @override
  String get hotkeyPress => '请按一个键…';

  @override
  String get hotkeyRemove => '移除按键';

  @override
  String get hotkeyHold => '按住时';

  @override
  String get hotkeyToggle => '开关切换';

  @override
  String get hotkeysModeNote =>
      '按键可以在按住时生效，也可以作为开关。按住麦克风键时状态相反：关闭的麦克风会开启，直到松开。';

  @override
  String get stickerSend => '发送';

  @override
  String get peopleAdd => '添加成员';

  @override
  String get peopleAdded => '已添加';

  @override
  String get peopleAllInside => '你的所有联系人都已在这里';

  @override
  String get peopleNoContacts => '你还没有联系人';

  @override
  String get peopleFromContacts => '从联系人中';

  @override
  String get peopleByLink => '通过链接';

  @override
  String get accountDeletedName => '已注销账号';

  @override
  String get chatPeerDeleted => '该账号已注销，聊天仅可查看。';

  @override
  String get accountDelete => '注销账号';

  @override
  String get accountDeleteHint => '在所有设备上永久注销，无法恢复。';

  @override
  String accountDeleteText(String address) {
    return '你的个人资料、联系人、设置、密钥和收藏消息都会被清除，$address 这个名字也不能再被任何人使用。\n\n其他人仍保留与你的聊天，但无法再发送消息。你的群组和服务器将转交给高级管理员，若没有则交给最早加入的成员；没有其他人的会被删除。';
  }

  @override
  String get accountDeleteErase => '同时为所有人清除我的全部消息和文件';

  @override
  String get accountDeleteEraseHint =>
      '否则它们会以“已注销账号”的名义保留。当前离线的服务器会在恢复后执行。他人已保存到电脑的内容不受影响。';

  @override
  String get accountDeleteOld => '服务器版本过旧，不支持此操作。请先更新。';

  @override
  String get callToGrid => '缩小到网格';

  @override
  String get callSideBySide => '并排显示';

  @override
  String get callStripHide => '隐藏其他';

  @override
  String get callStripShow => '显示其他';

  @override
  String get spaceInviteTitle => '服务器邀请';

  @override
  String get spaceInviteOpen => '打开服务器';

  @override
  String get spaceInviteSent => '邀请已发送';

  @override
  String proposalForward(String name) {
    return '你不认识此人，邀请已发给 $name，可由其转发';
  }

  @override
  String get msgSelectText => '选择文本';

  @override
  String get attachMedia => '照片或视频';

  @override
  String get attachFile => '文件';

  @override
  String get callChannel => '当前通话';

  @override
  String get voiceRecord => '录制语音消息';

  @override
  String get voiceNoMicrophone => '麦克风无法使用。请检查它是否已连接，以及是否允许应用使用。';

  @override
  String get voiceTextShow => '转文字';

  @override
  String get voiceTextHide => '隐藏';

  @override
  String get voiceTextReading => '正在转为文字…';

  @override
  String get voiceTextNone => '（未识别到语音）';

  @override
  String speechDownloading(String done, String size) {
    return '正在下载语音识别，$done / $size';
  }

  @override
  String get speechDownloadFailed => '语音识别下载失败。请检查网络后重试。';

  @override
  String get settingsSectionVoiceMessages => '语音消息';

  @override
  String get settingShowVoiceText => '立即显示文字';

  @override
  String get settingShowVoiceTextDescription => '打开聊天时，语音消息会转为文字。';

  @override
  String get speechTitle => '语音识别';

  @override
  String speechHere(String size) {
    return '已下载，$size。';
  }

  @override
  String speechLater(String size) {
    return '尚未下载。首次转文字时自动下载，$size。';
  }

  @override
  String get speechNote => '文字在您的设备上生成：录音不会发送到任何地方，对方也不会知道。支持俄语、乌克兰语和英语。';

  @override
  String get videoNote => '视频消息';

  @override
  String get videoNoteRecord => '录制视频消息';

  @override
  String get videoNoteStart => '开始录制';

  @override
  String get videoNoteStop => '停止';

  @override
  String get videoNoteAgain => '重新录制';

  @override
  String videoNoteUpTo(String time) {
    return '最长 $time';
  }

  @override
  String get videoNoteIdle => '尚未开始录制';

  @override
  String get videoNoteGoing => '正在录制';

  @override
  String get videoNoteCheck => '发送前请查看';

  @override
  String get videoNoteFailed => '无法录制视频。请检查摄像头和麦克风。';

  @override
  String get sharedVoice => '语音';

  @override
  String get voiceMessage => '语音消息';

  @override
  String get voiceHold => '按住录音，松开后可试听并发送';

  @override
  String get voiceSlide => '左滑：取消';

  @override
  String get voiceDenied => '请在手机设置中允许使用麦克风';

  @override
  String get attachCamera => '相机';

  @override
  String get settingStayConnected => '关闭后保持连接';

  @override
  String get settingStayConnectedDescription =>
      '即使 Koksha 已关闭，也能收到消息和通话。系统会显示一条静音通知，电量消耗会稍快一些。';

  @override
  String get connectionActive => 'Koksha 已连接';

  @override
  String get connectionChannel => '连接';

  @override
  String get ringChannel => '来电';

  @override
  String get micCalWeak => '麦克风音量很小。Koksha 会将其放大，但在系统设置或声卡上调高电平，声音会更干净。';

  @override
  String get micCalOverload => '麦克风音量过大，声音失真。请在系统设置或声卡上调低电平，然后重新校准。';

  @override
  String get chatSearch => '在此聊天中搜索';

  @override
  String get chatSearchOlder => '较早的结果';

  @override
  String get chatSearchNewer => '较新的结果';

  @override
  String get chatSearchList => '全部结果';

  @override
  String get chatSearchFromAnyone => '发送者：任何人';

  @override
  String chatSearchFrom(String name) {
    return '发送者：$name';
  }

  @override
  String get chatSearchSender => '谁的消息';

  @override
  String get chatSearchAnyone => '任何人';

  @override
  String get chatSearchAnyDate => '任何日期';

  @override
  String get chatSearchDates => '哪些日期的消息';

  @override
  String get chatSearchDatesHint => '点按一天，或第一天和最后一天。';

  @override
  String get chatSearchFailed => '无法查看更早的消息。';

  @override
  String chatSearchCount(int index, String count) {
    return '$index / $count';
  }

  @override
  String get chatMedia => '媒体和文件';

  @override
  String get chatMediaTitle => '媒体、文件和链接';

  @override
  String updateTextPhone(String version, String size) {
    return '当前版本为 $version。将下载 $size，然后 Android 会询问是否安装。';
  }

  @override
  String get updateFailedPhone => '更新失败。请重试，或从网站下载新版本。';

  @override
  String get settingsAdvanced => '高级设置';

  @override
  String get settingMicDeessDescription => '减弱刺耳的齿音，声音的其他部分保持不变。';

  @override
  String get micSampleRecord => '录制样本';

  @override
  String get micSampleAgain => '重新录制样本';

  @override
  String get micSampleRecording => '像通话时那样说 10 秒：先用平常的声音，再低声说一句，最后大声说一句。';

  @override
  String get micSampleBroken => '无法播放样本，请重新录制。';

  @override
  String get micPresetStop => '停止';

  @override
  String get micPresetNatural => '自然';

  @override
  String get micPresetEven => '均衡';

  @override
  String get micPresetStudio => '电台主播';

  @override
  String get micPresetNoisy => '嘈杂房间';

  @override
  String get startFailed => 'Koksha 无法启动';

  @override
  String startFailedText(String file) {
    return '请直接覆盖安装最新版本，账号和聊天记录会保留。如果仍无法启动，原因记录在日志中：$file';
  }

  @override
  String get rackModuleOn => '开启';

  @override
  String get rackModuleOff => '关闭';

  @override
  String get rackPreset => '预设';

  @override
  String get rackPresetChanged => '手动修改';

  @override
  String get rackPresetClean => '从零开始';

  @override
  String get rackPresetSave => '另存为预设';

  @override
  String get rackPresetName => '预设名称';

  @override
  String get rackPresetDelete => '删除预设';

  @override
  String get rackSave => '保存';

  @override
  String get rackCompare => '比较两个版本';

  @override
  String get rackSamplePlay => '播放我的样本';

  @override
  String get rackSampleNote => '样本按当前的处理播放，每个改动都能立刻听到。它只保存在这台电脑上。';

  @override
  String get rackInput => '输入';

  @override
  String get rackOutput => '输出';

  @override
  String rackDelay(String value) {
    return '处理增加 $value 延迟。';
  }

  @override
  String get rackGate => '噪声门';

  @override
  String get rackGateNote => '低于阈值（上方音量条上的标记）时麦克风会变小声。';

  @override
  String get rackDeesser => '齿音消除';

  @override
  String get rackThreshold => '阈值';

  @override
  String get rackReduce => '衰减';

  @override
  String get rackSilence => '静音';

  @override
  String get rackHold => '保持';

  @override
  String get rackAttack => '启动';

  @override
  String get rackRelease => '释放';

  @override
  String get rackRatio => '比率';

  @override
  String get rackKnee => '拐点';

  @override
  String get rackMakeup => '补偿';

  @override
  String get rackCeiling => '上限';

  @override
  String get rackFrequency => '频率';

  @override
  String get extTitle => '扩展';

  @override
  String get extHint => '改变 Koksha 外观和行为的小程序。每个扩展独立运行，只能做您允许的事。';

  @override
  String get extOfficial => '官方';

  @override
  String get extOwn => '自己的';

  @override
  String get extPublic => '用户发布';

  @override
  String get extOwnEmpty => '从文件安装的扩展会显示在这里，只有您能看到。';

  @override
  String get extFromFile => '从文件安装';

  @override
  String get extGuide => '自制扩展指南';

  @override
  String get extHeld => '上次启动失败，因此扩展已停止。';

  @override
  String get extHeldRelease => '重新启用';

  @override
  String extAsk(String name) {
    return '允许“$name”？';
  }

  @override
  String get extAllow => '允许';

  @override
  String get extPermLook => '更改颜色、字体和背景，在应用上显示特效';

  @override
  String get extPermVoice => '更改通话中您的声音从哪个方向传来。扩展不会得到声音本身';

  @override
  String get extPermControl =>
      '更改远程控制的外观和质量，并获取其数据：延迟、尺寸、速度。它不能开始控制、不能按键，也看不到画面';

  @override
  String get extPermAction => '当您在消息菜单中点击它的选项时，获得该条消息';

  @override
  String get extPermRead => '读取您选择的聊天中的新消息';

  @override
  String get extPermReact => '在您选择的聊天中以您的名义添加回应';

  @override
  String get extPermSend => '在您选择的聊天中以您的名义发送消息';

  @override
  String extPermHosts(String hosts) {
    return '访问这些网站：$hosts';
  }

  @override
  String get extPermNone => '没有特别权限：只有自己的窗口和设置';

  @override
  String get extPermLeak => '它会读取聊天并访问互联网，所选聊天的内容可能会发送到这些网站。请谨慎选择。';

  @override
  String get extPermNever => '扩展永远不会得到密码、密钥、文件、聊天列表和秘密聊天。';

  @override
  String extProblem(String text) {
    return '已自动停用：$text';
  }

  @override
  String get extWantsMore => '新版本需要其他权限。启用后可查看。';

  @override
  String get extNoChats => '请选择它生效的聊天';

  @override
  String get extOptions => '选项';

  @override
  String get extBack => '所有扩展';

  @override
  String get extChats => '在哪些聊天中生效';

  @override
  String get extAllChats => '所有聊天';

  @override
  String get extChooseChats => '选择聊天';

  @override
  String extChatsCount(int count) {
    return '已选：$count';
  }

  @override
  String get extRights => '权限';

  @override
  String get extJournal => '活动记录';

  @override
  String get extJournalEmpty => '暂无';

  @override
  String extJournalFetch(String text) {
    return '请求 $text';
  }

  @override
  String extJournalSend(String text) {
    return '发送消息到：$text';
  }

  @override
  String extJournalReact(String text) {
    return '回应 $text';
  }

  @override
  String extJournalError(String text) {
    return '错误：$text';
  }

  @override
  String get extRemove => '删除';

  @override
  String extRemoveAsk(String name) {
    return '删除“$name”及其保存的所有内容？';
  }

  @override
  String extVersion(String version) {
    return '版本 $version';
  }

  @override
  String extWindowOf(String name) {
    return '扩展“$name”的窗口。';
  }

  @override
  String get extWindowSecrets => '请勿在此输入密码。';

  @override
  String extVia(String name) {
    return '通过“$name”';
  }

  @override
  String get extActionRefused => '此消息不会提供给扩展';

  @override
  String get extAnyone => '任何人';

  @override
  String get extNoteClose => '隐藏';

  @override
  String errorExtension(String message) {
    return '扩展出错：$message';
  }

  @override
  String get extGuideSaved => '指南已保存。把文件交给 Claude，并说明您想要什么扩展。';

  @override
  String get extCatalogue => '目录';

  @override
  String get extCatalogueHint =>
      '由其他人制作。Koksha 会验证文件确实由作者发布，但没有人检查过代码：请留意它要求的权限。';

  @override
  String get extCatalogueNone => '您的服务器没有扩展目录。';

  @override
  String get extCatalogueEmpty => '这里还没有内容。从文件安装您自己的扩展，然后在它的页面上发布。';

  @override
  String get extCatalogueSearch => '查找扩展';

  @override
  String get extPublicEmpty => '您安装的其他人的扩展会显示在这里。';

  @override
  String get extNothingFound => '未找到';

  @override
  String get extInstall => '安装';

  @override
  String get extInstalled => '已安装';

  @override
  String extUpdateTo(String version) {
    return '更新到 $version';
  }

  @override
  String get extWithdrawn => '服务器管理员已将其作为有害内容撤下，它不再运行。';

  @override
  String get extPublish => '向所有人发布';

  @override
  String get extPublishText => '您服务器及其互联服务器上的用户将看到该文件和您的地址。您和您指定的助手可以发布新版本。';

  @override
  String get extPublishAs => '发布为';

  @override
  String get extPublishMine => '我的扩展';

  @override
  String extPublishFor(String name) {
    return '为 $name 发布新版本';
  }

  @override
  String get extPublishDone => '已发布';

  @override
  String get extPublishOld => '此版本或更新的版本已发布。请提高文件中的 version。';

  @override
  String extPublishRefused(String text) {
    return '服务器未接受：$text';
  }

  @override
  String get extHelpers => '助手';

  @override
  String extHelpersText(String name) {
    return '他们可以发布“$name”的新版本。只有您能将其移出目录并更改助手。';
  }

  @override
  String get extHelpersSearch => '姓名或地址';

  @override
  String get extUnpublish => '移出目录';

  @override
  String extUnpublishAsk(String name) {
    return '将“$name”移出目录？已安装的人会保留它。';
  }

  @override
  String get extWithdraw => '作为有害内容撤下';

  @override
  String extWithdrawAsk(String name) {
    return '撤下“$name”？它将对此服务器上的所有人停用，并且无法再次在此发布。';
  }

  @override
  String get cameraFlip => '切换前后摄像头';

  @override
  String get themeGroupCall => '通话';

  @override
  String get themeElStage => '通话区域';

  @override
  String get themeElStageTile => '参与者方块';

  @override
  String get themeElHeader => '聊天顶栏';

  @override
  String get themeElTitleBar => '窗口标题栏';

  @override
  String get themeElOnTitleBar => '标题栏文字';

  @override
  String get themeElBubbleTextMine => '自己消息的文字';

  @override
  String get micMonitor => '监听';

  @override
  String get micListenAlone => '通话中的其他人现在听不到你：对他们来说你的麦克风已关闭。';

  @override
  String get micMonitorOn => '你能听到自己，通话中的其他人也照常听到你。';

  @override
  String get rackModuleIsOff => '关';

  @override
  String get lagTitle => '直播延迟';

  @override
  String get lagMine => '我的直播';

  @override
  String get lagEncoding => '压缩';

  @override
  String get lagQueue => '等待发送';

  @override
  String get lagWay => '经服务器的路程';

  @override
  String get lagWayDirect => '直连的路程';

  @override
  String get lagBuffer => '缓冲';

  @override
  String get lagDecoding => '解压';

  @override
  String get lagControl => '控制：从手到画面';

  @override
  String get lagInput => '命令：网络';

  @override
  String get lagApps => '命令：两端程序';

  @override
  String get lagDoing => '对方执行';

  @override
  String get lagBack => '画面返回';

  @override
  String get lagInputLost => '丢失的移动';

  @override
  String get lagPicture => '画面';

  @override
  String get lagSize => '尺寸';

  @override
  String get lagSpeed => '速度';

  @override
  String lagMbps(String speed) {
    return '$speed Mbit/s';
  }

  @override
  String get lagFreezes => '卡顿次数';

  @override
  String get lagUnknown => '对方是旧版本：看不到对方部分的时间。';

  @override
  String get peopleHistory => '向新成员显示之前的消息';

  @override
  String get timelineClosed => '当拥有这些消息的成员上线后，之前的消息就会显示。';

  @override
  String get msgEarlier => '之前的消息';

  @override
  String get settingsSectionStream => '直播';

  @override
  String get settingsVideo => '摄像头与直播';

  @override
  String get settingsPersonal => '个性化';

  @override
  String get settingsGeneral => '常规';

  @override
  String get settingsProtection => '安全与隐私';

  @override
  String get hotkeysVoice => '语音';

  @override
  String get hotkeysDrawing => '绘图';

  @override
  String get hotkeysSystem => '系统与通知';

  @override
  String get hotkeyMic => '麦克风';

  @override
  String get hotkeyDeafen => '麦克风和耳机';

  @override
  String get hotkeyStream => '开始或停止直播';

  @override
  String get hotkeyStreamPicture => '直播画面';

  @override
  String get hotkeyStreamSound => '直播声音';

  @override
  String get hotkeyWindow => '显示或隐藏窗口';

  @override
  String fileSavedSize(String size) {
    return '$size · 已保存';
  }

  @override
  String get fileGone => '文件已不在该位置';

  @override
  String get voiceVersion => '处理版本';

  @override
  String get voiceNew => 'New';

  @override
  String get settingMicClicks => '消除鼠标和键盘的点击声';

  @override
  String get settingMicClicksDescription =>
      '识别人声并静音其他声音。说话间隙完全听不到点击声，说话时点击声会变小。声音可能略显不自然。';

  @override
  String get settingAutoGain => '自动增益';

  @override
  String get settingAutoGainMemory => '让声音保持同一音量，并为每个麦克风记住合适的增益';

  @override
  String get settingNoiseSuppressionDescription => '去除背景噪音：风扇、键盘、街道';

  @override
  String get voiceLegacy => 'Legacy';

  @override
  String get voiceLevel => '语音处理';

  @override
  String get voiceLevelNone => '无';

  @override
  String get voiceLevelUsual => '标准';

  @override
  String get voiceLevelMost => '最强';

  @override
  String get voiceLevelNoneNote => '声音原样发送。适合麦克风好、房间安静的人。';

  @override
  String get voiceLevelUsualNote => '去除噪音并平衡音量，声音自然，适合大多数人。';

  @override
  String get voiceLevelMostNote => '更强的降噪和音量平衡，适合嘈杂的房间。';

  @override
  String get voiceStrengthOff => '关';

  @override
  String get voiceStrengthOn => '开';

  @override
  String get voiceStrengthMost => '最强';

  @override
  String get voiceVolume => '语音音量';

  @override
  String get voiceVolumeNote => '需与自动音量一起使用。';

  @override
  String get voiceNoise => '降噪';

  @override
  String get voiceNoiseNote => '去除房间噪音、风扇声和其他声音。对电脑的负担最大。';

  @override
  String get voiceEven => '压缩';

  @override
  String get voiceEvenNote => '降低过响的字词，让说话更平稳。';

  @override
  String get voiceClicks => '键盘和鼠标声';

  @override
  String get voiceClicksNote => '去除敲键和点击的声音。';

  @override
  String get voiceWithNoise => '需与降噪一起使用。';

  @override
  String get voiceDeclip => '过载修复';

  @override
  String get voiceDeclipNote => '麦克风过响时，恢复被削掉的波峰。';

  @override
  String get voiceGain => '自动音量';

  @override
  String get voiceGainNote => '无论用什么麦克风，别人听到的音量都一样。系统中的音量不变。';

  @override
  String get voiceSilence => '字词间静音';

  @override
  String get voiceSilenceNote => '你不说话时，消除残留的背景声。';

  @override
  String get voiceReset => '恢复原样';

  @override
  String get voiceListenNote =>
      '最好戴耳机。“听到自己的声音”会对通话中的其他人关闭你的麦克风，“监听”则保持开启。你听到的是处理后的声音，因此会有一点延迟。';

  @override
  String get voiceFormerOpen => '打开';

  @override
  String get voiceExtOff => '启用扩展后，这里会显示它的设置。';

  @override
  String get voiceBroken => '神经网络降噪没有启动，因此现在使用普通降噪。请重新安装应用。';

  @override
  String get voiceSlow => '电脑暂时跟不上，因此现在使用普通降噪。神经网络降噪会自动恢复。';

  @override
  String get voiceSectionVolume => '音量';

  @override
  String get phoneNoiseUsual => '普通';

  @override
  String get phoneNoiseNetwork => '神经网络';

  @override
  String get phoneNoiseOffNote => '周围的一切声音都能听到。';

  @override
  String get phoneNoiseUsualNote => '和以前一样：去除稳定的噪声，例如风扇声。';

  @override
  String get phoneNoiseNetworkNote =>
      '与电脑版相同：去除房间噪声和其他声音。耗电更多。如果手机跟不上，会自动切换到普通模式。';

  @override
  String get phoneNoiseSlow => '手机跟不上，因此现在使用普通降噪。';

  @override
  String get phoneNoiseBroken => '神经网络没有启动，因此现在使用普通降噪。';

  @override
  String get devicesTitle => '设备';

  @override
  String devicesHint(String address) {
    return '$address 登录的设备。如果有不认识的设备，请将其退出并更改密码。';
  }

  @override
  String get devicesThis => '本设备';

  @override
  String deviceLastSeen(String when) {
    return '上次在线：$when';
  }

  @override
  String get devicesAlone => '没有在其他地方登录。';

  @override
  String get devicesEndAll => '退出除本设备外的所有设备';

  @override
  String get devicesEndTitle => '退出该设备？';

  @override
  String devicesEndText(String name) {
    return '“$name”上需要重新登录。聊天仍保留在服务器上。';
  }

  @override
  String get devicesEndAllTitle => '退出其他所有设备？';

  @override
  String get devicesEndAllText => '只保留本设备，其他设备需要重新登录。';

  @override
  String get signInTitle => '登录';

  @override
  String get passwordRowHint => '更改后，其他设备需要重新登录。';

  @override
  String get passwordChange => '更改密码';

  @override
  String get passwordSubmit => '更改';

  @override
  String get passwordCurrent => '当前密码';

  @override
  String get passwordAgain => '再次输入新密码';

  @override
  String get passwordDiffers => '两次输入的新密码不一致。';

  @override
  String get passwordChangeNote => '恢复助记词仍然有效。其他设备需要重新登录。';

  @override
  String get passwordChanged => '密码已更改';

  @override
  String get helpTitle => '帮助';

  @override
  String get reportTitle => '反馈错误或建议';

  @override
  String get reportRowHint => '可以附上最近几分钟的日志。';

  @override
  String get reportOpen => '反馈';

  @override
  String get reportBug => '错误';

  @override
  String get reportIdea => '建议';

  @override
  String get reportWhen => '发生时间';

  @override
  String get reportFiveMinutes => '最近 5 分钟';

  @override
  String get reportHalfHour => '最近 30 分钟';

  @override
  String get reportHour => '最近 1 小时';

  @override
  String get reportWhatBug => '发生了什么';

  @override
  String get reportWhatIdea => '希望改进什么';

  @override
  String get reportHintBug => '您当时在做什么，出了什么问题';

  @override
  String get reportHintIdea => '缺少什么或哪里不方便';

  @override
  String get reportShow => '查看将发送的内容';

  @override
  String get reportHide => '隐藏日志';

  @override
  String get reportNoteBug => '将发送描述、应用和系统版本以及日志。日志中没有消息内容和密码，地址已替换为 *。';

  @override
  String get reportNoteIdea => '只发送描述以及应用和系统版本，不附日志。';

  @override
  String get reportNobody => '此服务器上没有人接收反馈。您可以保存为文件后自行转交。';

  @override
  String get reportSave => '保存到文件';

  @override
  String get reportSend => '发送';

  @override
  String get reportSent => '已发送，谢谢';

  @override
  String get reportSentHint => '如需更多细节，会通过私信联系您。';

  @override
  String get reportAgain => '再写一条';

  @override
  String get reportsTitle => '反馈';

  @override
  String get reportsReceived => '收到的反馈';

  @override
  String get reportsReceivedHint => '只有您能看到此行：本服务器的反馈会发给您。';

  @override
  String get reportsOpen => '打开';

  @override
  String get reportsAll => '全部';

  @override
  String get reportsBugs => '错误';

  @override
  String get reportsIdeas => '建议';

  @override
  String get reportsEmpty => '暂无内容';

  @override
  String get reportsPick => '选择';

  @override
  String reportsPickAll(int n) {
    return '全选（$n）';
  }

  @override
  String reportsPicked(int n) {
    return '已选择：$n';
  }

  @override
  String get reportsExportAll => '全部导出';

  @override
  String reportsExportPicked(int n) {
    return '导出所选（$n）';
  }

  @override
  String get reportExport => '导出';

  @override
  String get reportWrite => '发消息';

  @override
  String get reportJournal => '日志';

  @override
  String reportJournalFor(int n) {
    return '$n 分钟日志';
  }

  @override
  String get reportDelete => '删除';

  @override
  String get reportDeleteTitle => '删除这条反馈？';

  @override
  String get reportDeleteText => '仅在您这里消失，包括与此人的聊天中。';

  @override
  String get serversOnVps => '在 VPS 上';

  @override
  String get hostFailed => '未能启动';

  @override
  String hostLineRelay(String domain) {
    return '$domain，经互联网';
  }

  @override
  String hostLineLocal(String domain) {
    return '$domain，仅限我的网络';
  }

  @override
  String hostPortTaken(String port) {
    return '端口 $port 已被其他程序占用。Koksha 可以改用空闲端口。';
  }

  @override
  String get hostTakeFreePort => '使用空闲端口';

  @override
  String get hostPortHint => '自动选择空闲端口';

  @override
  String errorPortTaken(String port) {
    return '端口 $port 已被其他程序占用。请输入其他端口或留空。';
  }

  @override
  String get hostDelete => '删除';

  @override
  String get hostDeleteTitle => '删除服务器？';

  @override
  String hostDeleteText(String name) {
    return '“$name”及其全部内容（账号、消息和文件）将从这台电脑上删除，且无法恢复。';
  }

  @override
  String extSwitchOn(String name) {
    return '$name：运行中';
  }

  @override
  String extSwitchPaused(String name) {
    return '$name：已暂停';
  }

  @override
  String get extWorks => '运行中';

  @override
  String get extPaused => '已暂停';

  @override
  String get extSwitchMore => '更多扩展';

  @override
  String get extShowSwitch => '在顶部显示开关';

  @override
  String get extShowSwitchPhone => '在侧边菜单中显示开关';

  @override
  String get extShowSwitchHint => '它可以暂停并恢复扩展。';

  @override
  String get rackOrder => '处理顺序';

  @override
  String get rackOrderReset => '恢复顺序';

  @override
  String get rackOrderNote => '左侧带点的模块可以拖动。过载修复始终在最前，限制器始终在最后。';

  @override
  String get rackMove => '拖动以更改顺序';

  @override
  String get rackOwn => '只有您自己的设置在起作用。关闭顶部的 🎚️ 即可恢复常规处理。您的设置会保留。';

  @override
  String get rackCleaning => '清理与音量';

  @override
  String get rackCleaningNote => '噪声、点击声和人声音量。';

  @override
  String get rackNetwork => '神经网络';

  @override
  String get rackWayFresh => '新版';

  @override
  String get rackWayFormer => '旧版';

  @override
  String get rackClean => '降噪强度';

  @override
  String get rackEven => '均匀度';

  @override
  String get rackTwoNoises => '同时开启了两种降噪：神经网络和样本降噪。声音可能发闷。';

  @override
  String get rackClicksNeedNetwork => '新方式需要神经网络。没有它时只有旧方式有效。';

  @override
  String get rackExport => '保存到文件';

  @override
  String get rackImport => '从文件加载';

  @override
  String rackImported(String name) {
    return '已加载预设“$name”';
  }

  @override
  String get rackImportBroken => '这不是 Koksha 麦克风预设';

  @override
  String get rackIsThere => '设置位于“语音和麦克风”部分。';

  @override
  String get reportMenu => '报告问题';

  @override
  String get compactMode => '紧凑模式';

  @override
  String get compactExit => '展开应用';

  @override
  String get callOpen => '打开通话';

  @override
  String get clipToCorner => '移到角落';

  @override
  String get clipBack => '返回聊天';

  @override
  String get clipInCorner => '正在角落播放';

  @override
  String get voiceStop => '停止并试听';

  @override
  String get voiceDelete => '删除录音';

  @override
  String get personTileCommon => '共同群组';

  @override
  String get personTileCommonShort => '共同';

  @override
  String get personTileSound => '声音';

  @override
  String get personNoteMine => '我的备注';

  @override
  String personCommonWith(String name) {
    return '与 $name 的共同群组';
  }

  @override
  String get searchScope => '在哪里、搜谁的消息';

  @override
  String get searchWhere => '位置';

  @override
  String get searchWho => '发送者';

  @override
  String get searchInAll => '所有位置';

  @override
  String get searchInDirect => '私聊';

  @override
  String get searchInGroups => '群组';

  @override
  String get searchInServers => '服务器';

  @override
  String get searchInList => '聊天和服务器';

  @override
  String get searchPlaceHint => '聊天或服务器';

  @override
  String get searchFromMe => '我';

  @override
  String get reportsAnyState => '任意';

  @override
  String get reportsState => '状态';

  @override
  String get reportWaiting => '等待中';

  @override
  String get reportWorking => '处理中';

  @override
  String get reportChecking => '检查中';

  @override
  String get reportPostponed => '已推迟';

  @override
  String get reportSolved => '已解决';

  @override
  String get mentionedYou => '有人提到了你';

  @override
  String get mentionOnline => '所有当前在线的人';

  @override
  String get mentionHere => '所有可以访问此频道的人';

  @override
  String get mentionEveryone => '所有成员';

  @override
  String get settingAway => 'Koksha 最小化时';

  @override
  String get awayPopups => '弹出通知';

  @override
  String get awayPopupsNote => '由 Koksha 在屏幕角落显示，即使 Windows 通知已关闭';

  @override
  String get awaySystem => 'Windows 通知';

  @override
  String get awaySystemNote => '由系统显示并保存在通知中心';

  @override
  String get awayShow => '显示';

  @override
  String get awayShowNote => '系统通知';

  @override
  String get awayShowPhoneNote => '手机通知';

  @override
  String get awayNone => '不显示';

  @override
  String get awayNoneNote => '保留声音、未读数和任务栏闪烁';

  @override
  String get awayNonePhoneNote => '保留声音和未读数';

  @override
  String get settingMentions => '提及';

  @override
  String get settingMentionsMe => '有人提到我';

  @override
  String get settingMentionsMeDescription => '即使聊天已静音也通知。';

  @override
  String get settingMentionsAll => '全体：@online、@here、@everyone';

  @override
  String get settingMentionsAllDescription => '当有人同时呼叫所有人时。';

  @override
  String get roomMentionsMe => '提到我';

  @override
  String get roomMentionsAll => '提到所有人';

  @override
  String settingHideConnection(String title) {
    return '隐藏通知“$title”';
  }

  @override
  String settingHideConnectionDescription(String channel) {
    return '将打开 Android 设置：在那里关闭“$channel”。消息和通话仍会送达。';
  }

  @override
  String get settingHideConnectionOpen => '打开';

  @override
  String get emojiCredit => '表情符号：Google 的 Noto Emoji，许可 OFL 1.1 和 CC BY 4.0';

  @override
  String get extPermDrawings => '向此电脑上的其他程序显示您直播中的涂鸦';

  @override
  String get obsOff => '扩展已关闭，链接无效。';

  @override
  String get obsLink => 'OBS 链接';

  @override
  String get obsCopy => '复制';

  @override
  String get obsCopied => '已复制';

  @override
  String get obsChange => '更换链接';

  @override
  String get obsLinkHint => '链接仅在此电脑上有效，不会自行改变。如果不小心让观众看到了，请更换它。';

  @override
  String get obsBusy => '此链接的地址已被其他程序占用。请更换链接并将新链接粘贴到 OBS。';

  @override
  String get obsHow => '如何连接';

  @override
  String get obsStep1 => '在 OBS 中添加“浏览器”来源。';

  @override
  String get obsStep2 => '粘贴链接，尺寸设置为与直播相同。';

  @override
  String get obsStep3 => '将该来源放在屏幕采集之上。';

  @override
  String get obsConnected => 'OBS 已连接';

  @override
  String get obsWaiting => 'OBS 尚未连接';
}
