// Reports about errors and suggestions: making one and the list of those that came to me.

import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/log.dart';
import '../../../core/messaging/messaging.dart';
import '../../../core/platform.dart';
import '../../../core/rust/bridge/api/client.dart' show reportFile;
import '../../../core/storage/downloads.dart';
import '../../../core/update/update.dart';

/// Who gets reports on the server of the current account; `null`: nobody.
final reportsToProvider = FutureProvider.autoDispose<String?>((ref) async => ref.watch(clientProvider)?.reportsTo());

/// The reports come to me.
final reportsAreMineProvider = Provider.autoDispose<bool>((ref) {
  final me = ref.watch(clientProvider)?.me();
  return me != null && ref.watch(reportsToProvider).value == me;
});

/// The journal of the last minutes, as it will be sent.
final recentJournalProvider = FutureProvider.autoDispose.family<String, int>(
  (ref, minutes) => appLog.recent(Duration(minutes: minutes)),
);

/// Reports I have got, the newest first.
final reportsProvider = FutureProvider.autoDispose<List<ReportItem>>((ref) async {
  listenUpdates(
    ref,
    (u) => const {UpdateKind.timeline, UpdateKind.messageDeleted, UpdateKind.clientPrefs}.contains(u.kind),
    (_) => ref.invalidateSelf(),
  );
  return await ref.watch(clientProvider)?.reports() ?? const [];
});

/// How many have come since the list was last opened.
final freshReportsProvider = Provider.autoDispose<int>(
  (ref) => ref.watch(reportsProvider).value?.where((r) => r.fresh).length ?? 0,
);

/// The list of reports is mine to read: they come to me, or have come before.
final hasReportsProvider = Provider.autoDispose<bool>(
  (ref) => ref.watch(reportsAreMineProvider) || (ref.watch(reportsProvider).value?.isNotEmpty ?? false),
);

/// The journal of a report by its id.
final reportJournalProvider = FutureProvider.autoDispose.family<String?, String>((ref, id) async {
  final item = (await ref.read(reportsProvider.future)).where((r) => r.id == id).firstOrNull;
  return item == null ? null : await ref.read(clientProvider)?.reportJournal(item: item);
});

/// Where a file is saved (another place in tests).
final reportPlaceProvider = Provider<Future<File> Function(String name)>((_) => freeDownload);

/// Actions. Errors go to the caller.
class ReportsController {
  ReportsController(this.ref);

  final Ref ref;

  /// What the person has filled in, with the version and the system.
  Report make(ReportKind kind, String text, int minutes) => Report(
    kind: kind,
    text: text.trim(),
    version: ref.read(updaterProvider).version,
    system: systemVersion,
    minutes: kind == ReportKind.bug ? minutes : null,
  );

  Future<void> send(Report report, String? journal) async {
    final client = ref.read(clientProvider);
    if (client == null) throw StateError('no client');
    await client.sendReport(report: report, journal: journal);
  }

  /// Returns the path of the file.
  Future<String> save(Report report, String? journal) async {
    final file = await ref.read(reportPlaceProvider)('koksha-report.txt');
    await file.writeAsString(reportFile(report: report, journal: journal));
    return file.path;
  }

  Future<void> setState(List<ReportItem> items, ReportState state) async =>
      ref.read(clientProvider)?.setReportsState(ids: [for (final r in items) r.id], state: state);

  /// The list is on the screen.
  void seen(List<ReportItem> items) {
    final fresh = items.where((r) => r.fresh);
    if (fresh.isEmpty) return;
    ref.read(clientProvider)?.reportsSeen(ts: fresh.first.ts).ignore();
  }

  /// Only for me: the message stays with the one who sent it.
  Future<void> delete(ReportItem item) async => ref.read(clientProvider)?.dismissMessages(eventIds: [item.id]);

  /// One as a text file, several as an archive. Returns the path.
  Future<String> export(List<ReportItem> items) async {
    final client = ref.read(clientProvider);
    if (client == null) throw StateError('no client');
    final file = await ref.read(reportPlaceProvider)(items.length == 1 ? 'koksha-report.txt' : 'koksha-reports.zip');
    await client.exportReports(items: items, dest: file.path);
    return file.path;
  }
}

final reportsControllerProvider = Provider<ReportsController>(ReportsController.new);
