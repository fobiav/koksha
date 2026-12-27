// The speed of the own stream follows the slowest of its viewers. The connection
// notices by itself only the way to the call server; the way from the server to a
// viewer is known to the viewer alone, and a stream that does not fit there stands
// still and tears the voices. So viewers tell the sharer how much of the stream
// reaches them (topic `flow`, spec 07 §7.8), and the sharer sends less for a while.
//
// Every viewer who gets the stream from the call server also takes a part of its channel, so the
// sharer asks how much they may take together (spec 07 §7.10).

import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart' show mapEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../log.dart';
import 'calls.dart';

/// Data channel topic.
const flowTopic = 'flow';

/// Viewers look at what has come this often.
const flowStep = Duration(seconds: 1);

/// Watches one stream: whether it fits into the network of the viewer.
class ArrivalWatch {
  /// The part of packets that is never got back: less is only a flaw of the picture.
  static const _loss = 0.04;

  /// Packets wait somewhere on the way: the ping has grown by so many ms.
  static const _waiting = 150;

  ScreenArrival? _last;
  int? _usualPing;

  /// The speed (kbit/s) with which the stream comes, if it does not fit; `null`: everything is well
  /// or nothing is known yet.
  int? tight(ScreenArrival now, Duration passed) {
    final last = _last;
    _last = now;
    final ping = now.ping;
    final usual = _usualPing;
    if (ping != null) _usualPing = usual == null ? ping : min(ping, usual);
    if (last == null || last.id != now.id || now.bytes < last.bytes || passed <= Duration.zero) return null;
    final came = max(0, now.packets - last.packets), lost = max(0, now.lost - last.lost);
    final losing = lost > 3 && lost > (came + lost) * _loss;
    final waiting = ping != null && usual != null && ping > usual + _waiting;
    if (!losing && !waiting) return null;
    return ((now.bytes - last.bytes) * 8 / passed.inMilliseconds).round();
  }
}

/// How much of the chosen speed the sharer sends.
class FlowLimit {
  FlowLimit(this.full);

  /// The chosen speed, kbit/s.
  final int full;

  /// The picture is unreadable below this part, and one viewer would spoil it for all.
  static const _floor = 0.2;

  /// Reports of so long after a change are still about the old speed.
  static const _settle = Duration(milliseconds: 1500);

  /// So long everything has to be well before the speed grows.
  static const _calm = Duration(seconds: 4);

  /// Near the speed that did not fit the last time it grows slowly.
  static const _careful = Duration(seconds: 12);

  late double _now = full.toDouble();
  double? _failed;
  Duration _failedAt = Duration.zero;
  Duration _changedAt = -_calm;

  int get now => _now.round();
  bool get limited => _now < full;

  /// A viewer gets only [came] kbit/s of the stream; `true`: the speed has changed.
  bool tight(int came, Duration at) {
    if (at - _changedAt < _settle && limited) return false;
    _failed = _now;
    _failedAt = _changedAt = at;
    final before = _now;
    // What has come went through together with the voices; a little less leaves them a place.
    // A slow viewer of a still picture knows nothing about the speed of the network.
    _now = (came * 0.8).clamp(_now * 0.5, _now * 0.8).clamp(full * _floor, full).toDouble();
    return _now != before;
  }

  /// Called every [flowStep]; `true`: the speed has changed.
  bool grow(Duration at) {
    if (!limited || at - _failedAt < _calm || at - _changedAt < flowStep) return false;
    final near = _failed != null && _now > _failed! * 0.85 && at - _failedAt < _careful;
    _now = min(full.toDouble(), _now * (near ? 1.01 : 1.08));
    _changedAt = at;
    return true;
  }
}

/// Where a stream loses its smoothness.
enum FlowTrouble {
  /// The way from the call server to this viewer.
  mine,

  /// The way from the sharer to the call server.
  sharer,

  /// The sharer's computer does not keep up.
  computer,

  /// Another viewer (for the sharer: any viewer): less is sent because of them.
  viewer,

  /// The channel of the call server is shared with other streams.
  server;

  static FlowTrouble? named(Object? name) => values.asNameMap()[name];
}

/// Troubles of the watched streams and of the own one, by the identity of the sharer.
class StreamFlow extends Notifier<Map<String, FlowTrouble>> {
  /// A trouble is shown a little longer than it lasts: otherwise the note blinks.
  static const _linger = Duration(seconds: 4);

  final _clock = Stopwatch()..start();
  final _watches = <String, ArrivalWatch>{};
  final _seenAt = <String, Duration>{};

  /// What the sharers say about themselves.
  final _said = <String, FlowTrouble?>{};
  final _mineUntil = <String, Duration>{};

  FlowLimit? _limit;

  /// Those who watch my stream, by their own words.
  final _viewers = <String>{};

