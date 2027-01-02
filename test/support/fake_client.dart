// A fake messaging client for screen tests: data is set with fields, calls are
// recorded in [calls].

import 'dart:async';
import 'dart:typed_data';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart' show PlatformInt64;
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/core/accounts/accounts.dart';
import 'package:koksha/core/calls/calls.dart';
import 'package:koksha/core/calls/microphone.dart';
import 'package:koksha/core/calls/screen_overlay.dart';
import 'package:koksha/core/desktop/desktop.dart';
import 'package:koksha/core/errors.dart';
import 'package:koksha/core/messaging/messaging.dart';
import 'package:koksha/core/messaging/outage.dart';
import 'package:koksha/core/platform.dart';
import 'package:koksha/core/rust/bridge/client/admin.dart';
import 'package:koksha/core/sound/sounds.dart';
import 'package:koksha/core/speech.dart';
import 'package:koksha/core/video_recorder.dart';
import 'package:koksha/features/security/state/security_state.dart';
import 'package:koksha/l10n/l10n.dart';
import 'package:koksha/ui/kit/kit.dart' show DrawBoard;
import 'package:koksha/ui/theme/themes.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_engine.dart';
import 'fake_microphone.dart';
import 'fake_video.dart';
import 'fake_voice.dart';

/// The smallest PNG picture.
const onePixelPng = [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52, //
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, 0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
  0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
  0x42, 0x60, 0x82,
];

class FakeClient extends Fake implements KokshaClient {
  List<RoomItem> roomList = [];
  Map<String, List<TimelineItem>> timelines = {};

  /// Runs instead of reading [timelines]; without an answer they are read after all.
  Future<TimelinePage?> Function()? readTimeline;
  ContactsView contactsView = const ContactsView(contacts: [], incoming: [], outgoing: [], blocked: []);
  final calls = <String>[];
  final _updates = StreamController<ClientUpdate>.broadcast();

  void push(ClientUpdate u) => _updates.add(u);

  @override
  String me() => 'me@example.org';

  @override
  Stream<ClientUpdate> updates() => _updates.stream;

  @override
  // As in the core: no servers and channels in the chat list.
  List<RoomItem> rooms() => [
    for (final r in roomList)
      if (r.kind != RoomKind.space && r.kind != RoomKind.channel) r,
  ];

  @override
  RoomItem? room({required String roomId}) => roomList.where((r) => r.roomId == roomId).firstOrNull;

  // --- server administration and outages ---
  List<ServerSettingItem> settings = [];
  List<ServerUserItem> users = [];
  KnownServerList servers = const KnownServerList(servers: [], mirrorsHere: 0, backedUp: 0);
  Outage? outageNow;
  bool backupAnswers = false;

  @override
  Future<List<ServerSettingItem>> adminSettings() async => settings;

  @override
  Future<void> setAdminSettings({required List<ServerSettingChange> changes}) async {
    for (final c in changes) {
      calls.add('set ${c.key}=${c.value}');
    }
  }

  @override
  Future<List<ServerUserItem>> adminUsers() async => users;

  @override
  Future<void> setAdminUser({required String username, bool? admin, bool? disabled, bool? canInvite}) async => calls
      .add(canInvite == null ? 'user $username admin=$admin disabled=$disabled' : 'user $username invite=$canInvite');

  @override
  Future<KnownServerList> adminServers() async => servers;

  @override
  Future<void> addKnownServer({required String domain}) async => calls.add('server $domain');

  @override
  Outage? outage() => outageNow;

  @override
  Future<bool> canUseBackup() async => backupAnswers;

  // --- small settings and drafts ---
  Map<String, String> prefs = {};
  Map<String, String> local = {};

  @override
  String? clientPref({required String key}) => prefs[key];

  @override
  Future<void> setClientPref({required String key, String? value}) async {
    calls.add('pref $key');
    value == null ? prefs.remove(key) : prefs[key] = value;
  }

