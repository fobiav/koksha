// Updating the app: a look for a new version at the start and every hour, a
// silent download, installing with a restart. Nothing is installed until the
// person agrees. On a phone the traffic may cost money, so the download waits
// for the person too, and the system installer finishes the work. The work
// itself is in the core (`rust/src/update.rs`).

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../desktop/desktop.dart';
import '../log.dart';
import '../messaging/messaging.dart' show dataDirProvider;
import '../open_file.dart';
import '../platform.dart';
import '../rust/bridge/api/update.dart' as core;
import '../rust/bridge/api/update.dart' show AppRelease, UpdateDownload;

export '../rust/bridge/api/update.dart' show AppRelease, UpdateDownload;

/// Where to get the app by hand.
const releasesPage = 'https://github.com/fobiav/koksha/releases/latest';

/// The build is signed with the permanent key: Android puts a new version over
/// the old one only if both have the same key.
const _signed = bool.fromEnvironment('KOKSHA_SIGNED');

/// The core part; a fake in tests.
class Updater {
  const Updater();

  /// Whether the app can update itself here.
  bool get supported => core.updateSupported() && (_signed || !isAndroid);
  String get version => core.appVersion();
  Future<AppRelease?> check(String dir) => core.updateCheck(dir: dir);
  Stream<UpdateDownload> download(AppRelease release, String dir) => core.updateDownload(release: release, dir: dir);

  /// Starts replacing the app; after that it must exit. On a phone opens the
  /// system installer.
  Future<void> install(String path) => isAndroid
      ? openFile('$path/koksha.apk', mime: 'application/vnd.android.package-archive')
      : core.updateInstall(path: path);
}

final updaterProvider = Provider<Updater>((_) => const Updater());

enum UpdatePhase {
  /// Not checked yet.
  idle,
  checking,

  /// The latest version is installed.
  latest,

  /// Found; the download waits for the person (a phone).
  available,
  downloading,

  /// Downloaded and checked.
  ready,

  /// No connection, a damaged file, the folder of the app is read-only.
  failed,
}

class UpdateState {
  const UpdateState({
    this.phase = UpdatePhase.idle,
    this.release,
    this.percent = 0,
    this.path,
    this.agreed = false,
    this.asked = 0,
  });

  final UpdatePhase phase;

  /// The new version, once found.
  final AppRelease? release;
  final int percent;

  /// Where the new version is unpacked.
  final String? path;

  /// The person pressed "Update": it is installed as soon as it is ready.
  final bool agreed;

  /// Grows every time the person must be answered with a window or a message.
  final int asked;

  UpdateState copyWith({
    UpdatePhase? phase,
    AppRelease? release,
    int? percent,
    String? path,
    bool? agreed,
    int? asked,
  }) => UpdateState(
    phase: phase ?? this.phase,
    release: release ?? this.release,
    percent: percent ?? this.percent,
    path: path ?? this.path,
    agreed: agreed ?? this.agreed,
    asked: asked ?? this.asked,
  );
}

class UpdateController extends Notifier<UpdateState> {
  static const startDelay = Duration(seconds: 3);
  static const checkEvery = Duration(hours: 1);

  final _timers = <Timer>[];

  @override
  UpdateState build() {
    ref.onDispose(_stopTimers);
    return const UpdateState();
  }

  void _stopTimers() {
    for (final t in _timers) {
      t.cancel();
    }
    _timers.clear();
  }

  /// Checks at the start and then every hour. A person who does not see the
  /// window ([hidden]) is not asked.
  void start({required bool hidden}) {
    if (!ref.read(updaterProvider).supported) return;
    _stopTimers();
    _timers
      ..add(Timer(startDelay, () => check(ask: !hidden)))
      ..add(Timer.periodic(checkEvery, (_) => check()));
  }

  /// Looks for a new version and downloads it. [ask]: the person waits for an
  /// answer.
  Future<void> check({bool ask = false}) async {
    if (!ref.read(updaterProvider).supported) return;
    if (state.phase == UpdatePhase.checking) return;
    if (state.phase case UpdatePhase.available || UpdatePhase.downloading || UpdatePhase.ready
        when ask || state.phase != UpdatePhase.available) {
      if (ask) state = state.copyWith(asked: state.asked + 1);
      return;
    }
    final manual = ask && state.phase != UpdatePhase.idle;
    state = UpdateState(phase: UpdatePhase.checking, asked: state.asked);
    try {
      final dir = await _dir();
      final release = await ref.read(updaterProvider).check(dir);
      if (release == null) {
        _done(UpdatePhase.latest, answer: manual);
        return;
      }
      appLog.add('Update', 'version ${release.version} is available');
      state = UpdateState(
        phase: isAndroid ? UpdatePhase.available : UpdatePhase.downloading,
        release: release,
        asked: state.asked + (ask ? 1 : 0),
      );
      if (!isAndroid) await _download(release, dir);
    } catch (e) {
      _failed(e, answer: manual || state.agreed);
    }
  }

  Future<String> _dir() async => '${await ref.read(dataDirProvider.future)}/update';

  Future<void> _download(AppRelease release, String dir) async {
    await for (final e in ref.read(updaterProvider).download(release, dir)) {
      if (e.error case final error?) throw error;
      if (e.path case final path?) {
        state = state.copyWith(phase: UpdatePhase.ready, percent: 100, path: path);
      } else {
        state = state.copyWith(percent: e.percent);
      }
    }
    if (state.phase != UpdatePhase.ready) throw StateError('the download was cut off');
    if (state.agreed) await _install();
  }

  /// "Update": now or as soon as the new version is downloaded.
  Future<void> install() async {
    state = state.copyWith(agreed: true);
    if (state.phase == UpdatePhase.ready) await _install();
    if (state.phase != UpdatePhase.available) return;
    state = state.copyWith(phase: UpdatePhase.downloading);
    try {
      await _download(state.release!, await _dir());
    } catch (e) {
      _failed(e, answer: true);
    }
  }

  /// "Run this version": the new one waits.
  void later() => state = state.copyWith(agreed: false);

  Future<void> _install() async {
    try {
      appLog.add('Update', 'installing ${state.release?.version}');
      await ref.read(updaterProvider).install(state.path!);
      // The installer of a phone closes the app itself; the person may refuse.
      if (isAndroid) state = state.copyWith(agreed: false);
      await appLog.flush();
      ref.read(desktopShellProvider)?.quit();
    } catch (e) {
      _failed(e, answer: true);
    }
  }

  void _done(UpdatePhase phase, {required bool answer}) =>
      state = UpdateState(phase: phase, asked: state.asked + (answer ? 1 : 0));

  void _failed(Object e, {required bool answer}) {
    appLog.error('Update', e);
    _done(UpdatePhase.failed, answer: answer);
  }
}

final updateProvider = NotifierProvider<UpdateController, UpdateState>(UpdateController.new);
