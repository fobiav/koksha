// Write to a person, ask to become contacts, accept a request: the same from
// search, the person menu, the profile and the chat list.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors.dart';
import '../../../core/messaging/messaging.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../state/contacts_state.dart';

/// The longest message with a contact request.
const requestNoteMax = 250;

/// An action with contacts: an error is shown as a toast, the list is read
/// again.
Future<bool> runContactAction(
  BuildContext context,
  WidgetRef ref,
  Future<void> Function(KokshaClient c) action, {
  String? done,
}) async {
  final c = ref.read(clientProvider);
  if (c == null) return false;
  final contacts = ref.read(contactsProvider.notifier);
  try {
    await action(c);
    if (done != null && context.mounted) showAppToast(context, done, tone: AppStatusTone.success);
    await contacts.reload();
    return true;
  } catch (e) {
    if (context.mounted) showError(context, e, api: {ErrorCode.forbidden: L10n.of(context).contactsForbidden});
    return false;
  }
}

/// Open a direct chat. If writing is not allowed yet, offer a contact request.
Future<void> writeToPerson(BuildContext context, WidgetRef ref, String address, String name) async {
  final c = ref.read(clientProvider);
  if (c == null) return;
  final selected = ref.read(selectedRoomProvider.notifier);
  try {
    selected.select(await c.openDm(address: address));
  } catch (e) {
    if (!context.mounted) return;
    final forbidden = e is CoreError && e.apiCode == ErrorCode.forbidden;
    if (!forbidden) return showError(context, e);
    await showContactRequestDialog(context, ref, address, name, reason: L10n.of(context).contactsNeedAccept);
  }
}

/// A contact request, possibly with a message. [reason] is why it is offered.
Future<bool> showContactRequestDialog(
  BuildContext context,
  WidgetRef ref,
  String address,
  String name, {
  String? reason,
}) async {
  final l = L10n.of(context);
  final note = TextEditingController();
  final text = await showAppDialog<String>(
    context,
    owned: [note],
    title: l.contactRequestTitle(name),
    content: (_) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (reason != null) ...[AppText.muted(reason), const AppGap.m()],
        AppTextField(
          controller: note,
          label: l.contactRequestNote,
          hint: l.contactRequestNoteHint,
          helper: l.contactRequestNoteLimit(requestNoteMax),
          autofocus: true,
          minLines: 2,
          maxLines: 5,
          maxLength: requestNoteMax,
        ),
      ],
    ),
    actions: (ctx) => [
      AppButton(label: l.authCancel, variant: AppButtonVariant.ghost, onPressed: () => Navigator.of(ctx).pop()),
      AppButton(
        label: l.contactRequestSend,
        icon: AppIcons.personAdd,
        variant: AppButtonVariant.primary,
        onPressed: () => Navigator.of(ctx).pop(note.text.trim()),
      ),
    ],
  );
  if (text == null || !context.mounted) return false;
  return sendContactRequest(context, ref, address, note: text.isEmpty ? null : text);
}

/// Send a request; with a personal invite code the person becomes a contact at
/// once.
Future<bool> sendContactRequest(
  BuildContext context,
  WidgetRef ref,
  String address, {
  String? note,
  String? code,
}) async {
  final l = L10n.of(context);
  var added = false;
  final ok = await runContactAction(
    context,
    ref,
    (c) async => added = await c.requestContact(address: address, note: note, code: code),
  );
  if (ok && context.mounted) {
    showAppToast(context, added ? l.contactAdded : l.contactsRequestSent, tone: AppStatusTone.success);
  }
  return ok;
}

/// A personal invite from a link: ask and add to contacts.
Future<void> confirmFriendInvite(BuildContext context, WidgetRef ref, String address, String code) async {
  final l = L10n.of(context);
  if (address == ref.read(clientProvider)?.me()) return;
  final ok = await showAppDialog<bool>(
    context,
    title: l.friendInviteTitle,
    content: (_) => AppText(l.friendInviteAsk(address)),
    actions: (ctx) => [
      AppButton(label: l.authCancel, variant: AppButtonVariant.ghost, onPressed: () => Navigator.of(ctx).pop(false)),
      AppButton(label: l.contactsAdd, variant: AppButtonVariant.primary, onPressed: () => Navigator.of(ctx).pop(true)),
    ],
  );
  if (ok == true && context.mounted) await sendContactRequest(context, ref, address, code: code);
}

/// An incoming request: who, what they wrote, "Accept" and "Decline".
class ContactRequestCard extends ConsumerWidget {
  const ContactRequestCard(this.request, {super.key, required this.avatar});

  final RequestItem request;
  final Widget avatar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final r = request;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: AppCard(
        padding: 12,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                avatar,
                const AppGap.m(),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(r.person.displayName, style: AppTextStyle.bodyStrong, maxLines: 1),
                      AppText.caption(r.person.address, maxLines: 1),
                    ],
                  ),
                ),
              ],
            ),
            const AppGap.s(),
            AppText.muted(l.contactWants),
            if (r.note case final note? when note.isNotEmpty) ...[const AppGap.xs(), AppText(l.quoted(note))],
            const AppGap.s(),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                AppButton(
                  label: l.contactsAccept,
                  variant: AppButtonVariant.primary,
                  onPressed: () => runContactAction(context, ref, (c) => c.acceptRequest(id: r.id)),
                ),
                AppButton(
                  label: l.contactsDecline,
                  variant: AppButtonVariant.ghost,
                  onPressed: () => runContactAction(context, ref, (c) => c.declineRequest(id: r.id)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
