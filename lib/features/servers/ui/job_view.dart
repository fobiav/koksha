import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../../ui/theme/tokens.dart';
import '../data/deploy_repository.dart';
import '../state/deploy_job.dart';

/// Name of a script step for people.
String stepLabel(L10n l, String step) => switch (step) {
  'check' => l.serversStepCheck,
  'deps' => l.serversStepDeps,
  'files' => l.serversStepFiles,
  'binary' => l.serversStepBinary,
  'start' => l.serversStepStart,
  'wait' => l.serversStepWait,
  'backup' => l.serversStepBackup,
  'done' => l.serversStepDone,
  _ => step,
};

String actionLabel(L10n l, DeployAction a) => switch (a) {
  DeployAction.install => l.serversJobInstall,
  DeployAction.update => l.serversJobUpdate,
  DeployAction.status => l.serversJobStatus,
  DeployAction.backup => l.serversJobBackup,
};

/// Progress of the task: steps, result or error, log.
class JobView extends ConsumerStatefulWidget {
  const JobView({super.key, required this.job, this.onRegister, this.onClose});

  final DeployJobState job;

  /// "Sign up on it" after installation.
  final void Function(Installed installed)? onRegister;
  final VoidCallback? onClose;

  @override
  ConsumerState<JobView> createState() => _JobViewState();
}

class _JobViewState extends ConsumerState<JobView> {
  var _showLog = false;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final job = widget.job;
    final installed = job.outcome?.installed;
    final failedAt = job.status == DeployStatus.failed ? job.current : -1;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: AppText.heading(actionLabel(l, job.action))),
              if (job.running) const AppSpinner(size: 18),
              if (!job.running && widget.onClose != null)
                AppIconButton(icon: AppIcons.close, tooltip: l.serversClose, onPressed: widget.onClose),
            ],
          ),
          const AppGap.m(),
          for (final (i, step) in job.steps.indexed)
            Padding(
              padding: EdgeInsets.only(bottom: context.tokens.space.xs),
              child: Row(
                children: [
                  if (i == failedAt)
                    const AppIcon(AppIcons.error, tone: AppIconTone.danger, size: 16)
                  else if (i < job.current || job.status == DeployStatus.done)
                    const AppIcon(AppIcons.check, tone: AppIconTone.success, size: 16)
                  else if (i == job.current)
                    const AppSpinner(size: 18)
                  else
                    const AppIcon(AppIcons.pending, tone: AppIconTone.muted, size: 16),
                  const AppGap.s(),
                  Expanded(child: i <= job.current ? AppText(stepLabel(l, step)) : AppText.muted(stepLabel(l, step))),
                ],
              ),
            ),
          if (job.status == DeployStatus.failed) ...[
            const AppGap.s(),
            AppStatus(
              tone: AppStatusTone.danger,
              text: job.error == null ? l.serversJobFailed : describeError(job.error!, l),
            ),
          ],
          if (job.status == DeployStatus.done) ...[
            const AppGap.s(),
            if (installed != null) ...[
              AppStatus(tone: AppStatusTone.success, text: l.serversInstalled(installed.url)),
              const AppGap.s(),
              AppText.muted(installed.calls ? l.serversCallsOn : l.serversCallsOff),
              if (installed.invite.isNotEmpty) ...[const AppGap.s(), InviteRow(invite: installed.invite)],
              if (widget.onRegister != null) ...[
                const AppGap.m(),
                Align(
                  alignment: Alignment.centerLeft,
                  child: AppButton(
                    label: l.serversRegister,
                    variant: AppButtonVariant.primary,
                    icon: AppIcons.personAdd,
                    onPressed: () => widget.onRegister!(installed),
                  ),
                ),
              ],
            ],
            if (job.savedTo case final path?) AppStatus(tone: AppStatusTone.success, text: l.serversBackupSaved(path)),
          ],
          if (job.log.isNotEmpty) ...[
            const AppGap.s(),
            Align(
              alignment: Alignment.centerLeft,
              child: AppButton(
                label: _showLog ? l.serversLogHide : l.serversLogShow,
                variant: AppButtonVariant.ghost,
                onPressed: () => setState(() => _showLog = !_showLog),
              ),
            ),
            if (_showLog)
              for (final line in job.log.length > 40 ? job.log.sublist(job.log.length - 40) : job.log)
                AppText.caption(line),
          ],
        ],
      ),
    );
  }
}

/// Invite code with a "copy" button.
class InviteRow extends StatelessWidget {
  const InviteRow({super.key, required this.invite});

  final String invite;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return Row(
      children: [
        Expanded(child: AppText(l.serversInvite(invite))),
        AppIconButton(
          icon: AppIcons.copy,
          tooltip: l.serversCopyInvite,
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: invite));
            if (context.mounted) showAppToast(context, l.serversInviteCopied, tone: AppStatusTone.success);
          },
        ),
      ],
    );
  }
}
