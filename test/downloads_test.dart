import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/core/platform.dart';
import 'package:koksha/core/storage/downloads.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a phone keeps pictures for the gallery and the rest in its downloads', () async {
    final phone = Directory.systemTemp.createTempSync('koksha-phone');
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const channel = MethodChannel('koksha/open');
    messenger.setMockMethodCallHandler(
      channel,
      (_) async => {'files': '${phone.path}/Download', 'pictures': '${phone.path}/Pictures'},
    );
    debugPhoneOverride = true;
    addTearDown(() {
      debugPhoneOverride = null;
      messenger.setMockMethodCallHandler(channel, null);
      phone.deleteSync(recursive: true);
    });

    final cat = await freeDownload('cat.JPG');
    expect(cat.path, '${phone.path}/Pictures/Koksha/cat.JPG');
    cat.writeAsStringSync('cat');
    expect((await freeDownload('cat.JPG')).path, '${phone.path}/Pictures/Koksha/cat (1).JPG');
    expect((await freeDownload('plan.pdf')).path, '${phone.path}/Download/Koksha/plan.pdf');
    expect((await downloadsDir('Recordings')).path, '${phone.path}/Download/Koksha/Recordings');
  });
}
