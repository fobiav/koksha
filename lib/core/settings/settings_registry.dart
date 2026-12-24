// Settings registry: all app settings in one list.

import '../../l10n/l10n.dart';
import '../../ui/kit/kit.dart' show DrawTool, drawToolName;
import '../../ui/theme/themes.dart';
import '../calls/call_engine.dart';
import '../platform.dart';
import '../sound/sound_themes.dart';
import 'setting.dart';

/// Interface language; empty means as in the system. Every language names
/// itself in its own file.
final languageSetting = ChoiceSetting<String>(
  key: 'appearance.language',
  section: SettingsSection.appearance,
  title: (l) => l.languageTitle,
  defaultValue: '',
  options: [
    SettingOption('', (l) => l.languageSystem),
    for (final locale in L10n.supportedLocales)
      SettingOption(locale.languageCode, (_) => lookupL10n(locale).languageName),
  ],
);

/// The language was already asked on the first launch.
final languageAskedSetting = ToggleSetting(
  key: 'appearance.language_asked',
  section: SettingsSection.appearance,
  title: (l) => l.languageTitle,
  defaultValue: false,
);

/// Theme.
final themeSetting = ChoiceSetting<AppThemeId>(
  key: 'appearance.theme',
  section: SettingsSection.appearance,
  title: (l) => l.settingTheme,
  description: (l) => l.settingThemeDescription,
  defaultValue: AppThemeId.dark,
  options: [
    SettingOption(AppThemeId.dark, (l) => l.themeDark),
    SettingOption(AppThemeId.gray, (l) => l.themeGray),
    SettingOption(AppThemeId.night, (l) => l.themeNight),
    SettingOption(AppThemeId.light, (l) => l.themeLight),
  ],
);

/// Which dark theme "Night mode" returns to after the light one.
final lastDarkThemeSetting = ChoiceSetting<AppThemeId>(
  key: 'appearance.last_dark',
  section: SettingsSection.appearance,
  title: (l) => l.themeDark,
  defaultValue: AppThemeId.dark,
  options: themeSetting.options,
);

/// Notifications about new messages.
final notificationsSetting = ToggleSetting(
  key: 'notifications.enabled',
  section: SettingsSection.notifications,
  title: (l) => l.settingNotifications,
  description: (l) => l.settingNotificationsDescription,
  defaultValue: true,
);

/// Phone: messages and calls come while the app is closed.
final stayConnectedSetting = ToggleSetting(
  key: 'notifications.stay_connected',
  section: SettingsSection.notifications,
  title: (l) => l.settingStayConnected,
  description: (l) => l.settingStayConnectedDescription,
  defaultValue: true,
  visible: () => isAndroid,
);

/// Notifications in windows of our own instead of the system ones: Windows 10
/// silently drops those of the system in many cases.
final popupsSetting = ToggleSetting(
  key: 'notifications.popups',
  section: SettingsSection.notifications,
  title: (l) => l.settingPopups,
  description: (l) => l.settingPopupsDescription,
  defaultValue: isWindows10,
  visible: () => isWindows,
);

/// Show message text in notifications.
final notificationPreviewSetting = ToggleSetting(
  key: 'notifications.preview',
  section: SettingsSection.notifications,
  title: (l) => l.settingNotificationPreview,
  description: (l) => l.settingNotificationPreviewDescription,
  defaultValue: true,
);

/// Which messages to notify about.
enum NotifyMode { all, personal, off }

final notifyModeSetting = ChoiceSetting<NotifyMode>(
  key: 'notifications.mode',
  section: SettingsSection.notifications,
  title: (l) => l.settingNotifyMode,
  defaultValue: NotifyMode.all,
  options: [
    SettingOption(NotifyMode.all, (l) => l.notifyAll),
    SettingOption(NotifyMode.personal, (l) => l.notifyPersonal),
    SettingOption(NotifyMode.off, (l) => l.notifyOff),
  ],
);

/// Own sound of a new message.
final messageSoundSetting = ToggleSetting(
  key: 'notifications.sound',
  section: SettingsSection.notifications,
  title: (l) => l.settingMessageSound,
  description: (l) => l.settingMessageSoundDescription,
  defaultValue: true,
);

