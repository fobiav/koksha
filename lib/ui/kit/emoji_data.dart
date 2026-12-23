import 'dart:convert';

import 'package:flutter/services.dart';

/// An emoji group: its name and items "emoji|words to search by".
typedef EmojiGroup = ({String title, List<String> items});

/// Languages with their own search words (`tool/gen_emoji.py`); the others use English.
const _languages = {'en', 'ru', 'es', 'pt', 'de', 'fr', 'zh', 'ja', 'uk'};

final _loaded = <String, Future<List<EmojiGroup>>>{};

/// Emoji groups with names and search words in the language of the interface.
Future<List<EmojiGroup>> loadEmoji(String language) {
  final lang = _languages.contains(language) ? language : 'en';
  return _loaded[lang] ??= _load(lang);
}

Future<List<EmojiGroup>> _load(String lang) async {
  // Not `loadString`: it decodes large files in another isolate, which is slower here.
  final bytes = await rootBundle.load('assets/emoji/$lang.json');
  final groups = jsonDecode(utf8.decode(bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes))) as List;
  return [
    for (final g in groups.cast<Map<String, dynamic>>())
      (title: g['title'] as String, items: (g['items'] as List).cast<String>()),
  ];
}
