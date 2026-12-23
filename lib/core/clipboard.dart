// Pictures and files in the system clipboard (Flutter handles text by itself).

import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'rust/bridge/api/clipboard.dart' as bridge;

/// The clipboard (the core; a fake in tests).
abstract interface class SystemClipboard {
  /// A PNG picture or `null`.
  Future<Uint8List?> image();

  /// Paths of the copied files.
  Future<List<String>> files();

  /// Copy a picture (any format Flutter can show).
  Future<bool> setImage(Uint8List bytes);
}

class RustClipboard implements SystemClipboard {
  const RustClipboard();

  @override
  Future<Uint8List?> image() async {
    final i = await bridge.clipboardImage();
    if (i == null) return null;
    // Flutter expects colours already multiplied by opacity.
    final rgba = Uint8List.fromList(i.rgba);
    for (var k = 0; k + 3 < rgba.length; k += 4) {
      final a = rgba[k + 3];
      if (a == 255) continue;
      rgba[k] = rgba[k] * a ~/ 255;
      rgba[k + 1] = rgba[k + 1] * a ~/ 255;
      rgba[k + 2] = rgba[k + 2] * a ~/ 255;
    }
    final buffer = await ui.ImmutableBuffer.fromUint8List(rgba);
    final raw = ui.ImageDescriptor.raw(buffer, width: i.width, height: i.height, pixelFormat: ui.PixelFormat.rgba8888);
    final codec = await raw.instantiateCodec();
    final image = (await codec.getNextFrame()).image;
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    codec.dispose();
    raw.dispose();
    buffer.dispose();
    return png?.buffer.asUint8List();
  }

  @override
  Future<List<String>> files() => bridge.clipboardFiles();

  @override
  Future<bool> setImage(Uint8List bytes) async {
    final codec = await ui.instantiateImageCodec(bytes);
    final image = (await codec.getNextFrame()).image;
    final data = await image.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
    final (width, height) = (image.width, image.height);
    image.dispose();
    codec.dispose();
    if (data == null) return false;
    return bridge.clipboardSetImage(
      image: bridge.ClipboardImage(width: width, height: height, rgba: data.buffer.asUint8List()),
    );
  }
}

final clipboardProvider = Provider<SystemClipboard>((ref) => const RustClipboard());
