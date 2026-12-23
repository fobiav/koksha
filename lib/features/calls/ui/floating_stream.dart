import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/calls/calls.dart';
import '../../../core/messaging/messaging.dart';
import '../../../core/messaging/secret.dart';
import '../../../core/settings/settings_store.dart';
import '../../../core/windows/windows.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import 'call_volume.dart';
import 'stream_view.dart';

/// The stream I watch as a small window above other chats. It can be moved,
/// resized, its picture hidden leaving the sound; a double click goes to the
/// call.
class FloatingStream extends ConsumerStatefulWidget {
  const FloatingStream({super.key});

  @override
  ConsumerState<FloatingStream> createState() => _FloatingStreamState();
}

class _FloatingStreamState extends ConsumerState<FloatingStream> {
  /// Whose picture was hidden: the sound and a caption remain.
  String? _hidden;

  @override
  Widget build(BuildContext context) {
    final call = ref.watch(activeCallProvider);
    final room = ref.watch(selectedRoomProvider);
    final secret = ref.watch(selectedSecretProvider);
    final windows = ref.watch(appWindowsProvider);
    if (call == null || (room == call.roomId && secret == null)) return const SizedBox.shrink();
    final p = call.participants
        .where(
          (p) =>
              !p.local &&
              p.screenOn &&
              p.watching &&
              !p.listening &&
              !windows.any((o) => o.target == StreamWindowTarget(p.identity, screen: true)),
        )
        .firstOrNull;
    if (p == null) return const SizedBox.shrink();
    final l = L10n.of(context);
    final name = call.nameOf(p.identity);
    void open() => ref.read(selectedRoomProvider.notifier).select(call.roomId);
    final place = ref.watch(floatingStreamProvider);
    final hidden = _hidden == p.identity;
    return AppFloating(
      place: place,
      onPlace: ref.read(floatingStreamProvider.notifier).set,
      aspect: hidden ? null : 16 / 9,
      onDoubleTap: open,
      child: hidden
          ? AppModeChip(
              icon: AppIcons.headphones,
              label: l.floatingSoundOnly(name),
              tooltip: l.floatingShow,
              onTap: () => setState(() => _hidden = null),
            )
          : AppVideoTile(
              name: l.callScreenOf(name),
              seed: p.user,
              icon: AppIcons.screenShare,
              video: StreamPicture(target: StreamWindowTarget(p.identity, screen: true)),
              tools: [
                if (p.screenSound)
                  AppTileTool(
                    icon: AppIcons.voiceChannel,
                    tooltip: l.callVolume,
                    onPressed: () => showVolumeDialog(context, ref, p.user, name, screen: true),
                  ),
                AppTileTool(
                  icon: AppIcons.hideOnline,
                  tooltip: l.floatingHide,
                  onPressed: () => setState(() => _hidden = p.identity),
                ),
                AppTileTool(icon: AppIcons.expand, tooltip: l.floatingOpen, onPressed: open),
              ],
            ),
    );
  }
}
