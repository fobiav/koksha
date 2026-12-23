// Own stickers: make one from any picture, copy someone's, import a pack from
// Telegram.

import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors.dart';
import '../../../core/messaging/messaging.dart';
import '../../../core/rust/bridge/api/video.dart' show stickerPicture;
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../../ui/theme/tokens.dart';
import '../state/stickers_state.dart';

/// A sticker side is never larger (as in Telegram).
const _side = 512;

/// Margin for the white outline.
const _outlinePad = 14.0;

bool _isGif(Uint8List b) => b.length > 3 && b[0] == 0x47 && b[1] == 0x49 && b[2] == 0x46;

/// Picture → PNG sticker: fitted into 512×512, optionally with a white outline
/// along the contour. A GIF without an outline stays as is, animated.
Future<Uint8List> renderSticker(Uint8List source, {required bool outline}) async {
  if (_isGif(source) && !outline) return source;
  final codec = await ui.instantiateImageCodec(source);
  final image = (await codec.getNextFrame()).image;
  final pad = outline ? _outlinePad : 0.0;
  final k = math.min((_side - pad * 2) / image.width, (_side - pad * 2) / image.height);
  final w = (image.width * k).roundToDouble();
  final h = (image.height * k).roundToDouble();
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final from = Offset.zero & Size(image.width.toDouble(), image.height.toDouble());
  final to = Rect.fromLTWH(pad, pad, w, h);
  if (outline) {
    // The silhouette of the picture drawn in white around a circle.
    final white = Paint()
      ..filterQuality = FilterQuality.medium
      ..colorFilter = ColorFilter.mode(stickerOutlineColor, BlendMode.srcIn);
    for (var a = 0; a < 360; a += 15) {
      final r = a * math.pi / 180;
      canvas.drawImageRect(image, from, to.shift(Offset(math.cos(r), math.sin(r)) * (pad - 4)), white);
    }
  }
  canvas.drawImageRect(image, from, to, Paint()..filterQuality = FilterQuality.high);
  final picture = recorder.endRecording();
  final out = await picture.toImage((w + pad * 2).round(), (h + pad * 2).round());
  final png = await out.toByteData(format: ui.ImageByteFormat.png);
  picture.dispose();
  out.dispose();
  image.dispose();
  codec.dispose();
  return png!.buffer.asUint8List();
}

/// Compresses the finished sticker (the core; a fake in tests).
final stickerEncoderProvider = Provider<Future<Uint8List> Function(Uint8List)>((ref) => _toWebp);

/// A PNG with a photo does not fit the server limit: WebP is needed.
Future<Uint8List> _toWebp(Uint8List data) async {
  if (_isGif(data)) return data;
  final codec = await ui.instantiateImageCodec(data);
  final image = (await codec.getNextFrame()).image;
  final rgba = await image.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
  final webp = await stickerPicture(width: image.width, height: image.height, rgba: rgba!.buffer.asUint8List());
  image.dispose();
  codec.dispose();
  return webp ?? data;
}

/// Which own pack to put it in: an existing one or a new one with this name.
class _PackChoice {
  _PackChoice(WidgetRef ref, StickerPackRef? start)
    : own = ref.read(stickerPacksProvider).where((p) => p.own).toList(),
      name = TextEditingController() {
    pack = start != null && own.contains(start) ? start : own.firstOrNull;
  }

  final List<StickerPackRef> own;
  final TextEditingController name;
  StickerPackRef? pack;

  bool get ready => pack != null || name.text.trim().isNotEmpty;
}

class _PackField extends StatefulWidget {
  const _PackField({required this.choice, required this.emoji});

  final _PackChoice choice;
  final TextEditingController emoji;

  @override
  State<_PackField> createState() => _PackFieldState();
}

class _PackFieldState extends State<_PackField> {
  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final c = widget.choice;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText.caption(l.stickerToPack),
        const AppGap.xs(),
        AppSelect<StickerPackRef?>(
          value: c.pack,
          options: [for (final p in c.own) (p, p.name), (null, l.stickerNewPack)],
          onChanged: (p) => setState(() => c.pack = p),
        ),
        if (c.pack == null) ...[const AppGap.m(), AppTextField(controller: c.name, label: l.stickerPackName)],
        const AppGap.m(),
        AppTextField(controller: widget.emoji, label: l.stickerEmoji, hint: '😂'),
      ],
    );
  }
}

