// Streams and voices past the call server: the sharer sends the picture and the sound straight to every
// viewer (topic `direct`, spec 07 §7.8). Here is who connects to whom and when; the connection
// itself is a [DirectPeer]. The stream stays on the call server as well: whoever has no direct
// connection takes it from there. Voices of direct chats have a [DirectStreams] of their own (topic
// `direct_voice`), where each of the two is both a sharer and a viewer.

import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart' show Uint8List, setEquals;
import 'package:flutter_webrtc/flutter_webrtc.dart' as rtc;
import 'package:livekit_client/livekit_client.dart' as lk;

import '../../log.dart';
import '../call_engine.dart';

/// Data channel topic.
const directTopic = 'direct';

/// The same for voices.
const directVoiceTopic = 'direct_voice';

/// So many viewers get the stream directly, the others from the server: every one of them costs the
/// sharer as much of the upload as the stream itself.
const directViewers = 4;

/// A viewer without a connection by this time takes the stream from the server.
const directPatience = Duration(seconds: 3);

/// A connection that was lost may return by itself for so long.
const directReturn = Duration(seconds: 10);

/// When to try again after a lost connection.
const directRetry = Duration(seconds: 30);

/// The sharer tells about the direct way again this often: the news may have come before the key.
const directNews = Duration(seconds: 5);

/// What the sharer sends.
class DirectMedia {
  const DirectMedia({this.video, this.sound, required this.options, this.scale = 1, this.controlled});

  /// Only the sound of a microphone.
  const DirectMedia.voice(rtc.MediaStreamTrack voice)
    : this(
        sound: voice,
        options: const ScreenShareOptions(mode: ScreenMode.sound, direct: true),
      );

  final rtc.MediaStreamTrack? video;
  final rtc.MediaStreamTrack? sound;
  final ScreenShareOptions options;

  /// The picture is sent so many times smaller than it is captured.
  final double scale;

  /// Somebody controls the screen.
  final ScreenTuning? controlled;

  int get bitrate => switch (controlled?.kbps) {
    final kbps? => kbps * 1000,
    null => options.quality.bitrate,
  };
  int get fps => controlled?.fps ?? options.quality.fps;

  /// What gives way when there is not enough of the network or of the computer.
  rtc.RTCDegradationPreference get gives => switch (controlled) {
    ScreenTuning(keepSize: false) => rtc.RTCDegradationPreference.MAINTAIN_FRAMERATE,
    // The encoder must not make the text unreadable by itself.
    ScreenTuning() => rtc.RTCDegradationPreference.MAINTAIN_RESOLUTION,
    null when options.quality == ScreenQuality.sharp => rtc.RTCDegradationPreference.MAINTAIN_RESOLUTION,
    null => rtc.RTCDegradationPreference.BALANCED,
  };
}

/// A connection between the sharer and one viewer.
abstract interface class DirectPeer {
  /// Of the sharer: what the viewer has to answer, also after a change of [DirectMedia].
  Future<String> offer(DirectMedia media);
  Future<void> accept(String answer);

  /// Other tracks, speed or size with the same codec.
  Future<void> change(DirectMedia media);

  /// Whether the viewer sees the picture; the sound goes on.
  Future<void> show(bool on);

  /// Of the viewer.
  Future<String> answer(String offer);

  Future<void> addCandidate(Map<String, Object?> candidate);

  /// A message of the call for the other side; `false`: this connection cannot carry it. A [fast]
  /// one may be lost.
  bool send(String topic, Uint8List data, {required bool fast});

  /// What the viewer gets, once connected.
  lk.RemoteVideoTrack? get video;
  lk.RemoteAudioTrack? get sound;

  /// WebRTC reports.
  Future<List<rtc.StatsReport>> stats();

  Future<void> close();
}

typedef DirectPeerFactory = DirectPeer Function({
  required List<String> stun,
  required void Function(Map<String, Object?> candidate) onCandidate,
  required void Function(bool up) onLink,
  required void Function(String topic, Uint8List data) onData,
});

