import 'dart:math';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_audio_player.dart';
import 'app_icon.dart';
import 'app_icon_button.dart';
import 'app_slider.dart';
import 'app_spinner.dart';
import 'middle.dart';

/// Video with buttons: play, position, volume, full screen. Whoever shows it
/// provides frames and time.
class AppVideoPlayer extends StatefulWidget {
  const AppVideoPlayer({
    super.key,
    required this.frame,
    required this.playing,
    required this.position,
    required this.duration,
    required this.volume,
    required this.onToggle,
    required this.onSeek,
    required this.onVolume,
    required this.playTooltip,
    required this.pauseTooltip,
    required this.volumeTooltip,
    this.onExpand,
    this.expandTooltip = '',
    this.busy = false,
    this.started = true,
  });

  /// The current frame; `null` if none yet.
  final ui.Image? frame;
  final bool playing;
  final Duration position;
  final Duration duration;

  /// 0…1.
  final double volume;
  final VoidCallback onToggle;
  final ValueChanged<Duration> onSeek;
  final ValueChanged<double> onVolume;
  final String playTooltip;
  final String pauseTooltip;
  final String volumeTooltip;
  final VoidCallback? onExpand;
  final String expandTooltip;
  final bool busy;

  /// Has been started; until then only a frame, a large button and the length.
  final bool started;

  @override
  State<AppVideoPlayer> createState() => _AppVideoPlayerState();
}

class _AppVideoPlayerState extends State<AppVideoPlayer> {
  bool _hover = false;
  double _before = 1;

  /// The mouse is over the sound button or the slider above it.
  bool _volumeHover = false;

  /// The volume is being dragged: the mouse may leave the video.
  bool _held = false;

  /// Below this width the volume slider stands above its button.
  static const _wide = 380.0;

  /// Above and below the buttons.
  static const _above = 12.0, _below = 2.0;

  Widget _volume() => Listener(
    onPointerDown: (_) => setState(() => _held = true),
    onPointerUp: (_) => setState(() => _held = false),
    onPointerCancel: (_) => setState(() => _held = false),
    child: AppSlider(value: widget.volume, onChanged: widget.onVolume),
  );

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final w = widget;
    final button = t.sizes.row;
    // Right on the button: the mouse must not fall between them.
    final volumeBottom = button + _below;
    final white = t.text.caption.copyWith(color: Colors.white);
    final total = w.duration.inMilliseconds.toDouble();
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: w.onToggle,
        child: LayoutBuilder(
          builder: (context, video) => Stack(
            fit: StackFit.expand,
            children: [
              const ColoredBox(color: Colors.black),
              if (w.frame != null) RawImage(image: w.frame, fit: BoxFit.contain, filterQuality: FilterQuality.low),
              if (w.busy)
                const Center(child: AppSpinner())
              else if (!w.playing)
                Center(
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.55), shape: BoxShape.circle),
                    child: const Icon(AppIcons.play, color: Colors.white, size: 24),
                  ),
                ),
              if (!w.started && total > 0)
                Positioned(
                  left: 8,
                  bottom: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(t.radii.s),
                    ),
                    child: AppLine(clockText(w.duration), style: white),
                  ),
                ),
              if (w.started && (_hover || _held || !w.playing)) ...[
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  // Clicks on the bar do not stop the video.
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {},
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(4, _above, 4, _below),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.black.withValues(alpha: 0), Colors.black.withValues(alpha: 0.7)],
                        ),
                      ),
                      child: IconTheme.merge(
                        data: const IconThemeData(color: Colors.white),
                        child: Row(
                          spacing: 8,
                          children: [
                            AppIconButton(
                              icon: w.playing ? AppIcons.pause : AppIcons.play,
                              tooltip: w.playing ? w.pauseTooltip : w.playTooltip,
                              onPressed: w.onToggle,
                            ),
                            Expanded(
                              child: AppSlider(
                                value: w.position.inMilliseconds.toDouble().clamp(0, total <= 0 ? 1 : total),
                                max: total <= 0 ? 1 : total,
                                onChanged: (v) => w.onSeek(Duration(milliseconds: v.round())),
                              ),
                            ),
                            AppLine('${clockText(w.position)} / ${clockText(w.duration)}', style: white),
                            MouseRegion(
                              onEnter: (_) => setState(() => _volumeHover = true),
                              onExit: (_) => setState(() => _volumeHover = false),
                              child: AppIconButton(
                                icon: w.volume > 0 ? AppIcons.volume : AppIcons.volumeOff,
                                tooltip: w.volumeTooltip,
                                onPressed: () {
                                  if (w.volume > 0) _before = w.volume;
                                  w.onVolume(w.volume > 0 ? 0 : _before);
                                },
                              ),
                            ),
                            if (video.maxWidth > _wide) SizedBox(width: 80, child: _volume()),
                            if (w.onExpand != null)
                              AppIconButton(icon: AppIcons.expand, tooltip: w.expandTooltip, onPressed: w.onExpand),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (video.maxWidth <= _wide && (_volumeHover || _held))
                  Positioned(
                    right: 4 + (w.onExpand == null ? 0 : button + 8),
                    bottom: volumeBottom,
                    width: button,
                    height: max(40, min(110, video.maxHeight - volumeBottom - 4)),
                    child: MouseRegion(
                      onEnter: (_) => setState(() => _volumeHover = true),
                      onExit: (_) => setState(() => _volumeHover = false),
                      // A click past the slider does not stop the video.
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {},
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.7),
                            borderRadius: BorderRadius.circular(t.radii.s),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: RotatedBox(quarterTurns: 3, child: _volume()),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
