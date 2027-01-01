// Call media: connection to LiveKit, microphone, camera, encryption key. Other
// code sees only [CallEngine]; LiveKit lives in `livekit_engine.dart`, tests
// use a fake.

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart' show Widget;

import '../settings/setting.dart' show MediaKind;
import 'call_stats.dart';
import 'voice_place.dart';

export 'call_stats.dart' show CallStats, LinkQuality, VideoStats;

/// A call participant as seen by the media layer.
class EngineParticipant {
  const EngineParticipant({
    required this.identity,
    this.speaking = false,
    this.micOn = false,
    this.cameraOn = false,
    this.screenOn = false,
    this.screenSound = false,
    this.watching = false,
    this.listening = false,
    this.local = false,
    this.quality = LinkQuality.unknown,
    this.directWay = false,
    this.direct = false,
  });

  /// `address|device`.
  final String identity;
  final bool speaking;
  final bool micOn;
  final bool cameraOn;

  /// Shares a screen or window (the picture).
  final bool screenOn;

  /// Sends the sound of the stream.
  final bool screenSound;

  /// Shares sound only.
  bool get soundOnly => screenSound && !screenOn;

  /// I am watching their screen (a stream is loaded only after "Watch").
  final bool watching;

  /// I do not receive the picture but hear the sound.
  final bool listening;
  final bool local;

  /// Their connection to the call server.
  final LinkQuality quality;

  /// Their stream can be watched directly, past the call server.
  final bool directWay;

  /// It comes to me directly now.
  final bool direct;

  String get user => identity.split('|').first;
}

/// What I receive from someone's stream: nothing, sound only or everything.
enum ScreenWatch { off, sound, full }

/// Whose cursor the controller sees over the picture.
enum ControlCursor {
  /// Mine, without the delay of the picture; theirs is taken out of it.
  mine,

  /// Of the computer I control, as it is in the picture; mine is hidden.
  theirs,
  both,
}

/// What to share: the screen with sound, without it, or sound alone.
enum ScreenMode { both, video, sound }

/// What matters more when sharing a screen.
enum ScreenQuality {
  sharp(width: 2560, height: 1440, fps: 30, bitrate: 6000000),
  smooth(width: 1920, height: 1080, fps: 60, bitrate: 8000000),
  economy(width: 1280, height: 720, fps: 30, bitrate: 1500000);

  const ScreenQuality({required this.width, required this.height, required this.fps, required this.bitrate});

  /// A bigger picture is scaled down, a smaller one is sent as is.
  final int width;
  final int height;
  final int fps;
  final int bitrate;
}

/// How the own stream is sent while somebody controls the screen: for them the delay matters more
/// than an even picture. What is not said stays as chosen for the stream.
@immutable
class ScreenTuning {
  const ScreenTuning({this.kbps, this.fps, this.size = 1, this.keepSize = true, this.even = false});

  /// The highest speed.
  final int? kbps;

  /// No more frames than that; the capture itself does not change.
  final int? fps;

  /// Part of the usual width and height.
  final double size;

  /// What stays when the network or the computer does not keep up: the size or the number of frames.
  final bool keepSize;

  /// Frames are stretched over the time until the next one instead of being sent at once.
  final bool even;

  @override
  bool operator ==(Object other) =>
      other is ScreenTuning &&
      other.kbps == kbps &&
      other.fps == fps &&
      other.size == size &&
      other.keepSize == keepSize &&
      other.even == even;

  @override
  int get hashCode => Object.hash(kbps, fps, size, keepSize, even);
}

/// What a direct connection says to another participant or, without [to], to all.
typedef DirectMessage = ({String topic, String? to, Map<String, Object?> message});

/// How to compress the shared screen.
enum ScreenCodec {
  /// H.264 on the video card when it has an encoder, otherwise the best of the rest.
  auto(''),
  vp9('VP9'),
  av1('AV1', sealed: false),
  h264('H.264'),
  vp8('VP8');

