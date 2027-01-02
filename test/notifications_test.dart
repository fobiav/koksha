import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/core/calls/calls.dart';
import 'package:koksha/core/desktop/desktop.dart';
import 'package:koksha/core/messaging/messaging.dart';
import 'package:koksha/core/notifications/notifications.dart';
import 'package:koksha/core/platform.dart';
import 'package:koksha/core/settings/settings_registry.dart';
import 'package:koksha/core/settings/settings_store.dart';
import 'package:koksha/core/sound/sounds.dart';
import 'package:koksha/core/windows/windows.dart';

import 'support/fake_client.dart';
import 'support/fake_notifications.dart';
import 'support/fake_windows.dart';

class FakeSounds implements SoundPlayer {
  final played = <AppSound>[];

  @override
  void play(AppSound sound) => played.add(sound);

  @override
  void preview(AppSound sound) => played.add(sound);

  @override
  void loop(AppSound sound, bool on) {}
}

class _Watched extends Notifier<WatchedNotices> {
  @override
  WatchedNotices build() => (screen: false, app: false);
  void set(bool on) => state = (screen: on, app: on);
}

ClientUpdate msg(String room, {String? body = 'hello'}) => ClientUpdate(
  muted: false,
  kind: UpdateKind.message,
  roomId: room,
  users: const ['@anna:x'],
  title: 'Anna',
  body: body,
);

