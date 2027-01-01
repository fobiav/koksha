import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_avatar.dart';
import 'app_hover.dart';
import 'app_icon.dart';
import 'app_idle.dart';
import 'app_menu_area.dart';
import 'app_quality_bars.dart';
import 'app_text.dart';
import 'middle.dart';

/// A button on a call tile (seen on hover).
class AppTileTool {
  const AppTileTool({required this.icon, required this.tooltip, required this.onPressed, this.active = false})
    : onMenu = null;

  /// Opens a menu under itself.
  const AppTileTool.menu({required this.icon, required this.tooltip, required this.onMenu})
    : onPressed = null,
      active = false;

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final void Function(Offset at)? onMenu;
  final bool active;
}

/// How many watch a stream; a press ([onMenu]) tells who.
class AppTileViewers {
  const AppTileViewers({required this.count, required this.tooltip, required this.onMenu});

  final int count;
  final String tooltip;
  final void Function(Offset at) onMenu;
}

/// A call participant tile: video (or avatar), name, "speaking", "microphone
/// off", buttons at the top right.
class AppVideoTile extends StatefulWidget {
  const AppVideoTile({
    super.key,
    required this.name,
    required this.seed,
    this.image,
    this.video,
    this.speaking = false,
    this.muted = false,
    this.icon,
    this.onTap,
    this.onDoubleTap,
    this.onMenu,
    this.action,
    this.tools = const [],
    this.viewers,
    this.small = false,
    this.edge = false,
    this.top = 0,
    this.around,
    this.note,
    this.panel,
    this.quality,
    this.qualityHint,
    this.bottom,
  });

  final String name;
  final String seed;

  /// The person's picture on the avatar.
  final ImageProvider? image;

  /// The participant's video; without it the avatar is shown.
  final Widget? video;
  final bool speaking;
  final bool muted;

  /// An icon before the name (for example, "screen sharing").
  final IconData? icon;

  /// A press on the tile (expand); without it a press opens [onMenu].
  final VoidCallback? onTap;

  /// A double press (full screen).
  final VoidCallback? onDoubleTap;

  /// Menu by the right button or a long press (volume and so on).
  final void Function(Offset position)? onMenu;

  /// Content in the centre of the tile instead of the avatar (for example,
  /// "Watch").
  final Widget? action;

  final List<AppTileTool> tools;

  /// In the top right corner, seen always.
  final AppTileViewers? viewers;

  /// What to draw around the avatar (the equalizer of the stream sound).
  final Widget Function(Widget avatar)? around;

  /// A mark at the top of the tile ("Shares sound only").
  final String? note;

  /// Numbers over the picture under the note; they let the mouse through.
  final Widget? panel;

  /// The person's connection quality, bars out of three; `null` to hide.
  final int? quality;
  final String? qualityHint;

  /// A panel at the bottom centre (call buttons in full screen); seen on hover.
  final Widget? bottom;

  /// A tile in the strip under the expanded one.
  final bool small;

  /// Fills the stage up to its edges: no rounded corners, everything over the
  /// picture hides together with the controls of the stage.
  final bool edge;

  /// What covers the top of the tile (the title over the stage).
  final double top;

  @override
  State<AppVideoTile> createState() => _AppVideoTileState();
}

/// Why a tile has no picture, and what to do about it ([AppVideoTile.action]).
class AppTileMessage extends StatelessWidget {
  const AppTileMessage({super.key, required this.icon, required this.title, required this.text, required this.action});

  final IconData icon;
  final String title;
  final String text;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    // A low tile: smaller, but whole.
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Padding(
        padding: EdgeInsets.all(t.space.l),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: t.space.s,
          children: [
            AppIcon(icon, tone: AppIconTone.muted, size: 24),
            AppText(title, style: AppTextStyle.bodyStrong),
            AppText.muted(text, align: TextAlign.center),
            SizedBox(height: t.space.xs),
            action,
          ],
        ),
      ),
    );
  }
}

/// Names and buttons lie over a picture of any colour.
const _onStage = Color(0xFFFFFFFF);
const _shade = Color(0xAA000000);

