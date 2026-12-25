import 'dart:async';
import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/gestures.dart' show PointerScrollEvent, kSecondaryButton;
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/core/platform.dart';
import 'package:koksha/features/chats/ui/attach_dialog.dart';
import 'package:koksha/features/chats/ui/attachment_view.dart';
import 'package:koksha/l10n/l10n.dart';
import 'package:koksha/ui/kit/kit.dart';
import 'package:koksha/ui/theme/themes.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _pump(WidgetTester tester, Widget Function(BuildContext) body) async {
  tester.view.physicalSize = const Size(1280, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        theme: buildThemeData(tokensFor(AppThemeId.dark)),
        locale: const Locale('en'),
        supportedLocales: L10n.supportedLocales,
        localizationsDelegates: const [
          L10n.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Scaffold(body: Builder(builder: body)),
      ),
    ),
  );
}

void main() {
  testWidgets('viewer: the counter, arrows and keys, Esc closes', (tester) async {
    late BuildContext ctx;
    await _pump(tester, (c) {
      ctx = c;
      return const SizedBox();
    });
    unawaited(
      showAppLightbox(
        ctx,
        count: 3,
        initial: 1,
        closeTooltip: 'x',
        counter: (i) => '${i + 1} of 3',
        itemBuilder: (_, i) => Text('picture $i'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('2 of 3'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(find.text('3 of 3'), findsOneWidget);
    expect(find.byIcon(AppIcons.next), findsNothing, reason: 'nothing further to show');
    await tester.tap(find.byIcon(AppIcons.prev));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(AppIcons.prev));
    await tester.pumpAndSettle();
    expect(find.text('1 of 3'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('1 of 3'), findsNothing);
  });

  testWidgets('viewer: a click past the picture closes it, on the picture does not', (tester) async {
    late BuildContext ctx;
    await _pump(tester, (c) {
      ctx = c;
      return const SizedBox();
    });
    unawaited(
      showAppLightbox(
        ctx,
        count: 1,
        initial: 0,
        closeTooltip: 'x',
        counter: (i) => '${i + 1} of 1',
        itemBuilder: (_, _) => const SizedBox(width: 200, height: 100, child: Text('picture')),
      ),
    );
    await tester.pumpAndSettle();
    final picture = tester.getRect(find.byType(InteractiveViewer)).center;
    await tester.tapAt(picture + const Offset(80, 30));
    await tester.pumpAndSettle();
    expect(find.text('1 of 1'), findsOneWidget);
    await tester.tapAt(picture + const Offset(130, 0));
    await tester.pumpAndSettle();
    expect(find.text('1 of 1'), findsNothing);
  });

  testWidgets('viewer: a small picture stays in the middle, a large one grows towards the mouse', (tester) async {
    final image = (await tester.runAsync(() => createTestImage(width: 400, height: 200)))!;
    await _pump(
      tester,
      (context) => AppButton(
        label: 'open',
        onPressed: () => showAppLightbox(
          context,
          count: 1,
          initial: 0,
          closeTooltip: 'Close',
          counter: (_) => '',
          itemBuilder: (_, _) => RawImage(image: image),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    final picture = find.byType(RawImage);
    final middle = tester.getCenter(picture);
    final mouse = middle + const Offset(150, 60);
    Future<void> wheel(double by) async {
      await tester.sendEventToBinding(PointerScrollEvent(position: mouse, scrollDelta: Offset(0, by)));
      await tester.pumpAndSettle();
    }

    await wheel(-100);
    expect(tester.getRect(picture).width, greaterThan(400));
    expect((tester.getCenter(picture) - middle).distance, lessThan(0.5));
    for (var i = 0; i < 6; i++) {
      await wheel(-100);
    }
    // Larger than the screen: what is under the mouse stays there.
    expect(tester.getRect(picture).width, greaterThan(1280));
    expect(tester.getCenter(picture).dx, lessThan(middle.dx - 50));
    for (var i = 0; i < 7; i++) {
      await wheel(100);
    }
    expect((tester.getCenter(picture) - middle).distance, lessThan(0.5));
  });

  testWidgets('sending files: remove an extra one, a caption', (tester) async {
    final dir = Directory.systemTemp.createTempSync('attach');
    addTearDown(() => dir.deleteSync(recursive: true));
    final a = File('${dir.path}/report.pdf')..writeAsBytesSync(List.filled(2048, 1));
    final b = File('${dir.path}/notes.txt')..writeAsStringSync('hello');
    AttachChoice? result;
    late BuildContext ctx;
    await _pump(tester, (c) {
      ctx = c;
      return const SizedBox();
    });
    final done = showAttachDialog(ctx, [a.path, b.path], fileMax: 1024, caption: 'look').then((r) => result = r);
    await tester.pumpAndSettle();
    expect(find.text('report.pdf'), findsOneWidget);
    expect(find.text('2.0 KB · direct'), findsOneWidget, reason: 'over the server limit');
    expect(find.text('Send directly, without uploading to the server'), findsOneWidget);
    await tester.tap(find.byIcon(AppIcons.close).last);
    await tester.pumpAndSettle();
    expect(find.text('notes.txt'), findsNothing);
    await tester.tap(find.text('Send'));
    await tester.pumpAndSettle();
    await done;
    expect(result?.paths, [a.path]);
    expect(result?.caption, 'look');
    expect(result?.direct, {a.path});
  });

  testWidgets('sending files: a picture and a video are large', (tester) async {
    final dir = Directory.systemTemp.createTempSync('attach');
    addTearDown(() => dir.deleteSync(recursive: true));
    final a = File('${dir.path}/photo.png')..writeAsBytesSync(List.filled(64, 1));
    final b = File('${dir.path}/clip.mp4')..writeAsBytesSync(List.filled(64, 1));
    late BuildContext ctx;
    await _pump(tester, (c) {
      ctx = c;
      return const SizedBox();
    });
    showAttachDialog(ctx, [a.path, b.path], fileMax: 1024).ignore();
    await tester.pumpAndSettle();
    expect(find.byType(AppMediaBox), findsNWidgets(2));
    expect(find.byType(VideoView), findsOneWidget);
    await tester.tap(find.byTooltip('Remove').last);
    await tester.pumpAndSettle();
    expect(find.text('clip.mp4'), findsNothing);
    expect(tester.getSize(find.byType(AppMediaBox)).height, 340);
  });

  testWidgets('the player shows the time and reports a press', (tester) async {
    var toggled = 0;
    await _pump(
      tester,
      (_) => AppAudioPlayer(
        title: 'song.mp3',
        playing: false,
        position: const Duration(seconds: 7),
        duration: const Duration(minutes: 2, seconds: 3),
        onToggle: () => toggled++,
        onSeek: (_) {},
        playTooltip: 'Play',
        pauseTooltip: 'Pause',
      ),
    );
    expect(find.text('0:07 / 2:03'), findsOneWidget);
    await tester.tap(find.byIcon(AppIcons.play));
    expect(toggled, 1);
  });

  testWidgets('viewer: the right button on the picture opens a menu with its actions', (tester) async {
    late BuildContext ctx;
    await _pump(tester, (c) {
      ctx = c;
      return const SizedBox();
    });
    var saved = 0;
    unawaited(
      showAppLightbox(
        ctx,
        count: 1,
        initial: 0,
        closeTooltip: 'x',
        counter: (i) => '',
        actions: (_) => [AppLightboxAction(icon: AppIcons.download, tooltip: 'Save', onPressed: () => saved++)],
        itemBuilder: (_, _) => const SizedBox(width: 200, height: 100, child: Text('picture')),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('picture'), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(saved, 1);
    expect(find.text('picture'), findsOneWidget);
  });

  test('Windows 10 is told from 11 by the build', () {
    expect(isWindows10Version('"Windows 10 Pro" 10.0 (Build 19045)'), isTrue);
    expect(isWindows10Version('"Windows 10 Pro" 10.0 (Build 22631)'), isFalse);
    expect(isWindows10Version('Linux 6.1'), isFalse);
  });
}
