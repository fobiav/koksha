import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_hover.dart';
import 'app_icon.dart';
import 'app_mark.dart';
import 'app_playback_bar.dart';
import 'app_switch_chip.dart';
import 'app_tooltip.dart';
import 'middle.dart';

/// How the mark and the name of the app look while something changes them.
class AppTitleLook {
  const AppTitleLook({required this.on, this.color, this.caps = false});

  /// Now; while it is off the name keeps the room, so that nothing moves.
  final bool on;
  final Color? color;
  final bool caps;
}

/// One more button of the bar, before those of the window.
class AppTitleAction {
  const AppTitleAction({required this.icon, required this.label, required this.onPressed, this.active = false});

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final bool active;
}

/// Own window title bar in theme colours: icon, title and the "minimise",
/// "maximise", "close" buttons. What they do and how the window is dragged is
/// decided by whoever shows it.
class AppTitleBar extends StatelessWidget {
  const AppTitleBar({
    super.key,
    required this.title,
    required this.labels,
    required this.maximized,
    required this.onMinimize,
    required this.onMaximize,
    required this.onClose,
    required this.dragArea,
    required this.maximizeArea,
    this.overMaximize,
    this.look,
    this.switches = const [],
    this.moreLabel = '',
    this.onMore,
    this.player,
    this.actions = const [],
  });

  static const height = 34.0;

  /// The rest of [switches] is behind "…".
  static const switchesMax = 6;

  /// Left to the name when the window is narrow.
  static const _nameRoom = 120.0;

  /// A switch with the gap after it.
  static const _switchRoom = AppSwitchChip.small + 4;

  final String title;

  /// Button captions for screen readers.
  final ({String minimize, String maximize, String close}) labels;
  final bool maximized;
  final VoidCallback onMinimize;

  /// `null`: the window is never large, there is no such button.
  final VoidCallback? onMaximize;
  final VoidCallback onClose;

  /// The place by which the window is dragged.
  final Widget Function(Widget child) dragArea;

  /// The "maximise" button: Windows shows window layouts at it.
  final Widget Function(Widget child) maximizeArea;

  /// Whether the mouse is over the "maximise" button now. Windows takes that
  /// button for its own and says the mouse has left right after it came.
  final bool Function()? overMaximize;
  final AppTitleLook? look;

  /// By the name of the app.
  final List<AppSwitchChipData> switches;

  /// "…" was pressed at this point: show the [switches] from this one on.
  final void Function(int from, Offset at)? onMore;
  final String moreLabel;

  /// What is playing: in the middle of the window, if there is room.
  final AppPlaybackData? player;

