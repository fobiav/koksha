// Interface language: chosen on the first launch and in the settings, by
// default taken from the system. Languages are the files `lib/l10n/app_*.arb`.

import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/widgets.dart' show Locale, basicLocaleListResolution;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/l10n.dart';
import 'settings/settings_registry.dart';
import 'settings/settings_store.dart';

/// Supported languages, each named in itself.
final List<({String code, String name})> languages = [
  for (final locale in L10n.supportedLocales) (code: locale.languageCode, name: lookupL10n(locale).languageName),
];

/// The system language, or English if there is no such translation.
Locale systemLocale() => basicLocaleListResolution(PlatformDispatcher.instance.locales, L10n.supportedLocales);

/// The language of the whole interface.
final localeProvider = Provider<Locale>((ref) {
  final code = readSetting(ref, languageSetting);
  return code.isEmpty ? systemLocale() : Locale(code);
});

/// Texts for services without a `BuildContext` (tray, notifications).
final l10nProvider = Provider<L10n>((ref) => lookupL10n(ref.watch(localeProvider)));

/// Show the interface in a language (the first screen, before the choice is made).
void previewLanguage(WidgetRef ref, String code) => ref.read(settingsProvider.notifier).set(languageSetting, code);

/// Choose a language and do not ask again.
void chooseLanguage(WidgetRef ref, String code) {
  ref.read(settingsProvider.notifier)
    ..set(languageSetting, code)
    ..set(languageAskedSetting, true);
}
