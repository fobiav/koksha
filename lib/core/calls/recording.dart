// Call recording. The core writes it (Windows only so far):
// - a conversation is sound only; when finished it goes to the call chat (if it
//   cannot be sent, the file stays);
// - a shared screen, someone's or the own one, is video with sound saved to a
//   file on this computer ("Downloads/KokshaDownloads/Recordings"), with the
//   own microphone while it is on in the call.
//
// Who may be recorded is agreed by the participants over the call data channel
// (topic `rec`, spec 07 §7.8):
// - whoever forbids recording (`no_rec` in their settings) tells everyone:
//   while they are in the call nothing can be recorded, and a recording in
//   progress stops;
// - in a direct chat recording starts at once, the other person sees
//   "Recording";
// - in a group or on a server everyone must agree, except for an admin, who
//   records without asking while the others see "Recording";
// - a stream is recorded without asking unless the sharer forbids it; everyone
//   sees that it is being recorded. Each participant is asked whether their
//   voice may be in it; whoever refuses or does not answer is not heard there. This is an agreement between clients: a
//   modified program may ignore it.

import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../messaging/messaging.dart';
import '../rust/bridge/api/record.dart' as bridge;
import '../storage/downloads.dart';
import 'calls.dart';

/// Data channel topic for recording.
const recTopic = 'rec';

/// How long to wait for the participants' consent.
const recAskTimeout = Duration(seconds: 30);

/// Recording a file (the core; a fake in tests).
abstract interface class CallRecorder {
  bool get supported;
  Future<void> startCall(String path, {required bool mic});
  void setMic(bool on);
  Future<void> stopCall();

  /// [source] is the own stream: sound is taken from the system, not from the
  /// call. [mic]: the own microphone is recorded too.
  Future<void> startStream(String path, ScreenTracks tracks, {ScreenSource? source, required bool mic});
  Future<void> stopStream();

  /// Whose voices are in the recording of a stream, by their sound tracks.
  void setVoices(Set<String> tracks);
}

class RustCallRecorder implements CallRecorder {
  const RustCallRecorder();

  @override
  bool get supported => bridge.recordSupported();

  @override
  Future<void> startCall(String path, {required bool mic}) => bridge.recordCallStart(path: path, micOn: mic);

  @override
  void setMic(bool on) => bridge.recordSetMic(enabled: on);

  @override
  Future<void> stopCall() => bridge.recordCallStop();

  @override
  Future<void> startStream(String path, ScreenTracks tracks, {ScreenSource? source, required bool mic}) async {
    final (kind, id) = source != null
        ? (source.window ? (bridge.RecordSoundKind.window, source.id) : (bridge.RecordSoundKind.system, ''))
        : tracks.sound != null
        ? (bridge.RecordSoundKind.track, tracks.sound!)
        : (bridge.RecordSoundKind.none, '');
    bridge.recordStreamStart(path: path, video: tracks.video, sound: kind, soundId: id, micOn: mic);
  }

  @override
  Future<void> stopStream() => bridge.recordStreamStop();

  @override
  void setVoices(Set<String> tracks) => bridge.recordStreamVoices(ids: tracks.toList());
}

final callRecorderProvider = Provider<CallRecorder>((ref) => const RustCallRecorder());

/// Folder for recordings.
final recordingsDirProvider = Provider<Future<Directory> Function()>(
  (ref) =>
      () => downloadsDir('Recordings'),
);

/// Whether I forbid recording calls with me (shared by all devices of the
/// account).
class NoRecController extends Notifier<bool> {
  @override
  bool build() {
    final c = ref.watch(clientProvider);
    listenUpdates(ref, (u) => u.kind == UpdateKind.rooms, (_) => state = ref.read(clientProvider)?.noRec() ?? state);
    return c?.noRec() ?? false;
  }

  Future<void> set(bool on) async {
    final c = ref.read(clientProvider);
    if (c == null) return;
    final prev = state;
    state = on;
    try {
      await c.setNoRec(enabled: on);
    } catch (_) {
      state = prev;
      rethrow;
    }
  }
}

final noRecProvider = NotifierProvider<NoRecController, bool>(NoRecController.new);

/// What a call participant told about themselves.
class PeerRec {
  const PeerRec({this.noRec = false, this.recording = false, this.stream});

