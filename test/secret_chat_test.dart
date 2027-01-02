import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/app/shell/home_screen.dart';
import 'package:koksha/core/messaging/messaging.dart';
import 'package:koksha/features/chats/ui/secret_chat.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_client.dart';

SecretChatItem _chat(SecretState state) => SecretChatItem(
  code: const [],
  chatId: 'S1',
  peer: 'anna@example.org',
  peerName: 'Anna',
  state: state,
  unread: state == SecretState.open ? 1 : 0,
  startedAt: 0,
);

void main() {
  testWidgets('invitation to a secret chat: accept, chat, disappearing', (tester) async {
    final client = FakeClient()..secrets = [_chat(SecretState.incoming)];
    await pumpWithClient(tester, client, const HomeScreen());

    expect(find.text('Secret: Anna'), findsOneWidget);
    await tester.tap(find.text('Secret: Anna'));
    await tester.pumpAndSettle();
    expect(find.text('Anna invites you to a secret chat.'), findsOneWidget);

    await tester.tap(find.text('Open chat'));
    await tester.pumpAndSettle();
    expect(client.calls, contains('secretAccept S1'));

    client
      ..secrets = [_chat(SecretState.open)]
      ..secretMsgs = {
        'S1': const [SecretMessage(id: 'x', mine: false, text: 'secret', ts: 0, ttl: 10)],
      };
    client.push(const ClientUpdate(muted: false, kind: UpdateKind.secret, roomId: 'S1', users: []));
    await tester.pumpAndSettle();
    expect(find.text('secret'), findsOneWidget);
    expect(client.calls, contains('secretViewed S1 x'), reason: 'the disappearing one was seen: the countdown started');

    await tester.enterText(find.byType(TextField).last, 'got it');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pumpAndSettle();
    expect(client.calls, contains('secretSend S1 got it null'));

    await tester.tap(find.text('Close chat'));
    await tester.pumpAndSettle();
    expect(client.calls, contains('secretClose S1'));
  });

  testWidgets('a file in a secret chat: sending with a caption and a picture from memory', (tester) async {
    final client = FakeClient()
      ..secrets = [_chat(SecretState.open)]
      ..secretMsgs = {
        'S1': [
          SecretMessage(
            id: 'f',
            mine: false,
            text: '',
            ts: 0,
            file: Attachment(
              uri: 'koksha-file://example.org/f',
              name: 'secret.png',
              mime: 'image/png',
              size: BigInt.from(67),
              key: 'k',
              sha256: 's',
            ),
          ),
        ],
      };
    await pumpWithClient(
      tester,
      client,
      const HomeScreen(),
      overrides: [filePickProvider.overrideWithValue(() async => '/tmp/a.txt')],
    );
    await tester.tap(find.text('Secret: Anna'));
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byType(SecretFileView), matching: find.byType(Image)), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'here');
    await tester.tap(find.byTooltip('Attach a file'));
    await tester.pumpAndSettle();
    expect(client.calls, contains('secretSend S1 here null /tmp/a.txt'));
  });

  testWidgets('a closed chat can be removed', (tester) async {
    final client = FakeClient()..secrets = [_chat(SecretState.closed)];
    await pumpWithClient(tester, client, const HomeScreen());
    await tester.tap(find.text('Secret: Anna'));
    await tester.pumpAndSettle();
    expect(find.text('The secret chat is closed, messages are erased for both of you.'), findsOneWidget);
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(client.calls, contains('secretDismiss S1'));
  });
}