  @override
  String? localValue({required String key}) => local[key];

  @override
  void setLocalValue({required String key, required String value}) => local[key] = value;

  @override
  String serverUrl() => 'https://example.org';

  @override
  Future<void> sendScheduledNow({required String id, required String roomId}) async {
    calls.add('send now $id');
    scheduledItems.removeWhere((s) => s.id == id);
  }

  @override
  Future<BigInt> fileMax() async => BigInt.from(100 * 1024 * 1024);

  @override
  Future<Attachment> uploadFile({required String path}) async {
    calls.add('upload ${path.split('/').last}');
    return Attachment(
      uri: 'koksha-file://$path',
      name: path.split('/').last,
      mime: 'image/png',
      size: BigInt.one,
      key: 'k',
      sha256: 'h',
    );
  }

  @override
  Future<Attachment> uploadBlob({required String name, required List<int> data}) => uploadFile(path: name);

  Map<String, List<ReaderItem>> readersOf = {};

  @override
  Future<List<ReaderItem>> readers({required String roomId, required String eventId}) async =>
      readersOf[eventId] ?? const [];

  Map<String, List<ReactorItem>> reactorsOf = {};

  @override
  Future<List<ReactorItem>> reactors({required String eventId}) async => reactorsOf[eventId] ?? const [];

  @override
  Future<StickerPackRef> addStickerImage({
    StickerPackRef? pack,
    required String name,
    required List<int> data,
    String? emoji,
  }) async {
    calls.add('add sticker ${pack?.name ?? 'new $name'} $emoji');
    return pack ?? StickerPackRef(uri: 'koksha-file://new', key: 'k', sha256: 's', name: name, own: true);
  }

  @override
  Future<StickerPackRef> copySticker({
    required Attachment sticker,
    String? emoji,
    StickerPackRef? pack,
    required String name,
  }) async {
    calls.add('copy sticker ${pack?.name ?? 'new $name'} $emoji');
    return pack ?? StickerPackRef(uri: 'koksha-file://new', key: 'k', sha256: 's', name: name, own: true);
  }

  // --- direct file transfer ---
  Map<String, P2pTransfer> transfers = {};

  @override
  P2pTransfer p2PTransfer({required String fileId}) =>
      transfers[fileId] ??
      P2pTransfer(state: P2pState.absent, done: BigInt.zero, peers: 0, speed: BigInt.zero, note: '');

  @override
  Future<void> p2PDownload({required String roomId, required String eventId, required String dir}) async =>
      calls.add('p2pDownload $roomId $eventId');

  @override
  void p2PCancel({required String fileId}) => calls.add('p2pCancel $fileId');

  @override
  Future<void> p2PSetSeeding({required String fileId, required bool enabled}) async =>
      calls.add('p2pSeeding $fileId $enabled');

  // --- secret chats ---
  List<SecretChatItem> secrets = [];
  Map<String, List<SecretMessage>> secretMsgs = {};

  @override
  List<SecretChatItem> secretChats() => secrets;

  @override
  List<SecretMessage> secretMessages({required String chatId}) => secretMsgs[chatId] ?? const [];

  @override
  Future<String> secretOpen({required String peer}) async {
    calls.add('secretOpen $peer');
    return 'S1';
  }

  @override
  Future<void> secretAccept({required String chatId}) async => calls.add('secretAccept $chatId');

  @override
  Future<Uint8List> secretFile({required String chatId, required String id}) async => Uint8List.fromList(onePixelPng);

  @override
  Future<SecretMessage> secretSend({required String chatId, required String text, int? ttl, String? file}) async {
    calls.add('secretSend $chatId $text $ttl${file == null ? '' : ' $file'}');
    final m = SecretMessage(id: 'm${calls.length}', mine: true, text: text, ts: 0, ttl: ttl);
    secretMsgs[chatId] = [...?secretMsgs[chatId], m];
    return m;
  }

