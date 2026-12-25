import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/core/windows/window_seen.dart';

class _Video extends StatefulWidget {
  const _Video(this.told);

  final List<bool> told;

  @override
  State<_Video> createState() => _VideoState();
}

class _VideoState extends State<_Video> with WindowSeen {
  @override
  void onWindowSeen(bool seen) => widget.told.add(seen);

  @override
  Widget build(BuildContext context) => const SizedBox();
}

void main() {
  testWidgets('a video is told once when its window is hidden and once when it is back', (tester) async {
    var seen = true;
    final asked = WindowSeen.seenAt;
    WindowSeen.seenAt = (_) => seen;
    addTearDown(() => WindowSeen.seenAt = asked);
    final told = <bool>[];
    await tester.pumpWidget(_Video(told));
    await tester.pump(const Duration(seconds: 1));
    expect(told, isEmpty);

    seen = false;
    await tester.pump(const Duration(seconds: 1));
    expect(told, [false]);
    seen = true;
    await tester.pump(const Duration(seconds: 1));
    expect(told, [false, true]);

    // Gone from the screen: nobody asks any more.
    await tester.pumpWidget(const SizedBox());
    seen = false;
    await tester.pump(const Duration(seconds: 1));
    expect(told, [false, true]);
  });
}
