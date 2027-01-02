// Pictures of screens with sample data, to check the look. Not a part of the
// checks: `flutter test tool/screens_test.dart` puts PNG files into the folder
// from KOKSHA_SCREENS (build/screens by default).

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' show Consumer, ProviderScope;
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/app/app_root.dart';
import 'package:koksha/app/app_shell.dart';
import 'package:koksha/app/shell/sidebar_fold.dart';
import 'package:koksha/core/calls/calls.dart';
import 'package:koksha/core/calls/drawings_page.dart';
import 'package:koksha/core/desktop/compact.dart';
import 'package:koksha/core/desktop/desktop.dart';
import 'package:koksha/core/extensions/extensions.dart';
import 'package:koksha/core/media/sound_track.dart';
import 'package:koksha/core/media/video.dart';
import 'package:koksha/core/messaging/messaging.dart';
import 'package:koksha/core/notifications/notices.dart';
import 'package:koksha/core/platform.dart';
import 'package:koksha/core/settings/setting.dart';
import 'package:koksha/core/settings/settings_registry.dart';
import 'package:koksha/core/settings/settings_store.dart';
import 'package:koksha/core/storage/file_cache.dart';
import 'package:koksha/core/update/update.dart';
import 'package:koksha/core/voice_recorder.dart';
import 'package:koksha/core/web/web_page.dart';
import 'package:koksha/core/windows/windows.dart';
import 'package:koksha/features/calls/ui/call_panel.dart';
import 'package:koksha/features/chats/state/clips.dart';
import 'package:koksha/features/chats/ui/attach_dialog.dart';
import 'package:koksha/features/extensions/ui/extension_page.dart';
import 'package:koksha/features/reports/ui/reports_screen.dart';
import 'package:koksha/features/security/state/security_state.dart';
import 'package:koksha/features/settings/ui/settings_screen.dart';
import 'package:koksha/ui/kit/app_reaction_button.dart';
import 'package:koksha/ui/kit/app_square_video.dart';
import 'package:koksha/ui/kit/app_state_label.dart';
import 'package:koksha/ui/kit/app_text_field.dart';
import 'package:koksha/ui/kit/app_video_tile.dart';
import 'package:koksha/ui/kit/app_voice.dart';
import 'package:koksha/ui/kit/kit.dart'
    show AppChatRow, AppBackButton, AppBubble, AppCheck, AppIcons, AppRackModule, FrequencyView;
import 'package:koksha/ui/theme/themes.dart';
import 'package:material_ui/material_ui.dart';

import '../test/support/fake_client.dart';
import '../test/support/fake_clips.dart';
import '../test/support/fake_engine.dart';
import '../test/support/fake_extensions.dart';
import '../test/support/fake_microphone.dart';
import '../test/support/fake_sound.dart';
import '../test/support/fake_video.dart';
import '../test/support/fake_voice.dart';
import '../test/support/fake_windows.dart';
import '../test/support/icon_audit.dart';

final _out = Directory(Platform.environment['KOKSHA_SCREENS'] ?? 'build/screens');

/// Language of the interface: `KOKSHA_LANGUAGE=de`, English by default.
final _language = Platform.environment['KOKSHA_LANGUAGE'] ?? 'en';

/// The look of an extension: `KOKSHA_LOOK=look.json`, a file with `look` and `effect` as the
/// extension gives them to `app.look` and `app.effect`.
final _look = Platform.environment['KOKSHA_LOOK'];

/// Theme: `KOKSHA_THEME=light`.
final _theme = AppThemeId.values.byName(Platform.environment['KOKSHA_THEME'] ?? 'dark');

Map<String, dynamic> _texts(String language) =>
    jsonDecode(File('lib/l10n/app_$language.arb').readAsStringSync()) as Map<String, dynamic>;

/// The translation of an English interface text; [key] is for texts that several
/// keys share.
String _t(String english, {String? key}) {
  final from = _texts('en');
  return _texts(_language)[key ?? from.keys.firstWhere((k) => from[k] == english)] as String;
}

/// The scrolled page around [what].
Finder _page(Finder what) => find.ancestor(of: what, matching: find.byType(Scrollable)).first;

final _fonts = {
  'Press Start 2P': ['assets/fonts/PressStart2P.ttf'],
  // The usual fonts of the systems.
  'Roboto': ['assets/fonts/Inter.ttf'],
  'Segoe UI': ['assets/fonts/Inter.ttf'],
  for (final (name, files) in const [
    ('Cormorant Garamond', ['CormorantGaramond-Regular.ttf', 'CormorantGaramond-Bold.ttf']),
    ('Forum', ['Forum.ttf']),
    ('Philosopher', ['Philosopher-Regular.ttf', 'Philosopher-Bold.ttf']),
  ])
    name: [for (final f in files) 'assets/fonts/$f'],
  'Noto Color Emoji': ['assets/fonts/NotoColorEmoji.ttf'],
};

Future<void> _loadFonts() async {
  for (final MapEntry(key: name, value: files) in _fonts.entries) {
    final loader = FontLoader(name);
    for (final f in files) {
      if (File(f).existsSync()) loader.addFont(File(f).readAsBytes().then(ByteData.sublistView));
    }
    await loader.load();
  }
  final icons = Directory(
    '${Platform.environment['PUB_CACHE'] ?? '${Platform.environment['HOME']}/.pub-cache'}/hosted/pub.dev',
  ).listSync().whereType<Directory>().where((d) => d.path.contains('lucide_icons_flutter-')).first;
  await (FontLoader(
    'packages/lucide_icons_flutter/Lucide',
  )..addFont(File('${icons.path}/assets/lucide.ttf').readAsBytes().then(ByteData.sublistView))).load();
}

const _me = 'sergey@example.org';
final _day = DateTime.now().copyWith(hour: 2, minute: 56).millisecondsSinceEpoch;

LastMessage _last(String text, {bool mine = false, String who = 'Anna'}) => LastMessage(
  sender: '$who@example.org',
  senderName: who,
  ts: _day,
  text: text,
  kind: ItemKind.message,
  hasAttachments: false,
  disappearing: false,
  sticker: false,
  mine: mine,
  read: false,
);

const _lag = StreamLag(
  steps: {LagStep.encoding: 7, LagStep.queue: 3, LagStep.way: 11, LagStep.buffer: 34, LagStep.decoding: 3},
  whole: true,
  direct: true,
  video: VideoStats(width: 1920, height: 1080, fps: 60, codec: 'H.264'),
  kbps: 7800,
  loss: 0.2,
);

RoomItem _room(
  String id,
  RoomKind kind,
  String title, {
  int unread = 0,
  LastMessage? last,
  int members = 2,
  ChannelInfo? channel,
  Role role = Role.owner,
  bool mentioned = false,
}) => RoomItem(
  canInvite: true,
  canCreateChannels: true,
  proposals: 0,
  roomId: id,
  kind: kind,
  title: title,
  peer: kind == RoomKind.dm ? '$title@example.org' : null,
  memberCount: members,
  unread: unread,
  myRole: role,
  peerDeleted: false,
  unused: false,
  archived: false,
  pinned: false,
  muted: mentioned,
  markedUnread: false,
  mentioned: mentioned,
  mentionsQuiet: false,
  groupMentionsQuiet: false,
  last: last,
  channel: channel,
);

RoomItem _channel(String id, String title, {bool voice = false, int unread = 0}) => _room(
  id,
  RoomKind.channel,
  title,
  unread: unread,
  channel: ChannelInfo(parent: '!srv', voice: voice, private: false, position: 0),
);

