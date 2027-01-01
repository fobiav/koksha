import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/calls/calls.dart';
import '../../../core/errors.dart';
import '../../../core/settings/setting.dart';
import '../../../core/settings/settings_registry.dart';
import '../../../core/settings/settings_store.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../settings/ui/settings_list.dart';

/// The camera button: turns off at once, turns on through a window with a
/// preview, to see yourself first.
Future<void> toggleCamera(BuildContext context, WidgetRef ref) async {
  final ctl = ref.read(activeCallProvider.notifier);
  if (ref.read(activeCallProvider)?.cameraOn == true) return ctl.setCamera(false);
  final preview = ref.read(cameraPreviewProvider)();
  final ok = await showAppDialog<bool>(
    context,
    title: L10n.of(context).cameraTitle,
    content: (_) => _CameraSetup(preview),
    actions: (ctx) => [
      AppButton(
        label: L10n.of(ctx).commonCancel,
        variant: AppButtonVariant.ghost,
        onPressed: () => Navigator.of(ctx).pop(),
      ),
      AppButton(
        label: L10n.of(ctx).cameraTurnOn,
        icon: AppIcons.camera,
        variant: AppButtonVariant.primary,
        onPressed: () => Navigator.of(ctx).pop(true),
      ),
    ],
  );
  // The window is still fading out here: the camera is let go now, so that the
  // call can take it.
  await preview.stop().catchError((Object _) {});
  if (ok != true) return;
  try {
    await ctl.setCamera(true);
  } on CameraUnavailable {
    if (context.mounted) showAppToast(context, L10n.of(context).cameraFailed, tone: AppStatusTone.danger);
  } catch (e) {
    if (context.mounted) showError(context, e);
  }
}

/// Camera menu: which one and "Preview and turn on".
Future<void> showCameraMenu(BuildContext context, WidgetRef ref, Rect button) async {
  final l = L10n.of(context);
  final store = ref.read(settingsProvider.notifier);
  final on = ref.read(activeCallProvider)?.cameraOn == true;
  final current = store.valueOf(cameraSetting);
  final picked = await showAppLiveMenuAbove<(String?,)>(
    context,
    button,
    (_, menu) => DevicesOf(
      MediaKind.camera,
      builder: (cameras) => menu([
        for (final (id, name) in cameras)
          AppMenuItem((id,), name, icon: id == current ? AppIcons.sent : AppIcons.camera),
        const AppMenuItem.divider(),
        AppMenuItem(
          (null,),
          on ? l.callCameraOff : l.cameraPreviewAndOn,
          icon: on ? AppIcons.cameraOff : AppIcons.showOnline,
        ),
      ]),
    ),
  );
  if (picked == null || !context.mounted) return;
  if (picked.$1 case final id?) {
    store.set(cameraSetting, id);
  } else {
    await toggleCamera(context, ref);
  }
}

/// Keeps the chosen camera open while it is on the screen: another one chosen
/// in the settings takes its place.
class CameraFeed extends ConsumerStatefulWidget {
  const CameraFeed({super.key, required this.preview, this.cover = false, required this.builder});

  final CameraPreview preview;

  /// See [CameraPreview.view].
  final bool cover;

  /// Gets the picture, or `null` and why: the camera is still opening or it
  /// [failed].
  final Widget Function(BuildContext context, Widget? picture, {required bool failed}) builder;

  @override
  ConsumerState<CameraFeed> createState() => _CameraFeedState();
}

class _CameraFeedState extends ConsumerState<CameraFeed> {
  CameraPreview get _preview => widget.preview;
  late String _device;
  bool _ready = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _device = ref.read(settingsProvider.notifier).valueOf(cameraSetting);
    _open();
  }

  Future<void> _open() async {
    final device = _device;
    var failed = false;
    try {
      await _preview.start(device);
    } catch (_) {
      failed = true;
    }
    if (!mounted) {
      // The window was closed while the camera was opening.
      await _preview.stop();
      return;
    }
    if (device != _device) return _open();
    setState(() {
      _ready = !failed;
      _failed = failed;
    });
  }

  @override
  void dispose() {
    _preview.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(settingsProvider, (_, _) {
      final device = ref.read(settingsProvider.notifier).valueOf(cameraSetting);
      if (device == _device) return;
      _device = device;
      final opening = !_ready && !_failed;
      setState(() => _ready = _failed = false);
      if (!opening) _open();
    });
    final mirror = watchSetting(ref, cameraMirrorSetting);
    return widget.builder(
      context,
      _ready ? _preview.view(mirror: mirror, cover: widget.cover) : null,
      failed: _failed,
    );
  }
}

class _CameraSetup extends ConsumerWidget {
  const _CameraSetup(this.preview);

  final CameraPreview preview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CameraFeed(
          preview: preview,
          builder: (_, picture, {required failed}) =>
              AppMediaFrame(text: failed ? l.cameraFailed : l.cameraOpening, child: picture),
        ),
        const AppGap.m(),
        SettingsList.only([cameraSetting, cameraQualitySetting]),
        AppCheckbox(
          value: watchSetting(ref, cameraMirrorSetting),
          label: l.cameraMirror,
          description: l.cameraMirrorNote,
          onChanged: (v) => ref.read(settingsProvider.notifier).set(cameraMirrorSetting, v),
        ),
      ],
    );
  }
}

/// Devices of one kind for a menu, "Default" first. The menu does not wait for
/// the list.
class DevicesOf extends ConsumerWidget {
  const DevicesOf(this.kind, {super.key, required this.builder});

  final MediaKind kind;

  /// Gets the id and the name of each device.
  final Widget Function(List<(String, String)> devices) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) => builder([
    ('', L10n.of(context).deviceDefault),
    for (final d in ref.watch(mediaDevicesProvider).value ?? const <MediaDeviceInfo>[])
      if (d.kind == kind) (d.id, d.name),
  ]);
}
