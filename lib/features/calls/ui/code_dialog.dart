import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';

/// Five emoji to compare: if the other person has the same, nobody is
/// eavesdropping in the middle.
Future<void> showCodeDialog(BuildContext context, List<String> code, {bool secret = false}) {
  final l = L10n.of(context);
  return showAppDialog<void>(
    context,
    title: l.codeTitle,
    width: 380,
    content: (_) => Column(
      children: [
        const AppGap.s(),
        AppEmojiRow(code),
        const AppGap.m(),
        AppText.muted(secret ? l.codeHintSecret : l.codeHintCall, align: TextAlign.center),
      ],
    ),
  );
}
