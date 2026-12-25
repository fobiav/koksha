// Cards at the top right: messages from other chats while the app window is in
// front.

import 'dart:math';

import 'package:flutter/painting.dart' show EdgeInsets, Size;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../messaging/messaging.dart';
import '../settings/settings_store.dart';
import '../windows/windows.dart';

class Notice {
  const Notice({
    required this.id,
    required this.payload,
    required this.address,
    required this.title,
    required this.text,
    this.life = messageLife,
  });

  static const messageLife = Duration(seconds: 6);

  /// A call rings for longer than a message is read.
  static const callLife = Duration(seconds: 40);

  final int id;

  /// What to open on a press, same as for a system notification.
  final String payload;

  /// Who wrote (for the avatar); empty if unknown.
  final String address;
  final String title;
  final String text;

  /// How long the card stays.
  final Duration life;
}

class Notices extends Notifier<List<Notice>> {
  /// No more cards than this at once.
  static const max = 3;
  int _next = 0;

  @override
  List<Notice> build() {
    ref.watch(clientProvider);
    return const [];
  }

  void add({
    required String payload,
    required String address,
    required String title,
    required String text,
    Duration life = Notice.messageLife,
  }) {
    final n = Notice(id: _next++, payload: payload, address: address, title: title, text: text, life: life);
    state = [n, ...state.take(max - 1)];
  }

  void remove(int id) => state = [
    for (final n in state)
      if (n.id != id) n,
  ];

  /// The chat was opened: its cards are no longer needed.
  void clearFor(String payload) => state = [
    for (final n in state)
      if (n.payload != payload) n,
  ];

  void clear() => state = const [];
}

final noticesProvider = NotifierProvider<Notices, List<Notice>>(Notices.new);

/// The same cards in a small window in the corner of the screen, while the app
/// is not in front (`popupsSetting`).
final popupsProvider = NotifierProvider<Notices, List<Notice>>(Notices.new);

/// Height of one card in that window, the gap between two of them, and the room for their shadows; the
/// lower right corner of the window is that of the screen.
const popupHeight = 88.0, popupGap = 12.0;
const popupEdges = EdgeInsets.fromLTRB(16, 16, 12, 12);

/// [popupHeight] with the text size of the person.
final popupCardHeightProvider = Provider<double>(
  (ref) => popupHeight * max(1, ref.watch(customThemeProvider.select((t) => t.textScale))),
);

/// The window of [popupsProvider]: open while there are cards, as high as they
/// are. Lives as long as the app runs.
final popupWindowProvider = Provider<void>((ref) {
  void fit() {
    final windows = ref.read(appWindowsProvider.notifier);
    final count = ref.read(popupsProvider).length;
    if (count == 0) return windows.close(const PopupWindowTarget());
    final card = ref.read(popupCardHeightProvider);
    windows.openPopup(
      Size(popupWidth + popupEdges.horizontal, card * count + popupGap * (count - 1) + popupEdges.vertical),
    );
  }

  ref.listen(popupsProvider, (_, _) => fit());
});
