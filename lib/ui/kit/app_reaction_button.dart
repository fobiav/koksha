import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_emoji_picker.dart';
import 'app_hover.dart';
import 'app_icon.dart';
import 'app_icon_button.dart';
import 'middle.dart';

/// The reaction at the corner of a message under the mouse, as in Telegram: a press sets the first
/// of [emojis]; under the mouse a column of the others grows upwards.
class AppReactionButton extends StatefulWidget {
  const AppReactionButton({
    super.key,
    required this.emojis,
    required this.onPicked,
    required this.moreTooltip,
    required this.onMore,
  });

  final List<String> emojis;
  final ValueChanged<String> onPicked;
  final String moreTooltip;
  final VoidCallback onMore;

  @override
  State<AppReactionButton> createState() => _AppReactionButtonState();
}

class _AppReactionButtonState extends State<AppReactionButton> {
  static const _small = 28.0;
  static const _wide = 40.0;
  static const _grow = Duration(milliseconds: 160);

  /// The mouse only passes by: the column does not open.
  static const _pause = Duration(milliseconds: 120);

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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final first = widget.emojis.first;
    return MouseRegion(
      onEnter: (_) => _enter(),
      onExit: (_) => _leave(),
      child: Material(
        color: c.surfaceRaised,
        elevation: 3,
        clipBehavior: Clip.antiAlias,
        shape: StadiumBorder(side: BorderSide(color: c.border)),
        child: AnimatedSize(
          duration: _grow,
          curve: Curves.easeOutCubic,
          alignment: Alignment.bottomCenter,
          child: _open
              ? SizedBox(
                  width: _wide,
                  child: SingleChildScrollView(
                    // The first one stays under the mouse.
                    reverse: true,
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AppIconButton(icon: AppIcons.add, tooltip: widget.moreTooltip, onPressed: widget.onMore),
                        for (final e in widget.emojis.reversed)
                          AppEmojiButton(emoji: e, onTap: () => widget.onPicked(e)),
                      ],
                    ),
                  ),
                )
              : AppInk(
                  circle: true,
                  onTap: () => widget.onPicked(first),
                  child: SizedBox.square(
                    dimension: _small,
                    child: Center(child: AppLine(first, style: t.text.body.copyWith(fontSize: 14, height: 1.2))),
                  ),
                ),
        ),
      ),
    );
  }
}
