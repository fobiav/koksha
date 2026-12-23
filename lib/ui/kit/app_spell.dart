import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Spell checking for all multi-line input fields below in the tree. The app
/// root decides what checks; without it fields have no checking.
class AppSpell extends InheritedWidget {
  const AppSpell({super.key, required this.service, required this.learn, required super.child});

  final SpellCheckService service;

  /// Remember a word so it is no longer a mistake.
  final void Function(String word) learn;

  static AppSpell? of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppSpell>();

  SpellCheckConfiguration configuration(Color error) => SpellCheckConfiguration(
    spellCheckService: service,
    misspelledTextStyle: TextStyle(
      decoration: TextDecoration.underline,
      decorationColor: error,
      decorationStyle: TextDecorationStyle.wavy,
    ),
    // Replacements are in the context menu of the field itself.
    spellCheckSuggestionsToolbarBuilder: (_, _) => const SizedBox.shrink(),
  );

  @override
  bool updateShouldNotify(AppSpell old) => service != old.service;
}
