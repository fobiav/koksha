import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/core/accounts/accounts.dart';
import 'package:koksha/core/messaging/messaging.dart';
import 'package:koksha/core/notifications/connection.dart';
import 'package:koksha/core/notifications/notifications.dart';
import 'package:koksha/core/platform.dart';
import 'package:koksha/core/settings/settings_registry.dart';
import 'package:koksha/core/settings/settings_store.dart';

import 'support/fake_client.dart';
import 'support/fake_notifications.dart';

class FakeKeeper implements ConnectionKeeper {
  final calls = <String>[];
  late void Function() check;
  late void Function() closed;

  @override
  void listen({required void Function() onCheck, required void Function() onClosed}) {
    check = onCheck;
    closed = onClosed;
  }

  @override
  Future<void> start({required String title, required String channel}) async => calls.add('start');

  @override
  Future<void> stop() async => calls.add('stop');

  @override
  Future<void> askBattery() async => calls.add('battery');

  @override
  Future<void> openSettings() async => calls.add('settings');
}

class FakeAccounts extends AccountsController {
  FakeAccounts(this.value);

  final AccountsState value;

  @override
  Future<AccountsState> build() async => value;

  void logOut() => state = const AsyncData(AccountsState());
}

CallInfo callFrom(String user) => CallInfo(
  roomId: '!r',
  callId: 'c1',
  startedBy: user,
  startedAt: 1,
  members: [CallMemberInfo(user: user, name: 'Anna', deviceId: 'A', joinedAt: 1, muted: false, me: false)],
);

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  late FakeClient client;
  late FakeKeeper keeper;
  late FakeNotifications system;

  setUp(() {
    // ignore: invalid_use_of_visible_for_testing_member
    debugPhoneOverride = true;
    client = FakeClient();
    keeper = FakeKeeper();
    system = FakeNotifications();
  });
  // ignore: invalid_use_of_visible_for_testing_member
  tearDown(() => debugPhoneOverride = null);

  /// Turns of the event loop, not a fixed time: the first run of the code may
  /// take longer than any short wait.
  Future<void> flush() async {
    for (var i = 0; i < 20; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  Future<void> window(List<AppLifecycleState> states) async {
    for (final s in states) {
      binding.handleAppLifecycleStateChanged(s);
    }
    await flush();
  }

  const open = [AppLifecycleState.detached, AppLifecycleState.resumed];
  const hide = [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused];

  ProviderContainer container({bool account = true}) {
    final c = ProviderContainer(
      overrides: [
        clientProvider.overrideWithValue(client),
        connectionKeeperProvider.overrideWithValue(keeper),
        systemNotificationsProvider.overrideWithValue(system),
        notificationAvatarProvider.overrideWithValue((address, name) async => null),
        accountsProvider.overrideWith(
          () => FakeAccounts(AccountsState(accounts: [if (account) fakeSession], current: fakeSession.address)),
        ),
      ],
    );
    addTearDown(c.dispose);
    for (final p in [phoneConnectionProvider, phoneAwayProvider, phoneRingProvider]) {
      c.listen(p, (_, _) {});
    }
    return c;
  }

  test('the connection is kept while there is an account and the setting is on', () async {
    await window([AppLifecycleState.resumed]);
    final c = container();
    await flush();
    expect(keeper.calls, isNot(contains('stop')));
    expect(keeper.calls, containsAllInOrder(['start', 'battery']));

    keeper.calls.clear();
    c.read(settingsProvider.notifier).set(stayConnectedSetting, false);
    await flush();
    expect(keeper.calls, isNot(contains('start')));
    expect(keeper.calls, isNot(contains('battery')));
    expect(keeper.calls, contains('stop'));
    keeper.calls.clear();
    c.read(settingsProvider.notifier).set(stayConnectedSetting, true);
    await flush();
    expect(keeper.calls, containsAllInOrder(['start', 'battery']));
    expect(keeper.calls, isNot(contains('stop')));

    (c.read(accountsProvider.notifier) as FakeAccounts).logOut();
    await flush();
    expect(keeper.calls.last, 'stop');

    keeper.check();
    expect(client.calls, contains('check connection'));
  });

  test('without the window: nothing is asked, the person is not online', () async {
    await window([AppLifecycleState.resumed, ...hide, AppLifecycleState.detached]);
    container();
    await flush();
    expect(keeper.calls, isNot(contains('battery')));
    expect(system.openings, isEmpty);
    expect(client.awayCalls.last, isTrue);

    await window([AppLifecycleState.resumed]);
    expect(client.awayCalls.last, isFalse);
    expect(system.openings, [true]);
    // Back from the background it is the same window, after closing a new one.
    await window([...hide, AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]);
    expect(system.openings, [true, false]);
    await window([...hide, ...open]);
    expect(system.openings, [true, false, true]);
  });

  test('a call rings with the ringtone of the phone until the app is opened or the call ends', () async {
    await window([AppLifecycleState.resumed, ...hide]);
    container();
    void push(CallInfo? call) =>
        client.push(ClientUpdate(muted: false, kind: UpdateKind.call, roomId: '!r', users: const [], call: call));
    push(callFrom('@anna:x'));
    await flush();
    expect(system.calls, ['ring Anna !r']);
    await window([AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]);
    expect(system.calls, ['ring Anna !r', 'quiet']);

    await window(hide);
    expect(system.calls.last, 'ring Anna !r');
    push(null);
    await flush();
    expect(system.calls.last, 'quiet');
  });
}
