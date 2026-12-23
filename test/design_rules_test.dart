import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../tool/design_rules.dart';

void main() {
  test('screens use only ui/kit and theme tokens', () {
    final violations = checkDesignRules(Directory.current);
    expect(violations.map((v) => '${v.file}:${v.line} ${v.rule}'), isEmpty);
  });
}
