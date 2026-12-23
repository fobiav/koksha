// Connection to the server: ping and, for an admin, the server load. Polled
// only while someone looks at the numbers.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../poll.dart';
import 'messaging.dart';

const _pollEvery = Duration(milliseconds: 2500);

/// Server response time, ms; `null` if it did not answer.
final serverPingProvider = StreamProvider.autoDispose<int?>((ref) => _poll(ref, (c) => c.serverPing()));

/// Server load (admins only).
final serverLoadProvider = StreamProvider.autoDispose<ServerLoad?>((ref) => _poll(ref, (c) => c.serverLoad()));

Stream<T?> _poll<T>(Ref ref, Future<T> Function(KokshaClient c) ask) {
  final c = ref.watch(clientProvider);
  if (c == null) return const Stream.empty();
  return poll(ref, _pollEvery, () async {
    try {
      return await ask(c);
    } catch (_) {
      return null;
    }
  });
}
