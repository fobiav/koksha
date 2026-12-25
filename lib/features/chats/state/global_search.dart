// Search of messages in all chats at once: what is on this device.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/messaging/messaging.dart';
import '../../../ui/kit/kit.dart';
import 'chat_search.dart';

/// What to look for; without [days], of any time.
typedef GlobalQuery = ({String text, AppDays? days});

class GlobalSearch extends AsyncNotifier<FoundPage> {
  GlobalSearch(this.query);

  final GlobalQuery query;

  /// How many results are wanted at once.
  static const _portion = 30;
  static const _nothing = FoundPage(items: []);

  @override
  Future<FoundPage> build() async {
    final client = ref.watch(clientProvider);
    if (client == null || (query.days == null && query.text.length < 2)) return _nothing;
    // Typing goes on: searched when it stops.
    await Future<void>.delayed(ChatSearch.pause);
    return ref.mounted ? _further(client, _nothing) : _nothing;
  }

  Future<FoundPage> _further(KokshaClient client, FoundPage from) async {
    var page = from;
    do {
      final next = await client.searchEverywhere(
        query: messageQuery(text: query.text, days: query.days),
        before: page.nextBefore,
      );
      page = FoundPage(items: [...page.items, ...next.items], nextBefore: next.nextBefore);
    } while (ref.mounted && page.nextBefore != null && page.items.length < from.items.length + _portion);
    return page;
  }

  bool _busy = false;

  /// Looks further into the past.
  Future<void> more() async {
    final client = ref.read(clientProvider);
    final now = state.value;
    if (client == null || _busy || now?.nextBefore == null) return;
    _busy = true;
    try {
      final page = await _further(client, now!);
      if (ref.mounted) state = AsyncData(page);
    } finally {
      _busy = false;
    }
  }
}

final globalSearchProvider = AsyncNotifierProvider.autoDispose.family<GlobalSearch, FoundPage, GlobalQuery>(
  GlobalSearch.new,
);
