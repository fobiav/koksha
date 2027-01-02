import 'package:material_ui/material_ui.dart';

/// Square pictures over the whole width, at least three in a row.
class AppPhotoGrid extends StatelessWidget {
  const AppPhotoGrid({super.key, required this.children});

  final List<Widget> children;

  static const _side = 128.0, _gap = 4.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final columns = (box.maxWidth / _side).floor().clamp(3, 12);
      final side = (box.maxWidth - _gap * (columns - 1)) / columns;
      return Wrap(
        spacing: _gap,
        runSpacing: _gap,
        children: [
          for (final child in children)
            // A hair less: rounding must not push the last one to the next row.
            SizedBox.square(key: child.key, dimension: side - 0.01, child: child),
        ],
      );
    },
  );
}
