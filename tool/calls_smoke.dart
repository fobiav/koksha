// Checks calls on a real LiveKit server (not in tests: there is no media there): several people
// join, leave, come back at once, lose keys; everyone must hear everyone. Built instead of
// `main.dart`:
//
//   livekit-server --dev --bind 127.0.0.1
//   flutter build linux --release -t tool/calls_smoke.dart
//
// `KOKSHA_SMOKE_SOUND=1`: only a stream of the sound and its equalizer (Windows; something has to
// play). With `KOKSHA_SMOKE_WINDOW=<title>` a minimized window with this title is shared after it.
//
// `KOKSHA_SMOKE_TALK=1`: A and B speak at once with the usual processing, everyone into an own
// PulseAudio microphone (`mic_a`, `mic_b`) and an own output (`out_a`, `out_b`): record the outputs
// and compare them with the microphones.
//
// `KOKSHA_SMOKE_EARS=<ears.exe>` (Windows): A moves around, `tool/ears.cpp` listens to what B really
// plays; the microphone that is off must not be heard from any place. Run it also with
// `KOKSHA_SMOKE_ECHO=1`: with the echo canceller the microphone has one channel, without it two.
//
// `KOKSHA_SMOKE_HIDE=1`: A shares the screen with a picture that always changes, B watches it, hides
// the window and opens it again; the stream must stop and return. With `KOKSHA_ENCODER=system` on
// Windows the stream goes through the encoder of the system, as it would through the video card, and
// with `KOKSHA_DECODER=system` it is decoded in the same way.
//
// `KOKSHA_SMOKE_DIRECT=1`: A shares the screen, B watches it directly, then through the server, then
// directly again.
//
// The microphone must give some sound (for example, a tone in a PulseAudio null sink). The result
// goes to the file from KOKSHA_SMOKE_OUT; the exit code is 0 or 1.
// With `KOKSHA_SMOKE_CLOSE=1` the window is closed at the end like the one of the app, with all the
// libraries cleaning up: the process has to end by itself.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

// ignore: depend_on_referenced_packages
import 'package:connectivity_plus_platform_interface/connectivity_plus_platform_interface.dart';
// Only to sign tokens of the local server; it comes with other packages.
// ignore: depend_on_referenced_packages
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:koksha/core/calls/calls.dart';
import 'package:koksha/core/calls/microphone.dart';
import 'package:koksha/core/calls/voice_place.dart';
import 'package:koksha/core/log.dart';
import 'package:koksha/core/messaging/messaging.dart';
import 'package:koksha/core/rust/bridge/api/video.dart' show videoDecoderState, videoEncoderState;
import 'package:koksha/core/rust/bridge/frb_generated.dart';
import 'package:koksha/core/settings/settings_registry.dart';
import 'package:koksha/core/settings/settings_store.dart';
import 'package:koksha/core/sound/sounds.dart';
import 'package:koksha/core/windows/native_windows.dart' show mainWindow;
import 'package:material_ui/material_ui.dart';
import 'package:window_manager/window_manager.dart' show WindowManager;

import '../test/support/fake_client.dart';
import '../test/support/fake_engine.dart';
import '../test/support/fake_microphone.dart';

/// What tells how loud both channels of a program are.
final _ears = Platform.environment['KOKSHA_SMOKE_EARS'];
final _hide = Platform.environment['KOKSHA_SMOKE_HIDE'] != null;
final _direct = Platform.environment['KOKSHA_SMOKE_DIRECT'] != null;
final _talk = Platform.environment['KOKSHA_SMOKE_TALK'] != null;
final _log = StringBuffer();
var _failed = false;

/// The check has ended: the participants may close.
var _over = false;

void _say(String line) {
  _log.writeln(line);
  stdout.writeln(line);
}

String _token(String identity) {
  String part(List<int> b) => base64Url.encode(b).replaceAll('=', '');
  final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
  final head = part(utf8.encode('{"alg":"HS256","typ":"JWT"}'));
  final body = part(
    utf8.encode(
      jsonEncode({
        'iss': 'devkey',
        'sub': identity,
        'nbf': now - 10,
        'exp': now + 3600,
        'video': {'roomJoin': true, 'room': 'smoke', 'canPublish': true, 'canSubscribe': true, 'canPublishData': true},
      }),
    ),
  );
  final sign = Hmac(sha256, utf8.encode('secret')).convert(utf8.encode('$head.$body'));
  return '$head.$body.${part(sign.bytes)}';
}

