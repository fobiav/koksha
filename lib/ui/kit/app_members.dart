import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_avatar.dart';
import 'app_hover.dart';
import 'app_icon.dart';
import 'middle.dart';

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

  /// Width of the strip.
  static const width = 60.0;

  /// Avatars; they answer to presses themselves.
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
    Widget member(Widget avatar, {bool faded = false}) => Opacity(opacity: faded ? 0.45 : 1, child: avatar);
    final items = <Widget>[
      if (onAdd case final add?)
        AppInk(
          color: c.surfaceRaised,
          circle: true,
          tooltip: addTooltip,
          onTap: add,
          child: const SizedBox.square(dimension: 36, child: AppIcon(AppIcons.add, tone: AppIconTone.muted)),
        ),
      AppHover(
        tooltip: countTooltip,
        borderRadius: BorderRadius.circular(t.radii.s),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        onTap: onExpand,
        child: AppLine('${online.length}', style: t.text.section),
      ),
      for (final a in online) member(a),
      if (offline.isNotEmpty) Container(width: 28, height: 2, color: c.border),
      for (final a in offline) member(a, faded: true),
    ];
    return Container(
      width: width,
      color: c.members,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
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
    final radius = BorderRadius.circular(t.radii.m);
    return Opacity(
      opacity: faded ? 0.45 : 1,
      child: AppInk(
        borderRadius: radius,
        onTap: onTap,
        onMenu: onMenu,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: t.space.s, vertical: t.space.xs),
          child: Row(
            spacing: t.space.s,
            children: [
              avatar,
              Expanded(
                child: AppLine(
                  name,
                  style: t.text.bodyStrong.copyWith(color: color == null ? null : nameColor(color!, t.colors)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (owner) AppIcon(AppIcons.owner, tone: AppIconTone.warning, size: t.sizes.iconS),
            ],
          ),
        ),
      ),
    );
  }
}
