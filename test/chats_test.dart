import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/app/shell/home_screen.dart';
import 'package:koksha/core/app_active.dart';
import 'package:koksha/core/messaging/messaging.dart';
import 'package:koksha/features/chats/state/chats_state.dart';
import 'package:koksha/features/chats/state/shown_check.dart';
import 'package:koksha/features/chats/ui/chat_view.dart';
import 'package:koksha/features/chats/ui/composer.dart';
import 'package:koksha/features/contacts/ui/person_avatar.dart';
import 'package:koksha/ui/kit/kit.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_client.dart';

const _plainGroup = RoomItem(
  canInvite: true,
  canCreateChannels: true,
  proposals: 0,
  roomId: '!g@example.org',
  kind: RoomKind.group,
  title: 'Friends',
  memberCount: 3,
  unread: 0,
  myRole: Role.owner,
  peerDeleted: false,
  unused: false,
  archived: false,
  pinned: false,
  muted: false,
  markedUnread: false,
  mentioned: false,
  mentionsQuiet: false,
  groupMentionsQuiet: false,
);

void main() {
  testWidgets('the right button keeps the selection of a message and offers to copy it', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    final copied = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied.add((call.arguments as Map)['text']);
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    final client = FakeClient()
      ..roomList = [_plainGroup]
      ..timelines = {
        '!g@example.org': [
          message(r'$1', 'anna@example.org', 'first second', seq: 1, spans: [plainSpan('first second')]),
        ],
      };
    final c = await pumpWithClient(tester, client, const HomeScreen());
    await tester.tap(find.text('Friends'));
    await tester.pumpAndSettle();
    final text = tester.getRect(find.text('first second', findRichText: true).last);
    final mouse = await tester.startGesture(text.centerLeft + const Offset(1, 0), kind: PointerDeviceKind.mouse);
    await tester.pump(const Duration(seconds: 1));
    await mouse.moveTo(text.center - const Offset(8, 0));
    await tester.pump();
    await mouse.up();
    await tester.pump(const Duration(seconds: 1));
    final chosen = c.read(selectedTextProvider('!g@example.org'))!.text;
    expect('first second', startsWith(chosen));

    // The field of the chat took the focus back.
    await tester.showKeyboard(find.byType(TextField).last);
    await tester.pump();
    // Not on the selected part itself.
    await tester.tapAt(text.centerRight - const Offset(4, 0), buttons: kSecondaryButton, kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
    expect(c.read(selectedTextProvider('!g@example.org'))?.text, chosen);
    await tester.tap(find.text('Copy selected text'));
    await tester.pumpAndSettle();
    expect(copied, [chosen]);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('chat list, opening a chat and sending a message', (tester) async {
    final client = FakeClient()
      ..roomList = [
        RoomItem(
          canInvite: true,
          canCreateChannels: true,
          proposals: 0,
          roomId: '!g@example.org',
          kind: RoomKind.group,
          title: 'Friends',
          memberCount: 3,
          unread: 2,
          myRole: Role.owner,
          peerDeleted: false,
          unused: false,
          archived: false,
          pinned: false,
          muted: false,
          markedUnread: false,
          mentioned: false,
          mentionsQuiet: false,
          groupMentionsQuiet: false,
          last: const LastMessage(
            sender: 'anna@example.org',
            senderName: 'Anna',
            ts: 1766116800000,
            text: 'hi all',
            kind: ItemKind.message,
            hasAttachments: false,
            disappearing: false,
            sticker: false,
            mine: false,
            read: false,
          ),
        ),
        const RoomItem(
          canInvite: true,
          canCreateChannels: true,
          proposals: 0,
          roomId: '!s@example.org',
          kind: RoomKind.saved,
          title: '',
          memberCount: 1,
          unread: 0,
          myRole: Role.owner,
          peerDeleted: false,
          unused: false,
          archived: false,
          pinned: false,
          muted: false,
          markedUnread: false,
          mentioned: false,
          mentionsQuiet: false,
          groupMentionsQuiet: false,
        ),
      ]
      ..timelines = {
        '!g@example.org': [message(r'$1', 'anna@example.org', 'hi all', seq: 1)],
      };
    await pumpWithClient(tester, client, const HomeScreen());

    expect(find.text('Friends'), findsOneWidget);
    expect(find.text('Anna: hi all'), findsOneWidget);
    expect(find.text('Saved messages'), findsWidgets);
    expect(find.text('2'), findsNWidgets(2), reason: 'at the chat and on the tab');

    await tester.tap(find.text('Friends'));
    await tester.pumpAndSettle();
    expect(find.text('hi all'), findsWidgets);
    expect(find.text('3 members'), findsOneWidget);
    expect(client.calls, contains(r'read $1'));

    await tester.enterText(find.byType(TextField).last, 'hello!');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pumpAndSettle();
    expect(client.calls, contains('send !g@example.org hello!'));

    // A new message does not build the previous rows anew.
    final row = tester.state(find.byType(AppMessageRow));
    client.timelines['!g@example.org'] = [
      message(r'$1', 'anna@example.org', 'hi all', seq: 1),
      message(r'$2', 'me@example.org', 'hello!', seq: 2),
    ];
    client.push(const ClientUpdate(muted: false, kind: UpdateKind.timeline, roomId: '!g@example.org', users: []));
    await tester.pumpAndSettle();
    expect(find.byType(AppMessageRow), findsNWidgets(2));
    expect(tester.stateList(find.byType(AppMessageRow)), contains(same(row)));

    client.push(
      const ClientUpdate(
        muted: false,
        kind: UpdateKind.messageDeleted,
        roomId: '!g@example.org',
        body: '\$1\n\$2',
        users: [],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(AppMessageRow), findsNothing, reason: 'a deleted message leaves nothing behind');
  });

  testWidgets('a message that came while another chat was open is there on return', (tester) async {
    RoomItem dm(String id, String name) => RoomItem(
      canInvite: true,
      canCreateChannels: true,
      proposals: 0,
      roomId: id,
      kind: RoomKind.dm,
      peer: '${name.toLowerCase()}@example.org',
      title: name,
      memberCount: 2,
      unread: 0,
      myRole: Role.member,
      peerDeleted: false,
      unused: false,
      archived: false,
      pinned: false,
      muted: false,
      markedUnread: false,
      mentioned: false,
      mentionsQuiet: false,
      groupMentionsQuiet: false,
    );
    final client = FakeClient()
      ..roomList = [dm('!a@example.org', 'Anna'), dm('!b@example.org', 'Boris')]
      ..timelines['!a@example.org'] = [message(r'$1', 'anna@example.org', 'first', seq: 1)]
      ..timelines['!b@example.org'] = [message(r'$2', 'boris@example.org', 'other', seq: 1)];
    await pumpWithClient(tester, client, const HomeScreen());
    await tester.tap(find.text('Anna').first);
    await tester.pumpAndSettle();
    expect(find.text('first'), findsOneWidget);
    await tester.tap(find.text('Boris').first);
    await tester.pumpAndSettle();
    expect(find.text('other'), findsOneWidget);

    client.timelines['!a@example.org'] = [
      message(r'$1', 'anna@example.org', 'first', seq: 1),
      message(r'$3', 'anna@example.org', 'second', seq: 2),
    ];
    // What the core sends about one message.
    client
      ..push(
        const ClientUpdate(
          muted: false,
          kind: UpdateKind.message,
          roomId: '!a@example.org',
          users: ['anna@example.org'],
        ),
      )
      ..push(const ClientUpdate(muted: false, kind: UpdateKind.timeline, roomId: '!a@example.org', users: []))
      ..push(const ClientUpdate(muted: false, kind: UpdateKind.rooms, users: []));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Anna').first);
    await tester.pumpAndSettle();
    expect(find.text('second'), findsOneWidget);
  });

  testWidgets('a new message is not lost by a slow or a failed reading', (tester) async {
    const room = '!a@example.org';
    final first = message(r'$1', 'anna@example.org', 'first', seq: 1);
    final second = message(r'$2', 'anna@example.org', 'second', seq: 2);
    final third = message(r'$3', 'anna@example.org', 'third', seq: 3);
    final client = FakeClient()..timelines[room] = [first];
    final c = await pumpWithClient(tester, client, const SizedBox());
    c.listen(timelineProvider(room), (_, _) {});
    List<String> shown() => [...?c.read(timelineProvider(room)).value?.items.map((i) => i.text)];
    Future<void> tell([String? id = room]) async {
      client.push(ClientUpdate(muted: false, kind: UpdateKind.timeline, roomId: id, users: const []));
      await tester.pump();
    }

    await tester.pump();
    expect(shown(), ['first']);

    // The first reading began before the message came and ends after it.
    final slow = Completer<TimelinePage?>();
    client.readTimeline = () => slow.future;
    await tell();
    client
      ..readTimeline = null
      ..timelines[room] = [first, second];
    await tell();
    slow.complete(TimelinePage(items: [first], hasMore: false, closed: false));
    await tester.pump();
    expect(shown(), ['first', 'second']);

    client
      ..readTimeline = (() => throw StateError('no answer'))
      ..timelines[room] = [first, second, third];
    await tell();
    expect(shown(), ['first', 'second']);
    client.readTimeline = null;
    await tester.pump(const Duration(seconds: 3));
    expect(shown(), ['first', 'second', 'third']);

    // The interface fell behind the core: every chat is read again.
    client.timelines[room] = [first];
    await tell(null);
    expect(shown(), ['first']);
  });

  testWidgets('earlier messages appear when their keys come', (tester) async {
    const room = '!d@example.org';
    TimelineItem at(int seq) => message('e$seq', 'anna@example.org', 'm$seq', seq: seq);
    var open = false;
    final client = FakeClient()
      ..pageBefore = (before) => switch (before) {
        null => TimelinePage(items: [at(9)], hasMore: true, closed: false),
        9 when !open => TimelinePage(items: [at(6)], hasMore: false, closed: true),
        9 => TimelinePage(items: [at(6), at(7)], hasMore: true, closed: false),
        6 => TimelinePage(items: [at(4), at(5)], hasMore: true, closed: false),
        _ => throw StateError('nobody scrolled up to $before'),
      };
    final c = await pumpWithClient(tester, client, const SizedBox());
    c.listen(timelineProvider(room), (_, _) {});
    TimelineState? now() => c.read(timelineProvider(room)).value;
    await tester.pump();
    await c.read(timelineProvider(room).notifier).loadMore();
    expect(now()?.items.map((i) => i.seq), [6, 9]);
    expect((now()?.closed, now()?.hasMore), (true, false));

    open = true;
    client.push(const ClientUpdate(muted: false, kind: UpdateKind.timeline, roomId: room, users: []));
    await tester.pump();
    expect(now()?.items.map((i) => i.seq), [4, 5, 6, 7, 9]);
    expect((now()?.closed, now()?.hasMore), (false, true));
  });

  testWidgets('a reply to a message that is gone, the line about closed ones', (tester) async {
    ReplyPreview reply({bool deleted = false, bool earlier = false}) => ReplyPreview(
      eventId: 'gone',
      senderName: '',
      disappearing: false,
      quoted: false,
      deleted: deleted,
      earlier: earlier,
    );
    final client = FakeClient()
      ..roomList = [_plainGroup]
      ..pageBefore = (_) => TimelinePage(
        items: [
          message('1', 'anna@example.org', 'one', reply: reply(deleted: true)),
          message('2', 'anna@example.org', 'two', seq: 2, reply: reply(earlier: true)),
        ],
        hasMore: false,
        closed: true,
      );
    await pumpWithClient(tester, client, const HomeScreen());
    await tester.tap(find.text(_plainGroup.title));
    await tester.pumpAndSettle();
    expect(find.text('Message deleted'), findsOneWidget);
    expect(find.text('Earlier message'), findsOneWidget);
    expect(find.textContaining('decryption key'), findsNothing);
    expect(find.textContaining('Earlier messages will open'), findsOneWidget);
  });

  testWidgets('a direct chat where nobody has written is listed only while it is open', (tester) async {
    const empty = RoomItem(
      canInvite: false,
      canCreateChannels: false,
      proposals: 0,
      roomId: '!e@example.org',
      kind: RoomKind.dm,
      title: 'Boris',
      peer: 'boris@example.org',
      memberCount: 2,
      unread: 0,
      myRole: Role.member,
      peerDeleted: false,
      unused: true,
      archived: false,
      pinned: false,
      muted: false,
      markedUnread: false,
      mentioned: false,
      mentionsQuiet: false,
      groupMentionsQuiet: false,
    );
    final c = await pumpWithClient(tester, FakeClient()..roomList = [_plainGroup, empty], const HomeScreen());
    Finder row(String name) => find.widgetWithText(AppChatRow, name);
    expect(row('Friends'), findsOneWidget);
    expect(row('Boris'), findsNothing);
    c.read(selectedRoomProvider.notifier).select('!e@example.org');
    await tester.pumpAndSettle();
    expect(row('Boris'), findsOneWidget);
    await tester.tap(row('Friends'));
    await tester.pumpAndSettle();
    expect(row('Boris'), findsNothing);
  });

  testWidgets('a secret chat from the menu of a direct chat', (tester) async {
    final client = FakeClient()
      ..roomList = [
        const RoomItem(
          canInvite: true,
          canCreateChannels: true,
          proposals: 0,
          roomId: '!d@example.org',
          kind: RoomKind.dm,
          title: 'Anna',
          peer: 'anna@example.org',
          memberCount: 2,
          unread: 0,
          myRole: Role.member,
          peerDeleted: false,
          unused: false,
          archived: false,
          pinned: false,
          muted: false,
          markedUnread: false,
          mentioned: false,
          mentionsQuiet: false,
          groupMentionsQuiet: false,
        ),
        _plainGroup,
      ];
    await pumpWithClient(tester, client, const HomeScreen());
    await tester.tap(find.text(_plainGroup.title), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    expect(find.text('Secret chat'), findsNothing);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Anna'), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Secret chat'));
    await tester.pumpAndSettle();
    expect(client.calls, contains('secretOpen anna@example.org'));
  });

  testWidgets('messages of others are deleted only for me', (tester) async {
    const room = '!d@example.org';
    final client = FakeClient()
      ..roomList = [
        const RoomItem(
          canInvite: true,
          canCreateChannels: true,
          proposals: 0,
          roomId: room,
          kind: RoomKind.dm,
          peer: 'anna@example.org',
          title: 'Anna',
          memberCount: 2,
          unread: 0,
          myRole: Role.member,
          peerDeleted: false,
          unused: false,
          archived: false,
          pinned: false,
          muted: false,
          markedUnread: false,
          mentioned: false,
          mentionsQuiet: false,
          groupMentionsQuiet: false,
        ),
      ]
      ..timelines[room] = [
        message(r'$1', 'anna@example.org', 'first', seq: 1),
        message(r'$2', 'anna@example.org', 'second', seq: 2),
        message(r'$3', 'me@example.org', 'mine', seq: 3),
      ];
    await pumpWithClient(tester, client, const HomeScreen());
    await tester.tap(find.text('Anna').first);
    await tester.pumpAndSettle();

    Future<void> menu(String text) async {
      await tester.tap(find.text(text), buttons: kSecondaryButton);
      await tester.pumpAndSettle();
    }

    await menu('first');
    expect(find.text('Delete'), findsNothing);
    await tester.tap(find.text('Delete for me'));
    await tester.pumpAndSettle();
    expect(client.calls, contains(r'dismiss $1'));
    expect(find.text('first'), findsNothing);

    // Among the selected ones is a message of another person: only for me.
    final c = ProviderScope.containerOf(tester.element(find.byType(AppMessageRow).first));
    c.read(messageSelectionProvider(room).notifier).toggle(r'$2');
    c.read(messageSelectionProvider(room).notifier).toggle(r'$3');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Delete for everyone'), findsNothing);
    await tester.tap(find.text('Delete for me'));
    await tester.pumpAndSettle();
    expect(client.calls, contains(r'dismiss $2 $3'));
    expect(find.byType(AppMessageRow), findsNothing);
  });

  testWidgets('markup, forwarded, quote, selection and forwarding', (tester) async {
    final client = FakeClient()
      ..roomList = [
        _plainGroup,
        const RoomItem(
          canInvite: true,
          canCreateChannels: true,
          proposals: 0,
          roomId: '!s@example.org',
          kind: RoomKind.saved,
          title: '',
          memberCount: 1,
          unread: 0,
          myRole: Role.owner,
          peerDeleted: false,
          unused: false,
          archived: false,
          pinned: false,
          muted: false,
          markedUnread: false,
          mentioned: false,
          mentionsQuiet: false,
          groupMentionsQuiet: false,
        ),
      ]
      ..timelines = {
        '!g@example.org': [
          message(
            r'$1',
            'anna@example.org',
            '**important** ||secret||',
            seq: 1,
            spans: [plainSpan('important', bold: true), plainSpan(' '), plainSpan('secret', spoiler: true)],
          ),
          message(
            r'$2',
            'boris@example.org',
            'old',
            seq: 2,
            forwarded: const Forwarded(from: 'vera@other.net', fromName: 'Vera', ts: 1766000000000),
          ),
        ],
      };
    final c = await pumpWithClient(tester, client, const HomeScreen());
    await tester.tap(find.text('Friends'));
    await tester.pumpAndSettle();

    expect(find.text('important secret', findRichText: true), findsOneWidget);
    expect(find.text('Forwarded from Vera'), findsOneWidget);

    // Quote: the selected part of the message goes to `quote`.
    final item = client.timelines['!g@example.org']!.first;
    c.read(selectedTextProvider('!g@example.org').notifier).set(r'$1', 'important');
    c.read(composerProvider('!g@example.org').notifier).reply(item, quote: 'important');
    await tester.pumpAndSettle();
    expect(find.textContaining('“important”'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'agreed');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pumpAndSettle();
    expect(client.calls, contains('send !g@example.org agreed quote=important'));

    // Formatting the selection in the message field.
    final field = find.byType(TextField).last;
    await tester.enterText(field, 'boldly');
    final ctl = tester.widget<TextField>(field).controller!;
    ctl.selection = const TextSelection(baseOffset: 0, extentOffset: 6);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Bold'));
    expect(ctl.text, '**boldly**');
    await tester.tap(find.byTooltip('Bold'));
    expect(ctl.text, 'boldly');

    // Dragging with the mouse: from text it selects text until the neighbouring
    // message, then messages; from a selected one it removes the selection.
    final from = tester.getCenter(find.text('important secret', findRichText: true));
    final to = tester.getCenter(find.text('Forwarded from Vera'));
    Set<String> chosen() => c.read(messageSelectionProvider('!g@example.org'));
    var drag = await tester.startGesture(from, kind: PointerDeviceKind.mouse);
    await drag.moveBy(const Offset(25, 0));
    await tester.pump();
    expect(chosen(), isEmpty);
    await drag.moveTo(to);
    await tester.pump();
    await drag.up();
    await tester.pumpAndSettle();
    expect(chosen(), {r'$1', r'$2'});
    drag = await tester.startGesture(tester.getCenter(find.text('Forwarded from Vera')), kind: PointerDeviceKind.mouse);
    await drag.moveBy(const Offset(25, 0));
    await tester.pump();
    await drag.up();
    await tester.pumpAndSettle();
    expect(chosen(), {r'$1'});
    c.read(messageSelectionProvider('!g@example.org').notifier).clear();
    await tester.pumpAndSettle();

    // Selecting two messages and forwarding to "Saved messages".
    c.read(messageSelectionProvider('!g@example.org').notifier).toggle(r'$1');
    await tester.pumpAndSettle();
    expect(find.text('Selected: 1'), findsOneWidget);
    await tester.tap(find.text('Forwarded from Vera'));
    await tester.pumpAndSettle();
    expect(find.text('Selected: 2'), findsOneWidget);
    // The bar is at the top, the message field in place; the ticks form one
    // column on the left.
    expect(tester.getTopLeft(find.text('Selected: 2')).dy, lessThan(100));
    expect(find.byType(Composer), findsOneWidget);
    final checks = find.byIcon(AppIcons.selected);
    expect(checks, findsNWidgets(2));
    expect(tester.getCenter(checks.first).dx, tester.getCenter(checks.last).dx);
    // The right button opens a menu for the selected ones instead of removing
    // the selection.
    await tester.tap(find.text('Forwarded from Vera'), buttons: kSecondaryButton, kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
    for (final item in ['Reply', 'Copy', 'Unselect', 'Cancel selection']) {
      expect(find.text(item), findsOneWidget);
    }
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.text('Selected: 2'), findsOneWidget);
    await tester.tap(find.widgetWithText(AppButton, 'Forward'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Saved messages').last);
    await tester.tap(find.text('Hide the author'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(AppButton, 'Forward').last);
    await tester.pumpAndSettle();
    expect(client.calls, contains(r'forward !s@example.org $1,$2 hidden'));
    expect(find.text('Selected: 2'), findsNothing);
    await tester.pump(const Duration(seconds: 5));
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

  testWidgets('chat menu: pin, mute, unread', (tester) async {
    final client = FakeClient()
      ..roomList = [
        const RoomItem(
          canInvite: true,
          canCreateChannels: true,
          proposals: 0,
          roomId: '!g@example.org',
          kind: RoomKind.group,
          title: 'Friends',
          memberCount: 3,
          unread: 0,
          myRole: Role.owner,
          peerDeleted: false,
          unused: false,
          archived: false,
          pinned: true,
          muted: false,
          markedUnread: true,
          mentioned: false,
          mentionsQuiet: false,
          groupMentionsQuiet: false,
        ),
      ];
    await pumpWithClient(tester, client, const HomeScreen());
    final row = find.text('Friends');

    await tester.tap(row, buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Unpin'));
    await tester.pumpAndSettle();
    expect(client.calls, contains('pin !g@example.org false'));

    await tester.tap(row, buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Notifications'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Forever'));
    await tester.pumpAndSettle();
    expect(client.calls, contains('mute !g@example.org forever'));

    await tester.tap(row, buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mark as read'));
    await tester.pumpAndSettle();
    expect(client.calls, contains('unread !g@example.org false'));
  });

  testWidgets('the picture and the name in the title are one button', (tester) async {
    final client = FakeClient()
      ..roomList = [
        const RoomItem(
          canInvite: true,
          canCreateChannels: true,
          proposals: 0,
          roomId: '!g@example.org',
          kind: RoomKind.group,
          title: 'Friends',
          memberCount: 3,
          unread: 0,
          myRole: Role.owner,
          peerDeleted: false,
          unused: false,
          archived: false,
          pinned: false,
          muted: false,
          markedUnread: false,
          mentioned: false,
          mentionsQuiet: false,
          groupMentionsQuiet: false,
        ),
      ];
    await pumpWithClient(tester, client, const HomeScreen());
    await tester.tap(find.text('Friends'));
    await tester.pumpAndSettle();
    final picture = find.descendant(of: find.byType(ChatView), matching: find.byType(RoomAvatar));
    final name = find.descendant(of: find.byType(ChatView), matching: find.text('Friends'));
    for (final part in [picture, name]) {
      await tester.tap(part);
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
    }
  });

  testWidgets('a message whose news is lost gets to the open chat of a window nobody touches', (tester) async {
    final client = FakeClient()
      ..roomList = [_plainGroup]
      ..timelines = {
        _plainGroup.roomId: [message('1', 'a@b', 'Before', seq: 1)],
      };
    final c = await pumpWithClient(tester, client, const HomeScreen());
    c.listen(shownCheckProvider, (_, _) {});
    c.listen(appActiveProvider, (_, _) {});
    c.read(selectedRoomProvider.notifier).select(_plainGroup.roomId);
    c.read(appActiveProvider.notifier).set(false);
    await tester.pumpAndSettle();
    client.push(ClientUpdate(muted: false, kind: UpdateKind.timeline, roomId: _plainGroup.roomId, users: const []));
    await tester.pump(const Duration(milliseconds: 100));
    client.timelines[_plainGroup.roomId] = [
      ...client.timelines[_plainGroup.roomId]!,
      message('2', 'a@b', 'After', seq: 2),
    ];
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('After'), findsNothing);
    await tester.pump(shownCheckAfter);
    await tester.pumpAndSettle();
    expect(find.text('After'), findsOneWidget);
  });
}
