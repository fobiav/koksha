// Calls of the current account: which calls are going on (incoming), the own
// current call, microphone and camera, handing out the call key (spec 07 §7.6).
//
// The core knows who is in a call and delivers keys; [CallEngine] is sound and
// video.

import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app_active.dart';
import '../errors.dart';
import '../log.dart';
import '../messaging/messaging.dart';
import '../messaging/presence.dart';
import '../platform.dart';
import '../poll.dart';
import '../rust/bridge/api/app.dart' show memoryState, setInCall;
import '../rust/bridge/api/video.dart' as bridge;
import '../settings/settings_registry.dart';
import '../settings/settings_store.dart';
import '../sound/sounds.dart';
import 'call_cipher.dart';
import 'call_engine.dart';
import 'direct/direct_choice.dart';
import 'direct/direct_streams.dart' show directTopic, directVoiceTopic;
import 'livekit_engine.dart';
import 'microphone.dart';
import 'self_audio.dart';
import 'stream_viewers.dart';
import 'voice_place.dart';

export '../rust/bridge/api/input.dart' show ClosedWindow, CursorShape, SystemWindow;
export 'call_chat.dart';
export 'call_cipher.dart' show CallCipher, callCipherProvider;
export 'call_engine.dart';
export 'control_tuning.dart';
export 'drawing.dart';
export 'fullscreen.dart';
export 'hotkeys.dart' show drawTargetsProvider, hotkeyRecordingProvider, hotkeysProvider, screenPickRequestProvider;
export 'mini_call.dart';
export 'recording.dart';
export 'remote_control.dart';
export 'screen_awake.dart' show keepScreenOnProvider, screenAwakeProvider;
export 'screen_overlay.dart'
    show ScreenPen, screenMouseProvider, screenPenProvider, screenSelectionProvider, screenTextProvider;
export 'self_audio.dart';
export 'stream_flow.dart';
export 'stream_lag.dart';
export 'stream_sounds.dart';
export 'stream_viewers.dart';
export 'tile_order.dart';

/// Names of what the video card encodes, the rest is compressed by the processor (replaced in tests).
final cardEncodersProvider = Provider<Future<List<String>> Function()>(
  (ref) =>
      () async => isWindows ? await bridge.videoCardEncoders() : const [],
);

/// Lets the video card decode watched streams, or leaves them to the processor (replaced in tests).
/// Gives the names of what the card decodes.
final cardDecodersProvider = Provider<Future<List<String>> Function(bool on)>((ref) {
  return (on) async {
    if (!isWindows) return const [];
    bridge.setVideoCardDecoding(allowed: on);
    return on ? await bridge.videoCardDecoders() : const [];
  };
});

/// System devices to choose from (replaced in tests). Listing them takes the
/// system up to a second, so the list stays and follows the changes: menus open
/// at once.
final mediaDevicesProvider = StreamProvider<List<MediaDeviceInfo>>((ref) => watchMediaDevices());

/// Camera preview (a fake in tests).
final cameraPreviewProvider = Provider<CameraPreviewFactory>((ref) => LiveKitCameraPreview.new);

/// Volume of a participant's stream sound by frequency, for the equalizer.
final screenLevelsProvider = StreamProvider.autoDispose.family<List<double>, String>((ref, identity) {
  final ctl = ref.read(activeCallProvider.notifier);
  // The sound does not appear right after "listen", and a changed stream has another one.
  ref.watch(activeCallProvider.select((_) => ctl.engine?.screenSoundId(identity)));
  return ctl.engine?.screenLevels(identity) ?? const Stream.empty();
});

final callEngineFactoryProvider = Provider<CallEngineFactory>((ref) => LiveKitEngine.new);

/// Ongoing calls by room.
class KnownCalls extends Notifier<Map<String, CallInfo>> {
  @override
  Map<String, CallInfo> build() {
    final c = ref.watch(clientProvider);
    listenUpdates(ref, (u) => u.kind == UpdateKind.call && u.roomId != null, (u) {
      final next = {...state};
      if (u.call case final call?) {
        next[u.roomId!] = call;
      } else {
        next.remove(u.roomId);
      }
      state = next;
    });
    return {for (final call in c?.knownCalls() ?? const <CallInfo>[]) call.roomId: call};
  }
}

final knownCallsProvider = NotifierProvider<KnownCalls, Map<String, CallInfo>>(KnownCalls.new);

/// The call this account is in from another device, while this one is in none.
final elsewhereCallProvider = Provider<CallInfo?>((ref) {
  if (ref.watch(activeCallProvider) != null) return null;
  final me = ref.watch(clientProvider)?.me();
  return ref.watch(knownCallsProvider).values.where((c) => c.members.any((m) => m.user == me && !m.me)).firstOrNull;
});

/// Calls that no longer ring (by `call_id`): declined here, or I have already
/// been in them from any device.
class SilentCalls extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    final me = ref.watch(clientProvider)?.me();
    Iterable<String> mine(Map<String, CallInfo> calls) =>
        calls.values.where((c) => c.members.any((m) => m.user == me)).map((c) => c.callId);
    ref.listen(knownCallsProvider, (_, calls) => mine(calls).forEach(add));
    return {...mine(ref.read(knownCallsProvider))};
  }

  void add(String callId) {
    if (!state.contains(callId)) state = {...state, callId};
  }
}

final silentCallsProvider = NotifierProvider<SilentCalls, Set<String>>(SilentCalls.new);

/// Incoming call: it is on, I am not in it from any device, I have not declined
/// it, have not left it and am not in another call. Voice channels of servers do not ring: people
/// enter them on their own.
final incomingCallProvider = Provider<CallInfo?>((ref) {
  final client = ref.watch(clientProvider);
  final me = client?.me();
  final active = ref.watch(activeCallProvider);
  final silent = ref.watch(silentCallsProvider);
  if (me == null || active != null) return null;
  for (final call in ref.watch(knownCallsProvider).values) {
    if (silent.contains(call.callId) || call.startedBy == me) continue;
    if (call.members.any((m) => m.user == me)) continue;
    if (client?.room(roomId: call.roomId)?.kind == RoomKind.channel) continue;
    return call;
  }
  return null;
});

/// Connection statistics while someone looks at them: measured every two
/// seconds.
final callStatsProvider = StreamProvider.autoDispose<CallStats?>((ref) {
  final id = ref.watch(activeCallProvider.select((c) => c?.phase == CallPhase.live ? c?.call.callId : null));
  if (id == null) return const Stream.empty();
  final ctl = ref.read(activeCallProvider.notifier);
  CallStats? prev;
  final clock = Stopwatch()..start();
  return poll(ref, const Duration(seconds: 2), () async {
    final now = await ctl.engine?.stats();
    final last = prev;
    final seconds = clock.elapsedMilliseconds / 1000;
    clock.reset();
    prev = now;
    return now == null || last == null ? now : now.since(last, seconds);
  });
});

