import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/ui/kit/kit.dart';
import 'package:koksha/ui/theme/themes.dart';
import 'package:material_ui/material_ui.dart';

import 'support/icon_audit.dart';

void main() {
  testWidgets('the slider follows the mouse at once, reports not every step, the last value always', (tester) async {
    final sent = <double>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: buildThemeData(tokensFor(AppThemeId.dark)),
        // The value from above does not change: the thumb still moves.
        home: Material(child: AppSlider(value: 0, onChanged: sent.add)),
      ),
    );
    final box = tester.getRect(find.byType(Slider));
    final drag = await tester.startGesture(box.centerLeft + const Offset(30, 0));
    for (var i = 1; i <= 20; i++) {
      await drag.moveBy(Offset(box.width / 40, 0));
      await tester.pump(const Duration(milliseconds: 5));
    }
    final thumb = tester.widget<Slider>(find.byType(Slider)).value;
    expect(thumb, greaterThan(0.4));
    expect(sent.length, lessThan(5));
    await drag.up();
    await tester.pump();
    expect(sent.last, closeTo(thumb, 0.001));
  });

  testWidgets('a slider with steps moves with the mouse and reports whole steps', (tester) async {
    final sent = <double>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: buildThemeData(tokensFor(AppThemeId.dark)),
        home: Material(child: AppSlider(value: 40, min: 40, max: 300, divisions: 260, onChanged: sent.add)),
      ),
    );
    final box = tester.getRect(find.byType(Slider));
    final drag = await tester.startGesture(box.centerLeft + const Offset(30, 0));
    for (var i = 1; i <= 20; i++) {
      await drag.moveBy(Offset(box.width / 40, 0));
      await tester.pump(const Duration(milliseconds: 5));
    }
    final slider = tester.widget<Slider>(find.byType(Slider));
    expect(slider.divisions, isNull, reason: 'steps of the stock slider are animated and fall behind');
    expect(slider.value, greaterThan(140));
    await drag.up();
    await tester.pump();
    expect(sent.last, closeTo(slider.value, 0.5));
    expect(sent.every((v) => (v - v.round()).abs() < 1e-6), isTrue);
  });

  testWidgets('at either end the thumb is inside the slider: the value beside it is free, all of the thumb is caught', (
    tester,
  ) async {
    for (final value in [0.0, 200.0]) {
      final sent = <double>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: buildThemeData(tokensFor(AppThemeId.dark)),
          home: Material(
            child: Center(
              child: SizedBox(
                width: 300,
                child: AppSliderLine(
                  slider: AppSlider(value: value, max: 200, onChanged: sent.add),
                  text: '200%',
                ),
              ),
            ),
          ),
        ),
      );
      expect(auditSliders(tester), isEmpty);
      final box = tester.getRect(find.byType(AppSlider));
      expect(tester.getRect(find.byType(Slider)), box);
      // By the outer edge of the thumb.
      final edge = value == 0 ? box.centerLeft + const Offset(1, 0) : box.centerRight - const Offset(1, 0);
      final drag = await tester.startGesture(edge);
      await drag.moveBy(Offset(value == 0 ? 100 : -100, 0));
      await tester.pump();
      await drag.up();
      await tester.pump();
      expect(sent, isNotEmpty);
      expect(sent.last, inExclusiveRange(40, 160));
    }
  });
}