RoomItem _room(String id, String title, {int unread = 0}) => RoomItem(
  canInvite: true,
  canCreateChannels: true,
  proposals: 0,
  roomId: id,
  kind: RoomKind.dm,
  title: title,
  memberCount: 2,
  unread: unread,
  myRole: Role.member,
  peerDeleted: false,
  unused: false,
  archived: false,
  pinned: false,
  muted: false,
  markedUnread: false,
  mentioned: false,
  mentionsQuiet: false,
  groupMentionsQuiet: false,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('no notification about a chat open in the active window', () {
    bool ask(NotifyMode mode, RoomKind kind, String? onScreen) =>
        shouldNotify(mode: mode, kind: kind, roomOnScreen: onScreen, roomId: '!a');
    expect(ask(NotifyMode.all, RoomKind.group, '!a'), isFalse);
    expect(ask(NotifyMode.all, RoomKind.group, '!b'), isTrue);
    expect(ask(NotifyMode.all, RoomKind.group, null), isTrue);
    expect(ask(NotifyMode.personal, RoomKind.group, null), isFalse);
    expect(ask(NotifyMode.personal, RoomKind.dm, null), isTrue);
    expect(ask(NotifyMode.off, RoomKind.dm, null), isFalse);

    bool called(NotifyMode mode, {required bool called, String? onScreen}) => shouldNotify(
      mode: mode,
      kind: RoomKind.group,
      roomOnScreen: onScreen,
      roomId: '!a',
      muted: true,
      called: called,
    );
    expect(called(NotifyMode.all, called: false), isFalse);
    expect(called(NotifyMode.all, called: true), isTrue);
    expect(called(NotifyMode.personal, called: true), isTrue);
    expect(called(NotifyMode.off, called: true), isFalse);
    expect(called(NotifyMode.all, called: true, onScreen: '!a'), isFalse);
  });

  late FakeClient client;
  late FakeNotifications sys;
  late int taps;
  late int flashes;
  late FakeSounds sounds;
  late FakeWindows windows;

  ProviderContainer container({bool Function()? focus, List<Override> more = const []}) {
    final c = ProviderContainer(
      overrides: [
        clientProvider.overrideWithValue(client),
        systemNotificationsProvider.overrideWithValue(sys),
        windowBackendProvider.overrideWithValue(windows),
        soundPlayerProvider.overrideWithValue(sounds),
        desktopShellProvider.overrideWithValue(null),
        windowFocusProvider.overrideWithValue(focus),
        flashWindowProvider.overrideWithValue(() => flashes++),
        notificationAvatarProvider.overrideWithValue((address, name) async => '/tmp/$address.png'),
        onNotificationTapProvider.overrideWithValue(() => taps++),
        ...more,
      ],
    );
    addTearDown(c.dispose);
    // As in the app: the service is on while someone watches it.
    c.listen(messageNotificationsProvider, (_, _) {});
    c.listen(popupWindowProvider, (_, _) {});
    return c;
  }

  setUp(() {
    client = FakeClient();
    windows = FakeWindows();
    sys = FakeNotifications();
    taps = 0;
    flashes = 0;
    sounds = FakeSounds();
  });

  // The second turn: a pop-up window is opened on its own one.
  Future<void> flush() async {
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
  }

  test('what came without a connection does not pile up over the chat list', () async {
    ClientUpdate missed(String room) => ClientUpdate(
      muted: false,
      kind: UpdateKind.missed,
      roomId: room,
      users: const ['@anna:x'],
      title: 'Anna',
      body: 'hello',
    );
    final c = container();
    client.push(missed('!a'));
    await flush();
    expect(c.read(noticesProvider), isEmpty);
    expect(sounds.played, isEmpty);

    c.read(appActiveProvider.notifier).set(false);
    client.push(missed('!a'));
    await flush();
    expect(sys.shown.single.payload, '!a');
  });

  test('a press on a notification leaves full screen and shows the new message', () async {
    final c = container();
    c.read(fullscreenStreamProvider.notifier).set(const StreamWindowTarget('anna', screen: true));
    c.read(openNotifiedProvider)('!a');
    expect(c.read(fullscreenStreamProvider), isNull);
    expect(c.read(selectedRoomProvider), '!a');
    expect(c.read(jumpProvider('!a')), JumpTarget.newest);
  });

  test('a chat read on another device takes its notification away', () async {
    final c = container();
    client.roomList = [_room('!a', 'Anna', unread: 1), _room('!b', 'Boris', unread: 1)];
    client.push(msg('!a'));
    await flush();
    c.read(appActiveProvider.notifier).set(false);
    client.push(msg('!a'));
    client.push(msg('!b'));
    await flush();
    expect(sys.shown, hasLength(2));

    client.roomList = [_room('!a', 'Anna'), _room('!b', 'Boris', unread: 1)];
    client.push(const ClientUpdate(muted: false, kind: UpdateKind.rooms, users: []));
    await flush();
    expect(sys.hidden, [sys.shown.first.id]);
    expect(c.read(noticesProvider), isEmpty);
  });

  test('a new message is shown, a press opens the chat', () async {
    final c = container();
    c.read(selectedRoomProvider.notifier).select('!a');
    client.push(msg('!a'));
    await flush();
    expect(sys.shown, isEmpty, reason: 'the chat is open and the window is active');

    // The window is in front: a card inside the app.
    client.push(msg('!b'));
    await flush();
    expect(sys.shown, isEmpty);
    expect(c.read(noticesProvider).single.title, 'Anna');
    expect(c.read(noticesProvider).single.address, '@anna:x');
    expect(sounds.played, [AppSound.message]);
    expect(flashes, 0);

    c.read(appActiveProvider.notifier).set(false);
    client.push(msg('!b'));
    await flush();
    expect(sys.shown.single.title, 'Anna');
    expect(sys.shown.single.body, 'hello');
    expect(sys.shown.single.image, '/tmp/@anna:x.png');
    expect(flashes, 1);

    sys.tap!('!b');
    expect(c.read(selectedRoomProvider), '!b');
    expect(taps, 1);
    expect(c.read(noticesProvider), isEmpty, reason: 'the chat is open: no card needed');
  });

  test('without the text and with notifications off', () async {
    final c = container();
    c.read(appActiveProvider.notifier).set(false);
    c.read(settingsProvider.notifier).set(notifyHideSetting, NotifyHide.text);
    client.push(msg('!a'));
    await flush();
    expect(sys.shown.single.body, 'New message');
    expect(sys.shown.single.title, 'Anna');

    c.read(settingsProvider.notifier).set(notifyHideSetting, NotifyHide.all);
    client.push(msg('!a'));
    await flush();
    expect(sys.shown.last.title, 'Koksha');
    expect(sys.shown.last.image, isNull);

    c.read(settingsProvider.notifier).set(awayNotifySetting, AwayNotify.none);
    client.push(msg('!a'));
    await flush();
    expect(sys.shown, hasLength(2));
  });

  test('a muted chat tells about mentions, each kind by its own switch', () async {
    final c = container();
    final set = c.read(settingsProvider.notifier).set;
    Future<int> cards(MentionKind? mention) async {
      c.read(noticesProvider.notifier).clearFor('!a');
      client.push(
        ClientUpdate(
          kind: UpdateKind.message,
          roomId: '!a',
          users: const ['@anna:x'],
          title: 'Anna',
          body: 'hey',
          mention: mention,
          muted: true,
        ),
      );
      await flush();
      return c.read(noticesProvider).length;
    }

    expect(await cards(null), 0);
    expect(await cards(MentionKind.me), 1);
    expect(await cards(MentionKind.group), 1);
    set(mentionsAllSetting, false);
    expect(await cards(MentionKind.group), 0);
    expect(await cards(MentionKind.me), 1);
    set(mentionsMeSetting, false);
    expect(await cards(MentionKind.me), 0);
  });

  test('the former switch of the text is carried over', () {
    expect(notifyHideSetting.decode('0'), NotifyHide.text);
    expect(notifyHideSetting.decode('1'), NotifyHide.nothing);
    expect(notifyHideSetting.decode(notifyHideSetting.encode(NotifyHide.all)), NotifyHide.all);
  });

  test('a picture without words is told about and shown', () async {
    final c = container();
    final picture = Attachment(
      uri: 'u',
      name: 'cat.png',
      mime: 'image/png',
      size: BigInt.from(10),
      key: 'k',
      sha256: 's',
    );
    client.push(
      ClientUpdate(
        muted: false,
        kind: UpdateKind.message,
        roomId: '!a',
        users: const ['@anna:x'],
        title: 'Anna',
        picture: picture,
      ),
    );
    await flush();
    expect(c.read(noticesProvider).single.text, 'Photo');
    expect(c.read(noticesProvider).single.picture, picture);
  });

  test('those who watch the screen see other cards, under the real ones', () async {
    final watched = NotifierProvider<_Watched, WatchedNotices>(_Watched.new);
    final c = container(
      more: [
        watchedNoticesProvider.overrideWith((ref) => ref.watch(watched)),
        popupsKeptFromShareProvider.overrideWithValue(true),
      ],
    );
    c.read(settingsProvider.notifier).set(awayNotifySetting, AwayNotify.popups);
    c.read(appActiveProvider.notifier).set(false);
    client.push(msg('!a'));
    await flush();
    expect(windows.opened.single.options.hiddenFromShare, isTrue);

    c.read(watched.notifier).set(true);
    await flush();
    final open = windows.opened.where((w) => !w.closed).toList();
    expect([for (final w in open) w.options.hiddenFromShare], [false, true]);
    expect(open.first.options.size, open.last.options.size);

    c.read(watched.notifier).set(false);
    await flush();
    expect(windows.opened.where((w) => !w.closed).single.options.hiddenFromShare, isTrue);

    // The system cannot be asked to hide a part: it is told nothing.
    c.read(watched.notifier).set(true);
    c.read(settingsProvider.notifier).set(awayNotifySetting, AwayNotify.system);
    client.push(msg('!b'));
    await flush();
    expect(sys.shown.single.title, 'Koksha');
    expect(sys.shown.single.body, 'New message');
  });

  test('a phone with the app away: the sound is made by the system, or by nobody', () async {
    debugPhoneOverride = true;
    addTearDown(() => debugPhoneOverride = null);
    final c = container();
    c.read(appActiveProvider.notifier).set(false);
    client.push(msg('!a'));
    await flush();
    expect(sys.shown, hasLength(1));
    expect(sys.silent, isEmpty);

    c.read(settingsProvider.notifier).set(messageSoundSetting, false);
    client.push(msg('!b'));
    await flush();
    expect(sys.silent, ['!b']);
    expect(sounds.played, isEmpty);

    c.read(settingsProvider.notifier).set(messageSoundSetting, true);
    c.read(appActiveProvider.notifier).set(true);
    client.push(msg('!c'));
    await flush();
    expect(sounds.played, [AppSound.message]);
  });

  test('a pop-up window is not opened while the change from the core is being handled', () async {
    final c = container();
    c.read(settingsProvider.notifier).set(awayNotifySetting, AwayNotify.popups);
    c.read(appActiveProvider.notifier).set(false);
    c.read(popupsProvider.notifier).add(payload: '!a', address: '', title: 'Anna', text: 'hello');
    c.read(popupsProvider);
    expect(windows.opened, isEmpty);
    await flush();
    expect(windows.opened, hasLength(1));
  });

  test('no sound, no cards, and no more than three cards', () async {
    final c = container();
    final set = c.read(settingsProvider.notifier).set;
    for (var i = 0; i < 5; i++) {
      client.push(msg('!$i'));
    }
    await flush();
    expect(c.read(noticesProvider).map((n) => n.payload), ['!4', '!3', '!2']);

    set(messageSoundSetting, false);
    set(noticeCardsSetting, false);
    client.push(msg('!9'));
    await flush();
    expect(c.read(noticesProvider), hasLength(3));
    expect(sounds.played, hasLength(5));

    set(notifyModeSetting, NotifyMode.off);
    c.read(appActiveProvider.notifier).set(false);
    client.push(msg('!9'));
    await flush();
    expect(sys.shown, isEmpty);
    expect(flashes, 0);
  });

  test('started in the tray: a pop-up, not a card in the hidden window', () async {
    var focused = false;
    final c = container(focus: () => focused);
    c.read(settingsProvider.notifier).set(awayNotifySetting, AwayNotify.popups);
    client.push(msg('!a'));
    await flush();
    expect(c.read(noticesProvider), isEmpty);
    expect(windows.opened, hasLength(1));
    expect(c.read(roomOnScreenProvider), isNull);

    // The window is opened, but the system still says nothing.
    focused = true;
    await Future<void>.delayed(const Duration(milliseconds: 1100));
    expect(c.read(appActiveProvider), isTrue);
    expect(windows.opened.single.closed, isTrue);
  });

  test('own popups instead of the system ones', () async {
    final c = container();
    c.read(settingsProvider.notifier).set(awayNotifySetting, AwayNotify.popups);
    c.read(appActiveProvider.notifier).set(false);
    client.push(msg('!a'));
    await flush();
    expect(sys.shown, isEmpty);
    final w = windows.opened.single;
    expect(w.options.passive, isTrue);
    expect(w.options.size.height, popupHeight + popupEdges.vertical);
    expect(c.read(roomOnScreenProvider), isNull);

    client.push(msg('!b'));
    await flush();
    expect(windows.opened, hasLength(1), reason: 'one window for all cards');
    expect(w.size!.height, popupHeight * 2 + popupGap + popupEdges.vertical);

    c.read(appActiveProvider.notifier).set(true);
    await flush();
    expect(w.closed, isTrue, reason: 'the app is in front again');
  });
}
