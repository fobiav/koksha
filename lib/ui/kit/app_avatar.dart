import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_frame.dart';
import 'app_hover.dart';
import 'app_icon.dart';
import 'app_press_area.dart';
import 'middle.dart';

/// The "online" dot on an avatar.
enum AppPresenceDot { online, idle, busy, dnd, offline }

/// Colours of avatars without a picture.
const _palette = [
  Color(0xFF5865F2),
  Color(0xFFEB459E),
  Color(0xFF3BA55C),
  Color(0xFFE67E22),
  Color(0xFF9B59B6),
  Color(0xFF1ABC9C),
  Color(0xFFED4245),
  Color(0xFF00A8FC),
];

const _iconGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF5AA7F0), Color(0xFF3F6FE0)],
);

/// A constant colour of a person, group or server by its address.
Color avatarColor(String seed) => _palette[seed.codeUnits.fold<int>(0, (h, c) => (h * 31 + c) & 0x7fffffff) % 8];

/// The name in the person's colour: a little closer to the text colour, to be
/// readable in any theme.
Color nameColor(Color c, AppColors colors) => Color.lerp(c, colors.textStrong, 0.28)!;

/// Colour of the "online" dot.
Color presenceColor(AppPresenceDot p, AppColors c) => switch (p) {
  AppPresenceDot.online => c.success,
  AppPresenceDot.idle => c.sleeping,
  AppPresenceDot.busy => c.warning,
  AppPresenceDot.dnd => c.danger,
  AppPresenceDot.offline => c.textFaint,
};

/// The dot of a status by itself: in a button, a menu.
class AppDot extends StatelessWidget {
  const AppDot(this.dot, {super.key, this.size = 10});

  final AppPresenceDot dot;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: DecoratedBox(
      decoration: BoxDecoration(color: presenceColor(dot, context.tokens.colors), shape: BoxShape.circle),
    ),
  );
}

/// A circle with a picture or, without one, the first letter of the name. The
/// colour is constant for one `seed` (address) and adapts to the theme.
/// `presence` is the "online" dot in the corner.
class AppAvatar extends StatelessWidget {
  const AppAvatar({
    super.key,
    required this.name,
    required this.seed,
    this.size = 40,
    this.image,
    this.color,
    this.presence,
    this.phone = false,
  }) : square = false,
       icon = null,
       plain = false;

  /// A rounded square: a server with channels.
  const AppAvatar.square({super.key, required this.name, required this.seed, this.size = 40, this.image})
    : square = true,
      color = null,
      icon = null,
      presence = null,
      phone = false,
      plain = false;

  /// A circle with an icon on a blue gradient: "Saved messages".
  const AppAvatar.icon(IconData this.icon, {super.key, this.size = 40})
    : name = '',
      seed = '',
      image = null,
      color = null,
      square = false,
      presence = null,
      phone = false,
      plain = false;

  /// A quiet circle with an icon: a thing and not a person or a chat.
  const AppAvatar.plain(IconData this.icon, {super.key, this.size = 40})
    : name = '',
      seed = '',
      image = null,
      color = null,
      square = false,
      presence = null,
      phone = false,
      plain = true;

  final String name;
  final String seed;
  final double size;
  final ImageProvider? image;

  /// The person's own colour; `null` for the constant one by `seed`.
  final Color? color;
  final bool square;
  final IconData? icon;
  final bool plain;
  final AppPresenceDot? presence;

  /// The dot is a small phone of the same colour: the person is here from a phone.
  final bool phone;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final bg = color ?? avatarColor(seed);
    final letter = name.trim().isEmpty ? '?' : name.trim().characters.first.toUpperCase();
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).take(2);
    final initials = square && words.length > 1 ? words.map((w) => w.characters.first.toUpperCase()).join() : letter;
    final radius = BorderRadius.circular(square ? size * 0.29 : size / 2);
    final pixels = (size * MediaQuery.devicePixelRatioOf(context)).round();
    final circle = AppFrame(
      place: AppFramePlace.avatar,
      // In a very small one a line would cover the letter.
      shown: size >= 24,
      borderRadius: radius,
      child: Container(
        width: size,
        height: size,
        // Over the letter: it is visible while the picture is loading or did not
        // open.
        foregroundDecoration: image == null
            ? null
            : BoxDecoration(
                borderRadius: radius,
                image: DecorationImage(
                  image: ResizeImage(image!, width: pixels, height: pixels, policy: ResizeImagePolicy.fit),
                  fit: BoxFit.cover,
                  filterQuality: FilterQuality.medium,
                  onError: (_, _) {},
                ),
              ),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: plain ? t.colors.surfaceRaised : (icon == null ? bg : null),
          gradient: icon == null || plain ? null : _iconGradient,
          borderRadius: radius,
        ),
        child: icon != null
            ? Icon(
                icon,
                size: centredIcon(context, box: size, icon: size * 0.46),
                color: plain ? t.colors.textMuted : t.colors.onAccent,
              )
            : AppCentredText(
                initials,
                style: t.text.bodyStrong.copyWith(color: t.colors.onAccent, fontSize: size * 0.42, height: 1.2),
              ),
      ),
    );
    final p = presence;
    if (p == null) return AppCrisp(child: circle);
    final c = t.colors;
    final dotColor = presenceColor(p, c);
    final dot = (size * 0.3).clamp(8.0, 16.0).roundToDouble();
    final edge = dot < 13 ? 2.0 : 3.0;
    return AppCrisp(
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            circle,
            Positioned(
              right: 0,
              bottom: 0,
              child: phone
                  ? CustomPaint(
                      size: Size(dot + 1, (dot * 1.5).roundToDouble()),
                      painter: _PhonePainter(color: dotColor, edge: c.surface, line: edge),
                    )
                  : Container(
                      width: dot,
                      height: dot,
                      decoration: BoxDecoration(
                        color: dotColor,
                        shape: BoxShape.circle,
                        border: Border.all(color: c.surface, width: edge),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A small phone: a filled body with a screen, and the same edge around as the dot has.
class _PhonePainter extends CustomPainter {
  const _PhonePainter({required this.color, required this.edge, required this.line});

  final Color color;
  final Color edge;
  final double line;

  @override
  void paint(Canvas canvas, Size size) {
    final around = Offset.zero & size;
    final body = around.deflate(line);
    final corner = Radius.circular(body.width * 0.25);
    final side = body.width * 0.25;
    final screen = Rect.fromLTRB(body.left + side, body.top + side, body.right - side, body.bottom - side * 1.5);
    canvas
      ..drawRRect(RRect.fromRectAndRadius(around, corner + Radius.circular(line)), Paint()..color = edge)
      ..drawRRect(RRect.fromRectAndRadius(body, corner), Paint()..color = color)
      ..drawRect(screen, Paint()..color = edge);
  }

  @override
  bool shouldRepaint(_PhonePainter old) => old.color != color || old.edge != edge || old.line != line;
}

/// An empty place for a picture: no dashed frame, just "+".
class AppImageSlot extends StatelessWidget {
  const AppImageSlot({super.key, required this.tooltip, required this.onPressed, this.size = 56, this.square = false});

  final String tooltip;
  final VoidCallback? onPressed;
  final double size;
  final bool square;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens.colors;
    final radius = BorderRadius.circular(square ? size * 0.29 : size / 2);
    return AppInk(
      color: c.surfaceRaised,
      borderRadius: radius,
      tooltip: tooltip,
      onTap: onPressed,
      child: SizedBox.square(
        dimension: size,
        child: Icon(AppIcons.add, color: c.textMuted),
      ),
    );
  }
}
