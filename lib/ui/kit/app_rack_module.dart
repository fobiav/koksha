import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_hover.dart';
import 'app_icon.dart';
import 'app_icon_button.dart';
import 'app_level_meter.dart';
import 'middle.dart';

/// One module of a sound rack: a switch, a name, how strongly it works right now and its knobs, folded
/// until needed.
class AppRackModule extends StatelessWidget {
  const AppRackModule({
    super.key,
    required this.title,
    required this.note,
    required this.on,
    required this.switchTooltip,
    required this.onSwitch,
    required this.open,
    required this.onToggle,
    this.meter,
    required this.child,
  });

  final String title;
  final String note;
  final bool on;
  final String switchTooltip;
  final VoidCallback onSwitch;
  final bool open;
  final VoidCallback onToggle;

  /// On the right of the name, see [AppReductionMeter].
  final Widget? meter;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final radius = BorderRadius.circular(t.radii.m);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: on ? c.accent : c.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppInk(
              borderRadius: radius,
              onTap: onToggle,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(6, 4, 12, 4),
                child: Row(
                  children: [
                    AppIconButton(icon: AppIcons.power, tooltip: switchTooltip, accent: on, onPressed: onSwitch),
                    const SizedBox(width: 6),
                    Expanded(
                      child: AppLine(
                        title,
                        style: t.text.bodyStrong.copyWith(color: on ? c.text : c.textMuted),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (on && meter != null) ...[const SizedBox(width: 8), meter!, const SizedBox(width: 10)],
                    Icon(open ? AppIcons.collapse : AppIcons.chevronDown, size: 18, color: c.textMuted),
                  ],
                ),
              ),
            ),
            if (open)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 2, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppLine(note, style: t.text.caption),
                    const SizedBox(height: 10),
                    child,
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// By how much a module makes the sound quieter: grows from right to left, as on compressors.
/// [reduction] is in dB, 0 or less.
class AppReductionMeter extends StatelessWidget {
  const AppReductionMeter({super.key, required this.reduction, required this.label});

  final double reduction;

  /// The same in words ("−4 dB").
  final String label;

  static const _full = 24.0;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(t.radii.s),
          child: SizedBox(
            width: 90,
            height: 8,
            child: ColoredBox(
              color: c.borderStrong,
              child: Align(
                alignment: Alignment.centerRight,
                child: FractionallySizedBox(
                  widthFactor: (-reduction / _full).clamp(0.0, 1.0),
                  heightFactor: 1,
                  child: ColoredBox(color: c.warning),
                ),
              ),
            ),
          ),
        ),
        SizedBox(
          width: 56,
          child: AppLine(label, style: t.text.caption, textAlign: TextAlign.right, maxLines: 1),
        ),
      ],
    );
  }
}

/// A named level with its number: what comes into the rack and what goes out.
class AppRackLevel extends StatelessWidget {
  const AppRackLevel({super.key, required this.name, required this.level, required this.label});

  final String name;

  /// 0…1.
  final double level;
  final String label;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Row(
      children: [
        SizedBox(width: 56, child: AppLine(name, style: t.text.caption, maxLines: 1)),
        Expanded(child: AppLevelMeter(level: level)),
        SizedBox(
          width: 64,
          child: AppLine(label, style: t.text.caption, textAlign: TextAlign.right, maxLines: 1),
        ),
      ],
    );
  }
}
