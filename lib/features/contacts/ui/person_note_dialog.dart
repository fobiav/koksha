import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors.dart';
import '../../../core/messaging/messaging.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import 'address_text.dart';

/// Nickname and note about a person. Only you see them, on all your devices;
/// the server stores them encrypted.
Future<void> showPersonNoteDialog(BuildContext context, WidgetRef ref, String address) async {
  final c = ref.read(clientProvider);
  if (c == null) return;
  final l = L10n.of(context);
  final current = c.personNote(address: address);
  final alias = TextEditingController(text: current.alias ?? '');
  final note = TextEditingController(text: current.note ?? '');
  final ok = await showAppDialog<bool>(
    context,
    title: l.personAliasNote,
    content: (ctx) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AddressText(address),
        const AppGap.m(),
        AppTextField(controller: alias, label: l.personAlias, autofocus: true),
        const AppGap.m(),
        AppTextField(controller: note, label: l.personNote, minLines: 2, maxLines: 5),
      ],
    ),
    actions: (ctx) => [
      AppButton(label: l.commonCancel, variant: AppButtonVariant.ghost, onPressed: () => Navigator.of(ctx).pop()),
      AppButton(label: l.profileSave, variant: AppButtonVariant.primary, onPressed: () => Navigator.of(ctx).pop(true)),
    ],
  );
  final a = alias.text.trim();
  final n = note.text.trim();
  alias.dispose();
  note.dispose();
  if (ok != true) return;
  try {
    if (a != (current.alias ?? '')) await c.setAlias(address: address, alias: a.isEmpty ? null : a);
    if (n != (current.note ?? '')) await c.setNote(address: address, note: n.isEmpty ? null : n);
  } catch (e) {
    if (context.mounted) showError(context, e);
  }
}
