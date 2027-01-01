import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/app/shell/home_screen.dart';
import 'package:koksha/core/clipboard.dart';
import 'package:koksha/core/media/video.dart';
import 'package:koksha/core/messaging/messaging.dart';
import 'package:koksha/core/web/web_page.dart';
import 'package:koksha/features/chats/state/chats_state.dart';
import 'package:koksha/features/chats/state/stickers_state.dart';
import 'package:koksha/features/chats/ui/composer.dart';
import 'package:koksha/features/chats/ui/sticker_maker.dart';
import 'package:koksha/features/chats/ui/texts.dart';
import 'package:koksha/features/chats/ui/youtube_card.dart';
import 'package:koksha/ui/kit/kit.dart';
import 'package:koksha/ui/theme/themes.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_client.dart';

const _dm = '!d@example.org';
const _group = '!g@example.org';
const _peer = 'anna@example.org';

RoomItem _room(String id, RoomKind kind, String title) => RoomItem(
  canInvite: true,
  canCreateChannels: true,
  proposals: 0,
  roomId: id,
  kind: kind,
  title: title,
  peer: kind == RoomKind.dm ? _peer : null,
  memberCount: 2,
  unread: 0,
  myRole: Role.member,
  peerDeleted: false,
  unused: false,
  archived: false,
  pinned: false,
  muted: false,
  markedUnread: false,
);

FakeClient _client() =>
    FakeClient()..roomList = [_room(_dm, RoomKind.dm, 'Anna'), _room(_group, RoomKind.group, 'Friends')];

class _Clipboard implements SystemClipboard {
  Uint8List? picture;
  List<String> paths = [];
  Uint8List? copied;

  @override
  Future<Uint8List?> image() async => picture;
  @override
  Future<List<String>> files() async => paths;
  @override
  Future<bool> setImage(Uint8List bytes) async {
    copied = bytes;
    return true;
  }
}

class _Web implements WebBackend, WebSurface {
  final opened = <String>[];
  Rect? rect;
  bool visible = false;
  bool closed = false;

  @override
  Future<WebSurface?> open(String url, {required String referer}) async {
    opened.add('$url $referer');
    return this;
  }

  @override
  void place(Rect r, ({double top, double bottom}) clip, {required bool visible}) {
    if (visible) rect = r;
    this.visible = visible;
  }

  @override
  bool get failed => false;
  @override
  void close() => closed = true;
}

/// A 4×2 clip, ten frames of 100 ms.
class _Frames implements FrameSource {
  var _at = 0;
  bool closed = false;

  @override
  int get width => 4;
  @override
  int get height => 2;
  @override
  int get durationMs => 1000;

  @override
  Future<RawFrame?> next(int fromMs) async {
    while (_at * 100 < fromMs) {
      _at++;
    }
    if (_at >= 10) return null;
    return (width: 4, height: 2, ts: _at++ * 100, bgra: Uint8List(32));
  }

  @override
  Future<void> seek(int ms) async => _at = ms ~/ 100;
  @override
  void close() => closed = true;
}

class _Video implements VideoBackend {
  final source = _Frames();

  @override
  bool get supported => true;
  @override
  Future<FrameSource?> frames(String path, Size limit) async => source;
  @override
  Future<SoundTrack?> sound(String path) async => null;
  @override
  Future<void> nextTick() => Future.delayed(const Duration(milliseconds: 5));
}

Finder get _field => find.byType(EditableText).last;

Future<void> _key(WidgetTester tester, LogicalKeyboardKey key, {bool ctrl = false}) async {
  if (ctrl) await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  await tester.sendKeyEvent(key);
  if (ctrl) await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  await tester.pumpAndSettle();
}

Future<_Clipboard> _open(WidgetTester tester, FakeClient client, String room, {List<Override> more = const []}) async {
  final clipboard = _Clipboard();
  await pumpWithClient(
    tester,
    client,
    const HomeScreen(),
    overrides: [clipboardProvider.overrideWithValue(clipboard), ...more],
  );
  await tester.tap(find.text(room));
  await tester.pumpAndSettle();
  return clipboard;
}

