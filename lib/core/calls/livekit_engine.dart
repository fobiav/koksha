// [CallEngine] on LiveKit: sound and video with end-to-end frame encryption (a
// shared call key, handed out by the core over Olm).

import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/foundation.dart' show listEquals, setEquals;
import 'package:flutter_webrtc/flutter_webrtc.dart' as rtc;
import 'package:livekit_client/livekit_client.dart' as lk;
import 'package:material_ui/material_ui.dart';

import '../log.dart';
import '../platform.dart';
import '../rust/bridge/api/app.dart' show defaultSpeaker;
import '../rust/bridge/api/input.dart' as bridge;
import '../rust/bridge/api/voices.dart' as voices;
import '../settings/setting.dart' show MediaKind;
import '../windows/window_seen.dart';
import 'call_engine.dart';
import 'call_stats.dart';
import 'card_screen.dart';
import 'direct/direct_streams.dart';
import 'direct/rtc_peer.dart';
import 'own_screen.dart';
import 'phone_call.dart';
import 'phone_camera.dart';
import 'soft_start.dart';
import 'source_size.dart';
import 'stereo_voice.dart';
import 'stream_sound.dart';
import 'voice_place.dart';

/// WebRTC reads its options once, so this goes before everything else: a frame
/// of a stream is shown as soon as it is decoded, and the connection takes one
/// round trip less. On the desktop the core sets them (`rust/src/trials.rs`).
Future<void> _start() => _started ??= isDesktop
    ? Future.sync(() {
        if (!voices.echoTune()) appLog.add('Calls', 'echo canceller: with usual options');
      })
    : lk.LiveKitClient.initialize();
Future<void>? _started;

/// Microphones, speakers and cameras the system sees.
Future<List<MediaDeviceInfo>> systemMediaDevices() async {
  await _start();
  return _named(await lk.Hardware.instance.enumerateDevices());
}

/// The same now and after every change.
Stream<List<MediaDeviceInfo>> watchMediaDevices() async* {
  await _start();
  final changes = lk.Hardware.instance.onDeviceChange.stream;
  yield _named(await lk.Hardware.instance.enumerateDevices());
  yield* changes.map(_named);
}

List<MediaDeviceInfo> _named(List<lk.MediaDevice> all) => [
  for (final d in all)
    if (_kinds[d.kind] case final kind? when d.deviceId.isNotEmpty)
      MediaDeviceInfo(id: d.deviceId, name: d.label, kind: kind),
];

const _kinds = {'audioinput': MediaKind.microphone, 'audiooutput': MediaKind.speaker, 'videoinput': MediaKind.camera};

const _cameraParams = {
  CameraQuality.p480: lk.VideoParameters(
    dimensions: lk.VideoDimensions(854, 480),
    encoding: lk.VideoEncoding(maxBitrate: 800000, maxFramerate: 30),
  ),
  CameraQuality.p720: lk.VideoParametersPresets.h720_169,
  CameraQuality.p1080: lk.VideoParametersPresets.h1080_169,
};

class LiveKitCameraPreview implements CameraPreview {
  lk.LocalVideoTrack? _track;
  bool _front = true;
  Future<void> _work = Future.value();

  /// The next one waits for the previous one, also for a failed one.
  Future<void> _inTurn(Future<void> Function() work) => _work = _work.catchError((Object _) {}).then((_) => work());

  @override
  Future<void> start(String device) => _inTurn(() async {
    await _start();
    await _close();
    _track = await lk.LocalVideoTrack.createCameraTrack(
      lk.CameraCaptureOptions(deviceId: device.isEmpty ? null : device, params: lk.VideoParametersPresets.h720_169),
    );
    await _track!.start();
    await _phone('state');
  });

  @override
  Future<void> flip() => _inTurn(() => _phone('flip'));

  Future<void> _phone(String method) async {
    final id = trackId;
    if (!isAndroid || id == null) return;
    _front = (await PhoneCamera.ask(method, id))?.front ?? _front;
  }

  @override
  Widget? view({required bool mirror, bool cover = false}) => switch (_track) {
    null => null,
    final t => lk.VideoTrackRenderer(
      t,
      fit: cover ? lk.VideoViewFit.cover : lk.VideoViewFit.contain,
      mirrorMode: mirror && _front ? lk.VideoViewMirrorMode.mirror : lk.VideoViewMirrorMode.off,
    ),
  };

  @override
  String? get trackId => _track?.mediaStreamTrack.id;

  @override
  Future<void> stop() => _inTurn(_close);

  Future<void> _close() async {
    final t = _track;
    _track = null;
    await t?.stop();
  }
}

class LiveKitEngine implements CallEngine {
  lk.Room? _room;
  lk.EventsListener<lk.RoomEvent>? _listener;
  lk.BaseKeyProvider? _keys;
  final _changes = StreamController<void>.broadcast();
  bool _disconnected = false;

  /// (person, stream sound) → volume.
  final _volumes = <(String, bool), double>{};
  final _data = StreamController<EngineData>.broadcast();

  @override
  Stream<EngineData> get data => _data.stream;

  @override
  Future<void> sendData(String topic, Uint8List data, {bool fast = false, String? to}) async {
    // What makes and ends the direct way itself goes by the server.
    final way = topic == directTopic || topic == directVoiceTopic;
    if (to != null && !way && _direct.sendData(to, topic, data, fast: fast)) return;
    await _room?.localParticipant?.publishData(
      data,
      reliable: !fast,
      topic: topic,
      destinationIdentities: to == null ? null : [to],
    );
  }

  final _watching = <String, ScreenWatch>{};

  /// Whoever comes back after a break in the connection is watched as before; after a longer
  /// absence it is another stream.
  static const _remember = Duration(minutes: 2);
  final _goneSince = <String, DateTime>{};

  @override
  Stream<void> get changes => _changes.stream;

  @override
  bool get disconnected => _disconnected;

  bool _lost = false;

  @override
  bool get lost => _lost;

  /// The server does not want this device in the call; everything else is a broken connection.
  static const _letGo = {
    lk.DisconnectReason.clientInitiated,
    lk.DisconnectReason.duplicateIdentity,
    lk.DisconnectReason.participantRemoved,
    lk.DisconnectReason.roomDeleted,
  };

  void _changed() {
    if (_closed) return;
    _syncDirect();
    if (!_changes.isClosed) _changes.add(null);
  }

  static lk.AudioCaptureOptions _micOptions(MicProcessing m) => lk.AudioCaptureOptions(
    noiseSuppression: m.noiseSuppression,
    echoCancellation: m.echoCancellation,
    autoGainControl: false,
    highPassFilter: false,
  );

  /// What [prepare] has made for [connect].
  lk.AudioCaptureOptions _micCapture = const lk.AudioCaptureOptions();
  CallDevices _chosen = const CallDevices();
  lk.LocalAudioTrack? _microphone;
  bool _closed = false;

  /// Hung up: whoever waits for the connection stops waiting.
  final _hungUp = Completer<void>();

  /// An own track is being added to the call. Taking the connection apart at this moment breaks
  /// the media library, so leaving waits for it, but not for long.
  Future<void>? _publishing;
  static const _publishingWait = Duration(seconds: 1);

  Future<void> _publish(Future<void> work) => _publishing = work;

  @override
  Future<void> prepare({
    MicProcessing mic = const MicProcessing(),
    bool micOn = true,
    CallDevices devices = const CallDevices(),
  }) async {
    await _start();
    _micCapture = _micOptions(mic);
    _speaker = devices.speaker;
    if (devices != const CallDevices()) {
      // A disconnected device is skipped, the default one is used.
      final list = await lk.Hardware.instance.enumerateDevices();
      lk.MediaDevice? find(String id) => id.isEmpty ? null : list.where((d) => d.deviceId == id).firstOrNull;
      final microphone = find(devices.microphone), speaker = find(devices.speaker);
      _chosen = CallDevices(
        microphone: microphone?.deviceId ?? '',
        speaker: speaker?.deviceId ?? '',
        camera: find(devices.camera)?.deviceId ?? '',
      );
      _micCapture = _micCapture.copyWith(deviceId: microphone?.deviceId);
      if (isDesktop) {
        if (microphone != null) await lk.Hardware.instance.selectAudioInput(microphone);
        if (speaker != null) await lk.Hardware.instance.selectAudioOutput(speaker);
      }
    }
    if (!micOn) return;
    final track = await lk.LocalAudioTrack.create(_micCapture);
    _closed ? await track.stop() : _microphone = track;
  }

  @override
  Future<void> openMicrophone() async {
    final track = _microphone;
    _microphone = null;
    if (track == null) {
      // It did not open in advance: try once more.
      if (_room?.localParticipant case final me?) await _publish(me.setMicrophoneEnabled(true));
      _applyPlace();
      return;
    }
    try {
      final me = _closed ? null : _room?.localParticipant;
      if (me == null) {
        await track.stop();
        return;
      }
      await _publish(me.publishAudioTrack(track));
      _applyPlace();
    } catch (_) {
      await track.stop();
      rethrow;
    }
  }

