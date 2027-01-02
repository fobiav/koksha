// Settings on disk: `<data folder>/settings.json`. The app must start whatever
// has happened to the file (power cut, full disk, a process ended in the middle
// of writing), so a new version replaces the old one only when it is complete,
// and the previous one stays next to it.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../log.dart';
import '../platform.dart';
import 'settings_registry.dart';
import 'settings_store.dart';

class FileSettingsBackend implements SettingsBackend {
  FileSettingsBackend._(this._file, this._values);

  final File _file;
  final Map<String, String> _values;
  bool _planned = false;

  /// Never fails: without a readable file the settings are the default ones.
  /// [old] gives the settings of versions before 0.1.18.
  static Future<FileSettingsBackend> open({
    String? dir,
    Future<Map<String, String>> Function(String dir) old = oldSettings,
  }) async {
    final folder = dir ?? await _folder();
    final file = File('$folder${Platform.pathSeparator}settings.json');
    final saved = _read(file) ?? _read(_previous(file));
    if (saved != null) return FileSettingsBackend._(file, _renamed(saved));
    final backend = FileSettingsBackend._(file, await old(folder));
    if (backend._values.isNotEmpty) backend._write();
    return backend;
  }

  /// Before 0.1.35 notifications had two switches: whether to show them, and own windows or those of
  /// the system.
  static Map<String, String> _renamed(Map<String, String> all) {
    final shown = all.remove('notifications.enabled'), popups = all.remove('notifications.popups');
    final away = shown == '0' ? AwayNotify.none : (popups == '0' ? AwayNotify.system : null);
    if (away != null) all.putIfAbsent(awayNotifySetting.key, () => awayNotifySetting.encode(away));
    return all;
  }

  static Future<String> _folder() async {
    try {
      return (await getApplicationSupportDirectory()).path;
    } catch (e) {
      appLog.error('Settings, no folder for them', e);
      return Directory.systemTemp.path;
    }
  }

  static File _previous(File file) => File('${file.path}.old');

  /// `null`: there is no such file or it is broken.
  static Map<String, String>? _read(File file) {
    try {
      if (!file.existsSync()) return null;
      return _strings(jsonDecode(file.readAsStringSync()) as Map);
    } catch (e) {
      appLog.error('Settings, reading ${file.uri.pathSegments.last}', e.runtimeType);
      return null;
    }
  }

  static Map<String, String> _strings(Map<Object?, Object?> json) => {
    for (final MapEntry(:key, :value) in json.entries)
      if ((key, value) case (final String k, final String v)) k: v,
  };

  @override
  Map<String, String> load() => {..._values};

  /// Several settings changed at once are written once.
  @override
  Future<void> save(String key, String value) async {
    _values[key] = value;
    if (_planned) return;
    _planned = true;
    await Future<void>.microtask(_write);
  }

  void _write() {
    _planned = false;
    final next = File('${_file.path}.new');
    try {
      _file.parent.createSync(recursive: true);
      next.writeAsStringSync(jsonEncode(_values), flush: true);
      if (_file.existsSync()) _file.renameSync(_previous(_file).path);
      next.renameSync(_file.path);
    } catch (e) {
      appLog.error('Settings, writing', e);
    }
  }
}

const _oldPrefix = 'setting.';

/// Settings of versions before 0.1.18, which kept them in shared_preferences.
Future<Map<String, String>> oldSettings(String dir) async {
  try {
    if (isDesktop) {
      final file = File('$dir${Platform.pathSeparator}shared_preferences.json');
      return file.existsSync() ? salvageSettings(utf8.decode(file.readAsBytesSync(), allowMalformed: true)) : {};
    }
    final prefs = await SharedPreferencesWithCache.create(cacheOptions: const SharedPreferencesWithCacheOptions());
    return {
      for (final k in prefs.keys)
        if (k.startsWith(_oldPrefix))
          if (prefs.get(k) case final String v) k.substring(_oldPrefix.length): v,
    };
  } catch (e) {
    appLog.error('Settings, taking the old ones', e.runtimeType);
    return {};
  }
}

/// All settings that are whole in a file of the old format, which may be cut
/// off in the middle: with a cut off file the app did not start at all.
Map<String, String> salvageSettings(String text) {
  final out = <String, String>{};
  for (final m in RegExp(r'"((?:[^"\\]|\\.)*)":("(?:[^"\\]|\\.)*")').allMatches(text)) {
    if (!m[1]!.startsWith(_oldPrefix)) continue;
    try {
      out[m[1]!.substring(_oldPrefix.length)] = jsonDecode(m[2]!) as String;
    } catch (_) {
      // Broken in the middle: this one is the default again.
    }
  }
  return out;
}
