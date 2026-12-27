// An invite to a server in a message: the person decides whether to join.

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors.dart';
import '../../../core/messaging/messaging.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../state/spaces_state.dart';
import 'space_dialogs.dart';

class SpaceInviteView extends ConsumerStatefulWidget {
  const SpaceInviteView({super.key, required this.invite, required this.item});

  final SpaceInviteCard invite;

  /// The message with the invite.
  final TimelineItem item;

  @override
  ConsumerState<SpaceInviteView> createState() => _SpaceInviteViewState();
}

class _SpaceInviteViewState extends ConsumerState<SpaceInviteView> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final i = widget.invite;
    final inside = ref.watch(spacesProvider.select((all) => all.any((s) => s.space.roomId == i.space)));
    return SizedBox(
      width: 280,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppText.caption(l.spaceInviteTitle),
          const AppGap.s(),
          Row(
            spacing: 8,
            children: [
              AppAvatar.square(name: i.name, seed: i.space),
              Expanded(child: AppText.title(i.name, maxLines: 2)),
            ],
          ),
          const AppGap.m(),
          if (inside)
            AppButton(label: l.spaceInviteOpen, onPressed: () => openSpace(ref, i.space))
          else
            Row(
              spacing: 8,
              children: [
                Expanded(
                  child: AppButton(
                    label: l.spaceJoinAction,
                    variant: AppButtonVariant.primary,
                    onPressed: _busy
                        ? null
                        : () => _run(
                            () => joinSpace(context, ref, SpaceCode(space: i.space, code: i.code, history: i.history)),
                          ),
                  ),
                ),
                // The message goes away, on all own devices.
                if (!widget.item.mine)
                  Expanded(
                    child: AppButton(
                      label: l.contactsDecline,
                      onPressed: _busy
                          ? null
                          : () =>
                                _run(() async => ref.read(clientProvider)?.dismissMessages(eventIds: [widget.item.id])),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
