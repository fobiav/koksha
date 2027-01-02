import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'package:path_provider/path_provider.dart';

import '../../../core/calls/calls.dart' show mediaDevicesProvider;
import '../../../core/clipboard.dart';
import '../../../core/errors.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/format.dart';
import '../../../core/log.dart';
import '../../../core/media/sound_focus.dart';
import '../../../core/messaging/messaging.dart';
import '../../../core/messaging/p2p.dart';
import '../../../core/messaging/prefs.dart';
import '../../../core/settings/settings_registry.dart';
import '../../../core/settings/settings_store.dart';
import '../../../core/video_recorder.dart';
import '../../../core/voice_recorder.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../../ui/theme/tokens.dart';
import '../../extensions/ui/chat_parts.dart';
import '../state/chats_state.dart';
import '../state/video_notes.dart';
import 'attach_dialog.dart';
import 'formatting.dart';
import 'send_options.dart';
import 'sticker_view.dart';
import 'texts.dart';

enum _Panel { emoji, stickers }

enum _From { camera, media, file }

/// A voice message is being recorded: while the button is held or by itself (on
/// a computer always so).
enum _Voice { held, locked }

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

  /// On a phone the panel stands in the place of the keyboard: one of them is
  /// open.
  bool get _phone => context.tokens.touch;

  void _toggle(_Panel p) {
    final open = _panel == p ? null : p;
    setState(() => _panel = open);
    if (!_phone) return;
    open == null ? _focus.requestFocus() : _focus.unfocus();
  }

  void _onFocus() {
    if (_focus.hasFocus && _panel != null && _phone) setState(() => _panel = null);
  }

  DraftNotifier get _draft => ref.read(draftProvider(_roomId).notifier);

  @override
  void initState() {
    super.initState();
    _text.text = ref.read(draftProvider(_roomId));
    _focus.addListener(_onFocus);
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
    if (_voice != null) _recorder?.cancel().ignore();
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
    ref.read(untouchedRoomProvider.notifier).touch();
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
    if (ref.read(composerProvider(_roomId)).editing == null &&
        ref.read(extensionsProvider.notifier).command(_roomId, text)) {
      _text.clear();
      return _setTyping(false);
    }
    if (choice.spoiler) text = '||${text.replaceAll('||', '')}||';
    final mode = ref.read(composerProvider(_roomId));
    // An emoji alone flies out by itself, see `ChatFeel`.
    if (!isEmojiOnly(text)) AppFeel.maybeOf(context)?.sent(text.characters.length);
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
    // Sent from the panel on a phone: the keyboard stays closed.
    if (mounted && !(_phone && _panel != null)) _focus.requestFocus();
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

  Future<void> _sendMenu(Rect button) async {
    if (_text.text.trim().isEmpty || ref.read(composerProvider(_roomId)).editing != null) return;
    final choice = await showSendMenu(context, button, dm: widget.room.kind == RoomKind.dm);
    if (choice != null) await _send(choice);
  }

  /// [button]: on a phone the gallery and files are opened apart.
  Future<void> _attach([Rect? button]) async {
    final l = L10n.of(context);
    final from = button == null
        ? _From.file
        : await showAppMenuAbove<_From>(context, button, [
            AppMenuItem(_From.camera, l.attachCamera, icon: AppIcons.photo),
            AppMenuItem(_From.media, l.attachMedia, icon: AppIcons.image),
            AppMenuItem(_From.file, l.attachFile, icon: AppIcons.file),
          ]);
    if (from == null) return;
    if (from == _From.camera) {
      try {
        final photo = await ImagePicker().pickImage(source: ImageSource.camera);
        if (photo != null) await _attachFiles([photo.path]);
      } on PlatformException catch (e) {
        if (mounted) showError(context, e);
      }
      return;
    }
    final picked = await FilePicker.pickFiles(type: from == _From.media ? FileType.media : FileType.any);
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

  final _hints = GlobalKey<CommandHintsState>();

  KeyEventResult _onKey(KeyEvent e) {
    if (_hints.currentState?.onKey(e) ?? false) return KeyEventResult.handled;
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

  _Voice? _voice;
  VoiceRecorder? _recorder;
  Stream<double>? _voiceLevels;

  Future<void> _startVoice(_Voice how) async {
    final recorder = ref.read(voiceRecorderProvider);
    _recorder = recorder;
    // It would be heard in the recording.
    ref.read(soundFocusProvider).hush();
    setState(() {
      _voice = how;
      _voiceLevels = null;
    });
    try {
      final allowed = await recorder.start(microphone: await _microphoneName());
      if (allowed && mounted) setState(() => _voiceLevels = recorder.levels());
      // Released while the system was asking for the microphone.
      if (allowed && _voice == null) return await recorder.cancel();
      if (allowed || !mounted) return;
      final l = L10n.of(context);
      showAppToast(context, _phone ? l.voiceDenied : l.voiceNoMicrophone);
    } catch (e) {
      appLog.add('Voice message', '$e');
      if (mounted) showAppToast(context, L10n.of(context).voiceNoMicrophone, tone: AppStatusTone.danger);
    }
    if (mounted) setState(() => _voice = null);
  }

  /// The microphone chosen for calls.
  Future<String?> _microphoneName() async {
    final id = ref.read(settingsProvider.notifier).valueOf(microphoneSetting);
    if (_phone || id.isEmpty) return null;
    final all = await ref.read(mediaDevicesProvider.future);
    return all.where((d) => d.id == id).firstOrNull?.name;
  }

  /// A recording on a computer: the keys work as with a text.
  KeyEventResult _onVoiceKey(FocusNode _, KeyEvent e) {
    if (e is! KeyDownEvent) return KeyEventResult.ignored;
    switch (e.logicalKey) {
      case LogicalKeyboardKey.escape:
        _cancelVoice();
      case LogicalKeyboardKey.enter || LogicalKeyboardKey.numpadEnter:
        _sendVoice();
      default:
        return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  Future<void> _cancelVoice() async {
    _endVoice();
    await _recorder?.cancel();
  }

  void _endVoice() {
    setState(() => _voice = null);
    if (!_phone) _takeFocus();
  }

  Future<void> _sendVoice() async {
    _endVoice();
    await _sendRecorded(() async => _recorder?.stop());
  }

  /// A voice or a video message goes at once, without a window.
  Future<void> _sendRecorded(Future<String?> Function() file) async {
    final c = ref.read(clientProvider);
    try {
      final path = await file();
      if (path == null || c == null || !mounted) return;
      setState(() => _uploading = true);
      await _upload(c, [path], '', const SendOptions(silent: false, spoiler: false));
      if (!mounted) return;
      ref.read(composerProvider(_roomId).notifier).clear();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Widget _phoneVoice(L10n l) => AppVoiceButton(
    tooltip: l.voiceMessage,
    recording: _voice != null,
    onTap: () => showAppToast(context, l.voiceHold),
    onStart: () => _startVoice(_Voice.held),
    onSend: _sendVoice,
    onCancel: _cancelVoice,
    onLock: () => setState(() => _voice = _Voice.locked),
  );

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
    ref.listen(videoNoteDraftProvider(_roomId), (_, draft) {
      final path = draft.ready;
      if (path == null) return;
      ref.read(videoNoteDraftProvider(_roomId).notifier).close();
      _sendRecorded(() async => path);
    });
    // What an extension has written; never over the text of the person.
    ref.listen(extensionsProvider.select((s) => s.draft), (_, draft) {
      if (draft?.roomId != _roomId || _text.text.isNotEmpty) return;
      _text.value = TextEditingValue(
        text: draft!.text,
        selection: TextSelection.collapsed(offset: draft.text.length),
      );
    });
    final bar = mode.editing ?? mode.replyTo;

    final room = widget.room;
    final hint = switch (room.kind) {
      RoomKind.dm => l.composerHintTo(roomTitle(room, l)),
      RoomKind.channel => l.composerHintChannel(room.title),
      _ => l.composerHint,
    };

    final phone = t.touch;
    final open = _panel != null && (phone || mode.editing == null);
    void close() => setState(() => _panel = null);
    Widget panel(BuildContext _) => ComposerPanel(
      key: ValueKey(_panel),
      roomId: _roomId,
      stickers: _panel == _Panel.stickers,
      onEmoji: _insert,
      onSticker: close,
    );
    final attach = _uploading
        ? const SizedBox(width: 40, height: 40, child: Center(child: AppSpinner()))
        : Builder(
            builder: (context) => AppIconButton(
              size: AppIconSize.tool,
              icon: AppIcons.attach,
              tooltip: l.composerAttach,
              onPressed: mode.editing != null
                  ? null
                  : !phone
                  ? _attach
                  : () {
                      final box = context.findRenderObject()! as RenderBox;
                      _attach(box.localToGlobal(Offset.zero) & box.size);
                    },
            ),
          );
    final emoji = AppIconButton(
      size: AppIconSize.tool,
      icon: phone && open ? AppIcons.keyboard : AppIcons.emoji,
      tooltip: l.composerEmoji,
      active: _panel == _Panel.emoji,
      // One button on a phone: stickers are the second tab of the panel.
      onPressed: () => _toggle(phone ? _panel ?? _Panel.emoji : _Panel.emoji),
    );

    final box = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ScheduledStrip(roomId: _roomId),
        CommandHints(key: _hints, text: _text),
        if (bar != null)
          Padding(
            padding: EdgeInsets.fromLTRB(t.space.m, t.space.xs, t.space.xs, 0),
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
          padding: EdgeInsets.all(t.space.xs),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: 4,
            children: [
              if (_voice == null)
                phone ? emoji : attach
              else if (_voice == _Voice.locked)
                AppIconButton(
                  icon: AppIcons.delete,
                  size: AppIconSize.tool,
                  tooltip: l.commonCancel,
                  onPressed: _cancelVoice,
                ),
              if (_voice case final voice?)
                Expanded(
                  child: Focus(
                    autofocus: !phone,
                    onKeyEvent: phone ? null : _onVoiceKey,
                    child: voice == _Voice.held
                        ? AppVoiceStrip.hint(l.voiceSlide)
                        : AppVoiceStrip(levels: _voiceLevels),
                  ),
                )
              else
                Expanded(
                  child: CallbackShortcuts(
                    bindings: formatShortcuts(_text),
                    child: AppFeelField(
                      controller: _text,
                      focusNode: _focus,
                      child: AppTextField(
                        bare: true,
                        controller: _text,
                        focusNode: _focus,
                        hint: hint,
                        maxLines: 10,
                        minLines: 1,
                        // On a phone Enter starts a new line, there is a button to send.
                        submitOnEnter: !phone,
                        onKey: _onKey,
                        onPaste: _paste,
                        selectionBar: FormatBar(_text),
                        autofocus: !phone,
                        onChanged: _onChanged,
                        onSubmitted: (_) => _send(),
                      ),
                    ),
                  ),
                ),
              if (_voice != null)
                const SizedBox.shrink()
              else if (phone)
                attach
              else ...[
                AppIconButton(
                  size: AppIconSize.tool,
                  icon: AppIcons.sticker,
                  tooltip: l.composerStickers,
                  active: _panel == _Panel.stickers,
                  onPressed: () => _toggle(_Panel.stickers),
                ),
                emoji,
              ],
              ListenableBuilder(
                key: const ValueKey('send'),
                listenable: _text,
                // The button comes with the text, without it voice messages are
                // recorded.
                builder: (context, _) {
                  if (_text.text.trim().isNotEmpty || mode.editing != null || _voice == _Voice.locked) {
                    return AppIconButton(
                      size: AppIconSize.tool,
                      accent: true,
                      icon: AppIcons.send,
                      tooltip: l.composerSend,
                      onPressed: _voice == null ? _send : _sendVoice,
                      onMenu: _voice != null
                          ? null
                          : (_) {
                              final box = context.findRenderObject()! as RenderBox;
                              _sendMenu(box.localToGlobal(Offset.zero) & box.size);
                            },
                    );
                  }
                  final voice = phone
                      ? _phoneVoice(l)
                      : AppIconButton(
                          size: AppIconSize.tool,
                          accent: true,
                          icon: AppIcons.mic,
                          tooltip: l.voiceRecord,
                          onPressed: () => _startVoice(_Voice.locked),
                        );
                  if (_voice != null || !ref.read(videoRecorderProvider).supported) return voice;
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 4,
                    children: [
                      AppIconButton(
                        size: AppIconSize.tool,
                        accent: true,
                        icon: AppIcons.videoNote,
                        tooltip: l.videoNoteRecord,
                        onPressed: ref.read(videoNoteDraftProvider(_roomId).notifier).open,
                      ),
                      voice,
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
    if (phone) {
      return AppBack(
        onBack: close,
        enabled: open,
        child: ComposerBox(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              box,
              AppKeyboardSlot(
                open: open,
                builder: (context) => Padding(padding: EdgeInsets.all(t.space.s), child: panel(context)),
              ),
            ],
          ),
        ),
      );
    }
    return ComposerBox(
      child: AppPopup(open: open, onClose: close, popup: panel, child: box),
    );
  }
}

/// A floating panel at the bottom of the chat; on a phone it lies on the edge of
/// the screen.
class ComposerBox extends StatelessWidget {
  const ComposerBox({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    if (t.touch) {
      return AppThemeSpot(
        AppThemePart.composer,
        child: AppFeelSpot(
          id: AppFeelState.composerSpot,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: t.colors.composer,
              border: Border(top: BorderSide(color: t.colors.border)),
            ),
            child: child,
          ),
        ),
      );
    }
    return Padding(
      padding: EdgeInsets.fromLTRB(t.space.l, 0, t.space.l, t.space.l),
      child: AppThemeSpot(
        AppThemePart.composer,
        child: AppFeelSpot(
          id: AppFeelState.composerSpot,
          child: AppFrame(
            place: AppFramePlace.composer,
            borderRadius: BorderRadius.circular(t.radii.l),
            child: DecoratedBox(
              decoration: BoxDecoration(color: t.colors.composer, borderRadius: BorderRadius.circular(t.radii.l)),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
