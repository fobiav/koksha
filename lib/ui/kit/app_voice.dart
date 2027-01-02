import 'dart:math';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_audio_player.dart' show clockText;
import 'app_drag_select.dart';
import 'app_hover.dart';
import 'app_icon.dart';
import 'app_icon_button.dart';
import 'app_progress.dart';
import 'app_tooltip.dart';
import 'middle.dart';

/// A voice message on its way: recorded while the button is held, recorded by
/// itself, or ready to be listened to and sent.
enum AppVoiceStage { held, free, ready }

/// What [AppVoiceRow] says.
@immutable
class AppVoiceLabels {
  const AppVoiceLabels({
    required this.record,
    required this.cancelHint,
    required this.delete,
    required this.stop,
    required this.play,
    required this.pause,
    required this.send,
  });

  final String record;
  final String cancelHint;
  final String delete;
  final String stop;
  final String play;
  final String pause;
  final String send;
}

const _slide = Duration(milliseconds: 240);

/// The line of the message field with the button that records a voice message.
/// While there is no message it shows [child]; then the recording is in its
/// place.
///
/// The button is held: released, the message is ready; pulled to the left, it is
/// cancelled; pulled up, it goes on without being held.
class AppVoiceRow extends StatefulWidget {
  const AppVoiceRow({
    super.key,
    required this.child,
    required this.stage,
    required this.labels,
    required this.onStart,
    required this.onRelease,
    required this.onTap,
    required this.onFree,
    required this.onCancel,
    required this.onStop,
    required this.onSend,
    required this.onToggle,
    required this.onSeek,
    this.length = Duration.zero,
    this.levels = const [],
    this.playing = false,
    this.position = Duration.zero,
    this.beside,
    this.instead,
  });

  /// What is in the line while nothing is recorded.
  final Widget child;

  /// `null`: nothing is recorded.
  final AppVoiceStage? stage;
  final AppVoiceLabels labels;

  /// The button is held.
  final VoidCallback onStart;

  /// Let go after this time.
  final ValueChanged<Duration> onRelease;

  /// A short press.
  final VoidCallback onTap;
  final VoidCallback onFree;
  final VoidCallback onCancel;
  final VoidCallback onStop;
  final VoidCallback onSend;
  final VoidCallback onToggle;
  final ValueChanged<Duration> onSeek;

  final Duration length;
  final List<double> levels;
  final bool playing;
  final Duration position;

  /// Beside the button while nothing is recorded (a video message).
  final Widget? beside;

  /// In place of the button: there is a text to send.
  final Widget? instead;

  @override
  State<AppVoiceRow> createState() => _AppVoiceRowState();
}

class _AppVoiceRowState extends State<AppVoiceRow> with TickerProviderStateMixin {
  /// How far the button has been pulled.
  final _pull = ValueNotifier(Offset.zero);

  /// The basket after a cancelled one.
  late final _bin = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));

  void _cancel() {
    _bin.forward(from: 0);
    widget.onCancel();
  }

  @override
  void dispose() {
    _pull.dispose();
    _bin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final stage = widget.stage;
    return Stack(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Stack(
                alignment: Alignment.bottomCenter,
                children: [
                  // The field stays: a phone would close the keyboard without it.
                  Visibility.maintain(visible: stage == null, child: widget.child),
                  if (stage != null) _Recording(row: widget, stage: stage, pull: _pull, onDelete: _cancel),
                ],
              ),
            ),
            const SizedBox(width: 4),
            if (stage == null && widget.instead == null && widget.beside != null) ...[
              widget.beside!,
              const SizedBox(width: 4),
            ],
            // The held button is the same one all the time: a new one would not
            // know that it is released.
            KeyedSubtree(
              key: const ValueKey('voice'),
              child: switch (stage) {
                null when widget.instead != null => widget.instead!,
                null || AppVoiceStage.held => _HoldButton(
                  tooltip: widget.labels.record,
                  held: stage != null,
                  pull: _pull,
                  onStart: widget.onStart,
                  onRelease: widget.onRelease,
                  onTap: widget.onTap,
                  onFree: widget.onFree,
                  onCancel: _cancel,
                ),
                _ => _Appear(
                  child: AppInk(
                    color: t.colors.accent,
                    circle: true,
                    tint: t.colors.onAccent,
                    tooltip: widget.labels.send,
                    onTap: widget.onSend,
                    child: SizedBox.square(
                      dimension: t.sizes.tool,
                      child: Icon(AppIcons.up, size: t.sizes.iconM, color: t.colors.onAccent),
                    ),
                  ),
                ),
              },
            ),
          ],
        ),
        PositionedDirectional(start: 0, bottom: 0, child: IgnorePointer(child: _Bin(_bin))),
      ],
    );
  }
}

