import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// A small panel above the selected text of the field [child] (bold, italic…).
/// The field is found by its focus.
class AppSelectionBar extends StatefulWidget {
  const AppSelectionBar({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.bar,
    required this.child,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final Widget bar;
  final Widget child;

  @override
  State<AppSelectionBar> createState() => _AppSelectionBarState();
}

class _AppSelectionBarState extends State<AppSelectionBar> {
  final _portal = OverlayPortalController();

  /// Top of the selection, a window point.
  Offset _at = Offset.zero;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_changed);
    widget.focusNode.addListener(_changed);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_changed);
    widget.focusNode.removeListener(_changed);
    super.dispose();
  }

  // The place of the selection is known only after layout.
  void _changed() => WidgetsBinding.instance.addPostFrameCallback((_) => _sync());

  void _sync() {
    if (!mounted) return;
    final sel = widget.controller.selection;
    final edit = widget.focusNode.context?.findAncestorStateOfType<EditableTextState>()?.renderEditable;
    if (!sel.isValid || sel.isCollapsed || !widget.focusNode.hasFocus || edit == null || !edit.hasSize) {
      if (_portal.isShowing) _portal.hide();
      return;
    }
    setState(() => _at = _top(edit, sel));
    if (!_portal.isShowing) _portal.show();
  }

  static Offset _top(RenderEditable edit, TextSelection sel) {
    final points = edit.getEndpointsForSelection(sel);
    final first = points.first.point;
    final last = points.last.point;
    final y = math.max(0.0, first.dy - edit.preferredLineHeight);
    // One line: in the middle; several: above the beginning.
    final x = points.length > 1 && last.dy == first.dy ? (first.dx + last.dx) / 2 : first.dx;
    return edit.localToGlobal(Offset(x, y));
  }

  @override
  Widget build(BuildContext context) => OverlayPortal(
    controller: _portal,
    overlayChildBuilder: (ctx) {
      final t = context.tokens;
      final overlay = Overlay.of(context).context.findRenderObject()! as RenderBox;
      return CustomSingleChildLayout(
        delegate: _Above(overlay.globalToLocal(_at)),
        child: TextFieldTapRegion(
          child: Material(
            color: t.colors.background,
            elevation: 8,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(t.radii.m),
              side: BorderSide(color: t.colors.border),
            ),
            child: Padding(padding: const EdgeInsets.all(4), child: widget.bar),
          ),
        ),
      );
    },
    child: widget.child,
  );
}

class _Above extends SingleChildLayoutDelegate {
  const _Above(this.at);

  final Offset at;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) => constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size child) => Offset(
    (at.dx - child.width / 2).clamp(8, math.max(8, size.width - child.width - 8)),
    math.max(4, at.dy - child.height - 6),
  );

  @override
  bool shouldRelayout(_Above old) => at != old.at;
}
