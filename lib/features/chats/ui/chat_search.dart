import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors.dart';
import '../../../core/format.dart';
import '../../../core/messaging/members.dart';
import '../../../core/messaging/messaging.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../../ui/theme/tokens.dart';
import '../../contacts/ui/person_avatar.dart';
import '../state/chat_search.dart';
import 'texts.dart';

/// The strip of the search under the chat header: words, whose messages, of
/// which days, and moving between the results.
class ChatSearchBar extends ConsumerStatefulWidget {
  const ChatSearchBar({super.key, required this.room});

  final RoomItem room;

  @override
  ConsumerState<ChatSearchBar> createState() => _ChatSearchBarState();
}

class _ChatSearchBarState extends ConsumerState<ChatSearchBar> {
  final _text = TextEditingController();
  final _focus = FocusNode();

  String get _roomId => widget.room.roomId;
  ChatSearch get _search => ref.read(chatSearchProvider(_roomId).notifier);

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _pickDays(AppDays? now) async {
    final l = L10n.of(context);
    final picked = await showAppDaysPicker(
      context,
      title: l.chatSearchDates,
      hint: l.chatSearchDatesHint,
      anyLabel: l.chatSearchAnyDate,
      initial: now,
      first: DateTime(2020),
      last: DateTime.now(),
    );
    if (picked != null && mounted) _search.setDays(picked.days);
  }

  Future<void> _pickSender() async {
    final picked = await showAppDialog<({({String address, String name})? sender})>(
      context,
      title: L10n.of(context).chatSearchSender,
      width: 400,
      content: (_) => _Senders(room: widget.room),
    );
    if (picked != null && mounted) _search.setSender(picked.sender);
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final t = context.tokens;
    final s = ref.watch(chatSearchProvider(_roomId));
    ref.listen(chatSearchProvider(_roomId).select((s) => s?.asked), (_, asked) {
      if (asked != null) _focus.requestFocus();
    });
    if (s == null) return const SizedBox.shrink();
    final days = s.days;
    final found = s.items.length;
    final total = s.next == null ? '$found' : '$found+';
    return AppBack(
      onBack: _search.close,
      child: Container(
        padding: EdgeInsets.fromLTRB(t.touch ? 10 : 16, 8, t.touch ? 6 : 12, 8),
        decoration: BoxDecoration(
          color: t.colors.surface,
          border: Border(bottom: BorderSide(color: t.colors.border)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Row(
              children: [
                Expanded(
                  child: AppTextField(
                    round: true,
                    fill: t.colors.search,
                    controller: _text,
                    focusNode: _focus,
                    autofocus: true,
                    hint: l.chatSearch,
                    onChanged: _search.setText,
                    onSubmitted: (_) {
                      _search.older();
                      _focus.requestFocus();
                    },
                  ),
                ),
                const SizedBox(width: 6),
                AppIconButton(
                  icon: AppIcons.up,
                  tooltip: l.chatSearchOlder,
                  onPressed: s.index + 1 < found || (s.next != null && !s.searching) ? _search.older : null,
                ),
                AppIconButton(
                  icon: AppIcons.down,
                  tooltip: l.chatSearchNewer,
                  onPressed: s.index > 0 ? _search.newer : null,
                ),
                AppIconButton(icon: AppIcons.close, tooltip: l.close, onPressed: _search.close),
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if (widget.room.kind != RoomKind.saved)
                        AppChip(
                          label: s.sender == null ? l.chatSearchFromAnyone : l.chatSearchFrom(s.sender!.name),
                          selected: s.sender != null,
                          onTap: _pickSender,
                        ),
                      AppChip(
                        label: days == null
                            ? l.chatSearchAnyDate
                            : days.first == days.last
                            ? formatDate(days.first, l)
                            : '${formatDate(days.first, l)} – ${formatDate(days.last, l)}',
                        selected: days != null,
                        onTap: () => _pickDays(days),
                      ),
                    ],
                  ),
                ),
                if (found > 0) ...[
                  const SizedBox(width: 6),
                  AppText.caption(s.index < 0 ? total : l.chatSearchCount(s.index + 1, total)),
                  AppIconButton(
                    icon: AppIcons.list,
                    tooltip: l.chatSearchList,
                    active: s.listOpen,
                    onPressed: _search.toggleList,
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// What has been found, over the timeline.
class ChatSearchResults extends ConsumerWidget {
  const ChatSearchResults({super.key, required this.roomId});

  final String roomId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final s = ref.watch(chatSearchProvider(roomId));
    if (s == null || !s.listOpen || s.empty) return const SizedBox.shrink();
    final search = ref.read(chatSearchProvider(roomId).notifier);
    final words = s.words;
    final end = !s.searching && !s.failed && s.next == null;
    return ColoredBox(
      color: context.tokens.colors.surface,
      child: end && s.items.isEmpty
          ? Center(child: AppText.muted(l.sideSearchNothing))
          : ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 6),
              itemCount: s.items.length + (end ? 0 : 1),
              itemBuilder: (context, i) {
                if (i < s.items.length) {
                  final m = s.items[i];
                  return AppSearchHit(
                    key: ValueKey(m.id),
                    leading: PersonAvatar(address: m.sender, name: m.senderName, size: 36, dot: false),
                    name: m.senderName,
                    time: formatWhen(m.ts, l),
                    text: _shown(m, l, words),
                    words: words,
                    selected: i == s.index,
                    onTap: () => search.show(i),
                  );
                }
                if (s.failed) {
                  return Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      spacing: 8,
                      children: [
                        AppText.muted(l.chatSearchFailed, align: TextAlign.center),
                        AppButton(label: l.micCalAgain, icon: AppIcons.retry, onPressed: search.more),
                      ],
                    ),
                  );
                }
                // The end of the list came into view: look further.
                if (!s.searching) WidgetsBinding.instance.addPostFrameCallback((_) => search.more());
                return const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: AppSpinner()),
                );
              },
            ),
    );
  }

