import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors.dart';
import '../../../core/format.dart';
import '../../../core/messaging/messaging.dart';
import '../../../core/messaging/secret.dart';
import '../../../core/platform.dart';
import '../../../core/storage/downloads.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../../ui/theme/tokens.dart';
import '../../calls/ui/code_dialog.dart';
import '../../contacts/ui/person_avatar.dart';
import 'attachment_view.dart';
import 'composer.dart';
import 'saved_toast.dart';
import 'send_options.dart';

/// Choosing one file (replaced in tests). `null` if cancelled.
final filePickProvider = Provider<Future<String?> Function()>(
  (ref) =>
      () async => (await FilePicker.pickFiles()).firstOrNull?.path,
);

/// Invite a person to a secret chat and open it.
Future<void> startSecretChat(BuildContext context, WidgetRef ref, String peer) async {
  try {
    final id = await ref.read(clientProvider)!.secretOpen(peer: peer);
    ref.read(secretChatsProvider.notifier).reload();
    ref.read(selectedSecretProvider.notifier).select(id);
  } catch (e) {
    if (context.mounted) {
      showError(context, e, api: {ErrorCode.forbidden: L10n.of(context).contactsNeedAccept});
    }
  }
}

String secretStateText(SecretState s, L10n l) => switch (s) {
  SecretState.outgoing => l.secretWaiting,
  SecretState.incoming => l.secretInvites,
  SecretState.open => l.secretOpen,
  SecretState.closed => l.secretClosed,
};

/// Secret chats above the list of ordinary ones.
class SecretChatTiles extends ConsumerWidget {
  const SecretChatTiles({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final chats = ref.watch(secretChatsProvider);
    final selected = ref.watch(selectedSecretProvider);
    if (chats.isEmpty) return const SizedBox.shrink();
    return Column(
      children: [
        for (final c in chats)
          AppChatRow(
            avatar: PersonAvatar(address: c.peer, name: c.peerName, size: AppChatRow.avatarSize(context)),
            titleIcon: AppIcons.lock,
            accentTitle: true,
            title: l.secretWith(c.peerName),
            preview: secretStateText(c.state, l),
            selected: c.chatId == selected,
            unread: c.unread,
            onTap: () => ref.read(selectedSecretProvider.notifier).select(c.chatId),
          ),
      ],
    );
  }
}

/// An open secret chat: only in memory, nothing is saved.
class SecretChatView extends ConsumerStatefulWidget {
  const SecretChatView({super.key, required this.chatId});

  final String chatId;

  @override
  ConsumerState<SecretChatView> createState() => _SecretChatViewState();
}

class _SecretChatViewState extends ConsumerState<SecretChatView> {
  final _text = TextEditingController();
  final _viewed = <String>{};

  /// Disappear this many seconds after viewing; `null` for ordinary ones.
  int? _ttl;
  bool _sending = false;

  KokshaClient get _c => ref.read(clientProvider)!;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _text.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await _c.secretSend(chatId: widget.chatId, text: text, ttl: _ttl);
      _text.clear();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  /// The file goes at once, with the typed text as its caption.
  Future<void> _attach() async {
    final path = await ref.read(filePickProvider)();
    if (path == null || _sending || !mounted) return;
    setState(() => _sending = true);
    try {
      await _c.secretSend(chatId: widget.chatId, text: _text.text.trim(), ttl: _ttl, file: path);
      _text.clear();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      if (mounted) showError(context, e);
    }
    ref.read(secretChatsProvider.notifier).reload();
  }

  Future<void> _pickTtl(Rect button) async {
    final l = L10n.of(context);
    const options = [0, ...disappearPresets];
    final v = await showAppMenuAbove<int>(context, button, [
      for (final s in options) AppMenuItem(s, s == 0 ? l.secretTtlOff : l.secretTtlAfter(formatTtl(s, l))),
    ]);
    if (v != null) setState(() => _ttl = v == 0 ? null : v);
  }

