// The task running on a VPS: installation, update, check or backup. One task at
// a time; the result of installation and check is written to "Own server", a
// backup is downloaded to the downloads folder.

import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/deploy_repository.dart';
import 'my_servers.dart';

enum DeployStatus { running, done, failed }

class DeployJobState {
  const DeployJobState({
    required this.action,
    required this.steps,
    this.current = -1,
    this.log = const [],
    this.status = DeployStatus.running,
    this.outcome,
    this.error,
    this.savedTo,
  });

  final DeployAction action;

  /// Step names in order and the number of the current one (`-1`: not started
  /// yet).
  final List<String> steps;
  final int current;
  final List<String> log;
  final DeployStatus status;
  final DeployOutcome? outcome;
  final Object? error;

  /// Where the backup was downloaded.
  final String? savedTo;

  bool get running => status == DeployStatus.running;

  DeployJobState copyWith({
    int? current,
    List<String>? log,
    DeployStatus? status,
    DeployOutcome? outcome,
    Object? error,
    String? savedTo,
  }) => DeployJobState(
    action: action,
    steps: steps,
    current: current ?? this.current,
    log: log ?? this.log,
    status: status ?? this.status,
    outcome: outcome ?? this.outcome,
    error: error ?? this.error,
    savedTo: savedTo ?? this.savedTo,
  );
}

/// How many log lines to keep in memory.
const _logLimit = 500;

class DeployJob extends Notifier<DeployJobState?> {
  StreamSubscription<DeployEvent>? _sub;

  DeployRepository get _repo => ref.read(deployRepositoryProvider);

  @override
  DeployJobState? build() {
    ref.onDispose(() => _sub?.cancel());
    return null;
  }

  /// Start a task. Returns the final state.
  Future<DeployJobState> start(SshLogin login, DeployAction action, {InstallOptions? options}) {
    final done = Completer<DeployJobState>();
    if (state?.running ?? false) {
      done.complete(state!);
      return done.future;
    }
    final steps = _repo.steps(action, ownImage: options?.image != null);
    state = DeployJobState(action: action, steps: steps);

    void finish(DeployJobState s) {
      state = s;
      if (!done.isCompleted) done.complete(s);
    }

    var ended = false;
    _sub?.cancel();
    _sub = _repo
        .run(login, action, options: options)
        .listen(
          (e) async {
            final s = state!;
            switch (e.kind) {
              case DeployEventKind.step:
                final i = s.steps.indexOf(e.text);
                state = s.copyWith(current: i < 0 ? s.current : i);
              case DeployEventKind.log:
                final log = [...s.log, e.text];
                state = s.copyWith(log: log.length > _logLimit ? log.sublist(log.length - _logLimit) : log);
              case DeployEventKind.failed:
                ended = true;
                finish(s.copyWith(status: DeployStatus.failed, error: e.error));
              case DeployEventKind.done:
                ended = true;
                finish(await _complete(login, s, e.outcome!));
            }
          },
          onError: (Object err) => finish(state!.copyWith(status: DeployStatus.failed, error: err)),
          onDone: () {
            // The stream closed without a result: the core crashed in the
            // middle of the task.
            if (!ended) finish(state!.copyWith(status: DeployStatus.failed));
          },
        );
    return done.future;
  }

  Future<DeployJobState> _complete(SshLogin login, DeployJobState s, DeployOutcome out) async {
    try {
      if (out.installed case final i?) {
        await ref.read(myServersProvider.notifier).put(MyServer.from(login, out.hostKey, i));
      }
      String? savedTo;
      if (out.backup case final b?) {
        final name = b.backup.split('/').last;
        savedTo = '${await _repo.backupDir()}${Platform.pathSeparator}${login.host}-$name';
        await _repo.download(login, b.backup, savedTo);
      }
      return s.copyWith(status: DeployStatus.done, outcome: out, current: s.steps.length, savedTo: savedTo);
    } catch (e) {
      return s.copyWith(status: DeployStatus.failed, outcome: out, error: e);
    }
  }

  /// Forget a finished task.
  void clear() {
    if (state?.running ?? false) return;
    state = null;
  }
}

final deployJobProvider = NotifierProvider<DeployJob, DeployJobState?>(DeployJob.new);
