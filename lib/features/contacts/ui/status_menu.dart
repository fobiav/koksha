import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/accounts/profile.dart';
import '../../../core/errors.dart';
import '../../../core/messaging/messaging.dart';
import '../../../core/messaging/presence.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';

/// The menu for choosing the own status, the same in the side menu, at the
/// bottom of the "Servers" tab and in the profile.
Future<void> pickStatus(BuildContext context, WidgetRef ref, Offset at) async {
  final l = L10n.of(context);
  final now = ref.read(privacyProvider)?.status;
  if (now == null) return;
  final feminine = ref.read(feminineProvider);
  final v = await showAppMenu<UserStatus>(context, at, [
    for (final s in UserStatus.values)
      AppMenuItem(s, statusLabel(s, l, feminine: feminine), icon: s == now ? AppIcons.sent : null),
  ]);
  if (v == null || v == now) return;
  try {
    await savePrivacy(ref, status: v);
  } catch (e) {
    if (context.mounted) showError(context, e);
  }
}
