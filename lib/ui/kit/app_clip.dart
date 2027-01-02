import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_audio_player.dart' show clockText;
import 'app_growing.dart';
import 'app_hover.dart';
import 'app_icon.dart';
import 'app_icon_button.dart';
import 'app_slider.dart';
import 'app_spinner.dart';
import 'app_text.dart';
import 'middle.dart';

/// What lies over the preview of a clip.
enum AppClipCover { play, busy, corner }

/// A button under the picture of a clip.
typedef AppClipButton = ({IconData icon, String tooltip, VoidCallback onPressed, bool active});

/// What can be done with a clip that is open.
class AppClipControls {
  const AppClipControls({
    required this.playing,
    required this.position,
    required this.duration,
    required this.volume,
    required this.playTooltip,
    required this.pauseTooltip,
    required this.volumeTooltip,
    required this.onToggle,
    required this.onSeek,
    required this.onVolume,
    this.buttons = const [],
  });

  final bool playing;
  final Duration position;

  /// Zero: not known yet, it cannot be wound.
  final Duration duration;

  /// 0…1.
  final double volume;
  final String playTooltip;
  final String pauseTooltip;
  final String volumeTooltip;
  final VoidCallback onToggle;
  final ValueChanged<Duration> onSeek;
  final ValueChanged<double> onVolume;

  /// At the right.
  final List<AppClipButton> buttons;
}

/// The bar under the picture: nothing can lie over the picture itself, it is a
/// window of the system.
class AppClipBar extends StatefulWidget {
  const AppClipBar(this.controls, {super.key, this.brief = false});

  final AppClipControls controls;

  /// In the corner: without the time and the volume.
  final bool brief;

  @override
  State<AppClipBar> createState() => _AppClipBarState();
}

class _AppClipBarState extends State<AppClipBar> {
  /// The sound comes back as loud as it was.
  double _before = 1;

  /// Narrower there is no slider of the volume, and then no time.
  static const _wide = 360.0, _narrow = 280.0;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = widget.controls;
    final total = c.duration.inMilliseconds.toDouble();
    return LayoutBuilder(
      builder: (context, box) => Container(
        height: t.sizes.row + 2 * t.space.xs,
        padding: EdgeInsets.symmetric(horizontal: t.space.xs),
        child: Row(
          spacing: t.space.xs,
          children: [
            AppIconButton(
              icon: c.playing ? AppIcons.pause : AppIcons.play,
              tooltip: c.playing ? c.pauseTooltip : c.playTooltip,
              onPressed: c.onToggle,
            ),
            Expanded(
              child: AppSlider(
                value: c.position.inMilliseconds.toDouble().clamp(0, total <= 0 ? 1 : total),
                max: total <= 0 ? 1 : total,
                onChanged: total <= 0 ? null : (v) => c.onSeek(Duration(milliseconds: v.round())),
              ),
            ),
            if (!widget.brief && box.maxWidth >= _narrow)
              AppLine('${clockText(c.position)} / ${clockText(c.duration)}', style: t.text.caption),
            if (!widget.brief)
              AppIconButton(
                icon: c.volume > 0 ? AppIcons.volume : AppIcons.volumeOff,
                tooltip: c.volumeTooltip,
                onPressed: () {
                  if (c.volume > 0) _before = c.volume;
                  c.onVolume(c.volume > 0 ? 0 : _before);
                },
              ),
            if (!widget.brief && box.maxWidth >= _wide)
              SizedBox(
                width: 56,
                child: AppSlider(value: c.volume, onChanged: c.onVolume),
              ),
            for (final b in c.buttons)
              AppIconButton(icon: b.icon, tooltip: b.tooltip, active: b.active, onPressed: b.onPressed),
          ],
        ),
      ),
    );
  }
}

/// A clip in a message: what it is called, below the preview or the clip itself in the same place,
/// and the buttons under it while it is open.
class AppClipCard extends StatelessWidget {
  const AppClipCard({
    super.key,
    required this.preview,
    required this.title,
    required this.author,
    required this.pressTooltip,
    required this.onPress,
    required this.openTooltip,
    required this.onOpen,
    this.grown = false,
    this.cover = AppClipCover.play,
    this.cornerLabel = '',
    this.picture,
    this.controls,
    this.closeTooltip = '',
    this.onClose,
    this.onHover,
  });

