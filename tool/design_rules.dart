// Checks the look rules: feature screens are built only from `ui/kit` and theme
// tokens. Run: `dart run tool/design_rules.dart` (CI and
// `test/design_rules_test.dart` run it too).
//
// A broken rule fails the build with a list of places. If a component or token
// is missing for a task, add it to `lib/ui/` instead of bypassing the check.

import 'dart:io';

/// Folders where everything is allowed: the components themselves, the theme
/// and generated code.
const allowedDirs = ['lib/ui/', 'lib/l10n/', 'lib/core/rust/bridge/'];

/// What is forbidden outside the allowed folders: a pattern and an explanation.
final rules = <(RegExp, String)>[
  (RegExp(r'\bColor\(|\bColors\.'), 'colours only from tokens (context.tokens.colors)'),
  (RegExp(r'\bTextStyle\(|fontSize\s*:'), 'fonts only from tokens (AppText, context.tokens.text)'),
  (
    RegExp(r'\b(ElevatedButton|TextButton|OutlinedButton|FilledButton|IconButton|FloatingActionButton)\b'),
    'buttons: only AppButton / AppIconButton',
  ),
  (RegExp(r'\b(TextField|TextFormField)\('), 'text fields: only AppTextField'),
  (RegExp(r'\b(AlertDialog|SimpleDialog|Card|Chip|Switch|Checkbox|Radio)\('), 'elements only from ui/kit'),
  (RegExp(r'\bIcons\.'), 'icons only from AppIcons'),
  (RegExp(r'BorderRadius\.circular\(\s*\d'), 'corner radii only from tokens (context.tokens.radii)'),
  (RegExp(r'''\bText\(\s*['"]'''), 'interface texts only from localization files (L10n)'),
];

/// The scale of the design document. Everything between and around things is one of [_gaps], corners
/// come from `radii`, icons are of [_icons]. A place that needs something else says why at the end of
/// the line: `// scale: reason`.
const _gaps = {0, 2, 4, 8, 12, 16, 24, 32};
const _icons = {16, 20, 24, 48};

/// Pictures drawn point by point: they are not laid out.
const _drawn = [
  'lib/ui/kit/feel/',
  'lib/ui/kit/draw/draw_',
  'lib/ui/kit/app_mark.dart',
  'lib/ui/kit/app_system_images.dart',
  'lib/ui/kit/emoji_data.dart',
];

final _gap = RegExp(r'SizedBox\((?:width|height): ([0-9.]+)\)|\b(?:spacing|runSpacing): ([0-9.]+)');
final _insets = RegExp(r'EdgeInsets(?:Directional)?\.\w+\(((?:[^()]|\([^()]*\))*)\)');
final _number = RegExp(r'(?<![\w.<>] ?)(?<![\w.])(\d+(?:\.\d+)?)(?![\w.])');
final _corner = RegExp(r'Radius\.circular\((?:\d|\w+\.radii\.\w+ [-+*/])');
final _icon = RegExp(r'Icon\(.*?\bsize: ([0-9.]+)');
final _border = RegExp(r'\bBorder\.all\(color: [\w.]*\.border(Strong)?\b');
final _shadow = RegExp(r'\bBoxShadow\(|\belevation: [1-9]');

Iterable<String> _offScale(String file, String code) sync* {
  bool off(String? n, Set<int> scale) => n != null && !scale.contains(double.parse(n));
  if (_gap.allMatches(code).any((m) => off(m[1] ?? m[2], _gaps)) ||
      _insets.allMatches(code).any((m) => _number.allMatches(m[1]!).any((n) => off(n[1], _gaps)))) {
    yield 'gaps only from the scale (context.tokens.space): 2, 4, 8, 12, 16, 24, 32';
  }
  if (_corner.hasMatch(code)) yield 'corner radii only from tokens (context.tokens.radii)';
  if (_icon.allMatches(code).any((m) => off(m[1], _icons))) yield 'icons are 16, 20, 24 or 48 (context.tokens.sizes)';
  if (_border.hasMatch(code)) yield 'cards, menus and windows have no lines around them, they differ by colour';
  if (_shadow.hasMatch(code)) yield 'shadows only from tokens (context.tokens.lift, context.tokens.shadow)';
}

/// A violation: file, line, explanation.
typedef Violation = ({String file, int line, String rule, String code});

/// What is forbidden everywhere but in the given component.
final onlyIn = <(RegExp, String, String)>[
  (RegExp(r'\bInk(Well|Response)\('), 'lib/ui/kit/app_hover.dart', 'pressable areas: only AppInk or AppHover'),
  (
    RegExp(r'(?<![\w.$])Text\('),
    'lib/ui/kit/middle.dart',
    'texts: AppText or AppLine, their letters lie in the middle of the line',
  ),
  (RegExp(r'\bTooltip\('), 'lib/ui/kit/app_tooltip.dart', 'hints: only `tooltip` of a button or AppTooltip'),
];

List<Violation> checkDesignRules(Directory root) {
  final lib = Directory('${root.path}/lib');
  final out = <Violation>[];
  for (final f in lib.listSync(recursive: true).whereType<File>()) {
    final rel = f.path.substring(root.path.length + 1).replaceAll(r'\', '/');
    if (!rel.endsWith('.dart')) continue;
    final free = allowedDirs.any(rel.startsWith);
    final lines = f.readAsLinesSync();
    for (var i = 0; i < lines.length; i++) {
      final code = lines[i].split('//').first;
      for (final (re, home, why) in onlyIn) {
        if (rel != home && re.hasMatch(code)) out.add((file: rel, line: i + 1, rule: why, code: lines[i].trim()));
      }
      if (!_drawn.any(rel.startsWith) && !rel.startsWith('lib/core/') && !rel.startsWith('lib/l10n/')) {
        final said = lines[i].contains('// scale: ') || (i > 0 && lines[i - 1].trim().startsWith('// scale: '));
        if (!said) {
          for (final why in _offScale(rel, code)) {
            out.add((file: rel, line: i + 1, rule: why, code: lines[i].trim()));
          }
        }
      }
      if (free) continue;
      for (final (re, why) in rules) {
        if (re.hasMatch(code)) out.add((file: rel, line: i + 1, rule: why, code: lines[i].trim()));
      }
    }
  }
  return out;
}

void main() {
  final v = checkDesignRules(Directory.current);
  if (v.isEmpty) {
    stdout.writeln('The look rules are followed.');
    return;
  }
  for (final x in v) {
    stderr.writeln('${x.file}:${x.line}: ${x.rule}\n    ${x.code}');
  }
  stderr.writeln('\nViolations: ${v.length}. Add the missing component or token to lib/ui/.');
  exit(1);
}