/// A card at the top of the window about a message in another chat.
final noticeCardsSetting = ToggleSetting(
  key: 'notifications.cards',
  section: SettingsSection.notifications,
  title: (l) => l.settingNoticeCards,
  description: (l) => l.settingNoticeCardsDescription,
  defaultValue: true,
);

/// Microphone, speakers and camera for calls.
final microphoneSetting = DeviceSetting(
  key: 'calls.microphone',
  section: SettingsSection.calls,
  title: (l) => l.settingMicrophone,
  kind: MediaKind.microphone,
);
final speakerSetting = DeviceSetting(
  key: 'calls.speaker',
  section: SettingsSection.calls,
  title: (l) => l.settingSpeaker,
  kind: MediaKind.speaker,
);
final cameraSetting = DeviceSetting(
  key: 'calls.camera',
  section: SettingsSection.calls,
  title: (l) => l.settingCamera,
  kind: MediaKind.camera,
);

/// Everything heard in calls: people and streams together, on top of the volume
/// of each.
final callVolumeSetting = RangeSetting(
  key: 'calls.volume',
  section: SettingsSection.calls,
  title: (l) => l.settingCallVolume,
  defaultValue: 100,
  min: 0,
  max: 200,
  format: (l, v) => l.callVolumePercent(v.round()),
);

/// The microphone is always open (off: it opens by the threshold).
final micAutoSetting = ToggleSetting(
  key: 'calls.mic_auto',
  section: SettingsSection.calls,
  title: (l) => l.settingMicAuto,
  description: (l) => l.settingMicAutoDescription,
  defaultValue: true,
  visible: () => isWindows,
  advanced: true,
);

/// Sensitivity threshold, dB: quieter keeps the microphone silent.
final micThresholdSetting = RangeSetting(
  key: 'calls.mic_threshold',
  section: SettingsSection.calls,
  title: (l) => l.settingMicThreshold,
  description: (l) => l.settingMicThresholdDescription,
  defaultValue: -50,
  min: -70,
  max: -10,
  format: (l, v) => l.decibels(v.round().toString()),
  disabledBy: micAutoSetting,
  visible: () => isWindows,
  advanced: true,
);

/// Microphone gain, dB.
final micGainSetting = RangeSetting(
  key: 'calls.mic_gain',
  section: SettingsSection.calls,
  title: (l) => l.settingMicGain,
  defaultValue: 0,
  min: -12,
  max: 18,
  format: (l, v) => l.decibels('${v > 0 ? '+' : ''}${v.round()}'),
  visible: () => isWindows,
);

/// Microphone noise suppression.
final noiseSuppressionSetting = ToggleSetting(
  key: 'calls.noise_suppression',
  section: SettingsSection.calls,
  title: (l) => l.settingNoiseSuppression,
  description: (l) => l.settingNoiseSuppressionDescription,
  defaultValue: true,
);

/// Remove clicks of the mouse and the keyboard (a neural network in the core).
final micClicksSetting = ToggleSetting(
  key: 'calls.mic_clicks',
  section: SettingsSection.calls,
  title: (l) => l.settingMicClicks,
  description: (l) => l.settingMicClicksDescription,
  defaultValue: false,
  visible: () => isWindows,
);

/// Remove the noise recorded as a sample (see `NoiseSamples`).
final micDenoiseSetting = ToggleSetting(
  // Another name on purpose: calibration used to turn it on by itself.
  key: 'calls.mic_noise_removal',
  section: SettingsSection.calls,
  title: (l) => l.settingMicDenoise,
  description: (l) => l.settingMicDenoiseDescription,
  defaultValue: false,
  visible: () => isWindows,
  advanced: true,
);

/// By how much the recorded noise gets quieter, dB.
final micDenoiseAmountSetting = RangeSetting(
  key: 'calls.mic_denoise_amount',
  section: SettingsSection.calls,
  title: (l) => l.settingMicDenoiseAmount,
  description: (l) => l.settingMicDenoiseAmountDescription,
  defaultValue: 24,
  min: 6,
  max: 40,
  format: (l, v) => l.decibels(v.round().toString()),
  enabledBy: micDenoiseSetting,
  visible: () => isWindows,
  advanced: true,
);

