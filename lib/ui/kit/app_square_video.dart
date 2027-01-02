import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_drag_select.dart';
import 'app_drag_shield.dart';
import 'app_hover.dart';
import 'app_icon.dart';
import 'app_spinner.dart';
import 'middle.dart';

/// The way around a square: 0 is the middle of the top, it goes clockwise, 1 is
/// the same place again.
abstract final class SquareEdge {
  /// Where the ray from the centre through [at] meets the edge; `null` too near
  /// the centre, where it would turn too fast.
  static double? place(Offset at, double side) {
    final u = at.dx / side * 2 - 1, v = at.dy / side * 2 - 1;
    final m = math.max(u.abs(), v.abs());
    if (m < 0.15) return null;
    final x = u / m, y = v / m;
    if (y <= -0.9999) return (x + 8) / 8 % 1;
    if (x >= 0.9999) return (y + 2) / 8;
    if (y >= 0.9999) return (4 - x) / 8;
    return (6 - y) / 8;
  }

  /// How near two places are, the shorter way.
  static double between(double a, double b) {
    final d = (a - b).abs();
    return math.min(d, 1 - d);
  }

  /// The line a little inside a square with round corners.
  static Path line(double side, double radius) {
    const a = inset;
    final b = side - a, r = Radius.circular(math.max(0, radius - a)), q = r.x;
    return Path()
      ..moveTo(side / 2, a)
      ..lineTo(b - q, a)
      ..arcToPoint(Offset(b, a + q), radius: r)
      ..lineTo(b, b - q)
      ..arcToPoint(Offset(b - q, b), radius: r)
      ..lineTo(a + q, b)
      ..arcToPoint(Offset(a, b - q), radius: r)
      ..lineTo(a, a + q)
      ..arcToPoint(Offset(a + q, a), radius: r)
      ..close();
  }

  static const inset = 4.0;
}

/// A square clip with the time going along its edge: a press in the middle
/// plays and stops, a drag from any edge winds, wherever the pointer goes then.
class AppSquareVideo extends StatefulWidget {
  const AppSquareVideo({
    super.key,
    required this.side,
    required this.picture,
    this.corner,
    this.progress,
    this.playing = false,
    this.busy = false,
    this.onToggle,
    this.onSeek,
    this.tooltip = '',
    this.start,
    this.end,
    this.below,
    this.outside = EdgeInsets.zero,
  });

  final double side;

  /// What is seen; `null`: nothing yet.
  final Widget? picture;

  /// The radius of the corners; `null`: as of a bubble.
  final double? corner;

  /// How far along (0…1); `null`: no line.
  final double? progress;
  final bool playing;
  final bool busy;
  final VoidCallback? onToggle;

  /// Wound to a place (0…1), also on the way there; `null`: cannot be.
  final ValueChanged<double>? onSeek;
  final String tooltip;

  /// On the picture, at the bottom: left, right and in the middle.
  final Widget? start;
  final Widget? end;
  final Widget? below;

  /// Room around where a press still takes the edge.
  final EdgeInsets outside;

  /// The current frame of a clip for [picture].
  static Widget? frame(ui.Image? image) =>
      image == null ? null : RawImage(image: image, fit: BoxFit.cover, filterQuality: FilterQuality.low);

  @override
  State<AppSquareVideo> createState() => _AppSquareVideoState();
}

