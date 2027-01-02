import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/app/start_failed.dart';
import 'package:koksha/core/settings/settings_file.dart';

void main() {
  late Directory dir;
  File file(String name) => File('${dir.path}${Platform.pathSeparator}$name');
  Future<FileSettingsBackend> open() => FileSettingsBackend.open(dir: dir.path);

  setUp(() => dir = Directory.systemTemp.createTempSync('koksha-settings'));
  tearDown(() => dir.deleteSync(recursive: true));

  test('settings changed at once are all read back', () async {
    final s = await open();
    await Future.wait([s.save('a', '1'), s.save('b', '{"x":"y"}')]);
    expect((await open()).load(), {'a': '1', 'b': '{"x":"y"}'});
  });

  test('a broken file gives the previous settings, two broken ones give the default', () async {
    final s = await open();
    await s.save('a', '1');
    await s.save('a', '2');
    file('settings.json').writeAsStringSync('{"a":"2');
    expect((await open()).load(), {'a': '1'});
    file('settings.json.old').writeAsBytesSync(List.filled(20, 0));
    final broken = await open();
    expect(broken.load(), isEmpty);
    await broken.save('b', '3');
    expect((await open()).load(), {'b': '3'});
  });

  test('the two former switches of notifications become one choice', () async {
    Future<Object?> away(Map<String, String> old) async {
      file('settings.json').writeAsStringSync(jsonEncode(old));
      return (await open()).load()['notifications.away'];
    }

    expect(await away({'notifications.enabled': '0', 'notifications.popups': '1'}), 'none');
    expect(await away({'notifications.enabled': '1', 'notifications.popups': '0'}), 'system');
    expect(await away({'notifications.popups': '1'}), isNull);
    expect(await away({'notifications.popups': '0', 'notifications.away': 'none'}), 'none');
  });

  test('settings of older versions are taken over, a cut off file is not a hindrance', () async {
    final old = jsonEncode({
      'setting.language': 'ru',
      'setting.voices': jsonEncode({
        'Микрофон "A"': {'whisper': -40},
      }),
      'setting.count': 5,
      'other': 'x',
      'setting.last': 'long value',
    });
    final whole = {'language': 'ru', 'voices': '{"Микрофон \\"A\\"":{"whisper":-40}}'};
    file('shared_preferences.json').writeAsStringSync(old);
    expect((await open()).load(), {...whole, 'last': 'long value'});

    file('settings.json').deleteSync();
    file('shared_preferences.json').writeAsStringSync(old.substring(0, old.length - 6));
    expect((await open()).load(), whole);
    // Taken once: the new file is the one that counts.
    expect(file('settings.json').existsSync(), isTrue);

    file('settings.json').deleteSync();
    file('shared_preferences.json').writeAsBytesSync([0, 0, 255, 0]);
    expect((await open()).load(), isEmpty);
  });

  testWidgets('a failed start is told in a window', (tester) async {
    await tester.pumpWidget(const StartFailedApp(error: 'no library'));
    await tester.pumpAndSettle();
    expect(find.text('Koksha could not start'), findsOneWidget);
    expect(find.text('no library'), findsOneWidget);
  });
}