/// Echo cancellation (when the sound comes from speakers, not headphones).
final echoCancellationSetting = ToggleSetting(
  key: 'calls.echo_cancellation',
  section: SettingsSection.calls,
  title: (l) => l.settingEchoCancellation,
  description: (l) => l.settingEchoCancellationDescription,
  defaultValue: true,
);

/// Automatic microphone gain: on Windows the app's own, with memory for every
/// microphone.
final autoGainSetting = ToggleSetting(
  key: 'calls.auto_gain',
  section: SettingsSection.calls,
  title: (l) => l.settingAutoGain,
  description: (l) => isWindows ? l.settingAutoGainMemory : l.settingAutoGainDescription,
  defaultValue: true,
);

/// Low cut (rumble, desk knocks).
final highPassSetting = ToggleSetting(
  key: 'calls.high_pass',
  section: SettingsSection.calls,
  title: (l) => l.settingHighPass,
  description: (l) => l.settingHighPassDescription,
  defaultValue: true,
  advanced: true,
);

/// Below which frequency the low cut works, Hz.
final highPassHzSetting = RangeSetting(
  key: 'calls.high_pass_hz',
  section: SettingsSection.calls,
  title: (l) => l.settingHighPassHz,
  defaultValue: 100,
  min: 40,
  max: 300,
  format: (l, v) => l.hertz(v.round().toString()),
  enabledBy: highPassSetting,
  visible: () => isWindows,
  advanced: true,
);

/// How sharply the low cut works, dB per octave.
final highPassSlopeSetting = ChoiceSetting<int>(
  key: 'calls.high_pass_slope',
  section: SettingsSection.calls,
  title: (l) => l.settingHighPassSlope,
  defaultValue: 12,
  options: [
    SettingOption(12, (l) => l.slopeGentle),
    SettingOption(24, (l) => l.slopeSteep),
    SettingOption(48, (l) => l.slopeSteepest),
  ],
  visible: () => isWindows,
  advanced: true,
);

/// Whether the equalizer works: off, the points stay for later.
final micEqSetting = ToggleSetting(
  key: 'calls.mic_eq',
  section: SettingsSection.calls,
  title: (l) => l.settingMicEq,
  description: (l) => l.settingMicEqDescription,
  defaultValue: true,
  visible: () => isWindows,
  advanced: true,
);

final micEqPointsSetting = EqualizerSetting(
  key: 'calls.mic_eq_points',
  section: SettingsSection.calls,
  title: (l) => l.settingMicEq,
  enabledBy: micEqSetting,
  visible: () => isWindows,
  advanced: true,
);

/// Compressor: quiet gets louder, loud gets quieter (0 is off).
final micCompressSetting = RangeSetting(
  key: 'calls.mic_compress',
  section: SettingsSection.calls,
  title: (l) => l.settingMicCompress,
  description: (l) => l.settingMicCompressDescription,
  defaultValue: 0,
  min: 0,
  max: 10,
  format: (l, v) => v < 1 ? l.settingOff : v.round().toString(),
  visible: () => isWindows,
  advanced: true,
);

/// De-esser: "s" and "sh" get softer (0 is off).
final micDeessSetting = RangeSetting(
  key: 'calls.mic_deess',
  section: SettingsSection.calls,
  title: (l) => l.settingMicDeess,
  description: (l) => l.settingMicDeessDescription,
  defaultValue: 0,
  min: 0,
  max: 10,
  format: (l, v) => v < 1 ? l.settingOff : v.round().toString(),
  visible: () => isWindows,
  advanced: true,
);

/// Limiter: a shout or a desk hit does not overload the sound.
final micLimiterSetting = ToggleSetting(
  key: 'calls.mic_limiter',
  section: SettingsSection.calls,
  title: (l) => l.settingMicLimiter,
  description: (l) => l.settingMicLimiterDescription,
  defaultValue: true,
  visible: () => isWindows,
  advanced: true,
);

/// The microphone is never louder than this, dB.
final micLimiterLevelSetting = RangeSetting(
  key: 'calls.mic_limiter_level',
  section: SettingsSection.calls,
  title: (l) => l.settingMicLimiterLevel,
  description: (l) => l.settingMicLimiterLevelDescription,
  defaultValue: -3,
  min: -24,
  max: -1,
  format: (l, v) => l.decibels(v.round().toString()),
  enabledBy: micLimiterSetting,
  visible: () => isWindows,
  advanced: true,
);

