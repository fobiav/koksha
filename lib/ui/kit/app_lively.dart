import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_hover.dart';

/// A picture to pick: it grows a little under the mouse and gives way under a press.
class AppLively extends StatefulWidget {
  const AppLively({super.key, required this.child, required this.onTap, this.onMenu});

  final Widget child;
  final VoidCallback onTap;
  final ValueChanged<Offset>? onMenu;

  @override
  State<AppLively> createState() => _AppLivelyState();
}

class _AppLivelyState extends State<AppLively> {
  bool _over = false, _pressed = false;

  void _press(bool on) => setState(() => _pressed = on);

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Listener(
      onPointerDown: (e) => e.kind == PointerDeviceKind.trackpad ? null : _press(true),
      onPointerUp: (_) => _press(false),
      onPointerCancel: (_) => _press(false),
      child: AnimatedScale(
        scale: _pressed
            ? 0.94
            : _over
            ? 1.08
            : 1,
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOut,
        child: AppInk(
          borderRadius: BorderRadius.circular(t.radii.l),
          onTap: widget.onTap,
          onMenu: widget.onMenu,
          onHover: (on) => setState(() => _over = on),
          child: Padding(padding: const EdgeInsets.all(4), child: widget.child),
        ),
      ),
    );
  }
}
