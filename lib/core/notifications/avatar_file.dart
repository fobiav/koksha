// The sender's round avatar as a file, for a system notification.

import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../ui/kit/kit.dart' show avatarPng;
import '../messaging/avatars.dart';

/// The avatar file or `null` if it could not be made. Replaced in tests.
final notificationAvatarProvider = Provider<Future<String?> Function(String address, String name)>(
  (ref) => (address, name) async {
    try {
      final uri = ref.read(personAvatarUriProvider(address));
      final color = ref.read(personColorProvider(address));
      final dir = Directory('${(await getTemporaryDirectory()).path}${Platform.pathSeparator}koksha-notify');
      final key = Object.hash(address, uri, color.toARGB32(), name).toUnsigned(32).toRadixString(16);
      final file = File('${dir.path}${Platform.pathSeparator}$key.png');
      if (file.existsSync()) return file.path;
      final picture = uri == null
          ? null
          : await ref.read(avatarFileProvider(uri).future).timeout(const Duration(seconds: 2), onTimeout: () => null);
      final png = await avatarPng(name: name, color: color, image: await picture?.readAsBytes());
      await dir.create(recursive: true);
      // The picture has not downloaded yet: do not remember the letter.
      final dest = uri != null && picture == null ? File('${dir.path}${Platform.pathSeparator}$key-0.png') : file;
      await dest.writeAsBytes(png);
      return dest.path;
    } catch (_) {
      return null;
    }
  },
);
