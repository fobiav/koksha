import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_icon.dart';
import 'app_icon_button.dart';
import 'middle.dart';

/// "3:07".
String clockText(Duration d) {
  final m = d.inMinutes;
  final s = d.inSeconds % 60;
  return '$m:${s.toString().padLeft(2, '0')}';
}

/// Sound player: a button, a progress bar and time. The caller plays the sound:
/// the component only shows the state and reports actions.
class AppAudioPlayer extends StatelessWidget {
  const AppAudioPlayer({
    super.key,
    required this.title,
    required this.playing,
    required this.position,
    required this.duration,
    required this.onToggle,
    required this.onSeek,
    required this.playTooltip,
    required this.pauseTooltip,
    this.busy = false,
  });

  final String title;
  final bool playing;
  final Duration position;
  final Duration? duration;
  final VoidCallback onToggle;
  final ValueChanged<Duration> onSeek;
  final String playTooltip;
  final String pauseTooltip;

  /// The file is still loading.
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final total = duration ?? Duration.zero;
    final max = total.inMilliseconds.toDouble();
    final value = max <= 0 ? 0.0 : position.inMilliseconds.clamp(0, total.inMilliseconds).toDouble();
    return SizedBox(
      width: 300,
      child: Row(
        children: [
          busy
              ? SizedBox(
                  width: 36,
                  height: 36,
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: CircularProgressIndicator(strokeWidth: 2, color: t.colors.accent),
                  ),
                )
              : AppIconButton(
                  icon: playing ? AppIcons.pause : AppIcons.play,
                  tooltip: playing ? pauseTooltip : playTooltip,
                  onPressed: onToggle,
                ),
          SizedBox(width: t.space.s),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                AppLine(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: t.text.body),
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 3,
                    thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                    overlayShape: SliderComponentShape.noOverlay,
                    activeTrackColor: t.colors.accent,
                    inactiveTrackColor: t.colors.border,
                    thumbColor: t.colors.accent,
                  ),
                  child: Slider(
                    value: value,
                    max: max <= 0 ? 1 : max,
                    onChanged: max <= 0 ? null : (v) => onSeek(Duration(milliseconds: v.round())),
                  ),
                ),
                AppLine(
                  duration == null ? clockText(position) : '${clockText(position)} / ${clockText(total)}',
                  style: t.text.caption.copyWith(color: t.colors.textMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
