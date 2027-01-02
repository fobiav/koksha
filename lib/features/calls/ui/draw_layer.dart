import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/calls/calls.dart';
import '../../../core/clipboard.dart';
import '../../../core/errors.dart';
import '../../../core/messaging/messaging.dart';
import '../../../core/storage/downloads.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../chats/ui/saved_toast.dart';

/// The canvas of board [board], common or over a stream. Drawing is possible
/// where it is turned on ([DrawingState.drawingOn]) and [interactive] allows
/// it.
class CallDrawLayer extends ConsumerWidget {
  const CallDrawLayer({super.key, required this.board, this.interactive = true});

  final String board;
  final bool interactive;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final drawing = ref.watch(drawingProvider);
    final ctl = ref.read(drawingProvider.notifier);
    final call = ref.watch(activeCallProvider);
    final surface = AppDrawSurface(
      board: ctl.board(board),
      background: board == sharedBoard,
      brush: drawing.brush,
      placing: drawing.placing?.image,
      nameOf: call?.nameOf,
      actions: !interactive || drawing.drawingOn != board
          ? null
          : BoardActions(
              ctl,
              board,
              onPaste: () => unawaited(_paste(context, ref)),
              onUndo: (r) => _undone(context, r),
              onImageError: () => showAppToast(context, L10n.of(context).drawImageFailed, tone: AppStatusTone.danger),
            ),
    );
    // The board has the same proportions for everyone and grows with the
    // drawing.
    return board == sharedBoard
        ? Center(
            child: AspectRatio(aspectRatio: boardAspect, child: surface),
          )
        : surface;
  }
}

/// A place that shows a board tells the hotkeys what to draw on.
mixin DrawTargetOwner<W extends ConsumerStatefulWidget> on ConsumerState<W> {
  late final _targets = ref.read(drawTargetsProvider.notifier);

  /// From `build`; `null`: nothing to draw on here.
  void offerDrawTarget(String? board) => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted) _targets.offer(this, board);
  });

  @override
  void dispose() {
    final targets = _targets;
    Future.microtask(() => targets.remove(this));
    super.dispose();
  }
}

void _undone(BuildContext context, UndoResult r) {
  final l = L10n.of(context);
  switch (r) {
    case UndoResult.done:
      return;
    case UndoResult.nothing:
      showAppToast(context, l.drawNothingToUndo);
    case UndoResult.clearUndone:
      showAppToast(context, l.drawCleared);
  }
}

/// Turn drawing on or off; if it is not allowed, say so.
void toggleDrawingOn(BuildContext context, WidgetRef ref, String board) {
  if (!ref.read(drawingProvider.notifier).toggleDrawing(board)) {
    showAppToast(context, L10n.of(context).drawForbidden, tone: AppStatusTone.warning);
  }
}

Future<void> _useImage(BuildContext context, WidgetRef ref, Uint8List bytes) async {
  final ok = await ref.read(drawingProvider.notifier).pickImage(bytes);
  if (!context.mounted) return;
  final l = L10n.of(context);
  showAppToast(context, ok ? l.drawImageHint : l.drawImageFailed, tone: ok ? AppStatusTone.info : AppStatusTone.danger);
}

Future<void> _pickImage(BuildContext context, WidgetRef ref) async {
  final file = (await FilePicker.pickFiles(type: FileType.image)).firstOrNull;
  if (file == null) return;
  final bytes = await file.readAsBytes();
  if (context.mounted) await _useImage(context, ref, bytes);
}

Future<void> _paste(BuildContext context, WidgetRef ref) async {
  final bytes = await ref.read(clipboardProvider).image();
  if (!context.mounted) return;
  if (bytes == null) return showAppToast(context, L10n.of(context).drawImageNoClipboard);
  await _useImage(context, ref, bytes);
}