  @override
  Future<void> connect({required String url, required String token, Uint8List? key, int keyIndex = 0}) async {
    await _start();
    String? id(String chosen) => chosen.isEmpty ? null : chosen;
    final devices = _chosen;
    final keys = await lk.BaseKeyProvider.create(
      sharedKey: true,
      // Every key of a call is random, none follows from another. With a window, each frame of
      // another key costs 16 slow derivations: the decryption falls behind the sound, and then puts
      // the old key back over the new one, so the participant is not heard any more.
      ratchetWindowSize: 0,
      // A frame that came before the decryption is ready is noise, not sound.
      discardFrameWhenCryptorNotReady: true,
    );
    _keys = keys;
    if (key != null) await keys.setRawKey(key, keyIndex: keyIndex);
    final room = stereoRoom(
      lk.RoomOptions(
        adaptiveStream: true,
        dynacast: true,
        // Not `encryption`: it would encrypt the data channel with the call key as well, and a
        // participant without the key could never ask for it. Call data is encrypted by the core.
        // ignore: deprecated_member_use
        e2eeOptions: lk.E2EEOptions(keyProvider: keys),
        defaultAudioCaptureOptions: _micCapture,
        defaultAudioOutputOptions: lk.AudioOutputOptions(deviceId: id(devices.speaker)),
        defaultCameraCaptureOptions: lk.CameraCaptureOptions(deviceId: id(devices.camera)),
      ),
      onTrack: _quietAtFirst,
    );
    _room = room;
    final listener = room.createListener();
    _listener = listener;
    listener
      ..on<lk.RoomDisconnectedEvent>((e) {
        _disconnected = true;
        _lost = !_letGo.contains(e.reason);
        appLog.add('Call', 'disconnected: ${e.reason?.name}');
        _changed();
      })
      // After a break in the network the room is built anew, and what others were
      // publishing meanwhile comes without an event.
      ..on<lk.TrackMutedEvent>((e) {
        if (e.participant is lk.LocalParticipant) _applyPlace();
      })
      ..on<lk.RoomReconnectingEvent>((_) => appLog.add('Call', 'the connection is lost, restoring'))
      ..on<lk.RoomReconnectedEvent>((_) {
        appLog.add('Call', 'the connection is restored');
        unawaited(_subscribeAll());
        _changed();
        if (_publication(room.localParticipant!, lk.TrackSource.screenShareVideo) case final screen?) {
          unawaited(_fitScreen(screen.track).whenComplete(_reapplyCursor));
        }
      })
      ..on<lk.LocalTrackPublishedEvent>((e) {
        if (e.publication.track?.sender case final sender?) RtcPeer.changeable(sender);
      })
      ..on<lk.TrackPublishedEvent>((e) => unawaited(_maybeSubscribe(e.participant, e.publication)))
      ..on<lk.TrackSubscribedEvent>((e) {
        if (e.publication.source == lk.TrackSource.screenShareAudio) _beginSoftly(e.participant, e.track);
        unawaited(_applyVolume(e.participant));
      })
      ..on<lk.TrackSubscriptionExceptionEvent>((e) => appLog.add('Call', 'a track was not taken: ${e.reason.name}'))
      ..on<lk.DataReceivedEvent>((e) {
        final topic = e.topic;
        if (topic == null || e.participantIdentity.isEmpty || _data.isClosed) return;
        _data.add(EngineData(identity: e.participantIdentity, topic: topic, data: Uint8List.fromList(e.data)));
      })
      ..on<lk.TrackE2EEStateEvent>(_onCryptoState)
      ..on<lk.ParticipantDisconnectedEvent>((e) => _goneSince[e.participant.identity] = DateTime.now())
      ..on<lk.ParticipantConnectedEvent>((e) {
        final since = _goneSince.remove(e.participant.identity);
        if (since != null && DateTime.now().difference(since) > _remember) _watching.remove(e.participant.identity);
      })
      // While the connection is being lost or restored the room is taken apart piece by piece:
      // that is not news about the people and the streams.
      ..on<lk.RoomEvent>((e) {
        if (room.connectionState == lk.ConnectionState.connected) _changed();
      });
    // Streams are not loaded by themselves: only voices and cameras are, a
    // stream comes with "Watch".
    final connecting = room.connect(url, token, connectOptions: const lk.ConnectOptions(autoSubscribe: false));
    // Hung up while connecting: LiveKit would go on waiting for ten seconds more.
    await Future.any([connecting, _hungUp.future]);
    if (_closed) return connecting.then((_) => room.disconnect()).ignore();
    await _subscribeAll();
    _startMeter();
    if (isDesktop) unawaited(_watchSpeakers());
    _watchdog = Timer.periodic(_healPeriod, (_) => unawaited(_heal()));
    // A phone picks devices up only in a running call.
    if (!isDesktop && devices != const CallDevices()) await setDevices(devices);
    _changed();
  }

  // --- repairs ---

  static const _healPeriod = Duration(seconds: 3);
  Timer? _watchdog;

  /// How many checks in a row a wanted track has not been coming, by its sid.
  final _missing = <String, int>{};

  /// Someone's track is wanted but does not come: the news of it or the answer to the subscription
  /// was lost. Subscribe again; if that does not help, start the subscription anew. The server needs
  /// time between the two requests, otherwise nothing changes for it.
  Future<void> _heal() async {
    final room = _room;
    if (room == null || room.connectionState != lk.ConnectionState.connected) return;
    final missing = <String, int>{};
    for (final p in [...room.remoteParticipants.values]) {
      for (final pub in [...p.trackPublications.values]) {
        if (!_fromServer(p, pub.source) || pub.subscribed || !pub.subscriptionAllowed) continue;
        final times = missing[pub.sid] = (_missing[pub.sid] ?? 0) + 1;
        // One check may fall between the subscription and its answer.
        if (times < 2) continue;
        if (times == 2) appLog.add('Call', 'a ${pub.source.name} track does not come, subscribing again');
        askForTrack(pub, needed: times.isEven);
      }
    }
    _missing
      ..clear()
      ..addAll(missing);
  }

  final _cryptoStates = <String, lk.E2EEState>{};

  /// For the log: whose sound cannot be decrypted is the first question when someone is not heard.
  void _onCryptoState(lk.TrackE2EEStateEvent e) {
    final sid = e.publication.sid;
    if (_cryptoStates[sid] == e.state) return;
    _cryptoStates[sid] = e.state;
    final whose = e.participant is lk.LocalParticipant ? 'own' : 'incoming';
    appLog.add('Call', 'encryption of an $whose ${e.publication.source.name} track: ${e.state.name}');
  }

  /// The chosen speaker, empty for the one of the system.
  String _speaker = '';
  StreamSubscription<List<lk.MediaDevice>>? _speakerChanges;
  Timer? _speakerSoon;

  /// The speakers go away and come back with a monitor or a headset. The media library stays
  /// silent then, until told again where to play.
  Future<void> _watchSpeakers() async {
    Set<String> ids(List<lk.MediaDevice> all) => {
      for (final d in all)
        if (d.kind == 'audiooutput') d.deviceId,
    };
    var before = ids(await lk.Hardware.instance.enumerateDevices());
    if (_closed) return;
    _speakerChanges = lk.Hardware.instance.onDeviceChange.stream.listen((_) {
      // Several changes come together, and a new speaker is not ready at once.
      _speakerSoon?.cancel();
      _speakerSoon = Timer(const Duration(seconds: 1), () async {
        final all = await lk.Hardware.instance.enumerateDevices();
        final now = ids(all);
        if (_closed || setEquals(now, before)) return;
        before = now;
        try {
          await _playTo(all);
          appLog.add('Call', 'the speakers have changed, playing again');
        } catch (e) {
          appLog.add('Call', 'the speakers have changed, but the sound did not move: $e');
        }
      });
    });
  }

  /// The chosen speaker; while it is away, the one of the system.
  Future<void> _playTo(List<lk.MediaDevice> all) async {
    final speakers = all.where((d) => d.kind == 'audiooutput');
    lk.MediaDevice? find(String? id) => speakers.where((d) => d.deviceId == id).firstOrNull;
    final d = find(_speaker) ?? find(await defaultSpeaker()) ?? speakers.firstOrNull;
    if (d != null) await _room?.setAudioOutputDevice(d);
  }

  @override
  Future<void> setDevices(CallDevices devices) async {
    final room = _room;
    _speaker = devices.speaker;
    if (room == null) return;
    final list = await lk.Hardware.instance.enumerateDevices();
    lk.MediaDevice? find(String id) => id.isEmpty ? null : list.where((d) => d.deviceId == id).firstOrNull;
    if (find(devices.microphone) case final d?) await room.setAudioInputDevice(d);
    if (isDesktop) {
      await _playTo(list);
    } else if (find(devices.speaker) case final d?) {
      await room.setAudioOutputDevice(d);
    }
    if (find(devices.camera) case final d?) await room.setVideoInputDevice(d);
  }

  static bool _isScreen(lk.TrackSource s) =>
      s == lk.TrackSource.screenShareVideo || s == lk.TrackSource.screenShareAudio;

  static lk.TrackPublication? _publication(lk.Participant p, lk.TrackSource source) =>
      _publications(p, source).lastOrNull;

  /// The track with the voice of a person: the one in stereo, if they have it. It is of an unknown
  /// kind for the library, so that the microphone stays the only microphone.
  static lk.TrackPublication? _voice(lk.Participant p) {
    final mic = _publication(p, lk.TrackSource.microphone);
    if (mic == null || mic.muted) return mic;
    return _publications(
          p,
          lk.TrackSource.unknown,
        ).where((x) => x.name == stereoVoiceName && x.track != null).lastOrNull ??
        mic;
  }