  @override
  Future<void> secretViewed({required String chatId, required String id}) async =>
      calls.add('secretViewed $chatId $id');

  @override
  Future<void> secretClose({required String chatId}) async => calls.add('secretClose $chatId');

  @override
  void secretDismiss({required String chatId}) => calls.add('secretDismiss $chatId');

  // --- avatars and pinned messages ---
  final avatars = <String, String>{};
  final pinned = <String, List<TimelineItem>>{};

  @override
  String? avatarOf({required String address}) => avatars[address];

  @override
  Future<void> downloadAvatar({required String uri, required String dest}) async => throw StateError('no such file');

  @override
  Future<void> setRoomAvatar({required String roomId, Uint8List? image}) async =>
      calls.add('room avatar $roomId ${image?.length}');

  @override
  Future<List<TimelineItem>> pins({required String roomId}) async => pinned[roomId] ?? const [];

  @override
  Future<void> pinMessage({required String roomId, required String eventId, required bool on_}) async =>
      calls.add('pin $roomId $eventId $on_');

  @override
  Future<void> deleteMessages({required String roomId, required List<String> eventIds}) async =>
      calls.add('delete $roomId ${eventIds.join(' ')}');

  @override
  Future<void> dismissMessages({required List<String> eventIds}) async => calls.add('dismiss ${eventIds.join(' ')}');

  // --- reports ---
  String? reportsAddress;
  List<ReportItem> reportList = [];

  @override
  Future<String?> reportsTo() async => reportsAddress;

  @override
  Future<void> sendReport({required Report report, String? journal}) async =>
      calls.add('report ${report.kind.name} ${report.text} ${report.minutes} $journal');

  @override
  Future<List<ReportItem>> reports() async => reportList;

  @override
  Future<String?> reportJournal({required ReportItem item}) async => item.journal == null ? null : '12:41 Call: lost';

  @override
  Future<void> reportsSeen({required int ts}) async {
    calls.add('reports seen $ts');
    reportList = [for (final r in reportList) _reportCopy(r, r.state)];
  }

  /// The same report, already seen.
  static ReportItem _reportCopy(ReportItem r, ReportState state) => ReportItem(
    id: r.id,
    sender: r.sender,
    senderName: r.senderName,
    ts: r.ts,
    report: r.report,
    journal: r.journal,
    state: state,
    fresh: false,
  );

  @override
  Future<void> setReportsState({required List<String> ids, required ReportState state}) async {
    calls.add('reports ${ids.join(' ')} ${state.name}');
    reportList = [for (final r in reportList) ids.contains(r.id) ? _reportCopy(r, state) : r];
  }

  @override
  Future<void> exportReports({required List<ReportItem> items, required String dest}) async =>
      calls.add('export ${items.map((r) => r.id).join(' ')} ${dest.split('.').last}');

  // --- "online" and privacy ---
  Map<String, PresenceInfo> presence = {};
  PrivacySettings privacySettings = const PrivacySettings(
    status: UserStatus.online,
    showOnline: ShowOnlineTo.all,
    showOnlineAllow: [],
    receipts: true,
  );
  final idleCalls = <bool>[];

  @override
  PresenceInfo? presenceOf({required String user}) => presence[user];

  @override
  PrivacySettings privacy() => privacySettings;

  @override
  Future<void> setPrivacy({required PrivacySettings settings}) async {
    calls.add('privacy ${settings.status.name} ${settings.showOnline.name} ${settings.receipts}');
    privacySettings = settings;
  }

  @override
  void setDeletedName({required String name}) => deletedName = name;

  String? deletedName;

  @override
  void setIdle({required bool idle}) => idleCalls.add(idle);

  @override
  void setAway({required bool away}) => awayCalls.add(away);

  final awayCalls = <bool>[];

  @override
  void checkConnection() => calls.add('check connection');

  bool noRecValue = false;

  @override
  bool noRec() => noRecValue;

