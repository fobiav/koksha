import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/ui/kit/kit.dart';
import 'package:koksha/ui/theme/themes.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> show(WidgetTester tester, Size size, Widget child) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(theme: buildThemeData(tokensFor(AppThemeId.dark)), home: child));
  }

  AppStage stage({int tiles = 1}) => AppStage(
    corner: AppStageCorner(icon: AppIcons.miniWindow, tooltip: 'Small', onPressed: () {}),
    buttons: [for (var i = 0; i < 8; i++) AppRoundButton(icon: AppIcons.mic, tooltip: 'b$i', onPressed: () {})],
    child: AppStageGrid(
      corner: true,
      maxWidth: double.infinity,
      children: [for (var i = 0; i < tiles; i++) AppVideoTile(name: 'Anna', seed: '$i')],
    ),
  );

  testWidgets('the buttons of a call stay in one row, smaller when there is little room', (tester) async {
    for (final width in [900.0, 420.0, 340.0]) {
      await show(tester, Size(width, 500), stage());
      final places = [for (var i = 0; i < 8; i++) tester.getRect(find.byType(AppRoundButton).at(i))];
      expect(places.map((r) => r.top).toSet(), hasLength(1), reason: 'at $width');
      expect(places.first.left, greaterThanOrEqualTo(0));
      expect(places.last.right, lessThanOrEqualTo(width));
      expect(places.first.width, width == 900 ? 48 : lessThan(48));
    }
  });

  testWidgets('no tile lies under the button in the corner', (tester) async {
    for (final (size, tiles) in [
      (const Size(900, 500), 1),
      (const Size(700, 480), 2),
      (const Size(900, 300), 4),
      (const Size(466, 700), 3),
      (const Size(860, 560), 1),
    ]) {
      await show(tester, size, stage(tiles: tiles));
      final corner = tester.getRect(find.byType(AppStageCorner));
      for (var i = 0; i < tiles; i++) {
        final tile = tester.getRect(find.byType(AppVideoTile).at(i));
        expect(tile.overlaps(corner), isFalse, reason: '$size, $tiles: $tile and $corner');
      }
    }
  });

  testWidgets('a held tile changes places with the one under the mouse, the others stand still', (tester) async {
    var order = ['a', 'b', 'c', 'd', 'e'];
    final moves = <String>[];
    final keys = {for (final k in order) k: GlobalKey()};
    await show(
      tester,
      const Size(1100, 640),
      StatefulBuilder(
        builder: (context, setState) => AppFlightArea(
          child: AppStageGrid(
            maxWidth: double.infinity,
            onSwap: (from, to) => setState(() {
              moves.add('$from>$to');
              order = [...order]
                ..[from] = order[to]
                ..[to] = order[from];
            }),
            children: [
              for (final k in order)
                AppFlight(
                  key: keys[k],
                  child: AppVideoTile(name: k, seed: k),
                ),
            ],
          ),
        ),
      ),
    );
    Rect at(String k) => tester.getRect(find.byKey(keys[k]!));
    final (a, d) = (at('a'), at('d'));
    final mouse = await tester.startGesture(a.center);
    await mouse.moveBy(const Offset(30, 0));
    await tester.pump();
    await mouse.moveTo(d.center);
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      await mouse.moveBy(Offset(i.isEven ? 1 : -1, 0));
    }
    expect(moves, isEmpty, reason: 'only when it is let go');
    Rect? seen(String k) => AppFlight.seen(keys[k]);
    expect(seen('d')!.center, offsetMoreOrLessEquals(a.center, epsilon: 2), reason: 'it has given way');
    final before = seen('a')!;
    await mouse.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1));
    expect(seen('a')!.center, offsetMoreOrLessEquals(before.center, epsilon: 2), reason: 'no jerk when let go');
    await tester.pumpAndSettle();
    expect(moves, ['0>3']);
    expect(at('a').center, offsetMoreOrLessEquals(d.center, epsilon: 2));
    expect(order, ['d', 'b', 'c', 'a', 'e']);

    // Past a tile and back: nothing has changed. Esc and a place outside of the tiles do the same.
    final b = at('b');
    for (final end in ['back', 'esc', 'outside']) {
      final again = await tester.startGesture(at('d').center);
      await again.moveBy(const Offset(30, 0));
      await again.moveTo(b.center);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      if (end == 'back') await again.moveTo(a.center);
      if (end == 'esc') await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      if (end == 'outside') await again.moveTo(const Offset(1, 1));
      await tester.pump();
      await again.up();
      await tester.pumpAndSettle();
      expect(moves, hasLength(1), reason: end);
      expect(at('b'), b, reason: end);
      expect(at('d').center, offsetMoreOrLessEquals(a.center, epsilon: 2), reason: end);
    }

    // Turned on its way, a tile goes on without a jump, and it is taken where it is seen.
    final mid = await tester.startGesture(at('d').center);
    await mid.moveBy(const Offset(30, 0));
    await mid.moveTo(b.center);
    var was = seen('b')!.center;
    await tester.pump();
    var farthest = 0.0;
    for (var i = 0; i < 12; i++) {
      if (i == 5) await mid.moveTo(a.center);
      await tester.pump(const Duration(milliseconds: 16));
      final now = seen('b')!.center;
      farthest = max(farthest, (now - was).distance);
      was = now;
    }
    expect(farthest, inExclusiveRange(1, a.width / 4));
    await mid.up();
    await tester.pumpAndSettle();
  });

  testWidgets('the wheel brings a picture closer to the mouse, the button puts it back', (tester) async {
    const mark = ValueKey('mark');
    Widget zoom({bool enabled = true}) => AppZoom(
      enabled: enabled,
      label: (p) => '$p %',
      child: const Align(
        alignment: Alignment.topLeft,
        child: SizedBox(key: mark, width: 100, height: 100),
      ),
    );
    await show(tester, const Size(800, 600), zoom());
    final mouse = TestPointer(1, PointerDeviceKind.mouse)..hover(const Offset(50, 50));
    for (var i = 0; i < 30; i++) {
      await tester.sendEventToBinding(mouse.scroll(const Offset(0, -100)));
    }
    await tester.pump();
    expect(find.text('500 %'), findsOneWidget);
    expect(tester.getCenter(find.byKey(mark)), offsetMoreOrLessEquals(const Offset(50, 50), epsilon: 0.1));
    expect(tester.getRect(find.byKey(mark)).width, closeTo(500, 0.1));

    await show(tester, const Size(800, 600), zoom(enabled: false));
    expect(tester.getRect(find.byKey(mark)).width, 100, reason: 'the wheel is for the other computer');
    await show(tester, const Size(800, 600), zoom());
    await tester.sendEventToBinding(mouse.scroll(const Offset(0, -100)));
    await tester.pump();
    await tester.tap(find.text('115 %'));
    await tester.pump();
    expect(tester.getRect(find.byKey(mark)).width, 100);
  });

  testWidgets('tiles change smoothly while the stage is resized', (tester) async {
    for (final width in [420.0, 640.0, 1100.0]) {
      Rect? before;
      for (var height = 200.0; height <= 330; height++) {
        await show(tester, Size(width, height), stage(tiles: 2));
        final tile = tester.getRect(find.byType(AppVideoTile).first);
        if (before != null) {
          expect((tile.left - before.left).abs(), lessThan(4), reason: '$width×$height');
          expect((tile.top - before.top).abs(), lessThan(4), reason: '$width×$height');
          expect((tile.width - before.width).abs(), lessThan(4), reason: '$width×$height');
        }
        before = tile;
      }
    }
  });

  testWidgets('while a small window is resized the avatar keeps its size but for a few steps', (tester) async {
    final sizes = <double>[];
    for (var height = 220.0; height >= 100; height--) {
      await show(tester, Size(300, height), const AppVideoTile(name: 'Anna', seed: 'a'));
      sizes.add(tester.getSize(find.byType(AppAvatar)).width);
    }
    expect(sizes.toSet().length, lessThanOrEqualTo(7));
    expect(sizes.first, 80);
    expect(sizes.last, 40);
  });
}
