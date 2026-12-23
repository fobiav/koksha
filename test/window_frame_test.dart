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
  });
}
