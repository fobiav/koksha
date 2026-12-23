import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Asks [ask] at once and then every [every] while the provider is watched. The
/// next question comes after the previous answer.
Stream<T> poll<T>(Ref ref, Duration every, Future<T> Function() ask) {
  final out = StreamController<T>();
  Timer? timer;
  Future<void> next() async {
    final value = await ask();
    if (out.isClosed) return;
    out.add(value);
    timer = Timer(every, next);
  }

  ref.onDispose(() {
    timer?.cancel();
    out.close();
  });
  unawaited(next());
  return out.stream;
}
