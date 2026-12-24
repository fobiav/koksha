// Values of settings. Stored on the device through [SettingsBackend]; syncing
// between devices can be added here without changing the screens.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../ui/kit/kit.dart' show FloatingPlace;
import '../../ui/theme/custom_theme.dart';
import 'setting.dart';

/// Where the values lie: strings by setting keys.
abstract interface class SettingsBackend {
  Map<String, String> load();
  Future<void> save(String key, String value);
}

/// In memory, for tests and until the disk is connected.
class MemorySettingsBackend implements SettingsBackend {
  MemorySettingsBackend([Map<String, String>? initial]) : values = {...?initial};

  final Map<String, String> values;

  @override
  Map<String, String> load() => {...values};

  @override
  Future<void> save(String key, String value) async => values[key] = value;
}

/// Writes at once, but while the values keep changing (a slider is dragged) no
/// more often than [pause]; the last value always gets written.
class ThrottledSettingsBackend implements SettingsBackend {
  ThrottledSettingsBackend(this._inner, {this.pause = const Duration(milliseconds: 300)});

  final SettingsBackend _inner;
  final Duration pause;
  final _waiting = <String, String>{};
  Timer? _timer;

  @override
  Map<String, String> load() => {..._inner.load(), ..._waiting};

  @override
  Future<void> save(String key, String value) async {
    if (_timer != null) {
      _waiting[key] = value;
      return;
    }
    _timer = Timer(pause, _next);
    await _inner.save(key, value);
  }

  void _next() {
    _timer = null;
    if (_waiting.isEmpty) return;
    final now = {..._waiting};
    _waiting.clear();
    _timer = Timer(pause, _next);
    for (final MapEntry(:key, :value) in now.entries) {
      unawaited(_inner.save(key, value));
    }
  }
}

/// On disk (shared_preferences). Created in `main` before the app starts.
class PrefsSettingsBackend implements SettingsBackend {
  PrefsSettingsBackend._(this._prefs);

  static const _prefix = 'setting.';
  final SharedPreferencesWithCache _prefs;

  static Future<PrefsSettingsBackend> open() async => PrefsSettingsBackend._(
    await SharedPreferencesWithCache.create(cacheOptions: const SharedPreferencesWithCacheOptions()),
  );

  @override
  Map<String, String> load() => {
    for (final k in _prefs.keys)
      if (k.startsWith(_prefix) && _prefs.getString(k) != null) k.substring(_prefix.length): _prefs.getString(k)!,
  };

  @override
  Future<void> save(String key, String value) => _prefs.setString('$_prefix$key', value);
}

final settingsBackendProvider = Provider<SettingsBackend>((ref) => MemorySettingsBackend());

class SettingsStore extends Notifier<Map<String, String>> {
  @override
  Map<String, String> build() => ref.watch(settingsBackendProvider).load();

  /// The current value of a setting (or the default).
  T valueOf<T extends Object>(Setting<T> s) {
    final raw = state[s.key];
    return (raw == null ? null : s.decode(raw)) ?? s.defaultValue;
  }

  void set<T extends Object>(Setting<T> s, T value) {
    final raw = s.encode(value);
    state = {...state, s.key: raw};
    ref.read(settingsBackendProvider).save(s.key, raw);
  }
}

final settingsProvider = NotifierProvider<SettingsStore, Map<String, String>>(SettingsStore.new);

/// The value of one setting with a subscription to changes.
T watchSetting<T extends Object>(WidgetRef ref, Setting<T> s) {
  ref.watch(settingsProvider);
  return ref.read(settingsProvider.notifier).valueOf(s);
}

/// The same for providers and services.
T readSetting<T extends Object>(Ref ref, Setting<T> s) {
  ref.watch(settingsProvider);
  return ref.read(settingsProvider.notifier).valueOf(s);
}

/// Size of a window part dragged with the mouse: remembered on the device.
class LayoutSize extends Notifier<double> {
  LayoutSize(this.key, {required this.initial, required this.min, required this.max});

