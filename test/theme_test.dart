import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/core/settings/settings_store.dart';
import 'package:koksha/features/settings/ui/theme_editor.dart';
import 'package:koksha/l10n/l10n.dart';
import 'package:koksha/ui/kit/kit.dart';
import 'package:koksha/ui/theme/custom_theme.dart';
import 'package:koksha/ui/theme/themes.dart';
import 'package:koksha/ui/theme/tokens.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('the send button stands out in every theme, with any accent', () {
    for (final id in AppThemeId.values) {
      for (final accent in [null, 0xFF6E6E6E, 0xFF1A237E, 0xFFFFF59D, 0xFFE91E63]) {
        final theme = CustomTheme(colors: {'accent': ?accent});
        final c = theme.applyTo(tokensFor(id)).colors;
        expect(contrastOf(c.accentStrong, c.composer), greaterThanOrEqualTo(6), reason: '$id $accent');
      }
    }
  });

  test('an own theme lies over the built-in one and survives JSON', () {
    const theme = CustomTheme(colors: {'accent': 0xFFE91E63, 'background': 0xFF101010}, radius: 4, textScale: 1.1);
    final t = theme.applyTo(tokensFor(AppThemeId.dark));
    expect(t.colors.accent, const Color(0xFFE91E63));
    expect(t.colors.background, const Color(0xFF101010));
    expect(t.colors.surface, tokensFor(AppThemeId.dark).colors.surface);
    expect(t.radii.m, 4);
    expect(t.text.body.fontSize, closeTo(15 * 1.1, 0.001));

    final again = CustomTheme.decode(theme.encode())!;
    expect(again.colors, theme.colors);
    expect(again.radius, 4);
    expect(again.textScale, 1.1);
    expect(const CustomTheme().isEmpty, isTrue);
    expect(CustomTheme.decode(const CustomTheme().encode())!.isEmpty, isTrue);
  });

  test('background, font and sizes survive JSON, the picture does not go to the clipboard', () {
    final theme = const CustomTheme()
        .withFont('Rubik')
        .withBubbleRadius(4)
        .withCompact(true)
        .withBackdrop(
          const ChatBackdrop(
            kind: ChatBackdropKind.image,
            first: Color(0xFF112233),
            strength: 0.4,
            image: '/home/me/x',
          ),
        );
    final again = CustomTheme.decode(theme.encode())!;
    expect(again.backdrop, theme.backdrop);
    expect(again.font, 'Rubik');
    expect(again.compact, isTrue);
    expect(again.applyTo(tokensFor(AppThemeId.dark)).radii.bubble, 4);
    final shared = theme.encode(shared: true);
    expect(shared, isNot(contains('/home/me')));
    expect(CustomTheme.decode(shared)!.backdrop.kind, ChatBackdropKind.plain);
    const spy = r'{"backdrop":{"kind":"image","image":"\\\\spy\\share\\x.png"}}';
    final pasted = CustomTheme.decode(spy, foreign: true)!.backdrop;
    expect((pasted.kind, pasted.image), (ChatBackdropKind.plain, null));
    expect(CustomTheme.decode('{"font":"Foreign"}')!.font, isNull);
  });

  test('the colour of the chat pattern is kept and a damaged one is skipped', () {
    final theme = const CustomTheme().withBackdrop(
      const ChatBackdrop(kind: ChatBackdropKind.dots, mark: Color(0xFFE91E63), markStrength: 0.3),
    );
    expect(CustomTheme.decode(theme.encode(shared: true))!.backdrop, theme.backdrop);
    final wrong = CustomTheme.decode('{"backdrop":{"kind":"waves","mark":"zz","mark_strength":9}}')!.backdrop;
    expect((wrong.mark, wrong.markStrength), (null, ChatBackdrop.maxStrength));
  });

  test('the colour of a separate place comes from its "parent" until it is set', () {
    final base = tokensFor(AppThemeId.dark);
    final t = const CustomTheme().withColor('surface', const Color(0xFF112233)).applyTo(base);
    expect(t.colors.sidebar, const Color(0xFF112233));
    expect(t.colors.panel, const Color(0xFF112233));
    final own = const CustomTheme().withColor('sidebar', const Color(0xFF445566));
    final c = CustomTheme.decode(own.encode())!.applyTo(base).colors;
    expect(c.sidebar, const Color(0xFF445566));
    expect(c.composer, base.colors.surface);
    expect(AppColors.lerp(base.colors, c, 1).sidebar, c.sidebar);
  });

  test('foreign and damaged parts of a theme are skipped', () {
    final t = CustomTheme.decode('{"colors":{"accent":"#E91E63","nope":"#fff","danger":"zz","link":5},"radius":99}')!;
    expect(t.colors, {'accent': 0xFFE91E63});
    expect(t.radius, CustomTheme.maxRadius);
    expect(CustomTheme.decode('not json'), isNull);
    expect(CustomTheme.decode('[1]'), isNull);
    expect(parseColorHex('#5288c1'), const Color(0xFF5288C1));
    expect(parseColorHex('5288c'), isNull);
    expect(colorHex(const Color(0xFF5288C1)), '#5288C1');
  });

  test('the decoration of a look: what is not understood is skipped', () {
    final d = AppDecor.parse({
      'title_font': 'Comic Sans',
      'scene': {
        'colors': ['#7E96D4', 'red', '#80B3C8F1'],
        'shapes': [
          {'kind': 'star', 'x': 0.9, 'y': double.nan, 'size': 1e9, 'color': '#ffffff'},
          {'kind': 'cat', 'color': '#ffffff'},
          {'kind': 'ring'},
          for (var i = 0; i < 100; i++) {'kind': 'ring', 'color': '#ffffff'},
        ],
      },
      'frames': {
        'row': {'line': '#ffffff', 'width': 100, 'gap': -3},
        'search': {'width': 2},
        'nowhere': {'line': '#ffffff'},
      },
    }, appFonts);
    expect(d.titleFont, isNull);
    // The ground is never seen through: there is nothing under it.
    expect(d.scene!.colors, const [Color(0xFF7E96D4), Color(0xFFB3C8F1)]);
    expect(
      d.scene!.shapes.first,
      const AppSceneShape(kind: AppSceneKind.star, color: Color(0xFFFFFFFF), x: 0.9, size: 4000, width: 0),
    );
    expect(d.scene!.shapes, hasLength(AppSceneSpec.maxShapes - 2));
    expect(d.frames, const {AppFramePlace.row: AppFrameSpec(line: Color(0xFFFFFFFF), width: 4)});
    expect(AppDecor.parse(const {'scene': 1, 'frames': []}, appFonts), const AppDecor());
  });

  test('panels are transparent only over a scene, and texts must be seen on it', () {
    final light = tokensFor(AppThemeId.light);
    const look = CustomTheme(colors: {'sidebar': 0x80FFFFFF, 'menu': 0x80FFFFFF});
    expect(look.applyAsLook(light).colors.sidebar, const Color(0xFFFFFFFF));
    AppDecor scene(int color) => AppDecor(scene: AppSceneSpec(colors: [Color(color)]));
    final over = look.applyAsLook(light, decor: scene(0xFFB3C8F1));
    expect(over.colors.sidebar, const Color(0x80FFFFFF));
    expect(over.colors.menu, const Color(0xFFFFFFFF));
    const clear = CustomTheme(colors: {'sidebar': 0x00FFFFFF});
    expect(clear.applyAsLook(light, decor: scene(0xFF101020)), same(light));
  });

  test('the text of a chosen line is chosen by what is seen, not by a colour that is seen through', () {
    AppColors chosen(int color) =>
        CustomTheme(colors: {'rowActive': color}).applyTo(tokensFor(AppThemeId.light)).colors;
    expect(chosen(0xFF4F63B8).onRowActive, chosen(0xFF4F63B8).onAccent);
    expect(chosen(0x334F63B8).onRowActive, chosen(0x334F63B8).textStrong);
  });

  testWidgets('own messages with a text colour of their own change everything inside', (tester) async {
    final t = const CustomTheme(colors: {'bubbleMine': 0xFF545CB4, 'bubbleTextMine': 0xFFFFFFFF})
        .applyTo(tokensFor(AppThemeId.light));
    late AppColors mine;
    late AppColors theirs;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildThemeData(t),
        home: Column(
          children: [
            AppBubble(
              mine: true,
              child: Builder(builder: (c) => Text('1', key: ValueKey(mine = c.tokens.colors))),
            ),
            AppBubble(
              mine: false,
              child: Builder(builder: (c) => Text('2', key: ValueKey(theirs = c.tokens.colors))),
            ),
          ],
        ),
      ),
    );
    expect(contrastOf(mine.link, t.colors.bubbleMine), greaterThan(4.5));
    expect(contrastOf(mine.onAccent, mine.accent), greaterThan(4.5));
    expect(theirs, same(t.colors));
  });

  test('an own theme is kept on the device', () async {
    final backend = MemorySettingsBackend();
    final c = ProviderContainer(overrides: [settingsBackendProvider.overrideWithValue(backend)]);
    addTearDown(c.dispose);
    c.read(customThemeProvider.notifier).set(const CustomTheme().withColor('accent', const Color(0xFF00FF00)));
    // Written when the slider has settled, not at every step.
    expect(backend.values, isEmpty);
    await Future<void>.delayed(const Duration(milliseconds: 350));
    final again = ProviderContainer(overrides: [settingsBackendProvider.overrideWithValue(backend)]);
    addTearDown(again.dispose);
    expect(again.read(customThemeProvider).colors, {'accent': 0xFF00FF00});
  });

  testWidgets('the call area takes the colours of the theme, over a picture it stays dark', (tester) async {
    Future<(Color?, AppTokens)> stage({required bool over, bool picture = true}) async {
      late AppTokens inside;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildThemeData(tokensFor(AppThemeId.light)),
          home: AppStage(
            over: over,
            picture: picture,
            child: Builder(
              builder: (context) {
                inside = context.tokens;
                return const SizedBox.expand();
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final ground = tester.widget<Container>(
        find.descendant(of: find.byType(AppStage), matching: find.byType(Container)).first,
      );
      return (ground.color, inside);
    }

    final light = tokensFor(AppThemeId.light).colors;
    final (plain, own) = await stage(over: false);
    expect(plain, light.stage);
    expect(own.colors.text, light.text);
    expect((await stage(over: true, picture: false)).$1, light.stage);
    final (ground, tokens) = await stage(over: true);
    expect(ground, const Color(0xFF000000));
    expect(tokens.brightness, Brightness.dark);
    expect(tokens.colors.accent, light.accent);
  });

  testWidgets('editor: a colour from the list changes, "Cancel" restores it, resetting everything', (tester) async {
    final c = ProviderContainer(overrides: [settingsBackendProvider.overrideWithValue(MemorySettingsBackend())]);
    addTearDown(c.dispose);
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp(
          theme: buildThemeData(tokensFor(AppThemeId.dark)),
          locale: const Locale('en'),
          supportedLocales: L10n.supportedLocales,
          localizationsDelegates: const [
            L10n.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: const Material(child: ThemeEditorWindow()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Accent on hover'), findsOneWidget);

    // The accent colour is chosen right under its line.
    Finder swatch(String label) => find.descendant(
      of: find.ancestor(of: find.text(label), matching: find.byType(AppSettingRow)).last,
      matching: find.byType(AppColorSwatch),
    );
    await tester.tap(swatch('Accent'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.bySemanticsLabel('#E91E63').first);
    await tester.tap(find.bySemanticsLabel('#E91E63').first);
    await tester.pump();
    expect(c.read(customThemeProvider).colors['accent'], 0xFFE91E63);

    // The "Chat list on the left" group highlights the place on the screen.
    await tester.ensureVisible(find.text('Chat list on the left'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chat list on the left'));
    await tester.pump();
    expect(AppThemeSpots.current.value, AppThemePart.sidebar);
    await tester.pump(const Duration(seconds: 2));
    expect(AppThemeSpots.current.value, isNull);
    expect(find.text('Search field'), findsOneWidget);

    // Collapsed: only the header is left.
    await tester.tap(find.byTooltip('Collapse'));
    await tester.pumpAndSettle();
    expect(find.text('Done'), findsNothing);
    await tester.tap(find.byTooltip('Expand'));
    await tester.pumpAndSettle();

    // "Cancel" restores everything as it was before opening.
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(c.read(customThemeProvider).isEmpty, isTrue);

    c.read(customThemeProvider.notifier).set(const CustomTheme().withColor('accent', const Color(0xFF23A55A)));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Reset everything'));
    await tester.tap(find.text('Reset everything'));
    await tester.pump();
    expect(c.read(customThemeProvider).isEmpty, isTrue);
    semantics.dispose();
  });
}
