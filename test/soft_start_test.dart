import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart' as rtc;
import 'package:koksha/core/calls/soft_start.dart';

class _Track extends Fake implements rtc.MediaStreamTrack {}

void main() {
  testWidgets('the sound of a stream is silent at first and then rises', (tester) async {
    final soft = SoftStart();
    final track = _Track(), other = _Track();
    final heard = <double>[];
    soft.begin(track, () => heard.add(soft.of(track)));
    expect(soft.of(track), 0);
    expect(soft.of(other), 1);
    await tester.pump(SoftStart.silence - const Duration(milliseconds: 1));
    expect(heard, isEmpty);
    await tester.pump(const Duration(milliseconds: 1));
    for (var i = 0; i < 10; i++) {
      await tester.pump(SoftStart.step);
    }
    expect(heard.first, inExclusiveRange(0, 0.1));
    expect(heard, [...heard]..sort());
    expect(heard.last, 1);

    // Told about the same track again: it goes on.
    soft.begin(track, () => fail('nothing to change'));
    expect(soft.of(track), 1);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('nothing happens after the end of the call', (tester) async {
    final soft = SoftStart()..begin(_Track(), () => fail('the call is over'));
    soft.stop();
    await tester.pump(const Duration(seconds: 1));
  });
}
