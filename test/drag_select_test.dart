import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/ui/kit/app_drag_select.dart';
import 'package:koksha/ui/kit/app_square_video.dart';
import 'package:koksha/ui/kit/app_voice.dart';

import 'support/fake_client.dart';

void main() {
  testWidgets('winding a voice or a video message does not select messages', (tester) async {
    final picked = <Set<String>>[], wound = <Object>[];
    final list = ScrollController();
    addTearDown(list.dispose);
    await pumpWithClient(
      tester,
      FakeClient(),
      AppDragSelect(
        ids: const ['voice', 'video', 'empty'],
        selected: const {},
        onChanged: picked.add,
        controller: list,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppDragItem(
              id: 'voice',
              child: AppVoiceMessage(
                playing: true,
                position: Duration.zero,
                duration: const Duration(seconds: 10),
                levels: null,
                onToggle: () {},
                onSeek: wound.add,
                playTooltip: '',
                pauseTooltip: '',
                words: const AppVoiceWords(label: 'text', onPressed: null),
              ),
            ),
            AppDragItem(
              id: 'video',
              child: AppSquareVideo(side: 200, picture: null, progress: 0, onSeek: wound.add),
            ),
            const AppDragItem(id: 'empty', child: SizedBox(width: 400, height: 100)),
          ],
        ),
      ),
    );
    Future<void> drag(Offset from) async {
      final mouse = await tester.startGesture(from, kind: PointerDeviceKind.mouse);
      for (var i = 0; i < 5; i++) {
        await mouse.moveBy(const Offset(10, 0));
        await tester.pump(const Duration(milliseconds: 50));
      }
      await mouse.up();
      await tester.pump();
    }

    final wave = find.descendant(of: find.byType(AppVoiceMessage), matching: find.byType(LayoutBuilder)).first;
    await drag(tester.getCenter(wave));
    expect(wound.whereType<Duration>(), isNotEmpty);
    await drag(tester.getTopLeft(find.byType(AppSquareVideo)) + const Offset(120, 8));
    expect(wound.whereType<double>(), isNotEmpty);
    expect(picked, isEmpty);

    await drag(tester.getCenter(find.byType(SizedBox).last));
    expect(picked.last, {'empty'});
  });
}
