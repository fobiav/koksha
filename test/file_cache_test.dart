import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/core/storage/file_cache.dart';

void main() {
  test('trim removes temp copies first, then the oldest files', () async {
    final root = await Directory.systemTemp.createTemp('koksha-cache');
    final cache = FileCache('${root.path}/cache', openDir: '${root.path}/open');
    final now = DateTime.now();
    File put(String path, int size, int minutesAgo) {
      final f = File(path)..createSync(recursive: true);
      f.writeAsBytesSync(List.filled(size, 1));
      f.setLastModifiedSync(now.subtract(Duration(minutes: minutesAgo)));
      return f;
    }

    final old = put(cache.file('a').path, 100, 30);
    final fresh = put(cache.file('b').path, 100, 1);
    final copy = put('${root.path}/open/b/report.pdf', 100, 0);
    expect(await cache.size(), 300);

    await cache.trim(0);
    expect(await cache.size(), 300, reason: '0 means no limit');

    await cache.trim(150);
    expect(copy.existsSync(), isFalse);
    expect(old.existsSync(), isFalse);
    expect(fresh.existsSync(), isTrue);

    cache.touch(fresh);
    await cache.clear();
    expect(await cache.size(), 0);
    await root.delete(recursive: true);
  });
}