/// The incoming call that may ring: not in a muted chat and not under "Do not
/// disturb".
final ringingCallProvider = Provider<CallInfo?>((ref) {
  final call = ref.watch(incomingCallProvider);
  if (call == null || ref.watch(privacyProvider)?.status == UserStatus.dnd) return null;
  return ref.read(clientProvider)?.room(roomId: call.roomId)?.muted == true ? null : call;
});

/// The melody while someone calls me; silence with "do not disturb". Lives as
/// long as the app runs.
final incomingRingProvider = Provider<void>((ref) {
  final player = ref.read(soundPlayerProvider);
  final ringing = ref.watch(ringingCallProvider.select((c) => c != null));
  // Without the app in front a phone rings itself, see `phoneRingProvider`.
  if (!ringing || (isAndroid && !ref.watch(appActiveProvider))) return;
  player.loop(AppSound.ring, true);
  ref.onDispose(() => player.loop(AppSound.ring, false));
});

/// Volume of people in calls (address → 0…2) and separately of their streams,
/// stored on the device next to the settings.
class CallVolumes extends Notifier<Map<String, double>> {
  static const key = 'calls.volumes';

  @override
  Map<String, double> build() {
    final raw = ref.watch(settingsBackendProvider).load()[key];
    if (raw == null) return const {};
    try {
      return {for (final e in (jsonDecode(raw) as Map<String, dynamic>).entries) e.key: (e.value as num).toDouble()};
    } catch (_) {
      return const {};
    }
  }

  static const _screen = 'screen:';

  static String _key(String user, bool screen) => screen ? '$_screen$user' : user;

  /// Whose volume is stored under the key and whether it is a stream sound.
  static (String, bool) parse(String key) =>
      key.startsWith(_screen) ? (key.substring(_screen.length), true) : (key, false);

  double of(String user, {bool screen = false}) => state[_key(user, screen)] ?? 1;

  void set(String user, double volume, {bool screen = false}) {
    final next = {...state};
    final key = _key(user, screen);
    (volume - 1).abs() < 0.01 ? next.remove(key) : next[key] = volume;
    state = next;
    unawaited(ref.read(settingsBackendProvider).save(CallVolumes.key, jsonEncode(next)));
  }
}

final callVolumesProvider = NotifierProvider<CallVolumes, Map<String, double>>(CallVolumes.new);

/// A participant's message on the data channel (already decrypted).
class CallDataMessage {
  const CallDataMessage({required this.identity, required this.topic, required this.json});

  /// `address|device` of the sender.
  final String identity;
  final String topic;
  final Map<String, Object?> json;
}

/// State of the own call.
enum CallPhase { connecting, waitingKey, live, ended }

class ActiveCall {
  const ActiveCall({
    required this.roomId,
    required this.call,
    required this.phase,
    this.participants = const [],
    this.micOn = true,
    this.cameraOn = false,
    this.sharing = false,
    this.sharedId,
    this.screenOn = false,
    this.screenSound = false,
    this.declinedBy = const [],
  });

  final String roomId;
  final CallInfo call;
  final CallPhase phase;
  final List<EngineParticipant> participants;
  final bool micOn;
  final bool cameraOn;

  /// My stream is on (picture or sound may be paused).
  final bool sharing;

  /// The screen or window I share; another one can be chosen while sharing.
  final String? sharedId;

  /// The picture of my stream is being sent.
  final bool screenOn;

  /// The sound of my stream is being sent.
  final bool screenSound;

  /// Who did not answer (in a direct chat the call ends).
  final List<String> declinedBy;

  ActiveCall copyWith({
    CallInfo? call,
    CallPhase? phase,
    List<EngineParticipant>? participants,
    bool? micOn,
    bool? cameraOn,
    bool? sharing,
    String? Function()? sharedId,
    bool? screenOn,
    bool? screenSound,
    List<String>? declinedBy,
  }) => ActiveCall(
    roomId: roomId,
    call: call ?? this.call,
    phase: phase ?? this.phase,
    participants: participants ?? this.participants,
    micOn: micOn ?? this.micOn,
    cameraOn: cameraOn ?? this.cameraOn,
    sharing: sharing ?? this.sharing,
    sharedId: sharedId != null ? sharedId() : this.sharedId,
    screenOn: screenOn ?? this.screenOn,
    screenSound: screenSound ?? this.screenSound,
    declinedBy: declinedBy ?? this.declinedBy,
  );

  /// A participant's name by `address|device`.
  String nameOf(String identity) {
    final user = identity.split('|').first;
    return call.members.where((m) => m.user == user).firstOrNull?.name ?? user.split('@').first;
  }
}

/// The device that keeps the key: the one in the call with the smallest
/// `joined_at`.
CallMemberInfo? keyHolder(Iterable<CallMemberInfo> members) {
  final list = [...members]
    ..sort((a, b) {
      final t = a.joinedAt.compareTo(b.joinedAt);
      return t != 0 ? t : '${a.user}|${a.deviceId}'.compareTo('${b.user}|${b.deviceId}');
    });
  return list.firstOrNull;
}

String _id(CallMemberInfo m) => '${m.user}|${m.deviceId}';

/// How long to wait for the others to get the new key before encrypting with
/// it.
const keySwitchDelay = Duration(milliseconds: 600);

/// How often a device without the key asks the others for it, and after how many
/// requests the first device of those present makes a key itself.
const keyAskPeriod = Duration(seconds: 2);
const _keyAsks = 5;

/// Requests for the key: the only messages that go without encryption, there is
/// nothing in them.
const _keyTopic = 'key';

/// "This is the key I have": encrypted with it, so whoever cannot read it has another one. The
/// keeper then gives its key again.
const _checkTopic = 'key_check';
const keyCheckPeriod = Duration(seconds: 5);

/// After someone joins or leaves and after a change of the key the check does not wait for the
/// period.
const keyCheckSoon = Duration(milliseconds: 500);

/// The connection to the call server is lost for good (the server is being restarted): how long to
/// try to come back and the pause between attempts.
const comeBackLimit = Duration(minutes: 3);
const comeBackPause = Duration(seconds: 2);

/// How long to wait for someone in a direct chat or group before hanging up.
const aloneLimit = Duration(minutes: 5);

/// What the call should hear from me and play to me.
final _selfProvider = Provider<(bool, bool)>(
  (ref) => (ref.watch(micOpenProvider), ref.watch(selfAudioProvider.select((x) => x.deafened))),
);

/// Who has left and joined since the last change of the call key.
class _KeyChange {
  _KeyChange(this.callId);

