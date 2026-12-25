import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_icon.dart';
import 'middle.dart';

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
  });

  static const height = 34.0;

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

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    // The bar stands above the screens and has no Material of its own.
    return Material(
      type: MaterialType.transparency,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: c.surface,
          border: Border(bottom: BorderSide(color: c.border)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: dragArea(
                Padding(
                  padding: const EdgeInsets.only(left: 12),
                  child: Row(
                    children: [
                      Container(
                        width: 18,
                        height: 18,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: c.accent, shape: BoxShape.circle),
                        child: AppLine(
                          title.isEmpty ? '' : title.characters.first.toUpperCase(),
                          style: t.text.caption.copyWith(
                            color: c.onAccent,
                            fontSize: 11,
                            height: 1,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: AppLine(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.text.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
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
            child: Icon(widget.icon, size: 15, color: red ? c.onAccent : c.text),
          ),
        ),
      ),
    );
  }
}