class _Link {
  _Link(this.id);

  final String id;
  final clock = Stopwatch()..start();
  late final DirectPeer peer;
  bool up = false;

  /// It has been [up] at least once.
  bool connected = false;
  bool closed = false;

  /// It is used only until the server sends the stream.
  bool leaving = false;

  /// Someone still waits for the first connection.
  bool waiting = true;

  /// The codec of the last offer.
  ScreenCodec? codec;
  bool shown = true;
  Timer? timer;
  Future<void> _work = Future.value();

  /// Messages and changes of one connection go one after another.
  Future<void> inTurn(Future<void> Function() work) =>
      _work = _work.catchError((Object _) {}).then((_) => closed ? null : work());

  void close() {
    closed = true;
    timer?.cancel();
    unawaited(_work.catchError((Object _) {}).whenComplete(peer.close).catchError((Object _) {}));
  }
}

class DirectStreams {
  DirectStreams({
    this.name = 'Stream',
    required this.open,
    required this.send,
    required this.changed,
    required this.onData,
  });

  /// For the journal.
  final String name;

  final DirectPeerFactory open;

  /// To one participant or, without [to], to all.
  final void Function(Map<String, Object?> message, {String? to}) send;

  /// Someone's stream has moved to the direct way or back.
  final void Function() changed;

  /// A message of the call has come past the server.
  final void Function(String from, String topic, Uint8List data) onData;

  /// `host:port`.
  List<String> stun = const [];

  final _random = Random.secure();
  bool _closed = false;

  // --- the sharer ---

  DirectMedia? _media;
  bool _offered = false;
  Timer? _news;
  final _viewers = <String, _Link>{};

  /// Who gets the own stream directly now.
  Set<String> get viewers => {
    for (final MapEntry(:key, :value) in _viewers.entries)
      if (value.up) key,
  };

  Map<String, DirectPeer> get outgoing => {
    for (final MapEntry(:key, :value) in _viewers.entries)
      if (value.up) key: value.peer,
  };

  /// What is shared now, `null`: nothing. Called after every change.
  void share(DirectMedia? media) {
    final offered = media != null && media.options.direct;
    _media = media;
    if (offered != _offered) {
      _offered = offered;
      _news?.cancel();
      _news = offered ? Timer.periodic(directNews, (_) => _tell()) : null;
      _tell();
    }
    if (!offered) {
      // Viewers first subscribe on the server and say goodbye themselves.
      for (final MapEntry(key: who, value: link) in _viewers.entries.toList()) {
        media == null ? _drop(_viewers, who, link) : _closeLater(_viewers, who, link);
      }
      return;
    }
    for (final MapEntry(key: who, value: link) in _viewers.entries.toList()) {
      if (link.codec != media.options.codec) {
        unawaited(_offer(who, link));
      } else {
        unawaited(_try(_viewers, who, link, () => link.peer.change(media)));
      }
    }
  }

  void _tell({String? to}) => send({'t': 'way', 'on': _offered}, to: to);

  Future<void> _offer(String who, _Link link) => _try(_viewers, who, link, () async {
    final media = _media;
    if (media == null) return;
    link.codec = media.options.codec;
    final sdp = await link.peer.offer(media);
    if (!link.closed) send({'t': 'offer', 's': link.id, 'sdp': sdp}, to: who);
  });

  void _onAsk(String who, String id) {
    final before = _viewers[who];
    if (before != null) _drop(_viewers, who, before);
    if (!_offered || _viewers.length >= directViewers) return send({'t': 'bye', 's': id}, to: who);
    final link = _viewers[who] = _connect(_viewers, who, id);
    link.timer = Timer(directReturn, () => _drop(_viewers, who, link, bye: true));
    unawaited(_offer(who, link));
  }

  // --- the viewer ---

  /// Whose stream may be watched directly.
  final _ways = <String>{};
  final _wanted = <String>{};
  final _streams = <String, _Link>{};