  final bool noRec;
  final bool recording;

  /// Whose stream they record (`address|device`).
  final String? stream;
}

/// A participant asks for permission to record the call.
class RecRequest {
  const RecRequest(this.id, this.identity, {this.voice = false});

  final String id;
  final String identity;

  /// They record a stream and ask for my voice in it (otherwise for the whole
  /// conversation).
  final bool voice;
}

enum RecNoticeKind {
  /// The recording was saved: `path`.
  saved,

  /// The conversation was recorded and sent to the call chat.
  sent,

  /// Stopped: `identity`, who forbids recording, joined the call.
  stoppedForbidden,

  /// Someone refused or did not answer.
  declined,

  /// Did not start (core error).
  failed,
}

/// A message for the person (shown as a toast).
class RecNotice {
  const RecNotice(this.seq, this.kind, {this.path, this.identity});

  final int seq;
  final RecNoticeKind kind;
  final String? path;
  final String? identity;
}

class RecordingState {
  const RecordingState({
    this.recording = false,
    this.since,
    this.path,
    this.stream,
    this.asking = false,
    this.peers = const {},
    this.requests = const [],
    this.notice,
  });

  /// I am recording the conversation.
  final bool recording;
  final DateTime? since;
  final String? path;

  /// Whose stream I am recording (`address|device`).
  final String? stream;

  /// Waiting for the participants' consent.
  final bool asking;

  /// Call participants (`address|device`) and what they told.
  final Map<String, PeerRec> peers;

  /// Requests to record waiting for my answer.
  final List<RecRequest> requests;
  final RecNotice? notice;

  /// Which participants forbid recording.
  List<String> get forbidding => [
    for (final e in peers.entries)
      if (e.value.noRec) e.key,
  ];

  /// Which of the others are recording now.
  List<String> get recorders => [
    for (final e in peers.entries)
      if (e.value.recording) e.key,
  ];

  /// Which of the others record someone's stream.
  List<String> get streamRecorders => [
    for (final e in peers.entries)
      if (e.value.stream != null) e.key,
  ];

  RecordingState copyWith({
    bool? recording,
    String? Function()? stream,
    DateTime? Function()? since,
    String? Function()? path,
    bool? asking,
    Map<String, PeerRec>? peers,
    List<RecRequest>? requests,
    RecNotice? notice,
  }) => RecordingState(
    recording: recording ?? this.recording,
    since: since != null ? since() : this.since,
    path: path != null ? path() : this.path,
    stream: stream != null ? stream() : this.stream,
    asking: asking ?? this.asking,
    peers: peers ?? this.peers,
    requests: requests ?? this.requests,
    notice: notice ?? this.notice,
  );
}

/// Why recording cannot start.
enum RecBlock { unsupported, forbidden, busy }

class _AskRound {
  _AskRound(this.id, this.waiting);

  final String id;
  final Set<String> waiting;
  final done = Completer<bool>();

  void finish(bool ok) {
    if (!done.isCompleted) done.complete(ok);
  }
}

class RecordingController extends Notifier<RecordingState> {
  StreamSubscription<CallDataMessage>? _sub;
  bool _greeted = false;
  _AskRound? _round;
  int _seq = 0;
  final _random = Random.secure();

  /// Remembered when recording starts: it also has to be stopped while the
  /// controller is being destroyed, when providers cannot be read.
  CallRecorder? _recorder;

  /// Whether recording is on: a copy of `state.recording` for `onDispose`.
  bool _active = false;
  String? _streamPath;

  /// The question about voices in the recorded stream: its id, who has been
  /// asked and who agreed.
  String? _voiceAsk;
  final _voiceAsked = <String>{};
  final _voices = <String>{};
  Set<String> _voiceTracks = {};

  ActiveCallController get _call => ref.read(activeCallProvider.notifier);

  @override
  RecordingState build() {
    _sub = _call.callData.where((m) => m.topic == recTopic).listen(_onMessage);
    ref.onDispose(() {
      _sub?.cancel();
      if (_active) unawaited(_recorder?.stopCall().catchError((Object _) {}));
      if (_streamPath != null) unawaited(_recorder?.stopStream().catchError((Object _) {}));
    });
    ref.listen(activeCallProvider, (prev, next) => _onCall(prev, next));
    ref.listen(noRecProvider, (_, _) => _sendState());
    final now = ref.read(activeCallProvider);
    if (now != null) scheduleMicrotask(() => _onCall(null, now));
    return const RecordingState();
  }

