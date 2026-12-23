// Capital letters by the rules of the interface language.

import 'package:flutter/widgets.dart';

/// [text] in capital letters. Turkish has two letters "i": "i" becomes "İ".
String capitals(BuildContext context, String text) {
  final turkish = Localizations.maybeLocaleOf(context)?.languageCode == 'tr';
  return (turkish ? text.replaceAll('i', 'İ') : text).toUpperCase();
}
