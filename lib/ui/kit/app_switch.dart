import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_hover.dart';

/// An on/off switch. On: filled with the bright accent; off: gray with a gray circle.
class AppSwitch extends StatelessWidget {
  const AppSwitch({super.key, required this.value, required this.onChanged});

  final bool value;

  /// `null`: cannot be switched.
  final ValueChanged<bool>? onChanged;

  static const _time = Duration(milliseconds: 150);

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final (on, off) = (t.colors.accentStrong, t.colors.borderStrong);
    final change = onChanged;
    void toggle() => change?.call(!value);
    return Semantics(
      toggled: value,
      enabled: change != null,
      child: FocusableActionDetector(
        enabled: change != null,
        actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => toggle())},
        child: AppHover(
          borderRadius: BorderRadius.circular(t.radii.pill),
          onTap: change == null ? null : toggle,
          child: Opacity(
            opacity: change == null ? 0.5 : 1,
            child: AnimatedContainer(
              duration: _time,
              width: 36,
              height: 20,
              padding: EdgeInsets.all(t.space.xxs),
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              decoration: BoxDecoration(color: value ? on : off, borderRadius: BorderRadius.circular(t.radii.pill)),
              child: AspectRatio(
                aspectRatio: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: value ? t.colors.onAccentStrong : t.colors.textMuted,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
