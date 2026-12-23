// Cards at the top right: messages from other chats while the app window is in
// front.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../messaging/messaging.dart';

class Notice {
  const Notice({
    required this.id,
    required this.payload,
    required this.address,
    required this.title,
    required this.text,
  });

  final int id;

  /// What to open on a press, same as for a system notification.
  final String payload;

  /// Who wrote (for the avatar); empty if unknown.
  final String address;
  final String title;
  final String text;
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

  void add({required String payload, required String address, required String title, required String text}) {
    final n = Notice(id: _next++, payload: payload, address: address, title: title, text: text);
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
}

final noticesProvider = NotifierProvider<Notices, List<Notice>>(Notices.new);
