import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../../core/format.dart';
import '../../../core/messaging/messaging.dart';
import '../../../core/messaging/p2p.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import 'attachment_view.dart';
import 'formatting.dart';
import 'send_options.dart';

const _imageExt = {'png', 'jpg', 'jpeg', 'gif', 'webp', 'bmp'};

const _videoExt = {'mp4', 'mov', 'webm', 'mkv', 'avi', 'm4v'};

bool _looksLikeVideo(String path) => _videoExt.contains(path.split('.').last.toLowerCase());

bool _looksLikeImage(String path) => _imageExt.contains(path.split('.').last.toLowerCase());

String _baseName(String path) => path.split(RegExp(r'[\\/]')).last;

/// What to send: the chosen files and the caption. `options`: under a spoiler,
/// disappearing. `direct`: which of them to send directly, without uploading to
/// the server.
typedef AttachChoice = ({List<String> paths, String caption, Set<String> direct, SendOptions options});

int _size(String path) {
  final f = File(path);
  return f.existsSync() ? f.lengthSync() : 0;
}

/// The window before sending files: previews, removing extras, a caption. The
/// server does not accept files larger than `fileMax`, they go only directly.
/// Disappearing ones only in a direct chat ([dm]). `null` if cancelled.
Future<AttachChoice?> showAttachDialog(
  BuildContext context,
  List<String> paths, {
  required int fileMax,
  String caption = '',
  bool dm = false,
}) {
  final l = L10n.of(context);
  final files = [...paths];
  final sizes = {for (final p in paths) p: _size(p)};
  bool tooBig(String p) => sizes[p]! > fileMax;
  var direct = sizes.values.any((s) => s > p2pSuggestedBytes);
  var spoiler = false;
  int? ttl;
  // A disappearing file stays on the server until it is viewed.
  bool goesDirect(String p) => tooBig(p) || (direct && ttl == null);
  AttachChoice choice(String caption) => (
    paths: files,
    caption: caption.trim(),
    direct: files.where(goesDirect).toSet(),
    options: SendOptions(silent: false, spoiler: spoiler, ttl: ttl),
  );
  final text = TextEditingController(text: caption);
  return showAppDialog<AttachChoice>(
    context,
    owned: [text],
    title: l.attachTitle,
    width: 480,
    content: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final p in files)
            Padding(
              key: ValueKey(p),
              padding: const EdgeInsets.only(bottom: 10),
              child: _FilePreview(
                path: p,
                // One picture is shown whole, several take less room each.
                height: files.length == 1 ? 340 : 220,
                size: goesDirect(p) ? l.p2pAttachRow(formatSize(sizes[p]!, l)) : formatSize(sizes[p]!, l),
                onRemove: () {
                  setState(() => files.remove(p));
                  if (files.isEmpty) Navigator.of(ctx).pop();
                },
              ),
            ),
          const AppGap.m(),
          if (files.any((p) => !goesDirect(p) && (_looksLikeImage(p) || _looksLikeVideo(p))))
            AppCheckbox(
              value: spoiler,
              onChanged: (v) => setState(() => spoiler = v),
              label: l.attachSpoiler,
              description: l.attachSpoilerHint,
            ),
          if (dm && !files.any(tooBig))
            Builder(
              builder: (box) => AppCheckbox(
                value: ttl != null,
                label: ttl == null ? l.attachDisappearing : l.msgDisappearsAfter(formatTtl(ttl!, l)),
                description: l.attachDisappearingHint,
                onChanged: (v) async {
                  if (!v) return setState(() => ttl = null);
                  final at = box.findRenderObject()! as RenderBox;
                  final picked = await pickTtl(box, at.localToGlobal(Offset(0, at.size.height)));
                  if (picked != null && ctx.mounted) setState(() => ttl = picked);
                },
              ),
            ),
          if (!files.every(tooBig) && ttl == null)
            AppCheckbox(value: direct, onChanged: (v) => setState(() => direct = v), label: l.p2pAttachDirect),
          if (files.any(goesDirect)) AppText.muted(l.p2pAttachHint),
          const AppGap.s(),
          CallbackShortcuts(
            bindings: formatShortcuts(text),
            child: AppTextField(
              controller: text,
              selectionBar: FormatBar(text),
              hint: l.attachCaption,
              autofocus: true,
              maxLines: 4,
              minLines: 1,
              submitOnEnter: true,
              onSubmitted: (_) => Navigator.of(ctx).pop(choice(text.text)),
            ),
          ),
        ],
      ),
    ),
    actions: (ctx) => [
      AppButton(label: l.authCancel, variant: AppButtonVariant.ghost, onPressed: () => Navigator.of(ctx).pop()),
      AppButton(
        label: l.attachSend,
        variant: AppButtonVariant.primary,
        onPressed: () => Navigator.of(ctx).pop(choice(text.text)),
      ),
    ],
  );
}

/// A chosen file: a picture or a video large, the rest as a row.
class _FilePreview extends StatelessWidget {
  const _FilePreview({required this.path, required this.height, required this.size, required this.onRemove});

  final String path;
  final double height;
  final String size;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final image = _looksLikeImage(path);
    final video = _looksLikeVideo(path);
    final icon = image
        ? AppIcons.image
        : video
        ? AppIcons.video
        : AppIcons.file;
    final row = AppListTile(
      leading: AppIcon(icon, size: 28),
      title: _baseName(path),
      subtitle: size,
      trailing: AppIconButton(icon: AppIcons.close, tooltip: L10n.of(context).attachRemove, onPressed: onRemove),
    );
    if (!image && !video) return row;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppMediaBox(
          height: height,
          child: image
              ? Image.file(
                  File(path),
                  fit: BoxFit.scaleDown,
                  // Not decoded in full: a photo from a phone takes 50 MB that way.
                  cacheHeight: (height * MediaQuery.devicePixelRatioOf(context)).ceil(),
                  errorBuilder: (_, _, _) => const Center(child: AppIcon(AppIcons.image, size: 48)),
                )
              : Center(
                  child: VideoView(
                    file: (_) async => File(path),
                    maxSize: Size(double.infinity, height),
                    fallback: const AppIcon(AppIcons.video, size: 48),
                  ),
                ),
        ),
        row,
      ],
    );
  }
}
