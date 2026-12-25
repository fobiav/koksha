import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/ui/kit/kit.dart';
import 'package:koksha/ui/theme/themes.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('the small stream window follows the mouse exactly', (tester) async {
    var place = (right: 20.0, bottom: 90.0, width: 380.0);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildThemeData(tokensFor(AppThemeId.dark)),
        home: StatefulBuilder(
          builder: (context, set) => Stack(
            children: [
              Positioned.fill(
                child: AppFloating(
                  place: place,
                  onPlace: (p) => set(() => place = p),
                  aspect: 16 / 9,
                  onDoubleTap: () {},
                  child: const AppVideoTile(
                    name: 'Anna',
                    seed: 'a',
                    video: ColoredBox(color: Color(0xFF123456)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    final tile = find.byType(AppVideoTile);
    final before = tester.getTopLeft(tile);
    final mouse = await tester.startGesture(tester.getCenter(tile), kind: PointerDeviceKind.mouse);
    for (var i = 0; i < 60; i++) {
      await mouse.moveBy(const Offset(-3, -2));
      if (i.isEven) await tester.pump(const Duration(milliseconds: 8));
    }
    await tester.pump();
    expect(tester.getTopLeft(tile), before + const Offset(-180, -120));
    await mouse.up();
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(tile), before + const Offset(-180, -120));
  });
}
