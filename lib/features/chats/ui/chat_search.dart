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

/// Which days to search; `null`: nothing has been chosen.
Future<({AppDays? days})?> pickSearchDays(BuildContext context, AppDays? now) {
  final l = L10n.of(context);
  return showAppDaysPicker(
    context,
    title: l.chatSearchDates,
    hint: l.chatSearchDatesHint,
    anyLabel: l.chatSearchAnyDate,
    initial: now,
    first: DateTime(2020),
    last: DateTime.now(),
  );
}

/// The calendar inside a search field.
class SearchDaysButton extends StatelessWidget {
  const SearchDaysButton({super.key, required this.days, required this.onPicked});

  final AppDays? days;
  final ValueChanged<AppDays?> onPicked;

  @override
  Widget build(BuildContext context) => AppFieldAction(
    icon: AppIcons.calendar,
    tooltip: L10n.of(context).chatSearchDates,
    active: days != null,
    onPressed: () async {
      final picked = await pickSearchDays(context, days);
      if (picked != null) onPicked(picked.days);
    },
  );
}

/// The chosen days; a press forgets them.
class SearchDaysChip extends StatelessWidget {
  const SearchDaysChip({super.key, required this.days, required this.onCleared});

  final AppDays days;
  final VoidCallback onCleared;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return AppModeChip(
      icon: AppIcons.calendar,
      label: days.first == days.last
          ? formatDate(days.first, l)
          : '${formatDate(days.first, l)} – ${formatDate(days.last, l)}',
      tooltip: l.chatSearchAnyDate,
      onTap: onCleared,
    );
  }
}

/// The search in the chat header: words, whose messages, of which days, and
/// moving between the results. Unfolds from the right, where its button was.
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
    return AppBack(
      onBack: _search.close,
      child: AppUnfold(
        child: Row(
          children: [
            Expanded(
              child: AppTextField(
                search: true,
                eraser: false,
                fill: t.colors.search,
                controller: _text,
                focusNode: _focus,
                autofocus: true,
                hint: l.chatSearch,
                actions: [
                  if (widget.room.kind != RoomKind.saved)
                    AppFieldAction(
                      icon: AppIcons.person,
                      tooltip: l.chatSearchSender,
                      active: s.sender != null,
                      onPressed: _pickSender,
                    ),
                  SearchDaysButton(days: s.days, onPicked: _search.setDays),
                ],
                onChanged: _search.setText,
                onSubmitted: (_) {
                  _search.older();
                  _focus.requestFocus();
                },
              ),
            ),
            if (!t.touch) _SearchCounter(roomId: _roomId),
            const SizedBox(width: 8),
            AppIconButton(
              icon: AppIcons.up,
              tooltip: l.chatSearchOlder,
              onPressed: s.index + 1 < s.items.length || (s.next != null && !s.searching) ? _search.older : null,
            ),
            const AppGap.xs(),
            AppIconButton(
              icon: AppIcons.down,
              tooltip: l.chatSearchNewer,
              onPressed: s.index > 0 ? _search.newer : null,
            ),
            const AppGap.xs(),
            AppIconButton(icon: AppIcons.close, tooltip: l.close, onPressed: _search.close),
          ],
        ),
      ),
    );
  }
}

/// How many are found and the button of their list.
class _SearchCounter extends ConsumerWidget {
  const _SearchCounter({required this.roomId});

  final String roomId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final s = ref.watch(chatSearchProvider(roomId));
    if (s == null || s.items.isEmpty) return const SizedBox.shrink();
    final total = s.next == null ? '${s.items.length}' : '${s.items.length}+';
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(width: 8),
        AppText.caption(s.index < 0 ? total : l.chatSearchCount(s.index + 1, total)),
        const SizedBox(width: 4),
        AppIconButton(
          icon: AppIcons.list,
          tooltip: l.chatSearchList,
          active: s.listOpen,
          onPressed: ref.read(chatSearchProvider(roomId).notifier).toggleList,
        ),
      ],
    );
  }
}

/// Over the messages: whose messages and which days are searched, on a phone
/// also how many are found.
class ChatSearchFilters extends ConsumerWidget {
  const ChatSearchFilters({super.key, required this.roomId});

  final String roomId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final t = context.tokens;
    final s = ref.watch(chatSearchProvider(roomId));
    if (s == null || s.sender == null && s.days == null && !(t.touch && s.items.isNotEmpty)) {
      return const SizedBox.shrink();
    }
    final search = ref.read(chatSearchProvider(roomId).notifier);
    return Container(
      padding: EdgeInsets.fromLTRB(t.touch ? 8 : 16, 8, t.touch ? 8 : 12, 8),
      decoration: BoxDecoration(
        color: t.colors.surface,
        border: Border(bottom: BorderSide(color: t.colors.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (s.sender case final sender?)
                  AppModeChip(
                    icon: AppIcons.person,
                    label: l.chatSearchFrom(sender.name),
                    tooltip: l.chatSearchFromAnyone,
                    onTap: () => search.setSender(null),
                  ),
                if (s.days case final days?) SearchDaysChip(days: days, onCleared: () => search.setDays(null)),
              ],
            ),
          ),
          if (t.touch) _SearchCounter(roomId: roomId),
        ],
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
              padding: AppLitRow.around(context.tokens, context.tokens.space.s),
              itemCount: s.items.length + (end ? 0 : 1),
              itemBuilder: (context, i) {
                if (i < s.items.length) {
                  final m = s.items[i];
                  return AppSearchHit(
                    key: ValueKey(m.id),
                    leading: PersonAvatar(address: m.sender, name: m.senderName, size: 36, dot: false),
                    name: m.senderName,
                    time: formatWhen(m.ts, l),
                    text: foundText(m, l, words),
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
}

/// The text of a found message and, if a file was found by its name, the name.
String foundText(TimelineItem m, L10n l, List<String> words) {
  final text = itemPreview(m, l);
  final names = [for (final a in m.attachments) a.name, ?m.p2P?.name];
  final by = names.where((n) => n != text && markedParts(n, words).any((p) => p.marked)).toList();
  return by.isEmpty ? text : [text, ...by].join(' · ');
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
