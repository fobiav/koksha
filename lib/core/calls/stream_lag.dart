// Where the delay of a stream and of remote control comes from, step by step.
//
// The viewer's own computer knows only its own steps: how long frames wait to be put together and
// decoded. The sharer tells about its steps in answers to messages (topic `lag`, spec 07 §7.8). They
// go like the input of a controller, directly when the stream does, so they also show how long the
// input is on its way: in the network and in the two apps.

import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../log.dart';
import '../poll.dart';
import 'calls.dart';

/// Data channel topic.
const lagTopic = 'lag';

/// How often the way of the input is measured while someone looks at the numbers or controls.
const lagAskEvery = Duration(milliseconds: 250);

/// The steps of a frame on its way, in their order.
enum LagStep {
  /// Compressing at the sharer.
  encoding,

  /// Compressed, waiting to be sent.
  queue,
  way,

  /// The viewer waits for the rest of the frame and evens out the network.
  buffer,
  decoding,
}

class StreamLag {
  const StreamLag({
    this.steps = const {},
    this.whole = false,
    this.direct = false,
    this.video,
    this.kbps,
    this.loss,
    this.input,
    this.inputLost,
    this.doing,
    this.toServer,
  });

  /// Ms.
  final Map<LagStep, double> steps;

  /// The steps of both computers and the way are known.
  final bool whole;

  /// The stream comes past the call server.
  final bool direct;
  final VideoStats? video;
  final int? kbps;

  /// Lost packets of the picture, %.
  final double? loss;

  /// How long a message goes to the sharer, ms: the network and both apps.
  final double? input;

  /// Movements of the mouse that do not arrive, %.
  final double? inputLost;

  /// How long the input waits and is being done at the sharer, ms.
  final double? doing;

  /// From this computer to the call server, ms.
  final double? toServer;

  /// How much of [input] is not the network: the two apps are busy with something else, ms.
  double? get apps => switch ((input, steps[LagStep.way])) {
    (final all?, final way?) => max(0, all - way),
    _ => null,
  };

  double get total => steps.values.fold(0, (sum, ms) => sum + ms);

  /// The longest step, if it is worth noticing.
  LagStep? get slowest {
    final top = steps.entries.fold<MapEntry<LagStep, double>?>(null, (a, b) => a == null || b.value > a.value ? b : a);
    return top != null && top.value >= 20 ? top.key : null;
  }

  /// From a movement of the mouse to the picture of what it has done.
  double? get control => input == null || !whole ? null : input! + (doing ?? 0) + total;

  @override
  String toString() => [
    'the picture ${total.round()} ms${whole ? '' : ' (not all is known)'}, ${direct ? 'directly' : 'through the server'}',
    for (final MapEntry(:key, :value) in steps.entries) '${key.name} ${value.toStringAsFixed(1)}',
    if (input case final ms?) 'input ${ms.toStringAsFixed(1)}',
    if (apps case final ms?) 'of it the apps ${ms.toStringAsFixed(1)}',
    if (doing case final ms?) 'doing ${ms.toStringAsFixed(1)}',
    if (inputLost case final part?) 'lost ${part.toStringAsFixed(1)} %',
  ].join(', ');
}

/// The steps that this computer knows about a stream: the own one or a watched one.
class _Meter {
  CallStats? _last;
  ScreenArrival? _arrival;
  final _clock = Stopwatch()..start();

  Future<StreamLag?> read(CallEngine engine, String identity, {required bool mine}) async {
    final now = await engine.streamStats(identity);
    final arrival = mine ? null : await engine.screenArrival(identity);
    final last = _last, before = _arrival;
    final seconds = _clock.elapsedMilliseconds / 1000;
    _clock.reset();
    _last = now;
    _arrival = arrival;
    if (now == null || last == null) return null;
    final s = now.since(last, seconds);
    final video = mine ? s.videoOut : s.videoIn;
    double? each(String name) => switch (video?.work[name]) {
      final w? when w.count > 0 => w.time * 1000 / w.count,
      _ => null,
    };
    double? loss;
    if (arrival != null && before != null && arrival.id == before.id) {
      final lost = arrival.lost - before.lost, came = arrival.packets - before.packets;
      if (lost >= 0 && came > 0) loss = lost * 100 / (lost + came);
    }
    return StreamLag(
      steps: {
        if (mine) ...{
          LagStep.encoding: ?each('encoding'),
          LagStep.queue: ?each('queue'),
        } else ...{
          LagStep.buffer: ?each('buffer'),
          LagStep.decoding: ?each('decoding'),
        },
        // Only to the server, if the stream goes through it.
        if (now.ping case final ms?) LagStep.way: ms / 2,
      },
      toServer: now.serverPing == null ? null : now.serverPing! / 2,
      video: video,
      kbps: mine ? s.sendKbps : s.receiveKbps,
      loss: loss,
    );
  }
}