  const ScreenCodec(this.label, {this.sealed = true});

  final String label;

  /// LiveKit can encrypt its frames. The others never go through the call server: it would see them.
  final bool sealed;
}

class ScreenShareOptions {
  const ScreenShareOptions({
    this.mode = ScreenMode.both,
    this.quality = ScreenQuality.smooth,
    this.codec = ScreenCodec.auto,
    ScreenCodec? serverCodec,
    this.direct = false,
  }) : serverCodec = serverCodec ?? codec;

  final ScreenMode mode;
  final ScreenQuality quality;

  /// The engine gets a real one, never [ScreenCodec.auto].
  final ScreenCodec codec;

  /// What the call server gets, always a [ScreenCodec.sealed] one.
  final ScreenCodec serverCodec;

  /// To every viewer straight, past the call server, where a connection is possible.
  final bool direct;
}

/// Height of the camera picture.
enum CameraQuality { p480, p720, p1080 }

/// Camera preview before turning it on: only I see it.
/// The camera did not open: unplugged or taken by another program.
class CameraUnavailable implements Exception {
  const CameraUnavailable(this.cause);

  final Object cause;

  @override
  String toString() => 'the camera did not open: $cause';
}

/// Turning on and off go one after another: after [stop] the camera is free.
abstract interface class CameraPreview {
  /// Turn on camera [device] (empty means default); the previous one is turned
  /// off.
  Future<void> start(String device);

  /// The other side of a phone: front or back.
  Future<void> flip();

  /// [cover]: fills the place, what does not fit is cut. Only the front camera
  /// of a phone is seen like in a [mirror].
  Widget? view({required bool mirror, bool cover = false});

  /// The track of the picture, for a recording; `null`: the camera is off.
  String? get trackId;

  Future<void> stop();
}

/// What the media library does to the microphone; the rest the app does itself (`microphone.dart`).
class MicProcessing {
  const MicProcessing({this.noiseSuppression = false, this.echoCancellation = true});

  final bool noiseSuppression;
  final bool echoCancellation;

  @override
  bool operator ==(Object other) =>
      other is MicProcessing &&
      other.noiseSuppression == noiseSuppression &&
      other.echoCancellation == echoCancellation;

  @override
  int get hashCode => Object.hash(noiseSuppression, echoCancellation);
}

/// A system device: microphone, speakers or camera.
class MediaDeviceInfo {
  const MediaDeviceInfo({required this.id, required this.name, required this.kind});

  final String id;
  final String name;
  final MediaKind kind;
}

/// Chosen call devices; empty means default.
class CallDevices {
  const CallDevices({this.microphone = '', this.speaker = '', this.camera = ''});

  final String microphone;
  final String speaker;
  final String camera;

  @override
  bool operator ==(Object other) =>
      other is CallDevices && other.microphone == microphone && other.speaker == speaker && other.camera == camera;

  @override
  int get hashCode => Object.hash(microphone, speaker, camera);
}

/// What can be shared: a screen or a window.
class ScreenSource {
  const ScreenSource({required this.id, required this.name, required this.window, this.minimized = false});

  final String id;
  final String name;

  /// A window (otherwise a whole screen).
  final bool window;

  /// Has to be opened before it is shared, see [CallEngine.openWindow].
  final bool minimized;
}

/// A participant's message on the call data channel.
class EngineData {
  const EngineData({required this.identity, required this.topic, required this.data});

  /// `address|device` of the sender.
  final String identity;
  final String topic;
  final Uint8List data;
}

/// What has come of someone's stream, in totals.
class ScreenArrival {
  const ScreenArrival({required this.id, required this.packets, required this.lost, required this.bytes, this.ping});

  /// The track: another one starts counting anew.
  final String id;
  final int packets;
  final int lost;
  final int bytes;

  /// Ms.
  final int? ping;
}

/// One way of the own stream: to the call server or straight to a viewer.
class ScreenWay {
  const ScreenWay({this.to, this.why, this.room, this.ping, this.loss});

