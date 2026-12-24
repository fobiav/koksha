import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/accounts/accounts.dart';
import '../../../core/accounts/profile.dart';
import '../../../core/errors.dart';
import '../../../core/format.dart';
import '../../../core/messaging/avatars.dart';
import '../../../core/messaging/prefs.dart';
import '../../../core/messaging/presence.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../contacts/ui/address_text.dart';
import '../../contacts/ui/avatar_picker.dart';
import '../../contacts/ui/person_avatar.dart';
import '../../contacts/ui/status_menu.dart';
import 'color_dialog.dart';

/// The "Profile" settings section: status, name, birthday.
class ProfilePanel extends ConsumerWidget {
  const ProfilePanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final s = ref.watch(currentSessionProvider);
    if (s == null) return const SizedBox.shrink();
    final privacy = ref.watch(privacyProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            PersonAvatar(address: s.address, name: s.displayName, size: 80, dot: false),
            const AppGap.l(),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText.title(s.displayName, maxLines: 1),
                  AddressText(s.address),
                  const AppGap.s(),
                  _AvatarButtons(session: s),
                ],
              ),
            ),
          ],
        ),
        const AppGap.l(),
        if (privacy != null) ...[
          AppText.section(l.statusTitle),
          const AppGap.xs(),
          Align(
            alignment: Alignment.centerLeft,
            child: Builder(
              builder: (bctx) => AppStatusButton(
                dot: statusDot(privacy.status),
                label: statusLabel(privacy.status, l, feminine: ref.watch(feminineProvider)),
                onTap: () {
                  final box = bctx.findRenderObject()! as RenderBox;
                  pickStatus(context, ref, box.localToGlobal(box.size.bottomLeft(Offset.zero)));
                },
              ),
            ),
          ),
          const AppGap.xs(),
          AppText.caption(l.statusDescription),
          const AppGap.m(),
        ],
        AppSettingRow(
          title: l.profileName,
          description: s.displayName,
          control: AppButton(label: l.profileRename, onPressed: () => showRenameDialog(context, ref, s.displayName)),
        ),
        const _RealNameRow(),
        const _ColorRow(),
        const _GenderRow(),
        _BirthdayRow(session: s),
      ],
    );
  }
}

/// My photo, large, with buttons to change and remove it.
Future<void> showMyPhotoDialog(BuildContext context, Session me) => showAppDialog<void>(
  context,
  title: L10n.of(context).profilePhoto,
  width: 360,
  content: (_) => Column(
    children: [
      PersonAvatar(address: me.address, name: me.displayName, size: 200, dot: false),
      const AppGap.m(),
      _AvatarButtons(session: me),
    ],
  ),
);

/// "Change photo" and "Remove": everyone who can see the profile sees the
/// picture.
class _AvatarButtons extends ConsumerStatefulWidget {
  const _AvatarButtons({required this.session});

  final Session session;

  @override
  ConsumerState<_AvatarButtons> createState() => _AvatarButtonsState();
}

class _AvatarButtonsState extends ConsumerState<_AvatarButtons> {
  bool _busy = false;

  Future<void> _set(Uint8List? image) async {
    setState(() => _busy = true);
    try {
      await ref.read(setAvatarProvider)(widget.session, image);
    } catch (e) {
      if (mounted) showError(context, e);
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final has = ref.watch(personAvatarUriProvider(widget.session.address)) != null;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        AppButton(
          label: has ? l.profilePhotoChange : l.profilePhotoSet,
          onPressed: _busy
              ? null
              : () async {
                  final image = await pickAvatar(context, ref);
                  if (image != null) await _set(image);
                },
        ),
        if (has)
          AppButton(label: l.avatarRemove, variant: AppButtonVariant.ghost, onPressed: _busy ? null : () => _set(null)),
      ],
    );
  }
}

/// First and last name: found in search by them, the display name is always
/// shown.
class _RealNameRow extends ConsumerWidget {
  const _RealNameRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final p = ref.watch(myProfileProvider).value;
    final full = [p?.firstName ?? '', p?.lastName ?? ''].where((s) => s.isNotEmpty).join(' ');
    return AppSettingRow(
      title: l.profileRealName,
      description: full.isEmpty ? l.profileRealNameHint : full,
      control: AppButton(
        label: full.isEmpty ? l.profileBirthdaySet : l.profileBirthdayChange,
        onPressed: p == null ? null : () => _edit(context, ref, p),
      ),
    );
  }

  Future<void> _edit(BuildContext context, WidgetRef ref, MyProfile p) async {
    final l = L10n.of(context);
    final first = TextEditingController(text: p.firstName);
    final last = TextEditingController(text: p.lastName);
    final profile = ref.read(myProfileProvider.notifier);
    final v = await showAppDialog<(String, String)>(
      context,
      title: l.profileRealName,
      owned: [first, last],
      content: (_) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppText.muted(l.profileRealNameHint),
          const AppGap.m(),
          AppTextField(controller: first, label: l.profileFirstName, autofocus: true, maxLength: 40),
          const AppGap.m(),
          AppTextField(controller: last, label: l.profileLastName, maxLength: 40),
        ],
      ),
      actions: (ctx) => [
        AppButton(label: l.authCancel, variant: AppButtonVariant.ghost, onPressed: () => Navigator.of(ctx).pop()),
        AppButton(
          label: l.profileSave,
          variant: AppButtonVariant.primary,
          onPressed: () => Navigator.of(ctx).pop((first.text.trim(), last.text.trim())),
        ),
      ],
    );
    if (v == null) return;
    try {
      await profile.setRealName(v.$1, v.$2);
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }
}

