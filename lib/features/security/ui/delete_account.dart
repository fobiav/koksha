import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/accounts/accounts.dart';
import '../../../core/errors.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../data/security_repository.dart';

/// Delete the account for good: what happens to chats and groups, whether to
/// erase the messages too, the password.
Future<void> showDeleteAccountDialog(BuildContext context, WidgetRef ref) async {
  final session = ref.read(currentSessionProvider);
  if (session == null) return;
  final l = L10n.of(context);
  final repo = ref.read(securityRepositoryProvider);
  final accounts = ref.read(accountsProvider.notifier);
  final password = TextEditingController();
  var erase = false;
  var busy = false;
  String? error;
  late StateSetter update;

  Future<void> run(BuildContext ctx) async {
    if (busy) return;
    if (password.text.isEmpty) return update(() => error = l.deletePasswordNeeded);
    update(() => busy = true);
    try {
      await repo.deleteAccount(session, password.text, eraseMessages: erase);
      if (ctx.mounted) Navigator.of(ctx).pop();
      await accounts.logout(session.address);
    } catch (e) {
      if (!ctx.mounted) return;
      final wrong = e is CoreError && e.apiCode == ErrorCode.forbidden;
      update(() {
        busy = false;
        error = wrong ? l.deletePasswordWrong : null;
      });
      if (!wrong) showError(ctx, e, api: {ErrorCode.notFound: l.accountDeleteOld});
    }
  }

  await showAppDialog<void>(
    context,
    owned: [password],
    title: l.accountDelete,
    content: (ctx) => StatefulBuilder(
      builder: (ctx, setState) {
        update = setState;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppText(l.accountDeleteText(session.address)),
            const AppGap.m(),
            AppCheckbox(
              value: erase,
              label: l.accountDeleteErase,
              description: l.accountDeleteEraseHint,
              onChanged: (v) => setState(() => erase = v),
            ),
            const AppGap.m(),
            AppTextField(
              controller: password,
              label: l.deletePassword,
              password: true,
              error: error,
              onChanged: (_) => setState(() => error = null),
              onSubmitted: (_) => run(ctx),
            ),
            if (busy) ...[const AppGap.s(), const Center(child: AppSpinner())],
          ],
        );
      },
    ),
    actions: (ctx) => [
      AppButton(label: l.authCancel, variant: AppButtonVariant.ghost, onPressed: () => Navigator.of(ctx).pop()),
      AppButton(
        label: l.accountDelete,
        icon: AppIcons.delete,
        variant: AppButtonVariant.danger,
        onPressed: () => run(ctx),
      ),
    ],
  );
}
