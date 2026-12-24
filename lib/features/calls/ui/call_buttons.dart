import 'dart:async';

// Call buttons with settings: microphone, camera, screen sharing. The gear on
// the button or the right mouse button opens its settings.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/calls/calls.dart';
import '../../../core/platform.dart';
import '../../../core/settings/setting.dart';
import '../../../core/settings/settings_registry.dart';
import '../../../core/settings/settings_request.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../settings/ui/settings_list.dart';
import 'camera_dialog.dart';
import 'screen_picker.dart';

class CallMicButton extends ConsumerWidget {
  const CallMicButton({super.key, required this.call});

  final ActiveCall call;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final on = call.micOn;
    return AppRoundButton(
      icon: on ? AppIcons.mic : AppIcons.micOff,
      tooltip: on ? l.callMicOff : l.callMicOn,
      tone: on ? AppRoundTone.normal : AppRoundTone.active,
      onPressed: ref.read(selfAudioProvider.notifier).toggleMic,
      moreTooltip: l.micOptions,
      onMore: (button) => unawaited(_menu(context, ref, button)),
    );
  }

  /// What is changed during a call; everything else is on the settings page.
  Future<void> _menu(BuildContext context, WidgetRef ref, Rect button) => showAppPanelAbove(
    context,
    button,
    child: _MicPanel(onAllSettings: () => ref.read(settingsRequestProvider.notifier).open(SettingsSection.calls)),
  );
}

/// Volumes, noise suppression and the devices right in a call.
class _MicPanel extends StatelessWidget {
  const _MicPanel({required this.onAllSettings});

  final VoidCallback onAllSettings;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SettingsList.only([
        callVolumeSetting,
        micGainSetting,
        autoGainSetting,
        noiseSuppressionSetting,
        micClicksSetting,
        micDenoiseSetting,
        micDenoiseAmountSetting,
        microphoneSetting,
        speakerSetting,
      ], brief: true),
      AppButton(
        label: L10n.of(context).micAllSettings,
        icon: AppIcons.settings,
        variant: AppButtonVariant.ghost,
        onPressed: () {
          Navigator.of(context).pop();
          onAllSettings();
        },
      ),
    ],
  );
}

class CallCameraButton extends ConsumerWidget {
  const CallCameraButton({super.key, required this.call});

  final ActiveCall call;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    return AppRoundButton(
      icon: AppIcons.camera,
      tooltip: call.cameraOn ? l.callCameraOff : l.callCameraOn,
      tone: call.cameraOn ? AppRoundTone.success : AppRoundTone.normal,
      onPressed: () => toggleCamera(context, ref),
      moreTooltip: l.cameraOptions,
      onMore: (button) => showCameraMenu(context, ref, button),
    );
  }
}

enum _Share { change, stop, video, sound, pen }

class CallScreenButton extends ConsumerWidget {
  const CallScreenButton({super.key, required this.call});

  final ActiveCall call;

