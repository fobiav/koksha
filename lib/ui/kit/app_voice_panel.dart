import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_button.dart';
import 'app_frame.dart';
import 'app_hover.dart';
import 'app_icon.dart';
import 'app_icon_button.dart';
import 'app_strip.dart';
import 'middle.dart';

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
      final radius = BorderRadius.circular(t.radii.m);
      return AppInk(
        color: bg ?? c.surfaceRaised,
        borderRadius: radius,
        tooltip: tooltip,
        onTap: onTap,
        child: SizedBox(
          width: width,
          height: t.sizes.row,
          child: Icon(icon, size: t.sizes.iconM, color: fg ?? c.text),
        ),
      );
    }

    if (AppStrip.of(context)) {
      final size = t.sizes.row;
      return _Box(
        child: AppStripButtons(
          children: [
            button(AppIcons.call, '$status\n$place', onOpen, fg: connected ? c.success : c.warning, width: size),
            button(AppIcons.callEnd, leaveTooltip, onLeave, bg: c.danger, fg: c.onAccent, width: size),
            for (final a in actions)
              button(
                a.icon,
                a.tooltip,
                a.onPressed,
                bg: a.on ? c.success : null,
                fg: a.on ? c.onAccent : null,
                width: size,
              ),
          ],
        ),
      );
    }

    return _Box(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: _Place(status: status, place: place, color: connected ? c.success : c.warning, onOpen: onOpen),
              ),
              ?trailing,
              const SizedBox(width: 8),
              button(AppIcons.callEnd, leaveTooltip, onLeave, bg: c.danger, fg: c.onAccent, width: t.sizes.row),
            ],
          ),
          if (actions.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              spacing: 8,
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

/// The call goes on on another device of the person: where it is and a button to continue it here.
class AppVoiceJoinPanel extends StatelessWidget {
  const AppVoiceJoinPanel({
    super.key,
    required this.status,
    required this.place,
    required this.onOpen,
    required this.join,
    required this.onJoin,
  });

  final String status;
  final String place;
  final VoidCallback onOpen;
  final String join;
  final VoidCallback onJoin;

  @override
  Widget build(BuildContext context) => _Box(
    child: AppStrip.of(context)
        ? AppStripButtons(
            children: [AppIconButton(icon: AppIcons.call, tooltip: '$status\n$place\n$join', onPressed: onJoin)],
          )
        : Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              _Place(status: status, place: place, color: context.tokens.colors.success, onOpen: onOpen),
              AppButton(label: join, icon: AppIcons.call, variant: AppButtonVariant.success, onPressed: onJoin),
            ],
          ),
  );
}

class _Box extends StatelessWidget {
  const _Box({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens.colors;
    return AppFrame(
      place: AppFramePlace.voice,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: AppStrip.of(context) ? 0 : 8, vertical: 8),
        decoration: BoxDecoration(
          color: c.panel,
          border: Border(top: BorderSide(color: c.border)),
        ),
        child: child,
      ),
    );
  }
}

/// The state of the voice and the name of the call; a press on the name opens it.
class _Place extends StatefulWidget {
  const _Place({required this.status, required this.place, required this.color, required this.onOpen});

  final String status;
  final String place;
  final Color color;
  final VoidCallback onOpen;

  @override
  State<_Place> createState() => _PlaceState();
}

class _PlaceState extends State<_Place> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppLine(
          widget.status,
          style: t.text.label.copyWith(color: widget.color),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        AppHover(
          light: false,
          onTap: widget.onOpen,
          onHover: (on) => setState(() => _hover = on),
          child: AppLine(
            widget.place,
            style: t.text.caption.copyWith(
              color: _hover ? c.textStrong : null,
              decoration: _hover ? TextDecoration.underline : null,
              decorationColor: c.textStrong,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