/// Messages between the processes: a JSON object per line.
extension on Socket {
  void tell(Map<String, Object?> m) => write('${jsonEncode(m)}\n');
  Stream<Map<String, Object?>> get told => cast<List<int>>()
      .transform(utf8.decoder)
      .transform(const LineSplitter())
      .map((l) => jsonDecode(l) as Map<String, Object?>);
}

/// The Koksha server in the main process: who is in the call; keys go between devices with a delay
/// and can be lost.
class _Server {
  final people = <_Person>[];
  final members = <({String user, int at})>[];
  int _at = 0;

  /// Keys to these people do not arrive.
  final losing = <String>{};

  static const delay = Duration(milliseconds: 60);

  Map<String, Object?> get info => {
    'id': 'c',
    'members': [
      for (final m in members) {'user': m.user, 'at': m.at},
    ],
  };

  void _later(_Person p, Map<String, Object?> m) => unawaited(Future.delayed(delay, () => p.socket.tell(m)));

  void _tell() {
    final now = members.isEmpty ? null : info;
    for (final p in people) {
      _later(p, {'t': 'call', 'call': now});
    }
  }

  void handle(_Person from, Map<String, Object?> m) {
    switch (m['t']) {
      case 'hears':
        from.hears = {...(m['who']! as List).cast<String>()};
      case 'sees':
        from
          ..fps = m['fps']! as int
          ..height = m['height']! as int
          ..moves = m['moves']! as int
          ..measured = m['measured']! as int
          ..lag = m['lag']! as String
          ..allLag = m['allLag']! as bool
          ..direct = m['direct']! as bool
          ..line = m['line']! as bool
          ..stream = m['stream']! as String
          ..card = m['card']! as String;
      case 'done':
        from.done(m['command']! as int, m['error'] as String?);
      case 'ask':
        if (m['what'] == 'join' && !members.any((x) => x.user == from.user)) {
          members.add((user: from.user, at: ++_at));
          _tell();
        }
        if (m['what'] == 'leave') {
          members.removeWhere((x) => x.user == from.user);
          _tell();
        }
        _later(from, {'t': 'answer', 'n': m['n'], 'call': members.isEmpty ? null : info});
      case 'key':
        final to = (m['to']! as List).cast<String>();
        for (final p in people) {
          if (p == from || !members.any((x) => x.user == p.user) || losing.contains(p.user)) continue;
          if (to.isEmpty || to.contains('${p.user}|D')) _later(p, {...m, 'from': from.user});
        }
    }
  }
}

/// A participant as the main process sees them.
class _Person {
  _Person(this.user, this.socket);

  final String user;
  final Socket socket;
  int pid = 0;
  Set<String> hears = {};
  final _running = <int, Completer<void>>{};
  int _last = 0;

  void done(int command, String? error) {
    final c = _running.remove(command);
    error == null ? c?.complete() : c?.completeError(StateError(error));
  }

  Future<void> _command(String what, [String? user]) {
    final n = ++_last;
    final done = _running[n] = Completer<void>();
    socket.tell({'t': what, 'user': user, 'command': n});
    return done.future;
  }

  Future<void> join() => _command('join');
  Future<void> leave() => _command('leave');
  Future<void> share() => _command('share');

  /// The cursor goes out of the picture of the own stream or back into it.
  Future<void> cursor(bool shown) => _command(shown ? 'cursor' : 'no cursor');

  /// The voice goes to `pan distance` or, with an empty text, back to normal.
  Future<void> place(String at) => _command('place', at);

  Future<void> turnMicrophone() => _command('mic');

  Future<void> watch(String user) => _command('watch', user);

  /// Only the sound of the screen (Windows).
  Future<void> shareSound() => _command('sound');

  Future<void> listen(String user) => _command('listen', user);

  /// A window by a part of its title; it must be minimized.
  Future<void> shareMinimized(String title) => _command('minimized', title);

  /// Whether streams may go past the server.
  Future<void> directly(bool on) => _command(on ? 'directly' : 'through the server');

  /// The watched stream comes past the server.
  bool direct = false;

  /// The input goes past the interface of both.
  bool line = false;

  /// Takes the mouse of this person and moves it.
  Future<void> control(String user) => _command('control', user);

  /// How many times the statistics of the call were measured.
  int measured = 0;

  /// Where the delay of the watched stream comes from; every step is known.
  String lag = '';
  bool allLag = false;

  /// How many times the equalizer of the stream has moved.
  int moves = 0;

