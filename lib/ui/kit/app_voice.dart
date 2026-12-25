import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_icon.dart';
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
/// is and what to do.
class AppVoiceStrip extends StatefulWidget {
  const AppVoiceStrip({super.key, this.hint});

  final String? hint;

  @override
  State<AppVoiceStrip> createState() => _AppVoiceStripState();
}

class _AppVoiceStripState extends State<AppVoiceStrip> {
  final _since = Stopwatch()..start();
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(milliseconds: 250), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = _since.elapsed.inSeconds;
    final on = _since.elapsedMilliseconds ~/ 500 % 2 == 0;
    return SizedBox(
      height: 44,
      child: Row(
        children: [
          const SizedBox(width: 12),
          // scale: a lamp, not an icon
          Icon(Icons.circle, size: 12, color: t.colors.danger.withValues(alpha: on ? 1 : 0.3)),
          const SizedBox(width: 8),
          AppLine('${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}', style: t.text.body),
          Expanded(
            child: AppLine(
              widget.hint ?? '',
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.text.muted,
            ),
          ),
        ],
      ),
    );
  }
}
