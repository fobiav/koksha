import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// Keeps the whole app, with its dialogs and menus, clear of the status bar, the
/// navigation bar, the camera cutout and the keyboard of a phone. The screens
/// inside know nothing about them.
class AppSafeFrame extends StatelessWidget {
  const AppSafeFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final color = context.tokens.colors.surface;
    final dark = ThemeData.estimateBrightnessForColor(color) == Brightness.dark;
    final insets = media.viewPadding.copyWith(
      // The keyboard covers the navigation bar.
      bottom: media.viewInsets.bottom > media.viewPadding.bottom ? media.viewInsets.bottom : null,
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(
        statusBarColor: const Color(0x00000000),
        systemNavigationBarColor: color,
        systemNavigationBarIconBrightness: dark ? Brightness.light : Brightness.dark,
      ),
      child: ColoredBox(
        color: color,
        child: Padding(
          padding: insets,
          child: MediaQuery(
            data: media.copyWith(
              size: insets.deflateSize(media.size),
              padding: EdgeInsets.zero,
              viewPadding: EdgeInsets.zero,
              viewInsets: EdgeInsets.zero,
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