/// A picture for the own screen: the system window to choose it needs the
/// ordinary mouse.
Future<void> _imageToScreen(BuildContext context, WidgetRef ref, {bool paste = false}) async {
  final pen = ref.read(screenPenProvider.notifier);
  Uint8List? bytes;
  if (paste) {
    bytes = await ref.read(clipboardProvider).image();
  } else {
    ref.read(screenMouseProvider.notifier).set(true);
    bytes = await (await FilePicker.pickFiles(type: FileType.image)).firstOrNull?.readAsBytes();
    if (bytes == null) return;
  }
  if (!context.mounted) return;
  final l = L10n.of(context);
  if (bytes == null) return showAppToast(context, l.drawImageNoClipboard);
  final ok = await ref.read(drawingProvider.notifier).pickImage(bytes);
  if (ok) return pen.placeImage();
  if (context.mounted) showAppToast(context, l.drawImageFailed, tone: AppStatusTone.danger);
}

/// The drawing panel of board [board].
class CallDrawToolbar extends ConsumerWidget {
  const CallDrawToolbar({super.key, required this.board, this.onScreen = false, this.top = false});

  final String board;

  /// In the panel above the screen: without anything that opens app windows.
  final bool onScreen;

  /// See [AppDrawToolbar.top].
  final bool top;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final drawing = ref.watch(drawingProvider);
    final ctl = ref.read(drawingProvider.notifier);
    final shared = board == sharedBoard;
    final content = ctl.board(board);
    final selected = onScreen ? ref.watch(screenSelectionProvider) : null;
    final pen = ref.read(screenPenProvider.notifier);
    if (onScreen) {
      if (ref.watch(screenTextProvider) case final typing?) {
        return AppDrawTextEntry(
          key: ValueKey(typing.id),
          stroke: typing,
          onChange: pen.typed,
          onDone: pen.endText,
          onCancel: () => pen.endText(keep: false),
        );
      }
    }
    return ListenableBuilder(
      // The background button shows the current board colour, the properties
      // what the others have done with the selected drawing.
      listenable: shared || selected != null ? content : const AlwaysStoppedAnimation(0),
      builder: (context, _) => AppDrawToolbar(
        brush: drawing.brush,
        onBrush: ctl.setBrush,
        onScreen: onScreen,
        top: top,
        mouse: onScreen && ref.watch(screenMouseProvider),
        onMouse: ref.read(screenMouseProvider.notifier).set,
        selected: switch (selected == null ? null : content.find(selected)) {
          null => null,
          final s => AppDrawObjectControls(
            stroke: s,
            onChange: (from, to) => ctl.change(board, from, to),
            onEdit: s.tool == DrawTool.text && !s.locked ? () => pen.edit(s) : null,
            onDelete: s.locked ? null : () => pen.remove(s),
            onScreen: true,
          ),
        },
        onUndo: () => _undone(context, ctl.undo(board)),
        background: shared ? content.background : null,
        onBackground: shared ? ctl.setBackground : null,
        onClear: () => ctl.clear(board),
        onDone: onScreen ? null : () => ctl.toggleDrawing(board),
        more: [
          AppMenuItem(
            () => unawaited(onScreen ? _imageToScreen(context, ref) : _pickImage(context, ref)),
            l.drawImage,
            icon: AppIcons.image,
          ),
          AppMenuItem(
            () => unawaited(onScreen ? _imageToScreen(context, ref, paste: true) : _paste(context, ref)),
            l.drawImagePaste,
            icon: AppIcons.paste,
          ),
          if (!onScreen) ...[
            AppMenuItem(
              () => unawaited(_save(context, ref, board, only: false, toChat: true)),
              l.drawSave,
              icon: AppIcons.download,
              more: _saveItems(context, ref, board),
            ),
            if (screenBoardOwner(board) == ctl.me)
              AppMenuItem(() => unawaited(showDrawPermDialog(context)), l.drawPerm, icon: AppIcons.group),
          ],
        ],
      ),
    );
  }
}

/// The drawing as a picture: the board on its background, a stream over its
/// frame; [only]: the drawing itself on a transparent background.
Future<Uint8List?> _picture(WidgetRef ref, String board, {required bool only}) async {
  final content = ref.read(drawingProvider.notifier).board(board);
  final owner = screenBoardOwner(board);
  ui.Image? under;
  if (owner != null) {
    final frame = await ref.read(activeCallProvider.notifier).engine?.captureScreen(owner);
    if (frame != null) {
      final codec = await ui.instantiateImageCodec(frame);
      under = (await codec.getNextFrame()).image;
      codec.dispose();
    }
  }
  final size = under == null
      ? const Size(1080 * boardAspect, 1080)
      : Size(under.width.toDouble(), under.height.toDouble());
  final image = await renderBoard(content, size, background: owner == null && !only, under: only ? null : under);
  under?.dispose();
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return png?.buffer.asUint8List();
}

