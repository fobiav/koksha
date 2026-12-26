import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import 'app_drag_shield.dart';

/// Hides the controls over a video while the mouse rests or is elsewhere
/// ([AppIdleFade] inside). A finger shows them by a touch. They stay while a menu
/// or a window is open over the page.
class AppIdle extends StatefulWidget {
  const AppIdle({super.key, required this.child, this.enabled = true});

  final Widget child;

  /// `false`: the controls are always seen.
  final bool enabled;

  /// Whether the controls around [context] are seen now (always outside of an
  /// [AppIdle]).
  static bool shownOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<_IdleScope>()?.shown ?? true;

  /// Whether the mouse is inside of the [AppIdle] around [context]; `null` outside of one.
  static bool? insideOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<_IdleScope>()?.inside;

  @override
  State<AppIdle> createState() => _AppIdleState();
}

const _idleAfter = Duration(milliseconds: 2500);

class _AppIdleState extends State<AppIdle> {
  bool _shown = true;

  /// The mouse is anywhere here, on a control too.
  bool _inside = false;

  /// The mouse is on a control: it stays.
  bool _held = false;

  /// A menu opened from the controls takes the mouse: they wait for it.
  bool _covered = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _wake();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final covered = !(ModalRoute.isCurrentOf(context) ?? true);
    if (_covered && !covered) {
      _held = false;
      _shown = true;
      _wake();
    }
    _covered = covered;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _show(bool on) {
    if (_shown != on && mounted) setState(() => _shown = on);
  }

  void _wake([PointerEvent? _]) {
    _show(true);
    _timer?.cancel();
    _timer = Timer(_idleAfter, () {
      // While an edge of the stage is dragged its mouse is elsewhere.
      if (AppDragShield.held) return _wake();
      if (!_held) _show(false);
    });
  }

  void _hold(bool on) {
    _held = on;
    if (!on) _wake();
  }

  @override
  Widget build(BuildContext context) {
    final shown = _shown || _covered || !widget.enabled;
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _wake,
      child: MouseRegion(
        // Not `opaque: false`: such a region lets a press through to everything under it, even from
        // a button. There it is one more gesture to wait for, or the edge of the page, which beeps.
        cursor: shown ? MouseCursor.defer : SystemMouseCursors.none,
        onEnter: (e) {
          setState(() => _inside = true);
          _wake(e);
        },
        onHover: _wake,
        onExit: (e) {
          setState(() => _inside = false);
          // Lifting a finger is not leaving.
          if (e.kind != PointerDeviceKind.mouse || AppDragShield.held) return;
          _held = false;
          _timer?.cancel();
          _show(false);
        },
        child: _IdleScope(shown: shown, inside: _inside, hold: _hold, child: widget.child),
      ),
    );
  }
}

class _IdleScope extends InheritedWidget {
  const _IdleScope({required this.shown, required this.inside, required this.hold, required super.child});

  final bool shown;
  final bool inside;
  final ValueChanged<bool> hold;

  @override
  bool updateShouldNotify(_IdleScope old) => shown != old.shown || inside != old.inside;
}

/// Controls inside an [AppIdle]: fade out and do not catch presses while
/// hidden.
class AppIdleFade extends StatelessWidget {
  const AppIdleFade({super.key, required this.child, this.enabled = true});

  final Widget child;

  /// `false`: always seen.
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<_IdleScope>();
    final shown = !enabled || (scope?.shown ?? true);
    return IgnorePointer(
      ignoring: !shown,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 150),
        opacity: shown ? 1 : 0,
        child: MouseRegion(
          // A press on a control is only about the control, see [AppIdle].
          hitTestBehavior: HitTestBehavior.deferToChild,
          onEnter: (_) => scope?.hold(true),
          onExit: (_) => scope?.hold(false),
          child: child,
        ),
      ),
    );
  }
}