  @override
  Future<void> setNoRec({required bool enabled}) async {
    calls.add('no_rec $enabled');
    noRecValue = enabled;
  }

  // --- calls ---
  List<CallInfo> callList = [];
  JoinedCall Function(String roomId)? onJoin;

  /// What the server says about the call.
  CallInfo? serverCall;

  @override
  Future<CallInfo?> call({required String roomId}) async => serverCall;
  final sentKeys = <({String callId, List<int> key, int index, List<String> to})>[];

  @override
  List<CallInfo> knownCalls() => callList;

  @override
  Future<JoinedCall> joinCall({required String roomId}) async {
    calls.add('join $roomId');
    return onJoin!(roomId);
  }

  @override
  Future<void> leaveCall({required String roomId}) async => calls.add('leave $roomId');

  @override
  Future<void> declineCall({required String roomId, required String callId}) async => calls.add('decline $callId');

  @override
  Future<void> pingCall({required String roomId}) async {}

  @override
  Future<List<String>> stun() async => const ['stun.test:3478'];

  /// Asked by streams, and what they may take.
  final channelAsked = <int>[];
  int? channel;

  @override
  Future<int?> callStream({required String roomId, required int kbps}) async {
    channelAsked.add(kbps);
    return channel;
  }

  @override
  Future<void> sendCallKey({
    required String roomId,
    required String callId,
    required List<int> key,
    required int index,
    required List<String> to,
  }) async => sentKeys.add((callId: callId, key: key, index: index, to: to));

  @override
  Future<TimelinePage> timeline({required String roomId, int? before}) async =>
      pageBefore?.call(before) ??
      await readTimeline?.call() ??
      TimelinePage(items: before == null ? timelines[roomId] ?? const [] : const [], hasMore: false, closed: false);

  /// Pages of a chat that is read in parts.
  TimelinePage Function(int? before)? pageBefore;

  /// How many results a page of the search has.
  int searchPage = 30;

  @override
  Future<MessageSearchPage> searchMessages({required String roomId, required MessageQuery query, int? before}) async {
    calls.add('search ${query.text}|${query.sender ?? ''}|${query.from ?? ''}|${query.until ?? ''}');
    final found = [
      for (final i in (timelines[roomId] ?? const <TimelineItem>[]).reversed)
        if ((before == null || i.seq < before) &&
            (query.sender == null || i.sender == query.sender) &&
            (query.from == null || i.ts >= query.from!) &&
            (query.until == null || i.ts < query.until!) &&
            i.spans.map((s) => s.text).join().toLowerCase().contains(query.text.toLowerCase()))
          i,
    ];
    final page = found.take(searchPage).toList();
    return MessageSearchPage(items: page, nextBefore: page.length < found.length ? page.last.seq : null);
  }

  @override
  Future<void> toggleReaction({required String roomId, required String eventId, required String key}) async =>
      calls.add('react $eventId $key');

  @override
  Future<FoundPage> searchEverywhere({required MessageQuery query, int? before}) async {
    calls.add('everywhere ${query.text}|${query.from ?? ''}|${query.until ?? ''}');
    final found = [
      for (final MapEntry(key: room, value: items) in timelines.entries)
        for (final i in items)
          if ((query.rooms?.contains(room) ?? true) &&
              (query.sender == null || i.sender == query.sender) &&
              (before == null || i.ts < before) &&
              (query.from == null || i.ts >= query.from!) &&
              (query.until == null || i.ts < query.until!) &&
              i.spans.map((s) => s.text).join().toLowerCase().contains(query.text.toLowerCase()))
            FoundMessage(roomId: room, item: i),
    ]..sort((a, b) => b.item.ts.compareTo(a.item.ts));
    final page = found.take(searchPage).toList();
    return FoundPage(items: page, nextBefore: page.length < found.length ? page.last.item.ts : null);
  }