  /// While a stream is being changed there are two: the old one and, last, the
  /// new one.
  static Iterable<lk.TrackPublication> _publications(lk.Participant p, lk.TrackSource source) =>
      p.trackPublications.values.where((x) => x.source == source);

  static bool _live(lk.Participant p, lk.TrackSource source) => _publications(p, source).any((x) => !x.muted);

  /// A stream with sound only is heard at once: it costs almost nothing. Other
  /// streams wait for "Watch".
  bool _wanted(lk.RemoteParticipant p, lk.TrackSource s) => switch (_watching[p.identity]) {
    _ when !_isScreen(s) => true,
    ScreenWatch.full => true,
    ScreenWatch.sound => s == lk.TrackSource.screenShareAudio,
    ScreenWatch.off => false,
    null => s == lk.TrackSource.screenShareAudio && _publication(p, lk.TrackSource.screenShareVideo) == null,
  };

  Future<void> _subscribeAll() async {
    for (final p in [...?_room?.remoteParticipants.values]) {
      for (final pub in [...p.trackPublications.values]) {
        await _maybeSubscribe(p, pub);
      }
    }
  }

  Future<void> _maybeSubscribe(lk.RemoteParticipant p, lk.RemoteTrackPublication pub) async {
    _syncDirect();
    if (_fromServer(p, pub.source) && !pub.subscribed) await pub.subscribe();
  }

  // --- streams past the server ---

  late final _direct = _pastServer(directTopic, 'Stream');

  /// Voices, off by default: see `directVoices`.
  late final _directVoices = _pastServer(directVoiceTopic, 'Voice', voice: true);

  DirectStreams _pastServer(String topic, String name, {bool voice = false}) => DirectStreams(
    name: name,
    open: ({required stun, required onCandidate, required onLink, required onData}) =>
        RtcPeer(stun: stun, onCandidate: onCandidate, onLink: onLink, onData: onData, voice: voice),
    send: (message, {to}) {
      if (!_directOut.isClosed) _directOut.add((topic: topic, to: to, message: message));
    },
    changed: () => unawaited(_onDirect()),
    onData: (from, topic, data) {
      if (!_data.isClosed) _data.add(EngineData(identity: from, topic: topic, data: data));
    },
  );
  final _directOut = StreamController<DirectMessage>.broadcast();
  bool _directAllowed = false;
  bool _directVoicesAllowed = false;

  @override
  Stream<DirectMessage> get directMessages => _directOut.stream;

  @override
  void directMessage(String from, String topic, Map<String, Object?> message) =>
      (topic == directVoiceTopic ? _directVoices : _direct).receive(from, message);

  @override
  Set<String> get directViewers => _direct.viewers;

  @override
  void leaveDirect(String identity) => _direct.leave(identity);

  @override
  void allowDirect(bool on, {required List<String> stun, bool voices = false}) {
    _direct.stun = _directVoices.stun = stun;
    if (_directAllowed == on && _directVoicesAllowed == voices) return;
    _directAllowed = on;
    _directVoicesAllowed = voices;
    _syncDirect();
    unawaited(_onDirect());
  }

  /// Whether [_wanted] has to come from the call server: not while it comes directly. The picture of
  /// a stream may also wait a moment for the direct way; a voice may not.
  bool _fromServer(lk.RemoteParticipant p, lk.TrackSource s) =>
      _wanted(p, s) && !(_isScreen(s) ? _direct.holds(p.identity) : _isVoice(s) && _directVoices.up(p.identity));

  /// The stereo voice is of an unknown kind, see [_voice].
  static bool _isVoice(lk.TrackSource s) => s == lk.TrackSource.microphone || s == lk.TrackSource.unknown;

  /// Tells the direct connections who is here and whose streams I watch.
  void _syncDirect() {
    final people = _room?.remoteParticipants.values;
    if (people == null || _room?.connectionState != lk.ConnectionState.connected) return;
    final present = {for (final p in people) p.identity};
    _direct.people(present);
    _directVoices.people(present);
    _shareVoice();
    for (final p in people) {
      final watched = _watching[p.identity] ?? ScreenWatch.off;
      final shares = p.trackPublications.values.any((x) => _isScreen(x.source));
      _direct.watch(p.identity, _directAllowed && shares && watched != ScreenWatch.off);
      _directVoices.watch(p.identity, _directVoicesAllowed);
    }
  }

  /// A stream has moved to the direct way or back to the server.
  Future<void> _onDirect() async {
    if (_closed) return;
    for (final p in [...?_room?.remoteParticipants.values]) {
      if (_direct.up(p.identity)) {
        if (_direct.stream(p.identity)?.sound case final sound?) _beginSoftly(p, sound);
      }
      if (_direct.up(p.identity) || _directVoices.up(p.identity)) _applyVolume(p).ignore();
      for (final pub in [...p.trackPublications.values]) {
        final direct = _isScreen(pub.source) ? _direct : _directVoices;
        if (_fromServer(p, pub.source) && !pub.subscribed) await pub.subscribe();
        if ((_isScreen(pub.source) || _isVoice(pub.source)) && direct.up(p.identity) && pub.subscribed) {
          await pub.unsubscribe();
        }
      }
    }
    _pauseUnseen();
    _changed();
  }

  String? _sharedVoice;

  /// The own voice for the other one in a direct chat. The microphone gets another track every time
  /// it is turned on, and the stereo voice comes and goes.
  void _shareVoice() {
    final me = _closed || !_directVoicesAllowed ? null : _room?.localParticipant;
    final track = me == null ? null : _voice(me)?.track?.mediaStreamTrack;
    if (track?.id == _sharedVoice) return;
    _sharedVoice = track?.id;
    _directVoices.share(track == null ? null : DirectMedia.voice(track));
  }

  /// The track in which a voice is heard here.
  lk.Track? _voiceTrack(lk.Participant p) =>
      (_directVoices.up(p.identity) ? _directVoices.stream(p.identity)?.sound : null) ?? _voice(p)?.track;

  /// The own stream for those who watch it directly.
  void _shareDirect([ScreenShareOptions? options]) {
    final me = _closed ? null : _room?.localParticipant;
    final o = options ?? _shared?.$2;
    if (me == null || o == null || !sharingScreen) return _direct.share(null);
    final screen = _publication(me, lk.TrackSource.screenShareVideo)?.track;
    _direct.share(
      _media(
        o,
        video: (_cursorShown ? null : _bare?.mediaStreamTrack) ?? screen?.mediaStreamTrack,
        sound: _publication(me, lk.TrackSource.screenShareAudio)?.track?.mediaStreamTrack,
      ),
    );
  }

  /// A track of someone's stream: the direct one, if it comes.
  lk.Track? _screenTrack(lk.Participant p, lk.TrackSource source) {
    final server = _publications(p, source).where((x) => !x.muted).map((x) => x.track).nonNulls.lastOrNull;
    if (!_live(p, source) || (server != null && !_direct.up(p.identity))) return server;
    final direct = _direct.stream(p.identity);
    return (source == lk.TrackSource.screenShareVideo ? direct?.video : direct?.sound) ?? server;
  }

  final _softStart = SoftStart();

  /// A sound plays as soon as it comes, but it is decrypted only after the library has taken it, and
  /// before that it is a loud noise. One that the library does not take stays silent; the volume of
  /// the others is set by [_applyVolume].
  void _quietAtFirst(rtc.MediaStreamTrack track) {
    if (track.kind == 'audio') rtc.Helper.setVolume(0, track).ignore();
  }

  void _beginSoftly(lk.RemoteParticipant p, lk.Track sound) =>
      _softStart.begin(sound.mediaStreamTrack, () => _applyVolume(p).ignore());

  Future<void> _applyVolume(lk.RemoteParticipant p) async {
    final user = p.identity.split('|').first;
    Future<void> set(lk.Track track, {required bool screen}) async {
      final silent = _deafened || (!screen && _silenced.contains(user));
      final v = silent ? 0.0 : (_volumes[(user, screen)] ?? 1.0) * _master;
      try {
        await rtc.Helper.setVolume(v * _softStart.of(track.mediaStreamTrack), track.mediaStreamTrack);
      } catch (_) {
        // This track is gone; the others still need theirs.
      }
    }

    for (final pub in p.audioTrackPublications) {
      if (pub.track case final track?) await set(track, screen: pub.source == lk.TrackSource.screenShareAudio);
    }
    if (_direct.stream(p.identity)?.sound case final direct?) await set(direct, screen: true);
    if (_directVoices.stream(p.identity)?.sound case final direct?) await set(direct, screen: false);
  }

  /// The same for everyone, or for those who are [of]. All at once: people come and go while the
  /// plugin answers.
  Future<void> _applyVolumes([bool Function(String user)? of]) => Future.wait([
    for (final p in _room?.remoteParticipants.values ?? const <lk.RemoteParticipant>[])
      if (of == null || of(p.identity.split('|').first)) _applyVolume(p),
  ]);

  bool _deafened = false;
  double _master = 1;
  Set<String> _silenced = const {};

  @override
  Future<void> setSilenced(Set<String> users) async {
    final changed = users.difference(_silenced).union(_silenced.difference(users));
    _silenced = users;
    await _applyVolumes(changed.contains);
  }

  // --- who is speaking ---

  /// The server reports "speaking" late. Where the core can listen to the sound
  /// itself (Windows) the frame lights up at once; elsewhere the volume comes
  /// from WebRTC reports, which average the last 100 ms.
  static const _listenStep = Duration(milliseconds: 30);
  static const _reportStep = Duration(milliseconds: 100);

