// Phone: messages and calls come while the app is closed. Android keeps the app
// alive while its silent notification "connected" is shown; the native side is
// `ConnectionService.kt`.

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../accounts/accounts.dart';
import '../calls/calls.dart';
import '../language.dart';
import '../messaging/messaging.dart';
import '../platform.dart';
import '../settings/settings_registry.dart';
import '../settings/settings_store.dart';
import 'notifications.dart';

/// The service of the system that keeps the app alive.
abstract interface class ConnectionKeeper {
  /// [onCheck]: the phone woke up or changed its network. [onClosed]: the
  /// person swiped the app away.
  void listen({required void Function() onCheck, required void Function() onClosed});

  Future<void> start({required String title, required String channel});
  Future<void> stop();

  /// Ask once to let the app work while the phone sleeps.
  Future<void> askBattery();

  /// The page of the phone where its silent notification can be turned off.
  Future<void> openSettings();
}

class AndroidConnectionKeeper implements ConnectionKeeper {
  static const _channel = MethodChannel('koksha/connection');

  @override
  void listen({required void Function() onCheck, required void Function() onClosed}) {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'check') onCheck();
      if (call.method == 'closed') onClosed();
    });
  }

  @override
  Future<void> start({required String title, required String channel}) =>
      _channel.invokeMethod('start', {'title': title, 'channel': channel});

  @override
  Future<void> stop() => _channel.invokeMethod('stop');

  @override
  Future<void> askBattery() => _channel.invokeMethod('askBattery');

  @override
  Future<void> openSettings() => _channel.invokeMethod('openSettings');
}

final connectionKeeperProvider = Provider<ConnectionKeeper>((ref) => AndroidConnectionKeeper());

/// Turned on once at startup (see `SystemServices`).
final phoneConnectionProvider = Provider<void>((ref) {
  if (!isAndroid) return;
  final keeper = ref.watch(connectionKeeperProvider);
  final system = ref.watch(systemNotificationsProvider);

  keeper.listen(
    onCheck: () => ref.read(clientProvider)?.checkConnection(),
    // A closed app must not stay in a call unnoticed.
    onClosed: () => ref.read(activeCallProvider.notifier).leave().ignore(),
  );

  Future<void> update() async {
    // Until the accounts are read it is not known whether to connect.
    final accounts = ref.read(accountsProvider);
    if (!accounts.hasValue) return;
    final on = !accounts.requireValue.isEmpty && ref.read(settingsProvider.notifier).valueOf(stayConnectedSetting);
    if (!on) return keeper.stop();
    final L10n l = ref.read(l10nProvider);
    await keeper.start(title: l.connectionActive, channel: l.connectionChannel);
  }

  // The app outlives its window: the next one is new.
  var fresh = true;
  final windows = AppLifecycleListener(onDetach: () => fresh = true);
  ref.onDispose(windows.dispose);

  /// The app came to the screen: the system may ask the person now.
  Future<void> opened() async {
    final wasFresh = fresh;
    fresh = false;
    await system.opened(fresh: wasFresh);
    await update();
    final on = ref.read(settingsProvider.notifier).valueOf(stayConnectedSetting);
    if (on && ref.read(currentSessionProvider) != null) await keeper.askBattery();
  }

  // `null` until the accounts are read.
  ref.listen(accountsProvider.select((a) => a.value?.isEmpty), (_, _) => update().ignore());
  ref.listen(settingsProvider.select((values) => values[stayConnectedSetting.key]), (_, _) {
    update().then((_) => ref.read(appOnScreenProvider) ? opened() : null).ignore();
  });
  ref.listen(l10nProvider, (_, _) => update().ignore());
  // Every time the app comes to the screen: the system could have refused
  // before.
  ref.listen(appOnScreenProvider, (_, seen) {
    if (seen) opened().ignore();
  }, fireImmediately: true);
});

/// The person is not "online" while the app is closed or in the background;
/// during a call they are.
final phoneAwayProvider = Provider<void>((ref) {
  if (!isAndroid) return;
  final client = ref.watch(clientProvider);
  final inCall = ref.watch(activeCallProvider.select((c) => c != null));
  client?.setAway(away: !ref.watch(appOnScreenProvider) && !inCall);
});

/// An incoming call rings with the ringtone of the phone while the app is not in
/// front.
final phoneRingProvider = Provider<void>((ref) {
  if (!isAndroid) return;
  final system = ref.watch(systemNotificationsProvider);
  final call = ref.watch(ringingCallProvider);
  if (call == null || ref.watch(appActiveProvider)) return;
  final caller = call.members.where((m) => m.user == call.startedBy).firstOrNull?.name ?? call.startedBy;
  var over = false;
  ref.onDispose(() {
    over = true;
    system.hideRing().ignore();
  });
  Future<void> ring() async {
    final hidden = ref.read(systemNotifyHideProvider) == NotifyHide.all;
    final image = hidden ? null : await ref.read(notificationAvatarProvider)(call.startedBy, caller);
    final title = hidden ? ref.read(l10nProvider).appName : caller;
    if (!over) await system.showRing(title: title, payload: call.roomId, image: image);
  }

  ring().ignore();
});
