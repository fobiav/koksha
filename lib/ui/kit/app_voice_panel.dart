import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_hover.dart';
import 'app_icon.dart';

/// A button in [AppVoicePanel].
class AppVoiceAction {
  const AppVoiceAction({required this.icon, required this.tooltip, required this.onPressed, this.on = false});

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final bool on;
}

/// The panel of the current call at the bottom of the side panel: state, where
/// the call is, camera, screen sharing, "hang up".
class AppVoicePanel extends StatelessWidget {
  const AppVoicePanel({
    super.key,
    required this.status,
    required this.place,
    required this.connected,
    required this.onOpen,
    required this.leaveTooltip,
    required this.onLeave,
    this.actions = const [],
    this.trailing,
  });

  final String status;
  final String place;
  final bool connected;
  final VoidCallback onOpen;
  final String leaveTooltip;
  final VoidCallback onLeave;
  final List<AppVoiceAction> actions;

  /// Before "hang up": ping.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    Widget button(IconData icon, String tooltip, VoidCallback onTap, {Color? bg, Color? fg, double? width}) {
      final radius = BorderRadius.circular(6);
      return Tooltip(
        message: tooltip,
        child: Material(
          color: bg ?? c.surfaceRaised,
          borderRadius: radius,
          child: AppInk(
            borderRadius: radius,
            onTap: onTap,
            child: SizedBox(
              width: width,
              height: 32,
              child: Icon(icon, size: 20, color: fg ?? c.text),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: c.panel,
        border: Border(top: BorderSide(color: c.border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: AppHover(
                  borderRadius: BorderRadius.circular(t.radii.s),
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onOpen,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          status,
                          style: t.text.label.copyWith(color: connected ? c.success : c.warning),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(place, style: t.text.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
                      ],
                    ),
                  ),
                ),
              ),
              ?trailing,
              const SizedBox(width: 8),
              button(AppIcons.callEnd, leaveTooltip, onLeave, bg: c.danger, fg: c.onAccent, width: 34),
            ],
          ),
          if (actions.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              spacing: 6,
              children: [
                for (final a in actions)
                  Expanded(
                    child: button(
                      a.icon,
                      a.tooltip,
                      a.onPressed,
                      bg: a.on ? c.success : null,
                      fg: a.on ? c.onAccent : null,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
