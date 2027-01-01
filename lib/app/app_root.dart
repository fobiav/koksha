import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/extensions/extensions.dart';
import '../core/feel/feel.dart';
import '../core/language.dart';
import '../core/platform.dart';
import '../core/settings/settings_registry.dart';
import '../core/settings/settings_store.dart';
import '../core/spell.dart';
import '../core/windows/windows.dart';
import '../features/extensions/ui/extension_layer.dart';
import '../l10n/l10n.dart';
import '../ui/kit/kit.dart';
import '../ui/theme/themes.dart';
import '../ui/theme/tokens.dart';
import 'window_frame.dart';

/// The root of one window: the theme from settings and the localization. Every
/// window (main, chat, stream) has its own, so menus, dialogs and hints appear
/// where they were opened.
class AppRoot extends ConsumerStatefulWidget {
  const AppRoot({super.key, required this.home, this.frame, this.title, this.scene = true});

  final Widget home;

  /// Own window frame; `null` means the system draws it.
  final WindowFrame? frame;

  /// Window title; `null` means the app name.
  final String? title;

  /// Whether the scene of a look is drawn here: windows of notifications and streams are seen through
  /// or taken by the picture.
  final bool scene;

  @override
  ConsumerState<AppRoot> createState() => _AppRootState();
}

class _AppRootState extends ConsumerState<AppRoot> {
  final _navigator = GlobalKey<NavigatorState>();
  final _home = GlobalKey();

  void _closeMenus() {
    ContextMenuController.removeAny();
    if (_navigator.currentState case final n?) closeAppMenus(n);
  }

  /// The chosen theme with the edits of the person and, over it, the look of an
  /// extension.
  AppTokens _tokens() {
    final look = ref.watch(extensionsProvider.select((s) => s.look));
    final own = ref.watch(customThemeProvider).applyTo(tokensFor(look?.base ?? watchSetting(ref, themeSetting)));
    final tokens = look?.theme.applyAsLook(own, decor: look.decor) ?? own;
    return tokens.copyWith(touch: isAndroid, decor: widget.scene ? null : tokens.decor.withoutScene());
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    navigatorKey: _navigator,
    onGenerateTitle: (context) => L10n.of(context).appName,
    debugShowCheckedModeBanner: false,
    // No smooth transition: while dragging sliders in the theme editor it would
    // rebuild the whole window every frame.
    themeAnimationDuration: Duration.zero,
    theme: buildThemeData(_tokens()),
    locale: ref.watch(localeProvider),
    supportedLocales: L10n.supportedLocales,
    localizationsDelegates: const [
      L10n.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    builder: (context, child) => AppScene(
      moving: widget.title == null ? const ExtensionBackLayer() : null,
      child: WindowFrameHost(
        frame: widget.frame,
        closeMenus: _closeMenus,
        inside: () => _home.currentContext,
        title: widget.title ?? L10n.of(context).appName,
        child: AppFeel(
          spec: ref.watch(feelProvider.select((f) => f?.spec)),
          voice: ref.watch(feelSoundsProvider),
          child: switch (ref.watch(spellingProvider)) {
            final s? => AppSpell(service: s.service, learn: s.learn, child: child ?? const SizedBox.shrink()),
            _ => child ?? const SizedBox.shrink(),
          },
        ),
      ),
    ),
    home: KeyedSubtree(key: _home, child: widget.home),
  );
}
