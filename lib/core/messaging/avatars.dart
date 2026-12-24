// Avatars of people, groups and servers: picture address (`koksha-file://…`) →
// file in the shared cache → picture. Without a picture, or if it did not
// download, letters are shown.

import 'dart:io';

import 'package:flutter/widgets.dart' show Color, FileImage, ImageProvider;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ui/kit/kit.dart' show avatarColor, parseColorHex;
import '../accounts/other_accounts.dart';
import '../storage/file_cache.dart';
import 'messaging.dart';

/// A person's avatar address; changes when their new profile arrives.
class PersonAvatarUri extends Notifier<String?> {
  PersonAvatarUri(this.address);

  final String address;

  @override
  String? build() {
    final c = ref.watch(clientProvider);
    final other = ref.watch(otherAccountLookProvider(address).select((l) => l.avatar));
    listenUpdates(
      ref,
      // The profile of a person seen for the first time comes together with the
      // lists.
      (u) =>
          (u.kind == UpdateKind.profile && u.users.contains(address)) ||
          (state == null && (u.kind == UpdateKind.rooms || u.kind == UpdateKind.contacts)),
      (_) => state = ref.read(clientProvider)?.avatarOf(address: address) ?? other,
    );
    return c?.avatarOf(address: address) ?? other;
  }
}

final personAvatarUriProvider = NotifierProvider.family<PersonAvatarUri, String?, String>(PersonAvatarUri.new);

/// The picture file by address. If it did not download, retried when the
/// connection returns.
final avatarFileProvider = FutureProvider.family<File?, String>((ref, uri) async {
  final c = ref.watch(clientProvider);
  if (c == null) return null;
  var failed = false;
  ref.listen(linkStateProvider, (_, next) {
    if (failed && next == LinkState.online) ref.invalidateSelf();
  });
  try {
    return await ref
        .read(cachedFilesProvider)
        .get(uri.split('/').last, (dest) => c.downloadAvatar(uri: uri, dest: dest));
  } catch (_) {
    failed = true;
    return null;
  }
});

/// The picture at `koksha-file://…`; `null` if there is none or it has not been
/// downloaded.
final avatarImageProvider = Provider.family<ImageProvider?, String?>((ref, uri) {
  if (uri == null || uri.isEmpty) return null;
  final file = ref.watch(avatarFileProvider(uri)).value;
  return file == null ? null : FileImage(file);
});

/// A person's picture by their address.
final personImageProvider = Provider.family<ImageProvider?, String>(
  (ref, address) => ref.watch(avatarImageProvider(ref.watch(personAvatarUriProvider(address)))),
);

/// A person's colour: chosen in their profile or a constant one derived from
/// the address.
class PersonColor extends Notifier<Color> {
  PersonColor(this.address);

  final String address;

  @override
  Color build() {
    final c = ref.watch(clientProvider);
    final other = ref.watch(otherAccountLookProvider(address).select((l) => l.color));
    listenUpdates(
      ref,
      (u) => (u.kind == UpdateKind.profile && u.users.contains(address)) || u.kind == UpdateKind.contacts,
      (_) => state = _read(ref.read(clientProvider), other),
    );
    return _read(c, other);
  }

  Color _read(KokshaClient? c, String? other) =>
      parseColorHex(c?.colorOf(address: address) ?? other ?? '') ?? avatarColor(address);
}

final personColorProvider = NotifierProvider.family<PersonColor, Color, String>(PersonColor.new);
