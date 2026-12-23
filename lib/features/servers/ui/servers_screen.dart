import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/accounts/accounts.dart';
import '../../../core/errors.dart';
import '../../../core/platform.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../data/deploy_repository.dart';
import '../state/deploy_job.dart';
import '../state/my_servers.dart';
import 'host_card.dart';
import 'install_wizard.dart';
import 'job_view.dart';
import 'ssh_fields.dart';

/// The "Own server" section: servers installed from this device, the
/// installation wizard, update, check and backup.
class ServersScreen extends ConsumerStatefulWidget {
  const ServersScreen({super.key, this.onClose});

  /// The screen was opened before login: a "back" button.
  final VoidCallback? onClose;

  @override
  ConsumerState<ServersScreen> createState() => _ServersScreenState();
}

class _ServersScreenState extends ConsumerState<ServersScreen> {
  var _wizard = false;

  void _register(String url, String invite) {
    ref.read(preferredServerProvider.notifier).registerOn((url: url, invite: invite.isEmpty ? null : invite));
    widget.onClose?.call();
  }

  Future<void> _run(MyServer s, DeployAction action) async {
    final l = L10n.of(context);
    if (ref.read(deployJobProvider)?.running ?? false) {
      showAppToast(context, l.serversRunning, tone: AppStatusTone.warning);
      return;
    }
    final login = await askLogin(context, host: s.host, port: s.port, user: s.user, hostKey: s.hostKey);
    if (login == null || !mounted) return;
    final result = await ref.read(deployJobProvider.notifier).start(login, action);
    if (!mounted) return;
    if (result.status == DeployStatus.failed && result.error != null) showError(context, result.error!);
  }

  Future<void> _remove(MyServer s) async {
    final l = L10n.of(context);
    final ok = await showAppDialog<bool>(
      context,
      title: l.serversRemoveTitle(s.domain),
      content: (_) => AppText(l.serversRemoveText),
      actions: (ctx) => [
        AppButton(label: l.commonCancel, variant: AppButtonVariant.ghost, onPressed: () => Navigator.of(ctx).pop()),
        AppButton(
          label: l.serversRemove,
          variant: AppButtonVariant.danger,
          onPressed: () => Navigator.of(ctx).pop(true),
        ),
      ],
    );
    if (ok == true) await ref.read(myServersProvider.notifier).remove(s.id);
  }

  Future<void> _menu(MyServer s, Offset at) async {
    final l = L10n.of(context);
    final v = await showAppMenu<String>(context, at, [
      AppMenuItem('register', l.serversRegister, icon: AppIcons.personAdd),
      AppMenuItem('update', l.serversUpdate, icon: AppIcons.update),
      AppMenuItem('status', l.serversStatus, icon: AppIcons.check),
      AppMenuItem('backup', l.serversBackup, icon: AppIcons.backup),
      if (s.invite.isNotEmpty) AppMenuItem('invite', l.serversCopyInvite, icon: AppIcons.copy),
      AppMenuItem('remove', l.serversRemove, icon: AppIcons.delete, danger: true),
    ]);
    if (!mounted) return;
    switch (v) {
      case 'register':
        _register(s.url, s.invite);
      case 'update':
        await _run(s, DeployAction.update);
      case 'status':
        await _run(s, DeployAction.status);
      case 'backup':
        await _run(s, DeployAction.backup);
      case 'invite':
        await Clipboard.setData(ClipboardData(text: s.invite));
        if (mounted) showAppToast(context, l.serversInviteCopied, tone: AppStatusTone.success);
      case 'remove':
        await _remove(s);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    if (_wizard) {
      return InstallWizard(
        onClose: () => setState(() => _wizard = false),
        onRegister: (i) {
          ref.read(deployJobProvider.notifier).clear();
          setState(() => _wizard = false);
          _register(i.url, i.invite);
        },
      );
    }
    final servers = ref.watch(myServersProvider);
    final job = ref.watch(deployJobProvider);
    final list = servers.value ?? const <MyServer>[];
    return AppScaffold(
      title: l.serversTitle,
      actions: [
        if (widget.onClose != null)
          AppIconButton(icon: AppIcons.back, tooltip: l.serversBack, onPressed: widget.onClose),
      ],
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isDesktop) ...[HostCard(onRegister: _register), const AppGap.xl()],
          AppText.muted(l.serversIntro),
          const AppGap.m(),
          Align(
            alignment: Alignment.centerLeft,
            child: AppButton(
              label: l.serversInstall,
              icon: AppIcons.add,
              variant: AppButtonVariant.primary,
              onPressed: () => setState(() => _wizard = true),
            ),
          ),
          if (job != null) ...[
            const AppGap.l(),
            JobView(
              job: job,
              onRegister: (i) {
                ref.read(deployJobProvider.notifier).clear();
                _register(i.url, i.invite);
              },
              onClose: () => ref.read(deployJobProvider.notifier).clear(),
            ),
          ],
          const AppGap.xl(),
          if (servers is AsyncError) AppStatus(tone: AppStatusTone.danger, text: describeError(servers.error!, l)),
          if (servers.isLoading && servers.value == null) const Center(child: AppSpinner()),
          if (servers.hasValue && list.isEmpty) AppText.muted(l.serversEmpty),
          for (final s in list)
            AppListTile(
              leading: const AppIcon(AppIcons.server),
              title: s.domain,
              subtitle: l.serversLine(s.url, '${s.user}@${s.host}'),
              onMenu: (at) => _menu(s, at),
              trailing: Builder(
                builder: (ctx) => AppIconButton(
                  icon: AppIcons.more,
                  tooltip: l.serversMore,
                  onPressed: () {
                    final box = ctx.findRenderObject() as RenderBox?;
                    _menu(s, box?.localToGlobal(box.size.center(Offset.zero)) ?? Offset.zero);
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}
