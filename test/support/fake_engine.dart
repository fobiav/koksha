// Fake sound and video of a call: calls are recorded in fields.

import 'dart:async';
import 'dart:typed_data';

import 'package:koksha/core/calls/calls.dart';
import 'package:koksha/core/calls/voice_place.dart';
import 'package:koksha/core/sound/sounds.dart';
import 'package:material_ui/material_ui.dart';

class FakeEngine implements CallEngine {
  Uint8List? connectedKey;
  final keys = <(List<int>, int)>[];
  bool connected = false;
  bool? connectedMic;

  /// The connection cannot be made.
  Object? connectError;

  /// The connection waits for this.
  Completer<void>? connecting;
  @override
  bool lost = false;
  final _changes = StreamController<void>.broadcast();

  MicProcessing? mic;
  CallDevices? devices;

  @override
  Future<void> setDevices(CallDevices devices) async => this.devices = devices;
  ScreenSource? sharing;
  ScreenShareOptions? shareOptions;
  (bool?, bool?)? sharePart;
  final levels = <String, Stream<List<double>>>{};

  @override
  bool get sharingScreen => sharing != null || people.any((p) => p.local && (p.screenOn || p.screenSound));

  @override
  Future<Set<ScreenCodec>> screenCodecs() async => {ScreenCodec.vp9, ScreenCodec.h264, ScreenCodec.vp8};

  @override
  Future<void> setScreenPart({bool? video, bool? sound}) async => sharePart = (video, sound);

  @override
  String? screenSoundId(String identity) => levels.containsKey(identity) ? identity : null;

  @override
  Stream<List<double>>? screenLevels(String identity) => levels[identity];

  @override
  Future<void> prepare({
    MicProcessing mic = const MicProcessing(),
    bool micOn = true,
    CallDevices devices = const CallDevices(),
  }) async {
    this.devices = devices;
    this.mic = mic;
    connectedMic = micOn;
  }

  @override
  Future<void> connect({required String url, required String token, Uint8List? key, int keyIndex = 0}) async {
    await connecting?.future;
    if (connectError case final e?) throw e;
    connected = true;
    connectedKey = key;
  }

  /// The microphone does not open.
  Object? micError;

  @override
  Future<void> openMicrophone() async {
    if (micError case final e?) throw e;
  }

  VoicePlace? place;

  @override
  Future<bool> setVoicePlace(VoicePlace? place) async {
    this.place = place;
    return true;
  }

  @override
  Future<void> setMicProcessing(MicProcessing mic) async => this.mic = mic;

  @override
  final ValueNotifier<Map<String, Uint8List>> screenPreviews = ValueNotifier(const {});

  /// Sources whose picture was asked for.
  final askedPreviews = <String>[];

  @override
  Future<void> refreshScreenPreview(String id) async => askedPreviews.add(id);

  @override
  Future<List<ScreenSource>> screenSources() async => sources;

  List<ScreenSource> sources = const [
    ScreenSource(id: '1', name: 'Screen 1', window: false),
    ScreenSource(id: '42', name: 'Browser', window: true),
  ];

  @override
  Future<List<ScreenSource>> refreshScreenSources() async => sources;

  final openedWindows = <String>[];

  @override
  Future<void> openWindow(ScreenSource source) async => openedWindows.add(source.id);

  @override
  Future<void> startScreenShare(ScreenSource source, ScreenShareOptions options) async {
    sharing = source;
    shareOptions = options;
  }

  bool screenAllowed = true;

  @override
  Future<bool> askScreen() async => screenAllowed;

  @override
  Future<void> stopScreenShare() async => sharing = null;

  @override
  Widget? screenOf(String identity, {Widget? over}) => over;

  String? keptScreen;

  @override
  void keepScreen(String? identity) => keptScreen = identity;

  @override
  ScreenTracks? screenTracks(String identity) => ScreenTracks('v:$identity', sound: 'a:$identity');

  @override
  String? voiceTrack(String identity) => 'mic:$identity';

  @override
  Future<Uint8List?> captureScreen(String identity) async => null;

  @override
  Future<void> setKey(Uint8List key, int index) async => keys.add((key, index));

  @override
  Future<void> setMicrophone(bool on) async => mics.add(on);

  final mics = <bool>[];
  bool deafened = false;

  @override
  Future<void> setDeafened(bool on) async => deafened = on;

  final sent = <(String, Uint8List)>[];
  final _data = StreamController<EngineData>.broadcast();

  @override
  Future<void> sendData(String topic, Uint8List data, {bool fast = false, String? to}) async {
    sent.add((topic, data));
    if (fast) sentFast.add(data);
  }

  /// Those of [sent] that may be lost.
  final sentFast = <Uint8List>[];

  bool screenCursor = true;

  bool? directAllowed;
  final direct = StreamController<DirectMessage>.broadcast();
  final directHeard = <(String, Map<String, Object?>)>[];

  @override
  Set<String> directViewers = const {};

  @override
  void allowDirect(bool on, {required List<String> stun, bool voices = false}) {
    directAllowed = on;
    directVoicesAllowed = voices;
  }

  bool? directVoicesAllowed;

  @override
  void directMessage(String from, String topic, Map<String, Object?> message) => directHeard.add((from, message));

  @override
  Stream<DirectMessage> get directMessages => direct.stream;

