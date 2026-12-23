// Status and "online": how other people are seen and the own visibility
// settings (spec 03 §3.8). Everything comes from the core; here are the state
// and captions.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../../ui/kit/app_avatar.dart' show AppPresenceDot;
import '../format.dart';
import 'messaging.dart';

/// How a person is seen now (`null` if not known yet).
class PresenceController extends Notifier<PresenceInfo?> {
  PresenceController(this.address);

  final String address;

  @override
  PresenceInfo? build() {
    final c = ref.watch(clientProvider);
    listenUpdates(
      ref,
      (u) => u.kind == UpdateKind.presence && u.users.contains(address),
      (_) => state = ref.read(clientProvider)?.presenceOf(user: address),
    );
    return c?.presenceOf(user: address);
  }
}

final presenceProvider = NotifierProvider.family<PresenceController, PresenceInfo?, String>(PresenceController.new);

/// The dot on the avatar; grey when offline.
AppPresenceDot? presenceDot(PresenceInfo? p) {
  if (p == null) return null;
  return switch (p.activity) {
    PresenceActivity.offline => AppPresenceDot.offline,
    PresenceActivity.idle => AppPresenceDot.idle,
    PresenceActivity.online => switch (p.status) {
      UserStatus.busy => AppPresenceDot.busy,
      UserStatus.dnd => AppPresenceDot.dnd,
      _ => AppPresenceDot.online,
    },
  };
}

/// The dot of the own status.
AppPresenceDot statusDot(UserStatus s) => switch (s) {
  UserStatus.online => AppPresenceDot.online,
  UserStatus.busy => AppPresenceDot.busy,
  UserStatus.dnd => AppPresenceDot.dnd,
  UserStatus.invisible => AppPresenceDot.offline,
};

/// Name of the own status; `feminine` picks the feminine form.
String statusLabel(UserStatus s, L10n l, {bool feminine = false}) => switch (s) {
  UserStatus.online => l.statusOnline,
  UserStatus.busy => feminine ? l.statusBusyFeminine : l.statusBusy,
  UserStatus.dnd => l.statusDnd,
  UserStatus.invisible => l.statusInvisible,
};

/// The caption under the name: "online", "sleeping", "busy", "last seen at
/// 14:05"… `null` when there is nothing to show (unknown or hidden).
String? presenceText(PresenceInfo? p, L10n l, {DateTime? now}) {
  if (p == null) return null;
  switch (p.activity) {
    case PresenceActivity.online:
      return switch (p.status) {
        UserStatus.busy => l.presenceBusy,
        UserStatus.dnd => l.presenceDnd,
        _ => l.presenceOnline,
      };
    case PresenceActivity.idle:
      return l.presenceIdle;
    case PresenceActivity.offline:
      final seen = p.lastSeen;
      if (seen == null) return null;
      return l.presenceLastSeen(formatLastSeen(seen.toInt(), l, now: now));
  }
}

/// Own visibility settings (shared by the devices of the account).
class PrivacyController extends Notifier<PrivacySettings?> {
  @override
  PrivacySettings? build() {
    final c = ref.watch(clientProvider);
    listenUpdates(ref, (u) => u.kind == UpdateKind.privacy, (_) => state = ref.read(clientProvider)?.privacy());
    return c?.privacy();
  }

  /// Save; an error goes to the caller (to be shown to the person).
  Future<void> save(PrivacySettings next) async {
    final c = ref.read(clientProvider);
    if (c == null) return;
    final prev = state;
    state = next;
    try {
      await c.setPrivacy(settings: next);
    } catch (_) {
      state = prev;
      rethrow;
    }
  }
}

final privacyProvider = NotifierProvider<PrivacyController, PrivacySettings?>(PrivacyController.new);

/// How long without actions until "sleeping".
const idleAfter = Duration(hours: 1);

/// Follows the person's actions: after an hour without them the device is
/// "sleeping", the first action brings it back online. Actions are reported by
/// [touch].
class IdleTracker {
  IdleTracker(this._send, {this.after = idleAfter}) {
    _arm();
  }

  final void Function(bool idle) _send;
  final Duration after;
  Timer? _timer;
  bool _idle = false;

  bool get idle => _idle;

  void touch() {
    if (_idle) {
      _idle = false;
      _send(false);
    }
    _arm();
  }

  void _arm() {
    _timer?.cancel();
    _timer = Timer(after, () {
      _idle = true;
      _send(true);
    });
  }

  void dispose() => _timer?.cancel();
}

/// The tracker of the current client (recreated when the account changes).
final idleTrackerProvider = Provider<IdleTracker?>((ref) {
  final c = ref.watch(clientProvider);
  if (c == null) return null;
  final t = IdleTracker((idle) => c.setIdle(idle: idle));
  ref.onDispose(t.dispose);
  return t;
});

/// Save part of the status and privacy settings, the rest stays.
Future<void> savePrivacy(
  WidgetRef ref, {
  UserStatus? status,
  ShowOnlineTo? showOnline,
  List<String>? showOnlineAllow,
  bool? receipts,
}) async {
  final p = ref.read(privacyProvider);
  if (p == null) return;
  await ref
      .read(privacyProvider.notifier)
      .save(
        PrivacySettings(
          status: status ?? p.status,
          showOnline: showOnline ?? p.showOnline,
          showOnlineAllow: showOnlineAllow ?? p.showOnlineAllow,
          receipts: receipts ?? p.receipts,
        ),
      );
}
