// Unread count, "I am speaking" and "my microphone is off" on the taskbar and in the tray.

import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' show Color, PlatformDispatcher;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/calls/calls.dart';
import '../core/desktop/desktop.dart';
import '../core/extensions/extensions.dart';
import '../core/windows/windows.dart';
import '../features/chats/state/chats_state.dart';
import '../features/spaces/state/spaces_state.dart';
import '../ui/kit/kit.dart';

/// Total unread where notifications are not off.
final totalUnreadProvider = Provider<int>((ref) {
  final chats = ref.watch(roomsProvider).fold(0, (n, r) => n + (r.muted ? 0 : r.unread));
  final spaces = ref.watch(spacesProvider).fold(0, (n, s) => n + (s.space.muted ? 0 : s.unread));
  return chats + spaces;
});

/// Whether I am speaking in a call right now (microphone on and voice heard).
final iSpeakProvider = Provider<bool>(
  (ref) => ref.watch(
    activeCallProvider.select((c) => c?.participants.any((p) => p.local && p.speaking && p.micOn) ?? false),
  ),
);

/// Whether the call hears my microphone; `null` outside calls.
final callMicProvider = Provider<bool?>((ref) => ref.watch(activeCallProvider.select((c) => c?.micOn)));

/// The colour of the icon while an extension changes it; `null` for the usual one.
final markColorProvider = Provider<Color?>((ref) {
  final color = ref.watch(
    extensionsProvider.select((s) => s.marking?.running ?? false ? s.marking?.toggle.color : null),
  );
  return color == null ? null : parseColorHex(color);
});

/// Connected in `SystemServices`.
final unreadBadgesProvider = Provider<void>((ref) {
  final shell = ref.watch(desktopShellProvider);
  if (shell == null) return;
  var turn = 0;
  Future<void> badge() async {
    final mine = ++turn;
    final n = ref.read(totalUnreadProvider);
    // The taskbar has room for one picture: in a call the microphone matters
    // more than the number.
    final png = switch (ref.read(callMicProvider)) {
      final mic? => await callBadgePng(mic: mic, dot: n > 0),
      null => n == 0 ? null : await unreadBadgePng(n),
    };
    // The number could change while drawing.
    if (mine == turn) shell.setUnread(n, png);
  }

  // There are a few pictures, each is drawn once.
  final icons = <(bool, bool, bool, Color?), Future<Uint8List>>{};
  var iconTurn = 0;
  Future<void> icon() async {
    final mine = ++iconTurn;
    final key = (
      ref.read(iSpeakProvider),
      ref.read(totalUnreadProvider) > 0,
      ref.read(callMicProvider) == false,
      ref.read(markColorProvider),
    );
    final png = key == (false, false, false, null)
        ? null
        : await icons.putIfAbsent(
            key,
            () => trayPng(talking: key.$1, dot: key.$2, muted: key.$3, color: key.$4 ?? AppMark.usual),
          );
    if (mine == iconTurn) shell.setTrayIcon(png);
  }

  ref.listen(totalUnreadProvider, fireImmediately: true, (prev, n) {
    badge();
    if ((prev ?? 0) > 0 != n > 0) icon();
  });
  ref.listen(iSpeakProvider, (_, _) => icon());
  Future<void> windowIcon() async {
    final color = ref.read(markColorProvider);
    // Of the sizes the system asks for: a scaled picture is blurred.
    final ratio = PlatformDispatcher.instance.views.firstOrNull?.devicePixelRatio ?? 1;
    // The usual icon is a picture too: when a window has none, the taskbar goes on showing the last one.
    final pictures = [
      for (final size in const [32, 16]) await markPng((size * ratio).round(), color: color ?? AppMark.usual),
    ];
    if (color == ref.read(markColorProvider)) shell.setWindowIcon(pictures);
  }

  ref.listen(markColorProvider, (_, _) {
    icon();
    windowIcon();
  });
  // A new window comes with the usual icon.
  Timer? opened;
  ref.onDispose(() => opened?.cancel());
  ref.listen(appWindowsProvider, (_, _) {
    if (ref.read(markColorProvider) == null) return;
    opened?.cancel();
    opened = Timer(const Duration(milliseconds: 500), windowIcon);
  });
  ref.listen(callMicProvider, (_, _) {
    badge();
    icon();
  });
});