  /// Quieter than this is background, not a voice.
  static const _loud = 0.02;

  /// The frame stays this long after the voice, so it does not blink between
  /// words.
  static const _hold = Duration(milliseconds: 300);

  Timer? _meter;
  bool _measuring = false;
  DateTime _reported = DateTime(0);
  List<String> _listened = const [];
  final _lastLoud = <String, DateTime>{};
  Set<String> _speaking = const {};

  /// Written to the log once: the frame of someone lights up late.
  bool _saidDeaf = false;

  /// The volume is known; until then, trust the server.
  bool _metered = false;

  void _startMeter() => _meter = Timer.periodic(_listenStep, (_) => unawaited(_measure()));

  static Future<List<StatEntry>> _reports(lk.Track track, {required bool local}) =>
      _entries(local ? track.sender?.getStats() : track.receiver?.getStats());

  /// A connection that has been closed meanwhile never answers.
  static const _reportWait = Duration(seconds: 1);

  static Future<List<StatEntry>> _entries(Future<List<rtc.StatsReport>>? reports) async => [
    for (final r in await reports?.timeout(_reportWait, onTimeout: () => const []) ?? const <rtc.StatsReport>[])
      StatEntry(r.id, r.type, r.values),
  ];

  void _hear(lk.Participant p, double? level, DateTime now) {
    if (level == null) return;
    _metered = true;
    if (level > _loud) _lastLoud[p.identity] = now;
  }

  Future<void> _measure() async {
    final room = _room;
    if (room == null || _measuring) return;
    _measuring = true;
    try {
      final people = <lk.Participant>[?room.localParticipant, ...room.remoteParticipants.values];
      final now = DateTime.now();
      final open = [
        for (final p in people)
          if (_voice(p) case final pub? when !pub.muted)
            if (_voiceTrack(p) case final track?) (person: p, track: track),
      ];
      final others = [
        for (final o in open)
          if (o.person is! lk.LocalParticipant) o,
      ];
      final tracks = [for (final o in others) o.track.mediaStreamTrack.id ?? ''];
      if (!listEquals(tracks, _listened)) voices.voicesWatch(tracks: _listened = tracks);
      final levels = voices.voicesLevels();
      // Whom the core does not hear.
      final deaf = <({lk.Participant person, lk.Track track})>[];
      for (final o in open) {
        final i = others.indexOf(o);
        final level = i < 0 ? levels.own : levels.others.elementAtOrNull(i);
        level == null ? deaf.add(o) : _hear(o.person, level, now);
      }
      if (isWindows && !_saidDeaf && deaf.any((o) => o.person is! lk.LocalParticipant)) {
        _saidDeaf = true;
        appLog.add('Calls', 'the volume of a voice comes from reports');
      }
      if (deaf.isNotEmpty && now.difference(_reported) >= _reportStep) {
        _reported = now;
        await Future.wait([
          for (final (:person, :track) in deaf)
            () async {
              final local = person is lk.LocalParticipant;
              _hear(person, readAudioLevel(await _reports(track, local: local), local: local), now);
            }(),
        ]);
      }
      final present = {for (final p in people) p.identity};
      _lastLoud.removeWhere((id, at) => !present.contains(id) || now.difference(at) > _hold);
      final next = _lastLoud.keys.toSet();
      if (!setEquals(next, _speaking)) {
        _speaking = next;
        _changed();
      }
    } catch (_) {
      // The track is just closing, the next measurement comes in a moment.
    } finally {
      _measuring = false;
    }
  }

  @override
  Future<CallStats?> stats() async {
    final room = _room;
    if (room == null) return null;
    final reports = <({bool local, List<StatEntry> entries})>[];
    Future<void> add(bool local, Future<List<StatEntry>> entries) async {
      try {
        reports.add((local: local, entries: await entries));
      } catch (_) {
        // The track is closing.
      }
    }

    // Copies: people and streams come and go while the reports are being made.
    for (final p in <lk.Participant>[?room.localParticipant, ...room.remoteParticipants.values]) {
      final local = p is lk.LocalParticipant;
      for (final pub in p.trackPublications.values.toList()) {
        if (pub.track case final track?) await add(local, _reports(track, local: local));
      }
    }
    // After the server: the picture of the stream is there, when it goes both ways.
    for (final direct in [_directVoices, _direct]) {
      for (final peer in direct.outgoing.values) {
        await add(true, _entries(peer.stats()));
      }
      for (final id in room.remoteParticipants.keys.toList()) {
        if (direct.stream(id) case final peer? when direct.up(id)) await add(false, _entries(peer.stats()));
      }
    }
    // Alone in the call and silent: the connection itself is still there.
    // ignore: invalid_use_of_internal_member
    if (reports.isEmpty) await add(true, _entries((room.engine.publisher ?? room.engine.subscriber)?.pc.getStats()));
    if (reports.isEmpty) return null;
    return readCallStats(reports, _quality(room.localParticipant));
  }

  @override
  Future<CallStats?> streamStats(String identity) async {
    final track = _video(identity, lk.TrackSource.screenShareVideo);
    final local = _room?.localParticipant?.identity == identity;
    final reports = [
      if (track != null) (local: local, entries: await _reports(track, local: local)),
      // After the server: whoever watches directly does not get it from there.
      if (local)
        for (final peer in _direct.outgoing.values) (local: true, entries: await _entries(peer.stats())),
    ];
    return reports.isEmpty ? null : readCallStats(reports, LinkQuality.unknown);
  }

  static LinkQuality _quality(lk.Participant? p) => switch (p?.connectionQuality) {
    null || lk.ConnectionQuality.unknown => LinkQuality.unknown,
    lk.ConnectionQuality.lost => LinkQuality.lost,
    lk.ConnectionQuality.poor => LinkQuality.poor,
    lk.ConnectionQuality.good => LinkQuality.good,
    lk.ConnectionQuality.excellent => LinkQuality.excellent,
  };

  @override
  Future<void> setDeafened(bool on) async {
    if (on == _deafened) return;
    _deafened = on;
    appLog.add('Call', on ? 'all sound is off' : 'all sound is on');
    await _applyVolumes();
  }

  @override
  Future<void> setMasterVolume(double volume) async {
    if (volume == _master) return;
    _master = volume;
    await _applyVolumes();
  }

  @override
  Future<void> setVolume(String user, double volume, {bool screen = false}) async {
    _volumes[(user, screen)] = volume;
    await _applyVolumes((u) => u == user);
  }

  @override
  Map<String, ScreenWatch> get watched => _watching;

  @override
  Future<void> watchScreen(String identity, ScreenWatch mode) async {
    _watching[identity] = mode;
    final p = _room?.remoteParticipants.values.where((r) => r.identity == identity).firstOrNull;
    if (p == null) return;
    _syncDirect();
    _pauseUnseen();
    for (final pub in p.trackPublications.values.where((x) => _isScreen(x.source))) {
      final want = _fromServer(p, pub.source);
      if (want && !pub.subscribed) await pub.subscribe();
      if (!want && pub.subscribed) await pub.unsubscribe();
    }
    _changed();
  }

  @override
  Future<void> setKey(Uint8List key, int index) async {
    await _keys?.setRawKey(key, keyIndex: index);
    // What is already being sent stays on the old key otherwise, and those who
    // joined after the change do not have it.
    await _room?.e2eeManager?.setKeyIndex(index);
  }

  @override
  Future<void> setMicProcessing(MicProcessing mic) async {
    final track = _room?.localParticipant?.audioTrackPublications
        .where((p) => p.source == lk.TrackSource.microphone)
        .map((p) => p.track)
        .whereType<lk.LocalAudioTrack>()
        .firstOrNull;
    // The only way so far to change processing without restarting the
    // microphone.
    // ignore: experimental_member_use
    await track?.setAudioProcessingOptions(_micOptions(mic));
  }

  @override
  final ValueNotifier<Map<String, Uint8List>> screenPreviews = ValueNotifier(const {});

  StreamSubscription<rtc.DesktopCapturerSource>? _previews;

  @override
  Future<void> refreshScreenPreview(String id) async {
    try {
      // The plugin answers before the picture is ready: it comes as an event.
      await rtc.WebRTC.invokeMethod('getDesktopSourceThumbnail', <String, dynamic>{
        'sourceId': id,
        'thumbnailSize': {'width': 320, 'height': 180},
      });
    } catch (_) {
      // The window is already closed.
    }
  }

  @override
  Future<List<ScreenSource>> screenSources() async {
    // Subscribed before the request: the first pictures come together with the
    // list.
    screenPreviews.value = const {};
    _previews ??= rtc.desktopCapturer.onThumbnailChanged.stream.listen((s) {
      final image = s.thumbnail;
      if (image != null && image.isNotEmpty) screenPreviews.value = {...screenPreviews.value, s.id: image};
    });
    _sourceChanges ??= [
      rtc.desktopCapturer.onAdded.stream.listen((s) => _sources[s.id] = s),
      rtc.desktopCapturer.onNameChanged.stream.listen((s) => _sources[s.id] = s),
      rtc.desktopCapturer.onRemoved.stream.listen((s) => _sources.remove(s.id)),
    ];
    final list = await rtc.desktopCapturer.getSources(types: _sourceTypes, thumbnailSize: rtc.ThumbnailSize(320, 180));
    _sources
      ..clear()
      ..addAll({for (final s in list) s.id: s});
    return _sourceList();
  }

