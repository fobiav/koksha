import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/app/app_shell.dart';
import 'package:koksha/core/feel/feel.dart';
import 'package:koksha/core/messaging/messaging.dart';
import 'package:koksha/core/sound/sound_themes.dart';
import 'package:koksha/ui/kit/kit.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_client.dart';
import 'support/fake_engine.dart' show FakeSounds;

class _Voice implements FeelVoice {
  final said = <String>[];

  @override
  void knock({double pitch = 1, double gain = 1}) => said.add('knock');
  @override
  void boom(double power) => said.add('boom');
  @override
  void act(String name) => said.add(name);
  @override
  void emoji(String emoji) => said.add(emoji);
  @override
  void ignite() => said.add('ignite');
  @override
  void fire(double level) {
    if (said.lastOrNull != 'fire') said.add('fire');
  }

  List<String> take() {
    final out = [...said];
    said.clear();
    return out;
  }
}

class _Synth implements Synth {
  final played = <List<SynthPiece>>[];

  @override
  void play(List<SynthPiece> pieces, double volume, {double? lowpass, double? hall}) => played.add(pieces);
  @override
  void fire(double level, double volume) {}
}

FeelSpec _spec([Map<String, dynamic> more = const {}]) => Feel.parse(<String, dynamic>{...more})!.spec;

