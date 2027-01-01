import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_hover.dart';
import 'app_icon.dart';
import 'middle.dart';

/// A coloured circle to choose; the chosen one has a ring.
class AppColorDot extends StatelessWidget {
  const AppColorDot({
    super.key,
    required this.colors,
    required this.tooltip,
    required this.selected,
    required this.onTap,
    this.size = 34,
    this.square = false,
    this.outlined = false,
    this.icon,
  });

  /// One colour or two halves along the diagonal.
  final List<Color> colors;
  final String tooltip;
  final bool selected;
  final VoidCallback onTap;
  final double size;

  /// A gradient in a rounded square (ready gradients).
  final bool square;

  /// For colours that may be like the ground under the dot.
  final bool outlined;
  final IconData? icon;

  /// The colour may be any: the icon takes what is seen on it.
  Color _iconColor(AppColors c) =>
      [c.onAccent, c.textStrong].firstWhere((i) => contrastOf(i, colors.first) >= 2, orElse: () => c.background);

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final radius = BorderRadius.circular(square ? 10 : size / 2);
    return Semantics(
      button: true,
      selected: selected,
      label: tooltip,
      child: AppInk(
        borderRadius: radius,
        tooltip: tooltip,
        onTap: onTap,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            borderRadius: radius,
            color: colors.length == 1 ? colors.first : null,
            gradient: colors.length == 1
                ? null
                : LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: square ? colors : [colors.first, colors.first, colors.last, colors.last],
                    stops: square ? null : const [0, 0.5, 0.5, 1],
                  ),
            border: selected
                ? Border.all(color: t.colors.textStrong, width: 3)
                : outlined
                // scale: a colour like the one under it must be seen
                ? Border.all(color: t.colors.borderStrong)
                : null,
          ),
          child: icon == null ? null : Icon(icon, size: 16, color: _iconColor(t.colors)),
        ),
      ),
    );
  }
}

/// A chat background card: sample and title.
class AppBackdropCard extends StatelessWidget {
  const AppBackdropCard({
    super.key,
    required this.label,
    required this.preview,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final Widget preview;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final radius = BorderRadius.circular(t.radii.l);
    return Semantics(
      button: true,
      selected: selected,
      child: AppInk(
        color: c.surfaceRaised,
        clipBehavior: Clip.antiAlias,
        side: BorderSide(color: selected ? c.accent : c.accent.withValues(alpha: 0), width: 2),
        borderRadius: radius,
        onTap: onTap,
        child: SizedBox(
          height: 64,
          child: Stack(
            fit: StackFit.expand,
            children: [
              preview,
              Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                  color: c.surface.withValues(alpha: 0.75),
                  child: AppLine(
                    label,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.text.caption.copyWith(color: c.textStrong),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A place for a picture not chosen yet.
class AppImagePlaceholder extends StatelessWidget {
  const AppImagePlaceholder({super.key});

  @override
  Widget build(BuildContext context) => const Align(
    alignment: Alignment(0, -0.4),
    child: AppIcon(AppIcons.add, tone: AppIconTone.muted, size: 20),
  );
}
