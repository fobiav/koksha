import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/core/settings/settings_registry.dart';
import 'package:koksha/core/settings/settings_store.dart';
import 'package:koksha/features/settings/ui/settings_screen.dart';
import 'package:koksha/ui/kit/kit.dart';
import 'package:koksha/ui/theme/themes.dart';
import 'package:koksha/ui/theme/tokens.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_client.dart';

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

    await tester.tap(find.text('Appearance'));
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
