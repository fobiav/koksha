import 'dart:async';
import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/messaging/messaging.dart' show clientProvider;
import '../../../core/platform.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';

/// What a right means, in words.
String permissionText(ExtensionPermission p, L10n l) => switch (p) {
  ExtensionPermission.look => l.extPermLook,
  ExtensionPermission.voice => l.extPermVoice,
  ExtensionPermission.control => l.extPermControl,
  ExtensionPermission.chatAction => l.extPermAction,
  ExtensionPermission.chatRead => l.extPermRead,
  ExtensionPermission.chatReact => l.extPermReact,
  ExtensionPermission.chatSend => l.extPermSend,
  ExtensionPermission.drawingsLocal => l.extPermDrawings,
};

IconData _icon(ExtensionPermission p) => switch (p) {
  ExtensionPermission.look => AppIcons.palette,
  ExtensionPermission.voice => AppIcons.mic,
  ExtensionPermission.control => AppIcons.remoteControl,
  ExtensionPermission.chatAction => AppIcons.select,
  ExtensionPermission.chatRead => AppIcons.chat,
  ExtensionPermission.chatReact => AppIcons.emoji,
  ExtensionPermission.chatSend => AppIcons.send,
  ExtensionPermission.drawingsLocal => AppIcons.draw,
};

/// Everything an extension may do.
class ExtensionRights extends StatelessWidget {
  const ExtensionRights(this.item, {super.key});

  final ExtensionItem item;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    Widget line(IconData icon, String text) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          AppIcon(icon, tone: AppIconTone.accent),
          Expanded(child: AppText(text)),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final p in item.permissions) line(_icon(p), permissionText(p, l)),
        if (item.hosts.isNotEmpty) line(AppIcons.connection, l.extPermHosts(item.hosts.join(', '))),
        if (item.permissions.isEmpty && item.hosts.isEmpty) AppText.muted(l.extPermNone),
        if (item.leaksChats) ...[const AppGap.s(), AppStatus(tone: AppStatusTone.warning, text: l.extPermLeak)],
        const AppGap.s(),
        AppText.muted(l.extPermNever),
      ],
    );
  }
}

/// How long "Allow" cannot be pressed: enough to look at the window, and a
/// press meant for something else does not fall on it.
const consentPause = Duration(seconds: 2);

/// Shows what the extension wants. While it is open, no extension can draw
/// anything (see [ExtensionsState.asking]).
Future<bool> askConsent(BuildContext context, WidgetRef ref, ExtensionItem item) async {
  final l = L10n.of(context);
  final ctl = ref.read(extensionsProvider.notifier)..setAsking(on: true);
  try {
    return await showAppDialog<bool>(
          context,
          title: l.extAsk(item.name),
          content: (_) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppText.muted(
                [
                  l.extVersion(item.version),
                  ?item.publisher,
                  if (item.description.isNotEmpty) item.description,
                ].join(' · '),
              ),
              const AppGap.m(),
              ExtensionRights(item),
            ],
          ),
          actions: (ctx) => [
            AppButton(label: l.commonCancel, onPressed: () => Navigator.of(ctx).pop(false)),
            _Allow(label: l.extAllow, onPressed: () => Navigator.of(ctx).pop(true)),
          ],
        ) ??
        false;
  } finally {
    ctl.setAsking(on: false);
  }
}

class _Allow extends StatefulWidget {
  const _Allow({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  State<_Allow> createState() => _AllowState();
}

class _AllowState extends State<_Allow> {
  bool _ready = false;
  late final Timer _pause;

  @override
  void initState() {
    super.initState();
    _pause = Timer(consentPause, () => setState(() => _ready = true));
  }

  @override
  void dispose() {
    _pause.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      AppButton(label: widget.label, variant: AppButtonVariant.primary, onPressed: _ready ? widget.onPressed : null);
}

/// Turns an extension on, asking first if it needs something not allowed yet.
Future<void> turnOn(BuildContext context, WidgetRef ref, ExtensionItem item) async {
  final ctl = ref.read(extensionsProvider.notifier);
  try {
    if (item.allowed) return ctl.enable(item.id, on: true);
    if (await askConsent(context, ref, item)) ctl.allow(item);
  } catch (e) {
    if (context.mounted) showError(context, e);
  }
}

/// Picks a file and installs it after the person has seen what it wants.
/// Returns the id.
Future<String?> installFromFile(BuildContext context, WidgetRef ref) async {
  final picked = await FilePicker.pickFiles(
    type: isAndroid ? FileType.any : FileType.custom,
    allowedExtensions: isAndroid ? null : ['js'],
  );
  final file = picked.firstOrNull;
  if (file == null || !context.mounted) return null;
  try {
    final source = utf8.decode(await file.readAsBytes());
    return context.mounted ? await installSource(context, ref, source) : null;
  } catch (e) {
    if (context.mounted) showError(context, e);
  }
  return null;
}

/// Installs from the catalogue or updates: the core downloads the file and
/// checks who has published it, then the person sees what it needs. An update
/// that needs the same as before is not asked about again.
Future<void> installPublic(BuildContext context, WidgetRef ref, {required String owner, required String name}) async {
  final client = ref.read(clientProvider);
  if (client == null) return;
  final ctl = ref.read(extensionsProvider.notifier);
  final offer = await ref.read(extensionsCoreProvider).offer(client, owner, name);
  if (!context.mounted || (!offer.allowed && !await askConsent(context, ref, offer))) return;
  ctl.installOffer(offer);
  if (!offer.allowed) ctl.allow(offer);
}

Future<String?> installSource(BuildContext context, WidgetRef ref, String source) async {
  final ctl = ref.read(extensionsProvider.notifier);
  if (!await askConsent(context, ref, ctl.inspect(source))) return null;
  final id = ctl.install(source);
  final item = ref.read(extensionsProvider).item(id);
  if (item != null) ctl.allow(item);
  return id;
}