/// What to save and where to.
List<AppMenuItem<VoidCallback>> _saveItems(BuildContext context, WidgetRef ref, String board) {
  final l = L10n.of(context);
  final whole = screenBoardOwner(board) == null ? l.drawSaveBoard : l.drawSaveSnapshot;
  AppMenuItem<VoidCallback> item(String what, {required bool only, required bool toChat}) => AppMenuItem(
    () => unawaited(_save(context, ref, board, only: only, toChat: toChat)),
    toChat ? l.drawSaveToChat(what) : l.drawSaveToFile(what),
    icon: toChat ? AppIcons.chat : AppIcons.download,
  );
  return [
    item(whole, only: false, toChat: true),
    item(whole, only: false, toChat: false),
    const AppMenuItem.divider(),
    item(l.drawSaveOnly, only: true, toChat: true),
    item(l.drawSaveOnly, only: true, toChat: false),
  ];
}

Future<void> _save(
  BuildContext context,
  WidgetRef ref,
  String board, {
  required bool only,
  required bool toChat,
}) async {
  final l = L10n.of(context);
  try {
    final png = await _picture(ref, board, only: only);
    if (png == null) return;
    final now = DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    final name =
        '${l.callBoard} ${now.year}-${two(now.month)}-${two(now.day)} '
        '${two(now.hour)}-${two(now.minute)}-${two(now.second)}.png';
    if (!toChat) {
      final file = await freeDownload(name);
      await file.writeAsBytes(png);
      if (context.mounted) showSavedToast(context, file.path, text: l.drawSaved(file.path));
      return;
    }
    final client = ref.read(clientProvider);
    final room = ref.read(activeCallProvider)?.roomId;
    if (client == null || room == null) return;
    final attachment = await client.uploadBlob(name: name, data: png);
    client.sendMessage(
      roomId: room,
      text: '',
      attachments: [attachment],
      options: const SendOptions(silent: false, spoiler: false),
    );
    if (context.mounted) showAppToast(context, l.drawSentToChat, tone: AppStatusTone.success);
  } catch (e) {
    if (context.mounted) showError(context, e);
  }
}

/// Who may draw on my stream: everyone, nobody or chosen participants.
Future<void> showDrawPermDialog(BuildContext context) {
  final l = L10n.of(context);
  return showAppDialog<void>(
    context,
    title: l.drawPerm,
    content: (_) => const _DrawPermForm(),
    actions: (ctx) => [AppButton(label: l.close, onPressed: () => Navigator.of(ctx).pop())],
  );
}

class _DrawPermForm extends ConsumerWidget {
  const _DrawPermForm();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final perm = ref.watch(drawingProvider.select((d) => d.myPerm));
    final ctl = ref.read(drawingProvider.notifier);
    final call = ref.watch(activeCallProvider);
    final people = <String, String>{
      for (final p in call?.participants ?? const <EngineParticipant>[])
        if (!p.local) p.user: call!.nameOf(p.identity),
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSegmented<DrawPermMode>(
          expand: true,
          segments: [
            AppSegment(DrawPermMode.all, l.drawPermAll),
            AppSegment(DrawPermMode.none, l.drawPermNone),
            AppSegment(DrawPermMode.some, l.drawPermSome),
          ],
          value: perm.mode,
          onChanged: (m) => ctl.setPerm(DrawPerm(mode: m, allowed: perm.allowed)),
        ),
        if (perm.mode == DrawPermMode.some)
          for (final MapEntry(key: user, value: name) in people.entries)
            AppCheckbox(
              label: name,
              value: perm.allowed.contains(user),
              onChanged: (on) => ctl.setPerm(
                DrawPerm(mode: perm.mode, allowed: on ? {...perm.allowed, user} : ({...perm.allowed}..remove(user))),
              ),
            ),
      ],
    );
  }
}
