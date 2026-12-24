import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_hover.dart';

/// An on/off switch.
class AppSwitch extends StatelessWidget {
  const AppSwitch({super.key, required this.value, required this.onChanged});

  final bool value;

  /// `null`: cannot be switched.
  final ValueChanged<bool>? onChanged;

  static const _time = Duration(milliseconds: 150);

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final change = onChanged;
    void toggle() => change?.call(!value);
    return Semantics(
      toggled: value,
      enabled: change != null,
      child: FocusableActionDetector(
        enabled: change != null,
        mouseCursor: change == null ? SystemMouseCursors.basic : SystemMouseCursors.click,
        actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => toggle())},
        child: AppHover(
          enabled: change != null,
          borderRadius: BorderRadius.circular(t.radii.pill),
          child: GestureDetector(
            onTap: change == null ? null : toggle,
            child: Opacity(
              opacity: change == null ? 0.5 : 1,
              child: AnimatedContainer(
                duration: _time,
                width: 36,
                height: 20,
                padding: const EdgeInsets.all(2),
                alignment: value ? Alignment.centerRight : Alignment.centerLeft,
                decoration: BoxDecoration(
                  color: value ? t.colors.accent : t.colors.borderStrong,
                  borderRadius: BorderRadius.circular(t.radii.pill),
                ),
                child: const DecoratedBox(
                  decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  child: SizedBox.square(dimension: 16),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
