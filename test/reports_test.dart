import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart' show PlatformInt64Util;
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/core/messaging/messaging.dart';
import 'package:koksha/core/update/update.dart';
import 'package:koksha/features/reports/state/reports_state.dart';
import 'package:koksha/features/reports/ui/report_dialog.dart';
import 'package:koksha/features/reports/ui/reports_screen.dart';
import 'package:koksha/ui/kit/kit.dart';

import 'support/fake_client.dart';

class _Updater extends Updater {
  const _Updater();
  @override
  String get version => '1.0';
}

ReportItem item(String id, ReportKind kind, String text, {bool journal = false}) => ReportItem(
  id: id,
  sender: '$id@example.org',
  senderName: 'Sender $id',
  ts: PlatformInt64Util.from(DateTime(2026, 5, 4, 12).millisecondsSinceEpoch),
  report: Report(kind: kind, text: text, version: '1.0', system: 'Windows 11', minutes: journal ? 5 : null),
  journal: journal
      ? Attachment(uri: 'u', name: 'j.txt', mime: 'text/plain', size: BigInt.one, key: 'k', sha256: 's')
      : null,
  state: ReportState.waiting,
  fresh: true,
);

void main() {
  final overrides = [
    updaterProvider.overrideWithValue(const _Updater()),
    reportPlaceProvider.overrideWithValue((name) async => File('/place/$name')),
    recentJournalProvider.overrideWith((ref, minutes) => 'journal of $minutes'),
  ];

  Future<void> openForm(WidgetTester tester, FakeClient client) async {
    await pumpWithClient(
      tester,
      client,
      Builder(
        builder: (context) => AppButton(label: 'go', onPressed: () => showReportDialog(context)),
      ),
      overrides: overrides,
    );
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
  }

  testWidgets('an error goes with the journal that is shown, an idea without it', (tester) async {
    final client = FakeClient()..reportsAddress = 'boss@example.org';
    await openForm(tester, client);
    await tester.tap(find.text('Send'));
    expect(client.calls, isEmpty, reason: 'nothing is written yet');
    await tester.tap(find.text('Last 30 minutes'));
    await tester.enterText(find.byType(EditableText), 'no sound');
    await tester.tap(find.text('Show what will be sent'));
    await tester.pumpAndSettle();
    expect(find.text('journal of 30'), findsOneWidget);
    await tester.ensureVisible(find.text('Send'));
    await tester.tap(find.text('Send'));
    await tester.pumpAndSettle();
    expect(client.calls, ['report bug no sound 30 journal of 30']);
    expect(find.text('Sent, thank you'), findsOneWidget);

    await tester.tap(find.text('Another one'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Suggestion'));
    await tester.enterText(find.byType(EditableText), 'more colours');
    await tester.pumpAndSettle();
    expect(find.text('When it happened'), findsNothing);
    await tester.ensureVisible(find.text('Send'));
    await tester.tap(find.text('Send'));
    await tester.pumpAndSettle();
    expect(client.calls.last, 'report idea more colours null null');
  });

  testWidgets('nobody gets reports: only a file', (tester) async {
    await openForm(tester, FakeClient());
    expect(find.text('Send'), findsNothing);
    expect(find.textContaining('nobody receives reports'), findsOneWidget);
    expect(find.text('Save to a file'), findsOneWidget);
  });

  testWidgets('the list: filter, states, export of the picked ones, deleting', (tester) async {
    final client = FakeClient()
      ..reportList = [
        item('a', ReportKind.bug, 'no sound', journal: true),
        item('b', ReportKind.idea, 'more colours'),
        item('c', ReportKind.bug, 'a crash'),
      ];
    await pumpWithClient(tester, client, const ReportsScreen(), overrides: overrides);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Suggestions'));
    await tester.pumpAndSettle();
    expect(find.text('Sender b'), findsOneWidget);
    expect(find.text('Sender a'), findsNothing);
    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sender a'));
    await tester.pumpAndSettle();
    expect(find.text('12:41 Call: lost'), findsOneWidget);
    final button = find.byType(AppStateButton);
    await tester.tap(button);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Solved').last);
    await tester.pumpAndSettle();
    expect(client.calls, ['reports seen ${client.reportList.first.ts}', 'reports a solved']);
    expect(find.descendant(of: button, matching: find.text('Solved')), findsOneWidget);
    double top(String who) => tester.getTopLeft(find.text('Sender $who').first).dy;
    expect(top('a'), greaterThan(top('c')), reason: 'solved ones are at the end');

    await tester.tap(find.byType(AppCheck).at(1));
    await tester.tap(find.byType(AppCheck).at(2));
    await tester.pumpAndSettle();
    await tester.tap(find.text('State'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('In progress').last);
    await tester.pumpAndSettle();
    expect(client.calls.last, 'reports b c working');
    await tester.tap(find.widgetWithText(AppChip, 'Solved'));
    await tester.pumpAndSettle();
    expect(find.text('Sender b'), findsNothing);
    await tester.tap(find.widgetWithText(AppChip, 'Any'));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(AppCheck).at(1));
    await tester.tap(find.byType(AppCheck).at(2));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Export selected (2)'));
    await tester.pumpAndSettle();
    expect(client.calls.last, 'export b c zip');
    await tester.pump(const Duration(seconds: 7));

    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete').last);
    await tester.pumpAndSettle();
    expect(client.calls.last, 'dismiss a');
  });

  testWidgets('on a phone: the list, then the report and back', (tester) async {
    final client = FakeClient()..reportList = [item('a', ReportKind.bug, 'no sound', journal: true)];
    await pumpWithClient(tester, client, const ReportsScreen(), overrides: overrides);
    tester.view.physicalSize = const Size(380, 700);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sender a'));
    await tester.pumpAndSettle();
    expect(find.byType(AppStateButton), findsOneWidget);
    await tester.tap(find.byType(AppBackButton));
    await tester.pumpAndSettle();
    expect(find.byType(AppStateButton), findsNothing);
    expect(find.text('Sender a'), findsOneWidget);
  });
}
