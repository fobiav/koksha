import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/core/windows/windows.dart';
import 'package:koksha/features/windows/ui/panel_window.dart';
import 'package:koksha/l10n/l10n.dart';
import 'package:koksha/ui/kit/draw/draw_painter.dart';
import 'package:koksha/ui/kit/draw/draw_smooth.dart';
import 'package:koksha/ui/kit/kit.dart';
import 'package:koksha/ui/theme/themes.dart';
import 'package:material_ui/material_ui.dart';

/// A canvas with a real board, without a call.
class _Local implements DrawActions {
  _Local(this.board);

  final DrawBoard board;
  int _n = 0;

  @override
  String get me => 'me';
  @override
  String newId() => '${_n++}';
  @override
  void draw(DrawStroke s) => board.put(s);
  @override
  void discard(String id) => board.remove(id);
  @override
  void preview(DrawStroke s) => board.put(s);
  @override
  void change(DrawStroke from, DrawStroke to) => board.put(to);
  @override
  void remove(DrawStroke s) => board.remove(s.id);
  @override
  void undo() => board.remove(board.strokes.last.id);
  @override
  void placeImage(List<Offset> corners) {}
  @override
  void cancelImage() {}
  @override
  void pasteImage() {}
}

void main() {
  test('a board without a pattern is one colour', () {
    int points(DrawPattern pattern) {
      final canvas = TestRecordingCanvas();
      paintDrawBackground(canvas, const Size(320, 180), DrawBackground(pattern: pattern));
      return canvas.invocations.length;
    }

    expect(points(DrawPattern.none), 1);
    expect(points(DrawPattern.dots), 2);
  });

  late DrawBoard board;
  late _Local actions;

  Future<void> pump(WidgetTester tester, DrawTool tool) => tester.pumpWidget(
    MaterialApp(
      theme: buildThemeData(tokensFor(AppThemeId.dark)),
      locale: const Locale('en'),
      localizationsDelegates: L10n.localizationsDelegates,
      supportedLocales: L10n.supportedLocales,
      home: Material(
        child: AppDrawSurface(
          board: board,
          actions: actions,
          brush: DrawBrush(tool: tool),
          background: true,
          nameOf: (a) => a,
        ),
      ),
    ),
  );

  setUp(() {
    board = DrawBoard();
    actions = _Local(board);
  });

  testWidgets('pen: one line up to the place of release; Ctrl+Z removes it', (tester) async {
    await pump(tester, DrawTool.pen);
    await tester.dragFrom(const Offset(100, 100), const Offset(300, 200));
    await tester.pump();
    expect(board.strokes.single.done, isTrue);
    expect(board.strokes.single.points.last.dx, closeTo(400 / 800, 0.01));
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyZ);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    expect(board.strokes, isEmpty);
  });

  test('smoothing: mouse jitter disappears, the ends and the shape stay', () {
    // A straight line with one-pixel steps and an arc in the middle.
    final jagged = [for (var x = 0; x <= 400; x += 4) Offset(x.toDouble(), x % 8 == 0 ? 100 : 101)];
    final line = smoothLine(jagged, 1000);
    expect((line.first, line.last), (jagged.first, jagged.last));
    final inner = line.sublist(20, line.length - 20).map((p) => p.dy);
    expect(inner.reduce(max) - inner.reduce(min), lessThan(0.1));
    // Sparse points of a fast line: a curve between them, not segments.
    final arc = [for (var a = 0; a <= 8; a++) Offset(300 + 200 * cos(a * pi / 8), 300 + 200 * sin(a * pi / 8))];
    final smooth = smoothLine(arc, 1000);
    var sharpest = 0.0;
    for (var i = 1; i < smooth.length - 1; i++) {
      final turn = ((smooth[i + 1] - smooth[i]).direction - (smooth[i] - smooth[i - 1]).direction).abs();
      sharpest = max(sharpest, min(turn, 2 * pi - turn));
    }
    expect(sharpest, lessThan(0.08));
  });

  testWidgets('the panel over the screen holds all tools; the chosen one is dropped', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var mouse = false;
    for (final tool in DrawTool.values.where((t) => t != DrawTool.image)) {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildThemeData(tokensFor(AppThemeId.dark)),
          locale: const Locale('en'),
          localizationsDelegates: L10n.localizationsDelegates,
          supportedLocales: L10n.supportedLocales,
          home: Material(
            child: Center(
              child: SizedBox.fromSize(
                size: penPanelSize,
                child: PenPanel(
                  toolbar: AppDrawToolbar(
                    brush: DrawBrush(tool: tool),
                    onBrush: (_) {},
                    onUndo: () {},
                    onClear: () {},
                    more: [
                      AppMenuItem(() {}, 'Picture', icon: AppIcons.image),
                      AppMenuItem(() {}, 'Paste', icon: AppIcons.paste),
                    ],
                    onScreen: true,
                    onMouse: (on) => mouse = on,
                    selected: AppDrawObjectControls(
                      stroke: const DrawStroke(
                        id: 't',
                        author: 'a',
                        tool: DrawTool.text,
                        color: 0xFFFF3B5C,
                        width: 4,
                        points: [Offset.zero],
                        text: 'Text',
                      ),
                      onChange: (_, _) {},
                      onEdit: () {},
                      onDelete: () {},
                      onScreen: true,
                    ),
                  ),
                  onDone: () {},
                ),
              ),
            ),
          ),
        ),
      );
      final scroll = tester.state<ScrollableState>(find.byType(Scrollable).first);
      expect(scroll.position.maxScrollExtent, 0, reason: '$tool');
    }
    await tester.tap(find.byIcon(AppIcons.eraser));
    expect(mouse, isTrue, reason: 'pressing the chosen tool gives the mouse back');
  });

  testWidgets('one row: kinds of tools share a button, the look is under the dot', (tester) async {
    var brush = const DrawBrush();
    var cleared = 0, pictures = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildThemeData(tokensFor(AppThemeId.dark)),
        locale: const Locale('en'),
        localizationsDelegates: L10n.localizationsDelegates,
        supportedLocales: L10n.supportedLocales,
        home: Material(
          child: Align(
            alignment: Alignment.bottomCenter,
            child: StatefulBuilder(
              builder: (context, set) => AppDrawToolbar(
                brush: brush,
                onBrush: (b) => set(() => brush = b),
                onUndo: () {},
                onClear: () => cleared++,
                onDone: () {},
                more: [AppMenuItem(() => pictures++, 'Picture')],
              ),
            ),
          ),
        ),
      ),
    );
    Future<void> press(Finder f) async {
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    expect(tester.getSize(find.byType(AppDrawToolbar)).height, lessThan(60));
    // The first press takes the tool, the second offers the others.
    await press(find.byIcon(AppIcons.arrow));
    expect(brush.tool, DrawTool.arrow);
    await press(find.byIcon(AppIcons.arrow));
    await press(find.text('Ellipse'));
    expect(brush.tool, DrawTool.ellipse);
    await press(find.byIcon(AppIcons.laser));
    expect((brush.tool, brush.shape), (DrawTool.laser, DrawTool.ellipse), reason: 'the last shape is kept');
    expect(DrawBrush.fromJson(brush.toJson()).shape, DrawTool.ellipse);
    await press(find.byIcon(AppIcons.brush));
    await press(find.byIcon(AppIcons.brush));
    await press(find.text('Marker'));
    expect(brush.tool, DrawTool.marker);

    // Or pulled out of the button and let go over one.
    final pull = await tester.startGesture(tester.getCenter(find.byIcon(AppIcons.marker)));
    await pull.moveBy(const Offset(0, -30));
    await tester.pump();
    await pull.moveTo(tester.getCenter(find.text('Pen')));
    await tester.pump();
    await pull.up();
    await tester.pumpAndSettle();
    expect(brush.tool, DrawTool.pen);
    expect(find.text('Marker'), findsNothing);
    final past = await tester.startGesture(tester.getCenter(find.byIcon(AppIcons.brush)));
    await past.moveBy(const Offset(0, -30));
    await tester.pump();
    await past.moveTo(const Offset(10, 10));
    await past.up();
    await tester.pumpAndSettle();
    expect((brush.tool, find.text('Marker').evaluate().length), (DrawTool.pen, 0));

    await press(find.byTooltip('Colour and thickness'));
    await tester.tap(find.byType(AppSwitch));
    await tester.pumpAndSettle();
    expect(brush.fade, DrawBrush.fadeDefault);
    await press(find.byTooltip('Custom colour'));
    expect(find.byType(AppColorPicker), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.byType(AppSwitch), findsNothing);

    // Choosing a font in a list does not close the look.
    await press(find.byIcon(AppIcons.textTool));
    await press(find.byTooltip('Colour and thickness'));
    await press(find.text('Regular'));
    await press(find.text('Serif'));
    expect(brush.text.font, DrawFont.serif);
    expect(find.text('Serif'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    await press(find.byTooltip('Clear everything for everyone'));
    await press(find.byTooltip('More'));
    await press(find.text('Picture'));
    expect((cleared, pictures), (1, 1));
  });

  testWidgets('polyline: clicks place points, Esc finishes', (tester) async {
    await pump(tester, DrawTool.poly);
    for (final p in const [Offset(100, 100), Offset(300, 100), Offset(300, 400)]) {
      await tester.tapAt(p);
      await tester.pump(const Duration(milliseconds: 400));
    }
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(board.strokes.single.points, hasLength(3));
    expect(board.strokes.single.done, isTrue);
  });

  testWidgets('text: typed where clicked, can be moved, fixed and not deleted while fixed', (tester) async {
    await pump(tester, DrawTool.text);
    await tester.tapAt(const Offset(200, 200));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.enterText(find.byType(TextField), 'Hello');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump(const Duration(milliseconds: 400));
    expect(board.strokes.single.text, 'Hello');

    await pump(tester, DrawTool.move);
    await tester.dragFrom(const Offset(220, 215), const Offset(100, 50));
    await tester.pump(const Duration(milliseconds: 400));
    expect(board.strokes.single.points.first.dx, closeTo(300 / 800, 0.01));

    await tester.tap(find.byTooltip('Lock: cannot be moved or erased by accident'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(board.strokes.single.locked, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.delete);
    expect(board.strokes, hasLength(1));
  });

  testWidgets('the pointer fades by itself', (tester) async {
    await pump(tester, DrawTool.laser);
    await tester.dragFrom(const Offset(100, 100), const Offset(300, 200));
    expect(board.strokes, hasLength(1));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 400)));
    await tester.pump();
    await tester.pump();
    expect(board.strokes, isEmpty);
  });

  test('the trail of the pointer is one smooth shape', () async {
    const size = Size(400, 400);
    final board = DrawBoard();
    final now = DrawBoard.now();
    // An arc whose points stand at different distances, as from a real mouse.
    final turns = [
      for (var v = 0.2, i = 0; v < 2.8; i++, v += const [0.05, 0.3, 0.12][i % 3]) v,
    ];
    Offset at(double turn, double radius) => Offset(200 + radius * cos(turn), 200 + radius * sin(turn));
    board
      ..laserTimes['a'] = [for (final v in turns) now - 1000 + (v * 300).round()]
      ..put(
        DrawStroke(
          id: 'a',
          author: 'me',
          tool: DrawTool.laser,
          color: 0xFFFFFFFF,
          width: 20,
          alpha: 1,
          tail: 5000,
          points: [for (final v in turns) at(v, 120) / 400],
          done: false,
          fade: 0,
        ),
      );
    final bytes = (await (await renderBoard(board, size)).toByteData())!;
    double seen(Offset p) {
      final (x, y) = (p.dx.floor(), p.dy.floor());
      double pixel(int x, int y) => bytes.getUint8((y * 400 + x) * 4 + 3).toDouble();
      final (u, v) = (p.dx - x, p.dy - y);
      return (pixel(x, y) * (1 - u) + pixel(x + 1, y) * u) * (1 - v) +
          (pixel(x, y + 1) * (1 - u) + pixel(x + 1, y + 1) * u) * v;
    }

    // Along the glow nothing jumps: neither notches nor places painted twice.
    for (final radius in [109.0, 131.0]) {
      final glow = [for (var v = 0.5; v < 2.4; v += 0.01) seen(at(v, radius))];
      expect(glow.reduce(min), greaterThan(5));
      for (var i = 1; i < glow.length; i++) {
        expect((glow[i] - glow[i - 1]).abs(), lessThan(2.5), reason: 'a step at $i of $radius');
      }
    }
  });
}
