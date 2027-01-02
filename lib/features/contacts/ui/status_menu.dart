import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/accounts/profile.dart';
import '../../../core/errors.dart';
import '../../../core/format.dart';
import '../../../core/messaging/messaging.dart';
import '../../../core/messaging/presence.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../../ui/theme/tokens.dart';

/// For how long a status may be chosen; `null`: until it is changed.
const _terms = [
  Duration(minutes: 15),
  Duration(hours: 1),
  Duration(hours: 8),
  Duration(hours: 24),
  Duration(days: 3),
  null,
];

String _termLabel(Duration? term, L10n l) => switch (term?.inMinutes) {
  15 => l.statusFor15Minutes,
  60 => l.statusFor1Hour,
  480 => l.statusFor8Hours,
  1440 => l.statusFor24Hours,
  null => l.statusForever,
  _ => l.statusFor3Days,
};

typedef _Choice = ({UserStatus status, Duration? term});

/// The menu for choosing the own status, the same in the side menu, at the
/// bottom of the "Servers" tab and in the profile; on a phone a sheet from the bottom.
Future<void> pickStatus(BuildContext context, WidgetRef ref, Offset at, {double maxWidth = 320}) async {
  final l = L10n.of(context);
  final now = ref.read(privacyProvider);
  if (now == null) return;
  final feminine = ref.read(feminineProvider);
  final until = now.statusUntil?.toInt();
  AppMenuItem<_Choice> item(UserStatus s) {
    final note = switch (s) {
      UserStatus.online => null,
      UserStatus.busy => l.statusBusyNote,
      UserStatus.dnd => l.statusDndNote,
      UserStatus.invisible => l.statusInvisibleNote,
    };
    final chosen = s == now.status;
    return AppMenuItem(
      (status: s, term: null),
      statusLabel(s, l, feminine: feminine),
      dot: presenceColor(statusDot(s), context.tokens.colors),
      note: chosen && until != null ? '$note\n${l.statusUntil(formatWhen(until, l))}' : note,
      selected: chosen,
      more: s == UserStatus.online
          ? const []
          : [for (final term in _terms) AppMenuItem((status: s, term: term), _termLabel(term, l))],
    );
  }

  final items = [
    item(UserStatus.online),
    const AppMenuItem<_Choice>.divider(),
    item(UserStatus.busy),
    item(UserStatus.dnd),
    item(UserStatus.invisible),
  ];
  final v = context.tokens.touch
      ? await showAppSheetMenu<_Choice>(context, title: l.statusTitle, items: items)
      : await showAppMenu<_Choice>(context, at, items, maxWidth: maxWidth);
  if (v == null || (v.status == now.status && v.term == null && until == null)) return;
  final term = v.term;
  try {
    await savePrivacy(ref, status: v.status, until: term == null ? null : DateTime.now().add(term));
  } catch (e) {
    if (context.mounted) showError(context, e);
  }
}
