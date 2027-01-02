// Status and "online": how other people are seen and the own visibility
// settings (spec 03 §3.8). Everything comes from the core; here are the state
// and captions.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../../ui/kit/app_avatar.dart' show AppPresenceDot;
import '../calls/calls.dart' show activeCallProvider;
import '../format.dart';
import '../rust/bridge/api/app.dart' show untouchedMs;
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

/// The person is here from a phone: a phone instead of the dot.
bool onPhone(PresenceInfo? p) => p != null && p.phone && p.activity == PresenceActivity.online;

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
        _ => p.phone ? l.presenceOnlinePhone : l.presenceOnline,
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
  Timer? _term;

  @override
  PrivacySettings? build() {
    final c = ref.watch(clientProvider);
    listenUpdates(ref, (u) => u.kind == UpdateKind.privacy, (_) => state = _timed(ref.read(clientProvider)?.privacy()));
    ref.onDispose(() => _term?.cancel());
    return _timed(c?.privacy());
  }

  /// A status chosen for a time ends by itself.
  PrivacySettings? _timed(PrivacySettings? p) {
    _term?.cancel();
    final until = p?.statusUntil?.toInt();
    if (p == null || until == null) return p;
    final left = until - DateTime.now().millisecondsSinceEpoch;
    _term = Timer(Duration(milliseconds: left.clamp(0, _longest.inMilliseconds)), _ended);
    return left > 0 ? p : _online(p);
  }

  /// Timers of a sleeping computer may be early or late: the clock decides.
  static const _longest = Duration(minutes: 30);
  static const _again = Duration(minutes: 1);

  Future<void> _ended() async {
    final p = ref.read(clientProvider)?.privacy();
    final until = p?.statusUntil?.toInt();
    if (p == null || until == null) return;
    if (until > DateTime.now().millisecondsSinceEpoch) {
      state = _timed(p);
      return;
    }
    try {
      await save(_online(p));
    } catch (_) {
      // Here it has already ended; the server is told later.
      if (!ref.mounted) return;
      state = _online(p);
      _term = Timer(_again, _ended);
    }
  }

  static PrivacySettings _online(PrivacySettings p) => PrivacySettings(
    status: UserStatus.online,
    showOnline: p.showOnline,
    showOnlineAllow: p.showOnlineAllow,
    receipts: p.receipts,
  );

  /// "Do not disturb", or back to the status it was turned on from.
  Future<void> toggleQuiet() async {
    final p = state;
    if (p == null) return;
    final quiet = p.status == UserStatus.dnd;
    final next = quiet ? _beforeQuiet : UserStatus.dnd;
    if (!quiet) _beforeQuiet = p.status;
    await save(
      PrivacySettings(status: next, showOnline: p.showOnline, showOnlineAllow: p.showOnlineAllow, receipts: p.receipts),
    );
  }

  UserStatus _beforeQuiet = UserStatus.online;

  /// Save; an error goes to the caller (to be shown to the person).
  Future<void> save(PrivacySettings next) async {
    final c = ref.read(clientProvider);
    if (c == null) return;
    final prev = state;
    state = _timed(next);
    try {
      await c.setPrivacy(settings: next);
    } catch (_) {
      state = _timed(prev);
      rethrow;
    }
  }
}

final privacyProvider = NotifierProvider<PrivacyController, PrivacySettings?>(PrivacyController.new);

/// How long without actions until "sleeping".
const idleAfter = Duration(hours: 1);

/// Follows the person's actions: after an hour without them the device is
/// "sleeping", the first action brings it back online. Actions in the app are
/// reported by [touch]; where the system tells it ([untouched]), actions in other
/// programs count too: somebody who plays a game is not asleep.
class IdleTracker {
  IdleTracker(this._send, {this.after = idleAfter, this.untouched, this.inCall}) {
    _arm(after);
  }

  final void Function(bool idle) _send;
  final Duration after;

  /// How long nobody has touched the computer; `null`: unknown.
  final Duration? Function()? untouched;

  /// Somebody who listens and does not touch anything is not asleep either.
  final bool Function()? inCall;

  /// How soon it is seen that the person is back in another program.
  static const _again = Duration(minutes: 1);

  Timer? _timer;
  bool _idle = false;

  bool get idle => _idle;

  void touch() {
    _set(false);
    _arm(after);
  }

  void _set(bool idle) {
    if (idle == _idle) return;
    _idle = idle;
    _send(idle);
  }

  void _check() {
    if (inCall?.call() ?? false) {
      _set(false);
      return _arm(_again);
    }
    final still = untouched?.call();
    final idle = still == null || still >= after;
    _set(idle);
    _arm(idle ? _again : after - still);
  }

  void _arm(Duration wait) {
    _timer?.cancel();
    _timer = Timer(wait, _check);
  }

  void dispose() => _timer?.cancel();
}

/// How long nobody has touched the computer (replaced in tests).
final untouchedProvider = Provider<Duration? Function()>(
  (ref) =>
      () => switch (untouchedMs()) {
        final ms? => Duration(milliseconds: ms),
        null => null,
      },
);

/// The tracker of the current client (recreated when the account changes).
final idleTrackerProvider = Provider<IdleTracker?>((ref) {
  final c = ref.watch(clientProvider);
  if (c == null) return null;
  final t = IdleTracker(
    (idle) => c.setIdle(idle: idle),
    untouched: ref.read(untouchedProvider),
    inCall: () => ref.read(activeCallProvider) != null,
  );
  ref.onDispose(t.dispose);
  return t;
});

/// Save part of the status and privacy settings, the rest stays. [until]: when [status] ends.
Future<void> savePrivacy(
  WidgetRef ref, {
  UserStatus? status,
  DateTime? until,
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
          statusUntil: status == null ? p.statusUntil : until?.millisecondsSinceEpoch,
          showOnline: showOnline ?? p.showOnline,
          showOnlineAllow: showOnlineAllow ?? p.showOnlineAllow,
          receipts: receipts ?? p.receipts,
        ),
      );
}
