import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/calls/calls.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';

/// The action would end the current call (switching the account): ask first.
/// `true` means go on: there is no call or the person agreed.
Future<bool> confirmLeaveCall(BuildContext context, WidgetRef ref) async {
  if (ref.read(activeCallProvider) == null) return true;
  final l = L10n.of(context);
  final ok = await showAppDialog<bool>(
    context,
    title: l.leaveCallTitle,
    content: (_) => AppText(l.leaveCallText),
    actions: (ctx) => [
      AppButton(label: l.leaveCallStay, onPressed: () => Navigator.of(ctx).pop(false)),
      AppButton(label: l.leaveCallGo, variant: AppButtonVariant.danger, onPressed: () => Navigator.of(ctx).pop(true)),
    ],
  );
  if (ok != true) return false;
  await ref.read(activeCallProvider.notifier).leave();
  return true;
}
