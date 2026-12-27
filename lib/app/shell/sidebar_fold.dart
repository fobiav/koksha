// The side panel folded to a strip of avatars.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/settings/settings_store.dart';

class SidebarFold {
  const SidebarFold({required this.folded, this.searching = false});

  final bool folded;

  /// The search needs the whole width: until it ends the panel is unfolded.
  final bool searching;

  bool get strip => folded && !searching;
}

class SidebarFoldController extends Notifier<SidebarFold> {
  static const _key = 'layout.sidebar_folded';

  /// This near to the strip the panel gives way. Until then it keeps its smallest width.
  static const _give = 32.0;

  @override
  SidebarFold build() => SidebarFold(folded: ref.watch(settingsBackendProvider).load()[_key] == '1');

  void search(bool on) {
    if (state.folded && state.searching != on) state = SidebarFold(folded: true, searching: on);
  }

  /// Where the edge has been dragged to; `null` while nobody drags.
  double? _dragged;

  /// [from]: the width on the screen, [strip]: that of the strip.
  void drag(double delta, {required double from, required double strip}) {
    final at = _dragged = (_dragged ?? from) + delta;
    final folded = at < strip + _give;
    if (!folded) ref.read(sidebarWidthProvider.notifier).set(at);
    if (folded != state.folded || state.searching) state = SidebarFold(folded: folded);
  }

  void drop() {
    _dragged = null;
    ref.read(sidebarWidthProvider.notifier).save();
    unawaited(ref.read(settingsBackendProvider).save(_key, state.folded ? '1' : '0'));
  }
}

final sidebarFoldProvider = NotifierProvider<SidebarFoldController, SidebarFold>(SidebarFoldController.new);