/// A new sticker from a picture ([image] is an already chosen one, for example
/// from a chat).
Future<void> showStickerMaker(BuildContext context, WidgetRef ref, {Uint8List? image, StickerPackRef? pack}) async {
  final client = ref.read(clientProvider);
  if (client == null) return;
  final l = L10n.of(context);
  final choice = _PackChoice(ref, pack);
  final emoji = TextEditingController();
  final busy = ValueNotifier(false);
  var source = image;
  var outline = false;
  Future<Uint8List>? result = source == null ? null : renderSticker(source, outline: outline);

  await showAppDialog<void>(
    context,
    owned: [choice.name, emoji, busy],
    title: l.stickerMakeTitle,
    width: 420,
    content: (ctx) => StatefulBuilder(
      builder: (ctx, setState) {
        void redraw() => setState(() => result = renderSticker(source!, outline: outline));
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 200,
                height: 200,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: ctx.tokens.colors.surfaceRaised,
                  borderRadius: BorderRadius.circular(ctx.tokens.radii.l),
                ),
                child: result == null
                    ? Center(child: AppText.muted(l.stickerPickFirst, align: TextAlign.center))
                    : FutureBuilder<Uint8List>(
                        future: result,
                        builder: (_, s) => switch (s) {
                          AsyncSnapshot(hasError: true) => Center(
                            child: AppText.muted(l.stickerBadImage, align: TextAlign.center),
                          ),
                          AsyncSnapshot(:final data?) => Image.memory(data, fit: BoxFit.contain, gaplessPlayback: true),
                          _ => const Center(child: AppSpinner()),
                        },
                      ),
              ),
            ),
            const AppGap.m(),
            Align(
              child: AppButton(
                label: l.stickerPickImage,
                icon: AppIcons.image,
                onPressed: () async {
                  final picked = await FilePicker.pickFiles(
                    type: FileType.custom,
                    allowedExtensions: const ['png', 'webp', 'jpg', 'jpeg', 'gif', 'bmp'],
                  );
                  final path = picked.firstOrNull?.path;
                  if (path == null) return;
                  source = await File(path).readAsBytes();
                  if (ctx.mounted) redraw();
                },
              ),
            ),
            const AppGap.s(),
            AppCheckbox(
              value: outline,
              label: l.stickerOutline,
              description: l.stickerOutlineHint,
              onChanged: source == null
                  ? null
                  : (v) {
                      outline = v;
                      redraw();
                    },
            ),
            const AppGap.m(),
            _PackField(choice: choice, emoji: emoji),
          ],
        );
      },
    ),
    actions: (ctx) => [
      AppButton(label: l.commonCancel, variant: AppButtonVariant.ghost, onPressed: () => Navigator.of(ctx).pop()),
      _SaveButton(
        busy: busy,
        onSave: () async {
          if (result == null) return showAppToast(ctx, l.stickerPickFirst, tone: AppStatusTone.warning);
          if (!choice.ready) return showAppToast(ctx, l.stickerNamePack, tone: AppStatusTone.warning);
          final data = await ref.read(stickerEncoderProvider)(await result!);
          await client.addStickerImage(
            pack: choice.pack,
            name: choice.name.text.trim(),
            data: data,
            emoji: emoji.text.trim().isEmpty ? null : emoji.text.trim(),
          );
          if (ctx.mounted) Navigator.of(ctx).pop();
        },
      ),
    ],
  );
}

/// Copy one of someone's stickers to an own pack.
Future<void> showStickerCopy(BuildContext context, WidgetRef ref, Attachment sticker, String? emoji) async {
  final client = ref.read(clientProvider);
  if (client == null) return;
  final l = L10n.of(context);
  final choice = _PackChoice(ref, null);
  final face = TextEditingController(text: emoji);
  final busy = ValueNotifier(false);
  await showAppDialog<void>(
    context,
    owned: [choice.name, face, busy],
    title: l.stickerCopy,
    width: 420,
    content: (_) => _PackField(choice: choice, emoji: face),
    actions: (ctx) => [
      AppButton(label: l.commonCancel, variant: AppButtonVariant.ghost, onPressed: () => Navigator.of(ctx).pop()),
      _SaveButton(
        busy: busy,
        onSave: () async {
          if (!choice.ready) return showAppToast(ctx, l.stickerNamePack, tone: AppStatusTone.warning);
          await client.copySticker(
            sticker: sticker,
            pack: choice.pack,
            name: choice.name.text.trim(),
            emoji: face.text.trim().isEmpty ? null : face.text.trim(),
          );
          if (ctx.mounted) Navigator.of(ctx).pop();
        },
      ),
    ],
  );
}

/// Import a Telegram sticker pack by a link `t.me/addstickers/…`.
Future<void> showTelegramImport(BuildContext context, WidgetRef ref) async {
  final client = ref.read(clientProvider);
  if (client == null) return;
  final l = L10n.of(context);
  final link = TextEditingController();
  final busy = ValueNotifier(false);
  await showAppDialog<void>(
    context,
    owned: [link, busy],
    title: l.stickerTelegramTitle,
    content: (_) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText.muted(l.stickerTelegramHint),
        const AppGap.m(),
        AppTextField(controller: link, label: l.stickerTelegramLink, hint: 't.me/addstickers/…', autofocus: true),
      ],
    ),
    actions: (ctx) => [
      AppButton(label: l.commonCancel, variant: AppButtonVariant.ghost, onPressed: () => Navigator.of(ctx).pop()),
      _SaveButton(
        busy: busy,
        label: l.stickerTelegramImport,
        onSave: () async {
          if (link.text.trim().isEmpty) return;
          final pack = await client.importTelegramPack(link: link.text.trim());
          if (!ctx.mounted) return;
          Navigator.of(ctx).pop();
          if (context.mounted) showAppToast(context, l.stickerAdded(pack.name), tone: AppStatusTone.success);
        },
      ),
    ],
  );
}

/// A window button: busy while saving, an error is shown as a toast.
class _SaveButton extends StatelessWidget {
  const _SaveButton({required this.busy, required this.onSave, this.label});

  final ValueNotifier<bool> busy;
  final Future<void> Function() onSave;
  final String? label;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: busy,
    builder: (_, working, _) => AppButton(
      label: label ?? L10n.of(context).stickerSave,
      variant: AppButtonVariant.primary,
      busy: working,
      onPressed: () async {
        busy.value = true;
        try {
          await onSave();
        } catch (e) {
          if (context.mounted) showError(context, e);
        }
        if (context.mounted) busy.value = false;
      },
    ),
  );
}
