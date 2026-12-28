import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/calls/calls.dart';
import '../../../core/platform.dart';
import '../../../core/settings/hotkey.dart';
import '../../../core/settings/setting.dart';
import '../../../core/settings/settings_registry.dart';
import '../../../core/settings/settings_store.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';

/// Where hotkeys work and what the two modes mean.
class HotkeysNote extends StatelessWidget {
  const HotkeysNote({super.key});

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return AppText.muted([l.hotkeysModeNote, l.hotkeysNote, if (isWindows) l.hotkeysShareNote].join('\n'));
  }
}

/// Hotkeys by groups, each folded under its title.
class HotkeysPanel extends StatefulWidget {
  const HotkeysPanel({super.key});

  @override
  State<HotkeysPanel> createState() => _HotkeysPanelState();
}

class _HotkeysPanelState extends State<HotkeysPanel> {
  final _open = {HotkeyGroup.voice};

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const HotkeysNote(),
        const AppGap.s(),
        for (final g in HotkeyGroup.values)
          AppFold(
            title: switch (g) {
              HotkeyGroup.voice => l.hotkeysVoice,
              HotkeyGroup.stream => l.settingsSectionStream,
              HotkeyGroup.drawing => l.hotkeysDrawing,
              HotkeyGroup.system => l.hotkeysSystem,
            },
            open: _open.contains(g),
            onToggle: () => setState(() => _open.remove(g) || _open.add(g)),
            children: [
              if (_open.contains(g))
                for (final s in hotkeySettings.values)
                  if (s.action.group == g && s.isVisible) HotkeyRow(s, key: ValueKey(s.key)),
            ],
          ),
      ],
    );
  }
}

/// A hotkey: press the button and then the key; how it works; remove.
class HotkeyRow extends ConsumerStatefulWidget {
  const HotkeyRow(this.setting, {super.key});

  final HotkeySetting setting;

  @override
  ConsumerState<HotkeyRow> createState() => _HotkeyRowState();
}

class _HotkeyRowState extends ConsumerState<HotkeyRow> {
  late final _focus = FocusNode(onKeyEvent: _onKey);
  late final _recording = ref.read(hotkeyRecordingProvider.notifier);
  bool _waiting = false;

  /// The chosen keys are not released yet.
  bool _holding = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus) _wait(false);
    });
  }

  @override
  void dispose() {
    if (_holding) HardwareKeyboard.instance.removeHandler(_onRelease);
    if (_waiting || _holding) {
      final recording = _recording;
      Future.microtask(() => recording.set(false));
    }
    _focus.dispose();
    super.dispose();
  }

  void _wait(bool on) {
    if (on == _waiting || !mounted) return;
    setState(() => _waiting = on);
    if (on) {
      _stopHolding();
      _recording.set(true);
      _focus.requestFocus();
    } else {
      _silentUntilReleased();
    }
  }

  /// The keys just chosen are still held: let go of them first, or they would do their new job
  /// right away.
  void _silentUntilReleased() {
    if (HardwareKeyboard.instance.physicalKeysPressed.isEmpty) {
      _recording.set(false);
    } else if (!_holding) {
      _holding = true;
      HardwareKeyboard.instance.addHandler(_onRelease);
    }
  }

  void _stopHolding() {
    if (!_holding) return;
    _holding = false;
    HardwareKeyboard.instance.removeHandler(_onRelease);
  }

  bool _onRelease(KeyEvent e) {
    if (HardwareKeyboard.instance.physicalKeysPressed.isEmpty) {
      _stopHolding();
      // After this release has passed by the hotkeys too.
      final recording = _recording;
      scheduleMicrotask(() => recording.set(false));
    }
    return false;
  }

  KeyEventResult _onKey(FocusNode _, KeyEvent e) {
    if (!_waiting) return KeyEventResult.ignored;
    if (e.physicalKey == PhysicalKeyboardKey.escape) {
      if (e is KeyDownEvent) _wait(false);
      return KeyEventResult.handled;
    }
    // A modifier alone is taken when released: until then it may be the start
    // of a combination.
    if (Hotkey.isModifier(e.physicalKey) ? e is KeyUpEvent : e is KeyDownEvent) {
      _assign(Hotkey.of(e, _value.mode));
      _wait(false);
    }
    return KeyEventResult.handled;
  }

  Hotkey get _value => ref.read(settingsProvider.notifier).valueOf(widget.setting);

  void _assign(Hotkey k) {
    final store = ref.read(settingsProvider.notifier);
    // One combination does one thing.
    for (final s in hotkeySettings.values) {
      final other = store.valueOf(s);
      if (s != widget.setting && other.sameKeys(k)) store.set(s, Hotkey(mode: other.mode));
    }
    store.set(widget.setting, k);
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final s = widget.setting;
    final value = watchSetting(ref, s);
    return AppSettingRow(
      title: s.title(l),
      control: Row(
        spacing: 8,
        children: [
          if (value.assigned && s.holdable)
            AppSegmented<HotkeyMode>(
              segments: [AppSegment(HotkeyMode.hold, l.hotkeyHold), AppSegment(HotkeyMode.toggle, l.hotkeyToggle)],
              value: value.mode,
              onChanged: (m) => ref.read(settingsProvider.notifier).set(s, value.withMode(m)),
            ),
          Focus(
            focusNode: _focus,
            child: AppButton(
              label: _waiting ? l.hotkeyPress : (value.assigned ? value.text : l.hotkeyNone),
              variant: _waiting ? AppButtonVariant.primary : AppButtonVariant.secondary,
              onPressed: () => _wait(!_waiting),
            ),
          ),
          if (value.assigned)
            AppIconButton(
              icon: AppIcons.close,
              tooltip: l.hotkeyRemove,
              onPressed: () => ref.read(settingsProvider.notifier).set(s, Hotkey(mode: value.mode)),
            ),
        ],
      ),
    );
  }
}
