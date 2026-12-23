import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/ui/kit/kit.dart';
import 'package:koksha/ui/theme/themes.dart';
import 'package:material_ui/material_ui.dart';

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
}
