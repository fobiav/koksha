import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../theme/tokens.dart';
import 'app_icon.dart';
import 'app_icon_button.dart';
import 'app_window_panel.dart';

/// A page in [AppNavPanel].
class AppNavPage {
  const AppNavPage({required this.id, required this.icon, required this.label, required this.builder});

  /// Stays the same in any language, so the open page does too.
  final String id;

  final IconData icon;
  final String label;
  final WidgetBuilder builder;
}

/// A window with sections on the left and a page on the right (settings). A
/// narrow window first shows the list of sections, then a page with a back
/// arrow.
class AppNavPanel extends StatefulWidget {
  const AppNavPanel({super.key, required this.title, required this.pages, this.action, this.initial});

  final String title;
  final List<AppNavPage> pages;

  /// [AppNavPage.id] of the page opened at once.
  final String? initial;

  /// An action at the bottom of the section list ("Log out"), in red.
  final ({IconData icon, String label, VoidCallback onTap})? action;

  @override
  State<AppNavPanel> createState() => _AppNavPanelState();
}

class _AppNavPanelState extends State<AppNavPanel> {
  static const _narrow = 700.0;

  /// `null`: nothing chosen yet, a wide window has the first page open.
  late String? _page = widget.initial;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final l = L10n.of(context);
    final close = AppWindowPanel.closerOf(context);
    return LayoutBuilder(
      builder: (context, box) {
        final narrow = box.maxWidth < _narrow;
        final chosen = widget.pages.where((p) => p.id == _page).firstOrNull;
        final page = chosen ?? (narrow ? null : widget.pages.first);

        final nav = ColoredBox(
          color: c.surface,
          child: CustomScrollView(
            slivers: [
              // The padding is inside: outside it would be added to the full height and scroll.
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 2,
                    children: [
                      for (final p in widget.pages)
                        _NavRow(
                          icon: p.icon,
                          label: p.label,
                          selected: p == page,
                          onTap: () => setState(() => _page = p.id),
                        ),
                      const Spacer(),
                      if (widget.action case final a?)
                        _NavRow(icon: a.icon, label: a.label, danger: true, onTap: a.onTap),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
        final body = page == null
            ? null
            : ListView(
                key: ValueKey(page.id),
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                children: [
                  if (!narrow) ...[Text(page.label, style: t.text.title), const SizedBox(height: 14)],
                  page.builder(context),
                ],
              );

        return ColoredBox(
          color: c.window,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(20, 16, 16, 14),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: c.border)),
                ),
                child: Row(
                  children: [
                    if (narrow && page != null) ...[
                      AppIconButton(
                        icon: AppIcons.back,
                        tooltip: l.authBack,
                        onPressed: () => setState(() => _page = null),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: Text(
                        narrow && page != null ? page.label : widget.title,
                        style: t.text.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (close != null) AppIconButton(icon: AppIcons.close, tooltip: l.close, onPressed: close),
                  ],
                ),
              ),
              Expanded(
                child: narrow
                    ? body ?? nav
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(width: 220, child: nav),
                          VerticalDivider(width: 1, thickness: 1, color: c.border),
                          Expanded(child: body!),
                        ],
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _NavRow extends StatelessWidget {
  const _NavRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
    this.danger = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final color = danger ? c.danger : (selected ? c.textStrong : c.textMuted);
    final radius = BorderRadius.circular(t.radii.m);
    return Material(
      color: selected ? c.active : c.active.withValues(alpha: 0),
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        hoverColor: c.hover,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: t.text.muted.copyWith(color: color, fontWeight: FontWeight.w500),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
