import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_hover.dart';

/// A checkbox with a caption; the whole row is pressable. With an explanation
/// (`description`) the caption is bold: switches in settings look like this.
class AppCheckbox extends StatelessWidget {
  const AppCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
    this.description,
    this.leading,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String label;
  final String? description;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final box = SizedBox.square(
      dimension: 18,
      child: Checkbox(
        // The value has just become known: it appears as it is, without the ticking animation.
        key: ValueKey(onChanged == null),
        value: value,
        onChanged: onChanged == null ? null : (v) => onChanged!(v ?? false),
        activeColor: c.accent,
        checkColor: c.onAccent,
        side: BorderSide(color: c.borderStrong),
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.compact,
      ),
    );
    final note = description;
    return AppInk(
      borderRadius: BorderRadius.circular(t.radii.m),
      onTap: onChanged == null ? null : () => onChanged!(!value),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: note == null ? 6 : 7),
        child: Row(
          crossAxisAlignment: note == null ? CrossAxisAlignment.center : CrossAxisAlignment.start,
          children: [
            box,
            const SizedBox(width: 10),
            if (leading != null) ...[leading!, SizedBox(width: t.space.s)],
            Expanded(
              child: note == null
                  ? Text(label, style: t.text.body)
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(label, style: t.text.bodyStrong),
                        Text(note, style: t.text.caption),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
