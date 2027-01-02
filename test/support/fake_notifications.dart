import 'package:koksha/core/notifications/notifications.dart';

class FakeNotifications implements SystemNotifications {
  final shown = <({int id, String title, String body, String payload, String? image, String? picture})>[];
  void Function(String payload)? tap;

  @override
  Future<void> init(void Function(String payload) onTap) async => tap = onTap;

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
    shown.add((id: id, title: title, body: body, payload: payload, image: image, picture: picture));
    if (silent) this.silent.add(payload);
  }

  /// Chats whose notification came without a sound.
  final silent = <String>[];

  final hidden = <int>[];

  @override
  Future<void> hide(int id) async => hidden.add(id);

  @override
  Future<void> showCall({
    required String title,
    required String payload,
    required bool mic,
    required bool camera,
    required bool screen,
  }) async => calls.add('$title $payload mic:$mic camera:$camera${screen ? ' screen' : ''}');

  @override
  Future<void> hideCall() async => calls.add('end');

  @override
  Future<void> opened({required bool fresh}) async => openings.add(fresh);

  final openings = <bool>[];

  @override
  Future<void> showRing({required String title, required String payload, String? image}) async =>
      calls.add('ring $title $payload');

  @override
  Future<void> hideRing() async => calls.add('quiet');

  final calls = <String>[];
}