/// How fast the volume comes back after a loud sound, ms.
final micLimiterReleaseSetting = RangeSetting(
  key: 'calls.mic_limiter_release',
  section: SettingsSection.calls,
  title: (l) => l.settingMicLimiterRelease,
  description: (l) => l.settingMicLimiterReleaseDescription,
  defaultValue: 80,
  min: 20,
  max: 1000,
  format: (l, v) => l.milliseconds(v.round().toString()),
  enabledBy: micLimiterSetting,
  visible: () => isWindows,
  advanced: true,
);

/// Call sounds: joined, left, microphone click.
final callSoundsSetting = ToggleSetting(
  key: 'calls.sounds',
  section: SettingsSection.calls,
  title: (l) => l.settingCallSounds,
  description: (l) => l.settingCallSoundsDescription,
  defaultValue: true,
);

// Screen sharing and camera: chosen in their own windows in a call and
// remembered until next time, so they are not in the settings list.

/// What to share: video and sound, video only, sound only.
final screenModeSetting = ChoiceSetting<ScreenMode>(
  key: 'calls.screen_mode',
  section: SettingsSection.calls,
  title: (l) => l.screenModeTitle,
  defaultValue: ScreenMode.both,
  options: [
    SettingOption(ScreenMode.both, (l) => l.screenModeBoth),
    SettingOption(ScreenMode.video, (l) => l.screenModeVideo),
    SettingOption(ScreenMode.sound, (l) => l.screenModeSound),
  ],
);

/// What matters more in the shared picture.
final screenQualitySetting = ChoiceSetting<ScreenQuality>(
  key: 'calls.screen_quality',
  section: SettingsSection.calls,
  title: (l) => l.screenQualityTitle,
  defaultValue: ScreenQuality.smooth,
  options: [
    SettingOption(ScreenQuality.sharp, (l) => l.screenQualitySharp),
    SettingOption(ScreenQuality.smooth, (l) => l.screenQualitySmooth),
    SettingOption(ScreenQuality.economy, (l) => l.screenQualityEconomy),
  ],
);

final screenCodecSetting = ChoiceSetting<ScreenCodec>(
  key: 'calls.screen_codec',
  section: SettingsSection.calls,
  title: (l) => l.screenCodecTitle,
  defaultValue: ScreenCodec.vp9,
  options: [for (final c in ScreenCodec.values) SettingOption(c, (_) => c.label)],
);

final cameraQualitySetting = ChoiceSetting<CameraQuality>(
  key: 'calls.camera_quality',
  section: SettingsSection.calls,
  title: (l) => l.cameraQualityTitle,
  defaultValue: CameraQuality.p720,
  options: [
    SettingOption(CameraQuality.p480, (l) => l.cameraQuality480),
    SettingOption(CameraQuality.p720, (l) => l.cameraQuality720),
    SettingOption(CameraQuality.p1080, (l) => l.cameraQuality1080),
  ],
);

/// Own camera on the own screen is mirrored.
final cameraMirrorSetting = ToggleSetting(
  key: 'calls.camera_mirror',
  section: SettingsSection.calls,
  title: (l) => l.cameraMirror,
  defaultValue: true,
);

/// Closing the window sends the app to the tray.
final closeToTraySetting = ToggleSetting(
  key: 'desktop.close_to_tray',
  section: SettingsSection.desktop,
  title: (l) => l.settingCloseToTray,
  description: (l) => l.settingCloseToTrayDescription,
  defaultValue: true,
  visible: () => isDesktop,
);

/// Start with the system (no window, the app stays in the tray).
final autostartSetting = ToggleSetting(
  key: 'desktop.autostart',
  section: SettingsSection.desktop,
  title: (l) => l.settingAutostart,
  description: (l) => l.settingAutostartDescription,
  defaultValue: false,
  visible: () => isDesktop,
);

/// Limit of the file cache on the device, GB (`0` means no limit).
final cacheLimitSetting = ChoiceSetting<int>(
  key: 'storage.cache_limit_gb',
  section: SettingsSection.storage,
  title: (l) => l.settingCacheLimit,
  description: (l) => l.settingCacheLimitDescription,
  defaultValue: 5,
  options: [
    SettingOption(1, (l) => l.sizeGb('1')),
    SettingOption(5, (l) => l.sizeGb('5')),
    SettingOption(20, (l) => l.sizeGb('20')),
    SettingOption(0, (l) => l.cacheLimitNone),
  ],
);

