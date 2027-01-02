// Own profile on the server: name colour, first and last name, common groups,
// whether I am an admin; and gender, a personal setting nobody else sees.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../messaging/prefs.dart';
import '../remembered.dart';
import '../rust/bridge/account/types.dart' show MyProfile, Names;
import '../rust/bridge/api/account.dart' as core;
import 'accounts.dart';

export '../rust/bridge/account/types.dart' show MyProfile, NameStyle, Names;

/// Server requests about the own profile (a fake in tests).
class ProfileFns {
  const ProfileFns({required this.read, required this.color, required this.hideCommon, required this.compose});

  final Future<MyProfile> Function(Session session) read;
  final Future<void> Function(Session session, String? color) color;
  final Future<void> Function(Session session, bool on) hideCommon;

  /// The name others will see.
  final String Function(Names names) compose;
}

final profileFnsProvider = Provider<ProfileFns>(
  (ref) => ProfileFns(
    read: (s) => core.myProfile(session: s),
    color: (s, c) => core.setNameColor(session: s, color: c),
    hideCommon: (s, on) => core.setHideCommon(session: s, enabled: on),
    compose: (names) => core.composeName(names: names),
  ),
);

class MyProfileController extends AsyncNotifier<MyProfile?> {
  @override
  Future<MyProfile?> build() async {
    ref.remembered();
    final s = ref.watch(currentSessionProvider);
    return s == null ? null : ref.read(profileFnsProvider).read(s);
  }

  /// Write and read back from the server.
  Future<void> _write(Future<void> Function(ProfileFns fns, Session s) run) async {
    final s = ref.read(currentSessionProvider);
    if (s == null) return;
    final fns = ref.read(profileFnsProvider);
    await run(fns, s);
    final next = await fns.read(s);
    if (ref.mounted) state = AsyncData(next);
  }

  Future<void> setColor(String? color) => _write((f, s) => f.color(s, color));

  Future<void> setHideCommon(bool on) => _write((f, s) => f.hideCommon(s, on));

  Future<void> setNames(Names names) => _write((_, _) => ref.read(accountsProvider.notifier).rename(names));
}

final myProfileProvider = AsyncNotifierProvider.autoDispose<MyProfileController, MyProfile?>(MyProfileController.new);

/// Gender in the profile: `m`, `f` or not set. Some languages choose word
/// endings by it.
const genderPref = 'gender';

/// Whether to use feminine forms.
final feminineProvider = Provider<bool>((ref) => ref.watch(clientPrefProvider(genderPref)) == 'f');
