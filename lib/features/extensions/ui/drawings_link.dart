import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/calls/drawings_page.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../../ui/theme/tokens.dart';

/// The link for OBS with the drawings of viewers, how to put it there and whether it works.
class DrawingsLink extends ConsumerStatefulWidget {
  const DrawingsLink({super.key});

  @override
  ConsumerState<DrawingsLink> createState() => _DrawingsLinkState();
}

class _DrawingsLinkState extends ConsumerState<DrawingsLink> {
  /// The link that was copied last.
  String? _copied;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final colors = context.tokens.colors;
    final page = ref.watch(drawingsPageProvider);
    if (page == null) return AppText.muted(l.obsOff);
    final copied = _copied == page.link;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText.section(l.obsLink),
        const AppGap.s(),
        AppCard(child: AppText(page.link)),
        const AppGap.s(),
        AppButtons(
          children: [
            AppButton(
              label: copied ? l.obsCopied : l.obsCopy,
              icon: copied ? AppIcons.check : AppIcons.copy,
              variant: AppButtonVariant.primary,
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: page.link));
                if (mounted) setState(() => _copied = page.link);
              },
            ),
            AppButton(
              label: l.obsChange,
              icon: AppIcons.retry,
              onPressed: () => ref.read(drawingsPageProvider.notifier).change(),
            ),
          ],
        ),
        const AppGap.s(),
        if (page.served) AppText.caption(l.obsLinkHint) else AppStatus(tone: AppStatusTone.warning, text: l.obsBusy),
        const AppGap.l(),
        AppText.section(l.obsHow),
        const AppGap.s(),
        AppSteps([l.obsStep1, l.obsStep2, l.obsStep3]),
        const AppGap.m(),
        AppCard(
          child: Row(
            spacing: context.tokens.space.m,
            children: [
              AppDot(page.watched ? colors.success : colors.textFaint),
              Expanded(child: AppText(page.watched ? l.obsConnected : l.obsWaiting)),
            ],
          ),
        ),
      ],
    );
  }
}