  void _onCall(ActiveCall? prev, ActiveCall? next) {
    if (next == null) {
      _greeted = false;
      _round?.finish(false);
      if (state.recording) unawaited(_finish(room: prev?.roomId));
      unawaited(stopStream());
      state = RecordingState(notice: state.notice);
      return;
    }
    if (!_greeted && next.phase == CallPhase.live) {
      _greeted = true;
      unawaited(_send({'t': 'hello'}));
      _sendState();
    }
    // Participants who left no longer interfere or answer.
    final ids = {
      for (final p in next.participants)
        if (!p.local) p.identity,
    };
    final round = _round;
    if (round != null) {
      round.waiting.removeWhere((id) => !ids.contains(id));
      if (round.waiting.isEmpty) round.finish(true);
    }
    if (state.peers.keys.any((k) => !ids.contains(k)) || state.requests.any((r) => !ids.contains(r.identity))) {
      state = state.copyWith(
        peers: {
          for (final e in state.peers.entries)
            if (ids.contains(e.key)) e.key: e.value,
        },
        requests: [
          for (final r in state.requests)
            if (ids.contains(r.identity)) r,
        ],
      );
    }
    // What the others do not hear is not recorded either.
    if ((state.recording || state.stream != null) && prev != null && prev.micOn != next.micOn) {
      _recorder?.setMic(next.micOn);
    }
    final stream = state.stream;
    if (stream != null && !next.participants.any((p) => p.identity == stream && p.screenOn)) {
      unawaited(stopStream());
    } else if (stream != null) {
      _applyVoices();
      _askVoices();
    }
  }

  /// Ask those not asked yet whether their voice may be in the recorded stream.
  void _askVoices() {
    final call = ref.read(activeCallProvider);
    final id = _voiceAsk;
    if (call == null || id == null) return;
    final fresh = [
      for (final p in call.participants)
        if (!p.local && !_voiceAsked.contains(p.identity)) p.identity,
    ];
    if (fresh.isEmpty) return;
    _voiceAsked.addAll(fresh);
    unawaited(_send({'t': 'ask', 'id': id, 'what': 'voice', 'to': fresh}));
  }

  /// Someone's track changes when they reconnect.
  void _applyVoices() {
    if (_streamPath == null) return;
    final present = {
      for (final p in ref.read(activeCallProvider)?.participants ?? const <EngineParticipant>[]) p.identity,
    };
    // Whoever left and came back is asked again.
    _voiceAsked.retainAll(present);
    _voices.retainAll(present);
    final tracks = {for (final id in _voices) ?_call.engine?.voiceTrack(id)};
    if (setEquals(tracks, _voiceTracks)) return;
    _voiceTracks = tracks;
    _recorder?.setVoices(tracks);
  }

  bool get supported => ref.read(callRecorderProvider).supported;

  /// Why recording cannot start now (`null` if it can).
  RecBlock? get blocked {
    if (!supported) return RecBlock.unsupported;
    if (state.forbidding.isNotEmpty) return RecBlock.forbidden;
    if (state.asking || state.recording) return RecBlock.busy;
    return null;
  }

  bool get needsConsent {
    final call = ref.read(activeCallProvider);
    return call != null && call.participants.any((p) => !p.local) && _needsConsent(call);
  }

  /// Whether to ask the participants: a group or server where I am not an
  /// admin.
  bool _needsConsent(ActiveCall call) {
    final room = ref.read(clientProvider)?.room(roomId: call.roomId);
    if (room == null || room.kind == RoomKind.dm || room.kind == RoomKind.saved) return false;
    return room.myRole == Role.member;
  }

