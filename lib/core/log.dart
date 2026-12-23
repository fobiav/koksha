// App log: `<data folder>/koksha.log`. Needed to investigate problems: startup,
// connection, calls, screen sharing, errors. It never has message text, keys or
// passwords and is not sent anywhere.

import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

class AppLog {
  /// Above this the log starts anew, the previous one stays as `.old`.
  static const maxBytes = 1024 * 1024;

  File? _file;
  Future<void> _tail = Future.value();

  /// Entries made before the file is opened.
  final _early = <String>[];

  File? get file => _file;

  Future<void> open([String? dir]) async {
    try {
      final folder = Directory(dir ?? (await getApplicationSupportDirectory()).path);
      await folder.create(recursive: true);
      final f = File('${folder.path}${Platform.pathSeparator}koksha.log');
      if (f.existsSync() && f.lengthSync() > maxBytes) await f.rename('${f.path}.old');
      _file = f;
      final early = [..._early];
      _early.clear();
      early.forEach(_append);
    } catch (_) {
      // The log did not open: the app works without it.
    }
  }

  /// A log line: `Call: connected`.
  void add(String topic, String text) {
    final line = '${DateTime.now().toIso8601String().substring(0, 23)}  $topic: $text\n';
    if (_file == null) {
      if (_early.length < 200) _early.add(line);
      return;
    }
    _append(line);
  }

  void error(String topic, Object error, [StackTrace? stack]) {
    final where = stack == null ? '' : '\n${stack.toString().split('\n').take(12).join('\n')}';
    add(topic, 'error: $error$where');
  }

  void _append(String line) {
    final f = _file!;
    _tail = _tail.then((_) => f.writeAsString(line, mode: FileMode.append)).then((_) {}, onError: (_) {});
  }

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
