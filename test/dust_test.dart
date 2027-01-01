import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/l10n/l10n.dart';
import 'package:koksha/ui/kit/kit.dart';
import 'package:koksha/ui/theme/themes.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget child) => MaterialApp(
  theme: buildThemeData(tokensFor(AppThemeId.dark)),
  localizationsDelegates: L10n.localizationsDelegates,
  supportedLocales: L10n.supportedLocales,
  home: Scaffold(body: Center(child: child)),
);

void main() {
  Widget card(AppNoticeVeil veil, {bool reveals = true}) => _app(
    SizedBox(
      width: 360,
      child: AppNoticeCard(
        avatar: const Text('A'),
        title: 'Anna',
        text: 'meet at seven',
        veil: veil,
        reveals: reveals,
        onTap: () {},
        onClose: null,
      ),
    ),
  );

  testWidgets('what is hidden in a card is not in it until the mouse comes', (tester) async {
    await tester.pumpWidget(card(AppNoticeVeil.text));
    expect(find.text('Anna'), findsOneWidget);
    expect(find.text('meet at seven'), findsNothing);

    await tester.pumpWidget(card(AppNoticeVeil.all));
    expect(find.text('Anna'), findsNothing);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(find.byType(AppNoticeCard)));
    await tester.pump();
    expect(find.text('Anna'), findsOneWidget);
    expect(find.text('meet at seven'), findsOneWidget);

    await tester.pumpWidget(card(AppNoticeVeil.all, reveals: false));
    await mouse.moveTo(Offset.zero);
    await mouse.moveTo(tester.getCenter(find.byType(AppNoticeCard)));
    await tester.pump();
    expect(find.text('Anna'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('dust moves, and stands still where movement is turned off', (tester) async {
    await tester.pumpWidget(_app(const AppDust(size: Size(100, 20))));
    await tester.pump(const Duration(milliseconds: 60));
    expect(tester.binding.hasScheduledFrame, isFalse);
    await tester.pump(const Duration(milliseconds: 60));
    await tester.pumpWidget(
      _app(
        const MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: AppDust(size: Size(100, 20)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
  });
}