  /// Start recording the conversation (with the participants' consent where
  /// needed).
  Future<void> start() async {
    final call = ref.read(activeCallProvider);
    if (call == null || blocked != null) return;
    final others = {
      for (final p in call.participants)
        if (!p.local) p.identity,
    };
    if (others.isNotEmpty && _needsConsent(call)) {
      state = state.copyWith(asking: true);
      final ok = await _ask(others);
      state = state.copyWith(asking: false);
      if (!ok) return _notify(RecNoticeKind.declined);
      if (ref.read(activeCallProvider) == null || state.forbidding.isNotEmpty) return;
    }
    final recorder = ref.read(callRecorderProvider);
    try {
      final title = ref.read(clientProvider)?.room(roomId: call.roomId)?.title ?? '';
      final path = await _newFile(recordingFileName('Call', title, DateTime.now(), 'm4a'));
      await recorder.startCall(path, mic: ref.read(activeCallProvider)?.micOn ?? call.micOn);
      _recorder = recorder;
      _active = true;
      state = state.copyWith(recording: true, since: DateTime.now, path: () => path);
      _sendState();
    } catch (_) {
      _notify(RecNoticeKind.failed);
    }
  }

  /// Stop the own recording and save the file.
  Future<void> stop() async {
    if (!state.recording) return;
    await _finish(room: ref.read(activeCallProvider)?.roomId);
  }

  Future<String> _newFile(String name) async {
    final dir = await ref.read(recordingsDirProvider)();
    await dir.create(recursive: true);
    return '${dir.path}${Platform.pathSeparator}$name';
  }

  /// Record a participant's stream (or the own one) to a file on this computer.
  Future<void> startStream(String identity) async {
    final call = ref.read(activeCallProvider);
    final person = call?.participants.where((p) => p.identity == identity).firstOrNull;
    if (call == null || person == null || state.stream != null || !supported) return;
    if (state.forbidding.contains(identity)) return _notify(RecNoticeKind.stoppedForbidden, identity: identity);
    final recorder = ref.read(callRecorderProvider);
    try {
      final tracks = _call.engine?.screenTracks(identity);
      if (tracks == null) return _notify(RecNoticeKind.failed);
      final path = await _newFile(recordingFileName('Stream', call.nameOf(identity), DateTime.now(), 'mp4'));
      await recorder.startStream(
        path,
        tracks,
        source: person.local && person.screenSound ? _call.sharedSource : null,
        mic: ref.read(activeCallProvider)?.micOn ?? call.micOn,
      );
      _recorder = recorder;
      _streamPath = path;
      _call.engine?.keepScreen(identity);
      _voiceAsk = _newId();
      _voiceAsked.clear();
      _voices.clear();
      _voiceTracks = {};
      state = state.copyWith(stream: () => identity);
      _sendState();
      _askVoices();
    } catch (_) {
      _notify(RecNoticeKind.failed);
    }
  }

  /// Stop recording the stream and save the file.
  Future<void> stopStream({String? forbiddenBy}) async {
    final path = _streamPath;
    if (path == null) return;
    _streamPath = null;
    _call.engine?.keepScreen(null);
    _voiceAsk = null;
    state = state.copyWith(stream: () => null);
    _sendState();
    try {
      await _recorder?.stopStream();
      _notify(
        forbiddenBy != null ? RecNoticeKind.stoppedForbidden : RecNoticeKind.saved,
        path: path,
        identity: forbiddenBy,
      );
    } catch (_) {
      _notify(RecNoticeKind.failed);
    }
  }

  /// Stop recording the conversation and send it to the chat [room].
  Future<void> _finish({String? forbiddenBy, String? room}) async {
    final path = state.path;
    final since = state.since;
    _active = false;
    state = state.copyWith(recording: false, since: () => null, path: () => null);
    _sendState();
    try {
      await _recorder?.stopCall();
      final sent = room != null && path != null && since != null && await _sendToChat(room, path, since);
      if (sent && forbiddenBy == null) return _notify(RecNoticeKind.sent);
      _notify(
        forbiddenBy != null ? RecNoticeKind.stoppedForbidden : RecNoticeKind.saved,
        path: path,
        identity: forbiddenBy,
      );
    } catch (_) {
      _notify(RecNoticeKind.failed);
    }
  }

