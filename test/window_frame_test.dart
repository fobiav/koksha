import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/app/app_root.dart';
import 'package:koksha/core/windows/windows.dart';
import 'package:koksha/ui/kit/kit.dart';
import 'package:material_ui/material_ui.dart';

class _Frame extends ChangeNotifier implements WindowFrame {
  final log = <String>[];

  @override
  bool get main => true;
  @override
  bool maximized = false;
  @override
  void minimize() => log.add('minimize');
  @override
  void toggleMaximize() {
    maximized = !maximized;
    notifyListeners();
  }

  @override
  void close() => log.add('close');
  @override
  Widget dragArea(Widget child) => child;
  @override
  Widget maximizeArea(Widget child) => child;
  bool over = false;
  @override
  bool overMaximize() => over;
}

void main() {
  testWidgets('own title bar: buttons work, the menu opens under the mouse', (tester) async {
    final frame = _Frame();
    late BuildContext inner;
    await tester.pumpWidget(
      ProviderScope(
        child: AppRoot(
          frame: frame,
          home: Builder(
            builder: (context) {
              inner = context;
              return const SizedBox.expand();
            },
          ),
        ),
      ),
    );
    expect(MediaQuery.sizeOf(inner).height, 600 - AppTitleBar.height);
    await tester.tap(find.byIcon(AppIcons.windowMinimize));
    await tester.tap(find.byIcon(AppIcons.close));
    expect(frame.log, ['minimize', 'close']);
    await tester.tap(find.byIcon(AppIcons.windowMaximize));
    await tester.pump();
    expect(find.byIcon(AppIcons.windowRestore), findsOneWidget);

    showAppMenu<int>(inner, const Offset(100, 200), const [AppMenuItem(1, 'Item')]).ignore();
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Item')).dy, closeTo(215, 15));
    // The window is grabbed by the title: the menu closes, a dialog would stay.
    await tester.tapAt(const Offset(300, 10));
    await tester.pumpAndSettle();
    expect(find.text('Item'), findsNothing);

    // Windows reports that the mouse left "maximise" while it is still there.
    Color? fill() => tester
        .widget<Container>(
          find.ancestor(of: find.byIcon(AppIcons.windowRestore), matching: find.byType(Container)).first,
        )
        .color;
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: const Offset(300, 300));
    await mouse.moveTo(tester.getCenter(find.byIcon(AppIcons.windowRestore)));
    await tester.pump();
    expect(fill(), isNotNull);
    frame.over = true;
    await mouse.moveTo(const Offset(300, 300));
    await tester.pump(const Duration(milliseconds: 200));
    expect(fill(), isNotNull);
    frame.over = false;
    await tester.pump(const Duration(milliseconds: 100));
    expect(fill(), isNull);
    await mouse.removePointer();
  });
}
