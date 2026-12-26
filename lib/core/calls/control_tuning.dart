// How remote control looks and what it costs: whose cursor is seen and how the picture is sent
// meanwhile. Usually everything is as here by default; an extension with the right `control` turns
// these knobs. It never gives, takes or uses control itself.

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'calls.dart';

/// Whose cursor the controller sees over the picture.
enum ControlCursor {
  /// Of the computer I control, as it is in the picture; mine is hidden.
  theirs,

  /// Mine, without the delay of the picture; theirs is taken out of it.
  mine,
  both,
}

@immutable
class ControlTuning {
  const ControlTuning({
    this.cursor = ControlCursor.theirs,
    this.dot = false,
    this.screen = const ScreenTuning(),
    this.hideHere = false,
  });

  final ControlCursor cursor;

  /// A dot in place of my hidden cursor.
  final bool dot;

  /// How I want the screen that I control to be sent.
  final ScreenTuning screen;

  /// While this computer is controlled, its own cursor is hidden for the whole system.
  final bool hideHere;

  static const kbpsRange = (500, 30000), fpsRange = (5, 60), sizeRange = (0.25, 1.0);

  /// From an extension.
  static ControlTuning? parse(Object? json) => json is! Map<String, dynamic>
      ? null
      : ControlTuning(
          cursor: ControlCursor.values.asNameMap()[json['cursor']] ?? ControlCursor.theirs,
          dot: json['dot'] == true,
          screen: readScreen(json),
          hideHere: json['hideHere'] == true,
        );

  /// From an extension and from the other computer; what is wrong is left as usual.
  static ScreenTuning readScreen(Map<String, Object?> json) {
    double? number(String key, num min, num max) => switch (json[key]) {
      final num v when v.isFinite && v > 0 => v.clamp(min, max).toDouble(),
      _ => null,
    };
    return ScreenTuning(
      kbps: number('kbps', kbpsRange.$1, kbpsRange.$2)?.round(),
      fps: number('fps', fpsRange.$1, fpsRange.$2)?.round(),
      size: number('size', sizeRange.$1, sizeRange.$2) ?? 1,
      keepSize: json['keep'] != 'speed',
      even: json['even'] == true,
    );
  }

  /// What the other computer has to do for it (`set`, spec 07 §7.8).
  Map<String, Object?> get wish => {
    'cursor': cursor == ControlCursor.mine,
    'kbps': ?screen.kbps,
    'fps': ?screen.fps,
    if (screen.size != 1) 'size': screen.size,
    if (!screen.keepSize) 'keep': 'speed',
    if (screen.even) 'even': true,
  };

  @override
  bool operator ==(Object other) =>
      other is ControlTuning &&
      other.cursor == cursor &&
      other.dot == dot &&
      other.screen == screen &&
      other.hideHere == hideHere;

  @override
  int get hashCode => Object.hash(cursor, dot, screen, hideHere);
}

/// Of the running extension that has set it last.
class ControlTunings extends Notifier<ControlTuning> {
  final _all = <String, ControlTuning>{};

  @override
  ControlTuning build() => const ControlTuning();

  void set(String extension, ControlTuning? tuning) {
    _all.remove(extension);
    if (tuning != null) _all[extension] = tuning;
    _choose();
  }

  void keep(Set<String> running) {
    _all.removeWhere((id, _) => !running.contains(id));
    _choose();
  }

  void _choose() => state = _all.values.lastOrNull ?? const ControlTuning();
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
