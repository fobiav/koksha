import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/messaging/messaging.dart';
import '../../../core/web/web_page.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../../ui/theme/tokens.dart';

/// A YouTube clip: a preview, plays in place on a press. Where pages cannot be
/// shown inside the app, it opens in the browser.
class YoutubeCard extends ConsumerStatefulWidget {
  const YoutubeCard({super.key, required this.videoId});

  final String videoId;

  @override
  ConsumerState<YoutubeCard> createState() => _YoutubeCardState();
}

class _YoutubeCardState extends ConsumerState<YoutubeCard> with AutomaticKeepAliveClientMixin {
  WebSurface? _page;
  bool _opening = false;

  // A playing clip is not cut off when scrolled away.
  @override
  bool get wantKeepAlive => _page != null;

  void _browser() => launchUrl(
    Uri.parse('https://www.youtube.com/watch?v=${widget.videoId}'),
    mode: LaunchMode.externalApplication,
  ).ignore();

  Future<void> _play() async {
    if (_opening) return;
    setState(() => _opening = true);
    WebSurface? page;
    try {
      page = await ref
          .read(webBackendProvider)
          .open(
            'https://www.youtube.com/embed/${widget.videoId}?autoplay=1&fs=0&rel=0',
            // YouTube does not show a clip without a page address.
            referer: ref.read(clientProvider)?.serverUrl() ?? 'https://www.youtube.com/',
          );
    } catch (_) {
      // Open in the browser.
    }
    if (!mounted) return page?.close();
    setState(() {
      _page = page;
      _opening = false;
    });
    updateKeepAlive();
    if (page == null) _browser();
  }

  void _stop() {
    setState(() => _page = null);
    updateKeepAlive();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l = L10n.of(context);
    final t = context.tokens;
    final page = _page;
    if (page != null) {
      return Padding(
        padding: EdgeInsets.only(top: t.space.xs),
        child: SizedBox(
          width: 480,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  AppIconButton(
                    icon: AppIcons.openExternal,
                    tooltip: l.youtubeOpen,
                    onPressed: () {
                      _stop();
                      _browser();
                    },
                  ),
                  AppIconButton(icon: AppIcons.close, tooltip: l.close, onPressed: _stop),
                ],
              ),
              AspectRatio(
                aspectRatio: 16 / 9,
                child: WebSurfaceView(
                  key: ObjectKey(page),
                  surface: page,
                  onFailed: () {
                    _stop();
                    _browser();
                  },
                ),
              ),
            ],
          ),
        ),
      );
    }
    return Padding(
      padding: EdgeInsets.only(top: t.space.xs),
      child: Tooltip(
        message: l.audioPlay,
        child: AppInk(
          onTap: _play,
          light: false,
          borderRadius: BorderRadius.circular(t.radii.m),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(t.radii.m),
            child: SizedBox(
              width: 320,
              height: 180,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.network(
                    'https://i.ytimg.com/vi/${widget.videoId}/hqdefault.jpg',
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => ColoredBox(color: t.colors.surfaceRaised),
                  ),
                  Center(child: _opening ? const AppSpinner() : const AppIcon(AppIcons.youtube, size: 48)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