class _AppSquareVideoState extends State<AppSquareVideo> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_glide);

  /// The mouse is where a press winds.
  bool _hot = false;
  bool _held = false;

  /// What is shown while it is held: follows [_goal] smoothly.
  double _at = 0;
  double _goal = 0;

  /// Where the pointer has gone, over the ends too: coming back to the end, it
  /// does not land at the beginning.
  double _free = 0;
  double _last = 0;
  Duration _tick = Duration.zero;
  Duration _told = Duration.zero;

  /// How deep the edge is for a mouse and for a finger.
  static const _band = 32.0, _fingerBand = 40.0;

  /// The clip follows the drag not more often than this.
  static const _pause = Duration(milliseconds: 120);

  Offset _inside(Offset local) => local - widget.outside.topLeft;

  bool _onEdge(Offset local, PointerDeviceKind kind) {
    if (widget.onSeek == null) return false;
    final p = _inside(local), s = widget.side;
    final depth = math.min(math.min(p.dx, p.dy), math.min(s - p.dx, s - p.dy));
    return depth < (kind == PointerDeviceKind.touch ? _fingerBand : _band);
  }

  void _down(Offset local) {
    final place = SquareEdge.place(_inside(local), widget.side);
    if (place == null) return;
    final now = widget.progress ?? 0;
    // Taken by the knob, it does not jump to the pointer.
    final byKnob = SquareEdge.between(place, now) * 4 * widget.side < _band;
    _last = place;
    _at = now;
    _goal = _free = byKnob ? now : place;
    _tick = _told = Duration.zero;
    setState(() => _held = true);
    _ticker
      ..stop()
      ..start().ignore();
  }

  void _move(Offset local) {
    final place = SquareEdge.place(_inside(local), widget.side);
    if (place == null || !_held) return;
    final by = place - _last;
    _last = place;
    _free += by - by.roundToDouble();
    _goal = _free.clamp(0.0, 0.9999);
  }

  void _up() {
    if (!_held) return;
    _ticker.stop();
    widget.onSeek?.call(_goal);
    setState(() => _held = false);
  }

  void _glide(Duration now) {
    final dt = (now - _tick).inMicroseconds / 1e6;
    _tick = now;
    setState(() => _at += (_goal - _at) * math.min(1, dt * 24));
    if (now - _told < _pause) return;
    _told = now;
    widget.onSeek?.call(_goal);
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final w = widget;
    final corner = w.corner ?? t.radii.bubble;
    final progress = _held ? _at : w.progress;
    final active = w.onToggle != null;
    final square = SizedBox.square(
      dimension: w.side,
      child: Stack(
        fit: StackFit.expand,
        clipBehavior: Clip.none,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(corner),
            child: ColoredBox(color: Colors.black, child: w.picture),
          ),
          if (w.busy)
            const Center(child: AppSpinner(size: 32))
          else if (active && !w.playing)
            Center(
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.45), shape: BoxShape.circle),
                child: const Icon(AppIcons.play, color: Colors.white, size: 24),
              ),
            ),
          if (progress != null)
            IgnorePointer(
              child: CustomPaint(
                painter: _LinePainter(
                  SquareEdge.line(w.side, corner),
                  progress.clamp(0.0, 1.0),
                  w.onSeek == null ? 0 : (_hot || _held ? 20 : 12),
                ),
              ),
            ),
          if (w.start != null) Positioned(left: 12, bottom: 12, child: w.start!),
          if (w.end != null) Positioned(right: 12, bottom: 12, child: w.end!),
          if (w.below != null) Positioned(left: 16, right: 16, bottom: 16, child: Center(child: w.below)),
        ],
      ),
    );
    final whole = Semantics(
      button: active,
      label: w.tooltip,
      child: AppDragShield(
        cursor: _held
            ? SystemMouseCursors.grabbing
            : _hot
            ? SystemMouseCursors.grab
            : active
            ? SystemMouseCursors.click
            : MouseCursor.defer,
        child: MouseRegion(
          onHover: (e) {
            final hot = _onEdge(e.localPosition, e.kind);
            if (hot != _hot) setState(() => _hot = hot);
          },
          onExit: (_) => setState(() => _hot = false),
          child: RawGestureDetector(
            behavior: HitTestBehavior.opaque,
            gestures: {
              if (active)
                TapGestureRecognizer: GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
                  TapGestureRecognizer.new,
                  (r) => r.onTap = w.onToggle,
                ),
              if (w.onSeek != null)
                _EdgeGrip: GestureRecognizerFactoryWithHandlers<_EdgeGrip>(
                  _EdgeGrip.new,
                  (r) => r
                    ..holds = _onEdge
                    ..onDown = _down
                    ..onMove = _move
                    ..onUp = _up,
                ),
            },
            child: Padding(padding: w.outside, child: square),
          ),
        ),
      ),
    );
    // Wound by its edge, it does not select messages.
    return w.onSeek == null ? whole : MetaData(metaData: AppDragZone.own, child: whole);
  }
}

/// Takes a press at the edge at once: neither the list nor the selection of
/// messages gets it.
class _EdgeGrip extends OneSequenceGestureRecognizer {
  _EdgeGrip() : super(allowedButtonsFilter: (buttons) => buttons == kPrimaryButton);

  bool Function(Offset local, PointerDeviceKind kind)? holds;
  ValueChanged<Offset>? onDown;
  ValueChanged<Offset>? onMove;
  VoidCallback? onUp;

  @override
  bool isPointerAllowed(PointerDownEvent event) =>
      (holds?.call(event.localPosition, event.kind) ?? false) && super.isPointerAllowed(event);

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
    onDown?.call(event.localPosition);
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event is PointerMoveEvent) onMove?.call(event.localPosition);
    if (event is PointerUpEvent || event is PointerCancelEvent) onUp?.call();
    stopTrackingIfPointerNoLongerDown(event);
  }

  @override
  void didStopTrackingLastPointer(int pointer) {}

  @override
  String get debugDescription => 'edge of a square clip';
}

