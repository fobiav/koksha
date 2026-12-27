// Suggest a member for a server and answer such suggestions.

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors.dart';
import '../../../core/messaging/messaging.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../chats/ui/add_people.dart';
import '../../contacts/ui/person_avatar.dart';

/// Whom to suggest for the server: without the right to invite, an admin
/// decides.
Future<void> showProposeDialog(BuildContext context, WidgetRef ref, SpaceItem s) async {
  final c = ref.read(clientProvider);
  if (c == null) return;
  final l = L10n.of(context);
  List<Person> people;
  try {
    final inside = {
      for (final m in await c.members(roomId: s.space.roomId))
        if (m.active) m.address,
    };
    people = [
      for (final p in (await c.contacts()).contacts)
        if (!inside.contains(p.address)) p,
    ];
  } catch (e) {
    if (context.mounted) showError(context, e);
    return;
  }
  if (!context.mounted) return;
  final proposed = <String>{};
  await showAppDialog<void>(
    context,
    title: l.proposeTitle,
    content: (_) => StatefulBuilder(
      builder: (ctx, setState) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppText.muted(l.proposeText),
          const AppGap.m(),
          if (people.isEmpty) AppText.muted(l.proposeNobody),
          for (final p in people)
            AppListTile(
              dense: true,
              leading: PersonAvatar(address: p.address, name: p.displayName, size: 32, dot: false),
              title: p.displayName,
              subtitle: p.address,
              trailing: proposed.contains(p.address)
                  ? AppText.caption(l.proposeDone)
                  : AppButton(
                      label: l.proposeAction,
                      onPressed: () async {
                        try {
                          await c.proposeMember(roomId: s.space.roomId, user: p.address);
                          if (ctx.mounted) setState(() => proposed.add(p.address));
                        } catch (e) {
                          if (ctx.mounted) showError(ctx, e);
                        }
                      },
                    ),
            ),
        ],
      ),
    ),
    actions: (ctx) => [AppButton(label: l.close, onPressed: () => Navigator.of(ctx).pop())],
  );
}

/// Suggestions waiting for an answer (for admins).
Future<void> showProposalsDialog(BuildContext context, WidgetRef ref, SpaceItem s) async {
  final c = ref.read(clientProvider);
  if (c == null) return;
  final l = L10n.of(context);
  final room = s.space.roomId;
  List<ProposalItem> list;
  try {
    list = await c.proposals(roomId: room);
  } catch (e) {
    if (context.mounted) showError(context, e);
    return;
  }
  if (!context.mounted) return;
  await showAppDialog<void>(
    context,
    title: l.proposalsTitle,
    content: (_) => HistoryChoice(
      room: s.space,
      builder: (history) => StatefulBuilder(
        builder: (ctx, setState) {
          Future<void> answer(ProposalItem p, bool accept) async {
            try {
              await c.answerProposal(roomId: room, user: p.address, accept: accept);
              if (!ctx.mounted) return;
              setState(() => list = [...list.where((x) => x.address != p.address)]);
              if (!accept) return;
              try {
                await c.sendSpaceInvite(space: room, address: p.address, history: history);
                if (ctx.mounted) showAppToast(ctx, l.spaceInviteSent, tone: AppStatusTone.success);
              } catch (_) {
                // Only the one who suggested them knows this person.
                await c.sendSpaceInvite(space: room, address: p.by, history: history);
                if (ctx.mounted) showAppToast(ctx, l.proposalForward(p.byName));
              }
            } catch (e) {
              if (ctx.mounted) showError(ctx, e);
            }
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (list.isEmpty) AppText.muted(l.proposalsNone),
              for (final p in list)
                AppListTile(
                  leading: PersonAvatar(address: p.address, name: p.name, size: 36, dot: false),
                  title: p.name,
                  subtitle: l.proposalBy(p.byName),
                  trailing: AppButtons(
                    children: [
                      AppButton(
                        label: l.contactsAccept,
                        variant: AppButtonVariant.primary,
                        onPressed: () => answer(p, true),
                      ),
                      AppButton(
                        label: l.contactsDecline,
                        variant: AppButtonVariant.ghost,
                        onPressed: () => answer(p, false),
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    ),
    actions: (ctx) => [AppButton(label: l.close, onPressed: () => Navigator.of(ctx).pop())],
  );
}