  @override
  String sendMessage({
    required String roomId,
    required String text,
    String? replyTo,
    String? quote,
    required List<Attachment> attachments,
    required SendOptions options,
  }) {
    var line = quote == null ? 'send $roomId $text' : 'send $roomId $text quote=$quote';
    if (options.silent) line += ' silent';
    if (options.ttl case final ttl?) line += ' ttl=$ttl';
    if (options.spoiler) line += ' spoiler';
    if (attachments.isNotEmpty) line += ' files=${attachments.length}';
    calls.add(line);
    return 'txn';
  }

  /// Sticker packs: link → stickers.
  Map<StickerPackRef, List<Sticker>> packs = {};

  @override
  List<StickerPackRef> stickerPacks() => packs.keys.where((p) => p.own || added.contains(p.uri)).toList();

  /// Added packs of others (uri).
  Set<String> added = {};

  @override
  Future<StickerPack> stickerPack({required StickerPackRef pack}) async =>
      StickerPack(pack: pack, stickers: packs[pack] ?? const [], telegram: telegramPacks[pack.uri]);

  /// The import from Telegram ends when the test says so.
  Completer<StickerPackRef>? telegramImport;

  @override
  Future<StickerPackRef> importTelegramPack({required String link}) {
    calls.add('import $link');
    return telegramImport!.future;
  }

  /// Packs imported from Telegram: uri → the name of the set.
  Map<String, String> telegramPacks = {};

  @override
  Future<bool> updateTelegramPack({required StickerPackRef pack}) async {
    calls.add('update pack ${pack.name}');
    return true;
  }

  @override
  Future<void> updateTelegramPacks() async => calls.add('update packs');

  @override
  Future<StickerPackRef> addStickerPack({required StickerPackRef pack}) async {
    calls.add('add pack ${pack.name}');
    added.add(pack.uri);
    return pack;
  }

  @override
  Future<void> removeStickerPack({required String uri}) async => calls.add('remove pack $uri');

  @override
  Future<void> deleteStickerPack({required StickerPackRef pack}) async {
    calls.add('delete pack ${pack.uri}');
    packs.remove(pack);
  }

  @override
  String sendSticker({required String roomId, required StickerPackRef pack, required Sticker sticker}) {
    calls.add('sticker $roomId ${sticker.id}');
    return 'txn';
  }

  /// Scheduled messages.
  List<ScheduledItem> scheduledItems = [];

  @override
  Future<ScheduledItem> scheduleMessage({
    required String roomId,
    required String text,
    String? replyTo,
    String? quote,
    required List<Attachment> attachments,
    required SendOptions options,
    required PlatformInt64 sendAt,
  }) async {
    calls.add('schedule $roomId $text');
    final item = ScheduledItem(
      id: 's${scheduledItems.length}',
      roomId: roomId,
      sendAt: sendAt,
      text: text,
      hasAttachments: false,
    );
    scheduledItems.add(item);
    return item;
  }

  @override
  Future<List<ScheduledItem>> scheduled({String? roomId}) async => [
    for (final s in scheduledItems)
      if (roomId == null || s.roomId == roomId) s,
  ];

  @override
  Future<void> cancelScheduled({required String id, required String roomId}) async {
    calls.add('cancel $id');
    scheduledItems.removeWhere((s) => s.id == id);
  }

  @override
  Future<PlatformInt64> messageViewed({required String roomId, required String eventId}) async {
    calls.add('viewed $eventId');
    return 1766116800000 + 10000;
  }

  /// Notes about people: address → text.
  Map<String, String> notes = {};

  /// What people say about themselves, and where one meets them.
  Map<String, Person> people = {};
  List<CommonRoom> common = [];

  @override
  Future<Person> refreshPerson({required String address}) async =>
      people[address] ?? Person(address: address, displayName: address.split('@').first, hideCommon: false);

  @override
  Future<List<CommonRoom>> commonRooms({required String address}) async => common;

  @override
  PersonNote personNote({required String address}) => PersonNote(address: address, note: notes[address]);

