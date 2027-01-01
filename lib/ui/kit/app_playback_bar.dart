import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_audio_player.dart' show clockText;
import 'app_hover.dart';
import 'app_icon.dart';
import 'app_icon_button.dart';
import 'app_popup.dart';
import 'app_slider.dart';
import 'middle.dart';

/// What is playing now and what can be done with it, for [AppTitlePlayer] and
/// [AppPlaybackBar].
class AppPlaybackData {
  const AppPlaybackData({
    required this.title,
    required this.playing,
    required this.opening,
    required this.position,
    required this.duration,
    required this.volume,
    required this.labels,
    required this.onToggle,
    required this.onPrevious,
    required this.onNext,
    required this.onSeek,
    required this.onVolume,
    required this.onOpen,
    required this.onClose,
    this.kind = '',
    this.speed,
    this.onSpeed,
  });

  final String title;

  /// What it is, beside [title].
  final String kind;
  final bool playing;
  final bool opening;
  final Duration position;

  /// `null`: not known yet, it cannot be wound.
  final Duration? duration;

  /// 0…1.
  final double volume;

  /// "1.5×"; `null`: it is always played as it is.
  final String? speed;
  final AppPlaybackLabels labels;
  final VoidCallback onToggle;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback? onSpeed;
  final ValueChanged<Duration> onSeek;
  final ValueChanged<double> onVolume;

  /// Back to where it was started.
  final VoidCallback onOpen;
  final VoidCallback onClose;

  double get _part {
    final total = duration?.inMilliseconds ?? 0;
    return total == 0 ? 0 : (position.inMilliseconds / total).clamp(0, 1);
  }

  String get _time => duration == null ? clockText(position) : '${clockText(position)} / ${clockText(duration!)}';
}

typedef AppPlaybackLabels = ({
  String play,
  String pause,
  String previous,
  String next,
  String speed,
  String volume,
  String open,
  String close,
});

/// The player in the title bar of a window: small, so that nothing below moves
/// when it comes. What has no room in a narrow window is not there.
class AppTitlePlayer extends StatefulWidget {
  const AppTitlePlayer(this.data, {super.key});

  static const width = 480.0;

  /// There is no use of a narrower one.
  static const least = 200.0;
  static const _button = 24.0;

  final AppPlaybackData data;

  @override
  State<AppTitlePlayer> createState() => _AppTitlePlayerState();
}

class _AppTitlePlayerState extends State<AppTitlePlayer> {
  bool _volume = false;

  Widget _press(String label, VoidCallback? onTap, Widget child, {double width = AppTitlePlayer._button}) => AppInk(
    borderRadius: BorderRadius.circular(context.tokens.radii.s),
    tooltip: label,
    onTap: onTap,
    child: SizedBox(
      width: width,
      height: AppTitlePlayer._button,
      child: Center(child: child),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final d = widget.data;
    Icon icon(IconData i, [Color? color]) => Icon(i, size: 16, color: color ?? c.textMuted);
    return LayoutBuilder(
      builder: (context, box) {
        final roomy = box.maxWidth >= 400;
        return Stack(
          children: [
            Positioned.fill(
              // The title is 33 high without its line, this is 26.
              top: 4,
              bottom: 3,
              child: Material(
                color: c.surfaceRaised,
                borderRadius: BorderRadius.circular(t.radii.m),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  children: [
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: t.space.xs),
                      child: Row(
                        spacing: t.space.xs,
                        children: [
                          if (roomy) _press(d.labels.previous, d.onPrevious, icon(AppIcons.trackPrevious)),
                          _press(
                            d.playing ? d.labels.pause : d.labels.play,
                            d.onToggle,
                            d.opening && d.playing
                                ? SizedBox.square(
                                    dimension: 16,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: c.accent),
                                  )
                                : icon(d.playing ? AppIcons.pause : AppIcons.play, c.accent),
                          ),
                          if (roomy) _press(d.labels.next, d.onNext, icon(AppIcons.trackNext)),
                          Expanded(
                            child: AppInk(
                              borderRadius: BorderRadius.circular(t.radii.s),
                              tooltip: d.labels.open,
                              onTap: d.onOpen,
                              child: SizedBox(
                                height: AppTitlePlayer._button,
                                child: Padding(
                                  padding: EdgeInsets.symmetric(horizontal: t.space.xs),
                                  child: _Words(d, kind: roomy),
                                ),
                              ),
                            ),
                          ),
                          if (d.speed case final speed?)
                            _press(
                              d.labels.speed,
                              d.onSpeed,
                              AppLine(
                                speed,
                                style: t.text.caption.copyWith(color: c.accent, fontWeight: FontWeight.w600),
                              ),
                              width: 36,
                            ),
                          AppPopup(
                            open: _volume,
                            below: true,
                            width: 200,
                            height: 64,
                            onClose: () => setState(() => _volume = false),
                            popup: (_) => AppSlider(value: d.volume, onChanged: d.onVolume),
                            child: _press(
                              d.labels.volume,
                              () => setState(() => _volume = !_volume),
                              icon(d.volume > 0 ? AppIcons.volume : AppIcons.volumeOff),
                            ),
                          ),
                          _press(d.labels.close, d.onClose, icon(AppIcons.close)),
                        ],
                      ),
                    ),
                    Positioned(left: 0, right: 0, bottom: 0, child: _Line(d)),
                  ],
                ),
              ),
            ),
            Positioned(left: 0, right: 0, bottom: 0, child: _Wind(d, height: 8)),
          ],
        );
      },
    );
  }
}

