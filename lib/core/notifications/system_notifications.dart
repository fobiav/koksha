// System notifications: the only place where the app talks to
// flutter_local_notifications. Other code sees [SystemNotifications].

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../l10n/l10n.dart';
import '../platform.dart';

/// Showing operating system notifications.
abstract interface class SystemNotifications {
  /// Prepare (on Android asks for permission). [onTap] gets what was passed to
  /// [show] as `payload`.
  Future<void> init(void Function(String payload) onTap);

  /// Show a notification; the same [id] replaces the previous one. [image] is a
  /// file with the sender's round avatar. On a computer the sound is the app's
  /// own, not the system one.
  Future<void> show({
    required int id,
    required String title,
    required String body,
    required String payload,
    String? image,
  });

  /// Android: a permanent notification of the current call, with which the
  /// system lets it go on when the app is not on the screen. [mic] and [camera]:
  /// what the call uses; allowed only while the app is on the screen.
  Future<void> showCall({required String title, required String payload, required bool mic, required bool camera});
  Future<void> hideCall();
}

/// Real notifications of Windows, Android and Linux.
class LocalSystemNotifications implements SystemNotifications {
  LocalSystemNotifications(this._texts);

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  static const _channelId = 'messages';
  static const _callChannelId = 'call';
  static const _callId = 1;

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  /// Texts in the current language.
  final L10n Function() _texts;
  L10n get _l => _texts();

  @override
  Future<void> init(void Function(String payload) onTap) async {
    void handle(NotificationResponse r) {
      final p = r.payload;
      if (p != null && p.isNotEmpty) onTap(p);
    }

    _ready =
        await _plugin.initialize(
          settings: InitializationSettings(
            android: const AndroidInitializationSettings('@mipmap/ic_launcher'),
            linux: LinuxInitializationSettings(defaultActionName: _l.trayOpen),
            windows: WindowsInitializationSettings(
              appName: _l.appName,
              appUserModelId: 'Koksha.Client',
              guid: '6f1c0b52-4f0e-4d8a-9a57-3c2e1d7b9e41',
            ),
          ),
          onDidReceiveNotificationResponse: handle,
        ) ??
        false;
    if (isAndroid) {
      await _android?.requestNotificationsPermission();
      // The app was opened by pressing a notification.
      final launch = await _plugin.getNotificationAppLaunchDetails();
      final r = launch?.notificationResponse;
      if (launch?.didNotificationLaunchApp == true && r != null) handle(r);
    }
  }

  @override
  Future<void> show({
    required int id,
    required String title,
    required String body,
    required String payload,
    String? image,
  }) async {
    if (!_ready) return;
    await _plugin.show(
      id: id,
      title: title,
      body: body,
      payload: payload,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _l.notificationChannel,
          importance: Importance.high,
          priority: Priority.high,
          category: AndroidNotificationCategory.message,
          largeIcon: image == null ? null : FilePathAndroidBitmap(image),
        ),
        linux: LinuxNotificationDetails(suppressSound: true, icon: image == null ? null : FilePathLinuxIcon(image)),
        windows: WindowsNotificationDetails(
          audio: WindowsNotificationAudio.silent(),
          images: [
            if (image != null)
              WindowsImage(
                Uri.file(image, windows: true),
                altText: title,
                placement: WindowsImagePlacement.appLogoOverride,
                crop: WindowsImageCrop.circle,
              ),
          ],
        ),
      ),
    );
  }

  @override
  Future<void> showCall({
    required String title,
    required String payload,
    required bool mic,
    required bool camera,
  }) async {
    if (!_ready) return;
    await _android?.startForegroundService(
      id: _callId,
      title: title,
      body: _l.callChannel,
      payload: payload,
      // Killed together with the app: a call cannot be restored by the service.
      startType: AndroidServiceStartType.startNotSticky,
      foregroundServiceTypes: {
        AndroidServiceForegroundType.foregroundServiceTypeMediaPlayback,
        if (mic) AndroidServiceForegroundType.foregroundServiceTypeMicrophone,
        if (camera) AndroidServiceForegroundType.foregroundServiceTypeCamera,
      },
      notificationDetails: AndroidNotificationDetails(
        _callChannelId,
        _l.callChannel,
        importance: Importance.low,
        priority: Priority.low,
        category: AndroidNotificationCategory.call,
        ongoing: true,
        autoCancel: false,
        usesChronometer: true,
      ),
    );
  }

  @override
  Future<void> hideCall() async => _android?.stopForegroundService();
}
