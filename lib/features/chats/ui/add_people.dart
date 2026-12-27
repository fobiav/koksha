import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors.dart';
import '../../../core/messaging/members.dart';
import '../../../core/messaging/messaging.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../contacts/state/contacts_state.dart';
import '../../contacts/ui/person_avatar.dart';

/// Whether I may add people to this group or server.
bool canAddPeople(RoomItem room) =>
    !room.archived &&
    switch (room.kind) {
      RoomKind.group => true,
      RoomKind.space => room.canInvite,
      _ => false,
    };

/// Add people from contacts to a group or invite them to a server: nobody gets
/// to a server without their own consent.
Future<void> showAddPeopleDialog(BuildContext context, WidgetRef ref, RoomItem room) {
  final l = L10n.of(context);
  return showAppDialog<void>(
    context,
    title: l.peopleAdd,
    content: (_) => HistoryChoice(
      room: room,
      builder: (history) => AddFromContacts(room: room, history: history),
    ),
    actions: (ctx) => [AppButton(label: l.close, onPressed: () => Navigator.of(ctx).pop())],
  );
}

/// Whether newcomers read what was written before them: the one who invites
/// decides. On a server they do unless it is turned off, in a group the other
/// way round.
class HistoryChoice extends StatefulWidget {
  const HistoryChoice({super.key, required this.room, required this.builder, this.onChanged});

  final RoomItem room;
  final Widget Function(bool history) builder;
  final ValueChanged<bool>? onChanged;

  static bool byDefault(RoomItem room) => room.kind == RoomKind.space;

  @override
  State<HistoryChoice> createState() => _HistoryChoiceState();
}

class _HistoryChoiceState extends State<HistoryChoice> {
  late bool _history = HistoryChoice.byDefault(widget.room);

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCheckbox(
          value: _history,
          label: l.peopleHistory,
          onChanged: (v) {
            setState(() => _history = v);
            widget.onChanged?.call(v);
          },
        ),
        const AppGap.m(),
        widget.builder(_history),
      ],
    );
  }
}

/// My contacts who are not in the group or server yet, each with "Add".
class AddFromContacts extends ConsumerStatefulWidget {
  const AddFromContacts({super.key, required this.room, required this.history});

  final RoomItem room;

  /// Those who are added may read what was written before them.
  final bool history;

  @override
  ConsumerState<AddFromContacts> createState() => _AddFromContactsState();
}

/// From this many contacts on they can be searched.
const _searchFrom = 8;

class _AddFromContactsState extends ConsumerState<AddFromContacts> {
  final _search = TextEditingController();

  /// Added in this window: they stay in the list so that it does not jump.
  final _added = <String>{};
  final _adding = <String>{};

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool get _invites => widget.room.kind == RoomKind.space;

  Future<void> _add(Person p) async {
    final id = widget.room.roomId;
    setState(() => _adding.add(p.address));
    try {
      final c = ref.read(clientProvider);
      if (_invites) {
        await c?.sendSpaceInvite(space: id, address: p.address, history: widget.history);
      } else {
        await c?.addMember(roomId: id, address: p.address, history: widget.history);
      }
      if (!mounted) return;
      _added.add(p.address);
      ref.invalidate(membersProvider(id));
    } catch (e) {
      if (mounted) showError(context, e, api: {ErrorCode.forbidden: L10n.of(context).groupCantAdd});
    } finally {
      if (mounted) setState(() => _adding.remove(p.address));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final members = ref.watch(membersProvider(widget.room.roomId)).value;
    final contacts = ref.watch(contactsProvider).value?.contacts;
    if (members == null || contacts == null) return const Center(child: AppSpinner());
    final inside = {for (final m in members) m.address};
    final people = [
      for (final p in contacts)
        if (_added.contains(p.address) || !inside.contains(p.address)) p,
    ];
    if (people.isEmpty) return AppText.muted(contacts.isEmpty ? l.peopleNoContacts : l.peopleAllInside);
    final q = _search.text.trim().toLowerCase();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (people.length >= _searchFrom) ...[
          AppTextField(controller: _search, hint: l.msgForwardSearch, search: true, onChanged: (_) => setState(() {})),
          const AppGap.s(),
        ],
        for (final p in people)
          if ('${p.displayName} ${p.address}'.toLowerCase().contains(q))
            AppListTile(
              key: ValueKey(p.address),
              dense: true,
              leading: PersonAvatar(address: p.address, name: p.displayName, size: 32, dot: false),
              title: p.displayName,
              subtitle: p.address,
              trailing: _added.contains(p.address)
                  ? AppText.caption(_invites ? l.spaceInviteSent : l.peopleAdded)
                  : AppButton(
                      label: _invites ? l.spaceInvite : l.membersAdd,
                      onPressed: _adding.contains(p.address) ? null : () => _add(p),
                    ),
            ),
      ],
    );
  }
}
