import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'log.dart';

/// An answer that takes longer will not come.
const _patience = Duration(seconds: 10);

/// Asks [ask] at once and then every [every] while the provider is watched. The
/// next question comes after the previous answer; without an answer the last value stays, and the
/// questions go on.
Stream<T> poll<T>(Ref ref, Duration every, Future<T> Function() ask) {
  final out = StreamController<T>();
  Timer? timer;
  var said = false;
  Future<void> next() async {
    try {
      final value = await ask().timeout(_patience);
      if (out.isClosed) return;
      out.add(value);
    } catch (e) {
      if (out.isClosed) return;
      if (!said) appLog.add('App', 'no answer to a repeated question ($T): $e');
      said = true;
    }
    timer = Timer(every, next);
  }

  ref.onDispose(() {
    timer?.cancel();
    out.close();
  });
  unawaited(next());
  return out.stream;
}
