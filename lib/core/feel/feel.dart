// How the app answers actions of the person: what an extension asks for with `app.feel`, checked and
// turned into what `AppFeel` draws and [FeelSounds] plays.

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ui/kit/feel/feel_spec.dart';
import '../../ui/kit/kit.dart' show AppFeel, parseColorHex;
import '../settings/settings_registry.dart';
import '../settings/settings_store.dart';
import '../sound/sound_player.dart';
import '../sound/sound_themes.dart';
import 'feel_sounds.dart';

export '../../ui/kit/feel/feel_spec.dart';
export 'feel_sounds.dart';

class Feel {
  const Feel(this.spec, this.sound);

  final FeelSpec spec;
  final FeelSound sound;

  /// Whatever is wrong or missing in [json] is taken as usual.
  static Feel? parse(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final j = _Json(json);
    final emoji = j.map('emoji', 60);
    return Feel(
      FeelSpec(
        style: _style(_Json(json['style'])),
        shake: j.number('shake', 0.5),
        size: j.number('size', 0.5),
        combo: j.on('combo', true),
        rage: j.number('rage', 25, 0, 500).round(),
        rageTitle: j.text('title', 16),
        send: j.on('send', true),
        crumble: j.on('crumble', true),
        heavy: j.on('heavy', true),
        acts: j.on('acts', true),
        calls: j.on('calls', true),
        lines: j.on('lines', false),
        emoji: {
          for (final e in emoji.entries)
            e.key: FeelFly.values.asNameMap()[_Json(e.value).text('fly', 20)] ?? FeelFly.up,
        },
      ),
      FeelSound(
        volume: j.number('volume', 0.45),
        bright: j.number('bright', 0.65),
        hit: _hit(_Json(json['hit'])),
        tunes: {for (final e in j.map('tunes', 60).entries) e.key: _tune(_Json(e.value))},
        emoji: {for (final e in emoji.entries) e.key: _Json(e.value).text('tune', 40)},
      ),
    );
  }

  static FeelStyle _style(_Json j) {
    const usual = FeelStyle.arcade;
    final depth = j.list('depth', 2);
    double way(int i) => depth.length == 2 && depth[i] is num ? (depth[i] as num).toDouble().clamp(-1, 1) : 1;
    return FeelStyle(
      face: j.colors('face', 4, usual.face),
      side: j.color('side', usual.side),
      line: j.color('line', usual.line),
      bits: j.colors('bits', 1, usual.bits),
      fire: j.colors('fire', 5, usual.fire),
      depth: Offset(way(0), way(1)),
      pixel: j.number('pixel', 4, 1, 12),
      life: j.number('life', 500, 150, 2000).round(),
      star: j.on('star', false),
      trail: j.on('trail', false),
      cubes: j.on('cubes', false),
    );
  }

  static FeelHit _hit(_Json j) {
    const usual = FeelHit();
    return FeelHit(
      wave: _wave(j, usual.wave),
      from: j.number('from', usual.from, 20, 8000),
      to: j.number('to', usual.to, 20, 8000),
      length: j.number('length', usual.length, 0.01, 1),
      second: j.number('second', 0, 0, 20),
      air: j.number('air', usual.air, 0, 12000),
      airGain: j.number('airGain', usual.airGain, 0, 2),
      airLength: j.number('airLength', usual.airLength, 0.01, 1),
    );
  }

  static SynthWave _wave(_Json j, SynthWave or) => SynthWave.values.asNameMap()[j.text('wave', 20)] ?? or;

  static FeelTune _tune(_Json j) => FeelTune(
    wave: _wave(j, SynthWave.square),
    notes: [
      for (final n in j.list('notes', 32))
        if (n is List && n.length >= 3 && n.take(5).every((v) => v is num && v.isFinite))
          (
            note: (n[0] as num).toDouble().clamp(20, 110),
            at: (n[1] as num).toDouble().clamp(0, 4),
            length: (n[2] as num).toDouble().clamp(0.02, 3),
            loud: n.length > 3 ? (n[3] as num).toDouble().clamp(0, 2) : 1,
            to: n.length > 4 ? (n[4] as num).toDouble().clamp(20, 110) : null,
          ),
    ],
    extra: [for (final e in j.list('extra', 16)) _piece(_Json(e))],
    beats: [
      for (final b in j.list('beats', 16))
        if (b is num && b.isFinite) b.toDouble().clamp(0, 10),
    ],
    every: j.number('every', 2, 0.5, 10),
  );