TimelineItem _msg(
  String id,
  String who,
  String text, {
  bool mine = false,
  ReplyPreview? reply,
  List<ReactionGroup> reactions = const [],
  List<MarkupSpan>? spans,
  String? voice,
  List<String> youtube = const [],
  bool mentionsMe = false,
}) => TimelineItem(
  mentionsMe: mentionsMe,
  spoiler: false,
  id: id,
  seq: int.parse(id),
  sender: mine ? _me : '$who@example.org',
  senderName: who,
  mine: mine,
  ts: _day,
  kind: ItemKind.message,
  text: text,
  spans: spans ?? [plainSpan(text)],
  reply: reply,
  attachments: [
    if (voice != null)
      Attachment(
        uri: voice,
        name: 'voice_$voice.m4a',
        mime: 'audio/mp4',
        size: BigInt.from(80000),
        key: '',
        sha256: voice,
      ),
  ],
  edited: false,
  reactions: reactions,
  state: SendState.sent,
  read: false,
  silent: false,
  youtube: youtube,
);

class _Recorder extends FakeVoiceRecorder {
  @override
  Stream<double> levels() => Stream.fromIterable([for (var i = 0; i < 300; i++) (sin(i / 3) * sin(i / 11)).abs()]);
}

FakeClient _client() {
  final channels = [
    _channel('!c1', 'general'),
    _channel('!c2', 'memes', unread: 2),
    _channel('!v1', 'Lounge', voice: true),
    _channel('!v2', 'Games', voice: true),
  ];
  const long =
      'Great. How about screen sharing? Yesterday I could not pick a window at first, I wonder '
      'if everyone has this or only me';
  CallMemberInfo caller(String name, {bool self = false}) => CallMemberInfo(
    muted: false,
    user: self ? _me : '$name@example.org',
    name: name,
    deviceId: 'A',
    joinedAt: self ? 1 : 2,
    me: self,
  );
  MemberItem person(String name, {Role role = Role.member}) => MemberItem(
    canInvite: true,
    canCreateChannels: false,
    address: '$name@example.org',
    displayName: name,
    role: role,
    active: true,
  );
  return FakeClient()
    ..memberList = [
      const MemberItem(
        canInvite: true,
        canCreateChannels: false,
        address: _me,
        displayName: 'Sergey',
        role: Role.owner,
        active: true,
      ),
      for (final n in const ['Anna', 'Bob', 'Kate', 'Max']) person(n),
    ]
    ..presence = {
      for (final n in const ['Anna', 'Bob'])
        '$n@example.org': PresenceInfo(user: '$n@example.org', activity: PresenceActivity.online, phone: false),
    }
    ..onJoin = ((room) => JoinedCall(
      call: CallInfo(roomId: room, callId: 'c', startedBy: _me, startedAt: 1, members: [caller('Sergey', self: true)]),
      url: '',
      livekitRoom: '',
      token: '',
      identity: '$_me|A',
    ))
    ..contactsView = ContactsView(
      contacts: [
        for (final n in const ['Anna', 'Bob', 'Kate', 'Max'])
          Person(hideCommon: false, address: '$n@example.org', displayName: n),
      ],
      incoming: const [],
      outgoing: const [],
      blocked: const [],
    )
    ..roomList = [
      _room('!g', RoomKind.group, 'Friends', members: 5, unread: 1, last: _last('See you at 21:30', who: 'Bob')),
      _room('!k', RoomKind.dm, 'Kate', last: _last('Thank you!', mine: true)),
      _room('!b', RoomKind.dm, 'Bob', unread: 2, last: _last('And a link to the server')),
      _room('!a', RoomKind.dm, 'Anna', last: _last('Let us call tonight https://example.com')),
      ...channels,
    ]
    ..spaceList = [
      SpaceItem(space: _room('!srv', RoomKind.space, 'Koksha', members: 1), channels: channels, unread: 2),
      SpaceItem(space: _room('!srv2', RoomKind.space, 'Game club', members: 5), channels: const [], unread: 0),
    ]
    ..timelines = {
      '!k': [_msg('1', 'Kate', '', voice: 'a'), _msg('2', 'Sergey', '', mine: true, voice: 'b')],
      '!a': [
        _msg('1', 'Anna', 'Hi! Have you seen the new build?'),
        _msg('2', 'Sergey', 'Yes, just installed it', mine: true),
        _msg(
          '3',
          'Sergey',
          'Looks great, the sound is clean',
          mine: true,
          spans: [plainSpan('Looks '), plainSpan('great', bold: true), plainSpan(', the sound is clean')],
        ),
        _msg(
          '4',
          'Anna',
          long,
          reactions: const [
            ReactionGroup(
              key: '🔥',
              count: 1,
              mine: false,
              users: [ReactionUser(address: _me, name: 'Sergey')],
            ),
          ],
        ),
        _msg(
          '5',
          'Sergey',
          'It works, checked on two monitors',
          mine: true,
          reply: const ReplyPreview(
            eventId: '4',
            senderName: 'Anna',
            text: long,
            disappearing: false,
            quoted: false,
            deleted: false,
            earlier: false,
          ),
          reactions: const [
            ReactionGroup(
              key: '👍',
              count: 1,
              mine: false,
              users: [ReactionUser(address: 'Anna@example.org', name: 'Anna')],
            ),
          ],
        ),
        _msg('6', 'Anna', 'Let us call tonight https://example.com'),
      ],
      '!g': [
        _msg('1', 'Max', 'Who is playing today?'),
        _msg('2', 'Kate', 'I can after nine'),
        _msg('3', 'Sergey', 'Me too', mine: true),
        _msg('4', 'Bob', 'See you at 21:30'),
      ],
      '!c1': [
        _msg('1', 'Max', 'Who is playing today?'),
        _msg('2', 'Max', 'I would gather a party by nine, there is a new map'),
        _msg('3', 'Kate', 'I can after nine'),
      ],
    };
}

/// A voice over constant noise.
FakeMicrophone _microphone() {
  double bump(int i, double at, double width, double height) => height * exp(-pow((i - at) / width, 2));
  double sound(int i) => -88 + 6 * sin(i * 1.7) + bump(i, 25, 4, 45) + bump(i, 45, 14, 48) + bump(i, 70, 9, 25);
  double curve(int i) => bump(i, 25, 6, -30) + bump(i, 67, 9, 5) + bump(i, 84, 9, -14);
  return _Microphone([for (var i = 0; i < 96; i++) sound(i)], [for (var i = 0; i < 96; i++) curve(i)]);
}

/// The same picture for every sticker.
class _Stickers extends FileCache {
  _Stickers() : super('assets/tray');

  @override
  File file(String sha256) => File('$dir/tray_64.png');

  @override
  void touch(File f) {}
}

class _Microphone extends FakeMicrophone {
  _Microphone(List<double> sound, this.curve) {
    spectrum = FrequencyView(sound: sound, result: [for (final (i, v) in sound.indexed) v + curve[i]]);
  }

  final List<double> curve;

  @override
  List<double> response() => curve;
}

final _frame = FakeFrame();

/// The page for OBS, opened there.
class _Page extends DrawingsPageCore {
  const _Page();

  @override
  int? open(int port, String key) => port;
  @override
  Stream<int> watched() => Stream.value(1);
  @override
  void close() {}
}

