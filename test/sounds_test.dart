import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/core/settings/setting.dart';
import 'package:koksha/core/settings/settings_registry.dart';
import 'package:koksha/core/settings/settings_store.dart';
import 'package:koksha/core/sound/sounds.dart';
import 'package:koksha/features/settings/ui/settings_list.dart';
import 'package:koksha/ui/kit/kit.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_client.dart';

void main() {
  test('every sound of every theme is heard and does not overload', () {
    final seen = <String>{};
    for (final theme in SoundTheme.values) {
      for (final sound in AppSound.values) {
        final m = melodyOf(theme, sound);
        final wav = tonesWav(m.tones, period: m.period);
        final data = ByteData.sublistView(wav, 44);
        var peak = 0;
        for (var i = 0; i < data.lengthInBytes; i += 2) {
          final v = data.getInt16(i, Endian.little).abs();
          if (v > peak) peak = v;
        }
        final where = '${theme.name} ${sound.name}';
        expect(peak / 32767, inInclusiveRange(0.02, 0.45), reason: where);
        expect(seen.add('$peak ${wav.length} ${Object.hashAll(wav)}'), isTrue, reason: '$where repeats another');
        // A loop has a pause, a short sound is short.
        final loop = sound == AppSound.ring || sound == AppSound.ringback;
        expect(m.period != null, loop, reason: where);
        if (!loop) expect(data.lengthInBytes / 2 / 22050, lessThan(2), reason: where);
      }
    }
  });

  test('a theme for everything, one sound separately, an own file', () async {
    final dir = Directory.systemTemp.createTempSync('sounds');
    addTearDown(() => dir.deleteSync(recursive: true));
    final c = ProviderContainer(
      overrides: [ownSoundsDirProvider.overrideWithValue(() async => Directory('${dir.path}/own'))],
    );
    addTearDown(c.dispose);
    final ctl = c.read(soundSettingsProvider);
    SoundChoice of(AppSound s) => c.read(settingsProvider.notifier).valueOf(soundSettings[s]!);

    ctl.set(AppSound.ring, const SoundOfTheme(SoundTheme.newYear));
    ctl.set(AppSound.join, const SoundOff());
    expect(of(AppSound.ring), const SoundOfTheme(SoundTheme.newYear));

    final mine = File('${dir.path}/my song.mp3')..writeAsBytesSync([1, 2, 3]);
    expect(await ctl.setFile(AppSound.message, mine.path), isTrue);
    final other = File('${dir.path}/other.mp3')..writeAsBytesSync([4]);
    expect(await ctl.setFile(AppSound.message, other.path), isTrue);
    final own = of(AppSound.message) as SoundFile;
    expect(own.name, 'other.mp3');
    mine.deleteSync();
    other.deleteSync();
    expect(File(own.path).readAsBytesSync(), [4]);
    expect(Directory('${dir.path}/own/message').listSync(), hasLength(1), reason: 'the previous one is deleted');

    // The whole theme: own files stay.
    ctl.setTheme(SoundTheme.alien);
    expect(of(AppSound.ring), const SoundAsTheme());
    expect(of(AppSound.join), const SoundAsTheme());
    expect(of(AppSound.message), isA<SoundFile>());
    expect(SoundChoice.decode('theme:gone'), isNull);
  });

  testWidgets('settings: the theme and one sound with listening', (tester) async {
    await pumpWithClient(
      tester,
      FakeClient(),
      const Material(child: SingleChildScrollView(child: SettingsList(SettingsSection.sounds))),
    );
    final c = ProviderScope.containerOf(tester.element(find.byType(SettingsList)));
    await tester.tap(find.text('Alien'));
    await tester.pumpAndSettle();
    expect(c.read(settingsProvider.notifier).valueOf(soundThemeSetting), SoundTheme.alien);
    await tester.tap(find.text('As in the theme').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Piano').last);
    await tester.pumpAndSettle();
    expect(
      c.read(settingsProvider.notifier).valueOf(soundSettings[AppSound.message]!),
      const SoundOfTheme(SoundTheme.piano),
    );
    expect(find.byTooltip('Listen'), findsNWidgets(AppSound.values.length));
    expect(find.byType(AppSlider), findsOneWidget);
  });
}