void main() {
  test('whatever an extension sends, the app gets sane values', () {
    expect(Feel.parse(null), isNull);
    expect(Feel.parse('loud'), isNull);
    final feel = Feel.parse(<String, dynamic>{
      'style': {
        'face': ['red'],
        'side': '#00ff00',
        'pixel': 1000,
        'depth': [5, -5],
      },
      'shake': 90,
      'volume': double.nan,
      'rage': -4,
      'title': 'x' * 100,
      'tunes': {
        'ring': {
          'notes': [
            [69, 0, 100],
            ['?'],
            7,
          ],
          'every': 0,
        },
        'message': 5,
      },
      'emoji': {
        '👍': {'fly': 'nowhere', 'tune': 'ring'},
      },
    })!;
    expect(feel.spec.style.face, FeelStyle.arcade.face);
    expect(feel.spec.style.side.toARGB32(), 0xFF00FF00);
    expect(feel.spec.style.pixel, 12);
    expect(feel.spec.style.depth, const Offset(1, -1));
    expect(feel.spec.shake, 1);
    expect(feel.sound.volume, 0.45);
    expect(feel.spec.rage, 0);
    expect(feel.spec.rageTitle, hasLength(16));
    expect(feel.sound.tunes['ring']!.notes.single.length, 3);
    expect(feel.sound.tunes['ring']!.every, 0.5, reason: 'never without a pause');
    expect(feel.spec.emoji['👍'], FeelFly.up);
  });

  Future<(_Voice, ValueNotifier<FeelSpec?>, FakeClient)> open(WidgetTester tester, FeelSpec? spec) async {
    final voice = _Voice();
    final now = ValueNotifier(spec);
    addTearDown(now.dispose);
    final client = FakeClient()
      ..roomList = [
        const RoomItem(
          canInvite: true,
          canCreateChannels: true,
          proposals: 0,
          roomId: '!g',
          kind: RoomKind.group,
          title: 'Friends',
          memberCount: 3,
          unread: 0,
          myRole: Role.owner,
          peerDeleted: false,
          unused: false,
          pinned: false,
          muted: false,
          archived: false,
          markedUnread: false,
          mentioned: false,
          mentionsQuiet: false,
          groupMentionsQuiet: false,
        ),
      ]
      ..timelines = {
        '!g': [message('m1', 'Anna@example.org', 'hi')],
      };
    await pumpWithClient(
      tester,
      client,
      ValueListenableBuilder(
        valueListenable: now,
        builder: (_, spec, child) => AppFeel(spec: spec, voice: voice, child: child!),
        child: const AppShell(),
      ),
    );
    await tester.tap(find.text('Friends'));
    await tester.pumpAndSettle();
    voice.take();
    return (voice, now, client);
  }

  final field = find.descendant(of: find.byType(AppFeelField), matching: find.byType(EditableText));

  Future<void> type(WidgetTester tester, String text) async {
    await tester.showKeyboard(field);
    for (final c in text.characters) {
      final next = tester.widget<EditableText>(field).controller.text + c;
      tester.testTextInput.updateEditingValue(
        TextEditingValue(
          text: next,
          selection: TextSelection.collapsed(offset: next.length),
        ),
      );
      await tester.pump(const Duration(milliseconds: 60));
    }
  }

  testWidgets('letters knock, erasing too, sending booms, and then everything calms down', (tester) async {
    final (voice, _, client) = await open(tester, _spec());
    await type(tester, 'hey');
    expect(voice.take(), ['knock', 'knock', 'knock']);
    // A letter in the air is not seen in the field; once it lands, it is.
    final holes = find
        .descendant(
          of: find.byType(AppFeelField),
          matching: find.byElementPredicate((e) => e.renderObject.runtimeType.toString() == '_RenderHoles'),
        )
        .first;
    expect(tester.renderObject(holes), paints..clipPath());
    await tester.pump(const Duration(milliseconds: 1200));
    await tester.pump(const Duration(milliseconds: 20));
    expect(tester.renderObject(holes), isNot(paints..clipPath()));
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(text: 'he', selection: TextSelection.collapsed(offset: 2)),
    );
    await tester.pump();
    expect(voice.take(), ['knock']);
    await type(tester, '🔥');
    expect(voice.take(), ['🔥']);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(voice.take(), contains('boom'));
    await tester.pumpAndSettle();
    expect(tester.hasRunningAnimations, isFalse, reason: 'nothing is drawn for nothing');
    expect(client.calls, contains('send !g he🔥'));
  });

  testWidgets('quick typing sets the window on fire', (tester) async {
    final (voice, _, _) = await open(tester, _spec({'rage': 10}));
    await type(tester, 'twelve times!');
    expect(voice.take(), contains('ignite'));
    await tester.pumpAndSettle();
  });

  testWidgets('a press of a button knocks, a press past it does not; off is off', (tester) async {
    final (voice, now, _) = await open(tester, _spec());
    await tester.tap(find.byTooltip('Emoji and stickers'), kind: PointerDeviceKind.mouse);
    await tester.pump();
    expect(voice.take(), contains('knock'));
    await tester.pumpAndSettle();
    now.value = null;
    await tester.pumpAndSettle();
    voice.take();
    await type(tester, 'quiet');
    await tester.tap(find.byTooltip('Emoji and stickers'), kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
    expect(voice.take(), isEmpty);
  });

  testWidgets('sounds of the app: tunes of the feel, the usual ones without them', (tester) async {
    final usual = FakeSounds();
    final synth = _Synth();
    Feel? feel = Feel.parse(<String, dynamic>{
      'tunes': {
        'ring': {
          'notes': [
            [69, 0, 0.1],
          ],
          'beats': [0, 0.2],
          'every': 1,
        },
      },
    });
    final sounds = FeelSounds(synth, () => feel?.sound, () => 1);
    final player = FeelPlayer(usual, () => feel, () => sounds);

    player.play(AppSound.message);
    expect(usual.played, [AppSound.message], reason: 'there is no such tune');
    player.loop(AppSound.ring, true);
    await tester.pump(const Duration(milliseconds: 500));
    expect(usual.looping, isEmpty);
    expect(synth.played, hasLength(3), reason: 'the tune and two beats');
    await tester.pump(const Duration(milliseconds: 600));
    expect(synth.played.length, greaterThan(3), reason: 'again and again');

    // The extension is turned off while it rings.
    feel = null;
    await tester.pump(const Duration(seconds: 1));
    expect(usual.looping, {AppSound.ring});
    player.loop(AppSound.ring, false);
    expect(usual.looping, isEmpty);
    await tester.pump(const Duration(seconds: 2));
  });
}
