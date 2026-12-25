import 'dart:async';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/storage/downloads.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../chats/ui/saved_toast.dart';
import 'catalogue.dart';
import 'consent.dart';
import 'extension_page.dart';

/// How to write an extension, for the version of the app that is running.
const extensionGuide = 'docs/EXTENSIONS.md';

/// Saves the guide to "Downloads": a file is easier to give to Claude.
Future<void> saveExtensionGuide(BuildContext context) async {
  final l = L10n.of(context);
  try {
    final text = await rootBundle.loadString(extensionGuide);
    final file = await freeDownload('koksha-extensions.md');
    await file.writeAsString(text);
    if (context.mounted) showSavedToast(context, file.path, text: l.extGuideSaved);
  } catch (e) {
    if (context.mounted) showError(context, e);
  }
}

/// The "Extensions" page of the settings.
class ExtensionsPanel extends ConsumerStatefulWidget {
  const ExtensionsPanel({super.key});

  @override
  ConsumerState<ExtensionsPanel> createState() => _ExtensionsPanelState();
}

class _ExtensionsPanelState extends ConsumerState<ExtensionsPanel> {
  /// The extension whose page is open.
  String? _open;
  bool _catalogue = false;

  @override
  void initState() {
    super.initState();
    unawaited(ref.read(extensionsProvider.notifier).check());
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final state = ref.watch(extensionsProvider);
    if (_open case final id?) {
      if (state.item(id) case final item?) {
        return ExtensionPage(item: item, onBack: () => setState(() => _open = null));
      }
    }
    if (_catalogue) return CataloguePage(onBack: () => setState(() => _catalogue = false));
    Widget group(String title, ExtensionOrigin origin, {String? empty}) {
      final items = [
        for (final i in state.items)
          if (i.origin == origin) i,
      ];
      if (items.isEmpty && empty == null) return const SizedBox.shrink();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          const AppGap.s(),
          AppText.section(title),
          if (items.isEmpty) AppText.muted(empty!),
          for (final i in items)
            ExtensionCard(key: ValueKey(i.id), item: i, onOpen: () => setState(() => _open = i.id)),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText.muted(l.extHint),
        const AppGap.m(),
        if (state.held) ...[
          AppStatus(tone: AppStatusTone.warning, text: l.extHeld),
          const AppGap.s(),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: AppButton(
              label: l.extHeldRelease,
              onPressed: () {
                try {
                  ref.read(extensionsProvider.notifier).release();
                } catch (e) {
                  showError(context, e);
                }
              },
            ),
          ),
          const AppGap.m(),
        ],
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            AppButton(
              label: l.extCatalogue,
              icon: AppIcons.search,
              variant: AppButtonVariant.primary,
              onPressed: () => setState(() => _catalogue = true),
            ),
            AppButton(
              label: l.extFromFile,
              icon: AppIcons.add,
              onPressed: () async {
                final id = await installFromFile(context, ref);
                if (id != null && mounted) setState(() => _open = id);
              },
            ),
            AppButton(label: l.extGuide, icon: AppIcons.file, onPressed: () => saveExtensionGuide(context)),
          ],
        ),
        group(l.extOfficial, ExtensionOrigin.official),
        group(l.extOwn, ExtensionOrigin.own, empty: l.extOwnEmpty),
        group(l.extPublic, ExtensionOrigin.public, empty: l.extPublicEmpty),
      ],
    );
  }
}

/// One extension in the list.
class ExtensionCard extends ConsumerWidget {
  const ExtensionCard({super.key, required this.item, this.onOpen});

  final ExtensionItem item;

  /// Opens its page; the page itself shows the card without this button.
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final note = switch (item) {
      ExtensionItem(withdrawn: true) => AppStatus(tone: AppStatusTone.danger, text: l.extWithdrawn),
      ExtensionItem(:final problem?) => AppStatus(tone: AppStatusTone.danger, text: l.extProblem(problem)),
      ExtensionItem(enabled: true, allowed: false) => AppStatus(tone: AppStatusTone.warning, text: l.extWantsMore),
      ExtensionItem(running: true, worksInChats: true, allChats: false, chats: []) => AppStatus(
        tone: AppStatusTone.info,
        text: l.extNoChats,
      ),
      _ => null,
    };
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            spacing: 12,
            children: [
              AppBigEmoji(item.icon.isEmpty ? '🧩' : item.icon),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [AppText.heading(item.name), AppText.muted(item.description)],
                ),
              ),
              if (onOpen != null) AppIconButton(icon: AppIcons.settings, tooltip: l.extOptions, onPressed: onOpen),
              AppSwitch(
                value: item.enabled && item.allowed,
                onChanged: item.withdrawn
                    ? null
                    : (on) => on
                          ? turnOn(context, ref, item)
                          : ref.read(extensionsProvider.notifier).enable(item.id, on: false),
              ),
            ],
          ),
          if (note != null) ...[const AppGap.s(), note],
          if (item case ExtensionItem(update: final version?, publisher: final owner?)) ...[
            const AppGap.s(),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: InstallButton(label: l.extUpdateTo(version), owner: owner, name: item.id.split('/').last),
            ),
          ],
        ],
      ),
    );
  }
}