  final String callId;
  final left = <String>{};
  final joined = <String>{};
  bool keeperGone = false;
}

/// One attempt to get into the call: the engine, the answer of the server and the microphone being
/// opened.
class _Attempt {
  _Attempt(this.engine, this.joined, this.prepared);

  final CallEngine engine;
  final Future<JoinedCall> joined;
  final Future<void> prepared;

  void cancel() => unawaited(prepared.then((_) => engine.disconnect()));
}

class ActiveCallController extends Notifier<ActiveCall?> {
  CallEngine? _engine;
  StreamSubscription<void>? _engineSub;
  StreamSubscription<EngineData>? _dataSub;
  StreamSubscription<DirectMessage>? _directSub;

  /// Never closed: a change of the account builds only the state anew, this
  /// object and those who listen to it stay.
  final _callData = StreamController<CallDataMessage>.broadcast();

  /// The previous call key: messages sent before the change are still arriving.
  Uint8List? _prevKey;
  Timer? _ping;
  Timer? _askKey;
  Timer? _checkKey;
  Timer? _checkSoon;
  Timer? _retryKey;
  Set<String> _present = const {};

  /// When the key was last given again because of a check, by device.
  final _givenAgain = <String, DateTime>{};

  /// Changes of participants are handled one by one: a device that joins while
  /// the key is being changed gets the new key.
  Future<void> _keyWork = Future.value();

  /// The last hang-up is still on its way to the server.
  Future<void>? _leaving;
  Timer? _alone;
  Uint8List? _key;
  int _keyIndex = 0;
  final _random = Random.secure();
  bool _ringing = false;

  /// The join that is going on.
  Object? _joining;

  /// When this device joined: coming back after a break does not change it.
  int _joinedAt = 0;

  /// Someone besides me has been in the call: ringing is no longer needed.
  bool _met = false;

  @override
  ActiveCall? build() {
    ref.watch(clientProvider);
    listenUpdates(ref, (u) => u.roomId == state?.roomId, _onUpdate);
    ref.listen(knownCallsProvider, (_, calls) => _yield(calls.values));
    // Devices and the volume were changed during a call: apply at once.
    ref.listen(settingsProvider, (_, _) {
      final devices = _callDevices();
      if (devices != _devices) {
        _devices = devices;
        unawaited(_engine?.setDevices(devices).catchError((Object _) {}));
      }
      _applyMaster();
      _applyDirect();
    });
    // An extension moves the voice around.
    ref.listen(voicePlaceProvider, (_, place) => unawaited(_applyPlace(place)));
    // One subscription to both: turning the sound off changes the microphone too.
    ref.listen(_selfProvider, (_, _) => unawaited(_applySelf()));
    ref.onDispose(_teardown);
    return null;
  }

  // --- streams past the server ---

  List<String> _stun = const [];

  /// What was answered in this call to the question about watching directly.
  bool? _directAnswer;

  RoomItem? get _room => switch (state) {
    final s? => _client?.room(roomId: s.roomId),
    null => null,
  };

  /// Whether to ask before watching this stream: a direct connection shows the IP address, and
  /// nobody has agreed to that yet.
  bool asksDirect(String identity) =>
      _directAnswer == null &&
      !directSmall(_room) &&
      !ref.read(settingsProvider.notifier).valueOf(directStreamsBigSetting) &&
      (state?.participants.any((p) => p.identity == identity && p.directWay) ?? false);

  /// The answer holds until the end of the call.
  void answerDirect(bool yes) {
    _directAnswer = yes;
    _applyDirect();
  }

  bool get _directAllowed =>
      ref.read(settingsProvider.notifier).valueOf(directSettingOf(_room)) || (_directAnswer ?? false);

  /// Whether this device may connect to others past the server, and how to learn its address;
  /// `null`: it may not.
  ({List<String> stun})? get directWay => state != null && _directAllowed ? (stun: _stun) : null;

  void _applyDirect() {
    if (state == null) return;
    _engine?.allowDirect(_directAllowed, stun: _stun, voices: _directAllowed && directVoicesOf(_room));
  }

  Future<void> _askStun() async {
    try {
      _stun = await _client?.stun() ?? const [];
    } catch (_) {
      // Without them only connections inside one network remain.
    }
    _applyDirect();
  }

  MicProcessing _mic = const MicProcessing();

  /// Holds the system microphone volume while the call is on.
  Microphone? _held;
  CallDevices? _devices;

  void _applyMaster() {
    final volume = ref.read(settingsProvider.notifier).valueOf(callVolumeSetting) / 100;
    unawaited(_engine?.setMasterVolume(volume).catchError((Object _) {}));
  }

  CallDevices _callDevices() {
    final s = ref.read(settingsProvider.notifier);
    return CallDevices(
      microphone: s.valueOf(microphoneSetting),
      speaker: s.valueOf(speakerSetting),
      camera: s.valueOf(cameraSetting),
    );
  }

  /// What the media library does to the microphone, at once in a call too; told by [micProcessingProvider].
  void setMicProcessing(MicProcessing mic) {
    if (mic == _mic) return;
    _mic = mic;
    unawaited(_engine?.setMicProcessing(mic).catchError((Object _) {}));
  }

  KokshaClient? get _client => ref.read(clientProvider);

  Uint8List _newKey() => Uint8List.fromList(List.generate(32, (_) => _random.nextInt(256)));

  /// Join the call of a room (or start it).
  Future<void> join(String roomId) async {
    if (state != null || _joining != null) return;
    final mine = _joining = Object();
    try {
      await _join(roomId);
    } finally {
      if (_joining == mine) _joining = null;
    }
  }

