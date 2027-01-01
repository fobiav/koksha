import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../theme/tokens.dart';
import 'app_dust.dart';
import 'app_hover.dart';
import 'app_icon.dart';
import 'app_icon_button.dart';
import 'app_progress.dart';
import 'middle.dart';

/// What of a card is hidden behind dust.
enum AppNoticeVeil { none, text, all }

/// A card at the top right: a message from another chat. Goes away after
/// [life]; stays while being looked at (the mouse is on it).
class AppNoticeCard extends StatefulWidget {
  const AppNoticeCard({
    super.key,
    required this.avatar,
    required this.title,
    required this.text,
    this.picture,
    this.veil = AppNoticeVeil.none,
    this.reveals = true,
    this.call = false,
    this.shadow = true,
    required this.onTap,
    required this.onClose,
    this.life = const Duration(seconds: 6),
  });

  static const width = 360.0;

  /// The height with the longest text.
  static const height = 88.0;

  /// On a phone a card takes the whole width of the screen, on a tablet no more than this.
  static const touchWidth = 520.0;

  static BoxConstraints size(AppTokens t) => t.touch
      ? const BoxConstraints(minHeight: height, minWidth: double.infinity)
      : const BoxConstraints.tightFor(width: width);

  final Widget avatar;
  final String title;
  final String text;

  /// The picture of the message, at the right.
  final Widget? picture;

  final AppNoticeVeil veil;

  /// The hidden is seen while the mouse is on the card.
  final bool reveals;

  /// About a call: its text says nothing private and is never hidden.
  final bool call;
  final bool shadow;
  final VoidCallback? onTap;

  /// `null`: the card does not go away by itself.
  final VoidCallback? onClose;
  final Duration life;

  @override
  State<AppNoticeCard> createState() => _AppNoticeCardState();
}

class _AppNoticeCardState extends State<AppNoticeCard> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _arm();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _arm() {
    _timer?.cancel();
    if (widget.onClose != null) _timer = Timer(widget.life, () => widget.onClose?.call());
  }

  bool _over = false;

  void _look(bool on) {
    on ? _timer?.cancel() : _arm();
    setState(() => _over = on);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final radius = BorderRadius.circular(t.radii.l);
    final veil = _over && widget.reveals ? AppNoticeVeil.none : widget.veil;
    final noName = veil == AppNoticeVeil.all, noText = veil != AppNoticeVeil.none && !widget.call;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 1, end: 0),
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      builder: (_, v, child) => Opacity(
        opacity: 1 - v,
        child: Transform.translate(offset: Offset(24 * v, 0), child: child),
      ),
      child: MouseRegion(
        onEnter: (_) => _look(true),
        onExit: (_) => _look(false),
        child: Container(
          constraints: AppNoticeCard.size(t),
          decoration: BoxDecoration(borderRadius: radius, boxShadow: widget.shadow ? t.shadow : null),
          child: AppInk(
            color: c.surface,
            borderRadius: radius,
            onTap: widget.onTap,
            child: Padding(
              padding: EdgeInsets.all(t.space.m),
              child: Row(
                spacing: t.space.m,
                children: [
                  if (noName) _Covered(round: true, child: widget.avatar) else widget.avatar,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (noName)
                          AppDust(size: const Size(96, 20), color: c.text)
                        else
                          AppLine(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: t.text.bodyStrong),
                        // The same length for any text.
                        if (noText)
                          AppDust(size: const Size(160, 20), color: c.textMuted)
                        else
                          AppLine(widget.text, maxLines: 2, overflow: TextOverflow.ellipsis, style: t.text.muted),
                      ],
                    ),
                  ),
                  if (widget.picture case final picture?)
                    SizedBox.square(
                      dimension: 56,
                      child: noText
                          ? _Covered(child: picture)
                          : ClipRRect(borderRadius: BorderRadius.circular(t.radii.m), child: picture),
                    ),
                  AppIconButton(icon: AppIcons.close, tooltip: L10n.of(context).close, onPressed: widget.onClose),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Dust in the place of [child], which is not drawn.
class _Covered extends StatelessWidget {
  const _Covered({this.round = false, required this.child});

  final bool round;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return ClipRRect(
      borderRadius: BorderRadius.circular(round ? t.radii.pill : t.radii.m),
      child: Stack(
        children: [
          Visibility.maintain(visible: false, child: child),
          Positioned.fill(
            child: ColoredBox(
              color: t.colors.surfaceRaised,
              child: AppDust(color: t.colors.text),
            ),
          ),
        ],
      ),
    );
  }
}

/// A card of the same look about work in the background: stays until it is done
/// and does not take presses meant for what is under it.
class AppProgressCard extends StatelessWidget {
  const AppProgressCard({super.key, required this.icon, required this.title, required this.text, required this.value});

  final IconData icon;
  final String title;
  final String text;

  /// From 0 to 1, `null` while unknown.
  final double? value;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    return IgnorePointer(
      child: Container(
        constraints: AppNoticeCard.size(t),
        padding: EdgeInsets.all(t.space.m),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(t.radii.l),
          boxShadow: t.shadow,
        ),
        child: DefaultTextStyle(
          style: t.text.body,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              Row(
                spacing: 8,
                children: [
                  AppIcon(icon, tone: AppIconTone.muted, size: t.sizes.iconM),
                  Expanded(
                    child: AppLine(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: t.text.bodyStrong),
                  ),
                  AppLine(text, style: t.text.muted),
                ],
              ),
              AppProgress(value: value),
            ],
          ),
        ),
      ),
    );
  }
}