/// Comes in with a small jump.
class _Appear extends StatelessWidget {
  const _Appear({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: _slide,
    curve: Curves.easeOutBack,
    builder: (_, v, child) => Opacity(
      opacity: v.clamp(0, 1),
      child: Transform.scale(scale: 0.5 + v / 2, child: child),
    ),
    child: child,
  );
}

/// A place in the line that opens and closes.
class _Slot extends StatelessWidget {
  const _Slot({required this.open, required this.child});

  final bool open;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: open ? 1 : 0),
    duration: _slide,
    curve: Curves.easeOut,
    builder: (_, v, child) => v == 0
        ? const SizedBox.shrink()
        : IgnorePointer(
            ignoring: !open,
            child: Opacity(
              opacity: v,
              child: ClipRect(
                child: Align(alignment: AlignmentDirectional.centerStart, widthFactor: v, child: child),
              ),
            ),
          ),
    child: child,
  );
}

/// In place of the message field: how long the message is, how loud, and what
/// can be done with it.
class _Recording extends StatelessWidget {
  const _Recording({required this.row, required this.stage, required this.pull, required this.onDelete});

  final AppVoiceRow row;
  final AppVoiceStage stage;
  final ValueListenable<Offset> pull;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l = row.labels;
    final held = stage == AppVoiceStage.held, ready = stage == AppVoiceStage.ready;
    final shown = ready && (row.playing || row.position > Duration.zero) ? row.position : row.length;
    return SizedBox(
      height: t.sizes.tool,
      child: Row(
        children: [
          _Slot(
            open: !held,
            child: AppIconButton(
              icon: AppIcons.delete,
              size: AppIconSize.tool,
              danger: true,
              tooltip: l.delete,
              onPressed: onDelete,
            ),
          ),
          _Slot(
            open: !ready,
            child: const Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: _Lamp()),
          ),
          _Slot(
            open: ready,
            child: AppIconButton(
              icon: row.playing ? AppIcons.pause : AppIcons.play,
              size: AppIconSize.tool,
              tooltip: row.playing ? l.pause : l.play,
              onPressed: row.onToggle,
            ),
          ),
          const SizedBox(width: 4),
          AppLine(clockText(shown), style: t.text.body.copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
          const SizedBox(width: 12),
          Expanded(
            child: held
                ? _CancelHint(l.cancelHint, pull: pull)
                : TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: _slide,
                    builder: (_, v, child) => Opacity(opacity: v, child: child),
                    child: ready ? _wave(t) : _bars(t),
                  ),
          ),
          _Slot(
            open: stage == AppVoiceStage.free,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(start: 8),
              child: AppIconButton(icon: AppIcons.stop, size: AppIconSize.tool, tooltip: l.stop, onPressed: row.onStop),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
    );
  }

  Widget _bars(AppTokens t) => CustomPaint(
    size: const Size(double.infinity, _waveHeight),
    painter: _WavePainter.live(row.levels, t.colors.accent),
  );

  Widget _wave(AppTokens t) {
    final ms = row.length.inMilliseconds;
    final played = ms == 0 ? 0.0 : row.position.inMilliseconds / ms;
    return LayoutBuilder(
      builder: (_, box) {
        void wind(Offset at) => row.onSeek(row.length * (at.dx / box.maxWidth).clamp(0.0, 1.0));
        return MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => wind(d.localPosition),
            onHorizontalDragUpdate: (d) => wind(d.localPosition),
            child: CustomPaint(
              size: const Size(double.infinity, _waveHeight),
              painter: _WavePainter(
                row.levels.isEmpty ? const [0.0] : row.levels,
                row.playing || row.position > Duration.zero ? played : 1,
                t.colors.accent,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The red light of a recording.
class _Lamp extends StatefulWidget {
  const _Lamp();

  @override
  State<_Lamp> createState() => _LampState();
}

class _LampState extends State<_Lamp> with SingleTickerProviderStateMixin {
  late final _light = AnimationController(vsync: this, duration: const Duration(milliseconds: 600), lowerBound: 0.3)
    ..repeat(reverse: true);

  @override
  void dispose() {
    _light.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _light,
    child: SizedBox.square(
      dimension: 12,
      child: DecoratedBox(
        decoration: BoxDecoration(shape: BoxShape.circle, color: context.tokens.colors.danger),
      ),
    ),
  );
}

/// "Left: cancel": follows the pull and fades.
class _CancelHint extends StatelessWidget {
  const _CancelHint(this.text, {required this.pull});

  final String text;
  final ValueListenable<Offset> pull;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return ValueListenableBuilder(
      valueListenable: pull,
      builder: (_, at, child) {
        final far = max(_HoldButton.left(at), _HoldButton.up(at));
        return Opacity(
          opacity: 1 - far * 0.9,
          child: Transform.translate(offset: Offset(min(0, at.dx) / 2, 0), child: child),
        );
      },
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(AppIcons.back, size: t.sizes.iconS, color: t.colors.textMuted),
          const SizedBox(width: 4),
          Flexible(
            child: AppLine(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: t.text.muted),
          ),
        ],
      ),
    );
  }
}

/// A basket that shakes and goes.
class _Bin extends StatelessWidget {
  const _Bin(this.run);

  final Animation<double> run;

  static final _seen = TweenSequence([
    TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0), weight: 25),
    TweenSequenceItem(tween: ConstantTween(1.0), weight: 45),
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.0), weight: 30),
  ]);
  static final _turned = TweenSequence([
    TweenSequenceItem(tween: ConstantTween(0.0), weight: 25),
    TweenSequenceItem(tween: Tween(begin: 0.0, end: -0.24), weight: 15),
    TweenSequenceItem(tween: Tween(begin: -0.24, end: 0.2), weight: 15),
    TweenSequenceItem(tween: Tween(begin: 0.2, end: 0.0), weight: 15),
    TweenSequenceItem(tween: ConstantTween(0.0), weight: 30),
  ]);

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return AnimatedBuilder(
      animation: run,
      builder: (_, child) => !run.isAnimating
          ? const SizedBox.shrink()
          : Opacity(
              opacity: _seen.evaluate(run),
              child: Transform.rotate(angle: _turned.evaluate(run), child: child),
            ),
      child: DecoratedBox(
        decoration: BoxDecoration(color: t.colors.composer, shape: BoxShape.circle),
        child: SizedBox.square(
          dimension: t.sizes.tool,
          child: Icon(AppIcons.delete, size: t.sizes.iconM, color: t.colors.danger),
        ),
      ),
    );
  }
}