  Future<void> _join(String roomId) async {
    final c = _client;
    if (c == null) return;
    appLog.add('Call', 'joining');
    await _leaving;
    if (state != null) return;
    // What the last start of the app has left there: the server would keep its old time of joining.
    if (ref.read(knownCallsProvider)[roomId]?.members.any((m) => m.me) ?? false) {
      await c.leaveCall(roomId: roomId).catchError((Object _) {});
    }
    final clock = Stopwatch()..start();
    final attempt = _open(roomId);
    final JoinedCall joined;
    try {
      joined = await attempt.joined;
    } catch (_) {
      attempt.cancel();
      rethrow;
    }
    final answered = clock.elapsedMilliseconds;
    ref.read(silentCallsProvider.notifier).add(joined.call.callId);
    _joinedAt = joined.call.members.where((m) => m.me).firstOrNull?.joinedAt ?? 0;
    final alone = joined.call.members.length == 1;
    _key = alone ? _newKey() : null;
    _keyIndex = 0;
    state = ActiveCall(
      roomId: roomId,
      micOn: ref.read(selfAudioProvider).mic,
      call: joined.call,
      phase: alone ? CallPhase.connecting : CallPhase.waitingKey,
    );
    _met = !alone;
    _ping = Timer.periodic(const Duration(seconds: 30), (_) {
      if (state != null) unawaited(c.pingCall(roomId: roomId).catchError((Object _) {}));
    });
    final engine = attempt.engine;
    try {
      if (!await _connect(attempt, joined)) return;
    } catch (e) {
      // Hung up meanwhile: there may be a new call already.
      if (_engine != engine) return;
      appLog.error('Call', e);
      await leave();
      rethrow;
    }
    sound(AppSound.join);
    appLog.add(
      'Call',
      'connected in ${clock.elapsedMilliseconds} ms (server $answered ms), '
          'participants: ${joined.call.members.length}, key: ${_key == null ? 'waiting' : 'ready'}',
    );
    unawaited(_openMicrophone(engine, clock));
    _checkKey = Timer.periodic(keyCheckPeriod, (_) => _tellKey());
    _streamLog = Timer.periodic(_streamLogPeriod, (_) => unawaited(_logStream()));
    if (_key != null && state != null) state = state!.copyWith(phase: CallPhase.live);
    _requestKey();
    _checkAlone();
  }

  /// Asks the server to join and opens the microphone meanwhile. Without a microphone the call
  /// goes on in silence.
  _Attempt _open(String roomId) {
    // The card is asked early: the first watched stream already goes to it.
    unawaited(
      ref
          .read(cardDecodersProvider)(ref.read(settingsProvider.notifier).valueOf(cardDecodingSetting))
          .then((_) {}, onError: (Object e) => appLog.error('Decoders of the video card', e)),
    );
    final engine = ref.read(callEngineFactoryProvider)();
    final mic = ref.read(microphoneProvider);
    final self = ref.read(selfAudioProvider);
    final processing = _mic;
    final devices = _devices = _callDevices();
    final prepared = () async {
      if (mic.supported) await mic.prepare();
      await engine.prepare(mic: processing, micOn: self.mic, devices: devices);
    }().catchError((Object e) => appLog.error('Call (microphone)', e));
    return _Attempt(engine, _client!.joinCall(roomId: roomId), prepared);
  }

  /// Connects the engine and gives it everything the call has. `false`: the call ended meanwhile.
  Future<bool> _connect(_Attempt attempt, JoinedCall joined) async {
    final engine = _engine = attempt.engine;
    _engineSub = engine.changes.listen((_) => _onEngine());
    _dataSub = engine.data.listen(_onData);
    _directSub = engine.directMessages.listen(
      (m) => unawaited(sendCallData(m.topic, m.message, to: m.to).catchError((Object _) {})),
    );
    _applyDirect();
    if (_stun.isEmpty) unawaited(_askStun());
    if (ref.read(selfAudioProvider).deafened) await engine.setDeafened(true);
    await attempt.prepared;
    if (_engine != engine) return false;
    await engine.connect(url: joined.url, token: joined.token, key: _key, keyIndex: _keyIndex);
    if (_engine != engine) return false;
    _applyMuted();
    _applyMaster();
    if (ref.read(voicePlaceProvider) case final place?) unawaited(_applyPlace(place));
    // Volumes of people from previous calls.
    for (final MapEntry(:key, value: v) in ref.read(callVolumesProvider).entries) {
      final (user, screen) = CallVolumes.parse(key);
      unawaited(engine.setVolume(user, v, screen: screen).catchError((Object _) {}));
    }
    return true;
  }

  String _soundTaken = '';

  /// Which programs the sound of the own stream comes from, once after every change.
  String _soundState() {
    final now = bridge.screenSoundState();
    if (now == _soundTaken) return '';
    _soundTaken = now;
    return now.isEmpty ? '' : 'sound $now';
  }

  static const _streamLogPeriod = Duration(seconds: 10);
  int _streamLogs = 0;
  Timer? _streamLog;
  CallStats? _lastStats;

  /// What the streams really look like: the first question when the picture is bad.
  Future<void> _logStream() async {
    final people = state?.participants ?? const <EngineParticipant>[];
    if (!people.any((p) => p.local ? p.screenOn : p.watching)) {
      _lastStats = null;
      return;
    }
    final CallStats? now;
    try {
      now = await _engine?.stats();
    } catch (_) {
      return;
    }
    final last = _lastStats;
    _lastStats = now;
    if (now == null || last == null) return;
    final s = now.since(last, _streamLogPeriod.inMilliseconds / 1000);
    if (isWindows && _streamLogs++ % 6 == 0) appLog.add('App', memoryState());
    final link = '${s.path}, ping ${s.ping} ms, loss ${s.loss?.toStringAsFixed(1)} %';
    if (s.videoOut case final v?) {
      final card = [
        if (isWindows) bridge.screenCaptureState(),
        if (isWindows) bridge.videoEncoderState(codec: v.codec),
        if (isWindows) _soundState(),
      ].where((t) => t.isNotEmpty).map((t) => '; $t').join();
      appLog.add('Stream', 'sending $v, ${s.sendKbps} kbit/s of ${s.room ?? '?'} ($link)$card');
    }
    if (s.videoIn case final v?) {
      final sound = [
        for (final MapEntry(:key, :value) in s.sound.entries)
          if (value >= 1) '$key ${value.round()}',
      ].join(', ');
      final card = isWindows ? bridge.videoDecoderState() : '';
      appLog.add(
        'Stream',
        'receiving $v, ${s.receiveKbps} kbit/s ($link)${card.isEmpty ? '' : '; $card'}'
            '${sound.isEmpty ? '' : '; sound: $sound'}',
      );
    }
  }

  bool _comingBack = false;

