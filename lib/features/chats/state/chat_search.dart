// Search inside one chat: the words, whose messages, of which days, what has
// been found and which of it is shown.

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/actions/app_action.dart';
import '../../../core/actions/key_place.dart';
import '../../../core/log.dart';
import '../../../core/messaging/messaging.dart';
import '../../../ui/kit/kit.dart';

class ChatSearchState {
  const ChatSearchState({
    this.text = '',
    this.sender,
    this.days,
    this.items = const [],
    this.next,
    this.searching = false,
    this.failed = false,
    this.index = -1,
    this.listOpen = false,
    this.asked = 0,
  });

  final String text;

  /// Whose messages; `null`: anyone's.
  final ({String address, String name})? sender;
  final AppDays? days;

  /// What has been found, the newest first.
  final List<TimelineItem> items;

  /// Where to look further; `null`: the whole history has been looked through.
  final int? next;
  final bool searching;

  /// Older history could not be loaded.
  final bool failed;

  /// The result shown in the chat; -1: none yet.
  final int index;

  /// The list of results lies over the timeline.
  final bool listOpen;

  /// Grows when the search is asked for again: the field takes the focus.
  final int asked;

  bool get empty => text.trim().isEmpty && sender == null && days == null;

  List<String> get words => wordsOf(text);

  ChatSearchState copyWith({
    List<TimelineItem>? items,
    int? Function()? next,
    bool? searching,
    bool? failed,
    int? index,
    bool? listOpen,
    int? asked,
  }) => ChatSearchState(
    text: text,
    sender: sender,
    days: days,
    items: items ?? this.items,
    next: next == null ? this.next : next(),
    searching: searching ?? this.searching,
    failed: failed ?? this.failed,
    index: index ?? this.index,
    listOpen: listOpen ?? this.listOpen,
    asked: asked ?? this.asked,
  );
}

/// The days as times: the last one is whole.
MessageQuery messageQuery({required String text, String? sender, AppDays? days, List<String>? rooms}) => MessageQuery(
  text: text,
  sender: sender,
  rooms: rooms,
  from: days?.first.millisecondsSinceEpoch,
  until: days == null ? null : DateTime(days.last.year, days.last.month, days.last.day + 1).millisecondsSinceEpoch,
);

/// The words of a query, to mark them in what has been found.
List<String> wordsOf(String text) => text.trim().isEmpty ? const [] : text.trim().split(RegExp(r'\s+'));

/// The search of a chat; `null`: closed. Lives while the chat is on the screen.
class ChatSearch extends Notifier<ChatSearchState?> {
  ChatSearch(this.roomId);

  final String roomId;

  /// Typing goes on: searched when it stops.
  static const pause = Duration(milliseconds: 250);

  /// How many results are wanted at once.
  static const _portion = 30;

  Timer? _timer;

  /// Grows with every new query: answers to older ones are dropped.
  int _run = 0;

  @override
  ChatSearchState? build() {
    ref.watch(clientProvider);
    ref.onDispose(() => _timer?.cancel());
    listenUpdates(ref, (u) => u.kind == UpdateKind.messageDeleted && u.roomId == roomId, (u) {
      _drop({...?u.body?.split('\n')});
    });
    return null;
  }

  void _drop(Set<String> ids) {
    final s = state;
    if (s == null || !s.items.any((i) => ids.contains(i.id))) return;
    state = s.copyWith(items: s.items.where((i) => !ids.contains(i.id)).toList(), index: -1);
  }

  void open() {
    final s = state;
    state = s == null ? const ChatSearchState() : s.copyWith(asked: s.asked + 1, listOpen: !s.empty);
  }

  void close() {
    _timer?.cancel();
    _run++;
    state = null;
  }

  void setText(String text) {
    final s = state;
    if (s == null || s.text == text) return;
    _query(ChatSearchState(text: text, sender: s.sender, days: s.days, asked: s.asked), wait: true);
  }

  void setSender(({String address, String name})? sender) {
    final s = state;
    if (s != null) _query(ChatSearchState(text: s.text, sender: sender, days: s.days, asked: s.asked));
  }

  void setDays(AppDays? days) {
    final s = state;
    if (s != null) _query(ChatSearchState(text: s.text, sender: s.sender, days: days, asked: s.asked));
  }

  void toggleList() {
    final s = state;
    if (s != null) state = s.copyWith(listOpen: !s.listOpen);
  }

  void _query(ChatSearchState s, {bool wait = false}) {
    _timer?.cancel();
    final run = ++_run;
    if (s.empty) {
      state = s;
      return;
    }
    state = s.copyWith(searching: true, listOpen: true);
    if (wait) {
      _timer = Timer(pause, () => _load(run));
    } else {
      _load(run);
    }
  }

  /// Looks further into the past.
  Future<void> more() async {
    final s = state;
    if (s == null || s.searching || s.next == null) return;
    state = s.copyWith(searching: true, failed: false);
    await _load(_run);
  }

  Future<void> _load(int run) async {
    final wanted = (state?.items.length ?? 0) + _portion;
    try {
      do {
        final s = state;
        final c = ref.read(clientProvider);
        if (s == null || c == null) return;
        final page = await c.searchMessages(
          roomId: roomId,
          query: messageQuery(text: s.text, sender: s.sender?.address, days: s.days),
          before: s.next,
        );
        final now = ref.mounted ? state : null;
        if (now == null || run != _run) return;
        state = now.copyWith(items: [...now.items, ...page.items], next: () => page.nextBefore);
      } while (state!.next != null && state!.items.length < wanted);
      state = state!.copyWith(searching: false);
    } catch (e) {
      appLog.error('Search', e);
      if (!ref.mounted || run != _run) return;
      // Pressing "again" goes on from the same place.
      state = state?.copyWith(searching: false, failed: true, next: () => state?.next ?? _newest);
    }
  }

  /// Later than any message: the search starts from the newest one.
  static const _newest = 0x7fffffffffff;

  /// Shows a result in the chat.
  void show(int index) {
    final s = state;
    if (s == null || index < 0 || index >= s.items.length) return;
    state = s.copyWith(index: index, listOpen: false);
    ref.read(jumpProvider(roomId).notifier).go(s.items[index].id);
  }

  /// To the next one into the past.
  Future<void> older() async {
    final s = state;
    if (s == null) return;
    final run = _run;
    if (s.index + 1 >= s.items.length) await more();
    if (ref.mounted && run == _run) show(s.index + 1);
  }

  /// Back towards the newest one.
  void newer() => show((state?.index ?? 0) - 1);
}

final chatSearchProvider = NotifierProvider.autoDispose.family<ChatSearch, ChatSearchState?, String>(ChatSearch.new);

/// Search in the open chat.
final searchAction = AppAction(
  id: 'chat.search',
  icon: AppIcons.search,
  label: (l) => l.chatSearch,
  shortcut: const CtrlKey(PhysicalKeyboardKey.keyF),
  run: (ref) {
    final room = ref.read(selectedRoomProvider);
    if (room != null) ref.read(chatSearchProvider(room).notifier).open();
  },
);
