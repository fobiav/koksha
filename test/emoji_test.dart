import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/ui/kit/emoji_data.dart';
import 'package:koksha/ui/kit/kit.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_client.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('emoji are found by name, other words, short codes and the wrong layout', () async {
    final ru = await loadEmoji('ru');
    void first(String query, String emoji, [int among = 3]) =>
        expect(searchEmoji(ru, query).take(among), contains(emoji), reason: query);
    first('огонь', '🔥', 1);
    first('огонёк', '🔥', 12);
    first('клоун', '🤡', 1);
    first('палец вверх', '👍');
    first('лайк', '👍', 1);
    first('сердце', '❤️', 8);
    first('слёзы', '😭');
    first('материться', '🤬', 1);
    first('матерится', '🤬');
    first('крутой', '😎', 8);
    first('грустный', '😢', 12);
    first('rofl', '🤣');
    first(':fire:', '🔥', 1);
    first('rkjey', '🤡', 1);
    first('🤬', '🤬', 1);
    expect(searchEmoji(ru, 'ок').length, lessThan(100), reason: 'only from the beginning of a word');
    expect(searchEmoji(ru, 'фывфыв'), isEmpty);
    expect(searchEmoji(ru, ''), isEmpty);
    expect(searchEmoji(await loadEmoji('ja'), '火'), contains('🔥'));
    expect(searchEmoji(await loadEmoji('de'), 'Herz').take(8), contains('❤️'));
    expect(searchEmoji(await loadEmoji('de'), 'heart').take(8), contains('❤️'), reason: 'in English in any language');
  });

  testWidgets('all emoji are in one list, the tabs scroll to a group', (tester) async {
    final picked = <String>[];
    await pumpWithClient(
      tester,
      FakeClient(),
      Center(
        child: SizedBox(
          width: 450,
          height: 440,
          child: AppEmojiPicker(searchHint: 'Find', recent: const ['🤡'], recentTitle: 'Recent', onPicked: picked.add),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Recent'), findsOneWidget);
    expect(find.text('😀'), findsNWidgets(2), reason: 'the tab and the list right under the recent ones');
    await tester.tap(find.text('🤡'));
    expect(picked, ['🤡']);

    await tester.tap(find.byTooltip('Food & drink'));
    await tester.pumpAndSettle();
    final top = tester.getTopLeft(find.byType(CustomScrollView)).dy;
    expect(tester.getTopLeft(find.text('Food & drink')).dy, closeTo(top + 8, 8));
    await tester.tap(find.byTooltip('Flags'));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Flags')).dy, closeTo(top + 8, 8));
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -9000));
    await tester.pumpAndSettle();
    expect(find.text((await loadEmoji('en')).last.items.last.emoji), findsOneWidget, reason: 'to the very last one');
  });
}
