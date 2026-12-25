import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_hover.dart';
import 'app_icon.dart';
import 'app_text.dart';
import 'middle.dart';

/// A selectable tile with a picture and caption (screens and windows to share).
class AppPreviewTile extends StatelessWidget {
  const AppPreviewTile({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.image,
    this.icon = AppIcons.monitor,
    this.note,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  /// A picture (PNG/JPEG); without it [icon] is shown.
  final Uint8List? image;
  final IconData icon;

  /// Why there is no picture, under [icon].
  final String? note;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    return AppInk(
      borderRadius: BorderRadius.circular(t.radii.m),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        padding: EdgeInsets.all(t.space.xs),
        decoration: BoxDecoration(
          color: selected ? c.active : c.surfaceRaised,
          borderRadius: BorderRadius.circular(t.radii.m),
          border: Border.all(color: selected ? c.accent : c.border, width: selected ? 2 : 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(t.radii.s),
                child: ColoredBox(
                  color: c.background,
                  child: image != null && image!.isNotEmpty
                      ? Image.memory(image!, fit: BoxFit.contain, gaplessPlayback: true, cacheWidth: 480)
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [AppIcon(icon, size: 32), if (note case final note?) AppText.caption(note)],
                        ),
                ),
              ),
            ),
            SizedBox(height: t.space.xs),
            AppLine(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.text.caption.copyWith(color: selected ? c.textStrong : c.text),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tiles four in a row, as tall as their pictures and captions need.
class AppPreviewGrid extends StatelessWidget {
  const AppPreviewGrid({super.key, required this.children, this.bottom = 0});

  final List<AppPreviewTile> children;

  /// The space after the last row.
  final double bottom;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final gap = t.space.s;
    final caption = MediaQuery.textScalerOf(context).scale(t.text.caption.fontSize!) * t.text.caption.height!;
    // The frame of the chosen tile is the wider one.
    final edge = (t.space.xs + 2) * 2;
    return LayoutBuilder(
      builder: (context, space) {
        final width = (space.maxWidth - gap * 3) / 4;
        return GridView(
          padding: EdgeInsets.only(bottom: bottom),
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
            mainAxisSpacing: gap,
            crossAxisSpacing: gap,
            mainAxisExtent: ((width - edge + 2) * 9 / 16 + edge + t.space.xs + caption).ceilToDouble() + 1,
          ),
          children: children,
        );
      },
    );
  }
}
