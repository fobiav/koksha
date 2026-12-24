import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/accounts/profile.dart';
import '../../../core/errors.dart';
import '../../../core/format.dart';
import '../../../core/messaging/messaging.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';

/// "Invite a friend". What the window offers depends on the right the server
/// gives: a link for everyone, one-time links, or only adding each other to
/// contacts.
Future<void> showInviteFriendDialog(BuildContext context, WidgetRef ref) async {
  final c = ref.read(clientProvider);
  if (c == null) return;
  final PersonalInviteLink personal;
  var unused = const <OneTimeInviteLink>[];
  try {
    personal = await c.personalInvite(renew: false);
    if (personal.right == InviteRight.once) unused = await c.oneTimeInvites();
  } catch (e) {
    if (context.mounted) showError(context, e);
    return;
  }
  if (!context.mounted) return;
  await showAppDialog<void>(
    context,
    title: L10n.of(context).sideInviteFriend,
    content: (_) => personal.right == InviteRight.once
        ? _OneTime(client: c, unused: unused)
        : _Personal(client: c, invite: personal),
  );
}

Future<void> _copy(BuildContext context, String link) async {
  final l = L10n.of(context);
  await Clipboard.setData(ClipboardData(text: l.inviteFriendMessage(link)));
  if (context.mounted) showAppToast(context, l.inviteFriendCopied, tone: AppStatusTone.success);
}

/// The personal link: works until it is replaced.
class _Personal extends StatefulWidget {
  const _Personal({required this.client, required this.invite});

  final KokshaClient client;
  final PersonalInviteLink invite;

  @override
  State<_Personal> createState() => _PersonalState();
}

class _PersonalState extends State<_Personal> {
  late var _invite = widget.invite;

  Future<void> _renew() async {
    try {
      final next = await widget.client.personalInvite(renew: true);
      if (!mounted) return;
      setState(() => _invite = next);
      showAppToast(context, L10n.of(context).spaceInviteRenewed);
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText.muted(_invite.right == InviteRight.none ? l.inviteContactText : l.inviteFriendText),
        const AppGap.m(),
        AppCard(child: SelectableText(_invite.link)),
        const AppGap.m(),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: 8,
          runSpacing: 8,
          children: [
            AppButton(
              label: l.spaceInviteRenew,
              icon: AppIcons.retry,
              variant: AppButtonVariant.ghost,
              onPressed: _renew,
            ),
            AppButton(
              label: l.inviteFriendCopy,
              icon: AppIcons.copy,
              variant: AppButtonVariant.primary,
              onPressed: () => _copy(context, _invite.link),
            ),
          ],
        ),
      ],
    );
  }
}

/// Links for one person each: a new one is copied at once, unused ones can be
/// copied again or cancelled.
class _OneTime extends ConsumerStatefulWidget {
  const _OneTime({required this.client, required this.unused});

  final KokshaClient client;
  final List<OneTimeInviteLink> unused;

  @override
  ConsumerState<_OneTime> createState() => _OneTimeState();
}

class _OneTimeState extends ConsumerState<_OneTime> {
  late var _unused = widget.unused;
  var _busy = false;

  Future<void> _create() async {
    final l = L10n.of(context);
    setState(() => _busy = true);
    try {
      final invite = await widget.client.addOneTimeInvite();
      if (!mounted) return;
      setState(() => _unused = [invite, ..._unused]);
      await _copy(context, invite.link);
    } catch (e) {
      if (mounted) {
        showError(context, e, api: {ErrorCode.conflict: l.inviteOnceLimit, ErrorCode.forbidden: l.inviteContactText});
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete(OneTimeInviteLink invite) async {
    try {
      await widget.client.deleteOneTimeInvite(code: invite.code);
    } catch (e) {
      // Used in the meantime: it is not in the list any more either.
      if (e is! CoreError || e.apiCode != ErrorCode.notFound) {
        if (mounted) showError(context, e);
        return;
      }
    }
    if (mounted) setState(() => _unused = [..._unused]..remove(invite));
  }

  @override
  Widget build(BuildContext context) {
    final admin = ref.watch(myProfileProvider).value?.admin ?? false;
    final l = L10n.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Guests of an administrator may invite too.
        AppText.muted(admin ? l.inviteOnceAdminText : l.inviteOnceText),
        const AppGap.m(),
        Align(
          alignment: Alignment.centerLeft,
          child: AppButton(
            label: l.inviteOnceCreate,
            icon: AppIcons.link,
            variant: AppButtonVariant.primary,
            busy: _busy,
            onPressed: _create,
          ),
        ),
        if (_unused.isNotEmpty) ...[
          const AppGap.m(),
          AppText.section(l.inviteOnceUnused),
          for (final i in _unused)
            AppListTile(
              dense: true,
              leading: const AppIcon(AppIcons.link),
              title: i.code,
              subtitle: formatWhen(i.createdAt.toInt(), l),
              onTap: () => _copy(context, i.link),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppIconButton(
                    icon: AppIcons.copy,
                    tooltip: l.inviteFriendCopy,
                    onPressed: () => _copy(context, i.link),
                  ),
                  AppIconButton(icon: AppIcons.close, tooltip: l.inviteOnceDelete, onPressed: () => _delete(i)),
                ],
              ),
            ),
        ],
      ],
    );
  }
}