  @override
  Future<void> setPinned({required String roomId, required bool pinned}) async => calls.add('pin $roomId $pinned');

  MentionList mentions = const MentionList(people: [], groups: []);

  @override
  Future<MentionList> mentionList({required String roomId}) async => mentions;

  @override
  Future<void> setMentionsQuiet({required String roomId, required bool group, required bool quiet}) async =>
      calls.add('mentions $roomId ${group ? 'group' : 'me'} ${quiet ? 'quiet' : 'loud'}');

  @override
  Future<void> setMuted({required String roomId, PlatformInt64? until}) async =>
      calls.add(until == null ? 'unmute $roomId' : 'mute $roomId ${until == 0 ? 'forever' : 'until'}');

  @override
  Future<void> setMarkedUnread({required String roomId, required bool unread}) async =>
      calls.add('unread $roomId $unread');

  @override
  int forwardMessages({required String roomId, required List<String> eventIds, required bool hideAuthor}) {
    calls.add('forward $roomId ${eventIds.join(',')}${hideAuthor ? ' hidden' : ''}');
    return eventIds.length;
  }

  @override
  void sendTyping({required String roomId, required bool active}) {}

  @override
  Future<void> markRead({required String roomId, required String eventId}) async => calls.add('read $eventId');

  @override
  Future<ContactsView> contacts() async => contactsView;

  // --- servers with channels ---
  List<SpaceItem> spaceList = [];
  List<MemberItem> memberList = [];

  @override
  List<SpaceItem> spaces() => spaceList;

  @override
  Future<List<MemberItem>> members({required String roomId}) async => memberList;

  @override
  Future<void> addMember({required String roomId, required String address, required bool history}) async =>
      calls.add('add $roomId $address history=$history');

  @override
  Future<String> createSpace({required String name}) async {
    calls.add('space $name');
    return '!new@example.org';
  }

  @override
  Future<String> createChannel({
    required String space,
    required String name,
    required bool voice,
    required bool private,
    required List<String> members,
  }) async {
    calls.add('channel $space $name voice=$voice private=$private ${members.join(',')}');
    return '!ch@example.org';
  }

  @override
  Future<void> moveChannel({required String channel, required int position}) async =>
      calls.add('move $channel $position');

  @override
  Future<SpaceInviteLink> spaceInvite({required String space, required bool renew, required bool history}) async {
    calls.add('invite $space $renew history=$history');
    return SpaceInviteLink(
      code: renew ? 'NEW' : 'OLD',
      link: 'https://example.org/join#space=x&code=${renew ? 'NEW' : 'OLD'}${history ? '&history=1' : ''}',
    );
  }

  @override
  Future<String> sendSpaceInvite({required String space, required String address, required bool history}) async {
    calls.add('invite $space $address history=$history');
    return '!dm';
  }

  @override
  Future<String> joinSpace({required String space, required String code, String? history}) async {
    calls.add('join $space $code${history == null ? '' : ' $history'}');
    return space;
  }

  // --- people and rights ---
  Map<String, String> colors = {};
  Map<String, List<ProposalItem>> proposalList = {};

  /// Direct chats with these people cannot be opened yet.
  Set<String> closedTo = {};

  /// The password used to delete for everyone.
  String password = 'secret';

  @override
  String? colorOf({required String address}) => colors[address];

  @override
  Future<void> deleteChatForMe({required String roomId}) async => calls.add('delete me $roomId');

  @override
  Future<void> deleteChatForAll({required Session session, required String roomId, required String password}) async {
    if (password != this.password && !roomId.startsWith('!ch')) {
      throw const CoreError(kind: CoreErrorKind.api, apiCode: ErrorCode.unauthorized, message: '');
    }
    calls.add('delete all $roomId');
  }

  @override
  Future<void> setRole({required String roomId, required String user, required Role role}) async =>
      calls.add('role $roomId $user ${role.name}');

  @override
  Future<void> setInviteRight({required String roomId, required String user, required bool enabled}) async =>
      calls.add('invite right $user $enabled');

