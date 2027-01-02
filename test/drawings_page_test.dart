import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/core/calls/calls.dart';
import 'package:koksha/core/calls/drawings_page.dart';
import 'package:koksha/core/calls/screen_overlay.dart';
import 'package:koksha/core/extensions/extensions.dart';
import 'package:koksha/core/rust/bridge/api/overlay.dart' show OverlayPart;
import 'package:koksha/core/settings/settings_store.dart';
import 'package:koksha/features/extensions/ui/extension_page.dart';
import 'package:koksha/ui/kit/kit.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_client.dart';
import 'support/fake_extensions.dart';

class _Core extends DrawingsPageCore {
  final viewers = StreamController<int>.broadcast();
  final parts = <OverlayPart?>[];
  final taken = <int>{};
  (int, String)? served;

  @override
  int? open(int port, String key) {
    served = taken.contains(port) ? null : (port == 0 ? 5000 : port, key);
    return served?.$1;
  }

  @override
  Stream<int> watched() => viewers.stream;
  @override
  void show(OverlayPart part) => parts.add(part);
  @override
  void clear() => parts.add(null);
  @override
  void close() => served = null;
}

/// What is shared now, set by the test.
class _Shared extends Notifier<(ScreenSource, DrawBoard)?> {
  @override
  (ScreenSource, DrawBoard)? build() => null;

  void set((ScreenSource, DrawBoard)? now) => state = now;
}

final _shared = NotifierProvider<_Shared, (ScreenSource, DrawBoard)?>(_Shared.new);

FakeExtensions _obs({bool enabled = true}) => FakeExtensions([
  fakeExtension(
    name: 'Koksha->OBS',
    origin: ExtensionOrigin.official,
    enabled: enabled,
    permissions: [ExtensionPermission.drawingsLocal],
  ),
]);

void main() {
  (ProviderContainer, _Core, MemorySettingsBackend) start({bool enabled = true, _Core? core}) {
    final page = core ?? _Core();
    final saved = MemorySettingsBackend();
    final c = ProviderContainer(
      overrides: [
        extensionsCoreProvider.overrideWithValue(_obs(enabled: enabled)),
        drawingsPageCoreProvider.overrideWithValue(page),
        settingsBackendProvider.overrideWithValue(saved),
        screenOverlayProvider.overrideWithValue(FakeOverlay()),
        sharedScreenProvider.overrideWith((ref) => ref.watch(_shared)),
      ],
    );
    addTearDown(c.dispose);
    c.read(extensionsProvider.notifier).start('');
    c.listen(drawingsPageProvider, (_, _) {});
    return (c, page, saved);
  }

  test('without the extension nothing is served', () {
    final (c, core, _) = start(enabled: false);
    expect(c.read(drawingsPageProvider), isNull);
    expect(core.served, isNull);
  });

  test('the link stays the same until it is changed', () {
    final (c, core, saved) = start();
    final link = c.read(drawingsPageProvider)!.link;
    expect(link, matches(r'^http://127\.0\.0\.1:47810/\w{16}$'));
    c.invalidate(drawingsPageProvider);
    expect(c.read(drawingsPageProvider)!.link, link);
    c.read(drawingsPageProvider.notifier).change();
    final next = c.read(drawingsPageProvider)!;
    expect(next.link, isNot(link));
    expect(core.served, (47810, next.key));
    expect(saved.values.values, contains('47810/${next.key}'));

    // Someone else has its address: the link is not changed behind the back of the person.
    core.taken.add(47810);
    c.invalidate(drawingsPageProvider);
    expect(c.read(drawingsPageProvider)!.link, next.link);
    expect(c.read(drawingsPageProvider)!.served, isFalse);
    c.read(drawingsPageProvider.notifier).change();
    expect(c.read(drawingsPageProvider)!.served, isTrue);
    expect(c.read(drawingsPageProvider)!.port, 5000);
  });

  testWidgets('drawings over the shared screen go to the page and leave it', (tester) async {
    final (c, core, _) = start();
    final board = DrawBoard();
    c.read(_shared.notifier).set((const ScreenSource(id: '1', name: 'Screen', window: false), board));
    await tester.pump();
    board.put(
      const DrawStroke(
        id: 'a',
        author: 'b',
        tool: DrawTool.line,
        color: 0xFFE53935,
        width: 4,
        points: [Offset(0.1, 0.1), Offset(0.2, 0.2)],
      ),
    );
    await tester.pump(const Duration(milliseconds: 20));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    final part = core.parts.whereType<OverlayPart>().single;
    expect((part.canvasWidth, part.canvasHeight), (1920, 1080));
    expect(part.rgba, hasLength(part.width * part.height * 4));
    c.read(_shared.notifier).set(null);
    await tester.pump(const Duration(milliseconds: 1));
    expect(core.parts.last, isNull);
    // Its timers are gone with it.
    c.dispose();
  });

  testWidgets('the page of the extension gives the link and tells whether OBS is there', (tester) async {
    final core = _Core();
    final extensions = _obs();
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
      return null;
    });
    final c = await pumpWithClient(
      tester,
      FakeClient(),
      Consumer(
        builder: (_, ref, _) => SingleChildScrollView(
          child: ExtensionPage(
            item: ref.watch(extensionsProvider).items.firstOrNull ?? extensions.items.first,
            onBack: () {},
          ),
        ),
      ),
      overrides: [
        extensionsCoreProvider.overrideWithValue(extensions),
        drawingsPageCoreProvider.overrideWithValue(core),
      ],
    );
    expect(find.text('The extension is off, the link does not work.'), findsOneWidget);
    c.read(extensionsProvider.notifier).start('');
    await tester.pump(const Duration(seconds: 13));
    final link = c.read(drawingsPageProvider)!.link;
    expect(find.text(link), findsOneWidget);
    await tester.tap(find.text('Copy'));
    await tester.pumpAndSettle();
    expect(copied, link);
    expect(find.text('Copied'), findsOneWidget);
    expect(find.text('OBS is not connected yet'), findsOneWidget);
    core.viewers.add(1);
    await tester.pumpAndSettle();
    expect(find.text('OBS is connected'), findsOneWidget);
    await tester.tap(find.text('Change the link'));
    await tester.pumpAndSettle();
    expect(find.text(link), findsNothing);
    expect(find.text('Copy'), findsOneWidget);
  });
}