/// Messages to one participant and back.
class _Way {
  int watchers = 0;
  int _n = 0;
  final _sent = <int, Duration>{};

  /// When it was sent, how long it took there and back; `null`: no answer.
  final _trips = <(Duration, double?)>[];
  Map<String, Object?> theirs = const {};

  static const _wait = Duration(seconds: 1), _remember = Duration(seconds: 10);

  int next(Duration now) {
    for (final n in [
      for (final MapEntry(:key, :value) in _sent.entries)
        if (now - value > _wait) key,
    ]) {
      _trips.add((_sent.remove(n)!, null));
    }
    _trips.removeWhere((t) => now - t.$1 > _remember);
    _sent[++_n] = now;
    return _n;
  }

  void answered(int n, Duration now, Map<String, Object?> answer) {
    final at = _sent.remove(n);
    if (at == null) return;
    _trips.add((at, (now - at).inMicroseconds / 1000));
    theirs = answer;
  }

  List<double> get _came => [for (final (_, ms) in _trips) ?ms];

  /// One way, ms: the usual one, a single late answer does not change it.
  double? get usual {
    final all = _came..sort();
    return all.isEmpty ? null : all[all.length ~/ 2] / 2;
  }

  /// %; `null` for an older version that never answers.
  double? get lost {
    final came = _came.length;
    return came == 0 ? null : (_trips.length - came) * 100 / _trips.length;
  }
}

/// Measures the way to those whose streams are looked at and answers those who look at mine. Lives
/// as long as the app runs.
class LagProbe extends Notifier<void> {
  final _clock = Stopwatch()..start();
  final _ways = <String, _Way>{};
  Timer? _timer;

  /// The own stream is measured while someone asks about it.
  static const _interest = Duration(seconds: 3);
  Duration _askedAt = -_interest;
  Timer? _ownTimer;
  _Meter? _ownMeter;
  StreamLag? _own;

  ActiveCallController get _call => ref.read(activeCallProvider.notifier);
  String? get _me => ref.read(activeCallProvider)?.participants.where((p) => p.local).firstOrNull?.identity;

  @override
  void build() {
    final sub = _call.callData.where((m) => m.topic == lagTopic).listen(_onMessage);
    ref.onDispose(() {
      sub.cancel();
      _timer?.cancel();
      _ownTimer?.cancel();
    });
  }

  /// Until [unwatch] the way to [identity] is being measured.
  void watch(String identity) {
    _ways.putIfAbsent(identity, _Way.new).watchers++;
    _timer ??= Timer.periodic(lagAskEvery, (_) => _ask());
  }

  void unwatch(String identity) {
    final way = _ways[identity];
    if (way != null && --way.watchers == 0) _ways.remove(identity);
    if (_ways.isEmpty) {
      _timer?.cancel();
      _timer = null;
    }
  }

  /// [own], what this computer knows, with the way and the steps of the sharer.
  StreamLag complete(String identity, StreamLag own, {required bool direct}) {
    final way = _ways[identity];
    // The input may go faster than messages of the call.
    final line = ref.read(remoteControlProvider.notifier).lineTrip(identity);
    double? said(String key) => switch (way?.theirs[key]) {
      final num ms when ms >= 0 => ms.toDouble(),
      _ => null,
    };
    // Frames do not wait for the interface as messages do, so the network is measured by itself.
    final near = own.steps[LagStep.way], far = direct ? 0 : said('net');
    final known = {
      ...own.steps,
      LagStep.encoding: said('enc'),
      LagStep.queue: said('queue'),
      LagStep.way: near == null || far == null ? null : near + far,
    };
    return StreamLag(
      steps: {for (final step in LagStep.values) step: ?known[step]},
      whole: known[LagStep.encoding] != null && known[LagStep.way] != null,
      direct: direct,
      video: own.video,
      kbps: own.kbps,
      loss: own.loss,
      input: line?.ms ?? way?.usual,
      inputLost: line?.lost ?? way?.lost,
      doing: said('do'),
    );
  }