  void _markViewed(List<SecretMessage> messages) {
    for (final m in messages) {
      if (!m.mine && m.ttl != null && m.expiresAt == null && _viewed.add(m.id)) {
        _c.secretViewed(chatId: widget.chatId, id: m.id).ignore();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final t = context.tokens;
    final chat = ref.watch(secretChatsProvider).where((c) => c.chatId == widget.chatId).firstOrNull;
    final messages = ref.watch(secretMessagesProvider(widget.chatId));
    final narrow = MediaQuery.sizeOf(context).width < 720;
    if (chat == null) return Center(child: AppText.muted(l.secretClosed));
    WidgetsBinding.instance.addPostFrameCallback((_) => _markViewed(messages));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 56,
          padding: EdgeInsets.symmetric(horizontal: t.space.m),
          decoration: BoxDecoration(
            color: t.colors.header,
            border: Border(bottom: BorderSide(color: t.colors.border)),
          ),
          child: Row(
            children: [
              if (narrow) ...[
                AppBackButton(tooltip: l.back, onPressed: () => ref.read(selectedSecretProvider.notifier).select(null)),
                const AppGap.s(),
              ],
              PersonAvatar(address: chat.peer, name: chat.peerName, size: 32),
              const AppGap.m(),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText.heading(l.secretWith(chat.peerName), maxLines: 1),
                    AppText.caption(secretStateText(chat.state, l), maxLines: 1),
                  ],
                ),
              ),
              AppIconButton(
                icon: AppIcons.lock,
                size: AppIconSize.small,
                tooltip: l.codeTitle,
                onPressed: chat.code.isEmpty ? null : () => showCodeDialog(context, chat.code, secret: true),
              ),
              const AppGap.s(),
              if (chat.state == SecretState.closed)
                AppButton(
                  label: l.secretDismiss,
                  variant: AppButtonVariant.ghost,
                  onPressed: () {
                    _c.secretDismiss(chatId: widget.chatId);
                    ref.read(selectedSecretProvider.notifier).select(null);
                    ref.read(secretChatsProvider.notifier).reload();
                  },
                )
              else
                AppButton(
                  label: chat.state == SecretState.open ? l.secretCloseChat : l.secretCancel,
                  variant: AppButtonVariant.danger,
                  onPressed: () => _run(() => _c.secretClose(chatId: widget.chatId)),
                ),
            ],
          ),
        ),
        Expanded(
          child: AppChatBackground(
            child: switch (chat.state) {
              SecretState.incoming => Center(
                child: Padding(
                  padding: EdgeInsets.all(t.space.xl),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AppText(l.secretInvite(chat.peerName), align: TextAlign.center),
                      const AppGap.s(),
                      AppText.muted(l.secretHint, align: TextAlign.center),
                      const AppGap.l(),
                      AppButtons(
                        children: [
                          AppButton(
                            label: l.secretDecline,
                            variant: AppButtonVariant.ghost,
                            onPressed: () => _run(() => _c.secretClose(chatId: widget.chatId)),
                          ),
                          AppButton(
                            label: l.secretAccept,
                            variant: AppButtonVariant.primary,
                            onPressed: () => _run(() => _c.secretAccept(chatId: widget.chatId)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              SecretState.outgoing => Center(child: AppText.muted(l.secretWaitingLong(chat.peerName))),
              SecretState.closed => Center(child: AppText.muted(l.secretClosedLong, align: TextAlign.center)),
              SecretState.open =>
                messages.isEmpty
                    ? Center(
                        child: Padding(
                          padding: EdgeInsets.all(t.space.xl),
                          child: AppText.muted(l.secretHint, align: TextAlign.center),
                        ),
                      )
                    : ListView.builder(
                        reverse: true,
                        padding: EdgeInsets.all(t.space.m),
                        itemCount: messages.length,
                        findChildIndexCallback: (key) {
                          final at = messages.indexWhere((m) => ValueKey(m.id) == key);
                          return at < 0 ? null : messages.length - 1 - at;
                        },
                        itemBuilder: (_, i) => _SecretBubble(
                          key: ValueKey(messages[messages.length - 1 - i].id),
                          chatId: widget.chatId,
                          message: messages[messages.length - 1 - i],
                        ),
                      ),
            },
          ),
        ),
        if (chat.state == SecretState.open)
          ColoredBox(
            color: t.colors.chatBackground,
            child: ComposerBox(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Row(
                  children: [
                    AppIconButton(
                      size: AppIconSize.tool,
                      icon: AppIcons.attach,
                      tooltip: l.secretAttach,
                      onPressed: _sending ? null : _attach,
                    ),
                    const AppGap.xs(),
                    Builder(
                      builder: (context) => AppIconButton(
                        size: AppIconSize.tool,
                        icon: AppIcons.disappearing,
                        tooltip: _ttl == null ? l.secretTtlOff : l.secretTtlAfter(formatTtl(_ttl!, l)),
                        active: _ttl != null,
                        onPressed: () {
                          final box = context.findRenderObject()! as RenderBox;
                          _pickTtl(box.localToGlobal(Offset.zero) & box.size);
                        },
                      ),
                    ),
                    const AppGap.s(),
                    Expanded(
                      child: AppTextField(
                        bare: true,
                        controller: _text,
                        hint: l.secretComposerHint,
                        autofocus: true,
                        onSubmitted: (_) => _send(),
                      ),
                    ),
                    const AppGap.s(),
                    AppIconButton(
                      size: AppIconSize.tool,
                      accent: true,
                      icon: AppIcons.send,
                      tooltip: l.composerSend,
                      onPressed: _sending ? null : _send,
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _SecretBubble extends StatelessWidget {
  const _SecretBubble({super.key, required this.chatId, required this.message});

  final String chatId;
  final SecretMessage message;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final t = context.tokens;
    final m = message;
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: t.space.xs),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: AppBubble(
            mine: m.mine,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (m.file case final f?) SecretFileView(chatId: chatId, id: m.id, file: f),
                if (m.text.isNotEmpty) AppBubbleText(m.text),
                AppBubbleText(
                  m.ttl == null
                      ? formatTime(m.ts.toInt())
                      : '${formatTime(m.ts.toInt())} · ${l.secretTtlAfter(formatTtl(m.ttl!, l))}',
                  muted: true,
                  small: true,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A file of a secret chat: a picture straight from memory, the rest as a row.
/// It reaches the disk only if "Save" is pressed.
class SecretFileView extends ConsumerStatefulWidget {
  const SecretFileView({super.key, required this.chatId, required this.id, required this.file});

  final String chatId;
  final String id;
  final Attachment file;

  @override
  ConsumerState<SecretFileView> createState() => _SecretFileViewState();
}

class _SecretFileViewState extends ConsumerState<SecretFileView> {
  Future<Uint8List>? _image;
  bool _busy = false;

  /// Where it has been saved. Not remembered: a secret chat leaves no traces.
  String? _saved;

  Future<Uint8List> _bytes() => ref.read(clientProvider)!.secretFile(chatId: widget.chatId, id: widget.id);

  @override
  void initState() {
    super.initState();
    if (isImage(widget.file)) _image = _bytes();
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      final bytes = await (_image ?? _bytes());
      final dest = await freeDownload(widget.file.name);
      await dest.writeAsBytes(bytes);
      if (!mounted) return;
      setState(() => _saved = dest.path);
      showSavedToast(context, dest.path);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _zoom(Uint8List image) {
    final l = L10n.of(context);
    showAppLightbox(
      context,
      count: 1,
      initial: 0,
      closeTooltip: l.close,
      counter: (_) => '',
      actions: (_) => [AppLightboxAction(icon: AppIcons.download, tooltip: l.fileSave, onPressed: _save)],
      itemBuilder: (_, _) => AppMoving(child: Image.memory(image, fit: BoxFit.contain)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    if (_image != null) {
      return FutureBuilder<Uint8List>(
        future: _image,
        builder: (context, snap) => switch (snap) {
          AsyncSnapshot(:final data?) => MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              onTap: () => _zoom(data),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 280, maxWidth: 400),
                child: AppMoving(child: Image.memory(data, fit: BoxFit.contain)),
              ),
            ),
          ),
          AsyncSnapshot(hasError: true) => AppBubbleText(l.fileUnavailable, italic: true, muted: true),
          _ => const SizedBox(width: 120, height: 80, child: Center(child: AppSpinner())),
        },
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(isVideo(widget.file) ? AppIcons.video : AppIcons.file, size: 24),
        const SizedBox(width: 8),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppBubbleText(widget.file.name),
              AppBubbleText(formatSize(widget.file.size.toInt(), l), small: true, muted: true),
            ],
          ),
        ),
        const SizedBox(width: 8),
        if (_busy)
          const AppSpinner(size: 18)
        else
          switch (_saved) {
            final path? when isDesktop => AppIconButton(
              icon: AppIcons.folder,
              tooltip: l.fileReveal,
              onPressed: () => revealFile(path),
            ),
            _ => AppIconButton(icon: AppIcons.download, tooltip: l.fileSave, onPressed: _save),
          },
      ],
    );
  }
}
