import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/core/platform.dart';
import 'package:koksha/core/settings/setting.dart';
import 'package:koksha/core/settings/settings_registry.dart';
import 'package:koksha/core/settings/settings_store.dart';
import 'package:koksha/ui/theme/themes.dart';

void main() {
  test('every setting has a unique key, the default is among the options', () {
    final keys = appSettings.map((s) => s.key).toList();
    expect(keys.toSet().length, keys.length);
    for (final s in appSettings.whereType<ChoiceSetting<Object>>()) {
      expect(s.options.map((o) => o.value), contains(s.defaultValue), reason: s.key);
    }
  });

  test('the storage gives the default and remembers a new value', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    final store = c.read(settingsProvider.notifier);
    expect(store.valueOf(themeSetting), AppThemeId.dark);
    store.set(themeSetting, AppThemeId.light);
    expect(store.valueOf(themeSetting), AppThemeId.light);
  });

  test('values are read from the storage and written to it', () {
    final backend = MemorySettingsBackend({'appearance.theme': 'light', 'notifications.enabled': 'garbage'});
    final c = ProviderContainer(overrides: [settingsBackendProvider.overrideWithValue(backend)]);
    addTearDown(c.dispose);
    final store = c.read(settingsProvider.notifier);
    expect(store.valueOf(themeSetting), AppThemeId.light);
    // An unrecognised value is the default value.
    expect(store.valueOf(notificationsSetting), isTrue);

    store.set(notificationsSetting, false);
    store.set(themeSetting, AppThemeId.night);
    expect(backend.values, {'appearance.theme': 'night', 'notifications.enabled': '0'});

    final again = ProviderContainer(overrides: [settingsBackendProvider.overrideWithValue(backend)]);
    addTearDown(again.dispose);
    expect(again.read(settingsProvider.notifier).valueOf(notificationsSetting), isFalse);
  });

  test('app settings are seen only on a computer', () {
    debugDesktopOverride = false;
    addTearDown(() => debugDesktopOverride = null);
    expect(closeToTraySetting.isVisible, isFalse);
    expect(notificationsSetting.isVisible, isTrue);
  });

  test('settings are written at once, a dragged slider does not write every step', () async {
    final disk = _CountingBackend();
    final b = ThrottledSettingsBackend(disk, pause: const Duration(milliseconds: 20));
    for (var i = 0; i < 50; i++) {
      unawaited(b.save('k', '$i'));
    }
    expect(disk.writes, ['0']);
    expect(b.load()['k'], '49');
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(disk.writes, ['0', '49']);
  });
}

class _CountingBackend extends MemorySettingsBackend {
  final writes = <String>[];

  @override
  Future<void> save(String key, String value) {
    writes.add(value);
    return super.save(key, value);
  }
}
