import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/gestures.dart' show PointerDeviceKind, PointerScrollEvent, kSecondaryButton;
import 'package:flutter/rendering.dart' show RendererBinding;
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/core/calls/call_stats.dart';
import 'package:koksha/core/calls/calls.dart';
import 'package:koksha/core/calls/microphone.dart';
import 'package:koksha/core/calls/phone_camera.dart';
import 'package:koksha/core/calls/screen_overlay.dart';
import 'package:koksha/core/calls/voice_place.dart';
import 'package:koksha/core/desktop/desktop.dart';
import 'package:koksha/core/errors.dart';
import 'package:koksha/core/messaging/messaging.dart';
import 'package:koksha/core/notifications/call_service.dart';
import 'package:koksha/core/notifications/notifications.dart';
import 'package:koksha/core/platform.dart';
import 'package:koksha/core/settings/setting.dart';
import 'package:koksha/core/settings/settings_registry.dart';
import 'package:koksha/core/settings/settings_request.dart';
import 'package:koksha/core/settings/settings_store.dart';
import 'package:koksha/core/sound/sounds.dart';
import 'package:koksha/core/windows/windows.dart';
import 'package:koksha/features/calls/ui/call_actions.dart';
import 'package:koksha/features/calls/ui/call_buttons.dart';
import 'package:koksha/features/calls/ui/call_panel.dart';
import 'package:koksha/features/calls/ui/draw_layer.dart';
import 'package:koksha/features/calls/ui/mini_call_view.dart' show miniFocus;
import 'package:koksha/features/calls/ui/phone_camera_bar.dart';
import 'package:koksha/features/calls/ui/remote_surface.dart' show RemoteControlSurface, StreamLayers, fitContain;
import 'package:koksha/features/calls/ui/stream_view.dart';
import 'package:koksha/features/chats/ui/chat_view.dart';
import 'package:koksha/l10n/l10n.dart';
import 'package:koksha/ui/kit/kit.dart'
    show
        AppIcons,
        AppButton,
        AppDrawSurface,
        AppEqualizer,
        AppPointer,
        AppPointerLook,
        AppPressMark,
        AppPreviewTile,
        AppSlider,
        AppVideoTile,
        DrawStroke,
        DrawTool,
        boardAspect,
        AppZoomBar;
import 'package:koksha/ui/theme/themes.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_client.dart';
import 'support/fake_engine.dart';
import 'support/fake_microphone.dart';
import 'support/fake_notifications.dart';
import 'support/fake_windows.dart';

/// The other end is this same object: what is sent stays in [sent].
class FakeLine implements RemoteLine {
  final sent = <(Map<String, Object?>, bool)>[];
  final accepted = <String>[], answered = <String>[];
  bool closed = false;

  @override
  bool up = false;

  @override
  Future<String> offer(List<String> stun) async => 'offer';

  @override
  Future<String> answer(String offer, List<String> stun) async {
    answered.add(offer);
    return 'answer';
  }

  @override
  void accept(String answer) => accepted.add(answer);

  @override
  bool send(Map<String, Object?> message, {bool movement = false}) {
    if (up) sent.add((message, movement));
    return up;
  }

  @override
  ({double ms, double lost})? get trip => up ? (ms: 1, lost: 0) : null;

  @override
  void close() {
    up = false;
    closed = true;
  }
}

class FakeInput implements RemoteInput {
  bool mouse = true, keyboard = true;

  @override
  void permit({required bool mouse, required bool keyboard}) {
    this.mouse = mouse;
    this.keyboard = keyboard;
  }

  (bool, ClosedWindow?) system = (false, null);
  ClosedWindow? refused;

  @override
  void openSystem({bool all = false, ClosedWindow? one}) => system = (all, one);

  @override
  ClosedWindow? closed() {
    final window = refused;
    refused = null;
    return window;
  }

  final log = <String>[];
  ScreenSource? source;

  @override
  bool get supported => true;

  @override
  (int, int)? begin(ScreenSource source) {
    this.source = source;
    return (1920, 1080);
  }

  @override
  void end() => log.add('end');

  @override
  void move(double x, double y) => log.add('m $x $y');

  @override
  void button(CtlButton b, bool down) => log.add('b ${b.name} $down');

  @override
  void wheel(int notches) => log.add('w $notches');

  @override
  void key(int hid, bool down) => log.add('k $hid $down');

  @override
  String journal() => '';

  @override
  double? delay() => 1.5;

  RemoteCursor? pointer;
  bool hidden = false;

  @override
  void hideCursor(bool on) => hidden = on;

  @override
  RemoteCursor? cursor() => pointer;

  bool stopKey = false;

  @override
  bool stopPressed() => stopKey;
}

/// I control Bob's screen; what is sent does not matter.
class _Controlling extends RemoteControlController {
  @override
  RemoteControlState build() => const RemoteControlState(controlling: '$bob|B');

  @override
  void move(double x, double y) {}

  @override
  void key(int hid, bool down) {}

  @override
  void button(CtlButton b, bool down) {
    if (down) presses.add(b);
  }

  final presses = <CtlButton>[];

  final wheels = <int>[];

  @override
  void wheel(int notches) => wheels.add(notches);
}

class _Cursors extends RemoteCursors {
  @override
  Map<String, RemoteCursor> build() => const {};

  void put(RemoteCursor? cursor) => state = {'$bob|B': ?cursor};
}

const me = 'me@example.org';
const bob = 'bob@example.org';

CallMemberInfo member(String user, String device, int at, {bool self = false}) =>
    CallMemberInfo(muted: false, user: user, name: user.split('@').first, deviceId: device, joinedAt: at, me: self);

CallInfo callOf(List<CallMemberInfo> members, {String startedBy = me}) =>
    CallInfo(callId: 'c1', roomId: '!r', startedBy: startedBy, startedAt: 1, members: members);

ClientUpdate callUpdate(CallInfo? call) =>
    ClientUpdate(muted: false, kind: UpdateKind.call, roomId: '!r', users: const [], call: call);

/// A picture of one pixel.
final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
);

