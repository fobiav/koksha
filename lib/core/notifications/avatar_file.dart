// Pictures of a notification as files: the sender's round avatar and the picture of the message.

import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../ui/kit/kit.dart' show avatarPng;
import '../messaging/avatars.dart';
import '../messaging/messaging.dart';
import '../storage/file_cache.dart';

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

/// Larger pictures are not fetched for the sake of a notification.
const _largest = 10 * 1024 * 1024;

/// The file of the picture in a message; `null` if it is too large or did not download.
final noticePictureProvider = FutureProvider.autoDispose.family<File?, Attachment>((ref, picture) async {
  final client = ref.watch(clientProvider);
  if (client == null || picture.size > BigInt.from(_largest)) return null;
  try {
    return await ref
        .read(cachedFilesProvider)
        .get(picture.sha256, (dest) => client.downloadFile(attachment: picture, dest: dest));
  } catch (_) {
    return null;
  }
});
