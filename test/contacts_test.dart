import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/core/messaging/messaging.dart';
import 'package:koksha/features/contacts/ui/contacts_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_client.dart';

void main() {
  testWidgets('contacts: an incoming request, search and a contact request', (tester) async {
    final client = FakeClient()
      ..contactsView = const ContactsView(
        contacts: [Person(hideCommon: false, address: 'boris@example.org', displayName: 'Boris')],
        incoming: [
          RequestItem(
            id: 'r1',
            person: Person(hideCommon: false, address: 'vera@example.org', displayName: 'Vera'),
            createdAt: 0,
          ),
        ],
        outgoing: [],
        blocked: [],
      );
    final c = await pumpWithClient(tester, client, const ContactsScreen());

    expect(find.text('Vera'), findsOneWidget);
    expect(find.text('Boris'), findsOneWidget);
    await tester.tap(find.text('Accept'));
    await tester.pumpAndSettle();
    expect(client.calls, contains('accept r1'));

    await tester.enterText(find.byType(TextField), 'gleb');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add contact'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'this is Masha');
    await tester.tap(find.text('Send request'));
    await tester.pumpAndSettle();
    expect(client.calls, contains('request gleb@example.org «this is Masha»'));

    await tester.tap(find.text('Boris'));
    await tester.pumpAndSettle();
    expect(client.calls, contains('dm boris@example.org'));
    expect(c.read(selectedRoomProvider), '!dm@example.org');
    // The "request sent" toast goes away after 3 s.
    await tester.pump(const Duration(seconds: 4));
  });
}