  /// The connection is lost and LiveKit has given up: the call server or the whole machine is being
  /// restarted. The call stays on the screen; as soon as the server answers, everything returns as
  /// it was: the key, the microphone, the camera, the own stream and the watched ones.
  Future<void> _comeBack() async {
    final before = state;
    if (before == null || _comingBack) return;
    _comingBack = true;
    appLog.add('Call', 'the connection is lost, coming back');
    final clock = Stopwatch()..start();
    bool over() => state?.call.callId != before.call.callId;
    final shared = _shared;
    final watched = {...?_engine?.watched};
    try {
      state = before.copyWith(phase: CallPhase.connecting, participants: const []);
      while (!over()) {
        await _dropEngine();
        if (clock.elapsed > comeBackLimit) return await leave();
        if (await _movedAway(before.roomId)) return over() ? null : await leave();
        final attempt = _open(before.roomId);
        try {
          final joined = await attempt.joined;
          if (over()) {
            // Hung up while the server was answering.
            attempt.cancel();
            if (state == null) await _client?.leaveCall(roomId: before.roomId);
            return;
          }
          for (final MapEntry(key: identity, value: mode) in watched.entries) {
            await attempt.engine.watchScreen(identity, mode);
          }
          state = state!.copyWith(call: joined.call);
          if (await _connect(attempt, joined)) break;
          return;
        } catch (e) {
          appLog.error('Call (coming back)', e);
          if (_engine != attempt.engine) attempt.cancel();
          // The room or the right to be in it is gone.
          if (e is CoreError && const {ErrorCode.notFound, ErrorCode.forbidden}.contains(e.apiCode)) {
            return over() ? null : await leave();
          }
          await Future<void>.delayed(comeBackPause);
        }
      }
      if (over()) return;
      appLog.add('Call', 'back in ${clock.elapsedMilliseconds} ms');
      state = state!.copyWith(phase: _key == null ? CallPhase.waitingKey : CallPhase.live);
      // Lost again already: the next attempt restores the rest.
    } finally {
      _comingBack = false;
    }
    final engine = _engine;
    if (engine == null) return;
    _onEngine();
    unawaited(_openMicrophone(engine, clock));
    _tellKeySoon();
    _checkAlone();
    try {
      if (before.cameraOn) await setCamera(true);
      // A phone would have to ask about the screen again.
      if (before.sharing && shared != null && !isAndroid && _engine == engine) {
        await startScreenShare(shared, mode: _sharedMode);
        final video = _sharedMode != ScreenMode.sound && !before.screenOn;
        final sound = _sharedMode != ScreenMode.video && !before.screenSound;
        if (video || sound) await setScreenPart(video: video ? false : null, sound: sound ? false : null);
      }
    } catch (_) {
      // Already in the log: the window may be closed by now.
    }
  }

  bool _fast = false;

  /// Replaced in tests: there is no core there.
  @visibleForTesting
  static bool Function(bool on) inCall = (on) => setInCall(enabled: on);

  /// While in a call Windows must not slow the app down when its window is not in front: the
  /// streams it watches would lose speed and size until watched anew.
  void _fullSpeed(bool on) {
    if (!isWindows || on == _fast) return;
    _fast = on;
    if (!inCall(on)) appLog.add('Call', 'the system keeps slowing the app down in the background');
  }

  Future<void> _dropEngine() async {
    final e = _engine;
    _engine = null;
    _present = const {};
    await _engineSub?.cancel();
    await _dataSub?.cancel();
    await _directSub?.cancel();
    _engineSub = null;
    _dataSub = null;
    _directSub = null;
    await e?.disconnect();
  }

  /// The others are already heard; the own microphone joins them.
  Future<void> _openMicrophone(CallEngine engine, Stopwatch clock) async {
    _fullSpeed(true);
    final mic = ref.read(microphoneProvider);
    // Turned off while connecting: it opens when it is turned on.
    if (state?.micOn == true && !mutedByAdmin) {
      try {
        await engine.openMicrophone();
        appLog.add('Call', 'microphone in ${clock.elapsedMilliseconds} ms');
      } catch (e) {
        // No microphone or no access to it: stay in the call without it.
        appLog.error('Call (microphone)', e);
        if (_engine == engine) state = state?.copyWith(micOn: false);
        return;
      }
    }
    if (_engine != engine) return;
    // Threshold and gain; if they cannot be attached, the sound goes as is.
    if (mic.supported) {
      // Windows and headset programs like to move the microphone volume.
      mic.holdVolume(true);
      _held = mic;
      try {
        if (!await mic.attach()) appLog.add('Call', 'the voice goes as the microphone gives it');
      } catch (e) {
        appLog.error('Call (the voice)', e);
      }
      if (_engine != engine) return;
    }
    // Switched while connecting.
    await _applySelf();
  }

  /// Data from other participants (drawings and so on).
  Stream<CallDataMessage> get callData => _callData.stream;

  /// Send to all participants encrypted with the call key. Nothing is sent
  /// while there is no key.
  Future<void> sendCallData(String topic, Map<String, Object?> json, {bool fast = false, String? to}) async {
    final key = _key;
    final e = _engine;
    if (key == null || e == null) return;
    final sealed = ref.read(callCipherProvider).seal(key, Uint8List.fromList(utf8.encode(jsonEncode(json))));
    await e.sendData(topic, sealed, fast: fast, to: to);
  }

  void _onData(EngineData d) {
    if (d.topic == _keyTopic) {
      _answerKey(d.identity);
      return;
    }
    if (d.topic == _checkTopic) {
      _compareKey(d);
      return;
    }
    final cipher = ref.read(callCipherProvider);
    for (final key in [_key, _prevKey]) {
      if (key == null) continue;
      try {
        final json = jsonDecode(utf8.decode(cipher.open(key, d.data)));
        if (json is Map<String, Object?>) {
          if (d.topic == directTopic || d.topic == directVoiceTopic) {
            _engine?.directMessage(d.identity, d.topic, json);
            return;
          }
          _callData.add(CallDataMessage(identity: d.identity, topic: d.topic, json: json));
        }
        return;
      } catch (_) {
        // Not this key: try the previous one.
      }
    }
  }

  /// Usually the keeper sends the key by itself. It does not when it has not
  /// noticed that this device joined: the app was restarted or lost the network,
  /// and the server still counted it as being in the call.
  void _requestKey() {
    if (state == null || _key != null) return;
    var asked = 0;
    void ask() {
      final call = state?.call;
      if (call == null || _key != null) return _askKey?.cancel();
      if (asked++ >= _keyAsks && (_firstPresent()?.me ?? false)) {
        appLog.add('Call', 'nobody has the key, making a new one');
        _distributeLater(call, call, keeperGone: true);
      } else {
        unawaited(_engine?.sendData(_keyTopic, Uint8List(1)).catchError((Object _) {}));
      }
    }

    _askKey = Timer.periodic(keyAskPeriod, (_) => ask());
    ask();
  }

  /// The keeper of those who are really connected ([except] aside): the server
  /// notices the gone ones late.
  CallMemberInfo? _firstPresent({String? except}) {
    final call = state?.call;
    if (call == null) return null;
    final present = {for (final p in _engine?.participants ?? const <EngineParticipant>[]) p.identity};
    return keyHolder(call.members.where((m) => _id(m) != except && (m.me || present.contains(_id(m)))));
  }

