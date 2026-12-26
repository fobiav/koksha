import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/core/calls/calls.dart';
import 'package:koksha/features/calls/ui/stream_lag_panel.dart';
import 'package:koksha/l10n/l10n.dart';
import 'package:koksha/ui/kit/kit.dart';
import 'package:koksha/ui/theme/themes.dart';
import 'package:material_ui/material_ui.dart';

const _who = 'bob@example.org|B';

void main() {
  Future<void> show(WidgetTester tester, StreamLag lag, {String? controlling}) => tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        streamLagProvider.overrideWith((_, _) => Stream.value(lag)),
        activeCallProvider.overrideWithBuild((_, _) => null),
        remoteControlProvider.overrideWithBuild((_, _) => RemoteControlState(controlling: controlling)),
      ],
      child: MaterialApp(
        theme: buildThemeData(tokensFor(AppThemeId.dark)),
        localizationsDelegates: L10n.localizationsDelegates,
        home: const Align(
          alignment: Alignment.topLeft,
          child: StreamLagPanel(identity: _who),
        ),
      ),
    ),
  );

  const steps = {
    LagStep.encoding: 7.0,
    LagStep.queue: 3.0,
    LagStep.way: 10.0,
    LagStep.buffer: 34.0,
    LagStep.decoding: 3.0,
  };

  List<AppLagGroup> groups(WidgetTester tester) => tester.widget<AppLagPanel>(find.byType(AppLagPanel)).groups;

  testWidgets('the longest step is marked, the whole is the sum', (tester) async {
    await show(tester, const StreamLag(steps: steps, whole: true, direct: true, input: 10));
    await tester.pump();
    final stream = groups(tester).first;
    expect(stream.value, '≈ 57 ms');
    expect(stream.rows, hasLength(LagStep.values.length));
    expect([for (final r in stream.rows) r.hot], [false, false, false, true, false]);
    expect(groups(tester), hasLength(2));
    expect(find.textContaining('older version'), findsNothing);
  });

  testWidgets('who controls the screen also sees the way of the input', (tester) async {
    await show(
      tester,
      const StreamLag(steps: steps, whole: true, input: 15, doing: 2, inputLost: 4),
      controlling: _who,
    );
    await tester.pump();
    final control = groups(tester)[1];
    expect(control.value, '≈ 74 ms');
    expect([for (final r in control.rows) r.value], ['10 ms', '5 ms', '2 ms', '57 ms', '4.0%']);
    expect(control.rows.last.hot, isTrue);
  });

  testWidgets('an older version of the other side: only the own steps and a note', (tester) async {
    await show(tester, const StreamLag(steps: {LagStep.buffer: 9, LagStep.decoding: 3}), controlling: _who);
    await tester.pump();
    expect(groups(tester), hasLength(2));
    expect(groups(tester).first.rows, hasLength(2));
    expect(find.textContaining('older version'), findsOneWidget);
  });
}