void main() {
  late FakeClient client;
  late FakeEngine engine;
  late FakeSounds sounds;
  late FakeRecorder recorder;
  late FakeInput input;
  late FakeLine line;
  late List<bool> mini;
  late FakeWindows windows;

  /// The encoder of the video card, if this computer has one.
  List<String> card = [];
  setUp(() => card = []);

  ProviderContainer container({
    ScreenOverlay? overlay,
    SystemNotifications? notifications,
    FakeMicrophone? microphone,
    bool controlling = false,
    List<Override> more = const [],
  }) {
    final c = ProviderContainer(
      overrides: [
        clientProvider.overrideWithValue(client),
        callEngineFactoryProvider.overrideWithValue(() => engine),
        cameraPreviewProvider.overrideWithValue(FakeCameraPreview.new),
        mediaDevicesProvider.overrideWith((_) => Stream.value(const [])),
        soundPlayerProvider.overrideWithValue(sounds),
        callCipherProvider.overrideWithValue(FakeCipher()),
        cardEncodersProvider.overrideWithValue(() async => card),
        microphoneProvider.overrideWithValue(microphone ?? (FakeMicrophone()..supported = false)),
        callRecorderProvider.overrideWithValue(recorder),
        remoteInputProvider.overrideWithValue(input),
        remoteLineProvider.overrideWithValue(line),
        miniWindowProvider.overrideWithValue(mini.add),
        desktopShellProvider.overrideWithValue(null),
        if (controlling) remoteControlProvider.overrideWith(_Controlling.new),
        windowBackendProvider.overrideWithValue(windows),
        if (notifications != null) systemNotificationsProvider.overrideWithValue(notifications),
        screenOverlayProvider.overrideWithValue(overlay ?? FakeOverlay()),
        recordingsDirProvider.overrideWithValue(() async => Directory.systemTemp.createTempSync('rec')),
        ...more,
      ],
    );
    addTearDown(c.dispose);
    c.listen(activeCallProvider, (_, _) {});
    c.listen(incomingCallProvider, (_, _) {});
    c.listen(micProcessingProvider, (_, _) {});
    return c;
  }

  setUp(() {
    client = FakeClient();
    engine = FakeEngine();
    sounds = FakeSounds();
    recorder = FakeRecorder();
    input = FakeInput();
    line = FakeLine();
    mini = [];
    windows = FakeWindows();
  });

  Future<void> flush() => Future<void>.delayed(Duration.zero);

  test('the key keeper is the device that joined before all others', () {
    final call = callOf([member(bob, 'B', 20), member(me, 'A', 10, self: true)]);
    expect(keyHolder(call.members)?.user, me);
  });

  test('an account is in one call at a time: the device that joined last stays', () async {
    client.onJoin = (_) => JoinedCall(
      call: callOf([member(bob, 'B', 5), member(me, 'A', 10, self: true)]),
      url: 'wss://lk',
      livekitRoom: 'koksha',
      token: 't',
      identity: '$me|A',
    );
    final c = container();
    c.listen(elsewhereCallProvider, (_, _) {});
    await c.read(activeCallProvider.notifier).join('!r');
    expect(c.read(activeCallProvider), isNotNull);

    // Joined earlier: that device is about to leave by itself.
    client.push(callUpdate(callOf([member(bob, 'B', 5), member(me, 'PC', 7), member(me, 'A', 10, self: true)])));
    await flush();
    expect(c.read(activeCallProvider), isNotNull);

    client.push(callUpdate(callOf([member(bob, 'B', 5), member(me, 'A', 10, self: true)])));
    await flush();

    // Another call, joined later: this device leaves and offers to take that call over.
    final other = CallInfo(callId: 'c2', roomId: '!s', startedBy: bob, startedAt: 1, members: [member(me, 'PC', 20)]);
    client.push(ClientUpdate(muted: false, kind: UpdateKind.call, roomId: '!s', users: const [], call: other));
    await flush();
    await flush();
    expect(c.read(activeCallProvider), isNull);
    expect(client.calls, contains('leave !r'));
    expect(c.read(elsewhereCallProvider)?.callId, 'c2');
    expect(c.read(incomingCallProvider), isNull);
  });

  test('a phone shows a notification of the call; the microphone is given to it on the screen only', () async {
    // ignore: invalid_use_of_visible_for_testing_member
    debugPhoneOverride = true;
    // ignore: invalid_use_of_visible_for_testing_member
    addTearDown(() => debugPhoneOverride = null);
    TestWidgetsFlutterBinding.ensureInitialized();
    client.onJoin = (_) => JoinedCall(
      call: callOf([member(me, 'A', 10, self: true)]),
      url: 'wss://lk',
      livekitRoom: 'koksha',
      token: 't',
      identity: '$me|A',
    );
    engine.people = const [EngineParticipant(identity: '$me|A', local: true, micOn: true)];
    final sys = FakeNotifications();
    final c = container(notifications: sys);
    c.read(appActiveProvider.notifier).set(true);
    c.listen(callServiceProvider, (_, _) {});
    await c.read(activeCallProvider.notifier).join('!r');
    engine.changesForTest();
    await flush();
    expect(sys.calls.single, endsWith('!r mic:true camera:false'));

    // The camera is turned on, but the app is not on the screen: later.
    c.read(appActiveProvider.notifier).set(false);
    engine.people = const [EngineParticipant(identity: '$me|A', local: true, micOn: true, cameraOn: true)];
    engine.changesForTest();
    await flush();
    expect(sys.calls, hasLength(1));
    c.read(appActiveProvider.notifier).set(true);
    await flush();
    expect(sys.calls.last, endsWith('!r mic:true camera:true'));

    await c.read(activeCallProvider.notifier).leave();
    await flush();
    expect(sys.calls.last, 'end');
  });

  test('noise on a phone goes back to the call when the network cannot keep up', () async {
    // ignore: invalid_use_of_visible_for_testing_member
    debugPhoneOverride = true;
    // ignore: invalid_use_of_visible_for_testing_member
    addTearDown(() => debugPhoneOverride = null);
    client.onJoin = (_) => JoinedCall(
      call: callOf([member(me, 'A', 10, self: true)]),
      url: 'wss://lk',
      livekitRoom: 'koksha',
      token: 't',
      identity: '$me|A',
    );
    final mic = FakeMicrophone();
    final c = container(microphone: mic);
    await c.read(activeCallProvider.notifier).join('!r');
    await flush();
    expect(mic.attached, 1);
    expect(engine.mic?.noiseSuppression, isTrue);
    c.read(settingsProvider.notifier).set(phoneNoiseSetting, PhoneNoise.network);
    await flush();
    expect(engine.mic?.noiseSuppression, isFalse);
    mic.state = VoiceState.slow;
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    expect(engine.mic?.noiseSuppression, isTrue);
    await c.read(activeCallProvider.notifier).leave();
  });

  test('a phone shares its screen after the notification says so, and does not return to it by itself', () async {
    // ignore: invalid_use_of_visible_for_testing_member
    debugPhoneOverride = true;
    // ignore: invalid_use_of_visible_for_testing_member
    addTearDown(() => debugPhoneOverride = null);
    TestWidgetsFlutterBinding.ensureInitialized();
    client.onJoin = (_) => JoinedCall(
      call: callOf([member(me, 'A', 10, self: true)]),
      url: 'wss://lk',
      livekitRoom: 'koksha',
      token: 't',
      identity: '$me|A',
    );
    engine.people = const [EngineParticipant(identity: '$me|A', local: true, micOn: true)];
    final sys = FakeNotifications();
    final c = container(notifications: sys);
    c.read(appActiveProvider.notifier).set(true);
    c.listen(callServiceProvider, (_, _) {});
    final ctl = c.read(activeCallProvider.notifier);
    await ctl.join('!r');
    engine.changesForTest();
    await flush();

    // The question of the system covers the app for a moment.
    c.read(appActiveProvider.notifier).set(false);
    final ready = c.read(callServiceProvider.notifier).prepareScreen();
    await flush();
    expect(sys.calls, hasLength(1));
    c.read(appActiveProvider.notifier).set(true);
    await ready;
    expect(sys.calls.last, endsWith('!r mic:true camera:false screen'));

    await ctl.startScreenShare(const ScreenSource(id: '', name: '', window: false));
    expect(engine.shareOptions?.codec, ScreenCodec.h264);
    expect(engine.shareOptions?.mode, ScreenMode.video);
    await flush();
    expect(sys.calls, hasLength(2));

    await ctl.stopScreenShare();
    await flush();
    expect(sys.calls.last, endsWith('!r mic:true camera:false'));
  });

  test('the first in the call makes the key and hands it to those who join, a new one after someone leaves', () async {
    final alone = callOf([member(me, 'A', 10, self: true)]);
    client.onJoin = (_) =>
        JoinedCall(call: alone, url: 'wss://lk', livekitRoom: 'koksha', token: 't', identity: '$me|A');
    final c = container();
    await c.read(activeCallProvider.notifier).join('!r');
    expect(engine.connectedKey, hasLength(32));
    expect(c.read(activeCallProvider)?.phase, CallPhase.live);

    // Bob joined: he gets the current key.
    client.push(callUpdate(callOf([member(me, 'A', 10, self: true), member(bob, 'B', 20)])));
    await flush();
    expect(client.sentKeys.single.to, ['$bob|B']);
    expect(client.sentKeys.single.key, engine.connectedKey);
    expect(client.sentKeys.single.index, 0);

    // Bob left: a new key number 1 for everyone who stays, then applied on this
    // side.
    client.push(callUpdate(alone));
    await flush();
    expect(client.sentKeys.last.index, 1);
    expect(client.sentKeys.last.to, isEmpty);
    await Future<void>.delayed(keySwitchDelay + const Duration(milliseconds: 100));
    expect(engine.keys.single.$2, 1);
    expect(engine.keys.single.$1, isNot(engine.connectedKey));
  });

  test('someone who joined later waits for the key; the call ended: hung up', () async {
    final call = callOf([member(bob, 'B', 10), member(me, 'A', 20, self: true)], startedBy: bob);
    client.onJoin = (_) =>
        JoinedCall(call: call, url: 'wss://lk', livekitRoom: 'koksha', token: 't', identity: '$me|A');
    final c = container();
    await c.read(activeCallProvider.notifier).join('!r');
    expect(engine.connectedKey, isNull);
    expect(c.read(activeCallProvider)?.phase, CallPhase.waitingKey);

    final key = Uint8List.fromList(List<int>.filled(32, 5));
    client.push(
      ClientUpdate(
        muted: false,
        kind: UpdateKind.callKey,
        roomId: '!r',
        users: const [],
        callKey: CallKey(roomId: '!r', callId: 'c1', key: key, index: 3, sender: bob, senderDevice: 'B'),
      ),
    );
    await flush();
    expect(engine.keys.single, (key, 3));
    expect(c.read(activeCallProvider)?.phase, CallPhase.live);

    client.push(callUpdate(null));
    await flush();
    await flush();
    expect(c.read(activeCallProvider), isNull);
    expect(engine.connected, isFalse);
    expect(client.calls, contains('leave !r'));
  });

  ClientUpdate keyUpdate(Uint8List key, int index) => ClientUpdate(
    muted: false,
    kind: UpdateKind.callKey,
    roomId: '!r',
    users: const [],
    callKey: CallKey(roomId: '!r', callId: 'c1', key: key, index: index, sender: bob, senderDevice: 'B'),
  );

  EngineParticipant present(String identity) => EngineParticipant(
    identity: identity,
    local: identity.startsWith(me),
    speaking: false,
    micOn: true,
    cameraOn: false,
    screenOn: false,
  );

  test('several people left in a row: the key is changed once more, not once for each', () async {
    const eve = '@eve:b';
    final mine = member(me, 'A', 10, self: true);
    client.onJoin = (_) => JoinedCall(
      call: callOf([mine, member(bob, 'B', 20), member(eve, 'E', 30)], startedBy: me),
      url: 'wss://lk',
      livekitRoom: 'koksha',
      token: 't',
      identity: '$me|A',
    );
    final c = container();
    await c.read(activeCallProvider.notifier).join('!r');
    client.push(keyUpdate(Uint8List.fromList(List.filled(32, 7)), 3));
    await flush();
    client.sentKeys.clear();
    engine.keys.clear();
    for (var i = 0; i < 5; i++) {
      client.push(callUpdate(callOf([mine, member(eve, 'E', 30)], startedBy: me)));
      client.push(callUpdate(callOf([mine, member(bob, 'B', 40), member(eve, 'E', 30)], startedBy: me)));
    }
    await flush();
    await Future<void>.delayed(keySwitchDelay * 3);
    // The first change was already going on when the others came.
    expect(client.sentKeys.length, inInclusiveRange(1, 2));
    expect(engine.keys.length, client.sentKeys.length);
  });

  test('came back to the call unnoticed: asks for the key until it comes', () async {
    final call = callOf([member(bob, 'B', 10), member(me, 'A', 20, self: true)], startedBy: bob);
    client.onJoin = (_) =>
        JoinedCall(call: call, url: 'wss://lk', livekitRoom: 'koksha', token: 't', identity: '$me|A');
    final c = container();
    await c.read(activeCallProvider.notifier).join('!r');
    expect(engine.sent.single.$1, 'key');
    await Future<void>.delayed(keyAskPeriod + const Duration(milliseconds: 100));
    expect(engine.sent, hasLength(2));

    client.push(keyUpdate(Uint8List(32), 4));
    await flush();
    expect(c.read(activeCallProvider)?.phase, CallPhase.live);
    await Future<void>.delayed(keyAskPeriod + const Duration(milliseconds: 100));
    expect(engine.sent, hasLength(2), reason: 'no more questions');
  });

  test('the key is given to those who ask, by the first of those present', () async {
    const eve = 'eve@example.org';
    final call = callOf([member(bob, 'B', 10), member(me, 'A', 20, self: true), member(eve, 'E', 30)]);
    client.onJoin = (_) =>
        JoinedCall(call: call, url: 'wss://lk', livekitRoom: 'koksha', token: 't', identity: '$me|A');
    engine.people = [present('$me|A'), present('$bob|B'), present('$eve|E')];
    final c = container();
    await c.read(activeCallProvider.notifier).join('!r');
    client.push(keyUpdate(Uint8List(32), 4));
    await flush();

    engine.receive('$eve|E', 'key', Uint8List(1));
    await flush();
    expect(client.sentKeys, isEmpty, reason: 'Bob is the keeper');

    engine.receive('$bob|B', 'key', Uint8List(1));
    await flush();
    expect(client.sentKeys.single.to, ['$bob|B']);
    expect(client.sentKeys.single.index, 4);

    // Bob is gone, the server has not noticed yet.
    engine.people = [present('$me|A'), present('$eve|E')];
    engine.receive('$eve|E', 'key', Uint8List(1));
    await flush();
    expect(client.sentKeys.last.to, ['$eve|E']);
  });

  test('a participant with another key gets the right one again, only from the keeper', () async {
    const eve = 'eve@example.org';
    final call = callOf([member(me, 'A', 10, self: true)]);
    client.onJoin = (_) =>
        JoinedCall(call: call, url: 'wss://lk', livekitRoom: 'koksha', token: 't', identity: '$me|A');
    final c = container();
    await c.read(activeCallProvider.notifier).join('!r');
    final key = engine.connectedKey!;
    engine.people = [present('$me|A'), present('$bob|B'), present('$eve|E')];
    engine.changesForTest();
    client.push(callUpdate(callOf([member(me, 'A', 10, self: true), member(bob, 'B', 20), member(eve, 'E', 30)])));
    await flush();
    client.sentKeys.clear();

    Uint8List check(Uint8List k, int index) =>
        FakeCipher().seal(k, Uint8List.fromList(utf8.encode(jsonEncode({'index': index}))));
    engine.receive('$bob|B', 'key_check', check(key, 0));
    await flush();
    expect(client.sentKeys, isEmpty, reason: 'the same key');

    final other = Uint8List.fromList([key.first ^ 1]);
    engine.receive('$bob|B', 'key_check', check(other, 0));
    engine.receive('$bob|B', 'key_check', check(other, 0));
    await flush();
    expect(client.sentKeys.single.to, ['$bob|B'], reason: 'once, not on every message');
    expect(client.sentKeys.single.key, key);

    // Everyone tells about the own key soon after someone joins, not in five seconds.
    await Future<void>.delayed(keyCheckSoon + const Duration(milliseconds: 100));
    expect(engine.sent.map((s) => s.$1), contains('key_check'));

    // The first in the call is Eve now: the answer is hers to give.
    client.push(callUpdate(callOf([member(eve, 'E', 5), member(me, 'A', 10, self: true), member(bob, 'B', 20)])));
    await flush();
    client.sentKeys.clear();
    engine.receive('$bob|B', 'key_check', check(other, 0));
    await flush();
    expect(client.sentKeys, isEmpty);
  });

  test('the server lost a device that is still in the call: it comes back by itself', () async {
    final both = callOf([member(bob, 'B', 10), member(me, 'A', 20, self: true)], startedBy: bob);
    client.onJoin = (_) =>
        JoinedCall(call: both, url: 'wss://lk', livekitRoom: 'koksha', token: 't', identity: '$me|A');
    final c = container();
    await c.read(activeCallProvider.notifier).join('!r');
    final without = callOf([member(bob, 'B', 10)], startedBy: bob);
    client.serverCall = without;
    client.push(callUpdate(without));
    await flush();
    await flush();
    expect(client.calls.where((x) => x == 'join !r'), hasLength(2));
    expect(c.read(activeCallProvider)?.call.members, hasLength(2));
    expect(engine.connected, isTrue);
  });

  test('the call server was restarted: the call, the microphone and the stream return', () async {
    final both = callOf([member(bob, 'B', 10), member(me, 'A', 20, self: true)], startedBy: bob);
    client.onJoin = (_) =>
        JoinedCall(call: both, url: 'wss://lk', livekitRoom: 'koksha', token: 't', identity: '$me|A');
    final first = engine;
    final c = container();
    final ctl = c.read(activeCallProvider.notifier);
    await ctl.join('!r');
    final key = Uint8List.fromList(List.filled(32, 7));
    client.push(keyUpdate(key, 3));
    await flush();
    await ctl.watchScreen('$bob|B', ScreenWatch.full);
    await ctl.startScreenShare(const ScreenSource(id: '42', name: 'Browser', window: true));

    // The server is not up yet at the first attempt.
    final failed = FakeEngine()..connectError = StateError('no connection');
    engine = failed;
    first
      ..lost = true
      ..changesForTest();
    await flush();
    await flush();
    expect(c.read(activeCallProvider)?.phase, CallPhase.connecting);
    final second = engine = FakeEngine();
    await Future<void>.delayed(comeBackPause + const Duration(milliseconds: 100));
    expect(second.connected, isTrue);
    expect(second.connectedKey, key);
    expect(second.watched, {'$bob|B': ScreenWatch.full});
    expect(second.sharing?.id, '42');
    expect(c.read(activeCallProvider)?.phase, CallPhase.live);
    expect(c.read(activeCallProvider)?.sharing, isTrue);
    expect(client.calls, isNot(contains('leave !r')));

    // The room was deleted meanwhile: there is nowhere to return.
    client.onJoin = (_) =>
        throw const CoreError(kind: CoreErrorKind.api, apiCode: ErrorCode.notFound, message: 'no room');
    second
      ..lost = true
      ..changesForTest();
    await flush();
    await flush();
    expect(c.read(activeCallProvider), isNull);
  });

  test('hung up while connecting: the next join does not wait and is not ended by the old one', () async {
    client.onJoin = (_) => JoinedCall(
      call: callOf([member(me, 'A', 10, self: true)]),
      url: 'wss://lk',
      livekitRoom: 'koksha',
      token: 't',
      identity: '$me|A',
    );
    final first = engine..connecting = Completer<void>();
    final c = container();
    final ctl = c.read(activeCallProvider.notifier);
    final old = ctl.join('!r');
    await flush();
    await ctl.leave();
    final second = engine = FakeEngine();
    await ctl.join('!r');
    expect(second.connected, isTrue);
    expect(c.read(activeCallProvider)?.phase, CallPhase.live);

    // The old connection fails later.
    first.connecting!.completeError(StateError('timed out'));
    await old;
    await flush();
    expect(c.read(activeCallProvider)?.phase, CallPhase.live);
  });

  test('an extension moves the voice; the place comes along into the next call', () async {
    client.onJoin = (_) => JoinedCall(
      call: callOf([member(me, 'A', 10, self: true)]),
      url: 'wss://lk',
      livekitRoom: 'koksha',
      token: 't',
      identity: '$me|A',
    );
    final c = container();
    final ctl = c.read(activeCallProvider.notifier), places = c.read(voicePlaceProvider.notifier);
    await ctl.join('!r');
    expect(engine.place, isNull);
    places.set('stereo', const VoicePlace(pan: -1));
    await flush();
    expect(engine.place, const VoicePlace(pan: -1));
    await ctl.leave();
    engine = FakeEngine();
    await ctl.join('!r');
    expect(engine.place, const VoicePlace(pan: -1));
    // Turned off: as usual.
    places.keep(const {});
    await flush();
    expect(engine.place, isNull);
  });

  test('no microphone: the call goes on without it', () async {
    client.onJoin = (_) => JoinedCall(
      call: callOf([member(me, 'A', 10, self: true)]),
      url: 'wss://lk',
      livekitRoom: 'koksha',
      token: 't',
      identity: '$me|A',
    );
    engine.micError = StateError('no device');
    final c = container();
    await c.read(activeCallProvider.notifier).join('!r');
    await flush();
    expect(c.read(activeCallProvider)?.phase, CallPhase.live);
    expect(c.read(activeCallProvider)?.micOn, isFalse);
  });

  test('left and came back while the key was being changed: gets the new key', () async {
    final alone = callOf([member(me, 'A', 10, self: true)]);
    client.onJoin = (_) =>
        JoinedCall(call: alone, url: 'wss://lk', livekitRoom: 'koksha', token: 't', identity: '$me|A');
    final c = container();
    await c.read(activeCallProvider.notifier).join('!r');
    client.push(callUpdate(callOf([member(me, 'A', 10, self: true), member(bob, 'B', 20)])));
    await flush();
    client.push(callUpdate(alone));
    await flush();
    client.push(callUpdate(callOf([member(me, 'A', 10, self: true), member(bob, 'B', 30)])));
    await Future<void>.delayed(keySwitchDelay + const Duration(milliseconds: 100));
    expect(client.sentKeys.last.to, ['$bob|B']);
    expect(client.sentKeys.last.index, 1);
    expect(client.sentKeys.last.key, engine.keys.single.$1);
  });

  test('late news of the previous hang-up does not end the call', () async {
    final alone = callOf([member(me, 'A', 10, self: true)]);
    client.onJoin = (_) =>
        JoinedCall(call: alone, url: 'wss://lk', livekitRoom: 'koksha', token: 't', identity: '$me|A');
    client.serverCall = alone;
    final c = container();
    await c.read(activeCallProvider.notifier).join('!r');
    client.push(callUpdate(null));
    await flush();
    await flush();
    expect(c.read(activeCallProvider), isNotNull);
  });

  test('an incoming call is shown, declining hides it', () async {
    final c = container();
    client.push(callUpdate(callOf([member(bob, 'B', 10)], startedBy: bob)));
    await flush();
    final incoming = c.read(incomingCallProvider);
    expect(incoming?.startedBy, bob);

    await c.read(activeCallProvider.notifier).decline(incoming!);
    expect(c.read(incomingCallProvider), isNull);
    expect(client.calls, contains('decline c1'));
  });

  test('a call I have left does not ring again, also when I was in it from another device', () async {
    final both = callOf([member(bob, 'B', 10), member(me, 'A', 20, self: true)], startedBy: bob);
    client.onJoin = (_) =>
        JoinedCall(call: both, url: 'wss://lk', livekitRoom: 'koksha', token: 't', identity: '$me|A');
    final c = container();
    c.listen(incomingCallProvider, (_, _) {});
    await c.read(activeCallProvider.notifier).join('!r');
    await c.read(activeCallProvider.notifier).leave();
    final left = callOf([member(bob, 'B', 10)], startedBy: bob);
    client.push(callUpdate(left));
    await flush();
    expect(c.read(incomingCallProvider), isNull);
    expect(c.read(knownCallsProvider), contains('!r'), reason: 'the way back stays in the chat');

    final other = container();
    other.listen(incomingCallProvider, (_, _) {});
    client.push(callUpdate(callOf([member(bob, 'B', 10), member(me, 'Phone', 20)], startedBy: bob)));
    await flush();
    client.push(callUpdate(left));
    await flush();
    expect(other.read(incomingCallProvider), isNull);
  });

  test('a busy computer gets the usual noise suppression until the network comes back', () async {
    client.onJoin = (_) => JoinedCall(
      call: callOf([member(me, 'A', 10, self: true)]),
      url: 'wss://lk',
      livekitRoom: 'koksha',
      token: 't',
      identity: '$me|A',
    );
    final mic = FakeMicrophone();
    final c = container(microphone: mic);
    await c.read(activeCallProvider.notifier).join('!r');
    await flush();
    expect(engine.mic?.noiseSuppression, isFalse);
    for (final state in [VoiceState.slow, VoiceState.fine]) {
      mic.state = state;
      await Future<void>.delayed(const Duration(milliseconds: 1200));
      expect(engine.mic?.noiseSuppression, state == VoiceState.slow);
    }
    await c.read(activeCallProvider.notifier).leave();
  });

  test('microphone processing from settings, sharing a window with sound', () async {
    final alone = callOf([member(me, 'A', 10, self: true)]);
    client.onJoin = (_) =>
        JoinedCall(call: alone, url: 'wss://lk', livekitRoom: 'koksha', token: 't', identity: '$me|A');
    final c = container();
    await c.read(activeCallProvider.notifier).join('!r');
    expect(engine.mic, const MicProcessing(), reason: 'noise is removed by the app itself');

    c.read(settingsProvider.notifier).set(echoCancellationSetting, false);
    await flush();
    expect(engine.mic?.echoCancellation, isFalse);

    final ctl = c.read(activeCallProvider.notifier);
    final window = (await ctl.screenSources()).firstWhere((s) => s.window);
    // Only Windows captures system sound.
    await ctl.startScreenShare(window);
    expect(engine.sharing?.id, '42');
    expect(engine.shareOptions?.mode, ScreenMode.video);
    expect(engine.shareOptions?.quality, ScreenQuality.smooth);
    expect(engine.shareOptions?.codec, ScreenCodec.vp9);

    debugWindowsOverride = true;
    addTearDown(() => debugWindowsOverride = null);
    c.read(settingsProvider.notifier)
      ..set(screenModeSetting, ScreenMode.sound)
      ..set(screenQualitySetting, ScreenQuality.sharp)
      ..set(screenQualitySetting, ScreenQuality.smooth);
    // Without stopping: another window and other settings.
    await ctl.startScreenShare(const ScreenSource(id: '43', name: 'Editor', window: true, minimized: true));
    expect(engine.openedWindows, ['43'], reason: 'a minimized window is opened first');
    expect(engine.sharing?.id, '43');
    expect(c.read(activeCallProvider)?.sharedId, '43');
    expect(engine.shareOptions?.mode, ScreenMode.sound);
    expect(engine.shareOptions?.quality.fps, 60);
    expect(c.read(activeCallProvider)?.sharing, isTrue);
    expect(c.read(activeCallProvider)?.screenOn, isFalse, reason: 'no picture is sent');

    c.read(settingsProvider.notifier).set(screenModeSetting, ScreenMode.both);
    await ctl.startScreenShare(window);
    expect(c.read(activeCallProvider)?.screenOn, isTrue);
    await ctl.stopScreenShare();
    expect(engine.sharing, isNull);

    // With a video card that encodes, "Auto" gives it the work; a chosen codec stays.
    card = ['H264', 'AV1'];
    await ctl.startScreenShare(window);
    expect(engine.shareOptions?.codec, ScreenCodec.h264);
    c.read(settingsProvider.notifier).set(screenCodecSetting, ScreenCodec.av1);
    await ctl.startScreenShare(window);
    expect(engine.shareOptions?.codec, ScreenCodec.av1);
    expect(engine.shareOptions?.serverCodec, ScreenCodec.h264, reason: 'AV1 would go through the server open');
    card = [];
    await ctl.startScreenShare(window);
    expect(engine.shareOptions?.codec, ScreenCodec.av1);
    expect(engine.shareOptions?.serverCodec, ScreenCodec.vp9);
  });

  test('ringing until someone answers; volume and "Watch"', () async {
    client.roomList = [
      const RoomItem(
        canInvite: true,
        canCreateChannels: true,
        proposals: 0,
        roomId: '!r',
        kind: RoomKind.dm,
        title: 'Bob',
        peer: bob,
        memberCount: 2,
        unread: 0,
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
      ),
    ];
    final alone = callOf([member(me, 'A', 10, self: true)]);
    client.onJoin = (_) =>
        JoinedCall(call: alone, url: 'wss://lk', livekitRoom: 'koksha', token: 't', identity: '$me|A');
    final c = container();
    final ctl = c.read(activeCallProvider.notifier);
    await ctl.join('!r');
    expect(sounds.looping, {AppSound.ringback});

    client.push(callUpdate(callOf([member(me, 'A', 10, self: true), member(bob, 'B', 20)])));
    await flush();
    expect(sounds.looping, isEmpty);
    // Bob left: alone again, but no more ringing.
    client.push(callUpdate(alone));
    await flush();
    expect(sounds.starts, 1);

    await ctl.setVolume(bob, 0.4);
    expect(engine.volumes[bob], 0.4);
    expect(c.read(callVolumesProvider.notifier).of(bob), 0.4);
    await ctl.watchScreen('$bob|B', ScreenWatch.full);
    expect(engine.watched.keys, ['$bob|B']);

    await ctl.leave();
    expect(sounds.looping, isEmpty);
    // The next call gets the saved volume at once.
    engine = FakeEngine();
    await ctl.join('!r');
    expect(engine.volumes[bob], 0.4);
  });

  test('drawing right on the screen: the shortcut, a stroke on the stream board, the end', () async {
    final alone = callOf([member(me, 'A', 10, self: true)]);
    client.onJoin = (_) =>
        JoinedCall(call: alone, url: 'wss://lk', livekitRoom: 'koksha', token: 't', identity: '$me|A');
    engine.people = [const EngineParticipant(identity: '$me|A', local: true, screenOn: true)];
    final overlay = FakeOverlay();
    final c = container(overlay: overlay);
    c.listen(screenPenProvider, (_, _) {});
    final ctl = c.read(activeCallProvider.notifier);
    await ctl.join('!r');
    await ctl.startScreenShare(const ScreenSource(id: '1', name: 'Screen', window: false));
    engine.changesForTest();
    await flush();
    overlay.hotkeys.add(null);
    await flush();
    expect(c.read(screenPenProvider), isTrue);
    for (final (kind, at) in [
      (OverlayPointKind.down, const Offset(0.1, 0.1)),
      (OverlayPointKind.move, const Offset(0.4, 0.4)),
      (OverlayPointKind.up, const Offset(0.4, 0.4)),
    ]) {
      overlay.points.add(OverlayPoint(kind, at));
    }
    await flush();
    expect(c.read(drawingProvider.notifier).board(screenBoard('$me|A')).strokes, hasLength(1));
    // Esc over the screen closes the stream of points: the tool is dropped, the
    // panel stays.
    await overlay.points.close();
    await flush();
    expect(c.read(screenPenProvider), isTrue);
    expect(c.read(screenMouseProvider), isTrue);
    // A tool was chosen: the mouse draws again.
    c.read(drawingProvider.notifier).setTool(DrawTool.arrow);
    await flush();
    expect(overlay.points.hasListener, isTrue);
    // Dropped by hand: the mouse belongs to the programs under the panel.
    c.read(screenMouseProvider.notifier).set(true);
    await flush();
    expect(overlay.points.hasListener, isFalse);
    overlay.hotkeys.add(null);
    await flush();
    expect(c.read(screenPenProvider), isFalse);
  });

  test('drawings right on the screen: moved, resized, texts typed in the panel, pictures', () async {
    final alone = callOf([member(me, 'A', 10, self: true)]);
    client.onJoin = (_) =>
        JoinedCall(call: alone, url: 'wss://lk', livekitRoom: 'koksha', token: 't', identity: '$me|A');
    engine.people = [const EngineParticipant(identity: '$me|A', local: true, screenOn: true)];
    final overlay = FakeOverlay();
    final c = container(overlay: overlay);
    c.listen(screenPenProvider, (_, _) {});
    final ctl = c.read(activeCallProvider.notifier);
    await ctl.join('!r');
    await ctl.startScreenShare(const ScreenSource(id: '1', name: 'Screen', window: false));
    engine.changesForTest();
    await flush();
    final drawing = c.read(drawingProvider.notifier);
    final board = drawing.board(screenBoard('$me|A'));
    // Drawn by a viewer: 192×108 pixels of a 1920×1080 screen.
    board.put(
      const DrawStroke(
        id: 'theirs',
        author: '$bob|B',
        tool: DrawTool.image,
        color: 0xFFFFFFFF,
        width: 4,
        points: [Offset(0.1, 0.1), Offset(0.2, 0.2)],
      ),
    );
    final pen = c.read(screenPenProvider.notifier)..start();
    await flush();
    expect(c.read(drawingProvider).brush.tool, DrawTool.move, reason: 'there is something to take already');

    Future<void> drag(Offset from, Offset to) async {
      for (final (kind, at) in [
        (OverlayPointKind.down, from),
        (OverlayPointKind.move, to),
        (OverlayPointKind.up, to),
      ]) {
        overlay.points.add(OverlayPoint(kind, at));
      }
      await flush();
    }

    List<Offset> place() => board.find('theirs')!.points;
    await drag(const Offset(0.15, 0.15), const Offset(0.25, 0.15));
    expect(place().first.dx, closeTo(0.2, 0.0001));
    expect(c.read(screenSelectionProvider), 'theirs');
    // By the handle at the lower right corner: twice as large.
    await drag(const Offset(0.302, 0.203), const Offset(0.4, 0.3));
    expect(place().first.dx, closeTo(0.2, 0.0001));
    expect(place().last.dx, closeTo(0.4, 0.001));
    // Locked: can be selected, not moved.
    drawing.change(screenBoard('$me|A'), board.find('theirs')!, board.find('theirs')!.copyWith(locked: true));
    await drag(const Offset(0.25, 0.15), const Offset(0.5, 0.5));
    expect(place().first.dx, closeTo(0.2, 0.0001));

    drawing.setTool(DrawTool.text);
    await flush();
    await drag(const Offset(0.6, 0.6), const Offset(0.6, 0.6));
    final typing = c.read(screenTextProvider)!;
    expect(overlay.points.hasListener, isFalse, reason: 'the panel has the keyboard, the screen its mouse');
    pen.typed(typing.copyWith(text: 'Hi'));
    expect(board.find(typing.id)?.text, 'Hi', reason: 'seen while typing');
    pen.endText(keep: false);
    expect(board.find(typing.id), isNull);
    drawing.setTool(DrawTool.text);
    await flush();
    await drag(const Offset(0.6, 0.6), const Offset(0.6, 0.6));
    pen
      ..typed(c.read(screenTextProvider)!.copyWith(text: 'Hello'))
      ..endText();
    final text = board.strokes.last;
    expect((text.text, text.done, text.author), ('Hello', true, '$me|A'));
    expect(c.read(screenSelectionProvider), text.id);

    expect(await drawing.pickImage(_png), isTrue);
    pen.placeImage();
    expect(board.strokes.last.tool, DrawTool.image);
    expect(c.read(screenSelectionProvider), board.strokes.last.id);
    pen.remove(board.strokes.last);
    expect(board.strokes, hasLength(2));
  });

  test('drawings on my stream are seen over my screen and disappear with it', () async {
    final alone = callOf([member(me, 'A', 10, self: true)]);
    client.onJoin = (_) =>
        JoinedCall(call: alone, url: 'wss://lk', livekitRoom: 'koksha', token: 't', identity: '$me|A');
    engine.people = [const EngineParticipant(identity: '$me|A', local: true)];
    final overlay = FakeOverlay();
    final c = container(overlay: overlay);
    c.listen(screenDrawingsProvider, (_, _) {});
    final ctl = c.read(activeCallProvider.notifier);
    await ctl.join('!r');
    engine.people = [const EngineParticipant(identity: '$me|A', local: true, screenOn: true)];
    engine.changesForTest();
    await flush();
    const source = ScreenSource(id: '42', name: 'Browser', window: true);
    await ctl.startScreenShare(source);
    const stroke = DrawStroke(
      id: 'b1',
      author: '$bob|B',
      tool: DrawTool.line,
      color: 0xFFE53935,
      width: 4,
      points: [Offset(0.1, 0.1), Offset(0.5, 0.5)],
    );
    c.read(drawingProvider.notifier).draw(sharedBoard, stroke);
    await flush();
    expect(overlay.shown?.$2.strokes, isEmpty, reason: 'the common board is not over the screen');
    c.read(drawingProvider.notifier).draw(screenBoard('$me|A'), stroke);
    await flush();
    expect(overlay.shown?.$1, source);
    expect(overlay.shown?.$2.strokes.single.id, 'b1');

    engine.people = [const EngineParticipant(identity: '$me|A', local: true)];
    await ctl.stopScreenShare();
    engine.changesForTest();
    await flush();
    expect(overlay.shown, isNull);
    expect(c.read(drawingProvider).used, isNot(contains(screenBoard('$me|A'))));
  });

  test('drawings: a stroke goes to everyone, others\' arrive, a newcomer gets the own ones', () async {
    final alone = callOf([member(me, 'A', 10, self: true)]);
    client.onJoin = (_) =>
        JoinedCall(call: alone, url: 'wss://lk', livekitRoom: 'koksha', token: 't', identity: '$me|A');
    engine.people = [const EngineParticipant(identity: '$me|A', local: true)];
    final c = container();
    c.listen(drawingProvider, (_, _) {});
    final ctl = c.read(activeCallProvider.notifier);
    await ctl.join('!r');
    engine.changesForTest();
    await flush();
    final key = engine.connectedKey!;
    Map<String, Object?> decode(Uint8List d) =>
        jsonDecode(utf8.decode(FakeCipher().open(key, d))) as Map<String, Object?>;
    // After getting the key a participant says hello.
    expect(decode(engine.sent.single.$2)['t'], 'hello');

    final draw = c.read(drawingProvider.notifier);
    const mine = DrawStroke(
      id: 'm1',
      author: '$me|A',
      tool: DrawTool.arrow,
      color: 0xFFE53935,
      width: 4,
      points: [Offset(0.1, 0.1), Offset(0.5, 0.5)],
    );
    draw.draw(sharedBoard, mine);
    final out = decode(engine.sent.last.$2);
    expect(out['t'], 'stroke');
    expect(out['b'], sharedBoard);

    // Someone's stroke arrives encrypted; with a foreign key it is not
    // accepted.
    Uint8List from(Map<String, Object?> j, {Uint8List? k}) =>
        FakeCipher().seal(k ?? key, Uint8List.fromList(utf8.encode(jsonEncode(j))));
    final theirs = {
      't': 'stroke',
      'b': sharedBoard,
      's': {...mine.toJson(), 'id': 'b1'},
    };
    engine.receive('$bob|B', drawTopic, from(theirs));
    engine.receive(
      '$bob|B',
      drawTopic,
      from({
        ...theirs,
        's': {...mine.toJson(), 'id': 'x'},
      }, k: Uint8List.fromList([key.first ^ 1])),
    );
    await flush();
    final strokes = draw.board(sharedBoard).strokes;
    expect(strokes.map((s) => s.id), ['m1', 'b1']);
    expect(strokes.last.author, '$bob|B');

    // A newcomer said hello: they get only my strokes, Bob sends his own.
    engine.people = [...engine.people, const EngineParticipant(identity: '$bob|B')];
    engine.changesForTest();
    await flush();
    final before = engine.sent.length;
    engine.receive('carol|C', drawTopic, from({'t': 'hello'}));
    await flush();
    expect(engine.sent.length, before + 1);
    expect((decode(engine.sent.last.$2)['s']! as Map)['id'], 'm1');

    expect(draw.undo(sharedBoard), UndoResult.done);
    expect(draw.board(sharedBoard).strokes.map((s) => s.id), ['b1']);
    engine.receive('$bob|B', drawTopic, from({'t': 'clear', 'b': sharedBoard}));
    await flush();
    expect(draw.board(sharedBoard).strokes, isEmpty);

    // The call ended: drawings are erased.
    draw.draw(sharedBoard, mine);
    await ctl.leave();
    expect(c.read(drawingProvider).used, isEmpty);
  });

  RoomItem roomOf(RoomKind kind, Role role) => RoomItem(
    canInvite: true,
    canCreateChannels: true,
    proposals: 0,
    roomId: '!r',
    kind: kind,
    title: 'Friends: "plan"',
    memberCount: 3,
    unread: 0,
    myRole: role,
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

  /// A call where Bob already is: the key is mine, the participants are Bob and
  /// me.
  Future<(ProviderContainer, Map<String, Object?> Function(Uint8List), Uint8List Function(Map<String, Object?>))>
  recordingCall(RoomKind kind, Role role, {List<Override> more = const []}) async {
    client.roomList = [roomOf(kind, role)];
    final alone = callOf([member(me, 'A', 10, self: true)]);
    client.onJoin = (_) =>
        JoinedCall(call: alone, url: 'wss://lk', livekitRoom: 'koksha', token: 't', identity: '$me|A');
    engine.people = [
      const EngineParticipant(identity: '$me|A', local: true),
      const EngineParticipant(identity: '$bob|B'),
    ];
    final c = container(more: more);
    final notices = <RecNoticeKind>[];
    c.listen(recordingProvider, (_, next) {
      final n = next.notice;
      if (n != null && (notices.length < n.seq)) notices.add(n.kind);
    });
    await c.read(activeCallProvider.notifier).join('!r');
    engine.changesForTest();
    await flush();
    final key = engine.connectedKey!;
    return (
      c,
      (Uint8List d) => jsonDecode(utf8.decode(FakeCipher().open(key, d))) as Map<String, Object?>,
      (Map<String, Object?> j) => FakeCipher().seal(key, Uint8List.fromList(utf8.encode(jsonEncode(j)))),
    );
  }

  test('streams are heard: the start, the end, viewers; not at joining and not at a change', () async {
    final (c, decode, seal) = await recordingCall(RoomKind.dm, Role.member);
    c.listen(streamSoundsProvider, (_, _) {});
    void people({bool screen = false, bool sound = false, bool carol = false}) {
      engine.people = [
        const EngineParticipant(identity: '$me|A', local: true),
        EngineParticipant(identity: '$bob|B', screenOn: screen, screenSound: sound),
        if (carol) const EngineParticipant(identity: 'carol@example.org|C', screenOn: true),
      ];
      engine.changesForTest();
    }

    people();
    await flush();
    sounds.played.clear();
    people(screen: true);
    await flush();
    expect(sounds.played, [AppSound.streamStart]);
    // The picture was changed for the sound only: the stream goes on.
    people();
    await flush();
    people(sound: true);
    await Future<void>.delayed(streamGoneAfter * 1.2);
    // Someone came with a stream: joining has its own sound.
    people(screen: true, carol: true);
    await flush();
    expect(sounds.played, [AppSound.streamStart]);

    // I watch: the others are told once.
    sounds.played.clear();
    final ctl = c.read(activeCallProvider.notifier);
    engine.receive('carol@example.org|C', watchTopic, seal({'of': '$bob|B', 'on': true}));
    await flush();
    expect(sounds.played, isEmpty, reason: 'not my stream and I do not watch it');
    await ctl.watchScreen('$bob|B', ScreenWatch.full);
    await ctl.watchScreen('$bob|B', ScreenWatch.sound);
    expect(sounds.played, [AppSound.viewerJoin]);
    expect(
      [
        for (final (topic, m) in engine.sent)
          if (topic == watchTopic) decode(m),
      ],
      [
        {'of': '$bob|B', 'on': true},
      ],
    );
    // I left only the sound of a stream that has none, then the picture again.
    await ctl.watchScreen('$bob|B', ScreenWatch.full);
    engine.receive('carol@example.org|C', watchTopic, seal({'of': '$bob|B', 'on': true}));
    engine.receive('carol@example.org|C', watchTopic, seal({'of': '$bob|B', 'on': false}));
    await flush();
    expect(sounds.played, [AppSound.viewerJoin, AppSound.viewerJoin, AppSound.viewerLeave]);

    sounds.played.clear();
    people(carol: true);
    await Future<void>.delayed(streamGoneAfter * 1.2);
    expect(sounds.played, [AppSound.streamStop]);
  });

  test('the stream window closes when sharing ends', () async {
    final (c, _, _) = await recordingCall(RoomKind.dm, Role.member);
    c.listen(appWindowsProvider, (_, _) {});
    engine.people = [
      const EngineParticipant(identity: '$me|A', local: true),
      const EngineParticipant(identity: '$bob|B', screenOn: true),
    ];
    await c.read(activeCallProvider.notifier).watchScreen('$bob|B', ScreenWatch.full);
    engine.changesForTest();
    await flush();
    const target = StreamWindowTarget('$bob|B', screen: true);
    c.read(appWindowsProvider.notifier).open(target, 'Screen: Bob');
    expect(windows.opened.single.options.frameless, isTrue);
    engine.changesForTest();
    await flush();
    expect(c.read(appWindowsProvider), hasLength(1));

    engine.people = [
      const EngineParticipant(identity: '$me|A', local: true),
      const EngineParticipant(identity: '$bob|B'),
    ];
    engine.changesForTest();
    await flush();
    expect(windows.opened.single.closed, isTrue);
    expect(c.read(appWindowsProvider), isEmpty);
  });

  test('recording in a direct chat: at once, participants know; a ban stops it', () async {
    final (c, decode, seal) = await recordingCall(RoomKind.dm, Role.member);
    List<Map<String, Object?>> recSent() => [
      for (final (topic, data) in engine.sent)
        if (topic == recTopic) decode(data),
    ];
    // Joined: said hello and told about myself.
    expect(recSent().map((j) => j['t']), ['hello', 'state']);
    expect(recSent().last['no_rec'], false);

    final rec = c.read(recordingProvider.notifier);
    await rec.start();
    expect(c.read(recordingProvider).recording, isTrue);
    expect(recorder.path, contains('Call — Friends plan — '));
    expect(recorder.path, endsWith('.m4a'));
    expect(recSent().last, {'t': 'state', 'no_rec': false, 'rec': true});

    // Turned the microphone off: it is not in the recording either.
    c.read(selfAudioProvider.notifier).toggleMic();
    await flush();
    expect(recorder.mic, isFalse);

    // Bob forbade recording: it stops, the file is saved.
    engine.receive('$bob|B', recTopic, seal({'t': 'state', 'no_rec': true, 'rec': false}));
    // The file is deleted from a real disk before the notice, so its time is not known.
    for (var i = 0; i < 500 && c.read(recordingProvider).notice == null; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    final s = c.read(recordingProvider);
    expect(s.recording, isFalse);
    expect(recorder.stops, 1);
    expect(s.notice?.kind, RecNoticeKind.stoppedForbidden);
    expect(s.forbidding, ['$bob|B']);
    expect(rec.blocked, RecBlock.forbidden);
    await rec.start();
    expect(c.read(recordingProvider).recording, isFalse);
  });

  test(
    'recording a stream: someone\'s uses their tracks, the own one system sound; the stream ended: the file is saved',
    () async {
      final (c, decode, seal) = await recordingCall(RoomKind.dm, Role.member);
      engine.people = [
        const EngineParticipant(identity: '$me|A', local: true),
        const EngineParticipant(identity: '$bob|B', screenOn: true, watching: true),
      ];
      engine.changesForTest();
      await flush();
      final rec = c.read(recordingProvider.notifier);
      await rec.startStream('$bob|B');
      expect(recorder.stream?.$1, contains('Stream — '));
      expect(recorder.stream?.$2.video, 'v:$bob|B');
      expect(recorder.stream?.$3, isNull);
      expect(c.read(recordingProvider).stream, '$bob|B');
      // The own microphone is in the recording only while it is on.
      expect(recorder.mic, isTrue);
      c.read(selfAudioProvider.notifier).toggleMic();
      await flush();
      expect(recorder.mic, isFalse);
      c.read(selfAudioProvider.notifier).toggleMic();
      await flush();
      expect(recorder.mic, isTrue);
      // Bob is asked about his voice; it is in the recording only if he agrees.
      final ask = engine.sent.where((s) => s.$1 == recTopic).map((s) => decode(s.$2)).lastWhere((j) => j['t'] == 'ask');
      expect(ask['what'], 'voice');
      expect(ask['to'], ['$bob|B']);
      expect(recorder.voices, isEmpty);
      engine.receive('$bob|B', recTopic, seal({'t': 'answer', 'id': ask['id'], 'ok': true}));
      await flush();
      expect(recorder.voices, {'mic:$bob|B'});
      engine.receive('$bob|B', recTopic, seal({'t': 'answer', 'id': ask['id'], 'ok': false}));
      await flush();
      expect(recorder.voices, isEmpty);

      engine.people = [const EngineParticipant(identity: '$me|A', local: true)];
      engine.changesForTest();
      await flush();
      await flush();
      expect(recorder.stream, isNull);
      expect(c.read(recordingProvider).stream, isNull);
      expect(c.read(recordingProvider).notice?.kind, RecNoticeKind.saved);
    },
  );

  test('recording in a group with everyone\'s consent; an admin records without asking', () async {
    final (c, decode, seal) = await recordingCall(RoomKind.group, Role.member);
    final rec = c.read(recordingProvider.notifier);
    final started = rec.start();
    await flush();
    final ask = decode(engine.sent.last.$2);
    expect(ask['t'], 'ask');
    expect(c.read(recordingProvider).asking, isTrue);
    expect(recorder.path, isNull);
    // Bob did not allow it.
    engine.receive('$bob|B', recTopic, seal({'t': 'answer', 'id': ask['id'], 'ok': false}));
    await started;
    expect(c.read(recordingProvider).recording, isFalse);
    expect(c.read(recordingProvider).notice?.kind, RecNoticeKind.declined);

    // The second time he did: recording started.
    final again = rec.start();
    await flush();
    final ask2 = decode(engine.sent.last.$2);
    engine.receive('$bob|B', recTopic, seal({'t': 'answer', 'id': ask2['id'], 'ok': true}));
    await again;
    expect(c.read(recordingProvider).recording, isTrue);

    // Bob asks to record: I see the request, the answer goes to everyone.
    engine.receive('$bob|B', recTopic, seal({'t': 'ask', 'id': 'x1'}));
    engine.receive('$bob|B', recTopic, seal({'t': 'state', 'no_rec': false, 'rec': true}));
    await flush();
    final req = c.read(recordingProvider).requests.single;
    expect(c.read(recordingProvider).recorders, ['$bob|B']);
    await rec.answer(req, true);
    expect(decode(engine.sent.last.$2), {'t': 'answer', 'id': 'x1', 'ok': true});
    expect(c.read(recordingProvider).requests, isEmpty);

    // The question about my voice in a stream; one for somebody else is not shown.
    engine.receive(
      '$bob|B',
      recTopic,
      seal({
        't': 'ask',
        'id': 'x2',
        'what': 'voice',
        'to': ['other|C'],
      }),
    );
    await flush();
    expect(c.read(recordingProvider).requests, isEmpty);
    engine.receive(
      '$bob|B',
      recTopic,
      seal({
        't': 'ask',
        'id': 'x3',
        'what': 'voice',
        'to': ['$me|A'],
      }),
    );
    await flush();
    expect(c.read(recordingProvider).requests.single.voice, isTrue);
    await rec.answer(c.read(recordingProvider).requests.single, false);

    // The call ended: the recording is saved.
    await c.read(activeCallProvider.notifier).leave();
    await flush();
    expect(recorder.stops, 1);
    expect(c.read(recordingProvider).recording, isFalse);
    // …and sent to the chat (the file is really deleted from the disk, which is
    // not instant).
    for (var i = 0; i < 100 && c.read(recordingProvider).notice?.kind == RecNoticeKind.declined; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(c.read(recordingProvider).notice?.kind, RecNoticeKind.sent);
  });

  test('a group admin records without asking; whoever forbids recording refuses automatically', () async {
    client.noRecValue = true;
    final (c, decode, seal) = await recordingCall(RoomKind.group, Role.admin);
    expect(decode(engine.sent.last.$2), {'t': 'state', 'no_rec': true, 'rec': false});
    engine.receive('$bob|B', recTopic, seal({'t': 'ask', 'id': 'q'}));
    await flush();
    expect(decode(engine.sent.last.$2), {'t': 'answer', 'id': 'q', 'ok': false});
    expect(c.read(recordingProvider).requests, isEmpty);
    await c.read(recordingProvider.notifier).start();
    expect(c.read(recordingProvider).recording, isTrue);
  });

  test('data of the call still arrives after the account was changed (control)', () async {
    final c = container();
    c.listen(remoteControlProvider, (_, _) {});
    c.invalidate(activeCallProvider);
    await flush();
    client.onJoin = (_) => JoinedCall(
      call: callOf([member(me, 'A', 10, self: true)]),
      url: 'wss://lk',
      livekitRoom: 'koksha',
      token: 't',
      identity: '$me|A',
    );
    engine.people = [
      const EngineParticipant(identity: '$me|A', local: true, screenOn: true),
      const EngineParticipant(identity: '$bob|B'),
    ];
    final call = c.read(activeCallProvider.notifier);
    await call.join('!r');
    await call.startScreenShare(const ScreenSource(id: '42', name: 'Notepad', window: true));
    engine.changesForTest();
    await flush();
    engine.receive(
      '$bob|B',
      ctlTopic,
      FakeCipher().seal(engine.connectedKey!, Uint8List.fromList(utf8.encode('{"t":"ask","to":"$me|A"}'))),
    );
    await flush();
    expect(c.read(remoteControlProvider).requests, ['$bob|B']);
  });

  test('remote control: the sharer allows it, input comes only from the controller', () async {
    final (c, decode, seal) = await recordingCall(RoomKind.dm, Role.member);
    final call = c.read(activeCallProvider.notifier);
    const window = ScreenSource(id: '42', name: 'Notepad', window: true);
    await call.startScreenShare(window);
    engine.people = [
      const EngineParticipant(identity: '$me|A', local: true, screenOn: true),
      const EngineParticipant(identity: '$bob|B'),
      const EngineParticipant(identity: 'carol@example.org|C'),
    ];
    engine.changesForTest();
    await flush();
    c.listen(controlPanelProvider, (_, _) {});
    final remote = c.read(remoteControlProvider.notifier);

    engine.receive('$bob|B', ctlTopic, seal({'t': 'ask', 'to': '$me|A'}));
    engine.receive('carol@example.org|C', ctlTopic, seal({'t': 'ask', 'to': 'someone|else'}));
    await flush();
    expect(c.read(remoteControlProvider).requests, ['$bob|B']);

    await remote.allow('$bob|B');
    expect(input.source?.id, '42');
    expect(c.read(remoteControlProvider).controlledBy, '$bob|B');
    expect(decode(engine.sent.last.$2), {'t': 'grant', 'to': '$bob|B', 'w': 1920, 'h': 1080, 'line': true});

    // The frames hurry only while somebody controls.
    expect(engine.screenControlled, const ScreenTuning());

    // Only the controller gets a line past the interface.
    engine.receive('carol@example.org|C', ctlTopic, seal({'t': 'line', 'to': '$me|A', 'sdp': 'hers'}));
    engine.receive('$bob|B', ctlTopic, seal({'t': 'line', 'to': '$me|A', 'sdp': 'his'}));
    await flush();
    expect(line.answered, ['his']);
    expect(decode(engine.sent.last.$2), {'t': 'line', 'to': '$bob|B', 'sdp': 'answer'});

    engine.receive('$bob|B', ctlTopic, seal({'t': 'm', 'x': 5000, 'y': 2500}));
    engine.receive('$bob|B', ctlTopic, seal({'t': 'b', 'n': 0, 'd': true}));
    engine.receive('$bob|B', ctlTopic, seal({'t': 'k', 'c': 0x00070004, 'd': true}));
    engine.receive('$bob|B', ctlTopic, seal({'t': 'w', 'n': -3}));
    // Input from someone who was not allowed is ignored.
    engine.receive('carol@example.org|C', ctlTopic, seal({'t': 'b', 'n': 1, 'd': true}));
    await flush();
    expect(input.log, ['m 0.5 0.25', 'b left true', 'k ${0x00070004} true', 'w -3']);
    // The panel at the top of the screen is not in the stream; the keyboard can
    // be taken away.
    expect(windows.opened.single.options.hiddenFromShare, isTrue);
    remote.permit(keyboard: false);
    // Over any way: the core itself drops what is forbidden.
    expect((input.mouse, input.keyboard), (true, false));

    // Sharing stopped: control ended, everything is released.
    await call.stopScreenShare();
    engine.people = [
      const EngineParticipant(identity: '$me|A', local: true),
      const EngineParticipant(identity: '$bob|B'),
    ];
    engine.changesForTest();
    await flush();
    expect(c.read(remoteControlProvider).controlledBy, isNull);
    expect(input.log.last, 'end');
    expect(engine.screenControlled, isNull);
    expect(decode(engine.sent.last.$2), {'t': 'stop', 'to': '$bob|B'});
  });

  test('remote control: windows of the system are opened by the sharer only', () async {
    final (c, decode, seal) = await recordingCall(RoomKind.dm, Role.member);
    await c
        .read(activeCallProvider.notifier)
        .startScreenShare(const ScreenSource(id: '0', name: 'Screen', window: false));
    engine.people = [
      const EngineParticipant(identity: '$me|A', local: true, screenOn: true),
      const EngineParticipant(identity: '$bob|B'),
    ];
    engine.changesForTest();
    await flush();
    final remote = c.read(remoteControlProvider.notifier);
    RemoteControlState now() => c.read(remoteControlProvider);
    Future<void> polled() => Future<void>.delayed(const Duration(milliseconds: 150));
    await remote.allow('$bob|B');

    const shell = ClosedWindow(kind: SystemWindow.powerShell, handle: 7, process: 1);
    const registry = ClosedWindow(kind: SystemWindow.registry, handle: 8, process: 2);
    input.refused = shell;
    await polled();
    expect(decode(engine.sent.last.$2), {'t': 'closed', 'to': '$bob|B', 'what': 'powerShell'});
    engine.receive('$bob|B', ctlTopic, seal({'t': 'open', 'to': '$me|A', 'what': 'powerShell'}));
    await flush();
    expect(now().systemAsk, shell);
    // They press into another window while I am thinking: the answer is about what was asked.
    input.refused = registry;
    await polled();
    remote.allowSystem(SystemAccess.one);
    await flush();
    expect(input.system, (false, shell));
    expect((now().system, now().opened, now().systemAsk), (SystemAccess.one, SystemWindow.powerShell, null));
    expect(decode(engine.sent.last.$2), {'t': 'opened', 'to': '$bob|B', 'what': 'powerShell', 'on': true});

    // What has not been refused is not asked for.
    engine.receive('$bob|B', ctlTopic, seal({'t': 'open', 'to': '$me|A', 'what': 'terminal'}));
    await flush();
    expect(now().systemAsk, isNull);

    remote.allowSystem(SystemAccess.all);
    expect(input.system, (true, null));
    // The next one begins with everything closed.
    await remote.revoke();
    expect(now().system, SystemAccess.none);
    await remote.allow('$bob|B');
    expect(input.system, (false, null));
  });

  test('remote control: I ask for a closed window and hear the answer', () async {
    final (c, decode, seal) = await recordingCall(RoomKind.dm, Role.member);
    engine.people = [
      const EngineParticipant(identity: '$me|A', local: true),
      const EngineParticipant(identity: '$bob|B', screenOn: true),
    ];
    engine.changesForTest();
    await flush();
    c.listen(remoteControlProvider, (_, _) {});
    final remote = c.read(remoteControlProvider.notifier);
    ClosedNote? note() => c.read(remoteControlProvider).closed;
    Future<void> bobSays(Map<String, Object?> m) {
      engine.receive('$bob|B', ctlTopic, seal({...m, 'to': '$me|A'}));
      return flush();
    }

    await remote.ask('$bob|B');
    await bobSays({'t': 'grant', 'w': 1920, 'h': 1080});
    await bobSays({'t': 'closed', 'what': 'registry'});
    expect(note(), (what: SystemWindow.registry, stage: ClosedStage.closed));
    await remote.askSystem();
    expect(decode(engine.sent.last.$2), {'t': 'open', 'to': '$bob|B', 'what': 'registry'});
    expect(note()?.stage, ClosedStage.asked);
    await bobSays({'t': 'opened', 'what': 'registry', 'on': false});
    expect(note()?.stage, ClosedStage.refused);
    await bobSays({'t': 'closed', 'what': 'winKey'});
    await remote.askSystem();
    await bobSays({'t': 'opened', 'what': 'winKey', 'on': true});
    expect(note(), isNull);
    await bobSays({'t': 'closed', 'what': 'winKey'});
    await remote.release();
    expect(note(), isNull);
  });

  test('remote control: the cursor goes apart from the picture, late movements are skipped', () async {
    final (c, decode, seal) = await recordingCall(RoomKind.dm, Role.member);
    await c
        .read(activeCallProvider.notifier)
        .startScreenShare(const ScreenSource(id: '1', name: 'Screen', window: false));
    engine.people = [
      const EngineParticipant(identity: '$me|A', local: true, screenOn: true),
      const EngineParticipant(identity: '$bob|B'),
    ];
    engine.changesForTest();
    await flush();
    final remote = c.read(remoteControlProvider.notifier);
    engine.receive('$bob|B', ctlTopic, seal({'t': 'ask', 'to': '$me|A', 'cursor': true}));
    await flush();
    await remote.allow('$bob|B');
    expect(engine.screenCursor, isFalse);

    input.pointer = const RemoteCursor(0.25, 0.5, CursorShape.text, own: true);
    await Future<void>.delayed(ctlCursorInterval * 4);
    final told = [for (final m in engine.sentFast) decode(m)];
    // A still cursor is not repeated at once.
    expect(told, [
      {'t': 'c', 'i': 1, 'x': 2500, 'y': 5000, 's': 'text', 'own': true},
    ]);

    input.log.clear();
    engine.receive('$bob|B', ctlTopic, seal({'t': 'm', 'i': 5, 'x': 5000, 'y': 5000}));
    engine.receive('$bob|B', ctlTopic, seal({'t': 'm', 'i': 4, 'x': 1000, 'y': 1000}));
    engine.receive('$bob|B', ctlTopic, seal({'t': 'b', 'i': 3, 'x': 2000, 'y': 2000, 'n': 0, 'd': true}));
    engine.receive('$bob|B', ctlTopic, seal({'t': 'm', 'i': 6, 'x': 6000, 'y': 6000}));
    await flush();
    expect(input.log, ['m 0.5 0.5', 'm 0.2 0.2', 'b left true', 'm 0.6 0.6']);

    await remote.revoke();
    await flush();
    expect(engine.screenCursor, isTrue);
    expect([for (final (_, m) in engine.sent) decode(m)], contains(equals({'t': 'c', 's': 'none'})));

    // An older version needs the cursor in the picture.
    engine.receive('$bob|B', ctlTopic, seal({'t': 'ask', 'to': '$me|A'}));
    await flush();
    await remote.allow('$bob|B');
    expect(engine.screenCursor, isTrue);
  });

  test('remote control: the sharer does what the controller has chosen, only while they control', () async {
    final (c, _, seal) = await recordingCall(RoomKind.dm, Role.member);
    await c
        .read(activeCallProvider.notifier)
        .startScreenShare(const ScreenSource(id: '1', name: 'Screen', window: false));
    engine.people = [
      const EngineParticipant(identity: '$me|A', local: true, screenOn: true),
      const EngineParticipant(identity: '$bob|B'),
    ];
    engine.changesForTest();
    await flush();
    final remote = c.read(remoteControlProvider.notifier);
    void set(Map<String, Object?> wish) =>
        engine.receive('$bob|B', ctlTopic, seal({'t': 'set', 'to': '$me|A', ...wish}));
    // Nobody controls: nothing to choose.
    set({'cursor': true, 'kbps': 20000});
    await flush();
    expect((engine.screenControlled, engine.screenCursor), (null, true));

    engine.receive('$bob|B', ctlTopic, seal({'t': 'ask', 'to': '$me|A'}));
    await flush();
    await remote.allow('$bob|B');
    expect((engine.screenControlled, engine.screenCursor), (const ScreenTuning(), true));
    set({'cursor': true, 'kbps': 900000, 'fps': 0, 'size': 0.5, 'keep': 'speed', 'even': true});
    await flush();
    expect(
      engine.screenControlled,
      const ScreenTuning(kbps: 30000, size: 0.5, keepSize: false, even: true),
      reason: 'within reason',
    );
    expect(engine.screenCursor, isFalse);
    set({'cursor': false});
    await flush();
    expect((engine.screenControlled, engine.screenCursor), (const ScreenTuning(), true));

    // Hidden from the whole system: the controller is told where it is, or there would be none.
    final tunings = c.read(controlTuningProvider.notifier)..set('control', const ControlTuning(hideHere: true));
    await flush();
    expect((input.hidden, engine.screenCursor), (true, false));
    tunings.keep(const {});
    await flush();
    expect((input.hidden, engine.screenCursor), (false, true));

    await remote.revoke();
    set({'kbps': 20000});
    await flush();
    expect(engine.screenControlled, isNull);
  });

  test('remote control: the one I control hears what I have chosen, once', () async {
    final (c, decode, seal) = await recordingCall(RoomKind.dm, Role.member);
    engine.people = [
      const EngineParticipant(identity: '$me|A', local: true),
      const EngineParticipant(identity: '$bob|B', screenOn: true),
    ];
    engine.changesForTest();
    await flush();
    // As the interface does.
    c.listen(remoteControlProvider, (_, _) {});
    final tunings = c.read(controlTuningProvider.notifier)
      ..set('control', ControlTuning.parse({'cursor': 'mine', 'kbps': 12000, 'keep': 'speed', 'shape': 'dot'}));
    List<Map<String, Object?>> said() => [
      for (final (_, m) in engine.sent)
        if (decode(m) case final j when j['t'] == 'ask' || j['t'] == 'set') j,
    ];
    await c.read(remoteControlProvider.notifier).ask('$bob|B');
    expect(said(), [
      {'t': 'ask', 'to': '$bob|B', 'cursor': true},
    ]);
    engine.receive('$bob|B', ctlTopic, seal({'t': 'grant', 'to': '$me|A', 'w': 1000, 'h': 500}));
    await flush();
    expect(said().last, {'t': 'set', 'to': '$bob|B', 'cursor': true, 'kbps': 12000, 'keep': 'speed'});
    final count = said().length;
    // What concerns only this computer is not told.
    tunings.set('control', ControlTuning.parse({'cursor': 'mine', 'kbps': 12000, 'keep': 'speed'}));
    await flush();
    expect(said().length, count);
    tunings.set('control', null);
    await flush();
    expect(said().last, {'t': 'set', 'to': '$bob|B', 'cursor': false}, reason: 'without the extension as usual');
  });

  testWidgets('whose cursor is seen over a controlled screen and what the own one is like', (tester) async {
    final c = ProviderContainer(
      overrides: [
        remoteControlProvider.overrideWith(_Controlling.new),
        remoteCursorsProvider.overrideWith(_Cursors.new),
      ],
    );
    addTearDown(c.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: const Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: SizedBox(width: 400, height: 400, child: RemoteControlSurface(identity: '$bob|B', aspect: 2)),
          ),
        ),
      ),
    );
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    final middle = tester.getCenter(find.byType(RemoteControlSurface));
    MouseCursor? seen() => RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1);
    final tunings = c.read(controlTuningProvider.notifier);
    void choose(String cursor) => tunings.set('control', ControlTuning.parse({'cursor': cursor}));
    await mouse.addPointer(location: middle);
    await tester.pump();
    expect(seen(), SystemMouseCursors.none, reason: 'only the one of the other computer');
    choose('mine');
    await tester.pump();
    expect(seen(), SystemMouseCursors.basic);
    // It takes the shape of the other one.
    (c.read(remoteCursorsProvider.notifier) as _Cursors).put(const RemoteCursor(0.5, 0.5, CursorShape.hand));
    await tester.pump();
    expect(seen(), SystemMouseCursors.click);
    (c.read(remoteCursorsProvider.notifier) as _Cursors).put(null);
    choose('both');
    await tester.pump();
    expect(seen(), SystemMouseCursors.basic);
    choose('theirs');
    await tester.pump();
    expect(seen(), SystemMouseCursors.none);
    // Beside the picture.
    await mouse.moveTo(middle + const Offset(0, 150));
    await tester.pump();
    expect(seen(), SystemMouseCursors.basic);

    // Drawn, with the presses; disappears when it is still.
    tunings.set(
      'control',
      ControlTuning.parse({'shape': 'dot', 'scale': 2, 'presses': true, 'still': 1, 'color': '#ff0000'}),
    );
    await mouse.moveTo(middle + const Offset(100, 0));
    await tester.pump();
    expect(seen(), SystemMouseCursors.none);
    final dot = tester.widget<AppPointer>(find.byType(AppPointer));
    expect((dot.x, dot.y, dot.look, dot.scale), (0.75, 0.5, AppPointerLook.dot, 2));
    await mouse.down(middle);
    await tester.pump();
    expect(find.byType(AppPressMark), findsOneWidget);
    await mouse.up();
    await tester.pump(const Duration(seconds: 2));
    expect(find.byType(AppPointer), findsNothing);
    await mouse.moveTo(middle);
    await tester.pump();
    expect(find.byType(AppPointer), findsOneWidget);

    // And the speed of the wheel.
    tunings.set('control', ControlTuning.parse({'cursor': 'mine', 'wheel': -1.5}));
    await tester.pump();
    expect(seen(), SystemMouseCursors.basic);
    final wheel = (c.read(remoteControlProvider.notifier) as _Controlling).wheels;
    final turn = PointerScrollEvent(position: middle, scrollDelta: const Offset(0, 100));
    await tester.sendEventToBinding(turn);
    await tester.sendEventToBinding(turn);
    expect(wheel, [1, 2], reason: 'halves are not lost');
  });

  test('a stream that does not fit into the network of its viewer', () {
    ScreenArrival at(int packets, int lost, int kbytes, int ping, {String id = 'a'}) =>
        ScreenArrival(id: id, packets: packets, lost: lost, bytes: kbytes * 1000, ping: ping);
    const second = Duration(seconds: 1);
    final watch = ArrivalWatch();
    expect(watch.tight(at(100, 0, 100, 20), second), isNull, reason: 'nothing to compare with');
    expect(watch.tight(at(200, 2, 200, 40), second), isNull, reason: 'a flaw is not a trouble');
    expect(watch.tight(at(290, 12, 300, 40), second), 800, reason: 'lost for good');
    expect(watch.tight(at(390, 12, 400, 300), second), 800, reason: 'waits on the way');
    expect(watch.tight(at(490, 12, 500, 30), second), isNull);
    expect(watch.tight(at(10, 9, 1, 30, id: 'b'), second), isNull, reason: 'another stream');
  });

  test('the speed follows the slowest viewer and returns by itself', () {
    Duration s(double v) => Duration(milliseconds: (v * 1000).round());
    final limit = FlowLimit(8000);
    expect(limit.grow(s(1)), isFalse);
    expect(limit.tight(4000, s(10)), isTrue);
    expect(limit.now, 4000, reason: 'not lower than a half at once');
    expect(limit.tight(3000, s(10.5)), isFalse, reason: 'still about the old speed');
    expect(limit.tight(3000, s(12)), isTrue);
    expect(limit.now, 2400);
    expect(limit.tight(10, s(14)), isTrue);
    expect(limit.tight(10, s(16)), isFalse);
    expect(limit.now, 1600, reason: 'one viewer does not spoil the picture for all completely');
    expect(limit.grow(s(17)), isFalse);
    var t = 20;
    while (limit.limited && t < 100) {
      limit.grow(s((t++).toDouble()));
    }
    expect(t, lessThan(50));
    expect(limit.now, 8000);
  });

  test('viewers and the sharer tell each other about a slow stream', () async {
    final (c, decode, seal) = await recordingCall(RoomKind.dm, Role.member);
    c.listen(streamFlowProvider, (_, _) {});
    engine
      ..speed = 8000
      ..people = [
        const EngineParticipant(identity: '$me|A', local: true, screenOn: true),
        const EngineParticipant(identity: '$bob|B', screenOn: true),
      ];
    engine.watched['$bob|B'] = ScreenWatch.full;
    engine.changesForTest();
    await flush();
    engine.receive('$bob|B', flowTopic, seal({'t': 'tight', 'to': 'someone', 'kbps': 100}));
    await flush();
    expect(engine.limits, isEmpty);
    engine.receive('$bob|B', flowTopic, seal({'t': 'tight', 'to': '$me|A', 'kbps': 6000}));
    engine.receive('$bob|B', flowTopic, seal({'t': 'state', 'why': 'computer'}));
    await flush();
    expect(engine.limits, [4800]);
    expect(c.read(streamFlowProvider), {'$bob|B': FlowTrouble.computer});

    ScreenArrival arrival(int n, int lost) => ScreenArrival(id: 'v', packets: n, lost: lost, bytes: n * 1000, ping: 5);
    engine.arrivals['$bob|B'] = arrival(100, 0);
    await Future<void>.delayed(flowStep * 1.2);
    engine.arrivals['$bob|B'] = arrival(150, 50);
    await Future<void>.delayed(flowStep);
    expect(c.read(streamFlowProvider), {'$me|A': FlowTrouble.viewer, '$bob|B': FlowTrouble.mine});
    final said = [
      for (final (topic, m) in engine.sent)
        if (topic == flowTopic) decode(m),
    ];
    expect(said, contains(equals({'t': 'state', 'why': 'viewer'})));
    expect(said.last, containsPair('to', '$bob|B'));
  });

  test('the sharer tells how the stream goes, a bad direct way is left', () async {
    final (c, decode, seal) = await recordingCall(RoomKind.dm, Role.member);
    c.listen(streamFlowProvider, (_, _) {});
    engine
      ..speed = 8000
      ..ways = const [ScreenWay(room: 7900), ScreenWay(to: '$bob|B', why: 'bandwidth', room: 300, ping: 46, loss: 4.26)]
      ..people = [
        const EngineParticipant(identity: '$me|A', local: true, screenOn: true),
        const EngineParticipant(identity: '$bob|B', screenOn: true, watching: true, direct: true),
      ];
    engine.watched['$bob|B'] = ScreenWatch.full;
    engine.changesForTest();
    await flush();
    await Future<void>.delayed(flowStep * 1.2);
    final said = [
      for (final (topic, m) in engine.sent)
        if (topic == flowTopic) decode(m),
    ];
    const way = {'t': 'way', 'to': '$bob|B', 'why': 'bandwidth', 'of': 8000, 'room': 300, 'ping': 46, 'loss': 4.3};
    expect(said, [way], reason: 'one bad way of two is the trouble of that viewer');

    Future<void> hear(Map<String, Object?> j) async {
      engine.receive('$bob|B', flowTopic, seal({...way, 'to': '$me|A', ...j}));
      await flush();
    }

    await hear({});
    expect(engine.leftDirect, isEmpty, reason: 'it may be only for a moment');
    await Future<void>.delayed(const Duration(seconds: 6));
    await hear({});
    await Future<void>.delayed(const Duration(milliseconds: 4500));
    await hear({'to': null});
    await hear({'to': '$bob|C'});
    expect(engine.leftDirect, isEmpty, reason: 'about others');
    await hear({});
    expect(engine.leftDirect, ['$bob|B']);
  });

  test('everyone knows who watches a stream, a newcomer too', () async {
    final (c, decode, seal) = await recordingCall(RoomKind.dm, Role.member);
    c.listen(streamViewersProvider, (_, _) {});
    const carol = 'carol@example.org|C';
    engine.people = [
      const EngineParticipant(identity: '$me|A', local: true),
      const EngineParticipant(identity: '$bob|B', screenOn: true),
      const EngineParticipant(identity: carol),
    ];
    engine.changesForTest();
    await flush();
    List<String> watch() => c.read(viewersOfProvider('$bob|B'));
    List<Object?> told() => [
      for (final (topic, m) in engine.sent)
        if (topic == watchTopic) decode(m),
    ];
    expect(told(), [
      {'t': 'hello', 'of': <String>[]},
    ]);
    engine.receive(
      carol,
      watchTopic,
      seal({
        't': 'state',
        'of': ['$bob|B'],
      }),
    );
    await flush();
    expect(watch(), [carol]);
    await c.read(activeCallProvider.notifier).watchScreen('$bob|B', ScreenWatch.full);
    engine.sent.clear();
    // She has come back and watches nothing now; she is told what I watch.
    engine.receive(carol, watchTopic, seal({'t': 'hello', 'of': <String>[]}));
    await flush();
    expect(watch(), isNot(contains(carol)));
    expect(told(), [
      {
        't': 'state',
        'of': ['$bob|B'],
      },
    ]);
    engine.receive(carol, watchTopic, seal({'of': '$bob|B', 'on': true}));
    await flush();
    expect(watch(), contains(carol));
  });

  test('the screen stays on during a call, if it is wished', () async {
    final asked = <bool>[];
    final (c, _, _) = await recordingCall(
      RoomKind.dm,
      Role.member,
      more: [keepScreenOnProvider.overrideWithValue((on) async => asked.add(on))],
    );
    c.listen(screenAwakeProvider, (_, _) {});
    expect(asked, [true]);
    c.read(settingsProvider.notifier).set(screenAwakeSetting, false);
    c.read(screenAwakeProvider);
    expect(asked, [true, false]);
    c.read(settingsProvider.notifier).set(screenAwakeSetting, true);
    c.read(screenAwakeProvider);
    await c.read(activeCallProvider.notifier).leave();
    c.read(screenAwakeProvider);
    expect(asked, [true, false, true, false]);
  });

  test('streams share the channel of the call server, direct viewers take nothing of it', () async {
    final (c, _, seal) = await recordingCall(RoomKind.dm, Role.member);
    c.listen(streamFlowProvider, (_, _) {});
    client.channel = 6000;
    engine
      ..speed = 8000
      ..people = [
        const EngineParticipant(identity: '$me|A', local: true, screenOn: true),
        const EngineParticipant(identity: '$bob|B'),
      ];
    engine.changesForTest();
    engine.receive('$bob|B', watchTopic, seal({'of': '$me|A', 'on': true}));
    await flush();
    await Future<void>.delayed(flowStep * 1.2);
    expect(client.channelAsked, [8000]);
    expect(engine.limits, [6000]);
    expect(c.read(streamFlowProvider), {'$me|A': FlowTrouble.server});
    engine.directViewers = {'$bob|B'};
    await Future<void>.delayed(flowStep * 1.2);
    expect(client.channelAsked, [8000, 0]);
    expect(engine.limits, [6000, 8000]);
  });

  test('streams go directly in small chats, in the others after a yes', () async {
    final (c, decode, seal) = await recordingCall(RoomKind.dm, Role.member);
    expect(engine.directAllowed, isTrue);
    final ctl = c.read(activeCallProvider.notifier);
    await ctl.startScreenShare(const ScreenSource(id: '1', name: 'Screen', window: false));
    expect(engine.shareOptions?.direct, isTrue);
    engine.direct.add((topic: 'direct', to: '$bob|B', message: {'t': 'ask', 's': '1'}));
    engine.receive('$bob|B', 'direct', seal({'t': 'way', 'on': true}));
    await flush();
    expect(decode(engine.sent.last.$2), {'t': 'ask', 's': '1'});
    expect(engine.directHeard.single.$2, {'t': 'way', 'on': true});
    expect(engine.directVoicesAllowed, isFalse, reason: 'prepared, not used yet');
    c.read(settingsProvider.notifier).set(directStreamsSetting, false);
    expect(engine.directAllowed, isFalse);
  });

  test('in a space a direct stream asks first', () async {
    final (c, _, _) = await recordingCall(RoomKind.channel, Role.member);
    engine.people = [
      const EngineParticipant(identity: '$me|A', local: true),
      const EngineParticipant(identity: '$bob|B', screenOn: true, directWay: true),
    ];
    engine.changesForTest();
    await flush();
    final ctl = c.read(activeCallProvider.notifier);
    expect((engine.directAllowed, ctl.asksDirect('$bob|B')), (false, true));
    ctl.answerDirect(true);
    expect((engine.directAllowed, ctl.asksDirect('$bob|B')), (true, false));
  });

  test('remote control: viewers see the cursor of the sharer until control ends', () async {
    final (c, _, seal) = await recordingCall(RoomKind.dm, Role.member);
    c.listen(remoteCursorsProvider, (_, _) {});
    RemoteCursor? cursor() => c.read(remoteCursorsProvider)['$bob|B'];
    engine.receive('$bob|B', ctlTopic, seal({'t': 'c', 'i': 2, 'x': 5000, 'y': 2500, 's': 'hand', 'own': false}));
    engine.receive('$bob|B', ctlTopic, seal({'t': 'c', 'i': 1, 'x': 0, 'y': 0, 's': 'arrow', 'own': false}));
    await flush();
    expect(cursor(), const RemoteCursor(0.5, 0.25, CursorShape.hand));
    engine.receive('$bob|B', ctlTopic, seal({'t': 'c', 's': 'none'}));
    await flush();
    expect(cursor(), isNull);
  });

  test('the owner presses Esc twice: control ends', () async {
    final (c, _, seal) = await recordingCall(RoomKind.dm, Role.member);
    await c
        .read(activeCallProvider.notifier)
        .startScreenShare(const ScreenSource(id: '1', name: 'Screen', window: false));
    engine.people = [
      const EngineParticipant(identity: '$me|A', local: true, screenOn: true),
      const EngineParticipant(identity: '$bob|B'),
    ];
    engine.changesForTest();
    await flush();
    engine.receive('$bob|B', ctlTopic, seal({'t': 'ask', 'to': '$me|A'}));
    await flush();
    await c.read(remoteControlProvider.notifier).allow('$bob|B');
    expect(c.read(remoteControlProvider).controlledBy, '$bob|B');
    input.stopKey = true;
    await Future<void>.delayed(const Duration(milliseconds: 150));
    expect(c.read(remoteControlProvider).controlledBy, isNull);
  });

  test('remote control: input goes over a line of its own while there is one', () async {
    final (c, decode, seal) = await recordingCall(RoomKind.dm, Role.member);
    engine.people = [
      const EngineParticipant(identity: '$me|A', local: true),
      const EngineParticipant(identity: '$bob|B', screenOn: true),
    ];
    engine.changesForTest();
    await flush();
    final remote = c.read(remoteControlProvider.notifier);
    await remote.ask('$bob|B');
    engine.receive('$bob|B', ctlTopic, seal({'t': 'grant', 'to': '$me|A', 'w': 1000, 'h': 500, 'line': true}));
    await flush();
    expect(decode(engine.sent.last.$2), {'t': 'line', 'to': '$bob|B', 'sdp': 'offer'});
    engine.receive('$bob|B', ctlTopic, seal({'t': 'line', 'to': '$me|A', 'sdp': 'answer'}));
    await flush();
    expect(line.accepted, ['answer']);

    // It opened between a press and its release: they go the same way.
    remote.button(CtlButton.left, true);
    line.up = true;
    remote.button(CtlButton.left, false);
    expect(line.sent, isEmpty);
    expect(decode(engine.sent.last.$2)['d'], isFalse);

    final before = engine.sent.length;
    remote.move(0.1, 0.2);
    remote.move(0.3, 0.4);
    remote.button(CtlButton.left, true);
    // Every movement at once: the line itself leaves out what it cannot carry.
    expect([for (final (m, fast) in line.sent) (m['t'], fast)], [('m', true), ('m', true), ('b', false)]);
    expect(engine.sent.length, before);
    expect(remote.lineTrip('$bob|B')?.ms, 1);

    // The line broke: the release is not lost.
    line.up = false;
    remote.button(CtlButton.left, false);
    expect(decode(engine.sent.last.$2)['d'], isFalse);
    expect(remote.lineTrip('$bob|B'), isNull);

    engine.receive('$bob|B', ctlTopic, seal({'t': 'stop', 'to': '$me|A'}));
    await flush();
    expect(line.closed, isTrue);
  });

  test('remote control: no line where direct connections are off', () async {
    final (c, decode, seal) = await recordingCall(RoomKind.dm, Role.member);
    c.read(settingsProvider.notifier).set(directStreamsSetting, false);
    engine.people = [
      const EngineParticipant(identity: '$me|A', local: true),
      const EngineParticipant(identity: '$bob|B', screenOn: true),
    ];
    engine.changesForTest();
    await flush();
    await c.read(remoteControlProvider.notifier).ask('$bob|B');
    engine.receive('$bob|B', ctlTopic, seal({'t': 'grant', 'to': '$me|A', 'w': 1000, 'h': 500, 'line': true}));
    await flush();
    expect([for (final (_, m) in engine.sent) decode(m)['t']], isNot(contains('line')));
  });

  test('remote control: request, permission, throttled mouse movement, the end', () async {
    final (c, decode, seal) = await recordingCall(RoomKind.dm, Role.member);
    engine.people = [
      const EngineParticipant(identity: '$me|A', local: true),
      const EngineParticipant(identity: '$bob|B', screenOn: true),
    ];
    engine.changesForTest();
    await flush();
    final remote = c.read(remoteControlProvider.notifier);
    await remote.ask('$bob|B');
    // The cursor stays in the picture: it is the only one.
    expect(decode(engine.sent.last.$2), {'t': 'ask', 'to': '$bob|B'});
    expect(c.read(remoteControlProvider).pending, '$bob|B');
    // Until allowed, no input is sent.
    remote.button(CtlButton.left, true);
    expect(decode(engine.sent.last.$2)['t'], 'ask');

    engine.receive('$bob|B', ctlTopic, seal({'t': 'grant', 'to': '$me|A', 'w': 1000, 'h': 500}));
    await flush();
    final s = c.read(remoteControlProvider);
    expect(s.controlling, '$bob|B');
    expect(s.aspect, 2);

    final before = engine.sent.length;
    remote.move(0.1, 0.2);
    remote.move(0.3, 0.4);
    remote.move(0.5, 0.6);
    await flush();
    // The first movement goes at once, the rest as the last one after the
    // interval.
    expect(engine.sent.length, before + 1);
    expect(decode(engine.sent.last.$2), {'t': 'm', 'i': 1, 'x': 1000, 'y': 2000});
    await Future<void>.delayed(ctlMoveInterval * 2);
    expect(decode(engine.sent.last.$2), {'t': 'm', 'i': 2, 'x': 5000, 'y': 6000});
    expect(engine.sentFast.last, engine.sent.last.$2);
    // A press is never lost and knows its place.
    remote.button(CtlButton.left, true);
    expect(decode(engine.sent.last.$2), {'t': 'b', 'n': 0, 'd': true, 'i': 3, 'x': 5000, 'y': 6000});
    expect(engine.sentFast.last, isNot(engine.sent.last.$2));

    engine.receive('$bob|B', ctlTopic, seal({'t': 'stop', 'to': '$me|A'}));
    await flush();
    expect(c.read(remoteControlProvider).controlling, isNull);
    expect(c.read(remoteControlProvider).notice?.kind, CtlNoticeKind.stopped);
  });

  /// Statistics of a stream after so many frames, the same time for each.
  CallStats frames(double count, Map<String, double> ms, {required bool mine}) {
    final video = VideoStats(
      width: 1920,
      height: 1080,
      fps: 60,
      work: {for (final MapEntry(:key, :value) in ms.entries) key: (time: value * count / 1000, count: count)},
    );
    return CallStats(
      ping: 30,
      serverPing: mine ? 30 : null,
      videoIn: mine ? null : video,
      videoOut: mine ? video : null,
    );
  }

  test('the delay of a stream: own steps, the way and the steps of the sharer', () async {
    final (c, decode, seal) = await recordingCall(RoomKind.dm, Role.member);
    engine.people = [
      const EngineParticipant(identity: '$me|A', local: true),
      const EngineParticipant(identity: '$bob|B', screenOn: true, direct: true),
    ];
    var count = 0.0;
    engine.streamsStats['$bob|B'] = () => frames(count += 60, {'buffer': 9, 'decoding': 3}, mine: false);
    engine.changesForTest();
    await flush();
    c.listen(lagProbeProvider, (_, _) {});
    StreamLag? lag;
    c.listen(streamLagProvider('$bob|B'), (_, now) => lag = now.value ?? lag);
    Future<void> seconds(double s, {bool answer = true}) async {
      for (var i = 0; i < s * 20; i++) {
        for (final (topic, data) in engine.sent.toList()) {
          if (topic != lagTopic || !answer) continue;
          final n = decode(data)['n'];
          engine.receive(
            '$bob|B',
            lagTopic,
            seal({'t': 'pong', 'to': '$me|A', 'n': n, 'enc': 25, 'queue': 2, 'net': 4, 'do': 1.5}),
          );
        }
        engine.sent.clear();
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    }

    // An older version never answers.
    await seconds(1.3, answer: false);
    expect(lag?.whole, isFalse);
    // Directly, the way is known without the other side.
    expect(lag?.steps, {LagStep.way: 15.0, LagStep.buffer: 9.0, LagStep.decoding: 3.0});
    await seconds(1.2);
    expect(lag?.whole, isTrue);
    expect(lag?.steps.keys, LagStep.values);
    expect((lag?.steps[LagStep.encoding], lag?.steps[LagStep.queue], lag?.doing), (25, 2, 1.5));
    expect(lag?.steps[LagStep.way], 15);
    expect(lag?.input, inInclusiveRange(0, 60));
    expect((lag?.direct, lag?.slowest), (true, LagStep.encoding));
    expect(lag?.control, closeTo(lag!.total + lag!.input! + 1.5, 0.01));

    // Through the server: the ways of both to it.
    engine.people = [engine.people.first, const EngineParticipant(identity: '$bob|B', screenOn: true)];
    engine.changesForTest();
    await seconds(1.1);
    expect((lag?.direct, lag?.steps[LagStep.way]), (false, 19));
  });

  test('the sharer tells the viewer about the delay at its own side', () async {
    final (c, decode, seal) = await recordingCall(RoomKind.dm, Role.member);
    engine.people = [
      const EngineParticipant(identity: '$me|A', local: true, screenOn: true),
      const EngineParticipant(identity: '$bob|B'),
    ];
    var count = 0.0;
    engine.streamsStats['$me|A'] = () => frames(count += 60, {'encoding': 6.54, 'queue': 2}, mine: true);
    engine.changesForTest();
    await flush();
    c.listen(lagProbeProvider, (_, _) {});
    Future<Map<String, Object?>?> answer(int n, {String to = '$me|A'}) async {
      engine.sent.clear();
      engine.receive('$bob|B', lagTopic, seal({'t': 'ping', 'to': to, 'n': n}));
      await flush();
      return engine.sent.isEmpty ? null : decode(engine.sent.single.$2);
    }

    expect(await answer(1), {'t': 'pong', 'to': '$bob|B', 'n': 1});
    expect(await answer(2, to: 'other'), isNull);
    await Future<void>.delayed(const Duration(milliseconds: 2200));
    expect(await answer(3), {'t': 'pong', 'to': '$bob|B', 'n': 3, 'enc': 6.5, 'queue': 2.0, 'net': 15.0});
    expect(engine.sentFast, contains(engine.sent.single.$2));
  });

  test('the stream picture is fitted into the tile with margins', () {
    expect(fitContain(const Size(400, 100), 2), const Rect.fromLTWH(100, 0, 200, 100));
    expect(fitContain(const Size(100, 400), 2), const Rect.fromLTWH(0, 175, 100, 50));
  });

  test('small window: only during a call, the end of the call restores the window', () async {
    final (c, _, _) = await recordingCall(RoomKind.dm, Role.member);
    final ctl = c.read(miniCallProvider.notifier);
    expect(ctl.available, isTrue);
    ctl.set(true);
    expect(c.read(miniCallProvider), isTrue);
    expect(mini, [true]);
    await c.read(activeCallProvider.notifier).leave();
    await flush();
    expect(c.read(miniCallProvider), isFalse);
    expect(mini, [true, false]);
    ctl.set(true);
    expect(mini, [true, false], reason: 'without a call the window does not shrink');
  });

  test('the small window shows someone\'s stream, else the speaker, else the other person', () {
    const meP = EngineParticipant(identity: '$me|A', local: true);
    const bobP = EngineParticipant(identity: '$bob|B');
    const carol = EngineParticipant(identity: 'carol@example.org|C', speaking: true);
    const shown = EngineParticipant(identity: 'dan@example.org|D', screenOn: true, watching: true);
    expect(miniFocus([meP])?.identity, '$me|A');
    expect(miniFocus([meP, bobP])?.identity, '$bob|B');
    expect(miniFocus([meP, bobP, carol])?.identity, carol.identity);
    expect(miniFocus([meP, bobP, carol, shown])?.identity, shown.identity);
  });

  test('recording file name without forbidden characters', () {
    expect(
      recordingFileName('Call', 'a/b:c', DateTime(2026, 12, 20, 4, 5, 6), 'mp4'),
      'Call — a b c — 2026-12-20 04-05-06.mp4',
    );
    expect(recordingLength(const Duration(seconds: 3900)), '1 h 5 min');
    expect(recordingLength(const Duration(seconds: 65)), '1 min 5 s');
    expect(recordingFileName('Call', '', DateTime(2026, 1, 2, 3, 4, 5), 'mp4'), 'Call — 2026-01-02 03-04-05.mp4');
  });

  test('a line is sent in parts while being drawn and assembled back', () async {
    final alone = callOf([member(me, 'A', 10, self: true)]);
    client.onJoin = (_) =>
        JoinedCall(call: alone, url: 'wss://lk', livekitRoom: 'koksha', token: 't', identity: '$me|A');
    engine.people = [const EngineParticipant(identity: '$me|A', local: true)];
    final c = container();
    c.listen(drawingProvider, (_, _) {});
    await c.read(activeCallProvider.notifier).join('!r');
    engine.changesForTest();
    await flush();
    engine.sent.clear();
    DrawStroke line(int n, {bool done = false}) => DrawStroke(
      id: 'x',
      author: '$me|A',
      tool: DrawTool.pen,
      color: 0,
      width: 2,
      points: [for (var i = 0; i < n; i++) Offset(i / 1000, 0)],
      done: done,
    );
    final draw = c.read(drawingProvider.notifier)
      ..draw(sharedBoard, line(10))
      ..draw(sharedBoard, line(20));
    expect(engine.sent, isEmpty, reason: 'points are collected before sending');
    await Future<void>.delayed(drawFlush * 2);
    expect(engine.sent, hasLength(1));
    draw.draw(sharedBoard, line(800, done: true));
    await flush();
    DrawStroke? got;
    for (final (_, data) in engine.sent) {
      final j = jsonDecode(utf8.decode(FakeCipher().open(engine.connectedKey!, data))) as Map<String, Object?>;
      final s = j['s']! as Map<String, Object?>;
      expect((s['p']! as List).length, lessThanOrEqualTo(strokeChunk * 2));
      got = DrawStroke.fromJson(s, 'a', before: got);
    }
    expect(got?.points, line(800).points);
    expect(got?.done, isTrue);
  });

  test('the sharer decides who draws on their screen', () async {
    final alone = callOf([member(me, 'A', 10, self: true)]);
    client.onJoin = (_) =>
        JoinedCall(call: alone, url: 'wss://lk', livekitRoom: 'koksha', token: 't', identity: '$me|A');
    engine.people = [
      const EngineParticipant(identity: '$me|A', local: true, screenOn: true),
      const EngineParticipant(identity: '$bob|B', screenOn: true),
    ];
    final c = container();
    c.listen(drawingProvider, (_, _) {});
    await c.read(activeCallProvider.notifier).join('!r');
    engine.changesForTest();
    await flush();
    void from(String who, Map<String, Object?> j) => engine.receive(
      who,
      drawTopic,
      FakeCipher().seal(engine.connectedKey!, Uint8List.fromList(utf8.encode(jsonEncode(j)))),
    );
    final draw = c.read(drawingProvider.notifier);
    final bobs = screenBoard('$bob|B');
    expect(draw.toggleDrawing(bobs), isTrue);
    // Only the sharer can forbid it.
    from('carol|C', {'t': 'perm', 'b': bobs, 'm': 'none', 'who': <String>[]});
    await flush();
    expect(draw.canDraw(bobs), isTrue);
    from('$bob|B', {'t': 'perm', 'b': bobs, 'm': 'none', 'who': <String>[]});
    await flush();
    expect(c.read(drawingProvider).drawingOn, isNull);
    expect(draw.toggleDrawing(bobs), isFalse);

    // On my screen, only the chosen.
    draw.setPerm(const DrawPerm(mode: DrawPermMode.some, allowed: {bob}));
    final mine = screenBoard('$me|A');
    Map<String, Object?> stroke(String id) => {
      't': 'stroke',
      'b': mine,
      's': DrawStroke(
        id: id,
        author: '',
        tool: DrawTool.line,
        color: 0,
        width: 2,
        points: const [Offset.zero, Offset(1, 1)],
      ).toJson(),
    };
    from('carol|C', stroke('c1'));
    from('$bob|B', stroke('b1'));
    await flush();
    expect(draw.board(mine).strokes.map((s) => s.id), ['b1']);
  });

  test('undo brings back what was cleared and moved', () {
    final c = container();
    final draw = c.read(drawingProvider.notifier);
    const text = DrawStroke(
      id: 't',
      author: 'me',
      tool: DrawTool.text,
      color: 0,
      width: 2,
      text: 'hello',
      points: [Offset(0.1, 0.1)],
    );
    draw
      ..draw(sharedBoard, text)
      ..change(sharedBoard, text, text.copyWith(points: const [Offset(0.5, 0.5)]))
      ..clear(sharedBoard);
    final strokes = draw.board(sharedBoard).strokes;
    expect(strokes, isEmpty);
    expect(draw.undo(sharedBoard), UndoResult.clearUndone);
    expect(strokes.single.points.first, const Offset(0.5, 0.5));
    expect(draw.undo(sharedBoard), UndoResult.done);
    expect(strokes.single.points.first, const Offset(0.1, 0.1));
    expect(draw.undo(sharedBoard), UndoResult.done);
    expect(strokes, isEmpty);
    expect(draw.undo(sharedBoard), UndoResult.nothing);
  });

  test('a microphone turned off in advance stays off, turning the sound off mutes the microphone too', () async {
    final alone = callOf([member(me, 'A', 10, self: true)]);
    client.onJoin = (_) =>
        JoinedCall(call: alone, url: 'wss://lk', livekitRoom: 'koksha', token: 't', identity: '$me|A');
    final c = container();
    final self = c.read(selfAudioProvider.notifier)..toggleMic();
    await c.read(activeCallProvider.notifier).join('!r');
    expect(engine.connectedMic, isFalse);
    expect(c.read(activeCallProvider)?.micOn, isFalse);

    self.toggleMic();
    await flush();
    expect(engine.mics, [true]);

    self.toggleDeafen();
    await flush();
    expect(engine.deafened, isTrue);
    expect(c.read(activeCallProvider)?.micOn, isFalse);
    self.toggleDeafen();
    await flush();
    expect(engine.deafened, isFalse);
    expect(c.read(activeCallProvider)?.micOn, isTrue);
  });

  test('sounds are valid WAV', () {
    final wav = tonesWav(const [Tone(425, sec: 1)], period: 4);
    expect(String.fromCharCodes(wav.sublist(0, 4)), 'RIFF');
    expect(wav.length, 44 + 22050 * 4 * 2);
  });

  test('statistics: losses, codec, speed from the second measurement', () {
    const entries = [
      StatEntry('a', 'candidate-pair', {'state': 'succeeded', 'nominated': true, 'currentRoundTripTime': 0.042}),
      StatEntry('c', 'codec', {'mimeType': 'audio/opus'}),
      StatEntry('i', 'inbound-rtp', {
        'kind': 'audio',
        'packetsLost': 5,
        'packetsReceived': '95',
        'jitter': 0.01,
        'bytesReceived': 1000,
        'concealedSamples': 48100,
        'silentConcealedSamples': 47620,
      }),
      StatEntry('v', 'inbound-rtp', {
        'kind': 'video',
        'bytesReceived': 9000,
        'frameWidth': 1280,
        'frameHeight': 720,
        'framesPerSecond': 30,
        'jitterBufferDelay': 1.5,
        'jitterBufferEmittedCount': 100,
      }),
    ];
    final s = readCallStats([(local: false, entries: entries)], LinkQuality.good);
    expect((s.ping, s.loss, s.jitter, s.codec), (42, 5.0, 10, 'opus'));
    // Silence is not counted as made up sound.
    expect(s.sound, {'lost': 5, 'made up ms': 10});
    expect((s.videoIn!.width, s.videoIn!.fps), (1280, 30));
    expect('${s.videoIn}', contains('buffer 15.0 ms'));
    const before = VideoStats(width: 1, height: 1, fps: 1, work: {'buffer': (time: 1.4, count: 50)});
    expect('${s.videoIn!.since(before)}', contains('buffer 2.0 ms'));
    expect(s.receiveKbps, isNull);
    expect(s.since(const CallStats(), 2).receiveKbps, 40);
    expect(
      readAudioLevel(const [
        StatEntry('m', 'media-source', {'audioLevel': 0.3}),
      ], local: true),
      0.3,
    );
  });

  test('the lens on is the last one not further than the zoom', () {
    expect(stopAt([0.6, 1, 3], 0.7), 0.6);
    expect(stopAt([0.6, 1, 3], 1), 1);
    expect(stopAt([0.6, 1, 3], 2.9), 1);
    expect(stopAt([0.6, 1, 3], 8), 3);
    expect(stopAt([1, 3], 0.5), isNull);
  });

  testWidgets('lenses, two fingers and "front or back" of the camera of a phone', (tester) async {
    // ignore: invalid_use_of_visible_for_testing_member
    debugPhoneOverride = true;
    // ignore: invalid_use_of_visible_for_testing_member
    addTearDown(() => debugPhoneOverride = null);
    final asked = <String>[];
    var front = false;
    var zoom = 1.0;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('koksha/camera'), (call) async {
      final a = call.arguments as Map<Object?, Object?>;
      if (a['track'] != 'camera') return null;
      if (call.method == 'zoom') zoom = a['zoom']! as double;
      if (call.method == 'flip') (front, zoom) = (!front, 1.0);
      asked.add(call.method == 'zoom' ? 'zoom ${zoom.toStringAsFixed(1)}' : call.method);
      return {
        'front': front,
        'zoom': zoom,
        'min': front ? 1.0 : 0.5,
        'max': 10.0,
        'stops': front ? [1.0] : [0.5, 1.0, 3.0],
        'canFlip': true,
      };
    });

    engine.people = const [EngineParticipant(identity: '$me|A', local: true, micOn: true, cameraOn: true)];
    client.onJoin = (_) => JoinedCall(
      call: callOf([member(me, 'A', 10, self: true)]),
      url: 'wss://lk',
      livekitRoom: 'koksha',
      token: 't',
      identity: '$me|A',
    );
    final c = container();
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp(
          theme: buildThemeData(tokensFor(AppThemeId.dark)),
          supportedLocales: L10n.supportedLocales,
          locale: const Locale('en'),
          localizationsDelegates: const [
            L10n.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: const Material(
            child: Column(
              children: [
                Expanded(
                  child: PhoneCameraPinch(
                    child: SizedBox.expand(child: ColoredBox(color: Color(0xFF000000))),
                  ),
                ),
                PhoneCameraBar(),
              ],
            ),
          ),
        ),
      ),
    );
    expect(find.byType(AppZoomBar), findsNothing);
    await tester.runAsync(() async {
      await c.read(activeCallProvider.notifier).join('!r');
      await c.read(activeCallProvider.notifier).setCamera(true);
    });
    await tester.pumpAndSettle();
    expect(asked, ['state']);
    // The back camera is not a mirror.
    expect(engine.mirrors.last, isFalse);

    // The number of the lens that is on carries the zoom.
    await tester.tap(find.textContaining('3'));
    await tester.pumpAndSettle();
    expect(asked.last, 'zoom 3.0');

    // Fingers twice as far from each other: twice the zoom, over any lens.
    await tester.tap(find.textContaining('1'));
    await tester.pumpAndSettle();
    final a = await tester.startGesture(const Offset(300, 200));
    final b = await tester.startGesture(const Offset(400, 200));
    await b.moveTo(const Offset(500, 200));
    await tester.pump();
    expect(asked.last, 'zoom 2.0');
    await b.moveTo(const Offset(3000, 200));
    await tester.pump();
    expect(asked.last, 'zoom 10.0');
    await a.up();
    await b.up();

    // Back in the app the zoom is asked for again.
    c.read(appActiveProvider.notifier).set(false);
    await tester.pump();
    c.read(appActiveProvider.notifier).set(true);
    asked.clear();
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(asked, ['zoom 10.0']);

    await tester.tap(find.byTooltip('Front or back camera'));
    await tester.pumpAndSettle();
    expect(asked.last, 'flip');
    expect(engine.mirrors.last, isTrue);
  });

  testWidgets('a question before a call, an ongoing call is joined at once', (tester) async {
    final alone = callOf([member(me, 'A', 10, self: true)]);
    client.onJoin = (_) =>
        JoinedCall(call: alone, url: 'wss://lk', livekitRoom: 'koksha', token: 't', identity: '$me|A');
    const room = RoomItem(
      canInvite: true,
      canCreateChannels: true,
      proposals: 0,
      roomId: '!r',
      kind: RoomKind.dm,
      title: 'Bob',
      peer: bob,
      unread: 0,
      memberCount: 2,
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
    final c = container();
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp(
          theme: buildThemeData(tokensFor(AppThemeId.dark)),
          supportedLocales: L10n.supportedLocales,
          locale: const Locale('en'),
          localizationsDelegates: const [
            L10n.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Consumer(
            builder: (context, ref, _) =>
                TextButton(onPressed: () => callRoom(context, ref, room), child: const Text('call')),
          ),
        ),
      ),
    );
    Future<void> step() async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }

    await tester.tap(find.text('call'));
    await step();
    expect(find.text('Call?'), findsOneWidget);
    await tester.tap(find.byTooltip('Cancel'));
    await step();
    expect(engine.connected, isFalse);

    await tester.tap(find.text('call'));
    await step();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await step();
    expect(engine.connected, isTrue, reason: 'Enter calls');
    await tester.runAsync(() => c.read(activeCallProvider.notifier).leave());
    await step();

    // From a voice channel straight to the call: the channel is left by itself.
    client.push(callUpdate(callOf([member(bob, 'B', 10)], startedBy: bob)));
    await step();
    unawaited(c.read(activeCallProvider.notifier).join('!voice'));
    await step();
    expect(c.read(activeCallProvider)?.roomId, '!voice');
    await tester.runAsync(() async {
      await tester.tap(find.text('call'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await step();
    expect(find.text('Call?'), findsNothing);
    expect(client.calls, contains('leave !voice'));
    expect(c.read(activeCallProvider)?.roomId, '!r');
    expect(engine.connected, isTrue);
    await tester.runAsync(() => c.read(activeCallProvider.notifier).leave());
    await step();
  });

  testWidgets('two streams: one large, the strip hides, side by side', (tester) async {
    debugDesktopOverride = true;
    addTearDown(() => debugDesktopOverride = null);
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final two = callOf([member(me, 'A', 10, self: true), member(bob, 'B', 20)]);
    client.onJoin = (_) => JoinedCall(call: two, url: 'wss://lk', livekitRoom: 'koksha', token: 't', identity: '$me|A');
    engine.people = [
      const EngineParticipant(identity: '$me|A', local: true, screenOn: true),
      const EngineParticipant(identity: '$bob|B', screenOn: true, watching: true),
    ];
    engine.watched['$bob|B'] = ScreenWatch.full;
    final c = container();
    await tester.runAsync(() => c.read(activeCallProvider.notifier).join('!r'));
    engine.changesForTest();
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp(
          theme: buildThemeData(tokensFor(AppThemeId.dark)),
          locale: const Locale('en'),
          supportedLocales: L10n.supportedLocales,
          localizationsDelegates: const [
            L10n.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Material(
            child: Consumer(
              builder: (context, ref, _) => CallPanel(
                call: ref.watch(activeCallProvider)!,
                compact: false,
                title: ({required over}) => SizedBox(height: 56, child: Text(over ? 'over' : 'above')),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    List<Size> sizes() => [for (final e in find.byType(AppVideoTile).evaluate()) e.size!];
    expect(find.text('over'), findsOneWidget);
    // The picture is as wide as the stage.
    expect(sizes().first.width, 1200);
    final withStrip = sizes().first.height;
    expect(sizes().length, greaterThan(1));

    await tester.tap(find.byTooltip('Hide the others'));
    await tester.pump(const Duration(seconds: 1));
    expect(sizes().length, 1);
    expect(sizes().first.height, greaterThan(withStrip));
    await tester.tap(find.byTooltip('Show the others'));
    await tester.pump(const Duration(seconds: 1));

    await tester.tap(find.byTooltip('Side by side'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('above'), findsOneWidget);
    expect(sizes().length, 2);
    expect(sizes().first, sizes().last);
    expect(sizes().first.width, greaterThan(500));

    // A click makes one large again.
    await tester.tapAt(tester.getTopLeft(find.byType(AppVideoTile).last) + const Offset(60, 60));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('over'), findsOneWidget);

    // One more click puts it back among the others: people and streams in tiles of one size.
    Offset picture(String name) =>
        tester.getTopLeft(find.ancestor(of: find.text(name), matching: find.byType(AppVideoTile))) +
        const Offset(60, 100);
    final all = sizes().length;
    await tester.tapAt(picture('Stream (bob)'));
    // At once, without waiting for the second press of a double one.
    await tester.pump();
    expect(find.text('above'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(sizes().toSet(), hasLength(1));
    expect(sizes().length, all);
    // A double click only makes it large.
    final at = picture('Stream (bob)');
    await tester.tapAt(at);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tapAt(at);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('over'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    // On a large one it opens the whole screen.
    final large = picture('Stream (bob)');
    await tester.tapAt(large);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tapAt(large);
    await tester.pump();
    expect(c.read(fullscreenStreamProvider), const StreamWindowTarget('$bob|B', screen: true));
    expect(find.text('over'), findsOneWidget);
    c.read(fullscreenStreamProvider.notifier).set(null);
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.byTooltip('Shrink into the grid'));
    await tester.pump(const Duration(seconds: 1));
    expect(sizes().toSet(), hasLength(1));

    // Someone's stream has ended: the own one stays small until it is pressed.
    engine.people = [
      const EngineParticipant(identity: '$me|A', local: true, screenOn: true),
      const EngineParticipant(identity: '$bob|B'),
    ];
    engine.changesForTest();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('above'), findsOneWidget);
    expect(sizes().length, 3);
    await tester.tapAt(tester.getTopLeft(find.byType(AppVideoTile).first) + const Offset(60, 60));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('over'), findsOneWidget);
    // Everything over the picture hides while the mouse rests.
    await tester.pump(const Duration(seconds: 4));
    final shown = tester.widgetList<AnimatedOpacity>(
      find.ancestor(of: find.text('over'), matching: find.byType(AnimatedOpacity)),
    );
    expect(shown.single.opacity, 0);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the right button over a controlled screen is for the other computer', (tester) async {
    debugDesktopOverride = true;
    addTearDown(() => debugDesktopOverride = null);
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final two = callOf([member(me, 'A', 10, self: true), member(bob, 'B', 20)]);
    client.onJoin = (_) => JoinedCall(call: two, url: 'wss://lk', livekitRoom: 'koksha', token: 't', identity: '$me|A');
    engine.people = [
      const EngineParticipant(identity: '$me|A', local: true),
      const EngineParticipant(identity: '$bob|B', screenOn: true, screenSound: true, watching: true),
    ];
    final c = container(controlling: true);
    await tester.runAsync(() => c.read(activeCallProvider.notifier).join('!r'));
    engine.watched['$bob|B'] = ScreenWatch.full;
    engine.changesForTest();
    final presses = (c.read(remoteControlProvider.notifier) as _Controlling).presses;
    final sounds = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'SystemSound.play') sounds.add(call.arguments);
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    for (final full in [false, true]) {
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: c,
          child: MaterialApp(
            // The way a page appears on a phone would hide its edge.
            theme: buildThemeData(tokensFor(AppThemeId.dark)).copyWith(platform: TargetPlatform.windows),
            locale: const Locale('en'),
            supportedLocales: L10n.supportedLocales,
            localizationsDelegates: const [
              L10n.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            // As in the shell: nothing but the edge of the page is under the full screen.
            home: full
                ? const FullscreenStreamView(target: StreamWindowTarget('$bob|B', screen: true))
                : Material(
                    child: Consumer(builder: (_, ref, _) => CallPanel(call: ref.watch(activeCallProvider)!)),
                  ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      presses.clear();
      await tester.tap(find.byType(RemoteControlSurface), buttons: kSecondaryButton, kind: PointerDeviceKind.mouse);
      await tester.pump(const Duration(seconds: 1));
      expect(presses, [CtlButton.right], reason: 'full screen: $full');
      expect(find.text('Stream volume'), findsNothing, reason: 'full screen: $full');
      // The edge of the page under the stream beeps when a press reaches it.
      await tester.tap(find.byType(RemoteControlSurface), kind: PointerDeviceKind.mouse);
      await tester.pump(const Duration(seconds: 1));
      expect(presses, [CtlButton.right, CtlButton.left], reason: 'full screen: $full');
      expect(sounds, isEmpty, reason: 'full screen: $full');
    }
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a call of a chat takes the whole place, new messages are not read behind it', (tester) async {
    debugDesktopOverride = true;
    addTearDown(() => debugDesktopOverride = null);
    final two = callOf([member(me, 'A', 10, self: true), member(bob, 'B', 20)]);
    RoomItem withBob({int unread = 0}) => RoomItem(
      canInvite: true,
      canCreateChannels: true,
      proposals: 0,
      roomId: '!r',
      kind: RoomKind.dm,
      title: 'Bob',
      peer: bob,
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
    client
      ..roomList = [withBob()]
      ..timelines = {
        '!r': [message('1', bob, 'Before', seq: 1)],
      }
      ..onJoin = (_) => JoinedCall(call: two, url: 'wss://lk', livekitRoom: 'koksha', token: 't', identity: '$me|A');
    engine.people = [
      const EngineParticipant(identity: '$me|A', local: true),
      const EngineParticipant(identity: '$bob|B', screenOn: true, watching: true),
    ];
    engine.watched['$bob|B'] = ScreenWatch.full;
    final c = await pumpWithClient(tester, client, const ChatView(roomId: '!r'), engine: engine);
    c.read(selectedRoomProvider.notifier).select('!r');
    c.read(appActiveProvider.notifier).set(true);
    c.listen(roomOnScreenProvider, (_, _) {});
    await tester.pumpAndSettle();
    expect(find.byTooltip('Expand the call'), findsNothing);
    await tester.runAsync(() => c.read(activeCallProvider.notifier).join('!r'));
    engine.changesForTest();
    // Notes over the stream go away by themselves.
    Future<void> settle() => tester.pump(const Duration(milliseconds: 300));
    await tester.pump();
    await settle();
    expect(find.text('Before'), findsOneWidget);
    expect(c.read(roomOnScreenProvider), '!r');
    final low = tester.getSize(find.byType(CallPanel)).height;
    final panel = tester.state(find.byType(CallPanel));

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: tester.getCenter(find.byType(CallPanel)));
    await tester.pump();
    await tester.tap(find.byTooltip('Expand the call'));
    await tester.pump();
    await settle();
    expect(find.text('Before'), findsNothing);
    expect(tester.getRect(find.byType(CallPanel)), Offset.zero & const Size(1280, 900));
    expect(low, lessThan(700));
    expect(tester.state(find.byType(CallPanel)), same(panel), reason: 'the large tile and the volume stay');
    expect(c.read(roomOnScreenProvider), isNull, reason: 'a message is told about');

    client
      ..timelines['!r'] = [...client.timelines['!r']!, message('2', bob, 'After', seq: 2)]
      ..roomList = [withBob(unread: 1)]
      ..push(const ClientUpdate(muted: false, kind: UpdateKind.timeline, roomId: '!r', users: []))
      ..push(const ClientUpdate(muted: false, kind: UpdateKind.rooms, users: []));
    await tester.pump();
    await settle();
    expect(client.calls, isNot(contains('read 2')));
    // The unread message and me as the only viewer of the stream.
    expect(find.text('1'), findsNWidgets(2));

    // The chat on the side, as in a voice channel.
    await tester.tap(find.byTooltip('Show the chat'));
    await tester.pump();
    await settle();
    expect(tester.getRect(find.text('After')).left, greaterThan(tester.getRect(find.byType(CallPanel)).right));
    await tester.tapAt(tester.getCenter(find.text('After')));
    await tester.pump();
    await settle();
    expect(client.calls, contains('read 2'));

    // Back above the messages.
    await tester.tap(find.byTooltip('Show the messages below'));
    await tester.pump();
    await settle();
    expect(tester.getSize(find.byType(CallPanel)).height, low);
    expect(find.text('After'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a button over a large stream answers at once', (tester) async {
    debugDesktopOverride = true;
    addTearDown(() => debugDesktopOverride = null);
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final two = callOf([member(me, 'A', 10, self: true), member(bob, 'B', 20)]);
    client.onJoin = (_) => JoinedCall(call: two, url: 'wss://lk', livekitRoom: 'koksha', token: 't', identity: '$me|A');
    engine.people = [
      const EngineParticipant(identity: '$me|A', local: true),
      const EngineParticipant(identity: '$bob|B', screenOn: true, watching: true),
    ];
    final c = container();
    await tester.runAsync(() => c.read(activeCallProvider.notifier).join('!r'));
    engine.watched['$bob|B'] = ScreenWatch.full;
    engine.changesForTest();
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp(
          theme: buildThemeData(tokensFor(AppThemeId.dark)),
          locale: const Locale('en'),
          supportedLocales: L10n.supportedLocales,
          localizationsDelegates: L10n.localizationsDelegates,
          home: Material(
            child: Consumer(builder: (_, ref, _) => CallPanel(call: ref.watch(activeCallProvider)!)),
          ),
        ),
      ),
    );
    await tester.pump();
    final gear = find.descendant(of: find.byType(CallMicButton), matching: find.byIcon(AppIcons.settings));
    await tester.tap(gear, kind: PointerDeviceKind.mouse);
    // Not after the time for the second press of a double one, which the stream under it waits for.
    await tester.pump();
    await tester.pump();
    expect(find.text('All microphone settings…'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('full screen: the same buttons and the volume in the menu', (tester) async {
    debugDesktopOverride = true;
    addTearDown(() => debugDesktopOverride = null);
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final two = callOf([member(me, 'A', 10, self: true), member(bob, 'B', 20)]);
    client.onJoin = (_) => JoinedCall(call: two, url: 'wss://lk', livekitRoom: 'koksha', token: 't', identity: '$me|A');
    engine.people = [
      const EngineParticipant(identity: '$me|A', local: true),
      const EngineParticipant(identity: '$bob|B', screenOn: true, screenSound: true, watching: true),
    ];
    final c = container();
    await tester.runAsync(() => c.read(activeCallProvider.notifier).join('!r'));
    engine.changesForTest();
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp(
          theme: buildThemeData(tokensFor(AppThemeId.dark)),
          locale: const Locale('en'),
          supportedLocales: L10n.supportedLocales,
          localizationsDelegates: const [
            L10n.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: const Material(child: FullscreenStreamView(target: StreamWindowTarget('$bob|B', screen: true))),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    for (final tip in ['Stream volume', 'Separate window', 'Exit full screen']) {
      expect(find.byTooltip(tip), findsOneWidget, reason: tip);
    }
    // Holding the left button on "Hang up" is a press that has not ended: no
    // menu, and moving away cancels it.
    final mouse = await tester.startGesture(tester.getCenter(find.byTooltip('Hang up')), kind: PointerDeviceKind.mouse);
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(Slider), findsNothing);
    await mouse.moveBy(const Offset(0, -200));
    await mouse.up();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(Slider), findsNothing);
    expect(c.read(activeCallProvider), isNotNull);
    // The same on the picture itself.
    final held = await tester.startGesture(const Offset(500, 400), kind: PointerDeviceKind.mouse);
    await tester.pump(const Duration(seconds: 1));
    await held.up();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(Slider), findsNothing);
    await tester.tapAt(const Offset(500, 400), buttons: 2);
    await tester.pumpAndSettle();
    expect(find.byType(Slider), findsNWidgets(2));
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the shared board in full screen: the drawing tools, Esc and the closed board', (tester) async {
    debugDesktopOverride = true;
    addTearDown(() => debugDesktopOverride = null);
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final alone = callOf([member(me, 'A', 10, self: true)]);
    client.onJoin = (_) =>
        JoinedCall(call: alone, url: 'wss://lk', livekitRoom: 'koksha', token: 't', identity: '$me|A');
    engine.people = [const EngineParticipant(identity: '$me|A', local: true)];
    final c = container();
    await tester.runAsync(() => c.read(activeCallProvider.notifier).join('!r'));
    engine.changesForTest();
    c.read(drawingProvider.notifier).openBoard(true);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp(
          theme: buildThemeData(tokensFor(AppThemeId.dark)),
          locale: const Locale('en'),
          supportedLocales: L10n.supportedLocales,
          localizationsDelegates: const [
            L10n.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Material(
            child: Consumer(
              builder: (_, ref, _) => ref.watch(fullscreenStreamProvider) == boardTarget
                  ? const FullscreenBoardView()
                  : CallPanel(call: ref.watch(activeCallProvider)!),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.byTooltip('Full screen').first);
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(FullscreenBoardView), findsOneWidget);
    expect(find.byType(CallDrawToolbar), findsOneWidget);
    // Nothing lies over the board while drawing.
    final board = tester.getRect(find.byType(AppDrawSurface));
    expect(board.overlaps(tester.getRect(find.byTooltip('Hang up'))), isFalse);
    expect(board.overlaps(tester.getRect(find.byType(CallDrawToolbar))), isFalse);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(FullscreenBoardView), findsNothing);

    // The closed board returns the window by itself.
    c.read(fullscreenStreamProvider.notifier).set(boardTarget);
    c.read(drawingProvider.notifier).openBoard(false);
    await tester.pump(const Duration(seconds: 1));
    expect(c.read(fullscreenStreamProvider), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the own stream: the preview is hidden for me and comes back', (tester) async {
    debugDesktopOverride = true;
    addTearDown(() => debugDesktopOverride = null);
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final alone = callOf([member(me, 'A', 10, self: true)]);
    client.onJoin = (_) =>
        JoinedCall(call: alone, url: 'wss://lk', livekitRoom: 'koksha', token: 't', identity: '$me|A');
    engine.people = [const EngineParticipant(identity: '$me|A', local: true, screenOn: true, watching: true)];
    final c = container();
    await tester.runAsync(() => c.read(activeCallProvider.notifier).join('!r'));
    engine.changesForTest();
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp(
          theme: buildThemeData(tokensFor(AppThemeId.dark)),
          locale: const Locale('en'),
          supportedLocales: L10n.supportedLocales,
          localizationsDelegates: const [
            L10n.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Material(
            child: Consumer(builder: (_, ref, _) => CallPanel(call: ref.watch(activeCallProvider)!)),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(StreamLayers), findsOneWidget);
    await tester.tap(find.byTooltip('Hide the preview from me'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(StreamLayers), findsNothing, reason: 'nothing is drawn');
    expect(find.byTooltip('Hide the preview from me'), findsNothing);
    expect(c.read(settingsProvider.notifier).valueOf(ownPreviewSetting), isFalse);
    await tester.tap(find.text('Show'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(StreamLayers), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('share button: choosing a window in the list and starting to share', (tester) async {
    debugDesktopOverride = true;
    addTearDown(() => debugDesktopOverride = null);
    final alone = callOf([member(me, 'A', 10, self: true)]);
    client.onJoin = (_) =>
        JoinedCall(call: alone, url: 'wss://lk', livekitRoom: 'koksha', token: 't', identity: '$me|A');
    final c = container();
    await tester.runAsync(() => c.read(activeCallProvider.notifier).join('!r'));
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp(
          theme: buildThemeData(tokensFor(AppThemeId.dark)),
          locale: const Locale('en'),
          supportedLocales: L10n.supportedLocales,
          localizationsDelegates: const [
            L10n.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Material(
            child: Consumer(
              builder: (context, ref, _) => switch (ref.watch(fullscreenStreamProvider)) {
                final target? => FullscreenStreamView(target: target),
                null => CallPanel(call: ref.watch(activeCallProvider)!),
              },
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byTooltip('Share screen'));
    await tester.pumpAndSettle();
    // Screens and windows are in one list, each part folds and stays folded.
    expect(find.text('Screen 1'), findsOneWidget);
    expect(find.text('Browser'), findsOneWidget);
    await tester.tap(find.text('SCREENS'));
    await tester.pumpAndSettle();
    expect(find.text('Screen 1'), findsNothing);
    expect(find.text('Browser'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Share screen'));
    await tester.pumpAndSettle();
    expect(find.text('Screen 1'), findsNothing);
    await tester.tap(find.text('SCREENS'));
    await tester.pumpAndSettle();
    expect(find.text('Screen 1'), findsOneWidget);
    expect(find.text('Choose a screen or a window'), findsOneWidget);
    // Pictures come after the list; the ones still missing are asked for again.
    Uint8List? picture() => tester.widget<AppPreviewTile>(find.widgetWithText(AppPreviewTile, 'Browser')).image;
    expect(picture(), isNull);
    await tester.pump(const Duration(seconds: 2));
    expect(engine.askedPreviews, contains('42'));
    engine.screenPreviews.value = {'42': _png};
    await tester.pump();
    expect(picture(), _png);

    // Windows opened, minimized and closed meanwhile show up by themselves.
    engine.sources = [...engine.sources, const ScreenSource(id: '77', name: 'Notes', window: true, minimized: true)];
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.text('Minimized'), findsOneWidget);
    await tester.tap(find.text('Notes'));
    await tester.pump();
    expect(find.text('The window will open when the stream starts.'), findsOneWidget);
    expect(engine.askedPreviews, isNot(contains('77')));
    engine.sources = [...engine.sources.where((s) => s.id != '77')];
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.text('Notes'), findsNothing);
    expect(tester.widget<AppButton>(find.widgetWithText(AppButton, 'Share')).onPressed, isNull);
    await tester.tap(find.text('Browser'));
    await tester.pump();
    await tester.tap(find.text('Share'));
    await tester.pumpAndSettle();
    expect(engine.sharing?.id, '42');
    expect(find.byTooltip('Stop sharing'), findsOneWidget);

    // Someone's stream: the "Watch" button, after a press the video is loaded.
    engine.people = [
      const EngineParticipant(identity: '$me|A', local: true),
      const EngineParticipant(identity: '$bob|B', screenOn: true, screenSound: true, micOn: true),
    ];
    engine.changesForTest();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Watch'));
    await tester.pumpAndSettle();
    expect(engine.watched.keys, ['$bob|B']);
    expect(find.text('Watch'), findsNothing);

    // Right button on Bob's stream: volume right in the menu.
    await tester.tap(find.text('Stream (bob)').first, buttons: 2);
    await tester.pumpAndSettle();
    expect(find.text('Stream volume'), findsOneWidget);
    // A double click on the slider returns 100 %.
    final slider = find.byType(Slider).last;
    await tester.tapAt(tester.getTopLeft(slider) + const Offset(40, 20));
    await tester.pump(const Duration(milliseconds: 50));
    expect(engine.volumes['screen:$bob'], lessThan(1));
    await tester.tapAt(tester.getTopLeft(slider) + const Offset(40, 20));
    await tester.pumpAndSettle();
    expect(engine.volumes['screen:$bob'], 1);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    // "Sound only": video is not loaded, Bob's tile has an equalizer.
    await tester.tap(find.text('Stream (bob)').first, buttons: 2);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sound only'));
    await tester.pumpAndSettle();
    expect(engine.watched.values, [ScreenWatch.sound]);
    expect(find.text('You turned the stream picture off'), findsOneWidget);
    expect(find.byType(AppEqualizer), findsOneWidget);
    await tester.tap(find.byTooltip('Watch'));
    await tester.pumpAndSettle();
    expect(engine.watched.values, [ScreenWatch.full]);

    // The same from the full screen, which closes, and with the button in the corner.
    c.read(fullscreenStreamProvider.notifier).set(const StreamWindowTarget('$bob|B', screen: true));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FullscreenStreamView), buttons: 2);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sound only'));
    await tester.pumpAndSettle();
    expect(find.byType(FullscreenStreamView), findsNothing);
    expect(engine.watched.values, [ScreenWatch.sound]);
    await tester.tap(find.byTooltip('Watch'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Sound only').first);
    await tester.pumpAndSettle();
    expect(engine.watched.values, [ScreenWatch.sound]);

    // Bob left only the sound: heard at once, no picture.
    engine.watched.clear();
    engine.levels['$bob|B'] = Stream.value([1, 0.5]);
    engine.people = [
      const EngineParticipant(identity: '$me|A', local: true),
      const EngineParticipant(identity: '$bob|B', screenSound: true, micOn: true),
    ];
    engine.changesForTest();
    await tester.pumpAndSettle();
    expect(find.text('Shares sound only'), findsOneWidget);
    expect(tester.widget<AppEqualizer>(find.byType(AppEqualizer)).levels, [1, 0.5]);
    await tester.tap(find.byTooltip('Stop listening to the stream'));
    await tester.pumpAndSettle();
    expect(engine.watched.values, [ScreenWatch.off]);
    expect(find.byType(AppEqualizer), findsNothing);

    // Camera: a window with a preview, turning off at once.
    await tester.tap(find.byTooltip('Turn camera on'));
    await tester.pumpAndSettle();
    expect(find.text('camera , mirror true'), findsOneWidget);
    await tester.ensureVisible(find.text('Mirror my view'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mirror my view'));
    await tester.pumpAndSettle();
    expect(find.text('camera , mirror false'), findsOneWidget);
    await tester.tap(find.text('Turn camera on'));
    await tester.pumpAndSettle();
    expect(engine.camera, CameraQuality.p720);
    await tester.tap(find.byTooltip('Turn camera off'));
    await tester.pumpAndSettle();
    expect(engine.camera, isNull);

    // Microphone: a short menu like the one of the camera.
    await tester.tap(find.byTooltip('Microphone settings'));
    await tester.pumpAndSettle();
    final all = find.text('All microphone settings…');
    expect(all, findsOneWidget);
    final gear = tester.getRect(find.byTooltip('Microphone settings').first);
    final menu = tester.getRect(all).expandToInclude(tester.getRect(find.textContaining('Voice processing:')));
    expect(menu.overlaps(gear), isFalse, reason: 'the menu is beside the button');
    expect(menu.bottom, lessThanOrEqualTo(600));
    expect(find.byType(AppSlider), findsNothing, reason: 'fine tuning is in the settings');
    final settings = c.read(settingsProvider.notifier);
    await tester.tap(find.textContaining('Voice processing:'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Maximum'));
    await tester.pumpAndSettle();
    expect(settings.valueOf(voiceLevelSetting), VoiceLevel.most);
    await tester.tap(find.byTooltip('Microphone settings'));
    await tester.pumpAndSettle();
    await tester.tap(all);
    await tester.pumpAndSettle();
    expect(all, findsNothing);
    expect(c.read(settingsRequestProvider), SettingsSection.calls);

    // Board: opens expanded, with the tools at once, always 16:9.
    await tester.tap(find.byTooltip('Open the whiteboard'));
    await tester.pumpAndSettle();
    expect(find.text('Whiteboard'), findsOneWidget);
    expect(find.byTooltip('Arrow'), findsOneWidget);
    double aspect() => tester.getSize(find.byType(AppDrawSurface)).aspectRatio;
    expect(aspect(), closeTo(boardAspect, 0.01));
    await tester.tap(find.byTooltip('Stop drawing').first);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Arrow'), findsNothing);
    expect(aspect(), closeTo(boardAspect, 0.01));
    await tester.tap(find.byTooltip('Draw'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Arrow'));
    await tester.pump();
    expect(c.read(drawingProvider).brush.tool, DrawTool.arrow);

    // Its button closes the board even with a drawing on it.
    final draw = c.read(drawingProvider.notifier);
    draw.draw(
      sharedBoard,
      DrawStroke(
        id: draw.newId(),
        author: draw.me,
        tool: DrawTool.pen,
        color: 0xFFFF0000,
        width: 4,
        points: const [Offset(0.1, 0.1)],
      ),
    );
    await tester.pump();
    await tester.tap(find.byTooltip('Close the whiteboard').last);
    await tester.pumpAndSettle();
    expect(find.byType(AppDrawSurface), findsNothing);
    await tester.tap(find.byTooltip('Open the whiteboard'));
    await tester.pumpAndSettle();
    expect(find.byType(AppDrawSurface), findsOneWidget);
    expect(draw.board(sharedBoard).strokes, hasLength(1), reason: 'the drawing is kept');
  });
}
