import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/language.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../../ui/theme/tokens.dart';

/// The very first screen: the interface language. The system one is already
/// selected, so one press is enough.
class LanguageScreen extends ConsumerWidget {
  const LanguageScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final t = context.tokens;
    final current = ref.watch(localeProvider).languageCode;
    return AppWelcomeBackground(
      child: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(t.space.xl),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: AppCard(
              padding: 28,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(child: AppText.display(l.appName)),
                  AppText.muted(l.languagePick, align: TextAlign.center),
                  const AppGap.l(),
                  for (final x in languages)
                    AppListTile(
                      title: x.name,
                      dense: true,
                      selected: x.code == current,
                      onTap: () => previewLanguage(ref, x.code),
                    ),
                  const AppGap.l(),
                  AppButton(
                    label: l.languageContinue,
                    variant: AppButtonVariant.primary,
                    onPressed: () => chooseLanguage(ref, current),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