  @override
  Future<void> removeMember({required String roomId, required String address}) async =>
      calls.add('kick $roomId $address');

  @override
  Future<void> refreshRooms() async {}

  @override
  Future<void> setChannelAccess({
    required String channel,
    required bool private,
    required List<String> members,
  }) async => calls.add('access $channel $private ${members.join(',')}');

  @override
  Future<void> proposeMember({required String roomId, required String user}) async => calls.add('propose $user');

  @override
  Future<List<ProposalItem>> proposals({required String roomId}) async => proposalList[roomId] ?? const [];

  @override
  Future<void> answerProposal({required String roomId, required String user, required bool accept}) async =>
      calls.add('answer $user $accept');

  @override
  Future<PersonalInviteLink> personalInvite({required bool renew}) async => PersonalInviteLink(
    code: renew ? 'NEW' : 'OLD',
    link: 'https://example.org/join#invite=${renew ? 'NEW' : 'OLD'}&from=me',
    right: inviteRight,
  );

  InviteRight inviteRight = InviteRight.many;
  List<OneTimeInviteLink> oneTime = [];

  @override
  Future<List<OneTimeInviteLink>> oneTimeInvites() async => oneTime;

  @override
  Future<OneTimeInviteLink> addOneTimeInvite() async =>
      const OneTimeInviteLink(code: 'ONE', link: 'https://example.org/join#invite=ONE&from=me', createdAt: 0);

  @override
  Future<void> deleteOneTimeInvite({required String code}) async => calls.add('delete invite $code');

  @override
  Future<void> removeContact({required String address}) async => calls.add('remove $address');

  @override
  Future<void> setBlocked({required String address, required bool blocked}) async =>
      calls.add('block $address $blocked');

  @override
  Future<void> acceptRequest({required String id}) async => calls.add('accept $id');

  @override
  Future<String> openDm({required String address}) async {
    if (closedTo.contains(address)) {
      throw const CoreError(kind: CoreErrorKind.api, apiCode: ErrorCode.forbidden, message: '');
    }
    calls.add('dm $address');
    return '!dm@example.org';
  }

  @override
  Future<List<Person>> searchPeople({required String query}) async => [
    Person(hideCommon: false, address: '$query@example.org', displayName: query),
  ];

  @override
  Future<bool> requestContact({required String address, String? note, String? code}) async {
    calls.add('request $address${note == null ? '' : ' «$note»'}${code == null ? '' : ' code=$code'}');
    return code != null;
  }
}

TimelineItem message(
  String id,
  String sender,
  String text, {
  int seq = 1,
  bool mine = false,
  List<MarkupSpan>? spans,
  Forwarded? forwarded,
  bool read = false,
  int? ttl,
  int? expiresAt,
  bool silent = false,
  StickerInfo? sticker,
  List<String> youtube = const [],
  SpaceInviteCard? spaceInvite,
  List<Attachment> attachments = const [],
  P2pFile? p2p,
  bool spoiler = false,
  ReplyPreview? reply,
  List<ReactionGroup> reactions = const [],
  bool mentionsMe = false,
}) => TimelineItem(
  mentionsMe: mentionsMe,
  spoiler: spoiler,
  reply: reply,
  id: id,
  seq: seq,
  sender: sender,
  senderName: sender.split('@').first,
  mine: mine,
  ts: 1766116800000 + seq,
  kind: ItemKind.message,
  text: text,
  spans: spans ?? [if (text.isNotEmpty) plainSpan(text)],
  forwarded: forwarded,
  attachments: attachments,
  p2P: p2p,
  edited: false,
  reactions: reactions,
  state: SendState.sent,
  read: read,
  ttl: ttl,
  expiresAt: expiresAt,
  silent: silent,
  sticker: sticker,
  youtube: youtube,
  spaceInvite: spaceInvite,
);

