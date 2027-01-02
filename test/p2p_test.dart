import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/core/messaging/messaging.dart';
import 'package:koksha/core/messaging/p2p.dart';
import 'package:koksha/features/chats/ui/p2p_file_view.dart';
import 'package:koksha/ui/kit/kit.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_client.dart';

void main() {
  testWidgets('direct file: download, progress, stop, sharing', (tester) async {
    final file = P2pFile(id: 'F1', name: 'movie.mkv', mime: 'video/x-matroska', size: BigInt.from(4 * 1024 * 1024));
    final item = message(r'$1', 'anna@example.org', '', p2p: file);
    final client = FakeClient();
    final c = await pumpWithClient(
      tester,
      client,
      Scaffold(
        body: P2pFileView(file: file, item: item, roomId: '!r'),
      ),
    );

    void state(P2pState s, {int mb = 0, int peers = 0, double speed = 0}) {
      client.transfers['F1'] = P2pTransfer(
        state: s,
        done: BigInt.from(mb * 1024 * 1024),
        peers: peers,
        speed: BigInt.from(speed * 1024 * 1024),
        note: '',
        path: s == P2pState.seeding ? '/tmp/movie.mkv' : null,
      );
      client.push(const ClientUpdate(muted: false, kind: UpdateKind.p2P, roomId: 'F1', users: []));
    }

    expect(find.text('4.0 MB · direct'), findsOneWidget);
    expect(c.read(p2pTransferProvider('F1'))?.state, P2pState.absent);

    state(P2pState.unreachable);
    await tester.pump();
    await tester.pump();
    expect(find.text('4.0 MB · no direct connection yet, trying again'), findsOneWidget);
    expect(find.byIcon(AppIcons.close), findsOneWidget);

    state(P2pState.downloading, mb: 1, peers: 2, speed: 2.5);
    await tester.pump();
    await tester.pump();
    expect(find.text('1.0 MB of 4.0 MB · sources: 2 · 2.5 MB/s'), findsOneWidget);
    expect(tester.widget<AppProgress>(find.byType(AppProgress)).value, 0.25);
    await tester.tap(find.byIcon(AppIcons.close));
    expect(client.calls, contains('p2pCancel F1'));

    state(P2pState.seeding, mb: 4);
    await tester.pump();
    await tester.pump();
    expect(find.text('4.0 MB · sharing'), findsOneWidget);
    await tester.tap(find.byIcon(AppIcons.seedStop));
    await tester.pump();
    expect(client.calls, contains('p2pSeeding F1 false'));
  });
}
