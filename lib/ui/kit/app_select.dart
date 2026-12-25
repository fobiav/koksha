import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_hover.dart';
import 'app_icon.dart';
import 'app_menu.dart';
import 'middle.dart';

/// A choice field: the current value and an arrow, options in a menu.
class AppSelect<T> extends StatelessWidget {
  const AppSelect({super.key, required this.value, required this.options, required this.onChanged});

  final T value;
  final List<(T, String)> options;
  final ValueChanged<T>? onChanged;

  Future<void> _open(BuildContext context) async {
    final box = context.findRenderObject()! as RenderBox;
    final picked = await showAppMenuUnder<(T,)>(context, box.localToGlobal(Offset.zero) & box.size, [
      for (final (v, label) in options) AppMenuItem((v,), label, selected: v == value),
    ]);
    if (picked != null && picked.$1 != value) onChanged?.call(picked.$1);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final radius = BorderRadius.circular(t.radii.m);
    final label = options.where((o) => o.$1 == value).firstOrNull?.$2 ?? '';
    return AppInk(
      color: c.surfaceRaised,
      borderRadius: radius,
      onTap: onChanged == null ? null : () => _open(context),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: t.space.m),
        child: SizedBox(
          height: t.sizes.row,
          child: Row(
            children: [
              Expanded(
                child: AppLine(label, style: t.text.body, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
              SizedBox(width: t.space.s),
              AppIcon(AppIcons.chevronDown, tone: AppIconTone.muted, size: t.sizes.iconS),
            ],
          ),
        ),
      ),
    );
  }
}