  /// Could not send: the file stays in the recordings folder.
  Future<bool> _sendToChat(String room, String path, DateTime since) async {
    final client = ref.read(clientProvider);
    if (client == null) return false;
    try {
      final file = await client.uploadFile(path: path);
      client.sendMessage(
        roomId: room,
        text: '🎙 Call recording, ${recordingLength(DateTime.now().difference(since))}',
        attachments: [file],
        options: const SendOptions(silent: false, spoiler: false),
      );
      await File(path).delete().then((_) {}, onError: (Object _) {});
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Answer a request to record.
  Future<void> answer(RecRequest r, bool ok) async {
    state = state.copyWith(requests: state.requests.where((x) => x.id != r.id).toList());
    await _send({'t': 'answer', 'id': r.id, 'ok': ok});
  }

  String _newId() => List.generate(8, (_) => _random.nextInt(16).toRadixString(16)).join();

  Future<bool> _ask(Set<String> others) async {
    final id = _newId();
    final round = _AskRound(id, {...others});
    _round = round;
    await _send({'t': 'ask', 'id': id});
    try {
      return await round.done.future.timeout(recAskTimeout, onTimeout: () => false);
    } finally {
      if (_round == round) _round = null;
    }
  }

  void _notify(RecNoticeKind kind, {String? path, String? identity}) {
    // The file is saved even when the account is already closed.
    if (!ref.mounted) return;
    state = state.copyWith(
      notice: RecNotice(++_seq, kind, path: path, identity: identity),
    );
  }

  Future<void> _send(Map<String, Object?> json) => _call.sendCallData(recTopic, json);

  void _sendState() {
    if (ref.read(activeCallProvider) == null) return;
    unawaited(
      _send({'t': 'state', 'no_rec': ref.read(noRecProvider), 'rec': state.recording, 'stream': ?state.stream}),
    );
  }

  void _onMessage(CallDataMessage m) {
    final j = m.json;
    switch (j['t']) {
      case 'hello':
        _sendState();
      case 'state':
        final peer = PeerRec(noRec: j['no_rec'] == true, recording: j['rec'] == true, stream: j['stream'] as String?);
        state = state.copyWith(peers: {...state.peers, m.identity: peer});
        if (peer.noRec) {
          _round?.finish(false);
          if (state.recording) {
            unawaited(_finish(forbiddenBy: m.identity, room: ref.read(activeCallProvider)?.roomId));
          }
          if (state.stream == m.identity) unawaited(stopStream(forbiddenBy: m.identity));
          _voices.remove(m.identity);
          _applyVoices();
        }
      case 'ask' when j['id'] is String:
        // Only those named in the question are asked.
        final me = ref.read(activeCallProvider)?.participants.where((p) => p.local).firstOrNull?.identity;
        if (j['to'] case final List<Object?> to when !to.contains(me)) return;
        final r = RecRequest(j['id']! as String, m.identity, voice: j['what'] == 'voice');
        if (ref.read(noRecProvider)) {
          unawaited(answer(r, false));
        } else {
          state = state.copyWith(requests: [...state.requests.where((x) => x.identity != m.identity), r]);
        }
      case 'answer' when j['id'] is String && j['id'] == _voiceAsk:
        if (j['ok'] == true) {
          _voices.add(m.identity);
        } else {
          _voices.remove(m.identity);
        }
        _applyVoices();
      case 'answer' when j['id'] == _round?.id:
        final round = _round!;
        if (j['ok'] == true) {
          round.waiting.remove(m.identity);
          if (round.waiting.isEmpty) round.finish(true);
        } else {
          round.finish(false);
        }
    }
  }
}

/// Recording file name: `Call — <chat> — 2026-12-20 04-45.m4a` without
/// characters forbidden in Windows.
String recordingFileName(String what, String title, DateTime at, String ext) {
  String two(int v) => v.toString().padLeft(2, '0');
  final clean = title.replaceAll(RegExp(r'[<>:"/\\|?*\x00-\x1f]'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
  final name = clean.length > 60 ? clean.substring(0, 60).trim() : clean;
  final when = '${at.year}-${two(at.month)}-${two(at.day)} ${two(at.hour)}-${two(at.minute)}-${two(at.second)}';
  return name.isEmpty ? '$what — $when.$ext' : '$what — $name — $when.$ext';
}

/// Recording length in words: "1 h 5 min", "3 min 20 s", "15 s".
String recordingLength(Duration d) {
  final s = d.inSeconds;
  if (s >= 3600) return '${s ~/ 3600} h ${s % 3600 ~/ 60} min';
  return s >= 60 ? '${s ~/ 60} min ${s % 60} s' : '$s s';
}

final recordingProvider = NotifierProvider<RecordingController, RecordingState>(RecordingController.new);
