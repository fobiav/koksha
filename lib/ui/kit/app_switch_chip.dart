import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_hover.dart';
import 'middle.dart';

/// Something that is turned on and off by its emoji, see [AppSwitchChip].
class AppSwitchChipData {
  const AppSwitchChipData({
    required this.label,
    required this.hint,
    required this.icon,
    required this.on,
    required this.onChanged,
    this.dull = true,
    this.color,
    this.words,
  });

  final String label;

  /// What it is and whether it works now.
  final String hint;

  /// An emoji.
  final String icon;
  final bool on;
  final ValueChanged<bool> onChanged;

  /// Grey while off; `false`: the emoji itself says it.
  final bool dull;

  /// Of the background while on, instead of the usual one.
  final Color? color;

  /// Off and on, instead of the emoji.
  final (String, String)? words;
}

/// A small switch: an emoji on a coloured background while on, pale while off.
class AppSwitchChip extends StatelessWidget {
  const AppSwitchChip(this.data, {super.key, this.size = small});

  /// In a title bar.
  static const small = 24.0;

  /// On a phone.
  static const large = 40.0;

  static const _time = Duration(milliseconds: 150);
  static const _grey = ColorFilter.matrix(<double>[
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0, //
    0, 0, 0, 0.55, 0, //
  ]);

  final AppSwitchChipData data;
  final double size;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final d = data;
    final corners = BorderRadius.circular(size == small ? t.radii.s : t.radii.m);
    return Semantics(
      label: d.label,
      toggled: d.on,
      child: AppInk(
        borderRadius: corners,
        tooltip: d.hint,
        onTap: () => d.onChanged(!d.on),
        child: switch (d.words) {
          final words? => _words(t, words),
          null => AnimatedContainer(
            duration: _time,
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: d.on ? _back(t) : (size == small ? _back(t).withValues(alpha: 0) : t.colors.surfaceRaised),
              borderRadius: corners,
            ),
            child: _face(),
          ),
        },
      ),
    );
  }

  Color _back(AppTokens t) => data.color?.withValues(alpha: 0.35) ?? t.colors.accent.withValues(alpha: 0.35);

  Widget _face() {
    final face = AppLine.emoji(data.icon, style: TextStyle(fontSize: size == small ? 14 : 21));
    return data.on || !data.dull ? face : ColorFiltered(colorFilter: _grey, child: face);
  }

  Widget _words(AppTokens t, (String, String) words) {
    final c = t.colors;
    Widget word(String text, {required bool chosen, required Color back, required Color front}) => AnimatedContainer(
      duration: _time,
      height: size - 2 * t.space.xxs,
      padding: EdgeInsets.symmetric(horizontal: t.space.s),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: back.withValues(alpha: chosen ? 1 : 0),
        borderRadius: BorderRadius.circular(t.radii.inside(t.radii.s, t.space.xxs)),
      ),
      child: AppLine(
        text,
        style: t.text.caption.copyWith(color: chosen ? front : c.textMuted, fontWeight: FontWeight.w600),
      ),
    );
    return Ink(
      padding: EdgeInsets.all(t.space.xxs),
      decoration: BoxDecoration(color: c.background, borderRadius: BorderRadius.circular(t.radii.s)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          word(words.$1, chosen: !data.on, back: c.surfaceRaised, front: c.text),
          word(words.$2, chosen: data.on, back: data.color ?? c.accent, front: c.onAccent),
        ],
      ),
    );
  }
}