  final List<AppTitleAction> actions;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final name = Align(alignment: AlignmentDirectional.centerStart, widthFactor: 1, child: _name(t));
    // The bar stands above the screens and has no Material of its own.
    return Material(
      type: MaterialType.transparency,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: c.titleBar,
          border: Border(bottom: BorderSide(color: c.border)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // The system moves the window by these and does not give the mouse to what is inside, so the
            // switch is beside them.
            Expanded(
              child: switches.isEmpty && player == null
                  ? dragArea(name)
                  : LayoutBuilder(
                      builder: (context, space) {
                        final left = space.maxWidth - (player == null ? 0 : AppTitlePlayer.least + 2 * t.space.s);
                        final room = math.max(0, left - _nameRoom) ~/ _switchRoom;
                        final all = switches.length <= math.min(switchesMax, room);
                        // One place is taken by "…".
                        final shown = all ? switches.length : (room - 1).clamp(0, switchesMax);
                        final taken = (shown + (all ? 0 : 1)) * _switchRoom;
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ConstrainedBox(
                              constraints: BoxConstraints(maxWidth: math.max(0, left - taken)),
                              child: dragArea(name),
                            ),
                            for (final s in switches.take(shown))
                              Center(
                                child: Padding(
                                  padding: EdgeInsetsDirectional.only(end: t.space.xs),
                                  child: AppSwitchChip(s),
                                ),
                              ),
                            if (!all)
                              Center(
                                child: Builder(
                                  builder: (context) => AppInk(
                                    borderRadius: BorderRadius.circular(t.radii.s),
                                    tooltip: moreLabel,
                                    onTap: () {
                                      final box = context.findRenderObject()! as RenderBox;
                                      onMore?.call(shown, box.localToGlobal(box.size.bottomLeft(Offset.zero)));
                                    },
                                    child: SizedBox.square(
                                      dimension: AppSwitchChip.small,
                                      child: Icon(AppIcons.more, size: 16, color: c.onTitleBar),
                                    ),
                                  ),
                                ),
                              ),
                            Expanded(child: _rest(t, space.maxWidth)),
                          ],
                        );
                      },
                    ),
            ),
            for (final a in actions)
              AppTooltip(
                message: a.label,
                child: _CaptionButton(icon: a.icon, label: a.label, onPressed: a.onPressed, active: a.active),
              ),
            _CaptionButton(icon: AppIcons.windowMinimize, label: labels.minimize, onPressed: onMinimize),
            if (onMaximize case final onMaximize?)
              maximizeArea(
                _CaptionButton(
                  icon: maximized ? AppIcons.windowRestore : AppIcons.windowMaximize,
                  label: labels.maximize,
                  onPressed: onMaximize,
                  stillOver: overMaximize,
                ),
              ),
            _CaptionButton(icon: AppIcons.close, label: labels.close, onPressed: onClose, danger: true),
          ],
        ),
      ),
    );
  }

  int get _buttons => actions.length + (onMaximize == null ? 2 : 3);

  /// Where there is nothing but the player. The bar without the buttons of the window is [bar] wide.
  Widget _rest(AppTokens t, double bar) {
    final drag = dragArea(const SizedBox.expand());
    final data = player;
    if (data == null) return drag;
    return LayoutBuilder(
      builder: (context, box) {
        final width = math.min(AppTitlePlayer.width, box.maxWidth - 2 * t.space.s);
        if (width < AppTitlePlayer.least) return drag;
        // In the middle of the window, unless something already stands there.
        final middle = (bar + _buttons * _CaptionButton.width - width) / 2 - (bar - box.maxWidth);
        final start = middle.clamp(t.space.s, box.maxWidth - t.space.s - width).roundToDouble();
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(width: start, child: drag),
            SizedBox(width: width, child: AppTitlePlayer(data)),
            Expanded(child: dragArea(const SizedBox.expand())),
          ],
        );
      },
    );
  }

  Widget _name(AppTokens t) {
    final c = t.colors;
    final m = look;
    final lit = m != null && m.on;
    AppLine text({required bool lit}) => AppLine(
      lit && m!.caps ? title.toUpperCase() : title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: t.text.caption.copyWith(
        // A coloured bar has a colour for its text.
        color: c.elements.containsKey('onTitleBar')
            ? c.onTitleBar
            : lit
            ? Color.lerp(m!.color ?? c.accent, c.text, 0.25)
            : c.textMuted,
        fontWeight: lit ? FontWeight.w800 : FontWeight.w600,
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          TweenAnimationBuilder(
            tween: ColorTween(end: lit ? m.color ?? c.accent : c.accent),
            duration: const Duration(milliseconds: 200),
            builder: (_, color, _) => AppMark(size: 18, color: color ?? c.accent),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: m == null
                ? text(lit: false)
                // There is always room for both looks, so the switch stays under the mouse.
                : Stack(
                    alignment: AlignmentDirectional.centerStart,
                    children: [
                      for (final on in [true, false])
                        Visibility.maintain(
                          visible: on == lit,
                          child: text(lit: on),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _CaptionButton extends StatefulWidget {
  const _CaptionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.danger = false,
    this.active = false,
    this.stillOver,
  });

  static const width = 46.0;

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final bool danger;
  final bool active;
  final bool Function()? stillOver;

  @override
  State<_CaptionButton> createState() => _CaptionButtonState();
}

class _CaptionButtonState extends State<_CaptionButton> {
  bool _hover = false;
  Timer? _watch;

  void _enter() {
    _watch?.cancel();
    if (!_hover) setState(() => _hover = true);
  }

  void _exit() {
    _watch?.cancel();
    final over = widget.stillOver;
    if (over == null || !over()) return setState(() => _hover = false);
    // The system will not tell when the mouse leaves for real.
    _watch = Timer.periodic(const Duration(milliseconds: 50), (timer) {
      if (over()) return;
      timer.cancel();
      setState(() => _hover = false);
    });
  }

  @override
  void dispose() {
    _watch?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.tokens.colors;
    final red = widget.danger && _hover;
    return Semantics(
      button: true,
      label: widget.label,
      child: MouseRegion(
        onEnter: (_) => _enter(),
        onExit: (_) => _exit(),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onPressed,
          child: Container(
            width: _CaptionButton.width,
            color: red ? c.danger : (_hover ? c.hover : null),
            child: Icon(
              widget.icon,
              size: 16,
              color: red
                  ? c.onAccent
                  : widget.active
                  ? c.accent
                  : c.onTitleBar,
            ),
          ),
        ),
      ),
    );
  }
}
