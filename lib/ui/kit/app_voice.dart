import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_audio_player.dart' show clockText;
import 'app_drag_select.dart';
import 'app_hover.dart';
import 'app_icon.dart';
import 'app_progress.dart';
import 'middle.dart';

/// Records a voice message while it is held: released, it sends; pulled to the
/// left, it cancels; pulled up, it goes on without the finger.
class AppVoiceButton extends StatefulWidget {
  const AppVoiceButton({
    super.key,
    required this.tooltip,
    required this.recording,
    required this.onStart,
    required this.onSend,
    required this.onCancel,
    required this.onLock,
    required this.onTap,
  });

  final String tooltip;
  final bool recording;
  final VoidCallback onStart;
  final VoidCallback onSend;
  final VoidCallback onCancel;
  final VoidCallback onLock;

  /// A short press: explain how to record.
  final VoidCallback onTap;

  @override
  State<AppVoiceButton> createState() => _AppVoiceButtonState();
}

class _AppVoiceButtonState extends State<AppVoiceButton> {
  bool _held = false;
  static const _cancelAt = -90.0;
  static const _lockAt = -80.0;

  void _end(VoidCallback act) {
    if (!_held) return;
    _held = false;
    act();
  }

  void _move(Offset from) {
    if (!_held) return;
    if (from.dx < _cancelAt || from.dy < _lockAt) HapticFeedback.mediumImpact();
    if (from.dx < _cancelAt) {
      _end(widget.onCancel);
    } else if (from.dy < _lockAt) {
      _end(widget.onLock);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.tokens.colors;
    return Semantics(
      button: true,
      label: widget.tooltip,
      child: RawGestureDetector(
        behavior: HitTestBehavior.opaque,
        gestures: {
          TapGestureRecognizer: GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
            TapGestureRecognizer.new,
            (r) => r.onTap = widget.onTap,
          ),
          LongPressGestureRecognizer: GestureRecognizerFactoryWithHandlers<LongPressGestureRecognizer>(
            () => LongPressGestureRecognizer(duration: const Duration(milliseconds: 180)),
            (r) => r
              ..onLongPressStart = (_) {
                _held = true;
                HapticFeedback.mediumImpact();
                widget.onStart();
              }
              ..onLongPressMoveUpdate = ((d) => _move(d.localOffsetFromOrigin))
              ..onLongPressEnd = ((_) => _end(widget.onSend))
              ..onLongPressCancel = () => _end(widget.onCancel),
          ),
        },
        child: SizedBox.square(
          dimension: 44,
          child: AnimatedScale(
            scale: widget.recording ? 1.5 : 1,
            duration: const Duration(milliseconds: 120),
            child: DecoratedBox(
              decoration: BoxDecoration(shape: BoxShape.circle, color: widget.recording ? c.accent : null),
              child: Icon(
                AppIcons.mic,
                size: centredIcon(context, box: 44, icon: 23),
                color: widget.recording ? c.onAccent : c.textMuted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// In place of the message field while a voice message is recorded: how long it
/// is and how loud, or what to do.
class AppVoiceStrip extends StatefulWidget {
  const AppVoiceStrip({super.key, required this.levels}) : hint = null;
  const AppVoiceStrip.hint(String this.hint, {super.key}) : levels = null;

  /// How loud it is now (0…1); `null`: the microphone is still opening.
  final Stream<double>? levels;
  final String? hint;

  @override
  State<AppVoiceStrip> createState() => _AppVoiceStripState();
}

class _AppVoiceStripState extends State<AppVoiceStrip> {
  final _since = Stopwatch()..start();
  Timer? _tick;
  StreamSubscription<double>? _listening;
  List<double> _levels = const [];

  /// As many as are seen in the widest field.
  static const _kept = 400;

  void _listen() {
    _listening?.cancel();
    _listening = widget.levels?.listen((v) {
      final all = [..._levels, v];
      setState(() => _levels = all.length > _kept ? all.sublist(1) : all);
    });
  }

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(milliseconds: 250), (_) => setState(() {}));
    _listen();
  }

  @override
  void didUpdateWidget(AppVoiceStrip old) {
    super.didUpdateWidget(old);
    if (old.levels != widget.levels) _listen();
  }

  @override
  void dispose() {
    _tick?.cancel();
    _listening?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final on = _since.elapsedMilliseconds ~/ 500 % 2 == 0;
    return SizedBox(
      height: t.sizes.tool,
      child: Row(
        children: [
          const SizedBox(width: 12),
          SizedBox.square(
            dimension: 12,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: t.colors.danger.withValues(alpha: on ? 1 : 0.3),
              ),
            ),
          ),
          const SizedBox(width: 8),
          AppLine(clockText(_since.elapsed), style: t.text.body),
          const SizedBox(width: 12),
          Expanded(
            child: switch (widget.hint) {
              final hint? => AppLine(
                hint,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.text.muted,
              ),
              null => CustomPaint(
                size: const Size(double.infinity, _waveHeight),
                painter: _WavePainter.live(_levels, t.colors.accent),
              ),
            },
          ),
          const SizedBox(width: 12),
        ],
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