  int? speed;
  List<ScreenWay> ways = const [];
  final arrivals = <String, ScreenArrival>{};
  final limits = <int>[];

  @override
  int? get screenSpeed => speed;

  @override
  Future<void> limitScreen(int kbps) async => limits.add(kbps);

  @override
  Future<List<ScreenWay>> screenWays() async => ways;

  @override
  void leaveDirect(String identity) => leftDirect.add(identity);
  final leftDirect = <String>[];

  @override
  Future<ScreenArrival?> screenArrival(String identity) async => arrivals[identity];

  ScreenTuning? screenControlled;

  @override
  Future<void> setScreenControlled(ScreenTuning? tuning) async => screenControlled = tuning;

  @override
  Future<void> setScreenCursor(bool shown) async => screenCursor = shown;

  @override
  Stream<EngineData> get data => _data.stream;

  void receive(String identity, String topic, Uint8List data) =>
      _data.add(EngineData(identity: identity, topic: topic, data: data));

  Set<String> silenced = const {};
  CallStats? callStats;

  @override
  Future<void> setSilenced(Set<String> users) async => silenced = users;

  @override
  Future<CallStats?> stats() async => callStats;

  /// By the identity of the sharer.
  final streamsStats = <String, CallStats? Function()>{};

  @override
  Future<CallStats?> streamStats(String identity) async => streamsStats[identity]?.call();

  final volumes = <String, double>{};
  @override
  final watched = <String, ScreenWatch>{};

  double master = 1;

  @override
  Future<void> setMasterVolume(double volume) async => master = volume;

  @override
  Future<void> setVolume(String user, double volume, {bool screen = false}) async =>
      volumes[screen ? 'screen:$user' : user] = volume;

  @override
  Future<void> watchScreen(String identity, ScreenWatch mode) async => watched[identity] = mode;

  @override
  Future<void> setCamera(
    bool on, {
    String device = '',
    CameraQuality quality = CameraQuality.p720,
    bool mirror = true,
  }) async => camera = on ? quality : null;

  CameraQuality? camera;

  @override
  Future<void> disconnect() async => connected = false;

  List<EngineParticipant> people = const [];

  @override
  List<EngineParticipant> get participants => [
    for (final p in people)
      EngineParticipant(
        identity: p.identity,
        screenOn: p.screenOn,
        screenSound: p.screenSound,
        micOn: p.micOn,
        cameraOn: p.cameraOn,
        speaking: p.speaking,
        local: p.local,
        quality: p.quality,
        directWay: p.directWay,
        direct: p.direct,
        watching: p.local || watched[p.identity] == ScreenWatch.full,
        listening:
            !p.local &&
            p.screenSound &&
            (p.screenOn ? watched[p.identity] == ScreenWatch.sound : watched[p.identity] != ScreenWatch.off),
      ),
  ];

  @override
  Stream<void> get changes => _changes.stream;

  void changesForTest() => _changes.add(null);

  @override
  bool get disconnected => lost;

  final mirrors = <bool>[];

  @override
  void setMirror(bool on) => mirrors.add(on);

  @override
  String? get cameraTrack => 'camera';

  @override
  Widget? videoOf(String identity) => null;
}

/// A "cipher" for tests: the first key byte goes in front, without it the data
/// does not open.
class FakeCipher implements CallCipher {
  @override
  Uint8List seal(Uint8List key, Uint8List plain) => Uint8List.fromList([key.first, ...plain]);

  @override
  Uint8List open(Uint8List key, Uint8List data) {
    if (data.isEmpty || data.first != key.first) throw StateError('wrong key');
    return data.sublist(1);
  }

  @override
  List<String> code(Uint8List key) => const ['🐶', '🐱', '🐭', '🐹', '🐰'];
}

class FakeSounds implements SoundPlayer {
  final played = <AppSound>[];
  final looping = <AppSound>{};
  int starts = 0;

  @override
  void play(AppSound sound) => played.add(sound);

  @override
  void preview(AppSound sound) => played.add(sound);

  @override
  void loop(AppSound sound, bool on) {
    if (on) starts++;
    on ? looping.add(sound) : looping.remove(sound);
  }
}

class FakeRecorder implements CallRecorder {
  String? path;
  bool? mic;
  int stops = 0;
  (String path, ScreenTracks tracks, ScreenSource? source)? stream;

  @override
  bool get supported => true;

  @override
  Future<void> startStream(String path, ScreenTracks tracks, {ScreenSource? source, required bool mic}) async {
    stream = (path, tracks, source);
    this.mic = mic;
  }

  @override
  Future<void> stopStream() async => stream = null;

  @override
  Future<void> startCall(String path, {required bool mic}) async {
    this.path = path;
    this.mic = mic;
  }

  /// Voices in the recording of a stream.
  Set<String> voices = {};

  @override
  void setVoices(Set<String> tracks) => voices = tracks;

  @override
  void setMic(bool on) => mic = on;

  @override
  Future<void> stopCall() async => stops++;
}

class FakeCameraPreview implements CameraPreview {
  String? device;

  @override
  Future<void> start(String device) async => this.device = device;

  @override
  Future<void> flip() async => device = '$device turned';

  @override
  Widget? view({required bool mirror, bool cover = false}) => Text('camera $device, mirror $mirror');

  @override
  String? get trackId => device;

  @override
  Future<void> stop() async => device = null;
}