  /// What the last seconds of the own or the watched stream were like.
  String stream = '';

  /// What compresses the own stream.
  String card = '';

  /// The window goes out of sight or comes back.
  Future<void> show(bool on) => _command(on ? 'show' : 'hide');

  /// Frames per second and height of the watched stream.
  int fps = 0, height = 0;
}

/// The client of a participant, in a process of their own.
class _Client extends FakeClient {
  _Client(this.user, this.socket);

  final String user;
  final Socket socket;
  final _asked = <int, Completer<CallInfo?>>{};
  int _n = 0;

  CallInfo? _info(Object? raw) {
    if (raw is! Map) return null;
    return CallInfo(
      callId: raw['id'] as String,
      roomId: '!r',
      startedBy: 'a@x',
      startedAt: 1,
      members: [
        for (final m in raw['members'] as List)
          CallMemberInfo(
            user: (m as Map)['user'] as String,
            name: m['user'] as String,
            deviceId: 'D',
            joinedAt: m['at'] as int,
            muted: false,
            me: m['user'] == user,
          ),
      ],
    );
  }

  void handle(Map<String, Object?> m) {
    switch (m['t']) {
      case 'call':
        push(ClientUpdate(kind: UpdateKind.call, roomId: '!r', users: const [], call: _info(m['call'])));
      case 'answer':
        _asked.remove(m['n'])?.complete(_info(m['call']));
      case 'key':
        push(
          ClientUpdate(
            kind: UpdateKind.callKey,
            roomId: '!r',
            users: const [],
            callKey: CallKey(
              roomId: '!r',
              callId: m['call']! as String,
              key: base64Decode(m['key']! as String),
              index: m['index']! as int,
              sender: m['from']! as String,
              senderDevice: 'D',
            ),
          ),
        );
    }
  }

  Future<CallInfo?> _ask(String what) {
    final n = _n++;
    final answer = _asked[n] = Completer();
    socket.tell({'t': 'ask', 'what': what, 'n': n});
    return answer.future;
  }

  @override
  String me() => user;

  @override
  Future<JoinedCall> joinCall({required String roomId}) async => JoinedCall(
    call: (await _ask('join'))!,
    url: 'ws://127.0.0.1:7880',
    livekitRoom: 'smoke',
    token: _token('$user|D'),
    identity: '$user|D',
  );

  @override
  Future<void> leaveCall({required String roomId}) => _ask('leave');

  @override
  Future<CallInfo?> call({required String roomId}) => _ask('call');

  @override
  Future<void> sendCallKey({
    required String roomId,
    required String callId,
    required List<int> key,
    required int index,
    required List<String> to,
  }) async => socket.tell({'t': 'key', 'call': callId, 'key': base64Encode(key), 'index': index, 'to': to});
}

/// The screen lets itself be controlled and does nothing.
class _StillInput implements RemoteInput {
  @override
  bool get supported => true;

  @override
  (int, int)? begin(ScreenSource source) => (1920, 1080);

  @override
  String journal() => '';

  @override
  double? delay() => null;

  @override
  RemoteCursor? cursor() => null;

  @override
  bool stopPressed() => false;

  @override
  Object? noSuchMethod(Invocation invocation) => null;
}

