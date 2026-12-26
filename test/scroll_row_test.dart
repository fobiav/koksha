import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/ui/kit/kit.dart';
import 'package:koksha/ui/theme/themes.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Widget row(int? current) => MaterialApp(
    theme: buildThemeData(tokensFor(AppThemeId.dark)),
    home: Align(
      alignment: Alignment.topLeft,
      child: SizedBox(
        width: 300,
        child: AppScrollRow(
          current: current,
          children: [for (var i = 0; i < 10; i++) SizedBox(width: 100, height: 30, child: Text('n$i'))],
        ),
      ),
    ),
  );
  double left(WidgetTester tester, int i) => tester.getTopLeft(find.text('n$i')).dx;

  testWidgets('a long row is scrolled by the wheel and by dragging with the mouse', (tester) async {
    await tester.pumpWidget(row(null));
    final mouse = TestPointer(1, PointerDeviceKind.mouse)..hover(const Offset(150, 15));
    await tester.sendEventToBinding(mouse.scroll(const Offset(0, 120)));
    await tester.pumpAndSettle();
    expect(left(tester, 0), -120);
    await tester.dragFrom(const Offset(150, 15), const Offset(-150, 0), kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
    expect(left(tester, 0), lessThan(-200));
    // Not further than the last one.
    await tester.sendEventToBinding(mouse.scroll(const Offset(0, 9000)));
    await tester.pumpAndSettle();
    expect(tester.getTopRight(find.byType(AppScrollRow)).dx, 300);
    expect(left(tester, 9), 200);
  });

  testWidgets('the chosen one is brought into sight', (tester) async {
    await tester.pumpWidget(row(5));
    await tester.pumpAndSettle();
    expect(left(tester, 5), inInclusiveRange(0, 200));
    await tester.pumpWidget(row(9));
    await tester.pumpAndSettle();
    expect(left(tester, 9), 200);
    await tester.pumpWidget(row(0));
    await tester.pumpAndSettle();
    expect(left(tester, 0), 0);
  });
}
