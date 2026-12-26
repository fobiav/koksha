import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/core/messaging/messaging.dart';
import 'package:koksha/core/storage/file_cache.dart';
import 'package:koksha/features/chats/state/sticker_files.dart';

import 'support/fake_client.dart';

class _Client extends FakeClient {
  int downloads = 0;

  @override
  Future<void> downloadFile({required Attachment attachment, required String dest}) async {
    downloads++;
    File(dest).writeAsStringSync(attachment.name);
  }
}

Attachment _sticker(int i, {String mime = 'video/webm'}) => Attachment(
  uri: 'koksha-file://example.org/$i',
  name: 's$i',
  mime: mime,
  size: BigInt.one,
  key: 'k',
  sha256: 'sha$i',
);

void main() {
  late Directory dir;
  late _Client client;
  late ProviderContainer c;
  late List<String> made;
  Completer<void>? hold;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('stickers');
    client = _Client();
    made = [];
    hold = null;
    c = ProviderContainer(
      overrides: [
        clientProvider.overrideWithValue(client),
        fileCacheProvider.overrideWith((_) async => FileCache(dir.path)),
        stickerRenderProvider.overrideWithValue(({required path, required size, required to, required still}) async {
          made.add('${File(path).readAsStringSync()} $size${still ? ' still' : ''}');
          await hold?.future;
          File(to).writeAsStringSync(still ? 'still' : 'moving');
          return true;
        }),
      ],
    );
  });
  tearDown(() {
    c.dispose();
    dir.deleteSync(recursive: true);
  });

  Future<List<String>> look(Attachment a) =>
      c.read(stickerFilesProvider).view(a, 100).map((f) => f.readAsStringSync()).toList();

  test('a video sticker: the first frame, then the moving one; next time at once', () async {
    expect(await look(_sticker(1)), ['still', 'moving']);
    expect(await look(_sticker(1)), ['moving']);
    expect(made, ['s1 100 still', 's1 100']);
    expect(client.downloads, 1);
  });

  test('pictures: WebP is prepared once, others are shown as they are', () async {
    expect(await look(_sticker(1, mime: 'image/webp')), ['moving']);
    expect(await look(_sticker(2, mime: 'image/png')), ['s2']);
    expect(made, ['s1 100']);
  });

  test('the same sticker in two places is downloaded and prepared once', () async {
    // The second one looks before the first one is ready: later it would get the moving one at once.
    hold = Completer();
    final both = Future.wait([look(_sticker(1)), look(_sticker(1))]);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    hold!.complete();
    expect(await both, [
      ['still', 'moving'],
      ['still', 'moving'],
    ]);
    expect(made, hasLength(2));
    expect(client.downloads, 1);
  });

  test('scrolled past: nothing is prepared; another place still gets its sticker', () async {
    hold = Completer();
    final files = c.read(stickerFilesProvider);
    // More than can be prepared at once.
    final gone = [for (var i = 0; i < 20; i++) files.view(_sticker(i), 100).listen((_) {})];
    final stays = look(_sticker(19));
    await Future<void>.delayed(const Duration(milliseconds: 100));
    for (final s in gone) {
      await s.cancel();
    }
    hold!.complete();
    expect(await stays, ['still', 'moving']);
    expect(made.length, lessThan(12));
    expect(made, containsAll(['s19 100 still', 's19 100']));
  });
}