/// The process of one participant: does what the main one says and tells whom it hears.
Future<void> _participant(String user, int port) async {
  await RustLib.init();
  final socket = await Socket.connect('127.0.0.1', port);
  final client = _Client(user, socket);
  final box = ProviderContainer(
    overrides: [
      clientProvider.overrideWithValue(client),
      soundPlayerProvider.overrideWithValue(FakeSounds()),
      callCipherProvider.overrideWithValue(FakeCipher()),
      if (_direct) remoteInputProvider.overrideWithValue(_StillInput()),
      if (_ears == null) microphoneProvider.overrideWithValue(FakeMicrophone()..supported = false),
    ],
  );
  // The tone in the microphone is steady, noise suppression would remove it.
  box.read(settingsProvider.notifier)
    ..set(noiseSuppressionSetting, _talk && Platform.environment['KOKSHA_SMOKE_TALK'] == '1')
    ..set(
      echoCancellationSetting,
      _ears != null
          ? Platform.environment['KOKSHA_SMOKE_ECHO'] != null
          : _talk && Platform.environment['KOKSHA_SMOKE_TALK'] != 'raw',
    )
    ..set(autoGainSetting, false);
  if (Platform.environment['KOKSHA_SMOKE_QUALITY'] case final name?) {
    box.read(settingsProvider.notifier).set(screenQualitySetting, ScreenQuality.values.byName(name));
  }
  if (Platform.environment['KOKSHA_SMOKE_CODEC'] case final name?) {
    box.read(settingsProvider.notifier).set(screenCodecSetting, ScreenCodec.values.byName(name));
  }
  box.read(settingsProvider.notifier).set(directStreamsBigSetting, _direct);
  // One microphone hears everything that is played here: only B plays, and quietly.
  if (_ears != null) box.read(settingsProvider.notifier).set(callVolumeSetting, user == 'b@x' ? 25.0 : 0.0);
  box.listen(activeCallProvider, (_, _) {});
  if (Platform.environment['KOKSHA_SMOKE_FLOW'] != 'off') {
    box.listen(streamFlowProvider, (_, now) => appLog.add('Stream', 'flow: $now'));
  }
  await appLog.open('${Directory.systemTemp.path}/koksha-smoke-${user.split('@').first}');
  final ctl = box.read(activeCallProvider.notifier);
  // What the "Connection" page shows; the counter tells that it goes on.
  var measured = 0;
  box.listen(callStatsProvider, (_, s) {
    if (s.value?.ping != null) measured++;
  });
  // Where the delay of the stream comes from; the sharer answers.
  box.listen(lagProbeProvider, (_, _) {});
  StreamLag? lag;
  if (_direct && user == 'b@x') box.listen(streamLagProvider('a@x|D'), (_, now) => lag = now.value);
  final remote = box.read(remoteControlProvider.notifier);
  box.listen(remoteControlProvider.select((s) => s.requests), (_, who) => who.forEach(remote.allow));
  if (_hide || _direct) {
    mainWindow();
    runApp(UncontrolledProviderScope(container: box, child: const _Screens()));
  }
  socket.tell({'t': 'hello', 'user': user, 'pid': pid});
  Timer.periodic(const Duration(milliseconds: 30), (_) {
    socket.tell({
      't': 'hears',
      'who': [
        for (final p in box.read(activeCallProvider)?.participants ?? const <EngineParticipant>[])
          if (!p.local && p.speaking) p.user,
      ],
    });
  });
  var moves = 0;
  if (Platform.environment['KOKSHA_SMOKE_SOUND'] != null) {
    var last = const <double>[];
    box.listen(screenLevelsProvider('a@x|D'), (_, levels) {
      final now = levels.value ?? const [];
      if (now.any((v) => v > 0) && !listEquals(now, last)) moves++;
      last = now;
    });
  }
  VideoStats? before;
  var second = 0;
  var stream = '';
  Timer.periodic(const Duration(seconds: 1), (_) async {
    final stats = await ctl.engine?.stats();
    final video = stats?.videoIn ?? stats?.videoOut;
    if (second++ % 5 == 0) {
      stream = '${video?.since(before)}';
      before = video;
    }
    socket.tell({
      't': 'sees',
      'fps': video?.fps ?? 0,
      'height': video?.height ?? 0,
      'moves': moves,
      'measured': measured,
      'direct': box.read(activeCallProvider)?.participants.any((p) => p.direct) ?? false,
      'stream': stream,
      'lag': '${lag ?? ''}',
      'allLag': lag != null && lag!.whole && lag!.steps.length == LagStep.values.length,
      'line': remote.lineTrip('a@x|D') != null,
      'card': stats?.videoIn == null ? videoEncoderState() : videoDecoderState(),
    });
  });
  await for (final m in socket.told) {
    Future<void> run(Future<void> f) {
      final done = {'t': 'done', 'command': m['command']};
      return f.then((_) => socket.tell(done), onError: (Object e) => socket.tell({...done, 'error': '$e'}));
    }

    switch (m['t']) {
      case 'join':
        unawaited(run(ctl.join('!r')));
      case 'leave':
        unawaited(run(ctl.leave()));
      case 'share':
        unawaited(run(ctl.screenSources().then((s) => ctl.startScreenShare(s.firstWhere((x) => !x.window)))));
      case 'sound':
        unawaited(
          run(
            ctl.screenSources().then(
              (s) => ctl.startScreenShare(s.firstWhere((x) => !x.window), mode: ScreenMode.sound),
            ),
          ),
        );
      case 'minimized':
        unawaited(
          run(
            ctl.screenSources().then((s) {
              final window = s.firstWhere((x) => x.name.contains(m['user']! as String));
              if (!window.minimized) throw StateError('the window is open');
              return ctl.startScreenShare(window, mode: ScreenMode.video);
            }),
          ),
        );
      case 'show':
        final window = WindowManager.instance.getCurrent();
        Platform.isWindows ? window?.restore() : window?.show();
        unawaited(run(Future.value()));
      case 'hide':
        final window = WindowManager.instance.getCurrent();
        Platform.isWindows ? window?.minimize() : window?.hide();
        unawaited(run(Future.value()));
      case 'directly' || 'through the server':
        box.read(settingsProvider.notifier).set(directStreamsBigSetting, m['t'] == 'directly');
        unawaited(run(ctl.startScreenShare(ctl.sharedSource!)));
      case 'cursor':
        unawaited(run(ctl.setScreenCursor(true)));
      case 'no cursor':
        unawaited(run(ctl.setScreenCursor(false)));
      case 'place':
        final at = m['user']! as String;
        final place = switch (at.split(' ').map(double.tryParse).toList()) {
          [final pan?, final distance?] => VoicePlace(pan: pan, distance: distance),
          _ => null,
        };
        box.read(voicePlaceProvider.notifier).set('smoke', place);
        unawaited(run(Future.value()));
      case 'mic':
        box.read(selfAudioProvider.notifier).toggleMic();
        unawaited(run(Future.value()));
      case 'watch':
        unawaited(run(ctl.watchScreen('${m['user']}|D', ScreenWatch.full)));
      case 'control':
        final to = '${m['user']}|D';
        unawaited(run(remote.ask(to)));
        var step = 0;
        Timer.periodic(const Duration(milliseconds: 8), (_) => remote.move(step++ % 100 / 100, 0.5));
      case 'listen':
        unawaited(run(ctl.watchScreen('${m['user']}|D', ScreenWatch.sound)));
      default:
        client.handle(m);
    }
  }
  exit(0);
}

