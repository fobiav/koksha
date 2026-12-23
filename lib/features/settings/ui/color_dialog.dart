import 'package:flutter/widgets.dart';

import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';

/// Colour picker window. [onChanged] is called while choosing, to show it at
/// once. Cancel gives `null`.
Future<Color?> pickColor(
  BuildContext context, {
  required String title,
  required Color current,
  ValueChanged<Color>? onChanged,
}) {
  final l = L10n.of(context);
  var color = current;
  return showAppDialog<Color>(
    context,
    title: title,
    content: (ctx) => AppColorPicker(
      value: current,
      hueLabel: l.colorHue,
      saturationLabel: l.colorSaturation,
      brightnessLabel: l.colorBrightness,
      onChanged: (c) {
        color = c;
        onChanged?.call(c);
      },
    ),
    actions: (ctx) => [
      AppButton(label: l.commonCancel, variant: AppButtonVariant.ghost, onPressed: () => Navigator.of(ctx).pop()),
      AppButton(label: l.commonDone, variant: AppButtonVariant.primary, onPressed: () => Navigator.of(ctx).pop(color)),
    ],
  );
}
