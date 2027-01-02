import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/messaging/members.dart';
import '../../../core/messaging/messaging.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../../ui/theme/tokens.dart';
import '../../contacts/state/contacts_state.dart';
import '../../contacts/ui/person_avatar.dart';
import '../../spaces/state/spaces_state.dart';
import '../state/chats_state.dart';
import '../state/search_scope.dart';
import 'chat_search.dart';
import 'texts.dart';

String searchPlaceName(SearchPlace place, L10n l) => switch (place) {
  SearchKindPlace(:final kind) => switch (kind) {
    SearchKind.direct => l.searchInDirect,
    SearchKind.groups => l.searchInGroups,
    SearchKind.servers => l.searchInServers,
  },
  SearchRoomPlace(:final name) => name,
};

IconData _placeIcon(SearchPlace place) => switch (place) {
  SearchKindPlace(kind: SearchKind.direct) => AppIcons.person,
  SearchKindPlace(kind: SearchKind.groups) => AppIcons.group,
  SearchKindPlace(kind: SearchKind.servers) || SearchRoomPlace(server: true) => AppIcons.server,
  SearchRoomPlace() => AppIcons.chat,
};

/// Inside a search field: where and whose messages, and the days.
List<Widget> searchScopeActions(BuildContext context, SearchScope scope, ValueChanged<SearchScope> onChanged) => [
  AppFieldAction(
    icon: AppIcons.person,
    tooltip: L10n.of(context).searchScope,
    active: scope.place != null || scope.sender != null,
    onPressed: () async {
      final picked = await showAppDialog<SearchScope>(
        context,
        title: L10n.of(context).searchScope,
        width: 400,
        content: (_) => _ScopeForm(scope),
      );
      if (picked != null) onChanged(picked);
    },
  ),
  SearchDaysButton(
    days: scope.days,
    onPicked: (days) => onChanged((place: scope.place, sender: scope.sender, days: days)),
  ),
];

/// What limits the search, under the field; a press on one takes it away.
class SearchScopeChips extends StatelessWidget {
  const SearchScopeChips({super.key, required this.scope, required this.onChanged});

  final SearchScope scope;
  final ValueChanged<SearchScope> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final (:place, :sender, :days) = scope;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (place != null)
          AppModeChip(
            icon: _placeIcon(place),
            label: searchPlaceName(place, l),
            tooltip: l.searchInAll,
            onTap: () => onChanged((place: null, sender: sender, days: days)),
          ),
        if (sender != null)
          AppModeChip(
            icon: AppIcons.person,
            label: l.chatSearchFrom(sender.name),
            tooltip: l.chatSearchFromAnyone,
            onTap: () => onChanged((place: place, sender: null, days: days)),
          ),
        if (days != null)
          SearchDaysChip(days: days, onCleared: () => onChanged((place: place, sender: sender, days: null))),
      ],
    );
  }
}

/// The window with two lists, each with its own search. A choice closes it.
class _ScopeForm extends ConsumerStatefulWidget {
  const _ScopeForm(this.scope);

  final SearchScope scope;

  @override
  ConsumerState<_ScopeForm> createState() => _ScopeFormState();
}

class _ScopeFormState extends ConsumerState<_ScopeForm> {
  bool _who = false;
  String _filter = '';

  void _pick({SearchPlace? place, SearchSender? sender}) => Navigator.of(context).pop<SearchScope>((
    place: _who ? widget.scope.place : place,
    sender: _who ? sender : widget.scope.sender,
    days: widget.scope.days,
  ));

  Widget _sign(IconData icon) => AppAvatar.icon(icon, size: 36);

