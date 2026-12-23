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
}

/// Real notifications of Windows, Android and Linux.
class LocalSystemNotifications implements SystemNotifications {
  LocalSystemNotifications(this._texts);

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  static const _channelId = 'messages';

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
      await _plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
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
}
