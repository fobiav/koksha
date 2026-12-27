import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/accounts/accounts.dart';
import '../../../core/errors.dart';
import '../../../core/format.dart';
import '../../../core/messaging/messaging.dart';
import '../../../core/messaging/outage.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../state/security_state.dart';

/// Connection state above the chat list: nothing while online, a short line
/// during a hiccup, and an offer to move after a long outage.
class ConnectionBanner extends ConsumerWidget {
  const ConnectionBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final link = ref.watch(linkStateProvider);
    if (link == LinkState.online) return const SizedBox.shrink();
    final outage = ref.watch(longOutageProvider).value;
    final text = outage == null
        ? (link == LinkState.offline ? l.linkOffline : l.linkConnecting)
        : _text(outage, formatWhen(outage.since.millisecondsSinceEpoch, l), l);
    final tone = link == LinkState.connecting && outage == null ? AppStatusTone.info : AppStatusTone.warning;
    final backup = outage != null && outage.ready ? outage.backup : null;
    if (AppStrip.of(context)) {
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: AppStripButtons(
          children: [
            AppIconButton(
              icon: AppIcons.server,
              tooltip: text,
              danger: tone == AppStatusTone.warning,
              onPressed: backup == null ? null : () => showMoveToBackupDialog(context, backup),
            ),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppStatus(tone: tone, text: text),
          if (backup != null) ...[
            const AppGap.s(),
            AppButton(
              label: l.outageMove,
              icon: AppIcons.server,
              variant: AppButtonVariant.primary,
              onPressed: () => showMoveToBackupDialog(context, backup),
            ),
          ],
        ],
      ),
    );
  }

  static String _text(LongOutage o, String since, L10n l) => switch (o) {
    (since: _, backup: null, ready: _) => l.outageNoBackup(since),
    (since: _, :final backup?, ready: true) => l.outageReady(since, backup),
    (since: _, :final backup?, ready: false) => l.outageBackupSilent(since, backup),
  };
}

/// Moving to the backup server: the current password opens the copy kept there.
Future<void> showMoveToBackupDialog(BuildContext context, String backup) =>
    showAppDialog<void>(context, title: L10n.of(context).outageMoveTitle, content: (_) => _MoveToBackup(backup));

class _MoveToBackup extends ConsumerStatefulWidget {
  const _MoveToBackup(this.backup);

  final String backup;

  @override
  ConsumerState<_MoveToBackup> createState() => _MoveToBackupState();
}

class _MoveToBackupState extends ConsumerState<_MoveToBackup> {
  late final _name = TextEditingController(text: ref.read(currentSessionProvider)?.address.split('@').first);
  final _password = TextEditingController();
  var _busy = false;
  String? _nameError;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l = L10n.of(context);
    if (_busy || _name.text.trim().isEmpty || _password.text.isEmpty) return;
    setState(() {
      _busy = true;
      _nameError = _error = null;
    });
    try {
      final next = await ref
          .read(securityControllerProvider)
          .moveToBackup(server: widget.backup, username: _name.text.trim(), password: _password.text);
      if (!mounted) return;
      Navigator.of(context).pop();
      showAppToast(context, l.moveDone(next.address), tone: AppStatusTone.success);
    } catch (e) {
      if (!mounted) return;
      final taken = e is CoreError && e.apiCode == ErrorCode.conflict;
      setState(() {
        _busy = false;
        _nameError = taken ? l.authNameTaken : null;
        _error = taken
            ? null
            : describeError(
                e,
                l,
                api: {
                  ErrorCode.unauthorized: l.securityWrongPassword,
                  ErrorCode.forbidden: l.securityWrongPassword,
                  ErrorCode.notFound: l.outageNoCopy,
                },
              );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText.muted(l.outageMoveHelp(widget.backup)),
        const AppGap.m(),
        AppTextField(controller: _name, label: l.authUsername, error: _nameError),
        const AppGap.m(),
        AppTextField(
          controller: _password,
          label: l.authPassword,
          password: true,
          autofocus: true,
          error: _error,
          onSubmitted: (_) => _submit(),
        ),
        const AppGap.l(),
        AppButtons(
          end: true,
          children: [
            AppButton(
              label: l.authCancel,
              variant: AppButtonVariant.ghost,
              onPressed: _busy ? null : () => Navigator.of(context).pop(),
            ),
            AppButton(label: l.moveSubmit, variant: AppButtonVariant.primary, busy: _busy, onPressed: _submit),
          ],
        ),
      ],
    );
  }
}
