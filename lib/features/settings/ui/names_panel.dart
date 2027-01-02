import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/accounts/accounts.dart';
import '../../../core/accounts/profile.dart';
import '../../../core/errors.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../chats/ui/emoji_picker.dart';
import '../../contacts/ui/person_avatar.dart';

/// Nickname, first and last name and how others see them.
class NamesPanel extends ConsumerStatefulWidget {
  const NamesPanel({super.key, required this.session});

  final Session session;

  @override
  ConsumerState<NamesPanel> createState() => _NamesPanelState();
}

class _NamesPanelState extends ConsumerState<NamesPanel> {
  bool _busy = false;

  Future<void> _save(Names names) async {
    setState(() => _busy = true);
    try {
      await ref.read(myProfileProvider.notifier).setNames(names);
    } catch (e) {
      if (mounted) showError(context, e);
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _nickname(Names now) async {
    final nickname = await _showNicknameDialog(context, now.nickname);
    if (nickname != null && nickname != now.nickname) await _save(now._with(nickname: nickname));
  }

  Future<void> _realName(Names now) async {
    final v = await _showRealNameDialog(context, now);
    if (v != null) await _save(now._with(first: v.$1, last: v.$2));
  }

  /// Nothing to show yet: ask for the name first.
  Future<void> _show(Names now, bool on) async {
    if (!on) return _save(now._with(style: NameStyle.nickname));
    var next = now._with(style: NameStyle.between);
    if (now._full.isEmpty) {
      final v = await _showRealNameDialog(context, now);
      if (v == null) return;
      next = next._with(first: v.$1, last: v.$2);
      if (next._full.isEmpty) return;
    }
    await _save(next);
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final names = ref.watch(myProfileProvider).value?.names;
    final compose = ref.read(profileFnsProvider).compose;
    final ready = names != null && !_busy;
    final shown = names != null && names.style != NameStyle.nickname;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSettingRow(
          title: l.profileNickname,
          description: names?.nickname ?? widget.session.displayName,
          control: AppButton(label: l.profileBirthdayChange, onPressed: ready ? () => _nickname(names) : null),
        ),
        AppSettingRow(
          title: l.profileRealName,
          description: switch (names) {
            null => '',
            Names(_full: '') => l.profileRealNameHint,
            _ => names._full,
          },
          control: AppButton(
            label: names == null || names._full.isEmpty ? l.profileBirthdaySet : l.profileBirthdayChange,
            onPressed: ready ? () => _realName(names) : null,
          ),
        ),
        AppCheckbox(
          value: shown,
          label: l.profileShowRealName,
          description: l.profileShowRealNameHint,
          onChanged: ready ? (on) => _show(names, on) : null,
        ),
        if (shown) ...[
          AppText.section(l.profileNameLook),
          const AppGap.xs(),
          // Every option is written the way it will look.
          AppSelect<NameStyle>(
            value: names.style,
            options: [
              for (final s in NameStyle.values)
                if (s != NameStyle.nickname) (s, compose(names._with(style: s))),
            ],
            onChanged: ready ? (s) => _save(names._with(style: s)) : null,
          ),
          const AppGap.s(),
          AppText.caption(l.profileNamePreview),
          AppListTile(
            leading: PersonAvatar(address: widget.session.address, name: compose(names), size: 40, dot: false),
            title: compose(names),
            subtitle: widget.session.address,
          ),
          const AppGap.m(),
        ],
      ],
    );
  }
}

extension on Names {
  String get _full => '$first $last'.trim();

  Names _with({String? nickname, String? first, String? last, NameStyle? style}) => Names(
    nickname: nickname ?? this.nickname,
    first: first ?? this.first,
    last: last ?? this.last,
    style: style ?? this.style,
  );
}

Future<(String, String)?> _showRealNameDialog(BuildContext context, Names now) {
  final l = L10n.of(context);
  final first = TextEditingController(text: now.first);
  final last = TextEditingController(text: now.last);
  return showAppDialog<(String, String)>(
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
}

/// The nickname with an emoji picker; `null` if cancelled or empty.
Future<String?> _showNicknameDialog(BuildContext context, String current) async {
  final l = L10n.of(context);
  final name = TextEditingController(text: current);
  var emoji = false;
  final value = await showAppDialog<String>(
    context,
    title: l.profileNickname,
    owned: [name],
    content: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: AppTextField(
                  controller: name,
                  hint: l.profileNickname,
                  autofocus: true,
                  maxLength: 40,
                  onSubmitted: (v) => Navigator.of(ctx).pop(v.trim()),
                ),
              ),
              const AppGap.s(),
              AppIconButton(
                icon: AppIcons.emoji,
                tooltip: l.profileNicknameEmoji,
                active: emoji,
                onPressed: () => setState(() => emoji = !emoji),
              ),
            ],
          ),
          if (emoji) ...[
            const AppGap.m(),
            SizedBox(height: 300, child: EmojiPicker(onPicked: (e) => _insert(name, e))),
          ],
        ],
      ),
    ),
    actions: (ctx) => [
      AppButton(label: l.authCancel, variant: AppButtonVariant.ghost, onPressed: () => Navigator.of(ctx).pop()),
      AppButton(
        label: l.profileSave,
        variant: AppButtonVariant.primary,
        onPressed: () => Navigator.of(ctx).pop(name.text.trim()),
      ),
    ],
  );
  return value == null || value.isEmpty ? null : value;
}

/// Put [text] where the cursor is.
void _insert(TextEditingController field, String text) {
  final at = field.selection.isValid ? field.selection : TextSelection.collapsed(offset: field.text.length);
  final next = field.text.replaceRange(at.start, at.end, text);
  if (next.characters.length > 40) return;
  field.value = TextEditingValue(
    text: next,
    selection: TextSelection.collapsed(offset: at.start + text.length),
  );
}
