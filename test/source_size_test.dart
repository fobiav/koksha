import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/core/calls/source_size.dart';

void main() {
  testWidgets('a window opened on the full screen tells its size at once', (tester) async {
    Size? size = const Size(1280, 720);
    final told = <Size>[];
    final watch = SourceSize(() => size, told.add);
    await tester.pump(const Duration(seconds: 1));
    expect(told, isEmpty);
    size = const Size(2560, 1440);
    await tester.pump(SourceSize.step);
    expect(told, [const Size(2560, 1440)]);
    // Minimised or closed: the stream stays as it was.
    size = const Size(160, 28);
    await tester.pump(SourceSize.step);
    size = null;
    await tester.pump(SourceSize.step);
    expect(told, hasLength(1));
    watch.stop();
    size = const Size(1280, 720);
    await tester.pump(SourceSize.step);
    expect(told, hasLength(1));
  });
}
