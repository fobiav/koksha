// Makes the pictures of the icons from the mark of the app (`lib/ui/kit/app_mark.dart`):
//
//   flutter test tool/icons_test.dart

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/ui/kit/kit.dart';

/// An .ico of PNG pictures.
Future<Uint8List> _ico(List<int> sizes) async {
  final pictures = [for (final s in sizes) await markPng(s)];
  final head = ByteData(6 + 16 * sizes.length)
    ..setUint16(2, 1, Endian.little)
    ..setUint16(4, sizes.length, Endian.little);
  var at = head.lengthInBytes;
  for (final (i, size) in sizes.indexed) {
    final entry = 6 + 16 * i;
    head
      // 256 is written as 0.
      ..setUint8(entry, size % 256)
      ..setUint8(entry + 1, size % 256)
      ..setUint16(entry + 4, 1, Endian.little)
      ..setUint16(entry + 6, 32, Endian.little)
      ..setUint32(entry + 8, pictures[i].length, Endian.little)
      ..setUint32(entry + 12, at, Endian.little);
    at += pictures[i].length;
  }
  final all = BytesBuilder()..add(head.buffer.asUint8List());
  pictures.forEach(all.add);
  return all.takeBytes();
}

void main() {
  testWidgets('icons', (tester) async {
    await tester.runAsync(() async {
      final ico = await _ico(const [16, 20, 24, 28, 30, 32, 36, 40, 48, 64, 256]);
      File('windows/runner/resources/app_icon.ico').writeAsBytesSync(ico);
      File('assets/tray/tray.ico').writeAsBytesSync(ico);
      File('assets/tray/tray.png').writeAsBytesSync(await markPng(256));
      File('assets/tray/tray_64.png').writeAsBytesSync(await markPng(64));
      const android = {'mdpi': 48, 'hdpi': 72, 'xhdpi': 96, 'xxhdpi': 144, 'xxxhdpi': 192};
      for (final MapEntry(key: name, value: size) in android.entries) {
        File('android/app/src/main/res/mipmap-$name/ic_launcher.png').writeAsBytesSync(await markPng(size));
      }
    });
  });
}
