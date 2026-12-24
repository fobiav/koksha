import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/ui/kit/kit.dart';
import 'package:koksha/ui/theme/themes.dart';
import 'package:material_ui/material_ui.dart';

/// How bright the light over the thing under the mouse is.
double _light(WidgetTester tester, Finder of) =>
    tester.widget<AnimatedOpacity>(find.descendant(of: of, matching: find.byType(AnimatedOpacity)).first).opacity;

void main() {
  testWidgets('what can be pressed lights up under the mouse', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildThemeData(tokensFor(AppThemeId.dark)),
        home: Material(
          child: Column(
            children: [
              AppTabs<int>(tabs: const [AppTab(1, 'Chats'), AppTab(2, 'Servers')], value: 2, onChanged: (_) {}),
              AppPressable(tooltip: 'open', onPressed: () {}, child: const Text('Pressable')),
              const AppPressable(tooltip: 'nothing', onPressed: null, child: Text('Disabled')),
            ],
          ),
        ),
      ),
    );
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: const Offset(700, 500));
    Future<double> over(String text) async {
      await mouse.moveTo(tester.getCenter(find.text(text)));
      await tester.pump();
      return _light(tester, find.ancestor(of: find.text(text), matching: find.byType(AppHover)).first);
    }

    expect(await over('Chats'), 1);
    expect(await over('Pressable'), 1);
    expect(await over('Disabled'), 0);
    await mouse.removePointer();
  });
}
