// Spelling: the core finds mistakes with the system dictionary (Windows so
// far), the interface underlines them in input fields.

import 'dart:ui' show Locale;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'platform.dart';
import 'rust/bridge/api/spell.dart' as bridge;

class CoreSpellCheck implements SpellCheckService {
  const CoreSpellCheck();

  @override
  Future<List<SuggestionSpan>?> fetchSpellCheckSuggestions(Locale locale, String text) async => [
    for (final e in await bridge.spellCheck(text: text))
      SuggestionSpan(TextRange(start: e.start, end: e.end), e.suggestions),
  ];
}

typedef Spelling = ({SpellCheckService service, void Function(String word) learn});

/// `null`: the system cannot do it.
final spellingProvider = Provider<Spelling?>(
  (ref) =>
      isWindows ? (service: const CoreSpellCheck(), learn: (word) => bridge.spellLearn(word: word).ignore()) : null,
);
