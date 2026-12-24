// How the accounts that are not open now look (picture and name colour). The
// client of the open account does not know their profiles, so the last seen
// look is stored on the device and refreshed from the account's own server.

import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../settings/settings_store.dart';
import 'accounts.dart';
import 'profile.dart';

typedef AccountLook = ({String? avatar, String? color});

const AccountLook _unknown = (avatar: null, color: null);

/// The look of an own account that is not open now; empty for the open account
/// and for other people.
class OtherAccountLook extends Notifier<AccountLook> {
  OtherAccountLook(this.address);

  final String address;

  String get _key => 'accounts.look.$address';

  @override
  AccountLook build() {
    final session = ref.watch(
      accountsProvider.select((a) {
        final s = a.value;
        if (s == null || s.currentSession?.address == address) return null;
        return s.accounts.where((x) => x.address == address).firstOrNull;
      }),
    );
    if (session == null) return _unknown;
    unawaited(_refresh(session));
    return _stored();
  }

  AccountLook _stored() {
    try {
      final raw = ref.read(settingsBackendProvider).load()[_key];
      if (raw == null) return _unknown;
      final m = jsonDecode(raw) as Map<String, dynamic>;
      return (avatar: m['avatar'] as String?, color: m['color'] as String?);
    } catch (_) {
      return _unknown;
    }
  }

  Future<void> _refresh(Session session) async {
    try {
      final p = await ref.read(profileFnsProvider).read(session);
      if (!ref.mounted) return;
      final next = (avatar: p.avatar, color: p.color);
      if (next == state) return;
      state = next;
      await ref.read(settingsBackendProvider).save(_key, jsonEncode({'avatar': p.avatar, 'color': p.color}));
    } catch (_) {
      // The server is unavailable: the stored look stays.
    }
  }
}

final otherAccountLookProvider = NotifierProvider.family<OtherAccountLook, AccountLook, String>(OtherAccountLook.new);