  Future<void> _menu(BuildContext context, WidgetRef ref, Rect button) async {
    final l = L10n.of(context);
    final ctl = ref.read(activeCallProvider.notifier);
    final mode = ctl.sharedMode;
    // What this stream lacks from the start is not offered.
    final pick = await showAppMenuAbove<_Share>(context, button, [
      AppMenuItem(_Share.change, l.screenChange, icon: AppIcons.settings),
      if (mode == ScreenMode.both) ...[
        AppMenuItem(
          _Share.video,
          call.screenOn ? l.screenVideoPause : l.screenVideoResume,
          icon: call.screenOn ? AppIcons.hideOnline : AppIcons.showOnline,
        ),
        AppMenuItem(
          _Share.sound,
          call.screenSound ? l.screenSoundPause : l.screenSoundResume,
          icon: call.screenSound ? AppIcons.headphonesOff : AppIcons.headphones,
        ),
      ],
      if (ref.read(screenPenProvider.notifier).available)
        AppMenuItem(_Share.pen, ref.read(screenPenProvider) ? l.penStop : l.penStart, icon: AppIcons.draw),
      AppMenuItem(_Share.stop, l.callScreenStop, icon: AppIcons.screenStop, danger: true),
    ]);
    switch (pick) {
      case _Share.change:
        if (context.mounted) await pickAndShareScreen(context, ref);
      case _Share.pen:
        ref.read(screenPenProvider.notifier).toggle();
      case _Share.stop:
        await ctl.stopScreenShare();
      case _Share.video:
        await ctl.setScreenPart(video: !call.screenOn);
      case _Share.sound:
        await ctl.setScreenPart(sound: !call.screenSound);
      case null:
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!isDesktop) return const SizedBox.shrink();
    final l = L10n.of(context);
    final on = call.sharing;
    return AppRoundButton(
      icon: on ? AppIcons.screenStop : AppIcons.screenShare,
      tooltip: on ? l.callScreenStop : l.callScreenShare,
      tone: on ? AppRoundTone.success : AppRoundTone.normal,
      onPressed: on ? ref.read(activeCallProvider.notifier).stopScreenShare : () => pickAndShareScreen(context, ref),
      moreTooltip: l.screenOptions,
      onMore: on ? (button) => _menu(context, ref, button) : null,
    );
  }
}

/// Equalizer of the stream sound around the avatar.
class ScreenSoundRing extends ConsumerWidget {
  const ScreenSoundRing({super.key, required this.identity, required this.child});

  final String identity;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      AppEqualizer(levels: ref.watch(screenLevelsProvider(identity)).value ?? const [], child: child);
}

/// Recording: the conversation (sound, to the chat) or someone's stream (video,
/// to a file).
class CallRecordButton extends ConsumerWidget {
  const CallRecordButton({super.key, required this.call});

  final ActiveCall call;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final rec = ref.watch(recordingProvider);
    final on = rec.recording || rec.stream != null;
    return Builder(
      builder: (context) => AppRoundButton(
        icon: on ? AppIcons.recordStop : AppIcons.record,
        tooltip: rec.asking ? l.callRecordAsking : l.callRecord,
        tone: on ? AppRoundTone.danger : AppRoundTone.normal,
        onPressed: () => unawaited(_menu(context, ref)),
      ),
    );
  }

  Future<void> _menu(BuildContext context, WidgetRef ref) async {
    final l = L10n.of(context);
    final rec = ref.read(recordingProvider);
    final ctl = ref.read(recordingProvider.notifier);
    final streams = call.participants.where((p) => p.screenOn).toList();
    final box = context.findRenderObject()! as RenderBox;
    // The menu above the button; "choose" is an action, captions do not have
    // it.
    final act = await showAppMenuAbove<VoidCallback>(context, box.localToGlobal(Offset.zero) & box.size, [
      if (rec.recording)
        AppMenuItem(ctl.stop, l.callRecordCallStop, icon: AppIcons.recordStop, danger: true)
      else if (rec.forbidding.isNotEmpty)
        AppMenuItem(
          () {},
          l.callRecordForbidden(rec.forbidding.map(call.nameOf).toSet().join(', ')),
          icon: AppIcons.record,
        )
      else
        AppMenuItem(
          () => unawaited(ctl.start()),
          ctl.needsConsent ? l.callRecordCallAsk : l.callRecordCall,
          icon: AppIcons.record,
        ),
      const AppMenuItem.divider(),
      if (rec.stream != null)
        AppMenuItem(ctl.stopStream, l.callRecordStreamStop, icon: AppIcons.recordStop, danger: true)
      else if (streams.isEmpty)
        AppMenuItem(() {}, l.callRecordNoStreams, icon: AppIcons.screenShare)
      else
        for (final p in streams)
          AppMenuItem(
            () => unawaited(ctl.startStream(p.identity)),
            p.local ? l.callRecordMine : l.callRecordStream(call.nameOf(p.identity)),
            icon: AppIcons.screenShare,
          ),
    ]);
    act?.call();
  }
}