  static const width = 400.0;

  /// Of one that plays.
  static const large = 800.0;

  /// What is above and below the picture in the window.
  static const _around = 300.0;

  /// It plays here: larger, to watch it in comfort.
  final bool grown;

  final ImageProvider preview;
  final String title;
  final String author;

  /// `null`: nothing, [picture] is there.
  final AppClipCover? cover;
  final String cornerLabel;

  /// The clip itself, over the preview.
  final Widget? picture;
  final AppClipControls? controls;
  final String pressTooltip;
  final VoidCallback onPress;
  final String openTooltip;
  final VoidCallback onOpen;
  final String closeTooltip;
  final VoidCallback? onClose;

  /// The mouse came.
  final VoidCallback? onHover;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    const white = Colors.white;
    final over = switch (cover) {
      null => null,
      AppClipCover.play => Center(
        child: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.55), shape: BoxShape.circle),
          child: Icon(AppIcons.play, color: white, size: t.sizes.iconM),
        ),
      ),
      AppClipCover.busy => ColoredBox(
        color: Colors.black.withValues(alpha: 0.45),
        child: const Center(child: AppSpinner(size: 40)),
      ),
      AppClipCover.corner => ColoredBox(
        color: Colors.black.withValues(alpha: 0.7),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: t.space.s,
          children: [
            Icon(AppIcons.miniWindow, color: white, size: t.sizes.iconM),
            Flexible(
              child: AppLine(cornerLabel, style: t.text.label.copyWith(color: white)),
            ),
          ],
        ),
      ),
    };
    // As wide as the chat allows, and its controls stay in the window.
    final most = ((MediaQuery.sizeOf(context).height - _around) * 16 / 9).clamp(width, large);
    return AppOpening(
      open: grown,
      reveal: true,
      builder: (_, open) => ConstrainedBox(
        constraints: BoxConstraints(maxWidth: lerpDouble(width, most, open)!),
        child: MouseRegion(
          onEnter: onHover == null ? null : (_) => onHover!(),
          child: DecoratedBox(
            decoration: BoxDecoration(color: t.colors.surfaceRaised, borderRadius: BorderRadius.circular(t.radii.l)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(t.space.m, t.space.s, t.space.xs, t.space.s),
                  child: Row(
                    spacing: t.space.xs,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppText(title, style: AppTextStyle.bodyStrong, maxLines: 1),
                            AppText.caption(author, maxLines: 1),
                          ],
                        ),
                      ),
                      AppIconButton(icon: AppIcons.openExternal, tooltip: openTooltip, onPressed: onOpen),
                      if (onClose != null)
                        AppIconButton(icon: AppIcons.close, tooltip: closeTooltip, onPressed: onClose),
                    ],
                  ),
                ),
                AspectRatio(
                  aspectRatio: 16 / 9,
                  child: ClipRRect(
                    // The clip is a window of the system and has straight corners.
                    borderRadius: controls != null || (picture != null && cover == null)
                        ? BorderRadius.zero
                        : BorderRadius.vertical(bottom: Radius.circular(t.radii.l)),
                    child: AppInk(
                      tooltip: pressTooltip,
                      onTap: onPress,
                      light: false,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image(
                            image: preview,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const ColoredBox(color: Colors.black),
                          ),
                          ?picture,
                          if (over != null) IgnorePointer(child: over),
                        ],
                      ),
                    ),
                  ),
                ),
                if (controls case final c?) AppClipBar(c),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A clip that goes on in the corner while its chat is not seen.
class AppClipCorner extends StatelessWidget {
  const AppClipCorner({super.key, required this.picture, required this.controls});

  static const width = 320.0;

  final Widget picture;
  final AppClipControls controls;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: width),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: t.colors.surfaceRaised,
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(t.radii.m)),
          boxShadow: t.shadow,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  const ColoredBox(color: Colors.black),
                  picture,
                ],
              ),
            ),
            AppClipBar(controls, brief: true),
          ],
        ),
      ),
    );
  }
}
