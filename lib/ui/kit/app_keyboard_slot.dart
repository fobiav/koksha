import 'package:material_ui/material_ui.dart';

/// On a phone: a panel in the place of the keyboard, of the same height, so
/// that the message field does not jump when one replaces the other.
class AppKeyboardSlot extends StatefulWidget {
  const AppKeyboardSlot({super.key, required this.open, required this.builder});

  final bool open;
  final WidgetBuilder builder;

  @override
  State<AppKeyboardSlot> createState() => _AppKeyboardSlotState();
}

class _AppKeyboardSlotState extends State<AppKeyboardSlot> with WidgetsBindingObserver {
  /// Height of the keyboard last seen, the same for every chat.
  static double _known = 290;

  /// The part of the screen the keyboard takes now.
  double _keyboard = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _measure();
  }

  @override
  void didChangeMetrics() {
    if (mounted) setState(_measure);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _measure() {
    final view = View.of(context);
    final bar = view.viewPadding.bottom;
    _keyboard = ((view.viewInsets.bottom - bar) / view.devicePixelRatio).clamp(0, double.infinity);
    // Lower ones are a keyboard on its way or a strip above a real one.
    if (_keyboard > 200 && (!widget.open || _keyboard > _known)) _known = _keyboard;
  }

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: Duration(milliseconds: widget.open ? 0 : 180),
    height: widget.open ? (_known - _keyboard).clamp(0, _known) : 0,
    child: widget.open
        ? ClipRect(
            child: OverflowBox(
              alignment: Alignment.topCenter,
              minHeight: _known,
              maxHeight: _known,
              child: widget.builder(context),
            ),
          )
        : null,
  );
}
