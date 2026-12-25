// What a call needs of the phone (android/.../PhoneCall.kt).

import 'package:flutter/services.dart';

import '../platform.dart';

abstract final class PhoneCall {
  static const _channel = MethodChannel('koksha/call');

  /// The processor and Wi-Fi do not fall asleep with the screen off: the camera
  /// and the voice go on when the phone is locked.
  static Future<void> awake({required bool on}) async {
    if (isAndroid) await _channel.invokeMethod<void>('awake', on).catchError((Object _) {});
  }

  /// [onStop]: the system has ended the capture of the screen: from its own
  /// panel, or because the phone was locked.
  static Future<void> watchScreen(String track, void Function() onStop) async {
    if (!isAndroid) return;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'screenStopped' && call.arguments == track) onStop();
    });
    await _channel.invokeMethod<void>('watchScreen', track);
  }
}
