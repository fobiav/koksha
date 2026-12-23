import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors.dart';
import '../../../core/messaging/messaging.dart';
import '../../../core/messaging/presence.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../state/contacts_state.dart';
import 'contact_actions.dart';
import 'person_avatar.dart';
import 'person_card.dart';
import 'person_menu.dart';

/// The "Contacts" section: finding people, requests, contacts, blocks.
class ContactsScreen extends ConsumerStatefulWidget {
  const ContactsScreen({super.key});

  @override
  ConsumerState<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends ConsumerState<ContactsScreen> {
  final _query = TextEditingController();
  List<Person>? _found;
  Timer? _delay;

  @override
  void dispose() {
    _delay?.cancel();
    _query.dispose();
    super.dispose();
  }

  KokshaClient? get _c => ref.read(clientProvider);

  Future<void> _run(Future<void> Function(KokshaClient c) action) => runContactAction(context, ref, action);

  /// The note, else "online / last seen…", else the address.
  String _subtitle(Person p, L10n l) =>
      _c?.personNote(address: p.address).note ?? presenceText(ref.watch(presenceProvider(p.address)), l) ?? p.address;

  /// People are searched while typing, with a small delay.
  void _onQuery(String v) {
    _delay?.cancel();
    if (v.trim().length < 2) {
      setState(() => _found = null);
    } else {
      _delay = Timer(const Duration(milliseconds: 300), _search);
    }
  }

  Future<void> _search() async {
    _delay?.cancel();
    final c = _c;
    final q = _query.text.trim();
    if (c == null || q.isEmpty) return;
    try {
      final found = await c.searchPeople(query: q);
      if (mounted && _query.text.trim() == q) setState(() => _found = found);
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Widget _avatar(Person p) => PersonAvatar(address: p.address, name: p.displayName, size: 36);

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final data = ref.watch(contactsProvider);
    final view = data.value;
    final known = {...?view?.contacts.map((p) => p.address), ...?view?.outgoing.map((r) => r.person.address)};

    return AppScaffold(
      title: l.contactsTitle,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            controller: _query,
            label: l.contactsSearchLabel,
            hint: l.contactsSearchHint,
            onChanged: _onQuery,
            onSubmitted: (_) => _search(),
          ),
          if (_found case final found?) ...[
            const AppGap.m(),
            if (found.isEmpty) AppText.muted(l.contactsNotFound),
            for (final p in found)
              AppListTile(
                leading: _avatar(p),
                title: p.displayName,
                subtitle: p.address,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!known.contains(p.address))
                      AppButton(
                        label: l.contactsAdd,
                        icon: AppIcons.personAdd,
                        onPressed: () => showContactRequestDialog(context, ref, p.address, p.displayName),
                      ),
                    const AppGap.s(),
                    AppButton(
                      label: l.contactsWrite,
                      variant: AppButtonVariant.ghost,
                      onPressed: () => writeToPerson(context, ref, p.address, p.displayName),
                    ),
                  ],
                ),
              ),
          ],
          const AppGap.xl(),
          if (data is AsyncError && view == null)
            AppStatus(tone: AppStatusTone.danger, text: describeError(data.error!, l)),
          if (view == null && data is! AsyncError) const Center(child: AppSpinner()),
          if (view != null) ...[
            if (view.incoming.isNotEmpty) ...[
              AppListSection(l.contactsIncoming),
              const AppGap.s(),
              for (final r in view.incoming) ContactRequestCard(r, avatar: _avatar(r.person)),
              const AppGap.l(),
            ],
            AppListSection('${l.contactsList} — ${view.contacts.length}'),
            const AppGap.s(),
            if (view.contacts.isEmpty) AppText.muted(l.contactsEmpty),
            for (final p in view.contacts)
              AppListTile(
                leading: _avatar(p),
                title: nameWithBirthday(p.displayName, p.birthday, l),
                subtitle: _subtitle(p, l),
                onTap: () => writeToPerson(context, ref, p.address, p.displayName),
                onMenu: (at) => showPersonMenu(context, ref, address: p.address, name: p.displayName, at: at),
                trailing: Builder(
                  builder: (bctx) => AppIconButton(
                    icon: AppIcons.more,
                    tooltip: l.contactsMore,
                    onPressed: () {
                      final box = bctx.findRenderObject()! as RenderBox;
                      final at = box.localToGlobal(box.size.bottomLeft(Offset.zero));
                      showPersonMenu(context, ref, address: p.address, name: p.displayName, at: at);
                    },
                  ),
                ),
              ),
            if (view.outgoing.isNotEmpty) ...[
              const AppGap.l(),
              AppListSection(l.contactsOutgoing),
              const AppGap.s(),
              for (final r in view.outgoing)
                AppListTile(
                  leading: _avatar(r.person),
                  title: r.person.displayName,
                  subtitle: r.person.address,
                  trailing: AppButton(
                    label: l.contactsCancelRequest,
                    variant: AppButtonVariant.ghost,
                    onPressed: () => _run((c) => c.declineRequest(id: r.id)),
                  ),
                ),
            ],
            if (view.blocked.isNotEmpty) ...[
              const AppGap.l(),
              AppListSection(l.contactsBlocked),
              const AppGap.s(),
              for (final p in view.blocked)
                AppListTile(
                  leading: _avatar(p),
                  title: p.displayName,
                  subtitle: p.address,
                  trailing: AppButton(
                    label: l.contactsUnblock,
                    variant: AppButtonVariant.ghost,
                    onPressed: () => _run((c) => c.setBlocked(address: p.address, blocked: false)),
                  ),
                ),
            ],
          ],
        ],
      ),
    );
  }
}
