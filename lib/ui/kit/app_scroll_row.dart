import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// Things in a row that may not fit: it is scrolled by the wheel, by dragging with the mouse or a
/// finger, and the edge behind which there is more fades. The chosen one, [current], is brought into
/// sight.
class AppScrollRow extends StatefulWidget {
  const AppScrollRow({super.key, required this.children, this.gap, this.padding = EdgeInsets.zero, this.current});

  final List<Widget> children;

  /// Between the neighbours, as a rule a small one.
  final double? gap;
  final EdgeInsets padding;

  /// The number of the chosen one among [children].
  final int? current;

  @override
  State<AppScrollRow> createState() => _AppScrollRowState();
}

class _AppScrollRowState extends State<AppScrollRow> {
  static const _fade = 28.0;

  final _scroll = ScrollController();
  final _chosen = GlobalKey();

  @override
  void initState() {
    super.initState();
    _show(jump: true);
  }

  @override
  void didUpdateWidget(AppScrollRow old) {
    super.didUpdateWidget(old);
    if (old.current != widget.current) _show();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _show({bool jump = false}) => WidgetsBinding.instance.addPostFrameCallback((_) {
    final chosen = _chosen.currentContext;
    if (!mounted || chosen == null) return;
    final box = chosen.findRenderObject()! as RenderBox;
    final view = _scroll.position.context.storageContext.findRenderObject()! as RenderBox;
    final left = box.localToGlobal(Offset.zero, ancestor: view).dx;
    // Together with the faded edge.
    final by = math.min(left - _fade, 0.0) + math.max(left + box.size.width + _fade - view.size.width, 0.0);
    _go(by, jump: jump);
  });

  void _go(double by, {bool jump = false}) {
    final p = _scroll.position;
    final to = (p.pixels + by).clamp(p.minScrollExtent, p.maxScrollExtent);
    if (to == p.pixels) return;
    if (jump) return _scroll.jumpTo(to);
    _scroll.animateTo(to, duration: const Duration(milliseconds: 160), curve: Curves.easeOut);
  }

  void _wheel(PointerSignalEvent e) {
    if (e is! PointerScrollEvent || !_scroll.hasClients) return;
    // A touchpad scrolls across by itself.
    final by = e.scrollDelta.dy;
    final p = _scroll.position;
    if (by == 0 || p.maxScrollExtent == p.minScrollExtent) return;
    GestureBinding.instance.pointerSignalResolver.register(
      e,
      (_) => _scroll.jumpTo((p.pixels + by).clamp(p.minScrollExtent, p.maxScrollExtent)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final gap = widget.gap ?? context.tokens.space.xs;
    return Listener(
      onPointerSignal: _wheel,
      child: NotificationListener<ScrollMetricsNotification>(
        // How much there is has changed: the edges are drawn anew.
        onNotification: (_) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) setState(() {});
          });
          return false;
        },
        child: ListenableBuilder(
          listenable: _scroll,
          builder: (_, child) {
            final p = _scroll.hasClients && _scroll.position.hasContentDimensions ? _scroll.position : null;
            final before = p == null ? 0.0 : (p.extentBefore / _fade).clamp(0.0, 1.0);
            final after = p == null ? 0.0 : (p.extentAfter / _fade).clamp(0.0, 1.0);
            return ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (r) {
                final edge = (_fade / math.max(r.width, 1)).clamp(0.0, 0.5);
                const full = Color(0xFF000000);
                return LinearGradient(
                  colors: [
                    full.withValues(alpha: 1 - before),
                    full,
                    full,
                    full.withValues(alpha: 1 - after),
                  ],
                  stops: [0, edge, 1 - edge, 1],
                ).createShader(r);
              },
              child: child,
            );
          },
          child: ScrollConfiguration(
            // With the mouse too.
            behavior: ScrollConfiguration.of(context)
                .copyWith(scrollbars: false, dragDevices: PointerDeviceKind.values.toSet()),
            child: SingleChildScrollView(
              controller: _scroll,
              scrollDirection: Axis.horizontal,
              padding: widget.padding,
              child: Row(
                spacing: gap,
                children: [
                  for (final (i, child) in widget.children.indexed)
                    i == widget.current ? KeyedSubtree(key: _chosen, child: child) : child,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
