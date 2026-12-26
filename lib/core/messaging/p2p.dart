// Direct file transfer: the state of a file on this device. The core downloads
// and shares, reporting changes with `UpdateKind.p2P`.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../log.dart';
import '../storage/downloads.dart';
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

/// Where directly downloaded files go.
final p2pFolderProvider = FutureProvider<String>((ref) async => (await downloadsDir()).path);

/// Larger files are sent directly by default.
const p2pSuggestedBytes = 15 * 1024 * 1024;

/// Limit of an ordinary upload if an old server does not report it.
const defaultFileMax = 100 * 1024 * 1024;

/// A file that has just been downloaded directly: its id and place on disk.
class P2pDone extends Notifier<({String id, String path})?> {
  final _loading = <String>{};
  final _notes = <String, String>{};

  @override
  ({String id, String path})? build() {
    final c = ref.watch(clientProvider);
    _loading.clear();
    listenUpdates(ref, (u) => u.kind == UpdateKind.p2P && u.roomId != null, (u) {
      final id = u.roomId!;
      final t = c?.p2PTransfer(fileId: id);
      // Why a file does not come is seen only here.
      if (t != null && t.note.isNotEmpty && _notes[id] != t.note) appLog.add('File', _notes[id] = t.note);
      switch (t?.state) {
        case P2pState.searching || P2pState.connecting || P2pState.unreachable || P2pState.downloading:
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
