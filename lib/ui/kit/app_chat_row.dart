import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_badge.dart';
import 'app_icon.dart';
import 'app_long_press.dart';
import 'middle.dart';

/// A row of the chat and server list: a 48 avatar, name and time, preview and
/// counter. The selected one is filled with the accent.
class AppChatRow extends StatefulWidget {
  const AppChatRow({
    super.key,
    required this.avatar,
    required this.title,
    required this.preview,
    this.previewLabel,
    this.titleIcon,
    this.accentTitle = false,
    this.time,
    this.ticks,
    this.mark,
    this.pinned = false,
    this.muted = false,
    this.unread = 0,
    this.markedUnread = false,
    this.selected = false,
    this.onTap,
    this.onMenu,
  });

  final Widget avatar;
  final String title;
  final String preview;

  /// A red mark before the text: "Draft:".
  final String? previewLabel;

  /// An icon before the name (group, lock of a secret chat).
  final IconData? titleIcon;

  /// The name in green: a secret chat.
  final bool accentTitle;
  final String? time;

  /// Ticks of the own last message.
  final IconData? ticks;

  /// A mark at the top right instead of time (the "crown" of an own server).
  final IconData? mark;
  final bool pinned;
  final bool muted;
  final int unread;
  final bool markedUnread;
  final bool selected;
  final VoidCallback? onTap;
  final void Function(Offset position)? onMenu;

  /// The size for [avatar]: it is drawn as it is, a scaled one would be blurred.
  static double avatarSize(BuildContext context) {
    final t = context.tokens;
    return t.compact ? (t.touch ? 44 : 38) : (t.touch ? 54 : 48);
  }

  @override
  State<AppChatRow> createState() => _AppChatRowState();
}

class _AppChatRowState extends State<AppChatRow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final w = widget;
    final t = context.tokens;
    final c = t.colors;
    final on = w.selected;
    final soft = on ? c.onAccent.withValues(alpha: 0.8) : c.textMuted;
    final faint = on ? c.onAccent : c.textFaint;
    final titleColor = on ? c.onAccent : (w.accentTitle ? c.success : c.textStrong);
    return MouseRegion(
      cursor: w.onTap != null ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AppLongPress(
        onMenu: w.onMenu,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: w.onTap,
          onTapDown: t.touch ? (_) => setState(() => _hover = true) : null,
          onTapUp: t.touch ? (_) => setState(() => _hover = false) : null,
          onTapCancel: t.touch ? () => setState(() => _hover = false) : null,
          onSecondaryTapUp: w.onMenu == null ? null : (d) => w.onMenu!(d.globalPosition),
          child: Container(
            height: t.compact ? t.tapHeight(48, 56) : t.tapHeight(64, 72),
            padding: EdgeInsets.symmetric(horizontal: t.touch ? 12 : 10),
            decoration: BoxDecoration(
              color: on ? c.rowActive : (_hover && w.onTap != null ? c.rowHover : c.rowHover.withValues(alpha: 0)),
              borderRadius: t.touch ? null : BorderRadius.circular(t.radii.m * 1.25),
            ),
            child: Row(
              children: [
                w.avatar,
                SizedBox(width: t.space.m),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(
                        children: [
                          if (w.titleIcon != null) ...[
                            Icon(
                              w.titleIcon,
                              size: 15,
                              color: on ? c.onAccent : (w.accentTitle ? c.success : c.textMuted),
                            ),
                            const SizedBox(width: 6),
                          ],
                          Expanded(
                            child: AppLine(
                              w.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.text.bodyStrong.copyWith(color: titleColor, height: 1.3),
                            ),
                          ),
                          if (w.muted) ...[const SizedBox(width: 4), Icon(AppIcons.muted, size: 13, color: faint)],
                          if (w.ticks != null) ...[
                            const SizedBox(width: 6),
                            Icon(w.ticks, size: 13, color: on ? c.onAccent : c.textMuted),
                          ],
                          if (w.time != null) ...[
                            const SizedBox(width: 5),
                            AppLine(w.time!, style: t.text.caption.copyWith(color: soft)),
                          ],
                          if (w.mark != null) ...[const SizedBox(width: 6), Icon(w.mark, size: 15, color: c.warning)],
                        ],
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: AppLifted(
                              style: (t.compact ? t.text.caption : t.text.muted).copyWith(color: soft),
                              child: Text.rich(
                                TextSpan(
                                  children: [
                                    if (w.previewLabel case final label?)
                                      TextSpan(
                                        text: '$label ',
                                        style: TextStyle(color: on ? c.onAccent : c.danger),
                                      ),
                                    TextSpan(text: w.preview),
                                  ],
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: (t.compact ? t.text.caption : t.text.muted).copyWith(color: soft),
                              ),
                            ),
                          ),
                          if (w.unread > 0 || w.markedUnread) ...[
                            const SizedBox(width: 6),
                            AppBadge(count: w.unread, muted: w.muted, inverted: on),
                          ] else if (w.pinned) ...[
                            const SizedBox(width: 6),
                            Transform.rotate(angle: 0.61, child: Icon(AppIcons.pin, size: 14, color: faint)),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
