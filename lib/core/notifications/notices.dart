// Cards at the top right: messages from other chats while the app window is in
// front.

import 'dart:async';
import 'dart:math';

import 'package:flutter/painting.dart' show EdgeInsets, Size;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../messaging/messaging.dart';
import '../settings/settings_store.dart';
import '../windows/windows.dart';
import 'veil.dart';

class Notice {
  const Notice({
    required this.id,
    required this.payload,
    required this.address,
    required this.title,
    required this.text,
    this.picture,
    this.call = false,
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

  /// The picture in the message.
  final Attachment? picture;

  /// An incoming call, not a message.
  final bool call;

  /// How long the card stays.
  Duration get life => call ? callLife : messageLife;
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
    Attachment? picture,
    bool call = false,
  }) {
    final n = Notice(
      id: _next++,
      payload: payload,
      address: address,
      title: title,
      text: text,
      picture: picture,
      call: call,
    );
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
/// is not in front (`awayNotifySetting`).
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
/// are; under it the one for the viewers of my stream. Lives as long as the app runs.
final popupWindowProvider = Provider<void>((ref) {
  void fit() {
    final windows = ref.read(appWindowsProvider.notifier);
    final count = ref.read(popupsProvider).length;
    const own = PopupWindowTarget(), theirs = PopupWindowTarget(viewers: true);
    final watched = ref.read(popupsKeptFromShareProvider) && ref.read(watchedNoticesProvider).screen;
    bool open(WindowTarget t) => ref.read(appWindowsProvider).any((o) => o.target == t);
    if (count == 0 || !watched) windows.close(theirs);
    if (count == 0) return windows.close(own);
    final card = ref.read(popupCardHeightProvider);
    final size = Size(popupWidth + popupEdges.horizontal, card * count + popupGap * (count - 1) + popupEdges.vertical);
    if (watched) {
      // The later window lies above.
      if (!open(theirs)) windows.close(own);
      windows.openPopup(size, viewers: true);
    }
    windows.openPopup(size);
  }

  // Not right now: the card is added while a change from the core is being handled, and the system
  // does not return from the opening of a window until it has passed on what waits for the app. The
  // next change would come into the middle of this one and be lost, and it is the message itself.
  Timer? turn;
  ref.onDispose(() => turn?.cancel());
  void later() {
    if (turn?.isActive ?? false) return;
    turn = Timer(Duration.zero, fit);
  }

  ref.listen(popupsProvider, (_, _) => later());
  ref.listen(watchedNoticesProvider, (_, _) => later());
});