  /// Someone in the call has no key or another one. The core gives it only to devices of the
  /// call, over an encrypted channel. In turn with the changes of the key, so that an older one
  /// never comes after a newer one.
  void _answerKey(String identity) => unawaited(
    _keyWork = _keyWork.then((_) async {
      final s = state;
      final key = _key;
      if (s == null || key == null || !(_firstPresent(except: identity)?.me ?? false)) return;
      try {
        await _client?.sendCallKey(roomId: s.roomId, callId: s.call.callId, key: key, index: _keyIndex, to: [identity]);
      } catch (_) {
        // They will ask again.
      }
    }),
  );

  void _tellKeySoon() {
    _checkSoon?.cancel();
    if (_engine != null) _checkSoon = Timer(keyCheckSoon, _tellKey);
  }

  /// A key given out can be lost on the way: everyone tells which one they have.
  void _tellKey() {
    if ((state?.participants.length ?? 0) < 2) return;
    unawaited(sendCallData(_checkTopic, {'index': _keyIndex}).catchError((Object _) {}));
  }

  Future<void> _compareKey(EngineData d) async {
    // While the key is being changed, others already have the new one.
    await _keyWork;
    final key = _key;
    if (key == null) return;
    try {
      final json = jsonDecode(utf8.decode(ref.read(callCipherProvider).open(key, d.data)));
      if (json is Map && json['index'] == _keyIndex) return;
    } catch (_) {
      // Another key.
    }
    final now = DateTime.now();
    final last = _givenAgain[d.identity];
    if (last != null && now.difference(last) < keyCheckSoon) return;
    if (!(_firstPresent(except: d.identity)?.me ?? false)) return;
    _givenAgain[d.identity] = now;
    appLog.add('Call', 'a participant has another key, giving it again');
    _answerKey(d.identity);
  }

  void _useKey(Uint8List key, int index) {
    if (_key != null && !_sameKey(_key!, key)) _prevKey = _key;
    _key = key;
    _keyIndex = index;
    _tellKeySoon();
  }

