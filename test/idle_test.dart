import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/ui/kit/kit.dart';

void main() {
  testWidgets('controls over a video hide while the mouse rests, but not under it', (tester) async {
    var pressed = 0;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: AppIdle(
          child: Stack(
            children: [
              const SizedBox.expand(),
              Align(
                alignment: Alignment.topLeft,
                child: AppIdleFade(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => pressed++,
                    child: const SizedBox.square(dimension: 50),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    double opacity() => tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity;

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: const Offset(400, 300));
    await tester.pump();
    expect(opacity(), 1);
    await tester.pump(const Duration(seconds: 3));
    expect(opacity(), 0);

    // On a control it stays.
    await mouse.moveTo(const Offset(20, 20));
    await tester.pump();
    await tester.pump();
    expect(opacity(), 1);
    await tester.pump(const Duration(seconds: 5));
    expect(opacity(), 1);
    await mouse.down(const Offset(20, 20));
    await mouse.up();
    expect(pressed, 1);

    // The mouse left the video.
    await mouse.moveTo(const Offset(400, 300));
    await tester.pump();
    await mouse.moveTo(const Offset(-10, -10));
    await tester.pump();
    expect(opacity(), 0);
  });

  testWidgets('controls stay while a menu is open over them', (tester) async {
    late BuildContext inside;
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFF000000),
        pageRouteBuilder: <T>(settings, builder) =>
            PageRouteBuilder<T>(settings: settings, pageBuilder: (context, _, _) => builder(context)),
        home: AppIdle(
          child: Builder(
            builder: (context) {
              inside = context;
              return const AppIdleFade(child: SizedBox.expand());
            },
          ),
        ),
      ),
    );
    double opacity() => tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity;
    final menu = PageRouteBuilder<void>(opaque: false, pageBuilder: (_, _, _) => const SizedBox.expand());
    unawaited(Navigator.of(inside).push(menu));
    await tester.pump();
    await tester.pump(const Duration(seconds: 5));
    expect(opacity(), 1);

    Navigator.of(inside).pop();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(opacity(), 1);
    await tester.pump(const Duration(seconds: 5));
    await tester.pump();
    expect(opacity(), 0);
  });
}