  final String key;
  final double initial;
  final double min;
  final double max;

  @override
  double build() => double.tryParse(ref.watch(settingsBackendProvider).load()[key] ?? '')?.clamp(min, max) ?? initial;

  /// Where the mouse has dragged to, also past the limits; `null` while nobody
  /// drags.
  double? _dragged;

  /// [from] is the current size when there is less space than remembered. It
  /// counts only at the start: the mouse moves several times per frame, and the
  /// size on screen is behind it.
  void drag(double delta, {double? from}) {
    final next = _dragged = (_dragged ?? from ?? state) + delta;
    state = next.clamp(min, max);
  }

  /// The mouse was released: remember.
  void save() {
    _dragged = null;
    unawaited(ref.read(settingsBackendProvider).save(key, state.round().toString()));
  }
}

/// Smallest width of the side panel.
const sidebarMinWidth = 240.0;

/// Width of the side panel with the chat list.
final sidebarWidthProvider = NotifierProvider<LayoutSize, double>(
  () => LayoutSize('layout.sidebar', initial: 340, min: sidebarMinWidth, max: 480),
);

/// Height of the call above the chat: without streams and with them.
final stageHeightProvider = NotifierProvider<LayoutSize, double>(
  () => LayoutSize('layout.stage', initial: 280, min: 230, max: 900),
);
final stageScreenHeightProvider = NotifierProvider<LayoutSize, double>(
  () => LayoutSize('layout.stage_screen', initial: 460, min: 300, max: 1400),
);

/// Where a small window lies on the screen: remembered on the device.
class FloatingPlaceStore extends Notifier<FloatingPlace> {
  FloatingPlaceStore(this.key, this.initial);

  final String key;
  final FloatingPlace initial;

  @override
  FloatingPlace build() {
    final v = ref.watch(settingsBackendProvider).load()[key]?.split(' ').map(double.tryParse).toList();
    return v?.length == 3 && !v!.contains(null) ? (right: v[0]!, bottom: v[1]!, width: v[2]!) : initial;
  }

  void set(FloatingPlace p) {
    state = p;
    unawaited(
      ref.read(settingsBackendProvider).save(key, [p.right, p.bottom, p.width].map((v) => v.round()).join(' ')),
    );
  }
}

/// The stream over chats.
final floatingStreamProvider = NotifierProvider<FloatingPlaceStore, FloatingPlace>(
  () => FloatingPlaceStore('layout.floating_stream', (right: 20, bottom: 90, width: 380)),
);

/// Theme editor.
final themeEditorPlaceProvider = NotifierProvider<FloatingPlaceStore, FloatingPlace>(
  () => FloatingPlaceStore('layout.theme_editor', (right: 24, bottom: 60, width: 380)),
);

/// Custom theme: edits on top of the chosen built-in one (theme editor). Stored
/// next to the settings on this device.
class CustomThemeStore extends Notifier<CustomTheme> {
  static const key = 'appearance.custom';

  @override
  CustomTheme build() {
    ref.onDispose(_flush);
    _backend = ref.watch(settingsBackendProvider);
    final raw = _backend.load()[key];
    return (raw == null ? null : CustomTheme.decode(raw)) ?? const CustomTheme();
  }

  void set(CustomTheme next) {
    state = next;
    _unsaved = next;
    // A slider changes the theme dozens of times a second: written to disk when
    // it settles.
    _save?.cancel();
    _save = Timer(const Duration(milliseconds: 300), _flush);
  }

  late SettingsBackend _backend;
  CustomTheme? _unsaved;
  Timer? _save;

  void _flush() {
    _save?.cancel();
    final next = _unsaved;
    _unsaved = null;
    if (next != null) unawaited(_backend.save(key, next.encode()));
  }
}

final customThemeProvider = NotifierProvider<CustomThemeStore, CustomTheme>(CustomThemeStore.new);
