import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';

/// Text (the address itself or a name) that copies the address on a press.
class AddressText extends StatelessWidget {
  const AddressText(this.address, {super.key, this.child});

  final String address;

  /// What is shown; the address in small print by default.
  final AppText? child;

  @override
  Widget build(BuildContext context) => AppPressable(
    tooltip: L10n.of(context).addressCopy,
    onPressed: () async {
      await Clipboard.setData(ClipboardData(text: address));
      if (context.mounted) showAppToast(context, L10n.of(context).addressCopied, tone: AppStatusTone.success);
    },
    child: child ?? AppText.muted(address, maxLines: 1),
  );
}