  void _ask() {
    for (final MapEntry(key: to, value: way) in _ways.entries) {
      _send({'t': 'ping', 'to': to, 'n': way.next(_clock.elapsed)}, to);
    }
  }

  void _send(Map<String, Object?> message, String to) =>
      unawaited(_call.sendCallData(lagTopic, message, fast: true, to: to).catchError((Object _) {}));

  void _onMessage(CallDataMessage m) {
    final CallDataMessage(:identity, json: j) = m;
    final n = j['n'];
    if (n is! int || j['to'] != _me) return;
    switch (j['t']) {
      case 'ping':
        final own = _own?.steps ?? const {};
        num? short(double? ms) => ms == null ? null : (ms * 10).round() / 10;
        _send({
          't': 'pong',
          'to': identity,
          'n': n,
          'enc': ?short(own[LagStep.encoding]),
          'queue': ?short(own[LagStep.queue]),
          'net': ?short(_own?.toServer),
          if (ref.read(remoteControlProvider).controlledBy == identity)
            'do': ?short(ref.read(remoteInputProvider).delay()),
        }, identity);
        _askedAt = _clock.elapsed;
        _ownTimer ??= Timer.periodic(const Duration(seconds: 1), (_) => unawaited(_measureOwn()));
      case 'pong':
        _ways[identity]?.answered(n, _clock.elapsed, j);
    }
  }

  Future<void> _measureOwn() async {
    final engine = _call.engine, me = _me;
    if (_clock.elapsed - _askedAt > _interest || engine == null || me == null) {
      _ownTimer?.cancel();
      _ownTimer = null;
      _ownMeter = null;
      _own = null;
      return;
    }
    try {
      _own = await (_ownMeter ??= _Meter()).read(engine, me, mine: true);
    } catch (_) {
      // The stream is just changing.
    }
  }
}

final lagProbeProvider = NotifierProvider<LagProbe, void>(LagProbe.new);

/// The delay of the stream of a participant (my own too) while someone looks at it.
final streamLagProvider = StreamProvider.autoDispose.family<StreamLag?, String>((ref, identity) {
  final live = ref.watch(activeCallProvider.select((c) => c?.phase == CallPhase.live));
  if (!live) return const Stream.empty();
  final mine = ref.watch(
    activeCallProvider.select((c) => c?.participants.any((p) => p.local && p.identity == identity) ?? false),
  );
  final call = ref.read(activeCallProvider.notifier);
  final probe = ref.read(lagProbeProvider.notifier);
  final meter = _Meter();
  if (!mine) {
    probe.watch(identity);
    ref.onDispose(() => probe.unwatch(identity));
  }
  return poll(ref, const Duration(seconds: 1), () async {
    final engine = call.engine;
    if (engine == null) return null;
    final own = await meter.read(engine, identity, mine: mine);
    if (own == null || mine) return own;
    final direct = engine.participants.any((p) => p.identity == identity && p.direct);
    return probe.complete(identity, own, direct: direct);
  });
});

/// Whether the delay is shown over the large stream.
class LagShown extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;
  void show(bool on) => state = on;
}

final lagShownProvider = NotifierProvider<LagShown, bool>(LagShown.new);

/// While I control someone's screen, the delay goes to the journal: the first question when the
/// mouse is late. Lives as long as the app runs.
final controlLagJournalProvider = Provider<void>((ref) {
  final target = ref.watch(remoteControlProvider.select((s) => s.controlling));
  if (target == null) return;
  var seen = 0;
  ref.listen(streamLagProvider(target), (_, lag) {
    if (lag.value case final now? when seen++ % 10 == 3) appLog.add('Control', '$now');
  });
});