/// The theme of all app sounds.
final soundThemeSetting = ChoiceSetting<SoundTheme>(
  key: 'sounds.theme',
  section: SettingsSection.sounds,
  title: (l) => l.soundThemeTitle,
  defaultValue: SoundTheme.koksha,
  options: [
    SettingOption(SoundTheme.koksha, (l) => l.appName),
    SettingOption(SoundTheme.calm, (l) => l.soundThemeCalm),
    SettingOption(SoundTheme.newYear, (l) => l.soundThemeNewYear),
    SettingOption(SoundTheme.alien, (l) => l.soundThemeAlien),
    SettingOption(SoundTheme.retro, (l) => l.soundThemeRetro),
    SettingOption(SoundTheme.drops, (l) => l.soundThemeDrops),
    SettingOption(SoundTheme.piano, (l) => l.soundThemePiano),
  ],
);

/// Volume of the app sounds, not of people in calls.
final soundVolumeSetting = RangeSetting(
  key: 'sounds.volume',
  section: SettingsSection.sounds,
  title: (l) => l.soundVolume,
  defaultValue: 100,
  min: 0,
  max: 200,
  format: (l, v) => '${v.round()}%',
);

/// Every sound separately.
final Map<AppSound, SoundSetting> soundSettings = {
  for (final s in AppSound.values)
    s: SoundSetting(
      s,
      title: (l) => switch (s) {
        AppSound.message => l.soundMessage,
        AppSound.ring => l.soundRing,
        AppSound.ringback => l.soundRingback,
        AppSound.join => l.soundJoin,
        AppSound.leave => l.soundLeave,
        AppSound.streamStart => l.soundStreamStart,
        AppSound.streamStop => l.soundStreamStop,
        AppSound.viewerJoin => l.soundViewerJoin,
        AppSound.viewerLeave => l.soundViewerLeave,
        AppSound.switchOn => l.soundSwitchOn,
        AppSound.switchOff => l.soundSwitchOff,
        AppSound.update => l.soundUpdate,
      },
    ),
};

/// Hotkeys of drawing. A picture is chosen in a window, it has no key.
final Map<String, HotkeySetting> drawHotkeySettings = {
  for (final s in [
    HotkeySetting(const DrawModeKey(), key: 'hotkeys.draw', title: (l) => l.callDraw, visible: () => isDesktop),
    HotkeySetting(const DrawBoardKey(), key: 'hotkeys.board', title: (l) => l.callBoard, visible: () => isDesktop),
    for (final t in DrawTool.values)
      if (t != DrawTool.image)
        HotkeySetting(
          DrawToolKey(t),
          key: 'hotkeys.draw.${t.name}',
          title: (l) => drawToolName(t, l),
          visible: () => isDesktop,
        ),
  ])
    s.key: s,
};

/// All settings in display order.
final List<Setting<Object>> appSettings = [
  languageSetting,
  themeSetting,
  notifyModeSetting,
  notificationsSetting,
  stayConnectedSetting,
  popupsSetting,
  notificationPreviewSetting,
  messageSoundSetting,
  noticeCardsSetting,
  soundThemeSetting,
  soundVolumeSetting,
  ...soundSettings.values,
  microphoneSetting,
  speakerSetting,
  callVolumeSetting,
  cameraSetting,
  micAutoSetting,
  micThresholdSetting,
  micGainSetting,
  autoGainSetting,
  noiseSuppressionSetting,
  micClicksSetting,
  micDenoiseSetting,
  micDenoiseAmountSetting,
  echoCancellationSetting,
  highPassSetting,
  highPassHzSetting,
  highPassSlopeSetting,
  micEqSetting,
  micEqPointsSetting,
  micCompressSetting,
  micDeessSetting,
  micLimiterSetting,
  micLimiterLevelSetting,
  micLimiterReleaseSetting,
  callSoundsSetting,
  ...drawHotkeySettings.values,
  closeToTraySetting,
  autostartSetting,
  cacheLimitSetting,
];
