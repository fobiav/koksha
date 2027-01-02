import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/core/calls/card_screen.dart';
import 'package:koksha/core/calls/own_screen.dart';
import 'package:koksha/core/rust/bridge/api/video.dart' as bridge;
import 'package:livekit_client/livekit_client.dart' as lk;
import 'package:material_ui/material_ui.dart';

class _Card extends Fake implements CardScreen {
  final asked = <int>[];

  @override
  bridge.ScreenPreview? preview(int width) {
    asked.add(width);
    return bridge.ScreenPreview(width: 2, height: 1, rgba: Uint8List(8));
  }
}

class _Track extends Fake implements lk.LocalVideoTrack {
  _Track(this.mediaStreamTrack);

  @override
  final _Card mediaStreamTrack;
}

void main() {
  testWidgets('a screen captured by the card is shown in the size of its place', (tester) async {
    final card = _Card();
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(width: 400, height: 200, child: OwnScreen(track: _Track(card))),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 60));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump(const Duration(milliseconds: 60));
    expect(card.asked, isNotEmpty);
    expect(find.byType(RawImage), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}
