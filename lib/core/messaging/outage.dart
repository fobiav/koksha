// The home server has been silent for a long time: when to offer moving to
// the backup one.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../poll.dart';
import 'messaging.dart';

export '../rust/bridge/client/outage.dart' show Outage;

/// A shorter outage is waited out: history is on the device, new messages are
/// sent when the server comes back.
const outageOfferAfter = Duration(hours: 24);

const _checkEvery = Duration(minutes: 2);

/// A long outage; `ready` — the backup server answers and can take over.
typedef LongOutage = ({DateTime since, String? backup, bool ready});

final longOutageProvider = StreamProvider.autoDispose<LongOutage?>((ref) {
  final c = ref.watch(clientProvider);
  final link = ref.watch(linkStateProvider);
  if (c == null || link == LinkState.online) return Stream.value(null);
  return poll(ref, _checkEvery, () async {
    final o = c.outage();
    if (o == null) return null;
    final since = DateTime.fromMillisecondsSinceEpoch(o.since.toInt());
    if (DateTime.now().difference(since) < outageOfferAfter) return null;
    return (since: since, backup: o.backup, ready: o.backup != null && await c.canUseBackup());
  });
});
