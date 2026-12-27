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

/// Notifications in windows of our own instead of the system ones: Windows
/// silently drops those of the system in many cases.
final popupsSetting = ToggleSetting(
  key: 'notifications.popups',
  section: SettingsSection.notifications,
  title: (l) => l.settingPopups,
  description: (l) => l.settingPopupsDescription,
  defaultValue: isWindows,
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
  section: SettingsSection.camera,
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

/// Microphone gain, dB.
final micGainSetting = RangeSetting(
  key: 'calls.mic_gain',
  section: SettingsSection.calls,
  title: (l) => l.settingMicGain,
  defaultValue: 0,
  min: -12,
  max: 18,
  format: _change,
  visible: () => isWindows,
  advanced: true,
);

/// Automatic microphone gain: on Windows the app's own, with memory for every
/// microphone.
final autoGainSetting = ToggleSetting(
  // Another name on purpose: everyone starts with the new, gentler one.
  key: 'calls.mic_auto_gain',
  section: SettingsSection.calls,
  title: (l) => l.settingAutoGain,
  description: (l) => isWindows ? l.settingAutoGainMemory : l.settingAutoGainDescription,
  defaultValue: true,
);

/// Microphone noise suppression. A computer microphone sounds best untouched, a
/// phone is used in noisy places.
final noiseSuppressionSetting = ToggleSetting(
  key: 'calls.noise_suppression',
  section: SettingsSection.calls,
  title: (l) => l.settingNoiseSuppression,
  description: (l) => l.settingNoiseSuppressionDescription,
  defaultValue: !isWindows,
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

/// Echo cancellation (when the sound comes from speakers, not headphones).
final echoCancellationSetting = ToggleSetting(
  key: 'calls.echo_cancellation',
  section: SettingsSection.calls,
  title: (l) => l.settingEchoCancellation,
  description: (l) => l.settingEchoCancellationDescription,
  defaultValue: true,
);

/// Low cut of the system (rumble, desk knocks); on Windows the voice rack has its
/// own.
final highPassSetting = ToggleSetting(
  key: 'calls.high_pass',
  section: SettingsSection.calls,
  title: (l) => l.settingHighPass,
  description: (l) => l.settingHighPassDescription,
  defaultValue: true,
  visible: () => !isWindows,
);

// The voice rack: modules one after another, like plugins in a sound editor. While it is off, none
// of them works. They have their own page (`VoiceRack`), so only the main switch is in the list.

String _db(L10n l, double v) => l.decibels(v.round().toString());
String _change(L10n l, double v) => l.decibels('${v > 0 ? '+' : ''}${v.round()}');
String _hz(L10n l, double v) => l.hertz(v.round().toString());
String _ms(L10n l, double v) => l.milliseconds(v.round().toString());

ToggleSetting _module(String key, String Function(L10n l) title, String Function(L10n l) description) => ToggleSetting(
  key: 'calls.$key',
  section: SettingsSection.calls,
  title: title,
  description: description,
  defaultValue: false,
);

RangeSetting _knob(
  String key,
  String Function(L10n l) title,
  double defaultValue,
  double min,
  double max,
  String Function(L10n l, double v) format, {
  double step = 1,
  bool ratio = false,
}) => RangeSetting(
  key: 'calls.$key',
  section: SettingsSection.calls,
  title: title,
  defaultValue: defaultValue,
  min: min,
  max: max,
  format: format,
  step: step,
  ratio: ratio,
);

final voiceRackSetting = ToggleSetting(
  key: 'calls.voice_rack',
  section: SettingsSection.calls,
  title: (l) => l.rackOn,
  description: (l) => l.rackOnNote,
  defaultValue: false,
  visible: () => isWindows,
  advanced: true,
);

/// Remove the noise recorded as a sample (see `NoiseSamples`).
final micDenoiseSetting = _module(
  'mic_noise_removal',
  (l) => l.settingMicDenoise,
  (l) => l.settingMicDenoiseDescription,
);
final micDenoiseAmountSetting = _knob('mic_denoise_amount', (l) => l.rackReduce, 24, 6, 40, _db);

/// Gate: quieter than the threshold the microphone is silent.
final micGateSetting = _module('mic_gate', (l) => l.rackGate, (l) => l.rackGateNote);
final micThresholdSetting = _knob('mic_threshold', (l) => l.rackThreshold, -50, -70, -10, _db);
final micGateReduceSetting = _knob(
  'mic_gate_reduce',
  (l) => l.rackReduce,
  60,
  6,
  60,
  (l, v) => v >= 60 ? l.rackSilence : _db(l, v),
);
final micGateHoldSetting = _knob('mic_gate_hold', (l) => l.rackHold, 250, 10, 1000, _ms, step: 10, ratio: true);
final micGateReleaseSetting = _knob('mic_gate_release', (l) => l.rackRelease, 120, 20, 1000, _ms, step: 5, ratio: true);

/// Low cut and how sharply it works, dB per octave.
/// Low cut: the only module that is also among the basic settings and works without the rack.
final micLowCutSetting = ToggleSetting(
  key: 'calls.mic_low_cut',
  section: SettingsSection.calls,
  title: (l) => l.settingHighPass,
  description: (l) => l.settingHighPassDescription,
  defaultValue: true,
  visible: () => isWindows,
);
final micLowCutHzSetting = _knob('high_pass_hz', (l) => l.rackFrequency, 100, 40, 300, _hz, ratio: true);
final micLowCutSlopeSetting = ChoiceSetting<int>(
  key: 'calls.high_pass_slope',
  section: SettingsSection.calls,
  title: (l) => l.settingHighPassSlope,
  defaultValue: 12,
  options: [
    for (final slope in const [6, 12, 24, 48]) SettingOption(slope, (l) => l.decibels('$slope')),
  ],
);

final micEqSetting = _module('mic_eq', (l) => l.settingMicEq, (l) => l.settingMicEqDescription);
final micEqPointsSetting = EqualizerSetting(
  key: 'calls.mic_eq_points',
  section: SettingsSection.calls,
  title: (l) => l.settingMicEq,
);

/// De-esser: "s" and "sh" get softer.
final micDeessSetting = _module('mic_deesser', (l) => l.rackDeesser, (l) => l.settingMicDeessDescription);
final micDeessHzSetting = _knob(
  'mic_deesser_hz',
  (l) => l.rackFrequency,
  5000,
  3000,
  10000,
  _hz,
  step: 100,
  ratio: true,
);
final micDeessReduceSetting = _knob('mic_deesser_reduce', (l) => l.rackReduce, 6, 2, 16, _db);

final micCompressorSetting = _module(
  'mic_compressor',
  (l) => l.settingMicCompress,
  (l) => l.settingMicCompressDescription,
);
final micCompressorThresholdSetting = _knob('mic_comp_threshold', (l) => l.rackThreshold, -22, -60, 0, _db);
final micCompressorRatioSetting = _knob(
  'mic_comp_ratio',
  (l) => l.rackRatio,
  3,
  1,
  20,
  (_, v) => '${v.toStringAsFixed(1)}:1',
  step: 0.1,
  ratio: true,
);
final micCompressorAttackSetting = _knob('mic_comp_attack', (l) => l.rackAttack, 8, 1, 200, _ms, ratio: true);
final micCompressorReleaseSetting = _knob(
  'mic_comp_release',
  (l) => l.rackRelease,
  150,
  20,
  1000,
  _ms,
  step: 5,
  ratio: true,
);
final micCompressorKneeSetting = _knob('mic_comp_knee', (l) => l.rackKnee, 8, 0, 24, _db);
final micCompressorMakeupSetting = _knob('mic_comp_makeup', (l) => l.rackMakeup, 0, 0, 18, _change);

/// Limiter: a shout or a desk hit does not overload the sound.
final micLimiterSetting = _module(
  'mic_rack_limiter',
  (l) => l.settingMicLimiter,
  (l) => l.settingMicLimiterDescription,
);
final micLimiterLevelSetting = _knob('mic_limiter_level', (l) => l.rackCeiling, -1, -24, -1, _db);
final micLimiterReleaseSetting = _knob(
  'mic_limiter_release',
  (l) => l.rackRelease,
  80,
  20,
  1000,
  _ms,
  step: 5,
  ratio: true,
);

/// Which processing of the voice works (Windows).
enum VoiceVersion {
  /// Noise is removed by a neural network, the volume is evened out by itself.
  fresh,

  /// Everything above: for those who tune the sound themselves.
  legacy,
}

final voiceVersionSetting = ChoiceSetting<VoiceVersion>(
  key: 'calls.voice_version',
  section: SettingsSection.calls,
  title: (l) => l.voiceVersion,
  defaultValue: VoiceVersion.fresh,
  visible: () => isWindows,
  options: [
    SettingOption(VoiceVersion.fresh, (l) => l.voiceNew),
    SettingOption(VoiceVersion.legacy, (l) => l.voiceLegacy),
  ],
);

/// How much the new processing does.
enum VoiceLevel { none, usual, most }

final voiceLevelSetting = ChoiceSetting<VoiceLevel>(
  key: 'calls.voice_level',
  section: SettingsSection.calls,
  title: (l) => l.voiceLevel,
  defaultValue: VoiceLevel.usual,
  visible: () => isWindows,
  options: [
    SettingOption(VoiceLevel.none, (l) => l.voiceLevelNone),
    SettingOption(VoiceLevel.usual, (l) => l.voiceLevelUsual),
    SettingOption(VoiceLevel.most, (l) => l.voiceLevelMost),
  ],
);

/// The volume the voice is brought to, one for both levels.
final voiceVolumeSetting = RangeSetting(
  key: 'calls.voice_volume',
  section: SettingsSection.calls,
  title: (l) => l.voiceVolume,
  defaultValue: -25,
  min: -30,
  max: -18,
  format: _db,
);

enum VoiceStrength { off, on, most }

/// What can be changed in a level: every level keeps its own.
class VoiceSwitches {
  VoiceSwitches._(String level, {required bool most})
    : noise = _strength('${level}_noise', (l) => l.voiceNoise, (l) => l.voiceNoiseNote, most: most),
      even = _strength('${level}_even', (l) => l.voiceEven, (l) => l.voiceEvenNote, most: most),
      clicks = _part('${level}_clicks', (l) => l.voiceClicks, (l) => l.voiceClicksNote),
      declip = _part('${level}_declip', (l) => l.voiceDeclip, (l) => l.voiceDeclipNote),
      gain = _part('${level}_gain', (l) => l.voiceGain, (l) => l.voiceGainNote),
      silence = most ? _part('${level}_silence', (l) => l.voiceSilence, (l) => l.voiceSilenceNote) : null;

  final ChoiceSetting<VoiceStrength> noise;
  final ChoiceSetting<VoiceStrength> even;
  final ToggleSetting clicks;
  final ToggleSetting declip;
  final ToggleSetting gain;

  /// Only in the strong level.
  final ToggleSetting? silence;

  List<Setting<Object>> get all => [noise, even, clicks, declip, gain, ?silence];

  static ChoiceSetting<VoiceStrength> _strength(
    String key,
    String Function(L10n l) title,
    String Function(L10n l) description, {
    required bool most,
  }) => ChoiceSetting(
    key: 'calls.voice_$key',
    section: SettingsSection.calls,
    title: title,
    description: description,
    defaultValue: most ? VoiceStrength.most : VoiceStrength.on,
    options: [
      SettingOption(VoiceStrength.off, (l) => l.voiceStrengthOff),
      SettingOption(VoiceStrength.on, (l) => l.voiceStrengthOn),
      SettingOption(VoiceStrength.most, (l) => l.voiceStrengthMost),
    ],
  );

  static ToggleSetting _part(String key, String Function(L10n l) title, String Function(L10n l) description) =>
      ToggleSetting(
        key: 'calls.voice_$key',
        section: SettingsSection.calls,
        title: title,
        description: description,
        defaultValue: true,
      );
}

final Map<VoiceLevel, VoiceSwitches> voiceSwitches = {
  VoiceLevel.usual: VoiceSwitches._('usual', most: false),
  VoiceLevel.most: VoiceSwitches._('most', most: true),
};

/// Call sounds: joined, left, microphone click.
final callSoundsSetting = ToggleSetting(
  key: 'calls.sounds',
  section: SettingsSection.sounds,
  title: (l) => l.settingCallSounds,
  description: (l) => l.settingCallSoundsDescription,
  defaultValue: true,
);

// Screen sharing and camera: the windows where they are turned on in a call
// have the same settings.

/// What to share: video and sound, video only, sound only.
final screenModeSetting = ChoiceSetting<ScreenMode>(
  key: 'calls.screen_mode',
  section: SettingsSection.stream,
  title: (l) => l.screenModeTitle,
  defaultValue: ScreenMode.both,
  // On the others only the picture is shared.
  visible: () => isWindows,
  options: [
    SettingOption(ScreenMode.both, (l) => l.screenModeBoth),
    SettingOption(ScreenMode.video, (l) => l.screenModeVideo),
    SettingOption(ScreenMode.sound, (l) => l.screenModeSound),
  ],
);

/// What matters more in the shared picture.
final screenQualitySetting = ChoiceSetting<ScreenQuality>(
  key: 'calls.screen_quality',
  section: SettingsSection.stream,
  title: (l) => l.screenQualityTitle,
  defaultValue: ScreenQuality.smooth,
  options: [
    SettingOption(ScreenQuality.sharp, (l) => l.screenQualitySharp),
    SettingOption(ScreenQuality.smooth, (l) => l.screenQualitySmooth),
    SettingOption(ScreenQuality.economy, (l) => l.screenQualityEconomy),
  ],
);

final screenCodecSetting = ChoiceSetting<ScreenCodec>(
  // Not `calls.screen_codec`: there was no choice by itself, and everyone
  // begins with it.
  key: 'calls.stream_codec',
  section: SettingsSection.stream,
  title: (l) => l.screenCodecTitle,
  defaultValue: ScreenCodec.auto,
  options: [
    for (final c in ScreenCodec.values) SettingOption(c, (l) => c == ScreenCodec.auto ? l.screenCodecAuto : c.label),
  ],
);

/// Watched streams are decoded by the video card where it can.
final cardDecodingSetting = ToggleSetting(
  key: 'calls.card_decoding',
  section: SettingsSection.stream,
  title: (l) => l.settingCardDecoding,
  description: (l) => l.settingCardDecodingDescription,
  defaultValue: true,
  visible: () => isWindows,
);

/// In calls of two and small groups streams go past the call server.
final directStreamsSetting = ToggleSetting(
  key: 'calls.direct_streams',
  section: SettingsSection.stream,
  title: (l) => l.settingDirectStreams,
  description: (l) => l.settingDirectStreamsDescription,
  defaultValue: true,
);

/// The same in spaces and big groups, where people may not know each other.
final directStreamsBigSetting = ToggleSetting(
  key: 'calls.direct_streams_big',
  section: SettingsSection.stream,
  title: (l) => l.settingDirectStreamsBig,
  description: (l) => l.settingDirectStreamsBigDescription,
  defaultValue: false,
);

final cameraQualitySetting = ChoiceSetting<CameraQuality>(
  key: 'calls.camera_quality',
  section: SettingsSection.camera,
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
  section: SettingsSection.camera,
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

HotkeySetting _hotkey(HotkeyAction action, String key, String Function(L10n l) title) =>
    HotkeySetting(action, key: 'hotkeys.$key', title: title, visible: () => isDesktop);

/// Hotkeys, by their keys in the store. For drawing a picture is chosen in a
/// window, it has no key.
final Map<String, HotkeySetting> hotkeySettings = {
  for (final s in [
    _hotkey(const MicrophoneKey(), 'mic', (l) => l.hotkeyMic),
    _hotkey(const DeafenKey(), 'deafen', (l) => l.hotkeyDeafen),
    _hotkey(const StreamKey(), 'stream', (l) => l.hotkeyStream),
    _hotkey(const StreamPictureKey(), 'stream_picture', (l) => l.hotkeyStreamPicture),
    _hotkey(const StreamSoundKey(), 'stream_sound', (l) => l.hotkeyStreamSound),
    _hotkey(const DrawModeKey(), 'draw', (l) => l.callDraw),
    _hotkey(const DrawBoardKey(), 'board', (l) => l.callBoard),
    for (final t in DrawTool.values)
      if (t != DrawTool.image) _hotkey(DrawToolKey(t), 'draw.${t.name}', (l) => drawToolName(t, l)),
    _hotkey(const QuietKey(), 'quiet', (l) => l.statusDnd),
    _hotkey(const WindowKey(), 'window', (l) => l.hotkeyWindow),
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
  callSoundsSetting,
  ...soundSettings.values,
  microphoneSetting,
  speakerSetting,
  callVolumeSetting,
  autoGainSetting,
  noiseSuppressionSetting,
  micClicksSetting,
  echoCancellationSetting,
  highPassSetting,
  micLowCutSetting,
  micGainSetting,
  voiceRackSetting,
  cameraSetting,
  cameraQualitySetting,
  cameraMirrorSetting,
  screenModeSetting,
  screenQualitySetting,
  screenCodecSetting,
  cardDecodingSetting,
  directStreamsSetting,
  directStreamsBigSetting,
  ...hotkeySettings.values,
  closeToTraySetting,
  autostartSetting,
  cacheLimitSetting,
];
