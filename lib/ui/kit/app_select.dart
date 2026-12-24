import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_hover.dart';
import 'app_icon.dart';
import 'app_menu.dart';

/// A choice field: the current value and an arrow, options in a menu.
class AppSelect<T> extends StatelessWidget {
  const AppSelect({super.key, required this.value, required this.options, required this.onChanged, this.dense = false});

  final T value;
  final List<(T, String)> options;
  final ValueChanged<T>? onChanged;

  /// As tall as a button, for a row of tools.
  final bool dense;

  Future<void> _open(BuildContext context) async {
    final box = context.findRenderObject()! as RenderBox;
    final picked = await showAppMenu<(T,)>(context, box.localToGlobal(box.size.bottomLeft(const Offset(0, 4))), [
      for (final (v, label) in options) AppMenuItem((v,), label, icon: v == value ? AppIcons.sent : null),
    ], width: dense ? max(200, box.size.width) : box.size.width);
    if (picked != null && picked.$1 != value) onChanged?.call(picked.$1);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final radius = BorderRadius.circular(t.radii.s);
    final label = options.where((o) => o.$1 == value).firstOrNull?.$2 ?? '';
    return Material(
      color: c.surfaceRaised,
      borderRadius: radius,
      child: AppInk(
        borderRadius: radius,
        onTap: onChanged == null ? null : () => _open(context),
        child: Padding(
          padding: dense
              ? const EdgeInsets.symmetric(horizontal: 8, vertical: 5)
              : const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: dense ? t.text.muted : t.text.body,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              SizedBox(width: dense ? 4 : 8),
              const AppIcon(AppIcons.chevronDown, tone: AppIconTone.muted, size: 16),
            ],
          ),
        ),
      ),
    );
  }
}
