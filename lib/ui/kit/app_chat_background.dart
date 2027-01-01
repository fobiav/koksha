import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show FragmentProgram, FragmentShader, PointMode;

import 'package:flutter/foundation.dart' show ValueListenable, ValueNotifier;
import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// Chat background over `chatBackground`: two soft spots of light, dots,
/// stripes, a picture or nothing, as chosen in "Appearance".
class AppChatBackground extends StatelessWidget {
  const AppChatBackground({super.key, required this.child});

  final Widget child;

  /// A gray accent keeps the whole background gray.
  static Color _second(Color accent) =>
      HSVColor.fromColor(accent).saturation == 0 ? accent : ChatBackdrop.defaultSecond;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens.colors;
    final b = context.tokens.backdrop;
    // The same tree with a scene and without it: a look must not restart the chat.
    if (context.tokens.decor.scene != null) return CustomPaint(child: RepaintBoundary(child: child));
    final image = b.image;
    if (b.kind == ChatBackdropKind.image && image != null) {
      return Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(color: c.chatBackground),
          Image.file(
            File(image),
            fit: BoxFit.cover,
            gaplessPlayback: true,
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
          ),
          child,
        ],
      );
    }
    final markStrength = b.markStrength ?? ChatBackdrop.defaultMarkStrength(b.kind);
    return CustomPaint(
      painter: switch (b.kind) {
        ChatBackdropKind.gradient => _SpotsPainter(
          c.chatBackground,
          (b.first ?? c.accent).withValues(alpha: b.strength),
          (b.second ?? _second(c.accent)).withValues(alpha: b.strength * 0.85),
        ),
        ChatBackdropKind.dots => _DotsPainter(c.chatBackground, (b.mark ?? c.text).withValues(alpha: markStrength)),
        ChatBackdropKind.waves => _StripesPainter(
          c.chatBackground,
          (b.mark ?? c.accent).withValues(alpha: markStrength),
        ),
        ChatBackdropKind.plain || ChatBackdropKind.image => _PlainPainter(c.chatBackground),
      },
      child: RepaintBoundary(child: child),
    );
  }
}

/// Background sample for a card in settings.
class AppBackdropPreview extends StatelessWidget {
  const AppBackdropPreview({super.key, required this.backdrop});

  final ChatBackdrop backdrop;

  @override
  Widget build(BuildContext context) => Theme(
    data: Theme.of(context).copyWith(
      extensions: [context.tokens.copyWith(backdrop: backdrop, decor: const AppDecor())],
    ),
    child: const AppChatBackground(child: SizedBox.expand()),
  );
}

/// Login screen background: a blue spot at the top left and a lilac one at the
/// bottom right.
class AppWelcomeBackground extends StatelessWidget {
  const AppWelcomeBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _SpotsPainter(
      context.tokens.colors.background,
      const Color(0xFF3C45A5),
      const Color(0xFF7B2D6B),
      firstAt: const Offset(0.2, 0.2),
      secondAt: const Offset(0.8, 0.9),
      reach: 0.45,
    ),
    child: child,
  );
}

/// The smooth gradient (`shaders/spots.frag`): loaded once, `null` until then or
/// if the system cannot run it.
final ValueListenable<FragmentProgram?> _spots = () {
  final loaded = ValueNotifier<FragmentProgram?>(null);
  FragmentProgram.fromAsset('shaders/spots.frag').then((p) => loaded.value = p, onError: (Object _) {});
  return loaded;
}();

class _SpotsPainter extends CustomPainter {
  _SpotsPainter(
    this.base,
    this.first,
    this.second, {
    this.firstAt = const Offset(0.15, 0.10),
    this.secondAt = const Offset(0.85, 0.85),
    this.reach = 0.5,
  }) : super(repaint: _spots);

  final Color base;
  final Color first;
  final Color second;
  final Offset firstAt;
  final Offset secondAt;

  /// How far the spot reaches, a fraction of the distance to the far corner.
  final double reach;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    if (_spots.value case final program?) {
      final shader = _shader ??= program.fragmentShader();
      var i = 0;
      void put(List<double> values) {
        for (final v in values) {
          shader.setFloat(i++, v);
        }
      }

      put([size.width, size.height, base.r, base.g, base.b]);
      put([first.r, first.g, first.b, first.a, second.r, second.g, second.b, second.a]);
      put([
        firstAt.dx,
        firstAt.dy,
        _far(rect, firstAt) * reach,
        secondAt.dx,
        secondAt.dy,
        _far(rect, secondAt) * reach,
      ]);
      canvas.drawRect(rect, Paint()..shader = shader);
      return;
    }
    canvas.drawRect(rect, Paint()..color = base);
    _spot(canvas, rect, firstAt, first);
    _spot(canvas, rect, secondAt, second);
  }

  FragmentShader? _shader;

  /// The distance to the far corner: like `radial-gradient(circle …,
  /// transparent N%)`, the reach is a fraction of it.
  static double _far(Rect rect, Offset at) {
    final center = Offset(rect.width * at.dx, rect.height * at.dy);
    return [
      rect.topLeft,
      rect.topRight,
      rect.bottomLeft,
      rect.bottomRight,
    ].map((p) => (p - center).distance).reduce(math.max);
  }

  void _spot(Canvas canvas, Rect rect, Offset at, Color color) {
    final center = Offset(rect.width * at.dx, rect.height * at.dy);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(colors: [color, color.withValues(alpha: 0)])
            .createShader(Rect.fromCircle(center: center, radius: _far(rect, at) * reach)),
    );
  }

  @override
  bool shouldRepaint(_SpotsPainter old) => old.base != base || old.first != first || old.second != second;
}

class _PlainPainter extends CustomPainter {
  _PlainPainter(this.base);

  final Color base;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawRect(Offset.zero & size, Paint()..color = base);

  @override
  bool shouldRepaint(_PlainPainter old) => old.base != base;
}

/// Dots in an 18×18 grid.
class _DotsPainter extends CustomPainter {
  _DotsPainter(this.base, this.dot);

  final Color base;
  final Color dot;
  static const _step = 18.0;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = base);
    canvas.drawPoints(
      PointMode.points,
      [
        for (var y = _step / 2; y < size.height; y += _step)
          for (var x = _step / 2; x < size.width; x += _step) Offset(x, y),
      ],
      Paint()
        ..color = dot
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_DotsPainter old) => old.base != base || old.dot != dot;
}

/// Thin slanted stripes every 22 points.
class _StripesPainter extends CustomPainter {
  _StripesPainter(this.base, this.stripe);

  final Color base;
  final Color stripe;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = base);
    canvas.save();
    canvas.clipRect(rect);
    final paint = Paint()
      ..color = stripe
      ..strokeWidth = 2;
    final step = 22 * math.sqrt2;
    for (var x = 0.0; x < size.width + size.height; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x - size.height, size.height), paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_StripesPainter old) => old.base != base || old.stripe != stripe;
}
