import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:path_provider/path_provider.dart';

import '../../../core/clipboard.dart';
import '../../../core/errors.dart';
import '../../../core/format.dart';
import '../../../core/messaging/messaging.dart';
import '../../../core/messaging/p2p.dart';
import '../../../core/messaging/prefs.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../../ui/theme/tokens.dart';
import '../state/chats_state.dart';
import 'attach_dialog.dart';
import 'formatting.dart';
import 'send_options.dart';
import 'sticker_view.dart';
import 'texts.dart';

enum _Panel { emoji, stickers }

/// Message field: text, files, reply and edit. Floats above the chat
/// background.
class Composer extends ConsumerStatefulWidget {
  const Composer({super.key, required this.room});

  final RoomItem room;

  @override
  ConsumerState<Composer> createState() => _ComposerState();
}

class _ComposerState extends ConsumerState<Composer> {
  final _text = TextEditingController();
  final _focus = FocusNode();
  Timer? _typingOff;

  /// Who was told that I am typing: on closing `ref` is no longer available.
  KokshaClient? _client;
  bool _typing = false;
  bool _uploading = false;

  /// The open panel: emoji, stickers or none.
  _Panel? _panel;

  void _toggle(_Panel p) => setState(() => _panel = _panel == p ? null : p);

  DraftNotifier get _draft => ref.read(draftProvider(_roomId).notifier);

  @override
  void initState() {
    super.initState();
    _text.text = ref.read(draftProvider(_roomId));
    _text.addListener(() {
      // An edit is not a draft: the unfinished message returns when it ends.
      if (ref.read(composerProvider(_roomId)).editing == null) _draft.set(_text.text);
    });
  }

  String get _roomId => widget.room.roomId;