  /// The text and, if a file was found by its name, the name.
  static String _shown(TimelineItem m, L10n l, List<String> words) {
    final text = itemPreview(m, l);
    final names = [for (final a in m.attachments) a.name, ?m.p2P?.name];
    final by = names.where((n) => n != text && markedParts(n, words).any((p) => p.marked)).toList();
    return by.isEmpty ? text : [text, ...by].join(' · ');
  }
}

/// Whose messages to look for.
class _Senders extends ConsumerStatefulWidget {
  const _Senders({required this.room});

  final RoomItem room;

  @override
  ConsumerState<_Senders> createState() => _SendersState();
}

class _SendersState extends ConsumerState<_Senders> {
  /// With fewer people there is nothing to filter.
  static const _many = 8;
  String _filter = '';

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final data = ref.watch(membersProvider(widget.room.roomId));
    final members = data.value;
    void pick(({String address, String name})? sender) => Navigator.of(context).pop((sender: sender));
    if (members == null) {
      return data.hasError ? AppText.muted(describeError(data.error!, l)) : const Center(child: AppSpinner());
    }
    final f = _filter.trim().toLowerCase();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (members.length > _many) ...[
          AppTextField(hint: l.contactsSearchHint, autofocus: true, onChanged: (v) => setState(() => _filter = v)),
          const AppGap.s(),
        ],
        if (f.isEmpty)
          AppListTile(
            dense: true,
            leading: AppAvatar.icon(AppIcons.group, size: 32),
            title: l.chatSearchAnyone,
            onTap: () => pick(null),
          ),
        for (final m in members)
          if (m.displayName.toLowerCase().contains(f) || m.address.toLowerCase().contains(f))
            AppListTile(
              dense: true,
              leading: PersonAvatar(address: m.address, name: m.displayName, size: 32),
              title: m.address == ref.read(clientProvider)?.me() ? l.membersYou(m.displayName) : m.displayName,
              subtitle: m.address,
              onTap: () => pick((address: m.address, name: m.displayName)),
            ),
      ],
    );
  }
}
