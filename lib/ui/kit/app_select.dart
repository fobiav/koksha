import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_icon.dart';
import 'app_menu.dart';

/// A choice field: the current value and an arrow, options in a menu.
class AppSelect<T> extends StatelessWidget {
  const AppSelect({super.key, required this.value, required this.options, required this.onChanged});

  final T value;
  final List<(T, String)> options;
  final ValueChanged<T>? onChanged;

  Future<void> _open(BuildContext context) async {
    final box = context.findRenderObject()! as RenderBox;
    final picked = await showAppMenu<(T,)>(context, box.localToGlobal(box.size.bottomLeft(const Offset(0, 4))), [
      for (final (v, label) in options) AppMenuItem((v,), label, icon: v == value ? AppIcons.sent : null),
    ]);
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
      child: InkWell(
        borderRadius: radius,
        onTap: onChanged == null ? null : () => _open(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Expanded(
                child: Text(label, style: t.text.body, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
              const SizedBox(width: 8),
              const AppIcon(AppIcons.chevronDown, tone: AppIconTone.muted, size: 16),
            ],
          ),
        ),
      ),
    );
  }
}
