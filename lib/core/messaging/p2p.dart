// Direct file transfer: the state of a file on this device. The core downloads
// and shares, reporting changes with `UpdateKind.p2P`.

import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import 'messaging.dart';

/// State of the file `fileId`.
class P2pTransferNotifier extends Notifier<P2pTransfer?> {
  P2pTransferNotifier(this.fileId);

  final String fileId;

  @override
  P2pTransfer? build() {
    final c = ref.watch(clientProvider);
    listenUpdates(
      ref,
      (u) => u.kind == UpdateKind.p2P && u.roomId == fileId,
      (_) => state = c?.p2PTransfer(fileId: fileId),
    );
    return c?.p2PTransfer(fileId: fileId);
  }
}

final p2pTransferProvider = NotifierProvider.autoDispose.family<P2pTransferNotifier, P2pTransfer?, String>(
  P2pTransferNotifier.new,
);

/// Where directly downloaded files go: "Downloads/Koksha".
final p2pFolderProvider = FutureProvider<String>((ref) async {
  final base = await getDownloadsDirectory() ?? await getApplicationDocumentsDirectory();
  return '${base.path}${Platform.pathSeparator}Koksha';
});

/// Larger files are sent directly by default.
const p2pSuggestedBytes = 15 * 1024 * 1024;

/// Limit of an ordinary upload if an old server does not report it.
const defaultFileMax = 100 * 1024 * 1024;

/// A file that has just been downloaded directly: its id and place on disk.
class P2pDone extends Notifier<({String id, String path})?> {
  final _loading = <String>{};

  @override
  ({String id, String path})? build() {
    final c = ref.watch(clientProvider);
    _loading.clear();
    listenUpdates(ref, (u) => u.kind == UpdateKind.p2P && u.roomId != null, (u) {
      final id = u.roomId!;
      final t = c?.p2PTransfer(fileId: id);
      switch (t?.state) {
        case P2pState.searching || P2pState.downloading:
          _loading.add(id);
        case P2pState.seeding || P2pState.ready:
          if (_loading.remove(id) && t!.path != null) state = (id: id, path: t.path!);
        default:
          _loading.remove(id);
      }
    });
    return null;
  }
}

final p2pDoneProvider = NotifierProvider<P2pDone, ({String id, String path})?>(P2pDone.new);
