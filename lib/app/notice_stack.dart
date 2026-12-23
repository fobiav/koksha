import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/desktop/desktop.dart';
import '../core/notifications/notifications.dart';
import '../features/contacts/ui/person_avatar.dart';
import '../ui/kit/kit.dart';

/// Cards of messages from other chats, top right, newest first.
class NoticeStack extends ConsumerWidget {
  const NoticeStack({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(noticesProvider);
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        for (final n in list)
          AppNoticeCard(
            key: ValueKey(n.id),
            avatar: PersonAvatar(address: n.address, name: n.title, dot: false),
            title: n.title,
            text: n.text,
            onTap: () {
              ref.read(openNotifiedProvider)(n.payload);
              ref.read(desktopShellProvider)?.show();
            },
            onClose: () => ref.read(noticesProvider.notifier).remove(n.id),
          ),
      ],
    );
  }
}
