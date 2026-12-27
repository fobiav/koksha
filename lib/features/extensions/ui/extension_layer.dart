import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/extensions/extensions.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../../ui/theme/tokens.dart';
import 'extension_view.dart';

/// What extensions show over the app: effects and their windows. Dialogs of the
/// app are always above, and while the rights are being asked nothing is here.
class ExtensionLayer extends ConsumerWidget {
  const ExtensionLayer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(extensionsProvider.select((s) => s.toast), (_, toast) {
      if (toast == null || ref.read(extensionsProvider).asking) return;
      final name = ref.read(extensionsProvider).item(toast.extension)?.name ?? '';
      showAppToast(context, '$name: ${toast.text}');
    });
    final (asking, effects, windows) = ref.watch(extensionsProvider.select((s) => (s.asking, s.effects, s.windows)));
    if (asking) return const SizedBox.shrink();
    final scene = context.tokens.decor.scene != null;
    return Stack(
      children: [
        for (final e in effects.entries)
          if (!(scene && _behind(e.value))) Positioned.fill(key: ValueKey(('effect', e.key)), child: _Effect(e.value)),
        for (final (i, w) in windows.entries.indexed)
          Positioned.fill(
            key: ValueKey(('window', w.key)),
            child: _Window(id: w.key, window: w.value, index: i),
          ),
      ],
    );
  }
}

/// An effect that flies behind the panels, not over the texts.
bool _behind(Map<String, dynamic> effect) => effect['behind'] == true;

/// The effects that fly over the scene of a look and under everything else.
class ExtensionBackLayer extends ConsumerWidget {
  const ExtensionBackLayer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (asking, effects) = ref.watch(extensionsProvider.select((s) => (s.asking, s.effects)));
    return Stack(
      children: [
        if (!asking)
          for (final e in effects.entries)
            if (_behind(e.value)) Positioned.fill(key: ValueKey(e.key), child: _Effect(e.value)),
      ],
    );
  }
}

/// `{way: fall | rise | burst, emoji: [...], count, speed, size, opacity, behind}`.
class _Effect extends StatelessWidget {
  const _Effect(this.spec);

  final Map<String, dynamic> spec;

  @override
  Widget build(BuildContext context) {
    double number(String key, double or, double min, double max) => switch (spec[key]) {
      final num v when v.isFinite => v.toDouble().clamp(min, max),
      _ => or,
    };
    final emoji = switch (spec['emoji']) {
      final List<Object?> all => [for (final e in all.take(12)) '$e'],
      final String one => [one],
      _ => const <String>[],
    };
    return AppParticles(
      way: AppParticlesWay.values.asNameMap()[spec['way']] ?? AppParticlesWay.fall,
      emoji: [for (final e in emoji) e.characters.take(2).toString()],
      count: number('count', 30, 0, AppParticles.maxCount.toDouble()).round(),
      speed: number('speed', 1, 0.05, 10),
      size: number('size', 20, 6, 80),
      opacity: number('opacity', 1, 0.05, 1),
    );
  }
}

class _Window extends ConsumerStatefulWidget {
  const _Window({required this.id, required this.window, required this.index});

  final String id;
  final ExtensionWindow window;
  final int index;

  @override
  ConsumerState<_Window> createState() => _WindowState();
}

class _WindowState extends ConsumerState<_Window> {
  bool _minimized = false;
  late FloatingPlace _place = (right: 24.0 + widget.index * 28, bottom: 60.0 + widget.index * 28, width: 360);

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final ctl = ref.read(extensionsProvider.notifier);
    final item = ref.watch(extensionsProvider.select((s) => s.item(widget.id)));
    final screen = MediaQuery.sizeOf(context);
    final narrow = screen.width < 700;
    final height = _minimized
        ? AppToolWindow.barHeight
        : narrow
        ? screen.height * 0.55
        : (screen.height - 80).clamp(200.0, 520.0);
    final window = AppToolWindow(
      title: '${item?.icon ?? ''} ${widget.window.title}'.trim(),
      minimized: _minimized,
      onMinimize: () => setState(() => _minimized = !_minimized),
      onClose: () => ctl.closeWindow(widget.id),
      // The person always sees whose window it is.
      footer: AppText.caption(
        [
          l.extWindowOf(item?.name ?? widget.id),
          if (ExtensionView.hasInput(widget.window.content)) l.extWindowSecrets,
        ].join(' '),
      ),
      child: ExtensionView(node: widget.window.content, onCall: (call, args) => ctl.ui(widget.id, call, args)),
    );
    if (narrow) {
      return Align(
        alignment: Alignment.bottomCenter,
        child: SizedBox(height: height, child: window),
      );
    }
    return AppFloating(
      place: _place,
      onPlace: (p) => setState(() => _place = p),
      height: height,
      minWidth: 360,
      child: window,
    );
  }
}