/// Name colour, seen by everyone: in groups, channels and member lists.
class _ColorRow extends ConsumerWidget {
  const _ColorRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final s = ref.watch(currentSessionProvider);
    final p = ref.watch(myProfileProvider).value;
    final color = parseColorHex(p?.color ?? '') ?? avatarColor(s?.address ?? '');
    Future<void> save(Color? c) async {
      try {
        await ref.read(myProfileProvider.notifier).setColor(c == null ? null : colorHex(c));
      } catch (e) {
        if (context.mounted) showError(context, e);
      }
    }

    return AppSettingRow(
      title: l.profileColor,
      description: l.profileColorHint,
      control: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          if (p?.color != null)
            AppIconButton(icon: AppIcons.undo, tooltip: l.profileColorReset, onPressed: () => save(null)),
          AppColorSwatch(
            color: color,
            tooltip: l.profileColorPick,
            onTap: p == null
                ? null
                : () async {
                    final c = await pickColor(context, title: l.profileColor, current: color);
                    if (c != null) await save(c);
                  },
          ),
        ],
      ),
    );
  }
}

/// Gender: only I see it, some languages choose word endings by it.
class _GenderRow extends ConsumerWidget {
  const _GenderRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    return AppSettingRow(
      title: l.profileGender,
      description: l.profileGenderHint,
      control: SizedBox(
        width: 160,
        child: AppSelect<String>(
          value: ref.watch(clientPrefProvider(genderPref)) ?? '',
          options: [('', l.profileGenderNone), ('m', l.profileGenderMale), ('f', l.profileGenderFemale)],
          onChanged: (v) async {
            try {
              await ref.read(clientPrefProvider(genderPref).notifier).set(v.isEmpty ? null : v);
            } catch (e) {
              if (context.mounted) showError(context, e);
            }
          },
        ),
      ),
    );
  }
}

/// Birthday in the profile: everyone who can see the profile sees it; without
/// the year.
class _BirthdayRow extends ConsumerWidget {
  const _BirthdayRow({required this.session});

  final Session session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final value = ref.watch(birthdayProvider);
    return AppSettingRow(
      title: l.profileBirthday,
      description: switch (value) {
        AsyncData(value: final b?) => formatBirthday(b, l),
        AsyncData() => l.profileBirthdayNone,
        _ => l.profileBirthdayDescription,
      },
      control: AppButton(
        label: value.value == null ? l.profileBirthdaySet : l.profileBirthdayChange,
        onPressed: value.isLoading ? null : () => _edit(context, ref, value.value),
      ),
    );
  }

  Future<void> _edit(BuildContext context, WidgetRef ref, String? current) async {
    final l = L10n.of(context);
    final field = TextEditingController(text: current == null ? '' : birthdayInputText(current));
    String? error;
    StateSetter? rebuild;
    final result = await showAppDialog<(bool, String?)>(
      context,
      title: l.profileBirthday,
      owned: [field],
      content: (ctx) => StatefulBuilder(
        builder: (ctx, setState) {
          rebuild = setState;
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppText.muted(l.profileBirthdayDescription),
              const AppGap.m(),
              AppTextField(
                controller: field,
                label: l.profileBirthdayInput,
                hint: l.profileBirthdayHint,
                error: error,
                autofocus: true,
                onChanged: (_) => setState(() => error = null),
              ),
            ],
          );
        },
      ),
      actions: (ctx) => [
        if (current != null)
          AppButton(
            label: l.profileBirthdayRemove,
            variant: AppButtonVariant.ghost,
            onPressed: () => Navigator.of(ctx).pop((true, null)),
          ),
        AppButton(label: l.authCancel, variant: AppButtonVariant.ghost, onPressed: () => Navigator.of(ctx).pop()),
        AppButton(
          label: l.profileSave,
          onPressed: () {
            final v = parseBirthdayInput(field.text);
            if (v == null) {
              rebuild?.call(() => error = l.profileBirthdayInvalid);
              return;
            }
            Navigator.of(ctx).pop((true, v));
          },
        ),
      ],
    );
    if (result == null || result.$2 == current) return;
    try {
      await ref.read(birthdayFnsProvider).write(session, result.$2);
      ref.invalidate(birthdayProvider);
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }
}

/// Window for changing the name. The name is signed with the identity key and
/// goes to the server.
Future<void> showRenameDialog(BuildContext context, WidgetRef ref, String current) async {
  final l = L10n.of(context);
  final name = TextEditingController(text: current);
  final ok = await showAppDialog<bool>(
    context,
    title: l.profileRename,
    content: (ctx) => AppTextField(
      controller: name,
      label: l.profileName,
      autofocus: true,
      onSubmitted: (_) => Navigator.of(ctx).pop(true),
    ),
    actions: (ctx) => [
      AppButton(label: l.authCancel, variant: AppButtonVariant.ghost, onPressed: () => Navigator.of(ctx).pop(false)),
      AppButton(label: l.profileSave, onPressed: () => Navigator.of(ctx).pop(true)),
    ],
  );
  final value = name.text.trim();
  name.dispose();
  if (ok != true || value.isEmpty || value == current) return;
  try {
    await ref.read(accountsProvider.notifier).rename(value);
    if (context.mounted) showAppToast(context, l.profileRenamed, tone: AppStatusTone.success);
  } catch (e) {
    if (context.mounted) showError(context, e);
  }
}