/// The same where there is no title bar of the app: across the screen, under
/// the header.
class AppPlaybackBar extends StatelessWidget {
  const AppPlaybackBar(this.data, {super.key});

  static const height = 48.0;

  final AppPlaybackData data;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final d = data;
    return Container(
      height: height,
      color: t.colors.surfaceRaised,
      child: Stack(
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: t.space.xs),
            child: Row(
              spacing: t.space.xs,
              children: [
                if (d.opening && d.playing)
                  SizedBox.square(
                    dimension: t.sizes.row,
                    child: Center(
                      child: SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: t.colors.accent),
                      ),
                    ),
                  )
                else
                  AppIconButton(
                    icon: d.playing ? AppIcons.pause : AppIcons.play,
                    tooltip: d.playing ? d.labels.pause : d.labels.play,
                    accent: true,
                    onPressed: d.onToggle,
                  ),
                Expanded(
                  child: AppInk(
                    borderRadius: BorderRadius.circular(t.radii.m),
                    tooltip: d.labels.open,
                    onTap: d.onOpen,
                    child: SizedBox(
                      height: t.sizes.row,
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: t.space.s),
                        child: _Words(d, kind: true),
                      ),
                    ),
                  ),
                ),
                if (d.speed case final speed?)
                  AppInk(
                    borderRadius: BorderRadius.circular(t.radii.m),
                    tooltip: d.labels.speed,
                    onTap: d.onSpeed,
                    child: SizedBox(
                      width: 48,
                      height: t.sizes.row,
                      child: Center(
                        child: AppLine(
                          speed,
                          style: t.text.body.copyWith(color: t.colors.accent, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ),
                AppIconButton(icon: AppIcons.close, tooltip: d.labels.close, onPressed: d.onClose),
              ],
            ),
          ),
          Positioned(left: 0, right: 0, bottom: 0, child: _Line(d)),
          Positioned(left: 0, right: 0, bottom: 0, child: _Wind(d, height: 8)),
        ],
      ),
    );
  }
}

/// Whose it is, what it is and the time.
class _Words extends StatelessWidget {
  const _Words(this.data, {required this.kind});

  final AppPlaybackData data;
  final bool kind;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final base = t.touch ? t.text.body : t.text.caption;
    final muted = base.copyWith(color: t.colors.textMuted);
    return Row(
      children: [
        Expanded(
          child: Row(
            children: [
              Flexible(
                child: AppLine(
                  data.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: base.copyWith(color: t.colors.textStrong, fontWeight: FontWeight.w600),
                ),
              ),
              if (kind && data.kind.isNotEmpty) ...[
                SizedBox(width: t.space.s),
                Flexible(
                  child: AppLine(data.kind, maxLines: 1, overflow: TextOverflow.ellipsis, style: muted),
                ),
              ],
            ],
          ),
        ),
        SizedBox(width: t.space.s),
        AppLine(data._time, style: muted.copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
      ],
    );
  }
}

/// How much has been played.
class _Line extends StatelessWidget {
  const _Line(this.data);

  final AppPlaybackData data;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens.colors;
    return LinearProgressIndicator(
      value: data._part,
      minHeight: 2,
      color: c.accent,
      backgroundColor: c.textStrong.withValues(alpha: 0.12),
    );
  }
}

/// Winds by a press or a drag along [_Line], which alone is too thin to hit.
class _Wind extends StatelessWidget {
  const _Wind(this.data, {required this.height});

  final AppPlaybackData data;
  final double height;

  @override
  Widget build(BuildContext context) {
    final total = data.duration;
    if (total == null) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, box) {
        void wind(Offset at) => data.onSeek(total * (at.dx / box.maxWidth).clamp(0.0, 1.0));
        return MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            dragStartBehavior: DragStartBehavior.down,
            onTapDown: (d) => wind(d.localPosition),
            onHorizontalDragUpdate: (d) => wind(d.localPosition),
            child: SizedBox(height: height, width: double.infinity),
          ),
        );
      },
    );
  }
}
