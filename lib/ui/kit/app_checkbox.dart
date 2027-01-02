import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_icon.dart';
import 'app_press_area.dart';
import 'app_rows.dart';
import 'middle.dart';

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
  Widget build(BuildContext context) => _TickRow(
    value: value,
    label: label,
    description: description,
    leading: leading,
    onTap: onChanged == null ? null : () => onChanged!(!value),
  );
}

/// One of several options that are all seen at once; only one of them is chosen.
class AppRadio extends StatelessWidget {
  const AppRadio({super.key, required this.value, required this.onTap, required this.label, this.description});

  final bool value;
  final VoidCallback? onTap;
  final String label;
  final String? description;

  @override
  Widget build(BuildContext context) =>
      _TickRow(value: value, label: label, description: description, onTap: onTap, round: true);
}

/// A tick and a caption with a note under it, pressed anywhere.
class _TickRow extends StatelessWidget {
  const _TickRow({
    required this.value,
    required this.label,
    required this.onTap,
    this.description,
    this.leading,
    this.round = false,
  });

  final bool value;
  final String label;
  final VoidCallback? onTap;
  final String? description;
  final Widget? leading;
  final bool round;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final note = description;
    // The note lies under the caption, so the box is level with the caption itself.
    final title = Row(
      children: [
        _Box(on: value, enabled: onTap != null, round: round),
        SizedBox(width: t.space.s),
        if (leading != null) ...[leading!, SizedBox(width: t.space.s)],
        Expanded(child: AppLine(label, style: note == null ? t.text.body : t.text.bodyStrong)),
      ],
    );
    return AppRowHang(
      child: Builder(
        builder: (context) => Semantics(
          checked: value,
          inMutuallyExclusiveGroup: round ? true : null,
          enabled: onTap != null,
          child: AppLitRow(
            onTap: onTap,
            builder: (context, _) => Padding(
              padding: EdgeInsets.symmetric(
                horizontal: AppRows.of(context).pad,
                vertical: note == null ? 0 : t.space.s,
              ),
              child: note == null
                  ? ConstrainedBox(
                      constraints: BoxConstraints(minHeight: t.sizes.row),
                      child: title,
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        title,
                        Padding(
                          padding: EdgeInsets.only(left: _Box.size + t.space.s),
                          child: AppLine(note, style: t.text.caption),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A checkbox without a caption, at the edge of a list row; [tooltip] says what it is for.
class AppCheck extends StatelessWidget {
  const AppCheck({super.key, required this.value, required this.onChanged, required this.tooltip});

  final bool value;
  final ValueChanged<bool> onChanged;
  final String tooltip;

  @override
  Widget build(BuildContext context) => Semantics(
    checked: value,
    label: tooltip,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onChanged(!value),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: SizedBox.square(
          dimension: context.tokens.sizes.row,
          child: Center(child: _Box(on: value, enabled: true)),
        ),
      ),
    ),
  );
}

/// Only the picture: the whole row is pressed.
class _Box extends StatelessWidget {
  const _Box({required this.on, required this.enabled, this.round = false});

  static const size = 18.0;

  final bool on;
  final bool enabled;

  /// A ring with a hole: one of several.
  final bool round;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    const time = Duration(milliseconds: 120);
    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: AppCrisp(
        child: AnimatedContainer(
          duration: time,
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: c.accentStrong.withValues(alpha: on && !round ? 1 : 0),
            border: Border.all(color: on ? c.accentStrong : c.textFaint, width: on && round ? size / 3 : 1.5),
            borderRadius: BorderRadius.circular(round ? size / 2 : t.radii.s),
          ),
          child: AnimatedScale(
            duration: time,
            scale: on && !round ? 1 : 0,
            // scale: inside a box of 18
            child: Icon(AppIcons.sent, size: 12, color: c.onAccentStrong),
          ),
        ),
      ),
    );
  }
}
