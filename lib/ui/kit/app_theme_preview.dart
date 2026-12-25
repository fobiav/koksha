import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../theme/tokens.dart';
import 'app_theme_spot.dart';
import 'middle.dart';

/// A small mock-up of a part of the app in the same colours: shows what every
/// colour of the group changes, even if that part is not on the screen now.
class AppThemePreview extends StatelessWidget {
  const AppThemePreview(this.part, {super.key});

  final AppThemePart part;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final l = L10n.of(context);
    final small = t.text.caption;

    Widget text(String s, Color color, {bool bold = false}) => AppLine(
      s,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: small.copyWith(color: color, fontWeight: bold ? FontWeight.w600 : null),
    );
    Widget box(Color color, List<Widget> children, {double pad = 8, Border? border}) => Container(
      padding: EdgeInsets.all(pad),
      decoration: BoxDecoration(color: color, border: border, borderRadius: BorderRadius.circular(t.radii.s)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 4, children: children),
    );
    Widget row(String title, String sub, {Color? bg, bool on = false}) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(t.radii.s)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [text(title, on ? c.onAccent : c.textStrong, bold: true), text(sub, on ? c.onAccent : c.textMuted)],
      ),
    );
    Widget dot(Color color, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 5,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        text(label, c.text),
      ],
    );
    Widget button(String s) => Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(color: c.accent, borderRadius: BorderRadius.circular(t.radii.s)),
        child: text(s, c.onAccent, bold: true),
      ),
    );
    Widget bubble(String s, {required bool mine}) => Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: mine ? c.bubbleMine : c.bubbleTheirs,
          borderRadius: BorderRadius.circular(t.radii.bubble),
        ),
        child: Text.rich(
          TextSpan(
            text: '$s  ',
            style: small.copyWith(color: c.bubbleText),
            children: [
              TextSpan(
                text: '12:03 ',
                style: TextStyle(color: mine ? c.bubbleMetaMine : c.bubbleMeta),
              ),
              if (mine)
                TextSpan(
                  text: '✓✓',
                  style: TextStyle(color: c.read),
                ),
            ],
          ),
        ),
      ),
    );

    final Widget body = switch (part) {
      AppThemePart.accent => box(c.window, [
        button(l.previewButton),
        text(l.previewLink, c.link),
        row(l.previewChatSelected, l.previewHello, bg: c.rowActive, on: true),
      ]),
      AppThemePart.sidebar => box(c.sidebar, [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(color: c.search, borderRadius: BorderRadius.circular(t.radii.pill)),
          child: text(l.sideSearch, c.textFaint),
        ),
        row(l.previewChatSelected, l.previewHello, bg: c.rowActive, on: true),
        row(l.previewChatHover, l.previewHello, bg: c.rowHover),
        Container(height: 1, color: c.border),
        row(l.previewChat, l.previewHello),
      ]),
      AppThemePart.panel => box(c.panel, [row(l.previewMyName, l.statusOnline)]),
      AppThemePart.chat => box(c.chatBackground, [
        text(l.previewName, c.textStrong, bold: true),
        text(l.previewMessage, c.text),
        text('12:03', c.textMuted),
      ]),
      AppThemePart.bubbles => box(c.chatBackground, [
        bubble(l.previewTheirs, mine: false),
        bubble(l.previewMineBubble, mine: true),
      ]),
      AppThemePart.composer => box(c.chatBackground, [
        box(c.composer, [text(l.previewTyped, c.text), text(l.previewHint, c.textFaint), button(l.previewSend)]),
      ]),
      AppThemePart.members => box(c.members, [dot(c.success, l.previewName), text(l.statusOnline, c.textMuted)]),
      AppThemePart.menu => box(c.menu, border: Border.all(color: c.border), [
        text(l.previewMenuItem, c.text),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
          decoration: BoxDecoration(color: c.accent, borderRadius: BorderRadius.circular(t.radii.s)),
          child: text(l.previewMenuHover, c.onAccent),
        ),
      ]),
      AppThemePart.window => box(c.window, [
        text(l.previewWindowTitle, c.textStrong, bold: true),
        text(l.previewWindowText, c.text),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(color: c.surfaceRaised, borderRadius: BorderRadius.circular(t.radii.s)),
          child: text(l.previewField, c.textFaint),
        ),
      ]),
      AppThemePart.call => box(c.stage, [
        Row(
          spacing: 6,
          children: [
            for (final name in [l.previewName, l.previewMyName])
              Expanded(
                child: Container(
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: c.stageTile, borderRadius: BorderRadius.circular(t.radii.s)),
                  child: text(name, c.textStrong),
                ),
              ),
          ],
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 8,
          children: [
            for (final color in [c.surfaceRaised, c.success, c.danger])
              Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
          ],
        ),
      ]),
      AppThemePart.status => box(c.window, [
        Wrap(
          spacing: 14,
          runSpacing: 4,
          children: [
            dot(c.success, l.themeColorSuccess),
            dot(c.danger, l.themeColorDanger),
            dot(c.warning, l.themeColorWarning),
            dot(c.sleeping, l.themeColorSleeping),
          ],
        ),
      ]),
      AppThemePart.palette => Row(
        children: [
          for (final color in [c.background, c.surface, c.surfaceRaised, c.hover, c.active, c.borderStrong])
            Expanded(child: Container(height: 28, color: color)),
        ],
      ),
    };
    return Padding(padding: const EdgeInsets.only(bottom: 8), child: body);
  }
}
