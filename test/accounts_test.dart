import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/core/accounts/accounts.dart';
import 'package:koksha/core/accounts/other_accounts.dart';
import 'package:koksha/core/accounts/profile.dart';
import 'package:koksha/core/secrets/secret_store.dart';
import 'package:koksha/core/settings/settings_store.dart';

Session session(String address) => Session(
  address: address,
  displayName: address.split('@').first,
  apiUrl: 'https://example.org/',
  token: 'token-$address',
  deviceId: 'DEV_test',
  identityKey: 'id',
  deviceKey: 'dev',
  backupKey: 'bk',
);

void main() {
  late MemorySecretStore store;
  late List<String> loggedOut;

  ProviderContainer container() {
    final c = ProviderContainer(
      overrides: [
        secretStoreProvider.overrideWithValue(store),
        logoutFnProvider.overrideWithValue((s) async => loggedOut.add(s.address)),
        cleanupFnProvider.overrideWithValue((_) async {}),
        renameFnProvider.overrideWithValue(
          (s, names) async => Session(
            address: s.address,
            displayName: names.nickname,
            apiUrl: s.apiUrl,
            token: s.token,
            deviceId: s.deviceId,
            identityKey: s.identityKey,
            deviceKey: s.deviceKey,
            backupKey: s.backupKey,
          ),
        ),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  setUp(() {
    store = MemorySecretStore();
    loggedOut = [];
  });

  test('accounts are saved in the secret storage and read again', () async {
    final c = container();
    expect((await c.read(accountsProvider.future)).isEmpty, isTrue);

    final ctl = c.read(accountsProvider.notifier);
    await ctl.add(session('anna@example.org'));
    await ctl.add(session('boris@example.org'));
    expect(c.read(currentSessionProvider)?.address, 'boris@example.org');

    await ctl.switchTo('anna@example.org');
    expect(c.read(currentSessionProvider)?.address, 'anna@example.org');

    final again = await container().read(accountsProvider.future);
    expect(again.accounts.map((s) => s.address), ['anna@example.org', 'boris@example.org']);
    expect(again.currentSession?.token, 'token-anna@example.org');
  });

  test('logging in again replaces the session, logging out removes the account', () async {
    final c = container();
    await c.read(accountsProvider.future);
    final ctl = c.read(accountsProvider.notifier);
    await ctl.add(session('anna@example.org'));
    await ctl.add(session('boris@example.org'));
    await ctl.add(session('anna@example.org'));
    expect(c.read(accountsProvider).value!.accounts.length, 2);

    await ctl.logout('anna@example.org');
    expect(loggedOut, ['anna@example.org']);
    expect(c.read(currentSessionProvider)?.address, 'boris@example.org');

    await ctl.logout('boris@example.org');
    expect(c.read(accountsProvider).value!.isEmpty, isTrue);
    expect(c.read(currentSessionProvider), isNull);
  });

  test('if the server is unavailable, logging out still removes the account', () async {
    final c = ProviderContainer(
      overrides: [
        secretStoreProvider.overrideWithValue(store),
        logoutFnProvider.overrideWithValue((s) async => throw Exception('no network')),
        cleanupFnProvider.overrideWithValue((_) async {}),
      ],
    );
    addTearDown(c.dispose);
    await c.read(accountsProvider.future);
    await c.read(accountsProvider.notifier).add(session('anna@example.org'));
    await c.read(accountsProvider.notifier).logout('anna@example.org');
    expect(c.read(accountsProvider).value!.isEmpty, isTrue);
  });

  test('changing the name updates the session of the current account', () async {
    final c = container();
    final ctl = c.read(accountsProvider.notifier);
    await ctl.add(session('anna@example.org'));
    await ctl.add(session('boris@example.org'));
    await ctl.rename(const Names(nickname: 'Boris', first: '', last: '', style: NameStyle.nickname));
    expect(c.read(currentSessionProvider)?.displayName, 'Boris');
    final again = await container().read(accountsProvider.future);
    expect(again.accounts.map((s) => s.displayName), ['anna', 'Boris']);
  });

  test('"Find me by name" is read for the current account', () async {
    final prefs = <String, bool>{'anna@example.org': true};
    final c = ProviderContainer(
      overrides: [
        secretStoreProvider.overrideWithValue(store),
        discoverableFnsProvider.overrideWithValue(
          DiscoverableFns(read: (s) async => prefs[s.address] ?? false, write: (s, on) async => prefs[s.address] = on),
        ),
      ],
    );
    addTearDown(c.dispose);
    final sub = c.listen(discoverableProvider, (_, _) {});
    addTearDown(sub.close);
    await c.read(accountsProvider.future);
    final ctl = c.read(accountsProvider.notifier);
    await ctl.add(session('anna@example.org'));
    expect(await c.read(discoverableProvider.future), isTrue);
    await ctl.add(session('boris@example.org'));
    expect(await c.read(discoverableProvider.future), isFalse);
    await c.read(discoverableFnsProvider).write(session('boris@example.org'), true);
    c.invalidate(discoverableProvider);
    expect(await c.read(discoverableProvider.future), isTrue);
  });

  test('an account that is not open keeps its picture, also without a connection', () async {
    const names = Names(nickname: 'Anna', first: '', last: '', style: NameStyle.nickname);
    final settings = MemorySettingsBackend();
    ProviderContainer app({required bool online}) {
      final c = ProviderContainer(
        overrides: [
          secretStoreProvider.overrideWithValue(store),
          settingsBackendProvider.overrideWithValue(settings),
          profileFnsProvider.overrideWithValue(
            ProfileFns(
              read: (s) async => online
                  ? MyProfile(
                      avatar: 'koksha-file://example.org/${s.address}',
                      color: '#ff0000',
                      hideCommon: false,
                      names: names,
                      admin: false,
                    )
                  : throw StateError('offline'),
              color: (_, _) async {},
              hideCommon: (_, _) async {},
              compose: (n) => n.nickname,
            ),
          ),
        ],
      );
      addTearDown(c.dispose);
      return c;
    }

    final first = app(online: true);
    await first.read(accountsProvider.future);
    await first.read(accountsProvider.notifier).add(session('anna@example.org'));
    await first.read(accountsProvider.notifier).add(session('boris@example.org'));
    first.listen(otherAccountLookProvider('anna@example.org'), (_, _) {});
    first.listen(otherAccountLookProvider('boris@example.org'), (_, _) {});
    await pumpEventQueue();
    const look = (avatar: 'koksha-file://example.org/anna@example.org', color: '#ff0000');
    expect(first.read(otherAccountLookProvider('anna@example.org')), look);
    expect(first.read(otherAccountLookProvider('boris@example.org')).avatar, isNull);

    final later = app(online: false);
    await later.read(accountsProvider.future);
    later.listen(otherAccountLookProvider('anna@example.org'), (_, _) {});
    await pumpEventQueue();
    expect(later.read(otherAccountLookProvider('anna@example.org')), look);
  });
}
