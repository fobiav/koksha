import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/core/accounts/profile.dart';
import 'package:koksha/core/messaging/messaging.dart';
import 'package:koksha/features/contacts/ui/invite_friend.dart';
import 'package:koksha/ui/kit/kit.dart';

import 'support/fake_client.dart';

void main() {
  Future<void> open(WidgetTester tester, FakeClient client, {bool admin = false}) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (_) async => null);
    await pumpWithClient(
      tester,
      client,
      Consumer(
        builder: (context, ref, _) => AppButton(label: 'open', onPressed: () => showInviteFriendDialog(context, ref)),
      ),
      session: fakeSession,
      overrides: [
        profileFnsProvider.overrideWithValue(
          ProfileFns(
            read: (_) async => MyProfile(
              hideCommon: false,
              names: const Names(nickname: 'Sergey', first: '', last: '', style: NameStyle.nickname),
              admin: admin,
            ),
            color: (_, _) async {},
            hideCommon: (_, _) async {},
            compose: (n) => n.nickname,
          ),
        ),
      ],
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('a guest of the administrator makes one-time links', (tester) async {
    final client = FakeClient()..inviteRight = InviteRight.once;
    await open(tester, client);
    expect(find.textContaining('People you invite cannot invite others'), findsOneWidget);
    await tester.tap(find.text('Create a one-time link'));
    await tester.pumpAndSettle();
    expect(find.text('ONE'), findsOneWidget);
    await tester.tap(find.byTooltip('Cancel the link'));
    await tester.pumpAndSettle();
    expect(find.text('ONE'), findsNothing);
    expect(client.calls, contains('delete invite ONE'));
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('the administrator makes one-time links too, their guests may invite', (tester) async {
    await open(tester, FakeClient()..inviteRight = InviteRight.once, admin: true);
    expect(find.text('Create a one-time link'), findsOneWidget);
    expect(find.textContaining('but their guests cannot'), findsOneWidget);
  });

  testWidgets('their guest only adds people who have an account', (tester) async {
    await open(tester, FakeClient()..inviteRight = InviteRight.none);
    expect(find.text('Create a one-time link'), findsNothing);
    expect(find.textContaining('already has an account'), findsOneWidget);
  });
}