  @override
  void dispose() {
    if (_typing) _client?.sendTyping(roomId: _roomId, active: false);
    _typingOff?.cancel();
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _setTyping(bool on) {
    if (_typing == on) return;
    _typing = on;
    _client = ref.read(clientProvider);
    _client?.sendTyping(roomId: _roomId, active: on);
  }

  void _onChanged(String v) {
    if (v.isEmpty) {
      _setTyping(false);
      return;
    }
    _setTyping(true);
    _typingOff?.cancel();
    _typingOff = Timer(const Duration(seconds: 4), () => _setTyping(false));
  }

  /// Finish an edit or reply; the unfinished message returns.
  void _finish() {
    final editing = ref.read(composerProvider(_roomId)).editing != null;
    ref.read(composerProvider(_roomId).notifier).clear();
    if (editing) _text.text = ref.read(draftProvider(_roomId));
  }

  Future<void> _send([SendChoice choice = const SendChoice(SendOptions(silent: false, spoiler: false))]) async {
    final c = ref.read(clientProvider);
    var text = _text.text.trim();
    if (c == null || text.isEmpty) return;
    if (choice.spoiler) text = '||${text.replaceAll('||', '')}||';
    final mode = ref.read(composerProvider(_roomId));
    _text.clear();
    _setTyping(false);
    _finish();
    try {
      if (mode.editing case final e?) {
        await c.editMessage(roomId: _roomId, eventId: e.id, text: text);
      } else if (choice.sendAt case final at?) {
        await c.scheduleMessage(
          roomId: _roomId,
          text: text,
          replyTo: mode.replyTo?.id,
          quote: mode.quote,
          attachments: const [],
          options: choice.options,
          sendAt: at,
        );
        if (mounted) showAppToast(context, L10n.of(context).scheduleDone(formatWhen(at, L10n.of(context))));
      } else {
        c.sendMessage(
          roomId: _roomId,
          text: text,
          replyTo: mode.replyTo?.id,
          quote: mode.quote,
          attachments: const [],
          options: choice.options,
        );
      }
    } catch (e) {
      if (mounted) showError(context, e);
    }
    _focus.requestFocus();
  }

  /// The person is going to type. The menu where "Reply" was chosen returns the focus to where it was
  /// while closing, so ours comes after that.
  void _takeFocus() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  /// Insert at the cursor (instead of the selection).
  void _insert(String e) {
    final v = _text.value;
    final sel = v.selection.isValid ? v.selection : TextSelection.collapsed(offset: v.text.length);
    final text = v.text.replaceRange(sel.start, sel.end, e);
    _text.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: sel.start + e.length),
    );
  }

  Future<void> _sendMenu(Offset at) async {
    if (_text.text.trim().isEmpty || ref.read(composerProvider(_roomId)).editing != null) return;
    final choice = await showSendMenu(context, at, dm: widget.room.kind == RoomKind.dm);
    if (choice != null) await _send(choice);
  }

  Future<void> _attach() async {
    final picked = await FilePicker.pickFiles();
    final paths = picked.map((f) => f.path).whereType<String>().toList();
    await _attachFiles(paths);
  }

  /// Paste: copied files, text, a picture, whatever is there.
  Future<void> _paste() async {
    final clipboard = ref.read(clipboardProvider);
    final editing = ref.read(composerProvider(_roomId)).editing != null;
    if (!editing) {
      final files = await clipboard.files();
      if (files.isNotEmpty) return _attachFiles(files);
    }
    final text = (await Clipboard.getData(Clipboard.kTextPlain))?.text ?? '';
    if (!mounted) return;
    if (text.isNotEmpty) return _insert(text);
    if (editing) return;
    final image = await clipboard.image();
    if (image == null) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    final file = File('${(await getTemporaryDirectory()).path}${Platform.pathSeparator}image_$now.png');
    await file.writeAsBytes(image);
    await _attachFiles([file.path]);
  }

  KeyEventResult _onKey(KeyEvent e) {
    if (e is! KeyDownEvent) return KeyEventResult.ignored;
    final mode = ref.read(composerProvider(_roomId));
    if (e.logicalKey == LogicalKeyboardKey.escape && (mode.editing != null || mode.replyTo != null)) {
      _finish();
      return KeyEventResult.handled;
    }
    // Arrow up in an empty field edits the last own message.
    if (e.logicalKey == LogicalKeyboardKey.arrowUp && _text.text.isEmpty && mode.editing == null) {
      final items = ref.read(timelineProvider(_roomId)).value?.items ?? const <TimelineItem>[];
      final last = items.where(canEdit).lastOrNull;
      if (last == null) return KeyEventResult.ignored;
      ref.read(composerProvider(_roomId).notifier).edit(last);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  Future<void> _attachFiles(List<String> picked) async {
    final c = ref.read(clientProvider);
    // Folders cannot be sent.
    final paths = picked.where(FileSystemEntity.isFileSync).toList();
    if (c == null || paths.isEmpty || !mounted) return;
    // The server did not answer: the upload itself will tell about the size.
    final limit = await c.fileMax().then((v) => v.toInt(), onError: (_) => 0);
    if (!mounted) return;
    final choice = await showAttachDialog(
      context,
      paths,
      caption: _text.text.trim(),
      fileMax: limit > 0 ? limit : defaultFileMax,
      dm: widget.room.kind == RoomKind.dm,
    );
    if (choice == null || choice.paths.isEmpty) return;
    setState(() => _uploading = true);
    try {
      final upload = choice.paths.where((p) => !choice.direct.contains(p)).toList();
      // Directly: one message per file; there is one caption, at the first
      // message.
      var caption = upload.isEmpty ? choice.caption : '';
      if (upload.isNotEmpty) await _upload(c, upload, choice.caption, choice.options);
      for (final p in choice.paths.where(choice.direct.contains)) {
        await c.sendP2PFile(roomId: _roomId, path: p, caption: caption);
        caption = '';
      }
      _text.clear();
      ref.read(composerProvider(_roomId).notifier).clear();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  /// Uploads files to the server and sends them as one message.
  Future<void> _upload(KokshaClient c, List<String> paths, String caption, SendOptions options) async {
    final attachments = [for (final p in paths) await c.uploadFile(path: p)];
    final mode = ref.read(composerProvider(_roomId));
    c.sendMessage(
      roomId: _roomId,
      text: caption,
      replyTo: mode.replyTo?.id,
      quote: mode.quote,
      attachments: attachments,
      options: options,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final t = context.tokens;
    final mode = ref.watch(composerProvider(_roomId));
    ref.listen(composerProvider(_roomId), (prev, next) {
      if (next.editing != null && next.editing != prev?.editing) {
        _text.text = next.editing!.text;
        _takeFocus();
      } else if (next.replyTo != null) {
        _takeFocus();
      }
    });
    ref.listen(droppedFilesProvider(_roomId), (_, files) {
      if (files.isEmpty) return;
      ref.read(droppedFilesProvider(_roomId).notifier).taken();
      if (ref.read(composerProvider(_roomId)).editing == null) _attachFiles(files);
    });
    final bar = mode.editing ?? mode.replyTo;

    final room = widget.room;
    final hint = switch (room.kind) {
      RoomKind.dm => l.composerHintTo(roomTitle(room, l)),
      RoomKind.channel => l.composerHintChannel(room.title),
      _ => l.composerHint,
    };

    return ComposerBox(
      child: AppPopup(
        open: _panel != null && mode.editing == null,
        onClose: () => setState(() => _panel = null),
        popup: (_) => ComposerPanel(
          key: ValueKey(_panel),
          roomId: _roomId,
          stickers: _panel == _Panel.stickers,
          onEmoji: _insert,
          onSticker: () => setState(() => _panel = null),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ScheduledStrip(roomId: _roomId),
            if (bar != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 8, 8, 0),
                child: Row(
                  children: [
                    AppIcon(mode.editing != null ? AppIcons.edit : AppIcons.reply, tone: AppIconTone.accent),
                    SizedBox(width: t.space.m),
                    Expanded(
                      child: AppText.caption(
                        mode.editing != null
                            ? l.composerEditing
                            : l.composerReplyTo(
                                bar.senderName,
                                mode.quote != null ? l.quoted(mode.quote!) : messagePlain(bar),
                              ),
                        maxLines: 1,
                      ),
                    ),
                    AppIconButton(icon: AppIcons.close, tooltip: l.authCancel, onPressed: _finish),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                spacing: 4,
                children: [
                  _uploading
                      ? const SizedBox(width: 40, height: 40, child: Center(child: AppSpinner()))
                      : AppIconButton(
                          size: 40,
                          icon: AppIcons.attach,
                          tooltip: l.composerAttach,
                          onPressed: mode.editing == null ? _attach : null,
                        ),
                  Expanded(
                    child: CallbackShortcuts(
                      bindings: formatShortcuts(_text),
                      child: AppTextField(
                        bare: true,
                        controller: _text,
                        focusNode: _focus,
                        hint: hint,
                        maxLines: 10,
                        minLines: 1,
                        submitOnEnter: true,
                        onKey: _onKey,
                        onPaste: _paste,
                        selectionBar: FormatBar(_text),
                        autofocus: true,
                        onChanged: _onChanged,
                        onSubmitted: (_) => _send(),
                      ),
                    ),
                  ),
                  AppIconButton(
                    size: 40,
                    icon: AppIcons.sticker,
                    tooltip: l.composerStickers,
                    active: _panel == _Panel.stickers,
                    onPressed: () => _toggle(_Panel.stickers),
                  ),
                  AppIconButton(
                    size: 40,
                    icon: AppIcons.emoji,
                    tooltip: l.composerEmoji,
                    active: _panel == _Panel.emoji,
                    onPressed: () => _toggle(_Panel.emoji),
                  ),
                  AppIconButton(
                    size: 40,
                    accent: true,
                    icon: AppIcons.send,
                    tooltip: l.composerSend,
                    onPressed: _send,
                    onMenu: _sendMenu,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A floating panel at the bottom of the chat.
class ComposerBox extends StatelessWidget {
  const ComposerBox({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: EdgeInsets.fromLTRB(t.space.l, 0, t.space.l, t.space.l),
      child: AppThemeSpot(
        AppThemePart.composer,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: t.colors.composer,
            borderRadius: BorderRadius.circular(t.radii.l + 2),
            boxShadow: [
              BoxShadow(color: t.colors.border.withValues(alpha: 0.6), offset: const Offset(0, 1), blurRadius: 3),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}