  /// What the server allows for one viewer, kbit/s.
  int? _channel;
  int _asked = 0;
  Duration _askedAt = Duration.zero;
  bool _asking = false;
  FlowTrouble? _told;
  Duration _toldAt = Duration.zero;
  Timer? _timer;
  bool _busy = false;

  ActiveCallController get _call => ref.read(activeCallProvider.notifier);

  @override
  Map<String, FlowTrouble> build() {
    final sub = _call.callData.where((m) => m.topic == flowTopic || m.topic == watchTopic).listen(_onMessage);
    ref.onDispose(() {
      sub.cancel();
      _timer?.cancel();
    });
    ref.listen(activeCallProvider.select((c) => c != null), fireImmediately: true, (_, on) {
      _timer?.cancel();
      _timer = null;
      _watches.clear();
      _seenAt.clear();
      _said.clear();
      _mineUntil.clear();
      _poorTimes.clear();
      _wayAt.clear();
      _limit = null;
      _told = null;
      _viewers.clear();
      _channel = null;
      _asked = 0;
      if (stateOrNull?.isNotEmpty ?? false) state = const {};
      if (on) _timer = Timer.periodic(flowStep, (_) => unawaited(_step()));
    });
    return const {};
  }

  void _onMessage(CallDataMessage m) {
    final me = ref.read(activeCallProvider)?.participants.where((p) => p.local).firstOrNull?.identity;
    final j = m.json;
    if (m.topic == watchTopic) {
      if (j['of'] == me) j['on'] == true ? _viewers.add(m.identity) : _viewers.remove(m.identity);
      return;
    }
    switch (j['t']) {
      case 'tight' when j['to'] == me:
        final came = j['kbps'];
        final full = _call.engine?.screenSpeed;
        if (came is! int || full == null) return;
        if (_limit?.full != full) _limit = FlowLimit(full);
        if (_limit!.tight(came, _clock.elapsed)) unawaited(_apply('a viewer gets $came kbit/s'));
      case 'state':
        _said[m.identity] = FlowTrouble.named(j['why']);
        _show();
      case 'way' when j['to'] == null || j['to'] == me:
        _onWay(m.identity, j);
    }
  }

  /// What the sharer knows about the way of the stream to me: only they see it, but the trouble is
  /// noticed here, so it goes to this journal too.
  void _onWay(String sharer, Map<String, Object?> j) {
    final direct = j['to'] != null;
    final watched = ref.read(activeCallProvider)?.participants.where((p) => p.identity == sharer && p.watching);
    final (room, of) = (j['room'], j['of']);
    if (room is! int || of is! int || !(watched?.any((p) => p.direct == direct) ?? false)) return;
    final now = _clock.elapsed;
    appLog.add(
      'Stream',
      'the sharer sends ${direct ? 'directly' : 'through the server'}, room $room of $of kbit/s, '
          'ping ${j['ping'] ?? '?'} ms, loss ${j['loss'] ?? '?'} %, limited by ${j['why']}',
    );
    if (!direct || j['why'] != 'bandwidth' || room >= of * _poor) {
      _poorTimes.remove(sharer);
      return;
    }
    var (since, last) = _poorTimes[sharer] ?? (now, now);
    // Nothing is told while everything is well.
    if (now - last > _wayNews * 2) since = now;
    _poorTimes[sharer] = (since, now);
    if (now - since < _poorFor) return;
    _poorTimes.remove(sharer);
    appLog.add('Stream', 'the direct way is bad, watching through the server');
    _call.engine?.leaveDirect(sharer);
  }

  /// A direct way with room for less than this part of the stream for so long is left.
  static const _poor = 0.4;
  static const _poorFor = Duration(seconds: 10);

  /// Since when the direct way of a sharer is poor and when it was told the last time.
  final _poorTimes = <String, (Duration, Duration)>{};

  /// The sharer tells about a way that is worse than chosen this often.
  static const _wayNews = Duration(seconds: 5);
  final _wayAt = <String?, Duration>{};

  Future<void> _tellWays(List<ScreenWay> ways, int full) async {
    final now = _clock.elapsed;
    for (final w in ways) {
      if (w.why == null || now - (_wayAt[w.to] ?? -_wayNews) < _wayNews) continue;
      _wayAt[w.to] = now;
      final loss = w.loss;
      await _call.sendCallData(flowTopic, {
        't': 'way',
        'to': ?w.to,
        'why': w.why,
        'of': full,
        'room': ?w.room,
        'ping': ?w.ping,
        if (loss != null) 'loss': (loss * 10).round() / 10,
      }, to: w.to);
    }
  }

  Future<void> _step() async {
    if (_busy) return;
    _busy = true;
    try {
      await _watch();
      await _share();
      _show();
    } catch (e) {
      appLog.error('Stream (its speed)', e);
    } finally {
      _busy = false;
    }
  }

