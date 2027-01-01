// Journal of the app: `<data folder>/koksha.log`. Needed to investigate problems: start, connection,
// requests, chats, calls, settings, errors. It never has message text, keys or passwords, and
// addresses of people and servers never get to the disk: see [hidePrivate]. It is not sent anywhere
// by itself.

import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

/// File names and the like look just as domains do.
const _notDomains = {
  ...{'dart', 'rs', 'js', 'cpp', 'cc', 'dll', 'exe', 'so', 'sys', 'dylib', 'wasm'},
  ...{'log', 'old', 'new', 'json', 'txt', 'db', 'zip', 'onnx', 'yaml', 'toml', 'conf'},
  ...{'png', 'jpg', 'jpeg', 'gif', 'webp', 'webm', 'mp4', 'mp3', 'm4a', 'ogg', 'wav', 'ttf'},
};

final _url = RegExp(r'\b(https?|wss?|koksha|turns?|stuns?)://?[^\s"<>()]+', caseSensitive: false);
final _address = RegExp(r'[^\s"<>(),;=/@]+(@|%40)[\p{L}\p{N}.-]+(:\d+)?', unicode: true);
final _ip4 = RegExp(r'(?<![\d.])(?:(?:25[0-5]|2[0-4]\d|1?\d?\d)\.){3}(?:25[0-5]|2[0-4]\d|1?\d?\d)(?![\d.]*\d)(:\d+)?');
final _ip6 = RegExp(r'(?<![\w:])(?=[\da-f:]*::|(?:[\da-f]{1,4}:){7})[\da-f:]{3,}(?![\w:])', caseSensitive: false);
final _domain = RegExp(
  r'(?<![\p{L}\p{N}_.-])(?:[\p{Ll}\p{N}-]+\.)+([\p{Ll}]{2,}|xn--[a-z0-9-]+)(?![\p{L}\p{N}_(])(:\d+)?',
  unicode: true,
);
final _home = RegExp(r'([a-z]:\\+users\\+|/home/|/users/)[^\\/:*?"<>|\r\n]+', caseSensitive: false);

/// Addresses of people and servers, IP addresses and the name of the person in paths become `*`.
String hidePrivate(String text) => text
    .replaceAllMapped(_url, (m) => '${m[1]}://*')
    .replaceAll(_address, '*')
    .replaceAllMapped(_home, (m) => '${m[1]}*')
    .replaceAll(_ip4, '*')
    .replaceAll(_ip6, '*')
    .replaceAllMapped(_domain, (m) => _notDomains.contains(m[1]) ? m[0]! : '*');

class AppLog {
  AppLog({this.maxBytes = 2 * 1024 * 1024, this.now = DateTime.now});

  /// Above this the journal goes on in a new file, and the full one takes the place of the previous:
  /// the disk never has more than two.
  final int maxBytes;
  final DateTime Function() now;

  /// The first line of every file. A file without it was written by a version that did not hide
  /// addresses, so it is deleted.
  static const _head = 'Koksha journal. Addresses are hidden.\n';

  File? _file;
  int _size = 0;
  Future<void> _tail = Future.value();

  /// Entries made before the file is opened.
  final _early = <String>[];

  /// The last entry and how many times it has come again: an error of every frame must not push
  /// everything else out.
  String _last = '';
  int _again = 0;

  File? get file => _file;
  static File _previous(File f) => File('${f.path}.old');

  Future<void> open([String? dir]) async {
    try {
      final folder = Directory(dir ?? (await getApplicationSupportDirectory()).path);
      await folder.create(recursive: true);
      final f = File('${folder.path}${Platform.pathSeparator}koksha.log');
      for (final one in [f, _previous(f)]) {
        if (one.existsSync() && !await _hidden(one)) await one.delete();
      }
      _size = f.existsSync() ? f.lengthSync() : 0;
      _file = f;
      final early = [..._early];
      _early.clear();
      early.forEach(_append);
    } catch (_) {
      // The journal did not open: the app works without it.
    }
  }

  static Future<bool> _hidden(File f) async {
    final start = await f.openRead(0, _head.length).expand((b) => b).toList();
    return String.fromCharCodes(start) == _head;
  }

  /// A line of the journal: `Call: connected`.
  void add(String topic, String text) {
    final entry = '$topic: ${hidePrivate(text)}';
    if (entry == _last) {
      _again++;
      return;
    }
    _sayAgain();
    _last = entry;
    _write(entry);
  }

  void error(String topic, Object error, [StackTrace? stack]) {
    final where = stack == null ? '' : '\n${stack.toString().split('\n').take(12).join('\n')}';
    add(topic, 'error: $error$where');
  }

  void _sayAgain() {
    if (_again > 0) _write('the same $_again more times');
    _again = 0;
  }

  void _write(String entry) {
    final line = '${now().toIso8601String().substring(0, 23)}  $entry\n';
    if (_file != null) {
      _append(line);
    } else if (_early.length < 200) {
      _early.add(line);
    }
  }

  void _append(String line) {
    final f = _file!;
    _tail = _tail
        .then((_) async {
          if (_size > maxBytes) {
            await f.rename(_previous(f).path);
            _size = 0;
          }
          final text = _size == 0 ? '$_head$line' : line;
          // Crashes and the installer of updates add to the same file, so it is never kept open.
          await f.writeAsString(text, mode: FileMode.append);
          _size += text.length;
        })
        .then((_) {}, onError: (_) {});
  }

  /// What has been written during the last [time].
  Future<String> recent(Duration time) async {
    _sayAgain();
    await flush();
    final f = _file;
    if (f == null) return '';
    final from = now().subtract(time).toIso8601String().substring(0, 23);
    final out = StringBuffer();
    // Lines without a time go on with the entry above them.
    var wanted = false;
    for (final one in [_previous(f), f]) {
      if (!one.existsSync()) continue;
      for (final line in await one.readAsLines()) {
        if (_time.hasMatch(line)) wanted = line.compareTo(from) >= 0;
        if (wanted && line != _head.trimRight()) out.writeln(line);
      }
    }
    return out.toString();
  }

  static final _time = RegExp(r'^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d');

  /// Wait until everything added is written.
  Future<void> flush() => _tail;

  /// Record uncaught errors.
  void catchErrors() {
    final show = FlutterError.onError;
    FlutterError.onError = (d) {
      error('Screen', d.exceptionAsString(), d.stack);
      show?.call(d);
    };
    PlatformDispatcher.instance.onError = (e, s) {
      error('App', e, s);
      return false;
    };
  }
}

final appLog = AppLog();

/// Data that could not be read, from any part of the app.
final class JournalObserver extends ProviderObserver {
  const JournalObserver();

  @override
  void providerDidFail(ProviderObserverContext context, Object error, StackTrace stackTrace) =>
      appLog.add('Data', '${context.provider.name ?? context.provider.runtimeType}: $error');
}
