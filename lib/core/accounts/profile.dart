// Own profile on the server: name colour, first and last name, common groups,
// whether I am an admin; and gender, a personal setting nobody else sees.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../messaging/prefs.dart';
import '../rust/bridge/account/types.dart' show MyProfile;
import '../rust/bridge/api/account.dart' as core;
import 'accounts.dart';

export '../rust/bridge/account/types.dart' show MyProfile;

/// Server requests about the own profile (a fake in tests).
class ProfileFns {
  const ProfileFns({required this.read, required this.color, required this.hideCommon, required this.realName});

  final Future<MyProfile> Function(Session session) read;
  final Future<void> Function(Session session, String? color) color;
  final Future<void> Function(Session session, bool on) hideCommon;
  final Future<void> Function(Session session, String first, String last) realName;
}

final profileFnsProvider = Provider<ProfileFns>(
  (ref) => ProfileFns(
    read: (s) => core.myProfile(session: s),
    color: (s, c) => core.setNameColor(session: s, color: c),
    hideCommon: (s, on) => core.setHideCommon(session: s, enabled: on),
    realName: (s, first, last) => core.setRealName(session: s, first: first, last: last),
  ),
);

class MyProfileController extends AsyncNotifier<MyProfile?> {
  @override
  Future<MyProfile?> build() async {
    final s = ref.watch(currentSessionProvider);
    return s == null ? null : ref.read(profileFnsProvider).read(s);
  }

  /// Write and read back from the server.
  Future<void> _write(Future<void> Function(ProfileFns fns, Session s) run) async {
    final s = ref.read(currentSessionProvider);
    if (s == null) return;
    final fns = ref.read(profileFnsProvider);
    await run(fns, s);
    state = AsyncData(await fns.read(s));
  }

  Future<void> setColor(String? color) => _write((f, s) => f.color(s, color));

  Future<void> setHideCommon(bool on) => _write((f, s) => f.hideCommon(s, on));

  Future<void> setRealName(String first, String last) => _write((f, s) => f.realName(s, first, last));
}

final myProfileProvider = AsyncNotifierProvider.autoDispose<MyProfileController, MyProfile?>(MyProfileController.new);

/// Gender in the profile: `m`, `f` or not set. Some languages choose word
/// endings by it.
const genderPref = 'gender';

/// Whether to use feminine forms.
final feminineProvider = Provider<bool>((ref) => ref.watch(clientPrefProvider(genderPref)) == 'f');