/// Waits until everyone in the call hears everyone else, for a second without a break.
Future<void> _heard(String what, _Server server, {int limit = 15}) async {
  // A build machine with Windows has no sound devices unless they were added.
  if (Platform.isWindows && Platform.environment['KOKSHA_SMOKE_SOUND'] == null) return;
  final clock = Stopwatch()..start();
  int? since;
  var missing = '';
  while (clock.elapsed.inSeconds < limit) {
    final here = [
      for (final p in server.people)
        if (server.members.any((m) => m.user == p.user)) p,
    ];
    missing = [
      for (final p in here)
        for (final other in here)
          if (other != p && !p.hears.contains(other.user)) '${p.user} does not hear ${other.user}',
    ].join(', ');
    if (missing.isEmpty) {
      since ??= clock.elapsedMilliseconds;
      if (clock.elapsedMilliseconds - since > 1000) return _say('ok   $what: heard in $since ms');
    } else {
      since = null;
    }
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
  _failed = true;
  _say('FAIL $what: $missing');
}

Future<void> _run() async {
  final server = _Server();
  final socket = await ServerSocket.bind('127.0.0.1', 0);
  final all = Completer<void>();
  socket.listen((s) {
    _Person? person;
    s.told.listen((m) {
      if (person case final p?) return server.handle(p, m);
      server.people.add(person = _Person(m['user']! as String, s)..pid = m['pid']! as int);
      if (server.people.length == 3) all.complete();
    });
  });
  for (final user in ['a@x', 'b@x', 'c@x']) {
    unawaited(
      Process.run(
        Platform.resolvedExecutable,
        const [],
        environment: {
          'KOKSHA_SMOKE_USER': user,
          'KOKSHA_SMOKE_PORT': '${socket.port}',
          if (_talk) 'PULSE_SOURCE': 'mic_${user[0]}.monitor',
          if (_talk) 'PULSE_SINK': 'out_${user[0]}',
        },
      ).then((r) {
        if (_over) return;
        _failed = true;
        _say('FAIL $user closed by itself, code ${r.exitCode}\n${r.stderr}');
      }),
    );
  }
  await all.future.timeout(const Duration(seconds: 60));
  server.people.sort((a, b) => a.user.compareTo(b.user));
  final [a, b, c] = server.people;
  Future<void> timed(String what, Future<void> f) async {
    final clock = Stopwatch()..start();
    await f;
    _say('     $what: ${clock.elapsedMilliseconds} ms');
  }

  await timed('A joins', a.join());
  if (_direct) {
    await a.turnMicrophone();
    final before = a.measured;
    await Future<void>.delayed(const Duration(seconds: 5));
    _failed |= a.measured <= before;
    _say('${a.measured > before ? 'ok  ' : 'FAIL'} the statistics of a silent one alone in the call');
    await a.turnMicrophone();
  }
  await timed('B joins', b.join());
  if (_talk) return Future<void>.delayed(const Duration(seconds: 20));
  if (_ears case final ears?) return _places(a, b, ears);
  await _heard('two people', server);
  await timed('C joins', c.join());
  await _heard('three people', server);
  if (int.tryParse(Platform.environment['KOKSHA_SMOKE_HURRY'] ?? '') case final times?) {
    await _hurry(b, times);
    return _heard('after the quick leaves', server);
  }
  if (Platform.environment['KOKSHA_SMOKE_SOUND'] != null) {
    await a.shareSound();
    await b.listen('a@x');
    await _moves('the equalizer of my own stream', a);
    await _moves('the equalizer of the stream I listen to', b);
    // Another stream instead of this one: its sound is another track.
    await a.share();
    await a.shareSound();
    await _moves('the equalizer after a change of the stream', b);
    if (Platform.environment['KOKSHA_SMOKE_WINDOW'] case final title?) {
      await a.shareMinimized(title);
      await b.watch('a@x');
      await _seen('a minimized window', b);
      await Future<void>.delayed(const Duration(seconds: 12));
      _say('     sending ${a.stream}\n     receiving ${b.stream}');
    }
    return;
  }
  if (_hide) return _hiding(a, b);
  if (_direct) return _directly(a, b);
  final streamOnly = Platform.environment['KOKSHA_SMOKE_STREAM'] != null;
  for (var i = 1; i <= 4 && !streamOnly; i++) {
    await b.leave();
    await b.join();
    await _heard('B left and came back at once, $i', server);
  }
  for (var i = 1; i <= 3 && !streamOnly; i++) {
    await a.leave();
    await a.join();
    await _heard('the keeper left and came back at once, $i', server);
  }
  await Future.wait([a.leave(), b.leave()]);
  await Future.wait([a.join(), b.join()]);
  await _heard('two left and came back together', server);

  server.losing.add('c@x');
  await b.leave();
  await b.join();
  await Future<void>.delayed(const Duration(seconds: 2));
  server.losing.clear();
  await _heard('C did not get the new key', server);

  server.losing.add('b@x');
  await b.leave();
  unawaited(b.join());
  await Future<void>.delayed(const Duration(seconds: 3));
  server.losing.clear();
  await _heard('B joined and got no key', server);

  // The own stream and the watched one return by themselves too.
  await a.share();
  await b.watch('a@x');
  await _seen('the stream', b);
  // The same as when someone starts and stops controlling the screen.
  await a.cursor(false);
  await _seen('the stream without the cursor', b);
  await a.cursor(true);
  await _seen('the stream with the cursor again', b);
  await a.cursor(false);
  if (streamOnly) {
    await Future<void>.delayed(Duration(seconds: int.parse(Platform.environment['KOKSHA_SMOKE_STREAM']!)));
    return _say('     sending ${a.stream}\n     receiving ${b.stream}');
  }
  await _restartCallServer(Duration.zero);
  await Future<void>.delayed(const Duration(seconds: 3));
  await _heard('the call server was restarted', server, limit: 60);
  await _seen('the stream after the restart', b);
  await _restartCallServer(const Duration(seconds: 60));
  await _heard('the call server was down for long', server, limit: 60);
  await _seen('the stream after a long break', b);
  await Future.wait([a.leave(), b.leave(), c.leave()]);
}

/// Someone presses "leave" at any moment of joining, many times in a row.
Future<void> _hurry(_Person who, int times) async {
  final random = Random(1);
  for (var i = 1; i <= times; i++) {
    await who.leave().timeout(const Duration(seconds: 15), onTimeout: () => throw StateError('stuck leaving, $i'));
    // Hung up while joining: not an error of the check.
    final joined = who.join()..ignore();
    // First while the microphone is being added, then while connecting too.
    final connected = i <= times / 2;
    if (connected) {
      await joined.timeout(const Duration(seconds: 15), onTimeout: () => throw StateError('stuck joining, $i'));
    }
    await Future<void>.delayed(Duration(milliseconds: random.nextInt(connected ? 60 : 160)));
  }
  _say('ok   $times quick leaves');
  // The very last join must win: nothing from the calls hung up before may get in its way.
  await who.leave();
  await who.join().timeout(const Duration(seconds: 3), onTimeout: () => throw StateError('the last join is stuck'));
}

/// Where B really hears A from.
Future<void> _places(_Person a, _Person b, String ears) async {
  Future<void> check(String what, bool Function(double left, double right) right) async {
    // A place takes a moment to get through the network.
    await Future<void>.delayed(const Duration(milliseconds: 2500));
    final r = await Process.run(ears, ['${b.pid}', '3000']);
    final said = (r.stdout as String).trim();
    final [left, other, ...] = [...said.split(' ').map(double.tryParse), null, null];
    final ok = left != null && other != null && right(left, other);
    _failed |= !ok;
    _say('${ok ? 'ok  ' : 'FAIL'} $what: left, right, dB: $said ${r.stderr}');
  }

  bool same(double l, double r) => l > -60 && (l - r).abs() < 1.5;
  bool silent(double l, double r) => l < -75 && r < -75;
  await check('as usual', same);
  await a.place('-1 0');
  await check('at the left ear', (l, r) => l > -60 && l - r > 12);
  await a.place('1 0');
  await check('at the right ear', (l, r) => r > -60 && r - l > 12);
  await a.turnMicrophone();
  await check('the microphone is off', silent);
  await a.place('-1 0');
  await check('the microphone is off and the voice is moved', silent);
  await a.turnMicrophone();
  await check('the microphone is on again, at the left ear', (l, r) => l > -60 && l - r > 12);
  await a.place('');
  await check('as usual again', same);
  await a.turnMicrophone();
  await a.place('1 0');
  await check('moved while the microphone is off', silent);
  await a.turnMicrophone();
  await check('and then turned on', (l, r) => r > -60 && r - l > 12);
  await b.leave();
  await b.join();
  await check('B left and came back', (l, r) => r > -60 && r - l > 12);
  await a.leave();
  await a.join();
  await check('A left and came back', (l, r) => r > -60 && r - l > 12);
}

/// Shared screens as the app shows them, and something that never stands still.
class _Screens extends ConsumerStatefulWidget {
  const _Screens();

  @override
  ConsumerState<_Screens> createState() => _ScreensState();
}

class _ScreensState extends ConsumerState<_Screens> {
  /// Only where the screen is shared from, and slowly: without a video card three moving windows take
  /// the whole computer, and calls cannot even connect.
  late final _timer = Timer.periodic(const Duration(milliseconds: 100), (_) {
    final people = ref.read(activeCallProvider)?.participants ?? const <EngineParticipant>[];
    if (people.any((p) => p.local && p.screenOn)) _frame.value++;
  });
  final _frame = ValueNotifier(0);

  @override
  void initState() {
    super.initState();
    _timer;
  }

  @override
  void dispose() {
    _timer.cancel();
    _frame.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final call = ref.watch(activeCallProvider);
    final engine = ref.read(activeCallProvider.notifier).engine;
    return MaterialApp(
      home: Column(
        children: [
          for (final p in call?.participants ?? const <EngineParticipant>[])
            if (p.local ? p.screenOn : p.watching)
              Expanded(child: engine?.screenOf(p.identity) ?? const Text('no picture')),
          ValueListenableBuilder(
            valueListenable: _frame,
            builder: (_, frame, _) => CustomPaint(size: const Size(400, 200), painter: _Noise(frame)),
          ),
        ],
      ),
    );
  }
}

class _Noise extends CustomPainter {
  const _Noise(this.frame);

  final int frame;

  @override
  void paint(Canvas canvas, Size size) {
    final random = Random(frame);
    final paint = Paint();
    for (var i = 0; i < 100; i++) {
      paint.color = Color(0xff000000 | random.nextInt(0xffffff));
      canvas.drawRect(
        Offset(random.nextDouble() * size.width, random.nextDouble() * size.height) & const Size(60, 40),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_Noise old) => old.frame != frame;
}

Future<void> _directly(_Person a, _Person b) async {
  Future<void> way(String what, bool direct) async {
    await _seen(what, b);
    final clock = Stopwatch()..start();
    while (b.direct != direct && clock.elapsed.inSeconds < 10) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    final ok = b.direct == direct;
    _failed |= !ok;
    final before = (a: a.measured, b: b.measured);
    await Future<void>.delayed(const Duration(seconds: 8));
    // A closed direct connection once stopped them for the rest of the call.
    final goes = a.measured > before.a && b.measured > before.b;
    _failed |= !goes;
    if (!goes) _say('FAIL $what: the statistics have stopped');
    _failed |= !b.allLag;
    if (!b.allLag) _say('FAIL $what: not every step of the delay is known');
    _say(
      '${ok ? 'ok  ' : 'FAIL'} $what: ${b.direct ? 'directly' : 'through the server'}\n'
      '     sending ${a.stream}\n     receiving ${b.stream}\n     ${b.lag}',
    );
  }

  await a.share();
  await b.watch('a@x');
  await way('the stream', true);
  await a.cursor(false);
  await way('without the cursor', true);
  await a.cursor(true);
  await a.directly(false);
  await way('switched to the server', false);
  await a.directly(true);
  await way('switched back', true);
  await b.control('a@x');
  await way('B controls', true);
  _failed |= !b.line;
  _say(b.line ? 'ok   the input goes past the interface' : 'FAIL the input goes with the messages of the call');
  await b.leave();
  await b.join();
  await b.watch('a@x');
  await way('B left and came back', true);
}

Future<void> _hiding(_Person a, _Person b) async {
  await a.share();
  await b.watch('a@x');
  await _seen('the stream', b);
  await Future<void>.delayed(const Duration(seconds: 12));
  _say('     sending ${a.stream}; ${a.card}\n     receiving ${b.stream}; ${b.card}');
  await b.show(false);
  final clock = Stopwatch()..start();
  // The server is told a moment later, not at every quick look at the desktop.
  while (b.fps > 0 && clock.elapsed.inSeconds < 15) {
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }
  await Future<void>.delayed(const Duration(seconds: 3));
  final stopped = b.fps == 0;
  _failed |= !stopped;
  _say(
    '${stopped ? 'ok  ' : 'FAIL'} the window is hidden: ${b.fps} frames, stopped in ${clock.elapsedMilliseconds} ms',
  );
  await b.show(true);
  await _seen('the window is open again', b);
  await Future<void>.delayed(const Duration(seconds: 4));
  _say('     sending ${a.stream}; ${a.card}\n     receiving ${b.stream}');
}

Future<void> _moves(String what, _Person person) async {
  final before = person.moves, clock = Stopwatch()..start();
  while (clock.elapsed.inSeconds < 20) {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    if (person.moves > before + 20) return _say('ok   $what: moves');
  }
  _failed = true;
  _say('FAIL $what: ${person.moves - before} moves in ${clock.elapsed.inSeconds} s');
}

Future<void> _seen(String what, _Person viewer) async {
  final clock = Stopwatch()..start();
  viewer.fps = 0;
  while (clock.elapsed.inSeconds < 30) {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    if (viewer.fps > 0) return _say('ok   $what: seen in ${clock.elapsedMilliseconds} ms, ${viewer.height}p');
  }
  _failed = true;
  _say('FAIL $what: not seen');
}

/// `KOKSHA_SMOKE_LIVEKIT` is a command that starts LiveKit in the background.
Future<void> _restartCallServer(Duration down) async {
  // Not a polite stop: LiveKit would wait for the participants to leave.
  await Process.run('pkill', ['-9', '-x', 'livekit-server']);
  await Future<void>.delayed(down + const Duration(milliseconds: 500));
  await Process.run('sh', ['-c', Platform.environment['KOKSHA_SMOKE_LIVEKIT']!]);
}

/// A build machine has no NetworkManager, LiveKit would think there is no network.
class _Online extends ConnectivityPlatform {
  @override
  Future<List<ConnectivityResult>> checkConnectivity() async => [ConnectivityResult.ethernet];

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged => const Stream.empty();
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  ConnectivityPlatform.instance = _Online();
  runApp(const SizedBox());
  if (Platform.environment['KOKSHA_SMOKE_USER'] case final user?) {
    try {
      return await _participant(user, int.parse(Platform.environment['KOKSHA_SMOKE_PORT']!));
    } catch (e, st) {
      stderr.writeln('$e\n$st');
      await stderr.flush();
      exit(1);
    }
  }
  try {
    await _run().timeout(const Duration(minutes: 7));
  } catch (e, st) {
    _failed = true;
    _say('FAIL $e\n$st');
  }
  _over = true;
  if (Platform.environment['KOKSHA_SMOKE_OUT'] case final path?) await File(path).writeAsString(_log.toString());
  if (Platform.environment['KOKSHA_SMOKE_CLOSE'] != null) {
    WindowManager.instance.getCurrent()?.close();
    return;
  }
  exit(_failed ? 1 : 0);
}
