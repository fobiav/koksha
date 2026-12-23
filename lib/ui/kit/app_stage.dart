import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../theme/themes.dart';
import '../theme/tokens.dart';

/// The call stage: a dark background in any theme, tiles and a row of round
/// buttons at the bottom. With `onResize` the bottom edge can be dragged.
class AppStage extends StatelessWidget {
  const AppStage({
    super.key,
    required this.child,
    this.header = const [],
    this.side,
    this.buttons = const [],
    this.height,
    this.onResize,
    this.onResizeEnd,
  });

  final Widget child;

  /// Rows above the tiles: state, requests.
  final List<Widget> header;

  /// A column to the left of the tiles (board tools).
  final Widget? side;
  final List<Widget> buttons;

  /// `null`: all available space.
  final double? height;
  final ValueChanged<double>? onResize;
  final VoidCallback? onResizeEnd;

  @override
  Widget build(BuildContext context) => Theme(
    data: buildThemeData(tokensFor(AppThemeId.dark)),
    child: Container(
      color: const Color(0xFF0B0D10),
      height: height,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final h in header) Padding(padding: const EdgeInsets.fromLTRB(12, 8, 12, 0), child: h),
          Expanded(
            child: side == null
                ? child
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        width: 272,
                        child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(12, 8, 0, 8), child: side),
                      ),
                      Expanded(child: child),
                    ],
                  ),
          ),
          if (buttons.isNotEmpty)
            Padding(
              padding: EdgeInsets.all(onResize == null ? 14 : 8),
              child: Wrap(alignment: WrapAlignment.center, spacing: 12, runSpacing: 8, children: buttons),
            ),
          if (onResize case final resize?)
            MouseRegion(
              cursor: SystemMouseCursors.resizeRow,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onVerticalDragUpdate: (d) => resize(d.delta.dy),
                onVerticalDragEnd: (_) => onResizeEnd?.call(),
                child: const SizedBox(height: 6),
              ),
            ),
        ],
      ),
    ),
  );
}

/// 16:9 tiles of one size, the largest that fit.
class AppStageGrid extends StatelessWidget {
  const AppStageGrid({super.key, required this.children});

  final List<Widget> children;

  static const _gap = 8.0;
  static const _maxWidth = 480.0;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(12),
    child: LayoutBuilder(
      builder: (context, box) {
        final n = max(children.length, 1);
        var width = 0.0;
        for (var cols = 1; cols <= n; cols++) {
          final rows = (n / cols).ceil();
          final w = (box.maxWidth - _gap * (cols - 1)) / cols;
          final h = (box.maxHeight - _gap * (rows - 1)) / rows;
          width = max(width, min(w, h * 16 / 9));
        }
        width = width.clamp(0, _maxWidth).floorToDouble();
        return Center(
          child: Wrap(
            spacing: _gap,
            runSpacing: _gap,
            alignment: WrapAlignment.center,
            children: [for (final c in children) SizedBox(width: width, height: width * 9 / 16, child: c)],
          ),
        );
      },
    ),
  );
}

/// One large tile and a strip of the rest under it.
class AppStageFocus extends StatelessWidget {
  const AppStageFocus({super.key, required this.main, this.strip = const []});

  final Widget main;
  final List<Widget> strip;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(8),
    child: Column(
      spacing: 8,
      children: [
        Expanded(child: SizedBox.expand(child: main)),
        if (strip.isNotEmpty)
          SizedBox(
            height: 92,
            child: Center(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(spacing: 8, children: [for (final s in strip) SizedBox(width: 150, height: 92, child: s)]),
              ),
            ),
          ),
      ],
    ),
  );
}

/// A message in the middle of the stage: title, explanation and an action
/// ("Join").
class AppStageMessage extends StatelessWidget {
  const AppStageMessage({super.key, this.title, required this.text, this.top, this.action});

  final String? title;
  final String text;
  final Widget? top;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens.text;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            if (title case final x?) Text(x, style: t.display.copyWith(color: const Color(0xFFFFFFFF))),
            ?top,
            Text(
              text,
              style: t.body.copyWith(color: const Color(0xFFB4BCC6)),
              textAlign: TextAlign.center,
            ),
            ?action,
          ],
        ),
      ),
    );
  }
}