  /// Could not connect or lost it: not tried until then; `null`: until the next stream.
  final _resting = <String, Timer?>{};

  bool offers(String identity) => _ways.contains(identity);

  /// The stream comes directly.
  bool up(String identity) => _streams[identity]?.up ?? false;

  /// The stream is not needed from the server: it comes directly or will in a moment.
  bool holds(String identity) => switch (_streams[identity]) {
    final l? => l.up || l.waiting,
    null => false,
  };

  /// What comes or came directly: after a loss or the end of the direct way its last picture stays
  /// until the server sends the stream.
  DirectPeer? stream(String identity) => switch (_streams[identity]) {
    final l? when l.connected => l.peer,
    _ => null,
  };

  /// Whether I want [identity]'s stream directly, if possible.
  void watch(String identity, bool want) {
    if (want == _wanted.contains(identity)) return;
    if (want) {
      _wanted.add(identity);
      _join(identity);
    } else {
      _wanted.remove(identity);
      if (_streams[identity] case final link?) _drop(_streams, identity, link, bye: true);
    }
  }

  /// The direct way is worse than it may be through the server: no more of it until the next stream.
  void leave(String identity) {
    final link = _streams[identity];
    if (link == null || link.leaving) return;
    _rest(identity, null);
    _fade(identity, link);
    changed();
  }

  /// Until the server sends the picture the direct one goes on.
  void _fade(String who, _Link link) {
    link.leaving = true;
    link.up = link.waiting = false;
    _closeLater(_streams, who, link);
  }

  void show(String identity, bool on) {
    final link = _streams[identity];
    if (link == null || link.shown == on) return;
    link.shown = on;
    send({'t': 'show', 's': link.id, 'on': on}, to: identity);
  }

  void _join(String who) {
    if (_closed || !_wanted.contains(who) || !_ways.contains(who) || _resting.containsKey(who)) {
      return;
    }
    if (_streams[who] case final before?) {
      if (!before.leaving) return;
      // Of the stream before this one.
      _drop(_streams, who, before);
    }
    final id = [for (var i = 0; i < 8; i++) _random.nextInt(256).toRadixString(16).padLeft(2, '0')].join();
    final link = _streams[who] = _connect(_streams, who, id);
    link.timer = Timer(directPatience, () {
      appLog.add(name, 'no direct connection, it comes through the server');
      _rest(who, null);
      _drop(_streams, who, link, bye: true);
    });
    send({'t': 'ask', 's': id}, to: who);
  }

  void _rest(String who, Duration? time) {
    _resting[who]?.cancel();
    _resting[who] = time == null
        ? null
        : Timer(time, () {
            _resting.remove(who);
            _join(who);
          });
  }

  void _wake(String who) {
    if (_resting.containsKey(who)) _resting.remove(who)?.cancel();
  }

  void _onWay(String who, bool on) {
    if (on) {
      // Told again: nothing new.
      if (_ways.add(who)) {
        _join(who);
        changed();
      }
      return;
    }
    _wake(who);
    if (!_ways.remove(who)) return;
    if (_streams[who] case final link?) _fade(who, link);
    changed();
  }

  // --- both ---

  _Link _connect(Map<String, _Link> where, String who, String id) {
    final link = _Link(id);
    link.peer = open(
      stun: stun,
      onCandidate: (c) {
        if (!link.closed) send({'t': 'ice', 's': id, ...c}, to: who);
      },
      onLink: (up) => _onLink(where, who, link, up),
      onData: (topic, data) {
        if (!link.closed) onData(who, topic, data);
      },
    );
    return link;
  }

  /// Whoever controls a stream that comes directly also sends the mouse directly: otherwise it would
  /// go through the server, however near the two computers are. `false`: there is no such way.
  bool sendData(String to, String topic, Uint8List data, {required bool fast}) =>
      [_streams[to], _viewers[to]].any((l) => l != null && l.up && !l.closed && l.peer.send(topic, data, fast: fast));

