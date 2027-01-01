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
