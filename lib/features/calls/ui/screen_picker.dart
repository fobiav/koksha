import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/calls/calls.dart';
import '../../../core/errors.dart';
import '../../../core/notifications/call_service.dart';
import '../../../core/platform.dart';
import '../../../core/settings/settings_registry.dart';
import '../../../core/settings/settings_store.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../../ui/theme/tokens.dart';

/// Choosing a screen or window, quality and sound, and starting to share or,
/// while sharing, changing the stream.
Future<void> pickAndShareScreen(BuildContext context, WidgetRef ref) async {
  final ctl = ref.read(activeCallProvider.notifier);
  final (sources, codecs) = await (ctl.screenSources(), ctl.screenCodecs()).wait;
  if (!context.mounted) return;
  // The last choice could have been made with another graphics card.
  final store = ref.read(settingsProvider.notifier);
  final codec = store.valueOf(screenCodecSetting);
  if (codec != ScreenCodec.auto && !codecs.contains(codec)) store.set(screenCodecSetting, ScreenCodec.auto);
  // It is tried once and that takes a moment: by the time the source is chosen it is ready.
  ref.read(cardEncoderProvider)().ignore();
  final engine = ctl.engine;
  if (engine == null) return;
  final now = ref.read(activeCallProvider)?.sharedId;
  final picked = await showAppDialog<ScreenSource>(
    context,
    title: now == null ? L10n.of(context).callScreenPick : L10n.of(context).screenChangeTitle,
    width: 640,
    content: (_) => _ScreenPicker(engine: engine, sources: sources, codecs: codecs, now: now),
  );
  if (picked == null) return;
  try {
    await ctl.startScreenShare(picked);
  } catch (e) {
    if (context.mounted) showError(context, e);
  }
}

/// On a phone the system itself asks what to share.
Future<void> sharePhoneScreen(BuildContext context, WidgetRef ref) async {
  final ctl = ref.read(activeCallProvider.notifier);
  final service = ref.read(callServiceProvider.notifier);
  try {
    if (await ctl.engine?.askScreen() != true) return;
    await service.prepareScreen();
    await ctl.startScreenShare(const ScreenSource(id: '', name: '', window: false));
  } catch (e) {
    service.screenFailed();
    if (context.mounted) showError(context, e);
  }
}

class _ScreenPicker extends ConsumerStatefulWidget {
  const _ScreenPicker({required this.engine, required this.sources, required this.codecs, this.now});

  final CallEngine engine;
  final List<ScreenSource> sources;
  final Set<ScreenCodec> codecs;

  /// What is shared now, by id.
  final String? now;

  @override
  ConsumerState<_ScreenPicker> createState() => _ScreenPickerState();
}

class _ScreenPickerState extends ConsumerState<_ScreenPicker> {
  late List<ScreenSource> _sources = widget.sources;
  late String? _pickedId = _sources.any((s) => s.id == widget.now) ? widget.now : null;
  late bool _windows = _picked?.window ?? false;

  ScreenSource? get _picked => _sources.where((s) => s.id == _pickedId).firstOrNull;

  /// Keeps up with opened, closed and minimized windows.
  Timer? _refresh;
  bool _refreshing = false;

  @override
  void initState() {
    super.initState();
    _refresh = Timer.periodic(const Duration(seconds: 1), (_) => unawaited(_update()));
  }

  Future<void> _update() async {
    if (_refreshing) return;
    _refreshing = true;
    try {
      final now = await widget.engine.refreshScreenSources();
      if (!mounted) return;
      setState(() => _sources = now);
    } catch (_) {
      // The list stays as it was.
    } finally {
      _refreshing = false;
    }
    // The picture of the chosen source is kept fresh, the ones that did not come are asked for
    // again.
    final have = widget.engine.screenPreviews.value;
    for (final s in _sources) {
      if (s.window == _windows && !s.minimized && (s.id == _pickedId || !have.containsKey(s.id))) {
        unawaited(widget.engine.refreshScreenPreview(s.id));
      }
    }
  }

  @override
  void dispose() {
    _refresh?.cancel();
    super.dispose();
  }

