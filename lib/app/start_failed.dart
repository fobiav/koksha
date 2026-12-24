import 'dart:io' show exit;

import 'package:material_ui/material_ui.dart';

import '../core/log.dart';
import '../l10n/l10n.dart';
import '../ui/kit/kit.dart';
import '../ui/theme/themes.dart';
import '../ui/theme/tokens.dart';

/// The app could not start: a window that says so instead of no window at all.
/// Uses neither the core nor the settings, they may be what has failed.
class StartFailedApp extends StatelessWidget {
  const StartFailedApp({super.key, required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: buildThemeData(tokensFor(AppThemeId.dark)),
    supportedLocales: L10n.supportedLocales,
    localizationsDelegates: L10n.localizationsDelegates,
    home: Material(
      type: MaterialType.transparency,
      child: _Failed(error: error),
    ),
  );
}

class _Failed extends StatelessWidget {
  const _Failed({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final t = context.tokens;
    return AppWelcomeBackground(
      child: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(t.space.xl),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: AppCard(
              padding: 28,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppText.title(l.startFailed),
                  const AppGap.m(),
                  AppText.muted(l.startFailedText(appLog.file?.path ?? 'koksha.log')),
                  const AppGap.m(),
                  AppText.caption('$error', maxLines: 8),
                  const AppGap.l(),
                  AppButton(label: l.close, variant: AppButtonVariant.primary, onPressed: () => exit(1)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
