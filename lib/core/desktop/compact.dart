// The compact mode: the whole app in a small window that shows one screen at a
// time. Both sizes of the window are remembered.

import 'dart:async';
import 'dart:ui' show Size;

import 'package:flutter/widgets.dart' show WidgetsBinding, WidgetsBindingObserver;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../settings/settings_store.dart';
import 'desktop.dart';

/// The shape of the main window (`null` outside computers).
final windowShaperProvider = Provider<WindowShaper?>((ref) => ref.watch(desktopShellProvider));

typedef CompactState = ({bool on, bool onTop});

class CompactMode extends Notifier<CompactState> with WidgetsBindingObserver {
  static const _on = 'layout.compact';
  static const _onTop = 'layout.compact_on_top';
  static const _sizes = {WindowShape.full: 'layout.window', WindowShape.compact: 'layout.compact_window'};

  /// While the edge is being dragged the size changes many times a second.
  static const _settled = Duration(milliseconds: 500);
  Timer? _sizing;

  WindowShaper? get _window => ref.read(windowShaperProvider);
  bool get available => _window != null;

  @override
  CompactState build() {
    final saved = ref.watch(settingsBackendProvider).load();
    WidgetsBinding.instance.addObserver(this);
    ref.onDispose(() {
      WidgetsBinding.instance.removeObserver(this);
      _sizing?.cancel();
    });
    final now = (on: saved[_on] == '1', onTop: saved[_onTop] == '1');
    if (ref.watch(windowShaperProvider) case final window?) {
      for (final MapEntry(key: shape, value: key) in _sizes.entries) {
        if (_read(saved[key]) case final size?) window.remember(shape, size);
      }
      // Not while the widgets are being built: the system draws the window at once.
      Timer.run(() => _apply(now));
    }
    return now;
  }

  void set(bool on) => _change((on: on, onTop: state.onTop));
  void setOnTop(bool onTop) => _change((on: state.on, onTop: onTop));

  void _change(CompactState next) {
    if (next == state) return;
    _saveSize();
    _apply(next);
    state = next;
    _save(_on, next.on ? '1' : '0');
    _save(_onTop, next.onTop ? '1' : '0');
  }

  void _apply(CompactState next) =>
      _window?.reshape(next.on ? WindowShape.compact : WindowShape.full, onTop: next.on && next.onTop);

  void _save(String key, String value) => unawaited(ref.read(settingsBackendProvider).save(key, value));

  static Size? _read(String? saved) => switch (saved?.split(' ').map(double.tryParse).toList()) {
    [final w?, final h?] => Size(w, h),
    _ => null,
  };

  @override
  void didChangeMetrics() {
    _sizing?.cancel();
    _sizing = Timer(_settled, _saveSize);
  }

  void _saveSize() {
    _sizing?.cancel();
    final now = _window?.plain;
    final key = _sizes[now?.$1];
    if (now == null || key == null) return;
    final value = '${now.$2.width.round()} ${now.$2.height.round()}';
    if (ref.read(settingsBackendProvider).load()[key] != value) _save(key, value);
  }
}

final compactProvider = NotifierProvider<CompactMode, CompactState>(CompactMode.new);
