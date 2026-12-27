import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_emoji_picker.dart';
import 'app_hover.dart';
import 'app_icon.dart';
import 'app_icon_button.dart';
import 'app_scroll_row.dart';
import 'middle.dart';

/// The reaction at the corner of a message under the mouse, as in Telegram: a press sets the first
/// of [emojis]; under the mouse a column of the others grows upwards, or down if there is no room
/// above.
class AppReactionButton extends StatefulWidget {
  const AppReactionButton({
    super.key,
    required this.emojis,
    required this.onPicked,
    required this.moreTooltip,
    required this.onMore,
    this.down = false,
  });

  /// Of the button while it is closed.
  static const small = 28.0;

  /// Of the open column with [count] emojis.
  static Size sizeOf(int count) => Size(
    _AppReactionButtonState._wide,
    (count + 1) * (_AppReactionButtonState._row + _AppReactionButtonState._gap) + _AppReactionButtonState._gap,
  );

  final List<String> emojis;
  final ValueChanged<String> onPicked;
  final String moreTooltip;
  final VoidCallback onMore;

  /// The column opens down.
  final bool down;

  @override
  State<AppReactionButton> createState() => _AppReactionButtonState();
}

class _AppReactionButtonState extends State<AppReactionButton> {
  static const _row = 36.0;
  static const _gap = 4.0;
  static const _wide = _row + 2 * _gap;
  static const _grow = Duration(milliseconds: 160);

  /// The mouse only passes by: the column does not open.
  static const _pause = Duration(milliseconds: 120);

  final _scroll = ScrollController();
  Timer? _soon;
  bool _open = false;

  void _enter() => _soon = Timer(_pause, () => setState(() => _open = true));

  void _leave() {
    _soon?.cancel();
    if (_open) setState(() => _open = false);
  }

  @override
  void dispose() {
    _soon?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final first = widget.emojis.first;
    final column = [
      for (final e in widget.emojis) AppEmojiButton(emoji: e, onTap: () => widget.onPicked(e)),
      AppIconButton(icon: AppIcons.add, tooltip: widget.moreTooltip, onPressed: widget.onMore),
    ];
    return MouseRegion(
      onEnter: (_) => _enter(),
      onExit: (_) => _leave(),
      child: Material(
        color: c.surfaceRaised,
        elevation: t.lift,
        clipBehavior: Clip.antiAlias,
        shape: const StadiumBorder(),
        child: AnimatedSize(
          duration: _grow,
          curve: Curves.easeOutCubic,
          alignment: widget.down ? Alignment.topCenter : Alignment.bottomCenter,
          child: _open
              ? SizedBox(
                  width: _wide,
                  // In a low window not all of them fit; a scrollbar would lie on the emojis.
                  child: AppScrollFade(
                    controller: _scroll,
                    fade: _row / 2,
                    axis: Axis.vertical,
                    reverse: !widget.down,
                    child: ScrollConfiguration(
                      behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
                      child: SingleChildScrollView(
                        controller: _scroll,
                        // The first one stays under the mouse.
                        reverse: !widget.down,
                        padding: const EdgeInsets.symmetric(vertical: _gap),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          spacing: _gap,
                          children: widget.down ? column : column.reversed.toList(),
                        ),
                      ),
                    ),
                  ),
                )
              : AppInk(
                  circle: true,
                  onTap: () => widget.onPicked(first),
                  child: SizedBox.square(
                    dimension: AppReactionButton.small,
                    child: Center(child: AppLine(first, style: t.text.body.copyWith(fontSize: 14, height: 1.2))),
                  ),
                ),
        ),
      ),
    );
  }
}
