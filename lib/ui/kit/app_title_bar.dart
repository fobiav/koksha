import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_hover.dart';
import 'app_icon.dart';
import 'app_mark.dart';
import 'middle.dart';

/// A mode of the app with a switch by the name, see [AppTitleBar.mode].
class AppTitleMode {
  const AppTitleMode({
    required this.label,
    required this.icon,
    required this.color,
    required this.caps,
    required this.on,
    this.words,
    this.onChanged,
  });

  final String label;

  /// An emoji.
  final String icon;

  /// Of the mark of the app while the mode is [on].
  final Color color;
  final bool caps;
  final bool on;

  /// The switch as two words, off and on, instead of the emoji.
  final (String, String)? words;

  /// `null`: the window shows the mode, but has no switch.
  final ValueChanged<bool>? onChanged;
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
    this.mode,
  });

  static const height = 34.0;

  /// Left to the switch and the empty place after it when the name is long.
  static const _switchRoom = 200.0;

  final String title;

  /// Button captions for screen readers.
  final ({String minimize, String maximize, String close}) labels;
  final bool maximized;
  final VoidCallback onMinimize;
  final VoidCallback onMaximize;
  final VoidCallback onClose;

  /// The place by which the window is dragged.
  final Widget Function(Widget child) dragArea;

  /// The "maximise" button: Windows shows window layouts at it.
  final Widget Function(Widget child) maximizeArea;

  /// Whether the mouse is over the "maximise" button now. Windows takes that
  /// button for its own and says the mouse has left right after it came.
  final bool Function()? overMaximize;
  final AppTitleMode? mode;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final m = mode;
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
              child: m == null || m.onChanged == null
                  ? dragArea(name)
                  : LayoutBuilder(
                      builder: (context, space) => Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ConstrainedBox(
                            constraints: BoxConstraints(maxWidth: math.max(0, space.maxWidth - _switchRoom)),
                            child: dragArea(name),
                          ),
                          _ModeSwitch(mode: m),
                          Expanded(child: dragArea(const SizedBox.expand())),
                        ],
                      ),
                    ),
            ),
            _CaptionButton(icon: AppIcons.windowMinimize, label: labels.minimize, onPressed: onMinimize),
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

  Widget _name(AppTokens t) {
    final c = t.colors;
    final m = mode;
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
            ? Color.lerp(m!.color, c.text, 0.25)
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
            tween: ColorTween(end: lit ? m.color : c.accent),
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

class _ModeSwitch extends StatelessWidget {
  const _ModeSwitch({required this.mode});

  final AppTitleMode mode;

  static const _time = Duration(milliseconds: 150);

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final on = mode.on;
    return Semantics(
      label: mode.label,
      toggled: on,
      child: Center(
        child: AppInk(
          borderRadius: BorderRadius.circular(t.radii.s),
          onTap: () => mode.onChanged?.call(!on),
          child: switch (mode.words) {
            final words? => _words(t, words),
            null => _switch(t),
          },
        ),
      ),
    );
  }

  Widget _switch(AppTokens t) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    child: Row(
      spacing: 8,
      children: [
        AppLine.emoji(mode.icon, style: const TextStyle(fontSize: 14)),
        AnimatedContainer(
          duration: _time,
          width: 28,
          height: 16,
          padding: const EdgeInsets.all(2),
          alignment: mode.on ? Alignment.centerRight : Alignment.centerLeft,
          decoration: BoxDecoration(
            color: mode.on ? mode.color : t.colors.textFaint.withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(t.radii.pill),
          ),
          child: AspectRatio(
            aspectRatio: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(color: mode.on ? Colors.white : t.colors.textMuted, shape: BoxShape.circle),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _words(AppTokens t, (String, String) words) {
    final c = t.colors;
    Widget word(String text, {required bool chosen, required Color back, required Color front}) => AnimatedContainer(
      duration: _time,
      height: 18,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: back.withValues(alpha: chosen ? 1 : 0),
        borderRadius: BorderRadius.circular(t.radii.inside(t.radii.s, t.space.xxs)),
      ),
      child: AppLine(
        text,
        style: t.text.caption.copyWith(color: chosen ? front : c.textMuted, fontWeight: FontWeight.w600),
      ),
    );
    return Ink(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(color: c.background, borderRadius: BorderRadius.circular(t.radii.s)),
      child: Row(
        children: [
          word(words.$1, chosen: !mode.on, back: c.surfaceRaised, front: c.text),
          word(words.$2, chosen: mode.on, back: mode.color, front: Colors.white),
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
    this.stillOver,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final bool danger;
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
            width: 46,
            color: red ? c.danger : (_hover ? c.hover : null),
            child: Icon(widget.icon, size: 16, color: red ? c.onAccent : c.onTitleBar),
          ),
        ),
      ),
    );
  }
}
