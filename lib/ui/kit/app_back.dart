import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app_icon.dart';
import 'app_icon_button.dart';

/// Takes the system "Back" of a phone: it closes what was opened last ([AppBack]
/// inside), and with nothing left hides the app. Menus and dialogs close before
/// it by themselves.
class AppBackHost extends StatefulWidget {
  const AppBackHost({super.key, required this.child});

  final Widget child;

  @override
  State<AppBackHost> createState() => _AppBackHostState();
}

class _AppBackHostState extends State<AppBackHost> {
  final _open = <_AppBackState>[];

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (popped, _) {
      if (popped) return;
      if (_open.isEmpty) {
        SystemNavigator.pop();
      } else {
        _open.last.widget.onBack();
      }
    },
    child: _BackScope(open: _open, child: widget.child),
  );
}

class _BackScope extends InheritedWidget {
  const _BackScope({required this.open, required super.child});

  final List<_AppBackState> open;

  @override
  bool updateShouldNotify(_BackScope old) => open != old.open;
}

/// Something open that "Back" closes with [onBack]. Of several ones the last
/// opened goes first.
class AppBack extends StatefulWidget {
  const AppBack({super.key, required this.onBack, this.enabled = true, required this.child});

  final VoidCallback onBack;

  /// `false`: not open now.
  final bool enabled;
  final Widget child;

  @override
  State<AppBack> createState() => _AppBackState();
}

class _AppBackState extends State<AppBack> {
  List<_AppBackState>? _open;

  void _enter() {
    if (widget.enabled) _open?.add(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final open = context.dependOnInheritedWidgetOfExactType<_BackScope>()?.open;
    if (identical(open, _open)) return;
    _open?.remove(this);
    _open = open;
    _enter();
  }

  @override
  void didUpdateWidget(AppBack old) {
    super.didUpdateWidget(old);
    if (old.enabled == widget.enabled) return;
    _open?.remove(this);
    _enter();
  }

  @override
  void dispose() {
    _open?.remove(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// The back arrow of a page; the system "Back" does the same.
class AppBackButton extends StatelessWidget {
  const AppBackButton({super.key, required this.tooltip, required this.onPressed});

  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => AppBack(
    onBack: onPressed,
    child: AppIconButton(icon: AppIcons.back, tooltip: tooltip, onPressed: onPressed),
  );
}