  static SynthPiece _piece(_Json j) => SynthPiece(
    kind: switch (j.text('kind', 10)) {
      'air' => SynthKind.air,
      'snap' => SynthKind.snap,
      _ => SynthKind.knock,
    },
    wave: _wave(j, SynthWave.sine),
    from: j.number('from', 200, 20, 16000),
    to: j.number('to', 100, 20, 16000),
    gain: j.number('gain', 0.5, 0, 2),
    len: j.number('length', 0.2, 0.005, 3),
    at: j.number('at', 0, 0, 4),
    attack: j.number('attack', 0.004, 0.001, 3),
    top: j.number('top', 0, 0, 16000),
  );
}

/// Reads what someone else has written.
class _Json {
  _Json(Object? json) : _all = json is Map<String, dynamic> ? json : const {};

  final Map<String, dynamic> _all;

  double number(String key, double or, [double min = 0, double max = 1]) => switch (_all[key]) {
    final num v when v.isFinite => v.toDouble().clamp(min, max),
    _ => or,
  };

  bool on(String key, bool or) => switch (_all[key]) {
    final bool v => v,
    _ => or,
  };

  String text(String key, int most) => switch (_all[key]) {
    final String s => s.characters.take(most).toString(),
    _ => '',
  };

  List<Object?> list(String key, int most) => switch (_all[key]) {
    final List<Object?> l => l.take(most).toList(),
    _ => const [],
  };

  Map<String, Object?> map(String key, int most) => switch (_all[key]) {
    final Map<String, dynamic> m => Map.fromEntries(m.entries.take(most)),
    _ => const {},
  };

  static Color? _color(Object? v) => v is String ? parseColorHex(v) : null;

  Color color(String key, Color or) => _color(_all[key]) ?? or;

  List<Color> colors(String key, int least, List<Color> or) {
    final all = list(key, 12).map(_color).nonNulls.toList();
    return all.length < least ? or : all;
  }
}

/// What extensions ask for now; the last one turned on wins. Set by `extensionsProvider`.
class FeelNotifier extends Notifier<Feel?> {
  @override
  Feel? build() => null;

  void set(Feel? feel) {
    if (state != feel) state = feel;
  }
}

final feelProvider = NotifierProvider<FeelNotifier, Feel?>(FeelNotifier.new);

final feelSoundsProvider = Provider<FeelSounds>(
  (ref) => FeelSounds(
    ref.watch(synthProvider),
    () => ref.read(feelProvider)?.sound,
    () => ref.read(settingsProvider.notifier).valueOf(soundVolumeSetting) / 100,
  ),
);

/// Sounds of the app that have a tune in the feel are played by it, and the window shakes to them.
class FeelPlayer implements SoundPlayer {
  FeelPlayer(this._usual, this._feel, this._sounds);

  final SoundPlayer _usual;
  final Feel? Function() _feel;
  final FeelSounds Function() _sounds;
  final _rings = <AppSound, Timer>{};

  FeelTune? _tune(AppSound sound) {
    final feel = _feel();
    return feel == null || !feel.spec.calls ? null : feel.sound.tunes[sound.name];
  }

  @override
  void play(AppSound sound) {
    if (_tune(sound) == null) return _usual.play(sound);
    _sounds().tune(sound.name);
    final window = AppFeel.everywhere.firstOrNull;
    switch (sound) {
      case AppSound.message:
        window?.arrived();
      case AppSound.join:
        window?.quake(9);
        _sounds().knock(pitch: 0.9);
      case AppSound.leave:
        window?.quake(14);
        _sounds().knock(pitch: 0.55);
      default:
        window?.quake(3);
    }
  }

  @override
  void loop(AppSound sound, bool on) {
    _rings.remove(sound)?.cancel();
    if (!on || _tune(sound) == null) return _usual.loop(sound, on);
    _ring(sound);
  }

  void _ring(AppSound sound) {
    final tune = _tune(sound);
    if (tune == null) {
      // The extension was turned off while it rings.
      _rings.remove(sound);
      return _usual.loop(sound, true);
    }
    final incoming = sound == AppSound.ring;
    _sounds().tune(sound.name);
    for (final beat in tune.beats) {
      Timer(Duration(milliseconds: (beat * 1000).round()), () {
        if (!_rings.containsKey(sound)) return;
        _sounds().knock(pitch: incoming ? 0.75 : 0.6, gain: incoming ? 0.8 : 0.5);
        AppFeel.everywhere.firstOrNull?.beat(incoming: incoming);
      });
    }
    _rings[sound] = Timer(Duration(milliseconds: (tune.every * 1000).round()), () => _ring(sound));
  }

  @override
  void preview(AppSound sound) => _usual.preview(sound);
}
