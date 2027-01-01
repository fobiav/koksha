import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/app/app_root.dart';
import 'package:koksha/core/extensions/extensions.dart';
import 'package:koksha/core/windows/windows.dart';
import 'package:koksha/ui/kit/kit.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_extensions.dart';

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
  testWidgets('the switch of an extension: the name in capitals, the colour, pausing', (tester) async {
    final frame = _Frame();
    ExtensionItem rage({(String, String)? words}) => fakeExtension(
      name: 'RageMode',
      paused: true,
      toggle: ExtensionSwitch(on_: '🤬', off: '🙂', color: '#e5352b', caps: true, words: words),
    );
    final core = FakeExtensions([rage()]);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [extensionsCoreProvider.overrideWithValue(core)],
        child: AppRoot(frame: frame, home: const SizedBox.expand()),
      ),
    );
    final container = ProviderScope.containerOf(tester.element(find.byType(AppTitleBar)));
    container.read(extensionsProvider.notifier).start('');
    await tester.pumpAndSettle();
    expect(find.text('Koksha'), findsOneWidget);
    final close = tester.getRect(find.byIcon(AppIcons.close));
    expect(close.right, greaterThan(780), reason: 'the buttons stay at the edge');
    final face = tester.getCenter(find.text('🙂'));
    final mark = tester.getRect(find.byType(AppMark));
    expect(mark.center.dy, closeTo(AppTitleBar.height / 2, 1));
    await tester.tap(find.text('🙂'));
    await tester.pumpAndSettle();
    expect(core.calls, contains('pause ragemode false'));

    bool seen(String text) =>
        tester.widget<Visibility>(find.ancestor(of: find.text(text), matching: find.byType(Visibility)).first).visible;
    expect((seen('KOKSHA'), seen('Koksha')), (true, false));
    expect(tester.getRect(find.byIcon(AppIcons.close)), close);
    expect(tester.getCenter(find.text('🤬')), face, reason: 'nothing moves');
    expect(tester.getRect(find.byType(AppMark)), mark);
    await tester.tap(find.text('🤬'));
    await tester.pumpAndSettle();
    expect((seen('KOKSHA'), seen('Koksha')), (false, true));

    core.items = [rage(words: ('Usual', 'RAGE'))];
    container.read(extensionsProvider.notifier).read();
    await tester.pumpAndSettle();
    expect(find.text('🙂'), findsNothing);
    await tester.tap(find.text('RAGE'));
    expect(core.calls.last, 'pause ragemode false');

    container.read(extensionsProvider.notifier).enable('ragemode', on: false);
    await tester.pumpAndSettle();
    expect(find.text('RAGE'), findsNothing);
    await tester.pump(const Duration(seconds: 40));
  });

  testWidgets('more than six switches: the rest is behind "…", a hidden one is not there', (tester) async {
    final core = FakeExtensions([
      for (var i = 1; i <= 9; i++)
        fakeExtension(
          name: 'Ext$i',
          toggle: ExtensionSwitch(on_: '$i', off: '$i', caps: false),
          toggleShown: i != 2,
        ),
    ]);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [extensionsCoreProvider.overrideWithValue(core)],
        child: AppRoot(frame: _Frame(), home: const SizedBox.expand()),
      ),
    );
    final container = ProviderScope.containerOf(tester.element(find.byType(AppTitleBar)));
    container.read(extensionsProvider.notifier).start('');
    await tester.pumpAndSettle();
    expect(find.byType(AppSwitchChip), findsNWidgets(6));
    expect(find.text('2'), findsNothing);
    await tester.tap(find.byIcon(AppIcons.more));
    await tester.pumpAndSettle();
    expect(find.text('On'), findsNWidgets(2));
    await tester.tap(find.text('9 Ext9'));
    await tester.pumpAndSettle();
    expect(core.calls.last, 'pause ext9 true');
    await tester.pump(const Duration(seconds: 40));
  });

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
    // In the middle of the bar, one pixel of which is its lower edge.
    expect(tester.getCenter(find.byType(AppMark)).dy, closeTo(AppTitleBar.height / 2, 1));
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