  static const _sourceTypes = [rtc.SourceType.Screen, rtc.SourceType.Window];

  /// What the plugin sees now, by id: it tells only about the changes.
  final _sources = <String, rtc.DesktopCapturerSource>{};
  List<StreamSubscription<rtc.DesktopCapturerSource>>? _sourceChanges;

  List<ScreenSource> _sourceList() => [
    for (final s in _sources.values) ScreenSource(id: s.id, name: s.name, window: s.type == rtc.SourceType.Window),
    if (isWindows)
      for (final w in bridge.minimizedWindows())
        if (!_sources.containsKey(w.id)) ScreenSource(id: w.id, name: w.title, window: true, minimized: true),
  ];

  @override
  Future<List<ScreenSource>> refreshScreenSources() async {
    await rtc.desktopCapturer.updateSources(types: _sourceTypes);
    return _sourceList();
  }

  @override
  Future<void> openWindow(ScreenSource source) async {
    bridge.openWindow(id: source.id);
    final late = DateTime.now().add(const Duration(seconds: 4));
    while (!_sources.containsKey(source.id) && DateTime.now().isBefore(late)) {
      await Future<void>.delayed(const Duration(milliseconds: 150));
      await rtc.desktopCapturer.updateSources(types: _sourceTypes);
    }
  }

  /// Screen capture without sending: a "sound only" stream needs it for the
  /// plugin to capture sound, but it never reaches the network.
  lk.LocalVideoTrack? _idleScreen;

  @override
  bool get sharingScreen {
    final me = _room?.localParticipant;
    return _idleScreen != null || (me != null && _publication(me, lk.TrackSource.screenShareVideo) != null);
  }

  @override
  Future<Set<ScreenCodec>> screenCodecs() async {
    try {
      final caps = await rtc.getRtpSenderCapabilities('video');
      final names = {for (final c in caps.codecs ?? const <rtc.RTCRtpCodecCapability>[]) c.mimeType.toLowerCase()};
      final known = {
        for (final c in ScreenCodec.values)
          if (names.contains('video/${c.name}')) c,
      };
      if (known.isNotEmpty) return known;
    } catch (_) {
      // The plugin cannot tell, so all of them are offered.
    }
    return ScreenCodec.values.toSet()..remove(ScreenCodec.auto);
  }

  /// What the own stream shows now.
  (ScreenSource, ScreenShareOptions)? _shared;

  /// The same source captured without the mouse cursor. It goes to the viewers instead of the
  /// published capture while the cursor is shown apart from the picture. The first capture goes on:
  /// stopping any of them also stops the stream sound in the plugin.
  lk.LocalVideoTrack? _bare;
  bool _cursorShown = true;

  /// See [setScreenControlled].
  ScreenTuning? _controlled;

  /// Since the size was changed for the controller or by the window itself: for a moment the numbers
  /// are about the old one.
  final _tuned = Stopwatch();

  @override
  Future<void> setScreenControlled(ScreenTuning? tuning) {
    if (tuning?.size != _controlled?.size) _restartTuned();
    // The limit was found for the other speed.
    if (tuning?.kbps != _controlled?.kbps) _screenLimit = null;
    _controlled = tuning;
    return _screenInTurn(() async {
      final screen = _ownScreen;
      if (!sharingScreen || screen == null) return;
      for (final track in [screen.mediaStreamTrack, ?_bare?.mediaStreamTrack]) {
        _markScreen(track);
      }
      _shareDirect();
      await _fitScreen(screen);
    });
  }

  void _restartTuned() => _tuned
    ..reset()
    ..start();

  void _markScreen(rtc.MediaStreamTrack track) {
    if (!isWindows) return;
    final id = track.id;
    if (id == null || !bridge.markAsScreen(trackId: id, hurry: !(_controlled?.even ?? true))) {
      appLog.add('Stream', 'the encoder does not know that this is a screen');
    }
  }

  /// Starting, changing and the cursor go one after another.
  Future<void> _screenWork = Future.value();

  Future<void> _screenInTurn(Future<void> Function() work) =>
      _screenWork = _screenWork.catchError((Object _) {}).then((_) => work());

  @override
  Future<void> setScreenCursor(bool shown) {
    _cursorShown = shown;
    return _screenInTurn(_applyCursor);
  }

  /// After a break in the connection the published capture is sent again.
  void _reapplyCursor() {
    if (!_cursorShown) unawaited(_screenInTurn(_applyCursor).catchError((Object _) {}));
  }

  Future<void> _applyCursor() async {
    lk.LocalVideoTrack? published() {
      final me = _closed ? null : _room?.localParticipant;
      final track = me == null ? null : _publication(me, lk.TrackSource.screenShareVideo)?.track;
      return track is lk.LocalVideoTrack && track.sender != null ? track : null;
    }

    final shared = _shared;
    final track = published();
    if (shared == null || track == null) return;
    if (track.mediaStreamTrack case final CardScreen card) return card.showCursor(_cursorShown);
    if (_cursorShown) {
      final bare = _bare;
      if (bare == null) return;
      await track.sender!.replaceTrack(track.mediaStreamTrack);
      _shareDirect();
      if (shared.$2.mode == ScreenMode.video) {
        _bare = null;
        await bare.stop();
      }
      return;
    }
    var bare = _bare;
    if (bare == null) {
      rtc.Helper.setScreenCaptureCursor(false);
      try {
        bare = await lk.LocalVideoTrack.createScreenShareTrack(_capture(shared.$1, shared.$2.quality));
      } finally {
        rtc.Helper.setScreenCaptureCursor(true);
      }
      // The stream ended meanwhile.
      if (published() != track) {
        await bare.stop();
        return;
      }
      _bare = bare;
      _markScreen(bare.mediaStreamTrack);
    }
    // A paused picture stays paused.
    bare.mediaStreamTrack.enabled = track.mediaStreamTrack.enabled;
    await track.sender!.replaceTrack(bare.mediaStreamTrack);
    _shareDirect();
  }

  @override
  Future<void> startScreenShare(ScreenSource source, ScreenShareOptions options) => _screenInTurn(() async {
    // Whoever controls the screen keeps control only if it is the same one.
    final same = _shared?.$1.id == source.id, shown = _cursorShown;
    await _startScreenShare(source, options);
    if (!sharingScreen) return;
    _cursorShown = !same || shown;
    if (!same) _controlled = null;
    _shared = (source, options);
    if (!_cursorShown) await _applyCursor();
    _shareDirect();
    _watchSize(source);
  });

  SourceSize? _size;

  void _watchSize(ScreenSource source) {
    _size?.stop();
    _size = !source.window ? null : SourceSize(() => _sizeOf(source), _onSize);
  }

  static Size? _sizeOf(ScreenSource source) => switch (bridge.sourceSize(sourceId: source.id, window: source.window)) {
    final s? => Size(s.width.toDouble(), s.height.toDouble()),
    null => null,
  };

  /// The shared window has another size: the scale follows before the first big frame is compressed.
  void _onSize(Size size) {
    final q = _shared?.$2.quality, screen = _ownScreen;
    if (q == null || screen == null || screen.mediaStreamTrack is CardScreen) return;
    final scale = _scaleOf(size, q);
    if ((scale - _screenScale).abs() < 0.02 * _screenScale) return;
    _restartTuned();
    _screenScale = scale;
    _shareDirect();
    unawaited(_fitScreen(screen));
  }

  @override
  Future<bool> askScreen() => rtc.Helper.requestCapturePermission();

  Future<void> _startScreenShare(ScreenSource source, ScreenShareOptions options) async {
    final me = _room?.localParticipant;
    if (me == null) return;
    if (sharingScreen) return _changeScreen(me, source, options);
    final soundOnly = options.mode == ScreenMode.sound;
    final card = soundOnly ? null : await CardScreen.create(source, _capture(source, options.quality));
    final capture = _capture(source, options.quality, idle: soundOnly || card != null);
    final mute = options.mode == ScreenMode.video;
    final own = mute ? null : await StreamSound.create(source);
    final List<lk.LocalTrack> tracks;
    try {
      tracks = switch (own) {
        null when !mute => await lk.LocalVideoTrack.createScreenShareTracksWithAudio(capture),
        _ when card != null => const [],
        _ => [await lk.LocalVideoTrack.createScreenShareTrack(capture)],
      };
    } catch (_) {
      await card?.stop();
      await own?.stop();
      rethrow;
    }
    final usual = tracks.whereType<lk.LocalVideoTrack>().firstOrNull;
    final video = card ?? usual!;
    final sound = own ?? tracks.whereType<lk.LocalAudioTrack>().firstOrNull;
    if (card != null) _idleScreen = usual;
    if (soundOnly) {
      _idleScreen = video;
      if (sound == null) {
        await stopScreenShare();
        throw StateError('sound is not being captured');
      }
    } else {
      try {
        await _publishScreen(me, video, source, options);
      } catch (_) {
        await own?.stop();
        rethrow;
      }
    }
    // The window was closed or the system stopped the stream: end it
    // completely.
    (usual ?? video).mediaStreamTrack.onEnded = () => unawaited(stopScreenShare());
    if (video.mediaStreamTrack.id case final id?) {
      await PhoneCall.watchScreen(id, () => unawaited(stopScreenShare()));
    }
    if (sound != null) await _publishScreenSound(me, sound);
    _changed();
  }