  Widget _field(String title, Widget field, String note) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [AppText.section(title), const AppGap.xs(), field, const AppGap.xs(), AppText.caption(note)],
  );

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final t = context.tokens;
    final store = ref.read(settingsProvider.notifier);
    final mode = watchSetting(ref, screenModeSetting);
    final quality = watchSetting(ref, screenQualitySetting);
    final codec = watchSetting(ref, screenCodecSetting);
    final shown = [
      for (final s in _sources)
        if (s.window == _windows) s,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: AppSegmented<bool>(
            segments: [AppSegment(false, l.callScreenScreens), AppSegment(true, l.callScreenWindows)],
            value: _windows,
            onChanged: (v) => setState(() {
              _windows = v;
              _pickedId = null;
            }),
          ),
        ),
        const AppGap.m(),
        if (shown.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(vertical: t.space.xl),
            child: Center(child: AppText.muted(l.callScreenNone)),
          )
        else
          ValueListenableBuilder<Map<String, Uint8List>>(
            valueListenable: widget.engine.screenPreviews,
            builder: (_, previews, _) => GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: t.space.s,
              crossAxisSpacing: t.space.s,
              childAspectRatio: 1.35,
              children: [
                for (final s in shown)
                  AppPreviewTile(
                    label: s.name,
                    image: s.minimized ? null : previews[s.id],
                    icon: s.window ? AppIcons.window : AppIcons.monitor,
                    note: s.minimized ? l.callScreenMinimized : null,
                    selected: _pickedId == s.id,
                    onTap: () => setState(() => _pickedId = s.id),
                  ),
              ],
            ),
          ),
        if (_picked?.minimized ?? false) ...[const AppGap.s(), AppText.caption(l.callScreenWillOpen)],
        if (isWindows) ...[
          const AppGap.l(),
          AppText.section(l.screenModeTitle),
          const AppGap.xs(),
          Align(
            alignment: Alignment.centerLeft,
            child: AppSegmented<ScreenMode>(
              segments: [for (final o in screenModeSetting.options) AppSegment(o.value, o.label(l))],
              value: mode,
              onChanged: (v) => store.set(screenModeSetting, v),
            ),
          ),
          if (mode != ScreenMode.video) ...[
            const AppGap.xs(),
            AppText.caption(
              [
                if (mode == ScreenMode.sound) l.screenSoundOnlyNote,
                _windows ? l.screenSoundWindow : l.screenSoundScreen,
              ].join(' '),
            ),
          ],
        ],
        if (mode != ScreenMode.sound || !isWindows) ...[
          const AppGap.l(),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _field(
                  l.screenQualityTitle,
                  AppSelect<ScreenQuality>(
                    value: quality,
                    options: [for (final o in screenQualitySetting.options) (o.value, o.label(l))],
                    onChanged: (v) => store.set(screenQualitySetting, v),
                  ),
                  switch (quality) {
                    ScreenQuality.sharp => l.screenQualitySharpNote,
                    ScreenQuality.smooth => l.screenQualitySmoothNote,
                    ScreenQuality.economy => l.screenQualityEconomyNote,
                  },
                ),
              ),
              const AppGap.l(),
              Expanded(
                child: _field(
                  l.screenCodecTitle,
                  AppSelect<ScreenCodec>(
                    value: codec,
                    options: [
                      for (final c in ScreenCodec.values)
                        (
                          c,
                          c == ScreenCodec.auto
                              ? l.screenCodecAuto
                              : widget.codecs.contains(c)
                              ? c.label
                              : l.screenCodecMissing(c.label),
                        ),
                    ],
                    onChanged: (v) {
                      if (v == ScreenCodec.auto || widget.codecs.contains(v)) store.set(screenCodecSetting, v);
                    },
                  ),
                  switch (codec) {
                    ScreenCodec.auto => l.screenCodecAutoNote,
                    ScreenCodec.vp9 => l.screenCodecVp9Note,
                    ScreenCodec.av1 => l.screenCodecAv1Note,
                    ScreenCodec.h264 => l.screenCodecH264Note,
                    ScreenCodec.vp8 => l.screenCodecVp8Note,
                  },
                ),
              ),
            ],
          ),
        ],
        const AppGap.l(),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            AppButton(
              label: l.commonCancel,
              variant: AppButtonVariant.ghost,
              onPressed: () => Navigator.of(context).pop(),
            ),
            const AppGap.s(),
            AppButton(
              label: widget.now == null ? l.callScreenStart : l.screenChangeApply,
              icon: AppIcons.screenShare,
              variant: AppButtonVariant.primary,
              onPressed: _picked == null ? null : () => Navigator.of(context).pop(_picked),
            ),
          ],
        ),
      ],
    );
  }
}
