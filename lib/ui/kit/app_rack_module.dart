import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_card.dart';
import 'app_hover.dart';
import 'app_icon.dart';
import 'app_level_meter.dart';
import 'app_press_area.dart';
import 'app_rows.dart';
import 'app_tooltip.dart';
import 'middle.dart';

/// Modules one after another that can be moved by their [AppRackGrip].
class AppRackOrder extends StatelessWidget {
  const AppRackOrder({super.key, required this.children, required this.onMove});

  /// Each with a key.
  final List<Widget> children;

  /// The child [from] takes the place [to].
  final void Function(int from, int to) onMove;

  @override
  Widget build(BuildContext context) => ReorderableListView(
    shrinkWrap: true,
    primary: false,
    physics: const NeverScrollableScrollPhysics(),
    buildDefaultDragHandles: false,
    proxyDecorator: (child, _, _) => Material(type: MaterialType.transparency, child: child),
    onReorderItem: onMove,
    children: children,
  );
}

/// What a module is dragged by; [index] is its place in [AppRackOrder].
class AppRackGrip extends StatelessWidget {
  const AppRackGrip(this.index, {super.key, required this.tooltip});

  final int index;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return AppTooltip(
      message: tooltip,
      child: ReorderableDragStartListener(
        index: index,
        child: MouseRegion(
          cursor: SystemMouseCursors.grab,
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: t.space.s),
            child: Icon(AppIcons.grip, size: t.sizes.iconS, color: t.colors.textFaint),
          ),
        ),
      ),
    );
  }
}

/// One module of a sound rack: a switch, a name, how strongly it works right now and its knobs, folded
/// until needed.
class AppRackModule extends StatelessWidget {
  const AppRackModule({
    super.key,
    required this.title,
    required this.note,
    required this.on,
    this.grip,
    required this.switchTooltip,
    required this.offLabel,
    required this.onSwitch,
    required this.open,
    required this.onToggle,
    this.meter,
    this.child,
  });

  final String title;
  final String note;
  final bool on;
  final String switchTooltip;

  /// "Off": said in words, so that nobody has to compare colours.
  final String offLabel;

  /// `null`: always on, so there is no switch.
  final VoidCallback? onSwitch;

  /// In front of a module that can be moved.
  final AppRackGrip? grip;
  final bool open;
  final VoidCallback onToggle;

  /// On the right of the name, see [AppReductionMeter].
  final Widget? meter;

  /// Nothing to set when `null`.
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final base = AppLayer.cardOn(context);
    final color = on ? Color.alphaBlend(c.accentStrong.withValues(alpha: 0.12), base) : base;
    return Padding(
      padding: EdgeInsets.only(bottom: t.space.m),
      child: Material(
        color: color,
        borderRadius: BorderRadius.circular(t.radii.l),
        child: AppLayer(
          color: color,
          child: Padding(
            padding: EdgeInsets.all(t.space.xs),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppInk(
                  borderRadius: BorderRadius.circular(t.radii.inside(t.radii.l, t.space.xs)),
                  onTap: onToggle,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(4, 4, 8, 4),
                    child: Row(
                      children: [
                        SizedBox(width: t.sizes.iconS, child: grip),
                        SizedBox(width: t.space.xs),
                        SizedBox.square(
                          dimension: _Power._size,
                          child: switch (onSwitch) {
                            final run? => _Power(on: on, tooltip: switchTooltip, onTap: run),
                            null => Icon(AppIcons.sliders, size: t.sizes.iconS, color: c.textMuted),
                          },
                        ),
                        SizedBox(width: t.space.s),
                        Expanded(
                          child: AppLine(
                            title,
                            style: t.text.bodyStrong.copyWith(color: on ? c.textStrong : c.textMuted),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (on && meter != null) ...[const SizedBox(width: 8), meter!, const SizedBox(width: 8)],
                        if (!on) ...[
                          const SizedBox(width: 8),
                          AppLine(offLabel, style: t.text.caption.copyWith(color: c.textFaint)),
                          const SizedBox(width: 8),
                        ],
                        Icon(open ? AppIcons.collapse : AppIcons.chevronDown, size: t.sizes.iconS, color: c.textMuted),
                      ],
                    ),
                  ),
                ),
                if (open)
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: AppRows.inside(
                      context,
                      padding: t.space.m,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AppLine(note, style: t.text.caption),
                          if (child case final child?) ...[const SizedBox(height: 12), child],
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Lit when the module works, an empty ring when it does not.
class _Power extends StatelessWidget {
  const _Power({required this.on, required this.tooltip, required this.onTap});

  static const _size = 28.0;

  final bool on;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens.colors;
    final light = c.accentStrong;
    return Semantics(
      button: true,
      toggled: on,
      label: tooltip,
      child: AppHover(
        borderRadius: BorderRadius.circular(_size),
        tooltip: tooltip,
        onTap: onTap,
        child: AppCrisp(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: _size,
            height: _size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: light.withValues(alpha: on ? 1 : 0),
              border: Border.all(color: on ? light : c.textFaint, width: 1.5),
              // scale: the light of a lamp
              boxShadow: [BoxShadow(color: light.withValues(alpha: on ? 0.45 : 0), blurRadius: 8)],
            ),
            child: Icon(AppIcons.power, size: 16, color: on ? c.onAccentStrong : c.textFaint),
          ),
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