  /// [idle]: the picture is not sent, see [_idleScreen].
  static lk.ScreenShareCaptureOptions _capture(ScreenSource source, ScreenQuality q, {bool idle = false}) =>
      lk.ScreenShareCaptureOptions(
        sourceId: source.id,
        maxFrameRate: idle ? 1 : q.fps.toDouble(),
        params: lk.VideoParameters(
          dimensions: lk.VideoDimensions(q.width, q.height),
          encoding: lk.VideoEncoding(maxFramerate: q.fps, maxBitrate: q.bitrate),
        ),
      );

  /// How long viewers have for switching to the new picture before the old one
  /// goes away.
  static const _overlap = Duration(milliseconds: 1000);

  /// The plugin lets go of a stopped capture on another thread.
  static const _release = Duration(milliseconds: 300);

  /// Another source or other settings of the running stream. The new picture
  /// is published before the old one is removed, so for the viewers the stream
  /// never ends.
  Future<void> _changeScreen(lk.LocalParticipant me, ScreenSource source, ScreenShareOptions options) async {
    final oldVideo = _publications(me, lk.TrackSource.screenShareVideo).toList();
    final oldSound = _publications(me, lk.TrackSource.screenShareAudio).toList();
    final oldIdle = _idleScreen;
    final oldBare = _bare;
    lk.LocalVideoTrack? video;
    if (options.mode != ScreenMode.sound) {
      final capture = _capture(source, options.quality);
      video = await CardScreen.create(source, capture) ?? await lk.LocalVideoTrack.createScreenShareTrack(capture);
      try {
        await _publishScreen(me, video, source, options);
      } catch (_) {
        // The old stream goes on.
        await video.stop();
        rethrow;
      }
      video.mediaStreamTrack.onEnded = () => unawaited(stopScreenShare());
      _changed();
      // With the new source the old capture without the cursor has no meaning.
      _cursorShown = true;
      _shareDirect(options);
      if (oldVideo.isNotEmpty) await Future<void>.delayed(_overlap);
    }
    // Stopping any capture also stops the sound in the plugin, so where the
    // plugin takes it, the new sound starts only after the old captures are
    // gone, with a capture of its own that is not sent.
    for (final track in [...oldVideo.map((p) => p.track), oldIdle].whereType<lk.LocalVideoTrack>()) {
      track.mediaStreamTrack.onEnded = null;
    }
    for (final p in oldVideo) {
      await me.removePublishedTrack(p.sid);
    }
    await oldIdle?.stop();
    _idleScreen = null;
    await oldBare?.stop();
    _bare = null;
    if (options.mode != ScreenMode.video) {
      var sound = await StreamSound.create(source);
      lk.LocalVideoTrack? idle;
      // Without a picture the capture tells that the window is closed.
      if (sound == null || video == null) {
        await Future<void>.delayed(_release);
        final capture = _capture(source, options.quality, idle: true);
        final List<lk.LocalTrack> tracks;
        try {
          tracks = sound == null
              ? await lk.LocalVideoTrack.createScreenShareTracksWithAudio(capture)
              : [await lk.LocalVideoTrack.createScreenShareTrack(capture)];
        } catch (_) {
          await sound?.stop();
          rethrow;
        }
        idle = _idleScreen = tracks.whereType<lk.LocalVideoTrack>().first;
        sound ??= tracks.whereType<lk.LocalAudioTrack>().firstOrNull;
      }
      // Stopped or left in the meantime.
      if (video != null && !me.trackPublications.values.any((p) => p.track == video)) {
        await idle?.stop();
        await sound?.stop();
        _idleScreen = null;
        return;
      }
      if (sound != null) {
        await _publishScreenSound(me, sound);
      } else if (video == null) {
        await stopScreenShare();
        throw StateError('sound is not being captured');
      }
      if (video == null) idle?.mediaStreamTrack.onEnded = () => unawaited(stopScreenShare());
    }
    for (final p in oldSound) {
      await me.removePublishedTrack(p.sid);
    }
    _changed();
  }

  static Future<void> _publishScreenSound(lk.LocalParticipant me, lk.LocalAudioTrack sound) => me.publishAudioTrack(
    sound,
    publishOptions: const lk.AudioPublishOptions(
      name: screenSoundName,
      dtx: false,
      red: false,
      encoding: lk.AudioEncoding.presetMusicHighQualityStereo,
    ),
  );

  Future<void> _publishScreen(
    lk.LocalParticipant me,
    lk.LocalVideoTrack video,
    ScreenSource source,
    ScreenShareOptions options,
  ) async {
    final q = options.quality;
    _markScreen(video.mediaStreamTrack);
    final codec = options.serverCodec;
    // LiveKit would send such a stream open without a word.
    if (!codec.sealed) throw StateError('${codec.name} cannot be encrypted');
    await _publish(
      me.publishVideoTrack(
        video,
        publishOptions: lk.VideoPublishOptions(
          name: 'screen',
          videoCodec: codec.name,
          // No resolution layers: viewers always get full quality.
          simulcast: false,
          scalabilityMode: codec == ScreenCodec.vp9 ? 'L1T3' : null,
          backupVideoCodec: const lk.BackupVideoCodec(enabled: false),
          screenShareEncoding: lk.VideoEncoding(
            maxFramerate: q.fps,
            maxBitrate: q.bitrate,
            bitratePriority: lk.Priority.high,
          ),
          degradationPreference: q == ScreenQuality.sharp
              ? lk.DegradationPreference.maintainResolution
              : lk.DegradationPreference.balanced,
        ),
      ),
    );
    // The capture gives the screen in its native size; scale it down to the
    // chosen one.
    final area = switch (_sizeOf(source)) {
      final s? => s,
      // A phone can be turned at any moment: its longer side is the width.
      null when isAndroid => switch (PlatformDispatcher.instance.displays.firstOrNull?.size) {
        final s? => Size(s.longestSide, s.shortestSide),
        null => null,
      },
      null => null,
    };
    _screenLimit = null;
    // The card has already made it smaller.
    final small = area == null || video.mediaStreamTrack is CardScreen;
    _screenScale = small ? 1.0 : _scaleOf(area, q);
    await _fitScreen(video, q);
  }

  static double _scaleOf(Size area, ScreenQuality q) =>
      math.max(1.0, math.max(area.width / q.width, area.height / q.height));

  /// A shared window can be resized, and not everywhere the size is known before the first picture.
  Future<void> _followSize(lk.Track screen, StatEntry sent) async {
    final q = _shared?.$2.quality;
    final w = sent.number('frameWidth'), h = sent.number('frameHeight');
    if (_tuned.isRunning && _tuned.elapsed < const Duration(seconds: 3)) return;
    // On a phone the picture turns together with it, the scale stays.
    if (q == null || isAndroid || w == null || h == null || w <= 0 || h <= 0) return;
    final scale = _scaleOf(Size(w, h) * (_screenScale / (_controlled?.size ?? 1)), q);
    // A picture that WebRTC itself made smaller says nothing about the source.
    if (scale < _screenScale && sent.text('qualityLimitationReason') != 'none') return;
    if ((scale - _screenScale).abs() < 0.02 * _screenScale) return;
    _screenScale = scale;
    _shareDirect();
    await _fitScreen(screen);
  }

  double _screenScale = 1;

  /// How the stream is sent now, also through the server.
  DirectMedia _media(ScreenShareOptions options, {rtc.MediaStreamTrack? video, rtc.MediaStreamTrack? sound}) =>
      DirectMedia(
        video: video,
        sound: sound,
        options: options,
        scale: _screenScale / (_controlled?.size ?? 1),
        controlled: _controlled,
      );

  /// See [limitScreen]; `null`: as chosen.
  int? _screenLimit;

  @override
  int? get screenSpeed {
    final options = _shared?.$2;
    return options == null || options.mode == ScreenMode.sound ? null : _media(options).bitrate ~/ 1000;
  }

  lk.Track? get _ownScreen => switch (_room?.localParticipant) {
    final me? => _publication(me, lk.TrackSource.screenShareVideo)?.track,
    null => null,
  };

  @override
  Future<void> limitScreen(int kbps) {
    _screenLimit = kbps;
    return _fitScreen(_ownScreen);
  }

  @override
  Future<List<ScreenWay>> screenWays() async {
    final track = _ownScreen;
    final full = screenSpeed;
    if (track == null || full == null) return const [];
    final ways = [
      // Every connection has a limit of its own; the one to the server counts while someone watches.
      if (track.sender case final sender?) (null, sender.getStats(), _screenLimit ?? full),
      for (final MapEntry(key: who, value: peer) in _direct.outgoing.entries) (who, peer.stats(), full),
    ];
    final out = <ScreenWay>[];
    for (final (to, reports, limit) in ways) {
      String? why;
      double? room, ping, loss;
      var sends = false;
      for (final e in await _entries(reports)) {
        final video = (e.text('kind') ?? e.text('mediaType')) != 'audio';
        if (e.type == 'outbound-rtp' && video) {
          sends = (e.number('framesPerSecond') ?? 0) > 0;
          why = e.text('qualityLimitationReason');
          if (sends) await _followSize(track, e);
        }
        if (e.type == 'remote-inbound-rtp' && video) loss = e.number('fractionLost') ?? loss;
        if (e.type == 'candidate-pair') {
          room = e.number('availableOutgoingBitrate') ?? room;
          if (e.text('state') == 'succeeded' && e.text('nominated') != 'false') {
            ping = e.number('currentRoundTripTime') ?? ping;
          }
        }
      }
      if (!sends) continue;
      // WebRTC also says so when the chosen speed itself is small for the size of the picture.
      if (why == 'none' || why == 'bandwidth' && (room ?? 0) > 0.8 * 1000 * limit) why = null;
      out.add(
        ScreenWay(
          to: to,
          why: why,
          room: room == null ? null : room ~/ 1000,
          ping: ping == null ? null : (ping * 1000).round(),
          loss: loss == null ? null : loss * 100,
        ),
      );
    }
    return out;
  }

