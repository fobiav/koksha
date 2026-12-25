import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_drag_shield.dart';
import 'app_text.dart';
import 'middle.dart';

/// Something on an [AppPad].
class AppPadMark {
  const AppPadMark({required this.at, required this.label, this.icon = ''});

  final Offset at;
  final String label;

  /// An emoji.
  final String icon;
}

/// A field where a point is moved with the mouse or a finger, for example the
/// place a voice comes from. Coordinates are 0…1 from the top left corner.
class AppPad extends StatelessWidget {
  const AppPad({super.key, required this.value, required this.onChanged, this.marks = const [], this.aspect = 1.4});

  /// `null`: only marks.
  final Offset? value;
  final ValueChanged<Offset> onChanged;
  final List<AppPadMark> marks;
  final double aspect;

  static const _knob = 28.0;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return AspectRatio(
      aspectRatio: aspect.clamp(0.5, 4),
      child: LayoutBuilder(
        builder: (context, box) {
          void move(Offset p) => onChanged(
            Offset((p.dx / box.maxWidth).clamp(0, 1).toDouble(), (p.dy / box.maxHeight).clamp(0, 1).toDouble()),
          );
          Widget at(Offset p, Widget child) => Positioned(
            left: p.dx * box.maxWidth,
            top: p.dy * box.maxHeight,
            child: FractionalTranslation(translation: const Offset(-0.5, -0.5), child: child),
          );
          return AppDragShield(
            cursor: SystemMouseCursors.move,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanDown: (d) => move(d.localPosition),
              onPanUpdate: (d) => move(d.localPosition),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(t.radii.m),
                child: CustomPaint(
                  painter: _Rings(t.colors.surface, t.colors.border),
                  child: Stack(
                    children: [
                      for (final m in marks)
                        at(
                          m.at,
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (m.icon.isNotEmpty) AppLine(m.icon, style: const TextStyle(fontSize: 26)),
                              if (m.label.isNotEmpty) AppText.caption(m.label),
                            ],
                          ),
                        ),
                      if (value case final v?)
                        at(
                          v,
                          Container(
                            width: _knob,
                            height: _knob,
                            decoration: BoxDecoration(
                              color: t.colors.accent,
                              shape: BoxShape.circle,
                              border: Border.all(color: t.colors.onAccent, width: 3),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Rings from the centre show the distance.
class _Rings extends CustomPainter {
  const _Rings(this.ground, this.line);

  final Color ground;
  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = ground);
    final pen = Paint()
      ..color = line
      ..style = PaintingStyle.stroke;
    for (final part in const [0.33, 0.66, 1.0]) {
      canvas.drawOval(
        Rect.fromCenter(center: size.center(Offset.zero), width: size.width * part, height: size.height * part),
        pen,
      );
    }
  }

  @override
  bool shouldRepaint(_Rings old) => old.ground != ground || old.line != line;
}
