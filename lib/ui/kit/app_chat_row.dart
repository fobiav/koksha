import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_badge.dart';
import 'app_icon.dart';
import 'app_long_press.dart';
import 'middle.dart';

/// A row of the chat and server list: a 48 avatar, name and time, preview and
/// counter.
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
    return t.compact ? (t.touch ? 44 : 36) : (t.touch ? 52 : 48);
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
    final soft = on ? c.onRowActive.withValues(alpha: 0.8) : c.textMuted;
    final faint = on ? c.onRowActive : c.textFaint;
    final titleColor = on ? c.onRowActive : (w.accentTitle ? c.success : c.textStrong);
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
            height: t.compact ? (t.touch ? 56 : 48) : t.sizes.chat,
            padding: EdgeInsets.symmetric(horizontal: t.space.m),
            decoration: BoxDecoration(
              color: on ? c.rowActive : (_hover && w.onTap != null ? c.rowHover : c.rowHover.withValues(alpha: 0)),
              borderRadius: t.touch ? null : BorderRadius.circular(t.radii.m),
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
                              size: t.sizes.iconS,
                              color: on ? c.onRowActive : (w.accentTitle ? c.success : c.textMuted),
                            ),
                            SizedBox(width: t.space.xs),
                          ],
                          Expanded(
                            child: AppLine(
                              w.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.text.bodyStrong.copyWith(color: titleColor, height: 1.3),
                            ),
                          ),
                          if (w.muted) ...[
                            SizedBox(width: t.space.xs),
                            Icon(AppIcons.muted, size: t.sizes.iconS, color: faint),
                          ],
                          if (w.ticks != null) ...[
                            SizedBox(width: t.space.xs),
                            Icon(w.ticks, size: t.sizes.iconS, color: on ? c.onRowActive : c.textMuted),
                          ],
                          if (w.time != null) ...[
                            SizedBox(width: t.space.xs),
                            AppLine(w.time!, style: t.text.caption.copyWith(color: soft)),
                          ],
                          if (w.mark != null) ...[
                            SizedBox(width: t.space.xs),
                            Icon(w.mark, size: t.sizes.iconS, color: c.warning),
                          ],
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
                                        style: TextStyle(color: on ? c.onRowActive : c.danger),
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
                            SizedBox(width: t.space.s),
                            AppBadge(count: w.unread, muted: w.muted, inverted: on),
                          ] else if (w.pinned) ...[
                            SizedBox(width: t.space.s),
                            Icon(AppIcons.pin, size: t.sizes.iconS, color: faint),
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
