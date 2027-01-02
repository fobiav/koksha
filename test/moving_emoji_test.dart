import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/ui/kit/kit.dart';
import 'package:koksha/ui/theme/themes.dart';
import 'package:lottie/lottie.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('every moving emoji can be read', () async {
    expect(File(movingEmojiAsset('❤️')).existsSync(), isTrue);
    expect(movingEmojiAsset('❤'), movingEmojiAsset('❤️'));
    expect(File(movingEmojiAsset('👍🏽')).existsSync(), isTrue);
    final files = Directory('assets/emoji/animated').listSync().whereType<File>().toList();
    expect(files, hasLength(720));
    for (final f in files) {
      final c = await LottieComposition.decodeGZip(f.readAsBytesSync());
      expect(c?.duration, greaterThan(Duration.zero), reason: f.path);
    }
  });

  testWidgets('an emoji without a moving picture stands still in the same place', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildThemeData(tokensFor(AppThemeId.dark)),
        home: const Center(child: AppBigEmoji.moving('🔥 🪑')),
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(const Duration(seconds: 1)));
    await tester.pump();
    expect(find.text('🪑'), findsOneWidget);
    expect(find.text('🔥'), findsNothing);
    expect(tester.getSize(find.byType(AppBigEmoji)).height, 48);
  });
}
