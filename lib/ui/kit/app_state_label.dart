import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_avatar.dart';
import 'app_hover.dart';
import 'app_icon.dart';
import 'middle.dart';

/// What is written on a plate tinted with [color].
Color _onTint(Color color, AppColors c) => Color.lerp(color, c.textStrong, 0.45)!;

Color _tint(Color color) => color.withValues(alpha: 0.22);

/// The state of a thing in a list: a small label in the colour of the state.
class AppStateLabel extends StatelessWidget {
  const AppStateLabel(this.text, {super.key, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return DecoratedBox(
      decoration: BoxDecoration(color: _tint(color), borderRadius: BorderRadius.circular(t.radii.pill)),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: t.space.s, vertical: t.space.xxs),
        child: AppLine(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: t.text.caption.copyWith(color: _onTint(color, t.colors)),
        ),
      ),
    );
  }
}

/// A button with a state that can be changed: a dot, a caption, a down arrow.
class AppStateButton extends StatelessWidget {
  const AppStateButton({super.key, required this.color, required this.label, required this.onTap, this.tinted = false});

  final Color color;
  final String label;

  /// Gets the place of the button: a menu opens under it.
  final ValueChanged<Rect> onTap;

  /// The whole button in the colour of the state.
  final bool tinted;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    return AppInk(
      color: tinted ? _tint(color) : c.surfaceRaised,
      borderRadius: BorderRadius.circular(t.radii.m),
      onTap: () {
        final box = context.findRenderObject()! as RenderBox;
        onTap(box.localToGlobal(Offset.zero) & box.size);
      },
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: t.space.m),
        child: SizedBox(
          height: t.sizes.row,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: t.space.s,
            children: [
              AppDot(color),
              AppLine(
                label,
                style: t.text.caption.copyWith(
                  color: tinted ? _onTint(color, c) : c.textStrong,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Icon(AppIcons.chevronDown, size: t.sizes.iconS, color: tinted ? _onTint(color, c) : c.text),
            ],
          ),
        ),
      ),
    );
  }
}