/// The microphone that is held: it grows, follows the pull, and the lock above
/// it waits for it.
class _HoldButton extends StatefulWidget {
  const _HoldButton({
    required this.tooltip,
    required this.held,
    required this.pull,
    required this.onStart,
    required this.onRelease,
    required this.onTap,
    required this.onFree,
    required this.onCancel,
  });

  final String tooltip;
  final bool held;
  final ValueNotifier<Offset> pull;
  final VoidCallback onStart;
  final ValueChanged<Duration> onRelease;
  final VoidCallback onTap;
  final VoidCallback onFree;
  final VoidCallback onCancel;

  /// Held this long, it records.
  static const _holdAfter = Duration(milliseconds: 180);

  static const _cancelAt = 110.0, _freeAt = 80.0;

  /// How much of the way to cancelling it has been pulled, and to the lock (0…1).
  static double left(Offset at) => (-at.dx / _cancelAt).clamp(0, 1);
  static double up(Offset at) => (-at.dy / _freeAt).clamp(0, 1);

  @override
  State<_HoldButton> createState() => _HoldButtonState();
}

class _HoldButtonState extends State<_HoldButton> with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));
  final _lock = OverlayPortalController();
  final _link = LayerLink();

  /// How long it is held; `null`: it is not.
  Stopwatch? _holding;

  void _end(void Function(Duration held) act) {
    final held = _holding;
    if (held == null) return;
    _holding = null;
    widget.pull.value = Offset.zero;
    _lock.hide();
    _pulse.reset();
    act(held.elapsed);
  }

  void _move(Offset from) {
    if (_holding == null) return;
    widget.pull.value = from;
    final left = _HoldButton.left(from) == 1, up = _HoldButton.up(from) == 1;
    if (!left && !up) return;
    HapticFeedback.mediumImpact();
    _end((_) => left ? widget.onCancel() : widget.onFree());
  }

  void _start() {
    _holding = clock.stopwatch()..start();
    HapticFeedback.mediumImpact();
    _lock.show();
    _pulse.repeat();
    widget.onStart();
  }

  @override
  void didUpdateWidget(_HoldButton old) {
    super.didUpdateWidget(old);
    // Given up from outside: the microphone did not open.
    if (old.held && !widget.held && _holding != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? _end((_) {}) : null);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final size = t.sizes.tool;
    return Semantics(
      button: true,
      label: widget.tooltip,
      child: AppTooltip(
        message: widget.tooltip,
        byMouse: true,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: RawGestureDetector(
            behavior: HitTestBehavior.opaque,
            gestures: {
              TapGestureRecognizer: GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
                TapGestureRecognizer.new,
                (r) => r.onTap = widget.onTap,
              ),
              LongPressGestureRecognizer: GestureRecognizerFactoryWithHandlers<LongPressGestureRecognizer>(
                () => LongPressGestureRecognizer(duration: _HoldButton._holdAfter),
                (r) => r
                  ..onLongPressStart = ((_) => _start())
                  ..onLongPressMoveUpdate = ((d) => _move(d.offsetFromOrigin))
                  ..onLongPressEnd = ((_) => _end(widget.onRelease))
                  ..onLongPressCancel = () => _end((_) => widget.onCancel()),
              ),
            },
            child: CompositedTransformTarget(
              link: _link,
              child: OverlayPortal(
                controller: _lock,
                overlayChildBuilder: (_) => _LockPill(link: _link, pull: widget.pull),
                child: SizedBox.square(
                  dimension: size,
                  child: ValueListenableBuilder(
                    valueListenable: widget.pull,
                    builder: (_, at, child) {
                      final side = at.dx < at.dy;
                      final far = max(_HoldButton.left(at), _HoldButton.up(at));
                      return AnimatedContainer(
                        duration: Duration(milliseconds: at == Offset.zero ? 280 : 0),
                        curve: Curves.easeOutBack,
                        transformAlignment: Alignment.center,
                        transform:
                            Matrix4.translationValues(side ? min(0, at.dx) : 0, side ? 0 : min(0, at.dy), 0) *
                                    Matrix4.diagonal3Values(
                                      widget.held ? 1.35 - far * 0.15 : 1,
                                      widget.held ? 1.35 - far * 0.15 : 1,
                                      1,
                                    )
                                as Matrix4,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: c.accent.withValues(alpha: widget.held ? 1 : 0),
                        ),
                        child: child,
                      );
                    },
                    child: Stack(
                      clipBehavior: Clip.none,
                      fit: StackFit.expand,
                      children: [
                        if (widget.held)
                          AnimatedBuilder(
                            animation: _pulse,
                            builder: (_, _) => Transform.scale(
                              scale: 1 + _pulse.value * 0.55,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: c.accent.withValues(alpha: 0.45 * (1 - _pulse.value)),
                                ),
                              ),
                            ),
                          ),
                        Icon(
                          AppIcons.mic,
                          size: t.sizes.iconM,
                          color: widget.held
                              ? c.onAccent
                              : t.touch
                              ? c.textMuted
                              : c.accentStrong,
                        ),
                      ],
                    ),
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

/// The lock above the held button: it comes down to meet the button and takes
/// the colour of it.
class _LockPill extends StatelessWidget {
  const _LockPill({required this.link, required this.pull});

  final LayerLink link;
  final ValueListenable<Offset> pull;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final wide = t.sizes.tool;
    return Align(
      alignment: Alignment.topLeft,
      child: CompositedTransformFollower(
        link: link,
        targetAnchor: Alignment.topCenter,
        followerAnchor: Alignment.bottomCenter,
        offset: const Offset(0, -24),
        child: IgnorePointer(
          child: _Appear(
            child: ValueListenableBuilder(
              valueListenable: pull,
              builder: (_, at, _) {
                final up = _HoldButton.up(at);
                final color = Color.lerp(c.text, c.onAccent, up);
                return Transform.translate(
                  offset: Offset(0, -48 * up),
                  child: Material(
                    color: Color.lerp(c.surfaceRaised, c.accent, up),
                    elevation: t.lift,
                    shape: const StadiumBorder(),
                    child: SizedBox(
                      width: wide,
                      height: wide + 32 * (1 - up),
                      child: ClipRect(
                        child: Column(
                          children: [
                            SizedBox(height: (wide - t.sizes.iconM) / 2),
                            Icon(AppIcons.lock, size: t.sizes.iconM, color: color),
                            if (up < 1)
                              Expanded(
                                child: Opacity(
                                  opacity: 1 - up,
                                  child: FittedBox(
                                    fit: BoxFit.none,
                                    child: Icon(AppIcons.collapse, size: t.sizes.iconS, color: color),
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
          ),
        ),
      ),
    );
  }
}

const _waveHeight = 28.0;

/// Bars as tall as the sound is loud.
class _WavePainter extends CustomPainter {
  /// A whole message across the width, [played] (0…1) of it is bright.
  const _WavePainter(this.levels, this.played, this.color) : live = false;

  /// What is being recorded: the newest at the right edge, the rest moves left.
  const _WavePainter.live(this.levels, this.color) : live = true, played = 1;

  final List<double> levels;
  final double played;
  final Color color;
  final bool live;

  static const _bar = 3.0, _step = 5.0;

  @override
  void paint(Canvas canvas, Size size) {
    final places = ((size.width + _step - _bar) / _step).floor();
    final bright = Paint()..color = color;
    final pale = Paint()..color = color.withValues(alpha: 0.35);
    for (var i = 0; i < places; i++) {
      final at = live ? levels.length - places + i : i * levels.length ~/ places;
      if (at < 0 || at >= levels.length) continue;
      final h = _bar + (size.height - _bar) * levels[at].clamp(0.0, 1.0);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(i * _step, (size.height - h) / 2, _bar, h),
          const Radius.circular(_bar / 2), // scale: round ends of a bar
        ),
        (i + 0.5) / places <= played ? bright : pale,
      );
    }
  }

  @override
  bool shouldRepaint(_WavePainter old) => old.levels != levels || old.played != played || old.color != color;
}

/// The words of a voice or a video message: the button that shows and hides
/// them, and what goes on until they are there.
@immutable
class AppVoiceWords {
  const AppVoiceWords({required this.label, required this.onPressed, this.loading, this.reading, this.text});

  final String label;
  final VoidCallback? onPressed;

  /// What the text needs is being downloaded: how much (0…1) and a caption.
  final (double, String)? loading;

  /// The text is on its way.
  final String? reading;
  final String? text;

  bool get any => loading != null || reading != null || text != null;
}

/// The button of [AppVoiceWords].
class AppVoiceWordsButton extends StatelessWidget {
  const AppVoiceWordsButton(this.words, {super.key});

  final AppVoiceWords words;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final fg = DefaultTextStyle.of(context).style.color ?? t.colors.text;
    return AppInk(
      color: fg.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(t.radii.m),
      tint: fg,
      onTap: words.onPressed,
      child: SizedBox(
        height: t.sizes.small,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Center(
            widthFactor: 1,
            child: AppLine(words.label, style: t.text.label.copyWith(color: fg)),
          ),
        ),
      ),
    );
  }
}

/// Speech into letters: an arrow to the letter A.
class AppWordsGlyph extends StatelessWidget {
  const AppWordsGlyph({super.key});

  @override
  Widget build(BuildContext context) {
    final icon = IconTheme.of(context);
    return CustomPaint(size: Size.square(icon.size ?? 20), painter: _WordsPainter(icon.color ?? Colors.white));
  }
}

class _WordsPainter extends CustomPainter {
  const _WordsPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..scale(size.width / 24)
      ..drawPath(
        Path()
          ..moveTo(2, 12)
          ..lineTo(9, 12)
          ..moveTo(6, 9)
          ..lineTo(9, 12)
          ..lineTo(6, 15)
          ..moveTo(12, 18)
          ..lineTo(17, 6)
          ..lineTo(22, 18)
          ..moveTo(14, 14)
          ..lineTo(20, 14),
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
  }

  @override
  bool shouldRepaint(_WordsPainter old) => old.color != color;
}

/// The text of [AppVoiceWords] or how it is coming.
class AppVoiceWordsText extends StatelessWidget {
  const AppVoiceWordsText(this.words, {super.key});

  final AppVoiceWords words;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final fg = DefaultTextStyle.of(context).style.color ?? t.colors.text;
    final small = t.text.caption.copyWith(color: fg.withValues(alpha: 0.7));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        if (words.loading case (final done, final caption)?) ...[
          AppLine(caption, style: small),
          AppProgress(value: done),
        ] else if (words.reading case final caption?)
          AppLine(caption, style: small),
        if (words.text case final said?) SelectableText(said),
      ],
    );
  }
}

/// A voice message in a bubble: a button, the wave that is pressed to wind, the
/// time and the text of it.
class AppVoiceMessage extends StatelessWidget {
  const AppVoiceMessage({
    super.key,
    required this.playing,
    required this.position,
    required this.duration,
    required this.levels,
    required this.onToggle,
    required this.onSeek,
    required this.playTooltip,
    required this.pauseTooltip,
    required this.words,
    this.busy = false,
  });

  final bool playing;
  final Duration position;

  /// `null`: not known yet, it cannot be wound.
  final Duration? duration;

  /// How loud it is from the beginning to the end (0…1); `null`: not known.
  final List<double>? levels;
  final VoidCallback onToggle;
  final ValueChanged<Duration> onSeek;
  final String playTooltip;
  final String pauseTooltip;

  final AppVoiceWords words;

  /// The file is still loading.
  final bool busy;

  static const _unknown = [0.0];

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final fg = DefaultTextStyle.of(context).style.color ?? c.text;
    final total = duration ?? Duration.zero;
    final played = total == Duration.zero ? 0.0 : position.inMilliseconds / total.inMilliseconds;
    final small = t.text.caption.copyWith(color: fg.withValues(alpha: 0.7));
    void wind(Offset at, double width) => onSeek(total * (at.dx / width).clamp(0.0, 1.0));
    final levels = this.levels ?? List.filled(48, _unknown.first);
    return SizedBox(
      width: t.touch ? 300 : 360,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              AppInk(
                color: c.accent,
                circle: true,
                tooltip: playing ? pauseTooltip : playTooltip,
                tint: c.onAccent,
                onTap: busy ? null : onToggle,
                child: SizedBox.square(
                  dimension: t.sizes.tool,
                  child: busy
                      ? Padding(
                          padding: const EdgeInsets.all(12),
                          child: CircularProgressIndicator(strokeWidth: 2, color: c.onAccent),
                        )
                      : Icon(playing ? AppIcons.pause : AppIcons.play, size: t.sizes.iconM, color: c.onAccent),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                // Winding, the mouse does not select messages.
                child: MetaData(
                  metaData: AppDragZone.own,
                  child: LayoutBuilder(
                    builder: (_, box) => MouseRegion(
                      cursor: duration == null ? MouseCursor.defer : SystemMouseCursors.click,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTapDown: duration == null ? null : (d) => wind(d.localPosition, box.maxWidth),
                        onHorizontalDragUpdate: duration == null ? null : (d) => wind(d.localPosition, box.maxWidth),
                        child: CustomPaint(
                          size: Size(box.maxWidth, _waveHeight),
                          painter: _WavePainter(levels, played, fg),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              AppVoiceWordsButton(words),
            ],
          ),
          const SizedBox(height: 4),
          AppLine(
            playing || position > Duration.zero ? '${clockText(position)} / ${clockText(total)}' : clockText(total),
            style: small,
          ),
          if (words.any) ...[const SizedBox(height: 8), AppVoiceWordsText(words)],
        ],
      ),
    );
  }
}
