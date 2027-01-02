import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_back.dart';
import 'app_card.dart';

/// A panel popping up above an element ([child]) or below it at its right edge:
/// emoji and stickers above the message field. A press outside or Esc calls
/// [onClose].
class AppPopup extends StatefulWidget {
  const AppPopup({
    super.key,
    required this.open,
    required this.popup,
    required this.onClose,
    required this.child,
    this.width = 380,
    this.height = 400,
    this.below = false,
    this.side = 1,
    this.tight = false,
  });

  final bool open;
  final WidgetBuilder popup;
  final VoidCallback onClose;
  final Widget child;
  final double width;

  /// `null`: as tall as what is in it.
  final double? height;

  /// Open downwards (for a panel at the top of the screen) instead of upwards.
  final bool below;

  /// Level with the left edge of [child] (-1), its middle (0) or the right edge (1).
  final double side;

  /// For a list of rows: they have their own space around.
  final bool tight;

  @override
  State<AppPopup> createState() => _AppPopupState();
}

class _AppPopupState extends State<AppPopup> {
  final _link = LayerLink();
  final _portal = OverlayPortalController();

  void _sync() {
    if (!mounted || widget.open == _portal.isShowing) return;
    widget.open ? _portal.show() : _portal.hide();
  }

  @override
  void initState() {
    super.initState();
    if (widget.open) WidgetsBinding.instance.addPostFrameCallback((_) => _sync());
  }

  @override
  void didUpdateWidget(AppPopup old) {
    super.didUpdateWidget(old);
    if (widget.open != old.open) WidgetsBinding.instance.addPostFrameCallback((_) => _sync());
  }

  @override
  Widget build(BuildContext context) => TapRegion(
    groupId: this,
    child: AppBack(
      onBack: widget.onClose,
      enabled: widget.open,
      child: CompositedTransformTarget(
        link: _link,
        child: OverlayPortal(
          controller: _portal,
          overlayChildBuilder: (ctx) {
            final t = context.tokens;
            final size = MediaQuery.sizeOf(ctx);
            return Align(
              alignment: Alignment.topLeft,
              child: CompositedTransformFollower(
                link: _link,
                targetAnchor: Alignment(widget.side, widget.below ? 1 : -1),
                followerAnchor: Alignment(widget.side, widget.below ? -1 : 1),
                offset: Offset(0, widget.below ? t.space.xs : -t.space.xs),
                child: TapRegion(
                  groupId: this,
                  // A press in a menu opened from here is not outside.
                  onTapOutside: (_) {
                    if (ModalRoute.isCurrentOf(context) ?? true) widget.onClose();
                  },
                  child: Material(
                    color: t.colors.surface,
                    elevation: t.lift,
                    borderRadius: BorderRadius.circular(t.radii.l),
                    child: Container(
                      width: widget.width.clamp(0, size.width - 24),
                      height: widget.height?.clamp(0, size.height - 140),
                      constraints: BoxConstraints(maxHeight: max(0, size.height - 140)),
                      child: AppLayer(
                        color: t.colors.surface,
                        child: Padding(
                          padding: EdgeInsets.all(widget.tight ? t.space.xs : t.space.m),
                          child: widget.popup(ctx),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
          child: widget.child,
        ),
      ),
    ),
  );
}
