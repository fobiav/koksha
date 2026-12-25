import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/accounts/profile.dart';
import '../../../core/errors.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/messaging/messaging.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../contacts/state/contacts_state.dart';
import '../../contacts/ui/person_avatar.dart';
import 'consent.dart';

/// Extensions published by people of this server and the ones it knows.
class CataloguePage extends ConsumerStatefulWidget {
  const CataloguePage({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  ConsumerState<CataloguePage> createState() => _CataloguePageState();
}

class _CataloguePageState extends ConsumerState<CataloguePage> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Widget _list(List<PublicExtension>? all, L10n l) {
    if (all == null) return AppText.muted(l.extCatalogueNone);
    if (all.isEmpty) return AppText.muted(l.extCatalogueEmpty);
    final q = _search.text.trim().toLowerCase();
    final found = [
      for (final e in all)
        if ('${e.title}\n${e.description}\n${e.owner}'.toLowerCase().contains(q)) e,
    ];
    if (found.isEmpty) return AppText.muted(l.extNothingFound);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [for (final e in found) _PublicCard(e, key: ValueKey(e.id))],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return AppBack(
      onBack: widget.onBack,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: AppButton(
              label: l.extBack,
              icon: AppIcons.back,
              variant: AppButtonVariant.ghost,
              onPressed: widget.onBack,
            ),
          ),
          const AppGap.s(),
          AppText.muted(l.extCatalogueHint),
          const AppGap.m(),
          AppTextField(
            controller: _search,
            hint: l.extCatalogueSearch,
            search: true,
            onChanged: (_) => setState(() {}),
          ),
          const AppGap.m(),
          switch (ref.watch(catalogueProvider)) {
            AsyncData(:final value) => _list(value, l),
            AsyncError(:final error) => AppStatus(tone: AppStatusTone.danger, text: describeError(error, l)),
            _ => const Center(child: AppSpinner()),
          },
        ],
      ),
    );
  }
}

class _PublicCard extends ConsumerWidget {
  const _PublicCard(this.item, {super.key});

  final PublicExtension item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final mine = ref.watch(clientProvider)?.me() == item.owner;
    final admin = ref.watch(myProfileProvider).value?.admin ?? false;
    final installed = ref.watch(extensionsProvider.select((s) => s.item(item.id)?.version));

