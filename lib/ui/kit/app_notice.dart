import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../theme/tokens.dart';
import 'app_hover.dart';
import 'app_icon.dart';
import 'app_icon_button.dart';
import 'app_progress.dart';
import 'middle.dart';

/// A card at the top right: a message from another chat. Goes away after
/// [life]; stays while being looked at (the mouse is on it).
class AppNoticeCard extends StatefulWidget {
  const AppNoticeCard({
    super.key,
    required this.avatar,
    required this.title,
    required this.text,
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
  final VoidCallback onTap;
  final VoidCallback onClose;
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
    _timer = Timer(widget.life, () => widget.onClose());
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final radius = BorderRadius.circular(t.radii.l);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 1, end: 0),
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      builder: (_, v, child) => Opacity(
        opacity: 1 - v,
        child: Transform.translate(offset: Offset(24 * v, 0), child: child),
      ),
      child: MouseRegion(
        onEnter: (_) => _timer?.cancel(),
        onExit: (_) => _arm(),
        child: Container(
          constraints: AppNoticeCard.size(t),
          decoration: BoxDecoration(borderRadius: radius, boxShadow: t.shadow),
          child: AppInk(
            color: c.surface,
            borderRadius: radius,
            onTap: widget.onTap,
            child: Padding(
              padding: EdgeInsets.all(t.space.m),
              child: Row(
                spacing: t.space.m,
                children: [
                  widget.avatar,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AppLine(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: t.text.bodyStrong),
                        AppLine(widget.text, maxLines: 2, overflow: TextOverflow.ellipsis, style: t.text.muted),
                      ],
                    ),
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