  void _onLink(Map<String, _Link> where, String who, _Link link, bool up) {
    if (link.closed || link.leaving || where[who] != link || link.up == up) return;
    final viewer = where == _streams;
    if (up) {
      link.timer?.cancel();
      appLog.add(
        name,
        '${viewer ? 'comes directly' : 'goes directly'}, '
        '${link.waiting ? 'in ${link.clock.elapsedMilliseconds} ms' : 'again'}',
      );
      link.up = link.connected = true;
      link.waiting = false;
    } else {
      // Not connected yet: the timer decides.
      if (link.waiting) return;
      appLog.add(name, 'the direct connection is lost');
      link.up = false;
      link.timer?.cancel();
      link.timer = Timer(directReturn, () {
        if (viewer) _rest(who, directRetry);
        _drop(where, who, link, bye: true);
      });
    }
    changed();
  }

  void _closeLater(Map<String, _Link> where, String who, _Link link) {
    link.timer?.cancel();
    link.timer = Timer(directPatience, () => _drop(where, who, link, bye: true));
  }

  void _drop(Map<String, _Link> where, String who, _Link link, {bool bye = false}) {
    if (link.closed) return;
    if (bye) send({'t': 'bye', 's': link.id}, to: who);
    link.close();
    if (where[who] == link) where.remove(who);
    changed();
  }

  /// A mistake of the connection is the end of it, never of the stream.
  Future<void> _try(Map<String, _Link> where, String who, _Link link, Future<void> Function() work) =>
      link.inTurn(work).catchError((Object e) {
        if (link.closed) return;
        appLog.error('$name (directly)', e);
        if (where == _streams) _rest(who, null);
        _drop(where, who, link, bye: true);
      });

  void receive(String from, Map<String, Object?> j) {
    if (_closed) return;
    switch (j['t']) {
      case 'way':
        return _onWay(from, j['on'] == true);
      case 'hello':
        return _offered ? _tell(to: from) : null;
    }
    final id = j['s'];
    if (id is! String) return;
    if (j['t'] == 'ask') return _onAsk(from, id);
    final where = _viewers[from]?.id == id ? _viewers : _streams;
    final link = where[from];
    if (link == null || link.id != id) return;
    final sdp = j['sdp'];
    switch (j['t']) {
      case 'offer' when where == _streams && sdp is String:
        unawaited(
          _try(where, from, link, () async {
            final answer = await link.peer.answer(sdp);
            if (!link.closed) send({'t': 'answer', 's': id, 'sdp': answer}, to: from);
          }),
        );
      case 'answer' when where == _viewers && sdp is String:
        unawaited(_try(where, from, link, () => link.peer.accept(sdp)));
      case 'ice':
        // One bad address is not the end: there are others.
        unawaited(link.inTurn(() => link.peer.addCandidate(j)).catchError((Object _) {}));
      case 'show' when where == _viewers:
        unawaited(_try(where, from, link, () => link.peer.show(j['on'] == true)));
      case 'bye':
        // The sharer has no place for one more or has changed their mind.
        if (where == _streams) _rest(from, null);
        _drop(where, from, link);
    }
  }

  Set<String> _present = const {};

  /// Who is in the call now.
  void people(Set<String> present) {
    if (setEquals(present, _present)) return;
    final came = present.difference(_present);
    _present = present;
    if (_offered) {
      for (final who in came) {
        _tell(to: who);
      }
    }
    for (final where in <Map<String, _Link>>[_viewers, _streams]) {
      for (final MapEntry(key: who, value: link) in where.entries.toList()) {
        if (!present.contains(who)) _drop(where, who, link);
      }
    }
    _ways.removeWhere((who) => !present.contains(who));
    _wanted.removeWhere((who) => !present.contains(who));
    [..._resting.keys].where((who) => !present.contains(who)).forEach(_wake);
  }

  void close() {
    _closed = true;
    _news?.cancel();
    for (final link in [..._viewers.values, ..._streams.values]) {
      link.close();
    }
    _viewers.clear();
    _streams.clear();
    [..._resting.keys].forEach(_wake);
  }
}