class _LinePainter extends CustomPainter {
  _LinePainter(this.line, this.progress, this.knob);

  final Path line;
  final double progress;

  /// Across; zero: there is none.
  final double knob;

  @override
  void paint(Canvas canvas, Size size) {
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 4
      ..color = Colors.white.withValues(alpha: 0.3);
    canvas.drawPath(line, pen);
    final way = line.computeMetrics().first;
    final to = way.length * progress;
    pen.color = Colors.white;
    if (to > 0) canvas.drawPath(way.extractPath(0, to), pen);
    if (knob == 0) return;
    final at = way.getTangentForOffset(to)?.position;
    if (at != null) canvas.drawCircle(at, knob / 2, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_LinePainter old) => old.progress != progress || old.knob != knob || old.line != line;
}

/// At the head of a row that plays: a round button, or the small [picture] of
/// a clip.
class AppPlayMark extends StatelessWidget {
  const AppPlayMark({super.key, required this.playing, this.busy = false, this.picture, this.clip = false});

  final bool playing;
  final bool busy;

  /// Of a clip; `null`: not there yet.
  final Widget? picture;
  final bool clip;

  static const _size = 48.0;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final icon = Center(
      child: busy
          ? const AppSpinner()
          : Icon(
              playing ? AppIcons.pause : AppIcons.play,
              size: t.sizes.iconM,
              color: clip ? Colors.white : t.colors.onAccent,
            ),
    );
    if (!clip) {
      return SizedBox.square(
        dimension: _size,
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: DecoratedBox(
            decoration: BoxDecoration(color: t.colors.accent, shape: BoxShape.circle),
            child: icon,
          ),
        ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(t.radii.m),
      child: SizedBox.square(
        dimension: _size,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: Colors.black, child: picture),
            ColoredBox(color: Colors.black.withValues(alpha: 0.35), child: icon),
          ],
        ),
      ),
    );
  }
}

/// Something small written on a picture.
class AppPicturePill extends StatelessWidget {
  const AppPicturePill({super.key, required this.child});

  /// A dot before the text: it is being recorded.
  AppPicturePill.text(String text, {super.key, bool recording = false}) : child = _Label(text, recording);

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Colors.black.withValues(alpha: 0.45),
      borderRadius: BorderRadius.circular(context.tokens.radii.pill),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      child: DefaultTextStyle.merge(
        style: context.tokens.text.caption.copyWith(color: Colors.white),
        child: child,
      ),
    ),
  );
}

class _Label extends StatelessWidget {
  const _Label(this.text, this.recording);

  final String text;
  final bool recording;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 8,
    children: [
      if (recording)
        SizedBox.square(
          dimension: 8,
          child: DecoratedBox(
            decoration: BoxDecoration(color: context.tokens.colors.danger, shape: BoxShape.circle),
          ),
        ),
      AppLine(
        text,
        style: DefaultTextStyle.of(context).style.copyWith(fontFeatures: const [ui.FontFeature.tabularFigures()]),
      ),
    ],
  );
}

/// Starts and stops a recording: a white ring with a red circle, or a red
/// square while it goes.
class AppRecordButton extends StatelessWidget {
  const AppRecordButton({super.key, required this.recording, required this.tooltip, required this.onPressed});

  final bool recording;
  final String tooltip;
  final VoidCallback? onPressed;

  static const size = 64.0;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: onPressed == null ? 0.45 : 1,
    child: AppInk(
      color: Colors.white.withValues(alpha: 0),
      side: const BorderSide(color: Colors.white, width: 4),
      circle: true,
      tooltip: tooltip,
      tint: Colors.white,
      onTap: onPressed,
      child: SizedBox.square(
        dimension: size,
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: recording ? 24 : 44,
            height: recording ? 24 : 44,
            decoration: BoxDecoration(
              color: context.tokens.colors.danger,
              // A circle turns into a square with soft corners.
              borderRadius: BorderRadius.circular(recording ? context.tokens.radii.s : 22),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Over a chat while something is shown to its owner alone.
class AppVeil extends StatelessWidget {
  const AppVeil({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Colors.black.withValues(alpha: 0.86),
    child: DefaultTextStyle.merge(
      style: context.tokens.text.body.copyWith(color: Colors.white),
      child: child,
    ),
  );
}
