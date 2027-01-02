// System notifications: the only place where the app talks to
// flutter_local_notifications. Other code sees [SystemNotifications].

import 'dart:typed_data';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../l10n/l10n.dart';

/// Showing operating system notifications.
abstract interface class SystemNotifications {
  /// Prepare. [onTap] gets what was passed to [show] as `payload`.
  Future<void> init(void Function(String payload) onTap);

  /// Android: the app came to the screen. Asks for permission; for a [fresh]
  /// window also learns whether a notification opened it.
  Future<void> opened({required bool fresh});

  /// Show a notification; the same [id] replaces the previous one. [image] is a
  /// file with the sender's round avatar, [picture] with the picture of the message. On a computer the sound is the app's
  /// own, not the system one.
  Future<void> show({
    required int id,
    required String title,
    required String body,
    required String payload,
    String? image,
    String? picture,
    bool silent = false,
  });

  /// Take a notification away: what it told about has been seen elsewhere.
  Future<void> hide(int id);

  /// Android: a permanent notification of the current call, with which the
  /// system lets it go on when the app is not on the screen. [mic], [camera] and
  /// [screen]: what the call uses; allowed only while the app is on the screen.
  Future<void> showCall({
    required String title,
    required String payload,
    required bool mic,
    required bool camera,
    required bool screen,
  });
  Future<void> hideCall();

  /// Android: an incoming call, rings until it is hidden or swiped away.
  Future<void> showRing({required String title, required String payload, String? image});
  Future<void> hideRing();
}

/// Real notifications of Windows, Android and Linux.
class LocalSystemNotifications implements SystemNotifications {
  LocalSystemNotifications(this._texts);

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  static const _channelId = 'messages';
  static const _callChannelId = 'call';
  static const _callId = 1;
  static const _ringChannelId = 'ring';
  // 2 is taken by `ConnectionService.kt`.
  static const _ringId = 3;

  /// `Notification.FLAG_INSISTENT`: the sound repeats.
  static const _insistent = 4;

  Future<void>? _initialized;
  void Function(NotificationResponse r)? _onTap;

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  /// Texts in the current language.
  final L10n Function() _texts;
  L10n get _l => _texts();

  @override
  Future<void> init(void Function(String payload) onTap) => _initialized = _init(onTap);

  Future<void> _init(void Function(String payload) onTap) async {
    void handle(NotificationResponse r) {
      final p = r.payload;
      if (p != null && p.isNotEmpty) onTap(p);
    }

    _onTap = handle;
    _ready =
        await _plugin.initialize(
          settings: InitializationSettings(
            android: const AndroidInitializationSettings('ic_stat'),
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
  }

  @override
  Future<void> opened({required bool fresh}) async {
    await _initialized;
    if (fresh) {
      final launch = await _plugin.getNotificationAppLaunchDetails();
      final r = launch?.notificationResponse;
      if (launch?.didNotificationLaunchApp == true && r != null) _onTap?.call(r);
    }
    await _android?.requestNotificationsPermission();
  }

  @override
  Future<void> show({
    required int id,
    required String title,
    required String body,
    required String payload,
    String? image,
    String? picture,
    bool silent = false,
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
          silent: silent,
          largeIcon: image == null ? null : FilePathAndroidBitmap(image),
          styleInformation: picture == null
              ? null
              : BigPictureStyleInformation(FilePathAndroidBitmap(picture), summaryText: body),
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
            if (picture != null) WindowsImage(Uri.file(picture, windows: true), altText: body),
          ],
        ),
      ),
    );
  }

  @override
  Future<void> hide(int id) async {
    if (_ready) await _plugin.cancel(id: id);
  }

  @override
  Future<void> showCall({
    required String title,
    required String payload,
    required bool mic,
    required bool camera,
    required bool screen,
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
        if (screen) AndroidServiceForegroundType.foregroundServiceTypeMediaProjection,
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

  @override
  Future<void> showRing({required String title, required String payload, String? image}) async {
    if (!_ready) return;
    await _plugin.show(
      id: _ringId,
      title: title,
      body: _l.callIncoming,
      payload: payload,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _ringChannelId,
          _l.ringChannel,
          importance: Importance.max,
          priority: Priority.max,
          category: AndroidNotificationCategory.call,
          visibility: NotificationVisibility.public,
          sound: const UriAndroidNotificationSound('content://settings/system/ringtone'),
          audioAttributesUsage: AudioAttributesUsage.notificationRingtone,
          vibrationPattern: Int64List.fromList([0, 800, 1200, 800, 1200]),
          additionalFlags: Int32List.fromList([_insistent]),
          largeIcon: image == null ? null : FilePathAndroidBitmap(image),
          timeoutAfter: const Duration(minutes: 1).inMilliseconds,
        ),
      ),
    );
  }

  @override
  Future<void> hideRing() async {
    if (_ready) await _plugin.cancel(id: _ringId);
  }
}
