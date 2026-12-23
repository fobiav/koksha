import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/app/app.dart';
import 'package:koksha/core/language.dart';
import 'package:koksha/core/secrets/secret_store.dart';
import 'package:koksha/core/settings/settings_registry.dart';
import 'package:koksha/core/settings/settings_store.dart';
import 'package:koksha/l10n/l10n.dart';
import 'package:koksha/ui/kit/kit.dart';
import 'package:material_ui/material_ui.dart';

Map<String, String> _texts(File f) => {
  for (final MapEntry(:key, :value) in (jsonDecode(f.readAsStringSync()) as Map<String, dynamic>).entries)
    if (!key.startsWith('@')) key: value as String,
};

Set<String> _placeholders(String s) => {for (final m in RegExp(r'\{(\w+)[,}]').allMatches(s)) m.group(1)!};

void main() {
  test('every language has all the texts with the same placeholders', () {
    final en = _texts(File('lib/l10n/app_en.arb'));
    // The order of a date is the matter of the language.
    const free = {'dateShort', 'dateShortYear'};
    for (final locale in L10n.supportedLocales) {
      final other = _texts(File('lib/l10n/app_${locale.languageCode}.arb'));
      expect(other.keys.toSet(), en.keys.toSet(), reason: '$locale');
      for (final MapEntry(:key, :value) in en.entries) {
        if (free.contains(key)) continue;
        expect(_placeholders(other[key]!), containsAll(_placeholders(value)), reason: '$locale $key');
      }
      for (final list in ['monthsGenitive', 'monthsShort']) {
        expect(other[list]!.split(','), hasLength(12), reason: '$locale $list');
      }
    }
  });

  test('without a choice the language is the system one, English for unknown ones', () {
    final binding = TestWidgetsFlutterBinding.ensureInitialized();
    addTearDown(binding.platformDispatcher.clearLocalesTestValue);
    binding.platformDispatcher.localesTestValue = const [Locale('ru', 'RU')];
    expect(basicLocaleListResolution(binding.platformDispatcher.locales, L10n.supportedLocales).languageCode, 'ru');
    expect(basicLocaleListResolution(const [Locale('xx')], L10n.supportedLocales).languageCode, 'en');
    final c = ProviderContainer();
    addTearDown(c.dispose);
    c.read(settingsProvider.notifier).set(languageSetting, 'ru');
    expect(c.read(localeProvider).languageCode, 'ru');
    expect(c.read(l10nProvider).languageContinue, isNot('Continue'));
  });

  testWidgets('first launch: the language first, then sign-up in it', (tester) async {
    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final c = ProviderContainer(overrides: [secretStoreProvider.overrideWithValue(MemorySecretStore())]);
    addTearDown(c.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(container: c, child: const KokshaApp()));
    await tester.pumpAndSettle();
    expect(find.text('Choose your language'), findsOneWidget);

    final ru = lookupL10n(const Locale('ru'));
    await tester.tap(find.text(ru.languageName));
    await tester.pumpAndSettle();
    expect(find.text(ru.languagePick), findsOneWidget);
    await tester.tap(find.widgetWithText(AppButton, ru.languageContinue));
    await tester.pumpAndSettle();
    expect(find.text(ru.authCreate), findsOneWidget);
    expect(c.read(settingsProvider.notifier).valueOf(languageAskedSetting), isTrue);
  });
}
