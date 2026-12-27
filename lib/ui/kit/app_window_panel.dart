import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_back.dart';
import 'app_frame.dart';

/// A section above the chat (contacts, settings): a window in the centre on a
/// dimmed background; on a narrow screen it takes the whole window. Closed by
/// the cross in the header (drawn by [AppScaffold]), Esc or a press outside.
class AppWindowPanel extends StatelessWidget {
  const AppWindowPanel({super.key, required this.child, required this.onClose, this.width = 860, this.height});

  final Widget child;
  final VoidCallback onClose;
  final double width;

  /// Window height; `null` for the height of the content.
  final double? height;

  /// Close the section `context` is in; `null` if the section is not in a
  /// window.
  static VoidCallback? closerOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_PanelScope>()?.onClose;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return AppBack(
      onBack: onClose,
      child: CallbackShortcuts(
        bindings: {const SingleActivator(LogicalKeyboardKey.escape): onClose},
        child: Focus(
          autofocus: true,
          child: LayoutBuilder(
            builder: (context, box) {
              final full = box.maxWidth < width + 2 * t.space.xl;
              return Stack(
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: GestureDetector(
                      onTap: onClose,
                      child: ColoredBox(color: Colors.black.withValues(alpha: 0.73)),
                    ),
                  ),
                  Padding(
                    padding: full ? EdgeInsets.zero : EdgeInsets.all(t.space.xl),
                    child: ConstrainedBox(
                      constraints: full
                          ? const BoxConstraints.expand()
                          : BoxConstraints(maxWidth: width, maxHeight: height ?? double.infinity),
                      child: AppFrame(
                        place: AppFramePlace.window,
                        shown: !full,
                        borderRadius: BorderRadius.circular(t.radii.l),
                        child: Material(
                          color: t.colors.window,
                          clipBehavior: Clip.antiAlias,
                          elevation: full ? 0 : t.lift,
                          borderRadius: BorderRadius.circular(full ? 0 : t.radii.l),
                          child: _PanelScope(onClose: onClose, child: child),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _PanelScope extends InheritedWidget {
  const _PanelScope({required this.onClose, required super.child});

  final VoidCallback onClose;

  @override
  bool updateShouldNotify(_PanelScope old) => old.onClose != onClose;
}