  /// Null: the call server.
  final String? to;

  /// Why less is sent than chosen, as WebRTC says: `cpu`, `bandwidth`; `null`: it is not.
  final String? why;

  /// What fits there as WebRTC sees it, kbit/s.
  final int? room;

  /// Ms.
  final int? ping;

  /// Percent.
  final double? loss;
}

/// Connection to the LiveKit room of one call. Stream tracks (WebRTC `id`s) are
/// recorded by the core.
class ScreenTracks {
  const ScreenTracks(this.video, {this.sound});

  final String video;
  final String? sound;
}

abstract interface class CallEngine {
  /// Choose the devices and open the microphone (when [micOn]): this takes time and does not need
  /// the server's answer. Called before [connect].
  Future<void> prepare({
    MicProcessing mic = const MicProcessing(),
    bool micOn = true,
    CallDevices devices = const CallDevices(),
  });

  /// Connect and hear the others. [key] is the call key (it may come later through [setKey]).
  Future<void> connect({required String url, required String token, Uint8List? key, int keyIndex = 0});

  /// Let the others hear the microphone opened by [prepare].
  Future<void> openMicrophone();

  /// Change the microphone, speakers or camera during the call.
  Future<void> setDevices(CallDevices devices);

  /// Change microphone processing during the call.
  Future<void> setMicProcessing(MicProcessing mic);

  /// Screens and windows that can be shared (computers only).
  Future<List<ScreenSource>> screenSources();

  /// What is there now, after [screenSources]: cheap, pictures are not drawn anew.
  Future<List<ScreenSource>> refreshScreenSources();

  /// Opens a minimized window and waits until it can be shared.
  Future<void> openWindow(ScreenSource source);

  /// Pictures (JPEG) of [screenSources] by id. The system draws them one by one,
  /// so they come after the list.
  ValueListenable<Map<String, Uint8List>> get screenPreviews;

  /// Asks for a fresh picture of a source; it comes to [screenPreviews].
  Future<void> refreshScreenPreview(String id);

  /// Share a screen or window (sound on Windows: a screen gives everything
  /// except this app, a window gives only the sound of its program). "Sound
  /// only" sends no picture at all. If something is shared already, the stream
  /// changes without ending for those who watch it.
  Future<void> startScreenShare(ScreenSource source, ScreenShareOptions options);

  /// Android: the question of the system about sharing the screen.
  Future<bool> askScreen();

  /// Whether my stream is on (picture and sound may be paused).
  bool get sharingScreen;

  /// Stream codecs this device supports.
  Future<Set<ScreenCodec>> screenCodecs();

  /// Pause or resume the picture or the sound of the own stream.
  Future<void> setScreenPart({bool? video, bool? sound});

  /// The sound of a stream now, `null` if there is none. Changing the stream
  /// replaces it with another one.
  String? screenSoundId(String identity);

  /// Volume of the stream sound by frequency (0…1, low to high) for the
  /// equalizer; `null` if there is no stream sound.
  Stream<List<double>>? screenLevels(String identity);

  Future<void> stopScreenShare();

  /// Whether the mouse cursor is part of the picture of the own stream. While someone controls the
  /// screen, it is shown apart from the picture, without its delay. Lasts until the stream ends.
  Future<void> setScreenCursor(bool shown);

  /// Somebody controls the own stream, and it is sent for them; `null`: nobody does. A stream that
  /// is only watched does not change. Lasts until the stream ends.
  Future<void> setScreenControlled(ScreenTuning? tuning);

  /// Whether I may watch streams directly, past the call server ([stun]: who tells the external
  /// address, `host:port`). [voices]: voices go directly too.
  void allowDirect(bool on, {required List<String> stun, bool voices = false});

  /// A message for the direct connections (topics `direct` and `direct_voice`) from a participant and
  /// to one of them or to all.
  void directMessage(String from, String topic, Map<String, Object?> message);
  Stream<DirectMessage> get directMessages;

