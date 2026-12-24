import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/accounts/accounts.dart';
import '../../../core/errors.dart';
import '../../../core/messaging/messaging.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import 'texts.dart';

/// Whether I can delete this room: a direct chat, any; a group or server, the
/// owner; a channel, an admin.
bool canDeleteRoom(RoomItem r) => switch (r.kind) {
  _ when !canWrite(r) => true,
  RoomKind.dm => true,
  RoomKind.group || RoomKind.space => r.myRole == Role.owner,
  RoomKind.channel => r.myRole != Role.member,
  RoomKind.saved => false,
};

/// Delete a chat, group, server or channel. A direct chat only for myself or
/// for both; deleting for everyone needs the password (except for a channel):
/// messages cannot be brought back.
Future<void> showDeleteRoomDialog(BuildContext context, WidgetRef ref, RoomItem r) async {
  final c = ref.read(clientProvider);
  final session = ref.read(currentSessionProvider);
  if (c == null || session == null) return;
  final l = L10n.of(context);
  final title = roomTitle(r, l);
  final dm = r.kind == RoomKind.dm;
  final channel = r.kind == RoomKind.channel;
  final password = TextEditingController();
  var forAll = !dm && !r.archived;
  String? error;
  var busy = false;
  StateSetter? rebuild;

  Future<void> run(BuildContext ctx) async {
    if (busy) return;
    if (forAll && !channel && password.text.isEmpty) {
      rebuild?.call(() => error = l.deletePasswordNeeded);
      return;
    }
    busy = true;
    try {
      if (forAll) {
        await c.deleteChatForAll(session: session, roomId: r.roomId, password: password.text);
      } else {
        await c.deleteChatForMe(roomId: r.roomId);
      }
      if (ctx.mounted) Navigator.of(ctx).pop();
    } catch (e) {
      busy = false;
      if (!ctx.mounted) return;
      if (e is CoreError && e.apiCode == ErrorCode.unauthorized) {
        rebuild?.call(() => error = l.deletePasswordWrong);
      } else {
        showError(ctx, e, api: {ErrorCode.forbidden: l.deleteForbidden});
      }
    }
  }

  await showAppDialog<void>(
    context,
    owned: [password],
    title: switch (r.kind) {
      RoomKind.group => l.deleteGroup,
      RoomKind.space => l.deleteSpace,
      RoomKind.channel => l.deleteChannel,
      _ => l.deleteChat,
    },
    content: (ctx) => StatefulBuilder(
      builder: (ctx, setState) {
        rebuild = setState;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppText(switch (r.kind) {
              RoomKind.group => l.deleteGroupAsk(title),
              RoomKind.space => l.deleteSpaceAsk(title),
              RoomKind.channel => l.deleteChannelAsk(title),
              _ => l.deleteChatAsk(title),
            }),
            if (dm && canWrite(r)) ...[
              const AppGap.s(),
              AppCheckbox(value: forAll, label: l.deleteForBoth(title), onChanged: (v) => setState(() => forAll = v)),
            ],
            if (forAll && !channel) ...[
              const AppGap.m(),
              AppTextField(
                key: const ValueKey('delete-password'),
                controller: password,
                label: l.deletePassword,
                password: true,
                autofocus: true,
                error: error,
                onChanged: (_) => setState(() => error = null),
                onSubmitted: (_) => run(ctx),
              ),
            ],
          ],
        );
      },
    ),
    actions: (ctx) => [
      AppButton(label: l.authCancel, variant: AppButtonVariant.ghost, onPressed: () => Navigator.of(ctx).pop()),
      AppButton(
        label: l.deleteAction,
        icon: AppIcons.delete,
        variant: AppButtonVariant.danger,
        onPressed: () => run(ctx),
      ),
    ],
  );
}