    /// Something about the catalogue that has to be confirmed.
    Future<void> change(String title, String question, Future<void> Function(ExtensionsCore, KokshaClient) run) async {
      if (!await confirmExtension(context, title, question)) return;
      final client = ref.read(clientProvider);
      if (client == null) return;
      try {
        await run(ref.read(extensionsCoreProvider), client);
        ref.invalidate(catalogueProvider);
        await ref.read(extensionsProvider.notifier).check();
      } catch (e) {
        if (context.mounted) showError(context, e);
      }
    }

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
                  children: [
                    AppText.heading(item.title),
                    AppText.muted(item.description),
                    AppText.caption('${item.owner} · ${l.extVersion(item.version)}'),
                  ],
                ),
              ),
              if (installed == item.version)
                AppText.muted(l.extInstalled)
              else
                InstallButton(
                  label: installed == null ? l.extInstall : l.extUpdateTo(item.version),
                  owner: item.owner,
                  name: item.name,
                ),
            ],
          ),
          if (mine || admin) ...[
            const AppGap.s(),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (mine) ...[
                  AppButton(
                    label: l.extHelpers,
                    icon: AppIcons.group,
                    variant: AppButtonVariant.ghost,
                    onPressed: () => _pickHelpers(context, ref, item),
                  ),
                  AppButton(
                    label: l.extUnpublish,
                    icon: AppIcons.delete,
                    variant: AppButtonVariant.ghost,
                    onPressed: () => change(
                      l.extUnpublish,
                      l.extUnpublishAsk(item.title),
                      (core, client) => core.unpublish(client, item.name),
                    ),
                  ),
                ],
                if (admin && !mine)
                  AppButton(
                    label: l.extWithdraw,
                    icon: AppIcons.warning,
                    variant: AppButtonVariant.ghost,
                    onPressed: () => change(
                      l.extWithdraw,
                      l.extWithdrawAsk(item.title),
                      (core, client) => core.withdraw(client, item.owner, item.name),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Installs or updates; waits while the file is downloaded and checked.
class InstallButton extends ConsumerStatefulWidget {
  const InstallButton({super.key, required this.label, required this.owner, required this.name});

  final String label;
  final String owner;
  final String name;

  @override
  ConsumerState<InstallButton> createState() => _InstallButtonState();
}

class _InstallButtonState extends ConsumerState<InstallButton> {
  bool _busy = false;

  Future<void> _install() async {
    setState(() => _busy = true);
    try {
      await installPublic(context, ref, owner: widget.owner, name: widget.name);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) =>
      AppButton(label: widget.label, variant: AppButtonVariant.primary, onPressed: _busy ? null : _install);
}

Future<bool> confirmExtension(BuildContext context, String action, String question) async {
  final l = L10n.of(context);
  return await showAppDialog<bool>(
        context,
        title: action,
        content: (_) => AppText(question),
        actions: (ctx) => [
          AppButton(label: l.commonCancel, onPressed: () => Navigator.of(ctx).pop(false)),
          AppButton(label: action, variant: AppButtonVariant.danger, onPressed: () => Navigator.of(ctx).pop(true)),
        ],
      ) ??
      false;
}

/// Publishes an own extension: as one's own, or as a new version of an
/// extension whose owner has made this person a helper.
Future<void> publishExtension(BuildContext context, WidgetRef ref, ExtensionItem item) async {
  final l = L10n.of(context);
  final client = ref.read(clientProvider);
  if (client == null) return;
  final core = ref.read(extensionsCoreProvider);
  final me = client.me();
  final name = item.id.split('/').last;
  try {
    final all = await core.catalogue(client);
    if (!context.mounted) return;
    if (all == null) return showAppToast(context, l.extCatalogueNone, tone: AppStatusTone.danger);
    final helped = [
      for (final e in all)
        if (e.name == name && e.owner != me && e.helpers.contains(me)) e.owner,
    ];
    var owner = helped.firstOrNull ?? me;
    final yes = await showAppDialog<bool>(
      context,
      title: l.extPublish,
      content: (_) => StatefulBuilder(
        builder: (_, setState) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppText.heading('${item.name} · ${l.extVersion(item.version)}'),
            const AppGap.s(),
            AppText(l.extPublishText),
            if (helped.isNotEmpty) ...[
              const AppGap.m(),
              AppSettingRow(
                title: l.extPublishAs,
                control: SizedBox(
                  width: 260,
                  child: AppSelect<String>(
                    value: owner,
                    options: [for (final o in helped) (o, l.extPublishFor(o)), (me, l.extPublishMine)],
                    onChanged: (o) => setState(() => owner = o),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: (ctx) => [
        AppButton(label: l.commonCancel, onPressed: () => Navigator.of(ctx).pop(false)),
        AppButton(label: l.extPublish, variant: AppButtonVariant.primary, onPressed: () => Navigator.of(ctx).pop(true)),
      ],
    );
    if (yes != true) return;
    await core.publish(client, item.id, owner);
    if (context.mounted) showAppToast(context, l.extPublishDone, tone: AppStatusTone.success);
  } catch (e) {
    if (!context.mounted) return;
    switch (e) {
      case CoreError(apiCode: ErrorCode.conflict):
        showAppToast(context, l.extPublishOld, tone: AppStatusTone.danger);
      case CoreError(apiCode: ErrorCode.forbidden || ErrorCode.badRequest):
        showAppToast(context, l.extPublishRefused(e.message), tone: AppStatusTone.danger);
      default:
        showError(context, e);
    }
  }
}

final _address = RegExp(r'^[a-z0-9_.-]+@[a-z0-9.:-]+$');

Future<void> _pickHelpers(BuildContext context, WidgetRef ref, PublicExtension item) async {
  final l = L10n.of(context);
  final people = {
    for (final h in item.helpers) h: h,
    for (final p in ref.read(contactsProvider).value?.contacts ?? const <Person>[]) p.address: p.displayName,
  };
  final chosen = {...item.helpers};
  final search = TextEditingController();
  final helpers = await showAppDialog<List<String>>(
    context,
    owned: [search],
    title: l.extHelpers,
    content: (_) => StatefulBuilder(
      builder: (_, setState) {
        final q = search.text.trim().toLowerCase();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppText.muted(l.extHelpersText(item.title)),
            const AppGap.s(),
            AppTextField(
              controller: search,
              hint: l.extHelpersSearch,
              search: true,
              autofocus: true,
              onChanged: (_) => setState(() {}),
            ),
            const AppGap.s(),
            for (final MapEntry(key: address, value: name) in {...people, if (_address.hasMatch(q)) q: q}.entries)
              if (address != item.owner && (chosen.contains(address) || '$name\n$address'.toLowerCase().contains(q)))
                AppCheckbox(
                  value: chosen.contains(address),
                  label: name,
                  description: name == address ? null : address,
                  leading: PersonAvatar(address: address, name: name, size: 28, dot: false),
                  onChanged: (on) => setState(() {
                    people[address] = name;
                    on ? chosen.add(address) : chosen.remove(address);
                  }),
                ),
          ],
        );
      },
    ),
    actions: (ctx) => [
      AppButton(label: l.commonCancel, onPressed: () => Navigator.of(ctx).pop()),
      AppButton(
        label: l.commonDone,
        variant: AppButtonVariant.primary,
        onPressed: () => Navigator.of(ctx).pop(chosen.toList()),
      ),
    ],
  );
  final client = ref.read(clientProvider);
  if (helpers == null || client == null) return;
  try {
    await ref.read(extensionsCoreProvider).setHelpers(client, item.name, helpers);
    ref.invalidate(catalogueProvider);
  } catch (e) {
    if (context.mounted) showError(context, e);
  }
}
