import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/format.dart';
import '../../../core/messaging/messaging.dart' show Person;
import '../../../core/platform.dart';
import '../../../core/settings/setting.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../../ui/theme/tokens.dart';
import '../../chats/state/chats_state.dart';
import '../../chats/ui/emoji_picker.dart';
import '../../chats/ui/texts.dart';
import '../../contacts/state/contacts_state.dart';
import '../../contacts/ui/person_avatar.dart';
import '../../settings/ui/color_dialog.dart';
import 'catalogue.dart';
import 'consent.dart';
import 'drawings_link.dart';
import 'extensions_held.dart';
import 'extensions_panel.dart';

/// Everything about one extension: its settings, chats, rights and journal.
class ExtensionPage extends ConsumerWidget {
  const ExtensionPage({super.key, required this.item, required this.onBack});

  final ExtensionItem item;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    void change(void Function(ExtensionsNotifier) run) {
      try {
        run(ref.read(extensionsProvider.notifier));
      } catch (e) {
        showError(context, e);
      }
    }

    return AppBack(
      onBack: onBack,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: AppButton(label: l.extBack, icon: AppIcons.back, onPressed: onBack),
          ),
          const AppGap.s(),
          ExtensionCard(item: item),
          const AppGap.s(),
          if (item.enabled) const ExtensionsHeld(),
          AppText.caption([l.extVersion(item.version), ?item.publisher].join(' · ')),
          if (item.enabled)
            AppCheckbox(
              value: item.toggleShown,
              label: isAndroid ? l.extShowSwitchPhone : l.extShowSwitch,
              description: l.extShowSwitchHint,
              onChanged: (on) => change((c) => c.showSwitch(item.id, on: on)),
            ),
          for (final f in item.fields)
            _Field(key: ValueKey(f.key), field: f, onChanged: (v) => change((c) => c.setValue(item.id, f.key, v))),
          if (item.id == microphoneExtension) ...[
            const AppGap.m(),
            AppText.muted(item.running ? l.rackIsThere : l.voiceExtOff),
            if (item.running) ...[
              const AppGap.s(),
              AppButtons(
                children: [
                  AppButton(
                    label: l.voiceFormerOpen,
                    icon: AppIcons.mic,
                    onPressed: () => AppNavPanel.go(context, SettingsSection.calls.name),
                  ),
                ],
              ),
            ],
          ],
          if (item.permissions.contains(ExtensionPermission.drawingsLocal)) ...[const AppGap.m(), const DrawingsLink()],
          if (item.worksInChats) ...[
            const AppGap.m(),
            AppText.section(l.extChats),
            const AppGap.s(),
            if (!item.leaksChats)
              AppCheckbox(
                value: item.allChats,
                label: l.extAllChats,
                onChanged: (on) => change((c) => c.setChats(item.id, all: on, chats: item.chats)),
              ),
            if (!item.allChats) ...[
              const AppGap.s(),
              Row(
                spacing: 12,
                children: [
                  AppButton(
                    label: l.extChooseChats,
                    icon: AppIcons.chat,
                    onPressed: () async {
                      final chats = await _pickChats(context, ref, item);
                      if (chats != null) change((c) => c.setChats(item.id, all: false, chats: chats));
                    },
                  ),
                  Expanded(child: AppText.muted(l.extChatsCount(item.chats.length))),
                ],
              ),
            ],
          ],
          const AppGap.l(),
          AppText.section(l.extRights),
          const AppGap.s(),
          ExtensionRights(item),
          const AppGap.l(),
          _Journal(item),
          if (item.origin != ExtensionOrigin.official) ...[
            const AppGap.l(),
            AppButtons(
              children: [
                if (item.origin == ExtensionOrigin.own)
                  AppButton(
                    label: l.extPublish,
                    icon: AppIcons.send,
                    onPressed: () => publishExtension(context, ref, item),
                  ),
                AppButton(
                  label: l.extRemove,
                  icon: AppIcons.delete,
                  variant: AppButtonVariant.danger,
                  onPressed: () async {
                    if (await confirmExtension(context, l.extRemove, l.extRemoveAsk(item.name))) {
                      change((c) => c.remove(item.id));
                    }
                  },
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

Future<List<String>?> _pickChats(BuildContext context, WidgetRef ref, ExtensionItem item) {
  final l = L10n.of(context);
  final rooms = ref.read(roomsProvider);
  final chosen = {...item.chats};
  final search = TextEditingController();
  return showAppDialog<List<String>>(
    context,
    owned: [search],
    title: l.extChats,
    content: (ctx) => StatefulBuilder(
      builder: (ctx, setState) {
        final q = search.text.trim().toLowerCase();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (item.leaksChats) ...[AppStatus(tone: AppStatusTone.warning, text: l.extPermLeak), const AppGap.s()],
            AppTextField(
              controller: search,
              hint: l.msgForwardSearch,
              search: true,
              autofocus: true,
              onChanged: (_) => setState(() {}),
            ),
            const AppGap.s(),
            for (final r in rooms)
              if (q.isEmpty || roomTitle(r, l).toLowerCase().contains(q))
                AppCheckbox(
                  value: chosen.contains(r.roomId),
                  label: roomTitle(r, l),
                  leading: RoomAvatar(room: r, title: roomTitle(r, l), size: 28, dot: false),
                  onChanged: (v) => setState(() => v ? chosen.add(r.roomId) : chosen.remove(r.roomId)),
                ),
          ],
        );
      },
    ),
    actions: (ctx) => [
      AppButton(label: l.commonCancel, variant: AppButtonVariant.ghost, onPressed: () => Navigator.of(ctx).pop()),
      AppButton(
        label: l.commonDone,
        variant: AppButtonVariant.primary,
        onPressed: () => Navigator.of(ctx).pop(chosen.toList()),
      ),
    ],
  );
}

/// A setting declared in the header of the extension.
class _Field extends ConsumerWidget {
  const _Field({super.key, required this.field, required this.onChanged});

  final ExtensionField field;
  final ValueChanged<Object?> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final value = jsonDecode(field.value);
    if (field.kind == ExtensionFieldKind.toggle) {
      return AppCheckbox(
        value: value == true,
        label: field.title,
        description: field.about,
        onChanged: (v) => onChanged(v),
      );
    }
    return AppSettingRow(
      title: field.title,
      description: field.about,
      control: switch (field.kind) {
        ExtensionFieldKind.emoji => AppButton(
          label: '$value'.isEmpty ? '…' : '$value',
          onPressed: () async {
            final emoji = await showAppDialog<String>(
              context,
              title: field.title,
              content: (ctx) => SizedBox(height: 360, child: EmojiPicker(onPicked: (e) => Navigator.of(ctx).pop(e))),
            );
            if (emoji != null) onChanged(emoji);
          },
        ),
        ExtensionFieldKind.color => Builder(
          builder: (context) {
            final color = parseColorHex('$value') ?? context.tokens.colors.accent;
            return AppColorSwatch(
              color: color,
              onTap: () async {
                final next = await pickColor(context, title: field.title, current: color);
                if (next != null) {
                  onChanged('#${(next.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}');
                }
              },
            );
          },
        ),
        ExtensionFieldKind.choice => SizedBox(
          width: 200,
          child: AppSelect<Object?>(
            value: value,
            options: [for (final o in field.options) (o.value, o.title)],
            onChanged: onChanged,
          ),
        ),
        ExtensionFieldKind.person => SizedBox(
          width: 200,
          child: AppSelect<Object?>(
            value: value,
            options: [
              (null, l.extAnyone),
              for (final p in ref.watch(contactsProvider).value?.contacts ?? const <Person>[])
                (p.address, p.displayName),
            ],
            onChanged: onChanged,
          ),
        ),
        ExtensionFieldKind.number when field.min != null && field.max != null && field.max! > field.min! => SizedBox(
          width: 200,
          child: AppSlider(
            value: (value as num).toDouble(),
            min: field.min!,
            max: field.max!,
            divisions: field.step == null || field.step! <= 0
                ? null
                : ((field.max! - field.min!) / field.step!).round().clamp(1, 1000),
            label: '$value',
            onChanged: onChanged,
          ),
        ),
        _ => SizedBox(
          width: 220,
          child: _TextValue(
            value: '$value',
            onDone: (v) => field.kind == ExtensionFieldKind.number
                ? (num.tryParse(v) == null ? null : onChanged(num.parse(v)))
                : onChanged(v),
          ),
        ),
      },
    );
  }
}

/// Saved as it is typed.
class _TextValue extends StatefulWidget {
  const _TextValue({required this.value, required this.onDone});

  final String value;
  final ValueChanged<String> onDone;

  @override
  State<_TextValue> createState() => _TextValueState();
}

class _TextValueState extends State<_TextValue> {
  late final _text = TextEditingController(text: widget.value);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppTextField(controller: _text, onChanged: widget.onDone, maxLength: 500);
}

/// What the extension has been doing; the texts of messages are not here.
class _Journal extends ConsumerStatefulWidget {
  const _Journal(this.item);

  final ExtensionItem item;

  @override
  ConsumerState<_Journal> createState() => _JournalState();
}

class _JournalState extends ConsumerState<_Journal> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final entries = _open
        ? ref.read(extensionsProvider.notifier).journal(widget.item.id).reversed.toList()
        : const <ExtensionJournalEntry>[];
    return AppFold(
      title: l.extJournal,
      open: _open,
      onToggle: () => setState(() => _open = !_open),
      children: [
        if (entries.isEmpty) AppText.muted(l.extJournalEmpty),
        for (final e in entries)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: AppText.caption('${formatTime(e.ts)}  ${_line(e, l)}'),
          ),
      ],
    );
  }

  static String _line(ExtensionJournalEntry e, L10n l) => switch (e.kind) {
    'fetch' => l.extJournalFetch(e.text),
    'send' => l.extJournalSend(e.text),
    'react' => l.extJournalReact(e.text),
    'error' => l.extJournalError(e.text),
    _ => e.text,
  };
}
