import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';

/// Choosing a picture file (replaced in tests). `null` if cancelled.
final imagePickProvider = Provider<Future<Uint8List?> Function()>(
  (ref) => () async {
    final path = (await FilePicker.pickFiles(type: FileType.image)).firstOrNull?.path;
    return path == null ? null : File(path).readAsBytes();
  },
);

/// Choose a picture and crop an avatar from it. `null` if cancelled.
Future<Uint8List?> pickAvatar(BuildContext context, WidgetRef ref, {bool square = false}) async {
  final l = L10n.of(context);
  final bytes = await ref.read(imagePickProvider)();
  if (bytes == null || !context.mounted) return null;
  final ui.Image image;
  try {
    final codec = await ui.instantiateImageCodec(bytes);
    image = (await codec.getNextFrame()).image;
    codec.dispose();
  } catch (_) {
    if (context.mounted) showAppToast(context, l.avatarBadFile, tone: AppStatusTone.danger);
    return null;
  }
  if (!context.mounted) return null;
  final crop = AppCropController(image);
  final ok = await showAppDialog<Uint8List>(
    context,
    title: l.avatarCrop,
    width: 520,
    owned: [crop],
    content: (_) => AppCropper(controller: crop, square: square, previewLabel: l.avatarPreview, hint: l.avatarCropHint),
    actions: (ctx) => [
      AppButton(label: l.authCancel, variant: AppButtonVariant.ghost, onPressed: () => Navigator.of(ctx).pop()),
      AppButton(
        label: l.avatarDone,
        variant: AppButtonVariant.primary,
        onPressed: () async {
          final png = await crop.export();
          if (ctx.mounted) Navigator.of(ctx).pop(png);
        },
      ),
    ],
  );
  return ok;
}

/// The row "picture, change, remove" for windows creating and editing a group
/// or server. `image` is the chosen one, `current` the one set now.
class AvatarField extends ConsumerWidget {
  const AvatarField({super.key, this.image, this.current, this.square = false, required this.onChanged});

  final Uint8List? image;
  final Widget? current;
  final bool square;

  /// A new picture or `null` to remove.
  final ValueChanged<Uint8List?> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    Future<void> pick() async {
      final next = await pickAvatar(context, ref, square: square);
      if (next != null) onChanged(next);
    }

    final has = image != null || current != null;
    return Row(
      children: [
        if (image case final i?)
          square
              ? AppAvatar.square(name: '', seed: '', size: 56, image: MemoryImage(i))
              : AppAvatar(name: '', seed: '', size: 56, image: MemoryImage(i))
        else
          current ?? AppImageSlot(tooltip: l.avatarPick, square: square, onPressed: pick),
        const AppGap.m(),
        Flexible(
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              AppButton(label: has ? l.avatarChange : l.avatarPick, variant: AppButtonVariant.ghost, onPressed: pick),
              if (has)
                AppButton(label: l.avatarRemove, variant: AppButtonVariant.ghost, onPressed: () => onChanged(null)),
            ],
          ),
        ),
      ],
    );
  }
}
