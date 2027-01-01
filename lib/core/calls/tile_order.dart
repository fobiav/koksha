// The own order of the tiles of a call: until the call ends, and only here.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'calls.dart';

class TileOrder extends Notifier<List<String>> {
  @override
  List<String> build() {
    ref.watch(activeCallProvider.select((c) => c?.call.callId));
    return const [];
  }

  /// [keys] in the chosen order; those never moved come after the others, as they are.
  List<String> apply(List<String> keys) => [
    for (final k in state)
      if (keys.contains(k)) k,
    for (final k in keys)
      if (!state.contains(k)) k,
  ];

  /// Puts one of [shown], as they stand, to another place among them.
  void move(List<String> shown, int from, int to) {
    final next = [...shown];
    next.insert(to, next.removeAt(from));
    // Those not shown now keep what they had.
    state = [...next, ...state.where((k) => !next.contains(k))];
  }
}

final tileOrderProvider = NotifierProvider<TileOrder, List<String>>(TileOrder.new);