  List<Widget> _places(L10n l, String f) {
    final now = widget.scope.place;
    AppListTile row(SearchPlace? place, String title, Widget leading) => AppListTile(
      dense: true,
      leading: leading,
      title: title,
      selected: now == place,
      onTap: () => _pick(place: place),
    );
    final found = [
      for (final r in ref.watch(roomsProvider))
        if (!(r.unused && r.peerDeleted) && roomTitle(r, l).toLowerCase().contains(f))
          row(
            SearchRoomPlace(r.roomId, roomTitle(r, l)),
            roomTitle(r, l),
            RoomAvatar(room: r, title: roomTitle(r, l), size: 36, dot: false),
          ),
      for (final s in ref.watch(spacesProvider))
        if (s.space.title.toLowerCase().contains(f))
          row(
            SearchRoomPlace(s.space.roomId, s.space.title, server: true),
            s.space.title,
            RoomAvatar(room: s.space, title: s.space.title, size: 36, dot: false),
          ),
    ];
    return [
      if (f.isEmpty) ...[
        row(null, l.searchInAll, _sign(AppIcons.search)),
        for (final kind in SearchKind.values)
          row(
            SearchKindPlace(kind),
            searchPlaceName(SearchKindPlace(kind), l),
            _sign(_placeIcon(SearchKindPlace(kind))),
          ),
        if (found.isNotEmpty) AppListSection(l.searchInList),
      ],
      ...found,
    ];
  }

  List<Widget> _people(L10n l, String f) {
    final me = ref.read(clientProvider)?.me();
    final people = <String, String>{};
    // Of a chosen group, its members; otherwise those one knows.
    if (widget.scope.place case SearchRoomPlace(:final roomId)) {
      for (final m in ref.watch(membersProvider(roomId)).value ?? const <MemberItem>[]) {
        people[m.address] = m.displayName;
      }
    } else {
      for (final p in ref.watch(contactsProvider).value?.contacts ?? const <Person>[]) {
        people[p.address] = p.displayName;
      }
      for (final r in ref.watch(roomsProvider)) {
        if (r.peer case final peer? when !r.peerDeleted) people.putIfAbsent(peer, () => roomTitle(r, l));
      }
    }
    people.remove(me);
    final sorted = people.entries.toList()..sort((a, b) => a.value.toLowerCase().compareTo(b.value.toLowerCase()));
    return [
      if (f.isEmpty) ...[
        AppListTile(
          dense: true,
          leading: _sign(AppIcons.group),
          title: l.chatSearchAnyone,
          selected: widget.scope.sender == null,
          onTap: _pick,
        ),
        if (me != null)
          AppListTile(
            dense: true,
            leading: PersonAvatar(address: me, name: me, size: 36, dot: false),
            title: l.searchFromMe,
            selected: widget.scope.sender?.address == me,
            onTap: () => _pick(sender: (address: me, name: l.searchFromMe)),
          ),
        if (sorted.isNotEmpty) AppListSection(l.sideSearchPeople),
      ],
      for (final MapEntry(key: address, value: name) in sorted)
        if (name.toLowerCase().contains(f) || address.toLowerCase().contains(f))
          AppListTile(
            dense: true,
            leading: PersonAvatar(address: address, name: name, size: 36, dot: false),
            title: name,
            subtitle: address,
            selected: widget.scope.sender?.address == address,
            onTap: () => _pick(sender: (address: address, name: name)),
          ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final f = _filter.trim().toLowerCase();
    final rows = _who ? _people(l, f) : _places(l, f);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSegmented<bool>(
          expand: true,
          segments: [AppSegment(false, l.searchWhere), AppSegment(true, l.searchWho)],
          value: _who,
          onChanged: (v) => setState(() {
            _who = v;
            _filter = '';
          }),
        ),
        const AppGap.m(),
        AppTextField(
          key: ValueKey(_who),
          search: true,
          autofocus: !context.tokens.touch,
          hint: _who ? l.contactsSearchHint : l.searchPlaceHint,
          onChanged: (v) => setState(() => _filter = v),
        ),
        const AppGap.s(),
        if (rows.isEmpty) AppText.muted(l.sideSearchNothing, align: TextAlign.center),
        ...rows,
      ],
    );
  }
}