void main() {
  test('emoji alone are large', () {
    expect(isEmojiOnly('😂'), isTrue);
    expect(isEmojiOnly(' ❤️ 👍🏽 '), isTrue);
    expect(isEmojiOnly('👨‍👩‍👧'), isTrue);
    expect(isEmojiOnly('😂😂😂😂'), isFalse);
    expect(isEmojiOnly('ok 👍'), isFalse);
    expect(isEmojiOnly('12'), isFalse);
    expect(isEmojiOnly(''), isFalse);
  });

  testWidgets('draft: seen in the list, returns to the field, an edit does not touch it', (tester) async {
    final client = _client()
      ..timelines = {
        _dm: [message(r'$1', 'me@example.org', 'first', mine: true)],
      };
    await _open(tester, client, 'Anna');
    await tester.enterText(_field, 'unfin');
    await tester.pump(const Duration(milliseconds: 500));
    expect(client.local['draft:$_dm'], 'unfin');

    await tester.tap(find.text('Friends'));
    await tester.pumpAndSettle();
    expect(find.text('Draft: unfin', findRichText: true), findsOneWidget);
    await tester.tap(find.text('Anna'));
    await tester.pumpAndSettle();
    expect(tester.widget<EditableText>(_field).controller.text, 'unfin');

    // Arrow up edits the last own message if the field is empty.
    await tester.enterText(_field, '');
    await tester.pump();
    await _key(tester, LogicalKeyboardKey.arrowUp);
    expect(find.text('Editing message'), findsOneWidget);
    expect(tester.widget<EditableText>(_field).controller.text, 'first');
    expect(client.local['draft:$_dm'], '');
    await _key(tester, LogicalKeyboardKey.escape);
    expect(find.text('Editing message'), findsNothing);
    expect(tester.widget<EditableText>(_field).controller.text, '');
  });

  testWidgets('after "Reply" one can type at once, and one click returns to the field', (tester) async {
    final client = _client()..timelines[_dm] = [message(r'$1', _peer, 'Hello there', seq: 1)];
    await _open(tester, client, 'Anna');
    bool typing() => tester.testTextInput.hasAnyClients;
    EditableTextState field() =>
        tester.state(find.descendant(of: find.byType(Composer), matching: find.byType(EditableText)));
    Future<void> press(Finder f, {int buttons = 1}) async {
      await tester.tap(f, buttons: buttons, kind: PointerDeviceKind.mouse);
      await tester.pumpAndSettle();
    }

    final text = find.descendant(of: find.byType(AppMessageRow), matching: find.byType(EditableText));
    await press(text);
    expect(field().widget.focusNode.hasFocus, isFalse);
    await press(text, buttons: 2);
    await press(find.text('Reply'));
    expect(field().widget.focusNode.hasFocus, isTrue);
    expect(typing(), isTrue);
    await press(text);
    await press(find.byWidget(field().widget));
    expect(field().widget.focusNode.hasFocus, isTrue);
    expect(typing(), isTrue);
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

  testWidgets('paste: text into the field, files into the send window, under a spoiler', (tester) async {
    final client = _client();
    final clipboard = await _open(tester, client, 'Anna');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async => call.method == 'Clipboard.getData' ? {'text': 'from clipboard'} : null,
    );
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await tester.showKeyboard(_field);
    await _key(tester, LogicalKeyboardKey.keyV, ctrl: true);
    expect(tester.widget<EditableText>(_field).controller.text, 'from clipboard');
    await tester.enterText(_field, '');

    final dir = Directory.systemTemp.createTempSync('paste');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/cat.png')..writeAsBytesSync(onePixelPng);
    clipboard.paths = [file.path, dir.path];
    await _key(tester, LogicalKeyboardKey.keyV, ctrl: true);
    expect(find.text('cat.png'), findsOneWidget, reason: 'the folder is skipped');
    await tester.tap(find.text('Hide under a spoiler'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(AppButton, 'Send'));
    await tester.pumpAndSettle();
    expect(client.calls, containsAllInOrder(['upload cat.png', 'send $_dm  spoiler files=1']));
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('files dropped into a chat ask how to send', (tester) async {
    final client = _client();
    final c = await pumpWithClient(tester, client, const HomeScreen());
    await tester.tap(find.text('Anna'));
    await tester.pumpAndSettle();
    final dir = Directory.systemTemp.createTempSync('drop');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/report.pdf')..writeAsStringSync('x');
    c.read(droppedFilesProvider(_dm).notifier).add([file.path]);
    await tester.pumpAndSettle();
    expect(find.text('report.pdf'), findsOneWidget);
    expect(find.text('Hide under a spoiler'), findsNothing);
    expect(find.text('Disappearing message'), findsOneWidget);
  });

  testWidgets('who has read — joined the group', (tester) async {
    final client = _client()
      ..timelines = {
        _group: [message(r'$1', _peer, 'hi all')],
      }
      ..readersOf = {
        r'$1': [const ReaderItem(address: 'boris@example.org', name: 'Boris')],
      };
    await _open(tester, client, 'Friends');
    await tester.tap(find.text('hi all', findRichText: true), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    // How many, and beside the item under the mouse, who.
    expect(find.text('Read by'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('Reactions'), findsNothing);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(find.text('Read by')));
    await tester.pumpAndSettle();
    expect(find.text('Boris'), findsOneWidget);
    await mouse.removePointer();
    // A press gives the same in a dialog: a finger has no hover.
    await tester.tap(find.text('Read by'));
    await tester.pumpAndSettle();
    expect(find.text('Boris'), findsOneWidget);
  });

  testWidgets('the menu of an own message: when it was read, who reacted and when', (tester) async {
    final now = DateTime.now();
    final at = DateTime(now.year, now.month, now.day, 0, 5).millisecondsSinceEpoch;
    final client = _client()
      ..timelines = {
        _dm: [
          message(
            r'$1',
            'me@example.org',
            'see you at seven',
            mine: true,
            read: true,
            reactions: const [
              ReactionGroup(
                key: '🔥',
                count: 1,
                mine: false,
                users: [ReactionUser(address: _peer, name: 'Anna')],
              ),
            ],
          ),
          message(r'$2', 'me@example.org', 'and bring a cable', mine: true),
        ],
      }
      ..readersOf = {
        r'$1': [ReaderItem(address: _peer, name: 'Anna', at: at)],
      }
      ..reactorsOf = {
        r'$1': [ReactorItem(address: _peer, name: 'Anna', key: '🔥', at: at)],
      };
    await _open(tester, client, 'Anna');
    await tester.tap(find.text('see you at seven', findRichText: true), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    expect(find.text('Read today at 00:05'), findsOneWidget);
    await tester.tap(find.text('Reactions'));
    await tester.pumpAndSettle();
    expect(find.text('today at 00:05'), findsOneWidget);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();

    await tester.tap(find.text('and bring a cable', findRichText: true), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    expect(find.text('Not read yet'), findsOneWidget);
    expect(find.text('Reactions'), findsNothing);
  });

  testWidgets('YouTube plays in place and closes', (tester) async {
    final web = _Web();
    final client = _client()
      ..timelines = {
        _dm: [
          message(r'$1', _peer, 'https://youtu.be/dQw4w9WgXcQ', youtube: const ['dQw4w9WgXcQ']),
        ],
      };
    await _open(tester, client, 'Anna', more: [webBackendProvider.overrideWithValue(web)]);
    await tester.tap(find.byType(YoutubeCard));
    await tester.pumpAndSettle();
    expect(web.opened.single, contains('/embed/dQw4w9WgXcQ?autoplay=1'));
    expect(web.opened.single, endsWith('https://example.org'));
    expect(web.visible, isTrue);
    expect(web.rect!.size, const Size(480, 270));

    // A menu was opened on top: the page would cover it.
    await tester.tap(find.text('Friends'), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    expect(web.visible, isFalse);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(web.visible, isTrue);

    // A panel over the chat that is not a new screen: the page hides under it too.
    final panel = OverlayEntry(
      builder: (_) => const Positioned.fill(child: ColoredBox(color: Color(0xFF000000))),
    );
    Overlay.of(tester.element(find.byType(YoutubeCard))).insert(panel);
    await tester.pump();
    await tester.pump();
    expect(web.visible, isFalse);
    panel.remove();
    await tester.pump();
    await tester.pump();
    expect(web.visible, isTrue);

    await tester.tap(find.byTooltip('Close').last);
    await tester.pumpAndSettle();
    expect(web.closed, isTrue);
  });

  testWidgets('volume of a narrow video: a slider above the sound button', (tester) async {
    var volume = 1.0;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildThemeData(tokensFor(AppThemeId.dark)),
        home: Material(
          child: Center(
            child: SizedBox(
              width: 280,
              height: 200,
              child: StatefulBuilder(
                builder: (_, setState) => AppVideoPlayer(
                  frame: null,
                  playing: true,
                  position: Duration.zero,
                  duration: const Duration(seconds: 5),
                  volume: volume,
                  onToggle: () => fail('the video must go on'),
                  onSeek: (_) {},
                  onVolume: (v) => setState(() => volume = v),
                  onExpand: () {},
                  playTooltip: 'Play',
                  pauseTooltip: 'Pause',
                  volumeTooltip: 'Sound',
                  expandTooltip: 'Expand',
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(find.byType(AppVideoPlayer)));
    await tester.pump();
    // Only the position until the mouse is over the sound.
    expect(find.byType(AppSlider), findsOneWidget);
    final sound = tester.getCenter(find.byTooltip('Sound'));
    await mouse.moveTo(sound);
    await tester.pump();
    expect(find.byType(AppSlider), findsNWidgets(2));
    final slider = tester.getRect(find.byType(AppSlider).last);
    // The way from the button to the slider has no gap.
    for (var y = sound.dy; y > slider.center.dy; y -= 4) {
      await mouse.moveTo(Offset(sound.dx, y));
      await tester.pump();
    }
    expect(find.byType(AppSlider), findsNWidgets(2));
    await mouse.moveTo(slider.center);
    await mouse.down(slider.center);
    await tester.pump(const Duration(milliseconds: 200));
    expect(volume, closeTo(0.5, 0.05));
    // Down is quieter; dragging goes on outside the video.
    await mouse.moveTo(slider.center + const Offset(0, 5));
    await mouse.moveTo(const Offset(5, 320));
    await tester.pump(const Duration(milliseconds: 100));
    expect(volume, inExclusiveRange(0, 0.45));
    await mouse.up();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(AppSlider), findsNothing);
  });

  testWidgets('video: the first frame, running time, the end, seeking', (tester) async {
    final backend = _Video();
    await tester.runAsync(() async {
      final v = (await VideoPlayback.open(backend, 'x'))!;
      expect(v.frame, isNotNull);
      expect(v.aspect, 2);
      await v.play();
      expect(v.playing, isTrue);
      await Future<void>.delayed(const Duration(milliseconds: 350));
      await v.pause();
      expect(v.position.inMilliseconds, inInclusiveRange(300, 700));
      await v.seek(const Duration(milliseconds: 900));
      await v.play();
      await Future<void>.delayed(const Duration(milliseconds: 400));
      expect(v.playing, isFalse, reason: 'it has ended');
      v.dispose();
    });
    expect(backend.source.closed, isTrue);
  });

  testWidgets('sticker from a picture: the outline adds a white edge, a GIF stays itself', (tester) async {
    await tester.runAsync(() async {
      final png = Uint8List.fromList(onePixelPng);
      final plain = await decodeImageFromList(await renderSticker(png, outline: false));
      expect((plain.width, plain.height), (512, 512));
      final framed = await decodeImageFromList(await renderSticker(png, outline: true));
      expect((framed.width, framed.height), (512, 512));
      final gif = Uint8List.fromList([0x47, 0x49, 0x46, 0x38]);
      expect(await renderSticker(gif, outline: false), same(gif));
    });
  });

  testWidgets('recent emoji are the first ones and are kept with the account', (tester) async {
    final client = _client()..prefs['recent_emoji'] = '["🦊","🐙"]';
    await pumpWithClient(tester, client, const HomeScreen());
    await tester.tap(find.text('Friends').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Emoji and stickers').last);
    await tester.pumpAndSettle();
    expect(find.text('Recent'), findsOneWidget);
    await tester.tap(find.text('🐙').first);
    await tester.pumpAndSettle();
    expect(client.prefs['recent_emoji'], '["🐙","🦊"]');
    // Nothing moves under the mouse while the panel is open.
    double left(String emoji) =>
        tester.getCenter(find.descendant(of: find.byType(AppEmojiPicker), matching: find.text(emoji)).first).dx;
    expect(left('🦊'), lessThan(left('🐙')));
  });

  testWidgets('recent stickers are kept with the account', (tester) async {
    final client = _client();
    final c = await pumpWithClient(tester, client, const HomeScreen());
    const pack = StickerPackRef(uri: 'koksha-file://p', key: 'k', sha256: 's', name: 'Animals', own: false);
    Sticker sticker(String id) => Sticker(
      id: id,
      emoji: '😺',
      file: Attachment(uri: 'koksha-file://$id', name: 'a', mime: 'image/png', size: BigInt.one, key: 'k', sha256: id),
    );
    final recent = c.read(recentStickersProvider.notifier);
    recent
      ..use(pack, sticker('a'))
      ..use(pack, sticker('b'))
      ..use(pack, sticker('a'));
    expect([for (final r in c.read(recentStickersProvider)) r.sticker.id], ['a', 'b']);
    expect(c.read(recentStickersProvider).first.pack, pack);
    expect(client.prefs['recent_stickers'], contains('koksha-file://b'));
  });

  testWidgets('a deleted pack leaves recent and favorite stickers, whatever was in it', (tester) async {
    final c = await pumpWithClient(tester, _client(), const HomeScreen());
    StickerPackRef pack(String uri, String name, {bool own = true}) =>
        StickerPackRef(uri: uri, key: 'k', sha256: uri, name: name, own: own);
    Sticker sticker(String id) => Sticker(
      id: id,
      file: Attachment(uri: 'koksha-file://$id', name: 'a', mime: 'image/png', size: BigInt.one, key: 'k', sha256: id),
    );
    final recent = c.read(recentStickersProvider.notifier), favorites = c.read(favoriteStickersProvider.notifier);
    for (final (p, id) in [
      (pack('p1', 'Cats'), 'before editing'),
      (pack('p2', 'Cats'), 'now'),
      (pack('p3', 'Dogs'), 'other'),
      (pack('p4', 'Cats', own: false), 'of a friend'),
    ]) {
      recent.use(p, sticker(id));
      await favorites.add(p, sticker(id));
    }
    await recent.removeFiles({}, pack: pack('p2', 'Cats'));
    await favorites.removeFiles({}, pack: pack('p2', 'Cats'));
    expect([for (final r in c.read(recentStickersProvider)) r.sticker.id], ['of a friend', 'other']);
    expect([for (final r in c.read(favoriteStickersProvider)) r.sticker.id], ['of a friend', 'other']);
  });

  testWidgets('message field menu: replacing a misspelled word, the dictionary', (tester) async {
    final learned = <String>[];
    final text = TextEditingController();
    addTearDown(text.dispose);
    await pumpWithClient(
      tester,
      _client(),
      AppSpell(
        service: _Spell(),
        learn: learned.add,
        child: Center(child: AppTextField(controller: text, maxLines: 3)),
      ),
    );
    await tester.enterText(find.byType(EditableText), 'helo');
    await tester.pumpAndSettle();
    final word = tester.getTopLeft(find.byType(EditableText)) + const Offset(10, 10);
    await tester.tapAt(word, buttons: kSecondaryButton, kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
    await tester.tap(find.text('hello'));
    await tester.pumpAndSettle();
    expect(text.text, 'hello');

    await tester.enterText(find.byType(EditableText), 'helo');
    await tester.pumpAndSettle();
    await tester.tapAt(word, buttons: kSecondaryButton, kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add to dictionary'));
    await tester.pumpAndSettle();
    expect(learned, ['helo']);
    expect(text.text, 'helo');
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));
}

class _Spell implements SpellCheckService {
  @override
  Future<List<SuggestionSpan>?> fetchSpellCheckSuggestions(Locale locale, String text) async => [
    if (text.startsWith('helo')) const SuggestionSpan(TextRange(start: 0, end: 4), ['hello', 'help']),
  ];
}