FakeExtensions _extensions() =>
    FakeExtensions([
        fakeExtension(name: 'Weather', origin: ExtensionOrigin.official, hosts: const ['api.open-meteo.com']),
        fakeExtension(name: microphoneExtension, origin: ExtensionOrigin.official, paused: true),
        fakeExtension(
          name: 'Clown',
          permissions: const [ExtensionPermission.chatRead, ExtensionPermission.chatReact],
          fields: const [
            ExtensionField(key: 'emoji', kind: ExtensionFieldKind.emoji, title: 'Reaction', options: [], value: '"🤡"'),
            ExtensionField(
              key: 'who',
              kind: ExtensionFieldKind.person,
              title: 'Whose messages',
              options: [],
              value: 'null',
            ),
            ExtensionField(
              key: 'chance',
              kind: ExtensionFieldKind.number,
              title: 'How often',
              options: [],
              min: 0,
              max: 100,
              step: 5,
              value: '100',
            ),
          ],
        ),
        fakeExtension(name: 'Dice', origin: ExtensionOrigin.public, publisher: 'boris@example.org', update: '1.2.0'),
      ])
      ..published = const [
        PublicExtension(
          id: 'boris@example.org/dice',
          owner: 'boris@example.org',
          name: 'dice',
          title: 'Dice',
          description: 'Rolls dice in a chat',
          icon: '🎲',
          version: '1.2.0',
          at: 0,
          helpers: [],
        ),
        PublicExtension(
          id: 'me@example.org/clown',
          owner: 'me@example.org',
          name: 'clown',
          title: 'Clown',
          description: 'Puts a clown on every message',
          icon: '🤡',
          version: '1.0.0',
          at: 0,
          helpers: ['anna@example.org'],
        ),
      ];

/// Crooked icons on all the screens.
final _uneven = <String>{};

class _Updater extends Updater {
  const _Updater();

  @override
  bool get supported => true;
  @override
  String get version => '1.0.0';
}

