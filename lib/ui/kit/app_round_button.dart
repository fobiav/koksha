import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_badge.dart';
import 'app_icon.dart';

/// Colour of a round button.
enum AppRoundTone { normal, active, success, danger }

/// A round icon button with a tooltip: call controls, "Accept" and "Decline".
class AppRoundButton extends StatelessWidget {
  const AppRoundButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.tone = AppRoundTone.normal,
    this.size = 52,
    this.moreTooltip,
    this.onMore,
    this.autofocus = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final AppRoundTone tone;
  final double size;

  /// A small gear in the corner (and the right mouse button): settings of what
  /// the button turns on. Gets the place above the button where to open the
  /// menu.
  final String? moreTooltip;
  final void Function(Offset above)? onMore;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens.colors;
    final (bg, fg) = switch (tone) {
      AppRoundTone.normal => (c.surfaceRaised, c.textStrong),
      AppRoundTone.active => (const Color(0xFFFFFFFF), const Color(0xFF000000)),
      AppRoundTone.success => (c.success, c.onAccent),
      AppRoundTone.danger => (c.danger, c.onAccent),
    };
    final button = Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: _Pressable(
          builder: (onHighlight) => Material(
            color: bg,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              autofocus: autofocus,
              highlightColor: fg.withValues(alpha: 0.2),
              onHighlightChanged: onHighlight,
              onTap: onPressed,
              child: SizedBox(
                width: size,
                height: size,
                child: Icon(icon, size: size * 0.45, color: fg),
              ),
            ),
          ),
        ),
      ),
    );
    final more = onMore;
    if (more == null) return button;
    void open() {
      final box = context.findRenderObject()! as RenderBox;
      more(box.localToGlobal(Offset.zero));
    }

    return GestureDetector(
      onSecondaryTap: open,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          button,
          Positioned(
            right: -4,
            bottom: -4,
            child: Tooltip(
              message: moreTooltip ?? '',
              child: Material(
                color: c.surfaceRaised,
                shape: CircleBorder(side: BorderSide(color: c.borderStrong)),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: open,
                  child: SizedBox.square(dimension: 22, child: Icon(AppIcons.settings, size: 13, color: c.textStrong)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Held down, the button is slightly smaller: it acts when released.
class _Pressable extends StatefulWidget {
  const _Pressable({required this.builder});

  final Widget Function(ValueChanged<bool> onHighlight) builder;

  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable> {
  bool _down = false;

  @override
  Widget build(BuildContext context) => AnimatedScale(
    scale: _down ? 0.92 : 1,
    duration: const Duration(milliseconds: 80),
    child: widget.builder((on) => setState(() => _down = on)),
  );
}

/// A round button over the timeline ("to the latest message") with the unread
/// count.
class AppFloatingButton extends StatelessWidget {
  const AppFloatingButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.count = 0,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final int count;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens.colors;
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        Tooltip(
          message: tooltip,
          child: Material(
            color: c.surfaceRaised,
            elevation: 4,
            shape: CircleBorder(side: BorderSide(color: c.border)),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onPressed,
              child: SizedBox(width: 40, height: 40, child: Icon(icon, size: 20, color: c.textStrong)),
            ),
          ),
        ),
        if (count > 0)
          Positioned(
            top: -8,
            child: IgnorePointer(child: AppBadge(count: count)),
          ),
      ],
    );
  }
}
