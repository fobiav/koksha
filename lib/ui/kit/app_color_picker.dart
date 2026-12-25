import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_gap.dart';
import 'app_hover.dart';
import 'app_slider.dart';
import 'app_text.dart';
import 'app_text_field.dart';

/// Ready colours at hand.
const colorPickerPresets = <int>[
  0xFF0E1621, 0xFF17212B, 0xFF242F3D, 0xFF000000, 0xFF1C1C1C, 0xFFFFFFFF, 0xFFEEF0F2, //
  0xFF5288C1, 0xFF3390EC, 0xFF8E24AA, 0xFFE91E63, 0xFF23A55A, 0xFFF0B232, 0xFFF23F43,
];

/// A colour as `#RRGGBB` (opacity is not shown).
String colorHex(Color c) => '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

/// `#RRGGBB` or `RRGGBB` → colour; otherwise `null`.
Color? parseColorHex(String s) {
  final hex = s.trim().replaceFirst('#', '');
  if (hex.length != 6) return null;
  final n = int.tryParse(hex, radix: 16);
  return n == null ? null : Color(0xFF000000 | n);
}

/// Colour picker: ready colours, hue / saturation / brightness and a `#RRGGBB`
/// field.
class AppColorPicker extends StatefulWidget {
  const AppColorPicker({
    super.key,
    required this.value,
    required this.onChanged,
    required this.hueLabel,
    required this.saturationLabel,
    required this.brightnessLabel,
  });

  final Color value;
  final ValueChanged<Color> onChanged;
  final String hueLabel;
  final String saturationLabel;
  final String brightnessLabel;

  @override
  State<AppColorPicker> createState() => _AppColorPickerState();
}

class _AppColorPickerState extends State<AppColorPicker> {
  late HSVColor _hsv = HSVColor.fromColor(widget.value);
  late final _hex = TextEditingController(text: colorHex(widget.value));

  @override
  void didUpdateWidget(AppColorPicker old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value && _hsv.toColor() != widget.value) {
      _hsv = HSVColor.fromColor(widget.value);
      _hex.text = colorHex(widget.value);
    }
  }

  @override
  void dispose() {
    _hex.dispose();
    super.dispose();
  }

  void _set(HSVColor hsv, {bool fromHex = false}) {
    setState(() => _hsv = hsv);
    final c = hsv.toColor();
    if (!fromHex) _hex.text = colorHex(c);
    widget.onChanged(c);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    Widget slider(String label, double value, double max, HSVColor Function(double) apply) => Row(
      spacing: t.space.s,
      children: [
        SizedBox(width: 96, child: AppText.caption(label)),
        Expanded(
          child: AppSlider(value: value, max: max, onChanged: (v) => _set(apply(v))),
        ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: _hsv.toColor(),
                borderRadius: BorderRadius.circular(t.radii.m),
                // scale: a colour like the one under it must be seen
                border: Border.all(color: t.colors.borderStrong),
              ),
            ),
            const AppGap.m(),
            Expanded(
              child: AppTextField(
                controller: _hex,
                hint: '#RRGGBB',
                onChanged: (s) {
                  final c = parseColorHex(s);
                  if (c != null) _set(HSVColor.fromColor(c), fromHex: true);
                },
              ),
            ),
          ],
        ),
        const AppGap.s(),
        Wrap(
          spacing: t.space.xs,
          runSpacing: t.space.xs,
          children: [
            for (final p in colorPickerPresets)
              Semantics(
                button: true,
                label: colorHex(Color(p)),
                child: AppInk(
                  borderRadius: BorderRadius.circular(t.radii.s),
                  onTap: () => _set(HSVColor.fromColor(Color(p))),
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: Color(p),
                      borderRadius: BorderRadius.circular(t.radii.s),
                      // scale: a colour like the one under it must be seen
                      border: Border.all(color: t.colors.borderStrong),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const AppGap.s(),
        slider(widget.hueLabel, _hsv.hue, 360, _hsv.withHue),
        slider(widget.saturationLabel, _hsv.saturation, 1, _hsv.withSaturation),
        slider(widget.brightnessLabel, _hsv.value, 1, _hsv.withValue),
      ],
    );
  }
}

/// A colour square for an editor row (a press picks the colour).
class AppColorSwatch extends StatelessWidget {
  const AppColorSwatch({super.key, required this.color, required this.onTap, this.tooltip});

  final Color color;
  final VoidCallback? onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return AppInk(
      tooltip: tooltip ?? colorHex(color),
      borderRadius: BorderRadius.circular(t.radii.s),
      onTap: onTap,
      child: Container(
        width: 32,
        height: 24,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(t.radii.s),
          // scale: a colour like the one under it must be seen
          border: Border.all(color: t.colors.borderStrong),
        ),
      ),
    );
  }
}
