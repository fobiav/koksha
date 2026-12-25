import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';

class EmojiItem {
  EmojiItem._(this.emoji, this._own, this._english);

  final String emoji;

  final _Words _own;
  final _Words _english;
}

/// What an emoji is searched by.
typedef _Words = ({List<String> name, List<String> other});

typedef EmojiGroup = ({String title, List<EmojiItem> items});

/// Languages with their own search words (`tool/gen_emoji.py`); the others use English.
const _languages = {'en', 'ru', 'es', 'pt', 'de', 'fr', 'zh', 'ja', 'uk'};

final _loaded = <String, Future<List<EmojiGroup>>>{};

/// Emoji groups with names and search words in the language of the interface.
Future<List<EmojiGroup>> loadEmoji(String language) {
  final lang = _languages.contains(language) ? language : 'en';
  return _loaded[lang] ??= _load(lang);
}

typedef _Raw = ({String title, List<List<String>> items});

Future<List<_Raw>> _read(String lang) async {
  // Not `loadString`: it decodes large files in another isolate, which is slower here.
  final bytes = await rootBundle.load('assets/emoji/$lang.json');
  final groups = jsonDecode(utf8.decode(bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes))) as List;
  return [
    for (final g in groups.cast<Map<String, dynamic>>())
      (title: g['title'] as String, items: [for (final i in (g['items'] as List).cast<String>()) i.split('|')]),
  ];
}

Future<List<EmojiGroup>> _load(String lang) async {
  final own = await _read(lang);
  final english = lang == 'en' ? own : await _read('en');
  final inEnglish = {
    for (final g in english)
      for (final i in g.items) i[0]: _words(i),
  };
  return [
    for (final g in own)
      (title: g.title, items: [for (final i in g.items) EmojiItem._(i[0], _words(i), inEnglish[i[0]] ?? _words(i))]),
  ];
}

_Words _words(List<String> item) => (name: _split(item[1]), other: _split(item[2]));

List<String> _split(String text) => text
    .toLowerCase()
    .replaceAll('ё', 'е')
    .split(RegExp(r'[^\p{L}\p{N}]+', unicode: true))
    .where((w) => w.isNotEmpty)
    .toList();

/// The keys of the Russian and the English keyboard, one under another.
const _ru = 'йцукенгшщзхъфывапролджэячсмитьбю';
const _en = 'qwertyuiop[]asdfghjkl;\'zxcvbnm,.';

/// The same keys in the other layout: "cthlwt" is "сердце".
String _otherLayout(String text) {
  String swap(String from, String to) =>
      [for (final c in text.toLowerCase().split('')) from.contains(c) ? to[from.indexOf(c)] : c].join();
  return RegExp('[а-яё]', caseSensitive: false).hasMatch(text) ? swap(_ru, _en) : swap(_en, _ru);
}

/// Emoji for [query], the best first. Every word of it has to be found: as a word, as its beginning
/// or in another form ("огонёк" finds "огонь").
List<String> searchEmoji(List<EmojiGroup> groups, String query) {
  final all = [for (final g in groups) ...g.items];
  final found = _find(all, _split(query));
  if (found.isNotEmpty) return found;
  if (_split(query).isEmpty) {
    // An emoji itself, for example pasted.
    return [
      for (final i in all)
        if (i.emoji == query.trim()) i.emoji,
    ];
  }
  return _find(all, _split(_otherLayout(query)));
}

const _none = 100;

List<String> _find(List<EmojiItem> all, List<String> query) {
  if (query.isEmpty) return const [];
  final ranked = <(int, int, String)>[];
  for (final (n, i) in all.indexed) {
    var sum = 0;
    for (final q in query) {
      final rank = min(_among(i._own, q, query.length), _among(i._english, q, query.length) + 2);
      if (rank >= _none) {
        sum = -1;
        break;
      }
      sum += rank + 2;
    }
    if (sum >= 0) ranked.add((sum, n, i.emoji));
  }
  ranked.sort((a, b) => a.$1 != b.$1 ? a.$1 - b.$1 : a.$2 - b.$2);
  return [for (final r in ranked) r.$3];
}

int _among(_Words words, String q, int asked) {
  final (:name, :other) = words;
  // "Fire" before "a fire engine".
  final whole = name.length <= asked + 1 && name.contains(q) ? (name.length <= asked ? 2 : 1) : 0;
  return min(_rank(name, q) - whole, _rank(other, q) + 1);
}

int _rank(List<String> words, String q) {
  var best = _none;
  for (final w in words) {
    if (w == q) return 0;
    if (w.startsWith(q)) {
      best = min(best, 3);
    } else if (_sameRoot(w, q)) {
      best = min(best, 6);
    } else if (!_spaced.hasMatch(q) && w.contains(q)) {
      best = min(best, 3);
    }
  }
  return best;
}

/// Languages written with spaces; in the others a word is found inside a text.
final _spaced = RegExp(r'^[\p{Script=Latin}\p{Script=Cyrillic}\p{N}]+$', unicode: true);

/// Forms of one word: only the endings differ.
bool _sameRoot(String a, String b) {
  final short = min(a.length, b.length);
  if (short < 4 || (a.length - b.length).abs() > 4) return false;
  var same = 0;
  while (same < short && a[same] == b[same]) {
    same++;
  }
  return same >= max(4, max(a.length, b.length) - 3);
}