void main() {
  setUpAll(_loadFonts);

  Future<void> shoot(WidgetTester tester, String name) async {
    if (tester.takeException() case final e?) debugPrint('$name: $e');
    auditIcons(tester).forEach(_uneven.add);
    auditPresses(tester).forEach(_uneven.add);
    auditGaps(tester).forEach((p) => _uneven.add('$name: $p'));
    auditSliders(tester).forEach((p) => _uneven.add('$name: $p'));
    auditTexts(tester).forEach((p) => _uneven.add('$name: $p'));
    final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
    await tester.runAsync(() async {
      final image = await layer.toImage(Offset.zero & tester.view.physicalSize);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      _out.createSync(recursive: true);
      File('${_out.path}/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
    });
  }

  tearDownAll(() => debugPrint('Icons:\n${_uneven.join('\n')}'));

  for (final phone in [false, true]) {
    testWidgets(phone ? 'a voice message on a phone' : 'a voice message on a computer', (tester) async {
      // ignore: invalid_use_of_visible_for_testing_member
      debugPhoneOverride = phone;
      // ignore: invalid_use_of_visible_for_testing_member
      addTearDown(() => debugPhoneOverride = null);
      await pumpWithClient(
        tester,
        _client(),
        const AppShell(),
        session: fakeSession,
        language: _language,
        theme: _theme,
        videoRecorder: FakeVideoRecorder(),
        overrides: [
          voiceRecorderProvider.overrideWithValue(
            FakeVoiceRecorder()
              ..file = '/nowhere/voice.m4a'
              ..loud = [for (var i = 0; i < 60; i++) (sin(i / 2) * sin(i / 9)).abs()],
          ),
          attachmentFileProvider.overrideWithValue((a) async => File(a.name)),
        ],
      );
      tester.view.physicalSize = phone ? const Size(412, 850) : const Size(800, 560);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kate'));
      await tester.pumpAndSettle();
      Future<void> wait() async {
        for (var i = 0; i < 4; i++) {
          await tester.pump(const Duration(milliseconds: 150));
        }
      }

      final name = phone ? 'phonevoice' : 'voice';
      final finger = await tester.startGesture(tester.getCenter(find.byIcon(AppIcons.mic)));
      await wait();
      await shoot(tester, '${name}1');
      await finger.moveBy(const Offset(0, -45));
      await wait();
      await shoot(tester, '${name}2');
      await finger.moveBy(const Offset(0, -45));
      await wait();
      await finger.up();
      await shoot(tester, '${name}3');
      await tester.tap(find.byIcon(AppIcons.stop));
      await wait();
      await shoot(tester, '${name}4');
      await tester.tap(find.byTooltip(_t('Delete the recording')));
      await tester.pumpAndSettle();
    });
  }

  for (final phone in [false, true]) {
    testWidgets(phone ? 'a video message on a phone' : 'a video message on a computer', (tester) async {
      // ignore: invalid_use_of_visible_for_testing_member
      debugPhoneOverride = phone;
      // ignore: invalid_use_of_visible_for_testing_member
      addTearDown(() => debugPhoneOverride = null);
      await pumpWithClient(
        tester,
        FakeClient()
          ..roomList = [_room('!a', RoomKind.group, 'Friends', last: _last('Video message'))]
          ..timelines['!a'] = [
            message('0', 'anna@example.org', 'Look what I have here', seq: 1),
            message(
              '1',
              'anna@example.org',
              '',
              seq: 2,
              attachments: [
                Attachment(
                  uri: '1',
                  name: 'video_message_1.mp4',
                  mime: 'video/mp4',
                  size: BigInt.from(2048),
                  key: 'k',
                  sha256: 'sha1',
                ),
              ],
            ),
          ],
        const AppShell(),
        session: fakeSession,
        language: _language,
        theme: _theme,
        speech: FakeSpeech()..here = true,
        overrides: [
          videoBackendProvider.overrideWithValue(FakeVideo(length: 600)),
          dataDirProvider.overrideWith((_) async => '/nowhere'),
          attachmentFileProvider.overrideWithValue((a) async => File(a.name)),
          namedFileProvider.overrideWithValue((a) async => File(a.name)),
        ],
      );
      tester.view.physicalSize = phone ? const Size(412, 850) : const Size(1000, 700);
      await tester.pumpAndSettle();
      Future<void> wait() async {
        for (var i = 0; i < 10; i++) {
          await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
          await tester.pump(const Duration(milliseconds: 50));
        }
      }

      final name = phone ? 'phonenote' : 'note';
      await tester.tap(find.text('Friends'));
      await wait();
      await shoot(tester, '${name}1');
      await tester.tap(find.byType(AppSquareVideo));
      await wait();
      await tester.tap(find.byTooltip(_t('To text')));
      await wait();
      await shoot(tester, '${name}2');
      await tester.tap(find.byTooltip(_t('Close', key: 'close')).last);
      await wait();
    });
  }

  for (final phone in [false, true]) {
    testWidgets(phone ? 'the card of a person on a phone' : 'the card of a person on a computer', (tester) async {
      // ignore: invalid_use_of_visible_for_testing_member
      debugPhoneOverride = phone;
      // ignore: invalid_use_of_visible_for_testing_member
      addTearDown(() => debugPhoneOverride = null);
      const anna = 'Anna@example.org';
      await pumpWithClient(
        tester,
        _client()
          ..people[anna] = const Person(address: anna, displayName: 'Anna', birthday: '03-14', hideCommon: false)
          ..notes[anna] = 'Test account'
          ..common = const [
            CommonRoom(roomId: '!g', kind: RoomKind.group, title: 'Hiking'),
            CommonRoom(roomId: '!s', kind: RoomKind.space, title: 'Games'),
          ],
        const AppShell(),
        session: fakeSession,
        language: _language,
        theme: _theme,
      );
      tester.view.physicalSize = phone ? const Size(412, 850) : const Size(1000, 750);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Anna'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(_t('More')).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text(_t('Profile')));
      await tester.pumpAndSettle();
      final name = phone ? 'phoneperson' : 'person';
      await shoot(tester, '${name}1');
      await tester.tap(find.text(_t(phone ? 'In common' : 'Groups in common')));
      await tester.pumpAndSettle();
      await shoot(tester, '${name}2');
    });
  }

  for (final phone in [false, true]) {
    testWidgets(phone ? 'where to search on a phone' : 'where to search on a computer', (tester) async {
      // ignore: invalid_use_of_visible_for_testing_member
      debugPhoneOverride = phone;
      // ignore: invalid_use_of_visible_for_testing_member
      addTearDown(() => debugPhoneOverride = null);
      await pumpWithClient(
        tester,
        _client(),
        const AppShell(),
        session: fakeSession,
        language: _language,
        theme: _theme,
      );
      tester.view.physicalSize = phone ? const Size(412, 850) : const Size(1000, 750);
      await tester.pumpAndSettle();
      final name = phone ? 'phonewhere' : 'where';
      final open = find.byTooltip(_t('Where and whose messages'));
      await tester.tap(open);
      await tester.pumpAndSettle();
      await shoot(tester, '${name}1');
      await tester.tap(find.text(_t('Direct chats')));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      await tester.tap(open);
      await tester.pumpAndSettle();
      await tester.tap(find.text(_t('From whom')));
      await tester.pumpAndSettle();
      await shoot(tester, '${name}2');
      await tester.tap(find.text(_t('Me', key: 'searchFromMe')));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      await shoot(tester, '${name}3');
    });
  }

  for (final phone in [false, true]) {
    testWidgets(phone ? 'the stickers on a phone' : 'the stickers on a computer', (tester) async {
      // ignore: invalid_use_of_visible_for_testing_member
      debugPhoneOverride = phone;
      // ignore: invalid_use_of_visible_for_testing_member
      addTearDown(() => debugPhoneOverride = null);
      Sticker sticker(String id) => Sticker(
        id: id,
        emoji: '😺',
        file: Attachment(uri: id, name: '$id.png', mime: 'image/png', size: BigInt.from(4), key: 'k', sha256: id),
      );
      StickerPackRef pack(String name) => StickerPackRef(uri: name, key: 'k', sha256: name, name: name, own: true);
      await pumpWithClient(
        tester,
        _client()
          ..packs = {
            for (final name in ['Cats', 'Bears', 'Ghosts'])
              pack(name): [for (var i = 0; i < 12; i++) sticker('$name$i')],
          },
        const AppShell(),
        session: fakeSession,
        language: _language,
        theme: _theme,
        overrides: [fileCacheProvider.overrideWith((ref) async => _Stickers())],
      );
      tester.view.physicalSize = phone ? const Size(412, 850) : const Size(1000, 750);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Anna'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(_t('Emoji and stickers')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(_t('Stickers', key: 'panelStickers')));
      for (var i = 0; i < 6; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump(const Duration(milliseconds: 100));
      }
      final name = phone ? 'phonestickers' : 'stickers';
      await shoot(tester, '${name}1');
      await tester.tap(find.byTooltip('Bears'));
      await tester.pumpAndSettle();
      await shoot(tester, '${name}2');
      await tester.tap(find.text(_t('Emoji', key: 'panelEmoji')));
      await tester.pumpAndSettle();
      await shoot(tester, '${name}3');
    });
  }

  for (final phone in [false, true]) {
    testWidgets(phone ? 'the reports on a phone' : 'the reports on a computer', (tester) async {
      // ignore: invalid_use_of_visible_for_testing_member
      debugPhoneOverride = phone;
      // ignore: invalid_use_of_visible_for_testing_member
      addTearDown(() => debugPhoneOverride = null);
      const texts = ['The sound is gone after a call', 'Move the tiles in a call', 'A theme with cats'];
      await pumpWithClient(
        tester,
        _client()
          ..reportList = [
            for (final (i, state) in [...ReportState.values, ReportState.waiting].indexed)
              ReportItem(
                id: 'r$i',
                sender: 'p$i@example.org',
                senderName: ['Anna', 'Maxim', 'Olga'][i % 3],
                ts: DateTime.now().millisecondsSinceEpoch - i * 3600000,
                report: Report(
                  kind: i.isEven ? ReportKind.bug : ReportKind.idea,
                  text: texts[i % 3],
                  version: '0.1.34',
                  system: 'Windows 11',
                ),
                state: state,
                fresh: false,
              ),
          ],
        const ReportsScreen(),
        session: fakeSession,
        language: _language,
        theme: _theme,
      );
      tester.view.physicalSize = phone ? const Size(412, 850) : const Size(1100, 750);
      await tester.pumpAndSettle();
      final name = phone ? 'phonereports' : 'reports';
      await tester.tap(find.byType(AppCheck).at(1));
      await tester.pumpAndSettle();
      await shoot(tester, '${name}1');
      await tester.tap(find.text('Anna').first);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(AppStateButton));
      await tester.pumpAndSettle();
      await shoot(tester, '${name}2');
    });
  }

  for (final phone in [false, true]) {
    testWidgets(phone ? 'mentions on a phone' : 'mentions on a computer', (tester) async {
      // ignore: invalid_use_of_visible_for_testing_member
      debugPhoneOverride = phone;
      // ignore: invalid_use_of_visible_for_testing_member
      addTearDown(() => debugPhoneOverride = null);
      final name = phone ? 'phonementions' : 'mentions';
      SpanMention of(String who) => SpanMention(user: who == 'Sergey' ? _me : '$who@example.org', me: who == 'Sergey');
      await pumpWithClient(
        tester,
        _client()
          ..roomList = [
            _room('!g', RoomKind.group, 'Friends', members: 5, last: _last('See you at 21:30', who: 'Bob')),
            _room('!t', RoomKind.group, 'Trip', unread: 12, mentioned: true, last: _last('@everyone', who: 'Kate')),
            _room('!a', RoomKind.dm, 'Anna', last: _last('Let us call tonight')),
          ]
          ..mentions = MentionList(
            people: [
              for (final n in ['Anna', 'Bob', 'Kate', 'Max'])
                MentionPick(address: '$n@example.org', name: n, text: '@$n'),
            ],
            groups: const [MentionGroup.online, MentionGroup.everyone],
          )
          ..timelines = {
            '!g': [
              _msg(
                '1',
                'Anna',
                '@Sergey are you with us?',
                mentionsMe: true,
                spans: [
                  plainSpan('@Sergey', mention: of('Sergey')),
                  plainSpan(', are you with us?'),
                ],
              ),
              _msg(
                '2',
                'Max',
                '@Kate take the speaker',
                spans: [
                  plainSpan('@Kate', mention: of('Kate')),
                  plainSpan(', take the speaker'),
                ],
              ),
              _msg('4', 'Max', 'Great 👍🏽 ❤️ 😂 🫨 🇫🇷 1️⃣ text goes on'),
              _msg(
                '3',
                'Sergey',
                '@Anna yes',
                mine: true,
                spans: [
                  plainSpan('@Anna', mention: of('Anna')),
                  plainSpan(' yes'),
                ],
              ),
            ],
          },
        const AppShell(),
        session: fakeSession,
        language: _language,
        theme: _theme,
      );
      tester.view.physicalSize = phone ? const Size(412, 850) : const Size(1000, 650);
      await tester.pumpAndSettle();
      if (phone) await shoot(tester, '${name}0');
      await tester.tap(find.text('Friends').first);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(EditableText).last, 'hey @');
      await tester.pumpAndSettle();
      await shoot(tester, '${name}1');
    });

    testWidgets(phone ? 'notification settings on a phone' : 'notification settings on a computer', (tester) async {
      // ignore: invalid_use_of_visible_for_testing_member
      debugPhoneOverride = phone;
      // ignore: invalid_use_of_visible_for_testing_member
      addTearDown(() => debugPhoneOverride = null);
      await pumpWithClient(
        tester,
        _client(),
        const SettingsScreen(initial: SettingsSection.notifications),
        session: fakeSession,
        language: _language,
        theme: _theme,
      );
      tester.view.physicalSize = phone ? const Size(412, 1100) : const Size(1000, 850);
      await tester.pumpAndSettle();
      await shoot(tester, phone ? 'phonenotify' : 'notify');
    });
  }

  testWidgets('drawings for OBS', (tester) async {
    final c = await pumpWithClient(
      tester,
      _client(),
      SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Consumer(
          builder: (_, ref, _) => Column(
            children: [for (final i in ref.watch(extensionsProvider).items) ExtensionPage(item: i, onBack: () {})],
          ),
        ),
      ),
      session: fakeSession,
      language: _language,
      theme: _theme,
      overrides: [
        extensionsCoreProvider.overrideWithValue(
          FakeExtensions([
            fakeExtension(
              name: 'Koksha->OBS',
              origin: ExtensionOrigin.official,
              permissions: [ExtensionPermission.drawingsLocal],
            ),
          ]),
        ),
        drawingsPageCoreProvider.overrideWithValue(const _Page()),
      ],
    );
    c.read(extensionsProvider.notifier).start('');
    tester.view.physicalSize = const Size(620, 860);
    await tester.pump(const Duration(seconds: 13));
    await tester.pumpAndSettle();
    await shoot(tester, 'obs');
  });

  for (final phone in [false, true]) {
    testWidgets(phone ? 'what plays on a phone' : 'what plays in the title bar', (tester) async {
      // ignore: invalid_use_of_visible_for_testing_member
      debugPhoneOverride = phone;
      // ignore: invalid_use_of_visible_for_testing_member
      addTearDown(() => debugPhoneOverride = null);
      final frame = phone ? null : _frame;
      final container = await pumpWithClient(
        tester,
        _client(),
        const AppShell(),
        session: fakeSession,
        language: _language,
        theme: _theme,
        app: (screen) => AppRoot(
          frame: frame,
          home: Material(type: MaterialType.transparency, child: screen),
        ),
        overrides: [
          mainWindowFrameProvider.overrideWithValue(frame),
          soundTrackProvider.overrideWithValue(FakeTracks().open),
          attachmentFileProvider.overrideWithValue((a) async => File(a.name)),
          namedFileProvider.overrideWithValue((a) async => File(a.name)),
          extensionsCoreProvider.overrideWithValue(_extensions()),
        ],
      );
      if (phone) tester.view.physicalSize = const Size(412, 850);
      container.read(extensionsProvider.notifier).start('');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kate'));
      await tester.pumpAndSettle();
      final wave = tester.getRect(find.byType(AppVoiceMessage).first);
      await tester.tapAt(Offset(wave.left + 150, wave.top + 20));
      await tester.pumpAndSettle();
      if (phone) return shoot(tester, 'phoneplayer');
      await tester.tap(find.byTooltip(_t('Sound')));
      await tester.pumpAndSettle();
      await shoot(tester, 'player');
      tester.view.physicalSize = const Size(800, 560);
      await tester.pumpAndSettle();
      await shoot(tester, 'playermin');
    });
  }

  testWidgets('a YouTube clip', (tester) async {
    final client = _client();
    client.timelines['!a'] = [
      _msg('1', 'Anna', 'Look what a place'),
      _msg('2', 'Anna', 'https://youtu.be/dQw4w9WgXcQ', youtube: const ['dQw4w9WgXcQ']),
    ];
    final clips = FakeClips();
    final container = await pumpWithClient(
      tester,
      client,
      const AppShell(),
      session: fakeSession,
      language: _language,
      theme: _theme,
      overrides: [clipBackendProvider.overrideWithValue(clips), accountBackupProvider.overrideWithValue(null)],
    );
    tester.view.physicalSize = const Size(1000, 760);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Anna'));
    await tester.pumpAndSettle();
    await shoot(tester, 'clip');
    await tester.tap(find.byType(AspectRatio).last);
    await tester.pump();
    await tester.pump();
    clips.player.say(ClipEventKind.playing, at: 74000, of: 728000);
    await tester.pumpAndSettle();
    await shoot(tester, 'clipplays');
    container.read(clipProvider.notifier).setCorner(on: true);
    await tester.pumpAndSettle();
    await shoot(tester, 'clipcorner');
    tester.view.physicalSize = WindowShape.compact.size;
    container.read(clipProvider.notifier).setCorner(on: false);
    await tester.pumpAndSettle();
    await shoot(tester, 'clipcompact');
    container.read(clipProvider.notifier).close();
    await tester.pump(const Duration(minutes: 2));
  });

  testWidgets('the compact window', (tester) async {
    // ignore: invalid_use_of_visible_for_testing_member
    ActiveCallController.inCall = (_) => true;
    final window = FakeShaper();
    final container = await pumpWithClient(
      tester,
      _client(),
      const AppShell(),
      session: fakeSession,
      engine: FakeEngine()
        ..people = const [
          EngineParticipant(identity: '$_me|A', local: true, micOn: true),
          EngineParticipant(identity: 'Anna@example.org|A', micOn: true, speaking: true),
          EngineParticipant(identity: 'Bob@example.org|A'),
        ],
      language: _language,
      theme: _theme,
      app: (screen) => AppRoot(
        frame: _frame,
        home: Material(type: MaterialType.transparency, child: screen),
      ),
      overrides: [
        mainWindowFrameProvider.overrideWithValue(_frame),
        windowShaperProvider.overrideWithValue(window),
        settingsBackendProvider.overrideWithValue(
          MemorySettingsBackend({'appearance.theme': _theme.name, 'appearance.language': _language}),
        ),
        extensionsCoreProvider.overrideWithValue(_extensions()),
      ],
    );
    container.read(compactProvider.notifier).set(true);
    tester.view.physicalSize = WindowShape.compact.size;
    await tester.pumpAndSettle();
    await shoot(tester, 'compact');
    await tester.tap(find.byTooltip(_t('Menu')));
    await tester.pumpAndSettle();
    await shoot(tester, 'compactmenu');
    await tester.tap(find.byTooltip(_t('Close menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Anna'));
    await tester.pumpAndSettle();
    await shoot(tester, 'compactchat');
    await container.read(activeCallProvider.notifier).join('!g');
    await tester.pumpAndSettle();
    await shoot(tester, 'compactchatcall');
    await tester.tap(find.byTooltip(_t('Open the call')));
    await tester.pumpAndSettle();
    await shoot(tester, 'compactcall');
    container.read(voiceChatProvider.notifier).show();
    await tester.pumpAndSettle();
    await shoot(tester, 'compactcallchat');
    tester.view.physicalSize = WindowShape.compact.minimum;
    await tester.tap(find.byTooltip(_t('Back')));
    await tester.pumpAndSettle();
    await shoot(tester, 'compactmin');
  });

  testWidgets('drawing and the own stream', (tester) async {
    debugDisableShadows = false;
    addTearDown(() => debugDisableShadows = true);
    // ignore: invalid_use_of_visible_for_testing_member
    debugWindowsOverride = true;
    // ignore: invalid_use_of_visible_for_testing_member
    addTearDown(() => debugWindowsOverride = null);
    // ignore: invalid_use_of_visible_for_testing_member
    ActiveCallController.inCall = (_) => true;
    final engine = FakeEngine()
      ..people = const [
        EngineParticipant(identity: '$_me|A', local: true, micOn: true, screenOn: true, watching: true),
        EngineParticipant(identity: 'Anna@example.org|A', micOn: true),
        EngineParticipant(identity: 'Bob@example.org|A'),
      ];
    final container = await pumpWithClient(
      tester,
      _client(),
      Consumer(
        builder: (_, ref, _) => switch (ref.watch(activeCallProvider)) {
          final call? => CallPanel(call: call, compact: false),
          null => const SizedBox(),
        },
      ),
      session: fakeSession,
      engine: engine,
      language: _language,
      theme: _theme,
      overrides: [
        mainWindowFrameProvider.overrideWithValue(_frame),
        settingsBackendProvider.overrideWithValue(
          MemorySettingsBackend({'appearance.theme': _theme.name, 'appearance.language': _language}),
        ),
        extensionsCoreProvider.overrideWithValue(_extensions()),
      ],
    );
    tester.view.physicalSize = const Size(1200, 800);
    await container.read(activeCallProvider.notifier).join('!g');
    engine.changesForTest();
    await tester.pumpAndSettle();
    container.read(settingsProvider.notifier).set(ownPreviewSetting, false);
    await tester.pumpAndSettle();
    await shoot(tester, 'ownhidden');
    container.read(drawingProvider.notifier).openBoard(true);
    await tester.pumpAndSettle();
    await shoot(tester, 'draw');
    await tester.tap(find.byIcon(AppIcons.arrow));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(AppIcons.arrow));
    await tester.pumpAndSettle();
    await shoot(tester, 'drawshapes');
    await tester.tap(find.text(_t('Ellipse')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(_t('Colour and thickness')));
    await tester.pumpAndSettle();
    await shoot(tester, 'drawlook');
    await tester.tapAt(const Offset(4, 4));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(_t('More')).last);
    await tester.pumpAndSettle();
    await shoot(tester, 'drawmore');
  });

  testWidgets('pictures', (tester) async {
    debugDisableShadows = false;
    // ignore: invalid_use_of_visible_for_testing_member
    debugWindowsOverride = true;
    // ignore: invalid_use_of_visible_for_testing_member
    addTearDown(() => debugWindowsOverride = null);
    // ignore: invalid_use_of_visible_for_testing_member
    ActiveCallController.inCall = (_) => true;
    final engine = FakeEngine()
      ..people = const [
        EngineParticipant(identity: '$_me|A', local: true, micOn: true),
        EngineParticipant(identity: 'Anna@example.org|A', micOn: true, speaking: true),
        EngineParticipant(identity: 'Bob@example.org|A'),
      ];
    final client = _client();
    final container = await pumpWithClient(
      tester,
      client,
      const AppShell(),
      session: fakeSession,
      engine: engine,
      microphone: _microphone(),
      language: _language,
      theme: _theme,
      // A look is drawn by the root of the app itself.
      app: _look == null
          ? null
          // The screen becomes a phone on the way.
          : (screen) => LayoutBuilder(
              builder: (_, _) => AppRoot(
                frame: isAndroid ? null : _frame,
                home: Material(type: MaterialType.transparency, child: screen),
              ),
            ),
      overrides: [
        updaterProvider.overrideWithValue(const _Updater()),
        voiceRecorderProvider.overrideWithValue(_Recorder()),
        dataDirProvider.overrideWith((_) async => ''),
        attachmentFileProvider.overrideWithValue((a) async => File(a.name)),
        accountBackupProvider.overrideWithValue(null),
        extensionsCoreProvider.overrideWithValue(_extensions()),
        mediaDevicesProvider.overrideWith((_) => Stream.value(const [])),
        miniWindowProvider.overrideWithValue((_) {}),
        streamLagProvider.overrideWith((_, _) => Stream.value(_lag)),
        settingsBackendProvider.overrideWithValue(
          MemorySettingsBackend({
            'appearance.theme': _theme.name,
            'appearance.language': _language,
            'calls.mic_eq_points': '120:-30:3,2500:5:1,9000:-14:0.8',
          }),
        ),
      ],
    );
    tester.view.physicalSize = const Size(1280, 800);
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    await tester.pumpAndSettle();

    Future<void> tap(Finder f, {int buttons = 1}) async {
      await tester.tap(f, buttons: buttons);
      await tester.pumpAndSettle();
    }

    container.read(extensionsProvider.notifier).start('');
    final core = container.read(extensionsCoreProvider) as FakeExtensions;
    if (_look case final file?) {
      final look = jsonDecode(File(file).readAsStringSync()) as Map<String, dynamic>;
      // Without the flying ones: they never settle.
      if (look['look'] case final value?) core.push('weather', 'look', value);
      await tester.pumpAndSettle();
    }

    await tap(find.text('Anna'));
    await shoot(tester, 'chat');
    // Voice messages: with a text and without, and one being recorded.
    await tap(find.text('Kate'));
    await tap(find.text(_t('To text')).first);
    // The dot blinks while it is recorded: nothing to wait for.
    await tester.tap(find.byTooltip(_t('Record a voice message')));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    await shoot(tester, 'voicemsg');
    await tap(find.byTooltip(_t('Delete the recording')));
    await tap(find.text('Anna'));
    await tap(find.byTooltip(_t('More')));
    await tap(find.text(_t('Profile')));
    await shoot(tester, 'person');
    await tap(find.byTooltip(_t('Close', key: 'close')));
    await tap(find.byTooltip(_t('Menu')));
    await shoot(tester, 'menu');
    await tap(find.byType(AppStateButton));
    final over = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await over.addPointer(location: tester.getCenter(find.text(_t('Do not disturb'))));
    await over.moveTo(tester.getCenter(find.text(_t('Do not disturb'))) + const Offset(1, 0));
    await tester.pumpAndSettle();
    await shoot(tester, 'status');
    await tap(find.text(_t('For 1 hour')));
    await shoot(tester, 'statusset');
    await over.removePointer();
    await tap(find.byTooltip(_t('Close menu')));
    await tap(find.text('Friends'));
    await shoot(tester, 'group');
    client.pinned['!g'] = client.timelines['!g']!.sublist(0, 2);
    client.push(const ClientUpdate(muted: false, kind: UpdateKind.pins, roomId: '!g', users: []));
    await tester.pumpAndSettle();
    await shoot(tester, 'pins');
    // What lights up beside something lit, in the list, in the header and in a menu.
    final hand = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await hand.addPointer(location: Offset.zero);
    Future<void> point(Finder at, String name) async {
      await hand.moveTo(tester.getCenter(at));
      await tester.pumpAndSettle();
      await shoot(tester, name);
    }

    final rows = find.byType(AppChatRow);
    final here = rows.evaluate().toList().indexWhere((e) => (e.widget as AppChatRow).selected);
    await point(rows.at(here == 0 ? 1 : here - 1), 'hoverchat');
    await point(find.text('Friends').last, 'hoverheader');
    await tap(find.text('I can after nine', findRichText: true).last, buttons: 2);
    await shoot(tester, 'msgmenu');
    await point(find.text(_t('Select')), 'hovermenu');
    await hand.removePointer();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: tester.getCenter(find.text('Me too', findRichText: true).last));
    await mouse.moveBy(const Offset(2, 0));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 1100));
    await tester.pumpAndSettle();
    await shoot(tester, 'reactsmall');
    await mouse.moveTo(tester.getCenter(find.byType(AppReactionButton)));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    await shoot(tester, 'react');
    await mouse.removePointer();
    await tap(find.text('I can after nine', findRichText: true).last, buttons: 2);
    await tap(find.text(_t('Select')));
    await tap(find.text('Me too', findRichText: true).last);
    await shoot(tester, 'select');
    await tap(find.text('Me too', findRichText: true).last, buttons: 2);
    await shoot(tester, 'selectmenu');
    await tap(find.text(_t('Cancel selection')));
    unawaited(
      showAttachDialog(tester.element(find.byType(AppShell)), [
        Platform.environment['KOKSHA_PHOTO'] ?? 'assets/tray/tray.png',
        'notes.pdf',
      ], fileMax: 1 << 30),
    );
    await tester.pumpAndSettle();
    await shoot(tester, 'attach');
    await tap(find.text(_t('Cancel')).last);
    await tap(find.byTooltip(_t('Emoji and stickers')));
    await shoot(tester, 'emoji');
    await tester.enterText(find.byType(AppTextField).last, 'огонёк');
    await tester.pumpAndSettle();
    await shoot(tester, 'emojisearch');
    await tester.enterText(find.byType(AppTextField).last, '');
    await tester.pumpAndSettle();
    await tap(find.byTooltip(_t('Search in this chat')));
    await tester.enterText(find.byType(AppTextField).at(1), 'an');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    await shoot(tester, 'search');
    await tap(find.byTooltip(_t('Close')).last);
    core.push('weather', 'panel', {'icon': 'cloud-sun', 'title': '+4°', 'text': 'Рига', 'side': 'ветер 3 м/с'});
    await tester.pumpAndSettle();
    await shoot(tester, 'weather');
    core.push('weather', 'panel', {
      'icon': 'cloud-sun',
      'title': '+4°',
      'text': 'Рига, малооблачно',
      'side': 'ветер 3 м/с, от -1° до +7°',
      'cells': [
        for (final (i, icon) in const ['cloud', 'sun', 'rain', 'storm', 'snow'].indexed)
          {'top': '${12 + i * 3}:00', 'icon': icon, 'bottom': '+${5 - i}°'},
      ],
    });
    await tester.pumpAndSettle();
    await shoot(tester, 'weathercard');
    core.push('weather', 'panel', null);
    final usual = core.items;
    core.items = [
      fakeExtension(
        name: 'RageMode',
        toggle: const ExtensionSwitch(on_: '🤬', off: '🙂', color: '#e5352b', caps: true),
      ),
      for (final (i, icon) in const ['🎨', '🎚️', '🎧', '🌍', '⛅', '🤡', '🖱️'].indexed)
        fakeExtension(
          name: 'Extension $i',
          paused: i == 2,
          toggle: ExtensionSwitch(on_: icon, off: icon, caps: false),
        ),
    ];
    container.read(extensionsProvider.notifier).read();
    await tester.pumpAndSettle();
    await shoot(tester, 'switches');
    container.read(sidebarFoldProvider.notifier)
      ..drag(-600, from: 340, strip: 84)
      ..drop();
    await tester.pumpAndSettle();
    await shoot(tester, 'stripchats');
    container.read(sidebarFoldProvider.notifier)
      ..drag(256, from: 84, strip: 84)
      ..drop();
    await tester.pumpAndSettle();
    core.items = usual;
    container.read(extensionsProvider.notifier).read();
    await tester.pumpAndSettle();
    await tap(find.text(_t('Servers')));
    await shoot(tester, 'servers');
    await tap(find.text('Koksha').last);
    await shoot(tester, 'server');
    await tap(find.byTooltip(_t('Show the list with names')));
    await shoot(tester, 'members');
    container.read(sidebarFoldProvider.notifier)
      ..drag(-600, from: 340, strip: 84)
      ..drop();
    await tester.pumpAndSettle();
    await shoot(tester, 'stripserver');
    container.read(sidebarFoldProvider.notifier)
      ..drag(256, from: 84, strip: 84)
      ..drop();
    await tester.pumpAndSettle();
    await tap(find.byTooltip(_t('Settings')));
    for (final (i, name) in const [
      'Voice and microphone',
      'Personalisation',
      'Security',
      'Camera and stream',
      'Stickers',
      'Hotkeys',
      'Accounts',
      'App',
    ].indexed) {
      await tap(find.text(_t(name)).first);
      await shoot(tester, 'settings$i');
      if (i == 0) {
        final noise = find.text(_t('Noise removal'), skipOffstage: false);
        await tester.ensureVisible(noise);
        await tester.pumpAndSettle();
        await tap(find.text(_t('Maximum', key: 'voiceLevelMost')));
        await tester.scrollUntilVisible(find.text(_t('Silence between words')), 200, scrollable: _page(noise));
        await tester.pumpAndSettle();
        await shoot(tester, 'settingsvoice');
        container.read(extensionsProvider.notifier).pause(microphoneExtension, on: false);
        await tester.pumpAndSettle();
        await shoot(tester, 'settingsrack');
        for (final module in const ['Cleaning and volume', 'Gate', 'Equalizer', 'Compressor']) {
          final title = find.descendant(
            of: find.byType(AppRackModule, skipOffstage: false),
            matching: find.text(_t(module), skipOffstage: false),
          );
          await tester.ensureVisible(title);
          await tester.pumpAndSettle();
          await tap(title);
          await tester.pump(const Duration(milliseconds: 100));
          await shoot(tester, 'rack-${module.split(' ').last.toLowerCase()}');
        }
      }
    }
    await tap(find.text(_t('Extensions')).first);
    await shoot(tester, 'extensions');
    await tap(find.text(_t('Catalogue')));
    await shoot(tester, 'catalogue');
    await tap(find.text(_t('All extensions')));
    await tap(find.byTooltip(_t('Options')).first);
    await shoot(tester, 'extension');
    await tap(find.text(_t('Profile')).first);
    await shoot(tester, 'settings');
    await tap(find.text(_t('App')).first);
    await shoot(tester, 'settingsapp');
    await tap(find.byTooltip(_t('Close')));
    await tap(find.byTooltip(_t('Menu')));
    await tap(find.text(_t('Contacts')));
    await shoot(tester, 'contacts');
    await tap(find.byTooltip(_t('Close')));
    await tap(find.text('Lounge').first);
    engine.changesForTest();
    await tester.pumpAndSettle();
    await shoot(tester, 'voice');
    container.read(sidebarFoldProvider.notifier)
      ..drag(-600, from: 340, strip: 84)
      ..drop();
    await tester.pumpAndSettle();
    await shoot(tester, 'stripvoice');
    container.read(sidebarFoldProvider.notifier)
      ..drag(256, from: 84, strip: 84)
      ..drop();
    await tester.pumpAndSettle();
    tester.view.physicalSize = const Size(800, 560);
    await tester.pumpAndSettle();
    await shoot(tester, 'voicemin');
    tester.view.physicalSize = const Size(1280, 800);
    await tester.pumpAndSettle();
    engine.people = const [
      EngineParticipant(identity: '$_me|A', local: true, micOn: true),
      EngineParticipant(identity: 'Anna@example.org|A', micOn: true, screenOn: true),
      EngineParticipant(identity: 'Bob@example.org|A'),
    ];
    engine.changesForTest();
    await tester.pumpAndSettle();
    await tap(find.byTooltip(_t('Voice channel chat')).last);
    await shoot(tester, 'voicescreen');
    // Choosing what to share, in the usual and in the smallest window.
    // ignore: invalid_use_of_visible_for_testing_member
    debugWindowsOverride = true;
    engine.sources = [
      for (final (i, name) in ['1', '2'].indexed) ScreenSource(id: 's$i', name: 'Screen $name', window: false),
      for (final (i, name) in ['Koksha', 'Notes', 'Browser', 'Files', 'Music', 'Editor', 'Terminal'].indexed)
        ScreenSource(id: 'w$i', name: name, window: true, minimized: i.isOdd),
    ];
    await tap(find.byTooltip(_t('Share screen')).last);
    await tap(find.text('Notes'));
    await shoot(tester, 'share');
    tester.view.physicalSize = const Size(800, 560);
    await tester.pumpAndSettle();
    await shoot(tester, 'sharemin');
    tester.view.physicalSize = const Size(1280, 800);
    await tap(find.text(_t('Cancel')));
    // ignore: invalid_use_of_visible_for_testing_member
    debugWindowsOverride = null;
    engine.people = const [
      EngineParticipant(identity: '$_me|A', local: true, micOn: true, screenOn: true),
      EngineParticipant(identity: 'Anna@example.org|A', micOn: true, screenOn: true, watching: true),
    ];
    engine.watched['Anna@example.org|A'] = ScreenWatch.full;
    engine.changesForTest();
    await tester.pumpAndSettle();
    await shoot(tester, 'twostreams');
    await tap(find.byTooltip(_t('Side by side')));
    await shoot(tester, 'sidebyside');
    await tap(find.byType(AppVideoTile).last);
    await tap(find.byTooltip(_t('Shrink into the grid')));
    await shoot(tester, 'streamgrid');
    await tap(find.text(_t('Chats')));
    await tap(find.byTooltip(_t('Hang up')).first);
    // The end of a call takes real time.
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tap(find.text('Anna').first);
    await tester.tap(find.byTooltip(_t('Call')));
    await tester.pump(const Duration(seconds: 1));
    // The "Call?" window pulses, so waiting until everything stops is
    // impossible.
    await tester.tap(find.byIcon(AppIcons.call).last);
    await tester.pump(const Duration(seconds: 1));
    engine.changesForTest();
    await tester.pump(const Duration(seconds: 1));
    await shoot(tester, 'chatcall');
    await tester.tap(find.byTooltip(_t('Microphone settings', key: 'micOptions')));
    await tester.pump(const Duration(seconds: 1));
    await shoot(tester, 'micpanel');
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump(const Duration(seconds: 1));
    // The window at its smallest size, the call stretched to the limit.
    tester.view.physicalSize = const Size(800, 560);
    await tester.pump(const Duration(seconds: 1));
    await shoot(tester, 'chatcallmin');
    tester.view.physicalSize = const Size(1280, 800);
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.byTooltip(_t('Expand the call')));
    await tester.pump(const Duration(seconds: 1));
    await shoot(tester, 'chatcallwide');
    await tester.tap(find.byTooltip(_t('Show the chat')));
    await tester.pump(const Duration(seconds: 1));
    await shoot(tester, 'chatcallwidechat');
    await tester.tap(find.byTooltip(_t('Show the messages below')));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.byTooltip(_t('Open the whiteboard')));
    await tester.pump(const Duration(seconds: 1));
    await tester.timedDragFrom(const Offset(860, 160), const Offset(150, 60), const Duration(milliseconds: 300));
    await tester.pump(const Duration(seconds: 1));
    await shoot(tester, 'board');
    await tester.tap(find.byTooltip(_t('Hang up')).first);
    await tester.pump(const Duration(seconds: 1));
    // A phone.
    // ignore: invalid_use_of_visible_for_testing_member
    debugPhoneOverride = true;
    // ignore: invalid_use_of_visible_for_testing_member
    addTearDown(() => debugPhoneOverride = null);
    // ignore: invalid_use_of_visible_for_testing_member
    debugWindowsOverride = false;
    // ignore: invalid_use_of_visible_for_testing_member
    debugLinuxOverride = false;
    // ignore: invalid_use_of_visible_for_testing_member
    addTearDown(() => debugLinuxOverride = null);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    tester.view.physicalSize = const Size(412, 850);
    await tester.pump(const Duration(seconds: 1));
    await shoot(tester, 'phonechat');
    await tap(find.byTooltip(_t('Emoji and stickers')));
    await shoot(tester, 'phoneemoji');
    await tap(find.byTooltip(_t('Emoji and stickers')));
    await tap(find.byType(AppBubble).last);
    await shoot(tester, 'phonemsg');
    await tester.tapAt(const Offset(4, 4));
    await tester.pumpAndSettle();
    await tester.longPress(find.byType(AppBubble).last);
    await tester.pumpAndSettle();
    await shoot(tester, 'phoneselect');
    await tap(find.byTooltip(_t('Cancel')));
    await tap(find.byType(AppBackButton));
    await shoot(tester, 'phone');
    final search = find.byType(AppTextField).first;
    await tester.enterText(search, 'an');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    await shoot(tester, 'phonesearch');
    await tester.enterText(search, '');
    await tester.pumpAndSettle();
    final notices = ProviderScope.containerOf(tester.element(find.byType(AppShell))).read(noticesProvider.notifier);
    for (final text in ['The keys are on the table', 'See you at seven? I will bring the cake and the long cable']) {
      notices.add(payload: '!x', address: '@anna:x', title: 'Anna', text: text);
    }
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await shoot(tester, 'phonenotices');
    notices.clear();
    await tester.pump(const Duration(seconds: 1));
    await tap(find.byTooltip(_t('Menu')));
    await shoot(tester, 'phonemenu');
    await tap(find.byType(AppStateButton));
    await shoot(tester, 'phonestatus');
    await tap(find.text(_t('Do not disturb')).last);
    await shoot(tester, 'phonestatustime');
    await tap(find.text(_t('Forever')));
    await tap(find.text(_t('Settings')));
    await shoot(tester, 'phonesettings');
    await tap(find.text(_t('Voice and microphone')));
    await shoot(tester, 'phonevoice');
    await tap(find.byTooltip(_t('Close')));
    await tap(find.text('Anna').first);
    await tester.tap(find.byTooltip(_t('Call')));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.byIcon(AppIcons.call).last);
    await tester.pump(const Duration(seconds: 1));
    engine.changesForTest();
    await tester.pump(const Duration(seconds: 1));
    await shoot(tester, 'phonecall');
    await tester.tap(find.byTooltip(_t('Hide the chat', key: 'voiceChatHide')));
    await tester.pump(const Duration(seconds: 1));
    await shoot(tester, 'phonefullcall');
    await tester.tap(find.byTooltip(_t('Hang up')).first);
    await tester.pump(const Duration(seconds: 1));
    debugDisableShadows = true;
    debugDefaultTargetPlatformOverride = null;
  });
}
