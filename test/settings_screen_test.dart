import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/core/settings/setting.dart';
import 'package:koksha/core/settings/settings_registry.dart';
import 'package:koksha/core/settings/settings_store.dart';
import 'package:koksha/core/update/update.dart';
import 'package:koksha/features/settings/ui/settings_screen.dart';
import 'package:koksha/ui/kit/kit.dart';
import 'package:koksha/ui/theme/themes.dart';
import 'package:koksha/ui/theme/tokens.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_client.dart';

class _NoUpdater extends Updater {
  const _NoUpdater();

  @override
  bool get supported => false;
  @override
  String get version => '1.0.0';
}

void main() {
  testWidgets('settings: sections on the left, the page on the right', (tester) async {
    final c = await pumpWithClient(tester, FakeClient(), const SettingsScreen(), session: fakeSession);
    // The profile first.
    expect(find.text('Sergey'), findsWidgets);
    expect(find.text('STATUS'), findsOneWidget);

    await tester.tap(find.text('Notifications'));
    await tester.pumpAndSettle();
    expect(find.text('STATUS'), findsNothing);
    final store = c.read(settingsProvider.notifier);
    expect(store.valueOf(notificationsSetting), isTrue);
    await tester.tap(find.byType(AppCheckbox).first);
    await tester.pumpAndSettle();
    expect(store.valueOf(notificationsSetting), isFalse);

    await tester.tap(find.text('Personalisation'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();
    expect(store.valueOf(themeSetting), AppThemeId.light);

    await tester.tap(find.byTooltip('#8E5EF2'));
    await tester.tap(find.text('Dots'));
    await tester.pumpAndSettle();
    final theme = c.read(customThemeProvider);
    expect(theme.colors['accent'], 0xFF8E5EF2);
    expect(theme.backdrop.kind, ChatBackdropKind.dots);
    Future<void> tap(Finder at) async {
      await tester.ensureVisible(at);
      await tester.tap(at);
      await tester.pumpAndSettle();
    }

    // From above: the chat, its dots, a call.
    await tap(find.byTooltip('#F1E8D3').first);
    await tap(find.byTooltip('#ED4245').last);
    expect(c.read(customThemeProvider).colors['chatBackground'], 0xFFF1E8D3);
    expect(c.read(customThemeProvider).backdrop.mark, const Color(0xFFED4245));
    await tap(find.byTooltip('#12283A').last);
    expect(c.read(customThemeProvider).colors['stage'], 0xFF12283A);
    await tap(find.byTooltip('As in the theme').last);
    expect(c.read(customThemeProvider).colors['stage'], isNull);
    await tap(find.byTooltip('As in the theme').at(1));
    expect(c.read(customThemeProvider).backdrop.mark, isNull);
    expect(c.read(customThemeProvider).colors['chatBackground'], 0xFFF1E8D3);
    await tester.ensureVisible(find.text('Compact chat list'));
    await tester.tap(find.text('Compact chat list'));
    await tester.pumpAndSettle();
    expect(c.read(customThemeProvider).compact, isTrue);
    await tester.ensureVisible(find.text('Reset appearance'));
    await tester.tap(find.text('Reset appearance'));
    await tester.pumpAndSettle();
    expect(c.read(customThemeProvider).isEmpty, isTrue);
    expect(store.valueOf(themeSetting), AppThemeId.dark);
  });

  testWidgets('settings: sections of one kind share a page', (tester) async {
    await pumpWithClient(
      tester,
      FakeClient(),
      const SettingsScreen(),
      session: fakeSession,
      overrides: [updaterProvider.overrideWithValue(const _NoUpdater())],
    );
    Future<void> open(String text) async {
      await tester.tap(find.text(text).first);
      await tester.pumpAndSettle();
    }

    await open('Voice and microphone');
    expect(find.text('MICROPHONE'), findsOneWidget);
    expect(find.text('CAMERA'), findsNothing);
    await open('Camera and stream');
    expect(find.text('CAMERA'), findsOneWidget);
    expect(find.text('Direct streams'), findsOneWidget);
    await open('Personalisation');
    expect(find.text('ACCENT COLOUR'), findsOneWidget);
    await open('Sounds');
    expect(find.text('ACCENT COLOUR'), findsNothing);
    await open('Security');
    expect(find.text('Security and privacy'), findsOneWidget);
    expect(find.text('Read receipts'), findsOneWidget);
    expect(find.text('Recovery phrase'), findsOneWidget);
    expect(find.text('Delete account'), findsNothing);
    await open('Accounts');
    expect(find.text('Delete account'), findsWidgets);
    await open('App');
    await open('Connection');
    expect(find.text('CHAT'), findsOneWidget);
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

  testWidgets('a request opens the tab of its section', (tester) async {
    const screen = SettingsScreen(initial: SettingsSection.connection);
    await pumpWithClient(tester, FakeClient(), screen, session: fakeSession);
    expect(find.text('CHAT'), findsOneWidget);
  });

  testWidgets('in a narrow window: first the list of sections, then the page', (tester) async {
    await pumpWithClient(tester, FakeClient(), const SettingsScreen(), session: fakeSession);
    tester.view.physicalSize = const Size(400, 800);
    await tester.pumpAndSettle();
    expect(find.text('STATUS'), findsNothing);
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('STATUS'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Notifications'), findsOneWidget);
  });
}
