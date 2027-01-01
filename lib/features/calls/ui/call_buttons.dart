// Call buttons with settings: microphone, camera, screen sharing. The gear on
// the button or the right mouse button opens its settings.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/calls/calls.dart';
import '../../../core/calls/microphone.dart' show micTunedProvider;
import '../../../core/extensions/extensions.dart';
import '../../../core/platform.dart';
import '../../../core/settings/setting.dart';
import '../../../core/settings/settings_registry.dart';
import '../../../core/settings/settings_request.dart';
import '../../../core/settings/settings_store.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import 'camera_dialog.dart';
import 'draw_layer.dart';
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

  /// As short as the menu of the camera: the device, what is switched most and
  /// the way to the rest.
  Future<void> _menu(BuildContext context, WidgetRef ref, Rect button) async {
    final l = L10n.of(context);
    final store = ref.read(settingsProvider.notifier);
    // How much is done to the voice; on a phone, to the noise. The own rack decides on its own.
    final ChoiceSetting<Object>? voice = isAndroid
        ? phoneNoiseSetting
        : ref.read(micTunedProvider)
        ? null
        : store.valueOf(voiceVersionSetting) == VoiceVersion.legacy
        ? voiceVersionSetting
        : voiceLevelSetting;
    final (mic, speaker) = (store.valueOf(microphoneSetting), store.valueOf(speakerSetting));
    final picked = await showAppLiveMenuAbove<Object>(
      context,
      button,
      (_, menu) => DevicesOf(
        MediaKind.microphone,
        builder: (mics) => DevicesOf(
          MediaKind.speaker,
          builder: (speakers) => menu([
            for (final (id, name) in mics) AppMenuItem(id, name, icon: id == mic ? AppIcons.sent : AppIcons.mic),
            const AppMenuItem.divider(),
            AppMenuItem(
              _MicMenu.speakers,
              speaker.isEmpty
                  ? l.settingSpeaker
                  : speakers.firstWhere((s) => s.$1 == speaker, orElse: () => ('', l.deviceMissing)).$2,
              icon: AppIcons.headphones,
            ),
            const AppMenuItem.divider(),
            if (voice != null) ...[
              AppMenuItem(
                _MicMenu.voice,
                '${voice.title(l)}: ${voice.options.firstWhere((o) => o.value == store.valueOf(voice)).label(l)}',
                icon: AppIcons.sliders,
              ),
              const AppMenuItem.divider(),
            ],
            AppMenuItem(_MicMenu.settings, l.micAllSettings, icon: AppIcons.settings),
          ]),
        ),
      ),
    );
    switch (picked) {
      case final String id:
        store.set(microphoneSetting, id);
      case _MicMenu.voice when context.mounted && voice != null:
        final next = await showAppLiveMenuAbove<Object>(
          context,
          button,
          (_, menu) => menu([
            for (final o in voice.options)
              AppMenuItem(
                o.value,
                o.label(l),
                icon: o.value == store.valueOf(voice) ? AppIcons.sent : AppIcons.sliders,
              ),
          ]),
        );
        if (next != null) store.set(voice, next);
      case _MicMenu.settings:
        ref.read(settingsRequestProvider.notifier).open(SettingsSection.calls);
      case _MicMenu.speakers when context.mounted:
        final id = await showAppLiveMenuAbove<String>(
          context,
          button,
          (_, menu) => DevicesOf(
            MediaKind.speaker,
            builder: (speakers) => menu([
              for (final (id, name) in speakers)
                AppMenuItem(id, name, icon: id == speaker ? AppIcons.sent : AppIcons.headphones),
            ]),
          ),
        );
        if (id != null) store.set(speakerSetting, id);
    }
  }
}

enum _MicMenu { speakers, voice, settings }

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

enum _Share { change, stop, video, sound, pen, perm }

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
      AppMenuItem(_Share.perm, l.drawPerm, icon: AppIcons.group),
      AppMenuItem(_Share.stop, l.callScreenStop, icon: AppIcons.screenStop, danger: true),
    ]);
    switch (pick) {
      case _Share.change:
        if (context.mounted) await pickAndShareScreen(context, ref);
      case _Share.pen:
        ref.read(screenPenProvider.notifier).toggle();
      case _Share.perm:
        if (context.mounted) await showDrawPermDialog(context);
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
    if (!isDesktop && !isAndroid) return const SizedBox.shrink();
    final l = L10n.of(context);
    final on = call.sharing;
    return AppRoundButton(
      icon: on ? AppIcons.screenStop : AppIcons.screenShare,
      tooltip: on ? l.callScreenStop : l.callScreenShare,
      tone: on ? AppRoundTone.success : AppRoundTone.normal,
      onPressed: on
          ? ref.read(activeCallProvider.notifier).stopScreenShare
          : () => isAndroid ? sharePhoneScreen(context, ref) : pickAndShareScreen(context, ref),
      moreTooltip: l.screenOptions,
      onMore: on && isDesktop ? (button) => _menu(context, ref, button) : null,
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

/// What extensions add to a call: the extension and its button.
final callExtensionButtonsProvider = Provider(
  (ref) => [
    for (final e in ref.watch(extensionsProvider).running)
      for (final b in e.callButtons) (e.id, b),
  ],
);

/// Buttons of extensions in a call ([callExtensionButtonsProvider]), in one menu.
class CallExtensionsButton extends ConsumerWidget {
  const CallExtensionsButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Builder(
    builder: (context) => AppRoundButton(
      icon: AppIcons.extension,
      tooltip: L10n.of(context).extTitle,
      onPressed: () async {
        final box = context.findRenderObject()! as RenderBox;
        final picked = await showAppMenuAbove<(String, String)>(context, box.localToGlobal(Offset.zero) & box.size, [
          for (final (id, b) in ref.read(callExtensionButtonsProvider))
            AppMenuItem((id, b.id), '${b.icon} ${b.title}'.trim()),
        ]);
        if (picked case (final id, final button)) ref.read(extensionsProvider.notifier).button(id, button);
      },
    ),
  );
}
