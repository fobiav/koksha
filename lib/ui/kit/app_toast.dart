import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_hover.dart';
import 'app_status.dart';

/// A short message at the bottom of the window that disappears by itself.
/// [onTap]: what a press does (such a message stays longer).
void showAppToast(BuildContext context, String text, {AppStatusTone tone = AppStatusTone.info, VoidCallback? onTap}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  late final OverlayEntry entry;
  late final Timer timer;
  void close() {
    timer.cancel();
    entry.remove();
  }

  entry = OverlayEntry(
    builder: (ctx) => Positioned(
      left: 0,
      right: 0,
      bottom: ctx.tokens.space.xxl,
      child: Center(
        child: Material(
          type: MaterialType.transparency,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: ctx.tokens.colors.surfaceRaised,
              borderRadius: BorderRadius.circular(ctx.tokens.radii.m),
            ),
            child: onTap == null
                ? AppStatus(tone: tone, text: text)
                : AppInk(
                    borderRadius: BorderRadius.circular(ctx.tokens.radii.m),
                    onTap: () {
                      close();
                      onTap();
                    },
                    child: AppStatus(tone: tone, text: text),
                  ),
          ),
        ),
      ),
    ),
  );
  overlay.insert(entry);
  timer = Timer(Duration(seconds: onTap == null ? 3 : 6), entry.remove);
}
