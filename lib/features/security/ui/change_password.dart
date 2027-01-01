import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../state/security_state.dart';

/// A new password instead of the current one; the other devices are logged out.
Future<void> showChangePasswordDialog(BuildContext context) =>
    showAppDialog<void>(context, title: L10n.of(context).passwordChange, content: (_) => const _ChangePasswordForm());

class _ChangePasswordForm extends ConsumerStatefulWidget {
  const _ChangePasswordForm();

  @override
  ConsumerState<_ChangePasswordForm> createState() => _ChangePasswordFormState();
}

class _ChangePasswordFormState extends ConsumerState<_ChangePasswordForm> {
  final _old = TextEditingController();
  final _next = TextEditingController();
  final _again = TextEditingController();
  var _busy = false;
  String? _error;

  bool get _same => _next.text == _again.text;
  bool get _ready => _old.text.isNotEmpty && _next.text.isNotEmpty && _same;

  @override
  void dispose() {
    for (final c in [_old, _next, _again]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_ready) return;
    final l = L10n.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(securityControllerProvider).changePassword(_old.text, _next.text);
      if (!mounted) return;
      Navigator.of(context).pop();
      showAppToast(context, l.passwordChanged, tone: AppStatusTone.success);
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      if (e is CoreError && e.apiCode == ErrorCode.forbidden) {
        setState(() => _error = l.securityWrongPassword);
      } else {
        showError(context, e);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppTextField(
          controller: _old,
          label: l.passwordCurrent,
          password: true,
          autofocus: true,
          error: _error,
          onChanged: (_) => setState(() => _error = null),
        ),
        const AppGap.m(),
        AppTextField(controller: _next, label: l.authNewPassword, password: true, onChanged: (_) => setState(() {})),
        const AppGap.m(),
        AppTextField(
          controller: _again,
          label: l.passwordAgain,
          password: true,
          error: _again.text.isNotEmpty && !_same ? l.passwordDiffers : null,
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => _submit(),
        ),
        const AppGap.m(),
        AppText.muted(l.passwordChangeNote),
        const AppGap.l(),
        AppButtons(
          end: true,
          children: [
            AppButton(
              label: l.authCancel,
              variant: AppButtonVariant.ghost,
              onPressed: _busy ? null : () => Navigator.of(context).pop(),
            ),
            AppButton(label: l.passwordSubmit, busy: _busy, onPressed: _ready ? _submit : null),
          ],
        ),
      ],
    );
  }
}
