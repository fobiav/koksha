// How remote control looks and what it costs: whose cursor is seen, what the own one is like and how
// the picture is sent meanwhile. Whose cursor is chosen in the settings; an extension with the right
// `control` turns this and the other knobs. It never gives, takes or uses control itself.

import 'dart:ui' show Color;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ui/kit/kit.dart' show parseColorHex;
import '../settings/settings_registry.dart';
import '../settings/settings_store.dart';
import 'calls.dart';

/// What the own cursor over the picture is like. Everything but the [system] one is drawn, whoever's
/// cursor is seen.
enum ControlShape { system, arrow, dot, cross, ring }

@immutable
class ControlTuning {
  const ControlTuning({
    this.cursor,
    this.shape = ControlShape.system,
    this.scale = 1,
    this.color,
    this.presses = false,
    this.still,
    this.wheel = 1,
    this.screen = const ScreenTuning(),
    this.hideHere = false,
  });

  /// `null`: as in the settings.
  final ControlCursor? cursor;
  final ControlShape shape;

  /// How many times larger the drawn cursor is.
  final double scale;

  /// Of the drawn cursor and of the presses.
  final Color? color;

  /// A press leaves a ring for a moment.
  final bool presses;

  /// The own cursor disappears when it has not moved for so long.
  final Duration? still;

  /// How many times faster the wheel turns there; below zero: the other way round.
  final double wheel;

  /// How I want the screen that I control to be sent.
  final ScreenTuning screen;

  /// While this computer is controlled, its own cursor is hidden for the whole system.
  final bool hideHere;

  static const kbpsRange = (500, 30000), fpsRange = (5, 60), sizeRange = (0.25, 1.0);
  static const scaleRange = (1.0, 4.0), wheelRange = (0.25, 5.0), stillRange = (0.5, 60.0);

  /// From an extension.
  static ControlTuning? parse(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final still = _number(json['still'], stillRange);
    final wheel = json['wheel'];
    return ControlTuning(
      cursor: ControlCursor.values.asNameMap()[json['cursor']],
      shape: ControlShape.values.asNameMap()[json['shape']] ?? ControlShape.system,
      scale: _number(json['scale'], scaleRange) ?? 1,
      color: parseColorHex('${json['color'] ?? ''}'),
      presses: json['presses'] == true,
      still: still == null ? null : Duration(milliseconds: (still * 1000).round()),
      wheel: wheel is num && wheel < 0 ? -(_number(-wheel, wheelRange) ?? 1) : _number(wheel, wheelRange) ?? 1,
      screen: readScreen(json),
      hideHere: json['hideHere'] == true,
    );
  }

  static double? _number(Object? value, (num, num) range) =>
      value is num && value.isFinite && value > 0 ? value.clamp(range.$1, range.$2).toDouble() : null;

  /// From an extension and from the other computer; what is wrong is left as usual.
  static ScreenTuning readScreen(Map<String, Object?> json) => ScreenTuning(
    kbps: _number(json['kbps'], kbpsRange)?.round(),
    fps: _number(json['fps'], fpsRange)?.round(),
    size: _number(json['size'], sizeRange) ?? 1,
    keepSize: json['keep'] != 'speed',
    even: json['even'] == true,
  );

  ControlTuning seeing(ControlCursor cursor) => ControlTuning(
    cursor: cursor,
    shape: shape,
    scale: scale,
    color: color,
    presses: presses,
    still: still,
    wheel: wheel,
    screen: screen,
    hideHere: hideHere,
  );

  /// What the other computer has to do for it (`set`, spec 07 §7.8).
  Map<String, Object?> get wish => {
    'cursor': cursor == ControlCursor.mine,
    'kbps': ?screen.kbps,
    'fps': ?screen.fps,
    if (screen.size != 1) 'size': screen.size,
    if (!screen.keepSize) 'keep': 'speed',
    if (screen.even) 'even': true,
  };

  (Object?, Object?, Object?, Object?, Object?, Object?, Object?, Object?, Object?) get _all =>
      (cursor, shape, scale, color, presses, still, wheel, screen, hideHere);

  @override
  bool operator ==(Object other) => other is ControlTuning && other._all == _all;

  @override
  int get hashCode => _all.hashCode;
}

/// Of the running extension that has set it last; its cursor is never `null` here.
class ControlTunings extends Notifier<ControlTuning> {
  final _all = <String, ControlTuning>{};

  @override
  ControlTuning build() => _chosen(readSetting(ref, controlCursorSetting));

  /// An extension has chosen the cursor instead of the settings.
  bool get cursorTaken => _all.values.lastOrNull?.cursor != null;

  void set(String extension, ControlTuning? tuning) {
    _all.remove(extension);
    if (tuning != null) _all[extension] = tuning;
    _choose();
  }

  void keep(Set<String> running) {
    _all.removeWhere((id, _) => !running.contains(id));
    _choose();
  }

  void _choose() => state = _chosen(ref.read(settingsProvider.notifier).valueOf(controlCursorSetting));

  ControlTuning _chosen(ControlCursor usual) {
    final last = _all.values.lastOrNull ?? const ControlTuning();
    return last.seeing(last.cursor ?? usual);
  }
}

final controlTuningProvider = NotifierProvider<ControlTunings, ControlTuning>(ControlTunings.new);

/// What an extension with the right `control` hears every second: only numbers, neither who it is nor
/// what is in the picture. `role` is `null` when there is no remote control.
final controlReportProvider = Provider.autoDispose<Map<String, Object?>>((ref) {
  final (:controlling, :controlled) = ref.watch(
    remoteControlProvider.select((s) => (controlling: s.controlling, controlled: s.controlledBy != null)),
  );
  final overlay = ref.watch(lagShownProvider);
  final me = ref.watch(activeCallProvider.select((c) => c?.participants.where((p) => p.local).firstOrNull?.identity));
  final whose = controlling ?? (controlled ? me : null);
  final lag = whose == null ? null : ref.watch(streamLagProvider(whose)).value;
  double? short(double? v) => v == null ? null : (v * 10).round() / 10;
  return {
    'role': controlling != null
        ? 'controlling'
        : controlled
        ? 'controlled'
        : null,
    'overlay': overlay,
    'stats': lag == null
        ? null
        : {
            for (final MapEntry(:key, :value) in lag.steps.entries) key.name: short(value),
            'total': short(lag.total),
            'whole': lag.whole,
            'direct': lag.direct,
            'line': controlling != null && ref.read(remoteControlProvider.notifier).lineTrip(controlling) != null,
            'input': short(lag.input),
            'apps': short(lag.apps),
            'doing': short(lag.doing),
            'inputLost': short(lag.inputLost),
            'control': short(lag.control),
            'width': lag.video?.width,
            'height': lag.video?.height,
            'fps': lag.video?.fps,
            'codec': lag.video?.codec,
            'freezes': lag.video?.freezes,
            'kbps': lag.kbps,
            'loss': short(lag.loss),
          },
  };
});