  /// Who gets the own stream directly now.
  Set<String> get directViewers;

  /// Watch this stream through the call server until the next one: the direct way is bad.
  void leaveDirect(String identity);

  /// The chosen speed of the picture of the own stream (kbit/s), `null` without one.
  int? get screenSpeed;

  /// Send the picture of the own stream no faster than this (kbit/s). Lasts until the stream ends or
  /// another quality is chosen.
  Future<void> limitScreen(int kbps);

  /// The ways the own stream really goes now; empty: nobody watches it.
  Future<List<ScreenWay>> screenWays();

  /// What has come of the picture of someone's stream; `null`: it is not watched.
  Future<ScreenArrival?> screenArrival(String identity);

  /// New call key number [index]; frames are encrypted with the last one set.
  Future<void> setKey(Uint8List key, int index);

  /// Volume of a person's voice or ([screen]) of their stream on all their
  /// devices: 0…2, 1 is as is.
  Future<void> setVolume(String user, double volume, {bool screen = false});

  /// Volume of the whole call on top of those: 0…2.
  Future<void> setMasterVolume(double volume);

  /// These people are not heard whatever they send (muted by an admin).
  Future<void> setSilenced(Set<String> users);

  /// Ping, losses, speed; `null` if there is nothing to measure yet.
  Future<CallStats?> stats();

  /// The same about one stream only: my own or someone's that I watch.
  Future<CallStats?> streamStats(String identity);

  /// Watch a participant's screen or stop (video and sound of a stream are not
  /// loaded until asked for).
  Future<void> watchScreen(String identity, ScreenWatch mode);

  /// What was chosen with [watchScreen], by identity.
  Map<String, ScreenWatch> get watched;

  /// Send to all participants or only [to] one (already encrypted). [fast]: what is lost stays
  /// lost and nothing waits for it, for things replaced many times a second.
  Future<void> sendData(String topic, Uint8List data, {bool fast = false, String? to});

  /// Data received from other participants.
  Stream<EngineData> get data;

  Future<void> setMicrophone(bool on);

  /// Where the others hear my voice from; `null`: as usual. Lasts until the end of the call.
  /// `false`: impossible on this system.
  Future<bool> setVoicePlace(VoicePlace? place);

  /// Turn off all call sound (people's volumes are remembered).
  Future<void> setDeafened(bool on);

  /// [mirror]: as in a mirror, only on my screen.
  Future<void> setCamera(bool on, {String device = '', CameraQuality quality = CameraQuality.p720, bool mirror = true});

  /// The own picture is shown to me as in a mirror.
  void setMirror(bool on);

  /// The track of the own camera, while it is on.
  String? get cameraTrack;
  Future<void> disconnect();

  /// Participants (the own one has `local`).
  List<EngineParticipant> get participants;

  /// Something changed: participants, "speaking", microphone, camera, a drop.
  Stream<void> get changes;

  /// The connection to LiveKit is lost for good.
  bool get disconnected;

  /// [disconnected] because the connection was lost, not because the server let this device go: it
  /// makes sense to connect again.
  bool get lost;

  /// A participant's video or `null` if the camera is off.
  Widget? videoOf(String identity);

  /// A participant's shared screen or `null`. [over] covers exactly the
  /// picture, without the margins when its proportions differ from the
  /// available place.
  Widget? screenOf(String identity, {Widget? over});

  /// This participant's stream is being recorded: its picture keeps coming even
  /// when its window is minimised. `null`: nobody's.
  void keepScreen(String? identity);

  /// A participant's stream tracks; `null` means no picture.
  ScreenTracks? screenTracks(String identity);

  /// The current frame of the stream (PNG) or `null`.
  /// The sound track of a participant's microphone (for recording).
  String? voiceTrack(String identity);

  Future<Uint8List?> captureScreen(String identity);
}

typedef CameraPreviewFactory = CameraPreview Function();
typedef CallEngineFactory = CallEngine Function();