/// A screen inside the app with a fake client. [app] is the root to put it in
/// instead of a plain one in [theme] and [language].
Future<ProviderContainer> pumpWithClient(
  WidgetTester tester,
  FakeClient client,
  Widget screen, {
  Session? session,
  CallEngine? engine,
  FakeMicrophone? microphone,
  FakeSpeech? speech,
  FakeVideoRecorder? videoRecorder,
  List<Override> overrides = const [],
  String language = 'en',
  AppThemeId theme = AppThemeId.dark,
  Widget Function(Widget screen)? app,
}) async {
  tester.view.physicalSize = const Size(1280, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final c = ProviderContainer(
    overrides: [
      clientProvider.overrideWithValue(client),
      desktopShellProvider.overrideWithValue(null),
      speechCoreProvider.overrideWithValue(speech ?? FakeSpeech()),
      videoRecorderProvider.overrideWithValue(videoRecorder ?? (FakeVideoRecorder()..supported = false)),
      ...overrides,
      if (engine != null) ...[
        callEngineFactoryProvider.overrideWithValue(() => engine),
        microphoneProvider.overrideWithValue(microphone ?? FakeMicrophone()),
        callCipherProvider.overrideWithValue(FakeCipher()),
        callRecorderProvider.overrideWithValue(FakeRecorder()),
        soundPlayerProvider.overrideWithValue(FakeSounds()),
        screenOverlayProvider.overrideWithValue(FakeOverlay()),
      ],
      if (session != null) ...[
        currentSessionProvider.overrideWithValue(session),
        accountStatusProvider.overrideWith((_) async => null),
        discoverableProvider.overrideWith((_) async => true),
        birthdayProvider.overrideWith((_) async => null),
      ],
    ],
  );
  addTearDown(c.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: c,
      child:
          app?.call(screen) ??
          MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: buildThemeData(tokensFor(theme)),
            // A test may turn the screen into a phone on the way.
            builder: (_, child) => LayoutBuilder(
              builder: (_, _) => Theme(
                data: buildThemeData(tokensFor(theme).copyWith(touch: isAndroid)),
                child: child!,
              ),
            ),
            locale: Locale(language),
            supportedLocales: L10n.supportedLocales,
            localizationsDelegates: const [
              L10n.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: Material(child: screen),
          ),
    ),
  );
  await tester.pumpAndSettle();
  return c;
}

MarkupSpan plainSpan(String text, {bool bold = false, bool spoiler = false, SpanMention? mention}) => MarkupSpan(
  text: text,
  bold: bold,
  italic: false,
  underline: false,
  strike: false,
  code: false,
  spoiler: spoiler,
  mention: mention,
);

/// An open account for screens that need one (settings, the bottom panel).
const fakeSession = Session(
  address: 'sergey@example.org',
  displayName: 'Sergey',
  apiUrl: 'https://example.org/',
  token: 'token',
  deviceId: 'DEV_test',
  identityKey: 'id',
  deviceKey: 'dev',
  backupKey: 'bk',
);

/// Drawing over the screen without system windows.
class FakeOverlay implements ScreenOverlay {
  (ScreenSource, DrawBoard)? shown;

  @override
  void show(ScreenSource source, DrawBoard board) => shown = (source, board);

  @override
  void hide() => shown = null;

  @override
  void select(String? id) {}

  @override
  Size? sizeOf(ScreenSource source) => const Size(1920, 1080);

  StreamController<OverlayPoint> points = StreamController();
  final hotkeys = StreamController<void>.broadcast();

  @override
  bool get supported => true;

  @override
  Stream<OverlayPoint> pen(ScreenSource source) => (points = StreamController()).stream;

  @override
  void penStop() {}

  @override
  Stream<void> hotkey() => hotkeys.stream;

  @override
  void hotkeyStop() {}

  /// Keys held in other programs.
  final held = <int>{};

  @override
  List<bool> keysDown(List<int> keys) => [for (final k in keys) held.contains(k)];
}
