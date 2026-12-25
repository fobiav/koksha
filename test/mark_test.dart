import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/ui/kit/kit.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('the letter of the mark stands in the middle at every size', (tester) async {
    await tester.runAsync(() async {
      for (final size in [16, 18, 20, 22, 23, 24, 27, 32, 36, 45, 48, 64, 256]) {
        final codec = await ui.instantiateImageCodec(await markPng(size, color: const Color(0xFF000000)));
        final image = (await codec.getNextFrame()).image;
        final data = (await image.toByteData())!;
        bool white(int x, int y) => data.getUint8((y * size + x) * 4) > 100;
        final seen = [
          for (var y = 0; y < size; y++)
            for (var x = 0; x < size; x++)
              if (white(x, y)) (x, y),
        ];
        final xs = seen.map((p) => p.$1), ys = seen.map((p) => p.$2);
        int least(Iterable<int> all) => all.reduce((a, b) => a < b ? a : b);
        int most(Iterable<int> all) => all.reduce((a, b) => a > b ? a : b);
        expect(least(ys), size - 1 - most(ys), reason: '$size: as far from the top as from the bottom');
        final aside = least(xs) - (size - 1 - most(xs));
        expect(aside.abs(), lessThanOrEqualTo(1), reason: '$size: from the left and from the right');
      }
    });
  });
}
