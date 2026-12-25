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