  /// As a viewer.
  Future<void> _watch() async {
    final engine = _call.engine;
    final people = ref.read(activeCallProvider)?.participants ?? const <EngineParticipant>[];
    final watched = {
      for (final p in people)
        if (!p.local && p.watching) p.identity,
    };
    _watches.removeWhere((id, _) => !watched.contains(id));
    for (final id in watched) {
      final arrival = await engine?.screenArrival(id);
      if (arrival == null) continue;
      final now = _clock.elapsed;
      final passed = now - (_seenAt[id] ?? now);
      _seenAt[id] = now;
      final came = _watches.putIfAbsent(id, ArrivalWatch.new).tight(arrival, passed);
      if (came == null) continue;
      _mineUntil[id] = now + _linger;
      // A direct connection slows down by itself, and the others have nothing to do with it.
      if (people.any((p) => p.identity == id && p.direct)) continue;
      // Several are sent while it lasts: a lost one does not matter.
      await _call.sendCallData(flowTopic, {'t': 'tight', 'to': id, 'kbps': came}, fast: true);
    }
  }

  /// As the sharer.
  Future<void> _share() async {
    final engine = _call.engine;
    final full = engine?.screenSpeed;
    await _shareChannel(full);
    if (engine == null || full == null) {
      _limit = null;
      _told = null;
      return;
    }
    // Another quality was chosen: it starts at its own full speed.
    if (_limit != null && _limit!.full != full) _limit = null;
    if (_limit?.grow(_clock.elapsed) ?? false) {
      await _apply(_limit!.limited ? null : 'full again');
    }
    final ways = await engine.screenWays();
    await _tellWays(ways, full);
    final reasons = [for (final w in ways) w.why];
    // One slow connection of several is the trouble of that viewer.
    final limitedBy = reasons.contains('cpu')
        ? 'cpu'
        : reasons.isNotEmpty && reasons.every((r) => r == 'bandwidth')
        ? 'bandwidth'
        : null;
    final why = switch (limitedBy) {
      'cpu' => FlowTrouble.computer,
      _ when _limit?.limited ?? false => FlowTrouble.viewer,
      _ when _channel != null && _channel! < full => FlowTrouble.server,
      'bandwidth' => FlowTrouble.sharer,
      _ => null,
    };
    // Repeated for those who come later.
    if (why == _told && (why == null || _clock.elapsed - _toldAt < const Duration(seconds: 5))) return;
    _told = why;
    _toldAt = _clock.elapsed;
    await _call.sendCallData(flowTopic, {'t': 'state', 'why': why?.name});
  }

  Future<void> _apply(String? why) async {
    final full = _call.engine?.screenSpeed;
    if (full == null) return;
    final now = min(_limit?.now ?? full, _channel ?? full);
    if (why != null) appLog.add('Stream', 'speed $now of $full kbit/s: $why');
    await _call.engine?.limitScreen(now);
  }

  /// Streams tell the server about themselves this often (it forgets the silent ones).
  static const _channelNews = Duration(seconds: 10);

  /// A smaller picture is unreadable: rather a full channel than that.
  static const _channelFloor = 500;

  Future<void> _shareChannel(int? full) async {
    final engine = _call.engine;
    final present = {
      for (final p in ref.read(activeCallProvider)?.participants ?? const <EngineParticipant>[])
        if (!p.local) p.identity,
    };
    _viewers.removeWhere((id) => !present.contains(id));
    final direct = engine?.directViewers ?? const <String>{};
    final viewers = full == null ? 0 : _viewers.where((id) => !direct.contains(id)).length;
    final wants = viewers * (full ?? 0);
    if (wants == _asked && (wants == 0 || _clock.elapsed - _askedAt < _channelNews) || _asking) return;
    _asked = wants;
    _askedAt = _clock.elapsed;
    _asking = true;
    int? allowed;
    try {
      allowed = await _call.askChannel(wants);
    } catch (_) {
      // The next time: everything stays as it is.
      return;
    } finally {
      _asking = false;
    }
    final each = allowed == null || viewers == 0 || allowed >= wants
        ? null
        : max(allowed ~/ viewers, min(_channelFloor, full!));
    if (each == _channel) return;
    _channel = each;
    await _apply(each == null ? 'the server has enough place' : 'the server shares its channel, $viewers viewers');
  }

  void _show() {
    final people = ref.read(activeCallProvider)?.participants ?? const <EngineParticipant>[];
    final now = _clock.elapsed;
    final next = <String, FlowTrouble>{
      for (final p in people)
        if (p.local ? p.screenOn : p.watching)
          p.identity: ?p.local
              ? _told
              : (_mineUntil[p.identity] ?? Duration.zero) > now
              ? FlowTrouble.mine
              : _said[p.identity],
    };
    _said.removeWhere((id, _) => !people.any((p) => p.identity == id && p.screenOn));
    if (!mapEquals(next, state)) state = next;
  }
}

final streamFlowProvider = NotifierProvider<StreamFlow, Map<String, FlowTrouble>>(StreamFlow.new);
