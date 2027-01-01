import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/calls/calls.dart';
import '../../../core/calls/direct/direct_choice.dart';
import '../../../core/errors.dart';
import '../../../core/messaging/messaging.dart';
import '../../../core/notifications/call_service.dart';
import '../../../core/platform.dart';
import '../../../core/settings/settings_registry.dart';
import '../../../core/settings/settings_store.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../../ui/theme/tokens.dart';
import 'direct_stream.dart';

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
  ref.read(cardEncodersProvider)().ignore();
  final engine = ctl.engine;
  if (engine == null) return;
  final now = ref.read(activeCallProvider)?.sharedId;
  final picked = await showAppPickDialog<ScreenSource>(
    context,
    (_) => _ScreenPicker(engine: engine, sources: sources, codecs: codecs, now: now),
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

final _screensFoldedProvider = NotifierProvider<LayoutFold, bool>(() => LayoutFold('layout.share_screens'));
final _windowsFoldedProvider = NotifierProvider<LayoutFold, bool>(() => LayoutFold('layout.share_windows'));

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

  ScreenSource? get _picked => _sources.where((s) => s.id == _pickedId).firstOrNull;

  /// The tile of what is shared now, to be seen at once.
  final _nowKey = GlobalKey();

  /// Keeps up with opened, closed and minimized windows.
  Timer? _refresh;
  bool _refreshing = false;

  @override
  void initState() {
    super.initState();
    _refresh = Timer.periodic(const Duration(seconds: 1), (_) => unawaited(_update()));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final tile = _nowKey.currentContext;
      if (tile != null) unawaited(Scrollable.ensureVisible(tile, alignment: 0.5));
    });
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
    final folded = (screens: ref.read(_screensFoldedProvider), windows: ref.read(_windowsFoldedProvider));
    for (final s in _sources) {
      if (!(s.window ? folded.windows : folded.screens) &&
          !s.minimized &&
          (s.id == _pickedId || !have.containsKey(s.id))) {
        unawaited(widget.engine.refreshScreenPreview(s.id));
      }
    }
  }

  @override
  void dispose() {
    _refresh?.cancel();
    super.dispose();
  }

  Widget _section(String title, NotifierProvider<LayoutFold, bool> folded, List<ScreenSource> sources) {
    final t = context.tokens;
    return AppFoldSection(
      title: title,
      count: sources.length,
      open: !ref.watch(folded),
      onToggle: () => ref.read(folded.notifier).toggle(),
      child: ValueListenableBuilder<Map<String, Uint8List>>(
        valueListenable: widget.engine.screenPreviews,
        builder: (_, previews, _) => AppPreviewGrid(
          bottom: t.space.s,
          children: [
            for (final s in sources)
              AppPreviewTile(
                key: s.id == widget.now ? _nowKey : ValueKey(s.id),
                label: s.name,
                image: s.minimized ? null : previews[s.id],
                icon: s.window ? AppIcons.window : AppIcons.monitor,
                note: s.minimized ? L10n.of(context).callScreenMinimized : null,
                selected: _pickedId == s.id,
                onTap: () => setState(() => _pickedId = s.id),
              ),
          ],
        ),
      ),
    );
  }

  Widget _field(String title, Widget field, String note, {int lines = 2}) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppText.section(title),
      const AppGap.xs(),
      field,
      const AppGap.xs(),
      AppFieldNote(note, lines: lines),
    ],
  );

  /// What to send, what matters more and the codec. Nothing of it disappears: what has no meaning
  /// now is only turned off.
  Widget _options() {
    final l = L10n.of(context);
    final store = ref.read(settingsProvider.notifier);
    final mode = watchSetting(ref, screenModeSetting);
    final quality = watchSetting(ref, screenQualitySetting);
    final codec = watchSetting(ref, screenCodecSetting);
    final picture = mode != ScreenMode.sound || !isWindows;
    final modes = AppSelect<ScreenMode>(
      value: mode,
      options: [for (final o in screenModeSetting.options) (o.value, o.label(l))],
      onChanged: (v) => store.set(screenModeSetting, v),
    );
    final qualities = _field(
      l.screenQualityTitle,
      AppSelect<ScreenQuality>(
        value: quality,
        options: [for (final o in screenQualitySetting.options) (o.value, o.label(l))],
        onChanged: picture ? (v) => store.set(screenQualitySetting, v) : null,
      ),
      switch (quality) {
        ScreenQuality.sharp => l.screenQualitySharpNote,
        ScreenQuality.smooth => l.screenQualitySmoothNote,
        ScreenQuality.economy => l.screenQualityEconomyNote,
      },
    );
    final codecs = _field(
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
        onChanged: !picture
            ? null
            : (v) {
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
    );
    final roomId = ref.watch(activeCallProvider.select((c) => c?.roomId));
    final room = roomId == null ? null : ref.read(clientProvider)?.room(roomId: roomId);
    final way = directSettingOf(room);
    final direct = watchSetting(ref, way);
    Future<void> choose(bool on) async {
      if (on && !directSmall(room) && !await confirmDirectStream(context, quality)) return;
      store.set(way, on);
    }

    final ways = _field(
      l.directTitle,
      AppSelect<bool>(
        value: direct,
        options: [(true, l.directWay), (false, l.directServer)],
        onChanged: (v) => unawaited(choose(v)),
      ),
      direct ? l.directWayNote : l.directServerNote,
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: context.tokens.space.l,
      children: [
        if (isWindows)
          Expanded(
            child: _field(
              l.screenModeTitle,
              modes,
              mode == ScreenMode.video
                  ? l.screenVideoOnlyNote
                  : _picked?.window ?? false
                  ? l.screenSoundWindow
                  : l.screenSoundScreen,
            ),
          ),
        for (final field in [qualities, codecs])
          Expanded(
            child: AppDimmed(dimmed: !picture, child: field),
          ),
        Expanded(child: ways),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final picked = _picked;
    final screens = [
      for (final s in _sources)
        if (!s.window) s,
    ];
    final windows = [
      for (final s in _sources)
        if (s.window) s,
    ];
    return AppPickDialog(
      title: widget.now == null ? l.callScreenPick : l.screenChangeTitle,
      sections: [
        _section(l.callScreenScreens, _screensFoldedProvider, screens),
        _section(l.callScreenWindows, _windowsFoldedProvider, windows),
      ],
      options: _options(),
      hint: picked == null
          ? l.callScreenChoose
          : picked.minimized
          ? l.callScreenWillOpen
          : picked.name,
      actions: [
        AppButton(label: l.commonCancel, variant: AppButtonVariant.ghost, onPressed: () => Navigator.of(context).pop()),
        AppButton(
          label: widget.now == null ? l.callScreenStart : l.screenChangeApply,
          icon: AppIcons.screenShare,
          variant: AppButtonVariant.primary,
          onPressed: picked == null ? null : () => Navigator.of(context).pop(picked),
        ),
      ],
    );
  }
}
