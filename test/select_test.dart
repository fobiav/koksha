import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/ui/kit/kit.dart';
import 'package:koksha/ui/theme/themes.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<Rect> open(WidgetTester tester, Alignment place, {double width = 200, int options = 5}) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildThemeData(tokensFor(AppThemeId.dark)),
        home: Material(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Align(
              alignment: place,
              child: SizedBox(
                width: width,
                child: AppSelect<int>(
                  value: 0,
                  options: [for (var i = 0; i < options; i++) (i, 'Option $i')],
                  onChanged: (_) {},
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(AppSelect<int>));
    await tester.pumpAndSettle();
    return tester.getRect(find.ancestor(of: find.text('Option 1'), matching: find.byType(Material)).first);
  }

  testWidgets('the options open right under their field, wherever it is', (tester) async {
    for (final place in [Alignment.topLeft, Alignment.topCenter, Alignment.topRight]) {
      final menu = await open(tester, place);
      final field = tester.getRect(find.byType(AppSelect<int>));
      expect((menu.left, menu.right, menu.top), (field.left, field.right, field.bottom + 4), reason: '$place');
      await tester.tapAt(const Offset(400, 590));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('without room below they open right above it and scroll', (tester) async {
    for (final options in [5, 40]) {
      final menu = await open(tester, Alignment.bottomRight, options: options);
      final field = tester.getRect(find.byType(AppSelect<int>));
      expect((menu.left, menu.right, menu.bottom), (field.left, field.right, field.top - 4));
      expect(menu.top, greaterThanOrEqualTo(8));
      await tester.tapAt(const Offset(10, 300));
      await tester.pumpAndSettle();
    }
  });
}