  @override
  Future<ScreenArrival?> screenArrival(String identity) async {
    final track = _video(identity, lk.TrackSource.screenShareVideo);
    if (track == null) return null;
    ScreenArrival? found;
    int? ping;
    for (final e in await _reports(track, local: false)) {
      int whole(String key) => (e.number(key) ?? 0).round();
      if (e.type == 'inbound-rtp') {
        found = ScreenArrival(
          id: e.id,
          packets: whole('packetsReceived'),
          lost: whole('packetsLost'),
          bytes: whole('bytesReceived'),
        );
      } else if (e.type == 'candidate-pair' && e.text('state') == 'succeeded' && e.text('nominated') != 'false') {
        if (e.number('currentRoundTripTime') case final t?) ping = (t * 1000).round();
      }
    }
    return found == null
        ? null
        : ScreenArrival(id: found.id, packets: found.packets, lost: found.lost, bytes: found.bytes, ping: ping);
  }

  /// The size and the speed. LiveKit does not know the scale and loses it when it publishes the stream anew after a break.
  Future<void> _fitScreen(lk.Track? video, [ScreenQuality? quality]) async {
    final sender = video?.sender;
    if (sender == null) return;
    final params = RtcPeer.changeable(sender);
    final shared = _shared?.$2;
    final media = _media(quality == null ? shared ?? const ScreenShareOptions() : ScreenShareOptions(quality: quality));
    for (final e in params.encodings ?? const <rtc.RTCRtpEncoding>[]) {
      e.scaleResolutionDownBy = media.scale;
      if ((_screenLimit ?? screenSpeed) case final kbps?) e.maxBitrate = kbps * 1000;
      if (shared != null || quality != null) e.maxFramerate = media.fps;
    }
    params.degradationPreference = media.gives;
    if (!await sender.setParameters(params)) appLog.add('Stream', 'the size and the speed are refused');
  }

  @override
  Future<void> setScreenPart({bool? video, bool? sound}) async {
    final me = _room?.localParticipant;
    if (me == null) return;
    Future<void> part(lk.TrackSource source, bool? on) async {
      final pub = _publication(me, source);
      if (on == null || pub is! lk.LocalTrackPublication) return;
      // The capture keeps running: it returns at once, without choosing the
      // screen again.
      on ? await pub.unmute(stopOnMute: false) : await pub.mute(stopOnMute: false);
      if (source == lk.TrackSource.screenShareVideo) _bare?.mediaStreamTrack.enabled = on;
    }

    await part(lk.TrackSource.screenShareVideo, video);
    await part(lk.TrackSource.screenShareAudio, sound);
    _changed();
  }

  lk.AudioTrack? _screenSound(String identity) => switch (_participant(identity)) {
    final p? => _screenTrack(p, lk.TrackSource.screenShareAudio) as lk.AudioTrack?,
    null => null,
  };

  @override
  String? screenSoundId(String identity) => _screenSound(identity)?.mediaStreamTrack.id;

  @override
  Stream<List<double>>? screenLevels(String identity) {
    final track = _screenSound(identity);
    if (track == null) return null;
    late final StreamController<List<double>> out;
    lk.AudioVisualizer? meter;
    out = StreamController<List<double>>(
      onListen: () async {
        final m = meter = lk.createVisualizer(
          track,
          options: const lk.AudioVisualizerOptions(centeredBands: false, barCount: 12),
        );
        m.events.listen((e) {
          if (!out.isClosed) out.add([for (final Object? v in e.event) v is num ? v.toDouble().clamp(0.0, 1.0) : 0.0]);
        });
        try {
          await m.start();
        } catch (_) {
          // The system cannot do it: the equalizer simply stands still.
        }
      },
      onCancel: () async {
        final m = meter;
        if (m == null) return;
        try {
          await m.stop();
        } catch (_) {
          // The track is gone.
        }
        await m.dispose();
      },
    );
    return out.stream;
  }

  @override
  Future<void> stopScreenShare() async {
    final me = _room?.localParticipant;
    for (final source in const [lk.TrackSource.screenShareAudio, lk.TrackSource.screenShareVideo]) {
      if (me == null) break;
      for (final pub in _publications(me, source).toList()) {
        await me.removePublishedTrack(pub.sid);
      }
    }
    _direct.share(null);
    await _dropCaptures();
    _changed();
  }

  /// Captures that the call library does not know about.
  Future<void> _dropCaptures() async {
    final own = [_idleScreen, _bare];
    _idleScreen = _bare = null;
    _shared = null;
    _size?.stop();
    _size = null;
    _cursorShown = true;
    _controlled = null;
    for (final track in own) {
      await track?.stop();
    }
  }

  @override
  Future<void> setMicrophone(bool on) async {
    // First of all: nothing may get out past the microphone that is off.
    if (!on) _stereo?.play(false);
    if (_room?.localParticipant case final me? when !_closed) await _publish(me.setMicrophoneEnabled(on));
    _applyPlace();
    _changed();
  }

  // --- the voice from a chosen place ---

  VoicePlace? _place;
  StereoVoice? _stereo;

  /// A track cannot be made here or failed to: not tried again in this call.
  bool _noStereo = !isWindows;
  Future<void> _stereoWork = Future.value();
  static const _stereoSubscribing = Duration(milliseconds: 700);

  @override
  Future<bool> setVoicePlace(VoicePlace? place) async {
    if (_noStereo) return false;
    if (place != null) StereoVoice.place(place);
    // Moving around needs nothing else.
    final turned = (place == null) != (_place == null);
    _place = place;
    if (turned) {
      _applyPlace();
      await _stereoWork;
    }
    return !_noStereo;
  }

  bool get _micLive => switch (_room?.localParticipant) {
    final me? when !_closed => me.isMicrophoneEnabled(),
    _ => false,
  };

  /// Brings the stereo track in line with what is asked for and with the microphone.
  void _applyPlace() {
    if (_place == null || !_micLive) _stereo?.play(false);
    if (_noStereo) return;
    _stereoWork = _stereoWork.then((_) => _applyPlaceNow()).catchError((Object e) async {
      appLog.error('Call (the voice in stereo)', e);
      _noStereo = true;
      await _dropStereo();
    });
  }

  Future<void> _applyPlaceNow() async {
    final me = _closed ? null : _room?.localParticipant;
    if (me == null || _place == null) return _dropStereo();
    if (_stereo == null) {
      // A track nobody hears is not needed until the microphone is on.
      if (!_micLive) return;
      final voice = _stereo = await StereoVoice.create();
      if (voice == null) {
        _noStereo = true;
        return appLog.add('Call', 'the voice cannot be sent in stereo');
      }
      await _publish(voice.publish(me));
      await Future.any([Future<void>.delayed(_stereoSubscribing), _hungUp.future]);
    }
    _stereo?.play(_place != null && _micLive);
  }

  Future<void> _dropStereo() async {
    final voice = _stereo;
    _stereo = null;
    await voice?.close(_closed ? null : _room?.localParticipant);
  }

  /// How long to wait before each attempt to open the camera.
  static const _cameraWaits = [Duration.zero, Duration(milliseconds: 400), Duration(seconds: 1)];

  /// Windows gives a camera to one owner at a time and frees it a moment after it was let go; some
  /// cameras cannot give the chosen quality, so the last attempt asks for the ordinary one.
  Future<lk.LocalVideoTrack> _openCamera(String? device, CameraQuality quality) async {
    for (final (i, wait) in _cameraWaits.indexed) {
      if (wait > Duration.zero) await Future<void>.delayed(wait);
      final last = i == _cameraWaits.length - 1;
      try {
        return await lk.LocalVideoTrack.createCameraTrack(
          lk.CameraCaptureOptions(deviceId: device, params: _cameraParams[last ? CameraQuality.p720 : quality]!),
        );
      } catch (e) {
        appLog.error('Camera, attempt ${i + 1}', e);
        if (last || _closed) throw CameraUnavailable(e);
      }
    }
    throw StateError('unreachable');
  }

  @override
  Future<void> setCamera(
    bool on, {
    String device = '',
    CameraQuality quality = CameraQuality.p720,
    bool mirror = true,
  }) async {
    final me = _room?.localParticipant;
    if (me == null) return;
    _mirror = mirror;
    if (on) {
      final present = device.isNotEmpty && (await systemMediaDevices()).any((d) => d.id == device);
      if (_closed) return;
      if (_publication(me, lk.TrackSource.camera) != null) return;
      final track = await _openCamera(present ? device : null, quality);
      try {
        // Hung up while the camera was opening.
        if (_closed) {
          await track.stop();
          return;
        }
        await _publish(me.publishVideoTrack(track));
      } catch (_) {
        await track.stop();
        rethrow;
      }
    } else if (_publication(me, lk.TrackSource.camera) case final pub?) {
      // Completely, not just "without the picture": next time the quality may
      // differ.
      await me.removePublishedTrack(pub.sid);
    }
    _changed();
  }