class _AppVideoTileState extends State<AppVideoTile> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final w = widget;
    final radius = w.edge ? BorderRadius.zero : BorderRadius.circular(t.radii.l);
    final shown = AppIdle.shownOf(context);
    // Over the buttons of the stage the mouse is still at its large picture.
    final hover = (w.edge ? AppIdle.insideOf(context) ?? _hover : _hover) && shown;
    final gap = w.small ? 4.0 : 8.0;
    final tile = Container(
      decoration: BoxDecoration(color: w.video == null ? c.stageTile : const Color(0xFF000000), borderRadius: radius),
      foregroundDecoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(color: c.success.withValues(alpha: w.speaking ? 1 : 0), width: 3),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Under the buttons: a press on a button is only about the button.
          AppMenuArea(
            onMenu: w.onMenu,
            child: GestureDetector(
              onTap: w.onTap,
              onTapUp: w.onTap != null || w.onMenu == null || w.video != null || w.action != null
                  ? null
                  : (d) => w.onMenu!(d.globalPosition),
              onDoubleTap: w.onDoubleTap,
              behavior: HitTestBehavior.opaque,
              child:
                  w.video ??
                  Center(
                    child:
                        w.action ??
                        LayoutBuilder(
                          builder: (context, box) {
                            final side = box.biggest.shortestSide;
                            // A stream is not a person: its icon.
                            if (w.icon case final icon? when w.around == null) {
                              return Icon(
                                icon,
                                size: (side * 0.3 / 8).floorToDouble().clamp(3, 7) * 8,
                                color: c.textMuted,
                              );
                            }
                            final avatar = AppAvatar(
                              name: w.name,
                              seed: w.seed,
                              image: w.image,
                              // In large steps: while the window is resized a size that changes a
                              // little every time makes the letter tremble.
                              size: (side * 0.46 / 8).floorToDouble().clamp(3, 10) * 8,
                            );
                            return w.around?.call(avatar) ?? avatar;
                          },
                        ),
                  ),
            ),
          ),
          if (w.video != null && w.action != null) Center(child: w.action),
          Positioned(
            left: gap,
            right: gap,
            top: 0,
            bottom: gap,
            child: IgnorePointer(
              child: LayoutBuilder(
                // In a narrow stage the buttons lie here: the name is above them.
                builder: (context, box) => Container(
                  alignment: Alignment.bottomLeft,
                  // scale: the height of the buttons with their gap
                  padding: EdgeInsets.only(bottom: w.edge && w.bottom == null && box.maxWidth < 760 ? 64 : 0),
                  child: _fading(
                    shown || !w.edge,
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: w.small ? 4 : 8, vertical: w.small ? 2 : 4),
                      decoration: BoxDecoration(color: _shade, borderRadius: BorderRadius.circular(t.radii.s)),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 4,
                        children: [
                          if (w.icon != null) Icon(w.icon, size: t.sizes.iconS, color: _onStage),
                          Flexible(
                            child: AppLine(
                              w.name,
                              style: t.text.caption.copyWith(color: _onStage),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (w.muted) Icon(AppIcons.micOff, size: t.sizes.iconS, color: c.danger),
                          if (w.quality case final q?)
                            AppQualityBars(level: q, tooltip: w.qualityHint, idle: _onStage.withValues(alpha: 0.35)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if ((w.note != null || w.panel != null) && !w.small)
            Positioned(
              left: gap,
              top: gap + w.top,
              // Above the name.
              bottom: 48,
              child: IgnorePointer(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 8,
                  children: [
                    if (w.note case final note?)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(color: _shade, borderRadius: BorderRadius.circular(t.radii.s)),
                        child: AppLine(note, style: t.text.caption.copyWith(color: _onStage)),
                      ),
                    // A low tile: smaller, but whole.
                    if (w.panel case final panel?)
                      Flexible(
                        child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.topLeft, child: panel),
                      ),
                  ],
                ),
              ),
            ),
          if (w.bottom != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 16,
              child: IgnorePointer(
                ignoring: !hover,
                child: _fading(hover, Center(child: w.bottom)),
              ),
            ),
          if (w.tools.isNotEmpty || w.viewers != null)
            Positioned(
              right: gap,
              top: gap + w.top,
              child: Row(
                spacing: 4,
                children: [
                  if (w.tools.isNotEmpty)
                    _fading(
                      hover,
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(color: _shade, borderRadius: BorderRadius.circular(t.radii.l)),
                        child: Row(spacing: 4, children: [for (final x in w.tools) _tool(x)]),
                      ),
                    ),
                  if (w.viewers case final viewers?) _fading(shown || !w.edge, _viewers(viewers)),
                ],
              ),
            ),
        ],
      ),
    );
    return MouseRegion(
      cursor: w.onTap != null || (w.onMenu != null && w.video == null && w.action == null)
          ? SystemMouseCursors.click
          : MouseCursor.defer,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: tile,
    );
  }

  Widget _fading(bool on, Widget child) =>
      AnimatedOpacity(duration: const Duration(milliseconds: 150), opacity: on ? 1 : 0, child: child);

  Widget _viewers(AppTileViewers x) => Builder(
    builder: (context) => AppInk(
      color: _shade,
      borderRadius: BorderRadius.circular(context.tokens.radii.m),
      tooltip: x.tooltip,
      onTap: () => x.onMenu(_under(context)),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: widget.small ? 4 : 8, vertical: widget.small ? 2 : 8),
        child: Row(
          spacing: 4,
          children: [
            Icon(AppIcons.viewers, size: context.tokens.sizes.iconS, color: _onStage),
            AppLine('${x.count}', style: context.tokens.text.caption.copyWith(color: _onStage)),
          ],
        ),
      ),
    ),
  );

  static Offset _under(BuildContext context) {
    final box = context.findRenderObject()! as RenderBox;
    return box.localToGlobal(Offset(0, box.size.height + 4));
  }

  Widget _tool(AppTileTool x) => Builder(builder: (context) => _toolButton(context, x));

  Widget _toolButton(BuildContext context, AppTileTool x) => AppInk(
    borderRadius: BorderRadius.circular(context.tokens.radii.m),
    tooltip: x.tooltip,
    onTap: switch (x.onMenu) {
      final menu? => () => menu(_under(context)),
      null => x.onPressed,
    },
    child: SizedBox.square(
      dimension: 28,
      child: Icon(
        x.icon,
        size: 16,
        color: x.active
            ? context.tokens.colors.accent
            : _onStage.withValues(alpha: x.onPressed == null && x.onMenu == null ? 0.5 : 1),
      ),
    ),
  );
}
