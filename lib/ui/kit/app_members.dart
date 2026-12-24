import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_avatar.dart';
import 'app_hover.dart';
import 'app_icon.dart';

/// A narrow strip of member avatars to the right of a channel: an "invite"
/// button, the number of those online, avatars; those offline are below the
/// line and pale.
class AppMembersRail extends StatelessWidget {
  const AppMembersRail({
    super.key,
    required this.online,
    required this.offline,
    required this.countTooltip,
    required this.onExpand,
    this.onAdd,
    this.addTooltip = '',
  });

  final List<Widget> online;
  final List<Widget> offline;
  final String countTooltip;
  final VoidCallback onExpand;
  final VoidCallback? onAdd;
  final String addTooltip;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    Widget member(Widget avatar, {bool faded = false}) => AppHover(
      circle: true,
      child: GestureDetector(
        onTap: onExpand,
        child: Opacity(opacity: faded ? 0.45 : 1, child: avatar),
      ),
    );
    final items = <Widget>[
      if (onAdd case final add?)
        Tooltip(
          message: addTooltip,
          child: Material(
            color: c.surfaceRaised,
            shape: const CircleBorder(),
            child: AppInk(
              circle: true,
              onTap: add,
              child: const SizedBox.square(dimension: 40, child: AppIcon(AppIcons.add, tone: AppIconTone.muted)),
            ),
          ),
        ),
      Tooltip(
        message: countTooltip,
        child: AppHover(
          borderRadius: BorderRadius.circular(t.radii.s),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
          child: GestureDetector(
            onTap: onExpand,
            child: Text('${online.length}', style: t.text.section),
          ),
        ),
      ),
      for (final a in online) member(a),
      if (offline.isNotEmpty) Container(width: 28, height: 2, color: c.border),
      for (final a in offline) member(a, faded: true),
    ];
    return Container(
      width: 60,
      color: c.members,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 6),
        itemBuilder: (_, i) => Center(child: items[i]),
      ),
    );
  }
}

/// A member row in the expanded list.
class AppMemberRow extends StatelessWidget {
  const AppMemberRow({
    super.key,
    required this.avatar,
    required this.name,
    required this.onTap,
    this.onMenu,
    this.color,
    this.owner = false,
    this.faded = false,
  });

  final Widget avatar;
  final String name;
  final Color? color;

  /// The owner has a crown on the right.
  final bool owner;

  /// Offline.
  final bool faded;
  final VoidCallback? onTap;
  final ValueChanged<Offset>? onMenu;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final radius = BorderRadius.circular(6);
    return Opacity(
      opacity: faded ? 0.45 : 1,
      child: Material(
        type: MaterialType.transparency,
        child: AppInk(
          borderRadius: radius,
          onTap: onTap,
          onSecondaryTapUp: onMenu == null ? null : (d) => onMenu!(d.globalPosition),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              spacing: 10,
              children: [
                avatar,
                Expanded(
                  child: Text(
                    name,
                    style: t.text.bodyStrong.copyWith(color: color == null ? null : nameColor(color!, t.colors)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (owner) const AppIcon(AppIcons.owner, tone: AppIconTone.warning, size: 14),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