  @override
  Future<void> disconnect() async {
    _closed = true;
    _stereo?.play(false);
    if (!_hungUp.isCompleted) _hungUp.complete();
    _meter?.cancel();
    if (_listened.isNotEmpty) voices.voicesWatch(tracks: _listened = const []);
    _watchdog?.cancel();
    _speakerSoon?.cancel();
    await _speakerChanges?.cancel();
    _direct.close();
    _directVoices.close();
    _softStart.stop();
    _meter = _watchdog = null;
    final unused = _microphone;
    _microphone = null;
    await unused?.stop();
    await _dropCaptures();
    try {
      await _publishing?.timeout(_publishingWait);
    } catch (_) {
      // Its own error goes to whoever started it.
    }
    await _listener?.dispose();
    await _previews?.cancel();
    _previews = null;
    for (final s in _sourceChanges ?? const <StreamSubscription<rtc.DesktopCapturerSource>>[]) {
      await s.cancel();
    }
    _sourceChanges = null;
    screenPreviews.value = const {};
    await _room?.disconnect();
    // The connection does not hold the track any more.
    _applyPlace();
    await _stereoWork;
    await _room?.dispose();
    _room = null;
    await _changes.close();
    await _data.close();
    await _directOut.close();
  }

  EngineParticipant _of(lk.Participant p, {bool local = false}) => EngineParticipant(
    identity: p.identity,
    speaking: _metered ? _speaking.contains(p.identity) : p.isSpeaking,
    micOn: p.isMicrophoneEnabled(),
    cameraOn: p.isCameraEnabled(),
    screenOn: _live(p, lk.TrackSource.screenShareVideo),
    screenSound: _live(p, lk.TrackSource.screenShareAudio),
    watching: local || _watching[p.identity] == ScreenWatch.full,
    listening:
        !local &&
        _live(p, lk.TrackSource.screenShareAudio) &&
        (_live(p, lk.TrackSource.screenShareVideo)
            ? _watching[p.identity] == ScreenWatch.sound
            : _watching[p.identity] != ScreenWatch.off),
    local: local,
    quality: _quality(p),
    directWay: _direct.offers(p.identity),
    direct: _direct.up(p.identity),
  );

  @override
  List<EngineParticipant> get participants {
    final room = _room;
    if (room == null) return const [];
    return [
      if (room.localParticipant case final me?) _of(me, local: true),
      for (final p in room.remoteParticipants.values) _of(p),
    ];
  }

  lk.Participant? _participant(String identity) {
    final room = _room;
    if (room == null) return null;
    return room.localParticipant?.identity == identity
        ? room.localParticipant
        : room.remoteParticipants.values.where((r) => r.identity == identity).firstOrNull;
  }

  lk.VideoTrack? _video(String identity, lk.TrackSource source) => switch (_participant(identity)) {
    final p? => _screenTrack(p, source) as lk.VideoTrack?,
    null => null,
  };

  Widget? _camera(String identity, {required bool mirror}) {
    final track = _video(identity, lk.TrackSource.camera);
    if (track == null) return null;
    final view = _TrackView(
      key: ValueKey(track.sid),
      engine: this,
      identity: identity,
      track: track,
      fit: lk.VideoViewFit.cover,
      mirrorMode: mirror ? lk.VideoViewMirrorMode.mirror : lk.VideoViewMirrorMode.off,
    );
    // The library zooms the own camera itself, but knows only the lens that is on.
    return identity == _room?.localParticipant?.identity ? IgnorePointer(child: view) : view;
  }

  @override
  Widget? videoOf(String identity) {
    final mine = identity == _room?.localParticipant?.identity;
    return _camera(identity, mirror: mine && _mirror);
  }

  bool _mirror = true;

  @override
  void setMirror(bool on) {
    if (_mirror == on) return;
    _mirror = on;
    _changed();
  }

  @override
  String? get cameraTrack => switch (_room?.localParticipant?.identity) {
    final me? => _video(me, lk.TrackSource.camera)?.mediaStreamTrack.id,
    null => null,
  };

  @override
  Widget? screenOf(String identity, {Widget? over}) => switch (_video(identity, lk.TrackSource.screenShareVideo)) {
    null => null,
    final track when isDesktop && track is lk.LocalVideoTrack => OwnScreen(
      key: ValueKey(track.sid),
      track: track,
      over: over,
    ),
    // The direct track has no number of the server.
    final track => _TrackView(
      key: ValueKey(track.sid ?? track.mediaStreamTrack.id),
      engine: this,
      identity: identity,
      track: track,
      over: over,
    ),
  };

  String? _keptScreen;

  @override
  void keepScreen(String? identity) {
    _keptScreen = identity;
    _pauseUnseen();
  }

  /// Everything that shows someone's video now.
  final _views = <_TrackViewState>{};

  /// Videos paused here at least once. LiveKit itself pauses what has no view at all, but after the
  /// first order from outside it leaves the video to us for good.
  final _managed = <lk.RemoteTrackPublication>{};
  Timer? _pausing;

  /// The server does not send a video that only hidden windows show. It returns at once and stops
  /// a moment later: views move from place to place, and a quick look at the desktop is nothing.
  void _pauseUnseen({bool now = false}) {
    var later = false;
    for (final p in _room?.remoteParticipants.values ?? const <lk.RemoteParticipant>[]) {
      for (final pub in p.videoTrackPublications) {
        final track = pub.track;
        if (track == null) continue;
        final views = _views.where((v) => v.widget.track == track);
        final seen = views.any((v) => v.windowSeen);
        final kept = pub.source == lk.TrackSource.screenShareVideo && _keptScreen == p.identity;
        if (!_managed.contains(pub) && !kept && (seen || views.isEmpty)) continue;
        if (seen || kept) {
          _managed.add(pub);
          unawaited(pub.enable());
        } else if (now) {
          _managed.add(pub);
          unawaited(pub.disable());
        } else {
          later = true;
        }
      }
    }
    for (final p in _room?.remoteParticipants.values ?? const <lk.RemoteParticipant>[]) {
      final track = _direct.stream(p.identity)?.video;
      if (track == null) continue;
      final seen = _views.any((v) => v.widget.track == track && v.windowSeen) || _keptScreen == p.identity;
      if (seen || now) {
        _direct.show(p.identity, seen);
      } else {
        later = true;
      }
    }
    if (later) {
      _pausing ??= Timer(const Duration(seconds: 1), () {
        _pausing = null;
        _pauseUnseen(now: true);
      });
    }
  }

  @override
  ScreenTracks? screenTracks(String identity) {
    final video = _video(identity, lk.TrackSource.screenShareVideo)?.mediaStreamTrack.id;
    if (video == null) return null;
    return ScreenTracks(video, sound: _screenSound(identity)?.mediaStreamTrack.id);
  }

  @override
  String? voiceTrack(String identity) => switch (_participant(identity)) {
    final p? => _voice(p)?.track?.mediaStreamTrack.id,
    null => null,
  };

  @override
  Future<Uint8List?> captureScreen(String identity) async {
    final track = _video(identity, lk.TrackSource.screenShareVideo);
    if (track == null) return null;
    try {
      return (await track.mediaStreamTrack.captureFrame()).asUint8List();
    } catch (_) {
      return null;
    }
  }
}

/// A video of a participant and a layer of drawings exactly over its picture.
class _TrackView extends StatefulWidget {
  const _TrackView({
    super.key,
    required this.engine,
    required this.identity,
    required this.track,
    this.fit = lk.VideoViewFit.contain,
    this.mirrorMode = lk.VideoViewMirrorMode.off,
    this.over,
  });

  final LiveKitEngine engine;
  final String identity;
  final lk.VideoTrack track;
  final lk.VideoViewFit fit;
  final lk.VideoViewMirrorMode mirrorMode;
  final Widget? over;

  @override
  State<_TrackView> createState() => _TrackViewState();
}

class _TrackViewState extends State<_TrackView> with WindowSeen {
  final _renderer = rtc.RTCVideoRenderer();
  late final Future<void> _ready = _renderer.initialize();

  @override
  void initState() {
    super.initState();
    widget.engine._views.add(this);
    widget.engine._pauseUnseen();
  }

  @override
  void dispose() {
    widget.engine._views.remove(this);
    widget.engine._pauseUnseen();
    unawaited(_ready.whenComplete(_renderer.dispose));
    super.dispose();
  }

  /// Every frame given to the picture makes the video card draw the window, even a hidden one.
  @override
  void onWindowSeen(bool seen) {
    widget.engine._pauseUnseen();
    unawaited(
      _ready.then((_) {
        if (mounted) _renderer.srcObject = windowSeen ? widget.track.mediaStream : null;
      }),
    );
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _ready,
    builder: (context, ready) {
      if (ready.connectionState != ConnectionState.done || ready.hasError) return const SizedBox.expand();
      final video = lk.VideoTrackRenderer(
        widget.track,
        cachedRenderer: _renderer,
        fit: widget.fit,
        mirrorMode: widget.mirrorMode,
      );
      final over = widget.over;
      if (over == null) return video;
      return Stack(
        fit: StackFit.expand,
        children: [
          video,
          ValueListenableBuilder(
            valueListenable: _renderer,
            builder: (_, video, child) => video.width == 0 || video.height == 0
                ? const SizedBox.shrink()
                : Center(
                    child: AspectRatio(aspectRatio: video.aspectRatio, child: child),
                  ),
            child: over,
          ),
        ],
      );
    },
  );
}
