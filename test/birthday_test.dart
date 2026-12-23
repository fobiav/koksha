import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/core/format.dart';
import 'package:koksha/l10n/l10n_en.dart';

void main() {
  final l = L10nEn();

  test('birthday input, display and today', () {
    expect(parseBirthdayInput('17.04'), '04-17');
    expect(parseBirthdayInput(' 1/2 '), '02-01');
    expect(parseBirthdayInput('29.02'), '02-29');
    expect(parseBirthdayInput('30.02'), isNull);
    expect(parseBirthdayInput('April'), isNull);
    expect(birthdayInputText('04-17'), '17.04');
    expect(formatBirthday('04-17', l), '17 April');
    expect(isBirthdayToday('04-17', now: DateTime(2027, 4, 17)), isTrue);
    expect(isBirthdayToday('04-17', now: DateTime(2027, 4, 18)), isFalse);
    expect(isBirthdayToday('02-29', now: DateTime(2027, 2, 28)), isTrue);
    expect(isBirthdayToday('02-29', now: DateTime(2028, 2, 28)), isFalse);
    expect(isBirthdayToday(null), isFalse);
  });
}
