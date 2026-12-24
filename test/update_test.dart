import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/core/messaging/messaging.dart';
import 'package:koksha/core/platform.dart';
import 'package:koksha/core/sound/sounds.dart';
import 'package:koksha/core/update/update.dart';
import 'package:koksha/features/update/ui/update_views.dart';
import 'package:koksha/ui/kit/kit.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_client.dart';
import 'support/fake_engine.dart';

class _Updater extends Updater {
  AppRelease? release = AppRelease(version: '0.2.0', url: 'x', size: BigInt.one, sha256: 'x');
  var events = StreamController<UpdateDownload>();
  final installed = <String>[];
  Object? installError;

  @override
  bool get supported => true;
  @override
  String get version => '0.1.1';
  @override
  Future<AppRelease?> check(String dir) async => release;
  @override
  Stream<UpdateDownload> download(AppRelease release, String dir) => events.stream;
  @override
  Future<void> install(String path) async {
    if (installError case final e?) throw e;
    installed.add(path);
  }

  Future<void> finish() async {
    events.add(const UpdateDownload(percent: 100, path: '/new'));
    await events.close();
  }
}

void main() {
  late _Updater updater;
  setUp(() => updater = _Updater());

  List<Override> overrides() => [
    updaterProvider.overrideWithValue(updater),
    dataDirProvider.overrideWith((_) async => '/data'),
    soundPlayerProvider.overrideWithValue(FakeSounds()),
  ];
  const screen = UpdateAnswers(child: Column(children: [UpdateBar(), UpdatePanel()]));

  testWidgets('asks at the start and installs once downloaded', (tester) async {
    final c = await pumpWithClient(tester, FakeClient(), screen, overrides: overrides());
    c.read(updateProvider.notifier).start(hidden: false);
    await tester.pump(UpdateController.startDelay);
    await tester.pumpAndSettle();
    expect(find.text('Version 0.2.0 is available'), findsOneWidget);
    expect(find.textContaining('You have 0.1.1'), findsOneWidget);
    // Enter is the same as "Update".
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    updater.events.add(const UpdateDownload(percent: 40));
    await tester.pump();
    await tester.pump();
    expect(find.text('Downloading: 40 %'), findsWidgets);
    expect(updater.installed, isEmpty);
    await updater.finish();
    await tester.pump();
    await tester.pump();
    expect(updater.installed, ['/new']);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('"Run this version" leaves a bar, nothing is installed by itself', (tester) async {
    final c = await pumpWithClient(tester, FakeClient(), screen, overrides: overrides());
    unawaited(c.read(updateProvider.notifier).check(ask: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Run this version'));
    await tester.pumpAndSettle();
    await updater.finish();
    await tester.pumpAndSettle();
    expect(updater.installed, isEmpty);
    expect(find.text('New version 0.2.0 is available'), findsWidgets);
    // The folder of the app is read-only: the site is offered.
    updater.installError = StateError('read-only');
    await tester.tap(find.text('Update').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(AppButton, 'Update').last);
    await tester.pumpAndSettle();
    expect(find.text('Open the site'), findsOneWidget);
  });

  testWidgets('a hidden start does not ask, a check by hand answers', (tester) async {
    updater.release = null;
    final c = await pumpWithClient(tester, FakeClient(), screen, overrides: overrides());
    c.read(updateProvider.notifier).start(hidden: true);
    await tester.pump(UpdateController.startDelay);
    await tester.pumpAndSettle();
    expect(find.text('You have the latest version'), findsOneWidget);
    await tester.tap(find.text('Check for updates'));
    await tester.pumpAndSettle();
    expect(find.text('You have the latest version'), findsNWidgets(2));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('on a phone nothing is downloaded before "Update", then the installer opens', (tester) async {
    debugPhoneOverride = true;
    addTearDown(() => debugPhoneOverride = null);
    final c = await pumpWithClient(tester, FakeClient(), screen, overrides: overrides());
    c.read(updateProvider.notifier).start(hidden: false);
    await tester.pump(UpdateController.startDelay);
    await tester.pumpAndSettle();
    expect(find.textContaining('then Android will ask'), findsOneWidget);
    expect(c.read(updateProvider).phase, UpdatePhase.available);
    await tester.tap(find.text('Run this version'));
    await tester.pumpAndSettle();
    expect(updater.events.hasListener, isFalse);

    await tester.tap(find.text('Update').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(AppButton, 'Update').last);
    await tester.pump();
    await tester.pump();
    expect(updater.events.hasListener, isTrue);
    await updater.finish();
    await tester.pumpAndSettle();
    expect(updater.installed, ['/new']);
    expect(find.textContaining('then Android will ask'), findsNothing, reason: 'the window gives way to the installer');
    expect(c.read(updateProvider).agreed, isFalse, reason: 'refused in the installer: can be pressed again');
    await tester.pumpWidget(const SizedBox());
  });
}