  static bool _sameKey(Uint8List a, Uint8List b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  /// Volume of a person or of their stream: in this call and later ones.
  Future<void> setVolume(String user, double volume, {bool screen = false}) async {
    ref.read(callVolumesProvider.notifier).set(user, volume, screen: screen);
    await _engine?.setVolume(user, volume, screen: screen);
  }

  /// Watch a participant's screen, only listen, or stop.
  Future<void> watchScreen(String identity, ScreenWatch mode) async {
    final p = state?.participants.where((p) => p.identity == identity).firstOrNull;
    final before = (_engine?.watched[identity] ?? ScreenWatch.off) != ScreenWatch.off, now = mode != ScreenWatch.off;
    await _engine?.watchScreen(identity, mode);
    _onEngine();
    // Switching between the picture and the sound only is not news.
    if (p == null || p.local || before == now) return;
    sound(now ? AppSound.viewerJoin : AppSound.viewerLeave);
    unawaited(
      sendCallData(watchTopic, {
        'of': identity,
        'on': now,
      }).catchError((Object e) => appLog.error('Stream, telling who watches', e)),
    );
  }

  /// Do not answer.
  Future<void> decline(CallInfo call) async {
    ref.read(silentCallsProvider.notifier).add(call.callId);
    await _client?.declineCall(roomId: call.roomId, callId: call.callId);
  }

  /// An account is in one call at a time: the device that joined last stays, the others leave.
  bool _yield(Iterable<CallInfo> calls) {
    final me = _client?.me();
    if (state == null || !calls.any((c) => c.members.any((m) => m.user == me && !m.me && m.joinedAt > _joinedAt))) {
      return false;
    }
    appLog.add('Call', 'joined from another device');
    unawaited(leave());
    return true;
  }

  /// While there was no connection the account may have joined from another device.
  Future<bool> _movedAway(String roomId) async {
    try {
      final now = await _client?.call(roomId: roomId);
      return now != null && _yield([now]);
    } catch (_) {
      return false;
    }
  }

  /// Hang up.
  Future<void> leave() async {
    final s = state;
    if (s == null) return;
    state = null;
    // Hung up while connecting: the next join does not wait for that one.
    _joining = null;
    appLog.add('Call', 'left');
    final c = _client;
    sound(AppSound.leave);
    final done = Completer<void>();
    _leaving = done.future;
    try {
      await _teardown();
      await c?.leaveCall(roomId: s.roomId);
    } catch (_) {
      // The server removes the device by itself once pings stop.
    } finally {
      _leaving = null;
      done.complete();
    }
  }

  /// Own microphone and sound in the call media.
  /// One at a time: the last call sees what the previous ones have done.
  Future<void> _applySelf() => _selfWork = _selfWork.then((_) => _applySelfNow());
  Future<void> _selfWork = Future.value();

  Future<void> _applySelfNow() async {
    final e = _engine;
    if (e == null || state == null) return;
    bool gone() => _engine != e;
    try {
      await e.setDeafened(ref.read(selfAudioProvider).deafened);
      if (gone()) return;
      // While I listen to myself in the microphone test, the call does not hear
      // me. When a voice channel admin has muted me, I stay silent until they
      // unmute.
      final on = ref.read(micOpenProvider) && !mutedByAdmin;
      if (state?.micOn != on) await e.setMicrophone(on);
      if (!gone()) state = state?.copyWith(micOn: on);
    } catch (_) {
      // No microphone or no access to it: stay in the call without it.
      if (!gone()) state = state?.copyWith(micOn: false);
    }
  }

  Future<void> _applyPlace(VoicePlace? place) async {
    try {
      await _engine?.setVoicePlace(place);
    } catch (e) {
      appLog.error('Call (the place of the voice)', e);
    }
  }

  /// A voice channel admin has muted me.
  bool get mutedByAdmin => state?.call.members.any((m) => m.me && m.muted) ?? false;

  /// Five emoji: the same for everyone in the call means nobody is
  /// eavesdropping.
  List<String>? get code => _key == null ? null : ref.read(callCipherProvider).code(_key!);

  void sound(AppSound sound) {
    if (ref.read(settingsProvider.notifier).valueOf(callSoundsSetting)) ref.read(soundPlayerProvider).play(sound);
  }

  /// Turn the camera on (with the device and quality from settings) or off.
  Future<void> setCamera(bool on) async {
    if (state == null) return;
    final s = ref.read(settingsProvider.notifier);
    await _engine?.setCamera(
      on,
      device: s.valueOf(cameraSetting),
      quality: s.valueOf(cameraQualitySetting),
      mirror: s.valueOf(cameraMirrorSetting),
    );
    state = state?.copyWith(cameraOn: on);
  }

  CallEngine? get engine => _engine;

  /// Screens and windows to share.
  Future<List<ScreenSource>> screenSources() async => await _engine?.screenSources() ?? const [];

  Future<Set<ScreenCodec>> screenCodecs() async => await _engine?.screenCodecs() ?? ScreenCodec.values.toSet();

  /// The codecs of a stream: for the viewers who get it directly and for the call server. Trying the
  /// encoders connects them to the library of calls, so this goes before the stream also when the
  /// codec was chosen by hand.
  Future<(ScreenCodec direct, ScreenCodec server)> _screenCodecs(CallEngine engine, ScreenCodec chosen) async {
    var card = const <String>[];
    try {
      card = await ref.read(cardEncodersProvider)();
    } catch (e) {
      appLog.error('Encoders of the video card', e);
    }
    if (chosen != ScreenCodec.auto && chosen.sealed) return (chosen, chosen);
    final codecs = (await engine.screenCodecs()).where((c) => c.sealed).toSet();
    final best = card.contains('H264') && codecs.contains(ScreenCodec.h264)
        ? ScreenCodec.h264
        : codecs.contains(ScreenCodec.vp9)
        ? ScreenCodec.vp9
        : codecs.first;
    return (chosen == ScreenCodec.auto ? best : chosen, best);
  }

  /// Share a screen or window the way it was chosen last time (the picker
  /// writes the choice to settings). While sharing it changes the stream: those
  /// who watch it stay.
  Future<void> startScreenShare(ScreenSource source, {ScreenMode? mode}) async {
    final e = _engine;
    if (e == null || state == null) return;
    final s = ref.read(settingsProvider.notifier);
    final phone = isAndroid
        ? ((await e.screenCodecs()).contains(ScreenCodec.h264) ? ScreenCodec.h264 : ScreenCodec.vp8)
        : null;
    // Phones have a chip for H.264, the others would heat the processor.
    final (codec, serverCodec) = phone != null ? (phone, phone) : await _screenCodecs(e, s.valueOf(screenCodecSetting));
    final options = ScreenShareOptions(
      // Only Windows can capture system sound.
      mode: isWindows ? mode ?? s.valueOf(screenModeSetting) : ScreenMode.video,
      quality: isAndroid ? ScreenQuality.sharp : s.valueOf(screenQualitySetting),
      codec: codec,
      serverCodec: serverCodec,
      direct: s.valueOf(directSettingOf(_room)),
    );
    final what =
        '${source.window ? 'window' : 'screen'}, ${options.mode.name}, ${options.quality.name}, ${options.codec.name}, '
        '${options.direct ? 'directly, ' : ''}${options.serverCodec.name} through the server';
    try {
      if (source.minimized) await e.openWindow(source);
      await e.startScreenShare(source, options);
      appLog.add('Stream', '${_shared == null ? 'started' : 'changed'}: $what');
    } catch (err) {
      appLog.error('Stream ($what)', err);
      rethrow;
    }
    _shared = source;
    _sharedMode = options.mode;
    state = state?.copyWith(
      sharing: true,
      sharedId: () => source.id,
      screenOn: options.mode != ScreenMode.sound,
      screenSound: options.mode != ScreenMode.video,
    );
  }

  /// Pause or resume the picture or the sound of the own stream.
  Future<void> setScreenPart({bool? video, bool? sound}) async {
    await _engine?.setScreenPart(video: video, sound: sound);
    state = state?.copyWith(screenOn: video, screenSound: sound);
  }

  /// How much (kbit/s) the own stream may take of the channel of the call server when it wants
  /// [kbps]; `null`: as much as it wants.
  Future<int?> askChannel(int kbps) async => switch (state) {
    final s? => _client?.callStream(roomId: s.roomId, kbps: kbps),
    null => null,
  };

  Future<void> stopScreenShare() async {
    await _engine?.stopScreenShare();
    appLog.add('Stream', 'stopped');
    _shared = null;
    state = state?.copyWith(sharing: false, sharedId: () => null, screenOn: false, screenSound: false);
  }

  ScreenSource? _shared;
  ScreenMode _sharedMode = ScreenMode.both;

  /// What my current stream sends.
  ScreenMode get sharedMode => _sharedMode;

  /// See [CallEngine.setScreenCursor].
  Future<void> setScreenCursor(bool shown) async => _engine?.setScreenCursor(shown);

  /// See [CallEngine.setScreenControlled].
  Future<void> setScreenControlled(ScreenTuning? tuning) async => _engine?.setScreenControlled(tuning);

  /// What I am sharing now (for remote control).
  ScreenSource? get sharedSource => state?.screenOn == true ? _shared : null;

  Future<void> _teardown() async {
    // First of all: what is still going on sees that the call is over.
    final e = _engine;
    _engine = null;
    _key = null;
    _setRinging(false);
    _held?.holdVolume(false);
    _held = null;
    _fullSpeed(false);
    _ping?.cancel();
    _alone?.cancel();
    _askKey?.cancel();
    _checkKey?.cancel();
    _streamLog?.cancel();
    _ping = _alone = _askKey = _checkKey = _streamLog = null;
    _lastStats = null;
    _checkSoon?.cancel();
    _retryKey?.cancel();
    _checkSoon = _retryKey = null;
    _givenAgain.clear();
    _prevKey = null;
    _directAnswer = null;
    _engine = e;
    await _dropEngine();
  }

  void _onEngine() {
    final e = _engine;
    if (e == null || state == null) return;
    if (_comingBack && !e.disconnected) return;
    if (e.disconnected) {
      unawaited(e.lost ? _comeBack() : leave());
      return;
    }
    final people = e.participants;
    final present = {for (final p in people) p.identity};
    if (present.length != _present.length || !present.containsAll(_present)) {
      _present = present;
      _tellKeySoon();
    }
    final me = people.where((p) => p.local).firstOrNull;
    // The stream could have been stopped from outside (window closed, system
    // button): ask the engine for the truth.
    state = state!.copyWith(
      participants: people,
      sharing: me == null ? null : e.sharingScreen,
      screenOn: me?.screenOn,
      screenSound: me?.screenSound,
    );
  }

  void _onUpdate(ClientUpdate u) {
    final s = state;
    if (s == null) return;
    switch (u.kind) {
      case UpdateKind.call:
        final call = u.call;
        if (call == null || call.callId != s.call.callId || !call.members.any((m) => m.me)) {
          unawaited(_checkRemoved(s));
          return;
        }
        final old = s.call;
        state = s.copyWith(call: call);
        _membersChanged(old, call);
        _distributeLater(old, call);
        _checkAlone();
      case UpdateKind.callKey:
        final k = u.callKey;
        if (k == null || k.callId != s.call.callId) return;
        _useKey(k.key, k.index);
        unawaited(_engine?.setKey(k.key, k.index));
        state = s.copyWith(phase: CallPhase.live);
      case UpdateKind.callDeclined:
        if (u.callId != s.call.callId) return;
        state = s.copyWith(declinedBy: [...s.declinedBy, ...u.users]);
        final room = _client?.room(roomId: s.roomId);
        if (room?.kind == RoomKind.dm && s.call.members.length == 1) unawaited(leave());
      default:
    }
  }

  /// Joining and leaving can be heard, except for those muted by an admin.
  void _membersChanged(CallInfo old, CallInfo now) {
    Set<String> others(CallInfo c) => {
      for (final m in c.members)
        if (!m.me) m.user,
    };
    final before = others(old), after = others(now);
    if (after.difference(before).isNotEmpty) {
      sound(AppSound.join);
    } else if (before.difference(after).isNotEmpty) {
      sound(AppSound.leave);
    }
    _applyMuted();
    unawaited(_applySelf());
  }

  void _applyMuted() {
    final muted = {
      for (final m in state?.call.members ?? const <CallMemberInfo>[])
        if (m.muted && !m.me) m.user,
    };
    unawaited(_engine?.setSilenced(muted).catchError((Object _) {}));
  }

  /// The call ended or the server removed this device. Or it is late news of the
  /// hang-up before this call: the server knows. A device that was silent for long (sleep, a break
  /// in the network) is removed too: if the call goes on, it comes back by itself.
  Future<void> _checkRemoved(ActiveCall s) async {
    if (_comingBack) return;
    try {
      final now = await _client?.call(roomId: s.roomId);
      if (now != null && now.callId == s.call.callId) {
        if (now.members.any((m) => m.me)) return;
        if (_yield([now])) return;
        if (state?.call.callId != now.callId || _engine?.disconnected != false) return;
        final again = await _client?.joinCall(roomId: s.roomId);
        if (again != null && again.call.callId == state?.call.callId) {
          appLog.add('Call', 'the server had lost this device, back in the call');
          state = state!.copyWith(call: again.call);
          return;
        }
      }
    } catch (_) {
      // No answer: trust the news.
    }
    if (state?.call.callId == s.call.callId) await leave();
  }

  /// [keeperGone]: nobody answers, see [_requestKey].
  void _distributeLater(CallInfo old, CallInfo now, {bool keeperGone = false}) {
    final before = old.members.map(_id).toSet();
    final after = now.members.map(_id).toSet();
    _changeKey(now.callId, left: before.difference(after), joined: after.difference(before), keeperGone: keeperGone);
  }

  /// One change of the key is enough for everyone who has left or joined while it waited for its
  /// turn: with a change for each, the key would go on changing long after they are done.
  void _changeKey(String callId, {required Set<String> left, Set<String> joined = const {}, bool keeperGone = false}) {
    var change = _waitingChange;
    if (change == null || change.callId != callId) {
      final mine = change = _waitingChange = _KeyChange(callId);
      _keyWork = _keyWork.then((_) {
        if (_waitingChange == mine) _waitingChange = null;
        return _distributeKey(mine);
      });
    }
    change
      ..left.addAll(left)
      ..joined.addAll(joined)
      ..keeperGone |= keeperGone;
  }

  _KeyChange? _waitingChange;

  /// The keeper hands out the key: the current one to new devices, a new one to
  /// everyone after someone leaves.
  Future<void> _distributeKey(_KeyChange change) async {
    if (!ref.mounted) return;
    final c = _client;
    final now = state?.call;
    bool gone() => !ref.mounted || state?.call.callId != change.callId;
    if (c == null || now == null || gone()) return;
    final holder = change.keeperGone ? _firstPresent() : keyHolder(now.members);
    if (holder == null || !holder.me) return;
    final joined = now.members.map(_id).where(change.joined.contains).toList();
    try {
      if (_key == null || change.left.isNotEmpty) {
        // Someone left (or there is no key yet): a new key for everyone who
        // stays.
        final key = _newKey();
        final index = _key == null ? 0 : (_keyIndex + 1) % 16;
        await c.sendCallKey(roomId: now.roomId, callId: now.callId, key: key, index: index, to: const []);
        await Future<void>.delayed(keySwitchDelay);
        if (gone()) return;
        _useKey(key, index);
        await _engine?.setKey(key, index);
        if (state != null) state = state!.copyWith(phase: CallPhase.live);
      } else if (joined.isNotEmpty) {
        await c.sendCallKey(roomId: now.roomId, callId: now.callId, key: _key!, index: _keyIndex, to: joined);
      }
    } catch (_) {
      // Whoever joined asks by themselves. The one who left must not hear the rest: again soon.
      if (change.left.isEmpty || !ref.mounted) return;
      _retryKey?.cancel();
      _retryKey = Timer(
        keyCheckPeriod,
        () => _changeKey(change.callId, left: change.left, keeperGone: change.keeperGone),
      );
    }
  }

  /// Direct chats and groups: ringing while alone (if I called and nobody has
  /// answered yet), hanging up after a long wait alone. Voice channels of
  /// servers wait forever.
  void _checkAlone() {
    final s = state;
    _alone?.cancel();
    _alone = null;
    if (s != null && s.call.members.map((m) => m.user).toSet().length > 1) _met = true;
    final kind = s == null ? null : _client?.room(roomId: s.roomId)?.kind;
    final alone = s != null && s.call.members.length == 1 && (kind == RoomKind.dm || kind == RoomKind.group);
    _setRinging(alone && !_met && s.call.startedBy == _client?.me());
    if (!alone) return;
    _alone = Timer(aloneLimit, () => unawaited(leave()));
  }

  /// The player is remembered when turned on: ringing also has to be stopped
  /// while the controller is being destroyed, when providers cannot be read.
  SoundPlayer? _tone;

  void _setRinging(bool on) {
    if (on == _ringing) return;
    _ringing = on;
    if (on) _tone = ref.read(soundPlayerProvider);
    _tone?.loop(AppSound.ringback, on);
  }
}

final activeCallProvider = NotifierProvider<ActiveCallController, ActiveCall?>(ActiveCallController.new);

/// Keeps what the media library does to the microphone right; lives as long as the app runs. The
/// network needs the untouched sound; while it cannot work, noise is left to WebRTC.
final micProcessingProvider = Provider<void>((ref) {
  final effects = ref.watch(currentMicEffectsProvider);
  final supported = ref.watch(microphoneProvider).supported;
  final network = supported && (effects.voice?.noise ?? 0) > 0;
  final fails =
      network &&
      ref.watch(activeCallProvider.select((c) => c != null)) &&
      ref.watch(voiceStateProvider.select((s) => (s.value ?? VoiceState.fine) != VoiceState.fine));
  final processing = MicProcessing(
    noiseSuppression: supported && effects.usualNoise || fails,
    echoCancellation: readSetting(ref, echoCancellationSetting),
  );
  ref.read(activeCallProvider.notifier).setMicProcessing(processing);
});
